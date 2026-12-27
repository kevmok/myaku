// Baku recipe: assets/showcase/cyberpunk/cyber_neon_sign_amber.glb
// Vertical double-sided blade: ホテル in hot orange over a cyan down arrow, under a round moon lamp.
// The wall side is -X. 0.66 x 1.71 x 0.21 m, base at z = 0.

import { Atlas, FRAME, Kit, NEON, exportAsset, metal, resetEmptyScene } from './cyberpunk_kit.js';

await resetEmptyScene();
const { cyan, amber, red } = NEON;
const hot = [1, 0.46, 0.08];
const PANEL = [0.050, 0.018, 0.012];

const atlas = new Atlas(256);
for (const [n, c] of [['amber', hot], ['cyan', cyan], ['red', red]]) atlas.swatch(n, c);
['ホ', 'テ', 'ル'].forEach((g, i) => {
  atlas.cell(`kana${i}`, i * 86, 164, 84, 92, 0.32, 0.35).fill(PANEL).light(0.16, 0.175, 0.2, [0.10, 0.035, 0.0])
    .glyph(g, 0.045, 0.05, 0.23, 0.25, 0.0145, hot, { halo: 2.1 });
});
const moon = atlas.cell('moon', 0, 60, 100, 100, 0.40, 0.40).fill(PANEL);
moon.light(0.2, 0.2, 0.2, [0.16, 0.05, 0]).neon(Array.from({ length: 33 }, (_, i) => [0.2 + 0.155 * Math.cos(i * 0.19635), 0.2 + 0.155 * Math.sin(i * 0.19635)]), 0.012, red, { halo: 1.8 });
// Crescent: a full lit disc bitten by an offset dark one.
moon.disc(0.195, 0.2, 0.105, amber).disc(0.185, 0.2, 0.075, [1, 0.86, 0.6]).disc(0.243, 0.222, 0.088, PANEL);
const arrow = atlas.cell('arrow', 104, 100, 84, 58, 0.32, 0.22).fill([0.008, 0.03, 0.05]);
for (const y of [0.17, 0.11]) arrow.neon([[0.07, y], [0.16, y - 0.065], [0.25, y]], 0.013, cyan, { halo: 1.8 });

const glow = atlas.material('neon_sign_amber_tubes', 7.5, { roughness: 0.22 });
const steel = metal('neon_sign_amber_iron', { base: [0.30, 0.29, 0.31], metallic: 0.75, rough: 0.44, rust: 0.5, seed: 631 });
const shell = metal('neon_sign_amber_enamel', { base: [0.34, 0.12, 0.08], metallic: 0.35, rough: 0.40, rust: 0.4, seed: 641 });
const [GLOW, STEEL, SHELL] = [0, 1, 2];
const R = (n) => atlas.rect(n);

const k = new Kit();
const cx = 0.115;
const bothSides = (fn) => {
  k.at([cx, 0, 0], null, fn);
  k.at([cx, 0, 0], [[-1, 0, 0], [0, -1, 0], [0, 0, 1]], fn);
};
// Drum lamp on top of a narrow tapered blade.
k.at([cx, 0.078, 1.49], FRAME.zToFront, () => k.turn([[0, 0], [0.205, 0], [0.215, 0.012], [0.215, 0.144], [0.205, 0.156], [0, 0.156]], 20, SHELL, { crease: 30 }));
k.box(cx - 0.185, cx + 0.185, -0.062, 0.062, 0.10, 1.29, 0.02, SHELL, { uv: 1.3 });
k.box(cx - 0.07, cx + 0.07, -0.045, 0.045, 1.26, 1.32, 0.008, STEEL, { skip: 'zZ' });
k.box(cx - 0.14, cx + 0.14, -0.045, 0.045, 0.04, 0.11, 0.014, STEEL, { skip: 'Z' });
k.box(cx - 0.07, cx + 0.07, -0.028, 0.028, 0.0, 0.05, 0.010, STEEL, { skip: 'Z' });
bothSides(() => {
  k.at([0, -0.0785, 1.49], FRAME.zToFront, () => {
    const r = R('moon');
    // Fan disc sampling the moon cell radially.
    const uv = (a, s) => [r[0] + (r[2] - r[0]) * (0.5 + Math.cos(a) * s), r[1] + (r[3] - r[1]) * (0.5 + Math.sin(a) * s)];
    for (let i = 0; i < 20; i++) {
      const [a, b] = [(i / 20) * Math.PI * 2, ((i + 1) / 20) * Math.PI * 2];
      k.addTri([0, 0, 0], [0.192 * Math.cos(a), 0.192 * Math.sin(a), 0], [0.192 * Math.cos(b), 0.192 * Math.sin(b), 0], uv(0, 0), uv(a, 0.48), uv(b, 0.48), GLOW);
    }
    k.turn([[0.212, -0.004], [0.212, 0.026], [0.190, 0.026], [0.188, 0.0]], 20, STEEL);
  });
  for (let i = 0; i < 3; i++) k.front(-0.16, 0.16, 0.935 - i * 0.322, 1.255 - i * 0.322, -0.065, R(`kana${i}`), GLOW);
  k.front(-0.16, 0.16, 0.125, 0.288, -0.065, R('arrow'), GLOW);
  for (const s of [-1, 1]) {
    k.box(s * 0.174 - 0.014, s * 0.174 + 0.014, -0.086, -0.055, 0.11, 1.28, 0.005, STEEL);
    k.tube([[s * 0.174, -0.098, 0.16], [s * 0.174, -0.098, 1.23]], 0.0085, 6, GLOW, { rect: R(s < 0 ? 'cyan' : 'amber'), caps: true });
    for (const z of [0.22, 0.70, 1.16]) k.box(s * 0.174 - 0.013, s * 0.174 + 0.013, -0.104, -0.08, z, z + 0.018, 0.003, STEEL);
  }
  for (const z of [1.262, 0.10]) k.box(-0.188, 0.188, -0.086, -0.055, z, z + 0.022, 0.005, STEEL);
});
// Wall plate, scrolled hanger bars and tension rods.
k.box(-0.33, -0.308, -0.075, 0.075, 0.30, 1.42, 0.006, STEEL, { uv: 1.2 });
for (const z of [0.36, 0.84, 1.36]) {
  k.at([-0.308, 0, z], FRAME.zToX, () => k.turn([[0.020, 0], [0.016, 0.012], [0, 0.014]], 6, STEEL, { crease: 95 }));
}
for (const z of [0.46, 1.14]) {
  k.bar([-0.31, 0, z], [cx - 0.18, 0, z], 0.035, 0.03, 0.005, STEEL, { skip: 'xX' });
  k.bar([-0.31, 0, z + 0.17], [cx - 0.182, 0, z + 0.02], 0.014, 0.018, 0.003, STEEL, { skip: 'xX' });
}
k.tube([[-0.31, 0, 1.40], [cx - 0.20, 0, 1.52]], 0.012, 6, STEEL);

return exportAsset(k, 'CyberNeonSignAmber', 'cyber_neon_sign_amber', [glow, steel, shell], typeof params === 'undefined' ? null : params);
