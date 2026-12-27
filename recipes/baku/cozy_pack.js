// Baku recipe: assets/showcase/cozy_iso/cozy_<asset>.glb (Slice 10 Cozy Miniature Isometric pack).
// One run cooks one asset: params.asset is one of
//   cottage, bridge, fence, garden_bed, tree, bush, lantern_post, barrel, stepping_stone, lilypad.
// Blender is Z-up with the front facing -Y; export_yup turns that into glTF Y-up facing +Z.
// Every asset rests on y = 0 and carries packed albedo + ORM + normal maps (emissive where lit).

import {
  A, Geo, TAU, add, atlasMaterial, atlasRect, basisFromZ, cell2, clamp01, clayFn, cross,
  dirNoise, exportAsset, fbm2, foliageFn, hash2, lerp, mix3, mul, norm, paintMaterial,
  plasterFn, smoothstep, stoneFn, sub, woodFn,
} from './cozy_kit.js';
import { resetEmptyScene } from './pbr_tex.js';

const ASSET = typeof params !== 'undefined' && params?.asset ? params.asset : 'cottage';
const DEBUG = typeof params !== 'undefined' && Boolean(params?.debug);
const OUT = typeof params !== 'undefined' && params?.out ? params.out : `assets/showcase/cozy_iso/cozy_${ASSET}.glb`;

// ----------------------------------------------------------------------------------------------
// Materials
// ----------------------------------------------------------------------------------------------

const darkOak = (tex = 64) => paintMaterial('cozy_timber', tex, tex,
  woodFn({ light: [0.30, 0.17, 0.08], dark: [0.14, 0.075, 0.035], seed: 11, rough: [0.5, 0.78] }), { bump: 2.0 });
const warmOak = (name = 'cozy_oak') => paintMaterial(name, 64, 64,
  woodFn({ light: [0.55, 0.34, 0.16], dark: [0.3, 0.17, 0.08], seed: 17, rough: [0.45, 0.7] }), { bump: 1.8 });
const plankOak = (tex = 64) => paintMaterial('cozy_plank_oak', tex, tex,
  woodFn({ light: [0.52, 0.31, 0.14], dark: [0.28, 0.15, 0.07], seed: 23, planks: 5, alongV: true }), { bump: 2.0 });
const stoneMat = (moss = 0.22, name = 'cozy_stone', tex = 64) => paintMaterial(name, tex, tex,
  stoneFn({ base: [0.5, 0.45, 0.38], mortar: [0.33, 0.29, 0.24], cells: 5, seed: 7, moss, vary: 0.3 }), { bump: 3.5 });

function glowMat(name, strength, seed) {
  return paintMaterial(name, 32, 32, (u, v) => {
    const g = fbm2(u, v, 3, 3, seed);
    const fold = 0.5 + 0.5 * Math.sin(u * TAU * 4 + g * 2);
    const heart = clamp01(1 - Math.hypot(u - 0.5, v - 0.45) * 1.3);
    const k = 0.72 + heart * 0.28 - fold * 0.06;
    return {
      c: [0.98 * k, 0.5 * k, 0.1 * k], ao: 1, rough: 0.12 + g * 0.06, h: 0.5,
      e: [1.0 * k, 0.38 * k, 0.04 * k],
    };
  }, { emissiveStrength: strength, bump: 0.5 });
}

// Layered scalloped terracotta tiles: 4 courses per V unit, 6 tiles per U unit, staggered.
function roofMat() {
  return paintMaterial('cozy_roof_tiles', 64, 64, (u, v) => {
    const rows = 4, cols = 6;
    const rv = v * rows, row = Math.floor(rv), fv = rv - row;
    const ru = u * cols + (row % 2) * 0.5, col = Math.floor(ru), fu = ru - col;
    const dx = fu - 0.5, dy = Math.max(0, 0.5 - fv);
    const d = Math.sqrt(dx * dx + dy * dy);
    const inside = smoothstep(0.5, 0.44, d);
    const tint = (hash2(((col % cols) + cols) % cols, row % rows, 41) - 0.5) * 0.22;
    const g = fbm2(u, v, 8, 2, 43);
    const lip = smoothstep(0.75, 1.0, fv);
    let c = [0.76 * (1 + tint) * (0.9 + g * 0.18), 0.36 * (1 + tint * 0.7) * (0.9 + g * 0.18), 0.17 * (0.9 + g * 0.2)];
    c = mul(c, lerp(0.42, 1, inside) * lerp(1, 0.72, lip));
    return { c, ao: lerp(0.45, 1, inside) * lerp(1, 0.7, lip), rough: 0.6 + g * 0.1, h: inside * (0.95 - fv * 0.5) + 0.05 };
  }, { bump: 5.0 });
}

const foliageMat = (name, top, bottom, seed) => paintMaterial(name, 64, 64,
  foliageFn({ top, bottom, seed, clumps: 4 }), { bump: 1.5 });

// ----------------------------------------------------------------------------------------------
// Cottage
// ----------------------------------------------------------------------------------------------

