// Baku recipe: assets/showcase/duel/shrine_warden.glb
// Masked shrine warden, the sparring partner of hero_explorer.glb. About 1.97 m to the ear tips,
// soles at y = 0, facing +Z in glTF (-Y in Blender). One skinned primitive, one 1024 px atlas.
//
// The rig is not rebuilt here. assets/models/hero_explorer.glb supplies the armature to weight
// against, and the export is spliced back onto that file: its nodes, skin, inverse bind matrices
// and Idle / Walk / Run / Interact samplers are carried over byte for byte. Only the mesh,
// material and images are new. The sandal soles stay inside the explorer's boot sole footprint,
// so the ground contact baked into those clips still holds.
//
// Reproduce from the repo root:
//   ba --session myaku-warden script recipes/baku/shrine_warden.js --root "$PWD" --params "{\"root\":\"$PWD\"}"
//   ba --session myaku-warden session.shutdown

import {
  TAU, add, basisFromZ, clamp01, cross, dot, fbm2, hash2, lerp, mix3, mul, norm, offsetPoly,
  smoothstep, sub, vlen,
} from './cozy_kit.js';
import { shrineCostume } from './shrine_kit.js';

const RECT = {
  mask: [0, 512, 512, 1024],
  earL: [512, 768, 640, 1024],
  earR: [640, 768, 768, 1024],
  cloth: [768, 768, 1024, 1024],
  plate0: [512, 512, 640, 768],
  plate1: [640, 512, 768, 768],
  plate2: [768, 512, 896, 768],
  plate3: [896, 512, 1024, 768],
  hakama: [0, 256, 512, 512],
  cord: [512, 384, 768, 512],
  brass: [768, 384, 1024, 512],
  silk: [512, 256, 768, 384],
  rope: [768, 256, 1024, 384],
  lacquer: [0, 128, 256, 256],
  glove: [256, 128, 512, 256],
  sole: [512, 128, 768, 256],
  ivory: [768, 128, 896, 256],
  tabi: [896, 128, 1024, 256],
  obi: [0, 0, 512, 128],
  hair: [512, 0, 768, 128],
  crest: [768, 0, 896, 128],
  wrap: [896, 0, 1024, 128],
};

const INDIGO = [0.105, 0.128, 0.305];
const INDIGO_LIT = [0.29, 0.355, 0.63];
const INDIGO_DEEP = [0.062, 0.072, 0.185];
const VERMILION = [0.86, 0.17, 0.075];
const VERMILION_DEEP = [0.52, 0.06, 0.04];
const IVORY = [0.945, 0.905, 0.815];
const IVORY_SHADE = [0.80, 0.735, 0.63];
const BRASS = [0.90, 0.67, 0.29];
const GOLD = [1.0, 0.77, 0.34];
const INK = [0.05, 0.045, 0.075];

// Mask texture window in metres: x is centred, z runs from MZ0 to MZ1.
const MX = 0.156;
const MZ0 = 1.462;
const MZ1 = 1.79;

// Coverage of a tapered brush stroke along a polyline; aa is the soft edge in metres.
function stroke(x, y, pts, w0, w1, aa = 0.0011) {
  let best = 1e9;
  const n = pts.length - 1;
  for (let i = 0; i < n; i++) {
    const [ax, ay] = pts[i], [bx, by] = pts[i + 1];
    const dx = bx - ax, dy = by - ay;
    const t = clamp01(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy));
    const d = Math.hypot(x - ax - dx * t, y - ay - dy * t) - lerp(w0, w1, (i + t) / n);
    if (d < best) best = d;
  }
  return smoothstep(aa, -aa, best);
}

// Almond eye in its own rotated frame; grow offsets the outline.
function almond(x, y, cx, cy, tilt, L, H, grow) {
  const c = Math.cos(tilt), s = Math.sin(tilt);
  const px = (x - cx) * c + (y - cy) * s;
  const py = -(x - cx) * s + (y - cy) * c;
  const k = 1 - Math.pow(Math.abs(px) / (L + grow * 2.2), 1.7);
  const upper = k * (H * 0.72 + grow), lower = -k * (H * 1.1 + grow);
  return smoothstep(-0.0009, 0.0009, Math.min(upper - py, py - lower));
}

const KINTSUGI = [
  [[0.099, 1.775], [0.094, 1.752], [0.082, 1.733], [0.087, 1.716], [0.083, 1.701], [0.071, 1.683], [0.075, 1.668], [0.070, 1.656]],
  [[0.066, 1.619], [0.073, 1.604], [0.070, 1.590], [0.081, 1.574], [0.078, 1.559], [0.067, 1.541], [0.069, 1.520]],
  [[0.083, 1.701], [0.101, 1.697], [0.112, 1.683], [0.131, 1.679]],
  [[0.081, 1.574], [0.095, 1.577], [0.108, 1.566], [0.124, 1.569]],
];

function paintMask(u, v) {
  const x = lerp(-MX, MX, u), z = lerp(MZ0, MZ1, v);
  const ax = Math.abs(x);
  const wash = fbm2(u, v, 4, 3, 911);
  let c = mix3(IVORY, IVORY_SHADE, smoothstep(0.085, 0.15, ax) * 0.55 + (wash - 0.5) * 0.18 + smoothstep(1.52, 1.47, z) * 0.35);
  let rough = 0.36 + (wash - 0.5) * 0.1, metal = 0, h = 0.5;
  const ink = (col, k, r = 0.42, m = 0, dh = 0) => {
    c = mix3(c, col, k);
    rough = lerp(rough, r, k);
    metal = lerp(metal, m, k);
    h += dh * k;
  };

  for (const s of [-1, 1]) {
    const sx = x * s;
    // Soft carved socket, vermilion liner with an upswept flick, then the ink slit.
    const socket = Math.exp(-(((sx - 0.060) / 0.040) ** 2) - (((z - 1.640) / 0.024) ** 2));
    c = mix3(c, [0.86, 0.58, 0.47], socket * 0.34);
    ink(VERMILION, almond(sx, z, 0.060, 1.640, 0.40, 0.035, 0.0125, 0.0050));
    ink(VERMILION, stroke(sx, z, [[0.082, 1.650], [0.100, 1.667], [0.112, 1.690]], 0.0062, 0.0004));
    ink(VERMILION, stroke(sx, z, [[0.034, 1.627], [0.024, 1.612], [0.021, 1.596]], 0.0042, 0.0003));
    ink(INK, almond(sx, z, 0.060, 1.640, 0.40, 0.034, 0.0125, 0), 0.2, 0, -0.18);
    const iris = Math.hypot((sx - 0.060) / 0.0085, (z - 1.6385) / 0.0105);
    const inEye = almond(sx, z, 0.060, 1.640, 0.40, 0.033, 0.0115, -0.0012);
    ink(GOLD, smoothstep(1.06, 0.94, iris) * inEye, 0.25);
    ink(INK, smoothstep(1.1, 0.85, Math.hypot((sx - 0.060) / 0.0030, (z - 1.6385) / 0.0085)) * inEye, 0.2);
    // Short ink brow, held high and tilted.
    ink(INK, stroke(sx, z, [[0.036, 1.690], [0.052, 1.703], [0.070, 1.708]], 0.0068, 0.0012));
    // Mouth line running back along the muzzle.
    ink(INK, stroke(sx, z, [[0.0, 1.527], [0.018, 1.521], [0.036, 1.526], [0.052, 1.541]], 0.0026, 0.0005));
  }
  // Nose and philtrum.
  ink(INK, smoothstep(0.0012, -0.0012, Math.max(ax * 0.95 + (1.549 - z) * 0.75 - 0.0135, z - 1.5665)), 0.18);
  ink(INK, stroke(x, z, [[0, 1.552], [0, 1.527]], 0.0018, 0.0014));

  // Forehead flame: a vermilion teardrop split by one ivory thread.
  const fz = (z - 1.7) / 0.062;
  const flameW = fz > 0 && fz < 1 ? 0.0185 * Math.pow(Math.sin(Math.PI * Math.pow(fz, 0.62)), 0.9) * (1 - fz * 0.25) : 0;
  const lean = 0.006 * Math.sin(fz * 3.4);
  ink(VERMILION, flameW > 0 ? smoothstep(0.001, -0.001, Math.abs(x - lean) - flameW) : 0);
  ink(IVORY, stroke(x, z, [[0.0015, 1.706], [0.0045, 1.722], [0.0025, 1.738]], 0.0036, 0.0004));

  // The warden's right cheek carries three brush strokes. The left one was broken and mended in gold.
  for (const [y0, len, dy] of [[1.606, 0.058, 0.020], [1.588, 0.052, 0.008], [1.571, 0.040, -0.003]]) {
    ink(VERMILION, stroke(x, z, [[-0.066, y0], [-0.066 - len * 0.55, y0 + dy * 0.35], [-0.066 - len, y0 + dy]], 0.0052, 0.0004));
  }
  ink(VERMILION, stroke(x, z, [[0.100, 1.612], [0.116, 1.616], [0.130, 1.627]], 0.0048, 0.0004));
  let seam = 0;
  for (const [i, line] of KINTSUGI.entries()) seam = Math.max(seam, stroke(x, z, line, i < 2 ? 0.0024 : 0.0018, i < 2 ? 0.0019 : 0.0004));
  ink(GOLD, seam, 0.22, 1, 0.28);
  return { c, ao: 0.97, rough, metal, h };
}

