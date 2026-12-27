// Shared Baku kit for the Slice 10 showcase packs (cozy_*, shrine_*, diorama_* recipes).
// Builds on pbr_tex.js with:
//   - Geo: a MeshBuilder with chamfered/tapered boxes, oriented beams, lathes, noisy blobs,
//     swept tubes and bevelled prisms. Every face gets outward winding and a non-mirrored planar
//     UV frame (U horizontal, V up the face) in metres * uvScale, so slopes, walls and floors
//     tile without stretching and tangents stay well defined.
//   - paintMaterial: one per-pixel callback paints albedo, ORM, height->normal and optional
//     emissive into packed PNGs and wires a glTF-ready Principled BSDF, with optional clearcoat,
//     transmission, IOR and sheen set directly on the BSDF.
//   - An accent atlas: 4x4 flat PBR swatches (brass, iron, blossoms, leaves, ...) for tiny
//     details, addressed with Geo.region(), so small parts never cost an extra material.
//   - finishMesh: weld, triangulate and smooth by angle, so chamfers read as crisp bevels while
//     spheres, lathes and tubes shade smoothly.

import {
  MeshBuilder, allocPixels, buildPbrMaterial, clamp01, fbm2, hash2, heightToNormal, lerp,
  makePackedImage, setPixel, smoothstep, valueNoise2,
} from './pbr_tex.js';

export { clamp01, fbm2, hash2, lerp, smoothstep, valueNoise2 };

export const TAU = Math.PI * 2;

export const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
export const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
export const mul = (a, s) => [a[0] * s, a[1] * s, a[2] * s];
export const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
export const cross = (a, b) => [
  a[1] * b[2] - a[2] * b[1],
  a[2] * b[0] - a[0] * b[2],
  a[0] * b[1] - a[1] * b[0],
];
export const vlen = (a) => Math.hypot(a[0], a[1], a[2]);
export const norm = (a) => {
  const l = vlen(a) || 1;
  return [a[0] / l, a[1] / l, a[2] / l];
};
export const mix3 = (a, b, t) => [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];

function newell(pts) {
  let nx = 0, ny = 0, nz = 0;
  for (let i = 0; i < pts.length; i++) {
    const a = pts[i];
    const b = pts[(i + 1) % pts.length];
    nx += (a[1] - b[1]) * (a[2] + b[2]);
    ny += (a[2] - b[2]) * (a[0] + b[0]);
    nz += (a[0] - b[0]) * (a[1] + b[1]);
  }
  return [nx, ny, nz];
}

function centroid(pts) {
  let c = [0, 0, 0];
  for (const p of pts) c = add(c, p);
  return mul(c, 1 / pts.length);
}

// Non-mirrored tangent frame: U horizontal along the face, V up the face (U x V = n).
export function frameFor(n) {
  if (Math.abs(n[2]) > 0.95) {
    const U = [1, 0, 0];
    return [U, norm(cross(n, U))];
  }
  const U = norm(cross([0, 0, 1], n));
  return [U, cross(n, U)];
}

// Rotation of the X/Y axes about Z by yaw radians.
export function yawAxes(yaw) {
  const c = Math.cos(yaw), s = Math.sin(yaw);
  return [[c, s, 0], [-s, c, 0], [0, 0, 1]];
}

// Right-handed orthonormal basis [A, B, n] whose third axis is n.
export function basisFromZ(n) {
  n = norm(n);
  const A = norm(Math.abs(n[2]) < 0.95 ? cross([0, 0, 1], n) : cross([0, 1, 0], n));
  return [A, cross(n, A), n];
}

// Deterministic smooth noise on a direction, roughly in [-1, 1].
export function dirNoise(d, seed, freq = 2.0, octaves = 5) {
  let sum = 0, normSum = 0;
  for (let k = 0; k < octaves; k++) {
    const a = hash2(k, 1, seed) * TAU;
    const b = Math.acos(hash2(k, 2, seed) * 2 - 1);
    const axis = [Math.sin(b) * Math.cos(a), Math.sin(b) * Math.sin(a), Math.cos(b)];
    const ph = hash2(k, 3, seed) * TAU;
    const w = 1 / (1 + k * 0.6);
    sum += Math.sin(dot(d, axis) * freq * (1 + k * 0.73) + ph) * w;
    normSum += w;
  }
  return sum / normSum;
}

// Periodic cellular (Worley) noise on [0, 1)^2: nearest/second distances in cell units and id.
export function cell2(u, v, period, seed, jitter = 0.8) {
  const px = u * period, py = v * period;
  const ix = Math.floor(px), iy = Math.floor(py);
  let f1 = 9, f2 = 9, id = 0, cx1 = 0, cy1 = 0;
  for (let dy = -1; dy <= 1; dy++) {
    for (let dx = -1; dx <= 1; dx++) {
      const cx = ix + dx, cy = iy + dy;
      const wx = ((cx % period) + period) % period;
      const wy = ((cy % period) + period) % period;
      const fx = cx + 0.5 + (hash2(wx, wy, seed) - 0.5) * jitter;
      const fy = cy + 0.5 + (hash2(wx, wy, seed + 31) - 0.5) * jitter;
      const d = Math.hypot(fx - px, fy - py);
      if (d < f1) {
        f2 = f1;
        f1 = d;
        id = hash2(wx, wy, seed + 77);
        cx1 = fx;
        cy1 = fy;
      } else if (d < f2) {
        f2 = d;
      }
    }
  }
  return { f1, f2, id, dx: px - cx1, dy: py - cy1 };
}

