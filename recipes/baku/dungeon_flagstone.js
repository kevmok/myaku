// Baku recipe: assets/showcase/dungeon/dungeon_flagstone.glb
// 6.0 m x 6.0 m modular gothic crypt floor slab, top surface strictly at y = 0.0 (thickness 0.24 m).
// The same basalt surface carries the dry bevels, wet stone and damp mortar.

import {
  MeshBuilder, addOutwardQuad, applyClearcoat, buildPbrMaterial, fbm2, finalizeDungeonAsset,
  lerp, makeFlagstoneTextures, makePackedImage, resetEmptyScene, smoothstep,
} from './dungeon_tex.js';

const NAME = 'DungeonFlagstone';
const OUT = 'assets/showcase/dungeon/dungeon_flagstone.glb';

await resetEmptyScene();
const size = 256;
const stoneTex = makeFlagstoneTextures(size, 'dungeon_flagstone');

// Keep the shared stone's AO and metallic channels. Pool moisture in its low
// joints and in worn patches, using periodic noise so neighboring UVs match.
const orm = Array.from(stoneTex.ormImg.pixels);
for (let y = 0; y < size; y++) {
  for (let x = 0; x < size; x++) {
    const i = 4 * (y * size + x);
    const u = (x + 0.5) / size;
    const v = (y + 0.5) / size;
    const joint = 1 - smoothstep(0.38, 0.68, orm[i]);
    const worn = 1 - smoothstep(0.25, 0.8, orm[i + 1]);
    const seep = fbm2(u, v, 3, 5, 826);
    const wet = smoothstep(0.38, 0.72, seep + 0.21 * joint + 0.19 * worn);
    orm[i + 1] = lerp(0.78 + 0.08 * seep, 0.31 - 0.08 * seep, wet);
  }
}

const stoneMat = buildPbrMaterial({
  name: 'dungeon_flagstone_basalt',
  albedoImg: stoneTex.albedoImg,
  ormImg: makePackedImage('dungeon_flagstone_orm', size, size, orm, 'Non-Color'),
  normalImg: stoneTex.normalImg,
  normalStrength: 0.95,
});

applyClearcoat(stoneMat, 0.18, 0.245);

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

// Three texture repeats across the walkable face, flush with the bevel.
mb.addQuad([-T, -T, 0], [T, -T, 0], [T, T, 0], [-T, T, 0],
  [0, 0], [3, 0], [3, 3], [0, 3], 0);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [stoneMat], outPath, false);
