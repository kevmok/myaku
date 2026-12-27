// Baku recipe: assets/showcase/cyberpunk/cyber_cable_arch.glb
// Overhead truss gantry: two slim lattice columns, a boxed Warren truss, six sagging cables, lantern and
// signal pods, junction boxes and a hazard-lit catwalk edge. 7.6 m span along X, base at z = 0.
// The lowest hanging part clears 4.2 m; the truss tops out at 5.6 m.

import {
  Atlas, FRAME, Kit, NEON, concrete, exportAsset, metal, resetEmptyScene, rot, roundPath, sagPath, scale3,
} from './cyberpunk_kit.js';

await resetEmptyScene();
const { cyan, magenta, amber, red, green } = NEON;
const atlas = new Atlas(128);
for (const [n, c] of [['cyan', cyan], ['magenta', magenta], ['amber', amber], ['red', red], ['green', green]]) atlas.swatch(n, c);
// Paper-lantern wrap: warm core, dark ribs, one brush mark per side.
const paper = atlas.cell('paper', 0, 72, 84, 56, 2, 1).fill((x, y) => {
  const g = 1 - ((y - 0.5) * 1.7) ** 2 * 0.55;
  return scale3([1, 0.52, 0.20], g * ((y * 7) % 1 < 0.14 ? 0.55 : 1));
});
for (const x of [0.5, 1.5]) paper.neon([[x - 0.20, 0.66], [x + 0.20, 0.66]], 0.035, [0.10, 0.02, 0.01], { halo: 0, core: 0 });
for (const x of [0.5, 1.5]) paper.rect(x - 0.22, 0.60, x + 0.22, 0.67, [0.35, 0.03, 0.02]).rect(x - 0.03, 0.26, x + 0.03, 0.80, [0.35, 0.03, 0.02]).rect(x - 0.16, 0.38, x + 0.16, 0.44, [0.35, 0.03, 0.02]);
const board = atlas.cell('board', 0, 12, 128, 56, 1.36, 0.42).fill([0.012, 0.03, 0.055]);
board.frame(0.022, 0.008, cyan, 0.04, { halo: 1.4 });
for (let i = 0; i < 3; i++) board.neon([[0.12 + i * 0.12, 0.10], [0.21 + i * 0.12, 0.21], [0.12 + i * 0.12, 0.32]], 0.016, i === 1 ? magenta : cyan, { halo: 1.4 });
board.rect(0.60, 0.255, 1.22, 0.315, [0.8, 1, 1]).rect(0.60, 0.17, 1.04, 0.215, amber).rect(0.60, 0.10, 1.14, 0.13, scale3(cyan, 0.7));

const steel = metal('cable_arch_steel', { base: [0.35, 0.37, 0.43], metallic: 0.65, rough: 0.42, rust: 0.55, seed: 881 });
const rubber = metal('cable_arch_cable', { base: [0.10, 0.105, 0.125], metallic: 0.05, rough: 0.48, size: 32, seed: 883 });
const enamel = metal('cable_arch_enamel', { base: [0.42, 0.30, 0.13], metallic: 0.25, rough: 0.45, rust: 0.9, seed: 887 });
const foot = concrete('cable_arch_concrete', { tint: [0.44, 0.45, 0.49], ribs: 0, size: 32, seed: 889 });
const glow = atlas.material('cable_arch_glow', 6.0);
const [STEEL, CABLE, PAINT, CONC, GLOW] = [0, 1, 2, 3, 4];
const R = (n) => atlas.rect(n);
const NOCAP = { skip: 'xX' };

const k = new Kit();
const [Z0, Z1, HY] = [4.86, 5.46, 0.24];
const X = 3.62;

// ---- Columns: twin channels laced with diagonals on concrete feet ---------------------------------------
for (const s of [-1, 1]) {
  k.box(s * X - 0.18, s * X + 0.18, -0.36, 0.36, 0, 0.26, 0.035, CONC, { skip: 'z' });
  k.box(s * X - 0.13, s * X + 0.13, -0.31, 0.31, 0.26, 0.29, 0.008, STEEL, { skip: 'z' });
  for (const y of [-0.22, 0.22]) {
    k.box(s * X - 0.055, s * X + 0.055, y - 0.045, y + 0.045, 0.28, 5.50, 0.012, STEEL, { skip: 'z' });
    for (const dx of [-0.09, 0.09]) k.at([s * X + dx, y * 1.18, 0.29], null, () => k.turn([[0.024, 0], [0.020, 0.018], [0, 0.021]], 6, STEEL, { crease: 95 }));
  }
  for (let i = 0; i < 6; i++) {
    const z = 0.55 + i * 0.68;
    const f = i % 2 ? -1 : 1;
    k.bar([s * X, -0.20 * f, z], [s * X, 0.20 * f, z + 0.62], 0.022, 0.05, 0, STEEL, NOCAP);
    k.box(s * X - 0.045, s * X + 0.045, -0.19, 0.19, z - 0.045, z - 0.005, 0, STEEL, { skip: 'yY' });
  }
  // Warning sleeve, light strip and climbing conduit.
  for (const y of [-0.22, 0.22]) k.box(s * X - 0.065, s * X + 0.065, y - 0.055, y + 0.055, 0.95, 1.25, 0.008, PAINT);
  k.box(s * X - 0.012, s * X + 0.012, -0.272, -0.264, 1.45, 3.70, 0, GLOW, { rect: R(s < 0 ? 'cyan' : 'magenta'), skip: 'Y' });
  k.tube([[s * (X - 0.085), 0.20, 0.29], [s * (X - 0.085), 0.20, 4.90]], 0.022, 6, CABLE);
  // Knee brace.
  for (const y of [-HY, HY]) k.bar([s * X, y, 4.28], [s * (X - 0.58), y, Z0], 0.045, 0.06, 0.008, STEEL, NOCAP);
}

