// Baku recipe: assets/showcase/dungeon/dungeon_bones.glb
// Atmospheric carved stone-crypt skull & crossed bone scatter pile (~0.95 m x 0.35 m x 0.85 m, y = 0.0).
// Guaranteed outward-wound sculpted human skull with brow ridge, cheekbones, deep recessed dark
// eye sockets, nasal cavity, teeth row & detached mandible, 5 thick crossed femurs with flared
// condyle knobs, 3 curved ribcage arcs, and weathered stone scatter chips grounded strictly at y = 0.0.

import {
  MeshBuilder, addSculptedBlob, addTubePath, buildPbrMaterial,
  finalizeDungeonAsset, hash2, makeAgedBoneTextures, makeDarkCarvedStoneTextures,
  resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonBones';
const OUT = 'assets/showcase/dungeon/dungeon_bones.glb';

await resetEmptyScene();
const boneTex = makeAgedBoneTextures(96, 'dungeon_bones_ivory');
const stoneTex = makeDarkCarvedStoneTextures(64, 'dungeon_bones_rubble', { seed: 523, flutes: 3 });

const boneMat = buildPbrMaterial({
  name: 'dungeon_bone_aged',
  albedoImg: boneTex.albedoImg,
  ormImg: boneTex.ormImg,
  normalImg: boneTex.normalImg,
  normalStrength: 0.9,
});

const stoneMat = buildPbrMaterial({
  name: 'dungeon_stone_carved',
  albedoImg: stoneTex.albedoImg,
  ormImg: stoneTex.ormImg,
  normalImg: stoneTex.normalImg,
  normalStrength: 1.15,
});

const socketMat = buildPbrMaterial({
  name: 'dungeon_socket_shadow',
  baseColor: [0.02, 0.015, 0.018, 1.0],
  roughness: 0.96,
  metallic: 0.0,
});

const mb = new MeshBuilder();
// Material 0: aged bone, 1: carved stone rubble, 2: dark socket recesses.

function addFemur(pA, pB, shaftR, liftZ = 0.012) {
  const mid = [(pA[0] + pB[0]) * 0.5, (pA[1] + pB[1]) * 0.5, (pA[2] + pB[2]) * 0.5 + liftZ];
  const dx = pB[0] - pA[0], dy = pB[1] - pA[1];
  const len = Math.hypot(dx, dy) || 1;
  const px = -dy / len, py = dx / len;
  addTubePath(mb, [pA, mid, pB], [shaftR * 1.32, shaftR, shaftR * 1.32], 6, 0, 1.5, false, true);
  for (const end of [pA, pB]) {
    for (const s of [-1, 1]) {
      addSculptedBlob(mb, end[0] + px * s * shaftR * 1.0, end[1] + py * s * shaftR * 1.0,
        Math.max(shaftR * 1.15, end[2]), shaftR * 1.3, shaftR * 1.2, shaftR * 1.15, 4, 6, 0, null, 1.0);
    }
  }
}

// 1. Low weathered crypt stone scatter fragments anchoring the pile cleanly at z = 0.0
const stones = [
  [-0.20, 0.14, 0.15, 0.12, 0.044, 1],
  [0.22, -0.16, 0.13, 0.10, 0.038, 2],
  [0.02, -0.22, 0.12, 0.09, 0.035, 3],
  [-0.26, -0.12, 0.12, 0.10, 0.036, 4],
];
for (const [cx, cy, rx, ry, rz, seed] of stones) {
  addSculptedBlob(mb, cx, cy, rz * 0.80, rx, ry, rz * 0.82, 4, 6, 1,
    (dx, dy, dz) => {
      const n = 0.86 + hash2(Math.round((dx + 2) * 8), Math.round((dy + 2) * 8), seed * 67) * 0.14;
      return dz < -0.5 ? 0.96 : n;
    }, 1.3);
}

// 2. Sculpted organic gothic skull resting atop the bone mound facing front-right (-Y = glTF +Z)
const skX = -0.02, skY = -0.02, skZ = 0.185;
// Smooth full cranium vault with sculpted forehead, narrower temples & rounded occiput
addSculptedBlob(mb, skX, skY + 0.02, skZ + 0.032, 0.112, 0.132, 0.118, 10, 14, 0,
  (dx, dy, dz) => {
    const temple = (dy < -0.25 && Math.abs(dx) > 0.55 && dz < 0.30) ? 0.90 : 1.0;
    const crown = dz > 0.35 ? 1.04 : 1.0;
    const occiput = (dy > 0.45 && dz < 0.10) ? 1.05 : 1.0;
    const baseTaper = dz < -0.45 ? 0.88 : 1.0;
    return temple * crown * occiput * baseTaper;
  }, 1.2);

// Sculpted brow ridge & contoured upper maxilla / face block
addSculptedBlob(mb, skX, skY - 0.072, skZ + 0.020, 0.088, 0.044, 0.026, 6, 10, 0, null, 1.0);
addSculptedBlob(mb, skX, skY - 0.074, skZ - 0.056, 0.068, 0.056, 0.050, 7, 10, 0, null, 1.0);
for (const sx of [-1, 1]) {
  addSculptedBlob(mb, skX + sx * 0.068, skY - 0.064, skZ - 0.030, 0.036, 0.038, 0.030, 6, 8, 0, null, 1.0);
}
// Bold recessed dark eye sockets & nasal aperture
for (const sx of [-1, 1]) {
  addSculptedBlob(mb, skX + sx * 0.040, skY - 0.105, skZ - 0.004, 0.028, 0.018, 0.025, 5, 8, 2, null, 1.0);
}
addSculptedBlob(mb, skX, skY - 0.115, skZ - 0.040, 0.016, 0.014, 0.022, 4, 6, 2, null, 1.0);
for (let t = -2; t <= 2; t++) {
  addSculptedBlob(mb, skX + t * 0.018, skY - 0.117, skZ - 0.092, 0.009, 0.010, 0.016, 4, 6, 0, null, 1.0);
}

// Detached organic mandible jaw resting beside the skull
addTubePath(mb, [
  [skX + 0.085, skY - 0.135, 0.056],
  [skX + 0.115, skY - 0.185, 0.036],
  [skX + 0.155, skY - 0.215, 0.028],
  [skX + 0.205, skY - 0.222, 0.028],
  [skX + 0.252, skY - 0.185, 0.032],
  [skX + 0.275, skY - 0.125, 0.056],
], [0.018, 0.022, 0.025, 0.026, 0.023, 0.018], 6, 0, 1.5, false, true);

// 3. Thicker tightly-clustered crossed femurs framing the skull
addFemur([-0.34, -0.18, 0.034], [0.32, 0.12, 0.044], 0.026, 0.014);
addFemur([0.34, -0.18, 0.034], [-0.26, 0.18, 0.068], 0.025, 0.020);
addFemur([-0.14, 0.28, 0.034], [0.35, -0.02, 0.052], 0.023, 0.014);
addFemur([-0.36, 0.06, 0.034], [0.16, 0.28, 0.040], 0.022, 0.010);
addFemur([-0.22, -0.28, 0.032], [0.22, -0.24, 0.032], 0.021, 0.008);

// 4. Three smoothly sweeping curved ribcage arcs curling organically behind the skull
for (let r = 0; r < 3; r++) {
  const ox = -0.16 + r * 0.095;
  const oy = 0.08 + r * 0.055;
  const ribPts = [];
  for (let k = 0; k <= 7; k++) {
    const t = k / 7;
    const ang = t * Math.PI * 0.96;
    const rx = ox + (1.0 - Math.cos(ang)) * 0.088 + Math.sin(ang) * 0.015;
    const ry = oy + Math.sin(ang) * 0.095;
    const rz = 0.022 + Math.sin(ang) * (0.142 - r * 0.008);
    ribPts.push([rx, ry, rz]);
  }
  const ribR = [0.015, 0.017, 0.018, 0.017, 0.016, 0.014, 0.012, 0.009];
  addTubePath(mb, ribPts, ribR, 6, 0, 1.6, false, true);
}

// Shift entire pile down slightly only if needed; clamp lowest vertex cleanly to z = 0.0
let minZ = Infinity;
for (let i = 2; i < mb.pos.length; i += 3) {
  if (mb.pos[i] < minZ) minZ = mb.pos[i];
}
if (isFinite(minZ) && Math.abs(minZ) > 1e-4) {
  for (let i = 2; i < mb.pos.length; i += 3) mb.pos[i] -= minZ;
}

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [boneMat, stoneMat, socketMat], outPath, true, 58);
