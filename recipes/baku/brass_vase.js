// Baku recipe: assets/models/brass_vase.glb
// Lathed classical brushed-brass vase / amphora.
// Height 0.56 m, max diameter 0.34 m (radius 0.17 m), base at y = 0.0.
// Metallic 1.0, streaky brushed roughness 0.16-0.28 ORM + subtle horizontal lathe normal.

import {
  MeshBuilder, allocPixels, buildPbrMaterial, canonicalizeAndTriangulate,
  clamp01, exportGlbWithTextures, fbm2, heightToNormal,
  makePackedImage, resetEmptyScene, setPixel,
} from './pbr_tex.js';

const NAME = 'BrassVase';
const OUT = 'assets/models/brass_vase.glb';
const TEX = 128;

function makeBrushedBrassTextures() {
  const albedo = allocPixels(TEX, TEX, 0.88, 0.68, 0.30, 1.0);
  const orm = allocPixels(TEX, TEX, 1.0, 0.22, 1.0, 1.0);
  const height = new Float32Array(TEX * TEX);

  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;

      // Fine horizontal lathe-brushed micro-streaks + subtle patina darkening near foot/lip.
      const streak = fbm2(u * 0.25, v * 8.0, 4, 3, 1021);
      const fine = fbm2(u * 0.5, v * 16.0, 8, 2, 1087);
      const patina = Math.max(0.0, 1.0 - v * 5.0) * 0.18 + Math.max(0.0, (v - 0.88) / 0.12) * 0.10;
      const s = streak * 0.65 + fine * 0.35;

      height[y * TEX + x] = clamp01(0.42 + s * 0.24);

      const r = 0.86 + (s - 0.5) * 0.09 - patina * 0.22;
      const g = 0.67 + (s - 0.5) * 0.08 - patina * 0.24;
      const b = 0.31 + (s - 0.5) * 0.05 - patina * 0.14;
      setPixel(albedo, TEX, x, y, r, g, b, 1.0);

      // Strict 0.16..0.28 brushed brass roughness range & metallic = 1.0.
      const rough = clamp01(0.16 + s * 0.11 + patina * 0.06);
      const ao = clamp01(0.92 - patina * 0.35 + (s - 0.5) * 0.06);
      setPixel(orm, TEX, x, y, ao, Math.min(0.28, rough), 1.0, 1.0);
    }
  }

  return {
    albedoImg: makePackedImage('brass_vase_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('brass_vase_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('brass_vase_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 1.5, true), 'Non-Color'),
  };
}

await resetEmptyScene();
const tex = makeBrushedBrassTextures();
const mat = buildPbrMaterial({
  name: 'brushed_brass',
  albedoImg: tex.albedoImg,
  ormImg: tex.ormImg,
  normalImg: tex.normalImg,
  normalStrength: 0.65,
});

const mb = new MeshBuilder();
// Classical amphora silhouette: [radius, z], base strictly at z = 0.0, top at z = 0.56 m, max radius 0.17 m.
const profile = [
  [0.000, 0.000],
  [0.098, 0.000],
  [0.104, 0.018],
  [0.086, 0.045],
  [0.108, 0.100],
  [0.148, 0.185],
  [0.170, 0.275],
  [0.162, 0.345],
  [0.126, 0.405],
  [0.078, 0.455],
  [0.068, 0.500],
  [0.082, 0.538],
  [0.092, 0.556],
  [0.082, 0.560],
  [0.066, 0.542],
  [0.056, 0.485],
  [0.000, 0.485],
];
mb.addLatheSmooth(profile, 28, 0, 2.0, 1.0);

const ob = await mb.upload(NAME, [mat]);
await canonicalizeAndTriangulate(ob, true, true);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
const exp = await exportGlbWithTextures(outPath, [ob]);
return { out: exp.filepath, polygons: ob.data.polygons.length, uv_layers: ob.data.uv_layers.length };