function paintEar(tipRed) {
  return (u, v) => {
    const d = Math.abs(u - 0.5) * 2;
    const wash = fbm2(u, v, 4, 2, 917);
    const inner = smoothstep(0.62, 0.55, d + v * 0.16) * smoothstep(0.02, 0.06, v) * smoothstep(0.84, 0.78, v);
    let c = mix3(IVORY, IVORY_SHADE, d * 0.35 + (wash - 0.5) * 0.2);
    c = mix3(c, mix3(VERMILION_DEEP, VERMILION, smoothstep(0.0, 0.75, v)), inner);
    const fur = inner * smoothstep(0.55, 0.1, v) * smoothstep(0.55, 0.8, Math.abs(Math.sin(u * 38 + v * 5)));
    c = mix3(c, [0.90, 0.46, 0.33], fur * 0.45);
    if (tipRed) c = mix3(c, VERMILION, smoothstep(0.80, 0.83, v + Math.abs(u - 0.5) * 0.25));
    return { c, ao: 1 - inner * 0.35 * (1 - v), rough: 0.42, h: 0.6 - inner * 0.2 };
  };
}

// One lacquered lamella: lit bevel, dark tuck under the row above, paired vermilion stitches.
function paintPlate(kind) {
  const base = [INDIGO, mul(INDIGO, 1.16), mul(INDIGO, 0.86), INDIGO][kind];
  return (u, v) => {
    const edge = Math.min(u, 1 - u, v * 1.7);
    const g = fbm2(u, v, 5, 2, 921 + kind);
    let c = mix3(mul(base, 0.72), mul(base, 1.18), smoothstep(0.95, 0.12, v) * 0.75 + (g - 0.5) * 0.3);
    c = mix3(c, INDIGO_LIT, smoothstep(0.135, 0.06, edge) * 0.72);
    let rough = 0.41 + (g - 0.5) * 0.12, metal = 0, h = 0.4 + smoothstep(0.02, 0.15, edge) * 0.25;
    if (kind === 3) {
      const k = smoothstep(0.185, 0.165, v);
      c = mix3(c, mul(BRASS, 0.88 + g * 0.22), k);
      rough = lerp(rough, 0.3, k);
      metal = k;
    }
    for (const x of [0.32, 0.68]) {
      const d = Math.max(Math.abs(u - x) - 0.052, 0.585 - v);
      const k = smoothstep(0.012, -0.012, d);
      const twist = 0.5 + 0.5 * Math.sin((v * 1.9 + (u - x) * 2.4) * TAU * 6);
      c = mix3(c, mix3(VERMILION_DEEP, VERMILION, 0.2 + twist * 0.5), k);
      rough = lerp(rough, 0.72, k);
      h += k * (0.2 + twist * 0.14);
    }
    return { c, ao: lerp(1, 0.5, smoothstep(0.72, 1, v)), rough, metal, h };
  };
}

// Quilted cloth with a running-stitch diamond grid.
function paintCloth(u, v) {
  const n = fbm2(u, v, 5, 3, 931);
  const p = (u + v) * 9, q = (u - v) * 9;
  const line = (a, b) => smoothstep(0.055, 0.025, Math.abs(((a % 1) + 1) % 1 - 0.5)) * smoothstep(0.30, 0.24, Math.abs((((b * 3) % 1) + 1) % 1 - 0.5));
  const st = Math.max(line(p, q), line(q, p));
  const c = mix3([0.085, 0.095, 0.195], [0.15, 0.17, 0.315], clamp01(0.3 + v * 0.35 + (n - 0.5) * 0.6));
  return { c: mix3(c, [0.36, 0.41, 0.60], st * 0.75), ao: 0.95, rough: 0.82, h: 0.46 + st * 0.2 + (n - 0.5) * 0.12 };
}

// Pleated trousers: v runs hem to hip, with a small woven triangle band above the hem.
function paintHakama(u, v) {
  const f = (u * 14) % 1;
  const fold = smoothstep(0.0, 0.16, f) * smoothstep(1.0, 0.72, f);
  const g = fbm2(u, v, 6, 3, 937);
  let c = mix3([0.115, 0.125, 0.225], [0.235, 0.255, 0.405], clamp01(fold * 0.72 + (v - 0.5) * 0.25 + (g - 0.5) * 0.35));
  const tri = (u * 28) % 1;
  const inBand = v > 0.215 && v < 0.30;
  if (inBand && (v - 0.215) / 0.085 < 1 - Math.abs(tri - 0.5) * 2) c = mix3(c, IVORY_SHADE, 0.82);
  if (Math.abs(v - 0.200) < 0.006 || Math.abs(v - 0.314) < 0.006) c = mix3(c, VERMILION, 0.9);
  return { c, ao: 0.72 + fold * 0.28, rough: 0.84, h: 0.3 + fold * 0.4 + (g - 0.5) * 0.08 };
}

const twisted = (dark, lit, turns, lean, seed, rough) => (u, v) => {
  const t = Math.abs(Math.sin((u * turns + v * lean) * Math.PI));
  const g = fbm2(u, v, 12, 2, seed);
  return { c: mix3(dark, lit, clamp01(Math.pow(t, 0.7) * 0.9 + (g - 0.5) * 0.35)), ao: 0.6 + t * 0.4, rough, h: 0.2 + t * 0.5 + (g - 0.5) * 0.1 };
};

function paintBrass(u, v) {
  const streak = fbm2(u, (v * 8) % 1, 3, 3, 941);
  const dent = fbm2(u, v, 5, 3, 943);
  return { c: mul(BRASS, 0.78 + streak * 0.26 + (dent - 0.5) * 0.2), ao: 0.95, rough: 0.27 + streak * 0.12, metal: 1, h: 0.5 + (dent - 0.5) * 0.12 };
}

function paintSilk(u, v) {
  const g = fbm2(u, v, 4, 3, 947);
  const rib = Math.sin(v * TAU * 5);
  const hem = smoothstep(0.075, 0.055, Math.min(v, 1 - v));
  const c = mix3(mix3(VERMILION_DEEP, VERMILION, 0.72 + rib * 0.1 + (g - 0.5) * 0.4), GOLD, hem * 0.85);
  return { c, ao: 0.95, rough: 0.56, metal: hem * 0.6, h: 0.5 + rib * 0.05 + hem * 0.15 };
}

// Lacquered iron with a brass lip at v = 0 and v = 1.
function paintLacquer(u, v) {
  const g = fbm2(u, v, 5, 3, 953);
  const rim = smoothstep(0.10, 0.075, Math.min(v, 1 - v));
  const groove = smoothstep(0.03, 0.0, Math.abs(Math.min(v, 1 - v) - 0.135));
  const c = mix3(mul(mix3(INDIGO, INDIGO_LIT, v * 0.32), 0.86 + g * 0.24 - groove * 0.4), mul(BRASS, 0.86 + g * 0.24), rim);
  return { c, ao: 1 - groove * 0.35, rough: lerp(0.24, 0.3, rim), metal: rim, h: 0.45 + rim * 0.25 - groove * 0.2 };
}

function paintObi(u, v) {
  const g = fbm2(u, v, 6, 3, 961);
  const fold = Math.pow(Math.abs(Math.sin((v * 3 + 0.1 * Math.sin(u * TAU * 3)) * Math.PI)), 0.45);
  const motif = smoothstep(0.022, 0.012, Math.abs(Math.min(v, 1 - v) - 0.15));
  let c = mix3(VERMILION_DEEP, VERMILION, clamp01(fold * 0.92 + (g - 0.5) * 0.3));
  c = mix3(c, GOLD, motif * 0.85);
  return { c, ao: 0.7 + fold * 0.3, rough: 0.6 - motif * 0.2, metal: motif * 0.6, h: 0.3 + fold * 0.4 };
}

