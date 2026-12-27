// Baku recipe: assets/showcase/cyberpunk/cyber_storefront_a.glb
// Brutalist ramen and electronics shop. The bay is a real 1.1 m deep room: back wall shelving, hanging
// lamps, counter, stools and a menu board behind a half-raised roller shutter.
// 4.8 wide x 6.2 tall x 2.6 m deep, base at z = 0, front faces -Y (glTF +Z).

import {
  Atlas, FRAME, Kit, NEON, concrete, exportAsset, hash2, lerp, metal, mix3, resetEmptyScene, rot, roundPath,
  scale3,
} from './cyberpunk_kit.js';

await resetEmptyScene();
const { amber, warm, cyan, magenta, red } = NEON;

const atlas = new Atlas(256);
for (const [n, c] of [['cyan', cyan], ['magenta', magenta], ['amber', amber], ['warm', warm], ['red', red],
  ['lamp', [1, 0.86, 0.62]], ['dimwarm', scale3(warm, 0.42)], ['dark', [0.03, 0.03, 0.05]]]) atlas.swatch(n, c);

// Back wall of the shop: lit niche shelving packed with bottles, bowls and boxed electronics.
const room = atlas.cell('room', 0, 132, 192, 124, 3.0, 2.0);
room.fill((x, y) => mix3([0.30, 0.13, 0.05], [0.62, 0.34, 0.14], Math.min(1, y / 1.7)));
for (const lx of [0.5, 1.5, 2.5]) room.light(lx, 1.75, 0.75, [0.42, 0.27, 0.11], 0.9);
[0.72, 1.08, 1.44].forEach((sy, row) => {
  room.rect(0.08, sy - 0.02, 2.92, sy + 0.012, [0.10, 0.04, 0.02]);
  room.rect(0.08, sy + 0.30, 2.92, sy + 0.315, row === 1 ? cyan : [1, 0.80, 0.48]);
  let x = 0.13;
  for (let i = 0; x < 2.82; i++) {
    const r = hash2(i, row, 71);
    const w = 0.045 + hash2(i, row, 72) * 0.07;
    const h = 0.10 + hash2(i, row, 73) * 0.15;
    const c = [amber, [0.16, 0.05, 0.03], [0.95, 0.78, 0.5], cyan, [0.10, 0.04, 0.03], red, NEON.green][Math.floor(r * 7)];
    if (r > 0.86) room.disc(x + 0.07, sy + 0.06, 0.07, [0.12, 0.05, 0.03], 0.055);
    else {
      room.rect(x, sy + 0.012, x + w, sy + 0.012 + h, scale3(c, 0.72));
      room.rect(x + w * 0.3, sy + h, x + w * 0.7, sy + h + 0.04, scale3(c, 0.45));
      room.rect(x, sy + h * 0.35, x + w, sy + h * 0.6, mix3(c, [1, 0.9, 0.7], 0.55));
    }
    x += w + 0.028 + hash2(i, row, 74) * 0.05;
  }
});
// Cook silhouette with headband in front of the shelves.
const ink = [0.055, 0.022, 0.016];
room.disc(1.92, 1.20, 0.105, ink, 0.125).rect(1.81, 1.235, 2.03, 1.27, [0.85, 0.75, 0.6])
  .rect(1.87, 0.98, 1.97, 1.12, ink).disc(1.92, 0.83, 0.25, ink, 0.20).rect(1.67, 0.0, 2.17, 0.84, ink)
  .rect(0, 0, 3.0, 0.40, [0.12, 0.05, 0.025]);

// Menu board: steaming bowl, dish names as bars and prices as pips.
const menu = atlas.cell('menu', 194, 160, 62, 96, 0.8, 1.25).fill([0.10, 0.035, 0.012]);
menu.frame(0.035, 0.012, amber, 0, { halo: 1.4 });
menu.disc(0.40, 0.93, 0.21, amber, 0.15).rect(0.12, 0.95, 0.68, 1.14, [0.10, 0.035, 0.012])
  .rect(0.16, 0.925, 0.64, 0.96, [1, 0.92, 0.7]);
for (const x of [0.29, 0.40, 0.51]) menu.neon([[x, 0.99], [x + 0.03, 1.04], [x - 0.01, 1.09], [x + 0.02, 1.15]], 0.010, warm, { halo: 1 });
for (let i = 0; i < 5; i++) {
  const y = 0.63 - i * 0.115;
  menu.rect(0.10, y, 0.28 + hash2(i, 1, 9) * 0.20, y + 0.05, [1, 0.86, 0.55]);
  menu.rect(0.57, y, 0.70, y + 0.05, i % 2 ? cyan : red);
}

