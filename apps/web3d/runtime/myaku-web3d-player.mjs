// Myaku 3D Web Player: runs `myaku_web3d.wasm` on any canvas. No dependencies, no build step.
//
//   import { createMyakuWeb3DPlayer } from "./myaku-web3d-player.mjs"
//   const player = createMyakuWeb3DPlayer(canvas, { wasmUrl: "myaku_web3d.wasm", gameId: 0 })
//
// The simulation, scoring and sound synthesis all happen in Blood. This file draws snapshots with
// WebGL2, plays PCM, and forwards input.

export const GAMES_3D = [
  { id: 0, slug: "tower-strike", title: "TOWER STRIKE 3D" },
  { id: 1, slug: "shrine-marble", title: "SHRINE MARBLE 3D" },
  { id: 2, slug: "courtyard-sandbox", title: "COURTYARD SANDBOX 3D" },
]
export const SCENE_3D_GAME_ID = 3

export const BUTTON_3D = { LEFT: 1, RIGHT: 2, UP: 4, DOWN: 8, AUTOPILOT: 128 }

// Mirrors the ACT_* constants in apps/web3d/app.blood.
export const ACTION = {
  NONE: 0, PRIMARY: 1, RESET: 2, TOGGLE_FRICTION: 3, AGENT_SWEEP: 4, CYCLE_KIND: 5, CYCLE_LIGHTING: 6,
  DAY: 7, DUSK: 8, NEON: 9, CRATE: 10, BARREL: 11, SPHERE: 12,
}

// Mirrors the SFX_* constants in apps/web3d/stage.blood.
export const SFX_3D = {
  WOOD: 0, STONE: 1, CANNON: 2, COLLECT: 3, BUMPER: 4, FANFARE: 5, SWEEP: 6, SPLASH: 7, TOSS: 8, FALL: 9, COUNT: 10,
}

export const LIGHTING = { DAY: "day", DUSK: "dusk", NEON: "neon" }

// Mirrors the SHAPE_*, PAINT_* and ROLE_* constants in apps/web3d/stage.blood.
const SHAPE = { BOX: 0, SPHERE: 1, CYLINDER: 2, PRISM: 3, SHEET: 4, HIP: 5 }
const PAINT = { CLOUD: 10 }
export const ROLE_3D = {
  DECOR: 0, HERO: 1, GROUND: 2, BLOCK: 3, BALL: 4, DECK: 5, BUMPER: 6, LANTERN: 7, GOAL: 8, CRATE: 9, BARREL: 10,
  SCENE: 11, LAMP: 12, LIGHT: 13,
}

export const BODY_STRIDE = 20
export const PARTICLE_STRIDE = 8
export const FIXED_TICK_HZ = 60
export const FIXED_TICK_MS = 1000 / FIXED_TICK_HZ
export const MAX_FRAME_DELTA_MS = 100

const FIXED_TICK_EPS_MS = 1e-6
const HUD_BYTES = 4096
const SFX_SECONDS = 1.8
const LOAD_ERRORS = {
  [-1]: "unknown 3D game",
  [-2]: "the scene is not UTF-8",
  [-3]: "the scene was rejected",
  [-4]: "the engine instance trapped earlier",
}

// ---------------------------------------------------------------------------------------------
// Engine: the WebAssembly module behind plain JavaScript calls

const compiled = new Map()

/** Instantiates a wasm URL via instantiateStreaming when available, caching the compiled Module. */
async function instantiateUrl(url, imports = {}) {
  if (compiled.has(url)) {
    const module = await compiled.get(url)
    return WebAssembly.instantiate(module, imports)
  }
  let resolveModule
  let rejectModule
  const modulePromise = new Promise((resolve, reject) => {
    resolveModule = resolve
    rejectModule = reject
  })
  modulePromise.catch(() => {})
  compiled.set(url, modulePromise)
  try {
    const response = await fetch(url)
    if (!response.ok) throw new Error(`Myaku could not load ${url}: HTTP ${response.status}`)
    const contentType = response.headers?.get("content-type") ?? ""
    if (typeof WebAssembly.instantiateStreaming === "function" && contentType.includes("application/wasm")) {
      try {
        const { module, instance } = await WebAssembly.instantiateStreaming(response, imports)
        resolveModule(module)
        return instance
      } catch {
        const retry = await fetch(url)
        if (!retry.ok) throw new Error(`Myaku could not load ${url}: HTTP ${retry.status}`)
        const { module, instance } = await WebAssembly.instantiate(await retry.arrayBuffer(), imports)
        resolveModule(module)
        return instance
      }
    }
    const { module, instance } = await WebAssembly.instantiate(await response.arrayBuffer(), imports)
    resolveModule(module)
    return instance
  } catch (error) {
    compiled.delete(url)
    rejectModule(error)
    throw error
  }
}

/** Instantiates the engine. `source` is a URL, an ArrayBuffer, or a WebAssembly.Module. */
export async function loadMyaku3DEngine(source) {
  let instance
  if (source instanceof WebAssembly.Module) {
    instance = await WebAssembly.instantiate(source, {})
  } else if (source instanceof ArrayBuffer || ArrayBuffer.isView(source)) {
    ({ instance } = await WebAssembly.instantiate(source, {}))
  } else {
    instance = await instantiateUrl(String(source), {})
  }
  const { exports: wasm } = instance
  wasm.__wasm_call_ctors?.()
  return new Myaku3DEngine(wasm)
}

const NO_RAY = Object.freeze([0, 0, 0, 0, 0, 0])

export class Myaku3DEngine {
  constructor(wasm) {
    this.wasm = wasm
    this.bodyRoom = 1024
    this.bodyPtr = this.alloc(this.bodyRoom * BODY_STRIDE * 4)
    this.particleRoom = 900
    this.particlePtr = this.alloc(this.particleRoom * PARTICLE_STRIDE * 4)
    this.hudPtr = this.alloc(HUD_BYTES)
    this.decoder = new TextDecoder()
  }

  alloc(bytes) {
    const ptr = this.wasm.blood_alloc(bytes, 16) >>> 0
    if (ptr === 0) throw new Error("Myaku is out of WebAssembly memory")
    return ptr
  }

  // Views are made per call: growing the memory detaches old ones.
  floats(ptr, count) {
    return new Float32Array(this.wasm.memory.buffer, ptr, count)
  }

  loadGame(gameId, seed = 1) {
    this.check(this.wasm.myaku_web3d_load_game(gameId >>> 0, seed >>> 0))
  }

  /** Takes Scene3D JSON as text or as an already parsed object. */
  loadScene(scene) {
    const bytes = new TextEncoder().encode(typeof scene === "string" ? scene : JSON.stringify(scene))
    const room = Math.max(bytes.length, 1)
    const ptr = this.alloc(room)
    new Uint8Array(this.wasm.memory.buffer, ptr, bytes.length).set(bytes)
    const code = this.wasm.myaku_web3d_load_scene_json(ptr, bytes.length)
    this.wasm.blood_free(ptr, room)
    this.check(code)
  }

  check(code) {
    if (code === 0) return
    const length = this.wasm.myaku_web3d_last_error(this.hudPtr, HUD_BYTES)
    const detail = this.decoder.decode(new Uint8Array(this.wasm.memory.buffer, this.hudPtr, length))
    throw new Error(`Myaku: ${detail || LOAD_ERRORS[code] || `load failed (${code})`}`)
  }

  /** `ray` is `[ox, oy, oz, dx, dy, dz]` in world metres. `action` fires once per call. */
  setInput({ moveX = 0, moveY = 0, buttons = 0, yaw = 0, ray = NO_RAY, action = 0 } = {}) {
    this.wasm.myaku_web3d_set_input(moveX, moveY, buttons, yaw, ray[0], ray[1], ray[2], ray[3], ray[4], ray[5], action)
  }

  /** Advances `dt` seconds and returns the sound cue bitmask. */
  step(dt) {
    return this.wasm.myaku_web3d_step(dt) >>> 0
  }

  /** Overrides snapshot interpolation (0..1); negative or non-finite restores the tick clock. */
  setAlpha(alpha) {
    this.wasm.myaku_web3d_set_alpha?.(alpha)
  }

  bodies() {
    let count = this.wasm.myaku_web3d_copy_bodies(this.bodyPtr, this.bodyRoom * BODY_STRIDE)
    while (count === this.bodyRoom) {
      this.wasm.blood_free(this.bodyPtr, this.bodyRoom * BODY_STRIDE * 4)
      this.bodyRoom *= 2
      this.bodyPtr = this.alloc(this.bodyRoom * BODY_STRIDE * 4)
      count = this.wasm.myaku_web3d_copy_bodies(this.bodyPtr, this.bodyRoom * BODY_STRIDE)
    }
    return { count, data: this.floats(this.bodyPtr, count * BODY_STRIDE) }
  }

  particles() {
    const count = this.wasm.myaku_web3d_copy_particles(this.particlePtr, this.particleRoom * PARTICLE_STRIDE)
    return { count, data: this.floats(this.particlePtr, count * PARTICLE_STRIDE) }
  }

  hud() {
    const length = this.wasm.myaku_web3d_get_hud_json(this.hudPtr, HUD_BYTES)
    if (length === 0) throw new Error("Myaku returned no HUD")
    return JSON.parse(this.decoder.decode(new Uint8Array(this.wasm.memory.buffer, this.hudPtr, length)))
  }

  /** One sound cue as mono PCM, copied out of WebAssembly memory. */
  synth(kind, sampleRate = 48000) {
    const room = Math.ceil(SFX_SECONDS * sampleRate)
    const ptr = this.alloc(room * 4)
    const count = this.wasm.myaku_web3d_synth_sfx(kind, sampleRate, ptr, room)
    const pcm = this.floats(ptr, count).slice()
    this.wasm.blood_free(ptr, room * 4)
    return pcm
  }
}

// ---------------------------------------------------------------------------------------------
// Vectors and matrices (column-major, right-handed, y up)

const TAU = Math.PI * 2
const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v))
const mix = (a, b, t) => a + (b - a) * t
/** Share of the way to a target after `dt` seconds, whatever the frame rate. */
const ease = (rate, dt) => 1 - Math.exp(-rate * dt)
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
const unit = (a) => {
  const l = Math.hypot(a[0], a[1], a[2]) || 1
  return [a[0] / l, a[1] / l, a[2] / l]
}

function multiply(a, b) {
  const out = new Float32Array(16)
  for (let c = 0; c < 4; c++) {
    for (let r = 0; r < 4; r++) {
      out[c * 4 + r] = a[r] * b[c * 4] + a[4 + r] * b[c * 4 + 1] + a[8 + r] * b[c * 4 + 2] + a[12 + r] * b[c * 4 + 3]
    }
  }
  return out
}

function perspective(fov, aspect, near, far) {
  const f = 1 / Math.tan(fov / 2)
  const d = 1 / (near - far)
  return new Float32Array([f / aspect, 0, 0, 0, 0, f, 0, 0, 0, 0, (near + far) * d, -1, 0, 0, 2 * near * far * d, 0])
}

function orthographic(r, near, far) {
  const d = 1 / (near - far)
  return new Float32Array([1 / r, 0, 0, 0, 0, 1 / r, 0, 0, 0, 0, 2 * d, 0, 0, 0, (near + far) * d, 1])
}

function lookAt(eye, target, up) {
  const z = unit(sub(eye, target))
  const x = unit(cross(up, z))
  const y = cross(z, x)
  return new Float32Array([
    x[0], y[0], z[0], 0, x[1], y[1], z[1], 0, x[2], y[2], z[2], 0, -dot(x, eye), -dot(y, eye), -dot(z, eye), 1,
  ])
}

function invert(m) {
  const s = []
  const c = []
  for (let i = 0; i < 6; i++) {
    const [p, q] = [[0, 1], [0, 2], [0, 3], [1, 2], [1, 3], [2, 3]][i]
    s[i] = m[p] * m[4 + q] - m[q] * m[4 + p]
    c[i] = m[8 + p] * m[12 + q] - m[8 + q] * m[12 + p]
  }
  const d = 1 / (s[0] * c[5] - s[1] * c[4] + s[2] * c[3] + s[3] * c[2] - s[4] * c[1] + s[5] * c[0])
  return new Float32Array([
    m[5] * c[5] - m[6] * c[4] + m[7] * c[3], -m[1] * c[5] + m[2] * c[4] - m[3] * c[3],
    m[13] * s[5] - m[14] * s[4] + m[15] * s[3], -m[9] * s[5] + m[10] * s[4] - m[11] * s[3],
    -m[4] * c[5] + m[6] * c[2] - m[7] * c[1], m[0] * c[5] - m[2] * c[2] + m[3] * c[1],
    -m[12] * s[5] + m[14] * s[2] - m[15] * s[1], m[8] * s[5] - m[10] * s[2] + m[11] * s[1],
    m[4] * c[4] - m[5] * c[2] + m[7] * c[0], -m[0] * c[4] + m[1] * c[2] - m[3] * c[0],
    m[12] * s[4] - m[13] * s[2] + m[15] * s[0], -m[8] * s[4] + m[9] * s[2] - m[11] * s[0],
    -m[4] * c[3] + m[5] * c[1] - m[6] * c[0], m[0] * c[3] - m[1] * c[1] + m[2] * c[0],
    -m[12] * s[3] + m[13] * s[1] - m[14] * s[0], m[8] * s[3] - m[9] * s[1] + m[10] * s[0],
  ].map((v) => v * d))
}

