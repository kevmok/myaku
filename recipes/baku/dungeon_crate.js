// Baku recipe: assets/showcase/dungeon/dungeon_crate.glb
// Iron-banded weathered dungeon supply crate (~0.85 m x 0.72 m x 0.85 m, resting cleanly at y = 0.0).
// Built from separate beveled dark oak framing posts, recessed plank panels, diagonal cross-braces,
// heavy forged black-iron corner L-brackets, waist strap bands, and raised domed iron rivets.

import {
  MeshBuilder, addBeveledBox, addRivet, buildPbrMaterial, finalizeDungeonAsset,
  makeDarkOakTextures, makeForgedBlackIronTextures, resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonCrate';
const OUT = 'assets/showcase/dungeon/dungeon_crate.glb';

await resetEmptyScene();
const oakTex = makeDarkOakTextures(128, 'dungeon_crate_oak', 863);
const ironTex = makeForgedBlackIronTextures(96, 'dungeon_crate_iron', 757);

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

const mb = new MeshBuilder();
// Material 0: dark weathered oak, Material 1: forged black iron.
// Width/Depth: x, y in [-0.425, 0.425] (0.85 m), Height: z in [0.00, 0.72] (0.72 m).

const hx = 0.425, hy = 0.425, H = 0.72;
const inset = 0.055;

// 1. Solid inner plank core recessed behind framing rails (no hollow gaps)
addBeveledBox(mb, -hx + inset, hx - inset, -hy + inset, hy - inset, 0.04, H - 0.04, 0.015, 0, 1.0);

// 2. Four thick outer corner framing posts resting cleanly at z = 0.0
const pw = 0.085;
for (const sx of [-1, 1]) {
  for (const sy of [-1, 1]) {
    addBeveledBox(mb, sx * (hx - pw * 0.5) - pw * 0.5, sx * (hx - pw * 0.5) + pw * 0.5,
      sy * (hy - pw * 0.5) - pw * 0.5, sy * (hy - pw * 0.5) + pw * 0.5,
      0.00, H, 0.012, 0, 1.1);
  }
}

// 3. Top & bottom perimeter framing rails (inset 4 mm from outer posts -> zero coplanar z-fighting!)
for (const rz of [[0.002, 0.084], [H - 0.084, H - 0.002]]) {
  addBeveledBox(mb, -hx + 0.004, hx - 0.004, -hy + 0.004, -hy + 0.075, rz[0], rz[1], 0.01, 0, 1.1);
  addBeveledBox(mb, -hx + 0.004, hx - 0.004, hy - 0.075, hy - 0.004, rz[0], rz[1], 0.01, 0, 1.1);
  addBeveledBox(mb, -hx + 0.004, -hx + 0.075, -hy + 0.004, hy - 0.004, rz[0], rz[1], 0.01, 0, 1.1);
  addBeveledBox(mb, hx - 0.075, hx - 0.004, -hy + 0.004, hy - 0.004, rz[0], rz[1], 0.01, 0, 1.1);
}

// Lid planks across top surface
for (let i = -2; i <= 2; i++) {
  const py = i * 0.145;
  addBeveledBox(mb, -hx + 0.06, hx - 0.06, py - 0.062, py + 0.062, H - 0.055, H - 0.012, 0.008, 0, 1.0);
}

// 4. Diagonal timber cross-braces on all 4 vertical sides
const bLo = 0.09, bHi = H - 0.09, bSpan = hx - 0.09;
mb.addBeam([-bSpan, -hy + 0.042, bLo], [bSpan, -hy + 0.042, bHi], 0.042, 0.028, 0, 1.1);
mb.addBeam([bSpan, hy - 0.042, bLo], [-bSpan, hy - 0.042, bHi], 0.042, 0.028, 0, 1.1);
mb.addBeam([hx - 0.042, -bSpan, bLo], [hx - 0.042, bSpan, bHi], 0.028, 0.042, 0, 1.1);
mb.addBeam([-hx + 0.042, bSpan, bLo], [-hx + 0.042, -bSpan, bHi], 0.028, 0.042, 0, 1.1);

// 5. Forged black-iron waist bands & corner L-brackets with domed rivets (clean 4 mm step -> no z-fighting!)
for (const iz of [0.065, H - 0.065]) {
  for (const sx of [-1, 1]) {
    for (const sy of [-1, 1]) {
      const cx = sx * (hx - 0.044), cy = sy * (hy - 0.044);
      addBeveledBox(mb, cx - 0.058, cx + 0.058, cy - 0.058, cy + 0.058, iz - 0.048, iz + 0.048, 0.006, 1, 1.6);
      addRivet(mb, [sx * (hx + 0.014), cy, iz], [sx, 0, 0], 0.015, 0.012, 1);
      addRivet(mb, [cx, sy * (hy + 0.014), iz], [0, sy, 0], 0.015, 0.012, 1);
    }
  }
}

// Thin forged iron horizontal mid-strap wrapping all four sides (front/back stepped 3 mm in height & 4 mm in depth -> zero coplanar overlap!)
addBeveledBox(mb, -hx - 0.010, hx + 0.010, -hy - 0.010, -hy + 0.018, 0.337, 0.393, 0.005, 1, 1.6);
addBeveledBox(mb, -hx - 0.010, hx + 0.010, hy - 0.018, hy + 0.010, 0.337, 0.393, 0.005, 1, 1.6);
addBeveledBox(mb, hx - 0.018, hx + 0.006, -hy - 0.006, hy + 0.006, 0.340, 0.390, 0.005, 1, 1.6);
addBeveledBox(mb, -hx - 0.006, -hx + 0.018, -hy - 0.006, hy + 0.006, 0.340, 0.390, 0.005, 1, 1.6);
for (const side of [-1, 1]) {
  for (const off of [-0.22, 0.22]) {
    addRivet(mb, [off, side * (hy + 0.008), 0.365], [0, side, 0], 0.014, 0.010, 1);
    addRivet(mb, [side * (hx + 0.008), off, 0.365], [side, 0, 0], 0.014, 0.010, 1);
  }
}

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [oakMat, ironMat], outPath, false);
