// Baku recipe: assets/showcase/dungeon/dungeon_door.glb
// Heavy arched medieval oak-and-iron dungeon door (strictly 2.10 m x 3.00 m x 0.35 m, y = 0.0).
// Features solid dark oak arch backing core (zero see-through slits!), beveled vertical oak planks
// with vertical woodgrain UVs, dark stone arch casing with zero coplanar overlap, forged iron
// spearhead hinge straps, rivets, barrel hinges, keyhole escutcheon, and twin ring knockers.

import {
  MeshBuilder, addBeveledBox, addCylinder, addOutwardQuad, addPointedArchVoussoirs,
  addRivet, addSolidBox, addSpike, addTubePath, addVerticalGrainBox, buildPbrMaterial,
  finalizeDungeonAsset, makeDarkCarvedStoneTextures, makeDarkOakTextures,
  makeForgedBlackIronTextures, pointedArchZ, resetEmptyScene,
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
  normalStrength: 0.9,
});

const stoneMat = buildPbrMaterial({
  name: 'dungeon_stone_carved',
  albedoImg: stoneTex.albedoImg,
  ormImg: stoneTex.ormImg,
  normalImg: stoneTex.normalImg,
  normalStrength: 1.15,
});

const mb = new MeshBuilder();
// Bounds strictly: x in [-1.05, 1.05] (2.10 m), z in [0.00, 3.00] (3.00 m), y in [-0.175, 0.175] (0.35 m).

const openHalf = 0.78;
const zSpring = 1.96;
const archRise = 0.74; // apex at 2.70; keystone adds blockThick(0.24)+0.04 -> strictly 2.98..3.00 m!

// 1. Stone threshold sill (inset slightly to ±0.170) & flanking jamb surround casing (±0.166)
addBeveledBox(mb, -1.05, 1.05, -0.170, 0.170, 0.00, 0.08, 0.016, 2, 0.7);
for (const side of [-1, 1]) {
  const x0 = side === -1 ? -1.05 : openHalf;
  const x1 = side === -1 ? -openHalf : 1.05;
  addBeveledBox(mb, x0, x1, -0.166, 0.166, 0.08, zSpring - 0.08, 0.018, 2, 0.65);
  // Impost cap ledge proud cleanly at ±0.175 (zero coplanar overlap with jambs!)
  addBeveledBox(mb, x0 - 0.00, x1 + 0.00, -0.175, 0.175, zSpring - 0.08, zSpring + 0.04, 0.015, 2, 0.7);
}
// Pointed stone arch surround + keystone cleanly within y in [-0.175, 0.175] and z <= 2.98 m
const buildArch = addPointedArchVoussoirs(mb, openHalf, archRise, -0.145, 0.145, 0.24, 7, 2, 0.7);
buildArch(zSpring);

// 2. Watertight solid dark oak backing slab extending 5.5 cm outward INTO the stone jambs & arch
//    surround (16 segments + closed edge rim faces) -> zero crescent gaps at ANY pitch angle!
const backSegs = 16;
const backY = 0.056;
const backHalf = openHalf + 0.055;
const backRise = archRise + 0.055;
for (let i = 0; i < backSegs; i++) {
  const x0 = -backHalf + (i / backSegs) * (2 * backHalf);
  const x1 = -backHalf + ((i + 1) / backSegs) * (2 * backHalf);
  const z0 = pointedArchZ(x0, backHalf, backRise, zSpring);
  const z1 = pointedArchZ(x1, backHalf, backRise, zSpring);
  const midC = [(x0 + x1) * 0.5, 0, 1.0];
  // Front & back vertical slab faces
  addOutwardQuad(mb, [x0, -backY, 0.08], [x1, -backY, 0.08], [x1, -backY, z1], [x0, -backY, z0],
    [0, x0 * 0.8], [0, x1 * 0.8], [z1 * 0.8, x1 * 0.8], [z0 * 0.8, x0 * 0.8], 0, midC);
  addOutwardQuad(mb, [x1, backY, 0.08], [x0, backY, 0.08], [x0, backY, z0], [x1, backY, z1],
    [0, x1 * 0.8], [0, x0 * 0.8], [z0 * 0.8, x0 * 0.8], [z1 * 0.8, x1 * 0.8], 0, midC);
  // Top arch edge cap closing the slab watertight
  addOutwardQuad(mb, [x0, -backY, z0], [x1, -backY, z1], [x1, backY, z1], [x0, backY, z0],
    [0, 0], [0.2, 0], [0.2, 0.2], [0, 0.2], 0, midC);
  // Bottom edge cap closing the slab watertight
  addOutwardQuad(mb, [x1, -backY, 0.08], [x0, -backY, 0.08], [x0, backY, 0.08], [x1, backY, 0.08],
    [0, 0], [0.2, 0], [0.2, 0.2], [0, 0.2], 0, midC);
}
// Left & right side edge caps closing the backing slab watertight
addOutwardQuad(mb, [-backHalf, backY, 0.08], [-backHalf, -backY, 0.08], [-backHalf, -backY, zSpring], [-backHalf, backY, zSpring],
  [0, 0], [0.2, 0], [0.2, 1.0], [0, 1.0], 0, [0, 0, 1.0]);
