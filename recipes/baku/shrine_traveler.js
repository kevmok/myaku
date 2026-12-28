// The explorer dressed for the shrine. Same boot pivots, grip and scarf mount as the trail rig.
// ba --session myaku-traveler script recipes/baku/shrine_traveler.js --root "$PWD" --params "{\"root\":\"$PWD\"}"
// ba --session myaku-traveler session.shutdown

import { TAU, clamp01, fbm2, hash2, lerp, mix3, mul, smoothstep } from './cozy_kit.js';
import { shrineCostume } from './shrine_kit.js';

// Each fabric has one hand-dyed base, a low-contrast weave and a relief map.
// Wide bands use their V axis for the hem. They keep their proportions on
// every panel, even the folds around the wrists and the collar.
const rect = {
  coat: [0, 512, 512, 1024], hood: [512, 512, 1024, 1024],
  waves: [0, 256, 512, 512], scarf: [512, 256, 1024, 512],
  boots: [0, 0, 256, 256], hide: [256, 0, 512, 256],
  trousers: [512, 0, 768, 256], glove: [768, 0, 896, 128],
  lacquer: [896, 0, 1024, 128], brass: [768, 128, 896, 256],
  skin: [896, 128, 960, 256], hair: [960, 128, 1024, 192],
  ink: [960, 192, 992, 256], light: [992, 192, 1024, 256],
};

const gold = [0.96, 0.703, 0.304], mint = [0.50, 0.85, 0.73];
const teal = [0.038, 0.314, 0.334], spruce = [0.026, 0.169, 0.200];
const sky = [0.096, 0.49, 0.492], persimmon = [0.88, 0.237, 0.072];
const brick = [0.56, 0.097, 0.024], rust = [0.59, 0.283, 0.145];
const bark = [0.22, 0.078, 0.049], stone = [0.075, 0.104, 0.165];
const fract = (x) => x - Math.floor(x);
const stripe = (x, at, half) => 1 - smoothstep(half, half + 0.006, Math.abs(x - at));
const pigment = (c, rough, h = 0.48, metal = 0) => ({ c, rough, h, metal, ao: 0.97 });

function fabric(dark, light, seed, threads = 92) {
  return (u, v) => {
    const grain = fbm2(u, v, 8, 3, seed);
    const tooth = Math.sin(u * TAU * threads) * Math.cos(v * TAU * threads * 0.6);
    const shade = 0.6 * grain + 0.32 * Math.sin(Math.PI * v) + 0.04 * tooth;
    return pigment(mix3(dark, light, shade), 0.78, 0.33 + grain * 0.22 + tooth * 0.07);
  };
}

function leather(dark, light, seed) {
  return (u, v) => {
    const g = fbm2(u, v, 17, 4, seed);
    const worn = 0.18 * Math.pow(Math.abs(2 * v - 1), 6) + 0.13 * Math.cos(u * 21 + v * 6);
    return pigment(mix3(dark, light, clamp01(0.76 * g + 0.05 + worn)), 0.61 - g * 0.25, g * 0.28 + 0.33);
  };
}

