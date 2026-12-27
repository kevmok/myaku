// Baku recipe: assets/showcase/cyberpunk/cyber_pavement.glb
// 6 x 6 m alley street tile that repeats along glTF Z (Blender Y): wet asphalt road at y = 0 between two
// 0.14 m kerbed pavements at x = +/-3 m, with painted markings, sunken drains, a manhole and puddles.
//
// The road and the puddles share one texture set. Puddles are separate contour-cut patches 2 mm above
// the road so that they alone can carry the strong clearcoat (glTF clearcoat is a per-material factor).

import {
  FRAME, Kit, NEON, bakeSurface, clamp01, exportAsset, fbm2, hash2, lerp, metal, mix3, resetEmptyScene,
  scale3, setCoat, smoothstep,
} from './cyberpunk_kit.js';

await resetEmptyScene();
const ROAD = 2.0; // half width of the carriageway
const HALF = 3.0;
const wrapY = (d) => d - 6 * Math.round(d / 6);

// Water level field over the road in metres: positive inside a puddle. Periodic along Y.
const POOLS = [[-1.12, -1.45, 0.62, 0.95], [0.95, 0.55, 0.78, 1.10], [-0.55, 1.95, 0.80, 0.50], [1.45, -2.35, 0.42, 0.55], [0.15, -0.60, 0.42, 0.30], [-1.60, 0.62, 0.26, 0.60]];
const depthIn = ([cx, cy, rx, ry], x, y) => 1 - Math.hypot((x - cx) / rx, wrapY(y - cy) / ry);
function water(x, y) {
  let best = -1;
  for (const pool of POOLS) best = Math.max(best, depthIn(pool, x, y));
  const wobble = fbm2((x + 3) / 6, (y + 3) / 6, 7, 3, 907) - 0.5;
  return best + wobble * 0.95;
}

const cracks = (u, v) => {
  const n = Math.abs(fbm2(u, v, 5, 4, 911) - 0.5);
  return 1 - smoothstep(0.003, 0.012, n);
};
const { cyan, amber } = NEON;
const asphaltSample = (u, v) => {
  const x = (u - 0.5) * 2 * ROAD;
  const y = (v - 0.5) * 6;
  const macro = fbm2(u, v, 4, 4, 919);
  const grit = hash2(Math.floor(u * 224), Math.floor(v * 256), 929);
  const fine = fbm2(u, v, 48, 2, 937);
  const crack = cracks(u, v);
  const w = water(x, y);
  const pool = smoothstep(-0.02, 0.05, w);
  const damp = smoothstep(-0.42, 0.0, w);
  // Paint: cyan double edge lines, dashed amber centre line, cyan hatching beside one drain.
  const wear = smoothstep(0.34, 0.56, fbm2(u, v, 14, 3, 941) * 0.7 + grit * 0.3);
  const ax = Math.abs(x);
  const edge = (ax > 1.50 && ax < 1.58) || (ax > 1.63 && ax < 1.66);
  const dash = ax < 0.055 && ((y + 3) % 2) > 0.45 && ((y + 3) % 2) < 1.55;
  const hy = y + 0.4;
  const hatch = x > 0.85 && x < 1.44 && hy > -2.0 && hy < -0.55 && ((hy + x * 0.9 + 10) % 0.36) < 0.13;
  const paint = edge || dash || hatch ? wear : 0;
  const base = scale3([0.150, 0.158, 0.185], (0.78 + (macro - 0.5) * 0.6 + (grit - 0.5) * 0.30) * (1 - crack * 0.55));
  const ink = dash ? mix3([0.50, 0.42, 0.30], amber, 0.45) : mix3([0.30, 0.42, 0.46], cyan, 0.30);
  const dry = mix3(base, scale3(ink, 0.80 + (grit - 0.5) * 0.2), paint * 0.80);
  // A film oil sheen tints the deepest water very slightly.
  const wet = scale3(dry, lerp(1, 0.62, Math.max(damp * 0.6, pool)));
  const oil = pool * smoothstep(0.55, 0.75, fbm2(u, v, 6, 2, 953));
  // Rain rings on open water.
  let ripple = 0;
  for (const [rx, ry, rr] of [[-1.05, -1.2, 0.20], [1.0, 0.85, 0.26], [0.75, 0.15, 0.15], [-0.6, 1.95, 0.20], [-1.25, -1.85, 0.13]]) {
    const d = Math.hypot(x - rx, y - ry);
    if (d < rr) ripple += Math.cos(d * 150) * (1 - d / rr) * 0.030;
  }
  const rough = lerp(lerp(0.50, 0.27, damp) + (fine - 0.5) * 0.24 + paint * 0.04, 0.075 + (macro - 0.5) * 0.05, pool);
  return {
    h: lerp(0.45 + (grit - 0.5) * 0.17 + (fine - 0.5) * 0.24 - crack * 0.22 + paint * 0.05, 0.40 + ripple, pool),
    rgb: mix3(wet, [wet[0] * 1.05, wet[1] * 0.95, wet[2] * 1.18], oil),
    ao: lerp(1 - crack * 0.4, 1, pool),
    rough: clamp01(rough),
    metal: 0,
  };
};
const road = setCoat(bakeSurface('pavement_wet_asphalt', [192, 256], asphaltSample, { bump: 1.15 }), 0.35, 0.18);
// Same images, stronger coat. Copying keeps one set of textures in the GLB.
const puddle = road.copy();
puddle.name = 'pavement_puddle';
setCoat(puddle, 0.85, 0.06);

