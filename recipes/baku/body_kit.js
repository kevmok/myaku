// Organic body building blocks for Myaku Baku recipes.
//
// Rough closed forms (lofts, limb chains, muscle blobs) are piled up with no care for how they
// intersect, then fuseForms turns the pile into one watertight skin: voxel remesh, volume-keeping
// smoothing, optional dents, decimation of one half and an exact mirror. The result is symmetric
// vertex for vertex, so weights and UVs can be too.
//
//   createForms, buildLoftShell, buildLimbChain, addMuscleBlob   any creature
//   fuseForms, meshReport, unwrapCharts                          any mesh made here
//   buildHumanoidBody(params)                                    the reference human
//
// Forms use Blender space: metres, Z up, facing -Y, left side at +X.

import { TAU, add, clamp01, cross, dot, lerp, mul, norm, smoothstep, sub, vlen } from './cozy_kit.js';
import {
  capsuleSkin, humanoidBones, humanoidDimensions, lerp3, nearSegment, smoothSkin, symmetrizeSkin, vertexNeighbours,
} from './rig_standard.js';

// ---------------------------------------------------------------------------------------------
// Forms
// ---------------------------------------------------------------------------------------------

/// A growing pile of closed triangle shells.
export function createForms() {
  return { pos: [], tri: [] };
}

// Close a stack of equal-length rings into a shell. Rings run counter-clockwise seen from the far
// end of the stack.
function addRings(forms, rings) {
  const base = forms.pos.length / 3, n = rings[0].length;
  for (const ring of rings) for (const p of ring) forms.pos.push(p[0], p[1], p[2]);
  const centre = (r) => mul(r.reduce(add, [0, 0, 0]), 1 / n);
  const a = base + rings.length * n;
  forms.pos.push(...centre(rings[0]), ...centre(rings[rings.length - 1]));
  const last = base + (rings.length - 1) * n;
  for (let i = 0; i < n; i++) {
    const k = (i + 1) % n;
    for (let j = 0; j + 1 < rings.length; j++) {
      const r = base + j * n;
      forms.tri.push(r + i, r + k, r + n + k, r + i, r + n + k, r + n + i);
    }
    forms.tri.push(a, base + k, base + i, a + 1, last + i, last + k);
  }
}

/// Loft a closed shell through superellipse sections.
///   { c, rx, ry, front?, back?, n = 2, x = [1,0,0], y = [0,1,0] }
/// `x` and `y` span the section; `front` and `back` override ry on the -y and +y sides. n = 2 is
/// an ellipse and larger values square it off. Sections are interpolated `steps` times by
/// Catmull-Rom, so a handful of them describe a smooth form.
export function buildLoftShell(forms, sections, { segments = 28, steps = 4 } = {}) {
  const full = sections.map((s) => [
    ...s.c, s.rx, s.front ?? s.ry, s.back ?? s.ry, s.n ?? 2, ...(s.x ?? [1, 0, 0]), ...(s.y ?? [0, 1, 0]),
  ]);
  const at = (i) => full[Math.max(0, Math.min(full.length - 1, i))];
  const rings = [];
  for (let k = 0; k <= (full.length - 1) * steps; k++) {
    const i = Math.min(full.length - 2, Math.floor(k / steps)), f = k / steps - i;
    const [a, b, c, d] = [at(i - 1), at(i), at(i + 1), at(i + 2)];
    const v = b.map((_, q) => 0.5 * (2 * b[q] + (c[q] - a[q]) * f + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * f * f + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * f * f * f));
    const centre = v.slice(0, 3), x = norm(v.slice(7, 10)), y = norm(v.slice(10, 13));
    const e = 2 / Math.max(1, v[6]);
    rings.push(Array.from({ length: segments }, (_, j) => {
      const t = (j / segments) * TAU, cs = Math.cos(t), sn = Math.sin(t);
      const ry = Math.max(1e-4, sn < 0 ? v[4] : v[5]);
      const u = Math.sign(cs) * Math.pow(Math.abs(cs), e) * Math.max(1e-4, v[3]);
      return add(centre, add(mul(x, u), mul(y, Math.sign(sn) * Math.pow(Math.abs(sn), e) * ry)));
    }));
  }
  // Keep the shell right side out whichever way the sections were listed.
  const along = sub(rings[rings.length - 1].reduce(add, [0, 0, 0]), rings[0].reduce(add, [0, 0, 0]));
  const s = sections[0];
  if (dot(along, cross(s.x ?? [1, 0, 0], s.y ?? [0, 1, 0])) < 0) rings.reverse();
  addRings(forms, rings);
  return forms;
}

/// Round-ended limb through `points`. Each radius is a number or [across, deep], where `deep` is
/// measured along `side` (default +Y). Tails, tentacles, fingers and legs all start here.
export function buildLimbChain(forms, points, radii, { segments = 20, steps = 5, side = [0, 1, 0] } = {}) {
  const n = points.length;
  const pair = (r) => (Array.isArray(r) ? r : [r, r]);
  const tangent = (i) => norm(sub(points[Math.min(n - 1, i + 1)], points[Math.max(0, i - 1)]));
  const frame = (i) => {
    const t = tangent(i);
    let y = sub(side, mul(t, dot(side, t)));
    if (vlen(y) < 0.1) y = cross(t, Math.abs(t[0]) < 0.9 ? [1, 0, 0] : [0, 0, 1]);
    y = norm(y);
    return { t, y, x: cross(y, t) };
  };
  const sections = [];
  const cap = (i, sign) => {
    const { t, x, y } = frame(i);
    const [rx, ry] = pair(radii[i]);
    const reach = Math.min(rx, ry);
    const list = [0.985, 0.8, 0.45].map((h) => {
      const k = Math.sqrt(1 - h * h);
      return { c: add(points[i], mul(t, sign * reach * h)), rx: rx * k, ry: ry * k, x, y };
    });
    return sign < 0 ? list : list.reverse();
  };
  sections.push(...cap(0, -1));
  points.forEach((c, i) => {
    const { x, y } = frame(i);
    const [rx, ry] = pair(radii[i]);
    sections.push({ c, rx, ry, x, y });
  });
  sections.push(...cap(n - 1, 1));
  return buildLoftShell(forms, sections, { segments, steps });
}

/// Spindle-shaped muscle from `from` to `to`. `radius` is a number or [across, thick]; `thick` lies
/// along `normal`, the direction the muscle bulges. `belly` (0..1) slides the widest point.
export function addMuscleBlob(forms, { from, to, radius, normal = [0, -1, 0], belly = 0.5, segments = 18, rings = 10 }) {
  const [across, thick] = Array.isArray(radius) ? radius : [radius, radius];
  const axis = sub(to, from);
  const length = vlen(axis);
  const t = length > 1e-6 ? mul(axis, 1 / length) : [0, 0, 1];
  let y = sub(normal, mul(t, dot(normal, t)));
  y = norm(vlen(y) > 1e-3 ? y : cross(t, Math.abs(t[0]) < 0.9 ? [1, 0, 0] : [0, 1, 0]));
  const x = cross(y, t);
  // Ends overshoot by the smaller radius so the tips bury themselves in whatever they join.
  const over = Math.min(across, thick) * 0.35;
  const power = Math.log(0.5) / Math.log(Math.min(0.85, Math.max(0.15, belly)));
  const out = [];
  for (let j = 0; j <= rings; j++) {
    const s = 0.5 - 0.5 * Math.cos((Math.PI * (j + 0.02)) / (rings + 0.04));
    const k = Math.sin(Math.PI * Math.pow(s, power));
    const c = add(from, mul(t, -over + s * (length + 2 * over)));
    out.push(Array.from({ length: segments }, (_, i) => {
      const a = (i / segments) * TAU;
      return add(c, add(mul(x, Math.cos(a) * Math.max(1e-4, across * Math.pow(k, 0.7))), mul(y, Math.sin(a) * Math.max(1e-4, thick * Math.pow(k, 0.7)))));
    }));
  }
  addRings(forms, out);
  return forms;
}

// ---------------------------------------------------------------------------------------------
// Fusing
// ---------------------------------------------------------------------------------------------