function paintHair(u, v) {
  const strand = fbm2((u * 10) % 1, v * 0.35, 6, 3, 967);
  const lock = Math.abs(Math.sin(u * TAU * 4));
  return { c: mix3([0.055, 0.055, 0.105], [0.27, 0.30, 0.46], clamp01(strand * 0.65 + lock * 0.4 - 0.22)), ao: 0.7 + lock * 0.3, rough: 0.46, h: strand * 0.5 + lock * 0.35 };
}

// Brass disc with a pulse line across it: Myaku's own mark, not a family crest.
function paintCrest(u, v) {
  const x = u * 2 - 1, y = v * 2 - 1, r = Math.hypot(x, y);
  const pulse = stroke(x, y, [[-0.74, 0], [-0.34, 0], [-0.17, 0.46], [0.06, -0.52], [0.24, 0.20], [0.34, 0], [0.74, 0]], 0.066, 0.066, 0.03);
  const ring = smoothstep(0.05, 0.02, Math.abs(r - 0.83));
  const g = fbm2(u, v, 7, 2, 971);
  const k = Math.max(pulse * smoothstep(0.78, 0.74, r), ring);
  const field = mix3(INDIGO_DEEP, INDIGO, 0.5 + g * 0.4);
  const metal = Math.max(k, smoothstep(0.88, 0.91, r));
  return { c: mix3(field, mul(GOLD, 0.9 + g * 0.15), metal), ao: 0.95, rough: 0.25, metal, h: 0.3 + metal * 0.4 };
}

const PAINT = {
  mask: paintMask,
  earL: paintEar(false),
  earR: paintEar(true),
  cloth: paintCloth,
  plate0: paintPlate(0),
  plate1: paintPlate(1),
  plate2: paintPlate(2),
  plate3: paintPlate(3),
  hakama: paintHakama,
  cord: twisted(VERMILION_DEEP, VERMILION, 3, 14, 973, 0.62),
  brass: paintBrass,
  silk: paintSilk,
  rope: twisted([0.50, 0.38, 0.22], [0.93, 0.83, 0.62], 7, 3, 977, 0.86),
  lacquer: paintLacquer,
  glove: (u, v) => {
    const g = fbm2(u, v, 9, 3, 979);
    return { c: mix3([0.085, 0.08, 0.125], [0.225, 0.215, 0.30], g), ao: 0.92, rough: 0.6, h: g * 0.4 };
  },
  sole: twisted([0.36, 0.26, 0.15], [0.76, 0.62, 0.40], 12, 2, 983, 0.9),
  ivory: (u, v) => {
    const g = fbm2(u, v, 5, 3, 985);
    return { c: mix3(IVORY, IVORY_SHADE, g * 0.4), ao: 0.97, rough: 0.5, h: 0.5 };
  },
  tabi: (u, v) => {
    const g = fbm2(u, v, 9, 3, 987);
    return { c: mix3([0.12, 0.125, 0.205], [0.24, 0.25, 0.37], g * 0.7 + v * 0.2), ao: 0.95, rough: 0.82, h: 0.4 + g * 0.2 };
  },
  obi: paintObi,
  hair: paintHair,
  crest: paintCrest,
  wrap: twisted(VERMILION_DEEP, VERMILION, 0.0001, 8, 991, 0.7),
};

const { g, part, S, loft, hoop, ramp, onSection, skinRings, curve, ribbon, stud, buildFist, exportGlb } = shrineCostume({
  root: params.root, out: params.out ?? 'assets/showcase/duel/shrine_warden.glb',
  name: 'ShrineWarden', prefix: 'shrine_warden', rect: RECT, paint: PAINT,
});

// Row of overlapping lamellae between a top and a bottom curve (functions of s in 0..1).
function lamellae(name, { top, bot, n, weight, out, kinds = [0, 1, 2], thick = 0.0085, back = true, seed = 1, tilt = 0.13 }) {
  const K = 200;
  const len = (f) => {
    const a = [0];
    for (let i = 1; i <= K; i++) a.push(a[i - 1] + vlen(sub(f(i / K), f((i - 1) / K))));
    return a;
  };
  const La = len(top), Lb = len(bot);
  for (let k = 0; k < n; k++) {
    const want = ((k + 0.5) / n) * Lb[K];
    let i = 1;
    while (i < K && Lb[i] < want) i++;
    const s = (i - 1 + (want - Lb[i - 1]) / (Lb[i] - Lb[i - 1])) / K;
    const T = top(s), B = bot(s);
    const D = norm(sub(B, T));
    let R = sub(bot(Math.min(1, s + 0.01)), bot(Math.max(0, s - 0.01)));
    R = norm(sub(R, mul(D, dot(R, D))));
    let N = cross(D, R);
    if (dot(N, out(s)) < 0) {
      N = mul(N, -1);
      R = mul(R, -1);
    }
    const [ct, st] = [Math.cos(tilt), Math.sin(tilt)];
    [R, N] = [sub(mul(R, ct), mul(N, st)), add(mul(N, ct), mul(R, st))];
    const h = vlen(sub(B, T)), wb = ((Lb[K] / n) * 1.05) / 2, wt = ((La[K] / n) * 1.05) / 2;
    const ch = wb * 0.42;
    const poly = [[-wt, 0], [wt, 0], [wb, h - ch], [wb - ch, h], [-wb + ch, h], [-wb, h - ch]];
    const inner = offsetPoly(poly, -0.0055);
    const at = (p, d) => add(T, add(add(mul(R, p[0]), mul(D, p[1])), mul(N, d)));
    const uv = (p) => [clamp01(p[0] / (2 * wb) + 0.5), clamp01(1 - p[1] / h)];
    const kind = kinds[Math.floor(hash2(k, seed, 53) * kinds.length)];
    part(name, `plate${kind}`, weight, () => {
      g.polyN(inner.map((p) => at(p, thick)), N, 0, 1, inner.map(uv));
      for (let i = 0; i < 6; i++) {
        const j = (i + 1) % 6;
        const mid = add(mul(R, poly[i][0] + poly[j][0]), mul(D, poly[i][1] + poly[j][1] - h));
        g.polyN([at(poly[i], 0), at(poly[j], 0), at(inner[j], thick), at(inner[i], thick)], add(norm(mid), N), 0, 1, [uv(poly[i]), uv(poly[j]), uv(inner[j]), uv(inner[i])]);
      }
      if (back) g.polyN(poly.map((p) => at(p, 0)), mul(N, -1), 0, 1, poly.map(uv));
    }, true);
  }
}

function tassel(name, weight, p, len, r = 0.017) {
  stud(`${name}_bead`, 'brass', weight, p, [0, 0, 1], [[0, -0.020], [r * 0.8, -0.016], [r, -0.004], [r * 0.8, 0.008], [0, 0.012]], 10);
  part(`${name}_skirt`, 'cord', weight, () => g.lathe([[0, -0.020 - len], [r * 1.25, -0.020 - len], [r * 1.12, -0.024 - len * 0.45], [r * 0.7, -0.016], [0, -0.012]], 10, 0, { c: p, uv: [4, 0.4] }));
}

// ---------------------------------------------------------------------------------------------
// The warden. s = +1 is the character's left (+X), s = -1 the sword side.
// ---------------------------------------------------------------------------------------------

const waist = S(0.99, 0.176, 0.128, 0, 0, 2.6);
const chest = (z) => {
  const t = clamp01((z - 1.02) / 0.32);
  return S(z, lerp(0.166, 0.187, t), lerp(0.120, 0.131, Math.sin(t * Math.PI * 0.6)), 0, 0, 2.7);
};
const grow = (s, d) => ({ ...s, rx: s.rx + d, ry: s.ry + d });