// ---- Boxed Warren truss ---------------------------------------------------------------------------------------
for (const y of [-HY, HY]) {
  for (const z of [Z0, Z1]) k.box(-3.80, 3.80, y - 0.040, y + 0.040, z - 0.045, z + 0.045, 0.010, STEEL, { uv: 0.7 });
  const n = 12;
  const L = 7.0 / n;
  for (let i = 0; i < n; i++) {
    const [a, b] = i % 2 ? [Z1 - 0.04, Z0 + 0.04] : [Z0 + 0.04, Z1 - 0.04];
    k.bar([-3.5 + i * L, y, a], [-3.5 + (i + 1) * L, y, b], 0.040, 0.045, 0, STEEL, NOCAP);
  }
  // Gusset plates at the panel points.
  for (let i = 1; i < n; i += 1) {
    const x = -3.5 + i * L;
    const z = i % 2 ? Z1 - 0.075 : Z0 + 0.075;
    k.box(x - 0.085, x + 0.085, y + Math.sign(y) * 0.020 - 0.008, y + Math.sign(y) * 0.020 + 0.008, z - 0.05, z + 0.05, 0, STEEL);
  }
}
for (let i = 0; i <= 12; i += 2) {
  const x = -3.5 + (i * 7) / 12;
  for (const z of [Z0, Z1]) k.box(x - 0.022, x + 0.022, -HY, HY, z - 0.022, z + 0.022, 0, STEEL, { skip: 'yY' });
}
// Cable tray and walkway planks inside the truss.
k.box(-3.52, 3.52, -0.13, 0.13, Z0 + 0.022, Z0 + 0.040, 0, STEEL, NOCAP);
for (const y of [-0.13, 0.13]) k.box(-3.52, 3.52, y - 0.008, y + 0.008, Z0 + 0.022, Z0 + 0.10, 0, STEEL, NOCAP);
for (const [y, r] of [[-0.075, 0.032], [0.0, 0.040], [0.080, 0.028]]) k.tube([[-3.6, y, Z0 + 0.04 + r], [3.6, y, Z0 + 0.04 + r]], r, 6, CABLE);
// Top handrail lights and beacons.
k.box(-3.55, 3.55, -HY - 0.050, -HY - 0.040, Z1 - 0.010, Z1 + 0.010, 0, GLOW, { rect: R('magenta'), skip: 'Y' });
for (const s of [-1, 1]) {
  k.at([s * X, 0, 5.505], null, () => {
    k.turn([[0.07, 0], [0.07, 0.025], [0.045, 0.030]], 8, STEEL);
    k.turn([[0.042, 0.025], [0.042, 0.070], [0.020, 0.095], [0, 0.095]], 8, GLOW, { rect: R('red'), crease: 70 });
  });
  k.box(s * X - 0.10, s * X + 0.10, -0.29, 0.29, 5.485, 5.51, 0.006, STEEL);
}

// ---- Sagging cables: front and rear bundles with different spans ------------------------------------------------
const cable = (a, b, sag, r, n = 12) => k.tube(sagPath(a, b, sag, n), r, 6, CABLE);
const y0 = -HY - 0.07;
cable([-3.60, y0, 5.02], [3.60, y0, 5.12], 0.52, 0.026, 18);
cable([-3.60, y0 - 0.04, 5.30], [1.10, y0 - 0.02, 4.98], 0.50, 0.018, 14);
cable([-1.20, y0 - 0.03, 5.00], [3.60, y0 - 0.05, 5.34], 0.62, 0.020, 14);
cable([-3.60, -y0, 5.20], [3.60, -y0, 4.98], 0.60, 0.024, 16);
cable([-2.40, -y0 + 0.03, 4.92], [0.80, -y0 + 0.03, 4.92], 0.34, 0.015, 10);
cable([0.30, -y0 + 0.05, 5.40], [3.60, -y0 + 0.05, 5.10], 0.56, 0.016, 12);
// Insulator clamps where the bundles land on the truss.
for (const [x, y, z] of [[1.10, y0, 4.98], [-1.20, y0, 5.00], [-2.40, -y0, 4.92], [0.80, -y0, 4.92]]) k.box(x - 0.035, x + 0.035, y - 0.045, y + 0.045, z - 0.05, z + 0.05, 0.010, PAINT);