/// Cut an indexed triangle mesh by a per-vertex scalar and keep where it is >= 0. Vertices within
/// `snap` of the cut move onto it, so no slivers appear. `rows` holds `stride` numbers per vertex,
/// position first, and new vertices interpolate all of them. `cut[v]` marks the new rim.
export function clipTriangles(rows, tri, value, { snap = 1e-4, stride = 3 } = {}) {
  const f = Float64Array.from(value, (v) => (Math.abs(v) < snap ? 0 : v));
  const outRows = [], outTri = [], map = new Map(), cut = [];
  const keep = (v) => {
    if (!map.has(v)) {
      map.set(v, cut.length);
      for (let k = 0; k < stride; k++) outRows.push(rows[v * stride + k]);
      cut.push(f[v] === 0);
    }
    return map.get(v);
  };
  const split = (a, b) => {
    const [i, j] = a < b ? [a, b] : [b, a];
    const key = `${i},${j}`;
    if (!map.has(key)) {
      const t = f[i] / (f[i] - f[j]);
      map.set(key, cut.length);
      for (let k = 0; k < stride; k++) outRows.push(lerp(rows[i * stride + k], rows[j * stride + k], t));
      cut.push(true);
    }
    return map.get(key);
  };
  for (let i = 0; i < tri.length; i += 3) {
    const v = [tri[i], tri[i + 1], tri[i + 2]];
    if (v.every((k) => f[k] <= 0)) continue;
    const poly = [];
    for (let k = 0; k < 3; k++) {
      const a = v[k], b = v[(k + 1) % 3];
      if (f[a] >= 0) poly.push(keep(a));
      if (f[a] * f[b] < 0) poly.push(split(a, b));
    }
    for (let k = 1; k + 1 < poly.length; k++) outTri.push(poly[0], poly[k], poly[k + 1]);
  }
  return { rows: outRows, tri: outTri, cut };
}

function neighbourLists(n, tri) {
  const sets = Array.from({ length: n }, () => new Set());
  for (let i = 0; i < tri.length; i += 3) {
    for (let k = 0; k < 3; k++) {
      sets[tri[i + k]].add(tri[i + ((k + 1) % 3)]);
      sets[tri[i + ((k + 1) % 3)]].add(tri[i + k]);
    }
  }
  return sets.map((s) => Int32Array.from(s).sort());
}

/// Area-weighted vertex normals.
export function vertexNormals(pos, tri) {
  const out = new Float64Array(pos.length);
  for (let i = 0; i < tri.length; i += 3) {
    const [a, b, c] = [tri[i] * 3, tri[i + 1] * 3, tri[i + 2] * 3];
    const n = cross([pos[b] - pos[a], pos[b + 1] - pos[a + 1], pos[b + 2] - pos[a + 2]], [pos[c] - pos[a], pos[c + 1] - pos[a + 1], pos[c + 2] - pos[a + 2]]);
    for (const v of [a, b, c]) for (let k = 0; k < 3; k++) out[v + k] += n[k];
  }
  for (let v = 0; v < out.length; v += 3) {
    const l = Math.hypot(out[v], out[v + 1], out[v + 2]) || 1;
    for (let k = 0; k < 3; k++) out[v + k] /= l;
  }
  return out;
}

// Taubin smoothing keeps volume where plain averaging would thin wrists and fingers. Vertices on
// the mirror plane see a mirrored neighbour for each one they have, so they only slide within it.
function taubin(pos, lists, { iterations, keep = null }, onPlane) {
  const n = pos.length / 3;
  const step = (factor) => {
    const next = Float64Array.from(pos);
    for (let v = 0; v < n; v++) {
      const f = factor * (keep ? 1 - keep[v] : 1);
      if (f === 0 || !lists[v].length) continue;
      const sum = [0, 0, 0];
      let count = 0;
      for (const u of lists[v]) {
        const twice = onPlane && onPlane[v] && !onPlane[u] ? 2 : 1;
        count += twice;
        for (let k = 0; k < 3; k++) sum[k] += twice * pos[u * 3 + k];
      }
      for (let k = onPlane && onPlane[v] ? 1 : 0; k < 3; k++) next[v * 3 + k] += f * (sum[k] / count - pos[v * 3 + k]);
    }
    pos.set(next);
  };
  for (let i = 0; i < iterations; i++) {
    step(0.55);
    step(-0.565);
  }
}

// Flip edges that make thin triangles, then slide vertices along the dense surface towards even
// spacing. Decimation alone leaves needles that shade badly and fold when a joint bends.
function relax(pos, tri, dense, onPlane, { passes, floor }) {
  const cell = 0.02;
  const grid = new Map();
  const key = (p) => p.map((v) => Math.floor(v / cell)).join();
  const dn = vertexNormals(dense.pos, dense.tri);
  for (let v = 0; v < dense.pos.length / 3; v++) {
    const k = key([dense.pos[v * 3], dense.pos[v * 3 + 1], dense.pos[v * 3 + 2]]);
    if (!grid.has(k)) grid.set(k, []);
    grid.get(k).push(v);
  }
  // Project onto the tangent planes of the closest dense vertices whose normals agree.
  const project = (p, n) => {
    const at = p.map((v) => Math.floor(v / cell));
    let sum = 0, off = 0;
    for (let x = -1; x <= 1; x++) for (let y = -1; y <= 1; y++) for (let z = -1; z <= 1; z++) {
      for (const v of grid.get(`${at[0] + x},${at[1] + y},${at[2] + z}`) ?? []) {
        const m = [dn[v * 3], dn[v * 3 + 1], dn[v * 3 + 2]];
        if (dot(m, n) < 0.3) continue;
        const d = sub(p, [dense.pos[v * 3], dense.pos[v * 3 + 1], dense.pos[v * 3 + 2]]);
        const w = Math.exp(-dot(d, d) / (2 * 0.004 * 0.004));
        sum += w;
        off += w * dot(d, m);
      }
    }
    return sum > 1e-6 ? sub(p, mul(n, off / sum)) : p;
  };
  const P = (v) => [pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]];
  const angleAt = (a, b, c) => {
    const u = sub(P(b), P(a)), w = sub(P(c), P(a));
    return Math.atan2(vlen(cross(u, w)), dot(u, w));
  };
  const faceNormal = (a, b, c) => cross(sub(P(b), P(a)), sub(P(c), P(a)));

  const flip = () => {
    const edges = new Map();
    const id = (a, b) => (a < b ? a * 1e6 + b : b * 1e6 + a);
    for (let i = 0; i < tri.length; i += 3) for (let k = 0; k < 3; k++) {
      const e = id(tri[i + k], tri[i + ((k + 1) % 3)]);
      if (!edges.has(e)) edges.set(e, []);
      edges.get(e).push(i);
    }
    const touched = new Set();
    let count = 0;
    for (const [, faces] of Array.from(edges).sort((x, y) => x[0] - y[0])) {
      if (faces.length !== 2 || touched.has(faces[0]) || touched.has(faces[1])) continue;
      const [f, g] = faces;
      const k = [0, 1, 2].find((i) => !tri.slice(g, g + 3).includes(tri[f + i]));
      const c = tri[f + k], a = tri[f + ((k + 1) % 3)], b = tri[f + ((k + 2) % 3)];
      const d = [tri[g], tri[g + 1], tri[g + 2]].find((v) => v !== a && v !== b);
      if (onPlane[a] && onPlane[b]) continue;
      if (edges.has(id(c, d)) || (onPlane[c] && onPlane[d])) continue;
      if (angleAt(c, a, b) + angleAt(d, a, b) <= Math.PI + 0.05) continue;
      const n0 = norm(add(faceNormal(c, a, b), faceNormal(d, b, a)));
      const n1 = faceNormal(c, a, d), n2 = faceNormal(c, d, b);
      if (dot(norm(n1), n0) < 0.7 || dot(norm(n2), n0) < 0.7) continue;
      tri.splice(f, 3, c, a, d);
      tri.splice(g, 3, c, d, b);
      edges.set(id(c, d), [f, g]);
      touched.add(f);
      touched.add(g);
      count++;
    }
    return count;
  };

  // Middle of a vertex's neighbours, counting the mirrored ones for a vertex on the plane.
  const middle = (v, list) => {
    let c = [0, 0, 0], count = 0;
    for (const u of list) {
      const twice = onPlane[v] && !onPlane[u] ? 2 : 1;
      c = add(c, mul(P(u), twice));
      count += twice;
    }
    return onPlane[v] ? [0, c[1] / count, c[2] / count] : mul(c, 1 / count);
  };
  const place = (into, v, q) => into.set([onPlane[v] ? 0 : Math.max(q[0], 5e-4), q[1], floor ? Math.max(q[2], 0) : q[2]], v * 3);

  for (let pass = 0; pass < passes; pass++) {
    for (let k = 0; k < 4 && flip() > 0; k++);
    const lists = neighbourLists(pos.length / 3, tri);
    const normals = vertexNormals(pos, tri);
    const next = Float64Array.from(pos);
    lists.forEach((list, v) => {
      const p = P(v);
      if (floor && p[2] < 1e-5) return;
      let n = [normals[v * 3], normals[v * 3 + 1], normals[v * 3 + 2]];
      if (onPlane[v]) n = norm([0, n[1], n[2]]);
      const move = sub(middle(v, list), p);
      place(next, v, project(add(p, mul(sub(move, mul(n, dot(move, n))), 0.4)), n));
    });
    pos.set(next);
  }
  for (let k = 0; k < 4 && flip() > 0; k++);

  // A tight crease can leave a face folded over its neighbours, looking away from the sculpt
  // beneath it. Ease those open.
  const facing = (p) => {
    const at = p.map((v) => Math.floor(v / cell));
    let best = Infinity, n = [0, 0, 0];
    for (let x = -1; x <= 1; x++) for (let y = -1; y <= 1; y++) for (let z = -1; z <= 1; z++) {
      for (const v of grid.get(`${at[0] + x},${at[1] + y},${at[2] + z}`) ?? []) {
        const d = sub(p, [dense.pos[v * 3], dense.pos[v * 3 + 1], dense.pos[v * 3 + 2]]);
        if (dot(d, d) < best) {
          best = dot(d, d);
          n = [dn[v * 3], dn[v * 3 + 1], dn[v * 3 + 2]];
        }
      }
    }
    return n;
  };
  const lists = neighbourLists(pos.length / 3, tri);
  for (let pass = 0; pass < 24; pass++) {
    const folded = new Set();
    for (let i = 0; i < tri.length; i += 3) {
      const [a, b, c] = [tri[i], tri[i + 1], tri[i + 2]];
      if (dot(faceNormal(a, b, c), facing(mul(add(add(P(a), P(b)), P(c)), 1 / 3))) < 0) for (const v of [a, b, c]) folded.add(v);
    }
    if (!folded.size) break;
    const next = Float64Array.from(pos);
    for (const v of folded) if (!(floor && pos[v * 3 + 2] < 1e-5)) place(next, v, lerp3(P(v), middle(v, lists[v]), 0.4));
    pos.set(next);
  }
}

