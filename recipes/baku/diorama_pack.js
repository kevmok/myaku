// Baku recipe: assets/showcase/diorama/diorama_<asset>.glb (Slice 10 tactile clearcoat physics toybox).
// One run cooks one asset: params.asset is one of
//   table, block_oak, block_walnut, domino, ramp, marble_gloss, orb_glass, banner_pole.
// Physics props are exact: block 0.90 x 0.30 x 0.30 m and domino 0.14 x 0.72 x 0.36 m centered at the
// origin (phys3 half extents [0.45, 0.15, 0.15] / [0.07, 0.36, 0.18]), marble r = 0.28 m, orb r = 0.32 m.
// The table's marble play surface is exactly y = 0; everything else rests on y = 0.
// Blender is Z-up with the front facing -Y; export_yup turns that into glTF Y-up facing +Z.

import {
  Geo, TAU, add, brushedFn, clamp01, exportAsset, fbm2, frameFor, dot, lerp, mix3, mul,
  paintMaterial, smoothstep, sub, valueNoise2, woodFn,
} from './cozy_kit.js';
import { resetEmptyScene } from './pbr_tex.js';

const ASSET = typeof params !== 'undefined' && params?.asset ? params.asset : 'table';
const OUT = typeof params !== 'undefined' && params?.out ? params.out : `assets/showcase/diorama/diorama_${ASSET}.glb`;

const walnut = (name, tex, coat, coatRough) => paintMaterial(name, tex, tex,
  woodFn({ light: [0.36, 0.2, 0.1], dark: [0.15, 0.075, 0.035], rings: 18, seed: 601, rough: [0.4, 0.6] }), { bump: 1.6, coat, coatRough });
const oak = (name, tex, coat, coatRough) => paintMaterial(name, tex, tex,
  woodFn({ light: [0.86, 0.66, 0.42], dark: [0.64, 0.44, 0.24], rings: 14, seed: 603, rough: [0.38, 0.55] }), { bump: 1.4, coat, coatRough });
const brass = (name = 'diorama_brass') => paintMaterial(name, 48, 48,
  brushedFn({ base: [0.9, 0.66, 0.34], rough: 0.28, seed: 605 }), { bump: 1.0 });

const XAX = [[0, 1, 0], [0, 0, 1], [1, 0, 0]];

async function buildTable() {
  const WALNUT = 0, MARBLE = 1, BRASS = 2;
  const mats = [
    walnut('diorama_walnut', 64, 0.3, 0.2),
    paintMaterial('diorama_carrara', 192, 192, (u, v) => {
      const warp = fbm2(u, v, 2, 5, 611);
      const vein = Math.abs(Math.sin((u * 1 + v * 2 + warp * 2.2) * Math.PI));
      const v1 = smoothstep(0.16, 0.0, vein) * (0.55 + 0.45 * fbm2(u, v, 4, 2, 619));
      const fine = Math.abs(Math.sin((u * 3 - v * 2 + fbm2(u, v, 3, 4, 613) * 3.0) * Math.PI));
      const v2 = smoothstep(0.09, 0.0, fine) * 0.4;
      const cloud = fbm2(u, v, 4, 3, 617);
      let c = mul([0.94, 0.91, 0.86], 0.95 + cloud * 0.06);
      c = mix3(c, [0.58, 0.58, 0.6], v1 * 0.6);
      c = mix3(c, [0.7, 0.69, 0.7], v2);
      return { c, ao: 0.98, rough: 0.2 + v1 * 0.06 + cloud * 0.03, h: 0.5 - v1 * 0.2 - v2 * 0.1 };
    }, { bump: 1.0, coat: 0.55, coatRough: 0.1 }),
    brass(),
  ];
  const g = new Geo();
  // Plinth: recessed toe kick, chamfered body, walnut frame flush with the marble.
  g.cbox(-3.68, 3.68, -2.48, 2.48, -0.55, -0.47, 0.025, WALNUT, 0.6, { full: true });
  g.cbox(-3.8, 3.8, -2.6, 2.6, -0.47, -0.1, 0.06, WALNUT, 0.6, { full: true });
  for (const s of [-1, 1]) {
    g.cbox(Math.min(s * 3.53, s * 3.8), Math.max(s * 3.53, s * 3.8), -2.6, 2.6, -0.1, 0.0, 0.012, WALNUT, 0.8);
    g.cbox(-3.53, 3.53, Math.min(s * 2.33, s * 2.6), Math.max(s * 2.33, s * 2.6), -0.1, 0.0, 0.012, WALNUT, 0.8);
    // Recessed brushed-brass inlay frame.
    g.cbox(Math.min(s * 3.45, s * 3.53), Math.max(s * 3.45, s * 3.53), -2.33, 2.33, -0.1, -0.004, 0.004, BRASS, 2);
    g.cbox(-3.45, 3.45, Math.min(s * 2.25, s * 2.33), Math.max(s * 2.25, s * 2.33), -0.1, -0.004, 0.004, BRASS, 2);
    // Raised bevelled walnut rim lip.
    g.cbox(Math.min(s * 3.62, s * 3.8), Math.max(s * 3.62, s * 3.8), -2.6, 2.6, 0.0, 0.05, 0.022, WALNUT, 0.8);
    g.cbox(-3.62, 3.62, Math.min(s * 2.42, s * 2.6), Math.max(s * 2.42, s * 2.6), 0.0, 0.05, 0.022, WALNUT, 0.8);
  }
  // Honed Carrara play surface, top face exactly at z = 0 (glTF y = 0).
  g.cbox(-3.45, 3.45, -2.25, 2.25, -0.1, 0.0, 0, MARBLE, 0.2);
  // Brass corner caps on the plinth.
  for (const sx of [-1, 1]) {
    for (const sy of [-1, 1]) g.cbox(sx * 3.8 - 0.1 * sx - 0.06, sx * 3.8 - 0.1 * sx + 0.06, sy * 2.6 - 0.1 * sy - 0.06, sy * 2.6 - 0.1 * sy + 0.06, -0.55, -0.47, 0.01, BRASS, 2, { full: true });
  }
  return exportAsset(g, 'DioramaTable', mats, OUT, 40);
}

