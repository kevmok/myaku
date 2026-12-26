// Baku recipe: assets/models/pedestal_carved.glb
// Stepped carved limestone pedestal with recessed fluted panels.
// Height 0.80 m, top flat surface at y = 0.80 m, base at y = 0.0 m, top width 0.62 m.

import {
  MeshBuilder, allocPixels, buildPbrMaterial, canonicalizeAndTriangulate,
  clamp01, exportGlbWithTextures, fbm2, heightToNormal, lerp,
  makePackedImage, resetEmptyScene, setPixel, smoothstep,
} from './pbr_tex.js';

const NAME = 'PedestalCarved';
const OUT = 'assets/models/pedestal_carved.glb';
const TEX = 128;

function makeFlutedStoneTextures() {
  const albedo = allocPixels(TEX, TEX, 0, 0, 0, 1);
  const orm = allocPixels(TEX, TEX, 1, 0.78, 0, 1);
  const height = new Float32Array(TEX * TEX);

  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;

      // Subtle vertical carved flute ribbing + stone grain + crevice AO.
      const fluteWave = Math.sin(u * 8.0 * Math.PI * 2.0) * 0.5 + 0.5;
      const flute = smoothstep(0.08, 0.92, fluteWave);
      const border = smoothstep(0.06, 0.14, Math.min(v, 1.0 - v));
      const macro = fbm2(u, v, 4, 3, 211);
      const micro = fbm2(u, v, 16, 3, 307);

      const carving = lerp(0.85, 0.35 + flute * 0.65, border);
      height[y * TEX + x] = clamp01(carving * 0.75 + (macro - 0.5) * 0.15 + (micro - 0.5) * 0.10);

      const ao = clamp01(lerp(0.60, 0.98, carving) - (1.0 - macro) * 0.08);
      const tone = 0.56 + (macro - 0.5) * 0.10 + (micro - 0.5) * 0.05;
      const shade = lerp(0.76, 1.04, ao);
      setPixel(albedo, TEX, x, y, tone * 1.04 * shade, tone * 1.00 * shade, tone * 0.92 * shade, 1.0);

      const rough = clamp01(lerp(0.86, 0.68, carving) + (micro - 0.5) * 0.14);
      setPixel(orm, TEX, x, y, ao, rough, 0.0, 1.0);
    }
  }

  return {
    albedoImg: makePackedImage('pedestal_carved_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('pedestal_carved_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('pedestal_carved_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 4.5, true), 'Non-Color'),
  };
}

await resetEmptyScene();
const tex = makeFlutedStoneTextures();
const mat = buildPbrMaterial({
  name: 'pedestal_carved_stone',
  albedoImg: tex.albedoImg,
  ormImg: tex.ormImg,
  normalImg: tex.normalImg,
  normalStrength: 1.0,
});

const mb = new MeshBuilder();
// Base width 0.72 m, recessed fluted body 0.50 m with pilasters, flared cornice & flat top 0.62 m at z = 0.80 m.
mb.addBox(-0.36, 0.36, -0.36, 0.36, 0.00, 0.10, 0, 1.2); // lower plinth
mb.addBox(-0.31, 0.31, -0.31, 0.31, 0.10, 0.17, 0, 1.2); // stepped base trim
mb.addBox(-0.24, 0.24, -0.24, 0.24, 0.17, 0.63, 0, 1.0); // recessed fluted core

// Corner pilasters framing recessed panels on all 4 sides
for (const sx of [-1, 1]) {
  for (const sy of [-1, 1]) {
    mb.addBox(sx * 0.205 - 0.055, sx * 0.205 + 0.055, sy * 0.205 - 0.055, sy * 0.205 + 0.055, 0.17, 0.63, 0, 1.4);
  }
}

// Raised decorative ribs (flutes) on each of the 4 recessed faces
for (let i = -2; i <= 2; i++) {
  const o = i * 0.068;
  // +Y / -Y faces
  mb.addBox(o - 0.015, o + 0.015, 0.235, 0.258, 0.22, 0.58, 0, 1.5);
  mb.addBox(o - 0.015, o + 0.015, -0.258, -0.235, 0.22, 0.58, 0, 1.5);
  // +X / -X faces
  mb.addBox(0.235, 0.258, o - 0.015, o + 0.015, 0.22, 0.58, 0, 1.5);
  mb.addBox(-0.258, -0.235, o - 0.015, o + 0.015, 0.22, 0.58, 0, 1.5);
}

// Upper necking & flared cap slab: exact top width 0.62 m ([-0.31, 0.31]), top flat at z = 0.80 m.
mb.addBox(-0.28, 0.28, -0.28, 0.28, 0.63, 0.70, 0, 1.2);
mb.addBox(-0.31, 0.31, -0.31, 0.31, 0.70, 0.80, 0, 1.2);

const ob = await mb.upload(NAME, [mat]);
await canonicalizeAndTriangulate(ob, false, true);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
const exp = await exportGlbWithTextures(outPath, [ob]);
return { out: exp.filepath, polygons: ob.data.polygons.length, uv_layers: ob.data.uv_layers.length };