function buildTorso() {
  part('hips', 'cloth', ramp('Pelvis', 'Spine', 0.98, 1.10), () => loft([S(0.728, 0.060, 0.052), S(0.752, 0.105, 0.086), S(0.82, 0.156, 0.112), S(0.92, 0.168, 0.120), waist, chest(1.12), chest(1.28), S(1.40, 0.172, 0.112), S(1.445, 0.105, 0.080)], 24));
  for (let r = 0; r < 4; r++) {
    const z0 = 1.352 - r * 0.074, z1 = z0 - 0.094;
    const row = r === 3 ? ramp('Pelvis', 'Spine', 1.00, 1.10) : 'Spine';
    lamellae('cuirass', {
      top: (s) => onSection(grow(chest(z0), 0.001), s * TAU), bot: (s) => onSection(grow(chest(z1), 0.013), s * TAU),
      n: 18, out: (s) => { const p = onSection(chest(z1), s * TAU); return [p[0], p[1], 0]; },
      weight: row, back: false, seed: 11 + r, kinds: r === 3 ? [3] : [0, 0, 1, 2],
    });
  }
  // Solid breastplate with rolled brass lips, shoulder straps and a dark throat.
  part('breastplate', 'lacquer', 'Spine', () => loft([S(1.322, 0.186, 0.130, 0, 0, 2.8), S(1.330, 0.196, 0.141, 0, 0, 2.8), S(1.372, 0.192, 0.139, 0, 0, 2.8), S(1.412, 0.170, 0.122, 0, 0, 2.7), S(1.420, 0.158, 0.110, 0, 0, 2.6)], 28));
  for (const s of [-1, 1]) {
    part('strap', 'lacquer', 'Spine', () => ribbon(curve([[s * 0.116, -0.126, 1.372], [s * 0.118, -0.095, 1.430], [s * 0.118, 0, 1.452], [s * 0.118, 0.095, 1.430], [s * 0.116, 0.126, 1.372]], 10), Array(11).fill(0.027), [0, 0, 1], 0.008));
    stud('strap_stud', 'brass', 'Spine', [s * 0.116, -0.134, 1.382], [0, -1, 0.35], [[0.015, -0.004], [0.015, 0.004], [0.009, 0.009], [0, 0.011]], 10);
  }
  part('throat', 'cloth', ramp('Spine', 'Head', 1.43, 1.50), () => loft([S(1.38, 0.10, 0.082), S(1.43, 0.092, 0.080), S(1.465, 0.074, 0.070), S(1.52, 0.066, 0.066)], 18));
  // Crossed ivory under-collar, left over right.
  for (const [s, y] of [[-1, 0], [1, -0.006]]) {
    part('collar', 'ivory', 'Spine', () => ribbon(curve([[s * 0.090, 0.012, 1.462], [s * 0.078, -0.062, 1.452], [s * 0.032, -0.106 + y, 1.428], [s * -0.012, -0.114 + y, 1.402]], 8), Array(9).fill(0.0165), [0, -1, 0.55], 0.006));
  }
  // Pulse medallion pinning the left shoulder cord.
  const mc = [0.062, -0.142, 1.366];
  stud('medallion_rim', 'brass', 'Spine', mc, [0.10, -1, 0.10], [[0.036, -0.012], [0.038, 0.004], [0.034, 0.010], [0.029, 0.007]], 20);
  part('medallion', 'crest', 'Spine', () => {
    const [A, B, N] = basisFromZ([0.10, -1, 0.10]);
    const ring = Array.from({ length: 20 }, (_, i) => [Math.cos((i / 20) * TAU), Math.sin((i / 20) * TAU)]);
    g.polyN(ring.map(([a, b]) => add(add(mc, mul(N, 0.0075)), add(mul(A, a * 0.031), mul(B, b * 0.031)))), N, 0, 1, ring.map(([a, b]) => [0.5 + a * 0.5, 0.5 + b * 0.5]));
  }, true);
  part('shoulder_cord', 'cord', ramp('Spine', 'Spine', 0, 1), () => g.tube(curve([[0.092, -0.146, 1.372], [0.150, -0.150, 1.392], [0.205, -0.128, 1.412], [0.255, -0.098, 1.420]], 8), 0.0075, 6, 0, { uv: [1, 6] }));

  // Butterfly knot between the shoulder blades.
  const kb = [0, 0.158, 1.335];
  for (const s of [-1, 1]) {
    part('agemaki_loop', 'cord', 'Spine', () => g.tube(curve([[0, 0.160, 1.335], [s * 0.040, 0.166, 1.366], [s * 0.082, 0.164, 1.362], [s * 0.092, 0.164, 1.330], [s * 0.066, 0.166, 1.305], [0, 0.162, 1.333]], 14), 0.0095, 6, 0, { uv: [1, 5] }));
    const drop = s > 0 ? 0.150 : 0.112;
    part('agemaki_tail', 'cord', 'Spine', () => g.tube(curve([[0, 0.164, 1.330], [s * 0.022, 0.172, 1.290], [s * 0.030, 0.168, 1.335 - drop]], 6), 0.0085, 6, 0, { uv: [1, 5] }));
    tassel('agemaki', 'Spine', [s * 0.030, 0.168, 1.330 - drop], 0.055, 0.015);
  }
  stud('agemaki_knot', 'cord', 'Spine', kb, [0, 1, 0], [[0.022, -0.006], [0.025, 0.010], [0.016, 0.020], [0, 0.022]], 10);
}

function buildWaist() {
  const wb = ramp('Pelvis', 'Spine', 1.0, 1.10);
  part('obi', 'obi', wb, () => loft([grow({ ...waist, z: 0.932 }, 0.002), grow({ ...waist, z: 0.939 }, 0.019), grow({ ...waist, z: 0.995 }, 0.023), grow({ ...waist, z: 1.052 }, 0.018), grow({ ...waist, z: 1.060 }, 0.002)], 32, { capA: false, capB: false }));
  // Shrine rope: two fat strands, thickest at the knot on the left hip.
  const rope = grow(waist, 0.030);
  const N = 60, seg = 8;
  const knotPhi = Math.PI * 1.245;
  part('rope', 'rope', 'Pelvis', () => {
    const at = (k) => {
      const phi = (k / N) * TAU;
      const p = onSection(rope, phi);
      return [p[0], p[1], 0.985 - 0.018 * Math.cos(phi - knotPhi)];
    };
    const ring = (k) => {
      const p = at(k), T = norm(sub(at(k + 1), at(k - 1)));
      const O = norm(cross(T, [0, 0, 1])), U = cross(O, T);
      const r = 0.0165 + 0.0065 * (0.5 + 0.5 * Math.cos((k / N) * TAU - knotPhi));
      return Array.from({ length: seg }, (_, i) => {
        const a = (i / seg) * TAU;
        const q = r * (0.80 + 0.34 * Math.abs(Math.cos(a - (k / N) * Math.PI * 15)));
        return add(p, add(mul(O, Math.cos(a) * q), mul(U, Math.sin(a) * q)));
      });
    };
    for (let k = 0; k < N; k++) {
      const A = ring(k), B = ring((k + 1) % N), c = mul(add(at(k), at(k + 1)), 0.5);
      for (let i = 0; i < seg; i++) {
        const j = (i + 1) % seg;
        const q = [A[i], A[j], B[j], B[i]];
        const m = mul(q.reduce((a, p) => add(a, p), [0, 0, 0]), 0.25);
        const u = ((k % 10) / 10), du = 0.1;
        g.polyN(q, sub(m, c), 0, 1, [[u, i / seg], [u, (i + 1) / seg], [u + du, (i + 1) / seg], [u + du, i / seg]]);
      }
    }
  }, true);
  const kp = add(onSection(rope, knotPhi), [0.006, -0.012, -0.018]);
  const kn = norm([kp[0], kp[1], 0]);
  part('rope_knot', 'rope', 'Pelvis', () => g.blob(kp, [0.034, 0.030, 0.036], 10, 7, 0, { uv: [1, 1] }), true);
  for (const [dx, len] of [[-0.018, 0.105], [0.026, 0.150]]) {
    const side = norm(cross([0, 0, 1], kn));
    const a = add(kp, add(mul(side, dx * 0.6), [0, 0, -0.015]));
    const end = add(a, add(mul(side, dx * 1.4), add(mul(kn, 0.030), [0, 0, -len])));
    const w = [['Pelvis', 0.35], ['ThighL', 0.65]];
    part('rope_tail', 'rope', w, () => g.tube(curve([a, add(mul(add(a, end), 0.5), mul(kn, 0.022)), end], 6), [0.012, 0.013, 0.0135, 0.0135, 0.014, 0.015, 0.018], 7, 0, { uv: [0.6, 6] }));
    stud('rope_whip', 'cord', w, add(end, [0, 0, 0.022]), sub(end, a), [[0.012, -0.010], [0.0175, -0.007], [0.0175, 0.007], [0.012, 0.010]], 9);
  }
  // Folded paper streamers.
  const shide = (phi, z, k, w) => {
    const p = onSection(grow(waist, 0.058), phi);
    const O = norm([p[0] / (waist.rx * waist.rx), p[1] / (waist.ry * waist.ry), 0]);
    const R = cross([0, 0, 1], O);
    const step = [[-0.6, 0, 0], [0.35, 0.95, 1], [-0.62, 0.62, 0], [0.30, 1.28, 1]];
    for (let i = 0; i < 4; i++) {
      const x = (step[i][0] * 0.026 - 0.004) * k, y = -i * 0.040 * k;
      const wd = 0.040 * k, ht = 0.052 * k, sh = 0.013 * k;
      const lift = i % 2 ? 0.006 : 0.001;
      const o = add([p[0], p[1], z], mul(O, lift + i * 0.0035));
      part('shide', 'ivory', w, () => g.prism([[x, y], [x + wd, y - sh], [x + wd, y - sh - ht], [x, y - ht]], o, R, [0, 0, 1], O, -0.0016, 0.0016));
    }
  };
  shide(Math.PI * 1.115, 0.975, 1.0, [['Pelvis', 0.35], ['ThighL', 0.65]]);
  shide(Math.PI * 1.40, 0.968, 0.86, [['Pelvis', 0.35], ['ThighL', 0.65]]);
  shide(Math.PI * 0.24, 0.980, 0.86, [['Pelvis', 0.35], ['ThighR', 0.65]]);

  // Hanging skirt plates: a pair in front, one on each side, a pair behind.
  const panels = [
    ['ThighR', 0.785, 0.988, 4], ['ThighL', 1.012, 1.215, 4], ['ThighR', 0.42, 0.755, 5], ['ThighL', 1.245, 1.58, 5], ['ThighR', 0.06, 0.33, 4], ['ThighL', 1.67, 1.94, 4],
  ];
  for (const [i, [thigh, a, b, n]] of panels.entries()) {
    for (let r = 0; r < 3; r++) {
      const z0 = 0.952 - r * 0.072, z1 = z0 - 0.090;
      // Plates ride the thigh so a long stride cannot swallow them.
      const f = [0.42, 0.70, 0.90][r];
      const spread = 1 + r * 0.02;
      const mid = (a + b) / 2;
      const phi = (s, k) => Math.PI * (mid + (lerp(a, b, s) - mid) * k);
      lamellae('kusazuri', {
        top: (s) => onSection(grow({ ...waist, z: z0 }, 0.004 + r * 0.016), phi(s, spread)),
        bot: (s) => onSection(grow({ ...waist, z: z1 }, 0.022 + r * 0.016), phi(s, spread + 0.03)),
        n, out: (s) => { const p = onSection(waist, phi(s, 1)); return [p[0], p[1], 0]; },
        weight: [['Pelvis', 1 - f], [thigh, f]], seed: 40 + i * 5 + r, kinds: r === 2 ? [3] : [0, 0, 1, 2],
      });
    }
  }
}