/// Distance from a point to a polyline, and where along it (0..1 by segment) the nearest spot is.
function alongPath(p, path) {
  if (path.length === 1) return { distance: vlen(sub(p, path[0])), t: 0 };
  let best = { distance: Infinity, t: 0 };
  for (let i = 0; i + 1 < path.length; i++) {
    const { distance, t } = nearSegment(p, path[i], path[i + 1]);
    if (distance < best.distance) best = { distance, t: (i + t) / (path.length - 1) };
  }
  return best;
}

/// Fuse piled forms into one closed, exactly symmetric mesh object.
///   voxel          remesh resolution in metres (forms thinner than about 3 voxels vanish)
///   smooth         volume-keeping smoothing passes on the dense mesh
///   triangles      target count for the whole body
///   detail(p)      0..1, where decimation should spend its triangles. detailBias weighs that
///                  against following the surface: near 1 only `detail` counts
///   crisp(p)       0..1, where smoothing should hold back
///   strokes        [{ path: [points], radius, rise }] raise (or with rise < 0 press in) the skin
///                  along a line that fades at both ends, for the muscles and creases that a pile
///                  of shells would leave hard-edged
///   floor          clamp the lowest forms to z = 0, giving flat soles
///   genus          holes the finished skin must have, or null to allow any number
/// Forms must straddle x = 0 as one piece and only the x >= 0 half is used.
export async function fuseForms(name, forms, {
  voxel = 0.005, smooth = 6, triangles = 5000, detail = null, crisp = null, strokes = [], floor = false, relaxPasses = 6, detailBias = 0.01, genus = null,
} = {}) {
  const temp = D.objects.new(`${name}_forms`, D.meshes.new(`${name}_forms`));
  C.scene.collection.objects.link(temp);
  const upload = (pos, tri) => bulk.mesh_upload({
    object: temp.name, positions: Float32Array.from(pos), face_vertices: Int32Array.from(tri), face_sizes: new Int32Array(tri.length / 3).fill(3),
  });
  await upload(forms.pos, forms.tri);
  const remesh = temp.modifiers.new({ name: 'Remesh', type: 'REMESH' });
  remesh.mode = 'VOXEL';
  remesh.voxel_size = voxel;
  remesh.adaptivity = 0;
  const grid = bulk.mesh_read({ object: temp.name, evaluated: true, normals: false });
  temp.modifiers.remove(remesh);

  const quads = [];
  let at = 0;
  for (const size of grid.face_sizes) {
    for (let k = 1; k + 1 < size; k++) quads.push(grid.face_vertices[at], grid.face_vertices[at + k], grid.face_vertices[at + k + 1]);
    at += size;
  }
  const xs = Float64Array.from({ length: grid.positions.length / 3 }, (_, v) => grid.positions[v * 3]);
  const half = clipTriangles(grid.positions, quads, xs, { snap: voxel * 0.3 });
  let pos = Float64Array.from(half.rows);
  let onPlane = half.cut;
  for (let v = 0; v < onPlane.length; v++) if (onPlane[v]) pos[v * 3] = 0;

  const lists = neighbourLists(onPlane.length, half.tri);
  const point = (p, v) => [p[v * 3], p[v * 3 + 1], p[v * 3 + 2]];
  const keep = crisp ? Float64Array.from(onPlane, (_, v) => clamp01(crisp(point(pos, v)))) : null;
  taubin(pos, lists, { iterations: smooth, keep }, onPlane);
  if (strokes.length) {
    const normals = vertexNormals(pos, half.tri);
    for (let v = 0; v < onPlane.length; v++) {
      const p = point(pos, v);
      let push = 0;
      for (const { path, radius, rise } of strokes) {
        const wide = Array.isArray(radius) ? Math.max(...radius) : radius;
        if (vlen(sub(p, path[0])) > wide + vlen(sub(path[path.length - 1], path[0])) * 1.6) continue;
        const { distance, t } = alongPath(p, path);
        const r = distance / (Array.isArray(radius) ? lerp(radius[0], radius[1], t) : radius);
        if (r < 1) push += rise * (1 - r * r) ** 2 * (path.length > 1 ? 1 - Math.abs(2 * t - 1) ** 3 : 1);
      }
      if (push) for (let k = onPlane[v] ? 1 : 0; k < 3; k++) pos[v * 3 + k] += normals[v * 3 + k] * push;
    }
    taubin(pos, lists, { iterations: 4, keep }, onPlane);
  }
  if (floor) for (let v = 2; v < pos.length; v += 3) pos[v] = Math.max(0, pos[v]);
  const dense = { pos, tri: half.tri };

  await upload(pos, half.tri);
  const decimate = temp.modifiers.new({ name: 'Decimate', type: 'DECIMATE' });
  decimate.decimate_type = 'COLLAPSE';
  decimate.ratio = Math.min(1, triangles / 2 / (half.tri.length / 3));
  if (detail) {
    const weights = Float32Array.from(onPlane, (_, v) => clamp01(detail(point(pos, v))));
    await bulk.vertex_groups({ object: temp.name, groups: [{ name: 'detail', weights }] });
    decimate.vertex_group = 'detail';
    decimate.invert_vertex_group = true; // the modifier spares low weights
    decimate.vertex_group_factor = detailBias;
  }
  const low = bulk.mesh_read({ object: temp.name, evaluated: true, normals: false });
  D.objects.remove(temp, { do_unlink: true });
  if (low.face_sizes.some((s) => s !== 3)) throw new Error('fuseForms: decimation left polygons');

  // Decimation may drift rim vertices off the mirror plane; find the rim again and pull it back.
  pos = Float64Array.from(low.positions);
  const tri = Array.from(low.face_vertices);
  const uses = new Map();
  for (let i = 0; i < tri.length; i += 3) for (let k = 0; k < 3; k++) {
    const [a, b] = [tri[i + k], tri[i + ((k + 1) % 3)]].sort((x, y) => x - y);
    uses.set(`${a},${b}`, (uses.get(`${a},${b}`) ?? 0) + 1);
  }
  onPlane = Array(pos.length / 3).fill(false);
  for (const [edge, count] of uses) if (count === 1) for (const v of edge.split(',')) onPlane[v] = true;
  for (let v = 0; v < onPlane.length; v++) {
    if (onPlane[v]) pos[v * 3] = 0;
    if (floor && pos[v * 3 + 2] < voxel * 0.4) pos[v * 3 + 2] = 0;
  }
  relax(pos, tri, dense, onPlane, { passes: relaxPasses, floor });

  // Mirror and weld along the plane.
  const n = onPlane.length;
  const twin = new Int32Array(n);
  const all = Array.from(pos, (v) => Math.fround(v));
  for (let v = 0; v < n; v++) {
    twin[v] = v;
    if (!onPlane[v]) {
      twin[v] = all.length / 3;
      all.push(-all[v * 3], all[v * 3 + 1], all[v * 3 + 2]);
    }
  }
  const faces = tri.slice();
  for (let i = 0; i < tri.length; i += 3) faces.push(twin[tri[i]], twin[tri[i + 2]], twin[tri[i + 1]]);
  const mirror = new Int32Array(all.length / 3);
  for (let v = 0; v < n; v++) {
    mirror[v] = twin[v];
    mirror[twin[v]] = v;
  }

  const mesh = { positions: Float32Array.from(all), face_vertices: Int32Array.from(faces), face_sizes: new Int32Array(faces.length / 3).fill(3), mirror };
  const report = meshReport(mesh);
  if (report.open_edges || report.degenerate || report.pieces !== 1) throw new Error(`fuseForms: ${name} is not one clean closed skin: ${JSON.stringify(report)}`);
  if (genus !== null && report.genus !== genus) throw new Error(`fuseForms: ${name} has genus ${report.genus}, expected ${genus}. Forms closer than a voxel (${voxel} m) bridge: ${JSON.stringify(report)}`);
  const ob = D.objects.new(name, D.meshes.new(name));
  C.scene.collection.objects.link(ob);
  await bulk.mesh_upload({ object: name, positions: mesh.positions, face_vertices: mesh.face_vertices, face_sizes: mesh.face_sizes, smooth: true });
  return { ob, mesh, report: { ...report, dense_triangles: dense.tri.length / 3 * 2 } };
}

