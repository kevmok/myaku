// Baku recipe: assets/showcase/cyberpunk/cyber_skyline_tower.glb
// Distant stepped megastructure: four chamfer-cornered tiers with buttress fins, recessed light bands,
// sky-bridge pods, a chevron light blade, stepped horizon bars and a raked spire with a crimson beacon.
// No lettering: the alley's hero sign is the only kanji landmark in the scene.
// 8.0 x 26.0 x 8.0 m, base at z = 0. Windows are baked into a facade tile, so it stays cheap at range.

import {
  Atlas, Kit, NEON, exportAsset, hash2, lerp, metal, mix3, concrete, resetEmptyScene, scale3,
} from './cyberpunk_kit.js';

await resetEmptyScene();
const { cyan, magenta, amber, red, violet, warm } = NEON;
const atlas = new Atlas(256);
for (const [n, c] of [['cyan', cyan], ['magenta', magenta], ['amber', amber], ['red', red], ['violet', violet]]) atlas.swatch(n, c);

// Two window curtains, 20 x 24 bays each: mostly dark, clustered lit rooms, a few saturated ones.
const curtain = (name, x, seed, tint) => atlas.cell(name, x, 112, 120, 144, 20, 24).fill((u, v) => {
  const [i, j] = [Math.floor(u), Math.floor(v)];
  const [fu, fv] = [u - i, v - j];
  if (fu < 0.17 || fu > 0.83 || fv < 0.25 || fv > 0.78) return [0.006, 0.008, 0.016];
  const r = hash2(i, j, seed);
  const cluster = hash2(Math.floor(i / 4), Math.floor(j / 3), seed + 1);
  if (r > 0.20 + cluster * 0.42) return [0.012, 0.018, 0.034];
  const c = r < 0.05 ? magenta : r < 0.13 ? cyan : mix3(warm, tint, hash2(i, j, seed + 2));
  return scale3(c, 0.30 + hash2(i, j, seed + 3) * 0.55);
});
curtain('windowsA', 0, 1201, [0.55, 0.85, 1]);
curtain('windowsB', 124, 1301, [1, 0.62, 0.36]);
// Light blade: chevrons climbing out of a base bar, dimming from cyan to violet with height.
const blade = atlas.cell('blade', 0, 12, 48, 96, 1.3, 4.0).fill((x, y) => mix3([0.030, 0.012, 0.060], [0.004, 0.030, 0.055], y / 4.0));
for (let i = 0; i < 5; i++) {
  const y = 0.62 + i * 0.62;
  blade.neon([[0.24, y], [0.65, y + 0.36], [1.06, y]], 0.055, scale3(mix3(cyan, violet, i / 4), 1 - i * 0.10), { halo: 1.5, core: 0.12 });
}
blade.rect(0.24, 0.24, 1.06, 0.33, amber);

const mass = concrete('tower_concrete', { tint: [0.33, 0.35, 0.42], ribs: 4, size: 64, seed: 1409 });
const steel = metal('tower_steel', { base: [0.28, 0.30, 0.38], metallic: 0.6, rough: 0.40, rust: 0.1, seed: 1423 });
const glow = atlas.material('tower_glow', 4.0, { roughness: 0.18 });
const [MASS, STEEL, GLOW] = [0, 1, 2];
const R = (n) => atlas.rect(n);
const SIDES = [[[1, 0, 0], [0, 1, 0], [0, 0, 1]], [[0, -1, 0], [1, 0, 0], [0, 0, 1]], [[-1, 0, 0], [0, -1, 0], [0, 0, 1]], [[0, 1, 0], [-1, 0, 0], [0, 0, 1]]];

