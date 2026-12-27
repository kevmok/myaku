// Baku recipe: assets/showcase/cyberpunk/cyber_storefront_b.glb
// Arcade over a cybernetics clinic: bolted anodized cladding, chamfered magenta arch, a showroom with
// lit display plinths, a fire-escape balcony, exhaust ducts, tilted hologram screens and roof antennas.
// 4.8 wide x 7.0 tall x 2.6 m deep, base at z = 0, front faces -Y (glTF +Z).

import {
  Atlas, FRAME, Kit, NEON, exportAsset, hash2, lerp, metal, mix3, resetEmptyScene, rot, roundPath, scale3,
} from './cyberpunk_kit.js';

await resetEmptyScene();
const { magenta, cyan, amber, red, violet, green } = NEON;

const atlas = new Atlas(256);
for (const [n, c] of [['magenta', magenta], ['cyan', cyan], ['amber', amber], ['red', red], ['violet', violet],
  ['white', [0.86, 0.93, 1]], ['dimcyan', scale3(cyan, 0.45)], ['dark', [0.03, 0.03, 0.05]]]) atlas.swatch(n, c);

// Clinic showroom back wall: violet panelling with three backlit niches (hand, optic, visor).
const show = atlas.cell('show', 0, 152, 176, 104, 2.35, 1.40);
show.fill((x, y) => {
  const seam = (x * 4.25) % 1 < 0.04 || (y * 3) % 1 < 0.03 ? 0.45 : 1;
  return scale3(mix3([0.14, 0.03, 0.24], [0.36, 0.10, 0.52], y / 1.4), seam);
});
show.rect(0, 1.30, 2.35, 1.335, magenta).rect(0, 0.10, 2.35, 0.125, cyan);
const line = { halo: 1.3, haloGain: 0.25 };
[0.42, 1.175, 1.93].forEach((cx, i) => {
  show.light(cx, 0.75, 0.55, i === 1 ? [0.30, 0.05, 0.22] : [0.0, 0.24, 0.30], 0.70);
  show.rect(cx - 0.29, 0.32, cx + 0.29, 1.16, [0.03, 0.05, 0.11]).light(cx, 0.74, 0.40, i === 1 ? [0.42, 0.05, 0.28] : [0, 0.32, 0.38], 0.5);
  show.neon([[cx - 0.29, 0.32], [cx + 0.29, 0.32], [cx + 0.29, 1.16], [cx - 0.29, 1.16]], 0.012, i === 1 ? magenta : cyan, { ...line, close: true });
});
const pale = [0.75, 1, 1];
for (const [a, b] of [[-0.11, 0.98], [-0.045, 1.05], [0.02, 1.03], [0.085, 0.96]]) show.neon([[0.42 + a, 0.70], [0.42 + a * 1.1, b]], 0.017, pale, line);
show.rect(0.31, 0.56, 0.52, 0.72, scale3(cyan, 0.85)).neon([[0.53, 0.62], [0.61, 0.78]], 0.017, pale, line).rect(0.35, 0.40, 0.48, 0.54, scale3(cyan, 0.55));
show.disc(1.175, 0.74, 0.21, scale3(magenta, 0.9), 0.23).disc(1.175, 0.74, 0.165, [0.07, 0.01, 0.07], 0.18).disc(1.175, 0.74, 0.10, [1, 0.7, 0.9], 0.11).disc(1.175, 0.74, 0.045, [0.05, 0, 0.05], 0.05);
show.disc(1.93, 0.76, 0.19, scale3(cyan, 0.62), 0.25).rect(1.73, 0.74, 2.13, 0.86, [0.9, 1, 1]).rect(1.80, 0.44, 2.06, 0.56, scale3(cyan, 0.40));

