// Offline Baku scenery for Lantern Crossing. Each GLB uses metres and +Y up.
// ba script recipes/baku/lantern_bridge.js --params '{"asset":"lantern"}' --root .
// The lantern pivots at its suspension pin. The timberwork rests on the deck.
import { Geo, TAU, paintMaterial, brushedFn, woodFn, fbm2, exportAsset } from './cozy_kit.js';
import { resetEmptyScene } from './pbr_tex.js';

const asset = params.asset;
const out = params.out ?? 'assets/showcase/bridge/' + asset + '.glb';
const g = new Geo();
const cos = Math.cos,
  sin = Math.sin;
const array = (n, f) => Array.from({ length: n }, (_, i) => f(i));
const box = (x, y, z, w, d, h, m, chamfer = 0.006) =>
  g.cbox(x - w / 2, x + w / 2, y - d / 2, y + d / 2, z - h / 2, z + h / 2, chamfer, m);
const disk = (z, r, h, mat, count = 24) =>
  g.lathe(
    [
      [0, z],
      [r * 0.97, z],
      [r, z + h * 0.16],
      [r, z + h * 0.84],
      [r * 0.97, z + h],
      [0, z + h],
    ],
    count,
    mat,
  );

function lacquer() {
  return paintMaterial(
    'Vermilion cedar',
    128,
    128,
    woodFn({
      light: [0.48, 0.046, 0.022],
      dark: [0.12, 0.009, 0.008],
      alongV: true,
      rings: 8,
      seed: 37,
      rough: [0.23, 0.39],
    }),
    { coat: 0.6, coatRough: 0.17, bump: 1.2 },
  );
}
function timber() {
  return paintMaterial(
    'Blackened cedar',
    128,
    128,
    woodFn({
      light: [0.1, 0.036, 0.024],
      dark: [0.023, 0.011, 0.012],
      seed: 14,
      rough: [0.19, 0.38],
    }),
    { coat: 0.45, coatRough: 0.18, bump: 1.6 },
  );
}
const brass = () =>
  paintMaterial(
    'Brushed bronze',
    64,
    64,
    brushedFn({
      base: [0.76, 0.38, 0.096],
      rough: 0.32,
      seed: 19,
      metal: 0.78,
    }),
    { bump: 0.36 },
  );
const cord = () =>
  paintMaterial(
    'Twisted hemp',
    64,
    64,
    (u, v) => {
      const h = 0.5 + 0.5 * cos(TAU * (u * 3 + v * 18));
      return { c: [0.24 + 0.13 * h, 0.101 + 0.06 * h, 0.035 + 0.012 * h], rough: 0.55, h };
    },
    { bump: 2.1 },
  );

// The same five-petal river plum crest repeats around each folded paper skin.
function lantern() {
  const paper = paintMaterial(
    'Oiled paper',
    512,
    256,
    (u, v) => {
      const x = (((u * 4) % 1) - 0.5) * 1.42,
        y = (v - 0.5) * 2;
      const r = Math.hypot(x, y),
        a = Math.atan2(y, x);
      const n = fbm2(u, v, 23, 3, 17);
      const ink = (r > 0.265 && r < 0.294) || (r < 0.164 + 0.064 * sin(5 * a) && r > 0.055);
      const shade = ink ? 0.055 : 1;
      const rib = 0.76 + 0.24 * Math.sqrt(0.5 - 0.5 * cos(v * TAU * 23));
      const belly = Math.pow(Math.max(0, sin(v * Math.PI)), 1.1);
      const hot = shade * rib * (0.3 + 0.7 * belly) * (0.88 + 0.2 * n);
      return {
        c: [0.94 * shade, 0.142 * shade, 0.025 * shade],
        e: [hot, 0.038 * hot + 0.24 * hot * belly * belly, 0.023 * hot],
        rough: 0.6,
        h: 0.35 + 0.5 * rib + 0.06 * n,
      };
    },
    { emissiveStrength: 5.2, bump: 2.7 },
  );
  // The ribs alter the silhouette as the lantern swings against the sky.
  const profile = array(93, (i) => {
    const t = i / 92;
    return [
      0.119 + 0.116 * Math.pow(Math.max(0, sin(Math.PI * t)), 0.64) - 0.004 * cos(23 * TAU * t),
      -0.716 + 0.55 * t,
    ];
  });
  g.lathe(profile, 40, 0, { phase: Math.PI / 4 });
  for (const y of [-0.739, -0.183]) {
    disk(y, 0.132, 0.049, 1, 32);
    disk(y + 0.008, 0.135, 0.006, 2, 32);
    disk(y + 0.032, 0.135, 0.007, 2, 32);
  }
  g.tube(
    [
      [0, 0, 0.008],
      [0, 0, -0.135],
    ],
    0.0085,
    8,
    3,
  );
  g.lathe(
    [
      [0, -0.14],
      [0.076, -0.14],
      [0.072, -0.119],
      [0.03, -0.101],
      [0.03, -0.07],
      [0, -0.066],
    ],
    20,
    2,
  );
  g.lathe(
    [
      [0, -0.815],
      [0.018, -0.815],
      [0.037, -0.788],
      [0.029, -0.765],
      [0.056, -0.751],
      [0.06, -0.733],
      [0, -0.733],
    ],
    20,
    2,
  );
  for (let i = 0; i < 11; i++) {
    const a = (i * TAU) / 11;
    g.tube(
      [
        [0.012 * cos(a), 0.012 * sin(a), -0.8],
        [0.015 * cos(a), 0.015 * sin(a), -0.855],
        [0.022 * cos(a) + 0.008, 0.022 * sin(a), -0.944 + 0.009 * cos(3 * a)],
      ],
      [0.004, 0.005, 0.006],
      5,
      4,
    );
  }
  disk(-0.834, 0.023, 0.011, 2);
  return [paper, timber(), brass(), cord(), lacquer()];
}

