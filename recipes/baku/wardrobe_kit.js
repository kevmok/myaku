// Clothing, armour and surface building blocks for Myaku Baku recipes.
//
//   swatchAtlas, surfaceAtlas   padded PBR atlases: painted swatches, or paint baked onto a mesh
//   bodyLoop, limbLoop          loops that hug a body at a chosen clearance
//   bodyShell                   skin-tight garment lifted off the body, with its exact weights
//   garmentLoft, bandRing       sleeves, skirts, belts, cuffs, plates and pauldrons
//   clothRibbon                 straps, scarves and sashes along a Catmull-Rom path
//   dressBody                   parts -> one skinned object ready for bindSkin
//
// `body` is what buildHumanoidBody returns, or any { mesh, skin, bones, uvs } of the same shape, so
// a creature made with fuseForms and capsuleSkin can be dressed too. Every part is a plain
// { pos, tri, uv } where uv runs 0..1 per corner and pos may carry its own skin weights.

import { TAU, add, clamp01, cross, dot, lerp, mul, norm, sub, vlen } from './cozy_kit.js';
import { clipTriangles, vertexNormals } from './body_kit.js';
import { allocPixels, buildPbrMaterial, heightToNormal, makePackedImage, setPixel } from './pbr_tex.js';
import { capsuleSkin, limitInfluences, smoothSkin, vertexNeighbours } from './rig_standard.js';

// ---------------------------------------------------------------------------------------------
// Atlases
// ---------------------------------------------------------------------------------------------

function atlasMaterial(name, size, { albedo, orm, height }, { bump = 3, normalStrength = 0.8 }) {
  return buildPbrMaterial({
    name,
    albedoImg: makePackedImage(`${name}_albedo`, size, size, albedo, 'sRGB'),
    ormImg: makePackedImage(`${name}_orm`, size, size, orm, 'Non-Color'),
    normalImg: makePackedImage(`${name}_normal`, size, size, heightToNormal(height, size, size, bump, false), 'Non-Color'),
    normalStrength,
    extension: 'CLIP',
  });
}

const blankMaps = (size) => ({ albedo: allocPixels(size, size), orm: allocPixels(size, size, 1, 0.8, 0, 1), height: new Float32Array(size * size).fill(0.5) });

function writeTexel(maps, size, x, y, s) {
  setPixel(maps.albedo, size, x, y, s.c[0], s.c[1], s.c[2]);
  setPixel(maps.orm, size, x, y, s.ao ?? 1, clamp01(s.rough ?? 0.6), s.metal ?? 0);
  maps.height[y * size + x] = clamp01(s.h ?? 0.5);
}

/// One material from many painted swatches.
///   swatches  { key: { rect: [x0, y0, x1, y1] in pixels, paint(u, v) -> { c, rough, metal, ao, h } } }
/// Each swatch repeats its edge into a `gutter`, so mip levels never mix neighbours. place(key, u, v)
/// maps 0..1 swatch coordinates to atlas UVs.
export function swatchAtlas({ name, size = 512, swatches, gutter = 6, bump = 3, normalStrength = 0.8 }) {
  const maps = blankMaps(size);
  for (const [key, { rect: [x0, y0, x1, y1], paint }] of Object.entries(swatches)) {
    const w = x1 - x0 - 2 * gutter, h = y1 - y0 - 2 * gutter;
    if (w < 2 || h < 2) throw new Error(`swatchAtlas: ${key} is smaller than its gutter`);
    for (let y = y0; y < y1; y++) {
      for (let x = x0; x < x1; x++) writeTexel(maps, size, x, y, paint(clamp01((x + 0.5 - x0 - gutter) / w), clamp01((y + 0.5 - y0 - gutter) / h)));
    }
  }
  return {
    material: atlasMaterial(name, size, maps, { bump, normalStrength }),
    place(key, u, v) {
      const swatch = swatches[key];
      if (!swatch) throw new Error(`swatchAtlas: no swatch ${key}`);
      const [x0, y0, x1, y1] = swatch.rect;
      return [lerp(x0 + gutter, x1 - gutter, clamp01(u)) / size, lerp(y0 + gutter, y1 - gutter, clamp01(v)) / size];
    },
  };
}