// Pavement texture covers 1 x 1 m: a tactile guide strip between two rows of dark slabs.
const slabs = setCoat(bakeSurface('pavement_slabs', 128, (u, v) => {
  const strip = u > 0.36 && u < 0.64;
  const su = strip ? (u - 0.36) / 0.28 : (u < 0.36 ? u / 0.36 : (u - 0.64) / 0.36);
  const rows = strip ? 4 : 2;
  const sv = (v * rows + (strip ? 0 : u < 0.36 ? 0 : 0.5)) % 1;
  const id = Math.floor(v * rows + (strip ? 0 : u < 0.36 ? 0 : 0.5)) % rows;
  const eu = Math.min(su, 1 - su) * (strip ? 0.28 : 0.36);
  const ev = Math.min(sv, 1 - sv) / rows;
  const joint = smoothstep(0.004, 0.014, Math.min(eu, ev));
  const macro = fbm2(u, v, 4, 4, 967);
  const grain = fbm2(u, v, 32, 2, 971);
  const tone = 0.82 + hash2(id, strip ? 7 : u < 0.36 ? 1 : 2, 977) * 0.24;
  let stud = 0;
  if (strip) {
    const d = Math.hypot(((su * 4) % 1) - 0.5, ((sv * 4) % 1) - 0.5);
    stud = 1 - smoothstep(0.22, 0.34, d);
  }
  const wear = smoothstep(0.35, 0.62, macro);
  const tint = strip ? mix3([0.46, 0.34, 0.14], [0.26, 0.24, 0.23], wear * 0.65) : [0.265, 0.275, 0.315];
  const l = tone * lerp(0.38, 1, joint) * (0.86 + (macro - 0.5) * 0.5 + (grain - 0.5) * 0.24) * (1 + stud * 0.22);
  return {
    h: 0.2 + joint * 0.36 + stud * 0.34 + (grain - 0.5) * 0.14,
    rgb: scale3(tint, l),
    ao: lerp(0.45, 1, joint),
    rough: clamp01(0.46 + (macro - 0.5) * 0.55 + (grain - 0.5) * 0.16 + (1 - joint) * 0.2),
  };
}, { bump: 3.2 }), 0.25, 0.2);
const iron = metal('pavement_iron', { base: [0.33, 0.34, 0.37], metallic: 0.85, rough: 0.36, rust: 0.55, seed: 983 });
const [ROADM, PUD, SLAB, IRON] = [0, 1, 2, 3];

const k = new Kit();
const DEPTH = -0.18;
const STONE = [0.03, 0.03, 0.33, 0.47]; // one plain slab, clear of joints and the guide strip
const ruv = (x, y) => [(x + ROAD) / (2 * ROAD), (y + 3) / 6];