// ラーメン shop sign, cyan slit window and stacked electronics ad.
const sign = atlas.cell('sign', 0, 70, 168, 60, 2.5, 0.55).fill([0.13, 0.03, 0.012]).light(1.25, 0.28, 1.5, [0.17, 0.05, 0.0], 0.5);
sign.frame(0.035, 0.012, red, 0.05, { halo: 1.6 });
['ラ', 'ー', 'メ', 'ン'].forEach((g, i) => sign.glyph(g, 0.24 + i * 0.52, 0.10, 0.42, 0.35, 0.027, amber, { halo: 1.7 }));
const slit = atlas.cell('slit', 170, 70, 40, 88, 0.4, 1.15);
slit.fill((x, y) => {
  const blind = (y * 14) % 1 < 0.2 ? 0.5 : 1;
  return scale3(mix3([0, 0.36, 0.52], [0.35, 1, 1], y / 1.15), blind * lerp(0.75, 1, hash2(Math.floor(y * 14), 2, 5)));
});
slit.rect(0.19, 0, 0.21, 1.15, [0, 0.05, 0.08]).disc(0.28, 0.32, 0.075, [0, 0.10, 0.14], 0.09).rect(0.18, 0, 0.38, 0.25, [0, 0.10, 0.14]);
// Second window: blind pulled up over a shelf of plants.
const slit2 = atlas.cell('slit2', 0, 10, 32, 58, 0.4, 1.15);
slit2.fill((x, y) => (y > 0.72 ? scale3([0.05, 0.62, 0.72], (y * 16) % 1 < 0.25 ? 0.45 : 0.8) : mix3([0, 0.30, 0.42], [0.45, 1, 1], y / 0.72)));
slit2.rect(0.19, 0, 0.21, 1.15, [0, 0.05, 0.08]).rect(0, 0.20, 0.4, 0.23, [0, 0.08, 0.12]);
for (const [x, r] of [[0.09, 0.07], [0.30, 0.09]]) slit2.disc(x, 0.34, r, [0, 0.16, 0.13], 0.10).rect(x - 0.03, 0.22, x + 0.03, 0.28, [0, 0.07, 0.10]);
const ad = atlas.cell('ad', 212, 70, 44, 88, 0.45, 0.9).fill([0.0, 0.05, 0.09]);
ad.frame(0.03, 0.010, cyan, 0.05, { halo: 1.2 });
ad.rect(0.12, 0.48, 0.33, 0.69, [0.0, 0.42, 0.50]).rect(0.17, 0.53, 0.28, 0.64, [0.75, 1, 1]);
for (let i = 0; i < 4; i++) {
  ad.rect(0.135 + i * 0.05, 0.69, 0.155 + i * 0.05, 0.75, cyan).rect(0.135 + i * 0.05, 0.42, 0.155 + i * 0.05, 0.48, cyan);
}
for (let i = 0; i < 3; i++) ad.rect(0.10, 0.12 + i * 0.09, 0.35 - i * 0.06, 0.16 + i * 0.09, i === 1 ? magenta : [0.7, 1, 1]);

const conc = concrete('storefront_a_concrete', { tint: [0.47, 0.48, 0.52], ribs: 8, seed: 11 });
const steel = metal('storefront_a_gunmetal', { base: [0.34, 0.36, 0.41], metallic: 0.7, rough: 0.40, rust: 0.40, seed: 31 });
const copper = metal('storefront_a_copper', { base: [0.62, 0.34, 0.21], metallic: 0.95, rough: 0.34, size: 32, seed: 47 });
const paint = metal('storefront_a_enamel', { base: [0.22, 0.36, 0.37], metallic: 0.2, rough: 0.46, rust: 0.8, seed: 59 });
const glow = atlas.material('storefront_a_glow', 4.5);
const [CONC, STEEL, COPPER, PAINT, GLOW] = [0, 1, 2, 3, 4];
const R = (n) => atlas.rect(n);

const k = new Kit();
const F = -0.50; // main wall plane
const BACK = 1.30;