/// Bake paint(p, n, uv) -> { c, rough, metal, ao, h } over an unwrapped mesh, where p and n are the
/// surface position and normal in armature space. Stripes, seams and panels stay continuous across
/// UV charts because they are painted in 3D. Charts bleed `padding` pixels outwards, and each texel
/// averages `samples` x `samples` points so thin lines stay whole.
export function surfaceAtlas({ name, size = 512, mesh, uvs, paint, padding = 8, samples = 2, bump = 3, normalStrength = 0.8 }) {
  const { positions: pos, face_vertices: tri } = mesh;
  const normals = vertexNormals(pos, tri);
  const maps = blankMaps(size);
  const covered = new Uint8Array(size * size);
  const P = (a, v) => [a[v * 3], a[v * 3 + 1], a[v * 3 + 2]];
  for (let f = 0; f < tri.length; f += 3) {
    const t = [0, 1, 2].map((k) => [uvs[(f + k) * 2] * size - 0.5, uvs[(f + k) * 2 + 1] * size - 0.5]);
    const area = (t[1][0] - t[0][0]) * (t[2][1] - t[0][1]) - (t[2][0] - t[0][0]) * (t[1][1] - t[0][1]);
    if (Math.abs(area) < 1e-9) continue;
    const p = [0, 1, 2].map((k) => P(pos, tri[f + k])), n = [0, 1, 2].map((k) => P(normals, tri[f + k]));
    const [xa, xb] = [Math.min(...t.map((q) => q[0])), Math.max(...t.map((q) => q[0]))];
    const [ya, yb] = [Math.min(...t.map((q) => q[1])), Math.max(...t.map((q) => q[1]))];
    for (let y = Math.max(0, Math.ceil(ya - 0.5)); y <= Math.min(size - 1, Math.floor(yb + 0.5)); y++) {
      for (let x = Math.max(0, Math.ceil(xa - 0.5)); x <= Math.min(size - 1, Math.floor(xb + 0.5)); x++) {
        const share = (sx, sy) => [0, 1, 2].map((k) => {
          const [i, j] = [t[(k + 1) % 3], t[(k + 2) % 3]];
          return ((i[0] - sx) * (j[1] - sy) - (j[0] - sx) * (i[1] - sy)) / area;
        });
        // Accept a sliver outside the triangle: chart rims then hold their own colour.
        const inside = Math.min(...share(x, y));
        if (inside < -0.35 || (inside < 0 && covered[y * size + x])) continue;
        const sum = { c: [0, 0, 0], rough: 0, metal: 0, ao: 0, h: 0 }, part = 1 / (samples * samples);
        for (let i = 0; i < samples * samples; i++) {
          const sx = x + ((i % samples) + 0.5) / samples - 0.5, sy = y + (Math.floor(i / samples) + 0.5) / samples - 0.5;
          const b = share(sx, sy);
          const mix = (q) => add(add(mul(q[0], b[0]), mul(q[1], b[1])), mul(q[2], b[2]));
          const s = paint(mix(p), norm(mix(n)), [(sx + 0.5) / size, (sy + 0.5) / size]);
          sum.c = add(sum.c, mul(s.c, part));
          sum.rough += (s.rough ?? 0.6) * part;
          sum.metal += (s.metal ?? 0) * part;
          sum.ao += (s.ao ?? 1) * part;
          sum.h += (s.h ?? 0.5) * part;
        }
        writeTexel(maps, size, x, y, sum);
        covered[y * size + x] = inside < 0 ? 2 : 1;
      }
    }
  }
  // Grow the charts outwards a ring at a time by averaging the neighbours already painted.
  let filled = covered;
  for (let ring = 0; ring < padding; ring++) {
    const next = Uint8Array.from(filled);
    for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
      const at = y * size + x;
      if (filled[at]) continue;
      const near = [];
      for (const [dx, dy] of [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, -1], [-1, 1], [1, 1]]) {
        const i = x + dx, j = y + dy;
        if (i >= 0 && j >= 0 && i < size && j < size && filled[j * size + i]) near.push(j * size + i);
      }
      if (!near.length) continue;
      for (const map of [maps.albedo, maps.orm]) for (let k = 0; k < 3; k++) map[at * 4 + k] = near.reduce((s, i) => s + map[i * 4 + k], 0) / near.length;
      maps.height[at] = near.reduce((s, i) => s + maps.height[i], 0) / near.length;
      next[at] = 1;
    }
    filled = next;
  }
  return { material: atlasMaterial(name, size, maps, { bump, normalStrength }), coverage: covered.reduce((s, v) => s + (v ? 1 : 0), 0) / covered.length };
}