const band = fabric(spruce, teal, 91, 65);
const wrap = fabric(brick, persimmon, 140, 72);
const paint = {
  coat: fabric(teal, sky, 27),
  hood: fabric(spruce, [0.045, 0.34, 0.34], 71),
  waves: (u, v) => {
    // Two staggered rows of nested wave arches with a double line of thread.
    const dye = band(u, v);
    let arc = 0;
    for (let j = 0; j < 2; j++) {
      const x = 2 * (fract(12 * u + j * 0.5) - 0.5);
      const y = (v - 0.15 - j * 0.30) * 1.94;
      if (y < 0) continue;
      const r = Math.hypot(x, y);
      arc = Math.max(arc, stripe(r, 0.34, 0.053), stripe(r, 0.65, 0.049), stripe(r, 0.96, 0.048));
    }
    const border = Math.max(stripe(v, 0.08, 0.027), stripe(v, 0.92, 0.026));
    return pigment(mix3(mix3(dye.c, mint, arc * 0.81), gold, border), 0.69, dye.h + arc * 0.14 + border * 0.20);
  },
  scarf: (u, v) => {
    const dye = wrap(u, v);
    const bias = 0.18 * Math.sin(v * 21 + Math.sin(u * TAU * 3));
    const hem = stripe(v, 0.11, 0.019) + stripe(v, 0.17, 0.012);
    return pigment(mix3(mul(dye.c, 1.12 + bias), gold, hem), 0.71, dye.h + hem * 0.24);
  },
  boots: leather([0.182, 0.069, 0.056], [0.44, 0.224, 0.137], 12),
  hide: leather([0.35, 0.152, 0.074], [0.71, 0.393, 0.168], 43),
  glove: leather(bark, rust, 21),
  lacquer: leather(stone, [0.155, 0.19, 0.23], 51),
  trousers: fabric(stone, [0.227, 0.271, 0.35], 178, 47),
  brass: (u, v) => pigment(mix3([0.71, 0.391, 0.098], gold, fbm2(u, v, 14, 2, 60) * 0.75 + 0.22), 0.3, 0.51, 0.77),
  skin: (u, v) => pigment(mix3([0.73, 0.334, 0.175], [1.0, 0.73, 0.455], smoothstep(0.14, 0.68, v)), 0.74),
  hair: (u, v) => pigment(mix3([0.086, 0.045, 0.057], [0.246, 0.113, 0.094], hash2(Math.floor(u * 32), 91, 35) * 0.7 + v * 0.28), 0.57),
  light: () => pigment([1, 0.964, 0.787], 0.27),
  ink: () => pigment([0.048, 0.032, 0.046], 0.32),
};

const { g, part, S, loft, hoop, ramp, onSection, skinRings, curve, ribbon, stud, buildFist, exportGlb } = shrineCostume({
  root: params.root, out: params.out ?? 'assets/showcase/duel/shrine_traveler.glb',
  name: 'ShrineTraveler', prefix: 'shrine_traveler', rect, paint,
});

const blob = (name, mat, bone, p, radii, n = 12, m = 7) =>
  part(name, mat, bone, () => g.blob(p, radii, n, m));
const tube = (name, mat, bone, points, r, n = 7) =>
  part(name, mat, bone, () => g.tube(points, r, n, 0, { uv: [1, 5] }));
const strip = (name, mat, bone, pts, widths, face, depth) =>
  part(name, mat, bone, () => ribbon(pts, widths, face, depth));
const rivet = (name, bone, p, axis, r) =>
  stud(name, 'brass', bone, p, axis, [[r * 0.84, -0.004], [r, 0], [r * 0.79, 0.003], [0, 0.005]], 10);
const box = (name, mat, bone, p, radius, bevel) =>
  part(name, mat, bone, () => g.cboxYaw(p, radius, 0, bevel, 0, 1, { full: true }));
const back = [0, 1, 0], front = [0, -1, 0];

