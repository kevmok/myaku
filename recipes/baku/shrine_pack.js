// Baku recipe: assets/showcase/stylized/shrine_<asset>.glb (Slice 10 ink-outlined sky-shrine pack).
// One run cooks one asset: params.asset is one of torii, banner, brazier, peak.
// Bold, chunky silhouettes with clean planar faces so Sota3D's hybrid ink outlines read crisply.
// Blender is Z-up with the front facing -Y; export_yup turns that into glTF Y-up facing +Z.

import {
  A, Geo, TAU, add, atlasMaterial, atlasRect, basisFromZ, brushedFn, cell2, clamp01, cross,
  exportAsset, fbm2, hash2, lacquerFn, lerp, mix3, mul, norm, paintMaterial, smoothstep,
} from './cozy_kit.js';
import { resetEmptyScene } from './pbr_tex.js';

const ASSET = typeof params !== 'undefined' && params?.asset ? params.asset : 'torii';
const OUT = typeof params !== 'undefined' && params?.out ? params.out : `assets/showcase/stylized/shrine_${ASSET}.glb`;

const vermilion = () => paintMaterial('shrine_vermilion', 64, 64,
  lacquerFn({ base: [0.8, 0.13, 0.06], rough: 0.3, seed: 401, wear: 0.1, wearColor: [0.46, 0.08, 0.05] }), { bump: 1.2, coat: 0.4, coatRough: 0.16 });
const charcoal = () => paintMaterial('shrine_charcoal', 48, 48,
  lacquerFn({ base: [0.055, 0.05, 0.055], rough: 0.32, seed: 403 }), { bump: 1.0, coat: 0.5, coatRough: 0.12 });
const gold = (name = 'shrine_gold') => paintMaterial(name, 48, 48,
  brushedFn({ base: [1.0, 0.72, 0.3], rough: 0.26, seed: 405 }), { bump: 1.0 });

function granite(name, base, seed) {
  return paintMaterial(name, 64, 64, (u, v) => {
    const g = fbm2(u, v, 5, 4, seed);
    const fleck = smoothstep(0.66, 0.8, fbm2(u, v, 24, 2, seed + 3));
    const dark = smoothstep(0.7, 0.82, fbm2(u, v, 20, 2, seed + 7));
    const c = mul(base, 0.84 + g * 0.24 + fleck * 0.1 - dark * 0.22);
    return { c, ao: 0.88 + g * 0.12, rough: 0.72 + g * 0.12, h: g * 0.7 + fleck * 0.15 - dark * 0.1 };
  }, { bump: 2.4 });
}

// Flat disc facing -Y (or +Y) at center c with explicit 0..1 UVs across its face.
function disc(g, c, r, depth, seg, mat, faceUV = true) {
  const ring = [];
  for (let i = 0; i < seg; i++) {
    const a = (i / seg) * TAU;
    ring.push([Math.cos(a), Math.sin(a)]);
  }
  const P = (q, y) => [c[0] + q[0] * r, c[1] + y, c[2] + q[1] * r];
  const uv = (q) => [q[0] * 0.5 + 0.5, q[1] * 0.5 + 0.5];
  g.polyN(ring.map((q) => P(q, 0)), [0, -1, 0], mat, 1, faceUV ? ring.map(uv) : null);
  g.polyN(ring.map((q) => P(q, depth)), [0, 1, 0], mat, 1, faceUV ? ring.map((q) => [1 - uv(q)[0], uv(q)[1]]) : null);
  for (let i = 0; i < seg; i++) {
    const a = ring[i], b = ring[(i + 1) % seg];
    g.polyN([P(a, 0), P(b, 0), P(b, depth), P(a, depth)], [(a[0] + b[0]) / 2, 0, (a[1] + b[1]) / 2], mat, 6);
  }
}