async function buildBlock(kind) {
  const mats = [kind === 'oak' ? oak('diorama_oak_satin', 96, 0.45, 0.18) : walnut('diorama_walnut_satin', 96, 0.45, 0.18)];
  const g = new Geo();
  g.cbox(-0.45, 0.45, -0.15, 0.15, -0.15, 0.15, 0.014, 0, 1.4, { full: true });
  return exportAsset(g, kind === 'oak' ? 'DioramaBlockOak' : 'DioramaBlockWalnut', mats, OUT, 40);
}

async function buildDomino() {
  const HY = 0.18, HZ = 0.36;
  const mats = [paintMaterial('diorama_domino_ivory', 64, 128, (u, v) => {
    // Face layout in metres: u across 0.36 m, v along 0.72 m.
    const x = (u - 0.5) * 0.36, y = (v - 0.5) * 0.72;
    const g = fbm2(u, v, 6, 2, 621);
    const pipAt = [];
    const top = [[-0.09, 0.27], [0.09, 0.27], [0, 0.18], [-0.09, 0.09], [0.09, 0.09]];
    const bot = [[-0.09, -0.09], [0, -0.18], [0.09, -0.27]];
    for (const p of [...top, ...bot]) pipAt.push(Math.hypot(x - p[0], y - p[1]));
    const dPip = Math.min(...pipAt);
    const pip = smoothstep(0.03, 0.025, dPip);
    const pipRim = smoothstep(0.036, 0.03, dPip) - pip;
    const bar = Math.abs(y) < 0.009 && Math.abs(x) < 0.13 ? 1 : 0;
    const groove = Math.abs(Math.max(Math.abs(x) / 0.165, Math.abs(y) / 0.345) - 0.92) < 0.012 ? 1 : 0;
    const metal = Math.max(pip, bar);
    let c = mul([0.95, 0.91, 0.82], 0.97 + g * 0.05 - groove * 0.12 - pipRim * 0.25);
    c = mix3(c, [0.9, 0.66, 0.32], metal);
    return { c, ao: 1 - pipRim * 0.4 - groove * 0.25, rough: lerp(0.14, 0.3, metal), metal, h: 0.6 - metal * 0.4 - groove * 0.3 - pipRim * 0.2 };
  }, { bump: 3.0, coat: 0.85, coatRough: 0.06 })];
  const g = new Geo();
  g.cbox(-0.07, 0.07, -HY, HY, -HZ, HZ, 0.016, 0, 1, {
    full: true,
    uvFor: (pts, n) => {
      if (Math.abs(n[0]) > 0.99) return pts.map((p) => [n[0] > 0 ? p[1] / (2 * HY) + 0.5 : 0.5 - p[1] / (2 * HY), p[2] / (2 * HZ) + 0.5]);
      const [U, V] = frameFor(n);
      return pts.map((p) => [0.01 + dot(p, U) * 0.02, 0.01 + dot(p, V) * 0.02]);
    },
  });
  return exportAsset(g, 'DioramaDomino', mats, OUT, 40);
}

