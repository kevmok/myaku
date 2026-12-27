// Baku recipe: assets/showcase/cyberpunk/cyber_vending.glb
// Street vending kiosk: titanium shell, backlit cabinet with three shelves of modelled cans and packs,
// ドリンク header, payment column and a lit pickup tray. 1.15 x 2.05 x 0.78 m, base at z = 0.

import {
  Atlas, Kit, NEON, exportAsset, hash2, metal, mix3, resetEmptyScene, roundPath, scale3,
} from './cyberpunk_kit.js';

await resetEmptyScene();
const { cyan, magenta, amber, green, red, violet, white } = NEON;
const BRANDS = [cyan, magenta, amber, green, red, violet];

const atlas = new Atlas(256);
for (const [n, c] of [['cyan', cyan], ['magenta', magenta], ['amber', amber], ['green', green], ['red', red], ['white', white], ['dim', [0.10, 0.18, 0.26]]]) atlas.swatch(n, c);
const back = atlas.cell('back', 0, 128, 128, 128, 0.80, 0.98);
back.fill((x, y) => scale3(mix3([0.05, 0.30, 0.50], [0.32, 0.72, 0.90], (y * 3 / 0.98) % 1), 0.75));
for (let i = 0; i < 3; i++) back.rect(0, 0.30 + i * 0.327, 0.80, 0.318 + i * 0.327, [0.9, 1, 1]);
const head = atlas.cell('head', 0, 72, 200, 52, 1.0, 0.21).fill([0.05, 0.01, 0.09]).light(0.5, 0.1, 0.6, [0.10, 0.0, 0.12], 0.2);
head.frame(0.014, 0.005, magenta, 0.03, { halo: 1.8 });
['ド', 'リ', 'ン', 'ク'].forEach((g, i) => head.glyph(g, 0.13 + i * 0.20, 0.045, 0.145, 0.125, 0.0085, cyan, { halo: 2 }));
// Six can wraps in one row: body colour, white swash, dark band, one tall 30 px strip each.
BRANDS.forEach((c, i) => {
  const can = atlas.cell(`can${i}`, 132 + (i % 4) * 31, 192 - Math.floor(i / 4) * 64, 30, 62, 1, 2);
  can.fill((x, y) => mix3(scale3(c, 0.55), c, y / 2));
  can.rect(0, 0, 1, 0.16, [0.35, 0.4, 0.45]).rect(0, 1.84, 1, 2, [0.6, 0.65, 0.7]);
  can.neon([[0.0, 0.5], [0.35, 0.9], [0.65, 0.8], [1, 1.35]], 0.09, white, { halo: 0.2, core: 0 });
  can.disc(0.5, 1.45, 0.17, scale3(c, 0.12)).rect(0.2, 0.28, 0.8, 0.38, scale3(c, 0.15));
});
const pay = atlas.cell('pay', 196, 128, 28, 58, 0.17, 0.34).fill([0.0, 0.07, 0.11]);
pay.rect(0.02, 0.22, 0.15, 0.32, scale3(cyan, 0.75)).rect(0.035, 0.24, 0.10, 0.26, [0, 0.1, 0.14]).rect(0.035, 0.28, 0.13, 0.295, [0, 0.1, 0.14]);
for (let i = 0; i < 9; i++) pay.rect(0.025 + (i % 3) * 0.045, 0.045 + Math.floor(i / 3) * 0.052, 0.055 + (i % 3) * 0.045, 0.078 + Math.floor(i / 3) * 0.052, i === 2 ? green : [0.6, 0.85, 0.95]);

const shell = metal('vending_titanium', { base: [0.45, 0.47, 0.55], metallic: 0.5, rough: 0.30, rust: 0.08, seed: 701, coat: 0.35 });
const trim = metal('vending_trim', { base: [0.13, 0.14, 0.18], metallic: 0.6, rough: 0.38, rust: 0.1, seed: 709 });
const glow = atlas.material('vending_glow', 5.0, { roughness: 0.25 });
const [SHELL, TRIM, GLOW] = [0, 1, 2];
const R = (n) => atlas.rect(n);