/** World point of clip coordinates under `inverse`. */
function unproject(inverse, x, y, z) {
  const p = [0, 1, 2, 3].map((r) => inverse[r] * x + inverse[4 + r] * y + inverse[8 + r] * z + inverse[12 + r])
  return [p[0] / p[3], p[1] / p[3], p[2] / p[3]]
}

// ---------------------------------------------------------------------------------------------
// Meshes. Each vertex has a corner and a direction: the shader insets the corner by the bevel and
// pushes it back out along the direction, so an edge is equally round on a crate and on a beam.

class MeshBuilder {
  constructor() {
    this.vertices = []
    this.indices = []
  }

  vertex(corner, dir) {
    this.vertices.push(...corner, ...dir)
    return this.vertices.length / 6 - 1
  }

  /** A grid of (columns + 1) x (rows + 1) vertices from `at(i, j) -> [corner, dir]`. */
  grid(columns, rows, at) {
    const first = this.vertices.length / 6
    for (let j = 0; j <= rows; j++) for (let i = 0; i <= columns; i++) this.vertex(...at(i, j))
    for (let j = 0; j < rows; j++) {
      for (let i = 0; i < columns; i++) {
        const a = first + j * (columns + 1) + i
        this.indices.push(a, a + 1, a + columns + 2, a, a + columns + 2, a + columns + 1)
      }
    }
  }

  /** A flat triangle fan; `points` run counter-clockwise seen from outside. */
  face(points, normal) {
    const ids = points.map((p) => this.vertex(p, normal))
    for (let i = 1; i + 1 < ids.length; i++) this.indices.push(ids[0], ids[i], ids[i + 1])
  }

  done() {
    return { vertices: new Float32Array(this.vertices), indices: new Uint16Array(this.indices) }
  }
}

function boxMesh() {
  const m = new MeshBuilder()
  const steps = [[-1, -1], [-1, -0.5], [-1, 0], [1, 0], [1, 0.5], [1, 1]]
  for (let axis = 0; axis < 3; axis++) {
    for (const side of [-1, 1]) {
      const [u, v] = side > 0 ? [(axis + 1) % 3, (axis + 2) % 3] : [(axis + 2) % 3, (axis + 1) % 3]
      m.grid(5, 5, (i, j) => {
        const corner = [0, 0, 0]
        const dir = [0, 0, 0]
        corner[axis] = side
        dir[axis] = side
        corner[u] = steps[i][0]
        corner[v] = steps[j][0]
        dir[u] = steps[i][1]
        dir[v] = steps[j][1]
        return [corner, unit(dir)]
      })
    }
  }
  return m.done()
}

function sphereMesh() {
  const m = new MeshBuilder()
  m.grid(40, 24, (i, j) => {
    const a = (i / 40) * TAU
    const b = (j / 24) * Math.PI
    const d = [Math.cos(a) * Math.sin(b), Math.cos(b), Math.sin(a) * Math.sin(b)]
    return [d, d]
  })
  return m.done()
}

function cylinderMesh() {
  const m = new MeshBuilder()
  const r = Math.SQRT1_2
  const profile = [
    [0, 1, 0, 1], [1, 1, 0, 1], [1, 1, r, r], [1, 1, 1, 0], [1, 0.5, 1, 0], [1, 0, 1, 0], [1, -0.5, 1, 0],
    [1, -1, 1, 0], [1, -1, r, -r], [1, -1, 0, -1], [0, -1, 0, -1],
  ]
  m.grid(36, profile.length - 1, (i, j) => {
    const a = (i / 36) * TAU
    const [cr, cy, nr, ny] = profile[j]
    return [[Math.cos(a) * cr, cy, Math.sin(a) * cr], [Math.cos(a) * nr, ny, Math.sin(a) * nr]]
  })
  return m.done()
}

function prismMesh() {
  const m = new MeshBuilder()
  const slope = 1 / Math.sqrt(5)
  m.face([[-1, -1, 1], [1, -1, 1], [0, 1, 1]], [0, 0, 1])
  m.face([[1, -1, -1], [-1, -1, -1], [0, 1, -1]], [0, 0, -1])
  m.face([[1, -1, 1], [1, -1, -1], [0, 1, -1], [0, 1, 1]], [2 * slope, slope, 0])
  m.face([[-1, -1, -1], [-1, -1, 1], [0, 1, 1], [0, 1, -1]], [-2 * slope, slope, 0])
  m.face([[-1, -1, -1], [1, -1, -1], [1, -1, 1], [-1, -1, 1]], [0, -1, 0])
  return m.done()
}

/** A pagoda roof: concave slopes, upturned corners, and a thick eave. */
function hipMesh() {
  const m = new MeshBuilder()
  const TOP = 0.24
  const lift = (s, q) => 0.42 * Math.abs(s) ** 3 * (1 - q) ** 2
  const slope = (s, q) => {
    const r = mix(1, TOP, q)
    return [s * r, -0.5 + 1.5 * q ** 1.55 + lift(s, q), r]
  }
  for (let side = 0; side < 4; side++) {
    const turn = ([x, y, z]) => [[x, y, z], [z, y, -x], [-x, y, -z], [-z, y, x]][side]
    m.grid(12, 9, (i, j) => {
      const s = i / 6 - 1
      const q = j / 9
      const e = 0.01
      const across = sub(slope(s + e, q), slope(s - e, q))
      const upward = sub(slope(s, Math.min(q + e, 1)), slope(s, Math.max(q - e, 0)))
      return [turn(slope(s, q)), turn(unit(cross(across, upward)))]
    })
    m.grid(12, 1, (i, j) => {
      const s = i / 6 - 1
      const [x, y, z] = slope(s, 0)
      return [turn([x, j === 0 ? y - 0.42 : y, z]), turn([0, 0, 1])]
    })
    m.grid(12, 1, (i, j) => {
      const s = i / 6 - 1
      const [x, y, z] = slope(s, 0)
      return [turn(j === 0 ? [0, -0.8, 0] : [x, y - 0.42, z]), [0, -1, 0]]
    })
  }
  m.face([[-TOP, 1, TOP], [TOP, 1, TOP], [TOP, 1, -TOP], [-TOP, 1, -TOP]], [0, 1, 0])
  return m.done()
}

function sheetMesh() {
  const m = new MeshBuilder()
  m.face([[-1, 0, 1], [1, 0, 1], [1, 0, -1], [-1, 0, -1]], [0, 1, 0])
  return m.done()
}

// ---------------------------------------------------------------------------------------------
// Shaders

const HEAD = `#version 300 es
precision highp float;
precision highp int;
precision highp sampler2DShadow;
`

const NOISE = `
float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}
float noise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
  return noise(p) * 0.53 + noise(p * 2.03 + 17.1) * 0.27 + noise(p * 4.1 + 5.3) * 0.13 + noise(p * 8.2 + 9.7) * 0.07;
}
`

const SKY = `
uniform vec3 uSun, uSunColor, uZenith, uHorizon, uNadir;
/** Sky radiance along d. blur widens the sun, for rough reflections. */
vec3 sky(vec3 d, float blur) {
  float up = clamp(d.y, -1.0, 1.0);
  // Polished tops mirror the zenith; at full strength that paints them blue.
  vec3 top = mix(uZenith, vec3(dot(uZenith, vec3(0.33))), step(0.001, blur) * 0.6);
  vec3 c = up > 0.0
    ? mix(uHorizon, top, 1.0 - pow(1.0 - up, mix(9.0, 2.0, blur)))
    : mix(uHorizon, uNadir, smoothstep(0.0, mix(0.55, 0.9, blur), -up));
  float s = max(dot(d, -uSun), 0.0);
  c += uSunColor * (0.10 * pow(s, 5.0) + 0.16 * pow(s, 48.0)) * (1.0 - 0.6 * blur);
  return c;
}
`

const BODY_VERTEX = `${HEAD}
layout(location = 0) in vec3 aCorner;
layout(location = 1) in vec3 aDir;
layout(location = 2) in vec4 i0;
layout(location = 3) in vec4 i1;
layout(location = 4) in vec4 i2;
layout(location = 5) in vec4 i3;
layout(location = 6) in vec4 i4;
uniform mat4 uViewProj;
uniform bool uShadowPass;
out vec3 vWorld, vNormal, vLocal, vLocalNormal;
flat out vec3 vHalf, vTint;
flat out vec4 vMaterial;
flat out vec4 vExtra;

vec3 turn(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }

/** How far a boulder or a leaf cloud bulges along d. */
float bulge(vec3 d, float seed, float paint) {
  vec3 p = d * (paint == 9.0 ? 4.6 : 2.1) + seed * 37.0;
  float n = sin(p.x * 1.3 + sin(p.y * 1.7)) * sin(p.y * 1.1 + 1.3 + sin(p.z * 1.9)) + sin(p.z * 1.5 + sin(p.x * 1.2));
  return 1.0 + n * (paint == 9.0 ? 0.045 : 0.085);
}

void main() {
  vec3 half3 = vec3(i1.w, i2.x, i2.y);
  vec4 q = vec4(i0.w, i1.xyz);
  float shape = i2.z, paint = floor(i4.w), seed = fract(i4.w);
  vec3 p, n;
  if (shape == ${SHAPE.BOX}.0 || shape == ${SHAPE.CYLINDER}.0) {
    // Turf slabs butt together, so a rounded edge would show as a crack in the lawn.
    float bevel = paint == 5.0 ? 0.0 : min(0.045, 0.3 * min(half3.x, min(half3.y, half3.z)));
    p = aCorner * (half3 - bevel) + aDir * bevel;
    if (shape == ${SHAPE.CYLINDER}.0) p.xz = aCorner.xz * (half3.xz - bevel) + aDir.xz * bevel;
    n = aDir;
    if (paint == 13.0) {
      float y = aCorner.y;
      p.xz *= 1.0 - 0.17 * y * y;
      n = normalize(n + vec3(0.0, abs(aDir.y) < 0.5 ? 0.24 * y : 0.0, 0.0));
    }
  } else if (shape == ${SHAPE.SPHERE}.0) {
    vec3 d = aDir;
    p = d * half3;
    n = normalize(d / half3);
    if (paint == 2.0 || paint == 9.0) {
      vec3 t = normalize(abs(d.y) < 0.9 ? cross(d, vec3(0, 1, 0)) : cross(d, vec3(1, 0, 0)));
      vec3 b = cross(d, t);
      vec3 dt = normalize(d + t * 0.03), db = normalize(d + b * 0.03);
      p = d * half3 * bulge(d, seed, paint);
      vec3 pt = dt * half3 * bulge(dt, seed, paint), pb = db * half3 * bulge(db, seed, paint);
      n = normalize(cross(pt - p, pb - p));
      if (dot(n, d) < 0.0) n = -n;
    }
  } else {
    p = aCorner * half3;
    n = shape == ${SHAPE.SHEET}.0 ? vec3(0, 1, 0) : normalize(aDir / max(half3, vec3(1e-4)));
  }
  vLocal = p;
  vLocalNormal = n;
  vWorld = i0.xyz + turn(q, p);
  vNormal = turn(q, n);
  vHalf = half3;
  vTint = pow(vec3(i2.w, i3.x, i3.y), vec3(2.2));
  vMaterial = vec4(i3.z, i3.w, i4.x, i4.y);
  vExtra = vec4(i4.z, paint, seed, shape);
  gl_Position = uViewProj * vec4(vWorld, 1.0);
  // Paper clouds cast nothing, and bare lights are not drawn at all.
  if (i4.y == ${ROLE_3D.LIGHT}.0 || (uShadowPass && paint == ${PAINT.CLOUD}.0)) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
}`

const SHADOW_FRAGMENT = `${HEAD}
void main() {}`

