// Baku recipe: assets/models/ceramic_bowl.glb
// Glazed deep teal ceramic bowl with smooth curved exterior and recessed interior.
// Height 0.30 m, diameter 0.46 m (radius 0.23 m), base at y = 0.0.
// Low roughness 0.12-0.20 glaze ORM + subtle concentric wheel-thrown normal.

import {
  MeshBuilder, allocPixels, buildPbrMaterial, canonicalizeAndTriangulate,
  clamp01, exportGlbWithTextures, fbm2, heightToNormal, lerp,
  makePackedImage, resetEmptyScene, setPixel, smoothstep,
} from './pbr_tex.js';

const NAME = 'CeramicBowl';
const OUT = 'assets/models/ceramic_bowl.glb';
const TEX = 128;

function makeTealGlazeTextures() {
  const albedo = allocPixels(TEX, TEX, 0.05, 0.30, 0.34, 1.0);
  const orm = allocPixels(TEX, TEX, 1.0, 0.15, 0.0, 1.0);
  const height = new Float32Array(TEX * TEX);

  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;

      // Subtle concentric wheel-thrown ridges along V + pooled kiln glaze variation.
      const ring = Math.sin(v * 20.0 * Math.PI * 2.0) * 0.5 + 0.5;
      const pool = fbm2(u, v, 4, 3, 1217);
      const speck = smoothstep(0.76, 0.90, fbm2(u, v, 24, 2, 1301));
      const rim = smoothstep(0.45, 0.52, v) * smoothstep(0.60, 0.52, v);

      height[y * TEX + x] = clamp01(0.45 + ring * 0.20 + (pool - 0.5) * 0.12);

      // Deep emerald-teal glaze with slightly warmer clay-kissed rim edge & dark mineral flecks.
      const r = lerp(0.04 + pool * 0.06, 0.22, rim * 0.55) * (1.0 - speck * 0.45);
      const g = lerp(0.28 + pool * 0.14, 0.39, rim * 0.40) * (1.0 - speck * 0.45);
      const b = lerp(0.32 + pool * 0.14, 0.38, rim * 0.35) * (1.0 - speck * 0.45);
      setPixel(albedo, TEX, x, y, r, g, b, 1.0);

      // Glossy ceramic glaze: roughness strictly in 0.12..0.20, metallic = 0.0.
      const rough = clamp01(0.12 + (1.0 - ring) * 0.04 + pool * 0.04);
      const ao = clamp01(0.90 + ring * 0.08 - speck * 0.12);
      setPixel(orm, TEX, x, y, ao, Math.min(0.20, rough), 0.0, 1.0);
    }
  }

  return {
    albedoImg: makePackedImage('ceramic_bowl_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('ceramic_bowl_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('ceramic_bowl_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 1.8, true), 'Non-Color'),
  };
}

await resetEmptyScene();
const tex = makeTealGlazeTextures();
const mat = buildPbrMaterial({
  name: 'teal_ceramic_glaze',
  albedoImg: tex.albedoImg,
  ormImg: tex.ormImg,
  normalImg: tex.normalImg,
  normalStrength: 0.65,
});

const mb = new MeshBuilder();
// Smooth curved exterior + rounded rim + deep recessed interior.
// Height: 0.30 m (z in [0.0, 0.30]), max diameter: 0.46 m (radius 0.23 m).
const profile = [
  [0.000, 0.000],
  [0.102, 0.000],
  [0.108, 0.022],
  [0.148, 0.056],
  [0.190, 0.112],
  [0.218, 0.184],
  [0.230, 0.256],
  [0.228, 0.294],
  [0.216, 0.300],
  [0.204, 0.292],
  [0.194, 0.236],
  [0.172, 0.162],
  [0.138, 0.102],
  [0.088, 0.056],
  [0.000, 0.042],
];
mb.addLatheSmooth(profile, 28, 0, 2.0, 1.0);

const ob = await mb.upload(NAME, [mat]);
await canonicalizeAndTriangulate(ob, true, true);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
const exp = await exportGlbWithTextures(outPath, [ob]);
return { out: exp.filepath, polygons: ob.data.polygons.length, uv_layers: ob.data.uv_layers.length };