const k = new Kit();
const F = -0.33;
// Body: front wall with recesses for the display and the tray, wrapped by rounded shoulders.
k.wall(-0.53, 0.53, 0.10, 1.76, F, [[-0.47, 0.25, 0.72, 1.66, 0.26, { rect: R('back'), mat: GLOW }], [-0.41, 0.19, 0.30, 0.54, 0.20]], SHELL, 0.8, TRIM);
k.box(-0.565, -0.52, F - 0.045, 0.39, 0.08, 1.98, 0.025, SHELL, { uv: 0.8 });
k.box(0.52, 0.565, F - 0.045, 0.39, 0.08, 1.98, 0.025, SHELL, { uv: 0.8 });
k.box(-0.53, 0.53, 0.33, 0.38, 0.08, 1.98, 0.02, TRIM, { skip: 'xXy' });
k.box(-0.53, 0.53, F - 0.03, 0.34, 1.76, 2.00, 0.02, SHELL, { skip: 'xXY' });
k.box(-0.56, 0.56, F - 0.02, 0.36, 1.98, 2.05, 0.028, TRIM, { skip: 'z' });
k.box(-0.53, 0.53, F - 0.02, 0.34, 0.05, 0.11, 0.012, TRIM, { skip: 'xX' });
for (const x of [-0.46, 0.46]) for (const y of [-0.27, 0.29]) k.box(x - 0.05, x + 0.05, y - 0.05, y + 0.05, 0, 0.06, 0.012, TRIM, { skip: 'Z' });
k.front(-0.50, 0.50, 1.775, 1.985, F - 0.033, R('head'), GLOW);
// Display bezel.
for (const [x0, x1, z0, z1] of [[-0.50, 0.28, 1.65, 1.70], [-0.50, 0.28, 0.67, 0.73], [-0.505, -0.455, 0.72, 1.66], [0.235, 0.285, 0.72, 1.66]]) k.box(x0, x1, F - 0.028, F + 0.02, z0, z1, 0.010, TRIM, { skip: 'Y' });
k.box(-0.455, 0.235, F + 0.01, F + 0.04, 1.625, 1.645, 0, GLOW, { rect: R('white'), skip: 'Z' });
// Shelves with cans, bottles and packs.
for (let row = 0; row < 3; row++) {
  const z = 0.745 + row * 0.302;
  k.box(-0.47, 0.25, F + 0.03, F + 0.22, z - 0.016, z, 0.003, TRIM, { skip: 'xXY' });
  k.box(-0.46, 0.24, F + 0.022, F + 0.03, z - 0.014, z - 0.002, 0, GLOW, { rect: R(['magenta', 'cyan', 'amber'][row]), skip: 'Y' });
  for (let i = 0; i < 6; i++) {
    const x = -0.405 + i * 0.118;
    const brand = R(`can${(i * 5 + row * 2) % 6}`);
    const kind = Math.floor(hash2(i, row, 713) * 3);
    k.at([x, F + 0.12, z], null, () => {
      if (kind === 0) k.turn([[0.034, 0], [0.041, 0.012], [0.041, 0.165], [0.032, 0.182], [0, 0.182]], 8, GLOW, { rect: brand, crease: 95 });
      else if (kind === 1) k.turn([[0.038, 0], [0.038, 0.13], [0.016, 0.185], [0.016, 0.225], [0, 0.225]], 8, GLOW, { rect: brand, crease: 95 });
      else k.box(-0.042, 0.042, -0.035, 0.035, 0, 0.17, 0, GLOW, { rect: brand, skip: 'zY' });
    });
    k.box(x - 0.026, x + 0.026, F + 0.008, F + 0.02, z - 0.040, z - 0.022, 0, GLOW, { rect: R(hash2(i, row, 5) > 0.8 ? 'red' : 'green'), skip: 'Y' });
  }
}
// Pickup tray with a half-open flap and a dropped can.
for (const [x0, x1, z0, z1] of [[-0.44, 0.22, 0.53, 0.57], [-0.44, 0.22, 0.27, 0.31], [-0.445, -0.40, 0.30, 0.54], [0.18, 0.225, 0.30, 0.54]]) k.box(x0, x1, F - 0.03, F + 0.02, z0, z1, 0.009, TRIM, { skip: 'Y' });
k.box(-0.39, 0.17, F + 0.10, F + 0.17, 0.525, 0.539, 0, GLOW, { rect: R('cyan'), skip: 'Z' });
k.bar([-0.11, F + 0.03, 0.525], [-0.11, F + 0.10, 0.42], 0.55, 0.012, 0.003, SHELL);
k.at([-0.20, F + 0.07, 0.342], [[0, 0, 1], [0, 1, 0], [-1, 0, 0]], () => k.turn([[0, 0], [0.034, 0], [0.041, 0.012], [0.041, 0.165], [0.032, 0.182], [0, 0.182]], 8, GLOW, { rect: R('can1'), crease: 95 }));
// Payment column: screen with keypad, card slit, coin slot, chip-reader LED bar.
k.box(0.315, 0.505, F - 0.022, F, 0.95, 1.66, 0.012, TRIM, { skip: 'Y' });
k.front(0.325, 0.495, 1.29, 1.63, F - 0.025, R('pay'), GLOW);
k.box(0.34, 0.48, F - 0.045, F - 0.02, 1.18, 1.245, 0.008, SHELL, { skip: 'Y' });
k.box(0.355, 0.465, F - 0.048, F - 0.044, 1.205, 1.217, 0, GLOW, { rect: R('green'), skip: 'Y' });
k.box(0.39, 0.43, F - 0.035, F - 0.02, 1.05, 1.13, 0.006, SHELL, { skip: 'Y' });
k.box(0.405, 0.415, F - 0.038, F - 0.034, 1.065, 1.115, 0, GLOW, { rect: R('amber'), skip: 'Y' });
k.box(0.335, 0.485, F - 0.028, F - 0.02, 0.985, 1.003, 0, GLOW, { rect: R('magenta'), skip: 'Y' });
for (let i = 0; i < 6; i++) k.box(0.33, 0.49, F - 0.014, F, 0.36 + i * 0.075, 0.395 + i * 0.075, 0.006, TRIM, { skip: 'Y' });
// Edge light bars, side intakes and panel seams.
for (const s of [-1, 1]) {
  k.box(s * 0.543 - 0.010, s * 0.543 + 0.010, F - 0.050, F - 0.044, 0.20, 1.92, 0, GLOW, { rect: R(s < 0 ? 'cyan' : 'magenta'), skip: 'Y' });
  const [a, b] = s < 0 ? [-0.574, -0.565] : [0.565, 0.574];
  for (let i = 0; i < 6; i++) k.box(a, b, -0.10, 0.24, 1.36 + i * 0.075, 1.40 + i * 0.075, 0, TRIM, { skip: s < 0 ? 'X' : 'x' });
  k.box(a, b, -0.18, 0.28, 0.28, 0.98, 0, TRIM, { skip: s < 0 ? 'X' : 'x', uv: 1 });
  k.box(s < 0 ? -0.575 : 0.565, s < 0 ? -0.565 : 0.575, -0.14, 0.24, 1.10, 1.13, 0, GLOW, { rect: R(s < 0 ? 'cyan' : 'magenta'), skip: s < 0 ? 'X' : 'x' });
}
k.tube(roundPath([[0.40, 0.375, 1.70], [0.40, 0.375, 0.20], [0.30, 0.375, 0.10]], 0.05, 2), 0.013, 5, TRIM);

return exportAsset(k, 'CyberVending', 'cyber_vending', [shell, trim, glow], typeof params === 'undefined' ? null : params);