async function buildCottage() {
  const PLASTER = 0, TIMBER = 1, STONE = 2, ROOF = 3, GLOW = 4, ACC = 5, PLANK = 6;
  const mats = [
    paintMaterial('cozy_plaster', 48, 48, plasterFn({ base: [0.92, 0.8, 0.6], seed: 5 }), { bump: 2.4 }),
    darkOak(48), stoneMat(0.18, 'cozy_stone', 48), roofMat(), glowMat('cozy_window_glow', 2.0, 61), atlasMaterial('cozy_accents'),
    plankOak(48),
  ];
  const g = new Geo();
  if (DEBUG) g.tally = {};
  const W = 1.45, D = 1.05;
  const EAVE_X = 1.9, EAVE_Z = 1.75, RIDGE_Z = 3.55, ROOF_T = 0.12;
  const pitch = (RIDGE_Z - EAVE_Z) / EAVE_X;
  const roofUnder = (x) => RIDGE_Z - ROOF_T - Math.abs(x) * pitch;
  const Z = [0, 0, 1];

  g.tag('body');
  // River-stone foundation skirt and plaster body (walls + front/back gables in one prism).
  g.cbox(-1.56, 1.56, -1.16, 1.16, 0, 0.36, 0.06, STONE, 1.1);
  g.prismXZ([[-W, 0.36], [W, 0.36], [W, roofUnder(W)], [0, roofUnder(0)], [-W, roofUnder(W)]], -D, D, PLASTER, 0.8);

  // Timber framing helpers on the four wall planes.
  const wallFront = (sy) => ({ o: [0, sy * D, 0], U: [sy < 0 ? 1 : -1, 0, 0], n: [0, sy, 0] });
  const wallSide = (sx) => ({ o: [sx * W, 0, 0], U: [0, sx > 0 ? 1 : -1, 0], n: [sx, 0, 0] });
  const P = (w, a, z, out = 0) => add(add(w.o, add(mul(w.U, a), mul(Z, z))), mul(w.n, out));
  const tbeam = (w, a0, z0, a1, z1, wh = 0.05) => g.pbeam(P(w, a0, z0, 0.012), P(w, a1, z1, 0.012), w.n, 0.034, wh, 0.014, TIMBER, 1.3, true);

  g.tag('frame');
  // Corner posts, sill plates and wall plates.
  for (const sx of [-1, 1]) {
    for (const sy of [-1, 1]) g.cbox(sx * W - 0.075, sx * W + 0.075, sy * D - 0.075, sy * D + 0.075, 0.34, 2.06, 0.02, TIMBER, 1.3);
  }
  for (const w of [wallFront(-1), wallFront(1)]) {
    tbeam(w, -W + 0.005, 0.42, W - 0.005, 0.42, 0.055);
    tbeam(w, -W + 0.005, 1.98, W - 0.005, 1.98, 0.06);
  }
  for (const w of [wallSide(-1), wallSide(1)]) {
    tbeam(w, -D + 0.005, 0.42, D - 0.005, 0.42, 0.055);
    tbeam(w, -D + 0.005, 1.98, D - 0.005, 1.98, 0.06);
  }

  // Window with glowing pane, timber frame, mullions, plank shutters and a flower box.
  const windowAt = (w, a, z0, z1, hw, flowers = true, seed = 1, shutters = true) => {
    const hz = (z1 - z0) / 2, zc = (z0 + z1) / 2;
    const ax = [w.U, w.n, Z];
    const prevTag = g.tag('win_frame');
    g.cboxA(P(w, a, zc, 0.012), ax, [hw, 0.014, hz], 0, GLOW, 1);
    g.cboxA(P(w, a, z1 + 0.045, 0.03), ax, [hw + 0.08, 0.04, 0.045], 0.012, TIMBER, 1.3);
    g.cboxA(P(w, a, z0 - 0.035, 0.05), ax, [hw + 0.1, 0.06, 0.035], 0.012, TIMBER, 1.3);
    for (const s of [-1, 1]) g.cboxA(P(w, a + s * (hw + 0.04), zc, 0.03), ax, [0.04, 0.036, hz], 0, TIMBER, 1.3);
    g.cboxA(P(w, a, zc, 0.03), ax, [0.014, 0.02, hz], 0, TIMBER, 1.3);
    g.cboxA(P(w, a, zc + hz * 0.1, 0.03), ax, [hw, 0.02, 0.014], 0, TIMBER, 1.3);
    const sw = hw * 0.5;
    for (const s of shutters ? [-1, 1] : []) {
      const sa = a + s * (hw + 0.085 + sw);
      g.cboxA(P(w, sa, zc, 0.028), ax, [sw, 0.018, hz * 1.04], 0.008, PLANK, 1.4);
      g.region(atlasRect(A.iron), () => g.cboxA(P(w, sa - s * sw * 0.3, zc + hz * 0.55, 0.05), ax, [sw * 0.7, 0.006, 0.014], 0, ACC, 1));
    }
    g.tag('win_flowers');
    if (!flowers) {
      g.tag(prevTag);
      return;
    }
    const bz = z0 - 0.15;
    g.cboxA(P(w, a, bz, 0.13), ax, [hw + 0.07, 0.075, 0.07], 0.014, PLANK, 1.4);
    g.region(atlasRect(A.soil), () => g.cboxA(P(w, a, bz + 0.07, 0.13), ax, [hw + 0.05, 0.06, 0.006], 0, ACC, 1));
    // One lush leafy mound per box with red and yellow blossoms poking out of it.
    g.region(atlasRect(A.leaf), () => g.blob(P(w, a, bz + 0.085, 0.13), [hw + 0.04, 0.075, 0.06], 12, 4, ACC, {
      basis: [w.U, w.n, Z], noise: 0.22, freq: 7, seed,
    }));
    const n = 4;
    for (let i = 0; i < n; i++) {
      const fa = a + ((i + 0.5) / n - 0.5) * 2 * (hw + 0.01);
      const fo = 0.13 + (hash2(i, 1, seed) - 0.6) * 0.09;
      const fz = bz + 0.13 + hash2(i, 2, seed) * 0.03;
      const col = [A.red, A.yellow, A.pink, A.red][i];
      g.region(atlasRect(col), () => g.blob(P(w, fa, fz, fo), [0.036, 0.036, 0.028], 5, 3, ACC, { noise: 0.15, seed: seed + 50 + i }));
    }
    g.tag(prevTag);
  };

  g.tag('front');
  // Front facade (-Y): arched oak door, two shuttered windows with flower boxes, gable window.
  const F = wallFront(-1);
  for (const s of [-1, 1]) {
    windowAt(F, s * 0.9, 1.0, 1.56, 0.19, true, s > 0 ? 3 : 5);
    tbeam(F, s * 0.6, 0.47, s * 0.9, 0.72, 0.035);
    tbeam(F, s * 1.2, 0.47, s * 0.9, 0.72, 0.035);
    tbeam(F, s * 0.3, 2.04, s * 0.3, roofUnder(0.3) - 0.02, 0.04);
    tbeam(F, s * 0.36, 2.04, s * 0.95, roofUnder(0.95) - 0.04, 0.04);
  }
  tbeam(F, -0.5, 2.95, 0.5, 2.95, 0.04);
  windowAt(F, 0, 2.38, 2.72, 0.17, false, 1, false);
  // Arched door with plank leaf, timber arch frame, brass handle, iron straps and stone step.
  const arch = [[-0.32, 0.44], [0.32, 0.44], [0.32, 1.28]];
  for (let i = 1; i < 10; i++) {
    const t = (i / 10) * Math.PI;
    arch.push([0.32 * Math.cos(t), 1.28 + 0.32 * Math.sin(t)]);
  }
  arch.push([-0.32, 1.28]);
  g.prismXZ(arch, -D - 0.035, -D + 0.02, PLANK, 1.4);
  for (const s of [-1, 1]) g.pbeam([s * 0.38, -D - 0.04, 0.4], [s * 0.38, -D - 0.04, 1.3], [0, -1, 0], 0.04, 0.052, 0.014, TIMBER, 1.3);
  for (let i = 0; i < 6; i++) {
    const t0 = (i / 6) * Math.PI, t1 = ((i + 1) / 6) * Math.PI;
    g.pbeam([0.38 * Math.cos(t0), -D - 0.04, 1.28 + 0.38 * Math.sin(t0)], [0.38 * Math.cos(t1), -D - 0.04, 1.28 + 0.38 * Math.sin(t1)],
      [0, -1, 0], 0.04, 0.06, 0.012, TIMBER, 1.3);
  }
  g.region(atlasRect(A.brass), () => g.blob([0.2, -D - 0.075, 0.98], [0.035, 0.035, 0.035], 10, 6, ACC));
  g.region(atlasRect(A.brass), () => g.cbox(0.17, 0.23, -D - 0.05, -D - 0.035, 0.9, 1.06, 0.006, ACC));
  for (const z of [0.62, 1.18]) g.region(atlasRect(A.iron), () => g.cbox(-0.3, 0.05, -D - 0.05, -D - 0.035, z - 0.02, z + 0.02, 0.005, ACC));
  g.cbox(-0.5, 0.5, -1.44, -1.1, 0, 0.2, 0.035, STONE, 1.3);
  g.tag('hood');
  // Little gabled tile hood on timber brackets over the door.
  for (const s of [-1, 1]) {
    g.prismXZ([[0, 2.02], [s * 0.6, 1.76], [s * 0.6, 1.69], [0, 1.95]], -D - 0.46, -D + 0.02, ROOF, 1.3);
    g.beam([s * 0.46, -D - 0.01, 1.42], [s * 0.46, -D - 0.38, 1.76], 0.025, 0.03, 0.008, TIMBER, 1.3);
  }
  g.cbox(-0.06, 0.06, -D - 0.47, -D + 0.015, 1.96, 2.05, 0.02, ROOF, 1.3);

  g.tag('back');
  // Back facade (+Y): centered window with flower box, chevron braces and gable timbers.
  const Bk = wallFront(1);
  windowAt(Bk, 0, 1.0, 1.56, 0.22, false, 7, false);
  for (const s of [-1, 1]) {
    tbeam(Bk, s * 0.62, 0.42, s * 0.62, 1.98, 0.045);
    tbeam(Bk, s * 0.72, 0.47, s * 1.05, 1.2, 0.035);
    tbeam(Bk, s * 0.3, 2.04, s * 0.3, roofUnder(0.3) - 0.02, 0.04);
    tbeam(Bk, s * 0.36, 2.04, s * 0.95, roofUnder(0.95) - 0.04, 0.04);
  }
  tbeam(Bk, -0.5, 2.95, 0.5, 2.95, 0.04);

  g.tag('sides');
  // Side walls: west window centered, east window forward of the chimney.
  const Wst = wallSide(-1), Est = wallSide(1);
  windowAt(Wst, 0.05, 1.0, 1.56, 0.22, true, 9);
  for (const s of [-1, 1]) {
    tbeam(Wst, 0.05 + s * 0.62, 0.42, 0.05 + s * 0.62, 1.98, 0.045);
    tbeam(Wst, 0.05 + s * 0.72, 0.47, 0.05 + s * 0.98, 1.2, 0.035);
  }
  windowAt(Est, 0.5, 1.0, 1.56, 0.2, true, 11);
  tbeam(Est, -0.08, 0.42, -0.08, 1.98, 0.045);

  g.tag('chimney');
  // Cobblestone chimney stack climbing the east wall through the eave.
  g.cbox(1.42, 1.86, -0.9, -0.12, 0, 1.93, 0.045, STONE, 1.2);
  g.cboxA([1.64, -0.51, 2.07], [[1, 0, 0], [0, 1, 0], [0, 0, 1]], [0.22, 0.39, 0.15], 0.03, STONE, 1.2, { taper: [0.72, 0.54] });
  g.cbox(1.48, 1.8, -0.72, -0.3, 2.22, 3.66, 0.035, STONE, 1.3);
  g.cbox(1.44, 1.84, -0.76, -0.26, 3.66, 3.76, 0.025, STONE, 1.3);
  g.region(atlasRect(A.terracotta), () => g.lathe(
    [[0.0, 0.06], [0.06, 0.14], [0.075, 0.14], [0.07, 0.1], [0.085, 0.05], [0.08, 0.0]].reverse().map(([r, z]) => [r, z]),
    14, ACC, { c: [1.64, -0.51, 3.76] }));

  g.tag('roof');
  // Steep gable roof: slabs, stepped tile courses with matching UV rows, ridge cap, eaves.
  const YR = 1.55;
  const slopeLen = Math.hypot(EAVE_X, RIDGE_Z - EAVE_Z);
  const nrmR = [(RIDGE_Z - EAVE_Z) / slopeLen, 0, EAVE_X / slopeLen];
  for (const s of [-1, 1]) {
    g.prismXZ([[0, RIDGE_Z - ROOF_T], [s * EAVE_X, EAVE_Z - ROOF_T], [s * EAVE_X, EAVE_Z], [0, RIDGE_Z]], -YR, YR, ROOF, 0.8);
    const N = 8;
    const S = (t, out) => [s * EAVE_X * (1 - t) + s * nrmR[0] * out, EAVE_Z + (RIDGE_Z - EAVE_Z) * t + nrmR[2] * out];
    for (let k = 0; k < N; k++) {
      const t0 = k === 0 ? -0.025 : k / N, t1 = Math.min(1, (k + 1) / N + 0.03);
      const a0 = S(t0, 0.0), a1 = S(t1, 0.0), b1 = S(t1, 0.012), b0 = S(t0, 0.058);
      const y0 = -YR - 0.02, y1 = YR + 0.02;
      const p = (q, y) => [q[0], y, q[1]];
      const v0 = k / 4, v1 = (k + 1) / 4;
      const sideHint = [s * nrmR[0], 0, nrmR[2]];
      const uY = (y) => (s > 0 ? y : -y) * 0.6;
      g.polyN([p(b0, y0), p(b0, y1), p(b1, y1), p(b1, y0)], sideHint, ROOF, 1,
        [[uY(y0), v0], [uY(y1), v0], [uY(y1), v1], [uY(y0), v1]]);
      g.polyN([p(a0, y0), p(a0, y1), p(b0, y1), p(b0, y0)], [s * nrmR[2], 0, -nrmR[0]], ROOF, 1.2);
      g.polyN([p(a0, y0), p(a1, y0), p(b1, y0), p(b0, y0)], [0, -1, 0], ROOF, 1.2);
      g.polyN([p(a0, y1), p(a1, y1), p(b1, y1), p(b0, y1)], [0, 1, 0], ROOF, 1.2);
    }
    // Timber eave fascia and rafter tails under the eave.
    g.cbox(s * EAVE_X - 0.05, s * EAVE_X + 0.03, -YR, YR, EAVE_Z - 0.2, EAVE_Z - 0.08, 0.015, TIMBER, 1.3);
    for (let i = 0; i < 5; i++) {
      const y = -1.24 + i * 0.62;
      g.beam([s * (W + 0.02), y, 2.06], [s * (EAVE_X - 0.04), y, EAVE_Z - 0.18], 0.035, 0.045, 0, TIMBER, 1.3);
    }
  }
  g.cbox(-0.13, 0.13, -YR - 0.03, YR + 0.03, RIDGE_Z - 0.06, RIDGE_Z + 0.08, 0.045, ROOF, 1.0);
  g.tag('barge');
  // Gable bargeboards with apex finials and pendant drops.
  for (const sy of [-1, 1]) {
    const y = sy * (YR + 0.045);
    for (const s of [-1, 1]) {
      g.pbeam([s * (EAVE_X + 0.04), y, EAVE_Z - 0.06], [0, y, RIDGE_Z + 0.02], [0, sy, 0], s > 0 ? 0.025 : 0.03, 0.085, 0.014, TIMBER, 1.3);
    }
    g.cbox(-0.05, 0.05, y - 0.04, y + 0.04, RIDGE_Z - 0.32, RIDGE_Z + 0.2, 0.015, TIMBER, 1.3);
    g.region(atlasRect(A.brass), () => g.blob([0, y, RIDGE_Z + 0.25], [0.05, 0.05, 0.06], 12, 6, ACC));
    g.cboxA([0, y, RIDGE_Z - 0.4], [[1, 0, 0], [0, 1, 0], [0, 0, -1]], [0.04, 0.035, 0.08], 0, TIMBER, 1.3, { taper: [0.2, 0.2] });
  }

  return exportAsset(g, 'CozyCottage', mats, OUT);
}

