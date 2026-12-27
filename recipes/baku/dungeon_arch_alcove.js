// Baku recipe: assets/showcase/dungeon/dungeon_arch_alcove.glb
// Pointed gothic stone arch & recessed wall alcove bay (~4.2 m wide x 5.4 m tall x 1.6 m deep, y = 0.0).
// Designed to line back & side walls cleanly facing forward (+Z glTF = -Y Blender).
// Features heavy ashlar masonry back wall, flanking buttress piers, true pointed gothic lancet
// arch voussoirs + keystone, diagonal vaulted rib springing, recessed arched forged-iron grate,
// and stepped projecting gothic cornice.

import {
  MeshBuilder, addBeveledBox, addCylinder, addOutwardQuad, addPointedArchVoussoirs,
  addSolidBox, addSpike, buildPbrMaterial, finalizeDungeonAsset,
  makeDarkAshlarTextures, makeDarkCarvedStoneTextures, makeForgedBlackIronTextures,
  pointedArchZ, resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonArchAlcove';
const OUT = 'assets/showcase/dungeon/dungeon_arch_alcove.glb';

await resetEmptyScene();
const ashlarTex = makeDarkAshlarTextures(96, 'dungeon_alcove_ashlar', { rows: 5, cols: 3, seed: 311, moss: 0.42 });
const carvedTex = makeDarkCarvedStoneTextures(96, 'dungeon_alcove_carved', { seed: 433, flutes: 4 });
const ironTex = makeForgedBlackIronTextures(64, 'dungeon_alcove_iron', 641);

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
  normalStrength: 1.1,
});

const mb = new MeshBuilder();
// Material 0: ashlar wall, Material 1: carved stone arch/piers/ribs, Material 2: forged iron grate.
// Width: x in [-2.10, 2.10] (4.20 m), Height: z in [0.00, 5.40] (5.40 m), Depth: y in [-0.80, 0.80] (1.60 m).
// Open front faces -Y (glTF +Z).

// 1. Heavy ashlar back wall slab (inset slightly from ±2.10 so buttress piers never z-fight!)
addBeveledBox(mb, -2.092, 2.092, 0.36, 0.794, 0.00, 5.10, 0.024, 0, 0.42);

// Side return wall cheeks enclosing the deep alcove bay cleanly (inset 6 mm from outer pier faces)
addBeveledBox(mb, -2.088, -1.32, -0.35, 0.366, 0.00, 5.10, 0.02, 0, 0.45);
addBeveledBox(mb, 1.32, 2.088, -0.35, 0.366, 0.00, 5.10, 0.02, 0, 0.45);

// Upper spandrel wall masonry above the pointed arch with GUARANTEED downward-facing soffit!
const archHalfSpan = 1.24;
const archRise = 1.72;
const zSpring = 2.68;
const wallSegs = 12;
for (let i = 0; i < wallSegs; i++) {
  const x0 = -archHalfSpan + (i / wallSegs) * (2 * archHalfSpan);
  const x1 = -archHalfSpan + ((i + 1) / wallSegs) * (2 * archHalfSpan);
  const z0 = pointedArchZ(x0, archHalfSpan, archRise, zSpring);
  const z1 = pointedArchZ(x1, archHalfSpan, archRise, zSpring);
  const zTop = 5.10;
  // Front (-Y = -0.35) spandrel face (faces strictly -Y forward)
  addOutwardQuad(mb, [x0, -0.35, z0], [x1, -0.35, z1], [x1, -0.35, zTop], [x0, -0.35, zTop],
    [x0 * 0.42, z0 * 0.42], [x1 * 0.42, z1 * 0.42], [x1 * 0.42, zTop * 0.42], [x0 * 0.42, zTop * 0.42], 0,
    [(x0 + x1) * 0.5, 0.5, (z0 + zTop) * 0.5]);
  // Arch soffit underside (faces strictly DOWNWARD into the alcove opening!)
  addOutwardQuad(mb, [x0, 0.36, z0], [x1, 0.36, z1], [x1, -0.35, z1], [x0, -0.35, z0],
    [0, 0], [0.5, 0], [0.5, 0.5], [0, 0.5], 0,
    [(x0 + x1) * 0.5, 0.0, zSpring + archRise + 1.0]);
}