function leg(side) {
  const suffix = side > 0 ? 'L' : 'R';
  const thigh = 'Thigh' + suffix, shin = 'Shin' + suffix, foot = 'Foot' + suffix;
  const x = 0.11 * side;
  const L = (z, w, d, y = 0.0, n = 2.4) => S(z, w, d, x, y, n);
  // The visible tread is exactly 250 mm from heel to toe. Keep its bottom
  // face flat so the imported clips and the procedural ankle rockers agree.
  part('tread', 'lacquer', foot, () => loft([
    L(0, 0.062, 0.125, -0.058, 3.8), L(0.008, 0.066, 0.129, -0.058, 3.8),
    L(0.028, 0.067, 0.129, -0.058, 3.7), L(0.035, 0.066, 0.128, -0.058, 3.7),
  ], 16));
  part('welt', 'hide', foot, () => loft([
    L(0.026, 0.067, 0.129, -0.058, 3.7), L(0.033, 0.068, 0.130, -0.058, 3.8),
    L(0.041, 0.065, 0.128, -0.058, 3.6),
  ], 16));
  part('vamp', 'boots', foot, () => loft([
    L(0.034, 0.065, 0.128, -0.058, 3.6), L(0.063, 0.065, 0.126, -0.058, 3.5),
    L(0.082, 0.062, 0.117, -0.052, 3.2), L(0.101, 0.058, 0.084, -0.021),
    L(0.136, 0.054, 0.062, 0.002),
  ], 16));
  tube('toe_seam', 'hide', foot, curve([[x - 0.061, -0.136, 0.04], [x - 0.050, -0.121, 0.079],
    [x, -0.115, 0.094], [x + 0.050, -0.121, 0.079], [x + 0.061, -0.136, 0.04]], 12), 0.003);
  part('boot', 'boots', ramp(foot, shin, 0.081, 0.143), () => loft([
    L(0.064, 0.057, 0.068), L(0.109, 0.062, 0.074), L(0.143, 0.06, 0.063),
    L(0.180, 0.058, 0.065), L(0.285, 0.071, 0.077), L(0.325, 0.070, 0.075),
  ], 16));
  hoop('turnover', 'hide', shin, L(0.30, 0.076, 0.081), 0.270, 0.333, 0.005, 16);
  hoop('boot_binding', 'boots', shin, L(0.31, 0.078, 0.083), 0.310, 0.325, 0.004, 16);
  hoop('ankle', 'hide', shin, L(0.164, 0.062, 0.067), 0.153, 0.178, 0.004, 14);
  rivet('buckle', shin, [x + side * 0.080, -0.013, 0.302], [side, 0, 0], 0.016);
  for (let j = 0; j < 3; j++) {
    const z = 0.184 + j * 0.024;
    for (const s of [-1, 1]) {
      tube('laces', 'hide', shin, [[x + s * 0.038, -0.057 - j * 0.002, z], [x, -0.070 - j * 0.002, z + 0.011],
        [x - s * 0.038, -0.061 - j * 0.002, z + 0.021]], 0.0036, 5);
    }
  }
  part('trousers', 'trousers', (p) => {
    if (p[2] < 0.65) return ramp(shin, thigh, 0.417, 0.519)(p);
    return ramp(thigh, 'Pelvis', 0.806, 0.94)(p);
  }, () => loft([
    L(0.263, 0.063, 0.065), L(0.332, 0.069, 0.072), L(0.367, 0.078, 0.081),
    L(0.382, 0.069, 0.070), L(0.426, 0.069, 0.081), L(0.472, 0.073, 0.082, -0.004),
    L(0.49, 0.067, 0.078), L(0.518, 0.079, 0.083), L(0.543, 0.076, 0.080),
    L(0.615, 0.087, 0.094), L(0.763, 0.096, 0.102), L(0.83, 0.095, 0.099),
    S(0.915, 0.083, 0.087, side * 0.086),
  ], 16, { mod: (p, phi, j) => {
    const fold = Math.cos(7 * phi + 0.23 * j) * 0.0036;
    return [p[0] + fold * Math.sin(phi), p[1] + fold * Math.cos(phi), p[2] + fold];
  }}));
  hoop('knee_wrap', 'hood', thigh, L(0.525, 0.078, 0.082), 0.516, 0.556, 0.006, 16);
  hoop('knee_piping', 'waves', thigh, L(0.535, 0.082, 0.086), 0.52, 0.542, 0.003, 16);
}