function buildLeg(s) {
  const [T, H, F] = s > 0 ? ['ThighL', 'ShinL', 'FootL'] : ['ThighR', 'ShinR', 'FootR'];
  const x = s * 0.11;
  // Full trousers gathered under the knee, bias outward so the inner thighs never meet.
  const knee = ramp(H, T, 0.385, 0.53);
  part('hakama', 'hakama', (p) => (p[2] > 0.80 ? ramp(T, 'Pelvis', 0.80, 0.93)(p) : knee(p)), () => loft([
    S(0.346, 0.048, 0.050, x, 0.004, 2.2), S(0.356, 0.070, 0.072, x, 0.004, 2.2), S(0.384, 0.104, 0.106, x + s * 0.010, 0.004, 2.2), S(0.438, 0.121, 0.130, x + s * 0.021, 0.002, 2.2),
    S(0.53, 0.124, 0.138, x + s * 0.024, 0, 2.2), S(0.65, 0.108, 0.126, x + s * 0.010, 0, 2.2), S(0.76, 0.094, 0.110, x + s * 0.001, 0, 2.3), S(0.90, 0.080, 0.100, x - s * 0.012, 0, 2.3),
  ], 28, { mod: (p, phi, j, q) => {
    const k = j === 0 ? 0 : [0, 0.05, 0.085, 0.075, 0.055, 0.04, 0.03, 0.0][j] * (i14(phi));
    return [q.cx + (p[0] - q.cx) * (1 - k), q.cy + (p[1] - q.cy) * (1 - k), p[2]];
  } }));
  // Calf wrap, splinted shin guard and its ties.
  part('calf', 'tabi', ramp(F, H, 0.075, 0.115), () => loft([S(0.070, 0.044, 0.050, x, 0.010), S(0.110, 0.045, 0.052, x, 0.010), S(0.19, 0.053, 0.060, x, 0.012), S(0.29, 0.058, 0.066, x, 0.012), S(0.375, 0.052, 0.058, x, 0.006)], 16));
  part('shin_guard', 'lacquer', H, () => {
    const secs = [S(0.108, 0.054, 0.062, x, 0.008, 2.1), S(0.20, 0.061, 0.070, x, 0.009, 2.1), S(0.30, 0.067, 0.078, x, 0.009, 2.1), S(0.362, 0.066, 0.082, x, 0.006, 2.1), S(0.392, 0.050, 0.080, x, 0.000, 2.1)];
    const M = 12;
    const grid = (d) => secs.map((q, j) => Array.from({ length: M + 1 }, (_, i) => {
      const t = i / M, phi = Math.PI * lerp(0.48, 1.52, t);
      const ridge = 0.012 * Math.exp(-(((t - 0.5) / 0.09) ** 2));
      const p = onSection(grow(q, d), phi);
      return [p[0], p[1] - ridge, p[2] + (j === secs.length - 1 ? -0.020 * Math.pow(Math.abs(t - 0.5) * 2, 2) : 0)];
    }));
    const O = grid(0.006), I = grid(-0.002), J = secs.length - 1;
    const uv = (i, j) => [i / M, j / J];
    for (let j = 0; j < J; j++) {
      for (let i = 0; i < M; i++) {
        const c = [x, 0.01, (secs[j].z + secs[j + 1].z) / 2];
        const q = (G) => [G[j][i], G[j][i + 1], G[j + 1][i + 1], G[j + 1][i]];
        const hint = sub(mul(add(O[j][i], O[j + 1][i + 1]), 0.5), c);
        const uvs = [uv(i, j), uv(i + 1, j), uv(i + 1, j + 1), uv(i, j + 1)];
        g.polyN(q(O), hint, 0, 1, uvs);
        g.polyN(q(I), mul(hint, -1), 0, 1, uvs);
      }
    }
    for (let i = 0; i < M; i++) {
      for (const [j, d] of [[0, -1], [J, 1]]) g.polyN([O[j][i], O[j][i + 1], I[j][i + 1], I[j][i]], [0, 0, d], 0, 1, [uv(i, j), uv(i + 1, j), [(i + 1) / M, j ? 0.97 : 0.03], [i / M, j ? 0.97 : 0.03]]);
    }
    for (let j = 0; j < J; j++) {
      for (const i of [0, M]) g.polyN([O[j][i], O[j + 1][i], I[j + 1][i], I[j][i]], [0, 1, 0], 0, 1, [uv(i, j), uv(i, j + 1), [i ? 0.97 : 0.03, (j + 1) / J], [i ? 0.97 : 0.03, j / J]]);
    }
  }, true);
  stud('knee_stud', 'brass', H, [x, -0.099, 0.345], [0, -1, 0.05], [[0.017, -0.006], [0.017, 0.003], [0.010, 0.009], [0, 0.011]], 10);
  hoop('shin_tie_hi', 'cord', H, S(0, 0.0735, 0.0835, x, -0.004, 2.1), 0.286, 0.306, 0.005, 18);
  hoop('shin_tie_lo', 'cord', H, S(0, 0.0645, 0.0755, x, -0.003, 2.1), 0.164, 0.182, 0.005, 18);

  // Split-toe foot on a straw sandal. The sole stays inside the explorer's 0.136 x 0.262 m sole.
  const outline = (k, y0 = 0) => [[-0.050, 0.060], [-0.030, 0.0715], [0.030, 0.0715], [0.050, 0.060], [0.056, 0.0], [0.063, -0.080], [0.064, -0.140], [0.048, -0.178], [0.020, -0.1875], [-0.020, -0.1875], [-0.048, -0.178], [-0.062, -0.140], [-0.060, -0.080], [-0.054, 0.0]].map(([a, b]) => [x + a * k, -0.058 + (b + 0.058) * k + y0]);
  part('sandal', 'sole', F, () => {
    const R = (z, k) => outline(k).map(([a, b]) => [a, b, z]).reverse();
    skinRings([R(0, 0.97), R(0.007, 1.0), R(0.022, 1.0), R(0.028, 0.96)]);
  });
  part('foot', 'tabi', ramp(F, H, 0.085, 0.125), () => loft([S(0.026, 0.050, 0.108, x, -0.050, 2.6), S(0.046, 0.054, 0.112, x, -0.050, 2.5), S(0.070, 0.050, 0.094, x, -0.036, 2.3), S(0.095, 0.046, 0.066, x, -0.012, 2.2), S(0.125, 0.044, 0.053, x, 0.006, 2.1)], 18));
  for (const [dx, r, y] of [[-s * 0.024, 0.0255, -0.146], [s * 0.021, 0.0300, -0.138]]) {
    part('toe', 'tabi', F, () => g.blob([x + dx, y, 0.046], [r, 0.036, 0.024], 10, 6), true);
  }
  for (const d of [-1, 1]) {
    part('thong', 'cord', F, () => g.tube(curve([[x - s * 0.002, -0.146, 0.062], [x + d * 0.026, -0.100, 0.078], [x + d * 0.050, -0.046, 0.066], [x + d * 0.058, 0.004, 0.034]], 7), 0.0068, 6, 0, { uv: [1, 6] }));
  }
  hoop('ankle_tie', 'cord', ramp(F, H, 0.085, 0.125), S(0, 0.047, 0.056, x, 0.004, 2.1), 0.092, 0.112, 0.006, 16);
}