const BODY_FRAGMENT = `${HEAD}
in vec3 vWorld, vNormal, vLocal, vLocalNormal;
flat in vec3 vHalf, vTint;
flat in vec4 vMaterial;
flat in vec4 vExtra;
uniform vec3 uEye, uAmbientSky, uAmbientGround;
uniform float uTime, uLamp, uNeon, uFog, uFogStart, uTexel;
uniform mat4 uShadowMatrix;
uniform sampler2DShadow uShadowMap;
uniform vec4 uLightPos[8];
uniform vec3 uLightColor[8];
uniform int uLightCount;
out vec4 outColor;
${NOISE}${SKY}

const float PI = 3.14159265;
struct Surface { vec3 albedo; float rough, metal, height, coat, wrap, alpha; vec3 glow; };

/** 1 on a line of the given width at each integer of x, antialiased, fading out when too fine. */
float seam(float x, float width) {
  float w = fwidth(x);
  float d = abs(fract(x - 0.5) - 0.5);
  return (1.0 - smoothstep(width, width + w * 1.5, d)) * (1.0 - smoothstep(0.25, 0.7, w));
}
/** How much detail of this frequency the pixel can still hold. */
float detail(vec2 p) { return 1.0 - smoothstep(0.3, 1.1, length(fwidth(p))); }

vec3 neon(float seed) {
  return seed < 0.34 ? vec3(1.0, 0.13, 0.42) : seed < 0.67 ? vec3(0.08, 0.72, 1.0) : vec3(1.0, 0.5, 0.1);
}

void masonry(inout Surface s, vec2 uv, vec2 size, float seed) {
  vec2 g = uv / size;
  float row = floor(g.y);
  g.x += 0.5 * mod(row, 2.0) + seed;
  float id = hash(vec2(floor(g.x), row) + seed * 7.0);
  float joint = max(seam(g.x, 0.022 / size.x), seam(g.y, 0.022 / size.y));
  s.albedo *= mix(0.86, 1.12, id);
  s.albedo = mix(s.albedo, s.albedo * vec3(0.52, 0.46, 0.42), joint * 0.75);
  s.height -= joint * 0.012;
}

Surface dress(vec3 p, vec3 n) {
  float paint = vExtra.y, seed = vExtra.z, shape = vExtra.w, role = vMaterial.w;
  Surface s = Surface(vTint, vMaterial.x, vMaterial.y, 0.0, 0.0, 0.0, 1.0, vec3(0.0));
  vec3 a = abs(n);
  int axis = a.y > a.x && a.y > a.z ? 1 : a.x > a.z ? 0 : 2;
  vec2 uv = axis == 1 ? p.xz : axis == 0 ? p.zy : p.xy;
  vec2 hs = axis == 1 ? vHalf.xz : axis == 0 ? vHalf.zy : vHalf.xy;
  float glow = vMaterial.z;

  if (paint == 1.0) {                                                     // timber
    bool tall = hs.y > hs.x;
    vec2 g = tall ? uv.yx : uv;
    float broad = tall ? hs.x : hs.y;
    float board = broad > 0.3 ? floor(g.y / 0.24 + 0.5) : 0.0;
    vec2 q = g + vec2(seed * 31.0 + board * 7.3, seed * 11.0);
    float rings = fbm(vec2(q.x * 1.3, q.y * 15.0 + fbm(q * 1.7) * 3.0));
    float pores = noise(vec2(q.x * 9.0, q.y * 150.0)) * detail(vec2(q.x * 9.0, q.y * 150.0));
    s.albedo *= mix(0.66, 1.2, rings) * (1.0 - 0.13 * pores) * mix(0.9, 1.1, hash(vec2(board, seed)));
    s.height = rings * 0.004;
    if (broad > 0.3) {
      float gap = seam(g.y / 0.24 + 0.5, 0.03);
      s.albedo *= 1.0 - 0.6 * gap;
      s.height -= gap * 0.008;
    }
    s.rough += (rings - 0.5) * 0.16;
  } else if (paint == 12.0) {                                             // crate
    vec2 c = uv / hs;
    float edge = max(abs(c.x), abs(c.y));
    float rail = 0.72;
    bool frame = edge > rail;
    bool upright = abs(c.x) > abs(c.y);
    float brace = abs(c.x - c.y) * 0.7071;
    bool strut = !frame && brace < 0.15;
    vec2 g = frame ? (upright ? uv.yx : uv) : strut ? vec2(uv.x + uv.y, uv.x - uv.y) * 0.7071 : uv;
    vec2 q = g + vec2(seed * 23.0 + (frame ? 3.0 : strut ? 9.0 : floor(c.y * 2.1) * 5.0), seed * 5.0);
    float grain = fbm(vec2(q.x * 2.0, q.y * 22.0 + fbm(q * 2.5) * 2.5));
    s.albedo *= mix(0.7, 1.18, grain) * (frame ? 1.1 : strut ? 1.02 : 0.78);
    float gap = frame || strut ? 0.0 : seam(c.y * 2.1, 0.05);
    float ao = frame ? 0.0 : strut ? 0.0 : smoothstep(rail - 0.12, rail, edge) * 0.4 + smoothstep(0.24, 0.15, brace) * 0.35;
    s.albedo *= (1.0 - 0.65 * gap) * (1.0 - ao);
    s.height = (frame ? 0.02 : strut ? 0.014 : 0.0) + grain * 0.003 - gap * 0.01;
    vec2 nail = abs(abs(c) - vec2(0.86, frame && upright ? 0.86 : 0.86));
    float pin = 1.0 - smoothstep(0.035, 0.05, length(nail));
    s.albedo = mix(s.albedo, vec3(0.09, 0.07, 0.06), pin * 0.85);
    s.metal = mix(s.metal, 0.8, pin);
  } else if (paint == 13.0) {                                             // barrel
    float h = p.y / vHalf.y;
    if (a.y > 0.8) {
      float gap = seam(p.x / 0.11, 0.05);
      s.albedo = vec3(0.52, 0.33, 0.17) * mix(0.75, 1.15, fbm(vec2(p.z * 3.0, p.x * 30.0) + seed * 9.0)) * (1.0 - 0.6 * gap);
      s.albedo *= mix(1.0, 0.55, smoothstep(0.66, 0.74, length(p.xz) / vHalf.x));
      s.rough = 0.65;
    } else {
      float staves = atan(p.z, p.x) / (2.0 * PI) * 14.0;
      float gap = seam(staves, 0.035);
      float grain = fbm(vec2(p.y * 3.0 + floor(staves) * 5.0, staves * 6.0) + seed * 13.0);
      s.albedo *= mix(0.78, 1.14, grain) * (1.0 - 0.5 * gap);
      s.height = -gap * 0.006;
      float band = smoothstep(0.075, 0.06, abs(abs(h) - 0.56)) + smoothstep(0.065, 0.05, abs(abs(h) - 0.9));
      s.albedo = mix(s.albedo, vec3(0.78, 0.55, 0.26), band);
      s.metal = band;
      s.rough = mix(s.rough, 0.34, band);
      s.height += band * 0.012;
      s.coat = 0.35 * (1.0 - band);
    }
  } else if (paint == 2.0) {                                              // cut stone and boulders
    vec2 q = uv + seed * 17.0;
    float mottle = fbm(q * 2.2), grit = noise(q * 46.0) * detail(q * 46.0);
    s.albedo *= mix(0.78, 1.16, mottle) * (1.0 - 0.14 * grit);
    s.height = mottle * 0.012 + grit * 0.0016;
    if (shape == 0.0 && max(hs.x, hs.y) > 0.9 && min(hs.x, hs.y) > 0.1) masonry(s, axis == 1 ? vWorld.xz : uv, vec2(0.86, axis == 1 ? 0.86 : 0.31), 0.0);
    if (shape == 1.0) s.albedo = mix(s.albedo, vec3(0.17, 0.24, 0.07), smoothstep(0.55, 0.95, n.y + mottle * 0.5 - 0.2) * 0.55);
  } else if (paint == 15.0) {                                             // paving
    vec2 q = axis == 1 ? vWorld.xz : uv;
    float mottle = fbm(q * 1.9 + 3.0), grit = noise(q * 42.0) * detail(q * 42.0);
    s.albedo *= mix(0.84, 1.12, mottle) * (1.0 - 0.1 * grit);
    s.height = mottle * 0.008;
    masonry(s, q, axis == 1 ? vec2(0.94, 0.62) : vec2(0.7, 0.24), 0.0);
  } else if (paint == 3.0) {                                              // lacquer
    float wear = fbm(uv * 5.0 + seed * 19.0);
    s.albedo *= mix(0.9, 1.08, wear);
    s.rough += wear * 0.08;
    s.coat = 0.7;
  } else if (paint == 4.0) {                                              // roof tile
    float unitSize = clamp(min(vHalf.x, vHalf.z) * 0.17, 0.085, 0.21);
    bool alongX = shape == 5.0 && abs(p.x) / vHalf.x > abs(p.z) / vHalf.z;
    float across = shape == 3.0 ? p.z : alongX ? p.z : p.x;
    float down = shape == 5.0 ? (alongX ? abs(p.x) : abs(p.z)) : shape == 3.0 ? length(p.xy - vec2(0.0, vHalf.y)) : p.z;
    if (n.y > 0.12) {
      float c = across / unitSize, r = down / (unitSize * 1.45);
      float keep = detail(vec2(c, r));
      float column = sqrt(max(0.0, 1.0 - pow(2.0 * fract(c) - 1.0, 2.0)));
      float lap = fract(r);
      float id = hash(vec2(floor(c), floor(r)) + seed * 3.0);
      s.albedo *= mix(1.0, mix(0.72, 1.18, id) * mix(0.5, 1.08, column) * mix(1.12, 0.66, smoothstep(0.82, 1.0, lap)), keep);
      s.height = keep * (column * 0.022 + lap * 0.012);
      s.coat = 0.3;
    } else {
      s.albedo *= vec3(0.62, 0.5, 0.42);
    }
  } else if (paint == 5.0) {                                              // turf over soil
    vec2 q = vWorld.xz;
    if (axis == 1 && n.y > 0.0) {
      float broad = fbm(q * 0.55), clump = fbm(q * 3.4 + 7.0);
      vec2 w = q * 15.0;
      float weave = noise(vec2(w.x * 0.5 + noise(w) * 2.0, w.y * 1.8)) * detail(w);
      float blade = noise(q * vec2(62.0, 26.0)) * detail(q * 50.0);
      s.albedo = mix(s.albedo * vec3(0.72, 0.86, 0.62), s.albedo * vec3(1.24, 1.12, 0.9), broad * 0.55 + clump * 0.45);
      s.albedo *= mix(0.8, 1.16, weave) * mix(0.86, 1.1, blade);
      s.height = clump * 0.03 + weave * 0.012 + blade * 0.004;
      s.wrap = 0.25;
    } else {
      float depth = vHalf.y - p.y;
      float soil = fbm(vec2(uv.x * 2.5, uv.y * 7.0) + 3.0);
      vec3 earth = mix(vec3(0.2, 0.115, 0.06), vec3(0.34, 0.21, 0.115), soil);
      float fringe = 0.07 + 0.07 * noise(vec2(uv.x * 9.0, 1.0));
      s.albedo = mix(s.albedo * 0.85, earth, smoothstep(fringe, fringe + 0.02, depth));
      s.height = soil * 0.02;
    }
  } else if (paint == 6.0) {                                              // water
    vec2 q = vWorld.xz;
    s.height = (fbm(q * 1.6 + vec2(uTime * 0.12, uTime * 0.09)) + fbm(q * 2.7 - vec2(uTime * 0.16, uTime * 0.05))) * 0.034;
    float ripple = noise(q * 7.0 + uTime * 0.5);
    s.albedo *= 0.35 + 0.2 * ripple;
    s.alpha = 0.72;
    s.coat = 1.0;
  } else if (paint == 7.0) {                                              // plaster and shoji paper
    float mottle = fbm(uv * 1.5 + seed * 9.0), grit = noise(uv * 34.0) * detail(uv * 34.0);
    s.albedo *= mix(0.9, 1.05, mottle) * (1.0 - 0.05 * grit);
    s.height = grit * 0.0012 + mottle * 0.004;
  } else if (paint == 8.0) {                                              // brass, bronze, gold
    s.rough += (noise(uv * vec2(8.0, 90.0) + seed * 9.0) - 0.5) * 0.1 * detail(uv * 90.0);
    if (shape == 1.0 && (role == 1.0 || role == 4.0)) {
      vec3 d = p / vHalf;
      float ring = role == 1.0 ? min(abs(d.y), min(abs(d.x), abs(d.z))) : abs(d.y);
      float groove = 1.0 - smoothstep(0.045, 0.06, ring);
      float cap = role == 1.0 ? 1.0 - smoothstep(0.24, 0.26, length(d.xz)) : 0.0;
      s.height = -groove * 0.008;
      s.albedo = mix(s.albedo, role == 1.0 ? vec3(0.03, 0.27, 0.21) : s.albedo * 0.35, groove);
      s.metal = mix(s.metal, role == 1.0 ? 0.1 : 0.9, groove);
      s.albedo = mix(s.albedo, vec3(0.62, 0.06, 0.03), cap);
      s.metal = mix(s.metal, 0.0, cap);
      s.coat = 0.6 * max(groove, cap);
    }
  } else if (paint == 9.0) {                                              // foliage
    vec3 d = normalize(p / vHalf);
    vec2 q = vec2(atan(d.z, d.x) * 2.2, d.y * 3.2) * max(vHalf.x, 0.3) + seed * 13.0;
    float leaves = noise(q * 9.0) * 0.6 + noise(q * 19.0) * 0.4;
    float keep = detail(q * 16.0);
    s.albedo *= mix(1.0, mix(0.6, 1.35, leaves), keep) * mix(0.72, 1.12, d.y * 0.5 + 0.5);
    s.height = leaves * keep * 0.032;
    s.wrap = 0.45;
  } else if (paint == 10.0) {                                             // cut-paper cloud
    s.wrap = 0.7;
    s.glow = vTint * mix(uAmbientSky, uSunColor * 0.2, 0.4) * 0.35;
  } else if (paint == 11.0) {                                             // paper lantern
    float h = p.y / vHalf.y;
    bool boxy = shape == 0.0;
    float ribs = boxy ? max(smoothstep(0.76, 0.84, abs(uv.x / hs.x)), smoothstep(0.8, 0.88, abs(h))) : seam(h * 5.0, 0.06) * 0.55;
    vec3 lit = role == 12.0 ? mix(vTint, neon(seed), uNeon) : vTint;
    s.albedo = mix(lit, boxy ? vec3(0.12, 0.06, 0.03) : lit * 0.6, ribs);
    float core = boxy ? 1.0 : 0.55 + 0.6 * pow(max(dot(normalize(vNormal), normalize(uEye - vWorld)), 0.0), 1.4);
    float power = role == 12.0 ? uLamp : 0.9 + 0.35 * uLamp;
    s.glow = lit * glow * power * core * (1.0 - ribs * (boxy ? 0.95 : 0.5)) * (1.0 - 0.3 * h * h);
    return s;
  } else if (paint == 14.0) {                                             // raked sand
    vec2 q = vWorld.xz;
    float away = length(q);
    float drift = fbm(q * 0.32) * 1.5;
    float rake = mix(away * 3.0 + drift * 0.5, q.y * 3.0 + drift, smoothstep(9.5, 13.0, away));
    float keep = 1.0 - smoothstep(0.1, 0.42, fwidth(rake));
    float furrow = 0.5 + 0.5 * cos(rake * 2.0 * PI);
    float grit = noise(q * 38.0) * detail(q * 38.0);
    s.albedo *= mix(1.0, mix(0.87, 1.05, furrow), keep) * mix(0.93, 1.06, fbm(q * 0.6)) * (1.0 - 0.07 * grit);
    s.height = furrow * keep * 0.022 + grit * 0.001;
  }
  if (glow > 0.0) {
    vec3 lit = role == 12.0 ? mix(vTint, mix(vTint, neon(seed), 0.75), uNeon) : vTint;
    s.glow += lit * glow * (role == 12.0 ? uLamp : 1.0);
  }
  return s;
}

/** Tilts the normal down the slope of a height field, from screen derivatives. */
vec3 emboss(vec3 n, float height) {
  vec3 dx = dFdx(vWorld), dy = dFdy(vWorld);
  vec3 r1 = cross(dy, n), r2 = cross(n, dx);
  float det = dot(dx, r1);
  vec3 g = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
  return normalize(abs(det) * n - g + n * 1e-9);
}

float sunlight(vec3 n) {
  float slope = 1.0 - max(dot(n, -uSun), 0.0);
  vec4 c = uShadowMatrix * vec4(vWorld + n * uTexel * (1.0 + 2.2 * slope), 1.0);
  vec3 s = c.xyz * 0.5 + 0.5;
  vec2 edge = abs(c.xy);
  if (max(edge.x, edge.y) > 0.995 || s.z > 1.0) return 1.0;
  float bias = 0.00035 + 0.0011 * slope, lit = 0.0;
  for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
    lit += texture(uShadowMap, vec3(s.xy + vec2(x, y) * 1.15 / 2048.0, s.z - bias));
  }
  return mix(lit / 9.0, 1.0, smoothstep(0.86, 0.99, max(edge.x, edge.y)));
}

float ggx(float nh, float a2) { float d = nh * nh * (a2 - 1.0) + 1.0; return a2 / (PI * d * d); }

vec3 shine(vec3 n, vec3 v, vec3 l, vec3 f0, float rough) {
  vec3 h = normalize(v + l);
  float a = rough * rough, a2 = a * a;
  float nl = max(dot(n, l), 0.0), nv = max(dot(n, v), 1e-3), nh = max(dot(n, h), 0.0);
  float k = nl * sqrt(nv * nv * (1.0 - a2) + a2) + nv * sqrt(nl * nl * (1.0 - a2) + a2);
  vec3 f = f0 + (1.0 - f0) * pow(1.0 - max(dot(v, h), 0.0), 5.0);
  return f * ggx(nh, a2) * 0.5 / max(k, 1e-4) * nl;
}

/** Split-sum environment response (Karis' fit). */
vec3 envResponse(vec3 f0, float rough, float nv) {
  vec4 r = rough * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
  float a = min(r.x * r.x, exp2(-9.28 * nv)) * r.x + r.y;
  vec2 ab = vec2(-1.04, 1.04) * a + r.zw;
  return f0 * ab.x + ab.y;
}

void main() {
  Surface s = dress(vLocal, vLocalNormal);
  vec3 v = normalize(uEye - vWorld);
  vec3 smoothN = normalize(vNormal);
  vec3 n = emboss(smoothN, s.height);
  float rough = clamp(s.rough, 0.05, 1.0);
  // Curved metal shimmers when its highlight is thinner than a pixel; widen it instead.
  vec3 dn = fwidth(smoothN);
  rough = clamp(sqrt(rough * rough + min(dot(dn, dn) * 0.5, 0.12)), 0.05, 1.0);

  float nv = max(dot(n, v), 1e-3);
  vec3 f0 = mix(vec3(0.04), s.albedo, s.metal);
  vec3 diffuse = s.albedo * (1.0 - s.metal);

  float raw = dot(n, -uSun);
  float shade = sunlight(smoothN);
  float wrapped = max((raw + s.wrap) / (1.0 + s.wrap), 0.0);
  float lit = mix(max(raw, 0.0), wrapped * (raw > 0.0 ? 1.0 : 0.75), step(0.001, s.wrap)) * mix(shade, max(shade, 0.18), s.wrap);
  vec3 color = diffuse / PI * uSunColor * lit;
  color += shine(n, v, -uSun, f0, rough) * uSunColor * shade;

  float up = n.y * 0.5 + 0.5;
  vec3 ambient = mix(uAmbientGround, uAmbientSky, up * up * (3.0 - 2.0 * up));
  color += diffuse * ambient;

  vec3 r = reflect(-v, n);
  vec3 mirror = mix(sky(r, rough), ambient, rough * rough);
  // Reflections of the ground pick up its warmth instead of open sky.
  mirror = mix(mirror, uAmbientGround * 1.25, smoothstep(0.05, -0.35, r.y) * 0.85);
  float occlude = mix(0.55, 1.0, shade);
  color += mirror * envResponse(f0, rough, nv) * occlude;
  if (s.coat > 0.0) {
    float fr = 0.04 + 0.96 * pow(1.0 - nv, 5.0);
    color = mix(color, color * (1.0 - fr), s.coat) + s.coat * (sky(r, 0.1) * fr * occlude + shine(n, v, -uSun, vec3(0.04), 0.12) * uSunColor * shade);
    if (s.alpha < 1.0) s.alpha = mix(s.alpha, 0.98, fr);
  }
  // Rim: a breath of sky along silhouettes.
  color += diffuse * uAmbientSky * pow(1.0 - nv, 4.0) * 0.55 * up;

  for (int i = 0; i < uLightCount; i++) {
    vec3 to = uLightPos[i].xyz - vWorld;
    float d2 = dot(to, to), range = uLightPos[i].w;
    float fade = pow(clamp(1.0 - d2 * d2 / pow(range, 4.0), 0.0, 1.0), 2.0) / (d2 + 0.12);
    if (fade < 0.0005) continue;
    vec3 l = to / sqrt(d2);
    float facing = max((dot(n, l) + 0.15) / 1.15, 0.0);
    color += uLightColor[i] * fade * (diffuse / PI * facing + shine(n, v, l, f0, max(rough, 0.2)));
  }

  color += s.glow;
  float flash = vExtra.x;
  color = mix(color, color * 1.6 + vec3(1.0, 0.72, 0.38) * 0.55, flash * 0.6);

  float far = length(uEye - vWorld);
  float haze = 1.0 - exp(-uFog * max(far - uFogStart, 0.0));
  vec3 air = sky(normalize(vec3(-v.x, max(-v.y, 0.0) * 0.5 + 0.015, -v.z)), 0.6);
  outColor = vec4(mix(color, air, haze), mix(s.alpha, 1.0, haze));
}`