// ---- Junction boxes --------------------------------------------------------------------------------------------
for (const [x, w, h] of [[-2.35, 0.24, 0.40], [2.62, 0.19, 0.34]]) {
  const f = -HY - 0.04;
  k.box(x - w, x + w, f - 0.20, f, 5.16 - h / 2, 5.16 + h / 2, 0.020, PAINT, { uv: 0.9 });
  k.box(x - w + 0.03, x + w - 0.03, f - 0.212, f - 0.198, 5.16 - h / 2 + 0.04, 5.16 + h / 2 - 0.04, 0.006, STEEL, { skip: 'Y' });
  for (const [i, c] of ['green', 'amber', 'cyan'].entries()) k.box(x - w + 0.07 + i * 0.06, x - w + 0.105 + i * 0.06, f - 0.218, f - 0.210, 5.25, 5.272, 0, GLOW, { rect: R(c), skip: 'Y' });
  for (let i = 0; i < 3; i++) k.box(x - w + 0.07, x + w - 0.07, f - 0.220, f - 0.210, 5.04 + i * 0.045, 5.062 + i * 0.045, 0.003, PAINT, { skip: 'Y' });
  k.tube(roundPath([[x + w * 0.5, f - 0.10, 5.16 - h / 2], [x + w * 0.5, f - 0.10, 4.82], [x + w * 0.5 + 0.22, 0, 4.74], [x + w * 0.5 + 0.22, 0, 4.90]], 0.07, 2), 0.018, 6, CABLE);
}

// ---- Central guidance board, double sided ------------------------------------------------------------------------
k.box(-0.74, 0.74, -HY - 0.17, -HY - 0.05, 4.93, 5.41, 0.020, STEEL);
k.front(-0.69, 0.69, 4.96, 5.38, -HY - 0.173, R('board'), GLOW);
k.box(-0.78, 0.78, -HY - 0.23, -HY - 0.04, 5.41, 5.44, 0.007, STEEL);
k.at([0, 0, 0], [[-1, 0, 0], [0, -1, 0], [0, 0, 1]], () => {
  k.box(-0.74, 0.74, -HY - 0.15, -HY - 0.05, 4.93, 5.41, 0.020, STEEL);
  k.front(-0.69, 0.69, 4.96, 5.38, -HY - 0.153, R('board'), GLOW);
});

// ---- Hanging pods: lowest point 4.22 m ----------------------------------------------------------------------------
const lantern = (x, y, s, drop) => {
  const top = Z0 - 0.045;
  k.tube([[x, y, top], [x, y, top - drop]], 0.008, 5, CABLE);
  k.at([x, y, top - drop - 0.40 * s], null, () => {
    k.turn([[0, 0.0], [0.07 * s, 0.0], [0.08 * s, 0.03 * s]], 10, STEEL);
    k.turn([[0.08 * s, 0.03 * s], [0.145 * s, 0.10 * s], [0.160 * s, 0.19 * s], [0.145 * s, 0.28 * s], [0.08 * s, 0.35 * s]], 12, GLOW, { rect: R('paper'), crease: 60 });
    k.turn([[0.088 * s, 0.345 * s], [0.088 * s, 0.375 * s], [0.03 * s, 0.40 * s], [0, 0.40 * s]], 10, STEEL);
  });
};
lantern(-1.72, -0.10, 1.0, 0.16);
lantern(-1.30, 0.12, 0.75, 0.08);
lantern(1.62, -0.06, 1.05, 0.15);
lantern(2.08, 0.14, 0.72, 0.20);
lantern(-2.95, 0.02, 0.70, 0.12);
// Three-aspect signal pod with visors.
const signal = (x, turnDeg) => k.at([x, 0, 0], rot('z', turnDeg), () => {
  k.box(-0.018, 0.018, -0.018, 0.018, 4.74, Z0, 0, STEEL, { skip: 'zZ' });
  k.box(-0.25, 0.25, -0.075, 0.075, 4.53, 4.75, 0.022, STEEL, { uv: 1 });
  for (const [i, c] of ['red', 'amber', 'cyan'].entries()) {
    k.at([-0.155 + i * 0.155, -0.075, 4.64], FRAME.zToFront, () => {
      k.turn([[0.062, 0], [0.062, 0.050], [0.052, 0.050], [0.050, 0.008]], 10, STEEL);
      k.turn([[0.050, 0.008], [0.028, 0.022], [0, 0.026]], 10, GLOW, { rect: R(c), crease: 60 });
    });
  }
});
signal(0.62, 0);
signal(-0.40, 180);

return exportAsset(k, 'CyberCableArch', 'cyber_cable_arch', [steel, rubber, enamel, foot, glow], typeof params === 'undefined' ? null : params);