// ----------------------------------------------------------------------------------------------
// Bridge
// ----------------------------------------------------------------------------------------------

async function buildBridge() {
  const OAK = 0, STONE = 1, ACC = 2;
  const mats = [warmOak(), stoneMat(0.5, 'cozy_mossy_stone'), atlasMaterial('cozy_accents')];
  const g = new Geo();
  const deck = (x) => 0.34 + 0.21 * (1 - (x / 1.7) * (x / 1.7));
  const deckSlope = (x) => -0.42 * x / (1.7 * 1.7);

  // Mossy stone arch with a semi-elliptic intrados and chunky abutments.
  const poly = [];
  for (let i = 0; i <= 14; i++) {
    const x = -1.7 + (3.4 * i) / 14;
    poly.push([x, deck(x) - 0.075]);
  }
  poly.reverse();
  const arch = [[-1.7, 0], [-1.12, 0]];
  for (let i = 1; i < 14; i++) {
    const t = Math.PI - (i / 14) * Math.PI;
    arch.push([1.12 * Math.cos(t), 0.27 * Math.sin(t)]);
  }
  arch.push([1.12, 0], [1.7, 0]);
  g.prismXZ([...arch, ...poly], -0.5, 0.5, STONE, 1.3, 0.035);
  for (const s of [-1, 1]) {
    g.cbox(s * 1.42 - 0.2, s * 1.42 + 0.2, -0.62, 0.62, 0, 0.3, 0.05, STONE, 1.3);
    for (const sy of [-1, 1]) {
      g.blob([s * 1.56, sy * 0.5, 0.13], [0.17, 0.15, 0.14], 9, 6, STONE, { noise: 0.18, seed: 30 + s * 3 + sy, zmin: 0, uv: [1.2, 0.6] });
    }
  }

  // Plank deck following the arch, side stringers, posts with pyramid caps and handrails.
  const N = 15;
  for (let i = 0; i < N; i++) {
    const x = -1.62 + (3.24 * (i + 0.5)) / N;
    const a = Math.atan(deckSlope(x));
    const ax = [[Math.cos(a), 0, Math.sin(a)], [0, 1, 0], [-Math.sin(a), 0, Math.cos(a)]];
    const len = 0.6 + (hash2(i, 1, 71) - 0.5) * 0.05;
    const c = [x, (hash2(i, 2, 71) - 0.5) * 0.03, deck(x) - 0.035];
    g.cboxA(c, ax, [0.098, len, 0.035], 0.014, OAK, 1.6);
  }
  for (const sy of [-1, 1]) {
    for (let i = 0; i < 8; i++) {
      const x0 = -1.66 + (3.32 * i) / 8, x1 = -1.66 + (3.32 * (i + 1)) / 8;
      g.pbeam([x0, sy * 0.53, deck(x0) - 0.11], [x1, sy * 0.53, deck(x1) - 0.11], [0, sy, 0], 0.04, 0.045, 0.01, OAK, 1.4);
    }
    const xs = [-1.5, -0.75, 0, 0.75, 1.5];
    for (const x of xs) {
      const z0 = deck(x) - 0.16, z1 = deck(x) + 0.5;
      g.cbox(x - 0.055, x + 0.055, sy * 0.6 - 0.055, sy * 0.6 + 0.055, z0, z1, 0.014, OAK, 1.4);
      g.cboxA([x, sy * 0.6, z1 + 0.04], [[1, 0, 0], [0, 1, 0], [0, 0, 1]], [0.065, 0.065, 0.04], 0, OAK, 1.4, { taper: [0.25, 0.25] });
      g.region(atlasRect(A.iron), () => g.cbox(x - 0.062, x + 0.062, sy * 0.6 - 0.062, sy * 0.6 + 0.062, deck(x) + 0.02, deck(x) + 0.05, 0, ACC));
    }
    for (let i = 0; i < xs.length - 1; i++) {
      const a = xs[i], b = xs[i + 1];
      g.pbeam([a, sy * 0.6, deck(a) + 0.44], [b, sy * 0.6, deck(b) + 0.44], [0, sy, 0], 0.04, 0.035, 0.012, OAK, 1.4);
      g.pbeam([a, sy * 0.6, deck(a) + 0.2], [b, sy * 0.6, deck(b) + 0.2], [0, sy, 0], 0.028, 0.025, 0.008, OAK, 1.4);
    }
  }
  // Moss tufts tucked along the abutments.
  for (let i = 0; i < 6; i++) {
    const s = i % 2 ? 1 : -1;
    const y = -0.45 + 0.3 * Math.floor(i / 2);
    g.region(atlasRect(A.moss), () => g.blob([s * 1.36, y, 0.3], [0.08, 0.07, 0.035], 7, 4, ACC, { noise: 0.25, seed: 90 + i, zmin: 0.29 }));
  }
  return exportAsset(g, 'CozyBridge', mats, OUT);
}

