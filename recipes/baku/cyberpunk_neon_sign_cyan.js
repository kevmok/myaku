// Baku recipe: assets/showcase/cyberpunk/cyber_neon_sign_cyan.glb
// Horizontal wall sign: サイバー in electric cyan on a notched cabinet with an amber chevron end cap.
// It stands off the wall on rear brackets (back plane +Y). 1.72 x 0.62 x 0.26 m, base at z = 0.

import { Atlas, Kit, NEON, exportAsset, metal, resetEmptyScene, roundPath } from './cyberpunk_kit.js';

await resetEmptyScene();
const { cyan, amber, magenta } = NEON;
const PANEL = [0.008, 0.028, 0.055];

const atlas = new Atlas(256);
for (const [n, c] of [['cyan', cyan], ['amber', amber], ['magenta', magenta]]) atlas.swatch(n, c);
const main = atlas.cell('main', 0, 152, 256, 104, 1.20, 0.4875).fill(PANEL).light(0.6, 0.24, 0.75, [0, 0.06, 0.10], 0.4);
main.frame(0.022, 0.0065, cyan, 0.04, { halo: 2.2 });
['サ', 'イ', 'バ', 'ー'].forEach((g, i) => main.glyph(g, 0.085 + i * 0.268, 0.095, 0.225, 0.30, 0.0145, cyan, { halo: 2.2 }));
const cap = atlas.cell('cap', 0, 60, 84, 84, 0.34, 0.34).fill([0.05, 0.02, 0.012]);
for (let i = 0; i < 3; i++) cap.neon([[0.06 + i * 0.085, 0.05], [0.15 + i * 0.085, 0.17], [0.06 + i * 0.085, 0.29]], 0.013, i === 1 ? magenta : amber, { halo: 1.8 });

const glow = atlas.material('neon_sign_cyan_tubes', 7.5, { roughness: 0.22 });
const steel = metal('neon_sign_cyan_iron', { base: [0.30, 0.31, 0.35], metallic: 0.75, rough: 0.42, rust: 0.4, seed: 601 });
const shell = metal('neon_sign_cyan_shell', { base: [0.13, 0.20, 0.25], metallic: 0.5, rough: 0.36, rust: 0.15, seams: 2, seed: 607 });
const [GLOW, STEEL, SHELL] = [0, 1, 2];
const R = (n) => atlas.rect(n);

const k = new Kit();
k.box(-0.86, 0.44, -0.07, 0.06, 0.055, 0.565, 0.025, SHELL, { uv: 1.3 });
k.front(-0.81, 0.39, 0.075, 0.545, -0.074, R('main'), GLOW);
// Retaining rim.
for (const [x0, x1, z0, z1] of [[-0.86, 0.44, 0.545, 0.575], [-0.86, 0.44, 0.045, 0.075], [-0.86, -0.81, 0.07, 0.55], [0.39, 0.44, 0.07, 0.55]]) k.box(x0, x1, -0.10, -0.06, z0, z1, 0.007, STEEL);
// Chevron end cap, thinner and lower, joined by two collars.
k.box(0.49, 0.86, -0.055, 0.045, 0.12, 0.50, 0.022, SHELL, { uv: 1.3 });
k.front(0.515, 0.835, 0.15, 0.47, -0.058, R('cap'), GLOW);
for (const z of [0.47, 0.13]) k.box(0.49, 0.86, -0.075, -0.05, z, z + 0.02, 0.004, STEEL);
for (const z of [0.22, 0.40]) k.box(0.43, 0.50, -0.03, 0.03, z - 0.025, z + 0.025, 0.006, STEEL, { skip: 'xX' });
// Free-standing tubes above and below, clipped by ceramic holders.
k.tube(roundPath([[-0.78, -0.02, 0.56], [-0.78, -0.06, 0.60], [0.36, -0.06, 0.60], [0.36, -0.02, 0.56]], 0.02, 2), 0.010, 6, GLOW, { rect: R('cyan') });
k.tube(roundPath([[-0.78, -0.02, 0.06], [-0.78, -0.06, 0.018], [0.36, -0.06, 0.018], [0.36, -0.02, 0.06]], 0.02, 2), 0.010, 6, GLOW, { rect: R('amber') });
for (const x of [-0.55, -0.21, 0.13]) for (const z of [0.572, 0.0]) k.box(x - 0.014, x + 0.014, -0.074, -0.03, z, z + 0.048, 0.004, STEEL);
// Rear stand-offs: wall plates, arms, diagonal struts and transformer box.
for (const x of [-0.62, 0.20]) {
  k.box(x - 0.055, x + 0.055, 0.135, 0.156, 0.08, 0.54, 0.006, STEEL);
  for (const z of [0.16, 0.46]) k.box(x - 0.022, x + 0.022, 0.05, 0.14, z - 0.02, z + 0.02, 0.005, STEEL, { skip: 'yY' });
  k.bar([x, 0.06, 0.18], [x, 0.14, 0.44], 0.018, 0.018, 0.003, STEEL, { skip: 'xX' });
}
k.box(-0.36, -0.06, 0.055, 0.13, 0.20, 0.40, 0.014, STEEL, { skip: 'y' });
k.tube(roundPath([[-0.06, 0.09, 0.30], [0.10, 0.09, 0.30], [0.40, 0.09, 0.24], [0.66, 0.02, 0.24]], 0.05, 2), 0.011, 6, STEEL);
for (let i = 0; i < 6; i++) k.box(-0.70 + i * 0.19, -0.60 + i * 0.19, -0.02, 0.03, 0.558, 0.576, 0.003, STEEL, { skip: 'z' });

return exportAsset(k, 'CyberNeonSignCyan', 'cyber_neon_sign_cyan', [glow, steel, shell], typeof params === 'undefined' ? null : params);
