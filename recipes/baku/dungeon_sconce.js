// Baku recipe: assets/showcase/dungeon/dungeon_sconce.glb
// Gothic wrought-iron wall torch sconce (~0.38 m wide x 0.85 m tall x 0.42 m deep, y = 0.0).
// Wall backplate flush toward +Y Blender (-Z glTF), bracket & torch projecting forward (-Y / +Z glTF).
// Shield-shaped beveled forged backplate with domed rivets & trefoil finials, scrolled S-bracket arm,
// caged spiked torch cup, charred dark oak torch handle, and glowing warm orange-amber flame core.

import {
  MeshBuilder, addBeveledBox, addCylinder, addRivet, addSculptedBlob,
  addSpike, addTubePath, buildPbrMaterial, finalizeDungeonAsset,
  makeDarkOakTextures, makeEmberBedTextures, makeForgedBlackIronTextures, resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonSconce';
const OUT = 'assets/showcase/dungeon/dungeon_sconce.glb';

await resetEmptyScene();
const ironTex = makeForgedBlackIronTextures(96, 'dungeon_sconce_iron', 691);
const oakTex = makeDarkOakTextures(96, 'dungeon_sconce_oak', 827);
const flameTex = makeEmberBedTextures(96, 'dungeon_sconce_flame', { isFlame: true, seed: 953 });

const ironMat = buildPbrMaterial({
  name: 'dungeon_iron_forged',
  albedoImg: ironTex.albedoImg,
  ormImg: ironTex.ormImg,
  normalImg: ironTex.normalImg,
  normalStrength: 1.15,
});

const oakMat = buildPbrMaterial({
  name: 'dungeon_wood_dark',
  albedoImg: oakTex.albedoImg,
  ormImg: oakTex.ormImg,
  normalImg: oakTex.normalImg,
  normalStrength: 1.1,
});

const flameMat = buildPbrMaterial({
  name: 'dungeon_torch_ember',
  albedoImg: flameTex.albedoImg,
  ormImg: flameTex.ormImg,
  normalImg: flameTex.normalImg,
  normalStrength: 0.6,
  emissiveImg: flameTex.emissiveImg,
  emissiveStrength: 6.5,
});

const mb = new MeshBuilder();
// Material 0: forged iron, Material 1: charred dark oak, Material 2: glowing amber flame core.
// Bounds: x in [-0.19, 0.19] (0.38 m), z in [0.00, 0.85] (0.85 m), y in [-0.21, 0.21] (0.42 m).

// 1. Shield-shaped forged wall backplate (rear face at y = 0.21 m)
addBeveledBox(mb, -0.10, 0.10, 0.165, 0.21, 0.15, 0.56, 0.015, 0, 1.8);
addBeveledBox(mb, -0.135, 0.135, 0.17, 0.21, 0.28, 0.50, 0.015, 0, 1.8);

// Gothic diamond/spear top & bottom finials (bottom tip strictly at z = 0.0)
addSpike(mb, [0, 0.185, 0.15], [0, 0, -1], 0.048, 0.15, 0);
addSpike(mb, [0, 0.185, 0.56], [0, 0, 1], 0.045, 0.16, 0);

// 6 raised domed rivets framing the forged shield plate
for (const [rx, rz] of [[-0.07, 0.20], [0.07, 0.20], [-0.105, 0.39], [0.105, 0.39], [-0.07, 0.52], [0.07, 0.52]]) {
  addRivet(mb, [rx, 0.165, rz], [0, -1, 0], 0.017, 0.014, 0);
}

// 2. Scrolled S-curve wrought iron bracket arm projecting forward from y = 0.17 to torch axis y = -0.05
const armPts = [
  [0, 0.17, 0.24],
  [0, 0.08, 0.29],
  [0, 0.00, 0.38],
  [0, -0.05, 0.45],
];
addTubePath(mb, armPts, [0.024, 0.020, 0.020, 0.022], 6, 0, 2.0, false, true);

// Decorative wrought volute scroll curl beneath the arm
const scrollPts = [
  [0, 0.17, 0.44],
  [0, 0.06, 0.46],
  [0, 0.02, 0.40],
  [0, 0.06, 0.34],
  [0, 0.11, 0.36],
  [0, 0.10, 0.40],
];
addTubePath(mb, scrollPts, 0.013, 5, 0, 2.0, false, true);

// Twin curved side stabilizer wings spanning full 0.38 m width
for (const sx of [-1, 1]) {
  addTubePath(mb, [
    [sx * 0.08, 0.17, 0.42],
    [sx * 0.175, 0.12, 0.45],
    [sx * 0.16, 0.02, 0.46],
    [sx * 0.07, -0.04, 0.46],
  ], 0.012, 5, 0, 2.0, false, true);
}

// 3. Charred dark oak torch shaft leaning slightly forward cleanly away from wall
const torchBase = [0, -0.045, 0.18];
const torchTop = [0, -0.075, 0.62];
addTubePath(mb, [torchBase, [0, -0.058, 0.42], torchTop], [0.024, 0.032, 0.046], 8, 1, 2.0, false, true);

// 4. Forged iron caged torch cup cradling the glowing core (y ~ -0.075, z: 0.42..0.67)
const cupX = 0, cupY = -0.072;
addCylinder(mb, cupX, cupY, 0.42, 0.465, 0.052, 0.068, 10, 0, 1.5, 0.5);
addCylinder(mb, cupX, cupY, 0.59, 0.635, 0.122, 0.132, 12, 0, 2.0, 0.4, false);
// Inner cup bottom band
addCylinder(mb, cupX, cupY, 0.59, 0.635, 0.104, 0.114, 12, 0, 2.0, 0.4, false);

// 6 vertical curved forged cage ribs + rim spikes
for (let i = 0; i < 6; i++) {
  const a = (i / 6) * Math.PI * 2;
  const ca = Math.cos(a), sa = Math.sin(a);
  addTubePath(mb, [
    [cupX + ca * 0.052, cupY + sa * 0.052, 0.43],
    [cupX + ca * 0.098, cupY + sa * 0.098, 0.52],
    [cupX + ca * 0.126, cupY + sa * 0.126, 0.62],
  ], 0.011, 4, 0, 2.0, false, true);
  addSpike(mb, [cupX + ca * 0.122, cupY + sa * 0.122, 0.635], [ca * 0.22, sa * 0.22, 0.97], 0.016, 0.075, 0);
}

// 5. Glowing warm orange-amber ember coal bed + flickering teardrop flame core (topping at z = 0.85 m)
addSculptedBlob(mb, cupX, cupY, 0.63, 0.088, 0.088, 0.055, 6, 9, 2, null, 1.4);
// Sculpted tapering flame teardrop reaching strictly z = 0.85 m
const flamePts = [
  [cupX, cupY, 0.62],
  [cupX + 0.01, cupY - 0.008, 0.69],
  [cupX - 0.008, cupY - 0.014, 0.76],
  [cupX + 0.004, cupY - 0.018, 0.82],
  [cupX, cupY - 0.015, 0.85],
];
addTubePath(mb, flamePts, [0.068, 0.058, 0.038, 0.016, 0.004], 8, 2, 1.5, false, true);
// Twin side flame licks for lush warm silhouette
addTubePath(mb, [
  [cupX + 0.036, cupY + 0.01, 0.64],
  [cupX + 0.045, cupY - 0.005, 0.71],
  [cupX + 0.025, cupY - 0.01, 0.77],
], [0.032, 0.022, 0.005], 6, 2, 1.4, false, true);
addTubePath(mb, [
  [cupX - 0.038, cupY + 0.008, 0.64],
  [cupX - 0.044, cupY - 0.006, 0.70],
  [cupX - 0.022, cupY - 0.012, 0.755],
], [0.028, 0.020, 0.005], 6, 2, 1.4, false, true);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [ironMat, oakMat, flameMat], outPath, false);