// ---------------------------------------------------------------------------------------------
// Curves and loops
// ---------------------------------------------------------------------------------------------

/// Points along a Catmull-Rom curve through `points`: `samples` + 1 of them.
export function catmullRom(points, samples, closed = false) {
  const n = points.length, spans = closed ? n : n - 1;
  const P = (i) => (closed ? points[((i % n) + n) % n] : points[Math.max(0, Math.min(n - 1, i))]);
  return Array.from({ length: samples + 1 }, (_, k) => {
    const t = (k / samples) * spans, i = Math.min(spans - 1, Math.floor(t)), f = t - i;
    const [a, b, c, d] = [P(i - 1), P(i), P(i + 1), P(i + 2)];
    return b.map((_, q) => 0.5 * (2 * b[q] + (c[q] - a[q]) * f + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * f * f + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * f * f * f));
  });
}

/// A loop that hugs the body: rays leave `origin` square to `axis` and stop where they come out of
/// the skin, plus `offset`. `front` is bearing 0 and `segments` rays turn counter-clockwise about the
/// axis: 90 is the body's left on an upward trunk axis, and the inner side of a left arm or leg. A ray still inside the body after `reach` metres is an error, unless `sink` is set: then it
/// ends there, for sleeve heads and pauldrons that run into the trunk. `arc: [from, to]` in degrees
/// gives an open loop for plates.
export function bodyLoop(mesh, { origin, axis = [0, 0, 1], front = [0, -1, 0], offset = 0.004, segments = 32, reach = 0.4, sink = false, arc = null }) {
  const w = norm(axis);
  const u = norm(sub(front, mul(w, dot(front, w)))), v = cross(w, u);
  const { positions: pos, face_vertices: tri } = mesh;
  const P = (i) => [pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]];
  const near = [];
  for (let f = 0; f < tri.length; f += 3) {
    const h = [0, 1, 2].map((k) => dot(sub(P(tri[f + k]), origin), w));
    if (Math.min(...h) <= 0 && Math.max(...h) >= 0) near.push([P(tri[f]), P(tri[f + 1]), P(tri[f + 2])]);
  }
  const count = arc ? segments + 1 : segments;
  const range = arc ? arc.map((a) => (a * Math.PI) / 180) : [0, TAU];
  return Array.from({ length: count }, (_, i) => {
    const a = lerp(range[0], range[1], i / segments);
    const d = add(mul(u, Math.cos(a)), mul(v, Math.sin(a)));
    let exit = Infinity;
    for (const [A, B, Q] of near) {
      const e1 = sub(B, A), e2 = sub(Q, A), h = cross(d, e2), det = dot(e1, h);
      if (det > -1e-12) continue; // only faces seen from inside, where a ray leaves the body
      const s = sub(origin, A), x = dot(s, h) / det, q = cross(s, e1), y = dot(d, q) / det;
      if (x < -1e-6 || y < -1e-6 || x + y > 1 + 1e-6) continue;
      const t = dot(e2, q) / det;
      if (t > 0 && t < exit) exit = t;
    }
    if (exit > reach && !sink) throw new Error(`bodyLoop: no skin within ${reach} m of ${origin.map((c) => c.toFixed(3))} at bearing ${((a * 180) / Math.PI).toFixed(0)}`);
    return add(origin, mul(d, exit > reach ? reach : exit + offset));
  });
}

/// bodyLoop around a bone, `t` of the way from its head to its tail (t may leave 0..1 a little).
export function limbLoop(body, boneName, t, options = {}) {
  const bone = body.bones.find((b) => b.name === boneName);
  if (!bone) throw new Error(`limbLoop: no bone ${boneName}`);
  const axis = sub(bone.tail, bone.head);
  return bodyLoop(body.mesh, { origin: add(bone.head, mul(axis, t)), axis, reach: 0.2, ...options });
}

// ---------------------------------------------------------------------------------------------
// Garment geometry
// ---------------------------------------------------------------------------------------------

const emptyPart = () => ({ pos: [], tri: [], uv: [] });

function addQuad(part, a, b, c, d, uvs) {
  part.tri.push(a, b, c, a, c, d);
  part.uv.push(...uvs[0], ...uvs[1], ...uvs[2], ...uvs[0], ...uvs[2], ...uvs[3]);
}

