// Baku recipe: assets/showcase/cyberpunk/cyber_neon_myaku.glb
// Double-sided hero blade sign: 脈 in hot magenta over ミャク in cyan, with a heartbeat trace
// (the kanji means "pulse"). The wall side is -X: two forged trusses carry the cabinets.
// Footprint 0.85 x 2.80 x 0.28 m, base at z = 0.

import { Atlas, FRAME, Kit, NEON, exportAsset, metal, resetEmptyScene, roundPath } from './cyberpunk_kit.js';

await resetEmptyScene();
const M = NEON.magenta;
const C = NEON.cyan;
const PANEL = [0.022, 0.012, 0.045];

const atlas = new Atlas(256, 512);
for (const [n, c] of [['magenta', M], ['cyan', C], ['hot', [1, 0.72, 0.92]], ['ice', [0.7, 1, 1]]]) atlas.swatch(n, c);
atlas.cell('kanji', 0, 212, 256, 300, 0.64, 0.75).fill(PANEL)
  .light(0.32, 0.37, 0.42, [0.16, 0.01, 0.11])
  .frame(0.028, 0.0065, C, 0.05)
  .glyph('脈', 0.085, 0.095, 0.47, 0.56, 0.0165, M, { halo: 2.2, haloGain: 0.34 });
['ミ', 'ャ', 'ク'].forEach((g, i) => {
  atlas.cell(`kana${i}`, i * 85, 112, 84, 98, 0.36, 0.42).fill(PANEL)
    .light(0.18, 0.21, 0.24, [0.0, 0.07, 0.10])
    .glyph(g, ...(i === 1 ? [0.095, 0.105, 0.19, 0.22] : [0.06, 0.07, 0.24, 0.28]), 0.0145, C, { halo: 2.0, haloGain: 0.30 });
});
atlas.cell('pulse', 0, 12, 168, 96, 0.36, 0.20).fill(PANEL)
  .neon([[0.01, 0.09], [0.10, 0.09], [0.125, 0.12], [0.15, 0.09], [0.17, 0.03], [0.20, 0.18], [0.228, 0.05], [0.245, 0.09], [0.35, 0.09]],
    0.0055, M, { halo: 2.6 });
const bars = atlas.cell('bars', 172, 12, 84, 96, 0.36, 0.36).fill(PANEL);
for (let i = 0; i < 5; i++) bars.neon([[0.05, 0.05 + i * 0.065], [0.31 - (i % 3) * 0.07, 0.05 + i * 0.065]], 0.011, i % 2 ? M : C, { halo: 1.2 });

const glow = atlas.material('neon_myaku_tubes', 8.5, { roughness: 0.22 });
const steel = metal('neon_myaku_steel', { base: [0.24, 0.25, 0.29], rough: 0.42, rust: 0.35, seed: 501 });
const shell = metal('neon_myaku_shell', { base: [0.13, 0.12, 0.17], metallic: 0.75, rough: 0.34, seed: 517, seams: 2 });
const [GLOW, STEEL, SHELL] = [0, 1, 2];

const k = new Kit();
const cx = 0.085;
// Both faces read left to right, so the back is the front rotated half a turn about the sign axis.
const bothSides = (fn) => {
  k.at([cx, 0, 0], null, fn);
  k.at([cx, 0, 0], [[-1, 0, 0], [0, -1, 0], [0, 0, 1]], fn);
};

// Kanji cabinet, raised retaining rim and lit panel.
k.box(cx - 0.34, cx + 0.34, -0.085, 0.085, 1.93, 2.72, 0.022, SHELL, { uv: 1.4 });
// Katakana cabinet hangs below on two stubs, one step narrower.
k.box(cx - 0.21, cx + 0.21, -0.075, 0.075, 0.14, 1.84, 0.02, SHELL, { uv: 1.4 });
for (const x of [-0.13, 0.13]) k.box(cx + x - 0.022, cx + x + 0.022, -0.04, 0.04, 1.82, 1.95, 0.006, STEEL, { skip: 'zZ' });
k.box(cx - 0.17, cx + 0.17, -0.055, 0.055, 0.07, 0.15, 0.015, STEEL, { skip: 'Z' });
k.box(cx - 0.10, cx + 0.10, -0.035, 0.035, 0.0, 0.08, 0.012, STEEL, { skip: 'Z' });
k.box(cx - 0.30, cx + 0.30, -0.06, 0.06, 2.71, 2.80, 0.02, STEEL, { skip: 'z' });