// Hologram screens: radar sweep, equaliser city, vitals trace.
const scan = (cell, tint) => cell.fill((x, y) => scale3(tint, (y * 26) % 1 < 0.35 ? 0.55 : 1));
const h1 = scan(atlas.cell('holo0', 178, 172, 78, 84, 0.9, 0.97), [0.0, 0.13, 0.19]);
h1.frame(0.03, 0.010, cyan, 0.07, line);
for (const r of [0.13, 0.23, 0.33]) h1.neon(Array.from({ length: 25 }, (_, i) => [0.45 + r * Math.cos(i * 0.2618), 0.49 + r * Math.sin(i * 0.2618)]), 0.006, cyan, line);
h1.neon([[0.45, 0.49], [0.66, 0.73]], 0.010, green, line).disc(0.60, 0.42, 0.028, red).disc(0.33, 0.64, 0.028, amber);
const h2 = scan(atlas.cell('holo1', 178, 84, 78, 84, 0.9, 0.97), [0.15, 0.01, 0.13]);
h2.frame(0.03, 0.010, magenta, 0.07, line);
for (let i = 0; i < 9; i++) {
  const n = 2 + Math.floor(hash2(i, 4, 91) * 6);
  for (let j = 0; j < n; j++) h2.rect(0.115 + i * 0.076, 0.12 + j * 0.095, 0.165 + i * 0.076, 0.18 + j * 0.095, mix3(magenta, cyan, j / 7));
}
const h3 = scan(atlas.cell('holo2', 98, 84, 78, 66, 0.9, 0.76), [0.02, 0.07, 0.18]);
h3.frame(0.03, 0.010, violet, 0.07, line);
h3.neon([[0.08, 0.42], [0.27, 0.42], [0.33, 0.52], [0.39, 0.26], [0.46, 0.64], [0.53, 0.36], [0.58, 0.42], [0.82, 0.42]], 0.012, green, line);
for (let i = 0; i < 3; i++) h3.rect(0.10, 0.10 + i * 0.05, 0.34 + hash2(i, 2, 5) * 0.4, 0.125 + i * 0.05, i === 1 ? magenta : pale);

// ゲーム arcade sign and the sliding door light.
const sign = atlas.cell('sign', 0, 12, 176, 68, 1.75, 0.62).fill([0.09, 0.0, 0.10]).light(0.87, 0.31, 1.0, [0.15, 0.0, 0.10], 0.5);
sign.frame(0.035, 0.012, cyan, 0.08, { halo: 1.6 });
['ゲ', 'ー', 'ム'].forEach((g, i) => sign.glyph(g, 0.20 + i * 0.48, 0.12, 0.40, 0.38, 0.027, magenta, { halo: 1.7 }));
const door = atlas.cell('door', 0, 84, 96, 66, 0.98, 0.66).fill((x, y) => mix3([0.10, 0.01, 0.14], [0.34, 0.03, 0.26], y / 0.66));
door.disc(0.49, 0.33, 0.25, magenta).disc(0.49, 0.33, 0.215, [0.12, 0.01, 0.12]).neon([[0.37, 0.24], [0.49, 0.45], [0.61, 0.24]], 0.024, [1, 0.6, 0.86], line);
for (const x of [0.06, 0.13, 0.82, 0.89]) door.rect(x, 0.05, x + 0.03, 0.61, x < 0.1 || x > 0.85 ? cyan : scale3(violet, 0.8));

const clad = metal('storefront_b_cladding', { base: [0.36, 0.39, 0.50], metallic: 0.55, rough: 0.36, rust: 0.12, seams: 3, size: 128, seed: 211 });
const steel = metal('storefront_b_gunmetal', { base: [0.34, 0.36, 0.41], metallic: 0.7, rough: 0.42, rust: 0.30, seed: 223 });
const alloy = metal('storefront_b_duct', { base: [0.55, 0.57, 0.60], metallic: 0.95, rough: 0.33, rust: 0.25, seed: 227 });
const glow = atlas.material('storefront_b_glow', 4.5);
const [CLAD, STEEL, ALLOY, GLOW] = [0, 1, 2, 3];
const R = (n) => atlas.rect(n);

const k = new Kit();
const F = -0.50;
const BACK = 1.30;
const TOP = 5.98;