// 14-fold pleat profile, 0 on the crest and 1 in the crease.
function i14(phi) {
  return 0.5 + 0.5 * Math.cos(phi * 14);
}

// Soft sleeve folds, flattened where a tie grips the cloth.
function gather(p, phi, j, q) {
  const k = 0.055 * Math.max(0, (q.rx - 0.055) / 0.015) * Math.sin(phi * 7 + q.z * 9);
  return [q.cx + (p[0] - q.cx) * (1 + k), q.cy + (p[1] - q.cy) * (1 + k), p[2]];
}

function buildArms() {
  // Shield side: a broad hanging shoulder guard and a splinted sleeve.
  const elbowL = ramp('ForearmL', 'ArmL', 1.045, 1.115);
  part('sleeve_l', 'cloth', elbowL, () => loft([S(1.025, 0.043, 0.046, 0.263, -0.004), S(1.05, 0.055, 0.058, 0.263, -0.002), S(1.09, 0.068, 0.073, 0.264), S(1.15, 0.070, 0.075, 0.263), S(1.215, 0.055, 0.059, 0.261), S(1.24, 0.055, 0.059, 0.260), S(1.29, 0.066, 0.072, 0.257), S(1.36, 0.066, 0.074, 0.250), S(1.41, 0.056, 0.064, 0.238), S(1.440, 0.038, 0.044, 0.226), S(1.452, 0.014, 0.018, 0.218)], 20, { mod: gather }));
  hoop('sleeve_tie_l', 'cord', 'ArmL', S(0, 0.056, 0.060, 0.2605, 0, 2.4), 1.217, 1.237, 0.005, 18);
  // The shoulder guard trails the arm a little, as if hung from the strap.
  const hung = [['ArmL', 0.8], ['Spine', 0.2]];
  const sode = (z, d, hw) => (s) => {
    const t = s * 2 - 1;
    return [0.284 + d + 0.062 * (1 - t * t), -hw * t, z];
  };
  for (let r = 0; r < 4; r++) {
    const z0 = 1.408 - r * 0.074;
    lamellae('sode', { top: sode(z0, 0.003 + r * 0.009, 0.124 + r * 0.005), bot: sode(z0 - 0.094, 0.017 + r * 0.009, 0.130 + r * 0.005), n: 6, out: (s) => [1, (0.5 - s) * 1.6, 0], weight: hung, seed: 80 + r, kinds: r === 3 ? [3] : [0, 0, 1, 2], thick: 0.0095 });
  }
  // Its crown plate curls over the shoulder, with a brass lip.
  part('sode_crown', 'lacquer', hung, () => {
    const M = 10;
    const prof = [[0.357, 1.390], [0.351, 1.428], [0.322, 1.460], [0.268, 1.474]];
    const G = (d) => prof.map(([px, pz], j) => Array.from({ length: M + 1 }, (_, i) => {
      const t = (i / M) * 2 - 1;
      const nx = [1, 0.9, 0.6, 0.25][j], nz = [0, 0.4, 0.8, 0.97][j];
      return [px - 0.062 * t * t * (1 - j * 0.28) + nx * d, -0.134 * (1 - j * 0.06) * t, pz - 0.016 * t * t * (j / 3) + nz * d];
    }));
    const O = G(0.006), I = G(-0.003), J = 3;
    const uv = (i, j) => [i / M, j / J];
    const face = (p, hint, u) => g.polyN(p, hint, 0, 1, u);
    for (let j = 0; j < J; j++) {
      for (let i = 0; i < M; i++) {
        const u = [uv(i, j), uv(i + 1, j), uv(i + 1, j + 1), uv(i, j + 1)];
        const q = (K) => [K[j][i], K[j][i + 1], K[j + 1][i + 1], K[j + 1][i]];
        face(q(O), [1, 0, 0.8], u);
        face(q(I), [-1, 0, -0.8], u);
      }
      for (const [i, d] of [[0, 1], [M, -1]]) face([O[j][i], O[j + 1][i], I[j + 1][i], I[j][i]], [0, d, 0], [uv(i, j), uv(i, j + 1), [Math.abs(i / M - 0.03), (j + 1) / J], [Math.abs(i / M - 0.03), j / J]]);
    }
    for (let i = 0; i < M; i++) {
      face([O[0][i], O[0][i + 1], I[0][i + 1], I[0][i]], [0, 0, -1], [uv(i, 0), uv(i + 1, 0), [(i + 1) / M, 0.04], [i / M, 0.04]]);
      face([O[J][i], O[J][i + 1], I[J][i + 1], I[J][i]], [-1, 0, 0.3], [uv(i, J), uv(i + 1, J), [(i + 1) / M, 0.96], [i / M, 0.96]]);
    }
  }, true);
  for (const y of [-0.072, 0.072]) stud('sode_stud', 'brass', hung, [0.340, y, 1.424], [1, 0, 0.45], [[0.013, -0.002], [0.013, 0.005], [0.007, 0.010], [0, 0.011]], 10);

  part('bracer_l', 'lacquer', 'ForearmL', () => loft([S(0.868, 0.037, 0.040, 0.264, -0.012), S(0.874, 0.044, 0.047, 0.264, -0.012), S(0.96, 0.049, 0.053, 0.264, -0.009), S(1.035, 0.055, 0.060, 0.264, -0.006), S(1.044, 0.046, 0.050, 0.264, -0.006)], 16));
  for (const a of [-0.62, 0, 0.62]) {
    const d = [Math.cos(a), Math.sin(a), 0];
    part('splint_l', 'plate0', 'ForearmL', () => g.beam([0.264 + d[0] * 0.047, -0.011 + d[1] * 0.050, 0.892], [0.264 + d[0] * 0.054, -0.007 + d[1] * 0.057, 1.018], 0.0105, 0.0065, 0.003, 0, 1, d));
  }
  hoop('bracer_tie_l', 'cord', 'ForearmL', S(0, 0.056, 0.060, 0.264, -0.009, 2.4), 0.944, 0.962, 0.004, 16);
  buildFist(1, 'ForearmL');

  // Sword side: small stacked cap, gathered sleeve and a bound forearm, so the cut stays free.
  const elbowR = ramp('ForearmR', 'ArmR', 1.045, 1.115);
  part('sleeve_r', 'cloth', elbowR, () => loft([S(1.030, 0.040, 0.043, -0.264, -0.004), S(1.040, 0.050, 0.054, -0.264, -0.004), S(1.075, 0.066, 0.071, -0.264, -0.002), S(1.13, 0.073, 0.078, -0.263), S(1.19, 0.070, 0.075, -0.262), S(1.245, 0.054, 0.058, -0.260), S(1.268, 0.054, 0.058, -0.259), S(1.32, 0.060, 0.066, -0.254), S(1.40, 0.050, 0.056, -0.240), S(1.43, 0.030, 0.040, -0.225)], 20, { mod: gather }));
  hoop('sleeve_tie_r', 'cord', 'ArmR', S(0, 0.055, 0.059, -0.2595, 0, 2.4), 1.247, 1.265, 0.005, 18);
  for (const [i, [z, r, d]] of [[1.300, 0.079, 0.052], [1.338, 0.082, 0.052], [1.372, 0.080, 0.080]].entries()) {
    const cx = -0.262 + i * 0.004;
    const secs = i < 2
      ? [S(z, r - 0.012, r - 0.004, cx, 0, 2.3), S(z + 0.004, r, r + 0.010, cx, 0, 2.3), S(z + d, r - 0.010, r, cx, 0, 2.3), S(z + d + 0.006, r - 0.020, r - 0.010, cx, 0, 2.3)]
      : [S(z, r - 0.012, r - 0.004, cx, 0, 2.3), S(z + 0.004, r, r + 0.010, cx, 0, 2.3), S(z + 0.038, r - 0.008, r, cx + 0.002, 0, 2.3), S(z + 0.066, r - 0.032, r - 0.024, cx + 0.008, 0, 2.2), S(z + 0.078, 0.016, 0.018, cx + 0.012, 0, 2)];
    part('cap_r', 'lacquer', 'ArmR', () => loft(secs, 18));
  }
  stud('cap_stud', 'brass', 'ArmR', [-0.327, 0, 1.402], [-1, 0, 0.5], [[0.013, -0.004], [0.013, 0.005], [0.007, 0.010], [0, 0.011]], 10);
  part('wrap_r', 'wrap', 'ForearmR', () => {
    const secs = [];
    const B = 8;
    for (let i = 0; i < B; i++) {
      const z = 0.872 + i * 0.0205, r = lerp(0.036, 0.048, i / (B - 1));
      secs.push(S(z, r, r + 0.003, -0.264, -0.010), S(z + 0.004, r + 0.0045, r + 0.0075, -0.264, -0.010), S(z + 0.0165, r + 0.0045, r + 0.0075, -0.264, -0.010));
    }
    secs.push(S(1.040, 0.046, 0.049, -0.264, -0.008));
    loft(secs, 16, { mod: (p, phi) => [p[0], p[1], p[2] + 0.010 * Math.cos(phi - 0.7)] });
  });
  // Loose end of the binding.
  part('wrap_tail', 'silk', 'ForearmR', () => ribbon(curve([[-0.312, -0.004, 0.985], [-0.330, 0.012, 0.965], [-0.336, 0.030, 0.925], [-0.330, 0.040, 0.880]], 6), [0.010, 0.012, 0.013, 0.014, 0.015, 0.016, 0.016], [-1, 0.3, 0], 0.003, 0.010));
  buildFist(-1, 'ForearmR');
}

