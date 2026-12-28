// Baku helpers for a costumed explorer. Keep one material, the exact
// original animation samplers and the same right-hand grip in both GLBs.
import {
  Geo, TAU, add, basisFromZ, clamp01, cross, dot, lerp, mix3, mul, norm,
  smoothstep, sub, vlen,
} from './cozy_kit.js';
import { allocPixels, buildPbrMaterial, heightToNormal, makePackedImage, setPixel } from './pbr_tex.js';

const RIG = 'assets/models/hero_explorer.glb';
const TEX = 1024;
const GUTTER = 7;

export function shrineCostume({ root: ROOT, out: OUT, name: NAME, prefix, rect: RECT, paint: PAINT }) {
  function paintAtlas() {
    const albedo = allocPixels(TEX, TEX), orm = allocPixels(TEX, TEX, 1, 0.8, 0, 1);
    const height = new Float32Array(TEX * TEX).fill(0.5);
    for (const [key, [x0, y0, x1, y1]] of Object.entries(RECT)) {
      const fn = PAINT[key];
      const w = x1 - x0 - 2 * GUTTER, h = y1 - y0 - 2 * GUTTER;
      for (let y = y0; y < y1; y++) {
        for (let x = x0; x < x1; x++) {
          const s = fn(clamp01((x + 0.5 - x0 - GUTTER) / w), clamp01((y + 0.5 - y0 - GUTTER) / h));
          setPixel(albedo, TEX, x, y, s.c[0], s.c[1], s.c[2]);
          setPixel(orm, TEX, x, y, s.ao ?? 1, clamp01(s.rough ?? 0.5), s.metal ?? 0);
          height[y * TEX + x] = clamp01(s.h ?? 0.5);
        }
      }
    }
    return buildPbrMaterial({
      name: prefix + '_atlas',
      albedoImg: makePackedImage(prefix + '_albedo', TEX, TEX, albedo, 'sRGB'),
      ormImg: makePackedImage(prefix + '_orm', TEX, TEX, orm, 'Non-Color'),
      normalImg: makePackedImage(prefix + '_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 4.0, false), 'Non-Color'),
      normalStrength: 0.8,
      extension: 'CLIP',
    });
  }

  // ---------------------------------------------------------------------------------------------
  // Skinned part builder. Geo pushes one vertex per face corner, so weights and UV remaps are
  // applied per raw vertex and coincident corners are welded inside each island at the end.
  // ---------------------------------------------------------------------------------------------

  const g = new Geo();
  const rawWeights = [];
  const rawIsland = [];
  const islandNames = [];

  // Emit fn() into an atlas region. unit: UVs are already 0..1; otherwise they are fitted.
  function part(name, region, weight, fn, unit = false) {
    const v0 = g.pos.length / 3;
    fn();
    const v1 = g.pos.length / 3;
    let lo = [0, 0], hi = [1, 1];
    if (!unit) {
      lo = [1e9, 1e9];
      hi = [-1e9, -1e9];
      for (let i = v0; i < v1; i++) {
        for (const k of [0, 1]) {
          lo[k] = Math.min(lo[k], g.uvs[i * 2 + k]);
          hi[k] = Math.max(hi[k], g.uvs[i * 2 + k]);
        }
      }
    }
    const [x0, y0, x1, y1] = RECT[region];
    const a = [(x0 + GUTTER) / TEX, (y0 + GUTTER) / TEX];
    const b = [(x1 - GUTTER) / TEX, (y1 - GUTTER) / TEX];
    for (let i = v0; i < v1; i++) {
      for (const k of [0, 1]) g.uvs[i * 2 + k] = lerp(a[k], b[k], clamp01((g.uvs[i * 2 + k] - lo[k]) / (hi[k] - lo[k] || 1)));
      const p = [g.pos[i * 3], g.pos[i * 3 + 1], g.pos[i * 3 + 2]];
      const w = typeof weight === 'function' ? weight(p) : typeof weight === 'string' ? [[weight, 1]] : weight;
      rawWeights.push(w.filter(([, k]) => k > 0.002));
      rawIsland.push(islandNames.length);
    }
    islandNames.push(name);
  }

  // Weight ramp in z: bone lo below z0, bone hi above z1.
  const ramp = (lo, hi, z0, z1) => (p) => {
    const t = smoothstep(z0, z1, p[2]);
    return [[lo, 1 - t], [hi, t]];
  };

  // Superellipse cross-section at height z.
  const S = (z, rx, ry, cx = 0, cy = 0, n = 2.4) => ({ z, rx, ry, cx, cy, n });
  // phi = 0 is the back (+Y); phi = PI is the front (-Y). Counter-clockwise seen from above.
  function onSection(s, phi) {
    const c = Math.cos(phi + Math.PI / 2), d = Math.sin(phi + Math.PI / 2);
    const e = 2 / s.n;
    return [s.cx + Math.sign(c) * Math.pow(Math.abs(c), e) * s.rx, s.cy + Math.sign(d) * Math.pow(Math.abs(d), e) * s.ry, s.z];
  }

  // Skin rings of points; rings run along the axis their winding is counter-clockwise about.
  function skinRings(rings, { capA = true, capB = true } = {}) {
    const n = rings[0].length;
    const mid = rings.map((r) => mul(r.reduce((a, p) => add(a, p), [0, 0, 0]), 1 / n));
    const arc = [0];
    for (let j = 1; j < rings.length; j++) {
      let d = 0;
      for (let i = 0; i < n; i++) d += vlen(sub(rings[j][i], rings[j - 1][i]));
      arc.push(arc[j - 1] + d / n);
    }
    const V = arc.map((a) => a / (arc[arc.length - 1] || 1));
    for (let j = 0; j + 1 < rings.length; j++) {
      for (let i = 0; i < n; i++) {
        const k = (i + 1) % n;
        g.addQuad(rings[j][i], rings[j][k], rings[j + 1][k], rings[j + 1][i],
          [i / n, V[j]], [(i + 1) / n, V[j]], [(i + 1) / n, V[j + 1]], [i / n, V[j + 1]]);
      }
    }
    const cap = (j, dir) => {
      const uv = rings[j].map((_, i) => [0.5 + 0.12 * Math.cos((i / n) * TAU), clamp01(Math.abs(V[j] - 0.2)) + 0.08 * Math.sin((i / n) * TAU)]);
      g.polyN(rings[j], dir, 0, 1, uv);
    };
    const L = rings.length - 1;
    if (capA) cap(0, sub(mid[0], mid[1]));
    if (capB) cap(L, sub(mid[L], mid[L - 1]));
  }

  const loft = (secs, seg, opts = {}) => skinRings(
    secs.map((s, j) => Array.from({ length: seg }, (_, i) => {
      const phi = (i / seg) * TAU;
      const p = onSection(s, phi);
      return opts.mod ? opts.mod(p, phi, j, s) : p;
    })), opts);

  // Raised hoop hugging a section, from z0 to z1.
  function hoop(name, region, weight, s, z0, z1, out, seg = 24) {
    const at = (z, d) => ({ ...s, z, rx: s.rx + d, ry: s.ry + d });
    const e = (z1 - z0) * 0.22;
    part(name, region, weight, () => loft([at(z0, -0.006), at(z0 + e * 0.3, out * 0.8), at(z0 + e * 1.6, out), at(z1 - e * 1.6, out), at(z1 - e * 0.3, out * 0.8), at(z1, -0.006)], seg, { capA: false, capB: false }));
  }

  const curve = (pts, n) => {
    // Catmull-Rom through the control points.
    const out = [];
    const P = (i) => pts[Math.max(0, Math.min(pts.length - 1, i))];
    const spans = pts.length - 1;
    for (let k = 0; k <= n; k++) {
      const t = (k / n) * spans, i = Math.min(spans - 1, Math.floor(t)), f = t - i;
      const [a, b, c, d] = [P(i - 1), P(i), P(i + 1), P(i + 2)];
      out.push([0, 1, 2].map((q) => 0.5 * (2 * b[q] + (c[q] - a[q]) * f + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * f * f + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * f * f * f)));
    }
    return out;
  };

  // Flat closed strip along a path. widths: per point half width; face: outward direction.
  function ribbon(path, widths, face, thick = 0.0035, notch = 0) {
    const n = path.length;
    const rings = path.map((p, k) => {
      const T = norm(sub(path[Math.min(n - 1, k + 1)], path[Math.max(0, k - 1)]));
      const F = norm(sub(face, mul(T, dot(face, T))));
      const W = cross(T, F);
      const w = widths[k];
      const back = notch && k === n - 1 ? mul(T, -notch) : [0, 0, 0];
      return [
        add(p, add(mul(W, -w), mul(F, thick * 0.2))), add(p, add(back, mul(F, thick))), add(p, add(mul(W, w), mul(F, thick * 0.2))),
        add(p, add(mul(W, w), mul(F, -thick * 0.2))), add(p, add(back, mul(F, -thick))), add(p, add(mul(W, -w), mul(F, -thick * 0.2))),
      ];
    });
    // Across the ribbon both faces map 0..1 so hems land on the edges.
    const across = [0, 0.5, 1, 1, 0.5, 0];
    for (let j = 0; j + 1 < n; j++) {
      for (let i = 0; i < 6; i++) {
        const k = (i + 1) % 6;
        const c = mul(add(path[j], path[j + 1]), 0.5);
        const q = [rings[j][i], rings[j][k], rings[j + 1][k], rings[j + 1][i]];
        const m = mul(q.reduce((a, p) => add(a, p), [0, 0, 0]), 0.25);
        g.polyN(q, sub(m, c), 0, 1, [[j / (n - 1), across[i]], [j / (n - 1), across[k]], [(j + 1) / (n - 1), across[k]], [(j + 1) / (n - 1), across[i]]]);
      }
    }
    for (const [j, d] of [[0, -1], [n - 1, 1]]) {
      const T = mul(norm(sub(path[Math.min(n - 1, j + 1)], path[Math.max(0, j - 1)])), d);
      const r = rings[j], u = j ? 0.98 : 0.02;
      for (const [a, b, c, e] of [[0, 1, 4, 5], [1, 2, 3, 4]]) {
        g.polyN([r[a], r[b], r[c], r[e]], T, 0, 1, [[u, across[a]], [u, across[b]], [u + 0.01, across[c]], [u + 0.01, across[e]]]);
      }
    }
  }

  // Round bead / stud / disc along an axis.
  const stud = (name, region, weight, c, axis, profile, seg = 12, unit = false) => part(name, region, weight, () => g.lathe(profile, seg, 0, { c, basis: basisFromZ(axis) }), unit);

  // Closed fist around a grip running front to back through [s * 0.264, -0.014, 0.815].
  function buildFist(s, bone) {
    const c = [s * 0.264, -0.014, 0.815];
    const at = (lat, y, z) => [c[0] + s * lat, c[1] + y, c[2] + z];
    part('hand_back', 'glove', bone, () => g.cboxA(at(0.0235, 0.002, 0.018), [[1, 0, 0], [0, 1, 0], [0, 0, 1]], [0.0145, 0.040, 0.034], 0.009, 0, 1, { full: true }));
    if (s > 0) part('palm', 'glove', bone, () => g.cboxA(at(-0.004, 0.0, 0.004), [[1, 0, 0], [0, 1, 0], [0, 0, 1]], [0.022, 0.038, 0.026], 0.008, 0, 1, { full: true }));
    part('hand_heel', 'glove', bone, () => g.cboxA(at(0.002, 0.004, 0.037), [[1, 0, 0], [0, 1, 0], [0, 0, 1]], [0.031, 0.034, 0.016], 0.009, 0, 1, { full: true }));
    for (const [i, y] of [-0.032, -0.0105, 0.011, 0.0315].entries()) {
      const k = [1, 1.04, 1, 0.9][i];
      part('finger', 'glove', bone, () => g.tube(curve([at(0.027, y, 0.004), at(0.026 * k, y, -0.018), at(0.008, y, -0.032 * k), at(-0.015, y, -0.029 * k), at(-0.028 * k, y, -0.009), at(-0.022, y, 0.012)], 8), [0.0112, 0.0118, 0.0118, 0.0115, 0.0112, 0.0110, 0.0108, 0.0104, 0.0088], 7, 0, { uv: [1, 8] }));
    }
    part('thumb', 'glove', bone, () => g.tube(curve([at(-0.014, -0.012, 0.036), at(-0.024, -0.036, 0.026), at(-0.012, -0.050, 0.012), at(0.010, -0.050, 0.004)], 6), [0.0135, 0.0132, 0.0128, 0.0125, 0.0120, 0.0114, 0.0095], 7, 0, { uv: [1, 8] }));
    // Lacquered guard over the knuckles.
    part('hand_guard', 'lacquer', bone, () => g.cboxA(at(0.0405, 0.002, 0.020), [[0, s, 0], [0, 0, 1], [s, 0, 0]], [0.034, 0.030, 0.0055], 0.004, 0, 1, { taper: [0.8, 0.8] }));
    stud('hand_stud', 'brass', bone, at(0.045, 0.002, 0.022), [s, 0, 0], [[0.010, -0.002], [0.010, 0.003], [0.005, 0.006], [0, 0.007]], 8);
  }


  // Assemble, skin against the explorer armature, export and splice
  // ---------------------------------------------------------------------------------------------

  function weld() {
    const map = new Map();
    const positions = [], weights = [], fv = [];
    const q = (v) => Math.round(v * 1e6);
    for (const v of g.fv) {
      const p = [g.pos[v * 3], g.pos[v * 3 + 1], Math.max(0, g.pos[v * 3 + 2])];
      const key = `${rawIsland[v]},${q(p[0])},${q(p[1])},${q(p[2])}`;
      let id = map.get(key);
      if (id === undefined) {
        id = positions.length / 3;
        map.set(key, id);
        positions.push(...p);
        weights.push(rawWeights[v]);
      }
      fv.push(id);
    }
    // Drop corners that collapsed onto a neighbour (tube tips, clamped soles).
    const faces = [], sizes = [], uvs = [];
    let at = 0;
    for (const n of g.fs) {
      const loop = [];
      for (let i = 0; i < n; i++) if (fv[at + i] !== fv[at + ((i + 1) % n)]) loop.push(at + i);
      if (loop.length >= 3 && new Set(loop.map((k) => fv[k])).size === loop.length) {
        for (const k of loop) {
          faces.push(fv[k]);
          uvs.push(g.uvs[g.fv[k] * 2], g.uvs[g.fv[k] * 2 + 1]);
        }
        sizes.push(loop.length);
      }
      at += n;
    }
    return { positions, weights, faces, sizes, uvs };
  }

  function readGlb(path) {
    const b = fs.read_bytes(path);
    const dv = new DataView(b.buffer, b.byteOffset, b.byteLength);
    const jl = dv.getUint32(12, true);
    return { json: JSON.parse(new TextDecoder().decode(b.subarray(20, 20 + jl))), bin: b.subarray(28 + jl, 28 + jl + dv.getUint32(20 + jl, true)) };
  }

  // Put the new primitive, material and images onto the explorer's untouched rig and clips.
  function splice(rig, src) {
    const views = [], chunks = [], accessors = [];
    let size = 0;
    const addView = (bytes, target) => {
      const pad = (4 - (size % 4)) % 4;
      chunks.push(new Uint8Array(pad), bytes);
      views.push({ buffer: 0, byteOffset: size + pad, byteLength: bytes.length, ...(target ? { target } : {}) });
      size += pad + bytes.length;
      return views.length - 1;
    };
    const bytesOf = (glb, view) => {
      const v = glb.json.bufferViews[view];
      return glb.bin.slice(v.byteOffset ?? 0, (v.byteOffset ?? 0) + v.byteLength);
    };
    const cache = new Map();
    const carry = (glb, id, edit) => {
      const key = `${glb === rig ? 'r' : 's'}${id}`;
      if (cache.has(key)) return cache.get(key);
      const a = glb.json.accessors[id];
      const data = bytesOf(glb, a.bufferView);
      if (edit) edit(data);
      accessors.push({ ...a, bufferView: addView(data, glb.json.bufferViews[a.bufferView].target) });
      cache.set(key, accessors.length - 1);
      return accessors.length - 1;
    };

    const rigNodes = rig.json.nodes, srcNodes = src.json.nodes;
    const rigSkin = rig.json.skins[0], srcSkin = src.json.skins[0];
    const slot = new Map(rigSkin.joints.map((n, i) => [rigNodes[n].name, i]));
    const remap = srcSkin.joints.map((n) => slot.get(srcNodes[n].name));
    const prim = src.json.meshes[0].primitives[0];
    if (src.json.meshes[0].primitives.length !== 1) throw new Error('expected one primitive');
    const f32 = (id) => {
      const d = bytesOf(src, src.json.accessors[id].bufferView);
      return new Float32Array(d.buffer, d.byteOffset, d.byteLength / 4);
    };
    // Myaku rejects a tangent parallel to its normal, which slivers with collapsed UVs can produce.
    const normals = f32(prim.attributes.NORMAL);
    let repaired = 0;
    const fixTangents = (d) => {
      const t = new Float32Array(d.buffer, d.byteOffset, d.byteLength / 4);
      for (let i = 0; i * 4 < t.length; i++) {
        const n = [normals[i * 3], normals[i * 3 + 1], normals[i * 3 + 2]];
        let v = [t[i * 4], t[i * 4 + 1], t[i * 4 + 2]];
        v = sub(v, mul(n, dot(v, n)));
        if (!(vlen(v) > 0.05)) {
          v = cross(Math.abs(n[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0], n);
          repaired++;
        }
        v = norm(v);
        // + 0 folds -0 into 0, the one thing that varies between otherwise identical exports.
        t.set([v[0] + 0, v[1] + 0, v[2] + 0, t[i * 4 + 3] < 0 ? -1 : 1], i * 4);
      }
    };
    const editors = { TANGENT: fixTangents, JOINTS_0: (d) => { for (let i = 0; i < d.length; i++) d[i] = remap[d[i]] ?? 0; } };
    const attributes = {};
    for (const [k, id] of Object.entries(prim.attributes)) {
      attributes[k] = carry(src, id, editors[k]);
    }
    const mesh = { name: NAME, primitives: [{ attributes, indices: carry(src, prim.indices), material: 0 }] };
    const skins = [{ ...rigSkin, inverseBindMatrices: carry(rig, rigSkin.inverseBindMatrices) }];
    const animations = rig.json.animations.map((a) => ({ ...a, samplers: a.samplers.map((s) => ({ ...s, input: carry(rig, s.input), output: carry(rig, s.output) })) }));
    const images = src.json.images.map((im) => ({ ...im, bufferView: addView(bytesOf(src, im.bufferView)) }));
    const json = {
      asset: { version: '2.0', generator: 'Myaku ' + prefix + ' recipe (Baku)' },
      scene: rig.json.scene, scenes: rig.json.scenes,
      nodes: rigNodes.map((n) => (n.mesh === 0 ? { ...n, name: NAME } : n)),
      meshes: [mesh], skins, animations, accessors, bufferViews: views, images,
      materials: src.json.materials, textures: src.json.textures, samplers: src.json.samplers,
      buffers: [{ byteLength: size + ((4 - (size % 4)) % 4) }],
    };
    let text = JSON.stringify(json);
    while (text.length % 4) text += ' ';
    const head = new TextEncoder().encode(text);
    const total = 28 + head.length + json.buffers[0].byteLength;
    const out = new Uint8Array(total);
    const dv = new DataView(out.buffer);
    [0x46546c67, 2, total, head.length, 0x4e4f534a].forEach((v, i) => dv.setUint32(i * 4, v, true));
    out.set(head, 20);
    dv.setUint32(20 + head.length, json.buffers[0].byteLength, true);
    dv.setUint32(24 + head.length, 0x004e4942, true);
    let at = 28 + head.length;
    for (const c of chunks) {
      out.set(c, at);
      at += c.length;
    }
    return { bytes: out, repaired };
  }

  async function exportGlb() {
    await ba.session.reset({ fps: 30 });
    for (const ob of Array.from(D.objects)) D.objects.remove(ob);
    bpy.ops.import_scene.gltf({ filepath: `${ROOT}/${RIG}` });
    const rigOb = Array.from(D.objects).find((o) => o.type === 'ARMATURE');
    for (const ob of Array.from(D.objects)) if (ob.type === 'MESH') D.objects.remove(ob);
    rigOb.data.pose_position = 'REST';

    const m = weld();
    const me = D.meshes.new(NAME);
    const ob = D.objects.new(NAME, me);
    C.scene.collection.objects.link(ob);
    me.materials.append(paintAtlas());
    await bulk.mesh_upload({
      object: NAME, positions: Float32Array.from(m.positions), face_vertices: Int32Array.from(m.faces),
      face_sizes: Int32Array.from(m.sizes), uvs: Float32Array.from(m.uvs),
    });
    await ba.mesh.bmesh_ops({ object: NAME, ops: [{ op: 'triangulate', quad_method: 'FIXED', ngon_method: 'EAR_CLIP' }, { op: 'set_smooth_shading', smooth: true }] });
    bpy.ops.object.select_all({ action: 'DESELECT' });
    ob.select_set(true);
    C.view_layer.objects.active = ob;
    bpy.ops.object.shade_smooth_by_angle({ angle: (38 * Math.PI) / 180, keep_sharp_edges: true });

    const byWeight = new Map();
    m.weights.forEach((list, vi) => {
      const sum = list.reduce((a, [, w]) => a + w, 0);
      for (const [bone, w] of list) {
        const key = `${bone}|${(w / sum).toFixed(4)}`;
        if (!byWeight.has(key)) byWeight.set(key, []);
        byWeight.get(key).push(vi);
      }
    });
    for (const b of Array.from(rigOb.data.bones, (x) => x.name)) ob.vertex_groups.new({ name: b });
    for (const [key, ids] of byWeight) {
      const [bone, w] = key.split('|');
      ob.vertex_groups.get(bone).add(ids, Number(w), 'REPLACE');
    }
    ob.parent = rigOb;
    const mod = ob.modifiers.new({ name: 'Armature', type: 'ARMATURE' });
    mod.object = rigOb;

    // Blender's own export lands on OUT first, then the spliced file replaces it.
    rigOb.select_set(true);
    C.view_layer.objects.active = rigOb;
    bpy.ops.export_scene.gltf({
      filepath: `${ROOT}/${OUT}`, export_format: 'GLB', use_selection: true, export_yup: true, export_apply: false,
      export_normals: true, export_tangents: true, export_texcoords: true, export_materials: 'EXPORT',
      export_skins: true, export_all_influences: false, export_animations: false,
    });
    const glb = splice(readGlb(RIG), readGlb(OUT));
    fs.write_bytes(OUT, glb.bytes);

    // Closed islands must enclose positive volume; a negative one is inside out.
    const vol = new Map();
    {
      let at = 0;
      const P = (v) => [g.pos[v * 3], g.pos[v * 3 + 1], g.pos[v * 3 + 2]];
      for (const n of g.fs) {
        const a = P(g.fv[at]);
        const name = `${islandNames[rawIsland[g.fv[at]]]}#${rawIsland[g.fv[at]]}`;
        for (let i = 1; i + 1 < n; i++) vol.set(name, (vol.get(name) ?? 0) + dot(a, cross(P(g.fv[at + i]), P(g.fv[at + i + 1]))) / 6);
        at += n;
      }
    }
    let top = 0;
    for (let i = 2; i < m.positions.length; i += 3) top = Math.max(top, m.positions[i]);
    return { out: OUT, bytes: glb.bytes.length, repaired_tangents: glb.repaired, tris: me.polygons.length, welded_verts: m.positions.length / 3, height: top, inverted: [...vol].filter(([, v]) => v < 0).map(([k]) => k) };
  }

  return { g, part, S, loft, hoop, ramp, onSection, skinRings, curve, ribbon, stud, buildFist, exportGlb };
}