// ---------------------------------------------------------------------------------------------
// Geometry
// ---------------------------------------------------------------------------------------------

function polyArea2(poly) {
  let a = 0;
  for (let i = 0; i < poly.length; i++) {
    const p = poly[i], q = poly[(i + 1) % poly.length];
    a += p[0] * q[1] - q[0] * p[1];
  }
  return a * 0.5;
}

// Miter offset of a simple 2D polygon; d > 0 grows it, d < 0 shrinks it.
export function offsetPoly(poly, d) {
  const sgn = polyArea2(poly) > 0 ? 1 : -1;
  const n = poly.length;
  const out = [];
  for (let i = 0; i < n; i++) {
    const p0 = poly[(i - 1 + n) % n], p1 = poly[i], p2 = poly[(i + 1) % n];
    const e1 = [p1[0] - p0[0], p1[1] - p0[1]];
    const e2 = [p2[0] - p1[0], p2[1] - p1[1]];
    const l1 = Math.hypot(e1[0], e1[1]) || 1, l2 = Math.hypot(e2[0], e2[1]) || 1;
    const n1 = [sgn * e1[1] / l1, -sgn * e1[0] / l1];
    const n2 = [sgn * e2[1] / l2, -sgn * e2[0] / l2];
    let m = [n1[0] + n2[0], n1[1] + n2[1]];
    const ml = Math.hypot(m[0], m[1]) || 1;
    m = [m[0] / ml, m[1] / ml];
    const k = d / Math.max(0.35, m[0] * n1[0] + m[1] * n1[1]);
    out.push([p1[0] + m[0] * k, p1[1] + m[1] * k]);
  }
  return out;
}

export class Geo extends MeshBuilder {
  // Optional per-section vertex tally (pre-weld corners) for budgeting: g.tag('windows').
  // Enable with g.tally = {} (recipes do so when params.debug is set).
  tag(name) {
    const prev = this.curTag;
    this.curTag = name;
    return prev;
  }

  addQuad(...args) {
    super.addQuad(...args);
    if (this.tally) this.tally[this.curTag] = (this.tally[this.curTag] ?? 0) + 4;
  }

  addTri(...args) {
    super.addTri(...args);
    if (this.tally) this.tally[this.curTag] = (this.tally[this.curTag] ?? 0) + 3;
  }

  // Planar polygon in the given winding with frame-projected UVs (or explicit uvs).
  poly(pts, mat = 0, s = 1, uvs = null) {
    const n = norm(newell(pts));
    if (!uvs) {
      const [U, V] = frameFor(n);
      uvs = pts.map((p) => [dot(p, U) * s, dot(p, V) * s]);
    }
    const base = this.pos.length / 3;
    for (let i = 0; i < pts.length; i++) {
      const p = pts[i];
      this.pos.push(p[0], p[1], p[2]);
      this.fv.push(base + i);
      this.uvs.push(uvs[i][0], uvs[i][1]);
    }
    this.fs.push(pts.length);
    this.matIdx.push(mat);
    if (this.tally) this.tally[this.curTag] = (this.tally[this.curTag] ?? 0) + pts.length;
  }

  // Polygon flipped if needed so its normal faces along hint.
  polyN(pts, hint, mat = 0, s = 1, uvs = null) {
    if (dot(newell(pts), hint) < 0) {
      pts = pts.slice().reverse();
      if (uvs) uvs = uvs.slice().reverse();
    }
    this.poly(pts, mat, s, uvs);
  }

  // Remap the UVs of everything fn() emits into rect [u0, v0, u1, v1] (atlas swatches).
  region(rect, fn) {
    const start = this.uvs.length;
    fn();
    let umin = 1e9, umax = -1e9, vmin = 1e9, vmax = -1e9;
    for (let i = start; i < this.uvs.length; i += 2) {
      umin = Math.min(umin, this.uvs[i]);
      umax = Math.max(umax, this.uvs[i]);
      vmin = Math.min(vmin, this.uvs[i + 1]);
      vmax = Math.max(vmax, this.uvs[i + 1]);
    }
    const du = umax - umin || 1, dv = vmax - vmin || 1;
    for (let i = start; i < this.uvs.length; i += 2) {
      this.uvs[i] = rect[0] + ((this.uvs[i] - umin) / du) * (rect[2] - rect[0]);
      this.uvs[i + 1] = rect[1] + ((this.uvs[i + 1] - vmin) / dv) * (rect[3] - rect[1]);
    }
  }

