// Baku recipe: assets/showcase/dungeon/dungeon_portcullis.glb
// Massive gothic stone gateway frame with forged black-iron portcullis (~3.6 m wide x 4.4 m tall x 0.9 m deep, y = 0.0).
// Stepped chamfered stone jamb piers with alternating quoins, carved impost ledges, true pointed
// gothic arch voussoirs + keystone, upper parapet lintel, twin iron hoist pulley guides, and
// 7 vertical x 4 horizontal riveted iron portcullis bars with forged spike bottom teeth.

import {
  MeshBuilder, addBeveledBox, addCylinder, addOutwardQuad, addPointedArchVoussoirs,
  addRivet, addSolidBox, addSpike, buildPbrMaterial, finalizeDungeonAsset,
  makeDarkAshlarTextures, makeDarkCarvedStoneTextures, makeForgedBlackIronTextures,
  pointedArchZ, resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonPortcullis';
const OUT = 'assets/showcase/dungeon/dungeon_portcullis.glb';

await resetEmptyScene();
const ashlarTex = makeDarkAshlarTextures(96, 'dungeon_port_ashlar', { rows: 4, cols: 3, seed: 373, moss: 0.35 });
const carvedTex = makeDarkCarvedStoneTextures(96, 'dungeon_port_carved', { seed: 461, flutes: 4 });
const ironTex = makeForgedBlackIronTextures(64, 'dungeon_port_iron', 719);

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
  normalStrength: 1.15,
});

const mb = new MeshBuilder();
// Material 0: ashlar masonry, 1: carved stone arch/trim, 2: forged black iron portcullis.
// Width: x in [-1.80, 1.80] (3.60 m), Height: z in [0.00, 4.40] (4.40 m), Depth: y in [-0.45, 0.45] (0.90 m).

const openHalf = 1.06;
const zSpring = 2.48;
const archRise = 1.18;

// 1. Heavy stone jamb piers flanking the gateway opening
for (const side of [-1, 1]) {
  const x0 = side === -1 ? -1.80 : openHalf;
  const x1 = side === -1 ? -openHalf : 1.80;
  // Stepped chamfered plinth base at z = 0.0 (depth strictly [-0.45, 0.45])
  addBeveledBox(mb, x0, x1, -0.45, 0.45, 0.00, 0.34, 0.03, 1, 0.55);
  // Main ashlar jamb body
  addBeveledBox(mb, side === -1 ? -1.72 : openHalf, side === -1 ? -openHalf : 1.72, -0.38, 0.38, 0.34, zSpring - 0.14, 0.024, 0, 0.48);
  // Protruding alternating carved quoin blocks strictly below impost (z in [0.36, 2.33], zero overlap!)
  for (let k = 0; k < 5; k++) {
    const qz0 = 0.36 + k * 0.396;
    const qz1 = qz0 + 0.355; // top quoin ends at 2.30 < impost bottom 2.34!
    const qW = (k % 2 === 0 ? 0.34 : 0.24);
    const qx0 = side === -1 ? -1.78 : 1.78 - qW;
    const qx1 = side === -1 ? -1.78 + qW : 1.78;
    addSolidBox(mb, qx0, qx1, -0.415, 0.415, qz0, qz1, 1, 0.62);
  }
  // Carved impost springing capital ledge
  addBeveledBox(mb, side === -1 ? -1.78 : openHalf - 0.04, side === -1 ? -openHalf + 0.04 : 1.78, -0.44, 0.44, zSpring - 0.14, zSpring + 0.08, 0.022, 1, 0.60);
  // Upper spandrel pier blocks rising to lintel
  addBeveledBox(mb, side === -1 ? -1.74 : openHalf, side === -1 ? -openHalf : 1.74, -0.38, 0.38, zSpring + 0.08, 4.02, 0.024, 0, 0.48);
}

