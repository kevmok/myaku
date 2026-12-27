// Baku recipe: assets/showcase/cyberpunk/cyber_crate.glb
// Armoured cargo case: chamfered hull with recessed ribbed panels, rubber corner bumpers, two draw
// latches, side grips and a cyan status strip. 0.75 x 0.55 x 0.60 m (w x h x d), base at z = 0.

import { Atlas, FRAME, Kit, NEON, exportAsset, metal, resetEmptyScene, roundPath } from './cyberpunk_kit.js';

await resetEmptyScene();
const { cyan, amber, green } = NEON;
const atlas = new Atlas(64);
for (const [n, c] of [['cyan', cyan], ['amber', amber], ['green', green]]) atlas.swatch(n, c);
const tag = atlas.cell('tag', 0, 16, 64, 40, 0.16, 0.10).fill([0.0, 0.05, 0.08]);
for (let i = 0; i < 14; i++) if ((i * 7) % 5 !== 1) tag.rect(0.012 + i * 0.0068, 0.05, 0.012 + i * 0.0068 + (i % 3 ? 0.003 : 0.005), 0.088, [0.55, 0.95, 1]);
tag.rect(0.012, 0.015, 0.10, 0.028, cyan).rect(0.012, 0.034, 0.07, 0.042, [0.3, 0.7, 0.8]).neon([[0.124, 0.02], [0.146, 0.05], [0.124, 0.08]], 0.005, amber, { halo: 0.8 });

const hull = metal('crate_hull', { base: [0.30, 0.36, 0.40], metallic: 0.45, rough: 0.40, rust: 0.18, seed: 841 });
const rubber = metal('crate_bumper', { base: [0.15, 0.155, 0.17], metallic: 0.05, rough: 0.72, size: 32, seed: 843 });
const steel = metal('crate_latch', { base: [0.62, 0.60, 0.56], metallic: 0.9, rough: 0.30, rust: 0.2, size: 32, seed: 847 });
const glow = atlas.material('crate_glow', 4.5);
const [HULL, RUB, STEEL, GLOW] = [0, 1, 2, 3];
const R = (n) => atlas.rect(n);

const k = new Kit();
const [HW, HD] = [0.355, 0.28];
const id = [[1, 0, 0], [0, 1, 0], [0, 0, 1]];
// Lower tub and lid are separate chamfered volumes with a dark gasket between them.
k.box(-HW, HW, -HD, HD, 0.035, 0.375, 0.028, HULL, { uv: 1.2 });
k.box(-HW, HW, -HD, HD, 0.392, 0.525, 0.035, HULL, { uv: 1.2 });
k.box(-HW + 0.012, HW - 0.012, -HD + 0.012, HD - 0.012, 0.34, 0.43, 0, RUB, { skip: 'zZ' });
// Corner bumpers wrap every vertical edge at both ends.
for (const sx of [-1, 1]) {
  for (const sy of [-1, 1]) {
    for (const [z0, z1] of [[0, 0.115], [0.445, 0.55]]) {
      const [x, y] = [sx * (HW - 0.040), sy * (HD - 0.040)];
      k.box(x - 0.060, x + 0.060, y - 0.060, y + 0.060, z0, z1, 0.020, RUB, { uv: 1.5 });
    }
    k.box(sx * (HW - 0.006) - 0.016, sx * (HW - 0.006) + 0.016, sy * (HD - 0.006) - 0.016, sy * (HD - 0.006) + 0.016, 0.085, 0.475, 0.008, STEEL, { skip: 'zZ' });
  }
}
// Raised panel frames and stiffening ribs on the four sides.
const face = (m, w, d, ribs) => k.at([0, 0, 0], m, () => {
  k.box(-w, w, -d - 0.012, -d, 0.125, 0.150, 0.005, HULL, { skip: 'Y' });
  k.box(-w, w, -d - 0.012, -d, 0.325, 0.350, 0.005, HULL, { skip: 'Y' });
  for (const x of ribs) k.box(x - 0.018, x + 0.018, -d - 0.011, -d, 0.143, 0.332, 0.005, HULL, { skip: 'YzZ' });
});
face(id, 0.245, HD, [-0.225, 0.225]);
face([[-1, 0, 0], [0, -1, 0], [0, 0, 1]], 0.245, HD, [-0.20, -0.10, 0, 0.10, 0.20]);
face([[0, -1, 0], [1, 0, 0], [0, 0, 1]], 0.17, HW, [-0.15, 0.15]);
face([[0, 1, 0], [-1, 0, 0], [0, 0, 1]], 0.17, HW, [-0.15, 0.15]);
// Lid: raised spine pads with anti-slip ribs.
k.box(-0.20, 0.20, -0.17, 0.17, 0.52, 0.538, 0.008, HULL, { skip: 'z', uv: 1.2 });
for (let i = 0; i < 6; i++) k.box(-0.16, 0.16, -0.135 + i * 0.054 - 0.010, -0.135 + i * 0.054 + 0.010, 0.536, 0.546, 0.003, RUB, { skip: 'z' });
// Front: label screen, status strip and draw latches across the gasket.
k.box(-0.095, 0.095, -HD - 0.014, -HD, 0.175, 0.300, 0.006, RUB, { skip: 'Y' });
k.front(-0.080, 0.080, 0.188, 0.288, -HD - 0.0155, R('tag'), GLOW);
k.box(-0.125, 0.125, -HD - 0.010, -HD, 0.445, 0.475, 0.004, RUB, { skip: 'Y' });
k.box(-0.115, 0.115, -HD - 0.013, -HD - 0.008, 0.455, 0.465, 0, GLOW, { rect: R('cyan'), skip: 'Y' });
for (const s of [-1, 1]) {
  const x = s * 0.175;
  k.box(x - 0.030, x + 0.030, -HD - 0.014, -HD, 0.335, 0.375, 0.005, STEEL, { skip: 'Y' });
  k.box(x - 0.030, x + 0.030, -HD - 0.014, -HD, 0.405, 0.450, 0.005, STEEL, { skip: 'Y' });
  k.box(x - 0.018, x + 0.018, -0.300, -HD - 0.010, 0.345, 0.440, 0.006, STEEL, { skip: 'Y' });
  k.box(x - 0.006, x + 0.006, -0.303, -0.299, 0.36, 0.372, 0, GLOW, { rect: R(s < 0 ? 'green' : 'amber'), skip: 'Y' });
  // Folding side grip.
  const X = s * HW;
  for (const y of [-0.085, 0.085]) k.box(s < 0 ? X - 0.016 : X, s < 0 ? X : X + 0.016, y - 0.016, y + 0.016, 0.225, 0.265, 0.004, STEEL, { skip: s < 0 ? 'X' : 'x' });
  k.tube(roundPath([[X + s * 0.008, -0.085, 0.245], [X + s * 0.012, -0.085, 0.185], [X + s * 0.012, 0.085, 0.185], [X + s * 0.008, 0.085, 0.245]], 0.02, 2), 0.008, 6, RUB, { caps: true });
  for (const y of [-0.19, 0.19]) k.at([X * 0.60, y, 0.524], null, () => k.turn([[0.014, 0], [0.011, 0.008], [0, 0.009]], 6, STEEL, { crease: 95 }));
}
// Rear hinges.
for (const x of [-0.17, 0.17]) k.at([x - 0.045, HD + 0.004, 0.384], FRAME.zToX, () => k.turn([[0, 0], [0.015, 0], [0.015, 0.09], [0, 0.09]], 8, STEEL));

return exportAsset(k, 'CyberCrate', 'cyber_crate', [hull, rubber, steel, glow], typeof params === 'undefined' ? null : params);