function arm(s) {
  const suffix = s > 0 ? 'L' : 'R';
  const upper = 'Arm' + suffix, lower = 'Forearm' + suffix;
  const A = (z, w, d, x = 0.263) => S(z, w, d, s * x, 0, 2.17);
  // Full sleeves gather just above the elbow and at the leather bracers.
  part('sleeve', 'coat', (p) => {
    if (p[2] < 1.22) return ramp(lower, upper, 1.025, 1.139)(p);
    return ramp(upper, 'Spine', 1.34, 1.49)(p).map(([bone, w]) => [bone, bone === 'Spine' ? 0.58 * w : w]);
  }, () => loft([
    A(0.965, 0.042, 0.047), A(1.010, 0.050, 0.052), A(1.030, 0.053, 0.058),
    A(1.043, 0.069, 0.072),
    A(1.063, 0.06, 0.068), A(1.091, 0.067, 0.070, 0.260), A(1.115, 0.063, 0.065, 0.259),
    A(1.153, 0.073, 0.075, 0.254), A(1.186, 0.069, 0.073, 0.251),
    A(1.26, 0.079, 0.081, 0.246), A(1.349, 0.084, 0.087, 0.231),
    A(1.392, 0.077, 0.079, 0.217), A(1.424, 0.059, 0.062, 0.199), A(1.435, 0.042, 0.040, 0.180),
  ], 16, { mod: (p, phi, j, q) => {
    const k = 1 + 0.04 * Math.sin(6 * phi + j * 0.53);
    return [q.cx + (p[0] - q.cx) * k, p[1] * k, p[2] - Math.cos(phi * 3.0 + j * 2.3) * 0.006];
  }}));
  hoop('armband', 'waves', upper, A(1.23, 0.079, 0.081, 0.247), 1.195, 1.256, 0.006, 18);
  part('bracer', 'boots', lower, () => loft([
    A(0.831, 0.034, 0.041), A(0.881, 0.047, 0.048), A(0.92, 0.049, 0.052),
    A(1.011, 0.064, 0.069), A(1.027, 0.070, 0.075),
  ], 14));
  hoop('bracer_turnover', 'glove', lower, A(1.022, 0.069, 0.074), 1.011, 1.034, 0.005, 16);
  for (const [z, w] of [[0.891, 0.048], [0.996, 0.063]]) {
    hoop('strap', 'hide', lower, A(z, w, w + 0.006), z - 0.013, z + 0.013, 0.005, 14);
    rivet('stud', lower, [s * (0.265 + w), -0.013, z], [s, 0, 0], 0.0095);
  }
  for (let i = 0; i < 4; i++) {
    const tie = Array.from({ length: 11 }, (_, j) => {
      const angle = (j - 5) * 0.22;
      const z = 0.917 + i * 0.018 + j * 0.0014;
      const radius = 0.049 + 0.166 * (z - 0.92) + (j === 0 || j === 10 ? -0.004 : 0.004);
      return [s * (0.263 + radius * Math.cos(angle)), (radius + 0.005) * Math.sin(angle), z];
    });
    tube('leather_tie', 'scarf', lower, tie, 0.0037, 5);
  }
  buildFist(s, lower);
}