// ----------------------------------------------------------------------------------------------
// Fence
// ----------------------------------------------------------------------------------------------

async function buildFence() {
  const PAINT = 0;
  const mats = [paintMaterial('cozy_picket_paint', 64, 64,
    woodFn({ light: [0.55, 0.38, 0.22], dark: [0.32, 0.2, 0.1], seed: 29, paint: [0.95, 0.92, 0.84] }), { bump: 1.6 })];
  const g = new Geo();
  for (const s of [-1, 1]) {
    g.cbox(s * 1.03 - 0.07, s * 1.03 + 0.07, -0.065, 0.065, 0, 0.62, 0.014, PAINT, 1.6);
    g.cbox(s * 1.03 - 0.075, s * 1.03 + 0.075, -0.07, 0.07, 0.56, 0.6, 0.01, PAINT, 1.6);
    g.cboxA([s * 1.03, 0, 0.66], [[1, 0, 0], [0, 1, 0], [0, 0, 1]], [0.07, 0.065, 0.04], 0.008, PAINT, 1.6, { taper: [0.18, 0.18] });
    g.blob([s * 1.03, 0, 0.705], [0.018, 0.018, 0.016], 8, 5, PAINT);
  }
  for (const z of [0.15, 0.45]) g.cbox(-0.97, 0.97, -0.005, 0.04, z, z + 0.06, 0.01, PAINT, 1.6);
  const N = 11;
  for (let i = 0; i < N; i++) {
    const x = -0.86 + (1.72 * i) / (N - 1);
    const top = 0.6 + (i % 2 ? 0 : 0.02);
    g.prismXZ([[x - 0.045, 0.03], [x + 0.045, 0.03], [x + 0.045, top - 0.07], [x, top], [x - 0.045, top - 0.07]], -0.04, -0.008, PAINT, 1.6, 0.007);
  }
  return exportAsset(g, 'CozyFence', mats, OUT);
}

