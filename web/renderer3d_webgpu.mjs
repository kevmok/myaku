// Web ABI 1. The PBR and creator passes share the native 48-byte rigid vertex:
// position f32x3, normal f32x3, uv f32x2, tangent f32x4 with handedness in w.
const width = 256, height = 160, stride = 256, vertexFloats = 12;
const shipping = ['pbr3d.vert', 'pbr3d.frag', 'depth.vert'];
const identity = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];
const vertexLayout = {
  arrayStride: 48,
  attributes: ['float32x3', 'float32x3', 'float32x2', 'float32x4'].map((format, shaderLocation) =>
    ({ format, shaderLocation, offset: [0, 12, 24, 32][shaderLocation] })),
};

// Matrices are column-major and clip depth is WebGPU's 0..1. The reference camera
// is orthographic: world units are pixels, +Y up, looking along -Z, with camera
// distances 0..256 mapped directly to depth 0..1.
const referenceCamera = {
  view: identity,
  projection: [2/width,0,0,0, 0,2/height,0,0, 0,0,-1/256,0, -1,1,0,1],
};
const referenceLights = {
  sun: { direction: [0, 0.6, 0.8], color: [1, 1, 1], intensity: 3 },
  hemisphere: { sky: [0.19, 0.23, 0.3], ground: [0.09, 0.07, 0.05] },
};

function requireValid(ok, message) {
  if (!ok) throw new Error(message);
}

function floats(values, length, name) {
  requireValid(values?.length === length && Array.from(values).every(Number.isFinite),
    `Invalid ${name}: expected ${length} finite numbers`);
  return values;
}

function multiply(a, b) {
  const out = new Array(16);
  for (let i = 0; i < 16; i++) {
    const row = i % 4, column = i - row;
    out[i] = a[row] * b[column] + a[row+4] * b[column+1] + a[row+8] * b[column+2] + a[row+12] * b[column+3];
  }
  return out;
}