  // Chamfered box about center c with orthonormal axes and half extents h.
  // opts.taper = [kx, ky] scales the +local-z end; opts.uvFor(pts, n) may return explicit UVs.
  cboxA(c, axes, h, ch, mat = 0, s = 1, opts = {}) {
    const [hx, hy, hz] = h;
    ch = Math.min(ch, 0.45 * Math.min(hx, hy, hz));
    const taper = opts.taper ?? [1, 1];
    const L = (x, y, z) => {
      const t = (z / hz + 1) * 0.5;
      x *= lerp(1, taper[0], t);
      y *= lerp(1, taper[1], t);
      return add(c, add(add(mul(axes[0], x), mul(axes[1], y)), mul(axes[2], z)));
    };
    const F = (pts) => {
      if (dot(newell(pts), sub(centroid(pts), c)) < 0) pts = pts.slice().reverse();
      const n = norm(newell(pts));
      this.poly(pts, mat, s, opts.uvFor ? opts.uvFor(pts, n) : null);
    };
    // Elongated boxes only chamfer their long edges: an octagonal prism along the long axis
    // keeps the bevelled silhouette at half the vertices of a fully chamfered box.
    const order = [0, 1, 2].sort((i, j) => h[j] - h[i]);
    if (ch > 1e-6 && !opts.taper && !opts.uvFor && !opts.full && h[order[0]] >= 2 * h[order[1]]) {
      const [li, ai, bi] = order;
      const ha = h[ai], hb = h[bi];
      const oct = [[ha, -hb + ch], [ha, hb - ch], [ha - ch, hb], [-ha + ch, hb], [-ha, hb - ch], [-ha, -hb + ch], [-ha + ch, -hb], [ha - ch, -hb]];
      this.prism(oct, c, axes[ai], axes[bi], axes[li], -h[li], h[li], mat, s);
      return;
    }
    const S = [-1, 1];
    if (ch <= 1e-6) {
      const P = (sx, sy, sz) => L(sx * hx, sy * hy, sz * hz);
      for (const sx of S) F([P(sx, -1, -1), P(sx, 1, -1), P(sx, 1, 1), P(sx, -1, 1)]);
      for (const sy of S) F([P(-1, sy, -1), P(1, sy, -1), P(1, sy, 1), P(-1, sy, 1)]);
      for (const sz of S) F([P(-1, -1, sz), P(1, -1, sz), P(1, 1, sz), P(-1, 1, sz)]);
      return;
    }
    const VX = (sx, sy, sz) => L(sx * hx, sy * (hy - ch), sz * (hz - ch));
    const VY = (sx, sy, sz) => L(sx * (hx - ch), sy * hy, sz * (hz - ch));
    const VZ = (sx, sy, sz) => L(sx * (hx - ch), sy * (hy - ch), sz * hz);
    for (const sx of S) F([VX(sx, -1, -1), VX(sx, 1, -1), VX(sx, 1, 1), VX(sx, -1, 1)]);
    for (const sy of S) F([VY(-1, sy, -1), VY(1, sy, -1), VY(1, sy, 1), VY(-1, sy, 1)]);
    for (const sz of S) F([VZ(-1, -1, sz), VZ(1, -1, sz), VZ(1, 1, sz), VZ(-1, 1, sz)]);
    for (const a of S) {
      for (const b of S) {
        F([VX(a, b, -1), VX(a, b, 1), VY(a, b, 1), VY(a, b, -1)]);
        F([VX(a, -1, b), VX(a, 1, b), VZ(a, 1, b), VZ(a, -1, b)]);
        F([VY(-1, a, b), VY(1, a, b), VZ(1, a, b), VZ(-1, a, b)]);
        for (const cc of S) F([VX(a, b, cc), VY(a, b, cc), VZ(a, b, cc)]);
      }
    }
  }

