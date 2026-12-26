// Shared deterministic procedural PBR texture & glTF export helpers for Myaku Baku recipes.
// Produces compact, tileable RGBA textures packed into the .blend/GLB with:
//   - sRGB Base Color PNG
//   - Single Non-Color ORM PNG (R=Occlusion -> glTF Material Output, G=Roughness, B=Metallic)
//   - Non-Color tangent-space Normal PNG (OpenGL +Y up)
//   - Optional sRGB Emissive PNG with KHR_materials_emissive_strength
//   - Optional alpha-mask cutout (GREATER_THAN 0.5, double-sided foliage cards)
//
// Solid opaque materials always set mat.use_backface_culling = true so glTF exports
// doubleSided: false.

import { canonicalize } from './canonical.js';

export function clamp01(v) {
  return v < 0 ? 0 : v > 1 ? 1 : v;
}

export function lerp(a, b, t) {
  return a + (b - a) * t;
}

export function smoothstep(e0, e1, x) {
  const t = clamp01((x - e0) / (e1 - e0));
  return t * t * (3 - 2 * t);
}

// Deterministic integer hash returning [0, 1).
export function hash2(ix, iy, seed) {
  let h = (Math.imul(ix | 0, 374761393) + Math.imul(iy | 0, 668265263) + Math.imul(seed | 0, 2147483647)) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177) | 0;
  h = h ^ (h >>> 16);
  return (h >>> 0) / 4294967296;
}

function wrapMod(n, m) {
  const r = n % m;
  return r < 0 ? r + m : r;
}

// Periodic smooth value noise on [0, period)^2 returning [0, 1).
export function valueNoise2(x, y, period, seed) {
  const px = x * period;
  const py = y * period;
  const ix = Math.floor(px);
  const iy = Math.floor(py);
  const fx = px - ix;
  const fy = py - iy;
  const u = fx * fx * (3 - 2 * fx);
  const v = fy * fy * (3 - 2 * fy);
  const x0 = wrapMod(ix, period);
  const x1 = wrapMod(ix + 1, period);
  const y0 = wrapMod(iy, period);
  const y1 = wrapMod(iy + 1, period);
  const a = hash2(x0, y0, seed);
  const b = hash2(x1, y0, seed);
  const c = hash2(x0, y1, seed);
  const d = hash2(x1, y1, seed);
  return lerp(lerp(a, b, u), lerp(c, d, u), v);
}

// Periodic fractal Brownian motion on [0, 1)^2 returning approximately [0, 1].
export function fbm2(u, v, basePeriod, octaves, seed) {
  let sum = 0;
  let amp = 0.5;
  let norm = 0;
  let period = basePeriod;
  for (let o = 0; o < octaves; o++) {
    sum += amp * valueNoise2(u, v, period, seed + o * 97);
    norm += amp;
    amp *= 0.5;
    period *= 2;
  }
  return sum / norm;
}

// Convert scalar heightfield [0, 1] to OpenGL tangent-space RGBA normal Float32Array [0, 1].
export function heightToNormal(height, w, h, strength, tileable = true) {
  const out = new Float32Array(w * h * 4);
  const sample = (x, y) => {
    if (tileable) {
      return height[wrapMod(y, h) * w + wrapMod(x, w)];
    }
    const cx = x < 0 ? 0 : x >= w ? w - 1 : x;
    const cy = y < 0 ? 0 : y >= h ? h - 1 : y;
    return height[cy * w + cx];
  };
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const l = sample(x - 1, y);
      const r = sample(x + 1, y);
      const d = sample(x, y - 1);
      const u = sample(x, y + 1);
      const dx = (r - l) * strength;
      const dy = (u - d) * strength;
      let nx = -dx;
      let ny = -dy;
      let nz = 1.0;
      const len = Math.hypot(nx, ny, nz) || 1.0;
      nx /= len;
      ny /= len;
      nz /= len;
      const i = (y * w + x) * 4;
      out[i] = nx * 0.5 + 0.5;
      out[i + 1] = ny * 0.5 + 0.5;
      out[i + 2] = nz * 0.5 + 0.5;
      out[i + 3] = 1.0;
    }
  }
  return out;
}

// Create a packed Blender image from a Float32Array of RGBA values (sRGB or Non-Color).
export function makePackedImage(name, w, h, rgba, colorspace) {
  const existing = D.images.get(name);
  if (existing) D.images.remove(existing);
  const img = D.images.new(name, w, h, true, false);
  img.colorspace_settings.name = colorspace;
  img.pixels = Array.from(rgba);
  img.pack();
  return img;
}