// Sixteen-petal chrysanthemum crest inside a ring: 1 inside the relief, 0 on the field.
function crest(dx, dy, R) {
  const r = Math.hypot(dx, dy) / R;
  const th = Math.atan2(dy, dx);
  const ring = smoothstep(0.86, 0.9, r) * smoothstep(1.0, 0.96, r);
  const petalEdge = 0.62 + 0.16 * Math.abs(Math.cos(th * 8));
  const petals = smoothstep(petalEdge + 0.03, petalEdge - 0.01, r) * smoothstep(0.15, 0.2, r);
  const seam = 1 - 0.7 * Math.pow(Math.abs(Math.sin(th * 8)), 60) * smoothstep(0.2, 0.3, r);
  const core = smoothstep(0.17, 0.13, r);
  return clamp01(Math.max(ring, petals * seam, core));
}

// ----------------------------------------------------------------------------------------------

async function buildTorii() {
  const RED = 0, BLACK = 1, STONE = 2, GOLD = 3, PLAQUE = 4;
  const mats = [
    vermilion(), charcoal(), granite('shrine_pedestal_stone', [0.58, 0.56, 0.52], 411), gold(),
    paintMaterial('shrine_plaque_crest', 96, 96, (u, v) => {
      const k = crest(u - 0.5, v - 0.5, 0.5);
      const g = fbm2(u, v, 6, 2, 415);
      const c = mix3([0.62, 0.42, 0.14], [1.0, 0.78, 0.34], k);
      return { c: mul(c, 0.9 + g * 0.15), ao: 0.75 + k * 0.25, rough: lerp(0.42, 0.2, k), metal: 1, h: k * 0.8 + g * 0.1 };
    }, { bump: 4.0 }),
  ];
  const g = new Geo();
  const PX = 1.65;
  for (const s of [-1, 1]) {
    const x = s * PX;
    // Carved stone pedestal: chamfered plinth + bulged round kamebara base.
    g.cbox(x - 0.42, x + 0.42, -0.42, 0.42, 0, 0.2, 0.045, STONE, 1.4);
    g.cbox(x - 0.36, x + 0.36, -0.36, 0.36, 0.2, 0.26, 0.02, STONE, 1.4);
    g.lathe([[0.34, 0.26], [0.34, 0.3], [0.3, 0.36], [0.26, 0.44], [0.235, 0.48], [0.0, 0.48]], 24, STONE, { c: [x, 0, 0], uv: [3, 1] });
    // Pillar with black lacquer nemaki sleeve and a gold collar.
    g.lathe([[0.19, 0.46], [0.182, 2.0], [0.172, 3.4], [0.166, 4.0]], 24, RED, { c: [x, 0, 0], uv: [2, 4] });
    g.lathe([[0.212, 0.46], [0.212, 0.9], [0.205, 0.94], [0.19, 0.95]], 24, BLACK, { c: [x, 0, 0], uv: [2, 1] });
    g.lathe([[0.2, 0.95], [0.214, 0.965], [0.214, 1.01], [0.188, 1.025]], 24, GOLD, { c: [x, 0, 0], uv: [2, 0.3] });
    // Kusabi wedges locking the nuki.
    for (const sx of [-1, 1]) g.cbox(x + sx * 0.2 - 0.04, x + sx * 0.2 + 0.04, -0.15, 0.15, 3.1, 3.4, 0.01, BLACK, 2);
  }
  // Nuki tie beam, gakuzuka strut and plaque with a golden crest medallion.
  g.cbox(-2.25, 2.25, -0.115, 0.115, 3.12, 3.38, 0.03, RED, 0.8);
  g.cbox(-0.11, 0.11, -0.1, 0.1, 3.38, 3.96, 0.02, RED, 1.2);
  g.cbox(-0.31, 0.31, -0.17, -0.07, 3.42, 3.92, 0.025, BLACK, 1.5, { full: true });
  g.cbox(-0.27, 0.27, -0.185, -0.15, 3.46, 3.88, 0.01, GOLD, 2, { full: true });
  disc(g, [0, -0.215, 3.67], 0.17, 0.035, 28, PLAQUE);
  // Shimaki (vermilion) and kasagi (black) lintels with upturned flared eaves.
  const curve = (x, amp, p) => amp * Math.pow(Math.abs(x) / 2.42, p);
  const shim = [];
  for (let i = 0; i <= 16; i++) {
    const x = -2.3 + (4.6 * i) / 16;
    shim.push([x, 3.96 + curve(x, 0.05, 2.4)]);
  }
  for (let i = 16; i >= 0; i--) {
    const x = -2.33 + (4.66 * i) / 16;
    shim.push([x, 4.18 + curve(x, 0.07, 2.4)]);
  }
  g.prismXZ(shim, -0.15, 0.15, RED, 0.8, 0.025);
  const kas = [];
  for (let i = 0; i <= 20; i++) {
    const x = -2.36 + (4.72 * i) / 20;
    kas.push([x, 4.16 + curve(x, 0.2, 3.4)]);
  }
  for (let i = 20; i >= 0; i--) {
    const x = -2.46 + (4.92 * i) / 20;
    kas.push([x, 4.36 + curve(x, 0.24, 3.4)]);
  }
  g.prismXZ(kas, -0.3, 0.3, BLACK, 0.8, 0.03);
  return exportAsset(g, 'ShrineTorii', mats, OUT, 35);
}