  // Axis-aligned chamfered box from ranges.
  cbox(x0, x1, y0, y1, z0, z1, ch, mat = 0, s = 1, opts = {}) {
    this.cboxA(
      [(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2],
      [[1, 0, 0], [0, 1, 0], [0, 0, 1]],
      [(x1 - x0) / 2, (y1 - y0) / 2, (z1 - z0) / 2],
      ch, mat, s, opts,
    );
  }

  // Chamfered box rotated by yaw about Z.
  cboxYaw(c, h, yaw, ch, mat = 0, s = 1, opts = {}) {
    this.cboxA(c, yawAxes(yaw), h, ch, mat, s, opts);
  }

  // Chamfered beam from a to b; hw across, hh along the up-ish axis.
  beam(a, b, hw, hh, ch, mat = 0, s = 1, up = [0, 0, 1]) {
    const f = norm(sub(b, a));
    let r = cross(f, up);
    if (vlen(r) < 1e-4) r = cross(f, [1, 0, 0]);
    r = norm(r);
    const u = cross(r, f);
    this.cboxA(mul(add(a, b), 0.5), [f, r, u], [vlen(sub(b, a)) / 2, hw, hh], ch, mat, s);
  }

  // Beam from a to b lying flat on a wall plane with outward normal nrm (perpendicular to b - a):
  // dh is the half depth along nrm, wh the half width within the plane.
  // flush = true drops the face buried in the wall and only chamfers the two visible edges.
  pbeam(a, b, nrm, dh, wh, ch, mat = 0, s = 1, flush = false) {
    const f = norm(sub(b, a));
    const u = norm(cross(f, nrm));
    const c = mul(add(a, b), 0.5);
    const hl = vlen(sub(b, a)) / 2;
    if (!flush) {
      this.cboxA(c, [f, nrm, u], [hl, dh, wh], ch, mat, s);
      return;
    }
    ch = Math.min(ch, 0.45 * Math.min(dh, wh));
    const prof = [[-dh, -wh], [dh - ch, -wh], [dh, -wh + ch], [dh, wh - ch], [dh - ch, wh], [-dh, wh]];
    const pt = (p, w) => add(c, add(add(mul(nrm, p[0]), mul(u, p[1])), mul(f, w)));
    for (let i = 0; i < prof.length - 1; i++) {
      const p0 = prof[i], p1 = prof[i + 1];
      const en = add(mul(nrm, p1[1] - p0[1]), mul(u, -(p1[0] - p0[0])));
      const mid = [(p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2];
      const hint = dot(en, add(mul(nrm, mid[0]), mul(u, mid[1]))) >= 0 ? en : mul(en, -1);
      this.polyN([pt(p0, -hl), pt(p1, -hl), pt(p1, hl), pt(p0, hl)], hint, mat, s);
    }
    this.polyN(prof.map((p) => pt(p, -hl)), mul(f, -1), mat, s);
    this.polyN(prof.map((p) => pt(p, hl)), f, mat, s);
  }

  // Lathe a [[r, z], ...] profile (bottom to top on the outside) around local Z.
  // opts: c, basis [U, V, W] (right handed), scale [sx, sy], rmod(phi, j) -> multiplier,
  // uv [uU, uV], phase.
  lathe(profile, seg, mat = 0, opts = {}) {
    const c = opts.c ?? [0, 0, 0];
    const [U, V, W] = opts.basis ?? [[1, 0, 0], [0, 1, 0], [0, 0, 1]];
    const [sx, sy] = opts.scale ?? [1, 1];
    const [uU, uV] = opts.uv ?? [1, 1];
    const phase = opts.phase ?? 0;
    const arc = [0];
    for (let j = 1; j < profile.length; j++) {
      arc.push(arc[j - 1] + Math.hypot(profile[j][0] - profile[j - 1][0], profile[j][1] - profile[j - 1][1]));
    }
    const total = arc[arc.length - 1] || 1;
    const P = (i, j) => {
      const phi = (i / seg) * TAU + phase;
      const r = profile[j][0] * (opts.rmod ? opts.rmod(phi, j) : 1);
      const lx = r * Math.cos(phi) * sx, ly = r * Math.sin(phi) * sy, lz = profile[j][1];
      return add(c, add(add(mul(U, lx), mul(V, ly)), mul(W, lz)));
    };
    for (let j = 0; j < profile.length - 1; j++) {
      const r0 = profile[j][0], r1 = profile[j + 1][0];
      if (r0 < 1e-6 && r1 < 1e-6) continue;
      const v0 = (arc[j] / total) * uV, v1 = (arc[j + 1] / total) * uV;
      for (let i = 0; i < seg; i++) {
        const u0 = (i / seg) * uU, u1 = ((i + 1) / seg) * uU;
        if (r0 < 1e-6) {
          this.addTri(P(i, j), P(i + 1, j + 1), P(i, j + 1), [(u0 + u1) / 2, v0], [u1, v1], [u0, v1], mat);
        } else if (r1 < 1e-6) {
          this.addTri(P(i, j), P(i + 1, j), P(i, j + 1), [u0, v0], [u1, v0], [(u0 + u1) / 2, v1], mat);
        } else {
          this.addQuad(P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1), [u0, v0], [u1, v0], [u1, v1], [u0, v1], mat);
        }
      }
    }
  }

  // Ellipsoid/blob with optional directional noise; UV v runs 0 (bottom) to uV (top).
  // opts: noise amplitude, seed, freq, uv [uU, uV], zmin/zmax clamp, basis.
  blob(c, R, seg, rings, mat = 0, opts = {}) {
    const amp = opts.noise ?? 0;
    const seed = opts.seed ?? 1;
    const freq = opts.freq ?? 2.2;
    const [uU, uV] = opts.uv ?? [1, 1];
    const [A, B, Cc] = opts.basis ?? [[1, 0, 0], [0, 1, 0], [0, 0, 1]];
    const P = (i, j) => {
      const th = (j / rings) * Math.PI;
      const ph = (i / seg) * TAU;
      const d = [Math.sin(th) * Math.cos(ph), Math.sin(th) * Math.sin(ph), Math.cos(th)];
      const k = 1 + (amp ? amp * dirNoise(d, seed, freq) : 0);
      const l = [d[0] * R[0] * k, d[1] * R[1] * k, d[2] * R[2] * k];
      let p = add(c, add(add(mul(A, l[0]), mul(B, l[1])), mul(Cc, l[2])));
      if (opts.zmin !== undefined && p[2] < opts.zmin) p = [p[0], p[1], opts.zmin];
      if (opts.zmax !== undefined && p[2] > opts.zmax) p = [p[0], p[1], opts.zmax];
      return p;
    };
    for (let j = 0; j < rings; j++) {
      const v0 = (1 - j / rings) * uV, v1 = (1 - (j + 1) / rings) * uV;
      for (let i = 0; i < seg; i++) {
        const u0 = (i / seg) * uU, u1 = ((i + 1) / seg) * uU;
        const q = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)];
        const uv = [[u0, v0], [u1, v0], [u1, v1], [u0, v1]];
        let pts, uvs;
        if (j === 0) {
          pts = [q[0], q[2], q[3]];
          uvs = [[(u0 + u1) / 2, v0], uv[2], uv[3]];
        } else if (j === rings - 1) {
          pts = [q[0], q[1], q[2]];
          uvs = [uv[0], uv[1], [(u0 + u1) / 2, v1]];
        } else {
          pts = q;
          uvs = uv;
        }
        const hint = sub(centroid(pts), c);
        this.polyN(pts, vlen(hint) > 1e-9 ? hint : [0, 0, 1], mat, 1, uvs);
      }
    }
  }

  // Tube swept along a polyline with parallel-transported frames.
  // radii: number or per-point array. opts: uv [uU, vScale], capStart, capEnd.
  tube(path, radii, seg, mat = 0, opts = {}) {
    const n = path.length;
    const rad = (k) => (Array.isArray(radii) ? radii[k] : radii);
    const T = path.map((_, k) => norm(sub(path[Math.min(n - 1, k + 1)], path[Math.max(0, k - 1)])));
    let N = Math.abs(T[0][2]) < 0.9 ? cross(T[0], [0, 0, 1]) : cross(T[0], [1, 0, 0]);
    N = norm(N);
    const frames = [];
    for (let k = 0; k < n; k++) {
      N = norm(sub(N, mul(T[k], dot(N, T[k]))));
      frames.push([N, cross(T[k], N)]);
    }
    const [uU, vS] = opts.uv ?? [1, 1];
    const ring = (k, i) => {
      const ph = (i / seg) * TAU;
      const [Nk, Bk] = frames[k];
      return add(path[k], add(mul(Nk, Math.cos(ph) * rad(k)), mul(Bk, Math.sin(ph) * rad(k))));
    };
    let acc = 0;
    const vv = [0];
    for (let k = 1; k < n; k++) {
      acc += vlen(sub(path[k], path[k - 1]));
      vv.push(acc * vS);
    }
    for (let k = 0; k < n - 1; k++) {
      for (let i = 0; i < seg; i++) {
        const u0 = (i / seg) * uU, u1 = ((i + 1) / seg) * uU;
        const pts = [ring(k, i), ring(k, i + 1), ring(k + 1, i + 1), ring(k + 1, i)];
        const mid = mul(add(path[k], path[k + 1]), 0.5);
        this.polyN(pts, sub(centroid(pts), mid), mat, 1, [[u0, vv[k]], [u1, vv[k]], [u1, vv[k + 1]], [u0, vv[k + 1]]]);
      }
    }
    const cap = (k, dir) => {
      for (let i = 0; i < seg; i++) {
        const a = ring(k, i), b = ring(k, i + 1);
        const ph0 = (i / seg) * TAU, ph1 = ((i + 1) / seg) * TAU;
        const uvs = [[0.5, 0.5], [0.5 + 0.5 * Math.cos(ph0), 0.5 + 0.5 * Math.sin(ph0)],
          [0.5 + 0.5 * Math.cos(ph1), 0.5 + 0.5 * Math.sin(ph1)]].map(([x, y]) => [x * rad(k) * 2 * uU, y * rad(k) * 2 * uU]);
        this.polyN([path[k], a, b], dir, mat, 1, uvs);
      }
    };
    if (opts.capStart !== false) cap(0, mul(T[0], -1));
    if (opts.capEnd !== false) cap(n - 1, T[n - 1]);
  }

  // Extrude a 2D polygon (coords a along U, b along V) from w0 to w1 along W.
  // bevel > 0 chamfers both cap rims by that amount.
  prism(poly, o, U, V, W, w0, w1, mat = 0, s = 1, bevel = 0) {
    const pt = (p, w) => add(o, add(add(mul(U, p[0]), mul(V, p[1])), mul(W, w)));
    const sgn = polyArea2(poly) > 0 ? 1 : -1;
    const n = poly.length;
    const edgeN = (P, i) => {
      const a = P[i], b = P[(i + 1) % n];
      const da = b[0] - a[0], db = b[1] - a[1];
      return norm(add(mul(U, sgn * db), mul(V, -sgn * da)));
    };
    const inner = bevel > 0 ? offsetPoly(poly, -bevel) : poly;
    const wa = w0 + bevel, wb = w1 - bevel;
    this.polyN(inner.map((p) => pt(p, w0)), mul(W, -1), mat, s);
    this.polyN(inner.map((p) => pt(p, w1)), W, mat, s);
    for (let i = 0; i < n; i++) {
      const j = (i + 1) % n;
      const en = edgeN(poly, i);
      this.polyN([pt(poly[i], wa), pt(poly[j], wa), pt(poly[j], wb), pt(poly[i], wb)], en, mat, s);
      if (bevel > 0) {
        this.polyN([pt(inner[i], w0), pt(inner[j], w0), pt(poly[j], wa), pt(poly[i], wa)], sub(en, W), mat, s);
        this.polyN([pt(poly[i], wb), pt(poly[j], wb), pt(inner[j], w1), pt(inner[i], w1)], add(en, W), mat, s);
      }
    }
  }

  // Prism in the XZ plane (a = x, b = z) extruded along Y.
  prismXZ(poly, y0, y1, mat = 0, s = 1, bevel = 0) {
    this.prism(poly, [0, 0, 0], [1, 0, 0], [0, 0, 1], [0, 1, 0], y0, y1, mat, s, bevel);
  }

  // Prism in the YZ plane (a = y, b = z) extruded along X.
  prismYZ(poly, x0, x1, mat = 0, s = 1, bevel = 0) {
    this.prism(poly, [0, 0, 0], [0, 1, 0], [0, 0, 1], [1, 0, 0], x0, x1, mat, s, bevel);
  }

  // Prism in the XY plane extruded along Z.
  prismXY(poly, z0, z1, mat = 0, s = 1, bevel = 0) {
    this.prism(poly, [0, 0, 0], [1, 0, 0], [0, 1, 0], [0, 0, 1], z0, z1, mat, s, bevel);
  }
}