/// Loft a wall of `thickness` through `loops` (from limbLoop, bodyLoop or your own points), listed
/// along the axis they turn counter-clockwise about. Closed loops make sleeves, skirts and belts;
/// pass `open: true` for loops made with `arc` to get plates, tassets and pauldrons. Hems are closed
/// and slightly rolled. `steps` smooths between loops, and `bulge(u, v)` lifts the outside in metres.
export function garmentLoft({ loops, thickness = 0.004, open = false, steps = 2, bulge = null }) {
  const n = loops[0].length;
  if (loops.some((l) => l.length !== n)) throw new Error('garmentLoft: loops differ in length');
  const rows = (loops.length - 1) * steps + 1;
  const strands = Array.from({ length: n }, (_, i) => catmullRom(loops.map((l) => l[i]), rows - 1));
  const outer = Array.from({ length: rows }, (_, j) => strands.map((s) => s[j]));
  const at = (j, i) => outer[Math.max(0, Math.min(rows - 1, j))][open ? Math.max(0, Math.min(n - 1, i)) : ((i % n) + n) % n];
  const lift = outer.map((ring, j) => ring.map((_, i) => norm(cross(sub(at(j, i + 1), at(j, i - 1)), sub(at(j + 1, i), at(j - 1, i))))));
  const part = emptyPart();
  const spans = open ? n - 1 : n;
  const push = (p) => part.pos.push(p[0], p[1], p[2]) / 3 - 1;
  // Outside sits proud of the loop by the wall thickness; its rim is pulled in to round the hem.
  const out = outer.map((ring, j) => ring.map((p, i) => {
    const rim = j === 0 || j === rows - 1 || (open && (i === 0 || i === n - 1));
    return push(add(p, mul(lift[j][i], thickness * (rim ? 0.55 : 1) + (bulge ? bulge(i / spans, j / (rows - 1)) : 0))));
  }));
  const inn = outer.map((ring) => ring.map((p) => push(p)));
  const uv = (i, j) => [i / spans, j / (rows - 1)];
  for (let j = 0; j + 1 < rows; j++) for (let i = 0; i < spans; i++) {
    const k = (i + 1) % n;
    const q = [uv(i, j), uv(i + 1, j), uv(i + 1, j + 1), uv(i, j + 1)];
    addQuad(part, out[j][i], out[j][k], out[j + 1][k], out[j + 1][i], q);
    addQuad(part, inn[j][k], inn[j][i], inn[j + 1][i], inn[j + 1][k], [q[1], q[0], q[3], q[2]]);
  }
  const strip = 0.03;
  for (let i = 0; i < spans; i++) {
    const k = (i + 1) % n, L = rows - 1;
    addQuad(part, inn[0][i], inn[0][k], out[0][k], out[0][i], [[i / spans, 0], [(i + 1) / spans, 0], [(i + 1) / spans, strip], [i / spans, strip]]);
    addQuad(part, out[L][i], out[L][k], inn[L][k], inn[L][i], [[i / spans, 1 - strip], [(i + 1) / spans, 1 - strip], [(i + 1) / spans, 1], [i / spans, 1]]);
  }
  if (open) for (let j = 0; j + 1 < rows; j++) {
    const v0 = j / (rows - 1), v1 = (j + 1) / (rows - 1), e = n - 1;
    addQuad(part, inn[j][0], out[j][0], out[j + 1][0], inn[j + 1][0], [[0, v0], [strip, v0], [strip, v1], [0, v1]]);
    addQuad(part, out[j][e], inn[j][e], inn[j + 1][e], out[j + 1][e], [[1 - strip, v0], [1, v0], [1, v1], [1 - strip, v1]]);
  }
  return part;
}

/// Belt, cuff or collar: a band of `height` centred on one loop, square to the loop's plane.
export function bandRing({ loop, axis, height = 0.03, thickness = 0.005, open = false }) {
  const w = mul(norm(axis), height / 2);
  return garmentLoft({ loops: [loop.map((p) => sub(p, w)), loop, loop.map((p) => add(p, w))], thickness, open, steps: 1 });
}

