// Baku recipe: assets/showcase/dungeon/dungeon_pillar.glb
// Weathered gothic clustered/fluted stone column (~1.15 m x 5.20 m x 1.15 m, resting at y = 0.0).
// Stepped chamfered plinth base, octagonal ribbed core with 4 corner colonnettes & 4 cardinal
// Gothic ribs, carved stone astragal bands, 3 forged black-iron collar rings with raised rivets,
// and a flared gothic corbel capital with wide stepped abacus cap.

import {
  MeshBuilder, addBeveledBox, addChamferedPrism, addCylinder, addRivet,
  addTaperedChamferRing, buildPbrMaterial, finalizeDungeonAsset,
  makeDarkCarvedStoneTextures, makeForgedBlackIronTextures, resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonPillar';
const OUT = 'assets/showcase/dungeon/dungeon_pillar.glb';

await resetEmptyScene();
const stoneTex = makeDarkCarvedStoneTextures(96, 'dungeon_pillar_stone', { seed: 419, flutes: 6 });
const ironTex = makeForgedBlackIronTextures(64, 'dungeon_pillar_iron', 613);

const stoneMat = buildPbrMaterial({
  name: 'dungeon_stone_carved',
  albedoImg: stoneTex.albedoImg,
  ormImg: stoneTex.ormImg,
  normalImg: stoneTex.normalImg,
  normalStrength: 1.2,
});

const ironMat = buildPbrMaterial({
  name: 'dungeon_iron_forged',
  albedoImg: ironTex.albedoImg,
  ormImg: ironTex.ormImg,
  normalImg: ironTex.normalImg,
  normalStrength: 1.1,
});

const mb = new MeshBuilder();
// Material 0: carved gothic stone, Material 1: forged black iron.
// Total footprint: 1.14 x 1.14 m (hw = 0.57), height: 5.20 m strictly, base at z = 0.0.

// 1. Stepped gothic chamfered plinth base (z: 0.00 -> 0.72)
addBeveledBox(mb, -0.57, 0.57, -0.57, 0.57, 0.00, 0.24, 0.025, 0, 0.65);
addChamferedPrism(mb, 0.52, 0.06, 0.24, 0.42, 0, 0.65);
addTaperedChamferRing(mb, 0.52, 0.06, 0.42, 0.40, 0.08, 0.58, 0, 0.65);
addChamferedPrism(mb, 0.43, 0.08, 0.58, 0.68, 0, 0.70); // base torus molding
addTaperedChamferRing(mb, 0.42, 0.08, 0.68, 0.36, 0.09, 0.76, 0, 0.70);

// 2. Central gothic octagonal core shaft (z: 0.76 -> 4.30)
addChamferedPrism(mb, 0.34, 0.11, 0.76, 4.30, 0, 0.55);

// 4 engaged corner gothic colonnettes (cylindrical clusters catching dramatic torch specular)
const colOff = 0.27;
for (const sx of [-1, 1]) {
  for (const sy of [-1, 1]) {
    // Lower colonnette drum base
    addCylinder(mb, sx * colOff, sy * colOff, 0.68, 0.86, 0.115, 0.095, 10, 0, 1.0, 0.5);
    // Ribbed engaged shaft
    addCylinder(mb, sx * colOff, sy * colOff, 0.86, 4.18, 0.088, 0.084, 10, 0, 1.0, 2.2);
    // Colonnette capital collar
    addCylinder(mb, sx * colOff, sy * colOff, 4.18, 4.34, 0.088, 0.125, 10, 0, 1.0, 0.5);
  }
}

// 4 cardinal gothic keel ribs running the height of the shaft
const ribDist = 0.355;
for (const dir of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
  const rx = dir[0] * ribDist;
  const ry = dir[1] * ribDist;
  const wx = dir[0] !== 0 ? 0.055 : 0.048;
  const wy = dir[1] !== 0 ? 0.055 : 0.048;
  addBeveledBox(mb, rx - wx, rx + wx, ry - wy, ry + wy, 0.76, 4.30, 0.014, 0, 0.7);
}

// 3. Carved stone mid-shaft astragal bands (gothic banded piers)
for (const bz of [1.82, 3.08]) {
  addChamferedPrism(mb, 0.415, 0.08, bz - 0.06, bz + 0.06, 0, 0.72);
  addTaperedChamferRing(mb, 0.415, 0.08, bz + 0.06, 0.37, 0.09, bz + 0.11, 0, 0.72);
  addTaperedChamferRing(mb, 0.37, 0.09, bz - 0.11, 0.415, 0.08, bz - 0.06, 0, 0.72);
}

// 4. Three forged black-iron collar straps with proud visible protruding rivets
for (const iz of [1.14, 2.48, 3.82]) {
  addChamferedPrism(mb, 0.418, 0.085, iz - 0.055, iz + 0.055, 1, 1.4);
  // 8 iron rivets seated cleanly proud on the 4 flat cardinal collar faces (apothem = 0.418)
  for (const [nx, ny] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
    const tx = -ny, ty = nx;
    for (const off of [-0.16, 0.16]) {
      addRivet(mb, [nx * 0.419 + tx * off, ny * 0.419 + ty * off, iz], [nx, ny, 0], 0.025, 0.024, 1);
    }
  }
}

// 5. Flared gothic corbel capital (z: 4.30 -> 5.20)
addChamferedPrism(mb, 0.425, 0.075, 4.30, 4.44, 0, 0.7);    // necking ring
addTaperedChamferRing(mb, 0.39, 0.08, 4.44, 0.54, 0.045, 4.84, 0, 0.65); // bell flare

// 4 projecting diagonal corbel bracket fins supporting the capital corners
for (const sx of [-1, 1]) {
  for (const sy of [-1, 1]) {
    mb.addBeam([sx * 0.27, sy * 0.27, 4.34], [sx * 0.49, sy * 0.49, 4.88], 0.058, 0.075, 0, 0.8);
  }
}

// Forged iron crown strap just beneath the abacus
addChamferedPrism(mb, 0.535, 0.045, 4.82, 4.88, 1, 1.4);

// Stepped gothic abacus cap strictly topping at z = 5.20 m
addBeveledBox(mb, -0.57, 0.57, -0.57, 0.57, 4.88, 5.06, 0.022, 0, 0.65);
addBeveledBox(mb, -0.53, 0.53, -0.53, 0.53, 5.06, 5.20, 0.020, 0, 0.65);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [stoneMat, ironMat], outPath, true, 40);