// ---- Shell ---------------------------------------------------------------------------------------
k.wall(-2.4, 2.4, 0, TOP, F, [
  [-1.96, -0.66, 0.10, 2.62, 0.55],
  [-0.24, 2.06, 0.62, 2.68, 0.95, { rect: R('show'), mat: GLOW }],
  [0.98, 1.74, 3.62, 5.36, 0.22],
], CLAD, 0.5, STEEL);
for (const [x, y0, y1] of [[2.4, F, BACK], [-2.4, BACK, F]]) {
  k.addQuad([x, y0, 0], [x, y1, 0], [x, y1, TOP], [x, y0, TOP], [0, 0], [0.9, 0], [0.9, 2.99], [0, 2.99], CLAD);
}
k.addQuad([2.4, BACK, 0], [-2.4, BACK, 0], [-2.4, BACK, TOP], [2.4, BACK, TOP], [0, 0], [2.4, 0], [2.4, 2.99], [0, 2.99], CLAD);
k.box(-2.40, -2.02, F - 0.12, F, 0, 0.40, 0.03, STEEL, { skip: 'Yz' });
k.box(-0.60, 2.40, F - 0.14, F, 0, 0.40, 0.03, STEEL, { skip: 'Yz' });
k.box(-2.02, -0.60, F - 0.26, F + 0.55, 0, 0.10, 0.02, ALLOY, { skip: 'Yz' });
// Raised cladding cassettes break the wall plane, each with a visible shadow gap.
for (const [x0, x1, z0, z1] of [[-0.56, -0.30, 0.46, 2.72], [2.12, 2.36, 0.46, 2.72], [-0.18, 0.90, 3.72, 4.50], [-0.18, 0.90, 4.56, 5.34], [1.82, 2.34, 3.72, 5.34],
  [-1.62, -0.26, 5.42, 5.72], [-0.18, 2.34, 5.42, 5.72]]) k.box(x0, x1, F - 0.055, F, z0, z1, 0.022, CLAD, { skip: 'Y' });

// ---- Magenta arch ----------------------------------------------------------------------------------
const ax = -1.31;
const arch = (hw, top, cut) => [[-hw, 0.10], [-hw, top - cut], [-hw + cut, top], [hw - cut, top], [hw, top - cut], [hw, 0.10]].map(([x, z]) => [ax + x, z]);
const outer = arch(0.70, 2.72, 0.42);
for (let i = 0; i < 5; i++) k.trim(outer[i], outer[i + 1], F, 0.17, 0.15, 0.018, STEEL, i === 0 ? { skip: 'Yx' } : {});
const inner = arch(0.545, 2.545, 0.38);
for (let i = 0; i < 5; i++) k.trim(inner[i], inner[i + 1], F + 0.12, 0.09, 0.14, 0.012, ALLOY);
for (const s of [-1, 1]) {
  const t = [[ax + s * 0.65, F + 0.02, 2.62], [ax + s * 0.65, F + 0.02, 2.24], [ax + s * 0.27, F + 0.02, 2.62]];
  k.addTri(...(s < 0 ? t : [t[0], t[2], t[1]]), [0, 0], [0.2, 0], [0, 0.2], CLAD);
}
const ring = (hw, top, cut, y, r, c) => k.tube(roundPath(arch(hw, top, cut).map(([x, z]) => [x, y, z]), 0.05, 1), r, 6, GLOW, { rect: R(c), caps: true });
ring(0.735, 2.755, 0.435, F - 0.165, 0.018, 'magenta');
ring(0.665, 2.685, 0.405, F - 0.165, 0.011, 'violet');
ring(0.545, 2.545, 0.38, F - 0.030, 0.014, 'magenta');
// Sliding door with a lit porthole panel.
for (const s of [-1, 1]) k.box(s < 0 ? ax - 0.64 : ax + 0.012, s < 0 ? ax - 0.012 : ax + 0.64, F + 0.47, F + 0.54, 0.11, 2.60, 0.015, CLAD, { skip: 'YzZ' });
k.box(ax - 0.52, ax + 0.52, F + 0.43, F + 0.48, 1.20, 1.92, 0.02, STEEL, { skip: 'Y' });
k.front(ax - 0.49, ax + 0.49, 1.23, 1.89, F + 0.427, R('door'), GLOW);
for (const s of [-1, 1]) k.box(ax + s * 0.10 - 0.015, ax + s * 0.10 + 0.015, F + 0.42, F + 0.475, 0.70, 1.10, 0.006, ALLOY, { skip: 'Y' });
for (const z of [0.30, 0.44, 0.58]) k.box(ax - 0.50, ax + 0.50, F + 0.455, F + 0.475, z, z + 0.03, 0, GLOW, { rect: R(z > 0.5 ? 'cyan' : 'violet'), skip: 'Y' });
k.box(ax - 0.62, ax + 0.62, F - 0.20, F - 0.17, 0.10, 0.108, 0, GLOW, { rect: R('magenta'), skip: 'z' });