const SCREEN_VERTEX = `${HEAD}
out vec2 vUv;
void main() {
  vUv = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2);
  gl_Position = vec4(vUv * 2.0 - 1.0, 1.0, 1.0);
}`

const SKY_FRAGMENT = `${HEAD}
in vec2 vUv;
uniform mat4 uInverse;
uniform vec3 uEye;
uniform float uTime, uStars;
uniform vec3 uHills;
out vec4 outColor;
${NOISE}${SKY}
/** Height of a cut-paper ridge line around the horizon. */
float ridge(vec2 round, float scale, float seed) {
  vec2 p = round * scale + seed;
  return fbm(p) + 0.35 * noise(p * 2.6 + 4.0);
}
void main() {
  vec4 far = uInverse * vec4(vUv * 2.0 - 1.0, 1.0, 1.0);
  vec3 d = normalize(far.xyz / far.w - uEye);
  vec3 c = sky(d, 0.0);
  if (d.y > 0.0) {
    // Brushed clouds in two layers, like washes on a paper backdrop.
    vec2 p = d.xz / (d.y + 0.22);
    float drift = uTime * 0.006;
    float wash = fbm(vec2(p.x * 1.1 + drift, p.y * 2.3) + 4.0);
    float veil = fbm(vec2(p.x * 2.6 - drift * 1.6, p.y * 5.0) + 11.0);
    float cloud = smoothstep(0.5, 0.74, wash * 0.72 + veil * 0.28) * smoothstep(0.02, 0.22, d.y);
    vec3 light = mix(uHorizon * 1.08, vec3(1.0, 0.965, 0.9) * max(max(uHorizon.r, uHorizon.g), uHorizon.b) * 1.12, 0.65);
    c = mix(c, light, cloud * 0.62);
    vec2 g = p * 46.0;
    float star = step(0.986, hash(floor(g))) * smoothstep(0.32, 0.0, length(fract(g) - 0.5));
    c += star * uStars * (0.6 + 0.4 * sin(uTime * 2.0 + hash(floor(g) + 3.0) * 40.0)) * smoothstep(0.05, 0.3, d.y);
  }
  float s = dot(d, -uSun);
  c += uSunColor * smoothstep(0.9991, 0.9995, s) * 1.6;
  // Three layers of cut-paper hills, paler with distance, standing in mist.
  vec2 round = normalize(d.xz + 1e-6);
  for (int i = 0; i < 3; i++) {
    float k = float(i);
    float top = mix(0.105, 0.04, k * 0.5) * ridge(round, 2.1 + k * 1.3, 7.0 + k * 13.0) + 0.012;
    float inside = smoothstep(-0.0012, 0.0012, top - d.y);
    vec3 paper = mix(uHorizon, uHills, 0.34 + 0.27 * k);
    paper = mix(paper * 1.07, paper, smoothstep(0.0, 0.006, top - d.y));
    c = mix(c, mix(uHorizon, paper, smoothstep(-0.02, 0.05, d.y)), inside * step(0.0, d.y + 0.02));
  }
  outColor = vec4(c, 1.0);
}`

const PARTICLE_VERTEX = `${HEAD}
layout(location = 0) in vec4 aPlace;
layout(location = 1) in vec4 aColor;
uniform mat4 uViewProj;
uniform vec3 uRight, uUp;
out vec2 vAt;
out vec4 vColor;
void main() {
  vAt = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2.0 - 1.0;
  vColor = aColor;
  gl_Position = uViewProj * vec4(aPlace.xyz + (uRight * vAt.x + uUp * vAt.y) * aPlace.w, 1.0);
}`

const PARTICLE_FRAGMENT = `${HEAD}
in vec2 vAt;
in vec4 vColor;
uniform vec3 uDaylight;
out vec4 outColor;
void main() {
  float d = dot(vAt, vAt);
  if (d > 1.0) discard;
  // Colours above 1 are embers and keep their own light; the rest is dust lit by the day.
  float ember = smoothstep(1.0, 1.3, max(vColor.r, max(vColor.g, vColor.b)));
  vec3 c = vColor.rgb * mix(uDaylight * (0.8 + 0.3 * vAt.y), vec3(1.0), ember);
  float a = vColor.a * mix(pow(1.0 - d, 1.2), smoothstep(1.0, 0.35, d), ember);
  outColor = vec4(c * a, a);
}`

const OCCLUSION_FRAGMENT = `${HEAD}
in vec2 vUv;
uniform sampler2D uDepth;
uniform mat4 uUnproject;
uniform vec2 uSize;
uniform float uFocal;
out vec4 outColor;
vec3 place(vec2 uv) {
  vec4 p = uUnproject * vec4(vec3(uv, texture(uDepth, uv).r) * 2.0 - 1.0, 1.0);
  return p.xyz / p.w;
}
void main() {
  vec3 p = place(vUv);
  if (p.z < -70.0) { outColor = vec4(1.0, 1.0, 0.0, 1.0); return; }
  vec2 px = 1.0 / uSize;
  vec3 l = p - place(vUv - vec2(px.x, 0)), r = place(vUv + vec2(px.x, 0)) - p;
  vec3 b = p - place(vUv - vec2(0, px.y)), t = place(vUv + vec2(0, px.y)) - p;
  vec3 n = normalize(cross(abs(l.z) < abs(r.z) ? l : r, abs(b.z) < abs(t.z) ? b : t));
  float turn = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) * 6.2831853;
  float reach = 0.62, blocked = 0.0;
  for (int i = 0; i < 14; i++) {
    float k = (float(i) + 0.5) / 14.0, a = turn + float(i) * 2.399963;
    vec2 off = vec2(cos(a), sin(a)) * k * reach * uFocal / -p.z * vec2(uSize.y / uSize.x, 1.0) * 0.5;
    vec3 d = place(vUv + off) - p;
    float len = length(d);
    blocked += max(dot(n, d) / max(len, 1e-4) - 0.09, 0.0) * smoothstep(reach * 1.6, reach * 0.3, len);
  }
  float open = clamp(1.0 - blocked / 14.0 * 2.5, 0.0, 1.0);
  outColor = vec4(mix(open, 1.0, smoothstep(30.0, 60.0, -p.z)), -p.z / 80.0, 0.0, 1.0);
}`

