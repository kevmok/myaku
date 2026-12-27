// Baku recipe: assets/showcase/cyberpunk/cyber_lamp_post.glb
// Twin-arm streetlamp: ribbed octagonal plinth, tapered chamfered mast with cyan/amber light channels,
// a tall street arm over -Y and a lower pavement arm over +Y, both with hooded amber luminaires.
// 4.60 m tall, base at z = 0. Lens centres (glTF y-up): (0, 4.10, 1.25) and (0, 3.53, -0.80).

import { Atlas, Kit, NEON, exportAsset, metal, resetEmptyScene, rot, roundPath } from './cyberpunk_kit.js';

await resetEmptyScene();
const { cyan, amber, red } = NEON;
const atlas = new Atlas(64);
for (const [n, c] of [['cyan', cyan], ['amber', amber], ['red', red]]) atlas.swatch(n, c);
// LED lens: a grid of emitters behind a warm diffuser.
atlas.cell('lens', 0, 16, 64, 40, 8, 5).fill((x, y) => {
  const d = Math.hypot((x % 1) - 0.5, (y % 1) - 0.5);
  const k = Math.max(0, 1 - d * 1.7);
  return [1, 0.66 + k * 0.30, 0.30 + k * 0.55];
});
const mastMat = metal('lamp_mast', { base: [0.31, 0.33, 0.39], metallic: 0.65, rough: 0.36, rust: 0.22, seed: 861 });
const trim = metal('lamp_trim', { base: [0.17, 0.18, 0.21], metallic: 0.6, rough: 0.44, rust: 0.3, seed: 863 });
const glow = atlas.material('lamp_glow', 7.0, { roughness: 0.2 });
const [MAST, TRIM, GLOW] = [0, 1, 2];
const R = (n) => atlas.rect(n);
const flat = { facet: true, phase: 0.5, crease: 5 };

const k = new Kit();
// Plinth.
k.turn([[0.27, 0], [0.27, 0.05], [0.245, 0.075], [0.17, 0.090]], 8, TRIM, flat);
k.turn([[0.185, 0.08], [0.175, 0.58], [0.145, 0.66], [0.10, 0.70]], 8, MAST, flat);
for (let i = 0; i < 8; i++) k.at([0, 0, 0], rot('z', i * 45), () => {
  k.box(-0.030, 0.030, -0.192, -0.155, 0.12, 0.54, 0.010, TRIM, { skip: 'Y' });
  if (i % 2) k.at([0, -0.222, 0.064], null, () => k.turn([[0.018, 0], [0.015, 0.014], [0, 0.016]], 6, MAST, { crease: 95 }));
});
k.turn([[0.165, 0.585], [0.190, 0.592], [0.190, 0.612], [0.150, 0.622]], 8, GLOW, { rect: R('cyan'), facet: true, phase: 0.5 });
// Mast with collars.
k.turn([[0.085, 0.69], [0.058, 4.42], [0.040, 4.47], [0, 4.47]], 8, MAST, flat);
for (const [z, r] of [[0.74, 0.105], [1.62, 0.092], [2.86, 0.083], [4.02, 0.078]]) k.turn([[r - 0.014, z - 0.05], [r, z - 0.038], [r, z + 0.038], [r - 0.014, z + 0.05]], 8, TRIM, flat);
// Light channels let into the four main flats, amber below cyan.
for (const [z0, z1, c] of [[0.86, 1.52, 'amber'], [1.76, 2.76, 'cyan'], [2.98, 3.24, 'amber']]) {
  for (const s of [0, 90, 180, 270]) k.at([0, 0, 0], rot('z', s), () => {
    const y = (z) => -(0.0848 - (0.027 * (z - 0.69)) / 3.73) * 0.924;
    k.bar([0, y(z0) + 0.002, z0 - 0.02], [0, y(z1) + 0.002, z1 + 0.02], 0.014, 0.040, 0.003, TRIM);
    k.bar([0, y(z0) - 0.005, z0], [0, y(z1) - 0.005, z1], 0.006, 0.018, 0, GLOW, { rect: R(c) });
  });
}
// Service hatch and a small control box.
k.box(-0.052, 0.052, -0.098, -0.06, 1.18, 1.21, 0.004, TRIM, { skip: 'Y' });
k.box(0.05, 0.17, -0.075, 0.075, 2.02, 2.34, 0.014, TRIM);
k.box(0.168, 0.174, -0.045, 0.045, 2.25, 2.268, 0, GLOW, { rect: R('red'), skip: 'x' });
k.tube(roundPath([[0.11, 0, 2.03], [0.11, 0, 1.72], [0.06, 0, 1.68]], 0.05, 2), 0.010, 6, TRIM);

// Arms: angled box spar, tension rod and hooded head.
const arm = (turnDeg, reach, zRoot, zTip, zRod) => k.at([0, 0, 0], rot('z', turnDeg), () => {
  const tip = [0, -reach + 0.30, zTip];
  k.bar([0, -0.02, zRoot], tip, 0.062, 0.078, 0.012, MAST, { skip: 'x' });
  k.bar([0, -0.02, zRoot - 0.30], [0, -reach * 0.42, (zRoot + zTip) / 2 - 0.045], 0.036, 0.042, 0.008, TRIM);
  k.tube([[0, -0.02, zRod], [0, -reach + 0.42, zTip + 0.03]], 0.010, 6, TRIM, { caps: true });
  k.bar([0, -0.10, zRoot + (zTip - zRoot) * 0.12 - 0.043], [0, -reach + 0.44, zTip - 0.055], 0.014, 0.006, 0, GLOW, { rect: R('cyan') });
  k.at([0, -reach, zTip - 0.02], rot('x', -7), () => {
    // Hood: a wedge with a brow, fins on top and the lens recessed beneath.
    k.prism([[0.34, -0.035], [0.34, 0.045], [0.10, 0.095], [-0.30, 0.045], [-0.34, -0.035]], -0.135, 0.135, MAST, 0.8);
    for (const s of [-1, 1]) k.box(s * 0.135 - 0.012, s * 0.135 + 0.012, -0.35, 0.33, -0.070, 0.012, 0.007, TRIM);
    k.box(-0.135, 0.135, -0.362, -0.335, -0.070, 0.025, 0.007, TRIM);
    k.box(-0.135, 0.135, 0.30, 0.33, -0.070, -0.02, 0.006, TRIM, { skip: 'xX' });
    for (let i = 0; i < 5; i++) k.box(-0.08 + i * 0.04 - 0.005, -0.08 + i * 0.04 + 0.005, 0.02, 0.24, 0.055, 0.108, 0.002, TRIM, { skip: 'z' });
    k.panel([-0.118, 0.29, -0.052], [0.118, 0.29, -0.052], [0.118, -0.33, -0.052], [-0.118, -0.33, -0.052], R('lens'), GLOW);
    k.box(-0.07, 0.07, -0.368, -0.360, -0.028, -0.014, 0, GLOW, { rect: R('amber'), skip: 'Y' });
  });
});
arm(0, 1.25, 3.98, 4.17, 4.40);
arm(180, 0.80, 3.42, 3.60, 3.82);
// Finial antenna up to exactly 4.6 m.
k.turn([[0.030, 4.46], [0.018, 4.52], [0.006, 4.54], [0.006, 4.60], [0, 4.60]], 8, TRIM, { crease: 60 });

return exportAsset(k, 'CyberLampPost', 'cyber_lamp_post', [mastMat, trim, glow], typeof params === 'undefined' ? null : params);