// ---- Showroom ------------------------------------------------------------------------------------
k.box(-0.36, 2.18, F - 0.11, F + 0.03, 2.68, 2.80, 0.018, STEEL, { skip: 'Y' });
k.box(-0.36, 2.18, F - 0.15, F + 0.06, 0.52, 0.64, 0.018, STEEL, { skip: 'Y' });
for (const x of [-0.30, 2.12]) k.box(x - 0.06, x + 0.06, F - 0.09, F + 0.03, 0.64, 2.68, 0.014, STEEL, { skip: 'YzZ' });
for (const x of [0.53, 1.29]) k.box(x - 0.022, x + 0.022, F - 0.04, F + 0.02, 0.64, 2.68, 0.008, ALLOY, { skip: 'zZ' });
k.box(-0.24, 2.06, F - 0.03, F + 0.01, 2.22, 2.255, 0.007, ALLOY, { skip: 'xX' });
for (const [i, x] of [0.14, 0.91, 1.68].entries()) {
  const y = F + 0.42;
  k.box(x - 0.22, x + 0.22, y - 0.20, y + 0.20, 0.62, 0.98, 0.02, CLAD, { skip: 'zY' });
  k.box(x - 0.24, x + 0.24, y - 0.22, y + 0.22, 0.98, 1.02, 0.008, ALLOY);
  k.box(x - 0.20, x + 0.20, y - 0.206, y - 0.20, 0.88, 0.91, 0, GLOW, { rect: R(i === 1 ? 'magenta' : 'cyan'), skip: 'Y' });
  // Implant specimens: capsule, armature, neural core.
  k.at([x, y, 1.02], null, () => {
    k.turn([[0.10, 0], [0.10, 0.03], [0.05, 0.05]], 8, STEEL, { crease: 60 });
    if (i === 0) k.turn([[0.05, 0.05], [0.075, 0.10], [0.075, 0.26], [0.04, 0.32], [0, 0.33]], 8, GLOW, { rect: R('cyan'), crease: 80 });
    if (i === 1) {
      k.tube(roundPath([[0, 0, 0.04], [-0.05, 0, 0.17], [0.06, 0, 0.30], [0.02, 0, 0.42]], 0.04, 2), 0.028, 6, ALLOY, { caps: true });
      for (const [px, pz] of [[-0.045, 0.17], [0.055, 0.30]]) k.at([px, 0, pz], FRAME.zToFront, () => k.turn([[0.045, -0.04], [0.045, 0.04], [0, 0.045]], 8, STEEL));
      for (const a of [-1, 0, 1]) k.tube([[0.02, a * 0.02, 0.41], [0.02 + a * 0.05, a * 0.02, 0.50]], 0.010, 5, GLOW, { rect: R('magenta'), caps: true });
    }
    if (i === 2) {
      k.turn([[0.05, 0.05], [0.12, 0.15], [0.12, 0.22], [0, 0.32]], 6, GLOW, { rect: R('violet'), facet: true });
      k.turn([[0.112, 0.165], [0.15, 0.185], [0.112, 0.205]], 10, ALLOY, { crease: 95 });
    }
  });
}
k.box(-0.20, 2.02, F + 0.06, F + 0.12, 2.62, 2.66, 0, GLOW, { rect: R('white'), skip: 'Z' });