// Mask half width from chin (v = 0) to crown (v = 1), and the cheek ruff that flares only at the
// outline so the face plane itself stays smooth.
const MASK_W = [[0, 0.034], [0.08, 0.055], [0.18, 0.078], [0.29, 0.099], [0.40, 0.115], [0.50, 0.124], [0.60, 0.127], [0.72, 0.125], [0.86, 0.114], [0.95, 0.094], [1, 0.074]];
const MASK_RUFF = [[0, 0], [0.22, 0], [0.34, 0.014], [0.43, 0.034], [0.50, 0.012], [0.58, 0], [1, 0]];
const MASK_SNOUT = [[0, 0.30], [0.08, 0.62], [0.17, 0.92], [0.25, 1.0], [0.31, 0.90], [0.40, 0.58], [0.50, 0.30], [0.60, 0.11], [0.72, 0.02], [1, 0]];
const track = (keys, v) => {
  let i = 0;
  while (i < keys.length - 2 && v > keys[i + 1][0]) i++;
  const [a, x] = keys[i], [b, y] = keys[i + 1];
  return lerp(x, y, clamp01((v - a) / (b - a)));
};

function maskPoint(t, v, inset = 0) {
  const w = track(MASK_W, v) + track(MASK_RUFF, v) * smoothstep(0.74, 1, Math.abs(t)) - inset;
  const th = t * 1.40;
  const x = (w * Math.sin(th)) / Math.sin(1.40);
  const z = lerp(1.472, 1.748, v) + 0.022 * v * v * Math.cos(th) - 0.004 * inset;
  const depth = lerp(0.098, 0.134, smoothstep(0, 0.45, v)) - 0.020 * smoothstep(0.75, 1, v);
  let y = -depth * Math.cos(th) + 0.004;
  // Wedge muzzle with a flat bridge.
  const hw = lerp(0.036, 0.060, clamp01((v - 0.15) / 0.5));
  y -= 0.088 * track(MASK_SNOUT, v) * smoothstep(1.0, 0.28, Math.abs(x) / hw);
  // Brow shelf over sunken eyes, and a lifted cheekbone.
  const ex = (Math.abs(x) - 0.060) / 0.038, ez = (z - 1.640 - (Math.abs(x) - 0.060) * 0.4) / 0.017;
  y += 0.0105 * Math.exp(-ex * ex - ez * ez);
  const bz = (z - 1.676 - (Math.abs(x) - 0.060) * 0.45) / 0.012;
  y -= 0.0085 * Math.exp(-ex * ex * 0.7 - bz * bz);
  const kx = (Math.abs(x) - 0.088) / 0.030, kz = (z - 1.598) / 0.018;
  y -= 0.006 * Math.exp(-kx * kx - kz * kz);
  return [x, y + inset * 1.1, z];
}

function buildMask() {
  const uvOf = (p) => [clamp01((p[0] + MX) / (2 * MX)), clamp01((p[2] - MZ0) / (MZ1 - MZ0))];
  const ts = Array.from({ length: 29 }, (_, i) => {
    const k = i / 14 - 1;
    return Math.sign(k) * Math.pow(Math.abs(k), 1.25);
  });
  const vs = [0, 0.04, 0.08, 0.13, 0.18, 0.22, 0.25, 0.28, 0.31, 0.36, 0.40, 0.43, 0.46, 0.50, 0.54, 0.58, 0.61, 0.64, 0.67, 0.70, 0.74, 0.79, 0.86, 0.93, 1];
  part('mask', 'mask', 'Head', () => {
    const P = vs.map((v) => ts.map((t) => maskPoint(t, v)));
    for (let j = 0; j + 1 < vs.length; j++) {
      for (let i = 0; i + 1 < ts.length; i++) {
        const q = [P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]];
        g.addQuad(...q, ...q.map(uvOf));
      }
    }
  }, true);
  // Rolled brass lip around the whole outline, closing the mask onto the hood.
  const loop = [
    ...ts.map((t) => [t, 0]), ...vs.slice(1).map((v) => [1, v]),
    ...ts.slice(0, -1).reverse().map((t) => [t, 1]), ...vs.slice(1, -1).reverse().map((v) => [-1, v]),
  ];
  part('mask_lip', 'brass', 'Head', () => {
    const rim = loop.map(([t, v]) => maskPoint(t, v));
    const c = [0, 0.02, 1.61];
    const off = (p, o, y) => { const d = norm([p[0], 0, p[2] - c[2]]); return add(p, [d[0] * o, y, d[2] * o]); };
    const rows = [rim.map((p) => off(p, -0.0015, -0.001)), rim.map((p) => off(p, 0.0045, 0.001)), rim.map((p) => off(p, 0.0045, 0.009)), rim.map((p) => off(p, -0.012, 0.014))];
    for (let j = 0; j < 3; j++) {
      for (let i = 0; i < rim.length; i++) {
        const k = (i + 1) % rim.length;
        const u0 = (i % 8) / 8, u1 = u0 + 0.125;
        const q = [rows[j][k], rows[j][i], rows[j + 1][i], rows[j + 1][k]];
        g.addQuad(...q, [u1, j / 3], [u0, j / 3], [u0, (j + 1) / 3], [u1, (j + 1) / 3]);
      }
    }
  }, true);

  // Tall ears. The left one is torn and ringed, the right one dipped in vermilion.
  for (const s of [-1, 1]) {
    const base = [s * 0.074, -0.026, 1.704], tip = [s * 0.123, -0.030, 1.932];
    const A = norm(sub(tip, base));
    const F = norm(sub([s * 0.20, -1, 0.05], mul(A, dot([s * 0.20, -1, 0.05], A))));
    const R = cross(F, A);
    const L = vlen(sub(tip, base));
    const side = [0, 0.12, 0.26, 0.40, 0.48, 0.55, 0.62, 0.74, 0.88, 1];
    const half = (t) => 0.049 * Math.pow(1 - t, 0.80) * (1 + 0.55 * t);
    const ring = (t) => {
      const w = half(t) + 0.0012, d = 0.023 * (1 - t * 0.72);
      // R points toward -X when facing the viewer; the outer edge of the left ear is at -R.
      const torn = s > 0 && Math.abs(t - 0.55) < 0.04 ? 0.52 : 1;
      const c = add(add(base, mul(A, t * L)), add(mul(F, 0.012 * Math.sin(t * Math.PI)), [s * 0.010 * Math.sin(t * Math.PI), 0, 0]));
      const P = (a, b) => add(c, add(mul(R, a), mul(F, b)));
      const wo = s > 0 ? [w * torn, w] : [w, w];
      const [neg, pos] = wo;
      return [P(-neg, 0), P(-neg * 0.66, d), P(0, d * 0.10), P(pos * 0.66, d), P(pos, 0), P(pos * 0.55, -d * 0.9), P(-neg * 0.55, -d * 0.9)];
    };
    const rings = side.map(ring);
    const us = [0.0, 0.19, 0.5, 0.81, 1.0];
    const face = (name, region, idx, uvs) => part(name, region, 'Head', () => {
      for (let j = 0; j + 1 < side.length; j++) {
        for (let q = 0; q + 1 < idx.length; q++) {
          const [a, b] = [idx[q], idx[q + 1]];
          const c = mul(add(rings[j][2], rings[j + 1][5]), 0.5);
          const pts = [rings[j][a], rings[j][b], rings[j + 1][b], rings[j + 1][a]];
          const uv = [[uvs[q], side[j]], [uvs[q + 1], side[j]], [uvs[q + 1], side[j + 1]], [uvs[q], side[j + 1]]];
          const hint = region === 'ivory' ? sub(mul(add(pts[0], pts[2]), 0.5), add(c, mul(F, 0.01))) : F;
          g.polyN(pts, hint, 0, 1, uv);
        }
      }
    }, true);
    face('ear_front', s > 0 ? 'earL' : 'earR', [0, 1, 2, 3, 4], us);
    face('ear_back', 'ivory', [4, 5, 6, 0], [0.1, 0.35, 0.65, 0.9]);
    if (s > 0) {
      const at = add(rings[3][0], mul(A, -0.004));
      const o = [...Array(15)].map((_, i) => add(at, add(mul(norm(sub(rings[3][0], rings[3][2])), Math.cos((i / 14) * TAU) * 0.0125 + 0.003), mul(A, Math.sin((i / 14) * TAU) * 0.0125 - 0.008))));
      part('ear_ring', 'brass', 'Head', () => g.tube(o, 0.0032, 6, 0, { capStart: false, capEnd: false }));
    }
  }
}