function piling(high) {
  const top = high ? 2.56 : 0.73;
  box(0, 0, top / 2 - 0.075, 0.164, 0.164, top + 0.15, 0, 0.012);
  box(0, 0, 0.034, 0.235, 0.235, 0.11, 1, 0.012);
  for (const y of [0.1, 0.13, top - 0.175, top - 0.14]) box(0, 0, y, 0.184, 0.184, 0.02, 2, 0.004);
  for (const y of [0.54, 0.568, 0.596, 0.624]) {
    const ring = array(9, (i) => [0.111 * cos((i * TAU) / 8), 0.111 * sin((i * TAU) / 8), y]);
    g.tube(ring, 0.0145, 7, 3);
  }
  box(0, 0, top - 0.045, 0.208, 0.208, 0.092, 1, 0.009);
  box(0, 0, top - 0.017, 0.219, 0.219, 0.014, 2, 0.004);
  g.lathe(
    [
      [0, top - 0.006],
      [0.104, top - 0.006],
      [0.105, top + 0.02],
      [0.06, top + 0.041],
      [0.046, top + 0.06],
      [0.06, top + 0.078],
      [0.073, top + 0.115],
      [0.062, top + 0.155],
      [0.027, top + 0.198],
      [0, top + 0.237],
    ],
    16,
    2,
  );
  if (high) {
    box(0, -0.158, 2.278, 0.148, 0.74, 0.124, 0, 0.012);
    box(0, -0.488, 2.278, 0.164, 0.096, 0.14, 1, 0.009);
    box(0, -0.444, 2.278, 0.166, 0.016, 0.143, 2, 0.004);
    g.beam([0, -0.038, 1.907], [0, -0.344, 2.257], 0.045, 0.042, 0.007, 1);
    for (const y of [1.13, 1.865, 2.353]) box(0, 0, y, 0.181, 0.181, 0.043, 1, 0.006);
    for (const y of [1.172, 1.9, 2.39]) box(0, 0, y, 0.18, 0.18, 0.014, 2, 0.004);
    g.tube(
      [
        [0, -0.43, 2.23],
        [0, -0.43, 2.17],
      ],
      0.017,
      10,
      2,
    );
  }
  return [lacquer(), timber(), brass(), cord()];
}