// Weld coincident vertices, triangulate and smooth by angle: faces meeting at more than
// angleDeg keep a crisp split normal (chamfers, facets) while curved surfaces shade smoothly.
export async function finishMesh(ob, angleDeg = 40) {
  await ba.mesh.bmesh_ops({
    object: ob.name,
    ops: [
      { op: 'merge_by_distance', distance: 1e-5 },
      { op: 'triangulate', quad_method: 'FIXED', ngon_method: 'EAR_CLIP' },
      { op: 'set_smooth_shading', smooth: true },
    ],
  });
  bpy.ops.object.select_all({ action: 'DESELECT' });
  ob.select_set(true);
  C.view_layer.objects.active = ob;
  bpy.ops.object.shade_smooth_by_angle({ angle: (angleDeg * Math.PI) / 180, keep_sharp_edges: true });
}

// ---------------------------------------------------------------------------------------------
// Materials
// ---------------------------------------------------------------------------------------------

// fn(u, v) -> {c: [r, g, b], ao, rough, metal, h, e: [r, g, b]} painted into packed PNGs.
// o: bump, normalStrength, emissiveStrength (enables the emissive map), coat, coatRough,
//    transmission, ior, sheen, sheenTint, specular.
export function paintMaterial(name, w, h, fn, o = {}) {
  const albedo = allocPixels(w, h, 0, 0, 0, 1);
  const orm = allocPixels(w, h, 1, 0.5, 0, 1);
  const height = new Float32Array(w * h);
  const emissive = o.emissiveStrength ? allocPixels(w, h, 0, 0, 0, 1) : null;
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const s = fn((x + 0.5) / w, (y + 0.5) / h);
      setPixel(albedo, w, x, y, s.c[0], s.c[1], s.c[2], 1);
      setPixel(orm, w, x, y, s.ao ?? 1, s.rough ?? 0.5, s.metal ?? 0, 1);
      height[y * w + x] = clamp01(s.h ?? 0.5);
      if (emissive) {
        const e = s.e ?? [0, 0, 0];
        setPixel(emissive, w, x, y, e[0], e[1], e[2], 1);
      }
    }
  }
  const mat = buildPbrMaterial({
    name,
    albedoImg: makePackedImage(`${name}_albedo`, w, h, albedo, 'sRGB'),
    ormImg: makePackedImage(`${name}_orm`, w, h, orm, 'Non-Color'),
    normalImg: makePackedImage(`${name}_normal`, w, h, heightToNormal(height, w, h, o.bump ?? 2.5, true), 'Non-Color'),
    normalStrength: o.normalStrength ?? 1.0,
    emissiveImg: emissive ? makePackedImage(`${name}_emissive`, w, h, emissive, 'sRGB') : undefined,
    emissiveStrength: o.emissiveStrength ?? 1.0,
  });
  const bsdf = mat.node_tree.nodes.get('Principled BSDF');
  const set = (k, v) => {
    if (v !== undefined) bsdf.inputs.get(k).default_value = v;
  };
  set('Coat Weight', o.coat);
  set('Coat Roughness', o.coatRough);
  set('Transmission Weight', o.transmission);
  set('IOR', o.ior);
  set('Sheen Weight', o.sheen);
  if (o.sheenTint) set('Sheen Tint', [...o.sheenTint, 1]);
  set('Specular IOR Level', o.specular);
  return mat;
}