async function buildBanner() {
  const CLOTH = 0, BLACK = 1, GOLD = 2;
  const W0 = 0.62, H = 2.47;
  const mats = [
    paintMaterial('shrine_banner_cloth', 64, 192, (u, v) => {
      const xm = (u - 0.5) * W0, ym = v * H;
      const weave = fbm2(u, v, 16, 2, 421);
      const border = Math.min(u, 1 - u) < 0.07 ? 1 : 0;
      const header = v > 0.9 ? 1 : 0;
      const footer = v < 0.07 ? 1 : 0;
      const k = crest(xm, ym - H * 0.72, 0.2);
      const dia = (Math.abs(((xm / 0.1) % 1 + 1) % 1 - 0.5) + Math.abs(((ym / 0.14) % 1 + 1) % 1 - 0.5)) < 0.18 ? 1 : 0;
      const diaBand = v > 0.18 && v < 0.5 && Math.abs(xm) < 0.06 ? dia : 0;
      const gilt = Math.max(border, k, diaBand, footer * (Math.sin(u * TAU * 10) > 0 ? 1 : 0.6));
      const field = header ? [0.32, 0.03, 0.04] : [0.64, 0.05, 0.06];
      const c = mix3(mul(field, 0.88 + weave * 0.2), [0.95, 0.7, 0.26], gilt);
      return { c, ao: 0.92 + weave * 0.08, rough: lerp(0.78, 0.35, gilt), metal: gilt * 0.7, h: 0.45 + weave * 0.2 + gilt * 0.25 };
    }, { bump: 2.0, sheen: 0.35, sheenTint: [1.0, 0.6, 0.55] }),
    charcoal(), gold(),
  ];
  const g = new Geo();
  const PX = -0.33;
  // Weighted foot, vertical pole with onion finial, cross pole with gold cap and cord bands.
  g.cbox(PX - 0.09, PX + 0.09, -0.09, 0.09, 0, 0.12, 0.02, BLACK, 2);
  g.lathe([[0.075, 0.12], [0.075, 0.135], [0.05, 0.15], [0.0, 0.15]], 16, GOLD, { c: [PX, 0, 0] });
  g.lathe([[0.034, 0.14], [0.03, 3.06]], 14, BLACK, { c: [PX, 0, 0], uv: [1, 6] });
  g.lathe([[0.0, 3.04], [0.04, 3.04], [0.048, 3.08], [0.052, 3.11], [0.04, 3.15], [0.012, 3.19], [0.0, 3.2]], 16, GOLD, { c: [PX, 0, 0] });
  const Xb = [[0, 1, 0], [0, 0, 1], [1, 0, 0]];
  g.lathe([[0.025, PX], [0.025, 0.33]], 12, BLACK, { basis: Xb, c: [0, 0, 3.0], uv: [1, 2] });
  g.lathe([[0.03, 0.32], [0.04, 0.335], [0.042, 0.36], [0.03, 0.375], [0.0, 0.38]], 14, GOLD, { basis: Xb, c: [0, 0, 3.0] });
  for (const x of [-0.25, 0.02, 0.28]) {
    g.lathe([[0.029, x - 0.02], [0.034, x - 0.012], [0.034, x + 0.012], [0.029, x + 0.02]], 12, GOLD, { basis: Xb, c: [0, 0, 3.0] });
  }
  for (const z of [2.4, 1.6, 0.85]) {
    g.lathe([[0.034, z - 0.015], [0.04, z - 0.008], [0.04, z + 0.008], [0.034, z + 0.015]], 12, GOLD, { c: [PX, 0, 0] });
  }
  // Tapered cloth with a gentle curved drape and V-cut hem, built as a thin closed slab.
  const NU = 8, NV = 22, T = 0.006;
  const top = 2.975, bot = top - H;
  const edgeL = (t) => PX + 0.045;
  const edgeR = (t) => lerp(PX + 0.045 + W0, PX + 0.045 + W0 * 0.8, t);
  const hem = (s) => bot + 0.1 * Math.abs(s - 0.5) * 2;
  const pt = (i, j, side) => {
    const s = i / NU, t = j / NV;
    const x = lerp(edgeL(t), edgeR(t), s);
    const z = lerp(top, hem(s), t);
    const y = 0.035 * Math.sin(Math.PI * s) * (0.25 + 0.75 * t) + 0.018 * Math.sin(t * TAU * 1.4 + s * 2.2) * t;
    return [x, y + side * T, z];
  };
  const uvF = (i, j) => [i / NU, 1 - j / NV];
  for (let j = 0; j < NV; j++) {
    for (let i = 0; i < NU; i++) {
      const q = [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]];
      g.polyN(q.map(([a, b]) => pt(a, b, -1)), [0, -1, 0], CLOTH, 1, q.map(([a, b]) => uvF(a, b)));
      g.polyN(q.map(([a, b]) => pt(a, b, 1)), [0, 1, 0], CLOTH, 1, q.map(([a, b]) => [1 - uvF(a, b)[0], uvF(a, b)[1]]));
    }
  }
  const rim = [];
  for (let i = 0; i < NU; i++) rim.push([[i, 0], [i + 1, 0], [0, 0, 1]]);
  for (let j = 0; j < NV; j++) rim.push([[NU, j], [NU, j + 1], [1, 0, 0]]);
  for (let i = NU; i > 0; i--) rim.push([[i, NV], [i - 1, NV], [0, 0, -1]]);
  for (let j = NV; j > 0; j--) rim.push([[0, j], [0, j - 1], [-1, 0, 0]]);
  for (const [[a0, b0], [a1, b1], hint] of rim) {
    g.polyN([pt(a0, b0, -1), pt(a1, b1, -1), pt(a1, b1, 1), pt(a0, b0, 1)], hint, CLOTH, 1,
      [[0.5, 0.02], [0.52, 0.02], [0.52, 0.04], [0.5, 0.04]]);
  }
  // Gold tassels at the hem points.
  for (const i of [0, NU]) {
    const p = pt(i, NV, 0);
    g.lathe([[0.0, -0.11], [0.022, -0.09], [0.018, -0.02], [0.012, 0.0], [0.0, 0.01]], 10, GOLD, { c: p });
  }
  return exportAsset(g, 'ShrineBanner', mats, OUT, 40);
}