// ---- Shell -------------------------------------------------------------------------------------
const slits = [[-1.72, -1.34], [-1.08, -0.70], [-0.44, -0.06], [1.86, 2.16]];
k.wall(-2.4, 2.4, 0, 5.72, F, [
  [-1.95, 0.95, 0.42, 2.78, 1.10, { rect: R('room'), mat: GLOW }],
  [1.22, 2.02, 0.12, 2.42, 0.22],
  ...slits.map(([a, b], i) => [a, b, 4.18, 5.24, 0.20, { rect: R(i === 1 ? 'slit' : 'slit2'), mat: GLOW }]),
], CONC, 0.5);
k.addQuad([2.4, F, 0], [2.4, BACK, 0], [2.4, BACK, 5.72], [2.4, F, 5.72], [0, 0], [0.9, 0], [0.9, 2.86], [0, 2.86], CONC);
k.addQuad([-2.4, BACK, 0], [-2.4, F, 0], [-2.4, F, 5.72], [-2.4, BACK, 5.72], [0, 0], [0.9, 0], [0.9, 2.86], [0, 2.86], CONC);
k.addQuad([2.4, BACK, 0], [-2.4, BACK, 0], [-2.4, BACK, 5.72], [2.4, BACK, 5.72], [0, 0], [2.4, 0], [2.4, 2.86], [0, 2.86], CONC);

// Plinth, corner piers and the steel portal around bay and door.
k.box(-2.40, 1.12, F - 0.14, F, 0, 0.34, 0.03, CONC, { skip: 'Yz' });
k.box(1.10, 2.14, F - 0.20, F + 0.20, 0, 0.12, 0.02, CONC, { skip: 'Yz' });
for (const [a, b] of [[-2.40, -2.04], [2.12, 2.40]]) k.box(a, b, F - 0.12, F, 0.30, 5.60, 0.035, CONC, { skip: 'YzZ' });
k.box(-2.04, 2.12, F - 0.10, F, 2.80, 3.02, 0.02, STEEL, { skip: 'Y' });
k.box(-2.04, -1.93, F - 0.08, F + 0.10, 0.34, 2.80, 0.015, STEEL, { skip: 'YzZ' });
k.box(0.93, 1.12, F - 0.08, F + 0.10, 0.34, 2.80, 0.015, STEEL, { skip: 'YzZ' });
k.box(-2.04, 1.12, F - 0.16, F + 0.10, 0.34, 0.45, 0.018, STEEL, { skip: 'z' });

// ---- Shop interior -----------------------------------------------------------------------------
k.box(-1.95, 0.95, F + 0.30, F + 0.62, 0.42, 1.06, 0.01, STEEL, { skip: 'xXzYZ' });
k.box(-1.95, 0.95, F + 0.22, F + 0.68, 1.06, 1.12, 0.012, COPPER, { skip: 'xX' });
k.box(-1.93, 0.93, F + 0.285, F + 0.302, 0.97, 1.00, 0, GLOW, { rect: R('amber'), skip: 'xXY' });
for (const x of [-1.55, -0.95, -0.35, 0.25]) {
  k.at([x, F + 0.10, 0.42], null, () => {
    k.turn([[0.10, 0], [0.018, 0.03], [0.018, 0.40], [0.12, 0.41], [0.12, 0.45], [0, 0.46]], 8, STEEL, { crease: 60 });
  });
}
// Bowls and bottles on the counter, pendant lamps above it.
for (const [x, s] of [[-1.35, 1], [-0.62, 0.9], [0.45, 1.1]]) {
  k.at([x, F + 0.40, 1.12], null, () => k.turn([[0.03 * s, 0], [0.085 * s, 0.06 * s], [0.075 * s, 0.055 * s], [0, 0.045 * s]], 8, PAINT));
}
for (const x of [-1.02, -0.05, 0.10]) k.at([x, F + 0.50, 1.12], null, () => k.turn([[0.035, 0], [0.035, 0.13], [0.013, 0.17], [0.013, 0.22], [0, 0.22]], 6, COPPER));
for (const x of [-1.45, -0.5, 0.45]) {
  k.at([x, F + 0.42, 1.92], null, () => {
    k.turn([[0.14, 0], [0.05, 0.11], [0.018, 0.13], [0.018, 0.86]], 8, STEEL);
    k.turn([[0, 0.0], [0.115, 0.012]], 8, GLOW, { rect: R('lamp') });
  });
}
// Menu board hung proud of the shelves on the right.
k.box(0.20, 0.80, F + 0.86, F + 0.93, 1.24, 2.16, 0.012, STEEL, { skip: 'Y' });
k.front(0.23, 0.77, 1.27, 2.13, F + 0.855, R('menu'), GLOW);