/// Topology and size facts for a triangle mesh. `euler` is V - E + F and `genus` counts the holes
/// through a closed mesh: 0 for a sphere, 1 for each handle or fused pair of fingers. It is null
/// while the mesh is open.
export function meshReport({ positions, face_vertices: tri }) {
  const n = positions.length / 3;
  const P = (v) => [positions[v * 3], positions[v * 3 + 1], positions[v * 3 + 2]];
  const edges = new Map();
  let degenerate = 0, volume = 0, area = 0, thinnest = Math.PI;
  const root = Int32Array.from({ length: n }, (_, v) => v);
  const find = (v) => {
    while (root[v] !== v) v = root[v] = root[root[v]];
    return v;
  };
  for (let i = 0; i < tri.length; i += 3) {
    const [a, b, c] = [tri[i], tri[i + 1], tri[i + 2]];
    const A = P(a), B = P(b), Q = P(c);
    const cr = cross(sub(B, A), sub(Q, A));
    const twice = vlen(cr);
    if (twice < 1e-9) degenerate++;
    area += twice / 2;
    volume += dot(A, cross(B, Q)) / 6;
    for (const [p, q, r] of [[A, B, Q], [B, Q, A], [Q, A, B]]) thinnest = Math.min(thinnest, Math.atan2(twice, dot(sub(q, p), sub(r, p))));
    // A closed, consistently wound surface uses every directed edge once and its reverse once.
    for (const [u, v] of [[a, b], [b, c], [c, a]]) {
      edges.set(`${u},${v}`, (edges.get(`${u},${v}`) ?? 0) + 1);
      root[find(u)] = find(v);
    }
  }
  let open = 0, undirected = 0;
  for (const [key, count] of edges) {
    const [u, v] = key.split(',');
    const back = edges.get(`${v},${u}`);
    if (count !== 1 || back !== 1) open++;
    if (Number(u) < Number(v) || !back) undirected++;
  }
  const lo = [Infinity, Infinity, Infinity], hi = [-Infinity, -Infinity, -Infinity];
  for (let i = 0; i < positions.length; i++) {
    lo[i % 3] = Math.min(lo[i % 3], positions[i]);
    hi[i % 3] = Math.max(hi[i % 3], positions[i]);
  }
  let pieces = 0;
  for (let v = 0; v < n; v++) if (find(v) === v) pieces++;
  const r = (v) => Number(v.toFixed(5));
  const euler = n - undirected + tri.length / 3;
  return { vertices: n, edges: undirected, triangles: tri.length / 3, euler, genus: open ? null : pieces - euler / 2, open_edges: open, degenerate, pieces, volume: r(volume), area: r(area), thinnest_deg: r((thinnest * 180) / Math.PI), min: lo.map(r), max: hi.map(r) };
}

// ---------------------------------------------------------------------------------------------
// UVs
// ---------------------------------------------------------------------------------------------

/// Unwrap `ob` into one chart per label and pack them. `label(p, n)` names the chart a face belongs
/// to from its centre and normal. Returns UVs per face corner.
export function unwrapCharts(ob, mesh, label, { margin = 0.012 } = {}) {
  const tri = mesh.face_vertices, pos = mesh.positions;
  const F = tri.length / 3;
  const names = Array.from({ length: F }, (_, f) => {
    const [a, b, c] = [0, 1, 2].map((k) => pos.slice(tri[f * 3 + k] * 3, tri[f * 3 + k] * 3 + 3));
    return label(mul(add(add(a, b), c), 1 / 3), norm(cross(sub(b, a), sub(c, a))));
  });
  const byEdge = new Map();
  for (let f = 0; f < F; f++) for (let k = 0; k < 3; k++) {
    const [a, b] = [tri[f * 3 + k], tri[f * 3 + ((k + 1) % 3)]].sort((x, y) => x - y);
    const e = `${a},${b}`;
    if (!byEdge.has(e)) byEdge.set(e, []);
    byEdge.get(e).push(f);
  }
  const beside = Array.from({ length: F }, () => []);
  for (const pair of byEdge.values()) if (pair.length === 2) {
    beside[pair[0]].push(pair[1]);
    beside[pair[1]].push(pair[0]);
  }
  // Clean ragged borders: a face adopts the label two of its neighbours share, then any stray
  // island joins the chart around it.
  for (let pass = 0; pass < 8; pass++) {
    let changed = 0;
    for (let f = 0; f < F; f++) {
      const [x, y, z] = beside[f].map((g) => names[g]);
      const wins = x === y || x === z ? x : y === z ? y : names[f];
      if (wins !== names[f]) {
        names[f] = wins;
        changed++;
      }
    }
    if (!changed) break;
  }
  const islands = () => {
    const id = new Int32Array(F).fill(-1), list = [];
    for (let f = 0; f < F; f++) if (id[f] < 0) {
      const stack = [f], faces = [];
      id[f] = list.length;
      while (stack.length) {
        const g = stack.pop();
        faces.push(g);
        for (const h of beside[g]) if (id[h] < 0 && names[h] === names[g]) {
          id[h] = id[f];
          stack.push(h);
        }
      }
      list.push(faces);
    }
    return list;
  };
  const largest = new Map();
  const found = islands();
  for (const faces of found) if (faces.length > (largest.get(names[faces[0]])?.length ?? 0)) largest.set(names[faces[0]], faces);
  for (const faces of found) if (largest.get(names[faces[0]]) !== faces) {
    const votes = new Map();
    for (const f of faces) for (const g of beside[f]) if (names[g] !== names[f]) votes.set(names[g], (votes.get(names[g]) ?? 0) + 1);
    const [win] = Array.from(votes).sort((a, b) => b[1] - a[1])[0];
    for (const f of faces) names[f] = win;
  }

  const seams = new Set();
  for (const [e, pair] of byEdge) if (pair.length === 2 && names[pair[0]] !== names[pair[1]]) seams.add(e);
  const me = ob.data;
  for (const edge of me.edges) {
    const [a, b] = [edge.vertices[0], edge.vertices[1]].sort((x, y) => x - y);
    edge.use_seam = seams.has(`${a},${b}`);
  }
  if (!me.uv_layers.length) me.uv_layers.new({ name: 'UVMap' });
  bpy.ops.object.select_all({ action: 'DESELECT' });
  ob.select_set(true);
  C.view_layer.objects.active = ob;
  bpy.ops.object.mode_set({ mode: 'EDIT' });
  bpy.ops.mesh.select_all({ action: 'SELECT' });
  bpy.ops.uv.unwrap({ method: 'MINIMUM_STRETCH', no_flip: true, fill_holes: true, correct_aspect: true, margin });
  bpy.ops.uv.select_all({ action: 'SELECT' });
  bpy.ops.uv.average_islands_scale();
  bpy.ops.uv.pack_islands({ rotate: true, margin });
  bpy.ops.object.mode_set({ mode: 'OBJECT' });
  const uvs = new Float32Array(tri.length * 2);
  me.uv_layers.active.data.foreach_get('uv', uvs);
  return { uvs, charts: names };
}