const SMOOTH_FRAGMENT = `${HEAD}
in vec2 vUv;
uniform sampler2D uSource;
uniform vec2 uStep;
out vec4 outColor;
void main() {
  vec2 mid = texture(uSource, vUv).rg;
  float sum = mid.r, weight = 1.0;
  for (int i = -3; i <= 3; i++) {
    if (i == 0) continue;
    vec2 s = texture(uSource, vUv + uStep * float(i)).rg;
    float w = exp(-float(i * i) * 0.12) * max(0.0, 1.0 - abs(s.g - mid.g) * 260.0);
    sum += s.r * w;
    weight += w;
  }
  outColor = vec4(sum / weight, mid.g, 0.0, 1.0);
}`

const DOWN_FRAGMENT = `${HEAD}
in vec2 vUv;
uniform sampler2D uSource;
uniform vec2 uStep;
uniform bool uFirst;
out vec4 outColor;
vec3 take(vec2 at) {
  vec3 c = min(texture(uSource, at).rgb, vec3(24.0));
  if (!uFirst) return c;
  float peak = max(c.r, max(c.g, c.b));
  float knee = clamp(peak - 1.0, 0.0, 1.0);
  return c * max(knee * knee * 0.5, peak - 1.5) / max(peak, 1e-4);
}
void main() {
  vec3 c = take(vUv) * 0.25;
  c += (take(vUv + uStep) + take(vUv - uStep) + take(vUv + vec2(uStep.x, -uStep.y)) + take(vUv + vec2(-uStep.x, uStep.y))) * 0.1875;
  outColor = vec4(c, 1.0);
}`

const UP_FRAGMENT = `${HEAD}
in vec2 vUv;
uniform sampler2D uSource;
uniform vec2 uStep;
out vec4 outColor;
void main() {
  vec3 c = texture(uSource, vUv).rgb * 4.0;
  for (int i = 0; i < 4; i++) {
    vec2 side = i < 2 ? vec2(i == 0 ? -1.0 : 1.0, 0.0) : vec2(0.0, i == 2 ? -1.0 : 1.0);
    vec2 corner = vec2((i & 1) == 0 ? -1.0 : 1.0, i < 2 ? -1.0 : 1.0);
    c += texture(uSource, vUv + side * uStep).rgb * 2.0 + texture(uSource, vUv + corner * uStep).rgb;
  }
  outColor = vec4(c / 16.0, 1.0);
}`

const FINISH_FRAGMENT = `${HEAD}
in vec2 vUv;
uniform sampler2D uSource, uOcclusion, uBloom;
uniform vec2 uSize;
uniform float uExposure, uGlow, uShade;
uniform vec3 uShadeTint;
out vec4 outColor;
${NOISE}
/** ACES filmic, Stephen Hill's fit of the reference transform. */
vec3 aces(vec3 c) {
  c = mat3(0.59719, 0.07600, 0.02840, 0.35458, 0.90834, 0.13383, 0.04823, 0.01566, 0.83777) * c;
  c = (c * (c + 0.0245786) - 0.000090537) / (c * (0.983729 * c + 0.4329510) + 0.238081);
  return clamp(mat3(1.60475, -0.10208, -0.00327, -0.53108, 1.10813, -0.07276, -0.07367, -0.00605, 1.07602) * c, 0.0, 1.0);
}
void main() {
  vec3 c = texture(uSource, vUv).rgb;
  float open = mix(1.0, texture(uOcclusion, vUv).r, uShade);
  c *= mix(uShadeTint, vec3(1.0), open);
  c += texture(uBloom, vUv).rgb * uGlow;
  vec2 q = vUv - 0.5;
  c *= 1.0 - 0.24 * smoothstep(0.4, 1.0, length(q * vec2(uSize.x / uSize.y * 0.72, 1.0)));
  c = pow(aces(c * uExposure), vec3(1.0 / 2.2));
  // The filmic curve greys bright colours; paint wants them back.
  c = clamp(mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 1.28), 0.0, 1.0);
  // The tooth of kamishibai paper, then a dither against banding.
  vec2 px = gl_FragCoord.xy;
  c *= 1.0 + (noise(px * 0.55) + noise(px * vec2(0.18, 0.9)) - 1.0) * 0.018;
  c += (hash(px) - 0.5) / 255.0;
  outColor = vec4(c, 1.0);
}`

// ---------------------------------------------------------------------------------------------
// Light: what time of day it is

const MOODS = {
  day: {
    sun: null, sunColor: [6.6, 5.0, 3.05], zenith: [0.1, 0.56, 1.2], horizon: [2.1, 1.66, 1.08], nadir: [0.72, 1.12, 1.2], hills: [0.2, 0.52, 0.5],
    ambientSky: [0.4, 0.53, 0.72], ambientGround: [0.44, 0.3, 0.19], fog: 0.0085, fogStart: 18, lamp: 0.75, lights: 0.12,
    neon: 0, exposure: 1.06, glow: 0.4, stars: 0, shadeTint: [0.3, 0.2, 0.17],
  },
  dusk: {
    sun: [-0.8, -0.3, -0.36], sunColor: [3.9, 1.75, 0.8], zenith: [0.13, 0.15, 0.34], horizon: [0.92, 0.42, 0.26], nadir: [0.3, 0.2, 0.3], hills: [0.2, 0.1, 0.25],
    ambientSky: [0.27, 0.26, 0.44], ambientGround: [0.27, 0.15, 0.14], fog: 0.014, fogStart: 15, lamp: 2.5, lights: 2.6,
    neon: 0, exposure: 0.95, glow: 0.85, stars: 0.5, shadeTint: [0.2, 0.12, 0.2],
  },
  neon: {
    sun: [-0.42, -0.74, -0.5], sunColor: [0.36, 0.5, 1.15], zenith: [0.015, 0.02, 0.075], horizon: [0.24, 0.07, 0.3], nadir: [0.04, 0.02, 0.09], hills: [0.015, 0.02, 0.07],
    ambientSky: [0.075, 0.1, 0.25], ambientGround: [0.11, 0.04, 0.13], fog: 0.015, fogStart: 15, lamp: 3.6, lights: 5.2,
    neon: 1, exposure: 1.15, glow: 1.15, stars: 1.6, shadeTint: [0.12, 0.1, 0.22],
  },
}

function blendMood(from, to, t) {
  const out = {}
  for (const key of Object.keys(to)) {
    out[key] = Array.isArray(to[key]) ? to[key].map((v, i) => mix(from[key][i], v, t)) : mix(from[key], to[key], t)
  }
  return out
}

// ---------------------------------------------------------------------------------------------
// Renderer

const SHADOW_SIZE = 2048
const FIELD_OF_VIEW = 0.6
const MAX_LIGHTS = 8

class Renderer3D {
  constructor(canvas) {
    this.canvas = canvas
    const gl = canvas.getContext("webgl2", { alpha: false, antialias: false, depth: false, powerPreference: "high-performance" })
    if (!gl) throw new Error("Myaku 3D needs WebGL2, which this browser does not offer")
    this.gl = gl
    this.time = 0
    this.mood = null
    this.build()
  }

