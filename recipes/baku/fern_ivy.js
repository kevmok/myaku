// Baku recipe: assets/models/fern_ivy.glb
// Crossed double-sided curved fern frond cards with alphaMode: "MASK" (alphaCutoff: 0.5).
// Lush painted botanical frond silhouette with alpha cutout, height ~0.72 m, width ~0.85 m,
// base at y = 0.0. Material keeps use_backface_culling = false so glTF exports doubleSided: true.

import {
  MeshBuilder, allocPixels, buildPbrMaterial, canonicalizeAndTriangulate,
  clamp01, exportGlbWithTextures, fbm2, heightToNormal, lerp,
  makePackedImage, resetEmptyScene, setPixel, smoothstep,
} from './pbr_tex.js';

const NAME = 'FernIvy';
const OUT = 'assets/models/fern_ivy.glb';
const TEX = 128;

function makeFernTextures() {
  const albedo = allocPixels(TEX, TEX, 0.14, 0.30, 0.11, 0.0);
  const orm = allocPixels(TEX, TEX, 0.9, 0.56, 0.0, 1.0);
  const height = new Float32Array(TEX * TEX);

  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;
      const cx = (u - 0.5) * 2.0; // [-1, 1]
      const acx = Math.abs(cx);

      // Tapered curved frond silhouette with paired scalloped leaflets (pinnae).
      const envelope = Math.pow(Math.max(0.0, Math.sin(clamp01(v) * Math.PI * 0.94 + 0.08)), 0.72) * (1.0 - v * 0.18);
      const lobePhase = v * 11.0 - acx * 1.4;
      const lobe = 0.55 + 0.45 * Math.sin(lobePhase * Math.PI * 2.0);
      const leafletWidth = envelope * (0.28 + 0.62 * smoothstep(0.18, 0.78, lobe));
      const stemMask = 1.0 - smoothstep(0.025, 0.055, acx / (1.0 - v * 0.55 + 0.1));

      const distToEdge = leafletWidth - acx;
      const bladeAlpha = smoothstep(-0.02, 0.06, distToEdge);
      const alpha = clamp01(Math.max(bladeAlpha * smoothstep(0.01, 0.06, v) * smoothstep(0.99, 0.92, v), stemMask * smoothstep(0.0, 0.04, v) * smoothstep(0.96, 0.85, v)));

      const vein = smoothstep(0.0, 0.05, Math.abs(Math.sin(lobePhase * Math.PI * 2.0)));
      const noise = fbm2(u, v, 8, 3, 941);
      const baseAO = clamp01(lerp(0.55, 1.0, v));

      // Keep leaf RGB color populated even outside alpha=0 so linear mipmaps never bleed black!
      const tipBright = lerp(0.75, 1.18, v);
      const r = (0.14 + 0.09 * v + 0.05 * vein + (noise - 0.5) * 0.05) * tipBright;
      const g = (0.31 + 0.18 * v + 0.08 * vein + (noise - 0.5) * 0.07) * tipBright;
      const b = (0.09 + 0.04 * v + 0.02 * vein + (noise - 0.5) * 0.03) * tipBright;
      setPixel(albedo, TEX, x, y, r, g, b, alpha);

      setPixel(orm, TEX, x, y, clamp01(baseAO * (0.85 + 0.15 * vein)), clamp01(0.42 + (1.0 - vein) * 0.18 + (noise - 0.5) * 0.08), 0.0, 1.0);
      height[y * TEX + x] = clamp01(0.5 + (1.0 - acx) * 0.18 + vein * 0.16 + stemMask * 0.16);
    }
  }

  return {
    albedoImg: makePackedImage('fern_frond_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('fern_frond_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('fern_frond_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 2.2, false), 'Non-Color'),
  };
}

function addCurvedFrond(mb, yaw, reach, height, width, lift, mat = 0) {
  const cy = Math.cos(yaw);
  const sy = Math.sin(yaw);
  const segs = 4;
  const cols = [];
  for (let j = 0; j <= segs; j++) {
    const t = j / segs;
    const rad = t * reach;
    const arch = Math.sin(t * Math.PI * 0.72) * height + t * lift * height - t * t * 0.14 * height;
    const z = Math.max(0.0, arch);
    const hw = width * 0.5 * (0.85 + 0.25 * Math.sin(t * Math.PI));
    const sag = 0.035 * Math.sin(t * Math.PI);
    const rx = -sy, ry = cy;
    const fx = cy, fy = sy;
    cols.push([
      [fx * rad - rx * hw, fy * rad - ry * hw, Math.max(0.0, z + sag)],
      [fx * rad, fy * rad, z],
      [fx * rad + rx * hw, fy * rad + ry * hw, Math.max(0.0, z + sag)],
    ]);
  }
  for (let j = 0; j < segs; j++) {
    const v0 = j / segs;
    const v1 = (j + 1) / segs;
    const a = cols[j];
    const b = cols[j + 1];
    mb.addQuad(a[0], a[1], b[1], b[0], [0.0, v0], [0.5, v0], [0.5, v1], [0.0, v1], mat);
    mb.addQuad(a[1], a[2], b[2], b[1], [0.5, v0], [1.0, v0], [1.0, v1], [0.5, v1], mat);
  }
}

await resetEmptyScene();
const tex = makeFernTextures();
const mat = buildPbrMaterial({
  name: 'fern_foliage',
  albedoImg: tex.albedoImg,
  ormImg: tex.ormImg,
  normalImg: tex.normalImg,
  normalStrength: 0.75,
  alphaMask: true,
  alphaCutoff: 0.5,
  extension: 'CLIP',
});

const mb = new MeshBuilder();
// 9 radiating curved fern fronds forming a lush 0.85 m wide x 0.72 m tall cluster resting at z = 0.0.
const fronds = [
  { yaw: 0.00, reach: 0.43, height: 0.46, width: 0.29, lift: 0.05 },
  { yaw: 1.05, reach: 0.41, height: 0.50, width: 0.28, lift: 0.08 },
  { yaw: 2.12, reach: 0.42, height: 0.44, width: 0.29, lift: 0.04 },
  { yaw: 3.18, reach: 0.40, height: 0.48, width: 0.27, lift: 0.06 },
  { yaw: 4.24, reach: 0.42, height: 0.45, width: 0.29, lift: 0.05 },
  { yaw: 5.26, reach: 0.41, height: 0.52, width: 0.28, lift: 0.09 },
  // Taller inner crown fronds peaking at ~0.72 m
  { yaw: 0.52, reach: 0.29, height: 0.67, width: 0.24, lift: 0.14 },
  { yaw: 2.64, reach: 0.28, height: 0.64, width: 0.23, lift: 0.13 },
  { yaw: 4.72, reach: 0.30, height: 0.66, width: 0.24, lift: 0.14 },
];
for (const f of fronds) {
  addCurvedFrond(mb, f.yaw, f.reach, f.height, f.width, f.lift, 0);
}

const ob = await mb.upload(NAME, [mat]);
await canonicalizeAndTriangulate(ob, true, true);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
const exp = await exportGlbWithTextures(outPath, [ob]);
return { out: exp.filepath, polygons: ob.data.polygons.length, uv_layers: ob.data.uv_layers.length };