async function buildRamp() {
  const WALNUT = 0, BRASS = 1;
  const mats = [walnut('diorama_walnut_gloss', 64, 0.5, 0.12), brass()];
  const g = new Geo();
  const X0 = -1.3, X1 = 1.3;
  const h = (t) => 0.12 + 0.84 * Math.pow(1 - t, 2.2) + 0.08 * smoothstep(0.75, 1.0, t);
  const K = 26;
  const pts = [];
  for (let k = 0; k <= K; k++) {
    const t = k / K;
    pts.push([lerp(X0 + 0.05, X1 - 0.02, t), 0, h(t)]);
  }
  const frame = (k) => {
    const a = pts[Math.max(0, k - 1)], b = pts[Math.min(K, k + 1)];
    const T = sub(b, a);
    const l = Math.hypot(T[0], T[2]);
    const Tn = [T[0] / l, 0, T[2] / l];
    return { T: Tn, N: [-Tn[2], 0, Tn[0]] };
  };
  // U-channel cross-section (y, n) swept along the curve.
  const sec = [[-0.22, -0.07], [0.22, -0.07], [0.22, 0.1], [0.16, 0.1], [0.15, 0.02], [0.08, 0.0], [-0.08, 0.0], [-0.15, 0.02], [-0.16, 0.1], [-0.22, 0.1]];
  const P = (k, q) => {
    const { N } = frame(k);
    return add(pts[k], add([0, q[0], 0], mul(N, q[1])));
  };
  for (let k = 0; k < K; k++) {
    for (let i = 0; i < sec.length; i++) {
      const a = sec[i], b = sec[(i + 1) % sec.length];
      const { N } = frame(k);
      const en = [b[1] - a[1], -(b[0] - a[0])];
      const hint = add([0, en[0], 0], mul(N, en[1]));
      g.polyN([P(k, a), P(k, b), P(k + 1, b), P(k + 1, a)], hint, WALNUT, 1.6);
    }
  }
  g.polyN(sec.map((q) => P(0, q)), mul(frame(0).T, -1), WALNUT, 1.6);
  g.polyN(sec.map((q) => P(K, q)), frame(K).T, WALNUT, 1.6);
  // Brass guide rails on short stanchions.
  for (const sy of [-1, 1]) {
    const rail = pts.map((_, k) => add(P(k, [sy * 0.19, 0.17]), [0, 0, 0]));
    g.tube(rail, 0.017, 10, BRASS, { uv: [0.2, 2] });
    for (let k = 1; k < K; k += 5) {
      g.tube([P(k, [sy * 0.19, 0.095]), P(k, [sy * 0.19, 0.17])], 0.009, 8, BRASS, { capEnd: false });
    }
    for (const k of [0, K]) g.blob(P(k, [sy * 0.19, 0.17]), [0.026, 0.026, 0.026], 12, 8, BRASS);
  }
  // Walnut sled base, paired chamfered legs with brass feet and cross braces.
  g.cbox(X0, X1, -0.28, 0.28, 0, 0.06, 0.02, WALNUT, 1.2, { full: true });
  for (const t of [0.04, 0.32, 0.6]) {
    const k = Math.round(t * K);
    const x = pts[k][0];
    const topZ = P(k, [0, -0.07])[2];
    for (const sy of [-1, 1]) {
      g.cbox(x - 0.045, x + 0.045, sy * 0.17 - 0.035, sy * 0.17 + 0.035, 0.06, topZ, 0.012, WALNUT, 1.6);
      g.lathe([[0.055, 0.06], [0.06, 0.07], [0.06, 0.1], [0.05, 0.11]], 12, BRASS, { c: [x, sy * 0.17, 0] });
    }
    if (topZ > 0.3) g.cbox(x - 0.03, x + 0.03, -0.17, 0.17, 0.16, 0.22, 0.01, WALNUT, 1.6);
  }
  // Decorative curved side brackets under the steep section.
  for (const sy of [-1, 1]) {
    const arc = [];
    for (let i = 0; i <= 8; i++) {
      const t = i / 8;
      arc.push([lerp(pts[1][0], pts[8][0], t), sy * 0.205, lerp(0.06, P(Math.round(lerp(1, 8, t)), [0, -0.07])[2] - 0.02, Math.sin(t * Math.PI / 2))]);
    }
    g.tube(arc, 0.014, 8, BRASS, { uv: [0.2, 2] });
  }
  return exportAsset(g, 'DioramaRamp', mats, OUT, 40);
}