// Warm wood grain along U (or V) with optional plank seams and a paint coat.
export function woodFn({ light, dark, rings = 16, seed = 1, rough = [0.42, 0.7], planks = 0, alongV = false, paint = null }) {
  return (u0, v0) => {
    const u = alongV ? v0 : u0, v = alongV ? u0 : v0;
    const warp = fbm2(u, v, 2, 3, seed);
    const ring = Math.pow(Math.sin((v * rings + warp * 1.6) * TAU) * 0.5 + 0.5, 1.6);
    const fiber = fbm2(u, (v * 8) % 1, 3, 3, seed + 11);
    const fine = fbm2(u, (v * 16) % 1, 6, 2, seed + 23);
    let tone = clamp01(0.15 + ring * 0.3 + fiber * 0.4 + fine * 0.2);
    let seam = 1;
    if (planks > 0) {
      const f = (v * planks) % 1;
      seam = smoothstep(0.0, 0.07, Math.min(f, 1 - f));
      tone = clamp01(tone + (hash2(Math.floor(v * planks), 3, seed) - 0.5) * 0.3);
    }
    let c = mix3(dark, light, tone);
    let r = lerp(rough[1], rough[0], tone);
    let h = 0.45 + (ring - 0.5) * 0.12 + (fine - 0.5) * 0.18;
    if (paint) {
      const chip = smoothstep(0.8, 0.86, fbm2(u0, v0, 4, 3, seed + 41));
      c = mix3(mix3(paint, mul(paint, 0.93), fine), c, chip);
      r = lerp(0.5, r, chip);
      h = lerp(0.55 + (fiber - 0.5) * 0.08, h - 0.05, chip);
    }
    c = mul(c, lerp(0.55, 1, seam));
    return { c, ao: lerp(0.6, 1, seam) * (0.88 + tone * 0.12), rough: r, h: h * lerp(0.6, 1, seam) };
  };
}

