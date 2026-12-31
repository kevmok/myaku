// Web ABI 1. The PBR and creator passes share the native 48-byte rigid vertex.
// Orthographic world units are pixels, +Y up, and the camera looks along -Z.
// The projection maps camera distances 0..256 directly to WebGPU depth 0..1.
const width = 256, height = 160, stride = 256;
const shipping = ['pbr3d.vert', 'pbr3d.frag', 'depth.vert'];
const identity = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];
const vertexLayout = {
  arrayStride: 48,
  attributes: ['float32x3', 'float32x3', 'float32x2', 'float32x4'].map((format, shaderLocation) =>
    ({ format, shaderLocation, offset: [0, 12, 24, 32][shaderLocation] })),
};

function requireValid(ok, message) {
  if (!ok) throw new Error(message);
}

async function json(url) {
  const response = await fetch(url);
  requireValid(response.ok, `HTTP ${response.status} loading ${url}`);
  return response.json();
}

async function sha256(text) {
  const bytes = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return Array.from(new Uint8Array(bytes), b => b.toString(16).padStart(2, '0')).join('');
}

function creatorDescriptor(text) {
  const d = JSON.parse(text);
  requireValid(d.abi_version === 1 && d.profile === 'Pbr3D' && d.parameter_slot === 0 &&
    d.num_uniform_buffers === 1 && d.num_samplers === d.textures.length && d.num_samplers <= 4 &&
    d.parameter_bytes <= 112 && d.parameters.length > 0, 'Invalid creator descriptor');
  const names = new Set();
  let end = 0;
  for (const p of d.parameters) {
    requireValid(p.name && !names.has(p.name) && p.offset >= end && p.offset % 16 === 0 &&
      [4, 16].includes(p.size) && p.defaults.length === p.size / 4 && p.defaults.every(Number.isFinite),
      `Invalid creator parameter ${p.name}`);
    names.add(p.name);
    end = p.offset + 16;
  }
  requireValid(end === d.parameter_bytes, 'Invalid creator block size');
  for (const [slot, t] of d.textures.entries()) {
    requireValid(t.slot === slot && t.name && !names.has(t.name), `Invalid creator slot ${slot}`);
    names.add(t.name);
  }
  return d;
}

async function compile(device, pack, stage, digest) {
  const { wgsl_source: code, bindings, descriptor_json: text } = pack;
  requireValid(pack.stage === stage && pack.abi_version === 1 && pack.profile === 'Pbr3D' &&
    pack.uniform_stride_bytes === stride && stride % device.limits.minUniformBufferOffsetAlignment === 0,
    `${stage}: incompatible ABI or uniform stride`);
  requireValid(pack.sha256 === digest && digest === await sha256(code), `${stage}: sha256 mismatch`);
  const creator = stage === 'creator.frag' ? creatorDescriptor(text) : null;
  const vertex = stage.endsWith('.vert');
  const sizes = vertex ? [stage === 'depth.vert' ? 64 : 192] : creator ? [creator.parameter_bytes] : [112, 80];
  const expected = sizes.map(bytes => ['uniform', bytes]);
  if (creator) {
    for (const _ of creator.textures) expected.push(['texture', 0], ['sampler', 0]);
  } else requireValid(text === '', 'Unexpected descriptor');
  requireValid(bindings.length === expected.length, `${stage}: incorrect binding count`);
  let prefix = creator ? `// ABI 1 descriptor sha256 ${await sha256(text)}\n` : '';
  const entries = expected.map(([kind, bytes], binding) => {
    const s = bindings[binding], group = vertex ? 0 : 1;
    requireValid(s.group === group && s.binding === binding && s.kind === kind && s.bytes === bytes,
      `${stage}: incorrect group ${group} binding ${binding}`);
    const decl = kind === 'uniform' ? `var<uniform> u${binding}: array<vec4<f32>, ${bytes / 16}>` :
      kind === 'texture' ? `var tex${binding}: texture_2d<f32>` : `var samp${binding}: sampler`;
    prefix += `@group(${group}) @binding(${binding}) ${decl};\n`;
    const entry = { binding, visibility: vertex ? GPUShaderStage.VERTEX : GPUShaderStage.FRAGMENT };
    if (kind === 'uniform') entry.buffer = { hasDynamicOffset: true, minBindingSize: bytes };
    else entry[kind] = {};
    return entry;
  });
  requireValid(code.startsWith(prefix) && !/@\s*(binding|group)\b/.test(code.slice(prefix.length)),
    `${stage}: WGSL binding mismatch`);
  const module = device.createShaderModule({ label: stage, code });
  const errors = (await module.getCompilationInfo()).messages.filter(m => m.type === 'error');
  requireValid(!errors.length, `${stage}: WGSL compilation: ${errors.map(m => m.lineNum + ' ' + m.message).join('\n')}`);
  return { module, layout: device.createBindGroupLayout({ entries }), bindings, creator };
}

