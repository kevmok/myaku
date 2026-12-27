// Shared geometry, texture and neon-glyph helpers for the Cyberpunk Neon 3D asset pack
// (recipes/baku/cyberpunk_*.js -> assets/showcase/cyberpunk/*.glb).
//
// Conventions: Blender Z-up authoring, facade fronts face -Y (glTF +Z), ground at z = 0 (glTF y = 0).
// Every vertex carries an explicit normal, so a chamfered box costs the same 24 vertices as a plain
// box and still shades like a face-weighted bevel. All textures are drawn here from code.

import {
  MeshBuilder, allocPixels, buildPbrMaterial, clamp01, exportGlbWithTextures, fbm2, hash2, heightToNormal,
  lerp, makePackedImage, resetEmptyScene, setPixel, smoothstep,
} from './pbr_tex.js';

export { clamp01, fbm2, hash2, lerp, resetEmptyScene, smoothstep };

const hex = (n) => [((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255];

export const NEON = {
  magenta: hex(0xff1ea8),
  cyan: hex(0x00f0ff),
  amber: hex(0xff8a1e),
  warm: hex(0xffc070),
  red: hex(0xff1a24),
  green: hex(0x2cff9a),
  violet: hex(0x8a3cff),
  white: hex(0xf2f8ff),
};

export const scale3 = (c, k) => [c[0] * k, c[1] * k, c[2] * k];
export const mix3 = (a, b, t) => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];

const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const norm = (a) => {
  const l = Math.hypot(a[0], a[1], a[2]) || 1;
  return [a[0] / l, a[1] / l, a[2] / l];
};

// Glyphs as stroke centrelines in a unit box, x right and y down.
export const GLYPHS = {
  '脈': [
    [[0.10, 0.055], [0.10, 0.37], [0.095, 0.57], [0.078, 0.77], [0.03, 0.965]],
    [[0.10, 0.062], [0.305, 0.062], [0.305, 0.90], [0.29, 0.945], [0.24, 0.957], [0.165, 0.95]],
    [[0.10, 0.325], [0.305, 0.325]],
    [[0.095, 0.59], [0.305, 0.59]],
    [[0.935, 0.03], [0.78, 0.075], [0.63, 0.105], [0.465, 0.12]],
    [[0.465, 0.12], [0.465, 0.37], [0.457, 0.57], [0.435, 0.745], [0.407, 0.88], [0.372, 0.965]],
    [[0.945, 0.21], [0.78, 0.26], [0.63, 0.29], [0.465, 0.307]],
    [[0.63, 0.29], [0.63, 0.985]],
    [[0.767, 0.265], [0.78, 0.43], [0.813, 0.61], [0.868, 0.77], [0.923, 0.88], [0.985, 0.965]],
    [[0.965, 0.40], [0.90, 0.48], [0.81, 0.56]],
  ],
  'ミ': [[[0.22, 0.10], [0.50, 0.14], [0.80, 0.23]], [[0.22, 0.42], [0.48, 0.46], [0.76, 0.54]], [[0.13, 0.76], [0.50, 0.82], [0.86, 0.94]]],
  'ャ': [[[0.10, 0.46], [0.88, 0.32], [0.80, 0.48], [0.66, 0.62]], [[0.34, 0.16], [0.52, 0.98]]],
  'ク': [[[0.42, 0.05], [0.32, 0.27], [0.10, 0.50]], [[0.37, 0.21], [0.88, 0.21], [0.78, 0.50], [0.56, 0.78], [0.22, 0.96]]],
  'ラ': [[[0.20, 0.12], [0.80, 0.12]], [[0.11, 0.40], [0.87, 0.40], [0.80, 0.62], [0.62, 0.82], [0.32, 0.96]]],
  'ー': [[[0.08, 0.50], [0.92, 0.50]]],
  '｜': [[[0.50, 0.06], [0.50, 0.94]]],
  'メ': [[[0.76, 0.06], [0.62, 0.45], [0.40, 0.75], [0.12, 0.94]], [[0.24, 0.30], [0.84, 0.82]]],
  'ン': [[[0.12, 0.16], [0.40, 0.34]], [[0.12, 0.90], [0.46, 0.80], [0.74, 0.56], [0.92, 0.22]]],
  'サ': [[[0.05, 0.32], [0.95, 0.32]], [[0.30, 0.08], [0.30, 0.64]], [[0.70, 0.08], [0.70, 0.46], [0.60, 0.74], [0.34, 0.96]]],
  'イ': [[[0.84, 0.05], [0.52, 0.36], [0.10, 0.56]], [[0.55, 0.34], [0.55, 0.97]]],
  'バ': [[[0.30, 0.26], [0.22, 0.60], [0.05, 0.90]], [[0.58, 0.24], [0.76, 0.54], [0.93, 0.90]], [[0.70, 0.02], [0.78, 0.16]], [[0.88, 0.00], [0.96, 0.13]]],
  'ド': [[[0.30, 0.05], [0.30, 0.97]], [[0.31, 0.38], [0.80, 0.62]], [[0.60, 0.05], [0.69, 0.21]], [[0.80, 0.00], [0.89, 0.15]]],
  'リ': [[[0.25, 0.08], [0.25, 0.58]], [[0.74, 0.08], [0.74, 0.48], [0.64, 0.76], [0.38, 0.96]]],
  'ゲ': [[[0.28, 0.08], [0.21, 0.32], [0.05, 0.52]], [[0.24, 0.30], [0.90, 0.30]], [[0.58, 0.30], [0.54, 0.64], [0.32, 0.96]], [[0.72, 0.00], [0.79, 0.13]], [[0.90, 0.00], [0.97, 0.12]]],
  'ホ': [[[0.05, 0.30], [0.95, 0.30]], [[0.50, 0.05], [0.50, 0.95]], [[0.27, 0.46], [0.08, 0.78]], [[0.73, 0.46], [0.92, 0.78]]],
  'テ': [[[0.22, 0.10], [0.78, 0.10]], [[0.06, 0.40], [0.94, 0.40]], [[0.54, 0.40], [0.48, 0.70], [0.25, 0.96]]],
  'ル': [[[0.30, 0.12], [0.28, 0.52], [0.05, 0.92]], [[0.58, 0.07], [0.58, 0.90], [0.78, 0.74], [0.96, 0.46]]],
  'ム': [[[0.44, 0.06], [0.30, 0.50], [0.12, 0.84], [0.80, 0.78]], [[0.64, 0.50], [0.92, 0.95]]],
};

// Rounded polyline: replaces interior corners with n-segment arcs of roughly the given radius.
export function roundPath(pts, radius, n = 3) {
  const out = [pts[0]];
  for (let i = 1; i < pts.length - 1; i++) {
    const p = pts[i];
    const a = sub(pts[i - 1], p);
    const b = sub(pts[i + 1], p);
    const r = Math.min(radius, Math.hypot(...a) * 0.49, Math.hypot(...b) * 0.49);
    const pa = add(p, scale3(norm(a), r));
    const pb = add(p, scale3(norm(b), r));
    for (let k = 0; k <= n; k++) {
      const t = k / n;
      out.push(mix3(mix3(pa, p, t), mix3(p, pb, t), t));
    }
  }
  out.push(pts[pts.length - 1]);
  return out;
}

// Parabolic cable sag between a and b.
export function sagPath(a, b, sag, n = 10) {
  return Array.from({ length: n + 1 }, (_, i) => {
    const t = i / n;
    const p = mix3(a, b, t);
    return [p[0], p[1], p[2] - sag * 4 * t * (1 - t)];
  });
}

export const FRAME = {
  // Local -Y becomes world +Z, so wall() builds floors.
  floor: [[1, 0, 0], [0, 0, 1], [0, -1, 0]],
  // Local axis Z becomes the named world axis.
  zToX: [[0, 0, 1], [0, 1, 0], [-1, 0, 0]],
  zToFront: [[1, 0, 0], [0, 0, -1], [0, 1, 0]],
};

export function rot(axis, deg) {
  const c = Math.cos((deg * Math.PI) / 180);
  const s = Math.sin((deg * Math.PI) / 180);
  if (axis === 'x') return [[1, 0, 0], [0, c, -s], [0, s, c]];
  if (axis === 'y') return [[c, 0, s], [0, 1, 0], [-s, 0, c]];
  return [[c, -s, 0], [s, c, 0], [0, 0, 1]];
}

const mulV = (m, v) => [dot(m[0], v), dot(m[1], v), dot(m[2], v)];
const mulM = (a, b) => a.map((row) => [0, 1, 2].map((j) => row[0] * b[0][j] + row[1] * b[1][j] + row[2] * b[2][j]));

// Box faces with their UV axes. o is a whole-tile UV offset that lays the faces out as an unfolded
// cross, so chamfers keep a positive UV area and MikkTSpace does not split their shared vertices.
const AXES = [
  { key: 'X', n: [1, 0, 0], u: [0, 1, 0], v: [0, 0, 1], o: [1, 0] },
  { key: 'x', n: [-1, 0, 0], u: [0, -1, 0], v: [0, 0, 1], o: [-1, 0] },
  { key: 'Y', n: [0, 1, 0], u: [-1, 0, 0], v: [0, 0, 1], o: [2, 0] },
  { key: 'y', n: [0, -1, 0], u: [1, 0, 0], v: [0, 0, 1], o: [0, 0] },
  { key: 'Z', n: [0, 0, 1], u: [1, 0, 0], v: [0, 1, 0], o: [0, 1] },
  { key: 'z', n: [0, 0, -1], u: [1, 0, 0], v: [0, -1, 0], o: [0, -1] },
];

export class Kit extends MeshBuilder {
  constructor() {
    super();
    this.nv = [];
    this.xf = { m: [[1, 0, 0], [0, 1, 0], [0, 0, 1]], t: [0, 0, 0] };
  }

  // Run fn with a nested local frame (rotation matrix m, translation t).
  at(t, m, fn) {
    const prev = this.xf;
    const mm = m ?? [[1, 0, 0], [0, 1, 0], [0, 0, 1]];
    this.xf = { m: mulM(prev.m, mm), t: add(mulV(prev.m, t), prev.t) };
    fn();
    this.xf = prev;
  }

  vert(p, n) {
    const w = add(mulV(this.xf.m, p), this.xf.t);
    const nn = norm(mulV(this.xf.m, n));
    this.pos.push(w[0], w[1], w[2]);
    this.nv.push(nn[0], nn[1], nn[2]);
    return this.pos.length / 3 - 1;
  }

  // Indexed triangle; drops zero-area faces.
  tri(a, b, c, ua, ub, uc, mat) {
    const at = (i) => [this.pos[i * 3], this.pos[i * 3 + 1], this.pos[i * 3 + 2]];
    if (Math.hypot(...cross(sub(at(b), at(a)), sub(at(c), at(a)))) < 1e-9) return;
    this.fv.push(a, b, c);
    this.fs.push(3);
    this.uvs.push(ua[0], ua[1], ub[0], ub[1], uc[0], uc[1]);
    this.matIdx.push(mat);
  }

  quadIdx(i, uv, mat) {
    this.tri(i[0], i[1], i[2], uv[0], uv[1], uv[2], mat);
    this.tri(i[0], i[2], i[3], uv[0], uv[2], uv[3], mat);
  }

  // Overrides keep MeshBuilder's signature but record normals and honour the local frame.
  addQuad(p0, p1, p2, p3, uv0, uv1, uv2, uv3, mat = 0) {
    const n = cross(sub(p2, p0), sub(p3, p1));
    this.quadIdx([p0, p1, p2, p3].map((p) => this.vert(p, n)), [uv0, uv1, uv2, uv3], mat);
  }

  addTri(p0, p1, p2, uv0, uv1, uv2, mat = 0) {
    const n = cross(sub(p1, p0), sub(p2, p0));
    const i = [p0, p1, p2].map((p) => this.vert(p, n));
    this.tri(i[0], i[1], i[2], uv0, uv1, uv2, mat);
  }

  // Quad showing one atlas rectangle, corners ordered bottom-left, bottom-right, top-right, top-left.
  panel(p0, p1, p2, p3, rect, mat) {
    const [u0, v0, u1, v1] = rect;
    this.addQuad(p0, p1, p2, p3, [u0, v0], [u1, v0], [u1, v1], [u0, v1], mat);
  }

  // Front-facing (-Y) atlas panel.
  front(x0, x1, z0, z1, y, rect, mat) {
    this.panel([x0, y, z0], [x1, y, z0], [x1, y, z1], [x0, y, z1], rect, mat);
  }

  // Chamfered box. skip lists hidden faces: X/x, Y/y, Z/z are the positive/negative sides.
  // rect maps every face into one texture rectangle, unbevelled unless bevelRect is set (lit strips
  // gain nothing from chamfers); otherwise UVs are world-scaled by uv.
  box(x0, x1, y0, y1, z0, z1, b = 0.015, mat = 0, { uv = 0.5, skip = '', rect = null, bevelRect = false } = {}) {
    const lo = [x0, y0, z0];
    const hi = [x1, y1, z1];
    const sizes = [x1 - x0, y1 - y0, z1 - z0];
    const bev = rect && !bevelRect ? 0 : Math.min(b, ...sizes.map((s) => s * 0.42));
    const hop = Math.ceil(Math.max(...lo.map(Math.abs), ...hi.map(Math.abs)) * uv) * 2 + 1;
    const keys = ['x', 'y', 'z'];
    const hidden = (axis, s) => skip.includes(s > 0 ? keys[axis].toUpperCase() : keys[axis]);
    const faces = {};
    const corner = (face, s) => {
      const p = [0, 1, 2].map((k) => {
        const flush = face.n[k] !== 0 || hidden(k, s[k]);
        return (s[k] > 0 ? hi[k] : lo[k]) - (flush ? 0 : s[k] * bev);
      });
      const f = face.key;
      const id = `${s[0]},${s[1]},${s[2]}`;
      let t = [dot(p, face.u) * uv + face.o[0] * hop, dot(p, face.v) * uv + face.o[1] * hop];
      if (rect) {
        const c = scale3(add(lo, hi), 0.5);
        const d = sub(p, c);
        const du = dot(d, face.u) / Math.abs(dot(sizes, face.u)) + 0.5;
        const dv = dot(d, face.v) / Math.abs(dot(sizes, face.v)) + 0.5;
        t = [lerp(rect[0], rect[2], du), lerp(rect[1], rect[3], dv)];
      }
      faces[f][id] = { i: this.vert(p, face.n), t };
    };
    for (const face of AXES) {
      if (skip.includes(face.key)) continue;
      faces[face.key] = {};
      const s = (a, c) => [0, 1, 2].map((k) => face.n[k] + face.u[k] * a + face.v[k] * c);
      const loop = [s(-1, -1), s(1, -1), s(1, 1), s(-1, 1)];
      for (const c of loop) corner(face, c);
      const vs = loop.map((c) => faces[face.key][`${c[0]},${c[1]},${c[2]}`]);
      this.quadIdx(vs.map((v) => v.i), vs.map((v) => v.t), mat);
    }
    if (bev <= 0) return;
    const faceAt = (axis, s) => faces[s > 0 ? keys[axis].toUpperCase() : keys[axis]];
    const emit = (vs, n) => {
      const w = mulV(this.xf.m, n);
      const at = (v) => this.pos.slice(v.i * 3, v.i * 3 + 3);
      const facing = dot(cross(sub(at(vs[1]), at(vs[0])), sub(at(vs[2]), at(vs[0]))), w);
      const o = facing >= 0 ? vs : [...vs].reverse();
      if (o.length === 3) this.tri(o[0].i, o[1].i, o[2].i, o[0].t, o[1].t, o[2].t, mat);
      else this.quadIdx(o.map((v) => v.i), o.map((v) => v.t), mat);
    };
    for (let axis = 0; axis < 3; axis++) {
      const p = (axis + 1) % 3;
      const q = (axis + 2) % 3;
      for (const sp of [-1, 1]) {
        for (const sq of [-1, 1]) {
          const fp = faceAt(p, sp);
          const fq = faceAt(q, sq);
          if (!fp || !fq) continue;
          const id = (sa) => {
            const s = [0, 0, 0];
            s[axis] = sa; s[p] = sp; s[q] = sq;
            return s.join(',');
          };
          const n = [0, 0, 0];
          n[p] = sp; n[q] = sq;
          emit([fp[id(-1)], fp[id(1)], fq[id(1)], fq[id(-1)]], n);
        }
      }
    }
    for (const sx of [-1, 1]) {
      for (const sy of [-1, 1]) {
        for (const sz of [-1, 1]) {
          const f = [faceAt(0, sx), faceAt(1, sy), faceAt(2, sz)];
          if (f.some((v) => !v)) continue;
          const id = [sx, sy, sz].join(',');
          emit(f.map((v) => v[id]), [sx, sy, sz]);
        }
      }
    }
  }

  // Box along the segment a -> b with cross-section w (sideways) by h (up-ish).
  bar(a, b, w, h, bev = 0.006, mat = 0, opts = {}) {
    const f = norm(sub(b, a));
    const len = Math.hypot(...sub(b, a));
    const up = Math.abs(f[2]) < 0.95 ? [0, 0, 1] : [0, 1, 0];
    const side = norm(cross(up, f));
    const top = cross(f, side);
    const m = [0, 1, 2].map((k) => [f[k], side[k], top[k]]);
    this.at(a, m, () => this.box(0, len, -w / 2, w / 2, -h / 2, h / 2, bev, mat, opts));
  }

  // Trim bar in the X-Z plane from [x, z] a to b: w across the facade, d deep, back face against y.
  trim(a, b, y, w, d, bev = 0.01, mat = 0, opts = {}) {
    const f = norm([b[0] - a[0], 0, b[1] - a[1]]);
    const n = cross(f, [0, 1, 0]);
    const m = [0, 1, 2].map((i) => [f[i], i === 1 ? 1 : 0, n[i]]);
    const len = Math.hypot(b[0] - a[0], b[1] - a[1]);
    this.at([a[0], y, a[1]], m, () => this.box(-w * 0.2, len + w * 0.2, -d, 0, -w / 2, w / 2, bev, mat, { skip: 'Y', ...opts }));
  }

  // Front wall (facing -Y at y) with rectangular recesses [x0, x1, z0, z1, depth, back?].
  // back: {rect, mat} fills the recess with an atlas panel; false leaves it open; absent uses mat.
  wall(x0, x1, z0, z1, y, holes, mat, uv = 0.5, revealMat = mat) {
    const cuts = (a, b, i, j) => [...new Set([a, b, ...holes.flatMap((h) => [h[i], h[j]])])].sort((p, q) => p - q);
    const xs = cuts(x0, x1, 0, 1);
    const zs = cuts(z0, z1, 2, 3);
    const q = (p, uvs, m) => this.addQuad(...p, ...uvs.map((t) => [t[0] * uv, t[1] * uv]), m);
    for (let j = 0; j < zs.length - 1; j++) {
      let start = null;
      for (let i = 0; i < xs.length; i++) {
        const cx = (xs[i] + xs[i + 1]) / 2;
        const cz = (zs[j] + zs[j + 1]) / 2;
        const solid = i < xs.length - 1 && !holes.some((h) => cx > h[0] && cx < h[1] && cz > h[2] && cz < h[3]);
        if (solid && start === null) start = xs[i];
        if (!solid && start !== null) {
          const e = xs[i];
          q([[start, y, zs[j]], [e, y, zs[j]], [e, y, zs[j + 1]], [start, y, zs[j + 1]]],
            [[start, zs[j]], [e, zs[j]], [e, zs[j + 1]], [start, zs[j + 1]]], mat);
          start = null;
        }
      }
    }
    for (const [a, b, c, d, depth, back] of holes) {
      const k = y + depth;
      q([[a, y, c], [a, k, c], [a, k, d], [a, y, d]], [[y, c], [k, c], [k, d], [y, d]], revealMat);
      q([[b, k, c], [b, y, c], [b, y, d], [b, k, d]], [[k, c], [y, c], [y, d], [k, d]], revealMat);
      q([[a, y, c], [b, y, c], [b, k, c], [a, k, c]], [[a, y], [b, y], [b, k], [a, k]], revealMat);
      q([[a, k, d], [b, k, d], [b, y, d], [a, y, d]], [[a, k], [b, k], [b, y], [a, y]], revealMat);
      if (back === false) continue;
      if (back) this.front(a, b, c, d, k, back.rect, back.mat);
      else q([[a, k, c], [b, k, c], [b, k, d], [a, k, d]], [[a, c], [b, c], [b, d], [a, d]], revealMat);
    }
  }

  // Strip with profile [[y, z], ...] swept along X. Smooth across the profile; faces the side to the
  // left of the profile direction as seen from +X.
  sweep(profile, x0, x1, mat, uv = 0.5) {
    const n = profile.map((_, i) => {
      const a = profile[Math.max(0, i - 1)];
      const b = profile[Math.min(profile.length - 1, i + 1)];
      return [0, -(b[1] - a[1]), b[0] - a[0]];
    });
    let s = 0;
    let prev = null;
    profile.forEach(([y, z], i) => {
      if (i) s += Math.hypot(y - profile[i - 1][0], z - profile[i - 1][1]);
      const cur = [this.vert([x0, y, z], n[i]), this.vert([x1, y, z], n[i])];
      if (prev) {
        this.quadIdx([prev.v[0], prev.v[1], cur[1], cur[0]],
          [[x0 * uv, prev.s * uv], [x1 * uv, prev.s * uv], [x1 * uv, s * uv], [x0 * uv, s * uv]], mat);
      }
      prev = { v: cur, s };
    });
  }

  // Convex polygon [[y, z], ...] (counter-clockwise seen from +X) extruded along X.
  prism(poly, x0, x1, mat, uv = 0.5) {
    poly.forEach(([ya, za], i) => {
      const [yb, zb] = poly[(i + 1) % poly.length];
      const l = Math.hypot(yb - ya, zb - za) * uv;
      this.addQuad([x0, ya, za], [x0, yb, zb], [x1, yb, zb], [x1, ya, za], [0, x0 * uv], [l, x0 * uv], [l, x1 * uv], [0, x1 * uv], mat);
    });
    for (let i = 1; i < poly.length - 1; i++) {
      const [a, b, c] = [poly[0], poly[i], poly[i + 1]];
      const t = (p) => [p[0] * uv, p[1] * uv];
      this.addTri([x1, ...a], [x1, ...b], [x1, ...c], t(a), t(b), t(c), mat);
      this.addTri([x0, ...a], [x0, ...c], [x0, ...b], t(a), t(c), t(b), mat);
    }
  }

  // Welded round tube along a polyline.
  tube(pts, r, seg, mat, { uv = 0.5, rect = null, caps = false } = {}) {
    let up = null;
    const rings = [];
    let s = 0;
    const total = pts.reduce((t, p, i) => (i ? t + Math.hypot(...sub(p, pts[i - 1])) : 0), 0) || 1;
    pts.forEach((p, i) => {
      if (i) s += Math.hypot(...sub(p, pts[i - 1]));
      const f = norm(sub(pts[Math.min(i + 1, pts.length - 1)], pts[Math.max(i - 1, 0)]));
      const ref = up ?? (Math.abs(f[2]) < 0.9 ? [0, 0, 1] : [0, 1, 0]);
      up = norm(sub(ref, scale3(f, dot(ref, f))));
      const side = cross(f, up);
      const ring = [];
      for (let k = 0; k <= seg; k++) {
        const a = (k / seg) * Math.PI * 2;
        const n = add(scale3(side, Math.cos(a)), scale3(up, Math.sin(a)));
        const t = rect
          ? [lerp(rect[0], rect[2], k / seg), lerp(rect[1], rect[3], s / total)]
          : [(k / seg) * Math.max(1, Math.round(r * 12)) * 0.5, s * uv];
        ring.push({ i: this.vert(add(p, scale3(n, r)), n), t });
      }
      rings.push({ ring, f, p });
    });
    for (let j = 0; j < rings.length - 1; j++) {
      for (let k = 0; k < seg; k++) {
        const q = [rings[j].ring[k + 1], rings[j].ring[k], rings[j + 1].ring[k], rings[j + 1].ring[k + 1]];
        this.quadIdx(q.map((v) => v.i), q.map((v) => v.t), mat);
      }
    }
    if (!caps) return;
    for (const [end, dir] of [[rings[0], -1], [rings[rings.length - 1], 1]]) {
      const n = scale3(end.f, dir);
      const vs = end.ring.slice(0, seg).map((v, k) => {
        const a = (k / seg) * Math.PI * 2;
        const [cu, cv] = [Math.cos(a) * 0.5 + 0.5, Math.sin(a) * 0.5 + 0.5];
        const t = rect ? [lerp(rect[0], rect[2], cu), lerp(rect[1], rect[3], cv)] : [cu * r * 2 * uv, cv * r * 2 * uv];
        return { i: this.vert(this.localOf(v.i), n), t };
      });
      for (let k = 1; k < seg - 1; k++) {
        const o = dir < 0 ? [vs[0], vs[k], vs[k + 1]] : [vs[0], vs[k + 1], vs[k]];
        this.tri(o[0].i, o[1].i, o[2].i, o[0].t, o[1].t, o[2].t, mat);
      }
    }
  }

  // World vertex back into the current local frame (rotations only, so the inverse is the transpose).
  localOf(i) {
    const d = sub(this.pos.slice(i * 3, i * 3 + 3), this.xf.t);
    const m = this.xf.m;
    return [0, 1, 2].map((k) => m[0][k] * d[0] + m[1][k] * d[1] + m[2][k] * d[2]);
  }

  // Lathe [[radius, z], ...] around local Z. Edges sharper than crease degrees stay hard.
  // phase rotates the segments (0.5 puts flats, not corners, on the axes).
  turn(profile, seg, mat, { uv = 0.5, rect = null, crease = 35, phase = 0, facet = false } = {}) {
    const segs = [];
    for (let j = 0; j < profile.length - 1; j++) {
      const dr = profile[j + 1][0] - profile[j][0];
      const dz = profile[j + 1][1] - profile[j][1];
      const l = Math.hypot(dr, dz) || 1;
      segs.push({ n: [dz / l, -dr / l], l });
    }
    const cosC = Math.cos((crease * Math.PI) / 180);
    const blend = (a, b) => (b && a.n[0] * b.n[0] + a.n[1] * b.n[1] > cosC ? [a.n[0] + b.n[0], a.n[1] + b.n[1]] : a.n);
    const total = segs.reduce((t, s) => t + s.l, 0);
    const rmax = Math.max(...profile.map((p) => p[0]));
    const wraps = Math.max(1, Math.round(rmax * Math.PI * 2 * uv));
    const ringUv = (k, s) => (rect
      ? [lerp(rect[0], rect[2], k / seg), lerp(rect[1], rect[3], s / total)]
      : [(k / seg) * wraps, s * uv]);
    const ang = (k) => ((k + phase) / seg) * Math.PI * 2;
    let s = 0;
    let shared = null;
    segs.forEach((g, j) => {
      const nA = blend(g, segs[j - 1]);
      const nB = blend(g, segs[j + 1]);
      const make = ([r, z], n, k, a) => this.vert([r * Math.cos(ang(k)), r * Math.sin(ang(k)), z], [n[0] * Math.cos(a), n[0] * Math.sin(a), n[1]]);
      if (facet) {
        for (let k = 0; k < seg; k++) {
          const a = ang(k + 0.5);
          const i = [make(profile[j], nA, k, a), make(profile[j], nA, k + 1, a), make(profile[j + 1], nB, k + 1, a), make(profile[j + 1], nB, k, a)];
          this.quadIdx(i, [ringUv(k, s), ringUv(k + 1, s), ringUv(k + 1, s + g.l), ringUv(k, s + g.l)], mat);
        }
      } else {
        const ring = (p, n) => Array.from({ length: seg + 1 }, (_, k) => make(p, n, k, ang(k)));
        const lo = shared ?? ring(profile[j], nA);
        const hi = ring(profile[j + 1], nB);
        for (let k = 0; k < seg; k++) {
          this.quadIdx([lo[k], lo[k + 1], hi[k + 1], hi[k]],
            [ringUv(k, s), ringUv(k + 1, s), ringUv(k + 1, s + g.l), ringUv(k, s + g.l)], mat);
        }
        shared = nB === g.n ? null : hi;
      }
      s += g.l;
    });
  }

  // Capped cylinder with a small rim chamfer from z0 to z1 at (x, y).
  post(x, y, z0, z1, r, seg, mat, opts = {}) {
    const c = Math.min(r * 0.18, (z1 - z0) * 0.3);
    const p = [[r - c, z0], [r, z0 + c], [r, z1 - c], [r - c, z1], [0, z1]];
    this.at([x, y, 0], null, () => this.turn(p, seg, mat, opts));
  }

  // Hex bolt head on a front (-Y) surface.
  bolt(x, y, z, r = 0.022, mat = 0) {
    this.at([x, y, z], FRAME.zToFront, () => this.turn([[r, 0], [r * 0.8, r * 0.6], [0, r * 0.7]], 6, mat, { crease: 95 }));
  }

  async finish(name, materials) {
    // Drop vertices orphaned by skipped or degenerate faces, then upload with explicit normals.
    const map = new Map();
    const pos = [];
    const nrm = [];
    const fv = this.fv.map((i) => {
      if (!map.has(i)) {
        map.set(i, pos.length / 3);
        pos.push(...this.pos.slice(i * 3, i * 3 + 3));
        nrm.push(this.nv.slice(i * 3, i * 3 + 3));
      }
      return map.get(i);
    });
    this.pos = pos;
    this.fv = fv;
    const ob = await this.upload(name, materials);
    const me = ob.data;
    me.polygons.foreach_set('use_smooth', new Array(me.polygons.length).fill(true));
    me.normals_split_custom_set_from_vertices(nrm);
    me.update();
    return ob;
  }
}

// ---------------------------------------------------------------------------------------------
// Tileable surface materials. Channels are quantized a little so the PNGs stay small.

const step = (v, n) => Math.round(clamp01(v) * n) / n;

function bakeSurface(name, size, sample, { bump = 3, material = {} } = {}) {
  const [W, H] = Array.isArray(size) ? size : [size, size];
  const albedo = allocPixels(W, H);
  const orm = allocPixels(W, H);
  const height = new Float32Array(W * H);
  for (let y = 0; y < H; y++) {
    for (let x = 0; x < W; x++) {
      const s = sample((x + 0.5) / W, (y + 0.5) / H);
      setPixel(albedo, W, x, y, step(s.rgb[0], 85), step(s.rgb[1], 85), step(s.rgb[2], 85));
      setPixel(orm, W, x, y, step(s.ao ?? 1, 15), step(s.rough, 42), step(s.metal ?? 0, 15));
      height[y * W + x] = s.h;
    }
  }
  const normal = heightToNormal(height, W, H, bump, true);
  for (let i = 0; i < normal.length; i++) {
    if (i % 4 < 2) normal[i] = (128 + Math.round((normal[i] - 0.5) * 60) * 4) / 255;
    else if (i % 4 === 2) normal[i] = step(normal[i], 51);
  }
  const mat = buildPbrMaterial({
    name,
    albedoImg: makePackedImage(`${name}_albedo`, W, H, albedo, 'sRGB'),
    ormImg: makePackedImage(`${name}_orm`, W, H, orm, 'Non-Color'),
    normalImg: makePackedImage(`${name}_normal`, W, H, normal, 'Non-Color'),
    ...material,
  });
  return mat;
}
export { bakeSurface };

export function setCoat(mat, weight, roughness) {
  const bsdf = mat.node_tree.nodes.get('Principled BSDF');
  bsdf.inputs.get('Coat Weight').default_value = weight;
  bsdf.inputs.get('Coat Roughness').default_value = roughness;
  return mat;
}

// Board-formed, rain-streaked concrete with form-tie holes and pour lines. One tile covers 2 m.
export function concrete(name, { tint = [0.36, 0.37, 0.40], ribs = 8, size = 128, seed = 11, wet = 0.0 } = {}) {
  return bakeSurface(name, size, (u, v) => {
    const macro = fbm2(u, v, 3, 4, seed);
    const grain = fbm2(u, v, 32, 2, seed + 5);
    const streak = fbm2(u, v * 0.25, 20, 2, seed + 9);
    const rib = (u * ribs) % 1;
    const groove = ribs ? smoothstep(0.02, 0.12, Math.min(rib, 1 - rib)) : 1;
    const board = ribs ? hash2(Math.floor(u * ribs), 3, seed) : 0.5;
    const pv = (v * 2) % 1;
    const pour = smoothstep(0.006, 0.03, Math.min(pv, 1 - pv));
    const tx = ((u * ribs) % 4) - 2;
    const ty = (((v * 2) % 1) - 0.5) * (ribs / 2);
    const tie = ribs ? smoothstep(0.10, 0.17, Math.hypot(tx, ty)) : 1;
    const k = lerp(0.52, 1, groove) * lerp(0.6, 1, pour) * lerp(0.3, 1, tie);
    const stain = smoothstep(0.52, 0.76, streak) * 0.20;
    const l = k * (0.80 + (macro - 0.5) * 0.45 + (grain - 0.5) * 0.18 + (board - 0.5) * 0.14 - stain);
    return {
      h: clamp01(0.25 + groove * 0.35 * tie + pour * 0.14 + (grain - 0.5) * 0.14 + board * 0.05),
      rgb: [tint[0] * l * (1 + stain * 0.25), tint[1] * l, tint[2] * l * (1 - stain * 0.1)],
      ao: lerp(0.45, 1, groove * tie) * lerp(0.7, 1, pour),
      rough: clamp01(0.86 - wet - stain * 0.5 + (grain - 0.5) * 0.18),
    };
  }, { bump: 3.6 });
}

// Weathered metal: brushed grain, scratches, edge grime and optional rust. One tile covers 2 m.
export function metal(name, { base = [0.26, 0.28, 0.32], metallic = 0.9, rough = 0.40, rust = 0.0, size = 64, seed = 31, seams = 0, coat = 0 } = {}) {
  const mat = bakeSurface(name, size, (u, v) => {
    const macro = fbm2(u, v, 4, 3, seed);
    const brush = fbm2(u * 0.25, v, 32, 2, seed + 3);
    const fine = fbm2(u, v, 24, 2, seed + 7);
    const oxide = rust * smoothstep(0.52, 0.72, macro * 0.7 + fine * 0.3);
    let line = 1;
    let bolt = 0;
    if (seams) {
      const fu = (u * seams) % 1;
      const fv = (v * seams) % 1;
      const du = Math.min(fu, 1 - fu);
      const dv = Math.min(fv, 1 - fv);
      line = smoothstep(0.008, 0.03, Math.min(du, dv));
      bolt = 1 - smoothstep(0.018, 0.034, Math.hypot(du - 0.075, dv - 0.075));
    }
    const l = (0.78 + (macro - 0.5) * 0.5 + (brush - 0.5) * 0.26) * lerp(0.35, 1, line) * (1 + bolt * 0.55);
    return {
      h: clamp01(0.35 + (brush - 0.5) * 0.12 + (macro - 0.5) * 0.2 + line * 0.3 + bolt * 0.35 - oxide * 0.12),
      rgb: mix3(scale3(base, l), [0.36 * l, 0.17 * l, 0.08 * l], oxide),
      ao: lerp(0.5, 1, line),
      rough: clamp01(rough + (macro - 0.5) * 0.30 + (fine - 0.5) * 0.12 + oxide * 0.35),
      metal: metallic * (1 - oxide * 0.8),
    };
  }, { bump: 2.6 });
  return coat ? setCoat(mat, coat, 0.12) : mat;
}

// ---------------------------------------------------------------------------------------------
// Emissive atlas. Cells draw in their own units (usually metres), x right and y up.

function segDist(px, py, a, b) {
  const dx = b[0] - a[0];
  const dy = b[1] - a[1];
  const t = clamp01(((px - a[0]) * dx + (py - a[1]) * dy) / (dx * dx + dy * dy || 1));
  return Math.hypot(px - a[0] - dx * t, py - a[1] - dy * t);
}

class Cell {
  constructor(atlas, x, y, w, h, W, H) {
    this.px = atlas.px;
    this.stride = atlas.w;
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.W = W;
    this.H = H;
  }

  // Visit pixels overlapping the unit-space bounds; fn(ux, uy, rgb) returns the new colour.
  each(x0, y0, x1, y1, fn) {
    const { px, stride, w, h, W, H } = this;
    const ax = Math.max(0, Math.floor((x0 / W) * w));
    const bx = Math.min(w, Math.ceil((x1 / W) * w));
    const ay = Math.max(0, Math.floor((y0 / H) * h));
    const by = Math.min(h, Math.ceil((y1 / H) * h));
    for (let j = ay; j < by; j++) {
      for (let i = ax; i < bx; i++) {
        const o = ((this.y + j) * stride + this.x + i) * 4;
        const c = fn(((i + 0.5) / w) * W, ((j + 0.5) / h) * H, [px[o], px[o + 1], px[o + 2]]);
        px[o] = clamp01(c[0]); px[o + 1] = clamp01(c[1]); px[o + 2] = clamp01(c[2]);
      }
    }
    return this;
  }

  fill(fn) {
    return this.each(0, 0, this.W, this.H, typeof fn === 'function' ? fn : () => fn);
  }

  rect(x0, y0, x1, y1, c) {
    const ex = this.W / this.w / 2;
    const ey = this.H / this.h / 2;
    return this.each(x0 - ex, y0 - ey, x1 + ex, y1 + ey, (x, y, old) => {
      const k = clamp01((Math.min(x - x0, x1 - x) + ex) / (2 * ex)) * clamp01((Math.min(y - y0, y1 - y) + ey) / (2 * ey));
      return mix3(old, c, k);
    });
  }

  disc(cx, cy, r, c, ry = r) {
    const e = this.W / this.w / r;
    return this.each(cx - r * 1.2, cy - ry * 1.2, cx + r * 1.2, cy + ry * 1.2, (x, y, old) => (
      mix3(old, c, clamp01((1 - Math.hypot((x - cx) / r, (y - cy) / ry)) / e + 0.5))));
  }

  // Additive soft light.
  light(cx, cy, r, c, ry = r) {
    return this.each(cx - r, cy - ry, cx + r, cy + ry, (x, y, old) => {
      const k = clamp01(1 - Math.hypot((x - cx) / r, (y - cy) / ry));
      return add(old, scale3(c, k * k));
    });
  }

  // Neon tube: hot white core, saturated glass that dims toward its rim, soft wall halo. The dimmer
  // rim keeps the hue readable after filmic tone mapping at high emissive strength.
  neon(pts, r, c, { halo = 3.0, haloGain = 0.30, core = 0.30, close = false } = {}) {
    const line = close ? [...pts, pts[0]] : pts;
    const reach = r * (1 + halo * 1.6);
    const aa = Math.max(this.W / this.w, this.H / this.h) * 0.5;
    const xs = line.map((p) => p[0]);
    const ys = line.map((p) => p[1]);
    return this.each(Math.min(...xs) - reach, Math.min(...ys) - reach, Math.max(...xs) + reach, Math.max(...ys) + reach, (x, y, old) => {
      let d = Infinity;
      for (let i = 0; i < line.length - 1; i++) d = Math.min(d, segDist(x, y, line[i], line[i + 1]));
      const tube = clamp01((r - d) / aa / 2 + 0.5);
      const hot = clamp01((r * core - d) / Math.max(aa * 2, r * 0.3) + 0.5);
      const fall = clamp01(1 - (d - r) / (r * halo * 1.6));
      const lit = mix3(scale3(c, haloGain * fall * fall), mix3(scale3(c, lerp(1, 0.74, clamp01(d / r))), [1, 1, 1], hot * 0.92), tube);
      return [Math.max(old[0], lit[0]), Math.max(old[1], lit[1]), Math.max(old[2], lit[2])];
    });
  }

  glyph(ch, x, y, w, h, r, c, opts) {
    for (const s of GLYPHS[ch]) this.neon(s.map((p) => [x + p[0] * w, y + (1 - p[1]) * h]), r, c, opts);
    return this;
  }

  frame(inset, r, c, chamfer = 0, opts) {
    const [a, b, C, D] = [inset, inset, this.W - inset, this.H - inset];
    const k = chamfer;
    const pts = k
      ? [[a + k, b], [C - k, b], [C, b + k], [C, D - k], [C - k, D], [a + k, D], [a, D - k], [a, b + k]]
      : [[a, b], [C, b], [C, D], [a, D]];
    return this.neon(pts, r, c, { ...opts, close: true });
  }
}

export class Atlas {
  constructor(w, h = w) {
    this.w = w;
    this.h = h;
    this.px = allocPixels(w, h);
    this.cells = {};
    this.swatchX = 0;
  }

  // Pixel rectangle with y measured from the bottom row; W x H is the drawing space.
  cell(name, x, y, w, h, W = w, H = h) {
    if (x + w > this.w || y + h > this.h) throw new Error(`atlas cell ${name} is out of bounds`);
    const c = new Cell(this, x, y, w, h, W, H);
    this.cells[name] = c;
    return c;
  }

  // Solid colours live in an 8 px strip along the bottom edge.
  swatch(name, c) {
    const cell = this.cell(name, this.swatchX, 0, 8, 8).fill(c);
    this.swatchX += 8;
    return cell;
  }

  rect(name, inset = name in this.cells && this.cells[name].w <= 8 ? 2.5 : 0.6) {
    const c = this.cells[name];
    return [(c.x + inset) / this.w, (c.y + inset) / this.h, (c.x + c.w - inset) / this.w, (c.y + c.h - inset) / this.h];
  }

  material(name, strength, { roughness = 0.32, base = [0.012, 0.013, 0.018, 1] } = {}) {
    for (let i = 0; i < this.px.length; i++) if (i % 4 !== 3) this.px[i] = step(this.px[i], 51);
    return buildPbrMaterial({
      name,
      baseColor: base,
      roughness,
      metallic: 0,
      emissiveImg: makePackedImage(`${name}_emissive`, this.w, this.h, this.px, 'sRGB'),
      emissiveStrength: strength,
      extension: 'EXTEND',
    });
  }
}

// Recipe tail: bake the mesh and write the GLB.
export async function exportAsset(kit, name, file, materials, params) {
  const ob = await kit.finish(name, materials);
  const out = params?.out ?? `assets/showcase/cyberpunk/${file}.glb`;
  const exp = await exportGlbWithTextures(out, [ob]);
  return { out: exp.filepath, materials: ob.data.materials.length, triangles: ob.data.polygons.length, vertices: ob.data.vertices.length };
}