// ----------------------------------------------------------------------------------------------
// Garden bed
// ----------------------------------------------------------------------------------------------

async function buildGardenBed() {
  const OAK = 0, SOIL = 1, PUMPKIN = 2, LEAF = 3, ACC = 4;
  const mats = [
    plankOak(),
    paintMaterial('cozy_soil', 64, 64, (u, v) => {
      const clod = cell2(u, v, 10, 101, 0.9);
      const g = fbm2(u, v, 8, 3, 103);
      const k = 0.75 + (1 - clod.f1) * 0.25 + g * 0.15;
      return { c: [0.2 * k, 0.12 * k, 0.07 * k], ao: 0.7 + (1 - clod.f1) * 0.3, rough: 0.95, h: (1 - clod.f1) * 0.7 + g * 0.3 };
    }, { bump: 4.0 }),
    paintMaterial('cozy_pumpkin', 64, 64, (u, v) => {
      const rib = 0.5 + 0.5 * Math.cos(u * TAU * 10);
      const g = fbm2(u, v, 4, 3, 107);
      const top = smoothstep(0.8, 1.0, v);
      const k = 0.72 + rib * 0.3;
      return { c: mix3([0.92 * k, 0.42 * k, 0.08 * k], [0.55, 0.42, 0.12], top * 0.4 + g * 0.08), ao: 0.7 + rib * 0.3, rough: 0.42 + (1 - rib) * 0.15, h: rib * 0.8 };
    }, { bump: 3.0 }),
    paintMaterial('cozy_cabbage', 64, 64, (u, v) => {
      const vein = Math.pow(Math.abs(Math.sin((u * 6 + fbm2(u, v, 3, 2, 109) * 0.6) * Math.PI)), 18);
      const crinkle = fbm2(u, v, 12, 3, 113);
      const light = smoothstep(0.0, 1.0, v);
      const c = mix3(mix3([0.12, 0.34, 0.12], [0.55, 0.76, 0.36], light), [0.85, 0.94, 0.7], vein * 0.7);
      return { c: mul(c, 0.85 + crinkle * 0.25), ao: 0.8 + crinkle * 0.2, rough: 0.5 + crinkle * 0.2, h: crinkle * 0.7 + vein * 0.3 };
    }, { bump: 3.5 }),
    atlasMaterial('cozy_accents'),
  ];
  const g = new Geo();
  for (const s of [-1, 1]) {
    for (const [z0, z1] of [[0.005, 0.15], [0.155, 0.3]]) {
      g.cbox(-0.84, 0.84, Math.min(s * 0.49, s * 0.55), Math.max(s * 0.49, s * 0.55), z0, z1, 0.014, OAK, 1.5);
      g.cbox(Math.min(s * 0.84, s * 0.895), Math.max(s * 0.84, s * 0.895), -0.49, 0.49, z0, z1, 0.014, OAK, 1.5);
    }
  }
  for (const sx of [-1, 1]) {
    for (const sy of [-1, 1]) {
      g.cbox(sx * 0.845 - 0.055, sx * 0.845 + 0.055, sy * 0.5 - 0.055, sy * 0.5 + 0.055, 0, 0.34, 0.016, OAK, 1.5);
      g.cboxA([sx * 0.845, sy * 0.5, 0.36], [[1, 0, 0], [0, 1, 0], [0, 0, 1]], [0.055, 0.055, 0.02], 0.006, OAK, 1.5, { taper: [0.55, 0.55] });
    }
  }
  g.cbox(-0.84, 0.84, -0.49, 0.49, 0.04, 0.25, 0, SOIL, 1.4);
  for (const sy of [-1, 1]) {
    g.blob([0, sy * 0.22, 0.25], [0.78, 0.17, 0.06], 18, 6, SOIL, { noise: 0.08, seed: 120 + sy, zmin: 0.22, uv: [3, 1] });
  }
  // Plump ribbed pumpkins with curly stems and a leaf.
  const pumpkins = [[-0.5, -0.24, 0.13], [0.06, -0.2, 0.165], [0.56, -0.25, 0.12]];
  pumpkins.forEach(([x, y, r], i) => {
    const prof = [];
    for (let j = 0; j <= 8; j++) {
      const t = (j / 8) * Math.PI;
      prof.push([r * Math.sin(t) * (j === 0 || j === 8 ? 0 : 1), 0.24 + r * 0.72 * (1 - Math.cos(t)) - (j === 8 ? r * 0.18 : 0)]);
    }
    prof[0] = [0, 0.24];
    g.lathe(prof, 30, PUMPKIN, { c: [x, y, 0], rmod: (phi) => 1 - 0.09 * (0.5 - 0.5 * Math.cos(phi * 10)), uv: [1, 1] });
    const top = 0.24 + r * 1.44 - r * 0.18;
    g.region(atlasRect(A.leafDark), () => g.tube([[x, y, top - 0.01], [x + 0.01, y, top + 0.04], [x + 0.035, y + 0.01, top + 0.06]], [0.016, 0.012, 0.009], 7, ACC));
    g.region(atlasRect(A.leaf), () => g.blob([x - r * 0.9, y + r * 0.6, 0.27], [0.09, 0.06, 0.012], 10, 5, ACC, {
      noise: 0.15, seed: 140 + i, basis: basisFromZ([0.3, -0.2, 1]),
    }));
  });
  // Leafy cabbages: a core heart with six cupped leaves.
  [[-0.55, 0.22], [0.0, 0.24], [0.55, 0.21]].forEach(([x, y], i) => {
    g.blob([x, y, 0.33], [0.085, 0.085, 0.08], 12, 8, LEAF, { noise: 0.05, seed: 150 + i });
    for (let k = 0; k < 6; k++) {
      const yaw = (k / 6) * TAU + i;
      const out = [Math.cos(yaw), Math.sin(yaw), 0];
      const axis = norm(add(mul(out, 0.75), [0, 0, 0.66]));
      const B = norm(cross([0, 0, 1], out));
      const Cn = cross(axis, B);
      g.blob(add([x, y, 0.29], mul(out, 0.075)), [0.035, 0.12, 0.13], 9, 6, LEAF, {
        noise: 0.08, seed: 160 + k + i * 10, basis: [Cn, B, axis], uv: [1, 1],
      });
    }
  });
  // Herb tufts between the produce.
  [[-0.27, 0.22], [0.28, 0.22], [-0.24, -0.22], [0.33, -0.22]].forEach(([x, y], i) => {
    for (let k = 0; k < 5; k++) {
      const a = (k / 5) * TAU + i;
      const tip = [x + Math.cos(a) * 0.05, y + Math.sin(a) * 0.05, 0.4 + hash2(k, i, 170) * 0.06];
      g.region(atlasRect(k % 2 ? A.leaf : A.leafDark), () => g.blob(mul(add([x, y, 0.25], tip), 0.5), [0.018, 0.018, 0.085], 5, 4, ACC, {
        basis: basisFromZ(sub(tip, [x, y, 0.25])),
      }));
    }
  });
  // Wooden row stakes with cream tags.
  for (const sx of [-1, 1]) {
    for (const sy of [-1, 1]) {
      const x = sx * 0.76, y = sy * 0.22;
      g.cbox(x - 0.012, x + 0.012, y - 0.012, y + 0.012, 0.2, 0.46, 0.004, OAK, 2);
      g.region(atlasRect(A.paint), () => g.cbox(x - 0.05, x + 0.05, y - 0.02, y - 0.012, 0.42, 0.5, 0.004, ACC));
    }
  }
  return exportAsset(g, 'CozyGardenBed', mats, OUT);
}