function coat() {
  const trunk = ramp('Pelvis', 'Spine', 0.98, 1.14);
  const chest = [
    S(0.807, 0.183, 0.117), S(0.894, 0.175, 0.127), S(0.973, 0.163, 0.118),
    S(1.014, 0.157, 0.117), S(1.127, 0.164, 0.118), S(1.271, 0.184, 0.126),
    S(1.348, 0.201, 0.118, 0, 0.007), S(1.385, 0.203, 0.105), S(1.423, 0.16, 0.089),
    S(1.459, 0.107, 0.079),
  ];
  part('jacket', 'coat', trunk, () => loft(chest, 24));
  // A split riding coat. Each panel follows its own thigh below the hip,
  // easing up to the belt so a lunge does not drive a knee through the hem.
  for (const side of [-1, 1]) {
    const thigh = side > 0 ? 'ThighL' : 'ThighR';
    const drape = (p) => {
      const w = 0.96 * (1 - smoothstep(0.810, 0.960, p[2]));
      return [[thigh, w], ['Pelvis', 1 - w]];
    };
    const N = 24;
    const stripAt = (z, layer) => Array.from({ length: N + 1 }, (_, i) => {
      const opening = lerp(0.025, -0.054, smoothstep(0.75, 0.96, z));
      const phi = (side > 0 ? Math.PI : 0) + opening + (Math.PI - 2 * opening) * i / N;
      const flare = 0.978 - z;
      const pleat = 0.030 * flare * Math.cos(10 * phi);
      const shoulder = -0.04 * Math.pow(Math.max(0, -Math.cos(phi)), 10);
      const height = z - flare * (0.12 * Math.cos(phi) + 1.7 * shoulder);
      const shape = S(height, 0.182 + 0.27 * flare + layer + pleat,
        0.128 + 0.24 * flare + layer + pleat, 0, 0.007, 3.2);
      return onSection(shape, phi);
    });
    // Clockwise profile viewed from the end of the hem, including a
    // narrow return on the inside. Keep the embroidery flush with the fold.
    const panel = (name, region, rows) => part(name, region, drape, () => {
      const grid = rows.map(([z, offset]) => stripAt(z, offset));
      const uv = (i, j) => [i / N, rows[j][2]];
      for (let j = 0; j < grid.length; j++) {
        const next = (j + 1) % grid.length;
        const a = grid[j], b = grid[next];
        for (let i = 0; i < N; i++) {
          g.addQuad(a[i], a[i + 1], b[i + 1], b[i], uv(i, j), uv(i + 1, j), uv(i + 1, next), uv(i, next));
        }
      }
      for (const i of [0, N]) {
        const pts = grid.map((row) => row[i]);
        g.polyN(pts, [-side, 0, 0], 0, 1, rows.map(([z, layer]) => [0.45 + layer * 10, (z - 0.70) * 3]));
      }
    }, true);
    panel('flare', 'coat', [[0.727, 0, 0.02], [0.8, 0, 0.30], [0.876, 0, 0.61], [0.932, 0, 0.85],
      [0.973, -0.004, 0.99], [0.967, -0.011, 0.90], [0.927, -0.008, 0.82], [0.876, -0.008, 0.58],
      [0.8, -0.008, 0.27], [0.727, -0.008, 0.12]]);
    panel('embroidered_hem', 'waves', [[0.721, 0.002, 0], [0.733, 0.005, 0.18], [0.790, 0.004, 1],
      [0.788, -0.001, 0.87], [0.730, -0.005, 0.15], [0.721, -0.005, 0.05]]);
  }
  hoop('waistband', 'hood', 'Pelvis', S(0.97, 0.178, 0.132), 0.937, 1.022, 0.005);
  hoop('belt', 'boots', trunk, S(0.976, 0.184, 0.138), 0.956, 1.007, 0.005);
  box('buckle', 'brass', 'Pelvis', [0, -0.145, 0.982], [0.057, 0.009, 0.035], 0.006);
  box('buckle_inset', 'boots', 'Pelvis', [0, -0.155, 0.982], [0.043, 0.004, 0.022], 0.003);
  rivet('buckle_pin', 'Pelvis', [0, -0.160, 0.982], front, 0.012);
  strip('inner_lapel', 'hood', trunk, [[0.158, -0.067, 1.363], [0.101, -0.119, 1.290], [0.058, -0.131, 1.226],
    [0.003, -0.124, 1.151], [-0.09, -0.118, 1.010]], [0.023, 0.037, 0.041, 0.037, 0.020], front, 0.006);
  strip('cross_strap', 'hide', trunk, [[-0.164, -0.073, 1.379], [-0.124, -0.116, 1.301], [-0.071, -0.136, 1.210],
    [0.022, -0.137, 1.142], [0.14, -0.098, 1.017], [0.17, -0.06, 0.961]], [0.021, 0.028, 0.029, 0.029, 0.026, 0.026], front, 0.008);
  for (const [i, x, z] of [[0, -0.098, 1.251], [1, -0.069, 1.218], [2, -0.04, 1.189]]) {
    rivet('strap_pin_' + i, 'Spine', [x, -0.143, z], front, 0.008);
  }
  // A small leather document case, a tied bedroll and a rolled paper map.
  // The animated scarf clears the back panel at the top of the pack.
  box('satchel', 'boots', 'Spine', [0, 0.146, 1.175], [0.137, 0.063, 0.113], 0.028);
  box('pocket', 'hide', 'Spine', [0, 0.204, 1.162], [0.108, 0.018, 0.074], 0.016);
  box('satchel_flap', 'glove', 'Spine', [0, 0.211, 1.206], [0.126, 0.020, 0.052], 0.016);
  for (const s of [-1, 1]) {
    const x = s * 0.075;
    box('leather_loop', 'hide', 'Spine', [x, 0.231, 1.170], [0.014, 0.005, 0.070], 0.004);
    rivet('button', 'Spine', [x, 0.236, 1.144], back, 0.011);
    strip('pack_strap', 'boots', 'Spine', [[s * 0.164, 0.047, 1.042], [s * 0.137, 0.106, 1.185],
      [s * 0.133, 0.105, 1.325], [s * 0.152, 0.06, 1.382]], [0.023, 0.023, 0.026, 0.027], back, 0.008);
  }
  const bed = [0, 0.145, 1.305], dir = [1, 0, 0];
  stud('roll', 'hood', 'Spine', bed, dir, [[0, -0.169], [0.042, -0.169], [0.051, -0.156],
    [0.050, 0.156], [0.042, 0.169], [0, 0.169]], 16);
  for (const s of [-1, 1]) {
    stud('roll_strap', 'hide', 'Spine', [0.10 * s, bed[1], bed[2]], dir, [[0.046, -0.017],
      [0.056, -0.014], [0.056, 0.014], [0.046, 0.017]], 16);
    stud('spiral', 'coat', 'Spine', [0.169 * s, bed[1], bed[2]], [s, 0, 0],
      [[0.032, -0.003], [0.032, 0.001], [0.017, 0.004], [0, 0.004]], 12);
  }
  stud('scroll', 'light', 'Spine', [0.134, 0.157, 1.149], [0.16, 0, 1],
    [[0, -0.146], [0.026, -0.145], [0.026, 0.137], [0, 0.137]], 12);
  box('scroll_case', 'hide', 'Spine', [0.132, 0.16, 1.139], [0.032, 0.037, 0.082], 0.012);
  hoop('collar', 'hood', 'Spine', S(1.38, 0.169, 0.119), 1.352, 1.432, 0.005);
  // Two loose folds wound in opposing directions.
  for (const i of [0, 1]) {
    const z = 1.396 + i * 0.064;
    const w = 0.195 - 0.020 * i, d = 0.161 - i * 0.005;
    const zBias = i === 1 ? 0.018 : -0.018;
    part('wind_scarf', 'scarf', 'Spine', () => loft([
      S(z - 0.049, w - 0.026, d - 0.02), S(z - 0.036, w - 0.004, d),
      S(z, w + 0.008, d + 0.009), S(z + 0.032, w, d),
      S(z + 0.044, w - 0.011, d - 0.005),
    ], 28, { mod: (p, phi) => [p[0], p[1], p[2] + zBias * Math.sin(phi) + 0.020 * Math.cos(phi)] }));
  }
  const pin = [-0.144, -0.121, 1.360], pinAxis = [-0.57, -0.82, 0];
  stud('brooch', 'brass', 'Spine', pin, pinAxis, [[0.029, -0.012], [0.035, 0.004], [0.031, 0.012], [0, 0.012]], 18);
  stud('jade', 'hood', 'Spine', pin, pinAxis, [[0.022, 0.011], [0.020, 0.015], [0.014, 0.019], [0, 0.021]], 14);
}