// ---------------------------------------------------------------------------------------------
// Humanoid
// ---------------------------------------------------------------------------------------------

// Torso sections: height as a fraction of hip-to-neck, half width, front and back depth, squareness.
// Reference metres for a 1.8 m body.
const TORSO = [
  [-0.150, 0.045, 0.045, 0.060, 2.0],
  [-0.080, 0.120, 0.084, 0.100, 2.2],
  [0.000, 0.164, 0.098, 0.112, 2.3],
  [0.100, 0.168, 0.102, 0.106, 2.4],
  [0.190, 0.160, 0.102, 0.092, 2.4],
  [0.290, 0.143, 0.098, 0.082, 2.3],
  [0.380, 0.138, 0.098, 0.081, 2.3],
  [0.490, 0.145, 0.105, 0.089, 2.3],
  [0.610, 0.160, 0.114, 0.104, 2.3],
  [0.715, 0.171, 0.114, 0.111, 2.4],
  [0.805, 0.171, 0.104, 0.112, 2.4],
  [0.885, 0.155, 0.078, 0.104, 2.3],
  [0.945, 0.112, 0.052, 0.090, 2.1],
  [1.015, 0.070, 0.040, 0.074, 2.0],
];

// Head sections: height as a fraction of chin-to-crown, half width, face depth, back depth.
const HEAD = [
  [0.000, 0.015, 0.082, -0.050],
  [0.045, 0.030, 0.091, -0.020],
  [0.140, 0.049, 0.092, 0.020],
  [0.270, 0.061, 0.093, 0.058],
  [0.400, 0.068, 0.090, 0.086],
  [0.530, 0.0725, 0.087, 0.101],
  [0.650, 0.0760, 0.092, 0.107],
  [0.780, 0.0740, 0.085, 0.104],
  [0.885, 0.061, 0.063, 0.088],
  [0.960, 0.039, 0.034, 0.059],
  [0.996, 0.012, 0.004, 0.024],
];

// Catmull-Rom through table rows keyed by their first column.
function sample(rows, t) {
  const last = rows.length - 2;
  let i = 0;
  while (i < last && t > rows[i + 1][0]) i++;
  const f = clamp01((t - rows[i][0]) / (rows[i + 1][0] - rows[i][0]));
  return rows[i].map((v, k) => lerp(v, rows[i + 1][k], f));
}

// Torso loft rows scaled to `d`, plus skin(t, bearing): a point on it. Bearing 0 is the front, 90
// the left side and 180 the back.
function torsoShape(d) {
  const { unit: u, build } = d;
  const wide = u * lerp(1, build, 0.6), deep = u * lerp(1, build, 0.9);
  const hips = d.hipWidth / (0.18 * u), shoulders = d.shoulderWidth / (0.378 * u);
  const girth = (t) => lerp(1, d.waist, Math.exp(-(((t - 0.33) / 0.2) ** 2))) * lerp(1, d.chest, Math.exp(-(((t - 0.72) / 0.22) ** 2)));
  const width = (t) => wide * girth(t) * lerp(lerp(1, hips, 0.8), lerp(1, shoulders, 0.8), smoothstep(0.15, 0.75, t));
  const rows = TORSO.map(([t, w, front, back, n]) => [t, w * width(t), front * deep * girth(t), back * deep * girth(t), n]);
  const skin = (t, bearing) => {
    const [, rx, front, back, n] = sample(rows, t);
    const a = (bearing * Math.PI) / 180, sn = Math.sin(a), cs = Math.cos(a);
    return [Math.sign(sn) * Math.pow(Math.abs(sn), 2 / n) * rx, -Math.sign(cs) * Math.pow(Math.abs(cs), 2 / n) * (cs > 0 ? front : back), d.up(t)];
  };
  return { rows, skin, deep };
}

function torsoForms(forms, d) {
  const { unit: u, build, muscle: m, joints: J } = d;
  const { rows, skin, deep } = torsoShape(d);
  buildLoftShell(forms, rows.map(([t, rx, front, back, n]) => ({ c: [0, 0, d.up(t)], rx, front, back, n })), { segments: 44, steps: 4 });
  // Shoulder girdle: a yoke from the collar out to each joint, so the arm grows out of the trunk.
  const g = u * lerp(1, build, 0.8);
  const yoke = (x, z) => [J.shoulder[0] * x, 0.012 * u, J.shoulder[2] + z * u];
  buildLimbChain(forms, [yoke(0, 0.010), yoke(0.5, 0.008), yoke(0.86, 0.004), yoke(1.02, 0.000)], [[0.054 * g, 0.080 * deep], [0.051 * g, 0.078 * deep], [0.048 * g, 0.066 * deep], [0.046 * g, 0.050 * deep]], { segments: 28 });
  // Trapezius slopes from the neck to the shoulder tip.
  const slope = (x, y, z, r) => [[J.shoulder[0] * x, y * u, lerp(J.shoulder[2], d.neckBase, z)], r * g * lerp(0.9, 1.03, m)];
  const trap = [slope(0.10, 0.034, 1.50, 0.036), slope(0.34, 0.030, 0.92, 0.040), slope(0.62, 0.022, 0.48, 0.038), slope(0.92, 0.014, 0.20, 0.033), slope(1.16, 0.012, -0.06, 0.028)];
  buildLimbChain(forms, trap.map(([c]) => c), trap.map(([, r]) => r), { segments: 22 });
}

// [path of (height, bearing) spots, radius, rise] in reference metres.
const TORSO_MUSCLES = [
  [[[0.830, 2], [0.770, 26], [0.790, 50], [0.880, 80]], [0.050, 0.056], 0.0210], // pectoral, lower sweep
  [[[0.880, 4], [0.880, 30], [0.880, 66]], 0.046, 0.0100], // pectoral, collar fibres
  [[[0.830, 102], [0.690, 105], [0.540, 112], [0.300, 140]], [0.060, 0.040], 0.0190], // latissimus
  [[[0.940, 160], [0.800, 146], [0.620, 132]], 0.056, 0.0125], // shoulder blade
  [[[0.700, 164], [0.350, 161], [0.050, 158]], 0.040, 0.0140], // spinal erector
  [[[0.720, 14], [0.400, 13], [0.020, 9]], [0.040, 0.032], 0.0095], // rectus abdominis
  [[[0.640, 36], [0.540, 62], [0.460, 92]], 0.034, 0.0080], // rib cage edge
  [[[0.400, 66], [0.230, 70], [0.060, 66]], 0.050, 0.0110], // oblique over the hip bone
  [[[0.240, 126], [0.060, 145], [-0.130, 154]], [0.078, 0.088], 0.0320], // gluteus
  [[[0.960, 0], [0.820, 0], [0.680, 0]], 0.017, -0.0080], // breastbone
  [[[0.700, 0], [0.440, 0], [0.160, 0]], 0.015, -0.0060], // midline of the belly
  [[[0.340, 0]], 0.011, -0.0045], // navel
  [[[0.980, 180], [0.500, 180], [0.120, 180]], 0.022, -0.0110], // spine groove
  [[[0.110, 180], [0.000, 180], [-0.100, 180]], 0.016, -0.0120], // gluteal cleft
];

