// Z up in Baku. +Y points towards the sea (-Z) after the glTF export.
// Each scatter asset uses a single atlas and primitive across all its parts.
import { resetEmptyScene } from './pbr_tex.js';
import {
  Geo,
  TAU,
  add,
  mul,
  mix3,
  hash2,
  fbm2,
  smoothstep,
  paintMaterial,
  exportAsset,
  woodFn,
  yawAxes,
} from './cozy_kit.js';

const { sin, cos } = Math;
const g = new Geo();
const rnd = (i, j) => hash2(i, j, 357);
const radial = (a, r, h) => [cos(a) * r, sin(a) * r, h];
const zone = (i, fn) => g.region([0.03, (i + 0.08) / 4, 0.97, (i + 0.92) / 4], fn);

function atlas(name, paints, width = 96) {
  return paintMaterial(
    name,
    width,
    128,
    (u, v) => {
      const i = Math.floor(v * 4);
      return paints[i](u, v * 4 - i);
    },
    { bump: 1.6 },
  );
}

function pigment(low, high, seed, rough = 0.77) {
  return (u, v) => {
    const n = fbm2(u, v, 6, 3, seed);
    return { c: mix3(low, high, n * 0.55 + v * 0.45), rough, h: 0.25 + n * 0.5 };
  };
}

const grain = (dark, light, seed, alongV = false) =>
  woodFn({ dark, light, seed, alongV, rings: alongV ? 11 : 6, rough: [0.57, 0.86] });

function pier() {
  const timber = atlas(
    'Salt bleached cedar',
    [
      grain([0.14, 0.072, 0.036], [0.58, 0.405, 0.265], 7),
      grain([0.115, 0.064, 0.043], [0.42, 0.315, 0.23], 17),
      grain([0.041, 0.022, 0.017], [0.19, 0.115, 0.066], 21, true),
      pigment([0.034, 0.06, 0.026], [0.14, 0.165, 0.056], 8),
    ],
    128,
  );
  const hemp = paintMaterial('Hemp', 32, 32, (u, v) => {
    const twist = sin((u * 4 - v * 7) * TAU);
    return { c: mul([0.52, 0.34, 0.16], 0.82 + twist * 0.16), h: 0.5 + twist * 0.19, rough: 0.84 };
  });
  // Deck surface at 2.45 m, collision top at world y = 0.35 m.
  for (let i = 0; i < 19; ++i) {
    const y = (i - 9) * 0.248,
      z = 2.383 + 0.013 * rnd(i, 1);
    const axes = yawAxes(0.004 * (rnd(i, 2) - 0.5));
    const roll = (rnd(i, 3) - 0.5) * 0.006;
    axes[0][2] = roll;
    axes[2][0] = -roll;
    zone(rnd(i, 0) > 0.65 ? 1 : 0, () =>
      g.cboxA([0.065 * (rnd(i, 4) - 0.5), y, z], axes, [1.64 + 0.065 * rnd(i, 5), 0.113, 0.06], 0.014),
    );
    for (const x of [-1.12, 1.12]) {
      zone(2, () =>
        g.lathe(
          [
            [0, z + 0.055],
            [0.018, z + 0.055],
            [0.016, z + 0.064 + x * roll],
            [0, z + 0.064 + x * roll],
          ],
          6,
          0,
          { c: [x, y, 0] },
        ),
      );
    }
  }
  for (const sign of [-1, 1]) {
    const x = 1.42 * sign;
    zone(2, () => g.cboxA([sign * 1.12, 0, 2.2], yawAxes(0), [0.105, 2.34, 0.14], 0.018));
    for (const y of [-1.2, 0.18, 1.5]) {
      const h = y === 1.5 ? 3.09 : 2.77;
      zone(2, () =>
        g.lathe(
          [
            [0, 0],
            [0.155, 0],
            [0.139, h - 0.026],
            [0.116, h],
            [0, h],
          ],
          10,
          0,
          { c: [x, y, 0] },
        ),
      );
      zone(3, () =>
        g.tube(
          [
            [x, y, 1.85],
            [x, y, 2.16],
          ],
          0.15,
          10,
        ),
      );
      zone(2, () => g.beam([x, y, 1.7], [sign * 0.78, y, 2.31], 0.072, 0.065, 0.01));
      if (y !== 1.5) continue;
      // A single continuous rope wraps the outermost posts four times.
      const coils = [];
      for (let i = 0; i <= 48; ++i) coils.push(add([x, y, 2.685], radial((i * TAU) / 12, 0.167, i * 0.0044)));
      g.tube(coils, 0.027, 5, 1);
      zone(1, () =>
        g.lathe(
          [
            [0, 2.95],
            [0.173, 2.95],
            [0.173, 3.04],
            [0.15, 3.071],
            [0, 3.071],
          ],
          10,
          0,
          { c: [x, y, 0] },
        ),
      );
    }
    g.tube(
      [
        [x, 1.5, 2.73],
        [x, 1, 2.57],
        [x, 0.65, 2.55],
        [x, 0.18, 2.66],
        [x, -0.4, 2.51],
        [x, -0.76, 2.52],
        [x, -1.2, 2.67],
      ],
      0.024,
      6,
      1,
    );
  }
  return [timber, hemp];
}