  /** Makes every GPU object. Runs again after a lost context comes back. */
  build() {
    const { gl } = this
    this.float = gl.getExtension("EXT_color_buffer_float") || gl.getExtension("EXT_color_buffer_half_float")
    gl.getExtension("OES_texture_float_linear")
    const format = this.float ? gl.RGBA16F : gl.RGBA8
    this.samples = Math.min(4, gl.getInternalformatParameter(gl.RENDERBUFFER, format, gl.SAMPLES)?.[0] ?? 0)
    this.colorFormat = format
    this.programs = {
      body: this.program(BODY_VERTEX, BODY_FRAGMENT), shadow: this.program(BODY_VERTEX, SHADOW_FRAGMENT),
      sky: this.program(SCREEN_VERTEX, SKY_FRAGMENT), particle: this.program(PARTICLE_VERTEX, PARTICLE_FRAGMENT),
      occlusion: this.program(SCREEN_VERTEX, OCCLUSION_FRAGMENT), smooth: this.program(SCREEN_VERTEX, SMOOTH_FRAGMENT),
      down: this.program(SCREEN_VERTEX, DOWN_FRAGMENT), up: this.program(SCREEN_VERTEX, UP_FRAGMENT),
      finish: this.program(SCREEN_VERTEX, FINISH_FRAGMENT),
    }
    this.instances = gl.createBuffer()
    this.packed = new Float32Array(0)
    this.meshes = [boxMesh(), sphereMesh(), cylinderMesh(), prismMesh(), sheetMesh(), hipMesh()].map((m) => this.uploadMesh(m))
    this.motes = gl.createBuffer()
    this.moteArray = gl.createVertexArray()
    gl.bindVertexArray(this.moteArray)
    gl.bindBuffer(gl.ARRAY_BUFFER, this.motes)
    for (const slot of [0, 1]) {
      gl.enableVertexAttribArray(slot)
      gl.vertexAttribPointer(slot, 4, gl.FLOAT, false, PARTICLE_STRIDE * 4, slot * 16)
      gl.vertexAttribDivisor(slot, 1)
    }
    this.empty = gl.createVertexArray()
    this.shadowMap = this.texture(SHADOW_SIZE, SHADOW_SIZE, gl.DEPTH_COMPONENT24, gl.LINEAR)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_COMPARE_FUNC, gl.LEQUAL)
    this.shadowBuffer = this.target(null, this.shadowMap)
    this.size = null
  }

  program(vertex, fragment) {
    const { gl } = this
    const program = gl.createProgram()
    for (const [kind, source] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
      const shader = gl.createShader(kind)
      gl.shaderSource(shader, source)
      gl.compileShader(shader)
      gl.attachShader(program, shader)
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS) && !gl.isContextLost()) {
        throw new Error(`Myaku shader: ${gl.getShaderInfoLog(shader)}`)
      }
      gl.deleteShader(shader)
    }
    gl.linkProgram(program)
    if (!gl.getProgramParameter(program, gl.LINK_STATUS) && !gl.isContextLost()) {
      throw new Error(`Myaku program: ${gl.getProgramInfoLog(program)}`)
    }
    const at = {}
    for (let i = 0; i < (gl.getProgramParameter(program, gl.ACTIVE_UNIFORMS) ?? 0); i++) {
      const name = gl.getActiveUniform(program, i).name.replace("[0]", "")
      at[name] = gl.getUniformLocation(program, name)
    }
    return { program, at }
  }

  uploadMesh({ vertices, indices }) {
    const { gl } = this
    const array = gl.createVertexArray()
    gl.bindVertexArray(array)
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer())
    gl.bufferData(gl.ARRAY_BUFFER, vertices, gl.STATIC_DRAW)
    for (const slot of [0, 1]) {
      gl.enableVertexAttribArray(slot)
      gl.vertexAttribPointer(slot, 3, gl.FLOAT, false, 24, slot * 12)
    }
    gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, gl.createBuffer())
    gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, indices, gl.STATIC_DRAW)
    for (let slot = 2; slot < 7; slot++) {
      gl.enableVertexAttribArray(slot)
      gl.vertexAttribDivisor(slot, 1)
    }
    return { array, indices: indices.length, first: 0, count: 0 }
  }

  texture(w, h, format, filter) {
    const { gl } = this
    const texture = gl.createTexture()
    gl.bindTexture(gl.TEXTURE_2D, texture)
    gl.texStorage2D(gl.TEXTURE_2D, 1, format, w, h)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, filter)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, filter)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE)
    return texture
  }

  target(color, depth) {
    const { gl } = this
    const buffer = gl.createFramebuffer()
    gl.bindFramebuffer(gl.FRAMEBUFFER, buffer)
    if (color) gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, color, 0)
    else gl.drawBuffers([gl.NONE])
    if (depth) gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, depth, 0)
    return buffer
  }

  /** Screen-sized targets, remade when the canvas changes size. */
  resize(w, h) {
    const { gl } = this
    if (this.size && this.size.w === w && this.size.h === h) return
    if (this.size) this.freeTargets()
    const layer = (lw, lh, format, filter = gl.LINEAR) => {
      const texture = this.texture(lw, lh, format, filter)
      return { texture, buffer: this.target(texture, null), w: lw, h: lh }
    }
    this.depth = this.texture(w, h, gl.DEPTH_COMPONENT24, gl.NEAREST)
    const color = this.texture(w, h, this.colorFormat, gl.LINEAR)
    this.scene = { texture: color, buffer: this.target(color, this.depth), w, h }
    this.multi = null
    if (this.samples > 1) {
      const buffer = gl.createFramebuffer()
      const [colors, depths] = [gl.createRenderbuffer(), gl.createRenderbuffer()]
      gl.bindFramebuffer(gl.FRAMEBUFFER, buffer)
      gl.bindRenderbuffer(gl.RENDERBUFFER, colors)
      gl.renderbufferStorageMultisample(gl.RENDERBUFFER, this.samples, this.colorFormat, w, h)
      gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.RENDERBUFFER, colors)
      gl.bindRenderbuffer(gl.RENDERBUFFER, depths)
      gl.renderbufferStorageMultisample(gl.RENDERBUFFER, this.samples, gl.DEPTH_COMPONENT24, w, h)
      gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, depths)
      this.multi = { buffer, colors, depths }
    }
    const [hw, hh] = [Math.max(1, w >> 1), Math.max(1, h >> 1)]
    this.occlusion = [layer(hw, hh, gl.RGBA8), layer(hw, hh, gl.RGBA8)]
    this.bloom = []
    for (let i = 1; i <= 5; i++) this.bloom.push(layer(Math.max(1, w >> i), Math.max(1, h >> i), this.colorFormat))
    this.size = { w, h }
  }

  freeTargets() {
    const { gl } = this
    for (const layer of [this.scene, ...this.occlusion, ...this.bloom]) {
      gl.deleteTexture(layer.texture)
      gl.deleteFramebuffer(layer.buffer)
    }
    gl.deleteTexture(this.depth)
    if (this.multi) {
      gl.deleteFramebuffer(this.multi.buffer)
      gl.deleteRenderbuffer(this.multi.colors)
      gl.deleteRenderbuffer(this.multi.depths)
    }
  }

  /** Groups rows by mesh into one instance buffer. */
  loadBodies({ count, data }) {
    const { gl } = this
    if (this.packed.length < data.length) this.packed = new Float32Array(data.length * 2)
    for (const mesh of this.meshes) mesh.count = 0
    for (let i = 0; i < count; i++) this.meshes[data[i * BODY_STRIDE + 10]].count += 1
    let first = 0
    for (const mesh of this.meshes) {
      mesh.first = first
      mesh.next = first
      first += mesh.count
    }
    for (let i = 0; i < count; i++) {
      const at = i * BODY_STRIDE
      const mesh = this.meshes[data[at + 10]]
      this.packed.set(data.subarray(at, at + BODY_STRIDE), mesh.next * BODY_STRIDE)
      mesh.next += 1
    }
    gl.bindBuffer(gl.ARRAY_BUFFER, this.instances)
    gl.bufferData(gl.ARRAY_BUFFER, this.packed.subarray(0, count * BODY_STRIDE), gl.DYNAMIC_DRAW)
    for (const mesh of this.meshes) {
      gl.bindVertexArray(mesh.array)
      for (let slot = 0; slot < 5; slot++) {
        gl.vertexAttribPointer(slot + 2, 4, gl.FLOAT, false, BODY_STRIDE * 4, mesh.first * BODY_STRIDE * 4 + slot * 16)
      }
    }
  }

  drawBodies(shapes) {
    const { gl } = this
    for (const shape of shapes) {
      const mesh = this.meshes[shape]
      if (mesh.count === 0) continue
      gl.bindVertexArray(mesh.array)
      gl.drawElementsInstanced(gl.TRIANGLES, mesh.indices, gl.UNSIGNED_SHORT, 0, mesh.count)
    }
  }

  /** The lanterns that matter most from here, as point lights. */
  pickLights({ count, data }, focus, mood) {
    const found = []
    for (let i = 0; i < count; i++) {
      const at = i * BODY_STRIDE
      const role = data[at + 17]
      if (data[at + 16] <= 0 || (role !== ROLE_3D.LAMP && role !== ROLE_3D.LANTERN && role !== ROLE_3D.LIGHT)) continue
      const bare = role === ROLE_3D.LIGHT
      const power = data[at + 16] * (role === ROLE_3D.LAMP ? mood.lights : Math.max(mood.lights, bare ? 1 : 0.9))
      const seed = data[at + 19] % 1
      const neon = seed < 0.34 ? [1, 0.13, 0.42] : seed < 0.67 ? [0.08, 0.72, 1] : [1, 0.5, 0.1]
      const tinted = role === ROLE_3D.LAMP ? mood.neon : 0
      const color = [0, 1, 2].map((k) => mix(data[at + 11 + k] ** 2.2, neon[k], tinted) * power)
      const away = Math.hypot(data[at] - focus[0], data[at + 1] - focus[1], data[at + 2] - focus[2])
      found.push({ at: [data[at], data[at + 1], data[at + 2], bare ? data[at + 7] : 4.6], color, weight: power / (6 + away) })
    }
    return found.sort((a, b) => b.weight - a.weight).slice(0, MAX_LIGHTS)
  }

  use(name) {
    this.gl.useProgram(this.programs[name].program)
    return this.programs[name].at
  }

  bind(slot, texture, at) {
    const { gl } = this
    gl.activeTexture(gl.TEXTURE0 + slot)
    gl.bindTexture(gl.TEXTURE_2D, texture)
    gl.uniform1i(at, slot)
  }

  screen(layer) {
    const { gl } = this
    gl.bindFramebuffer(gl.FRAMEBUFFER, layer?.buffer ?? null)
    gl.viewport(0, 0, layer?.w ?? this.size.w, layer?.h ?? this.size.h)
    gl.bindVertexArray(this.empty)
    gl.drawArrays(gl.TRIANGLES, 0, 3)
  }

  setSky(at, mood) {
    const { gl } = this
    gl.uniform3fv(at.uSun, mood.sun)
    gl.uniform3fv(at.uSunColor, mood.sunColor)
    gl.uniform3fv(at.uZenith, mood.zenith)
    gl.uniform3fv(at.uHorizon, mood.horizon)
    gl.uniform3fv(at.uNadir, mood.nadir)
  }

  /** Draws one frame. `camera` has `eye`, `target` and `roll`; `lighting` names a mood. */
  frame({ hud, bodies, particles }, camera, lighting, dt) {
    const { gl, canvas } = this
    if (gl.isContextLost()) return
    this.time += dt
    const day = unit([hud.sun_x, hud.sun_y, hud.sun_z])
    const wanted = { ...MOODS[lighting], sun: unit(MOODS[lighting].sun ?? day) }
    this.mood = this.mood ? blendMood(this.mood, wanted, ease(3.2, dt)) : wanted
    this.mood.sun = unit(this.mood.sun)
    const mood = this.mood

    this.resize(Math.max(1, canvas.width), Math.max(1, canvas.height))
    const { w, h } = this.size
    const projection = perspective(FIELD_OF_VIEW, w / h, 0.3, 260)
    const roll = camera.roll ?? 0
    const view = lookAt(camera.eye, camera.target, [Math.sin(roll), Math.cos(roll), 0])
    const viewProj = multiply(projection, view)
    this.inverse = invert(viewProj)

    this.loadBodies(bodies)
    const lights = this.pickLights(bodies, camera.target, mood)
    const reach = hud.shadow_radius
    const middle = [hud.shadow_x, hud.shadow_y, hud.shadow_z]
    const lamp = middle.map((v, i) => v - mood.sun[i] * reach * 2)
    const shadow = multiply(orthographic(reach, 0.1, reach * 4), lookAt(lamp, middle, [0, 1, 0]))

    // Depth from the sun.
    gl.disable(gl.BLEND)
    gl.enable(gl.DEPTH_TEST)
    gl.depthMask(true)
    gl.enable(gl.CULL_FACE)
    gl.bindFramebuffer(gl.FRAMEBUFFER, this.shadowBuffer)
    gl.viewport(0, 0, SHADOW_SIZE, SHADOW_SIZE)
    gl.clear(gl.DEPTH_BUFFER_BIT)
    gl.enable(gl.POLYGON_OFFSET_FILL)
    gl.polygonOffset(1.6, 2)
    let at = this.use("shadow")
    gl.uniformMatrix4fv(at.uViewProj, false, shadow)
    gl.uniform1i(at.uShadowPass, 1)
    this.drawBodies([SHAPE.BOX, SHAPE.SPHERE, SHAPE.CYLINDER, SHAPE.PRISM, SHAPE.HIP])
    gl.disable(gl.POLYGON_OFFSET_FILL)

    // The scene, in linear HDR.
    gl.bindFramebuffer(gl.FRAMEBUFFER, (this.multi ?? this.scene).buffer)
    gl.viewport(0, 0, w, h)
    gl.clear(gl.DEPTH_BUFFER_BIT)
    gl.depthMask(false)
    gl.disable(gl.DEPTH_TEST)
    at = this.use("sky")
    this.setSky(at, mood)
    gl.uniformMatrix4fv(at.uInverse, false, this.inverse)
    gl.uniform3fv(at.uEye, camera.eye)
    gl.uniform1f(at.uTime, this.time)
    gl.uniform1f(at.uStars, mood.stars)
    gl.uniform3fv(at.uHills, mood.hills)
    gl.bindVertexArray(this.empty)
    gl.drawArrays(gl.TRIANGLES, 0, 3)

    gl.enable(gl.DEPTH_TEST)
    gl.depthMask(true)
    at = this.use("body")
    this.setSky(at, mood)
    gl.uniformMatrix4fv(at.uViewProj, false, viewProj)
    gl.uniformMatrix4fv(at.uShadowMatrix, false, shadow)
    gl.uniform1i(at.uShadowPass, 0)
    gl.uniform3fv(at.uEye, camera.eye)
    gl.uniform3fv(at.uAmbientSky, mood.ambientSky)
    gl.uniform3fv(at.uAmbientGround, mood.ambientGround)
    gl.uniform1f(at.uTime, this.time % 3600)
    gl.uniform1f(at.uLamp, mood.lamp)
    gl.uniform1f(at.uNeon, mood.neon)
    gl.uniform1f(at.uFog, mood.fog)
    gl.uniform1f(at.uFogStart, Math.max(mood.fogStart, Math.hypot(...sub(camera.eye, camera.target)) * 1.05))
    gl.uniform1f(at.uTexel, (reach * 2) / SHADOW_SIZE)
    gl.uniform1i(at.uLightCount, lights.length)
    if (lights.length > 0) {
      gl.uniform4fv(at.uLightPos, lights.flatMap((l) => l.at))
      gl.uniform3fv(at.uLightColor, lights.flatMap((l) => l.color))
    }
    this.bind(0, this.shadowMap, at.uShadowMap)
    this.drawBodies([SHAPE.BOX, SHAPE.SPHERE, SHAPE.CYLINDER, SHAPE.PRISM, SHAPE.HIP])
    gl.enable(gl.BLEND)
    gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ONE, gl.ONE)
    this.drawBodies([SHAPE.SHEET])

    gl.depthMask(false)
    if (particles.count > 0) {
      gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
      at = this.use("particle")
      gl.uniformMatrix4fv(at.uViewProj, false, viewProj)
      gl.uniform3f(at.uRight, view[0], view[4], view[8])
      gl.uniform3f(at.uUp, view[1], view[5], view[9])
      gl.uniform3fv(at.uDaylight, mood.ambientSky.map((v, i) => v * 0.8 + mood.sunColor[i] * 0.16))
      gl.bindBuffer(gl.ARRAY_BUFFER, this.motes)
      gl.bufferData(gl.ARRAY_BUFFER, particles.data, gl.DYNAMIC_DRAW)
      gl.bindVertexArray(this.moteArray)
      gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, particles.count)
    }
    gl.disable(gl.BLEND)
    gl.disable(gl.CULL_FACE)
    gl.disable(gl.DEPTH_TEST)
    if (this.multi) {
      gl.bindFramebuffer(gl.READ_FRAMEBUFFER, this.multi.buffer)
      gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, this.scene.buffer)
      gl.blitFramebuffer(0, 0, w, h, 0, 0, w, h, gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT, gl.NEAREST)
    }
    this.finish(projection, mood)
  }

  /** Contact shade, bloom, then film. */
  finish(projection, mood) {
    const { gl } = this
    const { w, h } = this.size
    const [shade, spare] = this.occlusion
    let at = this.use("occlusion")
    this.bind(0, this.depth, at.uDepth)
    gl.uniformMatrix4fv(at.uUnproject, false, invert(projection))
    gl.uniform2f(at.uSize, shade.w, shade.h)
    gl.uniform1f(at.uFocal, projection[5])
    this.screen(shade)
    at = this.use("smooth")
    this.bind(0, shade.texture, at.uSource)
    gl.uniform2f(at.uStep, 1 / shade.w, 0)
    this.screen(spare)
    this.bind(0, spare.texture, at.uSource)
    gl.uniform2f(at.uStep, 0, 1 / shade.h)
    this.screen(shade)

    at = this.use("down")
    let from = this.scene
    this.bloom.forEach((layer, i) => {
      this.bind(0, from.texture, at.uSource)
      gl.uniform2f(at.uStep, 1 / from.w, 1 / from.h)
      gl.uniform1i(at.uFirst, i === 0 ? 1 : 0)
      this.screen(layer)
      from = layer
    })
    at = this.use("up")
    gl.enable(gl.BLEND)
    gl.blendFunc(gl.ONE, gl.ONE)
    for (let i = this.bloom.length - 1; i > 0; i--) {
      const layer = this.bloom[i]
      this.bind(0, layer.texture, at.uSource)
      gl.uniform2f(at.uStep, 1 / layer.w, 1 / layer.h)
      this.screen(this.bloom[i - 1])
    }
    gl.disable(gl.BLEND)

    at = this.use("finish")
    this.bind(0, this.scene.texture, at.uSource)
    this.bind(1, shade.texture, at.uOcclusion)
    this.bind(2, this.bloom[0].texture, at.uBloom)
    gl.uniform2f(at.uSize, w, h)
    gl.uniform1f(at.uExposure, mood.exposure)
    gl.uniform1f(at.uGlow, mood.glow * 0.3)
    gl.uniform1f(at.uShade, 0.9)
    gl.uniform3fv(at.uShadeTint, mood.shadeTint)
    this.screen(null)
    gl.activeTexture(gl.TEXTURE0)
  }

  /** The world ray under a canvas point, `u` and `v` in 0..1 from the top left. */
  ray(u, v) {
    if (!this.inverse) return NO_RAY
    const x = u * 2 - 1
    const y = 1 - v * 2
    const near = unproject(this.inverse, x, y, -1)
    return [...near, ...unit(sub(unproject(this.inverse, x, y, 1), near))]
  }

  /** Frees what is large. The context itself stays, so the same canvas can host a new player. */
  destroy() {
    const { gl } = this
    if (this.size) this.freeTargets()
    this.size = null
    gl.deleteFramebuffer(this.shadowBuffer)
    gl.deleteTexture(this.shadowMap)
    gl.deleteBuffer(this.instances)
    gl.deleteBuffer(this.motes)
    for (const { program } of Object.values(this.programs)) gl.deleteProgram(program)
  }
}