function geometry() {
  const data = [], draws = [];
  function vertex(p, n, uv) {
    // The rigid vertex shader reconstructs the normal from the tangent frame.
    const length = Math.hypot(n[0], n[2]);
    const tangent = length < 1e-6 ? [1, 0, 0] : [n[2] / length, 0, -n[0] / length];
    data.push(...p, ...n, ...uv, ...tangent, 1);
  }
  function face(points, normal) {
    for (const i of [0, 1, 2, 2, 1, 3]) vertex(points[i], normal, [i % 2, i >> 1]);
  }
  function finish(distance, color, metal, rough, name) {
    const first = draws.length ? draws.at(-1).first + draws.at(-1).count : 0;
    draws.push({ first, count: data.length / 12 - first, distance, color, metal, rough, name });
  }
  function box(x, y, right, bottom, distance, color, metal, rough, name) {
    const points = [];
    for (const z of [0, -12]) for (const py of [-y, -bottom]) for (const px of [x, right]) points.push([px, py, z]);
    const side = (indices, n) => face(indices.map(i => points[i]), n);
    side([0, 1, 2, 3], [0, 0, 1]);
    side([5, 4, 7, 6], [0, 0, -1]);
    side([4, 0, 6, 2], [-1, 0, 0]);
    side([1, 5, 3, 7], [1, 0, 0]);
    side([4, 5, 0, 1], [0, 1, 0]);
    side([2, 3, 6, 7], [0, -1, 0]);
    finish(distance, color, metal, rough, name);
  }
  function sphere(cx, cy, r, color, metal, rough) {
    const segments = 128;
    const rows = Array.from({ length: segments / 2 + 1 }, (_, j) => {
      const b = Math.PI * j / (segments / 2);
      return Array.from({ length: segments + 1 }, (_, i) => {
        const a = 2 * Math.PI * i / segments;
        const n = [Math.cos(a) * Math.sin(b), Math.cos(b), Math.sin(a) * Math.sin(b)];
        return [[cx + n[0] * r, -cy + n[1] * r, n[2] * r], n, [i / segments, j * 2 / segments]];
      });
    });
    for (let j = 1; j < rows.length; j++) for (let i = 1; i <= segments; i++) {
      const a = rows[j - 1], b = rows[j];
      for (const v of [a[i-1], b[i-1], a[i], a[i], b[i-1], b[i]]) vertex(...v);
    }
    finish(100, color, metal, rough);
  }
  face([[0,-80,-240], [256,-80,-240], [0,-160,-180], [256,-160,-180]], [0,0.6,0.8]);
  finish(0, [0.18,0.21,0.25], 0, 0.8);
  box(20,42,102,114,48, [0.8,0.08,0.025], 0, 0.55, 'front');
  box(64,66,142,132,144, [0.04,0.24,0.85], 1, 0.42, 'back');
  sphere(169,46,32, [0.9,0.49,0.08], 1, 0.38);
  sphere(227,52,22, [0.15,0.63,0.38], 0, 0.6);
  // Both boxes must be clipped, even with depth cleared to one.
  box(2,2,12,12,-16, [1,0,1], 0, 0.5);
  box(14,2,24,12,260, [1,0,1], 0, 0.5);
  box(161,92,239,142,72, [1,1,1], 0, 0.5, 'creator');
  return { vertices: new Float32Array(data), draws };
}

