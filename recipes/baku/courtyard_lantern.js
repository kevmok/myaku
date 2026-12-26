// Baku recipe: assets/models/courtyard_lantern.glb
// Multi-material hanging courtyard lantern:
//   0: lantern_iron   (forged dark iron cage, roof hood & finial, opaque doubleSided: false)
//   1: lantern_paper  (warm rice-paper inner core with emissiveTexture & emissionStrength: 4.5)
// Dimensions: height 0.48 m, width 0.30 m, centered vertically (y in [-0.24, 0.24]).

import {
  MeshBuilder, allocPixels, buildPbrMaterial, canonicalizeAndTriangulate,
  clamp01, exportGlbWithTextures, fbm2, heightToNormal, lerp,
  makePackedImage, resetEmptyScene, setPixel,
} from './pbr_tex.js';

const NAME = 'CourtyardLantern';
const OUT = 'assets/models/courtyard_lantern.glb';
const IRON_TEX = 64;
const PAPER_TEX = 96;

function makeIronTextures() {
  const TEX = IRON_TEX;
  const albedo = allocPixels(TEX, TEX, 0, 0, 0, 1);
  const orm = allocPixels(TEX, TEX, 1, 0.42, 0.9, 1);
  const height = new Float32Array(TEX * TEX);
  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;
      const h = fbm2(u, v, 8, 3, 613);
      const fine = fbm2(u, v, 24, 2, 709);
      height[y * TEX + x] = clamp01(0.35 + h * 0.45 + (fine - 0.5) * 0.16);
      const c = 0.08 + h * 0.07 + (fine - 0.5) * 0.025;
      setPixel(albedo, TEX, x, y, c * 1.05, c * 1.0, c * 0.96, 1.0);
      setPixel(orm, TEX, x, y, clamp01(0.75 + h * 0.22), clamp01(0.36 + (1.0 - h) * 0.25), 0.92, 1.0);
    }
  }
  return {
    albedoImg: makePackedImage('lantern_iron_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('lantern_iron_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('lantern_iron_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 3.6, true), 'Non-Color'),
  };
}

function makeRicePaperTextures() {
  const TEX = PAPER_TEX;
  const albedo = allocPixels(TEX, TEX, 0, 0, 0, 1);
  const orm = allocPixels(TEX, TEX, 1, 0.92, 0, 1);
  const emissive = allocPixels(TEX, TEX, 0, 0, 0, 1);
  const height = new Float32Array(TEX * TEX);

  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;
      const fiber = fbm2(u, v, 12, 3, 811);
      const cross = fbm2(u * 2.0, v * 0.5, 16, 2, 907);
      height[y * TEX + x] = clamp01(0.4 + fiber * 0.35 + cross * 0.25);

      // Warm vertical glow gradient peaking near candle heart (v ~ 0.45).
      const dy = (v - 0.46) / 0.54;
      const glow = clamp01(1.0 - dy * dy * 0.72);
      const paperGrain = 0.88 + fiber * 0.16;

      // Subtle delicate bamboo lattice shadow ribs
      const rib = Math.min(Math.abs((v * 4.0) % 1.0 - 0.5), 0.5) > 0.46 ? 0.65 : 1.0;

      setPixel(albedo, TEX, x, y, 0.98 * paperGrain, 0.84 * paperGrain, 0.60 * paperGrain, 1.0);
      setPixel(orm, TEX, x, y, 0.92 + fiber * 0.06, 0.86 + fiber * 0.10, 0.0, 1.0);

      const e = lerp(0.48, 1.0, glow) * paperGrain * rib;
      setPixel(emissive, TEX, x, y, 1.0 * e, 0.62 * e, 0.22 * e, 1.0);
    }
  }
  return {
    albedoImg: makePackedImage('lantern_paper_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('lantern_paper_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('lantern_paper_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 1.6, true), 'Non-Color'),
    emissiveImg: makePackedImage('lantern_paper_emissive', TEX, TEX, emissive, 'sRGB'),
  };
}

await resetEmptyScene();
const ironTex = makeIronTextures();
const paperTex = makeRicePaperTextures();

const ironMat = buildPbrMaterial({
  name: 'lantern_iron',
  albedoImg: ironTex.albedoImg,
  ormImg: ironTex.ormImg,
  normalImg: ironTex.normalImg,
  normalStrength: 1.0,
});
const paperMat = buildPbrMaterial({
  name: 'lantern_paper',
  albedoImg: paperTex.albedoImg,
  ormImg: paperTex.ormImg,
  normalImg: paperTex.normalImg,
  normalStrength: 0.4,
  emissiveImg: paperTex.emissiveImg,
  emissiveStrength: 4.5,
});

const mb = new MeshBuilder();
// Material 0 = forged iron, Material 1 = warm rice paper core.
// Total height: 0.48 m (z in [-0.24, 0.24]), max width: 0.30 m (x,y in [-0.15, 0.15]).

// Bottom finial base plate & drop knob
mb.addBox(-0.11, 0.11, -0.11, 0.11, -0.20, -0.16, 0, 2.0);
mb.addBox(-0.04, 0.04, -0.04, 0.04, -0.24, -0.20, 0, 2.0);

// Four forged iron corner cage bars framing the glowing core
const c = 0.105;
for (const sx of [-1, 1]) {
  for (const sy of [-1, 1]) {
    mb.addBox(sx * c - 0.014, sx * c + 0.014, sy * c - 0.014, sy * c + 0.014, -0.16, 0.09, 0, 2.5);
  }
}
// Thin mid-height horizontal cage band
mb.addBox(-0.122, 0.122, 0.105, 0.122, -0.045, -0.025, 0, 2.5);
mb.addBox(-0.122, 0.122, -0.122, -0.105, -0.045, -0.025, 0, 2.5);
mb.addBox(0.105, 0.122, -0.122, 0.122, -0.045, -0.025, 0, 2.5);
mb.addBox(-0.122, -0.105, -0.122, 0.122, -0.045, -0.025, 0, 2.5);

// Glowing warm rice-paper core box inside the cage (Material 1)
mb.addBox(-0.095, 0.095, -0.095, 0.095, -0.155, 0.085, 1, 1.0);

// Flared pyramidal iron roof hood spanning full 0.30 m width (x,y in [-0.15, 0.15])
mb.addBox(-0.15, 0.15, -0.15, 0.15, 0.085, 0.115, 0, 2.0);
// Sloped roof sides from 0.15 to 0.055 at z = 0.195
const e0 = 0.15, e1 = 0.055, rz0 = 0.115, rz1 = 0.195;
mb.addQuad([-e0, -e0, rz0], [e0, -e0, rz0], [e1, -e1, rz1], [-e1, -e1, rz1], [0, 0], [1, 0], [0.8, 0.6], [0.2, 0.6], 0);
mb.addQuad([e0, e0, rz0], [-e0, e0, rz0], [-e1, e1, rz1], [e1, e1, rz1], [0, 0], [1, 0], [0.8, 0.6], [0.2, 0.6], 0);
mb.addQuad([e0, -e0, rz0], [e0, e0, rz0], [e1, e1, rz1], [e1, -e1, rz1], [0, 0], [1, 0], [0.8, 0.6], [0.2, 0.6], 0);
mb.addQuad([-e0, e0, rz0], [-e0, -e0, rz0], [-e1, -e1, rz1], [-e1, e1, rz1], [0, 0], [1, 0], [0.8, 0.6], [0.2, 0.6], 0);
mb.addQuad([-e1, -e1, rz1], [e1, -e1, rz1], [e1, e1, rz1], [-e1, e1, rz1], [0, 0], [0.5, 0], [0.5, 0.5], [0, 0.5], 0);

// Top hanger collar & bail ring peaking strictly at z = 0.24 m
mb.addBox(-0.032, 0.032, -0.032, 0.032, 0.195, 0.22, 0, 2.0);
mb.addBox(-0.045, 0.045, -0.012, 0.012, 0.22, 0.24, 0, 2.0);

const ob = await mb.upload(NAME, [ironMat, paperMat]);
await canonicalizeAndTriangulate(ob, false, true);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
const exp = await exportGlbWithTextures(outPath, [ob]);
return {
  out: exp.filepath,
  materials: ob.data.materials.length,
  polygons: ob.data.polygons.length,
  uv_layers: ob.data.uv_layers.length,
};