const k = new Kit();
// Tier: chamfered core, inset window curtains between fins, a heavy cornice and a light band above.
const tier = (w, z0, z1, bays, band, seed) => {
  const c = w * 0.16;
  // Footprint pushed outward by o, keeping the corner chamfer.
  const outline = (o) => {
    const [e, f] = [w + o, w + o * 0.414 - c];
    return [[-f, -e], [f, -e], [e, -f], [e, f], [f, e], [-f, e], [-e, f], [-e, -f]];
  };
  const ring = outline(0);
  for (let i = 0; i < 8; i++) {
    const [a, b] = [ring[i], ring[(i + 1) % 8]];
    const l = Math.hypot(b[0] - a[0], b[1] - a[1]) * 0.25;
    k.addQuad([...a, z0], [...b, z0], [...b, z1], [...a, z1], [0, z0 * 0.25], [l, z0 * 0.25], [l, z1 * 0.25], [0, z1 * 0.25], MASS);
  }
  for (let i = 1; i < 7; i++) k.addTri([...ring[0], z1], [...ring[i], z1], [...ring[i + 1], z1], [0, 0], [ring[i][0] * 0.25, ring[i][1] * 0.25], [ring[i + 1][0] * 0.25, ring[i + 1][1] * 0.25], MASS);
  SIDES.forEach((m, s) => k.at([0, 0, 0], m, () => {
    const span = 2 * (w - c) - 0.26;
    const bw = span / bays;
    const rect = R((s + seed) % 2 ? 'windowsA' : 'windowsB');
    const [zb, zt] = [z0 + 0.45, z1 - 0.62];
    for (let i = 0; i < bays; i++) {
      const x = -span / 2 + i * bw;
      // Sample a whole number of window bays so mullions line up, at a different offset per bay.
      const cols = Math.max(2, Math.round((bw - 0.16) / 0.21));
      const rows = Math.min(24, Math.max(3, Math.round((zt - zb) / 0.26)));
      const ou = Math.floor(hash2(i, s, seed) * (20 - cols + 1));
      const ov = Math.floor(hash2(i, s, seed + 7) * (24 - rows + 1));
      const [du, dv] = [(rect[2] - rect[0]) / 20, (rect[3] - rect[1]) / 24];
      k.front(x + 0.08, x + bw - 0.08, zb, zt, -w - 0.012, [rect[0] + ou * du, rect[1] + ov * dv, rect[0] + (ou + cols) * du, rect[1] + (ov + rows) * dv], GLOW);
      k.box(x + bw / 2 - 0.05, x + bw / 2 + 0.05, -w - 0.055, -w, zb - 0.1, zt + 0.1, 0, STEEL, { skip: 'YzZ' });
    }
    for (let i = 0; i <= bays; i++) {
      const x = -span / 2 + i * bw;
      k.box(x - 0.10, x + 0.10, -w - 0.20, -w, z0, z1 + 0.10, 0.04, MASS, { skip: 'z', uv: 0.25 });
    }
    // Horizontal light band under the cornice and slab edge breaking the curtain.
    k.box(-span / 2, span / 2, -w - 0.10, -w, zt + 0.10, zt + 0.24, 0, GLOW, { rect: R(band), skip: 'Y' });
    if (zt - zb > 2.6) k.box(-span / 2 - 0.05, span / 2 + 0.05, -w - 0.14, -w, (zb + zt) / 2 - 0.10, (zb + zt) / 2 + 0.10, 0.03, STEEL, { skip: 'Y', uv: 0.3 });
  }));
  // Cornice: splayed soffit, fascia, coping and its inner return following the footprint.
  [[0.0, -0.30, 0.24, -0.14], [0.24, -0.14, 0.24, 0.05], [0.24, 0.05, 0.0, 0.05], [0.0, 0.05, 0.0, 0.0]].forEach(([oa, za, ob, zb]) => {
    const [lo, hi] = [outline(oa), outline(ob)];
    for (let i = 0; i < 8; i++) {
      const j = (i + 1) % 8;
      const l = Math.hypot(lo[j][0] - lo[i][0], lo[j][1] - lo[i][1]) * 0.25;
      k.addQuad([...lo[i], z1 + za], [...lo[j], z1 + za], [...hi[j], z1 + zb], [...hi[i], z1 + zb], [0, 0], [l, 0], [l, 0.07], [0, 0.07], STEEL);
    }
  });
};
// Podium with splayed buttresses out to the full 8 m footprint.
k.box(-4, 4, -4, 4, 0, 0.7, 0.12, MASS, { skip: 'z', uv: 0.25 });
k.box(-3.88, 3.88, -3.88, 3.88, 0.7, 0.86, 0, GLOW, { rect: R('cyan'), skip: 'zZ' });
k.box(-3.96, 3.96, -3.96, 3.96, 0.86, 1.25, 0.10, STEEL, { uv: 0.25 });
tier(3.35, 1.25, 8.6, 4, 'cyan', 3);
tier(2.65, 8.6, 14.4, 3, 'magenta', 4);
tier(1.98, 14.4, 18.9, 3, 'amber', 5);
tier(1.32, 18.9, 21.7, 2, 'cyan', 6);
SIDES.forEach((m, s) => k.at([0, 0, 0], m, () => {
  for (const x of [-2.55, 2.55]) {
    // Raked buttress as a tapered wedge from podium to first setback.
    k.at([x, 0, 0], null, () => k.prism([[-3.90, 1.2], [-3.30, 1.2], [-3.30, 6.6], [-3.45, 6.6]], -0.22, 0.22, MASS, 0.25));
    k.box(x - 0.05, x + 0.05, -3.93, -3.90, 1.35, 1.95, 0, GLOW, { rect: R(s % 2 ? 'amber' : 'magenta'), skip: 'Y' });
  }
  // Setback plant: chillers and vents on each terrace.
  for (const [w, z, n] of [[2.95, 8.64, 3], [2.28, 14.44, 2]]) {
    for (let i = 0; i < n; i++) {
      const h = 0.25 + hash2(i, s, 77) * 0.45;
      const x = lerp(-w * 0.62, w * 0.62, n > 1 ? i / (n - 1) : 0.5);
      k.box(x - 0.24, x + 0.24, -w - 0.16, -w + 0.16, z, z + h, 0.04, STEEL, { skip: 'z', uv: 0.4 });
    }
  }
}));
// Skybridge pods cantilevered from two faces.
for (const [m, z, c] of [[SIDES[1], 11.2, 'cyan'], [SIDES[3], 5.4, 'magenta']]) {
  const w = z > 8 ? 2.65 : 3.35;
  k.at([0, 0, 0], m, () => {
    k.box(-0.95, 0.95, -w - 0.62, -w - 0.05, z, z + 0.85, 0.12, STEEL, { uv: 0.3 });
    k.box(-0.86, 0.86, -w - 0.635, -w - 0.615, z + 0.36, z + 0.60, 0, GLOW, { rect: R(c), skip: 'Y' });
    k.bar([-0.6, -w - 0.05, z - 0.6], [-0.6, -w - 0.5, z + 0.02], 0.12, 0.12, 0, STEEL);
    k.bar([0.6, -w - 0.05, z - 0.6], [0.6, -w - 0.5, z + 0.02], 0.12, 0.12, 0, STEEL);
  });
}
// Chevron blade on the front, framed and stood off the second tier.
k.box(-0.74, 0.74, -3.10, -2.88, 9.44, 13.64, 0.06, STEEL, { uv: 0.3 });
k.front(-0.65, 0.65, 9.54, 13.54, -3.105, R('blade'), GLOW);
for (const z of [9.9, 13.0]) k.box(-0.5, 0.5, -2.90, -2.60, z, z + 0.14, 0, STEEL, { skip: 'yY' });
// Horizon bars on the back: a stepped stack of light lines, widest at the bottom.
k.at([0, 0, 0], SIDES[2], () => {
  for (let i = 0; i < 6; i++) {
    const w = 1.45 - i * 0.21;
    const z = 9.9 + i * 0.58;
    k.box(-w - 0.08, w + 0.08, -2.98, -2.60, z - 0.07, z + 0.17, 0, STEEL, { skip: 'Y', uv: 0.3 });
    k.box(-w, w, -3.0, -2.98, z, z + 0.10, 0, GLOW, { rect: R(i % 3 === 2 ? 'violet' : 'cyan'), skip: 'Y' });
  }
});
// Raked crown: wedge blades around a leaning spire.
k.turn([[1.18, 21.7], [1.18, 22.0], [0.86, 22.2]], 8, STEEL, { facet: true, phase: 0.5, uv: 0.3 });
k.prism([[-0.95, 22.0], [0.75, 22.0], [0.75, 24.7], [0.45, 24.7]], -0.62, 0.62, MASS, 0.25);
k.prism([[-1.10, 21.8], [-0.95, 21.8], [0.62, 24.9], [0.47, 24.9]].map(([y, z]) => [y, z]), -0.10, 0.10, STEEL, 0.3);
for (const s of [-1, 1]) {
  k.prism([[-1.05, 21.9], [0.95, 21.9], [0.95, 24.1], [0.70, 24.1]], s < 0 ? -0.86 : 0.70, s < 0 ? -0.70 : 0.86, STEEL, 0.3);
  k.bar([s * 0.60, -0.93, 22.10], [s * 0.60, 0.43, 24.66], 0.07, 0.05, 0, GLOW, { rect: R('magenta') });
}
for (let i = 0; i < 3; i++) k.box(-0.50, 0.50, 0.74, 0.77, 22.5 + i * 0.6, 22.7 + i * 0.6, 0, GLOW, { rect: R('amber'), skip: 'y' });
k.turn([[0.17, 24.6], [0.11, 25.1], [0.045, 25.2], [0.030, 25.75]].map(([r, z]) => [r, z]), 6, STEEL, { facet: true, uv: 0.3 });
for (const z of [25.15, 25.45]) k.box(-0.16, 0.16, -0.02, 0.02, z, z + 0.03, 0, STEEL);
k.turn([[0.06, 25.72], [0.11, 25.77], [0.11, 25.90], [0.05, 26.0], [0, 26.0]], 8, GLOW, { rect: R('red'), crease: 70 });
for (const s of [-1, 1]) for (const y of [-1, 1]) k.box(s * 1.12 - 0.06, s * 1.12 + 0.06, y * 1.12 - 0.06, y * 1.12 + 0.06, 21.74, 21.92, 0, GLOW, { rect: R('red'), skip: 'z' });

return exportAsset(k, 'CyberSkylineTower', 'cyber_skyline_tower', [mass, steel, glow], typeof params === 'undefined' ? null : params);