function torsoStrokes(d) {
  const { unit: u, muscle: m, joints: J } = d;
  const { skin } = torsoShape(d);
  const strokes = TORSO_MUSCLES.map(([path, radius, rise]) => ({
    path: path.map(([t, b]) => skin(t, b)), radius: Array.isArray(radius) ? radius.map((r) => r * u) : radius * u, rise: rise * u * m,
  }));
  // Collarbone, reaching past both ends so it fades into the breastbone and the shoulder.
  strokes.push({ path: [add(J.clavicle, [-0.024 * u, -0.044 * u, 0.006 * u]), add(J.shoulder, [0.010 * u, -0.044 * u, 0.034 * u])], radius: 0.020 * u, rise: 0.0065 * u });
  return strokes;
}

function headForms(forms, d) {
  const { unit: u, head: h, headScale: s, joints: J, build } = d;
  const k = (h / 0.24) * s;
  const at = (x, y, t) => [x * k, y * k, d.chin + t * h];
  buildLoftShell(forms, HEAD.map(([t, w, face, back]) => {
    const front = -face * k, rear = back * k;
    return { c: [0, (front + rear) / 2, d.chin + t * h], rx: w * k, ry: (rear - front) / 2, n: 2.15 };
  }), { segments: 36, steps: 4 });
  const neck = 0.055 * u * lerp(1, build, 0.8);
  buildLimbChain(forms, [
    [0, J.neck[1] + 0.004 * u, d.neckBase - 0.050 * u], [0, J.neck[1], d.neckBase + 0.010 * u], [0, lerp(J.neck[1], J.head[1], 0.6), d.chin + 0.06 * h], [0, J.head[1] + 0.010 * k, d.chin + 0.30 * h],
  ], [neck * 1.15, neck * 1.03, neck * 0.97, neck * 0.97], { segments: 24 });
  addMuscleBlob(forms, { from: at(0.053, 0.026, 0.28), to: add(J.clavicle, [-0.012 * u, -0.026 * u, 0.012 * u]), radius: [0.015 * u, 0.012 * u], normal: [0.6, -1, 0] });

  buildLimbChain(forms, [at(0, -0.080, 0.600), at(0, -0.0905, 0.500), at(0, -0.1010, 0.420), at(0, -0.1025, 0.388)], [0.0085, 0.0090, 0.0100, 0.0095].map((r) => r * k), { segments: 16 }); // nose
  addMuscleBlob(forms, { from: at(-0.0145, -0.0915, 0.378), to: at(0.0145, -0.0915, 0.378), radius: 0.0085 * k, normal: [0, -1, 0] }); // nostrils
  addMuscleBlob(forms, { from: at(0.071, 0.012, 0.330), to: at(0.080, 0.020, 0.590), radius: [0.0165 * k, 0.0085 * k], normal: [1, 0.25, 0], belly: 0.64 }); // ear
}

function headStrokes(d) {
  const k = (d.head / 0.24) * d.headScale;
  const at = ([x, y, t]) => [x * k, y * k, d.chin + t * d.head];
  return [
    [[[0.031, -0.086, 0.525]], 0.023, -0.0135], // eye socket
    [[[0.032, -0.082, 0.512]], 0.014, 0.0050], // closed eye
    [[[-0.004, -0.093, 0.640], [0.030, -0.090, 0.648], [0.062, -0.066, 0.618]], 0.017, 0.0055], // brow
    [[[0.020, -0.084, 0.420], [0.046, -0.072, 0.430], [0.072, -0.030, 0.480]], 0.024, 0.0055], // cheekbone
    [[[0.044, -0.068, 0.250]], 0.028, -0.0040], // hollow of the cheek
    [[[-0.034, -0.084, 0.268], [0, -0.092, 0.272], [0.034, -0.084, 0.268]], 0.0150, 0.0060], // lips
        [[[-0.030, -0.084, 0.178], [0, -0.092, 0.178], [0.030, -0.084, 0.178]], 0.013, -0.0030],
    [[[-0.030, -0.084, 0.080], [0, -0.092, 0.080], [0.030, -0.084, 0.080]], 0.019, 0.0060], // chin
    [[[0.040, -0.040, 0.090], [0.054, -0.012, 0.190], [0.062, 0.012, 0.330]], 0.022, 0.0060], // jaw
    [[[0.071, -0.040, 0.640]], 0.026, -0.0030], // temple
  ].map(([path, radius, rise]) => ({ path: path.map(at), radius: radius * k, rise: rise * k }));
}

// Muscle strokes along a limb. `line(t)` is the axis, `girth(t)` its radius in reference metres and
// `scale` the build. Rows read [[(t, bearing), ...], radius, rise]; bearings turn from `front`
// towards `outside`.
function limbStrokes(rows, { line, girth, front, outside, scale, muscle }) {
  return rows.map(([path, radius, rise]) => ({
    path: path.map(([t, bearing]) => {
      const a = (bearing * Math.PI) / 180;
      return add(line(t), mul(norm(add(mul(front, Math.cos(a)), mul(outside, Math.sin(a)))), girth(t) * scale));
    }),
    radius: Array.isArray(radius) ? radius.map((r) => r * scale) : radius * scale,
    rise: rise * scale * muscle,
  }));
}

// t runs 0..1 along the upper segment of a limb and 1..2 along the lower.
const jointed = (a, b, c) => (t) => (t < 1 ? lerp3(a, b, t) : lerp3(b, c, t - 1));

const ARM = [
  [-0.04, 0.046], [0.16, 0.049], [0.40, 0.047], [0.68, 0.043], [0.90, 0.040], [1.02, 0.0405], [1.16, 0.0430], [1.34, 0.0420], [1.60, 0.0350], [1.84, 0.0280], [2.04, 0.0260],
];

const ARM_MUSCLES = [
  [[[0.10, 6], [0.54, 0], [0.98, 4]], [0.036, 0.032], 0.0105], // biceps
  [[[0.06, 188], [0.44, 184], [0.92, 178]], [0.042, 0.032], 0.0110], // triceps
  [[[0.30, 92], [0.52, 90], [0.74, 90]], 0.024, -0.0040], // groove under the deltoid
  [[[0.76, 62], [1.14, 46], [1.62, 26]], [0.032, 0.024], 0.0100], // brachioradialis
  [[[0.82, 262], [1.22, 268], [1.74, 282]], [0.036, 0.026], 0.0085], // forearm flexors
  [[[0.86, 132], [1.26, 118], [1.72, 108]], [0.030, 0.024], 0.0060], // forearm extensors
  [[[0.99, 180]], 0.026, 0.0055], // elbow point
  [[[1.00, 0]], 0.026, -0.0030], // elbow crease
];

const armAxes = (d) => ({
  line: jointed(d.joints.shoulder, d.joints.elbow, d.joints.wrist), girth: (t) => sample(ARM, t)[1],
  front: [0, -1, 0], outside: [-d.armDir[2], 0, d.armDir[0]], scale: d.unit * lerp(1, d.build, 0.8) * d.limbGirth, muscle: d.muscle,
});

function armForms(forms, d) {
  const { line, outside, scale } = armAxes(d);
  // The forearm flattens towards the wrist, thumb edge forward.
  buildLimbChain(forms, ARM.map(([t]) => line(t)), ARM.map(([t, r]) => {
    const flat = smoothstep(1.3, 2.0, t);
    return [r * scale * lerp(1, 0.82, flat), r * scale * lerp(1, 1.12, flat)];
  }), { segments: 26, steps: 4 });
  // Deltoid caps the joint and tapers into the outside of the arm.
  const bulk = lerp(0.88, 1.03, d.muscle);
  buildLimbChain(forms, [
    add(line(0.00), mul(outside, 0.006 * scale)), add(line(0.15), mul(outside, 0.013 * scale)), add(line(0.33), mul(outside, 0.012 * scale)), add(line(0.54), mul(outside, 0.007 * scale)),
  ], [[0.042, 0.050], [0.045, 0.054], [0.042, 0.048], [0.034, 0.036]].map(([a, b]) => [a * scale * bulk, b * scale * bulk]), { segments: 26 });
}