/// Flat cloth strip along a Catmull-Rom path. `face` is the way its broad side looks, one vector or
/// one per point; `width` is a number or one per point; `sag` drops the middle between points.
export function clothRibbon({ points, width = 0.04, face = [0, -1, 0], thickness = 0.004, samples = points.length * 5, sag = 0 }) {
  const rows = points.map((p, i) => {
    const f = Array.isArray(face[0]) ? face[i] : face;
    return [...p, ...f, Array.isArray(width) ? width[i] : width];
  });
  const path = catmullRom(rows, samples);
  const part = emptyPart();
  const rings = path.map((row, k) => {
    const p = [row[0], row[1], row[2] - sag * Math.sin((k / samples) * Math.PI)];
    const next = path[Math.min(samples, k + 1)], last = path[Math.max(0, k - 1)];
    const t = norm(sub(next.slice(0, 3), last.slice(0, 3)));
    const f = norm(sub(row.slice(3, 6), mul(t, dot(row.slice(3, 6), t))));
    const w = mul(cross(t, f), row[6] / 2);
    const h = mul(f, thickness / 2), thin = mul(h, 0.35);
    // Six corners: a crowned front, a crowned back and two thin selvedges.
    return [add(sub(p, w), thin), add(p, h), add(add(p, w), thin), sub(add(p, w), thin), sub(p, h), sub(sub(p, w), thin)]
      .map((q) => part.pos.push(...q) / 3 - 1);
  });
  const across = [0, 0.5, 1, 1, 0.5, 0];
  for (let k = 0; k < samples; k++) for (let i = 0; i < 6; i++) {
    const j = (i + 1) % 6, u0 = k / samples, u1 = (k + 1) / samples;
    // The selvedges reuse a thin strip of the cloth's edge, so no face has zero area in UV.
    const [a, b] = across[i] === across[j] ? [across[i], Math.abs(across[i] - 0.02)] : [across[i], across[j]];
    addQuad(part, rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i], [[u0, a], [u0, b], [u1, b], [u1, a]]);
  }
  for (const [k, flip] of [[0, true], [samples, false]]) {
    const r = rings[k], u = k ? 1 : 0, v = k ? 0.98 : 0.02;
    for (const [a, b, c, d] of [[0, 1, 4, 5], [1, 2, 3, 4]]) {
      const order = flip ? [d, c, b, a] : [a, b, c, d];
      addQuad(part, ...order.map((i) => r[i]), order.map((i) => [i < 3 ? u : v, across[i]]));
    }
  }
  return part;
}

/// Skin-tight garment: the part of the body where inside(p) >= 0, lifted `offset` along the normals.
/// inside(p) is a signed distance in metres, so hems are clean cuts through the body's triangles.
/// It keeps the body's own weights and can never slide through the skin. Swatches read the body's UVs.
export function bodyShell(body, { inside, offset = 0.004, hem = 0.002 }) {
  const { positions: pos, face_vertices: tri } = body.mesh;
  const B = body.skin.bones.length, stride = 8 + B;
  const normals = vertexNormals(pos, tri);
  const rows = [], split = [], ids = new Map(), value = [];
  for (let c = 0; c < tri.length; c++) {
    const v = tri[c], u = body.uvs[c * 2], w = body.uvs[c * 2 + 1];
    const key = `${v},${Math.round(u * 1e6)},${Math.round(w * 1e6)}`;
    if (!ids.has(key)) {
      ids.set(key, value.length);
      const p = [pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]];
      rows.push(...p, normals[v * 3], normals[v * 3 + 1], normals[v * 3 + 2], u, w);
      for (let k = 0; k < B; k++) rows.push(body.skin.w[v * B + k]);
      value.push(inside(p));
    }
    split.push(ids.get(key));
  }
  const cut = clipTriangles(rows, split, value, { snap: 0.002, stride });
  const n = cut.cut.length;
  const part = { ...emptyPart(), weights: { bones: body.skin.bones, rows: [] } };
  const push = (v, lift) => {
    const r = cut.rows.slice(v * stride, (v + 1) * stride);
    part.weights.rows.push(r.slice(8));
    return part.pos.push(r[0] + r[3] * lift, r[1] + r[4] * lift, r[2] + r[5] * lift) / 3 - 1;
  };
  const uvOf = (v) => [cut.rows[v * stride + 6], cut.rows[v * stride + 7]];
  for (let v = 0; v < n; v++) push(v, offset);
  for (const v of cut.tri) {
    part.tri.push(v);
    part.uv.push(...uvOf(v));
  }
  // Turn each hem in to just under the skin.
  const edges = new Set();
  for (let i = 0; i < cut.tri.length; i += 3) for (let k = 0; k < 3; k++) edges.add(`${cut.tri[i + k]},${cut.tri[i + ((k + 1) % 3)]}`);
  const under = new Map();
  const inner = (v) => {
    if (!under.has(v)) under.set(v, push(v, -hem));
    return under.get(v);
  };
  for (const e of edges) {
    const [a, b] = e.split(',').map(Number);
    if (cut.cut[a] && cut.cut[b] && !edges.has(`${b},${a}`)) {
      const [ua, ub] = [uvOf(a), uvOf(b)];
      const lift = (q) => [q[0] + 0.004, q[1] + 0.004];
      addQuad(part, b, a, inner(a), inner(b), [ub, ua, lift(ua), lift(ub)]);
    }
  }
  return part;
}