// River stones / cobbles set in mortar with optional moss.
export function stoneFn({ base, mortar, cells = 5, seed = 1, moss = 0, mossColor = [0.24, 0.36, 0.12], vary = 0.22 }) {
  return (u, v) => {
    const cl = cell2(u, v, cells, seed);
    const edge = smoothstep(0.02, 0.2, cl.f2 - cl.f1);
    const grain = fbm2(u, v, 8, 3, seed + 5);
    const tint = (cl.id - 0.5) * vary;
    let c = [base[0] * (1 + tint) * (0.85 + grain * 0.3), base[1] * (1 + tint * 0.8) * (0.85 + grain * 0.3), base[2] * (1 + tint * 0.6) * (0.85 + grain * 0.3)];
    c = mix3(mortar, c, edge);
    let rough = lerp(0.95, 0.7 + grain * 0.15, edge);
    if (moss > 0) {
      const m = smoothstep(1 - moss, 1.05 - moss * 0.6, fbm2(u, v, 4, 4, seed + 9) * 0.7 + (1 - edge) * 0.35);
      c = mix3(c, mul(mossColor, 0.8 + grain * 0.4), m);
      rough = lerp(rough, 0.9, m);
    }
    const dome = Math.sqrt(clamp01(1 - cl.f1 * cl.f1 * 1.4));
    return { c, ao: lerp(0.45, 1, edge) * (0.85 + dome * 0.15), rough, h: lerp(0.1, 0.45 + dome * 0.4 + grain * 0.15, edge) };
  };
}

// Hand-troweled plaster.
export function plasterFn({ base, seed = 1 }) {
  return (u, v) => {
    const swirl = fbm2(u, v, 3, 4, seed);
    const trowel = Math.sin((u * 2 + v * 3 + swirl * 2) * TAU) * 0.5 + 0.5;
    const speck = smoothstep(0.78, 0.92, fbm2(u, v, 16, 2, seed + 3));
    const t = swirl * 0.6 + trowel * 0.25;
    const c = mul(base, 0.9 + t * 0.14 - speck * 0.06);
    return { c, ao: 0.9 + t * 0.1, rough: 0.82 + (1 - t) * 0.1, h: 0.4 + t * 0.35 + trowel * 0.1 };
  };
}

// Brushed metal with streaks along U.
export function brushedFn({ base, rough = 0.32, seed = 1, metal = 1 }) {
  return (u, v) => {
    const streak = fbm2(u, (v * 8) % 1, 2, 3, seed);
    const fine = valueNoise2(u, (v * 16) % 1, 4, seed + 7);
    const blotch = fbm2(u, v, 3, 3, seed + 13);
    const t = streak * 0.6 + fine * 0.4;
    const c = mul(base, 0.86 + t * 0.22 - (blotch - 0.5) * 0.08);
    return { c, ao: 0.95, rough: clamp01(rough + (t - 0.5) * 0.12 + (blotch - 0.5) * 0.06), metal, h: 0.5 + (t - 0.5) * 0.25 };
  };
}

// Glossy lacquer with faint brush/orange-peel texture.
export function lacquerFn({ base, rough = 0.28, seed = 1, wear = 0, wearColor = null }) {
  return (u, v) => {
    const peel = fbm2(u, v, 12, 2, seed);
    const cloud = fbm2(u, v, 3, 3, seed + 3);
    let c = mul(base, 0.92 + cloud * 0.14);
    let r = rough + (peel - 0.5) * 0.06;
    if (wear > 0 && wearColor) {
      const w = smoothstep(1 - wear, 1 - wear * 0.6, fbm2(u, v, 5, 4, seed + 9));
      c = mix3(c, wearColor, w);
      r = lerp(r, 0.6, w);
    }
    return { c, ao: 0.96 + cloud * 0.04, rough: clamp01(r), h: 0.5 + (peel - 0.5) * 0.12 };
  };
}