export class MyakuWebGpu3D {
  static async load(manifestURL, creatorURL) {
    const url = new URL(manifestURL, document.baseURI);
    const manifest = await json(url);
    requireValid(manifest.abi_version === 1 && manifest.creator_vertex === 'pbr3d.vert' &&
      manifest.modules.length === shipping.length, 'Invalid Web 3D manifest');
    const adapter = await navigator.gpu?.requestAdapter();
    requireValid(adapter, 'WebGPU adapter unavailable');
    const device = await adapter.requestDevice();
    try {
      device.pushErrorScope('validation');
      const modules = {};
      for (const stage of shipping) {
        const entry = manifest.modules.find(m => m.stage === stage);
        requireValid(entry?.file === stage + '.wgsl.pack.json', `Missing ${stage}`);
        modules[stage] = await compile(device, await json(new URL(entry.file, url)), stage, entry.sha256);
      }
      if (creatorURL) {
        const p = await json(creatorURL);
        modules['creator.frag'] = await compile(device, p, 'creator.frag', p.sha256);
      }
      const renderer = new MyakuWebGpu3D(device, modules);
      const error = await device.popErrorScope();
      if (error) throw new Error(error.message);
      return renderer;
    } catch (error) {
      device.destroy();
      throw error;
    }
  }

  constructor(device, modules) {
    this.device = device;
    this.modules = modules;
    const { draws, vertices } = geometry();
    this.creator = modules['creator.frag']?.creator;
    if (!this.creator) draws.pop();
    this.draws = draws;
    this.vertices = device.createBuffer({ size: vertices.byteLength, usage: GPUBufferUsage.VERTEX | GPUBufferUsage.COPY_DST });
    device.queue.writeBuffer(this.vertices, 0, vertices);
    this.uniforms = device.createBuffer({ size: (2 * draws.length + 1) * stride,
      usage: GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST });
    // The fixture uses solid one-texel assets. An override switches the bound
    // GPUTexture, leaving the default white asset and bind group immutable.
    const solid = () => device.createTexture({ size: [1, 1], format: 'rgba8unorm',
      usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.COPY_DST });
    this.textures = (this.creator?.textures ?? []).map(() => solid());
    const white = solid();
    device.queue.writeTexture({ texture: white }, new Uint8Array([255,255,255,255]), {}, [1,1]);
    const sampler = device.createSampler();
    this.groups = {};
    this.pipelines = {};
    for (const [stage, m] of Object.entries(modules)) {
      const bind = maps => device.createBindGroup({ layout: m.layout, entries: m.bindings.map(({ binding, kind, bytes }) => ({
        binding, resource: kind === 'uniform' ? { buffer: this.uniforms, size: bytes } :
          kind === 'texture' ? maps[(binding - 1) / 2].createView() : sampler,
      })) });
      this.groups[stage] = bind(this.textures.map(() => white));
      if (m.creator) this.overrideGroup = bind(this.textures);
      const depthOnly = stage === 'depth.vert';
      if (stage === 'pbr3d.vert') continue;
      const vs = depthOnly ? m : modules['pbr3d.vert'];
      this.pipelines[stage] = device.createRenderPipeline({
        label: stage,
        layout: device.createPipelineLayout({ bindGroupLayouts: depthOnly ? [vs.layout] : [vs.layout, m.layout] }),
        vertex: { module: vs.module, entryPoint: 'vs_main', buffers: [vertexLayout] },
        fragment: depthOnly ? undefined : { module: m.module, entryPoint: 'fs_main', targets: [{ format: 'rgba8unorm' }] },
        depthStencil: { format: 'depth32float', depthWriteEnabled: true, depthCompare: 'less' },
      });
    }
    const target = format => device.createTexture({ size: [width, height], format,
      usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC });
    this.color = target('rgba8unorm');
    this.depth = target('depth32float');
    this.readback = device.createBuffer({ size: width * height * 12, usage: GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST });
  }