// ---- Carriageway with two drain pits --------------------------------------------------------------
const DRAINS = [[1.70, 1.94, -1.72, -0.98], [-1.94, -1.70, 1.02, 1.76]];
{
  // Split the plane at the pit edges; keep UVs in road space so the texture stays continuous.
  const xs = [-ROAD, ...DRAINS.flatMap((d) => [d[0], d[1]]), ROAD].sort((a, b) => a - b);
  const ys = [-HALF, ...DRAINS.flatMap((d) => [d[2], d[3]]), HALF].sort((a, b) => a - b);
  for (let i = 0; i < xs.length - 1; i++) {
    for (let j = 0; j < ys.length - 1; j++) {
      const [x0, x1, y0, y1] = [xs[i], xs[i + 1], ys[j], ys[j + 1]];
      if (DRAINS.some((d) => x0 >= d[0] - 1e-6 && x1 <= d[1] + 1e-6 && y0 >= d[2] - 1e-6 && y1 <= d[3] + 1e-6)) continue;
      k.addQuad([x0, y0, 0], [x1, y0, 0], [x1, y1, 0], [x0, y1, 0], ruv(x0, y0), ruv(x1, y0), ruv(x1, y1), ruv(x0, y1), ROADM);
    }
  }
  for (const y of [-1, 1]) {
    const e = y * HALF;
    const lip = ROAD + 0.022; // reaches behind the kerb chamfer so the hollow underside stays hidden
    const [a, b] = y < 0 ? [-lip, lip] : [lip, -lip];
    k.addQuad([a, e, DEPTH], [b, e, DEPTH], [b, e, 0], [a, e, 0], [0, 0], [1, 0], [1, 0.03], [0, 0.03], ROADM);
  }
}
for (const [x0, x1, y0, y1] of DRAINS) {
  // Pit walls and floor, then a sunken frame and heavy bars whose tops finish 4 mm below the road.
  k.at([0, 0, 0], FRAME.floor, () => k.wall(x0, x1, y0, y1, 0, [[x0, x1, y0, y1, 0.15]], IRON, 1));
  for (const [a, b, c, d] of [[x0, x0 + 0.028, y0, y1], [x1 - 0.028, x1, y0, y1], [x0 + 0.028, x1 - 0.028, y0, y0 + 0.028], [x0 + 0.028, x1 - 0.028, y1 - 0.028, y1]]) k.box(a, b, c, d, -0.05, 0.004, 0.005, IRON, { skip: 'z', uv: 1.5 });
  for (let i = 0; i < 12; i++) {
    const y = lerp(y0 + 0.065, y1 - 0.065, i / 11);
    k.box(x0 + 0.02, x1 - 0.02, y - 0.013, y + 0.013, -0.045, -0.004, 0.005, IRON, { skip: 'xXz', uv: 1.5 });
  }
  k.box((x0 + x1) / 2 - 0.012, (x0 + x1) / 2 + 0.012, y0 + 0.02, y1 - 0.02, -0.055, -0.012, 0, IRON, { skip: 'yYz' });
}

// ---- Puddles: shoreline of the water field traced radially from each pool centre --------------------
// Patches share one height, so each keeps to the area where its own pool is deepest and stays off the
// drain pits. The painted water underneath still joins them up.
{
  const lift = 0.0018;
  const N = 44;
  const clear = 0.03;
  const allowed = (pool, x, y) => (
    Math.abs(x) <= ROAD - 0.01 && Math.abs(y) <= HALF
    && !DRAINS.some((d) => x > d[0] - clear && x < d[1] + clear && y > d[2] - clear && y < d[3] + clear)
    && POOLS.every((other) => other === pool || depthIn(pool, x, y) > depthIn(other, x, y) + 0.04));
  for (const pool of POOLS) {
    const [cx, cy, rx, ry] = pool;
    const ray = (i, t) => {
      const a = (i / N) * Math.PI * 2;
      return [cx + Math.cos(a) * rx * t, cy + Math.sin(a) * ry * t];
    };
    const reach = (i, test) => {
      let t = 0.01;
      while (t < 1.7 && test(...ray(i, t))) t += 0.01;
      return t - 0.01;
    };
    const shore = Array.from({ length: N }, (_, i) => reach(i, (x, y) => water(x, y) > 0));
    const limit = Array.from({ length: N }, (_, i) => reach(i, (x, y) => allowed(pool, x, y)));
    const hub = { i: k.vert([cx, cy, lift], [0, 0, 1]), t: ruv(cx, cy) };
    const rim = shore.map((t, i) => {
      const soft = t * 0.5 + (shore[(i + N - 1) % N] + shore[(i + 1) % N]) * 0.25;
      const [x, y] = ray(i, Math.max(0.03, Math.min(soft, limit[i])));
      return { i: k.vert([x, y, lift], [0, 0, 1]), t: ruv(x, y) };
    });
    for (let i = 0; i < N; i++) {
      const b = rim[(i + 1) % N];
      k.tri(hub.i, rim[i].i, b.i, hub.t, rim[i].t, b.t, PUD);
    }
  }
}