// ----------------------------------------------------------------------------------------------
// Tree and bush
// ----------------------------------------------------------------------------------------------

const barkMat = () => paintMaterial('cozy_bark', 64, 64, (u, v) => {
  const fiss = fbm2((u * 6) % 1, v, 4, 3, 201);
  const ridge = Math.pow(Math.abs(Math.sin((u * 7 + fbm2(u, v, 3, 3, 203) * 0.8) * Math.PI)), 0.6);
  const g = fbm2(u, v, 10, 2, 207);
  const k = 0.55 + ridge * 0.4 + g * 0.1;
  return { c: [0.4 * k, 0.25 * k, 0.14 * k], ao: 0.55 + ridge * 0.45, rough: 0.85, h: ridge * 0.7 + fiss * 0.3 };
}, { bump: 4.0 });

function canopyPuff(g, c, R, mat, seed, subs = 4) {
  g.blob(c, [R * 0.86, R * 0.86, R * 0.82], 14, 9, mat, { noise: 0.07, seed, freq: 2.6, uv: [2, 1] });
  for (let i = 0; i < subs; i++) {
    const a = hash2(i, 1, seed) * TAU;
    const el = 0.15 + hash2(i, 2, seed) * 0.95;
    const d = [Math.cos(a) * Math.cos(el), Math.sin(a) * Math.cos(el), Math.sin(el)];
    const r = R * (0.34 + hash2(i, 3, seed) * 0.1);
    g.blob(add(c, mul(d, R * 0.86 - r * 0.45)), [r, r, r * 0.95], 10, 7, mat, { noise: 0.06, seed: seed + 9 + i, uv: [1, 1] });
  }
}

async function buildTree() {
  const BARK = 0, LEAF = 1;
  const mats = [barkMat(), foliageMat('cozy_canopy', [0.5, 0.66, 0.2], [0.05, 0.22, 0.09], 211)];
  const g = new Geo();
  g.tube([[0, 0, 0], [0, 0, 0.22], [0.05, 0.02, 0.7], [0.02, 0.03, 1.15], [-0.03, 0.0, 1.5], [-0.02, 0, 1.9]],
    [0.22, 0.16, 0.13, 0.115, 0.1, 0.08], 12, BARK, { uv: [1, 1.2] });
  for (let i = 0; i < 5; i++) {
    const a = (i / 5) * TAU + 0.4;
    g.tube([[0, 0, 0.3], [Math.cos(a) * 0.18, Math.sin(a) * 0.18, 0.1], [Math.cos(a) * 0.32, Math.sin(a) * 0.32, 0.035]],
      [0.075, 0.05, 0.032], 10, BARK, { uv: [1, 1.2] });
  }
  const branches = [
    [[0.0, 0.01, 1.35], [0.3, 0.06, 1.75], [0.5, 0.12, 2.1], [0.6, 0.15, 2.35]],
    [[-0.02, 0, 1.4], [-0.3, -0.06, 1.75], [-0.5, -0.1, 2.05], [-0.58, -0.12, 2.25]],
    [[0.02, 0.0, 1.6], [0.1, -0.25, 2.0], [0.15, -0.45, 2.35]],
    [[-0.02, 0.0, 1.65], [-0.1, 0.25, 2.0], [-0.15, 0.45, 2.4]],
  ];
  for (const b of branches) g.tube(b, b.map((_, k) => 0.085 - k * 0.016), 10, BARK, { uv: [1, 1.2] });
  const puffs = [
    [[0, 0, 2.62], 0.8], [[0.62, 0.14, 2.45], 0.56], [[-0.6, -0.12, 2.36], 0.56],
    [[0.15, -0.52, 2.5], 0.52], [[-0.15, 0.52, 2.56], 0.52], [[0.08, 0.05, 3.15], 0.47],
  ];
  puffs.forEach(([c, R], i) => canopyPuff(g, c, R, LEAF, 220 + i * 13, i === 0 ? 5 : 3));
  return exportAsset(g, 'CozyTree', mats, OUT);
}