// ---- Arcade sign over the arch ----------------------------------------------------------------------
k.box(-2.20, -0.38, F - 0.30, F, 2.90, 3.56, 0.03, STEEL, { skip: 'Y', uv: 0.7 });
k.front(-2.155, -0.425, 2.94, 3.52, F - 0.303, R('sign'), GLOW);
for (const z of [2.885, 3.545]) k.box(-2.23, -0.35, F - 0.35, F - 0.27, z, z + 0.03, 0.006, ALLOY);

// ---- Fire-escape balcony ------------------------------------------------------------------------------
const [bx0, bx1, by, bz] = [-0.22, 2.32, -1.27, 3.46];
k.box(bx0, bx1, by, by + 0.06, bz - 0.12, bz + 0.02, 0.01, STEEL);
for (const x of [bx0, bx1 - 0.05]) k.box(x, x + 0.05, by + 0.06, F, bz - 0.12, bz + 0.02, 0.01, STEEL, { skip: 'yY' });
for (let i = 0; i < 9; i++) k.box(bx0 + 0.05, bx1 - 0.05, by + 0.09 + i * 0.074, by + 0.12 + i * 0.074, bz - 0.03, bz, 0, ALLOY, { skip: 'xX' });
for (const x of [0.4, 1.05, 1.7]) k.box(x - 0.02, x + 0.02, by + 0.06, F, bz - 0.08, bz - 0.03, 0, STEEL, { skip: 'yY' });
for (const x of [bx0 + 0.10, bx1 - 0.10]) k.bar([x, F, bz - 0.55], [x, by + 0.10, bz - 0.10], 0.035, 0.045, 0.006, STEEL);
const [ry, rz] = [by + 0.03, bz + 0.98];
for (const z of [rz, bz + 0.52]) {
  k.tube(roundPath([[bx0 + 0.03, F, z], [bx0 + 0.03, ry, z], [bx1 - 0.03, ry, z], [bx1 - 0.03, F, z]], 0.06, 2), z === rz ? 0.022 : 0.013, 6, z === rz ? ALLOY : STEEL);
}
for (let i = 0; i <= 10; i++) {
  const x = lerp(bx0 + 0.03, bx1 - 0.03, i / 10);
  const main = i % 5 === 0;
  k.tube([[x, ry, bz], [x, ry, rz]], main ? 0.020 : 0.009, main ? 6 : 4, STEEL);
}
for (const x of [bx0 + 0.03, bx1 - 0.03]) k.tube([[x, by + 0.40, bz], [x, by + 0.40, rz]], 0.012, 5, STEEL);
k.box(bx0 + 0.02, bx1 - 0.02, by - 0.012, by, bz - 0.075, bz - 0.045, 0, GLOW, { rect: R('cyan'), skip: 'Y' });
// Drop ladder below and wall ladder up to the roof.
const ladder = (x, y, z0, z1, n) => {
  for (const s of [-0.15, 0.15]) k.tube([[x + s, y, z0], [x + s, y, z1]], 0.016, 5, STEEL, { caps: true });
  for (let i = 0; i < n; i++) k.tube([[x - 0.15, y, lerp(z0 + 0.12, z1 - 0.12, i / (n - 1))], [x + 0.15, y, lerp(z0 + 0.12, z1 - 0.12, i / (n - 1))]], 0.010, 4, ALLOY);
};
ladder(2.08, by + 0.14, 2.10, 3.44, 5);
ladder(2.08, F - 0.14, 3.50, 6.20, 9);
// Balcony door: ribbed shutter, lit header and bulkhead lamp.
k.box(1.00, 1.72, F + 0.14, F + 0.21, 3.63, 5.34, 0.015, STEEL, { skip: 'YzZ' });
for (let i = 0; i < 5; i++) k.box(1.07, 1.65, F + 0.115, F + 0.145, 3.75 + i * 0.20, 3.89 + i * 0.20, 0.014, CLAD, { skip: 'Y' });
k.front(1.09, 1.63, 4.80, 5.24, F + 0.137, R('dimcyan'), GLOW);
for (const x of [1.24, 1.36, 1.48]) k.box(x - 0.01, x + 0.01, F + 0.11, F + 0.14, 4.80, 5.24, 0, STEEL, { skip: 'YzZ' });
for (const [a, b] of [[0.92, 1.00], [1.72, 1.80]]) k.box(a, b, F - 0.09, F + 0.02, 3.50, 5.36, 0.012, STEEL, { skip: 'YzZ' });
k.box(0.90, 1.82, F - 0.12, F + 0.02, 5.34, 5.42, 0.012, STEEL, { skip: 'Y' });