const HEAD_SCALE = 1.07;

function buildHead() {
  const v0 = g.pos.length;
  buildMask();
  const hood = [S(1.452, 0.070, 0.078, 0, 0.016, 2.2), S(1.475, 0.098, 0.100, 0, 0.022, 2.2), S(1.530, 0.120, 0.122, 0, 0.028, 2.3), S(1.610, 0.128, 0.130, 0, 0.030, 2.3), S(1.680, 0.121, 0.126, 0, 0.028, 2.3), S(1.735, 0.096, 0.104, 0, 0.026, 2.2), S(1.768, 0.056, 0.064, 0, 0.026, 2.1), S(1.778, 0.014, 0.018, 0, 0.026, 2.0)];
  part('hood', 'cloth', ramp('Spine', 'Head', 1.44, 1.475), () => loft(hood, 22));
  // Neck guard hanging from a brass band, open at the face.
  const arcAt = (z, d, a) => (s) => onSection(S(z, 0.131 + d, 0.133 + d, 0, 0.030, 2.2), Math.PI * lerp(-a, a, s));
  part('guard_band', 'brass', 'Head', () => ribbon(Array.from({ length: 21 }, (_, i) => arcAt(1.622, 0.004, 0.60)(i / 20)), Array(21).fill(0.011), [0, 1, 0], 0.004));
  for (let r = 0; r < 2; r++) {
    const z0 = 1.616 - r * 0.064;
    lamellae('shikoro', { top: arcAt(z0, 0.004 + r * 0.016, 0.60), bot: arcAt(z0 - 0.082, 0.026 + r * 0.020, 0.60 - r * 0.02), n: 9, out: (s) => { const p = arcAt(z0, 0, 0.6)(s); return [p[0], p[1] - 0.03, 0]; }, weight: 'Head', seed: 120 + r, kinds: r ? [3] : [0, 0, 1, 2], thick: 0.0075 });
  }

  // High tail of hair bound in vermilion cord.
  const root = [0, 0.070, 1.760];
  const tail = curve([root, [0, 0.104, 1.822], [0.004, 0.166, 1.838], [0.012, 0.226, 1.786], [0.022, 0.262, 1.690], [0.034, 0.274, 1.580], [0.040, 0.258, 1.478]], 14);
  part('hair', 'hair', 'Head', () => g.tube(tail, tail.map((_, k) => [0.022, 0.023, 0.027, 0.032, 0.036, 0.039, 0.041, 0.041, 0.040, 0.037, 0.033, 0.027, 0.020, 0.012, 0.002][k]), 9, 0, { uv: [1, 2.6] }));
  const lock = curve([[-0.004, 0.170, 1.822], [-0.022, 0.226, 1.762], [-0.040, 0.248, 1.668], [-0.044, 0.236, 1.588]], 8);
  part('hair_lock', 'hair', 'Head', () => g.tube(lock, [0.018, 0.021, 0.022, 0.022, 0.020, 0.017, 0.013, 0.008, 0.0015], 7, 0, { uv: [1, 2.6] }));
  const dir = norm(sub(tail[2], tail[0]));
  for (let i = 0; i < 3; i++) stud('hair_bind', 'cord', 'Head', add(root, mul(dir, 0.016 + i * 0.013)), dir, [[0.018, -0.008], [0.0285, -0.005], [0.0285, 0.005], [0.018, 0.008]], 12);

  // The binding's loose ribbons sweep to the warden's left; the right one is cut short.
  const drift = (p) => {
    const t = smoothstep(1.62, 1.46, p[2]) * 0.35;
    return [['Head', 1 - t], ['Spine', t]];
  };
  const long = curve([[0.006, 0.098, 1.806], [0.058, 0.136, 1.836], [0.124, 0.172, 1.800], [0.170, 0.196, 1.712], [0.182, 0.214, 1.606], [0.212, 0.220, 1.508]], 15);
  part('ribbon_long', 'silk', drift, () => ribbon(long, long.map((_, k) => lerp(0.012, 0.030, clamp01(k / 7))), [0.35, 0.55, 0.65], 0.0035, 0.024));
  const short = curve([[-0.006, 0.098, 1.806], [-0.052, 0.140, 1.822], [-0.104, 0.174, 1.768], [-0.126, 0.194, 1.690], [-0.146, 0.196, 1.628]], 11);
  part('ribbon_short', 'silk', 'Head', () => ribbon(short, short.map((_, k) => lerp(0.012, 0.026, clamp01(k / 5))), [-0.35, 0.55, 0.65], 0.0035, 0.020));

  // Mask cords, knotted at the temples and hanging in front of the shoulders.
  for (const [s, zEnd] of [[1, 1.318], [-1, 1.392]]) {
    const w = ramp('Spine', 'Head', 1.40, 1.56);
    part('mask_cord', 'cord', w, () => g.tube(curve([[s * 0.128, -0.026, 1.622], [s * 0.150, -0.060, 1.572], [s * 0.153, -0.104, 1.500], [s * 0.146, -0.144, 1.430], [s * 0.142, -0.160, zEnd]], 11), 0.0078, 6, 0, { uv: [1, 6] }));
    stud('cord_knot', 'cord', 'Head', [s * 0.132, -0.034, 1.614], [s, -0.5, 0], [[0, -0.012], [0.014, -0.006], [0.016, 0.004], [0.009, 0.012], [0, 0.013]], 10);
    tassel('mask', w([0, 0, zEnd]), [s * 0.142, -0.161, zEnd - 0.004], 0.070, 0.0165);
  }
  // Slightly oversized head, scaled about the neck joint, so the mask reads at thumbnail size.
  for (let i = v0; i < g.pos.length; i += 3) {
    g.pos[i] *= HEAD_SCALE;
    g.pos[i + 1] *= HEAD_SCALE;
    g.pos[i + 2] = 1.46 + (g.pos[i + 2] - 1.46) * HEAD_SCALE;
  }
}

buildTorso();
buildWaist();
for (const s of [-1, 1]) buildLeg(s);
buildArms();
buildHead();

return await exportGlb();