// Each sweep is a broad curved tile surface with a raised corner ridge.
// The screen behind the balcony emits through its timber mullions.
function tower() {
  const tile = paintMaterial(
    'Slate tile',
    128,
    128,
    (u, v) => {
      const edge = 0.5 + 0.5 * cos(TAU * 12 * u);
      const h = 0.024 + 0.015 * edge + 0.009 * fbm2(u, v, 11, 2, 6);
      return { c: [h * 0.63, h, h * 1.48], rough: 0.29, h: edge * 0.49 + 0.1 * sin(7 * TAU * v) };
    },
    { bump: 3.5 },
  );
  const shoji = paintMaterial(
    'Lit shoji',
    64,
    64,
    (u, v) => {
      const a = 0.68 + 0.23 * fbm2(u, v, 4, 2, 55);
      return { c: [0.85, 0.39, 0.09], e: [a, a * 0.315, a * 0.071], rough: 0.68 };
    },
    { emissiveStrength: 2.9 },
  );
  box(0, 0, 0.31, 4.21, 4.21, 0.62, 1, 0.075);
  box(0, 0, 0.61, 4.36, 4.36, 0.16, 2, 0.022);
  for (let j = 0; j < 3; j++) {
    const s = 1 - 0.136 * j,
      z = 0.71 + j * 2.065,
      R = 2.86 * s,
      w = 1.58 * s;
    box(0, 0, z + 0.91, w * 2, w * 2, 1.83, 1, 0.035);
    box(0, 0, z + 0.94, w * 2 + 0.036, w * 2 + 0.036, 0.874, 4, 0.006);
    for (const h of [0.448, 1.385, 1.49]) box(0, 0, z + h, w * 2 + 0.24, w * 2 + 0.24, 0.093, 0, 0.013);
    box(0, 0, z + 1.55, w * 2 + 0.47, w * 2 + 0.47, 0.13, 1, 0.016);
    for (let k = 0; k < 4; k++) {
      const a = (k * TAU) / 4,
        V = (x, y, h) => [x * cos(a) - y * sin(a), x * sin(a) + y * cos(a), z + h];
      for (let i = -6; i <= 6; i++) {
        const p = V((w * i) / 6, -w - 0.044, 0.91);
        const hw = i % 3 === 0 ? 0.114 : 0.045;
        box(...p, hw, hw, i % 3 === 0 ? 1.64 : 0.91, i % 3 === 0 ? 0 : 1, 0.007);
      }
      const pt = (t, u) =>
        V(
          t * R * (1 - 0.78 * u),
          -R * (1 - 0.78 * u),
          1.55 + (0.29 + u * 0.88) * u + 0.45 * Math.pow(t, 4) * (1 - u),
        );
      for (let i = 0; i < 16; i++) {
        const l = i / 8 - 1,
          h = l + 0.125;
        for (let n = 0; n < 4; n++) {
          const u = n / 4,
            v = (n + 1) / 4;
          g.polyN([pt(l, u), pt(h, u), pt(h, v), pt(l, v)], [0, 0, 1], 3, 1, [
            [l, u],
            [h, u],
            [h, v],
            [l, v],
          ]);
        }
        g.beam(pt(l, 0), pt(h, 0), 0.06, 0.061, 0.011, 0);
        const face = pt(l, 0);
        face[2] += 0.073;
        const end = pt(h, 0);
        end[2] += 0.073;
        g.tube([face, end], 0.031, 6, 2);
      }
      const ridge = array(7, (i) => pt(-1, i / 6));
      g.tube(ridge, 0.083, 8, 3);
      g.blob(pt(-1, 0), [0.115, 0.115, 0.146], 8, 5, 2);
    }
  }
  const y = 7.53;
  g.lathe(
    [
      [0, y - 0.34],
      [0.83, y - 0.34],
      [0.83, y - 0.13],
      [0.36, y + 0.14],
      [0.13, y + 0.3],
      [0.065, y + 1.65],
      [0, y + 1.84],
    ],
    12,
    3,
  );
  for (let i = 0; i < 7; i++) disk(y + 0.27 + i * 0.188, 0.312 - 0.026 * i, 0.063, 2, 12);
  g.blob([0, 0, y + 1.58], [0.128, 0.128, 0.16], 12, 8, 2);
  return [lacquer(), timber(), brass(), tile, shoji];
}