function handForms(forms, d) {
  const { joints: J, handScale } = d;
  const k = d.unit * handScale;
  const along = d.foreDir;
  const palm = norm(cross(along, [0, -1, 0])); // towards the thigh
  const thumb = norm(cross(palm, along)); // forward
  const at = (a, t, p) => add(J.wrist, add(mul(along, a * k), add(mul(thumb, t * k), mul(palm, p * k))));
  const flat = (a, t, w, thick, n = 2.6) => ({ c: at(a, t, 0), rx: w * k, ry: thick * k, x: thumb, y: palm, n });
  buildLoftShell(forms, [flat(-0.030, 0, 0.026, 0.0200, 2), flat(0.004, 0, 0.0280, 0.0190, 2.2), flat(0.030, 0.002, 0.0350, 0.0175), flat(0.060, 0.001, 0.0415, 0.0165), flat(0.084, 0, 0.0420, 0.0145), flat(0.096, 0, 0.0385, 0.0110)], { segments: 28, steps: 4 });
  addMuscleBlob(forms, { from: at(0.012, 0.018, 0.005), to: at(0.060, 0.036, 0.008), radius: [0.017 * k, 0.015 * k], normal: palm }); // thumb base
  addMuscleBlob(forms, { from: at(0.012, -0.020, 0.005), to: at(0.070, -0.028, 0.005), radius: [0.013 * k, 0.013 * k], normal: palm }); // heel of the hand

  // Relaxed fingers: each joint curls a little further and the tips fan apart. Neighbours start
  // about a voxel apart and only spread from there. A gap that hovers near the voxel size fuses in
  // places and leaves holes through the hand.
  for (const [t, start, length, spread, r] of [[0.0338, 0.082, 0.98, 0.140, 0.0086], [0.0116, 0.086, 1.07, 0.040, 0.0088], [-0.0106, 0.084, 1.0, -0.055, 0.0085], [-0.0320, 0.078, 0.80, -0.150, 0.0082]]) {
    const points = [at(start, t, 0.001)];
    let bend = 0;
    [[0.040, 0.16], [0.026, 0.24], [0.019, 0.20]].forEach(([segment, more], i) => {
      bend += more;
      const dir = norm(add(add(mul(along, Math.cos(bend)), mul(palm, Math.sin(bend))), mul(thumb, spread)));
      points.push(add(points[i], mul(dir, segment * length * k)));
    });
    buildLimbChain(forms, points, [r, r * 0.98, r * 0.92, r * 0.82].map((x) => x * k), { segments: 14, steps: 3, side: palm });
  }
  buildLimbChain(forms, [at(0.024, 0.030, 0.008), at(0.056, 0.052, 0.015), at(0.074, 0.058, 0.018), at(0.088, 0.061, 0.020)], [0.0135, 0.0115, 0.0110, 0.0090].map((r) => r * k), { segments: 16, steps: 3, side: palm });
}

const LEG = [
  [-0.05, 0.084], [0.12, 0.086], [0.34, 0.079], [0.60, 0.068], [0.84, 0.059], [1.00, 0.0565], [1.12, 0.0550], [1.30, 0.0555], [1.55, 0.0475], [1.78, 0.0365], [1.98, 0.0340],
];

const LEG_MUSCLES = [
  [[[-0.06, 16], [0.45, 6], [1.00, 2]], [0.056, 0.036], 0.0110], // rectus femoris
  [[[0.00, 80], [0.50, 68], [1.00, 46]], [0.054, 0.036], 0.0110], // vastus lateralis
  [[[0.42, -38], [0.78, -44], [1.02, -46]], [0.036, 0.034], 0.0110], // vastus medialis
  [[[0.00, 168], [0.50, 174], [1.02, 172]], [0.060, 0.036], 0.0100], // hamstrings
  [[[1.00, 0]], 0.034, 0.0065], // kneecap
  [[[1.065, 0]], 0.022, -0.0030],
  [[[1.00, 180]], 0.036, -0.0050], // hollow of the knee
  [[[0.96, 214], [1.28, 204], [1.66, 192]], [0.040, 0.026], 0.0180], // calf, inner head
  [[[0.96, 146], [1.24, 152], [1.58, 166]], [0.038, 0.026], 0.0150], // calf, outer head
  [[[1.02, 32], [1.38, 22], [1.86, 10]], [0.030, 0.018], 0.0055], // shin
  [[[1.52, 180], [1.80, 180], [2.10, 180]], [0.020, 0.018], 0.0060], // achilles
  [[[1.62, 128], [1.86, 122], [2.02, 120]], 0.018, -0.0050],
  [[[1.62, -128], [1.86, -122], [2.02, -120]], 0.018, -0.0050],
  [[[1.98, 88]], 0.017, 0.0060], // ankle bones
  [[[1.96, -88]], 0.017, 0.0060],
];

const legAxes = (d) => ({
  line: jointed(d.joints.hip, d.joints.knee, d.joints.ankle), girth: (t) => sample(LEG, t)[1],
  front: [0, -1, 0], outside: [1, 0, 0], scale: d.unit * lerp(1, d.build, 0.8) * d.limbGirth, muscle: d.muscle,
});

function legForms(forms, d) {
  const { line, scale } = legAxes(d);
  const from = forms.pos.length;
  buildLimbChain(forms, LEG.map(([t]) => line(t)), LEG.map(([t, r]) => {
    const flat = smoothstep(1.4, 1.95, t);
    return [r * scale * lerp(0.96, 0.88, flat), r * scale * lerp(1.04, 1.12, flat)];
  }), { segments: 30, steps: 4 });
  // Heavy thighs press flat against the midline instead of fusing with their twin.
  const gap = 0.006 * d.unit, crotch = d.up(-0.135);
  for (let v = from; v < forms.pos.length; v += 3) if (forms.pos[v + 2] < crotch) forms.pos[v] = Math.max(gap, forms.pos[v]);
}

function footForms(forms, d) {
  const { joints: J, unit: u, footDir: f, heelToAnkle } = d;
  const k = u * d.footScale;
  const across = [-f[1], f[0], 0]; // towards the outside of the left foot
  const heel = add([J.ankle[0], J.ankle[1], 0], mul(f, -heelToAnkle));
  const bottom = -0.007 * k;
  // Distance from the heel, half width, top height, outward shift.
  const loft = [
    [0.004, 0.018, 0.036, 0], [0.014, 0.0285, 0.056, 0], [0.040, 0.0330, 0.080, 0], [0.074, 0.0325, 0.094, 0], [0.108, 0.0335, 0.080, 0.002],
    [0.142, 0.0390, 0.062, 0.004], [0.176, 0.0455, 0.046, 0.003], [0.205, 0.0475, 0.035, 0.002], [0.232, 0.0440, 0.027, 0.002], [0.250, 0.036, 0.022, 0.001], [0.260, 0.022, 0.016, 0],
  ];
  buildLoftShell(forms, loft.map(([s, w, top, out]) => ({
    c: add(add(heel, mul(f, s * k)), add(mul(across, out * k), [0, 0, (top * k + bottom) / 2])), rx: w * k, ry: (top * k - bottom) / 2, x: across, y: [0, 0, 1], n: 2.7,
  })), { segments: 28, steps: 4 });
  const p = (s, out, z) => add(add(heel, mul(f, s * k)), add(mul(across, out * k), [0, 0, z * k]));
  // Big toe, then four smaller toes stepping back.
  for (const [out, tip, r] of [[-0.0300, 0.2665, 0.0125], [-0.0085, 0.2630, 0.0090], [0.0085, 0.2560, 0.0085], [0.0240, 0.2465, 0.0080], [0.0380, 0.2340, 0.0078]]) {
    buildLimbChain(forms, [p(tip - 0.052, out * 0.96, 0.016), p(tip - 0.026, out, 0.0135), p(tip - r, out, 0.0085)], [r * k, r * 1.02 * k, r * 0.94 * k], { segments: 12, steps: 3 });
  }
}

/// Names the part of the body a skin point lies on: 'head', 'trunk', 'arm', 'hand', 'leg' or 'foot'.
/// Paint, charts and garments share it, so a sleeve never spills onto the ribs it hangs beside.
export function bodyRegion(dims) {
  const { joints: J, unit: u } = dims;
  const thick = u * lerp(1, dims.build, 0.8) * dims.limbGirth;
  const beyond = (p, a, b) => dot(sub(p, a), norm(sub(b, a)));
  return ([x, y, z]) => {
    const p = [Math.abs(x), y, z];
    const upper = nearSegment(p, J.shoulder, J.elbow).distance, lower = nearSegment(p, J.elbow, J.fingertip).distance;
    const leg = Math.min(nearSegment(p, J.hip, J.knee).distance, nearSegment(p, J.knee, J.ankle).distance, nearSegment(p, J.ankle, J.toe).distance);
    if (Math.min(upper, lower) < leg) {
      if (lower < 0.09 * u * dims.handScale && beyond(p, J.wrist, J.knuckles) > 0) return 'hand';
      if ((upper < 0.066 * thick || lower < 0.07 * thick) && beyond(p, J.shoulder, J.elbow) > 0.02 * u) return 'arm';
    }
    if (z < dims.ankleHeight * 0.95) return 'foot';
    if (z < dims.up(-0.10)) return 'leg';
    return z > dims.chin + 0.02 * dims.head || (z > dims.chin - 0.02 * u && y < -0.03 * u) ? 'head' : 'trunk';
  };
}