/// Mirror a part across x = 0, keeping it right side out.
export function mirrorPart(part) {
  const out = { pos: part.pos.map((v, i) => (i % 3 === 0 ? -v : v)), tri: [], uv: [] };
  for (let i = 0; i < part.tri.length; i += 3) for (const k of [0, 2, 1]) {
    out.tri.push(part.tri[i + k]);
    out.uv.push(part.uv[(i + k) * 2], part.uv[(i + k) * 2 + 1]);
  }
  if (part.weights) {
    const twin = part.weights.bones.map((b) => b.replace(/^(Left|Right)/, (s) => (s === 'Left' ? 'Right' : 'Left')));
    out.weights = { bones: twin, rows: part.weights.rows };
  }
  return out;
}

// ---------------------------------------------------------------------------------------------
// Dressing
// ---------------------------------------------------------------------------------------------

// Weights of the closest point on the body for each position, blended across the nearest triangle.
function weightsFromBody(positions, { mesh, skin }) {
  const { positions: pos, face_vertices: tri } = mesh;
  const B = skin.bones.length;
  const P = (i) => [pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]];
  const cell = 0.06, grid = new Map();
  const spot = (p) => p.map((v) => Math.floor(v / cell));
  for (let f = 0; f < tri.length; f += 3) {
    const q = [0, 1, 2].map((k) => spot(P(tri[f + k])));
    const lo = [0, 1, 2].map((k) => Math.min(q[0][k], q[1][k], q[2][k])), hi = [0, 1, 2].map((k) => Math.max(q[0][k], q[1][k], q[2][k]));
    for (let x = lo[0]; x <= hi[0]; x++) for (let y = lo[1]; y <= hi[1]; y++) for (let z = lo[2]; z <= hi[2]; z++) {
      const key = `${x},${y},${z}`;
      if (!grid.has(key)) grid.set(key, []);
      grid.get(key).push(f);
    }
  }
  const closest = (p, f) => {
    const [a, b, c] = [P(tri[f]), P(tri[f + 1]), P(tri[f + 2])];
    const ab = sub(b, a), ac = sub(c, a), ap = sub(p, a);
    const d1 = dot(ab, ap), d2 = dot(ac, ap), d3 = dot(ab, ab), d4 = dot(ab, ac), d5 = dot(ac, ac);
    const det = d3 * d5 - d4 * d4 || 1;
    let v = (d5 * d1 - d4 * d2) / det, w = (d3 * d2 - d4 * d1) / det;
    if (v < 0 || w < 0 || v + w > 1) {
      // Outside the face: best of its three edges.
      const edge = (s, e) => clamp01(dot(sub(p, s), sub(e, s)) / (dot(sub(e, s), sub(e, s)) || 1));
      const [i, j, k] = [edge(a, b), edge(a, c), edge(b, c)];
      const options = [[i, 0], [0, j], [1 - k, k]].map(([x, y]) => ({ v: x, w: y, d: vlen(sub(p, add(a, add(mul(ab, x), mul(ac, y))))) }));
      options.sort((x, y) => x.d - y.d);
      return { ...options[0], f };
    }
    return { v, w, d: vlen(sub(p, add(a, add(mul(ab, v), mul(ac, w))))), f };
  };
  const n = positions.length / 3;
  const out = { bones: skin.bones, n, w: new Float32Array(n * B) };
  for (let i = 0; i < n; i++) {
    const p = [positions[i * 3], positions[i * 3 + 1], positions[i * 3 + 2]], at = spot(p);
    let best = null;
    for (let r = 1; r <= 5 && !(best && best.d < (r - 1) * cell); r++) {
      const seen = new Set();
      for (let x = -r; x <= r; x++) for (let y = -r; y <= r; y++) for (let z = -r; z <= r; z++) {
        for (const f of grid.get(`${at[0] + x},${at[1] + y},${at[2] + z}`) ?? []) {
          if (seen.has(f)) continue;
          seen.add(f);
          const c = closest(p, f);
          if (!best || c.d < best.d) best = c;
        }
      }
    }
    if (!best) throw new Error(`dressBody: a vertex at ${p.map((v) => v.toFixed(3))} is more than ${5 * cell} m from the body`);
    const share = [1 - best.v - best.w, best.v, best.w];
    for (let k = 0; k < 3; k++) for (let b = 0; b < B; b++) out.w[i * B + b] += share[k] * skin.w[tri[best.f + k] * B + b];
  }
  return out;
}