// Broken bedding planes. Each vertical fissure retains its direction through
// the strata, with independently tilted ledges and an off-centre worn cap.
function crag(c, rx, ry, height, angle, seed, levels, sides = 9) {
  const contour = [];
  for (let i = 0; i < sides; ++i) {
    const a = (TAU * (i + 0.35 * rnd(seed, i))) / sides;
    // Carry narrow erosion cuts through the outcrop, across successive beds.
    const seam = sides >= 12 && i % 6 === 2 ? 0.78 : 1;
    contour.push(radial(a, (0.8 + 0.32 * rnd(i, seed)) * seam, 0));
  }
  let prev;
  for (let k = 0; k < levels.length; ++k) {
    const [t, r, dx = 0] = levels[k];
    const rim = contour.map(([u, v], i) => {
      const s = r * (0.93 + 0.14 * rnd(seed + i, k + 75));
      const x = (s * u + dx) * rx,
        y = s * v * ry;
      const dz = k === 0 ? 0 : 0.042 * u + 0.026 * v + 0.025 * (rnd(i, seed + k) - 0.5);
      return add(c, [x * cos(angle) - y * sin(angle), x * sin(angle) + y * cos(angle), height * (t + dz)]);
    });
    if (!prev) g.poly(rim.slice().reverse());
    else
      for (let i = 0; i < sides; ++i) {
        const j = (i + 1) % sides;
        const u = i / sides,
          v = j === 0 ? 1 : j / sides,
          b = levels[k - 1][0];
        g.addQuad(prev[i], prev[j], rim[j], rim[i], [u, b], [v, b], [v, t], [u, t]);
      }
    prev = rim;
  }
  if (sides < 12) g.poly(prev);
  else
    g.poly(
      prev,
      0,
      1,
      contour.map(([x, y]) => [0.5 + 0.42 * x, 0.88 + 0.1 * y]),
    );
}
const scree = [
  [0, 0.85],
  [0.32, 1],
  [0.82, 0.8, 0.09],
  [1, 0.5, 0.13],
];

function strata(red, detail = false) {
  return (u, v) => {
    const grain = fbm2(u, v, 8, 3, 87);
    const y = v + 0.027 * fbm2(u, v, 3, 3, 37);
    const rock = fbm2(u, y * 7, 3, 3, 112);
    const lamina = detail ? 0.07 * sin(y * TAU * 39 + rock * 4) + 0.16 * (fbm2(u, y, 51, 2, 14) - 0.5) : 0;
    const t = 0.42 * grain + 0.53 * rock + 0.06 * sin(y * TAU * 9) + lamina;
    const stone = red
      ? mix3([0.26, 0.069, 0.034], [0.83, 0.316, 0.115], t)
      : mix3([0.067, 0.079, 0.093], [0.33, 0.325, 0.284], t);
    const cap = smoothstep(0.8, 1.1, v + (grain - 0.5) * 0.59);
    return { c: mix3(stone, red ? [0.9, 0.55, 0.25] : [0.21, 0.3, 0.089], cap), rough: 0.86, h: t * 0.54 };
  };
}