/// The left half of a human as loose forms, ready for fuseForms. Add to them before fusing for
/// horns, tails or armour that should grow out of the skin.
export function humanoidForms(dims) {
  const forms = createForms();
  torsoForms(forms, dims);
  headForms(forms, dims);
  armForms(forms, dims);
  handForms(forms, dims);
  legForms(forms, dims);
  footForms(forms, dims);
  return forms;
}

/// fuseForms options for humanoidForms: muscle strokes, where detail goes and what stays crisp.
export function humanoidSculpt(dims) {
  const { unit: u, joints: J, head: h, headScale } = dims;
  const k = (h / 0.24) * headScale;
  const near = (p, q, r) => Math.exp(-((vlen(sub(p, q)) / r) ** 2));
  const handAt = lerp3(J.wrist, J.fingertip, 0.6);
  const region = bodyRegion(dims);
  const face = [0, -0.095 * k, dims.chin + 0.40 * h];
  return {
    smooth: 28,
    floor: true,
    genus: 0,
    detail: (p) => Math.max(
      0.12,
      region(p) === 'hand' ? 0.95 : 0,
      1.0 * near(p, face, 0.10 * k),
      p[2] > dims.chin ? 0.34 : 0,
      p[2] < 0.05 * u ? 0.36 : 0,
      0.34 * near(p, J.shoulder, 0.10 * u), 0.42 * near(p, J.elbow, 0.055 * u),
      0.34 * near(p, J.hip, 0.12 * u), 0.42 * near(p, J.knee, 0.075 * u), 0.3 * near(p, J.ankle, 0.05 * u),
    ),
    crisp: (p) => Math.max(0.6 * near(p, face, 0.06 * k), 0.8 * near(p, handAt, 0.075 * u * dims.handScale)),
    strokes: [
      ...torsoStrokes(dims), ...limbStrokes(ARM_MUSCLES, armAxes(dims)), ...limbStrokes(LEG_MUSCLES, legAxes(dims)), ...headStrokes(dims),
    ],
  };
}

/// Build the reference human from numbers alone; see humanoidDimensions for what they mean.
/// Returns { ob, dims, bones, mesh, skin, report, uvs, charts }. `skin` still has to be bound with
/// bindSkin, so wardrobe parts can copy its weights first.
export async function buildHumanoidBody(params = {}, { name = 'Body', triangles = 5400, voxel = 0.0045 } = {}) {
  const dims = humanoidDimensions(params);
  // Small hands bring the fingers closer together, so the voxels shrink with them.
  const { ob, mesh, report } = await fuseForms(name, humanoidForms(dims), { voxel: voxel * dims.unit * Math.min(1, dims.handScale), triangles, ...humanoidSculpt(dims) });

  const bones = humanoidBones(dims);
  const skin = humanoidSkin(mesh, dims, bones);
  const { uvs, charts } = unwrapCharts(ob, mesh, humanoidCharts(dims));
  return { ob, dims, bones, mesh, skin, report, uvs, charts };
}

/// Capsule weights tuned for a humanoid, smoothed over the mesh and made exactly symmetric.
export function humanoidSkin(mesh, dims, bones) {
  const { unit: u, joints: J } = dims;
  const ankle = dims.ankleHeight;
  const limb = u * lerp(1, dims.build, 0.8) * dims.limbGirth;
  const skin = capsuleSkin(mesh.positions, bones, {
    falloff: 4,
    masks: [
      // Soles belong to the foot alone, so a planted foot never creeps when the shin leans.
      { bones: /LowerLeg$/, weight: (p) => smoothstep(0.35 * ankle, 0.95 * ankle, p[2]) },
      // The arm carries its own flesh and the shoulder cap. Ribs beside the armpit are just as close
      // to its bone, and would swing out like a wing when it lifts, so they are held by their
      // distance from its axis.
      {
        bones: /UpperArm$/, weight: (p) => {
          const q = [Math.abs(p[0]), p[1], p[2]];
          const out = dot(sub(q, J.shoulder), dims.armDir);
          const off = sub(sub(q, J.shoulder), mul(dims.armDir, out));
          const inward = smoothstep(0, 0.6, dot(norm(off), [dims.armDir[2], 0, -dims.armDir[0]]));
          // The armpit turns over a short stretch, because whatever turns halfway swings widest.
          const hollow = lerp(1, smoothstep(0.035 * limb, 0.110 * limb, out), inward);
          return hollow * smoothstep(0.45, 0.95, q[0] / J.shoulder[0]) * (1 - inward * smoothstep(0.050 * limb, 0.085 * limb, vlen(off)));
        },
      },
      { bones: /Shoulder$/, weight: (p) => smoothstep(dims.up(0.45), dims.up(0.74), p[2]) },
      { bones: 'Head', weight: (p) => smoothstep(dims.chin - 0.045 * u, dims.chin + 0.01 * u, p[2] - 0.25 * p[1]) },
      { bones: 'Hips', weight: (p) => 1 - smoothstep(0.0, 0.42, (dims.hip - p[2]) / (dims.hip - J.knee[2])) },
    ],
  });
  const armpit = add(J.shoulder, add(mul(dims.armDir, 0.07 * limb), mul([dims.armDir[2], 0, -dims.armDir[0]], 0.05 * limb)));
  smoothSkin(skin, vertexNeighbours(mesh.positions, mesh.face_vertices, mesh.face_sizes), {
    iterations: 3,
    factor: 0.5,
    strength: (v) => 1 - 0.3 * Math.exp(-((vlen(sub([Math.abs(mesh.positions[v * 3]), mesh.positions[v * 3 + 1], mesh.positions[v * 3 + 2]], armpit)) / (0.06 * limb)) ** 2)),
  });
  // Smoothing carries a trace of shin back onto the sole; take it out again.
  const B = skin.bones.length;
  skin.bones.forEach((bone, b) => {
    if (/LowerLeg$/.test(bone)) for (let v = 0; v < skin.n; v++) skin.w[v * B + b] *= smoothstep(0.30 * ankle, 0.75 * ankle, mesh.positions[v * 3 + 2]);
  });
  return symmetrizeSkin(skin, mesh.mirror);
}

/// Chart names for unwrapCharts: front and back halves for the trunk and limbs, split along the
/// silhouette where a seam shows least.
export function humanoidCharts(dims) {
  const { joints: J, unit: u } = dims;
  const region = bodyRegion(dims);
  const palm = norm(cross(dims.foreDir, [0, -1, 0]));
  // Ahead of the bones or behind them, following the bend at the middle joint.
  const facing = (p, a, b, c) => {
    const [near, from, to] = [[a, b], [b, c]].map(([i, j]) => [nearSegment(p, i, j), i, j]).sort((s, t) => s[0].distance - t[0].distance)[0];
    return p[1] < lerp(from[1], to[1], near.t) ? 'front' : 'back';
  };
  return (q, n) => {
    const side = q[0] >= 0 ? 'l' : 'r';
    const p = [Math.abs(q[0]), q[1], q[2]];
    const facingPalm = n[0] * palm[0] * Math.sign(q[0]) + n[1] * palm[1] + n[2] * palm[2] > 0;
    switch (region(p)) {
      case 'hand': return `${facingPalm ? 'palm' : 'hand'}_${side}`;
      case 'arm': return `arm_${facing(p, J.shoulder, J.elbow, J.wrist)}_${side}`;
      case 'foot': return p[2] < 0.012 * u ? `sole_${side}` : `foot_${side}`;
      case 'leg': return `leg_${facing(p, J.hip, J.knee, J.ankle)}_${side}`;
      case 'head': return p[1] < 0.004 * u ? 'face' : 'skull';
      default: return p[1] < 0.004 * u ? 'chest' : 'back';
    }
  };
}