function getOrCreateGltfOutputGroup() {
  const existing = D.node_groups.get('glTF Material Output');
  if (existing) return existing;
  const ng = D.node_groups.new('glTF Material Output', 'ShaderNodeTree');
  ng.interface.new_socket({
    name: 'Occlusion',
    in_out: 'INPUT',
    socket_type: 'NodeSocketFloat',
  });
  return ng;
}

// Build a glTF-ready Principled BSDF material with packed PNG textures.
// Options:
//   name, albedoImg, ormImg, normalImg, normalStrength=1.0,
//   emissiveImg, emissiveStrength=1.0, alphaMask=false, alphaCutoff=0.5,
//   baseColor=[1,1,1,1], roughness=0.5, metallic=0.0,
//   extension='REPEAT' ('CLIP' for cards/decals)
export function buildPbrMaterial(opts) {
  const mat = D.materials.new(opts.name);
  mat.use_nodes = true;
  const alphaMask = Boolean(opts.alphaMask);
  // Explicit backface culling on all solid opaque materials; foliage cards stay double-sided.
  mat.use_backface_culling = !alphaMask;
  if (alphaMask && 'surface_render_method' in mat) {
    mat.surface_render_method = 'DITHERED';
  }

  const nt = mat.node_tree;
  const bsdf = nt.nodes.get('Principled BSDF');
  const ext = opts.extension ?? 'REPEAT';

  if (opts.albedoImg) {
    const tex = nt.nodes.new('ShaderNodeTexImage');
    tex.image = opts.albedoImg;
    tex.extension = ext;
    tex.location = [-520, 260];
    nt.links.new(tex.outputs.get('Color'), bsdf.inputs.get('Base Color'));
    if (alphaMask) {
      const gt = nt.nodes.new('ShaderNodeMath');
      gt.operation = 'GREATER_THAN';
      gt.inputs[1].default_value = opts.alphaCutoff ?? 0.5;
      gt.location = [-240, 80];
      nt.links.new(tex.outputs.get('Alpha'), gt.inputs[0]);
      nt.links.new(gt.outputs.get('Value'), bsdf.inputs.get('Alpha'));
    }
  } else if (opts.baseColor) {
    bsdf.inputs.get('Base Color').default_value = opts.baseColor;
  }

  if (opts.ormImg) {
    const tex = nt.nodes.new('ShaderNodeTexImage');
    tex.image = opts.ormImg;
    tex.extension = ext;
    tex.location = [-520, -40];
    const sep = nt.nodes.new('ShaderNodeSeparateColor');
    sep.location = [-240, -40];
    nt.links.new(tex.outputs.get('Color'), sep.inputs.get('Color'));
    nt.links.new(sep.outputs.get('Green'), bsdf.inputs.get('Roughness'));
    nt.links.new(sep.outputs.get('Blue'), bsdf.inputs.get('Metallic'));

    const ng = getOrCreateGltfOutputGroup();
    const gnode = nt.nodes.new('ShaderNodeGroup');
    gnode.node_tree = ng;
    gnode.location = [60, -240];
    nt.links.new(sep.outputs.get('Red'), gnode.inputs.get('Occlusion'));
  } else {
    bsdf.inputs.get('Roughness').default_value = opts.roughness ?? 0.5;
    bsdf.inputs.get('Metallic').default_value = opts.metallic ?? 0.0;
  }

  if (opts.normalImg) {
    const tex = nt.nodes.new('ShaderNodeTexImage');
    tex.image = opts.normalImg;
    tex.extension = ext;
    tex.location = [-520, -340];
    const nrm = nt.nodes.new('ShaderNodeNormalMap');
    nrm.inputs.get('Strength').default_value = opts.normalStrength ?? 1.0;
    nrm.location = [-240, -340];
    nt.links.new(tex.outputs.get('Color'), nrm.inputs.get('Color'));
    nt.links.new(nrm.outputs.get('Normal'), bsdf.inputs.get('Normal'));
  }

  if (opts.emissiveImg) {
    const tex = nt.nodes.new('ShaderNodeTexImage');
    tex.image = opts.emissiveImg;
    tex.extension = ext;
    tex.location = [-520, -640];
    nt.links.new(tex.outputs.get('Color'), bsdf.inputs.get('Emission Color'));
    bsdf.inputs.get('Emission Strength').default_value = opts.emissiveStrength ?? 1.0;
  }

  return mat;
}