// The frame is open from above for the wet planks. The far rope sags
// across the central span, and the near rail ends at two mooring posts.
function frame() {
  const stations = [-7.48, -4.92, -2.36, 2.36, 4.92, 7.48];
  for (const side of [-1, 1]) {
    const s = side * 1.12;
    box(0, s, -0.91, 15.68, 0.152, 1.79, 1, 0.015);
    box(0, s, -0.143, 15.73, 0.244, 0.215, 0, 0.021);
    box(0, s, -0.283, 15.74, 0.239, 0.04, 2, 0.008);
    box(0, s, -0.367, 15.75, 0.24, 0.136, 1, 0.014);
    box(0, s, -1.59, 15.73, 0.22, 0.15, 0, 0.018);
    // Individually capped ends and two rows of domed pegs through the boards.
    for (let i = 0; i < 56; i++) {
      const x = (i - 27.5) * 0.28;
      box(x, side * 1.172, -0.043, 0.274, 0.19, 0.086, 1, 0.007);
      for (const dx of [-0.074, 0.074]) {
        g.blob([x + dx, side * 0.967, -0.002], [0.014, 0.014, 0.006], 7, 3, 2);
      }
    }
    for (const x of [...stations, 0]) {
      box(x, side * 1.197, -1.21, 0.267, 0.247, 2.25, 1, 0.026);
      for (const z of [-0.472, -1.41]) {
        box(x, side * 1.197, z, 0.29, 0.276, 0.117, 2, 0.014);
        g.blob([x, side * 1.336, z], [0.045, 0.028, 0.045], 8, 4, 1);
      }
      for (const d of [-1, 1]) {
        if (Math.abs(x + d * 1.07) < 7.81)
          g.beam([x, side * 1.21, -1.3], [x + d * 1.07, side * 1.21, -0.375], 0.072, 0.067, 0.011, 0);
      }
    }
    for (let i = 0; i < stations.length - 1; i++) {
      const mid = i === 2;
      if (mid && side < 0) continue;
      const path = array(29, (j) => {
        const u = j / 28;
        return [
          stations[i] * (1 - u) + stations[i + 1] * u,
          s + 0.019 * sin(Math.PI * u),
          0.585 - (mid ? 1.33 : 0.48) * u * (1 - u),
        ];
      });
      g.tube(path, 0.023, 8, 3);
    }
  }
  box(0, 0, -1.82, 15.68, 2.25, 0.1, 1, 0.009);
  for (const x of [-7.8, 7.8]) box(x, 0, -0.912, 0.073, 2.22, 1.804, 1, 0.009);
  return [lacquer(), timber(), brass(), cord()];
}

// Warm paper screens on a shallow cedar tray. Waterline at local Z = 0.
function floatLight() {
  const shade = paintMaterial(
    'Floating plum',
    128,
    128,
    (u, v) => {
      const x = u - 0.5,
        y = v - 0.5;
      const r = Math.hypot(x, y);
      const noise = 0.11 * fbm2(u, v, 14, 3, 122);
      const ink = r < 0.107 + 0.035 * sin(5 * Math.atan2(y, x)) && r > 0.035;
      const a = (ink ? 0.13 : 1) * (0.91 + noise) * (0.52 + 0.48 * Math.max(0, 1 - 2 * r));
      return { c: [a, a * 0.48, a * 0.12], e: [a, a * 0.28, a * 0.035], rough: 0.69, h: noise };
    },
    { emissiveStrength: 6, bump: 0.7 },
  );
  box(0, 0, 0.007, 0.41, 0.41, 0.074, 0, 0.009);
  box(0, 0, 0.047, 0.39, 0.39, 0.029, 1, 0.005);
  box(0, 0, 0.065, 0.36, 0.36, 0.015, 0, 0.005);
  for (let i = 0; i < 4; i++) {
    const a = (i * TAU) / 4;
    const p = (x, z) => [x * cos(a) + 0.146 * sin(a), x * sin(a) - 0.146 * cos(a), z];
    const point = p(-0.146, 0.244);
    box(...point, 0.015, 0.015, 0.358, 0, 0.003);
    g.polyN(
      [p(-0.146, 0.067), p(0.146, 0.067), p(0.146, 0.413), p(-0.146, 0.413)],
      [sin(a), -cos(a), 0],
      2,
      1,
      [
        [0, 0],
        [1, 0],
        [1, 1],
        [0, 1],
      ],
    );
    g.beam(p(-0.154, 0.414), p(0.154, 0.414), 0.013, 0.012, 0.003, 1);
  }
  box(0, 0, 0.4, 0.29, 0.29, 0.009, 2, 0.002);
  return [timber(), lacquer(), shade];
}

await resetEmptyScene();
const parts = {
  float: floatLight,
  frame,
  lantern,
  tower,
  post: () => piling(true),
  bollard: () => piling(false),
};
if (!parts[asset]) throw new Error('Choose float, frame, lantern, tower, post or bollard');
return await exportAsset(g, 'Crossing_' + asset, parts[asset](), out, 34);