// ---- Hologram screens, tilted down toward the street ----------------------------------------------------
[[-1.02, 4.78, 'holo0', 0.50, 0.54], [0.36, 4.94, 'holo1', 0.46, 0.40], [-1.02, 3.98, 'holo2', 0.40, 0.25]].forEach(([x, z, name, hw, hh]) => {
  k.at([x, F - 0.24, z], rot('x', 9), () => {
    k.box(-hw - 0.035, hw + 0.035, 0, 0.05, -hh - 0.035, hh + 0.035, 0.014, STEEL);
    k.front(-hw, hw, -hh, hh, -0.003, R(name), GLOW);
  });
  for (const s of [-1, 1]) k.bar([x + s * hw * 0.7, F, z], [x + s * hw * 0.7, F - 0.20, z], 0.035, 0.05, 0.005, ALLOY, { skip: 'xX' });
});

// ---- Exhaust ducts -----------------------------------------------------------------------------------------
const duct = (x, y, r, z0, z1, bands) => {
  k.at([x, y, 0], null, () => {
    k.turn([[r, z0], [r, z1]], 12, ALLOY);
    for (const z of bands) k.turn([[r, z - 0.035], [r + 0.022, z - 0.025], [r + 0.022, z + 0.025], [r, z + 0.035]], 12, STEEL, { crease: 95 });
  });
};
duct(-2.02, F - 0.22, 0.15, 4.08, 6.35, [4.2, 5.0, 5.8, 6.3]);
// The elbow runs on into the wall: a bend tighter than the duct radius folds its inner side over.
k.tube(roundPath([[-2.02, F - 0.22, 4.10], [-2.02, F - 0.22, 3.64], [-2.02, F + 0.30, 3.64]], 0.24, 4), 0.15, 12, ALLOY);
k.at([-2.02, F - 0.22, 6.35], null, () => k.turn([[0.15, 0], [0.08, 0.01], [0.08, 0.10], [0.23, 0.10], [0.23, 0.14], [0, 0.26]], 12, STEEL));
duct(-1.66, F - 0.13, 0.075, 3.62, 6.10, [4.6, 5.5]);
k.tube(roundPath([[-1.66, F - 0.13, 6.04], [-1.66, F - 0.13, 6.32], [-1.66, F + 0.35, 6.32], [-1.66, F + 0.35, TOP]], 0.13, 4), 0.075, 12, ALLOY);
for (const z of [4.4, 5.6]) k.box(-2.22, -1.54, F - 0.10, F, z - 0.02, z + 0.02, 0.006, STEEL, { skip: 'Y' });
k.tube(roundPath([[2.31, F - 0.10, 0.0], [2.31, F - 0.10, 3.20], [2.31, F, 3.20]], 0.08, 2), 0.035, 6, ALLOY);