// Create a blank RGBA Float32Array initialized to a constant color.
export function allocPixels(w, h, r = 0, g = 0, b = 0, a = 1) {
  const out = new Float32Array(w * h * 4);
  for (let i = 0; i < w * h; i++) {
    const o = i * 4;
    out[o] = r;
    out[o + 1] = g;
    out[o + 2] = b;
    out[o + 3] = a;
  }
  return out;
}

export function setPixel(buf, w, x, y, r, g, b, a = 1.0) {
  const o = (y * w + x) * 4;
  buf[o] = clamp01(r);
  buf[o + 1] = clamp01(g);
  buf[o + 2] = clamp01(b);
  buf[o + 3] = clamp01(a);
}

// Reset scene cleanly.
export async function resetEmptyScene() {
  await ba.session.reset({});
  for (const ob of Array.from(D.objects)) D.objects.remove(ob);
}

// Build a mesh object directly from typed buffers with optional per-face materials and UVs.
export async function uploadMeshObject(name, positions, faceVertices, faceSizes, opts = {}) {
  const me = D.meshes.new(name);
  const ob = D.objects.new(name, me);
  C.scene.collection.objects.link(ob);
  if (opts.materials) {
    for (const m of opts.materials) me.materials.append(m);
  }
  const payload = {
    object: name,
    positions: positions instanceof Float32Array ? positions : Float32Array.from(positions),
    face_vertices: faceVertices instanceof Int32Array ? faceVertices : Int32Array.from(faceVertices),
    face_sizes: faceSizes instanceof Int32Array ? faceSizes : Int32Array.from(faceSizes),
  };
  if (opts.materialIndices) payload.material_indices = opts.materialIndices;
  if (opts.uvs) payload.uvs = opts.uvs;
  await bulk.mesh_upload(payload);
  return ob;
}

// Helper for building indexed boxes/prisms with clean box-projected UVs and material slots.
export class MeshBuilder {
  constructor() {
    this.pos = [];
    this.fv = [];
    this.fs = [];
    this.uvs = [];
    this.matIdx = [];
  }

  addQuad(p0, p1, p2, p3, uv0, uv1, uv2, uv3, mat = 0) {
    const base = this.pos.length / 3;
    for (const p of [p0, p1, p2, p3]) {
      this.pos.push(p[0], p[1], p[2]);
    }
    this.fv.push(base, base + 1, base + 2, base + 3);
    this.fs.push(4);
    this.uvs.push(uv0[0], uv0[1], uv1[0], uv1[1], uv2[0], uv2[1], uv3[0], uv3[1]);
    this.matIdx.push(mat);
  }

  addTri(p0, p1, p2, uv0, uv1, uv2, mat = 0) {
    const base = this.pos.length / 3;
    for (const p of [p0, p1, p2]) {
      this.pos.push(p[0], p[1], p[2]);
    }
    this.fv.push(base, base + 1, base + 2);
    this.fs.push(3);
    this.uvs.push(uv0[0], uv0[1], uv1[0], uv1[1], uv2[0], uv2[1]);
    this.matIdx.push(mat);
  }

  // Axis-aligned box in Blender Z-up coordinates with outward CCW winding and world-scaled UVs.
  addBox(x0, x1, y0, y1, z0, z1, mat = 0, uvScale = 1.0) {
    const sx = (x1 - x0) * uvScale;
    const sy = (y1 - y0) * uvScale;
    const sz = (z1 - z0) * uvScale;
    // +Z top
    this.addQuad([x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1],
      [0, 0], [sx, 0], [sx, sy], [0, sy], mat);
    // -Z bottom
    this.addQuad([x0, y1, z0], [x1, y1, z0], [x1, y0, z0], [x0, y0, z0],
      [0, 0], [sx, 0], [sx, sy], [0, sy], mat);
    // +X
    this.addQuad([x1, y0, z0], [x1, y1, z0], [x1, y1, z1], [x1, y0, z1],
      [0, 0], [sy, 0], [sy, sz], [0, sz], mat);
    // -X
    this.addQuad([x0, y1, z0], [x0, y0, z0], [x0, y0, z1], [x0, y1, z1],
      [0, 0], [sy, 0], [sy, sz], [0, sz], mat);
    // +Y
    this.addQuad([x1, y1, z0], [x0, y1, z0], [x0, y1, z1], [x1, y1, z1],
      [0, 0], [sx, 0], [sx, sz], [0, sz], mat);
    // -Y
    this.addQuad([x0, y0, z0], [x1, y0, z0], [x1, y0, z1], [x0, y0, z1],
      [0, 0], [sx, 0], [sx, sz], [0, sz], mat);
  }