async function buildBush() {
  const LEAF = 0, ACC = 1;
  const mats = [foliageMat('cozy_bush_leaf', [0.38, 0.6, 0.16], [0.03, 0.18, 0.07], 251), atlasMaterial('cozy_accents')];
  const g = new Geo();
  const puffs = [
    [[0, 0, 0.38], 0.4], [[0.3, 0.1, 0.25], 0.27], [[-0.3, -0.05, 0.24], 0.28],
    [[0.05, -0.27, 0.24], 0.26], [[-0.05, 0.27, 0.27], 0.26], [[0.05, 0.0, 0.64], 0.2],
  ];
  puffs.forEach(([c, R], i) => {
    g.blob(c, [R, R, R * 0.92], 14, 9, LEAF, { noise: 0.08, seed: 260 + i, freq: 2.6, uv: [2, 1], zmin: 0 });
  });
  // Pastel blossom tufts sitting on the upper canopy surface.
  const cols = [A.pink, A.cream, A.lilac, A.pink, A.cream];
  let n = 0;
  for (let i = 0; i < 40 && n < 24; i++) {
    const [c, R] = puffs[i % puffs.length];
    const a = hash2(i, 1, 271) * TAU;
    const el = 0.2 + hash2(i, 2, 271) * 1.1;
    const d = [Math.cos(a) * Math.cos(el), Math.sin(a) * Math.cos(el), Math.sin(el)];
    const p = add(c, mul(d, R * 0.97));
    let inside = false;
    for (const [c2, R2] of puffs) {
      if (c2 !== c && Math.hypot(p[0] - c2[0], p[1] - c2[1], p[2] - c2[2]) < R2 * 0.95) inside = true;
    }
    if (inside) continue;
    const basis = basisFromZ(d);
    g.region(atlasRect(cols[n % cols.length]), () => g.blob(p, [0.045, 0.045, 0.022], 8, 5, ACC, { basis, noise: 0.25, seed: 280 + i, freq: 5 }));
    g.region(atlasRect(A.yellow), () => g.blob(add(p, mul(d, 0.018)), [0.014, 0.014, 0.01], 6, 4, ACC, { basis }));
    n++;
  }
  return exportAsset(g, 'CozyBush', mats, OUT);
}

// ----------------------------------------------------------------------------------------------
// Lantern post, barrel, stepping stone, lily pad
// ----------------------------------------------------------------------------------------------

async function buildLanternPost() {
  const OAK = 0, GLOW = 1, ACC = 2;
  const mats = [warmOak(), glowMat('cozy_lantern_glass', 2.5, 301), atlasMaterial('cozy_accents')];
  const g = new Geo();
  g.region(atlasRect(A.stone), () => g.cbox(-0.2, 0.2, -0.2, 0.2, 0, 0.1, 0.03, ACC));
  g.region(atlasRect(A.stone), () => g.cboxA([0, 0, 0.14], [[1, 0, 0], [0, 1, 0], [0, 0, 1]], [0.15, 0.15, 0.04], 0.02, ACC, 1, { taper: [0.7, 0.7] }));
  const path = [[0, 0, 0.12], [0, 0, 0.8], [0, 0, 1.3], [0.015, 0, 1.62], [0.07, 0, 1.86], [0.2, 0, 2.01], [0.36, 0, 2.05], [0.5, 0, 2.03], [0.58, 0, 1.97]];
  g.tube(path, path.map((_, k) => lerp(0.07, 0.04, k / (path.length - 1))), 10, OAK, { uv: [0.6, 1.5] });
  g.beam([0.03, 0, 1.42], [0.29, 0, 1.98], 0.022, 0.028, 0.008, OAK, 1.5);
  g.region(atlasRect(A.brass), () => g.blob([0.6, 0, 1.95], [0.05, 0.05, 0.05], 10, 7, ACC));
  g.region(atlasRect(A.iron), () => g.tube([[0.4, 0, 2.03], [0.4, 0, 1.9]], 0.012, 6, ACC));
  // Hanging lantern: iron roof cap, glowing glass, corner bars, base plate and drop knob.
  const lx = 0.4;
  g.region(atlasRect(A.iron), () => {
    g.cboxA([lx, 0, 1.845], [[1, 0, 0], [0, 1, 0], [0, 0, 1]], [0.12, 0.12, 0.045], 0.01, ACC, 1, { taper: [0.3, 0.3] });
    g.cbox(lx - 0.105, lx + 0.105, -0.105, 0.105, 1.77, 1.8, 0.008, ACC);
    for (const sx of [-1, 1]) for (const sy of [-1, 1]) g.cbox(lx + sx * 0.09 - 0.013, lx + sx * 0.09 + 0.013, sy * 0.09 - 0.013, sy * 0.09 + 0.013, 1.52, 1.77, 0.004, ACC);
    g.cbox(lx - 0.1, lx + 0.1, -0.1, 0.1, 1.49, 1.52, 0.008, ACC);
    g.blob([lx, 0, 1.47], [0.03, 0.03, 0.03], 8, 6, ACC);
  });
  g.region(atlasRect(A.brass), () => g.blob([lx, 0, 1.9], [0.022, 0.022, 0.022], 8, 6, ACC));
  g.cbox(lx - 0.082, lx + 0.082, -0.082, 0.082, 1.52, 1.77, 0, GLOW, 2);
  return exportAsset(g, 'CozyLanternPost', mats, OUT);
}

async function buildBarrel() {
  const STAVE = 0, ACC = 1;
  const mats = [paintMaterial('cozy_barrel_staves', 64, 64,
    woodFn({ light: [0.56, 0.34, 0.16], dark: [0.3, 0.17, 0.08], seed: 311, planks: 14, alongV: true }), { bump: 2.0 }),
  atlasMaterial('cozy_accents')];
  const g = new Geo();
  const rB = (z) => 0.24 + 0.036 * Math.sin((Math.PI * z) / 0.72);
  const prof = [[0, 0.03], [0.232, 0.03], [0.238, 0.0]];
  for (let i = 1; i <= 10; i++) prof.push([rB((0.72 * i) / 10), (0.72 * i) / 10]);
  prof.push([0.226, 0.72], [0.222, 0.69]);
  g.lathe(prof, 28, STAVE, { uv: [1, 0.72] });
  const lid = [];
  for (let i = 0; i < 28; i++) {
    const a = (-i / 28) * TAU;
    lid.push([0.222 * Math.cos(a), 0.222 * Math.sin(a), 0.69]);
  }
  g.polyN(lid, [0, 0, 1], STAVE, 1);
  for (const zc of [0.09, 0.22, 0.5, 0.63]) {
    const r = rB(zc);
    g.region(atlasRect(A.iron), () => g.lathe([[r + 0.002, zc - 0.026], [r + 0.011, zc - 0.02], [r + 0.012, zc + 0.02], [r + 0.002, zc + 0.026]], 28, ACC));
  }
  for (let i = 0; i < 4; i++) {
    const a = (i / 4) * TAU + 0.3;
    g.region(atlasRect(A.brass), () => g.blob([Math.cos(a) * (rB(0.5) + 0.012), Math.sin(a) * (rB(0.5) + 0.012), 0.5], [0.008, 0.008, 0.008], 6, 4, ACC));
  }
  return exportAsset(g, 'CozyBarrel', mats, OUT, 30);
}