// ---------------------------------------------------------------------------------------------
// Camera: orbits a point, or trails the marble

const ZOOM = { min: 0.45, max: 1.9 }

class OrbitCamera {
  constructor() {
    this.ready = false
    this.zoom = 1
    this.sinceDrag = 99
    this.time = 0
  }

  /** Takes the game's own framing, at once. */
  frameUp(hud) {
    this.yaw = this.steeringYaw = this.goalYaw = this.homeYaw = hud.cam_yaw
    this.pitch = this.goalPitch = hud.cam_pitch
    this.target = [hud.cam_x, hud.cam_y, hud.cam_z]
    this.zoom = this.goalZoom = 1
    this.sinceDrag = 99
    this.last = null
    this.ready = true
  }

  drag(dx, dy) {
    this.goalYaw -= dx
    this.goalPitch = clamp(this.goalPitch + dy, 0.03, 1.45)
    this.sinceDrag = 0
  }

  zoomBy(factor) {
    this.goalZoom = clamp(this.goalZoom * factor, ZOOM.min, ZOOM.max)
  }

  update(hud, dt, { sway, aspect, calm }) {
    this.time += dt
    const goal = [hud.cam_x, hud.cam_y, hud.cam_z]
    if (!hud.follow && sway && !calm) {
      this.goalYaw = this.homeYaw + Math.sin(this.time * 0.17) * 0.62
    }
    this.yaw = mix(this.yaw, this.goalYaw, ease(14, dt))
    this.pitch = mix(this.pitch, this.goalPitch, ease(14, dt))
    this.zoom = mix(this.zoom, this.goalZoom, ease(12, dt))
    // A respawn cuts straight to the marble instead of flying there.
    const jump = Math.hypot(...sub(goal, this.target)) > 6
    this.target = jump ? goal : this.target.map((v, i) => mix(v, goal[i], ease(hud.follow ? 9 : 6, dt)))
    const distance = hud.cam_distance * this.zoom * clamp(1.45 / aspect, 1, 2.1)
    const c = Math.cos(this.pitch)
    const shake = calm ? 0 : 1
    const right = [Math.cos(this.yaw), 0, -Math.sin(this.yaw)]
    const target = this.target.map((v, i) => v + (right[i] * hud.shake_x + (i === 1 ? hud.shake_y : 0)) * shake)
    const eye = [
      target[0] + Math.sin(this.yaw) * c * distance, target[1] + Math.sin(this.pitch) * distance,
      target[2] + Math.cos(this.yaw) * c * distance,
    ]
    if (hud.game_id !== 1) eye[1] = Math.max(eye[1], 0.25)
    this.view = { eye, target, roll: hud.shake_roll * shake }
    return this.view
  }

  /** Only tick snapshots steer the marble. The display smooths its own yaw toward the same goal. */
  trail(hud, dt) {
    this.sinceDrag += dt
    if (this.last && this.sinceDrag > 1.6) {
      const vx = (hud.cam_x - this.last.cam_x) / dt
      const vz = (hud.cam_z - this.last.cam_z) / dt
      const speed = Math.hypot(vx, vz)
      if (speed > 0.8 && speed < 20) {
        const off = ((Math.atan2(-vx, -vz) - this.goalYaw + Math.PI * 3) % TAU + TAU) % TAU - Math.PI
        // Rolling toward the camera is a retreat, not a turn.
        if (Math.abs(off) < 2.2) this.goalYaw += off * ease(clamp(speed * 0.35, 0, 1.3), dt)
      }
    }
    this.last = hud
    this.steeringYaw = mix(this.steeringYaw, this.goalYaw, ease(14, dt))
  }
}

// ---------------------------------------------------------------------------------------------
// Sound

/** Plays cues synthesized once by the engine. Silent until `unlock` runs inside a user gesture. */
class Speaker {
  constructor() {
    this.context = null
    this.buffers = []
    this.muted = false
    this.volume = 0.5
    this.lastPlayed = new Array(SFX_3D.COUNT).fill(-1)
  }

  unlock(engine) {
    const Context = globalThis.AudioContext ?? globalThis.webkitAudioContext
    if (!Context || !engine || this.muted) return
    if (!this.context) {
      this.context = new Context()
      this.gain = this.context.createGain()
      const limiter = this.context.createDynamicsCompressor()
      limiter.threshold.value = -9
      limiter.ratio.value = 9
      this.gain.connect(limiter).connect(this.context.destination)
      for (let kind = 0; kind < SFX_3D.COUNT; kind++) {
        const pcm = engine.synth(kind, this.context.sampleRate)
        const buffer = this.context.createBuffer(1, pcm.length, this.context.sampleRate)
        buffer.copyToChannel(pcm, 0)
        this.buffers.push(buffer)
      }
    }
    if (this.context.state === "suspended") this.context.resume()
  }

  play(mask) {
    if (!this.context || this.muted || mask === 0 || this.context.state !== "running") return
    const now = this.context.currentTime
    this.gain.gain.value = this.volume
    for (let kind = 0; kind < SFX_3D.COUNT; kind++) {
      const knock = kind === SFX_3D.WOOD || kind === SFX_3D.STONE
      if (!(mask & (1 << kind)) || now - this.lastPlayed[kind] < (knock ? 0.055 : 0.04)) continue
      this.lastPlayed[kind] = now
      const source = this.context.createBufferSource()
      source.buffer = this.buffers[kind]
      // Tunes stay in key; knocks vary so a collapse sounds like many blocks.
      source.playbackRate.value = knock ? 0.8 + Math.random() * 0.45 : 1
      const level = this.context.createGain()
      level.gain.value = knock ? 0.45 + Math.random() * 0.35 : 0.9
      source.connect(level).connect(this.gain)
      source.start()
    }
  }

  close() {
    this.context?.close()
    this.context = null
    this.buffers = []
  }
}

// ---------------------------------------------------------------------------------------------
// Player

const MOVE_KEYS = {
  ArrowLeft: BUTTON_3D.LEFT, KeyA: BUTTON_3D.LEFT, ArrowRight: BUTTON_3D.RIGHT, KeyD: BUTTON_3D.RIGHT,
  ArrowUp: BUTTON_3D.UP, KeyW: BUTTON_3D.UP, ArrowDown: BUTTON_3D.DOWN, KeyS: BUTTON_3D.DOWN,
}
const ACTION_KEYS = [
  { Space: ACTION.PRIMARY, KeyR: ACTION.RESET, KeyF: ACTION.TOGGLE_FRICTION, KeyG: ACTION.AGENT_SWEEP },
  { KeyR: ACTION.RESET },
  {
    Space: ACTION.PRIMARY, KeyR: ACTION.RESET, KeyE: ACTION.CYCLE_KIND, KeyL: ACTION.CYCLE_LIGHTING,
    Digit1: ACTION.CRATE, Digit2: ACTION.BARREL, Digit3: ACTION.SPHERE,
  },
  { Space: ACTION.PRIMARY, KeyR: ACTION.RESET },
]
const LIGHTING_ACTIONS = { day: ACTION.DAY, dusk: ACTION.DUSK, neon: ACTION.NEON }
const TAP_PIXELS = 6
const DRAG_RADIANS = 0.0075

const isTyping = (target) => target instanceof Element && target.closest("input,textarea,select,[contenteditable]") !== null

/**
 * Runs Myaku 3D on `canvas` and returns a player at once; `player.ready` settles when it is live.
 *
 * Options (all optional):
 *   wasmUrl        URL, ArrayBuffer or WebAssembly.Module. Default "myaku_web3d.wasm".
 *   gameId         0 tower, 1 marble, 2 courtyard. Default 0. Ignored when `sceneJson` is set.
 *   sceneJson      Scene3D JSON, as text or an object.
 *   seed           Same seed and inputs, same game. Default 1.
 *   lighting       "day", "dusk" or "neon". Default "day".
 *   autoAudio      Unlock sound on the first key or tap. Default true.
 *   attractMode    Play itself, silently, with a drifting camera, until someone starts. Default false.
 *   wakeOnInput    In attract mode, a click, tap or game key hands over a fresh game. Default true.
 *   keyboard       true listens for keys on the whole page, false never, "auto" (default) while the
 *                  pointer is over the canvas, it has focus, or it was the last thing pressed.
 *   pointer        Drag to orbit, click to act, wheel or pinch to zoom. Default true. In attract
 *                  mode the wheel keeps scrolling the page.
 *   autoStart      Drive itself with requestAnimationFrame. Default true. Set false and call
 *                  `player.frame(seconds)` from another render loop.
 *   autoResize     Match the canvas's CSS size. Default true.
 *   maxPixelRatio  Cap on device pixel ratio when resizing. Default 2.
 *   adaptive       Lower the resolution when frames run slow. Default true.
 *   onHudUpdate    Called with the HUD object when anything a HUD would show changes.
 *   onFrame        Called after every drawn frame.
 *   onAttractChange  Called with true or false when attract mode starts or ends.
 *   onError        Called with load and runtime errors. Default console.error.
 */
export function createMyakuWeb3DPlayer(canvas, options = {}) {
  return new MyakuWeb3DPlayer(canvas, options)
}

function definedOptions(options) {
  const out = {}
  if (!options) return out
  for (const [key, value] of Object.entries(options)) {
    if (value !== undefined) out[key] = value
  }
  return out
}

export class MyakuWeb3DPlayer {
  constructor(canvas, options) {
    const given = definedOptions(options)
    this.canvas = canvas
    this.options = {
      wasmUrl: "myaku_web3d.wasm", gameId: 0, sceneJson: null, seed: 1, lighting: LIGHTING.DAY,
      autoAudio: true, attractMode: false, wakeOnInput: true, keyboard: "auto", pointer: true,
      autoStart: true, autoResize: true, maxPixelRatio: 2, adaptive: true,
      onHudUpdate: null, onFrame: null, onAttractChange: null, onError: (error) => console.error(error),
      ...given,
    }
    this.speaker = new Speaker()
    this.camera = new OrbitCamera()
    this.engine = null
    this.hud = null
    this.running = false
    this.attract = this.options.attractMode
    // What the page asked for; a game may drift from it, and each load comes back to it.
    this.askedLighting = checkLighting(this.options.lighting)
    this.lighting = this.askedLighting
    this.actions = []
    this.keys = 0
    this.virtual = { buttons: 0, moveX: 0, moveY: 0 }
    this.pointers = new Map()
    this.hover = null
    this.engaged = false
    this.scale = 1
    this.slow = 0
    this.source = this.options.sceneJson != null ? { scene: this.options.sceneJson } : { gameId: this.options.gameId }
    this.accumulatorMs = 0
    this.recoveries = 0
    this.cleanup = []
    const still = globalThis.matchMedia?.("(prefers-reduced-motion: reduce)")
    this.calm = still?.matches ?? false
    if (still) this.on(still, "change", () => { this.calm = still.matches })
    this.tickFrame = (now) => this.loop(now)
    this.ready = this.start()
    // The caller hears about failures through onError even if it never awaits `ready`.
    this.ready.catch((error) => this.options.onError(error))
  }

  async start() {
    try {
      this.renderer = new Renderer3D(this.canvas)
      this.listen()
      const engine = await loadMyaku3DEngine(this.options.wasmUrl)
      if (this.destroyed) return this
      this.engine = engine
      this.load()
      if (this.options.autoStart) this.play()
      else this.frame(0)
      return this
    } catch (error) {
      this.destroy()
      this.renderer = null
      throw error
    }
  }

  // --- Loading -------------------------------------------------------------------------------

  load() {
    if (this.source.scene != null) this.engine.loadScene(this.source.scene)
    else this.engine.loadGame(this.source.gameId, this.options.seed)
    this.hud = this.engine.hud()
    this.accumulatorMs = 0
    this.actions = []
    this.lighting = this.askedLighting
    this.camera.frameUp(this.hud)
    if (this.hud.lighting && this.hud.lighting !== this.lighting) this.act(LIGHTING_ACTIONS[this.lighting])
    this.dressCanvas()
    this.notify(this.options.onHudUpdate, this.hud)
  }

  notify(callback, value) {
    if (!callback) return
    try {
      callback(value)
    } catch (error) {
      this.options.onError(error)
    }
  }

  /** Switches game. Throws on an unknown id and keeps the current one. */
  loadGame(gameId) {
    this.swap({ gameId })
  }

  /** Switches to a Scene3D, as JSON text or an object. Throws if Myaku rejects it. */
  loadScene(scene) {
    this.swap({ scene })
  }

  swap(source) {
    const before = this.source
    this.source = source
    if (!this.engine) return
    try {
      this.load()
    } catch (error) {
      this.source = before
      throw error
    }
  }

  restart() {
    if (this.engine) this.load()
  }

  /** Lets the game play itself, or hands a person a fresh one. */
  setAttractMode(on) {
    if (this.attract === on) return
    this.attract = on
    this.restart()
    this.dressCanvas()
    this.options.onAttractChange?.(on)
  }