// ---- Manhole: ring, sunken lid, raised chequer bars ----------------------------------------------------
k.at([-0.35, 0.72, 0], null, () => {
  k.turn([[0.355, 0.0], [0.350, 0.007], [0.315, 0.007], [0.312, 0.001]], 24, IRON, { uv: 1 });
  k.turn([[0.312, 0.002], [0.300, 0.005], [0, 0.005]], 24, IRON, { uv: 1 });
  for (let r = 0; r < 2; r++) {
    const n = r ? 10 : 5;
    for (let i = 0; i < n; i++) {
      const a = ((i + r * 0.5) / n) * 360;
      const c = Math.cos((a * Math.PI) / 180);
      const s = Math.sin((a * Math.PI) / 180);
      k.at([0, 0, 0], [[c, -s, 0], [s, c, 0], [0, 0, 1]], () => k.box(r ? 0.19 : 0.07, r ? 0.27 : 0.15, -0.020, 0.020, 0.004, 0.011, 0.003, IRON, { skip: 'z', uv: 1.5 }));
    }
  }
});

// ---- Pavements: kerbstones with open joints, slab deck, building-side drip channel -----------------------
for (const s of [-1, 1]) {
  const m = s < 0 ? [[-1, 0, 0], [0, -1, 0], [0, 0, 1]] : null;
  k.at([0, 0, 0], m, () => {
    for (let i = 0; i < 6; i++) k.box(ROAD, ROAD + 0.18, -HALF + i + (i ? 0.006 : 0), -HALF + i + (i < 5 ? 0.994 : 1), DEPTH, 0.14, 0.022, SLAB, { skip: 'zX', rect: STONE, bevelRect: true });
    // Dark backing seen through the kerb joints.
    k.addQuad([ROAD + 0.02, HALF, DEPTH], [ROAD + 0.02, -HALF, DEPTH], [ROAD + 0.02, -HALF, 0.118], [ROAD + 0.02, HALF, 0.118], [0, 0], [6, 0], [6, 0.05], [0, 0.05], IRON);
    k.addQuad([ROAD + 0.02, -HALF, 0.118], [ROAD + 0.18, -HALF, 0.118], [ROAD + 0.18, HALF, 0.118], [ROAD + 0.02, HALF, 0.118], [0, 0], [0.1, 0], [0.1, 6], [0, 6], IRON);
    const [a, b] = [ROAD + 0.18, HALF - 0.10];
    k.addQuad([a, HALF, 0.118], [a, -HALF, 0.118], [a, -HALF, 0.14], [a, HALF, 0.14], [0, 0], [6, 0], [6, 0.02], [0, 0.02], IRON);
    k.addQuad([a, -HALF, 0.14], [b, -HALF, 0.14], [b, HALF, 0.14], [a, HALF, 0.14], [0.0, 0], [1, 0], [1, 6], [0.0, 6], SLAB);
    // Slot drain along the facade line.
    k.addQuad([b, -HALF, 0.105], [HALF, -HALF, 0.105], [HALF, HALF, 0.105], [b, HALF, 0.105], [0, 0], [0.05, 0], [0.05, 3], [0, 3], IRON);
    k.addQuad([b, HALF, 0.105], [b, HALF, 0.14], [b, -HALF, 0.14], [b, -HALF, 0.105], [0, 0], [0.02, 0], [0.02, 3], [0, 3], IRON);
    k.box(HALF - 0.022, HALF, -HALF, HALF, DEPTH, 0.14, 0, SLAB, { skip: 'z', rect: STONE });
    for (let i = 0; i < 16; i++) k.box(b, HALF - 0.02, -HALF + i * 0.375 + 0.03, -HALF + i * 0.375 + 0.31, 0.112, 0.136, 0, IRON, { skip: 'xXzyY', uv: 1.5 });
    for (const e of [-1, 1]) {
      for (const [p, q, z] of [[a, b, 0.14], [b, HALF, 0.105]]) {
        const [l, r] = e < 0 ? [p, q] : [q, p];
        k.addQuad([l, e * HALF, DEPTH], [r, e * HALF, DEPTH], [r, e * HALF, z], [l, e * HALF, z], [0.03, 0.03], [0.33, 0.03], [0.33, 0.2], [0.03, 0.2], SLAB);
      }
    }
  });
}
// Underside.
k.addQuad([-HALF, HALF, DEPTH], [HALF, HALF, DEPTH], [HALF, -HALF, DEPTH], [-HALF, -HALF, DEPTH], [0, 0], [6, 0], [6, 6], [0, 6], SLAB);

return exportAsset(k, 'CyberPavement', 'cyber_pavement', [road, puddle, slabs, iron], typeof params === 'undefined' ? null : params);