// ---- Roller shutter ----------------------------------------------------------------------------
const slats = [];
for (let i = 0; i <= 22; i++) slats.push([F + 0.02 - (i % 2 ? 0.028 : 0), 2.30 + i * 0.0155]);
k.sweep(slats, -1.93, 0.93, PAINT, 0.5);
k.box(-1.93, 0.93, F - 0.03, F + 0.22, 2.61, 2.80, 0.03, STEEL, { skip: 'xXZ' }); // roller housing
k.box(-1.93, 0.93, F - 0.02, F + 0.06, 2.24, 2.31, 0.012, STEEL, { skip: 'xX' });
for (const x of [-0.95, -0.05]) k.box(x - 0.07, x + 0.07, F - 0.045, F - 0.018, 2.26, 2.285, 0.004, COPPER, { skip: 'Y' });

// ---- Door --------------------------------------------------------------------------------------
k.box(1.24, 2.00, F + 0.13, F + 0.22, 0.13, 2.40, 0.018, STEEL, { skip: 'Yz', uv: 0.8 });
for (const [a, b] of [[0.24, 0.92], [1.04, 1.34]]) k.box(1.34, 1.90, F + 0.105, F + 0.135, a, b, 0.02, PAINT, { skip: 'Y' });
k.box(1.34, 1.90, F + 0.10, F + 0.135, 1.46, 2.28, 0.02, STEEL, { skip: 'Y' });
k.front(1.39, 1.85, 1.51, 2.23, F + 0.098, R('ad'), GLOW);
k.tube(roundPath([[1.40, F + 0.11, 0.97], [1.40, F + 0.05, 0.97], [1.84, F + 0.05, 0.97], [1.84, F + 0.11, 0.97]], 0.02, 2), 0.011, 6, COPPER);
for (const [a, b] of [[1.13, 1.23], [2.01, 2.11]]) k.box(a, b, F - 0.06, F + 0.04, 0.12, 2.52, 0.012, STEEL, { skip: 'YzZ' });
k.box(1.13, 2.11, F - 0.06, F + 0.04, 2.42, 2.52, 0.012, STEEL, { skip: 'Y' });
k.box(1.30, 1.94, F - 0.075, F - 0.055, 2.455, 2.485, 0.004, GLOW, { rect: R('cyan'), skip: 'Y' });

// ---- Awning: standing-seam sheet on a trussed frame, neon along the fascia ---------------------
const [ay0, az0, ay1, az1] = [F, 3.34, -1.25, 3.03];
k.prism([[ay1, az1], [ay0, az0 - 0.06], [ay0, az0], [ay1, az1 + 0.05]], -2.22, 1.16, STEEL, 0.5);
for (let i = 0; i <= 11; i++) {
  const x = -2.20 + i * 0.3045;
  k.bar([x, ay0, az0 + 0.012], [x, ay1 + 0.01, az1 + 0.058], 0.022, 0.034, 0, PAINT, { skip: 'xXz' });
}
k.box(-2.25, 1.19, ay1 - 0.03, ay1 + 0.03, az1 - 0.07, az1 + 0.085, 0.014, STEEL, { skip: '' });
k.tube([[-2.20, ay1 - 0.036, az1 - 0.03], [1.14, ay1 - 0.036, az1 - 0.03]], 0.014, 6, GLOW, { rect: R('cyan'), caps: true });
k.tube([[-2.20, ay1 - 0.036, az1 + 0.045], [1.14, ay1 - 0.036, az1 + 0.045]], 0.010, 6, GLOW, { rect: R('magenta'), caps: true });
for (const x of [-2.12, -0.53, 1.06]) {
  k.bar([x, F, 2.90], [x, ay1 + 0.06, az1 - 0.02], 0.03, 0.04, 0.006, STEEL, { skip: 'xX' });
}
for (const x of [-1.35, 0.28]) k.box(x - 0.55, x + 0.55, -1.02, -0.94, 3.055, 3.10, 0.008, GLOW, { rect: R('warm'), skip: 'Z' });