// A hard cap steps out over soft sandstone. The much broader mesa shares
// the bedding pattern but has offset buttresses and a split summit.
const beds = [
  [0, 1.19],
  [0.09, 1.1],
  [0.18, 0.91],
  [0.21, 0.88],
  [0.23, 0.97],
  [0.28, 0.93],
  [0.32, 0.77, 0.03],
  [0.51, 0.72, 0.07],
  [0.54, 0.65, 0.08],
  [0.57, 0.78, 0.08],
  [0.63, 0.75, 0.07],
  [0.67, 0.63, 0.09],
  [0.79, 0.58, 0.12],
  [0.82, 0.72, 0.1],
  [0.88, 0.73, 0.08],
  [0.92, 0.65, 0.08],
  [0.95, 0.72, 0.07],
  [1, 0.57, 0.08],
];
const slab = [
  [0, 1],
  [0.17, 1.06],
  [0.28, 0.88, 0.02],
  [0.35, 0.94, 0.03],
  [0.54, 0.88, 0.08],
  [0.59, 0.71, 0.11],
  [0.64, 0.77, 0.11],
  [0.83, 0.72, 0.14],
  [0.93, 0.67, 0.16],
  [1, 0.46, 0.19],
];
function geology(red, form = 'boulder') {
  if (form === 'butte') {
    crag([0, 0, 0], 3.39, 2.67, 6.2, -0.19, 43, slab, 24);
    crag([-1.88, 0.46, 0], 1.67, 2.1, 5.56, 0.51, 51, beds, 16);
    crag([1.77, 1.05, 0], 1.47, 1.25, 4.72, 0.44, 63, slab, 14);
    crag([-0.33, 1.94, 0], 1.18, 1.12, 3.44, -0.14, 67, slab, 12);
    crag([2.21, -1.31, 0], 1.37, 1.58, 2.61, -0.3, 39, slab, 12);
  } else if (form === 'spire') {
    crag([0, 0, 0], 0.77, 0.62, 2.44, 0, 13, beds, 20);
    crag([-0.51, 0.11, 0], 0.49, 0.46, 1.55, 0.23, 37, slab, 14);
    crag([0.32, -0.48, 0], 0.57, 0.37, 0.61, -0.3, 31, slab, 12);
    crag([0.28, 0.4, 0], 0.29, 0.27, 1.03, -0.2, 27, slab, 12);
  } else {
    crag([0, 0, 0], 0.92, 0.71, 1.12, 0.22, 33, slab, 20);
    crag([-0.63, -0.25, 0], 0.49, 0.38, 0.73, 0.48, 71, slab, 14);
    crag([0.57, -0.47, 0], 0.39, 0.29, 0.34, -0.54, 6, slab, 12);
    crag([-0.25, 0.46, 0], 0.47, 0.31, 0.68, -0.18, 25, slab, 12);
    crag([0.59, 0.38, 0], 0.32, 0.25, 0.22, 0.54, 7, scree, 9);
  }
  return [paintMaterial(red ? 'Ochre bluffs' : 'Lichen schist', 256, 256, strata(red, true), { bump: 1.56 })];
}

function hearth() {
  const mat = atlas('Fire-blackened stone', [
    pigment([0.018, 0.023, 0.026], [0.123, 0.13, 0.12], 54),
    pigment([0.026, 0.03, 0.028], [0.096, 0.127, 0.056], 18),
    grain([0.011, 0.005, 0.002], [0.071, 0.035, 0.019], 55, true),
    pigment([0.14, 0.013, 0.003], [0.68, 0.097, 0.008], 45),
  ]);
  for (let i = 0; i < 12; ++i) {
    const a = (TAU * i) / 12;
    zone(i % 3 === 1 ? 1 : 0, () =>
      crag(radial(a, 0.71 + rnd(i, 7) * 0.05, 0), 0.25, 0.21, 0.21 + 0.105 * rnd(i, 8), a + 1.5, i + 7, scree, 7),
    );
  }
  for (let i = 0; i < 5; ++i) {
    const a = (TAU * i) / 5;
    zone(2, () => g.tube([radial(a, 0.55, 0.087), radial(a + 2.62, 0.2, 0.27 + i * 0.018)], [0.085, 0.065], 8));
  }
  for (let i = 0; i < 16; ++i)
    zone(3, () => crag(radial(2.4 * i, 0.46 * rnd(i, 2), 0), 0.095, 0.06, 0.093, i, i, scree, 5));
  return [mat];
}

function treePaint(arid) {
  const bark = arid
    ? grain([0.144, 0.068, 0.022], [0.55, 0.319, 0.131], 91, true)
    : grain([0.078, 0.024, 0.013], [0.356, 0.127, 0.039], 17, true);
  const low = arid ? [0.046, 0.082, 0.018] : [0.009, 0.051, 0.045];
  const high = arid ? [0.49, 0.52, 0.084] : [0.124, 0.355, 0.158];
  return [
    atlas(arid ? 'Umbrella thorn' : 'Shore pine', [
      bark,
      ...[0.66, 0.91, 1.16].map((tone, i) => pigment(low, mul(high, tone), i + 7)),
    ]),
  ];
}