async function buildBrazier() {
  const STONE = 0, BRASS = 1, EMBER = 2, COAL = 3;
  const mats = [
    granite('shrine_celadon_stone', [0.56, 0.68, 0.6], 431),
    paintMaterial('shrine_brass', 64, 64, brushedFn({ base: [0.86, 0.62, 0.3], rough: 0.3, seed: 433 }), { bump: 1.4 }),
    paintMaterial('shrine_embers', 64, 64, (u, v) => {
      const cl = cell2(u, v, 7, 435, 0.95);
      const crack = smoothstep(0.12, 0.0, cl.f2 - cl.f1);
      const g = fbm2(u, v, 6, 3, 437);
      const heat = clamp01(crack * 1.1 + (g - 0.55) * 0.9);
      const crust = mul([0.07, 0.025, 0.012], 0.6 + g * 0.6);
      return {
        c: mix3(crust, [0.9, 0.28, 0.03], heat), ao: 0.7 + (1 - crack) * 0.3, rough: lerp(0.9, 0.6, heat), h: (1 - crack) * 0.6 + g * 0.4,
        e: mix3([0.25, 0.06, 0.0], [1.0, 0.3, 0.03], heat),
      };
    }, { bump: 2.5, emissiveStrength: 2.8 }),
    // Matte charcoal lumps: dark soot with only a faint ember rim where they sit in the bed (v ~ 0).
    paintMaterial('shrine_coal', 32, 32, (u, v) => {
      const g = fbm2(u, v, 6, 3, 439);
      const rim = smoothstep(0.22, 0.0, v);
      return {
        c: mix3(mul([0.05, 0.045, 0.045], 0.7 + g * 0.6), [0.5, 0.14, 0.02], rim * 0.6), ao: 0.8 + g * 0.2,
        rough: 0.85 + g * 0.07, h: g, e: mul([1.0, 0.3, 0.03], rim * 0.5),
      };
    }, { bump: 2.0, emissiveStrength: 1.5 }),
  ];
  const g = new Geo();
  // Lotus plinth: stepped round base with two rings of carved upturned petals.
  g.lathe([[0.0, 0.0], [0.44, 0.0], [0.46, 0.03], [0.46, 0.07], [0.42, 0.1], [0.36, 0.11], [0.32, 0.16], [0.24, 0.3], [0.2, 0.38], [0.0, 0.38]], 28, STONE, { uv: [3, 1] });
  const petalRing = (n, zc, rOut, len, wid, tilt, phase, seed) => {
    for (let k = 0; k < n; k++) {
      const yaw = (k / n) * TAU + phase;
      const out = [Math.cos(yaw), Math.sin(yaw), 0];
      const axis = norm(add(mul(out, Math.sin(tilt)), [0, 0, Math.cos(tilt)]));
      const B = norm(cross([0, 0, 1], out));
      g.blob(add([0, 0, zc], add(mul(out, rOut), mul(axis, len * 0.7))), [wid, 0.035, len], 10, 6, STONE, {
        basis: [B, cross(axis, B), axis], noise: 0.03, seed: seed + k, uv: [1, 1],
      });
    }
  };
  petalRing(12, 0.1, 0.3, 0.16, 0.1, 0.55, 0, 440);
  petalRing(12, 0.22, 0.2, 0.15, 0.085, 0.35, Math.PI / 12, 460);
  // Column stem with brass bands.
  g.lathe([[0.16, 0.36], [0.13, 0.42], [0.11, 0.55], [0.12, 0.66], [0.16, 0.72], [0.0, 0.72]], 24, STONE, { uv: [2, 1] });
  for (const z of [0.45, 0.62]) g.lathe([[0.115, z - 0.018], [0.13, z - 0.01], [0.13, z + 0.01], [0.115, z + 0.018]], 24, BRASS);
  // Brushed brass fire bowl with rolled rim and a beaded band.
  g.lathe([[0.0, 0.7], [0.15, 0.7], [0.2, 0.74], [0.31, 0.82], [0.42, 0.9], [0.5, 0.99], [0.535, 1.07], [0.55, 1.115], [0.535, 1.14], [0.505, 1.125],
    [0.47, 1.06], [0.38, 0.98], [0.24, 0.93], [0.0, 0.91]], 32, BRASS, { uv: [3, 1] });
  for (let k = 0; k < 16; k++) {
    const a = (k / 16) * TAU;
    g.blob([Math.cos(a) * 0.475, Math.sin(a) * 0.475, 0.94], [0.022, 0.022, 0.022], 8, 5, BRASS);
  }
  // Recessed glowing ember bed with matte charcoal lumps heaped on top, so the fire shows
  // from the crevices between them.
  const bedStart = g.pos.length / 3;
  g.blob([0, 0, 0.96], [0.42, 0.42, 0.12], 22, 8, EMBER, { noise: 0.1, freq: 5, seed: 470, zmin: 0.94 });
  // Top-down planar UVs so the crack pattern doesn't pinch toward the blob's pole.
  for (let i = bedStart; i < g.pos.length / 3; i++) {
    g.uvs[i * 2] = g.pos[i * 3] * 1.6;
    g.uvs[i * 2 + 1] = g.pos[i * 3 + 1] * 1.6;
  }
  for (let k = 0; k < 17; k++) {
    const a = hash2(k, 1, 480) * TAU;
    const rr = k === 0 ? 0 : 0.08 + hash2(k, 2, 480) * 0.28;
    const size = 0.06 + hash2(k, 3, 480) * 0.045;
    const base = 1.1 - rr * 0.35;
    g.blob([Math.cos(a) * rr, Math.sin(a) * rr, base + (k === 0 ? 0.12 : 0.03)], [size * 1.2, size, size * (k === 0 ? 1.1 : 0.8)], 7, 5, COAL, {
      noise: 0.3, freq: 4, seed: 490 + k, basis: basisFromZ([Math.cos(a) * 0.3, Math.sin(a) * 0.3, 1]),
    });
  }
  return exportAsset(g, 'ShrineBrazier', mats, OUT, 40);
}