async function validated(device, run) {
  device.pushErrorScope('validation');
  let value;
  try {
    value = await run();
  } catch (error) {
    await device.popErrorScope();
    throw error;
  }
  const error = await device.popErrorScope();
  if (error) throw new Error(error.message);
  return value;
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

function referenceScene() {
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
  function finish(distance, color, metallic, roughness, name) {
    const first = draws.length ? draws.at(-1).first + draws.at(-1).count : 0;
    draws.push({ first, count: data.length / vertexFloats - first, distance, color, metallic, roughness, name,
      creator: name === 'creator' });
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

// Copy the caller's meshes into one vertex and one index buffer per frame.
function packScene({ meshes = [], background = [0, 0, 0, 1] }, creator) {
  let vertexCount = 0, indexCount = 0;
  const draws = meshes.map((mesh, i) => {
    const { vertices, indices, transform = identity, material = 'pbr',
      color = [1, 1, 1], metallic = 0, roughness = 0.8 } = mesh;
    requireValid(vertices instanceof Float32Array && vertices.length > 0 && vertices.length % vertexFloats === 0,
      `Mesh ${i}: expected a Float32Array of 48-byte vertices`);
    requireValid(material === 'pbr' || (material === 'creator' && creator), `Mesh ${i}: unavailable material ${material}`);
    floats(color, 3, `mesh ${i} color`);
    floats([metallic, roughness], 2, `mesh ${i} metallic and roughness`);
    const size = vertices.length / vertexFloats;
    const count = indices ? indices.length : size;
    requireValid(count > 0 && count % 3 === 0, `Mesh ${i}: expected a triangle list`);
    if (indices) {
      // The buffers are shared, so a stray index would draw another mesh's vertex.
      requireValid((indices instanceof Uint16Array || indices instanceof Uint32Array) && indices.every(n => n < size),
        `Mesh ${i}: expected in-range Uint16Array or Uint32Array indices`);
    }
    const draw = { count, first: indices ? indexCount : vertexCount, base: vertexCount, indexed: !!indices,
      model: floats(transform, 16, `mesh ${i} transform`), color, metallic, roughness, creator: material === 'creator' };
    vertexCount += size;
    if (indices) indexCount += count;
    return draw;
  });
  const vertices = new Float32Array(vertexCount * vertexFloats);
  const indices = new Uint32Array(indexCount);
  for (const [i, mesh] of meshes.entries()) {
    vertices.set(mesh.vertices, draws[i].base * vertexFloats);
    if (mesh.indices) indices.set(mesh.indices, draws[i].first);
  }
  return { draws, vertices, indices, background: [...floats(background, 4, 'scene background')] };
}

export class MyakuWebGpu3D {
  /** Fetch the index and each pack once, then hand them to loadFromPacks(). */
  static async load(manifestURL, creatorURL) {
    const url = new URL(manifestURL, document.baseURI);
    const manifest = await json(url);
    const files = shipping.map(stage => stage + '.wgsl.pack.json');
    const packs = await Promise.all(files.map(file => json(new URL(file, url))));
    return MyakuWebGpu3D.loadFromPacks(manifest, new Map(files.map((file, i) => [file, packs[i]])),
      { creator: creatorURL && await json(creatorURL) });
  }

  /**
   * Build from parsed JSON the caller already holds, without any network access.
   * packsByFile maps the index's file names to packs. creator is an optional pack.
   */
  static async loadFromPacks(manifest, packsByFile, { creator } = {}) {
    requireValid(manifest.abi_version === 1 && manifest.creator_vertex === 'pbr3d.vert' &&
      manifest.modules.length === shipping.length, 'Invalid Web 3D manifest');
    const adapter = await navigator.gpu?.requestAdapter();
    requireValid(adapter, 'WebGPU adapter unavailable');
    const device = await adapter.requestDevice();
    try {
      return await validated(device, async () => {
        const modules = {};
        for (const stage of shipping) {
          const entry = manifest.modules.find(m => m.stage === stage);
          const pack = packsByFile.get(entry?.file);
          requireValid(entry?.file === stage + '.wgsl.pack.json' && pack, `Missing ${stage}`);
          modules[stage] = await compile(device, pack, stage, entry.sha256);
        }
        if (creator) modules['creator.frag'] = await compile(device, creator, 'creator.frag', creator.sha256);
        return new MyakuWebGpu3D(device, modules);
      });
    } catch (error) {
      device.destroy();
      throw error;
    }
  }

  #reference;
  #layouts = {};
  #pipelines = new Map();
  #groups;
  #overrideGroup;
  #textures;
  #white;
  #sampler;
  #uniforms;
  #vertices;
  #indices;
  #color;
  #depth;
  #readback;
  #canvases = new WeakMap();
  #tail = Promise.resolve();
  #lost;

  constructor(device, modules) {
    this.device = device;
    this.modules = modules;
    this.creator = modules['creator.frag']?.creator;
    /** Resolves with GPUDeviceLostInfo. Load a new renderer to recover. */
    this.deviceLost = device.lost;
    device.lost.then(info => { this.#lost = info; });

    const { draws, vertices } = referenceScene();
    if (!this.creator) draws.pop();
    const buffer = device.createBuffer({ size: vertices.byteLength, usage: GPUBufferUsage.VERTEX | GPUBufferUsage.COPY_DST });
    device.queue.writeBuffer(buffer, 0, vertices);
    this.#reference = { draws, buffer };

    // Creator maps are solid one-texel textures. An override switches the bound
    // GPUTexture, leaving the default white asset and bind group immutable.
    const solid = () => device.createTexture({ size: [1, 1], format: 'rgba8unorm',
      usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.COPY_DST });
    this.#textures = (this.creator?.textures ?? []).map(() => solid());
    this.#white = solid();
    device.queue.writeTexture({ texture: this.#white }, new Uint8Array([255,255,255,255]), {}, [1,1]);
    this.#sampler = device.createSampler();
    for (const [stage, m] of Object.entries(modules)) {
      if (stage === 'pbr3d.vert') continue;
      const layouts = stage === 'depth.vert' ? [m.layout] : [modules['pbr3d.vert'].layout, m.layout];
      this.#layouts[stage] = device.createPipelineLayout({ bindGroupLayouts: layouts });
    }
    this.#pipelinesFor('rgba8unorm');
    const target = format => device.createTexture({ size: [width, height], format,
      usage: GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC });
    this.#color = target('rgba8unorm');
    this.#depth = target('depth32float');
    this.#readback = device.createBuffer({ size: width * height * 12, usage: GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST });
  }

  /**
   * Draw one frame into a live WebGPU canvas at its current width and height.
   *
   * scene:  { background?: [r,g,b,a], meshes: [{ vertices: Float32Array, indices?, transform?: mat4,
   *           material?: 'pbr' | 'creator', color?: [r,g,b], metallic?, roughness? }] }
   * camera: { view: mat4, projection: mat4 }
   * lights: { sun?: { direction, color?, intensity? }, hemisphere?: { sky, ground } }
   *
   * Sun direction points toward the light. Omitted parts use the reference scene,
   * camera or lights. Inputs are copied before this returns, so a frame loop can
   * reuse its arrays without awaiting. Colors are linear except background, which
   * is written to the canvas as is.
   */
  async present({ canvas, ...options } = {}) {
    requireValid(canvas, 'present() needs a canvas');
    const frame = this.#prepare(options);
    return this.#exclusive(() => validated(this.device, () => {
      const { context, format, depth } = this.#canvasTarget(canvas);
      this.#upload(frame);
      const encoder = this.device.createCommandEncoder();
      this.#pass(encoder, frame, depth, { format, view: context.getCurrentTexture().createView() });
      this.device.queue.submit([encoder.finish()]);
    }));
  }

  /**
   * Draw one 256 x 160 frame offscreen and read back its color, depth and an
   * independent depth-only pass. Takes the same scene, camera and lights as
   * present(). swapDepth exchanges the two reference boxes.
   */
  async render(options = {}) {
    const frame = this.#prepare(options);
    return this.#exclusive(async () => {
      const bytes = width * height * 4;
      await validated(this.device, () => {
        this.#upload(frame);
        const encoder = this.device.createCommandEncoder();
        const copy = (texture, offset) => encoder.copyTextureToBuffer({ texture },
          { buffer: this.#readback, offset, bytesPerRow: width * 4 }, [width, height]);
        // Independently rasterize both transforms so readback can detect depth divergence.
        this.#pass(encoder, frame, this.#depth);
        copy(this.#depth, 2 * bytes);
        this.#pass(encoder, frame, this.#depth, { format: 'rgba8unorm', view: this.#color.createView() });
        copy(this.#depth, bytes);
        copy(this.#color, 0);
        this.device.queue.submit([encoder.finish()]);
      });
      await this.#readback.mapAsync(GPUMapMode.READ);
      const data = this.#readback.getMappedRange().slice(0);
      this.#readback.unmap();
      return { width, height, rgba: new Uint8Array(data, 0, bytes), depth: new Float32Array(data, bytes, bytes / 4),
        depthOnly: new Float32Array(data, 2 * bytes, bytes / 4) };
    });
  }

  destroy() { this.device.destroy(); }

  // Frames share the uniform, geometry and readback buffers, so they run in call order.
  #exclusive(run) {
    const alive = () => requireValid(!this.#lost, `WebGPU device lost (${this.#lost?.reason}) ${this.#lost?.message}`);
    const result = this.#tail.then(async () => {
      alive();
      const value = await run();
      alive();
      return value;
    });
    this.#tail = result.catch(() => {});
    return result;
  }

  // Validate and snapshot everything the frame needs, without touching the GPU.
  #prepare({ swapDepth = false, parameters = {}, textures = {}, scene, camera = referenceCamera, lights = {} }) {
    const { creator } = this;
    for (const name of Object.keys(parameters)) {
      requireValid(creator?.parameters.some(p => p.name === name), `Unknown creator parameter ${name}`);
    }
    for (const name of Object.keys(textures)) {
      requireValid(creator?.textures.some(t => t.name === name), `Unknown creator texture ${name}`);
    }
    const texels = !Object.keys(textures).length ? [] : creator.textures.map(t => {
      const rgba = Object.hasOwn(textures, t.name) ? textures[t.name] : [255,255,255,255];
      requireValid(rgba.length === 4 && rgba.every(x => Number.isInteger(x) && x >= 0 && x <= 255), `Invalid ${t.name}`);
      return new Uint8Array(rgba);
    });
    const frame = scene ? packScene(scene, creator) : {
      background: [0, 0, 0, 1],
      draws: this.#reference.draws.map(d => {
        const z = swapDepth && ['front','back'].includes(d.name) ? 192 - d.distance : d.distance;
        return { ...d, model: [1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,-z,1] };
      }),
    };
    const { draws } = frame;
    const words = new Float32Array((2 * draws.length + 1) * stride / 4);
    const viewProjection = multiply(floats(camera.projection, 16, 'camera projection'), floats(camera.view, 16, 'camera view'));
    for (const [i, d] of draws.entries()) {
      const offset = i * 2 * stride / 4;
      words.set(multiply(viewProjection, d.model), offset);
      words.set(d.model, offset + 16);
      const material = offset + stride / 4;
      if (!d.creator) {
        words.set([...d.color, 1], material);
        words.set([d.metallic, d.roughness], material + 16);
        continue;
      }
      for (const p of creator.parameters) {
        const values = Object.hasOwn(parameters, p.name) ? parameters[p.name] : p.defaults;
        requireValid(values.length === p.size / 4 && values.every(Number.isFinite), `Invalid ${p.name}`);
        words.set(values, material + p.offset / 4);
      }
    }
    const { sun, hemisphere } = { ...referenceLights, ...lights };
    const direction = floats(sun.direction, 3, 'sun direction');
    const length = Math.hypot(...direction);
    requireValid(length > 0, 'Invalid sun direction: zero length');
    words.set([0,0,0,1, ...Array.from(direction, x => x / length), ...floats([sun.intensity ?? 1], 1, 'sun intensity'),
      ...floats(sun.color ?? [1,1,1], 3, 'sun color'), 1,
      ...floats(hemisphere.sky, 3, 'sky color'), 0, ...floats(hemisphere.ground, 3, 'ground color'), 0],
      2 * draws.length * stride / 4);
    return { ...frame, words, texels };
  }

  #upload({ words, texels, vertices, indices }) {
    const { device } = this;
    this.#uniforms = this.#write(this.#uniforms, words, GPUBufferUsage.UNIFORM, () => { this.#groups = null; });
    if (!this.#groups) this.#bind();
    for (const [slot, texel] of texels.entries()) {
      device.queue.writeTexture({ texture: this.#textures[slot] }, texel, {}, [1, 1]);
    }
    if (!vertices) return;
    this.#vertices = this.#write(this.#vertices, vertices, GPUBufferUsage.VERTEX);
    this.#indices = this.#write(this.#indices, indices, GPUBufferUsage.INDEX);
  }

  // Grow by doubling. Submitted work keeps a destroyed buffer's contents alive.
  #write(buffer, data, usage, replaced = () => {}) {
    const { device } = this;
    if (!buffer || buffer.size < data.byteLength) {
      const size = Math.max(stride, data.byteLength, 2 * (buffer?.size ?? 0));
      buffer?.destroy();
      buffer = device.createBuffer({ size, usage: usage | GPUBufferUsage.COPY_DST });
      replaced();
    }
    device.queue.writeBuffer(buffer, 0, data);
    return buffer;
  }

  #bind() {
    this.#groups = {};
    for (const [stage, m] of Object.entries(this.modules)) {
      const bind = maps => this.device.createBindGroup({ layout: m.layout, entries: m.bindings.map(({ binding, kind, bytes }) => ({
        binding, resource: kind === 'uniform' ? { buffer: this.#uniforms, size: bytes } :
          kind === 'texture' ? maps[(binding - 1) / 2].createView() : this.#sampler,
      })) });
      this.#groups[stage] = bind(this.#textures.map(() => this.#white));
      if (m.creator) this.#overrideGroup = bind(this.#textures);
    }
  }

  #pipelinesFor(format) {
    let pipelines = this.#pipelines.get(format);
    if (pipelines) return pipelines;
    pipelines = {};
    for (const stage of Object.keys(this.#layouts)) {
      const depthOnly = stage === 'depth.vert';
      pipelines[stage] = this.device.createRenderPipeline({
        label: stage,
        layout: this.#layouts[stage],
        vertex: { module: this.modules[depthOnly ? stage : 'pbr3d.vert'].module, entryPoint: 'vs_main', buffers: [vertexLayout] },
        fragment: depthOnly ? undefined : { module: this.modules[stage].module, entryPoint: 'fs_main', targets: [{ format }] },
        depthStencil: { format: 'depth32float', depthWriteEnabled: true, depthCompare: 'less' },
      });
    }
    this.#pipelines.set(format, pipelines);
    return pipelines;
  }

  #canvasTarget(canvas) {
    let target = this.#canvases.get(canvas);
    if (!target) {
      const context = canvas.getContext('webgpu');
      requireValid(context, 'Canvas already has a different rendering context');
      const format = navigator.gpu.getPreferredCanvasFormat();
      context.configure({ device: this.device, format, alphaMode: 'opaque' });
      target = { context, format };
      this.#canvases.set(canvas, target);
    }
    requireValid(canvas.width && canvas.height, 'Canvas has no drawable size');
    if (target.depth?.width !== canvas.width || target.depth.height !== canvas.height) {
      target.depth?.destroy();
      target.depth = this.device.createTexture({ size: [canvas.width, canvas.height], format: 'depth32float',
        usage: GPUTextureUsage.RENDER_ATTACHMENT });
    }
    return target;
  }

  // Without a color target this is the depth-only pass.
  #pass(encoder, { draws, words, texels, vertices, background }, depth, color) {
    const pipelines = this.#pipelinesFor(color?.format ?? 'rgba8unorm');
    const pass = encoder.beginRenderPass({
      colorAttachments: color ? [{ view: color.view, clearValue: background, loadOp: 'clear', storeOp: 'store' }] : [],
      depthStencilAttachment: { view: depth.createView(), depthLoadOp: 'clear', depthClearValue: 1, depthStoreOp: 'store' },
    });
    pass.setVertexBuffer(0, vertices ? this.#vertices : this.#reference.buffer);
    if (vertices) pass.setIndexBuffer(this.#indices, 'uint32');
    const lights = words.byteLength - stride;
    for (const [i, d] of draws.entries()) {
      const stage = !color ? 'depth.vert' : d.creator ? 'creator.frag' : 'pbr3d.frag';
      const offset = i * 2 * stride;
      pass.setPipeline(pipelines[stage]);
      pass.setBindGroup(0, this.#groups[color ? 'pbr3d.vert' : stage], [offset]);
      if (color) {
        const group = d.creator && texels.length ? this.#overrideGroup : this.#groups[stage];
        pass.setBindGroup(1, group, d.creator ? [offset + stride] : [offset + stride, lights]);
      }
      if (d.indexed) pass.drawIndexed(d.count, 1, d.first, d.base);
      else pass.draw(d.count, 1, d.first);
    }
    pass.end();
  }
}
