// Baku recipe: assets/showcase/dungeon/dungeon_altar.glb
// Hero sanctuary rune altar (~2.6 m wide x 2.35 m tall x 2.0 m deep, resting cleanly at y = 0.0).
// Stepped gothic weathered stone dais, carved altar pedestal with forged iron straps & corner rivets,
// haunting cyan/violet glowing arcane runic sigil tablets + top ritual seal (emissiveStrength: 6.5),
// four gothic stone-and-iron corner obelisk finials, floating forged-iron astrolabe cradle ring,
// and sculpted faceted hovering arcane relic crystal + orbiting shards (emissiveStrength: 8.0 + clearcoat + transmission).

import {
  MeshBuilder, addBeveledBox, addChamferedPrism, addCylinder, addRivet,
  addSolidBox, addSpike, addTubePath, applyClearcoat, applyTransmission, buildPbrMaterial,
  finalizeDungeonAsset, makeArcaneCrystalTextures, makeArcaneGlyphStripTextures,
  makeArcaneRuneTextures, makeDarkCarvedStoneTextures, makeForgedBlackIronTextures,
  resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonAltar';
const OUT = 'assets/showcase/dungeon/dungeon_altar.glb';

await resetEmptyScene();
const stoneTex = makeDarkCarvedStoneTextures(96, 'dungeon_altar_stone', { seed: 499, flutes: 6 });
const ironTex = makeForgedBlackIronTextures(64, 'dungeon_altar_iron', 697);
const runeTex = makeArcaneRuneTextures(128, 'dungeon_altar_runes');
const stripTex = makeArcaneGlyphStripTextures(128, 32, 'dungeon_altar_strip');
const crystalTex = makeArcaneCrystalTextures(64, 'dungeon_altar_crystal');

const stoneMat = buildPbrMaterial({
  name: 'dungeon_stone_carved',
  albedoImg: stoneTex.albedoImg,
  ormImg: stoneTex.ormImg,
  normalImg: stoneTex.normalImg,
  normalStrength: 1.25,
});

const ironMat = buildPbrMaterial({
  name: 'dungeon_iron_forged',
  albedoImg: ironTex.albedoImg,
  ormImg: ironTex.ormImg,
  normalImg: ironTex.normalImg,
  normalStrength: 1.1,
});

const runeMat = buildPbrMaterial({
  name: 'dungeon_runes_arcane',
  albedoImg: runeTex.albedoImg,
  ormImg: runeTex.ormImg,
  normalImg: runeTex.normalImg,
  normalStrength: 1.25,
  emissiveImg: runeTex.emissiveImg,
  emissiveStrength: 5.2,
  extension: 'CLIP',
});

const stripMat = buildPbrMaterial({
  name: 'dungeon_runes_strip',
  albedoImg: stripTex.albedoImg,
  ormImg: stripTex.ormImg,
  normalImg: stripTex.normalImg,
  normalStrength: 1.15,
  emissiveImg: stripTex.emissiveImg,
  emissiveStrength: 4.8,
  extension: 'REPEAT',
});

const crystalMat = buildPbrMaterial({
  name: 'dungeon_relic_crystal',
  albedoImg: crystalTex.albedoImg,
  ormImg: crystalTex.ormImg,
  normalImg: crystalTex.normalImg,
  normalStrength: 0.75,
  emissiveImg: crystalTex.emissiveImg,
  emissiveStrength: 5.2,
});
applyClearcoat(crystalMat, 0.90, 0.04);
applyTransmission(crystalMat, 0.35, 1.65);

const mb = new MeshBuilder();
// Material 0: carved gothic stone, 1: forged black iron, 2: glowing arcane rune sigil, 3: arcane crystal.
// Footprint: x in [-1.30, 1.30] (2.60 m), y in [-1.00, 1.00] (2.00 m), height z in [0.00, 2.35] (2.35 m).

// 1. Two-tier stepped gothic stone dais (base resting strictly at z = 0.0)
addBeveledBox(mb, -1.30, 1.30, -1.00, 1.00, 0.00, 0.18, 0.03, 0, 0.55);
addBeveledBox(mb, -1.02, 1.02, -0.76, 0.76, 0.18, 0.36, 0.025, 0, 0.58);

// 2. Carved gothic altar body slab (x in [-0.78, 0.78], y in [-0.46, 0.46], z in [0.36, 1.12])
addBeveledBox(mb, -0.82, 0.82, -0.50, 0.50, 0.36, 0.48, 0.022, 0, 0.65);
addBeveledBox(mb, -0.72, 0.72, -0.42, 0.42, 0.48, 1.04, 0.020, 0, 0.62);

// Projecting carved corner pilasters + forged iron corner straps & rivets
for (const sx of [-1, 1]) {
  for (const sy of [-1, 1]) {
    const cx = sx * 0.68, cy = sy * 0.38;
    addBeveledBox(mb, cx - 0.10, cx + 0.10, cy - 0.10, cy + 0.10, 0.44, 1.08, 0.018, 0, 0.7);
    // Forged iron corner bracket strap
    addSolidBox(mb, cx - 0.112, cx + 0.112, cy - 0.112, cy + 0.112, 0.72, 0.80, 1, 1.4);
    addRivet(mb, [cx + sx * 0.112, cy, 0.76], [sx, 0, 0], 0.018, 0.014, 1);
    addRivet(mb, [cx, cy + sy * 0.112, 0.76], [0, sy, 0], 0.018, 0.014, 1);
  }
}

// 3. Recessed glowing arcane runic sigil tablets (exact 1:1 circular seals + clean rune glyph strips!)
// Front (-Y): 1:1 center seal (0.48 x 0.48 m) flanked by vertical elder glyph panels
mb.addQuad([-0.24, -0.428, 0.52], [0.24, -0.428, 0.52], [0.24, -0.428, 1.00], [-0.24, -0.428, 1.00],
  [0, 0], [1, 0], [1, 1], [0, 1], 2);
mb.addQuad([-0.46, -0.428, 0.52], [-0.25, -0.428, 0.52], [-0.25, -0.428, 1.00], [-0.46, -0.428, 1.00],
  [0, 0], [0, 1], [1, 1], [1, 0], 4);
mb.addQuad([0.25, -0.428, 0.52], [0.46, -0.428, 0.52], [0.46, -0.428, 1.00], [0.25, -0.428, 1.00],
  [0, 0], [0, 1], [1, 1], [1, 0], 4);

// Back (+Y): 1:1 center seal flanked by vertical elder glyph panels
mb.addQuad([0.24, 0.428, 0.52], [-0.24, 0.428, 0.52], [-0.24, 0.428, 1.00], [0.24, 0.428, 1.00],
  [0, 0], [1, 0], [1, 1], [0, 1], 2);
mb.addQuad([0.46, 0.428, 0.52], [0.25, 0.428, 0.52], [0.25, 0.428, 1.00], [0.46, 0.428, 1.00],
  [0, 0], [0, 1], [1, 1], [1, 0], 4);
mb.addQuad([-0.25, 0.428, 0.52], [-0.46, 0.428, 0.52], [-0.46, 0.428, 1.00], [-0.25, 0.428, 1.00],
  [0, 0], [0, 1], [1, 1], [1, 0], 4);

// Left (-X) & Right (+X) exact 1:1 square rune side panels (0.44 x 0.44 m)
mb.addQuad([-0.728, 0.22, 0.54], [-0.728, -0.22, 0.54], [-0.728, -0.22, 0.98], [-0.728, 0.22, 0.98],
  [0, 0], [1, 0], [1, 1], [0, 1], 2);
mb.addQuad([0.728, -0.22, 0.54], [0.728, 0.22, 0.54], [0.728, 0.22, 0.98], [0.728, -0.22, 0.98],
  [0, 0], [1, 0], [1, 1], [0, 1], 2);

// Forged iron gothic frames around the front & back rune panels
for (const sy of [-1, 1]) {
  const fy = sy * 0.436;
  addSolidBox(mb, -0.49, 0.49, fy - 0.015, fy + 0.015, 0.50, 0.535, 1, 1.4);
  addSolidBox(mb, -0.49, 0.49, fy - 0.015, fy + 0.015, 0.985, 1.02, 1, 1.4);
  addSolidBox(mb, -0.49, -0.455, fy - 0.015, fy + 0.015, 0.50, 1.02, 1, 1.4);
  addSolidBox(mb, 0.455, 0.49, fy - 0.015, fy + 0.015, 0.50, 1.02, 1, 1.4);
}

// 4. Overhanging carved gothic altar mensa (tabletop) + top glowing ritual seal disc
addBeveledBox(mb, -0.84, 0.84, -0.52, 0.52, 1.04, 1.14, 0.022, 0, 0.62);
addBeveledBox(mb, -0.94, 0.94, -0.58, 0.58, 1.14, 1.28, 0.026, 0, 0.58);

// Glowing flat arcane ritual circle inlaid flush on top of mensa at z = 1.284 m (1:1 aspect)
mb.addQuad([-0.46, -0.46, 1.284], [0.46, -0.46, 1.284], [0.46, 0.46, 1.284], [-0.46, 0.46, 1.284],
  [0, 0], [1, 0], [1, 1], [0, 1], 2);

// Clean horizontal elder-rune glyph strip inlay along front & back mensa cornice (Material 4)
mb.addQuad([-0.82, -0.584, 1.185], [0.82, -0.584, 1.185], [0.82, -0.584, 1.235], [-0.82, -0.584, 1.235],
  [0, 0], [1.5, 0], [1.5, 1], [0, 1], 4);
mb.addQuad([0.82, 0.584, 1.185], [-0.82, 0.584, 1.185], [-0.82, 0.584, 1.235], [0.82, 0.584, 1.235],
  [0, 0], [1.5, 0], [1.5, 1], [0, 1], 4);

// 5. Four corner gothic stone & forged-iron obelisk finials rising around the altar top
for (const sx of [-1, 1]) {
  for (const sy of [-1, 1]) {
    const fx = sx * 0.78, fy = sy * 0.45;
    addChamferedPrism(mb, 0.095, 0.022, 1.28, 1.48, 0, 0.9, fx, fy);
    addChamferedPrism(mb, 0.105, 0.020, 1.48, 1.54, 1, 1.4, fx, fy);
    addSpike(mb, [fx, fy, 1.54], [0, 0, 1], 0.088, 0.30, 0);
    addSpike(mb, [fx, fy, 1.80], [0, 0, 1], 0.028, 0.14, 1);
  }
}

// 6. Central stepped forged-iron reliquary cradle ring on top of altar
addCylinder(mb, 0, 0, 1.28, 1.38, 0.24, 0.16, 10, 1, 2.0, 0.5);
// 4 curved iron cradle prongs reaching upward toward the hovering crystal
for (let i = 0; i < 4; i++) {
  const a = (i / 4) * Math.PI * 2 + Math.PI / 4;
  const ca = Math.cos(a), sa = Math.sin(a);
  addTubePath(mb, [
    [ca * 0.17, sa * 0.17, 1.34],
    [ca * 0.27, sa * 0.27, 1.48],
    [ca * 0.23, sa * 0.23, 1.62],
  ], [0.020, 0.016, 0.010], 5, 1, 1.6, false, true);
}

// 7. Hovering sculpted faceted arcane relic crystal (Material 3, emissiveStrength: 8.0)
// Double-terminated 6-sided gothic relic crystal hovering cleanly at z = 1.50..2.35 m
function addCrystalShard(cx, cy, cz, radius, halfH, sides, tiltX, tiltY, mat = 3) {
  const rot = (x, y, z) => {
    // Rotate around X then Y
    const y1 = y * Math.cos(tiltX) - z * Math.sin(tiltX);
    const z1 = y * Math.sin(tiltX) + z * Math.cos(tiltX);
    const x2 = x * Math.cos(tiltY) + z1 * Math.sin(tiltY);
    const z2 = -x * Math.sin(tiltY) + z1 * Math.cos(tiltY);
    return [cx + x2, cy + y1, cz + z2];
  };
  const top = rot(0, 0, halfH);
  const bot = rot(0, 0, -halfH);
  const rHi = [];
  const rLo = [];
  for (let i = 0; i < sides; i++) {
    const a = (i / sides) * Math.PI * 2;
    const w = 1.0 + ((i % 2 === 0) ? 0.08 : -0.06);
    rHi.push(rot(Math.cos(a) * radius * w, Math.sin(a) * radius * w, halfH * 0.28));
    rLo.push(rot(Math.cos(a) * radius * 0.90 * w, Math.sin(a) * radius * 0.90 * w, -halfH * 0.28));
  }
  for (let i = 0; i < sides; i++) {
    const j = (i + 1) % sides;
    const u0 = i / sides, u1 = (i + 1) / sides;
    mb.addTri(rHi[i], rHi[j], top, [u0, 0.72], [u1, 0.72], [(u0 + u1) * 0.5, 1.0], mat);
    mb.addQuad(rLo[i], rLo[j], rHi[j], rHi[i], [u0, 0.28], [u1, 0.28], [u1, 0.72], [u0, 0.72], mat);
    mb.addTri(rLo[j], rLo[i], bot, [u1, 0.28], [u0, 0.28], [(u0 + u1) * 0.5, 0.0], mat);
  }
}

addCrystalShard(0, 0, 1.925, 0.165, 0.425, 6, 0.06, -0.04, 3); // peaks strictly at z = 2.35 m!
// Twin tiny orbiting shards flanking the main arcane crystal
addCrystalShard(0.32, -0.08, 1.96, 0.045, 0.14, 5, 0.35, 0.28, 3);
addCrystalShard(-0.30, 0.10, 1.84, 0.042, 0.13, 5, -0.32, -0.25, 3);

// Tilted floating forged-iron astrolabe halo ring encircling the hovering crystal
const haloPts = [];
for (let i = 0; i < 20; i++) {
  const a = (i / 20) * Math.PI * 2;
  const hx = Math.cos(a) * 0.30;
  const hy = Math.sin(a) * 0.30;
  const hz = Math.sin(a) * 0.11;
  haloPts.push([hx, hy * 0.92, 1.92 + hz]);
}
addTubePath(mb, haloPts, 0.012, 4, 1, 2.0, true, false);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [stoneMat, ironMat, runeMat, crystalMat, stripMat], outPath, false);