  async render({ swapDepth = false, parameters = {}, textures = {} } = {}) {
    const { device, draws, creator } = this;
    for (const name of Object.keys(parameters)) {
      requireValid(creator?.parameters.some(p => p.name === name), `Unknown creator parameter ${name}`);
    }
    const overrides = Object.keys(textures);
    for (const name of overrides) {
      requireValid(creator?.textures.some(t => t.name === name), `Unknown creator texture ${name}`);
    }
    const words = new Float32Array(this.uniforms.size / 4);
    const scene = 2 * draws.length * stride;
    words.set([0,0,0,1, 0,0.6,0.8,3, 1,1,1,1, 0.19,0.23,0.3,0, 0.09,0.07,0.05,0], scene / 4);
    for (const [i, d] of draws.entries()) {
      const z = swapDepth && ['front','back'].includes(d.name) ? 192 - d.distance : d.distance;
      const offset = i * 2 * stride / 4;
      words.set([2/width,0,0,0, 0,2/height,0,0, 0,0,-1/256,0, -1,1,z/256,1], offset);
      words.set(identity, offset + 16);
      const material = offset + stride / 4;
      if (d.name !== 'creator') {
        words.set([...d.color, 1], material);
        words.set([d.metal, d.rough], material + 16);
        continue;
      }
      for (const p of creator.parameters) {
        const values = Object.hasOwn(parameters, p.name) ? parameters[p.name] : p.defaults;
        requireValid(values.length === p.size / 4 && values.every(Number.isFinite), `Invalid ${p.name}`);
        words.set(values, material + p.offset / 4);
      }
      if (!overrides.length) continue;
      for (const t of creator.textures) {
        const rgba = Object.hasOwn(textures, t.name) ? textures[t.name] : [255,255,255,255];
        requireValid(rgba.length === 4 && rgba.every(x => Number.isInteger(x) && x >= 0 && x <= 255), `Invalid ${t.name}`);
        device.queue.writeTexture({ texture: this.textures[t.slot] }, new Uint8Array(rgba), {}, [1, 1]);
      }
    }
    device.pushErrorScope('validation');
    device.queue.writeBuffer(this.uniforms, 0, words);
    const encoder = device.createCommandEncoder();
    const bytes = width * height * 4;
    const copy = (texture, offset) => encoder.copyTextureToBuffer({ texture },
      { buffer: this.readback, offset, bytesPerRow: width * 4 }, [width, height]);
    // Independently rasterize both transforms so readback can detect depth divergence.
    for (const depthOnly of [true, false]) {
      const pass = encoder.beginRenderPass({
        colorAttachments: depthOnly ? [] : [{ view: this.color.createView(), clearValue: [0,0,0,1],
          loadOp: 'clear', storeOp: 'store' }],
        depthStencilAttachment: { view: this.depth.createView(), depthLoadOp: 'clear', depthClearValue: 1, depthStoreOp: 'store' },
      });
      pass.setVertexBuffer(0, this.vertices);
      for (const [i, d] of draws.entries()) {
        const custom = d.name === 'creator';
        const stage = depthOnly ? 'depth.vert' : custom ? 'creator.frag' : 'pbr3d.frag';
        const offset = i * 2 * stride;
        pass.setPipeline(this.pipelines[stage]);
        pass.setBindGroup(0, this.groups[depthOnly ? stage : 'pbr3d.vert'], [offset]);
        if (!depthOnly) {
          const group = custom && overrides.length ? this.overrideGroup : this.groups[stage];
          pass.setBindGroup(1, group, custom ? [offset + stride] : [offset + stride, scene]);
        }
        pass.draw(d.count, 1, d.first);
      }
      pass.end();
      copy(this.depth, depthOnly ? 2 * bytes : bytes);
    }
    copy(this.color, 0);
    device.queue.submit([encoder.finish()]);
    const error = await device.popErrorScope();
    if (error) throw new Error(error.message);
    await this.readback.mapAsync(GPUMapMode.READ);
    const data = this.readback.getMappedRange().slice(0);
    this.readback.unmap();
    return { width, height, rgba: new Uint8Array(data, 0, bytes), depth: new Float32Array(data, bytes, bytes / 4),
      depthOnly: new Float32Array(data, 2 * bytes, bytes / 4) };
  }

  destroy() { this.device.destroy(); }
}
