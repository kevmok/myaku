// Baku recipe: assets/showcase/dungeon/dungeon_flagstone.glb
// 6.0 m x 6.0 m modular gothic crypt floor slab, top surface strictly at y = 0.0 (thickness 0.24 m).
// Features cracked dark basalt/slate flagstones with deep dark mortar seams, chamfered perimeter
// edges, subtle damp moss crevices, and two organic recessed wet glossy puddle basins (low ORM
// roughness + clearcoat 0.88) that mirror blazing orange torchlight.

import {
  MeshBuilder, addOutwardQuad, addOutwardTri, applyClearcoat, buildPbrMaterial,
  finalizeDungeonAsset, hash2, makeFlagstoneTextures, makeWetPuddleTextures, resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonFlagstone';
const OUT = 'assets/showcase/dungeon/dungeon_flagstone.glb';

await resetEmptyScene();
const stoneTex = makeFlagstoneTextures(256, 'dungeon_flagstone');
const puddleTex = makeWetPuddleTextures(96, 'dungeon_puddle');

const stoneMat = buildPbrMaterial({
  name: 'dungeon_flagstone_basalt',
  albedoImg: stoneTex.albedoImg,
  ormImg: stoneTex.ormImg,
  normalImg: stoneTex.normalImg,
  normalStrength: 1.25,
});

const puddleMat = buildPbrMaterial({
  name: 'dungeon_puddle_wet',
  albedoImg: puddleTex.albedoImg,
  ormImg: puddleTex.ormImg,
  normalImg: puddleTex.normalImg,
  normalStrength: 0.35,
});
applyClearcoat(puddleMat, 0.88, 0.05);

const mb = new MeshBuilder();
const S = 3.0;      // 6.0 x 6.0 m slab
const BOT = -0.24;
const B = 0.04;
const slabC = [0, 0, -0.12];

// Bottom & vertical outer sides of slab (guaranteed outward CCW)
addOutwardQuad(mb, [-S, S, BOT], [S, S, BOT], [S, -S, BOT], [-S, -S, BOT], [0, 0], [3, 0], [3, 3], [0, 3], 0, slabC);
addOutwardQuad(mb, [-S, -S, BOT], [S, -S, BOT], [S, -S, -B], [-S, -S, -B], [0, 0], [3, 0], [3, 0.14], [0, 0.14], 0, slabC);
addOutwardQuad(mb, [S, S, BOT], [-S, S, BOT], [-S, S, -B], [S, S, -B], [0, 0], [3, 0], [3, 0.14], [0, 0.14], 0, slabC);
addOutwardQuad(mb, [S, -S, BOT], [S, S, BOT], [S, S, -B], [S, -S, -B], [0, 0], [3, 0], [3, 0.14], [0, 0.14], 0, slabC);
addOutwardQuad(mb, [-S, S, BOT], [-S, -S, BOT], [-S, -S, -B], [-S, S, -B], [0, 0], [3, 0], [3, 0.14], [0, 0.14], 0, slabC);

// Outer perimeter bevel lip framing the slab cleanly up to z = 0.0
const T = S - B;
addOutwardQuad(mb, [-S, -S, -B], [S, -S, -B], [T, -T, 0], [-T, -T, 0], [0, 0], [3, 0], [3, 0.05], [0, 0.05], 0, slabC);
addOutwardQuad(mb, [S, S, -B], [-S, S, -B], [-T, T, 0], [T, T, 0], [0, 0], [3, 0], [3, 0.05], [0, 0.05], 0, slabC);
addOutwardQuad(mb, [S, -S, -B], [S, S, -B], [T, T, 0], [T, -T, 0], [0, 0], [3, 0], [3, 0.05], [0, 0.05], 0, slabC);
addOutwardQuad(mb, [-S, S, -B], [-S, -S, -B], [-T, -T, 0], [-T, T, 0], [0, 0], [3, 0], [3, 0.05], [0, 0.05], 0, slabC);

// Higher-resolution 10x10 top grid so two recessed puddle basins dip cleanly below flat water sheets
// with zero Z-fighting and zero missing faces!
const N = 10;
const verts = [];
for (let j = 0; j <= N; j++) {
  const row = [];
  for (let i = 0; i <= N; i++) {
    const x = -T + (i / N) * (2 * T);
    const y = -T + (j / N) * (2 * T);
    const isEdge = (i === 0 || i === N || j === 0 || j === N);
    const dP1 = Math.hypot((x - 0.85) / 1.15, (y + 0.72) / 0.96);
    const dP2 = Math.hypot((x + 1.05) / 0.95, (y - 0.88) / 0.80);
    let z = 0.0;
    if (!isEdge) {
      const settle = (hash2(i, j, 911) - 0.5) * 0.004;
      const dip1 = dP1 < 1.0 ? -0.026 * Math.cos(dP1 * Math.PI * 0.5) : 0.0;
      const dip2 = dP2 < 1.0 ? -0.024 * Math.cos(dP2 * Math.PI * 0.5) : 0.0;
      z = Math.min(0.0, settle + dip1 + dip2);
    }
    row.push([x, y, z, (x + S) * 0.5, (y + S) * 0.5]);
  }
  verts.push(row);
}

for (let j = 0; j < N; j++) {
  for (let i = 0; i < N; i++) {
    const a = verts[j][i], b = verts[j][i + 1];
    const c = verts[j + 1][i + 1], d = verts[j + 1][i];
    // Guaranteed +Z outward normal
    mb.addQuad([a[0], a[1], a[2]], [b[0], b[1], b[2]], [c[0], c[1], c[2]], [d[0], d[1], d[2]],
      [a[3], a[4]], [b[3], b[4]], [c[3], c[4]], [d[3], d[4]], 0);
  }
}

// Smooth organic wet puddle sheets strictly flat at z = -0.005 inside the sunken basins
function addPuddlePatch(cx, cy, rx, ry, zLevel, segs, seed) {
  const rim = [];
  for (let i = 0; i < segs; i++) {
    const a = (i / segs) * Math.PI * 2;
    const wobble = 0.72 + hash2(i, seed, 449) * 0.24;
    const px = cx + Math.cos(a) * rx * wobble;
    const py = cy + Math.sin(a) * ry * wobble;
    rim.push([px, py, zLevel, (px + 3) * 0.65, (py + 3) * 0.65]);
  }
  const center = [cx, cy, zLevel, (cx + 3) * 0.65, (cy + 3) * 0.65];
  const refBelow = [cx, cy, zLevel - 1.0];
  for (let i = 0; i < segs; i++) {
    const a = rim[i];
    const b = rim[(i + 1) % segs];
    addOutwardTri(mb, [center[0], center[1], center[2]], [a[0], a[1], a[2]], [b[0], b[1], b[2]],
      [center[3], center[4]], [a[3], a[4]], [b[3], b[4]], 1, refBelow);
  }
}

addPuddlePatch(0.85, -0.72, 1.08, 0.88, -0.005, 18, 17);
addPuddlePatch(-1.05, 0.88, 0.88, 0.74, -0.005, 16, 29);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [stoneMat, puddleMat], outPath, false);