/// Join parts into one object with corner UVs and a skin for bindSkin.
///   parts  [{ part, swatch, follow = 'body', smooth = 2 }]
/// `follow` says how a part moves: 'body' copies the skin beneath it, 'capsule' weighs it straight
/// from the bones (loose cloth away from the body), and a bone name makes it rigid, for armour.
/// `place` comes from swatchAtlas; without it UVs stay 0..1.
export async function dressBody({ name, body, parts, place = null, material = null }) {
  const pos = [], tri = [], uvs = [], rows = [];
  const bones = body.skin.bones, B = bones.length;
  for (const { part, swatch, follow = 'body', smooth = 2 } of parts) {
    // Weld corners that meet, so UV seams do not harden the shading or tear the cloth.
    const ids = new Map(), welded = [], own = [], remap = [];
    for (let v = 0; v < part.pos.length / 3; v++) {
      const p = part.pos.slice(v * 3, v * 3 + 3);
      const key = p.map((c) => Math.round(c * 1e6)).join();
      if (!ids.has(key)) {
        ids.set(key, welded.length / 3);
        welded.push(...p);
        own.push(v);
      }
      remap.push(ids.get(key));
    }
    const faces = [], corners = [];
    for (let i = 0; i < part.tri.length; i += 3) {
      const f = [0, 1, 2].map((k) => remap[part.tri[i + k]]);
      if (f[0] === f[1] || f[1] === f[2] || f[0] === f[2]) continue;
      f.forEach((v, k) => {
        faces.push(v);
        const [u, w] = [part.uv[(i + k) * 2], part.uv[(i + k) * 2 + 1]];
        corners.push(...(place && swatch ? place(swatch, u, w) : [u, w]));
      });
    }
    const n = welded.length / 3;
    let skin = { bones, n, w: new Float32Array(n * B) };
    if (part.weights) {
      const slots = part.weights.bones.map((b) => bones.indexOf(b));
      const lost = part.weights.bones.filter((_, k) => slots[k] < 0);
      if (lost.length) throw new Error(`dressBody: ${name} part ${swatch ?? parts.findIndex((p) => p.part === part)} is weighted to ${lost.join(', ')}, which the body skin lacks. It has ${bones.join(', ')}`);
      own.forEach((v, i) => slots.forEach((slot, k) => { skin.w[i * B + slot] = part.weights.rows[v][k]; }));
    } else if (follow === 'body' || follow === 'capsule') {
      skin = follow === 'body' ? weightsFromBody(welded, body) : capsuleSkin(welded, body.bones);
      if (smooth) smoothSkin(skin, vertexNeighbours(welded, faces, new Int32Array(faces.length / 3).fill(3)), { iterations: smooth });
    } else {
      const k = bones.indexOf(follow);
      if (k < 0) throw new Error(`dressBody: ${follow} is not a skinned bone`);
      for (let v = 0; v < n; v++) skin.w[v * B + k] = 1;
    }
    const base = pos.length / 3;
    pos.push(...welded);
    for (const v of faces) tri.push(base + v);
    uvs.push(...corners);
    rows.push(skin.w);
  }
  const w = new Float32Array((pos.length / 3) * B);
  rows.reduce((at, r) => {
    w.set(r, at);
    return at + r.length;
  }, 0);
  const mesh = { positions: Float32Array.from(pos), face_vertices: Int32Array.from(tri), face_sizes: new Int32Array(tri.length / 3).fill(3) };
  const ob = D.objects.new(name, D.meshes.new(name));
  C.scene.collection.objects.link(ob);
  if (material) ob.data.materials.append(material);
  await bulk.mesh_upload({ object: name, ...mesh, uvs: Float32Array.from(uvs), smooth: true });
  return { ob, mesh, uvs, skin: limitInfluences({ bones, n: pos.length / 3, w }) };
}
