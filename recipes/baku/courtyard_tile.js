// Baku recipe: assets/models/courtyard_tile.glb
// 12.0 m x 12.0 m beveled courtyard limestone slab deck with top surface at y = 0.0
// (y in [-0.18, 0.0]) plus a low stepped stone perimeter curb along back (-Z glTF = +Y Blender)
// and left (-X) edges. Single opaque material with packed 128x128 albedo, ORM, and normal PNGs.

import {
  MeshBuilder, allocPixels, buildPbrMaterial, canonicalizeAndTriangulate,
  clamp01, exportGlbWithTextures, fbm2, hash2, heightToNormal, lerp,
  makePackedImage, resetEmptyScene, setPixel, smoothstep,
} from './pbr_tex.js';

const NAME = 'CourtyardTile';
const OUT = 'assets/models/courtyard_tile.glb';
const TEX = 128;

function makeLimestoneTextures() {
  const albedo = allocPixels(TEX, TEX, 0, 0, 0, 1);
  const orm = allocPixels(TEX, TEX, 1, 0.85, 0, 1);
  const height = new Float32Array(TEX * TEX);

  // 2x2 running-bond courtyard flagstones with recessed mortar joints and surface pitting.
  const rows = 2;
  const cols = 2;
  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;

      const row = Math.floor(v * rows);
      const rowShift = (row % 2) * 0.5;
      const cu = (u + rowShift) % 1.0;
      const col = Math.floor(cu * cols);
      const lu = (cu * cols) % 1.0;
      const lv = (v * rows) % 1.0;

      const edgeDist = Math.min(lu, 1.0 - lu, lv, 1.0 - lv);
      const jitter = (fbm2(u, v, 8, 2, 11) - 0.5) * 0.018;
      const bevel = smoothstep(0.025, 0.09, edgeDist + jitter);
      const mortar = smoothstep(0.012, 0.032, edgeDist + jitter);

      const tileTone = lerp(0.88, 1.08, hash2(col, row, 47));
      const warmShift = (hash2(col + 7, row + 3, 91) - 0.5) * 0.06;
      const macro = fbm2(u, v, 4, 4, 101);
      const micro = fbm2(u, v, 16, 3, 223);
      const pit = smoothstep(0.32, 0.16, fbm2(u, v, 24, 2, 331)) * 0.25;

      const h = clamp01(lerp(0.18, 0.72 + (macro - 0.5) * 0.18 + (micro - 0.5) * 0.10 - pit, bevel));
      height[y * TEX + x] = h;

      // Warm weathered travertine / limestone palette (sRGB-ready values).
      const stoneR = (0.58 + warmShift + (macro - 0.5) * 0.12 + (micro - 0.5) * 0.06 - pit * 0.22) * tileTone;
      const stoneG = (0.55 + warmShift * 0.5 + (macro - 0.5) * 0.11 + (micro - 0.5) * 0.06 - pit * 0.22) * tileTone;
      const stoneB = (0.49 - warmShift * 0.3 + (macro - 0.5) * 0.10 + (micro - 0.5) * 0.05 - pit * 0.20) * tileTone;

      const mortarR = 0.29 + micro * 0.05;
      const mortarG = 0.28 + micro * 0.05;
      const mortarB = 0.24 + micro * 0.04;

      // Subtle moss hint deep inside damp joints.
      const moss = (1.0 - mortar) * smoothstep(0.55, 0.78, fbm2(u, v, 8, 3, 509)) * 0.45;
      const r = lerp(lerp(mortarR, 0.23, moss), stoneR, mortar);
      const g = lerp(lerp(mortarG, 0.31, moss), stoneG, mortar);
      const b = lerp(lerp(mortarB, 0.18, moss), stoneB, mortar);
      setPixel(albedo, TEX, x, y, r, g, b, 1.0);

      const ao = clamp01(lerp(0.46, 0.96 - pit * 0.35 + (macro - 0.5) * 0.06, bevel));
      const rough = clamp01(lerp(0.95, 0.74 + (micro - 0.5) * 0.16 + pit * 0.14 - (1.0 - tileTone) * 0.10, mortar));
      setPixel(orm, TEX, x, y, ao, rough, 0.0, 1.0);
    }
  }

  return {
    albedoImg: makePackedImage('courtyard_stone_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('courtyard_stone_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('courtyard_stone_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 5.5, true), 'Non-Color'),
  };
}

await resetEmptyScene();
const tex = makeLimestoneTextures();
const mat = buildPbrMaterial({
  name: 'courtyard_limestone',
  albedoImg: tex.albedoImg,
  ormImg: tex.ormImg,
  normalImg: tex.normalImg,
  normalStrength: 1.0,
});

const mb = new MeshBuilder();
// Main beveled deck: 12.0 x 12.0 m, top surface strictly at z=0.0 (glTF y=0.0), thickness 0.18 m.
const S = 6.0;
const B = 0.05; // top rim chamfer inset
const D = -0.18;
// Bottom flat face & side faces
mb.addQuad([-S, S, D], [S, S, D], [S, -S, D], [-S, -S, D], [0, 0], [6, 0], [6, 6], [0, 6], 0);
mb.addQuad([-S, -S, D], [S, -S, D], [S, -S, -B], [-S, -S, -B], [0, 0], [6, 0], [6, 0.08], [0, 0.08], 0);
mb.addQuad([S, S, D], [-S, S, D], [-S, S, -B], [S, S, -B], [0, 0], [6, 0], [6, 0.08], [0, 0.08], 0);
mb.addQuad([S, -S, D], [S, S, D], [S, S, -B], [S, -S, -B], [0, 0], [6, 0], [6, 0.08], [0, 0.08], 0);
mb.addQuad([-S, S, D], [-S, -S, D], [-S, -S, -B], [-S, S, -B], [0, 0], [6, 0], [6, 0.08], [0, 0.08], 0);
// Bevel strips around top edge
const T = S - B;
mb.addQuad([-S, -S, -B], [S, -S, -B], [T, -T, 0], [-T, -T, 0], [0, 0], [6, 0], [6, 0.05], [0, 0.05], 0);
mb.addQuad([S, S, -B], [-S, S, -B], [-T, T, 0], [T, T, 0], [0, 0], [6, 0], [6, 0.05], [0, 0.05], 0);
mb.addQuad([S, -S, -B], [S, S, -B], [T, T, 0], [T, -T, 0], [0, 0], [6, 0], [6, 0.05], [0, 0.05], 0);
mb.addQuad([-S, S, -B], [-S, -S, -B], [-T, -T, 0], [-T, T, 0], [0, 0], [6, 0], [6, 0.05], [0, 0.05], 0);
// Top courtyard deck at z=0.0 (glTF y=0.0). UV repeats every 2.0 m (6 tiles across 12 m).
mb.addQuad([-T, -T, 0], [T, -T, 0], [T, T, 0], [-T, T, 0], [0, 0], [6, 0], [6, 6], [0, 6], 0);

// Low stepped stone perimeter curb along back (+Y Blender = -Z glTF) and left (-X).
// Base step
mb.addBox(-6.0, 6.0, 5.42, 6.0, 0.0, 0.14, 0, 0.5);
mb.addBox(-6.0, -5.42, -6.0, 5.42, 0.0, 0.14, 0, 0.5);
// Upper coping lip
mb.addBox(-6.0, 6.0, 5.56, 6.0, 0.14, 0.26, 0, 0.5);
mb.addBox(-6.0, -5.56, -6.0, 5.56, 0.14, 0.26, 0, 0.5);

const ob = await mb.upload(NAME, [mat]);
await canonicalizeAndTriangulate(ob, false, true);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
const exp = await exportGlbWithTextures(outPath, [ob]);
return { out: exp.filepath, polygons: ob.data.polygons.length, uv_layers: ob.data.uv_layers.length };
