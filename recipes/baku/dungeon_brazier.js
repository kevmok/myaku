// Baku recipe: assets/showcase/dungeon/dungeon_brazier.glb
// Iconic Diablo-style forged black-iron standing fire brazier (~0.95 m diameter x 1.45 m tall, y = 0.0).
// Open tripod curved claw feet, hollow forged tie rings, twisted support struts, ribbed gothic
// fire bowl with spiked crown rim, 3 draping interlocking catenary chains, and mounded blazing
// charred ember coal bed (emissiveStrength: 7.5).

import {
  MeshBuilder, addCatenaryChain, addCylinder, addLatheClean, addRivet,
  addSculptedBlob, addSpike, addTubePath, buildPbrMaterial,
  finalizeDungeonAsset, hash2, makeCharcoalTextures, makeEmberBedTextures,
  makeForgedBlackIronTextures, resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonBrazier';
const OUT = 'assets/showcase/dungeon/dungeon_brazier.glb';

await resetEmptyScene();
const ironTex = makeForgedBlackIronTextures(64, 'dungeon_brazier_iron', 683);
const emberTex = makeEmberBedTextures(96, 'dungeon_brazier_embers', { isFlame: false, seed: 941 });
const coalTex = makeCharcoalTextures(64, 'dungeon_brazier_charcoal', 971);

const ironMat = buildPbrMaterial({
  name: 'dungeon_iron_forged',
  albedoImg: ironTex.albedoImg,
  ormImg: ironTex.ormImg,
  normalImg: ironTex.normalImg,
  normalStrength: 1.0,
});

const emberMat = buildPbrMaterial({
  name: 'dungeon_embers',
  albedoImg: emberTex.albedoImg,
  ormImg: emberTex.ormImg,
  normalImg: emberTex.normalImg,
  normalStrength: 1.2,
  emissiveImg: emberTex.emissiveImg,
  emissiveStrength: 5.2,
});

const coalMat = buildPbrMaterial({
  name: 'dungeon_charcoal',
  albedoImg: coalTex.albedoImg,
  ormImg: coalTex.ormImg,
  normalImg: coalTex.normalImg,
  normalStrength: 1.25,
});

const mb = new MeshBuilder();
// Material 0: forged black iron, Material 1: glowing ember coal bed.

// 1. Tripod splayed forged iron claw legs resting cleanly at z = 0.0
for (let k = 0; k < 3; k++) {
  const ang = (k / 3) * Math.PI * 2 + Math.PI / 6;
  const ca = Math.cos(ang), sa = Math.sin(ang);
  const legPts = [
    [ca * 0.43, sa * 0.43, 0.025],
    [ca * 0.36, sa * 0.36, 0.16],
    [ca * 0.24, sa * 0.24, 0.40],
    [ca * 0.16, sa * 0.16, 0.64],
    [ca * 0.23, sa * 0.23, 0.88],
    [ca * 0.34, sa * 0.34, 1.04],
  ];
  addTubePath(mb, legPts, [0.036, 0.030, 0.032, 0.028, 0.028, 0.026], 5, 0, 1.8, false, true);

  // Claw foot pad touching z = 0.0
  addCylinder(mb, ca * 0.43, sa * 0.43, 0.00, 0.048, 0.064, 0.046, 6, 0, 1.0, 0.6);
  for (const dAng of [-0.40, 0.0, 0.40]) {
    const tc = Math.cos(ang + dAng), ts = Math.sin(ang + dAng);
    addSpike(mb, [ca * 0.43 + tc * 0.02, sa * 0.43 + ts * 0.02, 0.022], [tc * 0.94, ts * 0.94, -0.34], 0.018, 0.060, 0);
  }

  // Secondary scrolled diagonal strut connecting leg mid to bowl underside
  const tw = ang + 0.36;
  addTubePath(mb, [
    [ca * 0.27, sa * 0.27, 0.30],
    [Math.cos(ang + 0.18) * 0.18, Math.sin(ang + 0.18) * 0.18, 0.58],
    [Math.cos(tw) * 0.26, Math.sin(tw) * 0.26, 0.86],
    [Math.cos(tw) * 0.36, Math.sin(tw) * 0.36, 1.06],
  ], [0.016, 0.015, 0.015, 0.016], 4, 0, 1.8, false, true);
}

// 2. Central forged iron hub shaft, suspended drop finial & OPEN hollow tie rings!
addCylinder(mb, 0, 0, 0.36, 0.96, 0.052, 0.044, 8, 0, 1.0, 1.4);
addSpike(mb, [0, 0, 0.36], [0, 0, -1], 0.054, 0.14, 0);

function addHollowRing(r, z, tubeR, segs = 10) {
  const pts = [];
  for (let i = 0; i < segs; i++) {
    const a = (i / segs) * Math.PI * 2;
    pts.push([Math.cos(a) * r, Math.sin(a) * r, z]);
  }
  addTubePath(mb, pts, tubeR, 4, 0, 1.5, true, false);
}
addHollowRing(0.175, 0.62, 0.024, 10);
addHollowRing(0.285, 0.30, 0.020, 10);

for (let k = 0; k < 3; k++) {
  const ang = (k / 3) * Math.PI * 2 + Math.PI / 6;
  mb.addBeam([0, 0, 0.62], [Math.cos(ang) * 0.175, Math.sin(ang) * 0.175, 0.62], 0.020, 0.020, 0, 1.2);
  mb.addBeam([0, 0, 0.30], [Math.cos(ang) * 0.285, Math.sin(ang) * 0.285, 0.30], 0.016, 0.016, 0, 1.2);
}

// 3. Flared 12-sided forged iron fire bowl (clean pole caps, zero inverted normals!)
const bowlProfile = [
  [0.000, 0.92],
  [0.185, 0.935],
  [0.320, 1.025],
  [0.420, 1.155],
  [0.452, 1.245],
  [0.472, 1.280],
  [0.455, 1.315],
  [0.405, 1.315],
  [0.375, 1.225],
  [0.285, 1.085],
  [0.155, 0.995],
  [0.000, 0.985],
];
addLatheClean(mb, bowlProfile, 12, 0, 3.0, 1.2);

// External forged basket ribs + rim rivets + spiked gothic crown rim
for (let i = 0; i < 12; i++) {
  const a = (i / 12) * Math.PI * 2;
  const ca = Math.cos(a), sa = Math.sin(a);
  if (i % 2 === 0) {
    addTubePath(mb, [
      [ca * 0.27, sa * 0.27, 0.97],
      [ca * 0.38, sa * 0.38, 1.08],
      [ca * 0.46, sa * 0.46, 1.22],
      [ca * 0.468, sa * 0.468, 1.31],
    ], 0.018, 4, 0, 1.5, false, true);
  }
  addRivet(mb, [ca * 0.468, sa * 0.468, 1.275], [ca, sa, 0], 0.020, 0.015, 0);

  const spikeLen = (i % 2 === 0 ? 0.14 : 0.09);
  addSpike(mb, [ca * 0.432, sa * 0.432, 1.315], [ca * 0.16, sa * 0.16, 0.985], 0.028, spikeLen, 0);
}

// 4. Three draping forged-iron catenary chains (lean silhouette-preserving link count)
for (let k = 0; k < 3; k++) {
  const a0 = (k / 3) * Math.PI * 2 + Math.PI / 6;
  const a1 = ((k + 1) / 3) * Math.PI * 2 + Math.PI / 6;
  addCatenaryChain(mb,
    [Math.cos(a0) * 0.425, Math.sin(a0) * 0.425, 1.16],
    [Math.cos(a1) * 0.425, Math.sin(a1) * 0.425, 1.16],
    0.22, 5, 0.044, 0.011, 0);
}

// 5. Recessed glowing ember bed (Material 1) lowered ~9 cm below solid dark charcoal chunks (Material 2)
// Flat recessed glowing bed peaks at z = ~1.185 so fire ONLY gleams through the deep gaps between coals!
addSculptedBlob(mb, 0, 0, 1.10, 0.365, 0.365, 0.085, 4, 9, 1,
  (dx, dy, dz) => (dz < 0 ? 0.80 : 0.94 + hash2(Math.round((dx + 2) * 8), Math.round((dy + 2) * 8), 701) * 0.08), 2.4);

// 15 larger sculpted angular dark matte charcoal chunks rising cleanly ABOVE the ember bed!
const coals = [
  [0.00, 0.00, 1.255, 0.125, 0.105, 0.088, 1],
  [0.145, 0.105, 1.225, 0.105, 0.092, 0.076, 2],
  [-0.135, 0.110, 1.230, 0.102, 0.105, 0.076, 3],
  [-0.125, -0.140, 1.220, 0.115, 0.088, 0.072, 4],
  [0.155, -0.120, 1.222, 0.098, 0.102, 0.074, 5],
  [0.245, 0.015, 1.195, 0.095, 0.082, 0.064, 6],
  [-0.240, -0.012, 1.195, 0.092, 0.086, 0.064, 7],
  [0.020, 0.230, 1.195, 0.092, 0.082, 0.064, 8],
  [-0.015, -0.235, 1.192, 0.094, 0.078, 0.062, 9],
  [0.095, -0.035, 1.295, 0.078, 0.072, 0.056, 10],
  [-0.082, 0.032, 1.290, 0.076, 0.068, 0.054, 11],
  [0.190, 0.185, 1.182, 0.082, 0.072, 0.056, 12],
  [-0.188, 0.182, 1.185, 0.080, 0.075, 0.056, 13],
  [-0.185, -0.188, 1.180, 0.082, 0.070, 0.054, 14],
  [0.192, -0.182, 1.182, 0.078, 0.074, 0.055, 15],
];
for (const [cx, cy, cz, rx, ry, rz, s] of coals) {
  addSculptedBlob(mb, cx, cy, cz, rx, ry, rz, 3, 5, 2,
    (dx, dy, dz) => 0.72 + hash2(Math.round((dx + 3) * 9), Math.round((dy + dz + 4) * 9), s * 113) * 0.42, 1.2);
}

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
// Weld coincident vertices + angle-based Edge Split (48 deg): curved iron bowl/legs/chains shade
// smoothly while angular coal chunks and spiked crown keep crisp rocky/forged facets!
return await finalizeDungeonAsset(NAME, mb, [ironMat, emberMat, coalMat], outPath, true, 48);
