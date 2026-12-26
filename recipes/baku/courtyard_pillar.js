// Baku recipe: assets/models/courtyard_pillar.glb
// Carved limestone courtyard pillar: square plinth + beveled collar + chamfered octagonal shaft
// + stepped necking + flared capital. Total height 3.40 m, base at y = 0.0, footprint ~0.64 x 0.64 m.

import {
  MeshBuilder, allocPixels, buildPbrMaterial, canonicalizeAndTriangulate,
  clamp01, exportGlbWithTextures, fbm2, heightToNormal, lerp,
  makePackedImage, resetEmptyScene, setPixel, smoothstep,
} from './pbr_tex.js';

const NAME = 'CourtyardPillar';
const OUT = 'assets/models/courtyard_pillar.glb';
const TEX = 128;

function makeCarvedStoneTextures() {
  const albedo = allocPixels(TEX, TEX, 0, 0, 0, 1);
  const orm = allocPixels(TEX, TEX, 1, 0.8, 0, 1);
  const height = new Float32Array(TEX * TEX);

  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;

      // Subtle coursed ashlar horizontal seams + chisel grain + weathering.
      const band = (v * 3.0) % 1.0;
      const seam = smoothstep(0.015, 0.055, Math.min(band, 1.0 - band));
      const macro = fbm2(u, v, 4, 4, 71);
      const chisel = fbm2(u * 2.0, v * 0.5, 16, 2, 137);
      const grain = fbm2(u, v, 24, 2, 251);
      const pit = smoothstep(0.28, 0.14, grain) * 0.22;

      const h = clamp01(lerp(0.22, 0.72 + (macro - 0.5) * 0.16 + (chisel - 0.5) * 0.10 - pit, seam));
      height[y * TEX + x] = h;

      const r = lerp(0.32, 0.63 + (macro - 0.5) * 0.10 + (chisel - 0.5) * 0.05 - pit * 0.18, seam);
      const g = lerp(0.31, 0.60 + (macro - 0.5) * 0.10 + (chisel - 0.5) * 0.05 - pit * 0.18, seam);
      const b = lerp(0.28, 0.54 + (macro - 0.5) * 0.09 + (chisel - 0.5) * 0.04 - pit * 0.16, seam);
      setPixel(albedo, TEX, x, y, r, g, b, 1.0);

      const ao = clamp01(lerp(0.50, 0.95 - pit * 0.30, seam));
      const rough = clamp01(lerp(0.92, 0.70 + (grain - 0.5) * 0.18 + pit * 0.15, seam));
      setPixel(orm, TEX, x, y, ao, rough, 0.0, 1.0);
    }
  }

  return {
    albedoImg: makePackedImage('pillar_stone_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('pillar_stone_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('pillar_stone_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 4.8, true), 'Non-Color'),
  };
}

function addChamferedPrism(mb, hw, ch, z0, z1, mat = 0, uvScale = 0.6) {
  const c = hw - ch;
  const ring = [
    [c, -hw], [hw, -c],
    [hw, c], [c, hw],
    [-c, hw], [-hw, c],
    [-hw, -c], [-c, -hw],
  ];
  const dz = (z1 - z0) * uvScale;
  let uAcc = 0;
  for (let i = 0; i < 8; i++) {
    const a = ring[i];
    const b = ring[(i + 1) % 8];
    const segLen = Math.hypot(b[0] - a[0], b[1] - a[1]) * uvScale;
    mb.addQuad([a[0], a[1], z0], [b[0], b[1], z0], [b[0], b[1], z1], [a[0], a[1], z1],
      [uAcc, z0 * uvScale], [uAcc + segLen, z0 * uvScale], [uAcc + segLen, z0 * uvScale + dz], [uAcc, z0 * uvScale + dz], mat);
    uAcc += segLen;
  }
  // Top and bottom caps (fan from center).
  for (let i = 0; i < 8; i++) {
    const a = ring[i];
    const b = ring[(i + 1) % 8];
    mb.addTri([0, 0, z1], [a[0], a[1], z1], [b[0], b[1], z1],
      [0.5, 0.5], [0.5 + a[0] * uvScale, 0.5 + a[1] * uvScale], [0.5 + b[0] * uvScale, 0.5 + b[1] * uvScale], mat);
    mb.addTri([0, 0, z0], [b[0], b[1], z0], [a[0], a[1], z0],
      [0.5, 0.5], [0.5 + b[0] * uvScale, 0.5 + b[1] * uvScale], [0.5 + a[0] * uvScale, 0.5 + a[1] * uvScale], mat);
  }
}

function addTaperedRing(mb, hw0, ch0, z0, hw1, ch1, z1, mat = 0, uvScale = 0.6) {
  const r0 = [
    [hw0 - ch0, -hw0], [hw0, -(hw0 - ch0)], [hw0, hw0 - ch0], [hw0 - ch0, hw0],
    [-(hw0 - ch0), hw0], [-hw0, hw0 - ch0], [-hw0, -(hw0 - ch0)], [-(hw0 - ch0), -hw0],
  ];
  const r1 = [
    [hw1 - ch1, -hw1], [hw1, -(hw1 - ch1)], [hw1, hw1 - ch1], [hw1 - ch1, hw1],
    [-(hw1 - ch1), hw1], [-hw1, hw1 - ch1], [-hw1, -(hw1 - ch1)], [-(hw1 - ch1), -hw1],
  ];
  let uAcc = 0;
  for (let i = 0; i < 8; i++) {
    const a0 = r0[i], b0 = r0[(i + 1) % 8];
    const a1 = r1[i], b1 = r1[(i + 1) % 8];
    const segLen = Math.hypot(b0[0] - a0[0], b0[1] - a0[1]) * uvScale;
    mb.addQuad([a0[0], a0[1], z0], [b0[0], b0[1], z0], [b1[0], b1[1], z1], [a1[0], a1[1], z1],
      [uAcc, z0 * uvScale], [uAcc + segLen, z0 * uvScale], [uAcc + segLen, z1 * uvScale], [uAcc, z1 * uvScale], mat);
    uAcc += segLen;
  }
}

await resetEmptyScene();
const tex = makeCarvedStoneTextures();
const mat = buildPbrMaterial({
  name: 'pillar_limestone',
  albedoImg: tex.albedoImg,
  ormImg: tex.ormImg,
  normalImg: tex.normalImg,
  normalStrength: 1.0,
});

const mb = new MeshBuilder();
// Footprint 0.64 x 0.64 m (hw = 0.32), total height 3.40 m, base at z = 0.0 (glTF y = 0.0).
addChamferedPrism(mb, 0.32, 0.025, 0.00, 0.26, 0, 0.65);     // plinth base
addTaperedRing(mb, 0.32, 0.025, 0.26, 0.24, 0.04, 0.38, 0, 0.65); // plinth bevel collar
addChamferedPrism(mb, 0.23, 0.045, 0.38, 2.86, 0, 0.55);     // chamfered shaft
addChamferedPrism(mb, 0.26, 0.035, 2.86, 2.94, 0, 0.65);     // necking astragal ring
addTaperedRing(mb, 0.24, 0.035, 2.94, 0.32, 0.025, 3.16, 0, 0.65); // flared capital bell
addChamferedPrism(mb, 0.32, 0.025, 3.16, 3.40, 0, 0.65);     // abacus cap

const ob = await mb.upload(NAME, [mat]);
await canonicalizeAndTriangulate(ob, false, true);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
const exp = await exportGlbWithTextures(outPath, [ob]);
return { out: exp.filepath, polygons: ob.data.polygons.length, uv_layers: ob.data.uv_layers.length };