async function buildMarble() {
  const mats = [paintMaterial('diorama_glazed_marble', 128, 64, (u, v) => {
    const w1 = fbm2(u, v, 3, 4, 631);
    const w2 = fbm2(u, v, 5, 3, 633);
    const s1 = Math.sin((u * 3 + v * 2 + w1 * 2.8) * TAU) * 0.5 + 0.5;
    const s2 = Math.abs(Math.sin((u * 5 - v * 4 + w2 * 3.2) * Math.PI));
    const verm = smoothstep(0.78, 0.92, s1);
    const goldLine = smoothstep(0.05, 0.0, s2) * 0.8;
    const depth = fbm2(u, v, 8, 2, 637);
    let c = mix3([0.02, 0.06, 0.3], [0.08, 0.2, 0.62], depth * 0.7 + s1 * 0.3);
    c = mix3(c, [0.88, 0.22, 0.06], verm);
    c = mix3(c, [0.95, 0.8, 0.5], goldLine);
    return { c, ao: 1, rough: 0.12 + depth * 0.05, h: 0.5 + verm * 0.08 + goldLine * 0.05 };
  }, { bump: 0.8, coat: 1.0, coatRough: 0.03 })];
  const g = new Geo();
  g.blob([0, 0, 0], [0.28, 0.28, 0.28], 32, 20, 0, { uv: [1, 1] });
  return exportAsset(g, 'DioramaMarbleGloss', mats, OUT, 40);
}

async function buildOrb() {
  const mats = [paintMaterial('diorama_optical_glass', 32, 32, (u, v) => {
    const g = valueNoise2(u, v, 4, 641);
    return { c: [0.86, 0.98, 0.97], ao: 1, rough: 0.04, h: 0.5 + (g - 0.5) * 0.04 };
  }, { bump: 0.3, transmission: 0.92, ior: 1.52, coat: 0.85, coatRough: 0.02 })];
  const g = new Geo();
  g.blob([0, 0, 0], [0.32, 0.32, 0.32], 32, 20, 0, { uv: [1, 1] });
  return exportAsset(g, 'DioramaOrbGlass', mats, OUT, 40);
}

async function buildBannerPole() {
  const BRASS = 0, WALNUT = 1;
  const mats = [brass(), walnut('diorama_walnut_gloss', 64, 0.5, 0.12)];
  const g = new Geo();
  const PX = -0.38, TOPZ = 2.73;
  // Weighted walnut base with a brass socket.
  g.cbox(-0.45, 0.15, -0.25, 0.25, 0, 0.1, 0.03, WALNUT, 1.4, { full: true });
  g.cbox(-0.42, 0.12, -0.22, 0.22, 0.1, 0.14, 0.018, WALNUT, 1.4, { full: true });
  g.lathe([[0.0, 0.14], [0.05, 0.14], [0.05, 0.17], [0.035, 0.2], [0.024, 0.21]], 18, BRASS, { c: [PX, 0, 0] });
  // Brushed-brass L-frame: upright, elbow knuckle, arm, finials and hanging rings.
  g.lathe([[0.022, 0.2], [0.02, TOPZ]], 16, BRASS, { c: [PX, 0, 0], uv: [1, 3] });
  g.blob([PX, 0, TOPZ], [0.038, 0.038, 0.038], 16, 10, BRASS);
  g.lathe([[0.016, TOPZ + 0.03], [0.02, TOPZ + 0.045], [0.012, TOPZ + 0.06], [0.0, 2.8]], 14, BRASS, { c: [PX, 0, 0] });
  g.lathe([[0.02, PX], [0.018, 0.42]], 14, BRASS, { basis: XAX, c: [0, 0, TOPZ], uv: [1, 2] });
  g.lathe([[0.018, 0.41], [0.028, 0.42], [0.03, 0.435], [0.02, 0.447], [0.0, 0.45]], 14, BRASS, { basis: XAX, c: [0, 0, TOPZ] });
  for (let i = 0; i < 6; i++) {
    const x = -0.28 + i * 0.13;
    const loop = [];
    for (let k = 0; k <= 12; k++) {
      const a = (k / 12) * TAU;
      loop.push([x, Math.cos(a) * 0.03, TOPZ - 0.008 + Math.sin(a) * 0.03]);
    }
    g.tube(loop, 0.0055, 6, BRASS, { capStart: false, capEnd: false });
  }
  return exportAsset(g, 'DioramaBannerPole', mats, OUT, 40);
}

const BUILDERS = {
  table: buildTable,
  block_oak: () => buildBlock('oak'),
  block_walnut: () => buildBlock('walnut'),
  domino: buildDomino,
  ramp: buildRamp,
  marble_gloss: buildMarble,
  orb_glass: buildOrb,
  banner_pole: buildBannerPole,
};
if (!BUILDERS[ASSET]) throw new Error(`unknown diorama asset '${ASSET}'`);
await resetEmptyScene();
return await BUILDERS[ASSET]();