// 2. Solid spandrel infill above the pointed gothic arch with GUARANTEED downward-facing soffit!
const segs = 10;
for (let i = 0; i < segs; i++) {
  const x0 = -openHalf + (i / segs) * (2 * openHalf);
  const x1 = -openHalf + ((i + 1) / segs) * (2 * openHalf);
  const z0 = pointedArchZ(x0, openHalf, archRise, zSpring);
  const z1 = pointedArchZ(x1, openHalf, archRise, zSpring);
  const zTop = 4.02;
  const cx = (x0 + x1) * 0.5;
  addOutwardQuad(mb, [x0, -0.36, z0], [x1, -0.36, z1], [x1, -0.36, zTop], [x0, -0.36, zTop],
    [x0 * 0.45, z0 * 0.45], [x1 * 0.45, z1 * 0.45], [x1 * 0.45, zTop * 0.45], [x0 * 0.45, zTop * 0.45], 0, [cx, 0.5, (z0 + zTop) * 0.5]);
  addOutwardQuad(mb, [x1, 0.36, z1], [x0, 0.36, z0], [x0, 0.36, zTop], [x1, 0.36, zTop],
    [x1 * 0.45, z1 * 0.45], [x0 * 0.45, z0 * 0.45], [x0 * 0.45, zTop * 0.45], [x1 * 0.45, zTop * 0.45], 0, [cx, -0.5, (z0 + zTop) * 0.5]);
  // Arch soffit underside (offset 5 mm cleanly inside stone arch face -> zero coplanar overlap, strictly downward-facing!)
  addOutwardQuad(mb, [x0, 0.355, z0 + 0.005], [x1, 0.355, z1 + 0.005], [x1, -0.355, z1 + 0.005], [x0, -0.355, z0 + 0.005],
    [0, 0], [0.5, 0], [0.5, 0.6], [0, 0.6], 0, [cx, 0.0, zSpring + archRise + 1.0]);
}

// 3. Heavy pointed gothic arch voussoirs + raised keystone cleanly inside y in [-0.45, 0.45]
const buildArch = addPointedArchVoussoirs(mb, openHalf, archRise, -0.39, 0.39, 0.24, 8, 1, 0.62);
buildArch(zSpring);

// 4. Heavy molded upper parapet lintel strictly topping at z = 4.40 m
addBeveledBox(mb, -1.80, 1.80, -0.44, 0.44, 4.02, 4.22, 0.024, 1, 0.55);
addBeveledBox(mb, -1.80, 1.80, -0.45, 0.45, 4.22, 4.40, 0.022, 1, 0.55);

// 5. Recessed iron wall guide channels inside both jambs
for (const side of [-1, 1]) {
  const gx = side * (openHalf - 0.04);
  addSolidBox(mb, gx - 0.04, gx + 0.04, -0.10, -0.05, 0.00, zSpring + 0.2, 2, 1.4);
  addSolidBox(mb, gx - 0.04, gx + 0.04, 0.05, 0.10, 0.00, zSpring + 0.2, 2, 1.4);
}

// 6. Heavy forged black-iron portcullis gate (partially raised: spike tips hover dramatically at z = 0.32 m)
const barBottom = 0.54;
const crossHeights = [0.68, 1.38, 2.08, 2.74];
for (let k = -3; k <= 3; k++) {
  const bx = k * 0.295;
  const maxZ = pointedArchZ(bx, openHalf - 0.04, archRise - 0.02, zSpring) - 0.02;
  addSolidBox(mb, bx - 0.032, bx + 0.032, -0.032, 0.032, barBottom, maxZ, 2, 1.2);
  addSpike(mb, [bx, 0, barBottom], [0, 0, -1], 0.034, 0.22, 2);
}

// Horizontal forged iron crossbars spanning cleanly between jamb channels
for (const hz of crossHeights) {
  const maxX = hz <= zSpring ? openHalf - 0.01 : openHalf * (1.0 - (hz - zSpring) / (archRise * 1.15));
  addSolidBox(mb, -maxX, maxX, -0.048, 0.048, hz - 0.038, hz + 0.038, 2, 1.2);
  for (let k = -3; k <= 3; k++) {
    const bx = k * 0.295;
    if (Math.abs(bx) <= maxX - 0.05) {
      addSolidBox(mb, bx - 0.048, bx + 0.048, -0.056, 0.056, hz - 0.052, hz + 0.052, 2, 1.6);
      addRivet(mb, [bx, -0.056, hz], [0, -1, 0], 0.016, 0.013, 2);
      addRivet(mb, [bx, 0.056, hz], [0, 1, 0], 0.016, 0.013, 2);
    }
  }
}

// Twin forged chain-hoist pulley mounts mounted inside the upper arch front face (strictly <= 0.45 m)
for (const sx of [-0.52, 0.52]) {
  addSolidBox(mb, sx - 0.09, sx + 0.09, -0.44, -0.34, 3.80, 4.00, 2, 1.4);
  addCylinder(mb, sx, -0.42, 3.84, 3.92, 0.04, 0.04, 6, 2, 1.0, 1.0);
}

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [ashlarMat, carvedMat, ironMat], outPath, false);