async function buildSteppingStone() {
  const STONE = 0, ACC = 1;
  const mats = [paintMaterial('cozy_step_stone', 64, 64, (u, v) => {
    const g = fbm2(u, v, 4, 4, 321);
    const fleck = smoothstep(0.7, 0.85, fbm2(u, v, 24, 2, 323));
    const moss = smoothstep(0.58, 0.72, fbm2(u, v, 3, 4, 327));
    let c = mul([0.6, 0.58, 0.54], 0.82 + g * 0.3 - fleck * 0.12);
    c = mix3(c, mul([0.33, 0.45, 0.16], 0.85 + g * 0.3), moss);
    return { c, ao: 0.85 + g * 0.15, rough: lerp(0.62, 0.92, moss), h: g * 0.6 + moss * 0.3 + fleck * 0.1 };
  }, { bump: 3.0 }), atlasMaterial('cozy_accents')];
  const g = new Geo();
  const prof = [[0, 0], [0.86, 0], [0.96, 0.012], [1.0, 0.035], [0.97, 0.065], [0.88, 0.088], [0.65, 0.099], [0.3, 0.1], [0, 0.1]];
  g.lathe(prof, 26, STONE, {
    scale: [0.31, 0.238], uv: [2, 0.6],
    rmod: (phi) => 1 + 0.045 * Math.sin(3 * phi + 1) + 0.025 * Math.sin(5 * phi + 2),
  });
  for (let i = 0; i < 4; i++) {
    const a = 0.6 + i * 1.3;
    g.region(atlasRect(A.moss), () => g.blob([Math.cos(a) * 0.28, Math.sin(a) * 0.21, 0.03], [0.05, 0.04, 0.025], 8, 5, ACC, { noise: 0.3, seed: 330 + i, zmin: 0 }));
  }
  return exportAsset(g, 'CozySteppingStone', mats, OUT, 50);
}

async function buildLilypad() {
  const PAD = 0, PETAL = 1, ACC = 2;
  const mats = [
    paintMaterial('cozy_lilypad', 64, 64, (u, v) => {
      const dx = u - 0.5, dy = v - 0.5;
      const r = Math.hypot(dx, dy) * 2;
      const th = Math.atan2(dy, dx);
      const vein = Math.pow(Math.abs(Math.cos(th * 9 + r * 1.5)), 40) * smoothstep(0.05, 0.3, r);
      const g = fbm2(u, v, 6, 3, 341);
      const rim = smoothstep(0.82, 0.98, r);
      let c = mix3([0.2, 0.46, 0.15], [0.42, 0.62, 0.22], g);
      c = mix3(c, [0.55, 0.72, 0.32], vein * 0.6);
      c = mix3(c, [0.45, 0.24, 0.16], rim * 0.5);
      return { c, ao: 0.9 + g * 0.1, rough: 0.32 + g * 0.12, h: 0.5 + vein * 0.3 - r * 0.1 };
    }, { bump: 2.5, coat: 0.3, coatRough: 0.2 }),
    paintMaterial('cozy_lotus', 32, 32, (u, v) => {
      const g = fbm2(u, v, 4, 2, 351);
      const t = smoothstep(0.1, 1.0, v);
      const c = mix3([0.99, 0.93, 0.92], [0.93, 0.4, 0.62], t);
      return { c: mul(c, 0.94 + g * 0.08), ao: 0.95, rough: 0.45, h: 0.5 + Math.sin(u * TAU * 4) * 0.1 };
    }, { bump: 1.5, sheen: 0.4 }),
    atlasMaterial('cozy_accents'),
  ];
  const g = new Geo();
  const pad = (cx, cy, r, notch, z0, th) => {
    const outline = [[cx, cy]];
    const n = 24;
    for (let i = 0; i <= n; i++) {
      const a = notch + 0.24 + (i / n) * (TAU - 0.48);
      const k = 1 + 0.025 * Math.sin(a * 5 + cx * 40);
      outline.push([cx + Math.cos(a) * r * k, cy + Math.sin(a) * r * k]);
    }
    const uv = (p) => [(p[0] - cx) / (2 * r) + 0.5, (p[1] - cy) / (2 * r) + 0.5];
    const top = outline.map((p) => [p[0], p[1], z0 + th]);
    const bot = outline.map((p) => [p[0], p[1], z0]);
    g.polyN(top, [0, 0, 1], PAD, 1, outline.map(uv));
    g.polyN(bot, [0, 0, -1], PAD, 1, outline.map(uv));
    for (let i = 0; i < outline.length; i++) {
      const j = (i + 1) % outline.length;
      const a = outline[i], b = outline[j];
      const hint = [b[1] - a[1], -(b[0] - a[0]), 0];
      g.polyN([bot[i], bot[j], top[j], top[i]], hint, PAD, 2);
    }
  };
  pad(0.06, 0.05, 0.2, -0.6, 0.0, 0.016);
  pad(-0.17, -0.16, 0.1, 0.8, 0.002, 0.014);
  pad(0.19, -0.2, 0.08, 2.2, 0.004, 0.013);
  // Lotus blossom: eight outer and six inner petals around a golden pod.
  const base = [0.05, 0.07, 0.016];
  const petals = (count, len, wid, tilt, off, phase, seed) => {
    for (let k = 0; k < count; k++) {
      const yaw = (k / count) * TAU + phase;
      const out = [Math.cos(yaw), Math.sin(yaw), 0];
      const axis = norm(add(mul(out, Math.cos(tilt)), [0, 0, Math.sin(tilt)]));
      const B = norm(cross([0, 0, 1], out));
      const Cn = cross(axis, B);
      g.blob(add(base, add(mul(out, off), mul(axis, len * 0.95))), [wid, wid * 0.55, len], 10, 7, PETAL, {
        basis: [B, Cn, axis], noise: 0.04, seed: seed + k,
      });
    }
  };
  petals(8, 0.05, 0.03, 0.45, 0.02, 0, 360);
  petals(6, 0.06, 0.028, 1.15, 0.012, 0.5, 370);
  g.region(atlasRect(A.yellow), () => g.blob([base[0], base[1], base[2] + 0.035], [0.024, 0.024, 0.02], 10, 6, ACC, { noise: 0.1, seed: 380 }));
  return exportAsset(g, 'CozyLilypad', mats, OUT, 45);
}

const BUILDERS = {
  cottage: buildCottage,
  bridge: buildBridge,
  fence: buildFence,
  garden_bed: buildGardenBed,
  tree: buildTree,
  bush: buildBush,
  lantern_post: buildLanternPost,
  barrel: buildBarrel,
  stepping_stone: buildSteppingStone,
  lilypad: buildLilypad,
};

if (!BUILDERS[ASSET]) throw new Error(`unknown cozy asset '${ASSET}'`);
await resetEmptyScene();
return await BUILDERS[ASSET]();