// Hood sections lie in XZ. The opening is recessed, leaving a rolled velvet
// rim around the forehead and allowing the chin to tuck into the scarf.
function head() {
  const bone = 'Head';
  const section = (y, w, h, z, offset = 0) => Array.from({ length: 32 }, (_, i) => {
    const a = TAU * i / 32, c = Math.cos(a);
    return [Math.sin(a) * w * (1 + 0.055 * c), y - Math.max(0, c) * offset, z + c * h];
  });
  const rim = section(-0.112, 0.128, 0.140, 1.607, 0.034);
  const hood = [
    section(-0.030, 0.061, 0.074, 1.601), section(-0.099, 0.115, 0.120, 1.609, 0.021),
    rim, section(-0.105, 0.142, 0.149, 1.608, 0.035),
    section(-0.066, 0.157, 0.158, 1.616, 0.024), section(0.001, 0.161, 0.164, 1.620),
    section(0.084, 0.149, 0.155, 1.615), section(0.13, 0.124, 0.123, 1.612),
    section(0.167, 0.088, 0.081, 1.601), section(0.186, 0.043, 0.036, 1.596),
    section(0.191, 0.024, 0.012, 1.591),
  ];
  part('hood', 'hood', bone, () => skinRings(hood));
  tube('hood_piping', 'scarf', bone, [...rim, rim[0]], 0.010, 8);
  const edge = section(-0.099, 0.145, 0.150, 1.610, 0.036);
  tube('hood_stitch', 'hide', bone, [...edge, edge[0]], 0.004, 6);
  tube('back_seam', 'coat', bone, curve([[0, -0.14, 1.750], [0, -0.095, 1.773], [0, 0, 1.784],
    [0, 0.085, 1.769], [0, 0.134, 1.732], [0, 0.175, 1.677], [0, 0.192, 1.602]], 19), 0.0048);
  // Warm oval face, angular side locks and highlights small enough to read in profile.
  blob('face', 'skin', bone, [0, -0.046, 1.609], [0.126, 0.116, 0.136], 24, 16);
  blob('nose', 'skin', bone, [0, -0.158, 1.571], [0.013, 0.014, 0.014], 10, 6);
  tube('mouth', 'hair', bone, [[-0.018, -0.147, 1.542], [0, -0.149, 1.540], [0.018, -0.147, 1.542]], 0.0024, 5);
  for (const s of [-1, 1]) {
    blob('eye', 'ink', bone, [s * 0.052, -0.153, 1.601], [0.012, 0.008, 0.020]);
    blob('eye_light', 'light', bone, [s * 0.052 - 0.002, -0.160, 1.610], [0.004, 0.0027, 0.004], 8, 5);
    tube('brow', 'hair', bone, [[s * 0.022, -0.157, 1.636], [s * 0.052, -0.150, 1.645],
      [s * 0.072, -0.139, 1.643]], [0.005, 0.006, 0.003], 7);
    strip('side_lock', 'hair', bone, [[s * 0.082, -0.115, 1.689], [s * 0.094, -0.130, 1.641],
      [s * 0.097, -0.122, 1.596], [s * 0.099, -0.102, 1.553]], [0.02, 0.018, 0.016, 0.002], [s * 0.4, -1, 0], 0.009);
    stud('ear_clasp', 'brass', bone, [s * 0.15, -0.062, 1.568], [s, 0, 0],
      [[0.015, -0.007], [0.020, -0.002], [0.017, 0.005], [0, 0.008]], 12);
    // Short crossed repair stitches break up the solid side silhouette.
    for (let i = 0; i < 3; i++) {
      const y = -0.036 + i * 0.027;
      tube('stitch', 'hide', bone, [[s * 0.158, y - 0.005, 1.629], [s * 0.162, y + 0.012, 1.651]], 0.0037, 6);
    }
  }
  blob('fringe', 'hair', bone, [0, -0.095, 1.687], [0.108, 0.061, 0.046], 20, 10);
  for (let i = 0; i < 5; i++) {
    const x = (i - 2) * 0.038;
    const z = [1.637, 1.656, 1.648, 1.634, 1.651][i];
    const y = -0.159 + x * x * 3;
    strip('forelock', 'hair', bone, [[x - 0.019, -0.129, 1.708], [x - 0.009, y, 1.676],
      [x + 0.018, y - 0.002, z]], [0.021, 0.024, 0.002], front, 0.009);
  }
}

coat();
for (const s of [-1, 1]) {
  leg(s);
  arm(s);
}
head();
return await exportGlb();