// ---- Sign box ----------------------------------------------------------------------------------
k.box(-2.02, 0.60, F - 0.24, F, 3.42, 4.02, 0.025, STEEL, { skip: 'Y', uv: 0.7 });
k.front(-1.97, 0.55, 3.465, 3.975, F - 0.243, R('sign'), GLOW);
for (const z of [3.42, 3.99]) k.box(-2.06, 0.64, F - 0.30, F - 0.20, z, z + 0.03, 0.006, COPPER, { skip: '' });
for (const x of [-2.055, 0.605]) k.box(x, x + 0.035, F - 0.29, F - 0.20, 3.45, 3.99, 0.006, COPPER, { skip: 'zZ' });

// ---- Upper storey: hooded slits, pilaster fins, string course ----------------------------------
for (const [a, b] of slits) {
  k.box(a - 0.07, b + 0.07, F - 0.17, F, 5.24, 5.31, 0.012, STEEL, { skip: 'Y' });
  k.box(a - 0.05, b + 0.05, F - 0.10, F, 4.11, 4.18, 0.012, STEEL, { skip: 'Y' });
  k.box(a - 0.045, a, F - 0.06, F, 4.18, 5.24, 0.008, STEEL, { skip: 'YzZ' });
  k.box(b, b + 0.045, F - 0.06, F, 4.18, 5.24, 0.008, STEEL, { skip: 'YzZ' });
}
for (const x of [-1.87, -1.21, -0.57, 0.12]) k.box(x - 0.05, x + 0.05, F - 0.13, F, 4.08, 5.60, 0.02, CONC, { skip: 'YZ' });
k.box(-2.40, 2.40, F - 0.16, F, 5.56, 5.74, 0.025, CONC, { skip: 'Y' });

// Parapet, coping and roof clutter.
k.box(-2.40, 2.40, F - 0.06, F + 0.14, 5.72, 6.08, 0.02, CONC, { skip: 'z' });
k.box(-2.40, 2.40, F - 0.12, F + 0.20, 6.06, 6.14, 0.018, STEEL);
for (const s of [-1, 1]) k.box(s < 0 ? -2.40 : 2.26, s < 0 ? -2.26 : 2.40, F + 0.14, BACK, 5.72, 6.02, 0.02, CONC, { skip: 'z' });
k.box(-2.40, 2.40, BACK - 0.12, BACK, 5.72, 6.02, 0.02, CONC, { skip: 'z' });
k.addQuad([-2.3, F, 5.73], [2.3, F, 5.73], [2.3, BACK, 5.73], [-2.3, BACK, 5.73], [0, 0], [2.3, 0], [2.3, 0.9], [0, 0.9], CONC);
k.box(-1.50, -0.60, 0.25, 0.90, 5.73, 6.12, 0.03, PAINT, { skip: 'z' });
for (let i = 0; i < 4; i++) k.box(-1.42, -0.68, 0.225, 0.25, 5.80 + i * 0.075, 5.835 + i * 0.075, 0.005, STEEL, { skip: 'Y' });
k.at([0.9, 0.5, 5.73], null, () => k.turn([[0.15, 0], [0.15, 0.26], [0.24, 0.29], [0.24, 0.34], [0.07, 0.44], [0, 0.44]], 10, STEEL));
k.box(-2.36, 2.36, F - 0.075, F - 0.055, 5.93, 5.955, 0.004, GLOW, { rect: R('cyan'), skip: 'Y' });