function pine() {
  zone(0, () =>
    g.lathe(
      [
        [0, 0],
        [0.34, 0],
        [0.21, 0.49],
        [0.157, 2.1],
        [0.089, 4.1],
        [0, 5.94],
      ],
      12,
      0,
      { rmod: (a) => 1 + 0.1 * cos(5 * a) },
    ),
  );
  // Individual swept sprays overlap a deep central crown. A spiral phyllotaxis
  // and irregular droop keep the outline from resolving into horizontal tiers.
  for (let i = 0; i < 53; ++i) {
    const f = i / 53,
      a = i * 2.39996 + rnd(i, 3) * 0.24;
    const z = 1.85 + f * 3.81 + 0.23 * rnd(i, 1);
    const r = (1.81 - f * 1.28) * (0.79 + 0.31 * rnd(i, 2));
    const tilt = 0.32 + rnd(i, 4) * 0.36;
    const axes = [
      radial(a, cos(tilt), -sin(tilt)),
      radial(a + Math.PI / 2, 1, 0),
      radial(a, sin(tilt), cos(tilt)),
    ];
    zone(1 + ((i + Math.floor(f * 4)) % 3), () => {
      const c = radial(a, r * 0.48, z);
      g.blob(c, [r * 0.71, r * 0.39, 0.21 + r * 0.192], 8, 4, 0, { basis: axes, noise: 0.38, seed: i });
      // Plunging outer tip, offset to one side of the main bough.
      for (const side of [-1, 1]) {
        const tip = add(c, add(mul(axes[0], r * 0.42), mul(axes[1], side * 0.175 * r)));
        const axis = [axes[1], axes[2], axes[0]];
        g.lathe(
          [
            [0, -0.24 * r],
            [0.19 * r, -0.05 * r],
            [0.13 * r, 0.18 * r],
            [0, (0.35 + 0.18 * rnd(i, side + 2)) * r],
          ],
          6,
          0,
          { c: tip, basis: axis, scale: [1, 0.82], rmod: (a) => 1 + 0.22 * sin(3 * a + 1) },
        );
      }
    });
  }
  zone(3, () =>
    g.lathe(
      [
        [0, 5.06],
        [0.47, 5.23],
        [0.26, 5.89],
        [0, 6.44],
      ],
      9,
      0,
      { rmod: (a) => 1 + sin(4 * a) * 0.15 },
    ),
  );
  return treePaint(false);
}

function acacia() {
  const crotch = [-0.16, 0.09, 1.46];
  const fork = [0.27, 0, 1.99];
  zone(0, () => {
    g.tube(
      [
        [0, 0, 0],
        [0, 0, 0.24],
        [-0.15, 0.06, 0.55],
        [-0.34, 0.08, 0.81],
        [-0.39, -0.03, 1.17],
        crotch,
        [0.18, 0.16, 1.7],
        fork,
        [0.52, 0.21, 2.31],
        [0.38, 0.21, 2.59],
        [0.06, 0.43, 3.38],
      ],
      [0.44, 0.31, 0.23, 0.26, 0.21, 0.255, 0.19, 0.21, 0.138, 0.112, 0.05],
      11,
    );
    g.blob([-0.49, 0.03, 0.94], [0.17, 0.23, 0.19], 8, 5, 0, { noise: 0.3 });
    g.blob([-0.13, 0.24, 1.5], [0.21, 0.16, 0.17], 8, 5, 0, { noise: 0.36 });
    for (let i = 0; i < 5; i++) {
      const a = (i * TAU) / 5;
      g.tube([[0, 0, 0.4], radial(a, 0.36, 0.19), radial(a + 0.18, 0.72, 0.046)], [0.15, 0.115, 0.035], 7);
    }
  });
  for (let i = 0; i < 8; ++i) {
    const a = i * 2.4,
      r = 1.35 + 0.83 * rnd(i, 4),
      z = 2.74 + 0.74 * rnd(i, 5);
    const joint = radial(a + 0.23, 0.61 * r, z - 0.66);
    const crown = radial(a, r, z);
    zone(0, () => {
      g.tube(
        [
          i % 2 ? crotch : fork,
          radial(a + 0.1, 0.65, i % 2 ? 1.75 : 2.12),
          joint,
          radial(a + 0.07, r * 0.72, z - 0.38),
          radial(a + 0.1, r * 0.91, z - 0.29),
          crown,
        ],
        [0.15, 0.118, 0.126, 0.083, 0.069, 0.038],
        8,
      );
      g.tube(
        [
          joint,
          radial(a - 0.06, r * 0.79, z - 0.44),
          radial(a - 0.28, r * 0.82, z - 0.37),
          radial(a - 0.34, r, z),
        ],
        [0.08, 0.057, 0.043, 0.024],
        6,
      );
    });
    // Each umbrella has one dense centre, then increasingly small sprays.
    for (let k = 0; k < 9; ++k) {
      const h = rnd(i, k + 21);
      const size = k === 0 ? 1.14 : 0.38 + 0.41 * h;
      const center = add(crown, radial(k * 2.4 + a, k === 0 ? 0 : 0.54 + 0.52 * rnd(i, k + 15), 0.37 * h - 0.24));
      zone(1 + (k % 3), () =>
        g.blob(center, [size, size * (0.61 + 0.29 * rnd(k, i)), 0.2 + size * 0.32], 8, 5, 0, {
          basis: yawAxes(a + 0.73 * k),
          noise: 0.56,
          seed: i * 11 + k,
        }),
      );
    }
  }
  for (let i = 0; i < 9; ++i)
    zone(2 + (i % 2), () =>
      g.blob(radial(2.4 * i, 0.39 + 0.72 * rnd(i, 71), 3.42 + 0.19 * rnd(i, 9)), [0.78, 0.73, 0.39], 8, 5, 0, {
        noise: 0.53,
        seed: i,
      }),
    );
  return treePaint(true);
}

