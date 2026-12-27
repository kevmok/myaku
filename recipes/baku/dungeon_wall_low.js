// Baku recipe: assets/showcase/dungeon/dungeon_wall_low.glb
// Crumbling gothic waist-high parapet / ruined masonry crypt wall (~4.0 m wide x 1.8 m tall x 0.75 m deep).
// Designed for foreground/side framing in a 3/4 isometric ARPG camera without blocking sightlines.
// Features stepped chamfered plinth, coursed ashlar wall core, corner quoins, broken crenellations,
// bevelled capstones, forged iron corner clamp, and small fallen rubble blocks grounded at y = 0.0.

import {
  MeshBuilder, addBeveledBox, addRivet, addSculptedBlob, buildPbrMaterial,
  finalizeDungeonAsset, hash2, makeDarkAshlarTextures, makeDarkCarvedStoneTextures,
  makeForgedBlackIronTextures, resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonWallLow';
const OUT = 'assets/showcase/dungeon/dungeon_wall_low.glb';

await resetEmptyScene();
const ashlarTex = makeDarkAshlarTextures(96, 'dungeon_lowwall_ashlar', { rows: 3, cols: 3, seed: 353, moss: 0.45 });
const carvedTex = makeDarkCarvedStoneTextures(96, 'dungeon_lowwall_carved', { seed: 479, flutes: 3 });
const ironTex = makeForgedBlackIronTextures(64, 'dungeon_lowwall_iron', 659);

const ashlarMat = buildPbrMaterial({
  name: 'dungeon_stone_ashlar',
  albedoImg: ashlarTex.albedoImg,
  ormImg: ashlarTex.ormImg,
  normalImg: ashlarTex.normalImg,
  normalStrength: 1.35,
});

const carvedMat = buildPbrMaterial({
  name: 'dungeon_stone_carved',
  albedoImg: carvedTex.albedoImg,
  ormImg: carvedTex.ormImg,
  normalImg: carvedTex.normalImg,
  normalStrength: 1.2,
});

const ironMat = buildPbrMaterial({
  name: 'dungeon_iron_forged',
  albedoImg: ironTex.albedoImg,
  ormImg: ironTex.ormImg,
  normalImg: ironTex.normalImg,
  normalStrength: 1.0,
});

const mb = new MeshBuilder();
// Width: x in [-2.00, 2.00] (4.00 m), Height: z in [0.00, 1.80] (1.80 m), Depth: y in [-0.375, 0.375] (0.75 m).

// 1. Stepped chamfered masonry plinth base spanning full 4.0 m
addBeveledBox(mb, -2.00, 2.00, -0.375, 0.375, 0.00, 0.28, 0.025, 1, 0.55);

// 2. Main coursed ashlar wall body (slightly lower breach around x = 0.5..1.1 for storytelling!)
addBeveledBox(mb, -1.94, 0.28, -0.30, 0.30, 0.28, 1.16, 0.022, 0, 0.50);
addBeveledBox(mb, 0.24, 1.18, -0.29, 0.29, 0.28, 0.88, 0.025, 0, 0.52); // crumbled breach section
addBeveledBox(mb, 1.14, 1.94, -0.30, 0.30, 0.28, 1.18, 0.022, 0, 0.50);

// Stepped broken masonry blocks transitioning cleanly into the breach
addBeveledBox(mb, 0.02, 0.42, -0.27, 0.26, 0.88, 1.12, 0.022, 0, 0.65);
addBeveledBox(mb, 0.96, 1.32, -0.25, 0.27, 0.88, 1.08, 0.022, 0, 0.65);

// 3. Protruding corner quoin stones alternating left & right ends
for (let k = 0; k < 4; k++) {
  const z0 = 0.28 + k * 0.22;
  const z1 = z0 + 0.21;
  const proj = (k % 2 === 0 ? 0.32 : 0.24);
  addBeveledBox(mb, -1.98, -1.98 + proj, -0.33, 0.33, z0, z1, 0.018, 1, 0.65);
  addBeveledBox(mb, 1.98 - proj, 1.98, -0.33, 0.33, z0, z1, 0.018, 1, 0.65);
}

// 4. Intact beveled parapet capstones overhanging slightly on left & right sections
addBeveledBox(mb, -2.00, 0.22, -0.355, 0.355, 1.16, 1.32, 0.024, 1, 0.58);
addBeveledBox(mb, 1.18, 2.00, -0.355, 0.355, 1.18, 1.34, 0.024, 1, 0.58);

// 5. Broken gothic crenellations / merlons (peaking at z = 1.80 m on intact left pillar)
// Left intact merlon (full height 1.80 m)
addBeveledBox(mb, -1.96, -1.06, -0.31, 0.31, 1.32, 1.66, 0.024, 0, 0.58);
addBeveledBox(mb, -2.00, -1.02, -0.35, 0.35, 1.66, 1.80, 0.022, 1, 0.60);

// Center-left chipped merlon (slightly crumbled top ~1.62 m)
addBeveledBox(mb, -0.64, 0.08, -0.30, 0.30, 1.32, 1.54, 0.025, 0, 0.58);
addBeveledBox(mb, -0.60, -0.14, -0.32, 0.32, 1.54, 1.66, 0.020, 1, 0.62);

// Right partial corner pier merlon (~1.72 m)
addBeveledBox(mb, 1.28, 1.96, -0.31, 0.31, 1.34, 1.60, 0.024, 0, 0.58);
addBeveledBox(mb, 1.32, 2.00, -0.34, 0.34, 1.60, 1.72, 0.022, 1, 0.62);

// 6. Forged black-iron masonry repair clamp strap bridging stones on the left pier
addBeveledBox(mb, -1.32, -0.92, -0.325, -0.295, 0.72, 0.80, 0.008, 2, 1.5);
addRivet(mb, [-1.24, -0.325, 0.76], [0, -1, 0], 0.018, 0.014, 2);
addRivet(mb, [-1.00, -0.325, 0.76], [0, -1, 0], 0.018, 0.014, 2);
addBeveledBox(mb, -1.32, -0.92, 0.295, 0.325, 0.72, 0.80, 0.008, 2, 1.5);

// 7. Fallen masonry rubble stones nestled along the breach base (grounded solidly at z = 0.0)
const rubble = [
  [0.52, -0.30, 0.14, 0.10, 0.09, 1],
  [0.84, -0.28, 0.11, 0.09, 0.075, 2],
  [0.68, 0.28, 0.13, 0.11, 0.085, 3],
  [0.36, -0.34, 0.08, 0.07, 0.055, 4],
];
for (const [cx, cy, rx, ry, rz, seed] of rubble) {
  addSculptedBlob(mb, cx, cy, rz * 0.78, rx, ry, rz * 0.68, 5, 7, 0,
    (dx, dy, dz) => 0.80 + hash2(Math.round((dx + 2) * 10), Math.round((dy + dz + 4) * 10), seed * 73) * 0.28,
    1.2);
}

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [ashlarMat, carvedMat, ironMat], outPath, false);
