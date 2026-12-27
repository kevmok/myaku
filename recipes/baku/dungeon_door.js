// Baku recipe: assets/showcase/dungeon/dungeon_door.glb
// Heavy arched medieval oak-and-iron dungeon door (~2.1 m wide x 3.0 m tall x 0.35 m deep, y = 0.0).
// Features beveled dark stone outer arched door casing, double weathered dark oak leaves with
// physical vertical plank seams, forged black-iron arched perimeter trim, 3 horizontal riveted
// spearhead hinge straps per leaf, heavy cylindrical barrel hinges, central iron astragal &
// keyhole escutcheon, and twin hanging forged-iron ring knockers!

import {
  MeshBuilder, addBeveledBox, addCylinder, addPointedArchVoussoirs,
  addRivet, addSolidBox, addSpike, addTubePath, buildPbrMaterial, finalizeDungeonAsset,
  makeDarkCarvedStoneTextures, makeDarkOakTextures, makeForgedBlackIronTextures,
  pointedArchZ, resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonDoor';
const OUT = 'assets/showcase/dungeon/dungeon_door.glb';

await resetEmptyScene();
const oakTex = makeDarkOakTextures(96, 'dungeon_door_oak', 839);
const ironTex = makeForgedBlackIronTextures(64, 'dungeon_door_iron', 733);
const stoneTex = makeDarkCarvedStoneTextures(96, 'dungeon_door_stone', { seed: 487, flutes: 3 });

const oakMat = buildPbrMaterial({
  name: 'dungeon_wood_dark',
  albedoImg: oakTex.albedoImg,
  ormImg: oakTex.ormImg,
  normalImg: oakTex.normalImg,
  normalStrength: 1.25,
});

const ironMat = buildPbrMaterial({
  name: 'dungeon_iron_forged',
  albedoImg: ironTex.albedoImg,
  ormImg: ironTex.ormImg,
  normalImg: ironTex.normalImg,
  normalStrength: 1.15,
});

const stoneMat = buildPbrMaterial({
  name: 'dungeon_stone_carved',
  albedoImg: stoneTex.albedoImg,
  ormImg: stoneTex.ormImg,
  normalImg: stoneTex.normalImg,
  normalStrength: 1.2,
});

const mb = new MeshBuilder();
// Material 0: dark weathered oak, 1: forged black iron, 2: carved stone door casing.
// Width: x in [-1.05, 1.05] (2.10 m), Height: z in [0.00, 3.00] (3.00 m), Depth: y in [-0.175, 0.175] (0.35 m).

const openHalf = 0.78;
const zSpring = 1.98;
const archRise = 0.74;

// 1. Stone threshold sill & flanking jamb surround casing
addBeveledBox(mb, -1.05, 1.05, -0.175, 0.175, 0.00, 0.08, 0.018, 2, 0.7);
for (const side of [-1, 1]) {
  const x0 = side === -1 ? -1.05 : openHalf;
  const x1 = side === -1 ? -openHalf : 1.05;
  addBeveledBox(mb, x0, x1, -0.175, 0.175, 0.08, zSpring, 0.02, 2, 0.65);
  // Impost cap ledge
  addBeveledBox(mb, x0 - 0.02, x1 + 0.02, -0.175, 0.175, zSpring - 0.08, zSpring + 0.04, 0.015, 2, 0.7);
}
// Pointed stone arch surround + keystone capping at z = 3.00 m
const buildArch = addPointedArchVoussoirs(mb, openHalf, archRise, -0.155, 0.155, 0.24, 7, 2, 0.7);
buildArch(zSpring);

// 2. Arched double dark oak door leaves built from individual vertical planks
const numPlanks = 8;
const plankW = (openHalf * 2.0) / numPlanks;
for (let i = 0; i < numPlanks; i++) {
  const px0 = -openHalf + i * plankW + 0.006;
  const px1 = -openHalf + (i + 1) * plankW - 0.006;
  const cx = (px0 + px1) * 0.5;
  const topZ = pointedArchZ(cx, openHalf - 0.01, archRise - 0.01, zSpring);
  addSolidBox(mb, px0, px1, -0.075, 0.075, 0.08, topZ, 0, 0.85);
}

// 3. Forged iron central overlapping astragal bar & barrel hinges
addSolidBox(mb, -0.028, 0.028, -0.095, 0.095, 0.08, zSpring + archRise - 0.03, 1, 1.4);
for (const side of [-1, 1]) {
  const hx = side * (openHalf - 0.015);
  for (const hz of [0.46, 1.18, 1.86]) {
    addCylinder(mb, hx, -0.088, hz - 0.065, hz + 0.065, 0.024, 0.024, 6, 1, 1.0, 1.0);
    addCylinder(mb, hx, 0.088, hz - 0.065, hz + 0.065, 0.024, 0.024, 6, 1, 1.0, 1.0);
  }
}

// 4. Three heavy forged iron hinge straps per leaf with spearhead tips & raised rivets (front & back)
for (const sy of [-1, 1]) {
  const fy = sy * 0.086;
  for (const side of [-1, 1]) {
    for (const hz of [0.46, 1.18, 1.86]) {
      const sx0 = side === -1 ? -openHalf : 0.14;
      const sx1 = side === -1 ? -0.14 : openHalf;
      addSolidBox(mb, sx0, sx1, fy - 0.014, fy + 0.014, hz - 0.038, hz + 0.038, 1, 1.5);
      addSpike(mb, [side === -1 ? -0.14 : 0.14, fy, hz], [-side, 0, 0], 0.042, 0.09, 1);
      for (const frac of [0.22, 0.56, 0.88]) {
        const rx = side === -1 ? -openHalf + frac * (openHalf - 0.14) : openHalf - frac * (openHalf - 0.14);
        addRivet(mb, [rx, fy + sy * 0.014, hz], [0, sy, 0], 0.017, 0.013, 1);
      }
    }
  }
  addSolidBox(mb, 0.08, 0.22, fy - 0.016, fy + 0.016, 1.24, 1.48, 1, 1.5);
  addRivet(mb, [0.15, fy + sy * 0.016, 1.44], [0, sy, 0], 0.014, 0.010, 1);
  addRivet(mb, [0.15, fy + sy * 0.016, 1.28], [0, sy, 0], 0.014, 0.010, 1);

  // Twin forged iron ring knockers hanging from shield bosses
  for (const side of [-1, 1]) {
    const kx = side * 0.26;
    const kz = 1.42;
    addCylinder(mb, kx, fy + sy * 0.01, kz - 0.055, kz + 0.055, 0.052, 0.052, 8, 1, 1.2, 0.5);
    const ringPts = [];
    for (let i = 0; i < 9; i++) {
      const a = (i / 9) * Math.PI * 2;
      ringPts.push([kx + Math.cos(a) * 0.085, fy + sy * 0.036, kz - 0.085 + Math.sin(a) * 0.085]);
    }
    addTubePath(mb, ringPts, 0.016, 4, 1, 1.6, true, false);
  }
}

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [oakMat, ironMat, stoneMat], outPath, false);