// Stylized tufted foliage: leaf clumps with a sunlit top (v = 1) to shaded bottom gradient.
export function foliageFn({ top, bottom, seed = 1, clumps = 7, sat = 1 }) {
  return (u, v) => {
    const cl = cell2(u, v, clumps, seed, 0.9);
    const leaf = Math.sqrt(clamp01(1 - cl.f1 * 1.15));
    const small = cell2(u, v, clumps * 3, seed + 3, 0.9);
    const leaf2 = Math.sqrt(clamp01(1 - small.f1 * 1.2));
    const light = smoothstep(0.15, 0.95, v);
    let c = mix3(bottom, top, light * 0.85 + leaf * 0.12);
    c = mul(c, 0.88 + leaf * 0.1 + leaf2 * 0.05 + (cl.id - 0.5) * 0.08 * sat);
    return { c, ao: 0.75 + leaf * 0.2 + light * 0.05, rough: 0.55 + (1 - leaf) * 0.2, h: leaf * 0.7 + leaf2 * 0.3 };
  };
}

// Terracotta / clay with subtle variation.
export function clayFn({ base, seed = 1, rough = 0.62 }) {
  return (u, v) => {
    const g = fbm2(u, v, 6, 3, seed);
    const speck = smoothstep(0.8, 0.9, fbm2(u, v, 20, 2, seed + 4));
    return { c: mul(base, 0.85 + g * 0.25 - speck * 0.15), ao: 0.92 + g * 0.08, rough: rough + (g - 0.5) * 0.1, h: 0.45 + g * 0.2 };
  };
}

// ---------------------------------------------------------------------------------------------
// Accent atlas: 4x4 swatches for small details.
// ---------------------------------------------------------------------------------------------

const ATLAS_SPEC = [
  // [r, g, b, rough, metal]
  [0.80, 0.58, 0.26, 0.30, 1.0], // 0 brass
  [0.10, 0.10, 0.11, 0.45, 0.85], // 1 dark iron
  [0.80, 0.10, 0.10, 0.55, 0.0], // 2 blossom red
  [0.96, 0.78, 0.16, 0.55, 0.0], // 3 blossom yellow
  [0.96, 0.62, 0.72, 0.55, 0.0], // 4 blossom pink
  [0.97, 0.94, 0.86, 0.55, 0.0], // 5 cream white
  [0.70, 0.60, 0.92, 0.55, 0.0], // 6 lilac
  [0.30, 0.56, 0.18, 0.60, 0.0], // 7 leaf green
  [0.12, 0.30, 0.10, 0.65, 0.0], // 8 dark leaf
  [0.74, 0.34, 0.16, 0.62, 0.0], // 9 terracotta
  [0.92, 0.88, 0.80, 0.45, 0.0], // 10 painted cream
  [0.16, 0.10, 0.07, 0.95, 0.0], // 11 soil
  [0.52, 0.50, 0.46, 0.85, 0.0], // 12 stone grey
  [0.32, 0.42, 0.16, 0.90, 0.0], // 13 moss
  [1.00, 0.76, 0.30, 0.22, 1.0], // 14 gold
  [0.05, 0.05, 0.06, 0.35, 0.0], // 15 charcoal lacquer
];

export const A = {
  brass: 0, iron: 1, red: 2, yellow: 3, pink: 4, cream: 5, lilac: 6, leaf: 7, leafDark: 8,
  terracotta: 9, paint: 10, soil: 11, stone: 12, moss: 13, gold: 14, charcoal: 15,
};

export function atlasRect(k) {
  const col = k % 4, row = Math.floor(k / 4);
  const m = 0.045;
  return [col / 4 + m, row / 4 + m, (col + 1) / 4 - m, (row + 1) / 4 - m];
}

export function atlasMaterial(name) {
  return paintMaterial(name, 64, 64, (u, v) => {
    const k = Math.min(3, Math.floor(u * 4)) + Math.min(3, Math.floor(v * 4)) * 4;
    const [r, g, b, rough, metal] = ATLAS_SPEC[k];
    const n = fbm2(u, v, 16, 2, 503 + k);
    return { c: [r * (0.9 + n * 0.2), g * (0.9 + n * 0.2), b * (0.9 + n * 0.2)], ao: 0.95, rough: rough + (n - 0.5) * 0.08, metal, h: 0.5 + (n - 0.5) * 0.2 };
  }, { bump: 1.2 });
}

// Upload, finish and export one asset object.
export async function exportAsset(g, name, mats, out, angleDeg = 40) {
  const ob = await g.upload(name, mats);
  await finishMesh(ob, angleDeg);
  bpy.ops.object.select_all({ action: 'DESELECT' });
  ob.select_set(true);
  C.view_layer.objects.active = ob;
  bpy.ops.export_scene.gltf({
    filepath: out,
    export_format: 'GLB',
    use_selection: true,
    export_apply: true,
    export_yup: true,
    export_texcoords: true,
    export_normals: true,
    // Myaku's importer regenerates MikkTSpace tangents (the same algorithm Blender exports), so
    // omitting them keeps the packs a third smaller with identical shading.
    export_tangents: false,
    export_materials: 'EXPORT',
    export_image_format: 'AUTO',
    export_keep_originals: false,
  });
  return { out, materials: ob.data.materials.length, polygons: ob.data.polygons.length, ...(g.tally ? { tally: g.tally } : {}) };
}