addOutwardQuad(mb, [backHalf, -backY, 0.08], [backHalf, backY, 0.08], [backHalf, backY, zSpring], [backHalf, -backY, zSpring],
  [0, 0], [0.2, 0], [0.2, 1.0], [0, 1.0], 0, [0, 0, 1.0]);

// 3. Arched double dark oak door leaves built from vertical planks with VERTICAL woodgrain UVs!
const numPlanks = 8;
const plankW = (openHalf * 2.0) / numPlanks;
for (let i = 0; i < numPlanks; i++) {
  const px0 = -openHalf + i * plankW + 0.006;
  const px1 = -openHalf + (i + 1) * plankW - 0.006;
  const cx = (px0 + px1) * 0.5;
  const topZ = Math.min(
    pointedArchZ(px0, openHalf - 0.005, archRise - 0.005, zSpring),
    pointedArchZ(px1, openHalf - 0.005, archRise - 0.005, zSpring),
  );
  addVerticalGrainBox(mb, px0, px1, -0.075, 0.075, 0.08, Math.max(topZ, 0.12), 0, 0.85);
}

// 4. Forged iron central overlapping astragal bar & barrel hinges
addSolidBox(mb, -0.028, 0.028, -0.095, 0.095, 0.08, zSpring + archRise - 0.03, 1, 1.4);
for (const side of [-1, 1]) {
  const hx = side * (openHalf - 0.015);
  for (const hz of [0.46, 1.18, 1.84]) {
    addCylinder(mb, hx, -0.090, hz - 0.065, hz + 0.065, 0.024, 0.024, 6, 1, 1.0, 1.0);
    addCylinder(mb, hx, 0.090, hz - 0.065, hz + 0.065, 0.024, 0.024, 6, 1, 1.0, 1.0);
  }
}

// 5. Three heavy forged iron hinge straps per leaf with spearhead tips & raised rivets (front & back)
for (const sy of [-1, 1]) {
  const fy = sy * 0.088;
  for (const side of [-1, 1]) {
    for (const hz of [0.46, 1.18, 1.84]) {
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

  // Twin forged iron ring knockers seated cleanly inside ±0.175 m depth
  for (const side of [-1, 1]) {
    const kx = side * 0.26;
    const kz = 1.42;
    addCylinder(mb, kx, fy + sy * 0.010, kz - 0.052, kz + 0.052, 0.048, 0.048, 8, 1, 1.2, 0.5);
    const ringPts = [];
    for (let i = 0; i < 9; i++) {
      const a = (i / 9) * Math.PI * 2;
      ringPts.push([kx + Math.cos(a) * 0.082, fy + sy * 0.036, kz - 0.082 + Math.sin(a) * 0.082]);
    }
    addTubePath(mb, ringPts, 0.015, 4, 1, 1.6, true, false);
  }
}

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [oakMat, ironMat, stoneMat], outPath, false);