async function buildPeak() {
  const ROCK = 0, GRASS = 1;
  const mats = [
    paintMaterial('shrine_peak_strata', 128, 128, (u, v) => {
      const warp = fbm2(u, v, 3, 3, 501);
      const band = Math.sin((v * 5 + warp * 0.8) * TAU) * 0.5 + 0.5;
      const band2 = Math.sin((v * 13 + warp * 1.5) * TAU) * 0.5 + 0.5;
      const crack = smoothstep(0.03, 0.0, Math.abs(fbm2(u, v, 4, 3, 503) - 0.5));
      const g = fbm2(u, v, 8, 2, 507);
      let c = mix3([0.8, 0.56, 0.36], [0.95, 0.8, 0.58], band);
      c = mix3(c, [0.7, 0.45, 0.34], band2 * 0.3);
      c = mul(c, 0.92 + g * 0.1 - crack * 0.18);
      return { c, ao: 0.85 + band * 0.12 - crack * 0.2, rough: 0.82, h: band * 0.5 + band2 * 0.2 + g * 0.1 - crack * 0.25 };
    }, { bump: 2.0 }),
    paintMaterial('shrine_peak_grass', 64, 64, (u, v) => {
      const cl = cell2(u, v, 8, 511, 0.9);
      const tuft = Math.sqrt(clamp01(1 - cl.f1 * 1.2));
      const g = fbm2(u, v, 4, 3, 513);
      const c = mul(mix3([0.06, 0.3, 0.12], [0.3, 0.6, 0.2], tuft * 0.6 + g * 0.4), 0.9 + cl.id * 0.15);
      return { c, ao: 0.7 + tuft * 0.3, rough: 0.75, h: tuft * 0.8 + g * 0.2 };
    }, { bump: 2.5 }),
  ];
  const g = new Geo();
  const N = 11;
  // Faceted tier: jittered rings bottom -> mid -> under-ledge, a grassy lip band and a ledge cap.
  const tier = (cx, cy, z0, z1, rx0, ry0, rx1, ry1, seed, cap = GRASS) => {
    const ring = (rx, ry, z, k, jit) => {
      const out = [];
      for (let i = 0; i < N; i++) {
        const a = (i / N) * TAU + hash2(i, k, seed) * 0.25;
        const j = 1 + (hash2(i, k + 7, seed) - 0.5) * jit;
        out.push([cx + Math.cos(a) * rx * j, cy + Math.sin(a) * ry * j, z]);
      }
      return out;
    };
    const zm = lerp(z0, z1, 0.5), zl = z1 - Math.min(0.3, (z1 - z0) * 0.12);
    const rings = [
      ring(rx0, ry0, z0, 1, 0.16),
      ring(lerp(rx0, rx1, 0.45) * 1.04, lerp(ry0, ry1, 0.45) * 1.04, zm, 2, 0.22),
      ring(rx1, ry1, zl, 3, 0.14),
    ];
    const lipA = rings[2].map((p) => [cx + (p[0] - cx) * 1.05, cy + (p[1] - cy) * 1.05, zl - 0.04]);
    const lipB = rings[2].map((p) => [cx + (p[0] - cx) * 1.03, cy + (p[1] - cy) * 1.03, z1]);
    const band = (A0, B0, mat, s) => {
      for (let i = 0; i < N; i++) {
        const i1 = (i + 1) % N;
        const mid = [(A0[i][0] + A0[i1][0]) / 2 - cx, (A0[i][1] + A0[i1][1]) / 2 - cy, 0];
        g.polyN([A0[i], A0[i1], B0[i1], B0[i]], mid, mat, s);
      }
    };
    band(rings[0], rings[1], ROCK, 0.3);
    band(rings[1], rings[2], ROCK, 0.3);
    if (cap === null) return rings[2];
    band(rings[2], lipA, cap, 0.5);
    band(lipA, lipB, cap, 0.5);
    g.polyN(lipB, [0, 0, 1], cap, 0.4);
    return lipB;
  };
  tier(0, 0, 0.0, 3.2, 4.6, 3.2, 4.0, 2.8, 521);
  tier(-0.35, 0.1, 3.2, 5.6, 3.8, 2.6, 3.3, 2.3, 523);
  tier(0.3, -0.05, 5.6, 8.0, 2.9, 2.05, 2.4, 1.7, 525);
  tier(-0.2, 0.05, 8.0, 10.2, 2.0, 1.45, 1.45, 1.05, 527);
  // Summit spire converging to a stone crown.
  const spire = tier(0.2, 0.0, 10.2, 11.7, 1.2, 0.9, 0.5, 0.38, 529, null);
  g.polyN(spire.map((p) => [0.2 + (p[0] - 0.2) * 0.5, p[1] * 0.5, 12.0]), [0, 0, 1], ROCK, 0.3);
  for (let i = 0; i < N; i++) {
    const i1 = (i + 1) % N;
    const a = spire[i], b = spire[i1];
    const top = (p) => [0.2 + (p[0] - 0.2) * 0.5, p[1] * 0.5, 12.0];
    g.polyN([a, b, top(b), top(a)], [(a[0] + b[0]) / 2 - 0.2, (a[1] + b[1]) / 2, 0.3], ROCK, 0.3);
  }
  // Secondary flanking crag for a layered silhouette.
  tier(3.3, 0.7, 0.0, 4.6, 1.5, 1.3, 1.15, 1.0, 531);
  tier(3.25, 0.7, 4.6, 6.6, 1.0, 0.85, 0.55, 0.5, 533);
  tier(-3.4, -0.6, 0.0, 3.8, 1.4, 1.2, 1.1, 0.95, 535);
  // Shrub tufts on the terraces.
  const tufts = [[3.4, -1.5, 3.2], [-3.0, 1.2, 3.2], [2.4, 1.2, 5.6], [-2.6, -0.9, 5.6], [1.6, -0.9, 8.0], [-1.4, 0.7, 10.2], [3.3, 0.4, 6.6]];
  tufts.forEach(([x, y, z], i) => {
    g.blob([x, y, z + 0.18], [0.45, 0.4, 0.32], 9, 5, GRASS, { noise: 0.2, seed: 540 + i, zmin: z, uv: [1, 1] });
  });
  return exportAsset(g, 'ShrinePeak', mats, OUT, 25);
}

const BUILDERS = { torii: buildTorii, banner: buildBanner, brazier: buildBrazier, peak: buildPeak };
if (!BUILDERS[ASSET]) throw new Error(`unknown shrine asset '${ASSET}'`);
await resetEmptyScene();
return await BUILDERS[ASSET]();