  // Oriented box between two points A and B with rectangular half-widths hw (perp) and hh (up-ish).
  addBeam(a, b, hw, hh, mat = 0, uvScale = 1.0) {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const dz = b[2] - a[2];
    const len = Math.hypot(dx, dy, dz) || 1;
    const fx = dx / len, fy = dy / len, fz = dz / len;
    const up = Math.abs(fz) < 0.9 ? [0, 0, 1] : [0, 1, 0];
    let rx = fy * up[2] - fz * up[1];
    let ry = fz * up[0] - fx * up[2];
    let rz = fx * up[1] - fy * up[0];
    const rlen = Math.hypot(rx, ry, rz) || 1;
    rx /= rlen; ry /= rlen; rz /= rlen;
    const ux = ry * fz - rz * fy;
    const uy = rz * fx - rx * fz;
    const uz = rx * fy - ry * fx;

    const pt = (p, s, t) => [
      p[0] + rx * s * hw + ux * t * hh,
      p[1] + ry * s * hw + uy * t * hh,
      p[2] + rz * s * hw + uz * t * hh,
    ];
    const a00 = pt(a, -1, -1), a10 = pt(a, 1, -1), a11 = pt(a, 1, 1), a01 = pt(a, -1, 1);
    const b00 = pt(b, -1, -1), b10 = pt(b, 1, -1), b11 = pt(b, 1, 1), b01 = pt(b, -1, 1);
    const ul = len * uvScale, uw = hw * 2 * uvScale, uh = hh * 2 * uvScale;
    this.addQuad(a10, b10, b11, a11, [0, 0], [ul, 0], [ul, uh], [0, uh], mat); // +r
    this.addQuad(b00, a00, a01, b01, [0, 0], [ul, 0], [ul, uh], [0, uh], mat); // -r
    this.addQuad(a11, b11, b01, a01, [0, 0], [ul, 0], [ul, uw], [0, uw], mat); // +u
    this.addQuad(b10, a10, a00, b00, [0, 0], [ul, 0], [ul, uw], [0, uw], mat); // -u
    this.addQuad(b10, b00, b01, b11, [0, 0], [uw, 0], [uw, uh], [0, uh], mat); // +f cap
    this.addQuad(a00, a10, a11, a01, [0, 0], [uw, 0], [uw, uh], [0, uh], mat); // -f cap
  }

  // Lathe profile [[radius, z], ...] around Z axis with smooth/flat shading and clean cylindrical UVs.
  addLathe(profile, segments, mat = 0, uvU = 1.0, uvV = 1.0) {
    // Compute arc length V coordinates for minimal texture stretching.
    const arc = [0];
    for (let j = 1; j < profile.length; j++) {
      const dr = profile[j][0] - profile[j - 1][0];
      const dz = profile[j][1] - profile[j - 1][1];
      arc.push(arc[j - 1] + Math.hypot(dr, dz));
    }
    const total = arc[arc.length - 1] || 1;
    const vs = arc.map((a) => (a / total) * uvV);

    for (let j = 0; j < profile.length - 1; j++) {
      const [r0, z0] = profile[j];
      const [r1, z1] = profile[j + 1];
      const v0 = vs[j];
      const v1 = vs[j + 1];
      for (let i = 0; i < segments; i++) {
        const a0 = (i / segments) * Math.PI * 2;
        const a1 = ((i + 1) / segments) * Math.PI * 2;
        const u0 = (i / segments) * uvU;
        const u1 = ((i + 1) / segments) * uvU;
        const c0 = Math.cos(a0), s0 = Math.sin(a0);
        const c1 = Math.cos(a1), s1 = Math.sin(a1);
        const p00 = [r0 * c0, r0 * s0, z0];
        const p10 = [r0 * c1, r0 * s1, z0];
        const p11 = [r1 * c1, r1 * s1, z1];
        const p01 = [r1 * c0, r1 * s0, z1];
        if (r0 < 1e-5 && r1 < 1e-5) continue;
        if (r0 < 1e-5) {
          this.addTri(p00, p11, p01, [(u0 + u1) * 0.5, v0], [u1, v1], [u0, v1], mat);
        } else if (r1 < 1e-5) {
          this.addTri(p00, p10, p01, [u0, v0], [u1, v0], [(u0 + u1) * 0.5, v1], mat);
        } else {
          this.addQuad(p00, p10, p11, p01, [u0, v0], [u1, v0], [u1, v1], [u0, v1], mat);
        }
      }
    }
  }

