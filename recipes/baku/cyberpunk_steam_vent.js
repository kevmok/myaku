// Baku recipe: assets/showcase/cyberpunk/cyber_steam_vent.glb
// Sidewalk exhaust box: slatted front and side louvres, an open top grate over a dark shaft, hazard
// plate, feed pipe and amber status light. Steam should rise from the centre of the top grate.
// 0.90 x 0.42 x 0.70 m (width x height x depth), base at z = 0.

import { Atlas, FRAME, Kit, NEON, exportAsset, metal, resetEmptyScene, roundPath, scale3 } from './cyberpunk_kit.js';

await resetEmptyScene();
const { amber, red, green } = NEON;
const atlas = new Atlas(64);
for (const [n, c] of [['amber', amber], ['green', green], ['red', scale3(red, 0.8)]]) atlas.swatch(n, c);
atlas.cell('ember', 36, 0, 28, 15, 1, 1).fill((x, y) => scale3([0.34, 0.10, 0.03], 0.15 + 0.85 * Math.exp(-((x - 0.5) ** 2) * 9) * (1 - y * 0.7)));
const plate = atlas.cell('plate', 0, 16, 64, 30, 0.30, 0.14).fill([0.05, 0.02, 0.01]);
for (let i = -1; i < 5; i++) plate.neon([[i * 0.07, 0], [i * 0.07 + 0.07, 0.14]], 0.011, amber, { halo: 0.3, core: 0 });
plate.rect(0.075, 0.03, 0.225, 0.11, [0.05, 0.02, 0.01]).neon([[0.11, 0.045], [0.15, 0.10], [0.19, 0.045]], 0.007, amber, { halo: 0.5, core: 0, close: true });

const shell = metal('steam_vent_enamel', { base: [0.34, 0.38, 0.40], metallic: 0.45, rough: 0.46, rust: 0.8, seed: 821 });
const trim = metal('steam_vent_iron', { base: [0.24, 0.25, 0.28], metallic: 0.7, rough: 0.44, rust: 0.5, seed: 823 });
const glow = atlas.material('steam_vent_glow', 4.5);
const [SHELL, TRIM, GLOW] = [0, 1, 2];
const R = (n) => atlas.rect(n);

const k = new Kit();
const [HW, HD, TOP] = [0.43, 0.32, 0.37];
k.box(-0.45, 0.45, -0.35, 0.35, 0, 0.05, 0.012, TRIM, { skip: 'z' });
// Four recessed louvred sides.
const side = (w, d, louvre) => {
  k.wall(-w, w, 0.05, TOP, -d, [louvre], SHELL, 1, TRIM);
  const [x0, x1, z0, z1] = louvre;
  const n = Math.round((z1 - z0) / 0.036);
  for (let i = 0; i < n; i++) {
    const z = z0 + ((i + 0.5) * (z1 - z0)) / n;
    k.at([0, -d + 0.018, z], [[1, 0, 0], [0, 0.819, 0.574], [0, -0.574, 0.819]], () => k.box(x0, x1, -0.022, 0.022, -0.003, 0.003, 0, TRIM, { skip: 'xX' }));
  }
  for (const [a, b, c, e] of [[x0 - 0.015, x1 + 0.015, z1, z1 + 0.015], [x0 - 0.015, x1 + 0.015, z0 - 0.015, z0]]) k.box(a, b, -d - 0.010, -d + 0.004, c, e, 0.004, TRIM, { skip: 'Y' });
};
side(HW, HD, [-0.38, 0.12, 0.09, 0.33, 0.07, { rect: R('ember'), mat: GLOW }]);
k.at([0, 0, 0], [[-1, 0, 0], [0, -1, 0], [0, 0, 1]], () => side(HW, HD, [-0.34, 0.34, 0.10, 0.32, 0.05]));
k.at([0, 0, 0], [[0, -1, 0], [1, 0, 0], [0, 0, 1]], () => side(HD, HW, [-0.24, 0.24, 0.12, 0.30, 0.05]));
k.at([0, 0, 0], [[0, 1, 0], [-1, 0, 0], [0, 0, 1]], () => side(HD, HW, [-0.24, 0.24, 0.12, 0.30, 0.05]));
for (const sx of [-1, 1]) for (const sy of [-1, 1]) k.box(sx * HW - 0.022, sx * HW + 0.022, sy * HD - 0.022, sy * HD + 0.022, 0.04, 0.385, 0.012, TRIM, { skip: 'z' });
// Top deck: frame, sunken shaft and grate bars.
k.at([0, 0, 0], FRAME.floor, () => k.wall(-0.45, 0.45, -0.35, 0.35, -0.40, [[-0.34, 0.34, -0.24, 0.24, 0.16, { rect: R('ember'), mat: GLOW }]], SHELL, 1, TRIM));
for (const [x0, x1, y0, y1] of [[-0.45, 0.45, -0.35, -0.24], [-0.45, 0.45, 0.24, 0.35], [-0.45, -0.34, -0.24, 0.24], [0.34, 0.45, -0.24, 0.24]]) k.box(x0, x1, y0, y1, 0.365, 0.408, 0.012, SHELL, { uv: 1 });
for (let i = 0; i < 11; i++) k.box(-0.315 + i * 0.063 - 0.008, -0.315 + i * 0.063 + 0.008, -0.262, 0.262, 0.375, 0.42, 0.003, TRIM);
for (const y of [-0.09, 0.09]) k.box(-0.362, 0.362, y - 0.010, y + 0.010, 0.370, 0.405, 0, TRIM, { skip: 'xX' });
for (const x of [-0.395, 0.395]) for (const y of [-0.295, 0.295]) k.at([x, y, 0.408], null, () => k.turn([[0.018, 0], [0.015, 0.009], [0, 0.011]], 6, TRIM, { crease: 95 }));
// Control plate: hazard placard, amber lens, valve and feed pipe.
k.box(0.155, 0.405, -HD - 0.022, -HD, 0.09, 0.335, 0.008, TRIM, { skip: 'Y' });
k.front(0.170, 0.390, 0.215, 0.318, -HD - 0.0235, R('plate'), GLOW);
k.at([0.215, -HD - 0.006, 0.150], FRAME.zToFront, () => {
  k.turn([[0.032, 0.010], [0.032, 0.020], [0.022, 0.021]], 10, SHELL);
  k.turn([[0.022, 0.006], [0.018, 0.018], [0, 0.024]], 10, GLOW, { rect: R('amber'), crease: 60 });
});
for (const [i, c] of ['green', 'red'].entries()) k.box(0.275, 0.300, -HD - 0.026, -HD - 0.02, 0.135 + i * 0.026, 0.147 + i * 0.026, 0, GLOW, { rect: R(c), skip: 'Y' });
k.tube(roundPath([[0.355, -HD - 0.02, 0.15], [0.355, -0.334, 0.15], [0.355, -0.334, 0.0]], 0.012, 1), 0.014, 6, TRIM);

return exportAsset(k, 'CyberSteamVent', 'cyber_steam_vent', [shell, trim, glow], typeof params === 'undefined' ? null : params);