const rim = (x0, x1, z0, z1, y, w, d) => {
  k.box(x0 - w, x1 + w, y - d, y, z1, z1 + w, 0.006, STEEL);
  k.box(x0 - w, x1 + w, y - d, y, z0 - w, z0, 0.006, STEEL);
  k.box(x0 - w, x0, y - d, y, z0 - 0.007, z1 + 0.007, 0.006, STEEL, { skip: 'zZ' });
  k.box(x1, x1 + w, y - d, y, z0 - 0.007, z1 + 0.007, 0.006, STEEL, { skip: 'zZ' });
};
bothSides(() => {
  k.front(-0.32, 0.32, 1.95, 2.70, -0.088, atlas.rect('kanji'), GLOW);
  rim(-0.32, 0.32, 1.95, 2.70, -0.084, 0.02, 0.035);
  for (let i = 0; i < 3; i++) {
    const z = 1.40 - i * 0.40;
    k.front(-0.17, 0.17, z, z + 0.395, -0.078, atlas.rect(`kana${i}`), GLOW);
  }
  k.front(-0.17, 0.17, 0.41, 0.595, -0.078, atlas.rect('pulse'), GLOW);
  k.front(-0.17, 0.17, 0.17, 0.40, -0.078, atlas.rect('bars'), GLOW);
  rim(-0.17, 0.17, 0.17, 1.795, -0.074, 0.016, 0.022);
  // Free-standing glass tubes flank the kana column and return into the cabinet.
  for (const s of [-1, 1]) {
    k.tube(roundPath([[s * 0.196, -0.07, 0.22], [s * 0.196, -0.118, 0.22], [s * 0.196, -0.118, 1.74], [s * 0.196, -0.07, 1.74]], 0.03, 2),
      0.0095, 6, GLOW, { rect: atlas.rect('magenta') });
    for (const z of [0.60, 1.35]) k.box(s * 0.196 - 0.014, s * 0.196 + 0.014, -0.112, -0.07, z, z + 0.02, 0.003, STEEL);
  }
  // Header tube over the cabinet.
  k.tube(roundPath([[-0.27, -0.05, 2.755], [-0.27, -0.105, 2.755], [0.27, -0.105, 2.755], [0.27, -0.05, 2.755]], 0.03, 2),
    0.011, 6, GLOW, { rect: atlas.rect('cyan') });
});

// Wall plates and triangulated trusses on -X, reaching the full 0.28 m depth.
for (const z of [2.36, 1.02]) {
  const inner = z > 2 ? cx - 0.33 : cx - 0.20;
  k.box(-0.425, -0.40, -0.14, 0.14, z - 0.21, z + 0.21, 0.007, STEEL, { uv: 1.2 });
  for (const y of [-0.095, 0.095]) {
    for (const dz of [-0.16, 0.16]) {
      k.at([-0.40, y, z + dz], FRAME.zToX, () => k.turn([[0.018, 0], [0.015, 0.012], [0, 0.014]], 6, STEEL, { crease: 95 }));
    }
  }
  for (const y of [-0.045, 0.045]) {
    k.bar([-0.405, y, z + 0.13], [inner, y, z + 0.13], 0.026, 0.032, 0.005, STEEL, { skip: 'xX' });
    k.bar([-0.405, y, z - 0.13], [inner, y, z - 0.13], 0.026, 0.032, 0.005, STEEL, { skip: 'xX' });
    const n = z > 2 ? 1 : 2;
    const L = (inner + 0.40) / n;
    for (let i = 0; i < n; i++) {
      const f = i % 2 ? -1 : 1;
      k.bar([-0.40 + i * L, y, z - 0.12 * f], [-0.40 + (i + 1) * L, y, z + 0.12 * f], 0.016, 0.018, 0.003, STEEL, { skip: 'xX' });
    }
  }
}
// Armoured power feed looping between the two cabinets.
k.tube(roundPath([[-0.40, 0, 2.02], [-0.33, 0, 2.02], [-0.30, 0, 1.62], [-0.12, 0, 1.58]], 0.07, 3), 0.014, 6, STEEL, { caps: true });

return exportAsset(k, 'CyberNeonMyaku', 'cyber_neon_myaku', [glow, steel, shell], typeof params === 'undefined' ? null : params);