  /** "day", "dusk" or "neon". The courtyard keeps it in its own state; other games only look it. */
  setLighting(mode) {
    this.lighting = this.askedLighting = checkLighting(mode)
    if (this.hud?.lighting) this.act(LIGHTING_ACTIONS[this.lighting])
  }

  // --- Running -------------------------------------------------------------------------------

  play() {
    if (this.running || this.destroyed) return
    this.running = true
    this.lastTime = null
    this.accumulatorMs = 0
    this.request = requestAnimationFrame(this.tickFrame)
  }

  pause() {
    this.running = false
    if (this.request != null) cancelAnimationFrame(this.request)
    this.request = null
  }

  loop(now) {
    if (!this.running) return
    this.request = requestAnimationFrame(this.tickFrame)
    const rawMs = this.lastTime === null ? 0 : now - this.lastTime
    this.lastTime = now
    const clampedMs = Number.isFinite(rawMs) ? clamp(rawMs, 0, MAX_FRAME_DELTA_MS) : 0
    this.adapt(rawMs / 1000)
    this.frame(clampedMs / 1000)
  }

  /** Trades pixels for frames after a second and a half of slow ones. Hitches do not count. */
  adapt(dt) {
    if (!this.options.adaptive || dt <= 0 || dt > 0.25) return
    this.slow = dt > 0.024 ? this.slow + dt : Math.max(0, this.slow - dt * 2)
    if (this.slow > 1.5 && this.scale > 0.5) {
      this.scale = Math.max(0.5, this.scale * 0.8)
      this.slow = 0
    }
  }

  /** Advances and draws one frame. Call it yourself when `autoStart` is false. */
  frame(dt) {
    if (!this.engine || this.destroyed) return
    if (this.options.autoResize) this.resize()
    try {
      this.advance(dt)
    } catch (error) {
      this.recover(error)
    }
  }

  advance(dt) {
    const { engine, canvas, renderer, camera } = this
    const frameMs = Number.isFinite(dt) ? clamp(dt * 1000, 0, MAX_FRAME_DELTA_MS) : 0
    const clampedDt = frameMs / 1000
    const rate = this.hud.tick_rate
    const tickRate = Number.isInteger(rate) && rate >= 30 && rate <= 240 ? rate : FIXED_TICK_HZ
    const fixedTickMs = 1000 / tickRate
    const fixedTickDt = 1 / tickRate
    this.accumulatorMs += frameMs
    let steps = 0
    let cues = 0
    let hud = this.hud
    while (this.accumulatorMs + FIXED_TICK_EPS_MS >= fixedTickMs) {
      this.accumulatorMs -= fixedTickMs
      const buttons = this.attract ? BUTTON_3D.AUTOPILOT : this.keys | this.virtual.buttons
      const held = { moveX: this.virtual.moveX, moveY: this.virtual.moveY, buttons, yaw: camera.steeringYaw }
      engine.setInput(held)
      for (const { action, ray } of this.actions) engine.setInput({ ...held, action, ray })
      this.actions = []
      cues |= engine.step(fixedTickDt)
      if (hud.follow) {
        hud = engine.hud()
        camera.trail(hud, fixedTickDt)
      }
      steps += 1
    }
    if (steps > 0) {
      if (!this.attract) this.speaker.play(cues)
      if (!hud.follow) hud = engine.hud()
      const changed = hudChanged(this.hud, hud)
      this.hud = hud
      if (hud.lighting) this.lighting = hud.lighting
      if (changed) this.notify(this.options.onHudUpdate, hud)
    }
    const alpha = clamp(this.accumulatorMs / fixedTickMs, 0, 1)
    engine.setAlpha?.(alpha)
    let renderHud = this.hud
    let bodies
    let particles
    try {
      if (this.hud.follow) renderHud = engine.hud()
      // Read particles last: growing the memory would detach an earlier view.
      bodies = engine.bodies()
      particles = engine.particles()
    } finally {
      engine.setAlpha?.(-1)
    }
    if (!renderHud.follow) this.steerCamera(clampedDt)
    const view = camera.update(renderHud, clampedDt, { sway: this.attract, aspect: canvas.width / canvas.height, calm: this.calm })
    renderer.frame({ hud: renderHud, bodies, particles }, view, this.lighting, clampedDt)
    this.notify(this.options.onFrame, this)
  }

  /** Where nothing rolls, the movement keys turn the camera. */
  steerCamera(dt) {
    if (this.attract) return
    const x = axis(this.keys | this.virtual.buttons, BUTTON_3D.LEFT, BUTTON_3D.RIGHT) + this.virtual.moveX
    const y = axis(this.keys | this.virtual.buttons, BUTTON_3D.DOWN, BUTTON_3D.UP) + this.virtual.moveY
    if (x !== 0 || y !== 0) this.camera.drag(-x * 1.6 * dt, y * 0.9 * dt)
  }

  /** A trap poisons the instance, so carry on in a new one. Gives up if that keeps happening. */
  recover(error) {
    this.options.onError(error)
    this.recoveries += 1
    this.engine = null
    if (this.recoveries > 3) {
      this.pause()
      return
    }
    this.ready = loadMyaku3DEngine(this.options.wasmUrl).then((engine) => {
      if (this.destroyed) return this
      this.engine = engine
      this.load()
      return this
    })
    this.ready.catch((cause) => this.options.onError(cause))
  }

  resize() {
    const { canvas } = this
    if (!canvas.clientWidth || !canvas.clientHeight) return
    const ratio = Math.min(globalThis.devicePixelRatio || 1, this.options.maxPixelRatio) * this.scale
    const w = Math.max(1, Math.round(canvas.clientWidth * ratio))
    const h = Math.max(1, Math.round(canvas.clientHeight * ratio))
    if (canvas.width !== w || canvas.height !== h) {
      canvas.width = w
      canvas.height = h
    }
  }

  // --- Input ---------------------------------------------------------------------------------

  /**
   * Does one thing: `ACTION.X` or its name, such as "agent_sweep". `ACTION.PRIMARY` aims at
   * `{ u, v }` (0..1 from the canvas's top left), or at the pointer, or at the middle.
   */
  triggerAction(action, { u, v } = {}) {
    const code = typeof action === "string" ? ACTION[action.toUpperCase()] : action
    if (!Number.isInteger(code) || code < 0) throw new Error(`Myaku has no action "${action}"`)
    this.wake()
    const aim = u === undefined ? this.hover ?? { u: 0.5, v: 0.52 } : { u, v }
    this.act(code, code === ACTION.PRIMARY ? this.renderer.ray(aim.u, aim.v) : NO_RAY)
  }

  act(action, ray = NO_RAY) {
    this.actions.push({ action, ray })
  }

  /**
   * Holds controls from outside the keyboard: touch buttons, a stick, a gamepad. Fields:
   * `left right up down` (booleans), `moveX moveY` (-1..1, up positive). Each call replaces the
   * whole state, so call it with `{}` to let go.
   */
  setVirtualInput(input = {}) {
    const bits = [["left", 1], ["right", 2], ["up", 4], ["down", 8]]
    const buttons = bits.reduce((mask, [name, bit]) => (input[name] ? mask | bit : mask), 0)
    const moveX = clamp(Number(input.moveX) || 0, -1, 1)
    const moveY = clamp(Number(input.moveY) || 0, -1, 1)
    if (buttons || moveX || moveY) this.wake()
    this.virtual = { buttons, moveX, moveY }
  }

  /** Someone is here: end attract mode and unlock sound. */
  wake() {
    if (this.attract && this.options.wakeOnInput) this.setAttractMode(false)
    if (this.options.autoAudio) this.speaker.unlock(this.engine)
  }

  on(target, type, handler, options) {
    target.addEventListener(type, handler, options)
    this.cleanup.push(() => target.removeEventListener(type, handler, options))
  }

  /** Attract mode leaves swipes to the page; a game keeps them. */
  dressCanvas() {
    if (!this.canvas.style || !this.options.pointer) return
    this.canvas.style.touchAction = this.attract ? "pan-y" : "none"
    this.canvas.style.cursor = this.attract ? "pointer" : this.hud?.game_id === 1 ? "grab" : "crosshair"
  }

  hearsKeys() {
    const { keyboard } = this.options
    if (keyboard !== "auto") return keyboard
    return this.engaged || this.hover !== null || document.activeElement === this.canvas
  }

  listen() {
    if (this.options.keyboard && typeof window !== "undefined") {
      this.on(window, "keydown", (event) => this.keyDown(event))
      this.on(window, "keyup", (event) => { this.keys &= ~(MOVE_KEYS[event.code] ?? 0) })
      this.on(window, "blur", () => {
        this.keys = 0
        this.pointers.clear()
      })
      this.on(window, "pointerdown", (event) => { this.engaged = event.target === this.canvas }, true)
    }
    this.on(this.canvas, "webglcontextlost", (event) => event.preventDefault())
    this.on(this.canvas, "webglcontextrestored", () => {
      if (!this.destroyed) this.renderer.build()
    })
    if (this.options.pointer) this.listenPointer()
  }

  keyDown(event) {
    if (!this.hud || event.metaKey || event.ctrlKey || event.altKey || isTyping(event.target) || !this.hearsKeys()) return
    // A focused button keeps its own Space.
    if (event.code === "Space" && event.target instanceof Element && event.target.closest("button,a,[role=button]")) return
    const move = MOVE_KEYS[event.code]
    const action = ACTION_KEYS[this.hud.game_id][event.code]
    if (!move && !action) return
    event.preventDefault()
    if (event.repeat) return
    if (move) {
      this.wake()
      this.keys |= move
    } else {
      this.triggerAction(action)
    }
  }

  place(event) {
    const box = this.canvas.getBoundingClientRect()
    return { u: (event.clientX - box.left) / box.width, v: (event.clientY - box.top) / box.height, x: event.clientX, y: event.clientY }
  }

  listenPointer() {
    const { canvas } = this
    this.on(canvas, "pointerdown", (event) => {
      if (event.button !== 0 && event.pointerType === "mouse") return
      const at = this.place(event)
      canvas.setPointerCapture(event.pointerId)
      this.pointers.set(event.pointerId, { ...at, startX: at.x, startY: at.y, dragged: this.pointers.size > 0 })
      if (this.pointers.size > 1) for (const p of this.pointers.values()) p.dragged = true
    })
    this.on(canvas, "pointermove", (event) => {
      const at = this.place(event)
      if (event.pointerType === "mouse") this.hover = at
      const held = this.pointers.get(event.pointerId)
      if (!held) return
      const [dx, dy] = [at.x - held.x, at.y - held.y]
      if (!held.dragged && Math.hypot(at.x - held.startX, at.y - held.startY) >= TAP_PIXELS) held.dragged = true
      const spread = this.spread()
      Object.assign(held, at)
      if (!held.dragged) return
      this.wake()
      if (this.pointers.size === 1) this.camera.drag(dx * DRAG_RADIANS, dy * DRAG_RADIANS)
      else if (spread > 0) this.camera.zoomBy(spread / Math.max(this.spread(), 1))
    })
    this.on(canvas, "pointerup", (event) => {
      const held = this.pointers.get(event.pointerId)
      this.pointers.delete(event.pointerId)
      if (!held || held.dragged) return
      const { u, v } = this.place(event)
      if (this.hud?.game_id === 1) this.wake()
      else if (this.hud) this.triggerAction(ACTION.PRIMARY, { u, v })
    })
    this.on(canvas, "pointercancel", (event) => this.pointers.delete(event.pointerId))
    this.on(canvas, "pointerleave", () => { this.hover = null })
    this.on(canvas, "wheel", (event) => {
      if (this.attract) return
      event.preventDefault()
      this.camera.zoomBy(Math.exp(clamp(event.deltaY, -120, 120) * (event.ctrlKey ? 0.008 : 0.0016)))
    }, { passive: false })
  }

  /** Pixels between the first two fingers. */
  spread() {
    const [a, b] = this.pointers.values()
    return b ? Math.hypot(a.x - b.x, a.y - b.y) : 0
  }

  // --- Sound and teardown --------------------------------------------------------------------

  /** Turns sound on. Must run inside a user gesture the first time. */
  enableAudio() {
    this.speaker.unlock(this.engine)
  }

  setMuted(muted) {
    this.speaker.muted = muted
  }

  detachListeners() {
    this.cleanup.forEach((undo) => undo())
    this.cleanup = []
  }

  destroy() {
    if (this.destroyed) return
    this.destroyed = true
    this.pause()
    this.detachListeners()
    this.speaker.close()
    this.renderer?.destroy()
    this.engine = null
  }
}

function checkLighting(mode) {
  if (!(mode in MOODS)) throw new Error(`Myaku has no lighting "${mode}"; try day, dusk or neon`)
  return mode
}

const axis = (buttons, minus, plus) => (buttons & plus ? 1 : 0) - (buttons & minus ? 1 : 0)

const HUD_WATCHED = [
  "game_id", "title", "score", "status", "shots", "toppled", "friction_mode", "friction", "sweep_summary", "sweeping",
  "peak_impulse", "collected", "completed", "falls", "spawn_kind", "lighting", "dynamic_count", "bodies",
]

/** The run clock and speed tick every frame, so they count as changed ten times a second. */
function hudChanged(before, after) {
  return HUD_WATCHED.some((key) => before[key] !== after[key]) || (after.elapsed_s !== undefined && after.tick % 6 === 0)
}