function tuft(arid) {
  for (let j = 0; j < 3; ++j) {
    const base = radial(2.4 * j, 0.14 * j, 0);
    for (let i = 0; i < 9; ++i) {
      const a = i * 2.4 + j,
        h = (0.18 + 0.26 * rnd(i, j)) * (1 - 0.19 * j);
      const foot = add(base, radial(a, 0.06, 0));
      const side = radial(a + Math.PI / 2, arid ? 0.042 : 0.024, 0);
      const end = add(foot, radial(a, 0.11 + 0.13 * rnd(i, j + 5), h));
      const mid = add(mix3(foot, end, 0.53), radial(a, -0.048, 0.048));
      zone(1 + (i % 3), () => {
        const ring = [add(foot, side), add(foot, mul(side, -1)), mid];
        for (let k = 0; k < 3; ++k)
          g.polyN(
            [ring[k], ring[(k + 1) % 3], end],
            add(mix3(ring[k], ring[(k + 1) % 3], 0.5), mul(ring[(k + 2) % 3], -1)),
          );
        g.polyN(ring, add(foot, mul(end, -1)));
      });
    }
  }
  for (let i = 0; i < 5; ++i) {
    const r = 0.048 + 0.086 * rnd(i, 2);
    zone(0, () =>
      crag(radial(2.4 * i + 0.75, 0.19 + 0.17 * rnd(i, 4), 0), r, r * 0.81, r * 0.86, i, i, scree, 6),
    );
  }
  const low = arid ? [0.18, 0.09, 0.026] : [0.044, 0.092, 0.011];
  const high = arid ? [0.8, 0.53, 0.132] : [0.41, 0.57, 0.097];
  return [
    atlas(
      'Trail verge',
      [
        strata(arid),
        pigment(low, high, 33),
        pigment(low, mul(high, 0.66), 14),
        pigment(low, arid ? [0.43, 0.44, 0.11] : [0.74, 0.59, 0.13], 3),
      ],
      48,
    ),
  ];
}

const builders = {
  pier_planks: pier,
  hearth_stones: hearth,
  boulder_coastal_v2: () => geology(false),
  hoodoo_redrock_v2: () => geology(true, 'spire'),
  butte_redrock_v2: () => geology(true, 'butte'),
  boulder_redrock_v2: () => geology(true),
  tree_pine_full: pine,
  tree_acacia_full: acacia,
  ground_tuft_coastal: () => tuft(false),
  ground_tuft_arid: () => tuft(true),
};
const name = params.asset;
if (!Object.hasOwn(builders, name)) throw new Error('Unknown outdoor asset');
await resetEmptyScene();
const materials = builders[name]();
return await exportAsset(
  g,
  name,
  materials,
  `assets/showcase/outdoor_v2/${name}.glb`,
  name.startsWith('tree') ? 48 : 26,
);