// ---- AC condenser on brackets --------------------------------------------------------------------
const [ax, az] = [1.18, 4.50];
k.box(ax - 0.46, ax + 0.46, F - 0.50, F - 0.08, az - 0.34, az + 0.34, 0.03, PAINT, { uv: 0.6 });
k.box(ax - 0.49, ax + 0.49, F - 0.53, F - 0.06, az + 0.335, az + 0.375, 0.012, STEEL);
k.at([ax - 0.12, F - 0.50, az], FRAME.zToFront, () => {
  k.turn([[0.285, 0], [0.285, 0.03], [0.255, 0.03], [0.245, -0.012]], 16, STEEL);
  k.turn([[0.255, -0.004], [0, -0.004]].map(([r, z]) => [r, z + 0.006]), 16, GLOW, { rect: R('dark') });
  for (let i = 0; i < 5; i++) {
    k.at([0, 0, 0.008], rot('z', i * 72), () => k.at([0.135, 0, 0.004], rot('x', 28), () => k.box(-0.105, 0.105, -0.05, 0.05, -0.002, 0.004, 0, STEEL, { skip: 'z' })));
  }
  k.turn([[0.055, 0.0], [0.055, 0.035], [0, 0.04]], 8, STEEL);
  for (const r of [0.11, 0.17, 0.23]) k.turn([[r + 0.004, 0.030], [r, 0.036], [r - 0.004, 0.030]], 16, STEEL);
  for (let i = 0; i < 4; i++) k.at([0, 0, 0.034], rot('z', i * 45), () => k.box(-0.262, 0.262, -0.005, 0.005, -0.004, 0.004, 0, STEEL, { skip: 'zxX' }));
});
for (let i = 0; i < 7; i++) k.box(ax + 0.22, ax + 0.41, F - 0.515, F - 0.50, az - 0.24 + i * 0.075, az - 0.205 + i * 0.075, 0.004, STEEL, { skip: 'Y' });
for (const x of [ax - 0.36, ax + 0.36]) {
  k.bar([x, F, az - 0.36], [x, F - 0.50, az - 0.36], 0.04, 0.04, 0.006, STEEL, { skip: 'x' });
  k.bar([x, F, az - 0.70], [x, F - 0.44, az - 0.38], 0.03, 0.03, 0.005, STEEL, { skip: 'xX' });
}
k.box(ax + 0.30, ax + 0.36, F - 0.512, F - 0.50, az + 0.275, az + 0.292, 0, GLOW, { rect: R('red'), skip: 'Y' });

// ---- Conduits ------------------------------------------------------------------------------------
const run = (pts, r, mat, clamps) => {
  k.tube(roundPath(pts, 0.10, 3), r, 8, mat);
  for (const [x, y, z] of clamps) k.box(x - r - 0.03, x + r + 0.03, y - r - 0.008, y + 0.06, z - 0.018, z + 0.018, 0.004, STEEL, { skip: 'Y' });
};
const py = F - 0.19;
run([[-2.29, py, 0.0], [-2.29, py, 5.40], [-2.29, F - 0.05, 5.40]], 0.034, COPPER, [[-2.29, py, 0.9], [-2.29, py, 2.2], [-2.29, py, 3.9], [-2.29, py, 5.0]]);
run([[-2.18, py, 0.0], [-2.18, py, 2.92], [-2.18, py, 4.09], [-1.95, py + 0.02, 4.09], [0.36, py + 0.02, 4.09], [0.36, py + 0.02, 4.50], [0.74, py - 0.02, 4.50]], 0.022, COPPER, [[-2.18, py, 1.5], [-2.18, py, 3.2]]);
run([[2.26, py, 0.0], [2.26, py, 5.10], [2.26, F - 0.05, 5.10]], 0.055, STEEL, [[2.26, py, 0.7], [2.26, py, 2.1], [2.26, py, 3.5], [2.26, py, 4.7]]);
run([[ax + 0.40, F - 0.25, az - 0.34], [ax + 0.40, F - 0.25, az - 0.62], [ax + 0.70, py, az - 0.72], [2.17, py, az - 0.95], [2.17, py, 0.12]], 0.017, COPPER, [[2.17, py, 1.6], [2.17, py, 2.9]]);
// Meter box and junction on the right pier.
k.box(1.30, 1.86, F - 0.16, F, 2.86, 3.34, 0.02, PAINT, { skip: 'Y' });
k.box(1.36, 1.62, F - 0.175, F - 0.155, 3.06, 3.26, 0.006, STEEL, { skip: 'Y' });
k.front(1.385, 1.595, 3.09, 3.23, F - 0.178, R('dimwarm'), GLOW);
for (const [i, c] of ['cyan', 'amber', 'red'].entries()) k.box(1.69, 1.77, F - 0.172, F - 0.158, 3.10 + i * 0.06, 3.125 + i * 0.06, 0.003, GLOW, { rect: R(c), skip: 'Y' });
// Anchor bolts on the portal lintel.
for (let i = 0; i < 8; i++) k.bolt(-1.90 + i * 0.56, F - 0.10, 2.91, 0.024, STEEL);
// Rooftop whip antenna brings the module to exactly 6.2 m.
k.tube([[2.0, 0.9, 5.73], [2.0, 0.9, 6.20]], 0.012, 6, STEEL, { caps: true });

return exportAsset(k, 'CyberStorefrontA', 'cyber_storefront_a', [conc, steel, copper, paint, glow], typeof params === 'undefined' ? null : params);