  // Smooth welded lathe around Z axis; duplicates only the u=0/u=1 seam in UVs.
  // Vertices are shared around rings so smooth shading yields seamless specular highlights.
  addLatheSmooth(profile, segments, mat = 0, uvU = 1.0, uvV = 1.0) {
    const arc = [0];
    for (let j = 1; j < profile.length; j++) {
      const dr = profile[j][0] - profile[j - 1][0];
      const dz = profile[j][1] - profile[j - 1][1];
      arc.push(arc[j - 1] + Math.hypot(dr, dz));
    }
    const total = arc[arc.length - 1] || 1;
    const vs = arc.map((a) => (a / total) * uvV);

    const ringBase = [];
    for (let j = 0; j < profile.length; j++) {
      const [r, z] = profile[j];
      const start = this.pos.length / 3;
      ringBase.push(start);
      for (let i = 0; i < segments; i++) {
        const a = (i / segments) * Math.PI * 2;
        this.pos.push(r * Math.cos(a), r * Math.sin(a), z);
      }
    }

    for (let j = 0; j < profile.length - 1; j++) {
      const r0 = profile[j][0];
      const r1 = profile[j + 1][0];
      if (r0 < 1e-5 && r1 < 1e-5) continue;
      const v0 = vs[j];
      const v1 = vs[j + 1];
      const b0 = ringBase[j];
      const b1 = ringBase[j + 1];
      for (let i = 0; i < segments; i++) {
        const iNext = (i + 1) % segments;
        const u0 = (i / segments) * uvU;
        const u1 = ((i + 1) / segments) * uvU;
        this.fv.push(b0 + i, b0 + iNext, b1 + iNext, b1 + i);
        this.fs.push(4);
        this.uvs.push(u0, v0, u1, v0, u1, v1, u0, v1);
        this.matIdx.push(mat);
      }
    }
  }

  async upload(name, materials) {
    return uploadMeshObject(
      name,
      Float32Array.from(this.pos),
      Int32Array.from(this.fv),
      Int32Array.from(this.fs),
      {
        materials,
        materialIndices: Int32Array.from(this.matIdx),
        uvs: Float32Array.from(this.uvs),
      },
    );
  }
}

export async function canonicalizeAndTriangulate(ob, smooth = false, keepUvs = false) {
  const name = ob.name;
  if (!keepUvs) {
    await bulk.mesh_upload({
      object: name,
      ...canonicalize(bulk.mesh_read({ object: name, evaluated: false, normals: false })),
    });
  }
  await ba.mesh.bmesh_ops({
    object: name,
    ops: [
      { op: 'triangulate', quad_method: 'FIXED', ngon_method: 'EAR_CLIP' },
      { op: 'set_smooth_shading', smooth },
    ],
  });
  if (!keepUvs) {
    bpy.ops.object.select_all({ action: 'DESELECT' });
    ob.select_set(true);
    C.view_layer.objects.active = ob;
    bpy.ops.object.mode_set({ mode: 'EDIT' });
    bpy.ops.mesh.select_all({ action: 'SELECT' });
    bpy.ops.uv.smart_project({ angle_limit: 1.15192, island_margin: 0.02, area_weight: 0.0 });
    bpy.ops.object.mode_set({ mode: 'OBJECT' });
  }
}

export async function exportGlbWithTextures(outAbsPath, objects) {
  bpy.ops.object.select_all({ action: 'DESELECT' });
  for (const ob of objects) ob.select_set(true);
  C.view_layer.objects.active = objects[0];
  const res = bpy.ops.export_scene.gltf({
    filepath: outAbsPath,
    export_format: 'GLB',
    use_selection: true,
    export_apply: true,
    export_yup: true,
    export_texcoords: true,
    export_normals: true,
    export_tangents: true,
    export_materials: 'EXPORT',
    export_image_format: 'AUTO',
    export_keep_originals: false,
  });
  return { res, filepath: outAbsPath };
}