// ---- Roof ---------------------------------------------------------------------------------------------------
k.box(-2.40, 2.40, F - 0.12, F + 0.14, TOP - 0.12, 6.20, 0.03, CLAD);
k.box(-2.40, 2.40, F - 0.16, F + 0.18, 6.19, 6.25, 0.015, STEEL);
k.box(-2.38, 2.38, F - 0.132, F - 0.12, 6.02, 6.05, 0, GLOW, { rect: R('magenta'), skip: 'Y' });
for (const s of [-1, 1]) k.box(s < 0 ? -2.40 : 2.28, s < 0 ? -2.28 : 2.40, F + 0.14, BACK, TOP, 6.16, 0.02, CLAD, { skip: 'z' });
k.box(-2.40, 2.40, BACK - 0.12, BACK, TOP, 6.16, 0.02, CLAD, { skip: 'z' });
k.addQuad([-2.3, F, TOP + 0.01], [2.3, F, TOP + 0.01], [2.3, BACK, TOP + 0.01], [-2.3, BACK, TOP + 0.01], [0, 0], [2.3, 0], [2.3, 0.9], [0, 0.9], STEEL);
k.box(-0.95, 0.15, 0.20, 0.95, TOP, 6.46, 0.03, CLAD, { skip: 'z' });
for (let i = 0; i < 4; i++) k.box(-0.85, 0.05, 0.17, 0.20, 6.08 + i * 0.08, 6.12 + i * 0.08, 0.005, ALLOY, { skip: 'Y' });
// Lattice mast with whips, dish and crimson beacon topping out at 7.0 m.
const mast = [1.15, 0.35];
for (const [dx, dy] of [[-0.11, -0.08], [0.11, -0.08], [0, 0.12]]) k.tube([[mast[0] + dx, mast[1] + dy, TOP], [mast[0] + dx * 0.25, mast[1] + dy * 0.25, 6.84]], 0.013, 5, ALLOY);
for (const [z, s] of [[6.2, 0.85], [6.4, 0.62], [6.6, 0.42]]) k.box(mast[0] - 0.12 * s, mast[0] + 0.12 * s, mast[1] - 0.10 * s, mast[1] + 0.10 * s, z, z + 0.018, 0.003, STEEL);
k.at([mast[0], mast[1], 6.82], null, () => {
  k.turn([[0.055, 0], [0.055, 0.035], [0.035, 0.04]], 8, STEEL);
  k.turn([[0.040, 0.04], [0.040, 0.13], [0.022, 0.175], [0, 0.18]], 8, GLOW, { rect: R('red'), crease: 70 });
});
for (const [x, z] of [[0.62, 6.86], [0.76, 6.70], [1.70, 6.78]]) k.tube([[x, 0.55, TOP], [x, 0.55, z]], 0.009, 5, ALLOY, { caps: true });
for (const z of [6.45, 6.58, 6.71]) k.tube([[0.62 - 0.12, 0.55, z], [0.62 + 0.12, 0.55, z]], 0.006, 4, ALLOY);
k.at([1.86, 0.10, 6.42], mulTilt(), () => {
  k.turn([[0, 0], [0.13, 0.03], [0.23, 0.10], [0.225, 0.107], [0.12, 0.045], [0, 0.02]], 14, ALLOY, { crease: 60 });
  k.tube([[0, 0, 0.02], [0, 0, 0.17]], 0.008, 5, STEEL);
  k.turn([[0.02, 0.16], [0.02, 0.19], [0, 0.195]], 6, GLOW, { rect: R('red') });
});
k.tube([[1.86, 0.18, TOP], [1.86, 0.18, 6.40]], 0.022, 6, STEEL);

// Dish faces the street, tipped up and turned slightly aside.
function mulTilt() {
  const a = rot('z', 24);
  const b = rot('x', 62);
  return a.map((row) => [0, 1, 2].map((j) => row[0] * b[0][j] + row[1] * b[1][j] + row[2] * b[2][j]));
}

return exportAsset(k, 'CyberStorefrontB', 'cyber_storefront_b', [clad, steel, alloy, glow], typeof params === 'undefined' ? null : params);