// 2. Massive stepped flanking gothic buttress piers (protruding forward to y = -0.795)
for (const side of [-1, 1]) {
  const px0 = side === -1 ? -2.10 : 1.26;
  const px1 = side === -1 ? -1.26 : 2.10;
  // Stepped plinth base
  addBeveledBox(mb, px0, px1, -0.795, 0.42, 0.00, 0.46, 0.03, 1, 0.55);
  // Lower tapered buttress body
  addBeveledBox(mb, side === -1 ? -2.02 : 1.30, side === -1 ? -1.30 : 2.02, -0.68, 0.40, 0.46, 2.52, 0.028, 1, 0.52);
  // Mid drip-cap stone ledge
  addBeveledBox(mb, px0, px1, -0.76, 0.42, 2.52, 2.74, 0.025, 1, 0.6);
  // Upper buttress pier rising to vault cornice
  addBeveledBox(mb, side === -1 ? -1.96 : 1.32, side === -1 ? -1.32 : 1.96, -0.60, 0.40, 2.74, 5.10, 0.025, 1, 0.52);

  // Inner engaged gothic jamb shaft supporting the pointed arch springing
  const jx = side * 1.28;
  addCylinder(mb, jx, -0.36, 0.46, zSpring, 0.11, 0.105, 10, 1, 1.0, 2.0);
  addBeveledBox(mb, jx - 0.15, jx + 0.15, -0.51, -0.21, zSpring - 0.10, zSpring + 0.08, 0.02, 1, 0.7);

  // Diagonal vaulted rib springing projecting outward from corbel up to cornice corner
  const corbX = side * 1.54;
  addBeveledBox(mb, corbX - 0.16, corbX + 0.16, -0.78, -0.50, 3.05, 3.26, 0.02, 1, 0.7);
  mb.addBeam([corbX, -0.68, 3.26], [side * 1.92, -0.76, 5.12], 0.085, 0.085, 1, 0.75);
  mb.addBeam([corbX, -0.66, 3.26], [side * 0.62, -0.58, 5.12], 0.072, 0.072, 1, 0.75);

  // Forged iron wall mooring ring plate mounted on lower pier face
  addSolidBox(mb, side * 1.66 - 0.09, side * 1.66 + 0.09, -0.71, -0.67, 1.48, 1.68, 2, 1.4);
  addCylinder(mb, side * 1.66, -0.74, 1.54, 1.60, 0.04, 0.04, 6, 2, 1.0, 1.0);
}

// 3. Raised stone alcove threshold sill bench at floor level
addBeveledBox(mb, -1.32, 1.32, -0.38, 0.38, 0.00, 0.24, 0.025, 1, 0.6);

// 4. True pointed gothic lancet arch voussoirs + inner molding rib
const buildOuterArch = addPointedArchVoussoirs(mb, archHalfSpan, archRise, -0.54, -0.22, 0.28, 9, 1, 0.65);
buildOuterArch(zSpring);

const buildInnerArch = addPointedArchVoussoirs(mb, archHalfSpan - 0.14, archRise - 0.18, -0.34, -0.10, 0.16, 8, 1, 0.7);
buildInnerArch(zSpring);

// 5. Recessed arched forged-iron wall grate inside the alcove (y = 0.06)
const grateY = 0.06;
// Vertical wrought iron bars terminating cleanly inside the pointed arch curve
for (let k = -4; k <= 4; k++) {
  const bx = k * 0.24;
  const maxZ = pointedArchZ(bx, archHalfSpan - 0.12, archRise - 0.16, zSpring) - 0.06;
  addCylinder(mb, bx, grateY, 0.24, maxZ, 0.024, 0.024, 6, 2, 1.0, 2.0);
}
// Horizontal forged iron crossbars with decorative spikes
for (const hz of [0.95, 1.85, 2.68]) {
  addSolidBox(mb, -1.18, 1.18, grateY - 0.035, grateY + 0.035, hz - 0.032, hz + 0.032, 2, 1.2);
}
// Gothic ornamental spearhead spikes lining the lower crossbar for unmistakable silhouette
for (let k = -4; k <= 4; k++) {
  if (Math.abs(k) % 2 === 1) {
    addSpike(mb, [k * 0.24, grateY - 0.035, 2.68], [0, -0.25, 0.97], 0.032, 0.16, 2);
  }
}

// 6. Stepped projecting gothic crown cornice reaching strictly z = 5.40 m, depth strictly [-0.80, 0.80]
addBeveledBox(mb, -2.094, 2.094, -0.78, 0.798, 5.10, 5.26, 0.025, 1, 0.55);
addBeveledBox(mb, -2.10, 2.10, -0.80, 0.80, 5.26, 5.40, 0.022, 1, 0.55);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [ashlarMat, carvedMat, ironMat], outPath, false);
