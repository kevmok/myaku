// Myaku Web Player: runs `myaku_web.wasm` on any canvas. No dependencies, no build step.
//
//   import { createMyakuWebPlayer } from "./myaku-web-player.mjs"
//   const player = createMyakuWebPlayer(canvas, { wasmUrl: "myaku_web.wasm", gameId: 0 })
//
// The simulation, scoring and sound synthesis all happen in Blood. This file draws snapshots,
// plays PCM, and forwards input.

export const GAMES = [
  { id: 0, slug: "pulse-pinball", title: "PULSE PINBALL" },
  { id: 1, slug: "shrine-runner", title: "SHRINE RUNNER" },
  { id: 2, slug: "gravity-breaker", title: "GRAVITY BREAKER" },
]
export const SCENE_GAME_ID = 3

export const BUTTON = { LEFT: 1, RIGHT: 2, UP: 4, DOWN: 8, A: 16, B: 32, RESET: 64 }

export const SFX = {
  BUMPER: 0, FLIPPER: 1, LAUNCH: 2, JUMP: 3, COLLECT: 4, SHATTER: 5, COMBO: 6, FAIL: 7, WAVE: 8, COUNT: 9,
}

// Mirrors the ROLE_* constants in apps/web/stage.blood.
export const ROLE = {
  DECOR: 0, HERO: 1, WALL: 2, BUMPER: 3, SLING: 4, FLIPPER: 5, PLUNGER: 6, ROLLOVER: 7, GATE: 8,
  PLATFORM: 10, LANTERN: 11, WISP: 12,
  CRATE: 21, GLASS: 22, CORE: 23, PENDULUM: 24, SPRING: 25, LAUNCHER: 26, SHARD: 27,
  SCENE: 30, SELECTED: 31,
}

export const BODY_STRIDE = 16
export const PARTICLE_STRIDE = 8
export const FIXED_TICK_HZ = 60
export const FIXED_TICK_MS = 1000 / FIXED_TICK_HZ
export const MAX_FRAME_DELTA_MS = 100

const FIXED_TICK_EPS_MS = 1e-6
const HUD_BYTES = 4096
const SFX_SECONDS = 1.2
const LOAD_ERRORS = {
  [-1]: "unknown arcade game",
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
export async function loadMyakuEngine(source) {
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
  return new MyakuEngine(wasm)
}

export class MyakuEngine {
  constructor(wasm) {
    this.wasm = wasm
    this.bodyRoom = 256
    this.bodyPtr = this.alloc(this.bodyRoom * BODY_STRIDE * 4)
    this.particleRoom = 640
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

  loadArcade(gameId, seed = 1) {
    this.check(this.wasm.myaku_web_load_arcade(gameId >>> 0, seed >>> 0))
  }

  /** Takes Scene2D JSON as text or as an already parsed object. */
  loadScene(scene) {
    const bytes = new TextEncoder().encode(typeof scene === "string" ? scene : JSON.stringify(scene))
    const ptr = this.alloc(Math.max(bytes.length, 1))
    new Uint8Array(this.wasm.memory.buffer, ptr, bytes.length).set(bytes)
    const code = this.wasm.myaku_web_load_scene_json(ptr, bytes.length)
    this.wasm.blood_free(ptr, Math.max(bytes.length, 1))
    this.check(code)
  }

  check(code) {
    if (code === 0) return
    const length = this.wasm.myaku_web_last_error(this.hudPtr, HUD_BYTES)
    const detail = this.decoder.decode(new Uint8Array(this.wasm.memory.buffer, this.hudPtr, length))
    throw new Error(`Myaku: ${detail || LOAD_ERRORS[code] || `load failed (${code})`}`)
  }

  setInput({ moveX = 0, moveY = 0, buttons = 0, pointerX = 0, pointerY = 0, pointerDown = false } = {}) {
    this.wasm.myaku_web_set_input(moveX, moveY, buttons, pointerX, pointerY, pointerDown ? 1 : 0)
  }

  /** Advances `dt` seconds and returns the sound cue bitmask. */
  step(dt) {
    return this.wasm.myaku_web_step(dt) >>> 0
  }

  /** Overrides snapshot interpolation (0..1); negative or non-finite restores the tick clock. */
  setAlpha(alpha) {
    this.wasm.myaku_web_set_alpha?.(alpha)
  }

  bodies() {
    let count = this.wasm.myaku_web_copy_bodies(this.bodyPtr, this.bodyRoom * BODY_STRIDE)
    while (count === this.bodyRoom) {
      this.wasm.blood_free(this.bodyPtr, this.bodyRoom * BODY_STRIDE * 4)
      this.bodyRoom *= 2
      this.bodyPtr = this.alloc(this.bodyRoom * BODY_STRIDE * 4)
      count = this.wasm.myaku_web_copy_bodies(this.bodyPtr, this.bodyRoom * BODY_STRIDE)
    }
    return { count, data: this.floats(this.bodyPtr, count * BODY_STRIDE) }
  }

  particles() {
    const count = this.wasm.myaku_web_copy_particles(this.particlePtr, this.particleRoom * PARTICLE_STRIDE)
    return { count, data: this.floats(this.particlePtr, count * PARTICLE_STRIDE) }
  }

  hud() {
    const length = this.wasm.myaku_web_get_hud_json(this.hudPtr, HUD_BYTES)
    if (length === 0) throw new Error("Myaku returned no HUD")
    return JSON.parse(this.decoder.decode(new Uint8Array(this.wasm.memory.buffer, this.hudPtr, length)))
  }

  /** One sound cue as mono PCM, copied out of WebAssembly memory. */
  synth(kind, sampleRate = 48000) {
    const room = Math.ceil(SFX_SECONDS * sampleRate)
    const ptr = this.alloc(room * 4)
    const count = this.wasm.myaku_web_synth_sfx(kind, sampleRate, ptr, room)
    const pcm = this.floats(ptr, count).slice()
    this.wasm.blood_free(ptr, room * 4)
    return pcm
  }
}

// ---------------------------------------------------------------------------------------------
// Autopilot: plays from the same snapshots a person sees

const NO_INPUT = Object.freeze({ moveX: 0, moveY: 0, buttons: 0, pointerX: 0, pointerY: 0, pointerDown: false })

/** A function from one snapshot to one input. It keeps its own memory, so make one per game. */
export function createAutopilot(gameId) {
  if (gameId === 0) return pinballPilot()
  if (gameId === 1) return runnerPilot()
  if (gameId === 2) return breakerPilot()
  return scenePilot()
}

function findBody(bodies, role) {
  for (let i = 0; i < bodies.count; i++) {
    const at = i * BODY_STRIDE
    if (bodies.data[at + 13] === role) return at
  }
  return -1
}

function eachBody(bodies, role, visit) {
  for (let i = 0; i < bodies.count; i++) {
    const at = i * BODY_STRIDE
    if (bodies.data[at + 13] === role) visit(at)
  }
}

/** Presses `button` once the game has been over for a moment. */
function retryAfter(frames, button) {
  let waited = 0
  return (hud) => {
    waited = hud.game_over ? waited + 1 : 0
    return waited > frames && waited % 20 < 4 ? button : 0
  }
}

function pinballPilot() {
  const retry = retryAfter(110, BUTTON.A)
  let last = null
  let charge = 0
  const flips = { left: 0, right: 0 }
  return ({ hud, bodies }) => {
    if (hud.game_over) return { ...NO_INPUT, buttons: retry(hud) }
    const at = findBody(bodies, ROLE.HERO)
    if (at < 0) return NO_INPUT
    const x = bodies.data[at + 1]
    const y = bodies.data[at + 2]
    const vy = last ? y - last.y : 0
    last = { y }
    let buttons = 0
    if (x > 4.36 && y < -4.6) {
      charge += 1
      if (charge > 24 && charge < 72) buttons |= BUTTON.A
      if (charge > 130) charge = 0
      return { ...NO_INPUT, buttons }
    }
    charge = 0
    const reach = Math.abs(x) < 2.05 && vy < 0.01 && y > -5.9
    // Swing just before the ball meets the resting flipper.
    const surface = -5.15 - Math.max(0, 1.98 - Math.abs(x)) * 0.5 + 0.38
    if (reach && y + vy * 2 < surface) flips[x < 0 ? "left" : "right"] = 13
    if (Math.abs(x) < 0.35 && reach && y < -5.0) flips.left = flips.right = 13
    if (flips.left > 0) buttons |= BUTTON.LEFT
    if (flips.right > 0) buttons |= BUTTON.RIGHT
    flips.left = Math.max(0, flips.left - 1)
    flips.right = Math.max(0, flips.right - 1)
    return { ...NO_INPUT, buttons }
  }
}

function runnerPilot() {
  const retry = retryAfter(120, BUTTON.A)
  let goal = null
  let patience = 0
  let hold = 0
  let off = 2
  let last = null
  /** Ledge being jumped to, or -1 to go straight for the lantern. Fixed while airborne. */
  let plan = -1

  const ledges = (bodies) => {
    const list = []
    eachBody(bodies, ROLE.PLATFORM, (at) => {
      const d = bodies.data
      list.push({ left: d[at + 1] - d[at + 4], right: d[at + 1] + d[at + 4], top: d[at + 2] + d[at + 5], thin: d[at + 5] < 0.4 })
    })
    return list
  }
  const under = (list, x, y) => {
    let best = -1
    list.forEach((p, i) => {
      if (x > p.left - 0.35 && x < p.right + 0.35 && p.top <= y && (best < 0 || p.top > list[best].top)) best = i
    })
    return best
  }
  const gap = (a, b) => Math.max(0, b.left - a.right, a.left - b.right)
  // How far a full-speed jump carries before it sinks back to a ledge `rise` higher.
  const carry = (rise) => 6.8 * (0.48 + Math.sqrt(Math.max(0, 2.9 - rise) / 19)) - 0.8
  const reachable = (a, b) => b.top - a.top < 2.85 && gap(a, b) < carry(b.top - a.top)
  /** First ledge on the shortest hop path from `from` to `to`. */
  const route = (list, from, to) => {
    const seen = new Map([[from, -1]])
    const queue = [from]
    while (queue.length > 0) {
      const at = queue.shift()
      if (at === to) {
        let step = to
        while (seen.get(step) !== from && seen.get(step) !== -1) step = seen.get(step)
        return step
      }
      list.forEach((p, i) => {
        if (!seen.has(i) && reachable(list[at], p)) {
          seen.set(i, at)
          queue.push(i)
        }
      })
    }
    return -1
  }

  return ({ hud, bodies }) => {
    if (hud.game_over) return { ...NO_INPUT, buttons: retry(hud) }
    const at = findBody(bodies, ROLE.HERO)
    if (at < 0) return NO_INPUT
    const d = bodies.data
    const x = d[at + 1]
    const y = d[at + 2]
    const feet = y - d[at + 5]
    const vy = last ? y - last.y : 0
    const vx = last ? x - last.x : 0
    last = { x, y }

    const lanterns = []
    eachBody(bodies, ROLE.LANTERN, (l) => lanterns.push({ x: d[l + 1], y: d[l + 2] }))
    if (lanterns.length === 0) return NO_INPUT
    const alive = goal && lanterns.some((l) => l.x === goal.x && l.y === goal.y)
    patience -= 1
    if (!alive || patience <= 0) {
      const ranked = lanterns.sort((a, b) => Math.hypot(a.x - x, (a.y - y) * 1.6) - Math.hypot(b.x - x, (b.y - y) * 1.6))
      goal = patience <= 0 && alive ? ranked[Math.min(ranked.length - 1, 1 + (hud.tick % 3))] : ranked[0]
      patience = 420
    }

    const list = ledges(bodies)
    const here = under(list, x, feet + 0.25)
    const grounded = here >= 0 && Math.abs(feet - list[here].top) < 0.08 && Math.abs(vy) < 0.05
    let buttons = 0
    if (grounded) {
      const there = under(list, goal.x, goal.y)
      plan = there === here || there < 0 ? -1 : route(list, here, there)
      if (plan === -1 && there >= 0 && there !== here) patience = 0
    }
    let aimX = goal.x
    if (plan < 0) {
      if (grounded && Math.abs(goal.x - x) < 0.5 && goal.y - y > 0.6) hold ||= 22
    } else {
      const to = list[plan]
      const inside = x > to.left - 0.4 && x < to.right + 0.4
      // Steer for a spot just inside the near edge, so long ledges don't cost a long run.
      aimX = Math.min(Math.max(x, to.left + 0.45), to.right - 0.45)
      if (grounded) {
        const from = list[here]
        const rising = to.top > from.top + 0.3
        if (rising && gap(from, to) < 0.7) {
          // Overlapping ledges: stand beside the upper one, never under it.
          const sides = [to.left - 0.5, to.right + 0.5].filter((via) => via > from.left - 0.2 && via < from.right + 0.2)
          const via = sides.sort((l, r) => Math.abs(l - x) - Math.abs(r - x))[0] ?? aimX
          aimX = via
          if (Math.abs(x - via) < 0.3) hold ||= 26
        } else if (gap(from, to) === 0) {
          // Straight down: walk off whichever edge lands nearest the ledge below.
          const miss = (edge) => Math.abs(edge - clamp(edge, to.left, to.right)) + Math.abs(edge - x) * 0.2
          aimX = miss(from.left - 0.5) < miss(from.right + 0.5) ? from.left - 0.8 : from.right + 0.8
        } else {
          const ahead = x + Math.sign(aimX - x) * 0.45
          if (ahead < from.left || ahead > from.right) hold ||= rising || gap(from, to) > 0.3 ? 26 : 0
        }
      } else if (feet < to.top && inside) {
        aimX = x < (to.left + to.right) / 2 ? to.left - 0.5 : to.right + 0.5
      }
    }
    let moveX = Math.abs(aimX - x) < 0.12 ? 0 : Math.max(-1, Math.min(1, (aimX - x) * 2.2))

    // Dash straight through a wisp in the way.
    eachBody(bodies, ROLE.WISP, (w) => {
      const dx = d[w + 1] - x
      if (d[w + 15] > 0.5 && Math.abs(d[w + 2] - y) < 0.7 && Math.abs(dx) < 2.1) {
        moveX = Math.sign(dx)
        if (Math.sign(vx || dx) === Math.sign(dx)) buttons |= hud.tick % 4 < 2 ? BUTTON.B : 0
        else if (grounded) hold ||= 18
      }
    })
    // Two frames off between jumps, or the button would read as held forever.
    if (hold > 0 && off >= 2) {
      buttons |= BUTTON.A
      hold -= 1
      if (hold === 0) off = 0
    } else {
      off += 1
    }
    return { ...NO_INPUT, moveX, buttons }
  }
}

function breakerPilot() {
  const retry = retryAfter(110, BUTTON.A)
  let wait = 0
  let pull = null
  let shots = 0
  return ({ hud, bodies }) => {
    if (hud.game_over) {
      pull = null
      return { ...NO_INPUT, buttons: retry(hud) }
    }
    const at = findBody(bodies, ROLE.LAUNCHER)
    if (at < 0 || !hud.aim_active) {
      pull = null
      wait = 40
      return NO_INPUT
    }
    const ox = bodies.data[at + 1]
    const oy = bodies.data[at + 2]
    if (!pull) {
      wait += 1
      const cores = []
      eachBody(bodies, ROLE.CORE, (c) => cores.push({ x: bodies.data[c + 1], y: bodies.data[c + 2] }))
      if (wait < 95 || cores.length === 0) return NO_INPUT
      const target = cores[shots % cores.length]
      const speed = 17 + (shots % 3) * 1.8
      const angle = lowArc(target.x - ox, target.y - oy, speed) + Math.sin(shots * 2.4) * 0.02
      shots += 1
      const length = speed / 5.5
      pull = { frame: 0, x: ox - Math.cos(angle) * length, y: oy - Math.sin(angle) * length }
    }
    pull.frame += 1
    const ease = Math.min(1, pull.frame / 42)
    const t = 1 - (1 - ease) ** 3
    const pointer = { pointerX: ox + (pull.x - ox) * t, pointerY: oy + (pull.y - oy) * t }
    const pointerDown = pull.frame < 58
    if (!pointerDown) {
      pull = null
      wait = 0
    }
    return { ...NO_INPUT, ...pointer, pointerDown }
  }
}

/** Launch angle of the flatter arc through `(dx, dy)`, or 45 degrees when it is out of range. */
function lowArc(dx, dy, speed) {
  const g = 9.8
  const s2 = speed * speed
  const root = s2 * s2 - g * (g * dx * dx + 2 * dy * s2)
  return root < 0 ? Math.PI / 4 : Math.atan2(s2 - Math.sqrt(root), g * dx)
}

/** Picks something up, swings it around, and lets go. */
function scenePilot() {
  let frame = 0
  let pick = 0
  let from = null
  return ({ hud, bodies }) => {
    frame += 1
    const beat = frame % 170
    if (beat === 60) {
      const loose = []
      eachBody(bodies, ROLE.SCENE, (at) => {
        if (bodies.data[at + 12] === 2) loose.push({ x: bodies.data[at + 1], y: bodies.data[at + 2] })
      })
      from = loose.length > 0 ? loose[(pick++ * 7) % loose.length] : null
    }
    if (!from || beat < 60 || beat > 125) return NO_INPUT
    const t = (beat - 60) / 65
    return {
      ...NO_INPUT,
      pointerX: from.x + (hud.cam_x - from.x) * t * 1.2 + Math.sin(t * 6) * 0.9,
      pointerY: from.y + Math.sin(t * Math.PI) * 3.2,
      pointerDown: true,
    }
  }
}

// ---------------------------------------------------------------------------------------------
// Pixel type: a 5x7 arcade face, drawn as squares so it stays crisp at any size

const FONT_FIRST = 32
const FONT_COLUMNS =
  "0000000000 00005f0000 0007000700 147f147f14 242a7f2a12 2313086462 3649562050 0008070300 001c224100 0041221c00 " +
  "2a1c7f1c2a 08083e0808 0080703000 0808080808 0000606000 2010080402 3e5149453e 00427f4000 7249494946 2141494d33 " +
  "1814127f10 2745454539 3c4a494931 4121110907 3649494936 464949291e 0000140000 0040340000 0008142241 1414141414 " +
  "0041221408 0201590906 3e415d594e 7c1211127c 7f49494936 3e41414122 7f4141413e 7f49494941 7f09090901 3e41415173 " +
  "7f0808087f 00417f4100 2040413f01 7f08142241 7f40404040 7f021c027f 7f0408107f 3e4141413e 7f09090906 3e4151215e " +
  "7f09192946 2649494932 03017f0103 3f4040403f 1f2040201f 3f4038403f 6314081463 0304780403 6159494d43"
const FONT = FONT_COLUMNS.split(" ").map((hex) => [0, 2, 4, 6, 8].map((i) => parseInt(hex.slice(i, i + 2), 16)))
const DOT_GLYPH = [0, 0x18, 0x18, 0, 0]

function glyph(char) {
  if (char === "·") return DOT_GLYPH
  return FONT[char.toUpperCase().charCodeAt(0) - FONT_FIRST] ?? FONT[0]
}

/** Width of `text` in font pixels. */
function textWidth(text) {
  return text.length * 6 - 1
}

// ---------------------------------------------------------------------------------------------
// Renderer

function makeCanvas(width, height) {
  const w = Math.max(1, Math.ceil(width))
  const h = Math.max(1, Math.ceil(height))
  if (typeof document === "undefined") return new OffscreenCanvas(w, h)
  const canvas = document.createElement("canvas")
  canvas.width = w
  canvas.height = h
  return canvas
}

const TAU = Math.PI * 2
const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v))
const channel = (v) => Math.round(clamp(v, 0, 1) * 255)

/** Repeatable noise for backdrops, so a resize redraws the same sky. */
function seededNoise(seed) {
  let s = seed >>> 0
  return () => {
    s = (Math.imul(s, 1664525) + 1013904223) >>> 0
    return s / 4294967296
  }
}

const THEMES = [
  { sky: ["#0a0420", "#05010f"], ink: "#19e6ff", accent: "#ff2bd6", warm: "#ffc53d" },
  { sky: ["#0a1030", "#2b1d4d"], ink: "#ffe3b0", accent: "#ff8a5c", warm: "#ffb347" },
  { sky: ["#061433", "#03091c"], ink: "#8cf6ff", accent: "#ff3d9a", warm: "#ffe066" },
  { sky: ["#0a0f1e", "#05070d"], ink: "#cfe8ff", accent: "#7cc4ff", warm: "#ffd479" },
]

class Renderer {
  constructor(canvas) {
    this.canvas = canvas
    this.ctx = canvas.getContext("2d", { alpha: false })
    this.glows = new Map()
    this.words = new Map()
    this.backdrop = null
    this.scarf = []
    this.seen = { combo: 0, score: 0, pop: 0, status: "", statusAge: 0 }
    this.time = 0
    this.view = { scale: 1, x: 0, y: 0, camX: 0, camY: 0 }
  }

  reset() {
    this.scarf = []
    this.seen = { combo: 0, score: 0, pop: 0, status: "", statusAge: 0 }
  }

  /** Canvas pixels to world metres under the last drawn camera. */
  toWorld(px, py) {
    const v = this.view
    return { x: v.camX + (px - v.x) / v.scale, y: v.camY - (py - v.y) / v.scale }
  }

  frame(snapshot, dt, overlay) {
    const { ctx, canvas } = this
    const { hud, bodies, particles } = snapshot
    const w = canvas.width
    const h = canvas.height
    if (w === 0 || h === 0) return
    this.time += dt
    this.theme = THEMES[hud.game_id] ?? THEMES[3]
    // Small canvases need type that fills them to stay legible; big ones do not.
    this.unit = Math.max(1, Math.round(Math.min(w / 190, h / 150, Math.max(2, h / 260))))
    const top = this.unit * 21
    const bottom = this.unit * 12
    const scale = Math.min(w / hud.view_w, (h - top - bottom) / hud.view_h) * hud.cam_zoom
    this.view = { scale, x: w / 2, y: top + (h - top - bottom) / 2, camX: hud.cam_x, camY: hud.cam_y }

    ctx.setTransform(1, 0, 0, 1, 0, 0)
    ctx.globalAlpha = 1
    ctx.globalCompositeOperation = "source-over"
    this.drawBackdrop(hud, w, h)

    ctx.save()
    ctx.translate(this.view.x, this.view.y)
    ctx.rotate(-hud.shake)
    ctx.scale(scale, -scale)
    ctx.translate(-hud.cam_x, -hud.cam_y)
    ctx.lineCap = "round"
    ctx.lineJoin = "round"
    if (hud.aim_active) this.drawAim(hud, bodies)
    this.drawBodies(hud, bodies, w, h)
    this.drawParticles(particles)
    ctx.restore()

    this.bloom(w, h)
    if (hud.flash > 0) {
      ctx.globalAlpha = hud.flash * 0.45
      ctx.fillStyle = "#ffffff"
      ctx.fillRect(0, 0, w, h)
      ctx.globalAlpha = 1
    }
    this.drawOverlay(hud, w, h, dt, overlay)
  }

  // --- Light ---------------------------------------------------------------------------------

  /** A soft round light in one colour, cached. Colours snap to 16 levels to bound the cache. */
  glow(r, g, b) {
    const key = (channel(r) >> 4) * 256 + (channel(g) >> 4) * 16 + (channel(b) >> 4)
    let sprite = this.glows.get(key)
    if (!sprite) {
      sprite = makeCanvas(64, 64)
      const c = sprite.getContext("2d")
      const rgb = `${channel(r)},${channel(g)},${channel(b)}`
      const g2 = c.createRadialGradient(32, 32, 0, 32, 32, 32)
      g2.addColorStop(0, `rgba(${rgb},0.9)`)
      g2.addColorStop(0.25, `rgba(${rgb},0.38)`)
      g2.addColorStop(0.6, `rgba(${rgb},0.09)`)
      g2.addColorStop(1, `rgba(${rgb},0)`)
      c.fillStyle = g2
      c.fillRect(0, 0, 64, 64)
      this.glows.set(key, sprite)
    }
    return sprite
  }

  light(x, y, radius, r, g, b, alpha) {
    const { ctx } = this
    ctx.globalCompositeOperation = "lighter"
    ctx.globalAlpha = clamp(alpha, 0, 1)
    ctx.drawImage(this.glow(r, g, b), x - radius, y - radius, radius * 2, radius * 2)
    ctx.globalAlpha = 1
    ctx.globalCompositeOperation = "source-over"
  }

  /** Bright pixels bleed: shrink the frame, square it to keep the highlights, add it back. */
  bloom(w, h) {
    const { ctx, canvas } = this
    const sw = Math.max(1, w >> 2)
    const sh = Math.max(1, h >> 2)
    if (!this.small || this.small.width !== sw || this.small.height !== sh) {
      this.small = makeCanvas(sw, sh)
      this.tiny = makeCanvas(Math.max(1, sw >> 2), Math.max(1, sh >> 2))
    }
    const a = this.small.getContext("2d")
    a.globalCompositeOperation = "copy"
    a.drawImage(canvas, 0, 0, sw, sh)
    a.globalCompositeOperation = "multiply"
    a.drawImage(canvas, 0, 0, sw, sh)
    const b = this.tiny.getContext("2d")
    b.globalCompositeOperation = "copy"
    b.drawImage(this.small, 0, 0, this.tiny.width, this.tiny.height)
    ctx.globalCompositeOperation = "lighter"
    ctx.imageSmoothingEnabled = true
    ctx.globalAlpha = 0.4
    ctx.drawImage(this.small, 0, 0, w, h)
    ctx.globalAlpha = 0.45
    ctx.drawImage(this.tiny, 0, 0, w, h)
    ctx.globalAlpha = 1
    ctx.globalCompositeOperation = "source-over"
  }

  // --- Bodies --------------------------------------------------------------------------------

  drawBodies(hud, { count, data }, w, h) {
    const { ctx } = this
    const reachX = w / this.view.scale / 2 + 2
    const reachY = h / this.view.scale / 2 + 2
    for (let i = 0; i < count; i++) {
      const at = i * BODY_STRIDE
      const role = data[at + 13]
      const body = {
        shape: data[at], x: data[at + 1], y: data[at + 2], angle: data[at + 3],
        p0: data[at + 4], p1: data[at + 5], p2: data[at + 6], p3: data[at + 7],
        r: data[at + 8], g: data[at + 9], b: data[at + 10],
        glow: data[at + 11], role, flash: data[at + 14], alpha: data[at + 15],
      }
      if (body.alpha <= 0) continue
      const extent = body.shape === 1 ? Math.max(body.p0, body.p1) : body.shape === 0 ? body.p0 : Infinity
      if (Math.abs(body.x - hud.cam_x) > reachX + extent || Math.abs(body.y - hud.cam_y) > reachY + extent) continue
      if (role === ROLE.LANTERN) this.drawLantern(body)
      else if (role === ROLE.WISP) this.drawWisp(body)
      else if (role === ROLE.HERO && hud.game_id === 1) this.drawRunner(body)
      else if (role === ROLE.PLATFORM) this.drawLedge(body)
      else this.drawNeon(body)
    }
    ctx.globalAlpha = 1
  }

  trace(body) {
    const { ctx } = this
    ctx.beginPath()
    if (body.shape === 0) ctx.arc(0, 0, body.p0, 0, TAU)
    else if (body.shape === 1) ctx.rect(-body.p0, -body.p1, body.p0 * 2, body.p1 * 2)
    else {
      ctx.moveTo(body.p0, body.p1)
      ctx.lineTo(body.p2, body.p3)
    }
  }

  /** A neon tube: wide faint strokes under a thin bright one, over dim glass. */
  drawNeon(body) {
    const { ctx } = this
    const heat = clamp(body.glow + body.flash * 1.6, 0, 3)
    const css = `rgb(${channel(body.r)},${channel(body.g)},${channel(body.b)})`
    const line = Math.max(0.045, 1.6 / this.view.scale)
    ctx.save()
    ctx.translate(body.x, body.y)
    ctx.rotate(body.angle)
    if (body.shape === 0 && heat > 0.3) {
      this.light(0, 0, body.p0 * (2.1 + heat * 0.35), body.r, body.g, body.b, 0.22 * heat * body.alpha)
    }
    this.trace(body)
    if (body.shape !== 2) {
      ctx.globalAlpha = body.alpha
      ctx.fillStyle = "#070b18"
      ctx.fill()
      ctx.globalAlpha = body.alpha * clamp(0.16 + heat * 0.16 + body.flash * 0.5, 0, 0.95)
      ctx.fillStyle = css
      ctx.fill()
    }
    ctx.strokeStyle = css
    ctx.globalCompositeOperation = "lighter"
    if (heat > 0.05) {
      ctx.globalAlpha = body.alpha * 0.1 * Math.min(heat, 2)
      ctx.lineWidth = line * 7
      ctx.stroke()
      ctx.globalAlpha = body.alpha * 0.2 * Math.min(heat, 2)
      ctx.lineWidth = line * 3.2
      ctx.stroke()
    }
    ctx.globalAlpha = body.alpha
    ctx.lineWidth = line
    ctx.stroke()
    if (heat > 0.9) {
      ctx.strokeStyle = "#ffffff"
      ctx.globalAlpha = body.alpha * clamp((heat - 0.7) * 0.45, 0, 0.9)
      ctx.lineWidth = line * 0.5
      ctx.stroke()
    }
    this.drawDetail(body, css, line, heat)
    ctx.restore()
    ctx.globalCompositeOperation = "source-over"
  }

  /** The inner marks that make each part readable at a glance. */
  drawDetail(body, css, line, heat) {
    const { ctx } = this
    ctx.strokeStyle = css
    ctx.fillStyle = css
    ctx.globalAlpha = body.alpha * 0.8
    ctx.lineWidth = line
    ctx.beginPath()
    if (body.role === ROLE.BUMPER) {
      const beat = 0.5 + 0.06 * Math.sin(this.time * 5 + body.x * 3) + body.flash * 0.25
      ctx.arc(0, 0, body.p0 * beat, 0, TAU)
      ctx.moveTo(body.p0 * 0.16, 0)
      ctx.arc(0, 0, body.p0 * 0.16, 0, TAU)
    } else if (body.role === ROLE.CRATE) {
      ctx.globalAlpha = body.alpha * 0.4
      ctx.moveTo(-body.p0, -body.p1)
      ctx.lineTo(body.p0, body.p1)
      ctx.moveTo(-body.p0, body.p1)
      ctx.lineTo(body.p0, -body.p1)
    } else if (body.role === ROLE.CORE) {
      const beat = 0.62 + 0.1 * Math.sin(this.time * 6)
      const s = body.p0 * beat
      ctx.moveTo(0, s)
      ctx.lineTo(s, 0)
      ctx.lineTo(0, -s)
      ctx.lineTo(-s, 0)
      ctx.closePath()
      ctx.fill()
      ctx.restore()
      ctx.save()
      this.light(body.x, body.y, 1.15, body.r, body.g, body.b, 0.3 + 0.12 * Math.sin(this.time * 6))
      return
    } else if (body.role === ROLE.ROLLOVER && heat > 1) {
      ctx.arc(0, 0, body.p0 * 0.5, 0, TAU)
      ctx.fill()
    } else if (body.role === ROLE.HERO || body.role === ROLE.PENDULUM) {
      ctx.fillStyle = "#ffffff"
      ctx.globalAlpha = body.alpha * 0.75
      ctx.arc(-body.p0 * 0.28, body.p0 * 0.28, body.p0 * 0.24, 0, TAU)
      ctx.fill()
      return
    } else if (body.shape === 0 && (body.role === ROLE.SCENE || body.role === ROLE.SELECTED)) {
      ctx.moveTo(0, 0)
      ctx.lineTo(body.p0, 0)
    } else if (body.role === ROLE.PLUNGER) {
      for (let k = 0; k < 4; k++) {
        const y = -body.p1 - 0.12 - k * 0.17
        ctx.moveTo(-body.p0 * 0.8, y)
        ctx.lineTo(body.p0 * 0.8, y - 0.08)
      }
    }
    ctx.stroke()
    if (body.role === ROLE.SELECTED) {
      ctx.strokeStyle = "#ffffff"
      ctx.setLineDash([0.12, 0.12])
      this.trace(body)
      ctx.stroke()
      ctx.setLineDash([])
    }
  }

  drawLedge(body) {
    const { ctx } = this
    const { x, y, p0: hw, p1: hh } = body
    const thin = hh < 0.4
    const top = y + hh
    ctx.fillStyle = `rgb(${channel(body.r * 0.55)},${channel(body.g * 0.55)},${channel(body.b * 0.55)})`
    ctx.fillRect(x - hw, y - hh - (thin ? 0 : 3), hw * 2, hh * 2 + (thin ? 0 : 3))
    if (thin) {
      // Lacquered beam: a flared cap over two short posts, like a torii lintel.
      ctx.fillRect(x - hw - 0.14, top - 0.12, hw * 2 + 0.28, 0.12)
      ctx.fillStyle = "rgba(9,10,28,0.85)"
      ctx.fillRect(x - hw * 0.62, y - hh - 0.34, 0.13, 0.34)
      ctx.fillRect(x + hw * 0.62 - 0.13, y - hh - 0.34, 0.13, 0.34)
    } else {
      ctx.fillStyle = "rgba(6,9,26,0.55)"
      for (let k = 0; k * 1.5 < hw * 2; k++) {
        ctx.fillRect(x - hw + k * 1.5, y - hh - 3, 0.05, hh * 2 + 2.9)
        ctx.fillRect(x - hw + k * 1.5 + 0.7, top - 0.75, 0.05, 0.75)
      }
      ctx.fillRect(x - hw, top - 0.78, hw * 2, 0.05)
    }
    ctx.globalCompositeOperation = "lighter"
    ctx.fillStyle = body.glow > 0.3 ? "rgba(120,170,255,0.75)" : thin ? "rgba(255,150,110,0.6)" : "rgba(130,160,235,0.5)"
    ctx.fillRect(x - hw, top - 0.045, hw * 2, 0.045)
    ctx.globalCompositeOperation = "source-over"
  }

  drawLantern(body) {
    const { ctx } = this
    const sway = Math.sin(this.time * 2 + body.x * 1.7)
    const y = body.y + sway * 0.05
    const pulse = 0.85 + 0.15 * Math.sin(this.time * 4 + body.x)
    this.light(body.x, y, 1.9 + body.flash * 1.5, 1, 0.62, 0.25, 0.42 * pulse)
    ctx.save()
    ctx.translate(body.x, y)
    ctx.rotate(sway * 0.08)
    const s = body.p0
    ctx.fillStyle = "#3a1712"
    ctx.fillRect(-s * 0.42, s * 0.78, s * 0.84, s * 0.2)
    ctx.fillRect(-s * 0.42, -s * 0.98, s * 0.84, s * 0.2)
    ctx.fillStyle = "#ffd78a"
    ctx.beginPath()
    ctx.ellipse(0, 0, s * 0.74, s * 0.84, 0, 0, TAU)
    ctx.fill()
    ctx.fillStyle = "rgba(255,120,50,0.55)"
    for (const k of [-0.42, 0, 0.42]) ctx.fillRect(-s * 0.72, k * s - 0.012, s * 1.44, 0.024)
    ctx.fillStyle = "rgba(255,255,240,0.9)"
    ctx.beginPath()
    ctx.ellipse(0, 0, s * 0.3, s * 0.42, 0, 0, TAU)
    ctx.fill()
    ctx.restore()
  }

  drawWisp(body) {
    const { ctx } = this
    const y = body.y + Math.sin(this.time * 5 + body.x) * 0.06
    this.light(body.x, y, 1.5, 1, 0.3, 0.14, 0.55 * body.alpha)
    const layers = [["#ff5a36", 1], ["#ffab4a", 0.68], ["#fff1c2", 0.38]]
    for (const [color, size] of layers) {
      const s = body.p0 * size
      const lick = Math.sin(this.time * 11 + size * 5) * 0.16 * s
      ctx.globalAlpha = body.alpha * 0.95
      ctx.fillStyle = color
      ctx.beginPath()
      ctx.moveTo(body.x + lick, y + s * 1.75)
      ctx.quadraticCurveTo(body.x + s * 1.15, y + s * 0.4, body.x + s, y - s * 0.1)
      ctx.arc(body.x, y - s * 0.1, s, 0, Math.PI, true)
      ctx.quadraticCurveTo(body.x - s * 1.15, y + s * 0.4, body.x + lick, y + s * 1.75)
      ctx.fill()
    }
    ctx.fillStyle = "#2a0710"
    ctx.fillRect(body.x - 0.12, y - 0.04, 0.07, 0.12)
    ctx.fillRect(body.x + 0.05, y - 0.04, 0.07, 0.12)
    ctx.globalAlpha = 1
  }

  /** The runner: a cloaked fox-mask silhouette with a scarf that remembers where it has been. */
  drawRunner(body) {
    const { ctx } = this
    const last = this.scarf[0] ?? { x: body.x, y: body.y }
    const dx = body.x - last.x
    if (Math.abs(dx) > 0.004) this.facing = Math.sign(dx)
    const facing = this.facing ?? 1
    const moving = Math.abs(dx) > 0.02
    if (Math.abs(dx) > 2) this.scarf = []
    this.scarf.unshift({ x: body.x, y: body.y })
    this.scarf.length = Math.min(this.scarf.length, 14)

    this.light(body.x, body.y, 1.7, 0.75, 0.85, 1, 0.24 * body.alpha)
    ctx.globalAlpha = body.alpha
    const hw = body.p0
    const hh = body.p1
    ctx.strokeStyle = "#ff4d5e"
    ctx.lineWidth = 0.13
    ctx.beginPath()
    ctx.moveTo(body.x - facing * 0.05, body.y + hh * 0.3)
    for (let k = 2; k < this.scarf.length; k += 2) {
      const p = this.scarf[k]
      const wave = Math.sin(this.time * 9 - k * 0.9) * 0.045 * k * 0.5
      ctx.lineTo(p.x - facing * k * 0.035, p.y + hh * 0.3 + wave)
    }
    ctx.stroke()

    ctx.save()
    ctx.translate(body.x, body.y)
    ctx.scale(facing, 1)
    ctx.transform(1, 0, moving ? 0.16 : 0, 1, 0, 0)
    const stride = moving ? Math.sin(this.time * 19) * 0.15 : 0.07
    ctx.strokeStyle = "#141a38"
    ctx.lineWidth = 0.13
    ctx.beginPath()
    ctx.moveTo(-0.04, -hh * 0.35)
    ctx.lineTo(-0.02 - stride, -hh + 0.06)
    ctx.moveTo(0.06, -hh * 0.35)
    ctx.lineTo(0.06 + stride, -hh + 0.06)
    ctx.stroke()
    ctx.fillStyle = "#26305f"
    ctx.beginPath()
    ctx.moveTo(-hw * 0.95, -hh * 0.5)
    ctx.quadraticCurveTo(-hw * 0.8, hh * 0.4, 0, hh * 0.45)
    ctx.quadraticCurveTo(hw * 0.7, hh * 0.3, hw * 0.75, -hh * 0.5)
    ctx.closePath()
    ctx.fill()
    ctx.fillStyle = "#f7f3ff"
    ctx.beginPath()
    ctx.ellipse(0.04, hh * 0.58, 0.2, 0.19, 0, 0, TAU)
    ctx.moveTo(-0.13, hh * 0.72)
    ctx.lineTo(-0.1, hh * 1.18)
    ctx.lineTo(0.03, hh * 0.9)
    ctx.moveTo(0.08, hh * 0.9)
    ctx.lineTo(0.2, hh * 1.18)
    ctx.lineTo(0.21, hh * 0.7)
    ctx.fill()
    ctx.fillStyle = "#e5344a"
    ctx.fillRect(0.06, hh * 0.56, 0.13, 0.035)
    ctx.fillRect(0.1, hh * 0.68, 0.035, 0.08)
    ctx.restore()
    ctx.globalAlpha = 1
  }

  drawParticles({ count, data }) {
    const { ctx } = this
    ctx.globalCompositeOperation = "lighter"
    for (let i = 0; i < count; i++) {
      const at = i * PARTICLE_STRIDE
      const size = data[at + 2] * 2.4
      ctx.globalAlpha = clamp(data[at + 6], 0, 1)
      ctx.drawImage(this.glow(data[at + 3], data[at + 4], data[at + 5]), data[at] - size, data[at + 1] - size, size * 2, size * 2)
    }
    ctx.globalAlpha = 1
    ctx.globalCompositeOperation = "source-over"
  }

  /** The arc the orb would fly right now, and the band pulled behind the launcher. */
  drawAim(hud, bodies) {
    const at = findBody(bodies, ROLE.LAUNCHER)
    if (at < 0) return
    const { ctx } = this
    const x0 = bodies.data[at + 1]
    const y0 = bodies.data[at + 2]
    ctx.fillStyle = "#8cf6ff"
    for (let k = 1; k < 26; k++) {
      const t = k * 0.055 + ((this.time * 0.5) % 1) * 0.055
      const y = y0 + hud.aim_y * t - 4.9 * t * t
      if (y < 0) break
      ctx.globalAlpha = 0.75 * (1 - k / 27)
      ctx.beginPath()
      ctx.arc(x0 + hud.aim_x * t, y, 0.085 - k * 0.0015, 0, TAU)
      ctx.fill()
    }
    const px = x0 - hud.aim_x / 9
    const py = y0 - hud.aim_y / 9
    ctx.globalAlpha = 0.8
    ctx.strokeStyle = "#ff3d9a"
    ctx.lineWidth = 0.07
    ctx.beginPath()
    ctx.moveTo(x0 - 0.3, y0 + 0.4)
    ctx.lineTo(px, py)
    ctx.lineTo(x0 + 0.3, y0 - 0.4)
    ctx.stroke()
    this.light(px, py, 0.8, 0.55, 0.96, 1, 0.8)
  }

  // --- Backdrops -----------------------------------------------------------------------------

  drawBackdrop(hud, w, h) {
    const key = `${hud.game_id}:${w}x${h}`
    if (this.backdrop?.key !== key) {
      const paint = [paintArcade, paintShrine, paintLab][hud.game_id] ?? paintStudio
      this.backdrop = { key, layers: paint(w, h, this.theme, this.unit) }
    }
    const { ctx } = this
    for (const { canvas, drift, lift } of this.backdrop.layers) {
      const shift = -hud.cam_x * this.view.scale * drift
      const rise = (hud.cam_y - 4) * this.view.scale * (lift ?? 0)
      ctx.drawImage(canvas, (w - canvas.width) / 2 + shift, rise)
    }
    if (hud.game_id === 0) this.drawTable(hud)
    if (hud.game_id === 1) this.drawFireflies(w, h)
    if (hud.game_id === 2) this.drawLabGrid(hud, w, h)
  }

  drawTable(hud) {
    const { ctx, view } = this
    const x = (wx) => view.x + (wx - hud.cam_x) * view.scale
    const y = (wy) => view.y - (wy - hud.cam_y) * view.scale
    ctx.fillStyle = "rgba(6,3,24,0.82)"
    ctx.fillRect(x(-4.4), y(7.4), view.scale * 9.64, view.scale * 15.3)
    ctx.strokeStyle = "rgba(60,90,255,0.16)"
    ctx.lineWidth = Math.max(1, view.scale * 0.02)
    ctx.beginPath()
    for (let gx = -4; gx <= 4; gx++) {
      ctx.moveTo(x(gx), y(7.2))
      ctx.lineTo(x(gx), y(-7.8))
    }
    for (let gy = -7; gy <= 7; gy++) {
      ctx.moveTo(x(-4.2), y(gy))
      ctx.lineTo(x(4.2), y(gy))
    }
    ctx.stroke()
    // The pulse: rings that breathe out from the centre and quicken with the combo.
    const beat = (this.time * (0.55 + Math.min(hud.combo, 20) * 0.06)) % 1
    ctx.strokeStyle = this.theme.accent
    for (let k = 0; k < 3; k++) {
      const t = (beat + k / 3) % 1
      ctx.globalAlpha = (1 - t) * 0.22
      ctx.lineWidth = view.scale * 0.05
      ctx.beginPath()
      ctx.arc(x(0), y(1.4), view.scale * (0.6 + t * 3.4), 0, TAU)
      ctx.stroke()
    }
    ctx.globalAlpha = 1
    if (hud.game_over) return
    // Lit arrow over the drain when the flippers matter most.
    ctx.globalAlpha = 0.25 + 0.2 * Math.sin(this.time * 6)
    ctx.fillStyle = this.theme.warm
    for (const side of [-1, 1]) {
      ctx.beginPath()
      ctx.moveTo(x(side * 3.65), y(-2.4))
      ctx.lineTo(x(side * 3.9), y(-1.95))
      ctx.lineTo(x(side * 3.4), y(-1.95))
      ctx.fill()
    }
    ctx.globalAlpha = 1
  }

  drawFireflies(w, h) {
    const { ctx } = this
    ctx.globalCompositeOperation = "lighter"
    const sprite = this.glow(1, 0.8, 0.4)
    for (let k = 0; k < 16; k++) {
      const x = ((k * 0.137 + this.time * 0.008 * (1 + (k % 3))) % 1) * w
      const y = h * (0.35 + 0.5 * ((k * 0.283) % 1)) + Math.sin(this.time + k) * h * 0.02
      const size = this.unit * (2 + (k % 3))
      ctx.globalAlpha = 0.25 + 0.25 * Math.sin(this.time * 2 + k * 1.7)
      ctx.drawImage(sprite, x - size, y - size, size * 2, size * 2)
    }
    ctx.globalAlpha = 1
    ctx.globalCompositeOperation = "source-over"
  }

  drawLabGrid(hud, w, h) {
    const { ctx, view } = this
    const left = hud.cam_x - w / 2 / view.scale
    const right = hud.cam_x + w / 2 / view.scale
    const x = (wx) => view.x + (wx - hud.cam_x) * view.scale
    const y = (wy) => view.y - (wy - hud.cam_y) * view.scale
    for (const [step, alpha] of [[1, 0.07], [5, 0.17]]) {
      ctx.strokeStyle = `rgba(110,190,255,${alpha})`
      ctx.lineWidth = Math.max(1, view.scale * 0.018)
      ctx.beginPath()
      for (let gx = Math.ceil(left / step) * step; gx <= right; gx += step) {
        ctx.moveTo(x(gx), 0)
        ctx.lineTo(x(gx), h)
      }
      for (let gy = -5; gy <= 25; gy += step) {
        ctx.moveTo(0, y(gy))
        ctx.lineTo(w, y(gy))
      }
      ctx.stroke()
    }
    const label = `FORTRESS ${String(hud.wave).padStart(2, "0")}`
    this.text(label, x(4.9), y(10.2), this.unit * 2, this.theme.ink, 0.12, "center")
  }

  // --- Overlay -------------------------------------------------------------------------------

  /** Draws pixel type. `size` is the side of one font pixel in canvas pixels. */
  text(content, x, y, size, color, alpha = 1, align = "left") {
    const px = Math.max(1, Math.round(size))
    const key = `${content}|${px}|${color}`
    let word = this.words.get(key)
    if (!word) {
      if (this.words.size > 160) this.words.delete(this.words.keys().next().value)
      word = makeCanvas(textWidth(content) * px, 8 * px)
      const c = word.getContext("2d")
      c.fillStyle = color
      ;[...content].forEach((char, i) => {
        glyph(char).forEach((bits, column) => {
          for (let row = 0; row < 8; row++) {
            if (bits & (1 << row)) c.fillRect((i * 6 + column) * px, row * px, px, px)
          }
        })
      })
      this.words.set(key, word)
    }
    const { ctx } = this
    const left = align === "right" ? x - word.width : align === "center" ? x - word.width / 2 : x
    ctx.globalAlpha = alpha
    ctx.drawImage(word, Math.round(left), Math.round(y))
    ctx.globalAlpha = 1
  }

  drawOverlay(hud, w, h, dt, overlay) {
    const { ctx, theme, seen } = this
    const u = this.unit
    const pad = u * 4
    const strip = ctx.createLinearGradient(0, 0, 0, u * 24)
    strip.addColorStop(0, "rgba(2,3,12,0.85)")
    strip.addColorStop(1, "rgba(2,3,12,0)")
    ctx.fillStyle = strip
    ctx.fillRect(0, 0, w, u * 24)

    seen.pop = Math.max(0, seen.pop - dt * 5)
    if (hud.score > seen.score || hud.combo > seen.combo) seen.pop = 1
    seen.score = hud.score
    seen.combo = hud.combo
    seen.statusAge = hud.status === seen.status ? seen.statusAge + dt : 0
    seen.status = hud.status

    if (hud.game_id === SCENE_GAME_ID) {
      this.text(hud.title, pad, pad, u, theme.ink)
      this.text(`${hud.body_count} BODIES`, w - pad, pad, u, theme.warm, 0.9, "right")
    } else {
      this.text("SCORE", pad, pad, u, theme.ink, 0.65)
      this.text(String(hud.score).padStart(6, "0"), pad, pad + u * 9, u, seen.pop > 0.5 ? "#ffffff" : theme.warm)
      this.text("BEST", w / 2, pad, u, theme.ink, 0.65, "center")
      this.text(String(hud.best).padStart(6, "0"), w / 2, pad + u * 9, u, theme.ink, 0.95, "center")
      const [lives, wave] = [["BALLS", "BONUS X"], ["LIVES", "NIGHT "], ["ORBS", "WAVE "]][hud.game_id]
      this.text(`${wave}${hud.wave}`, w - pad, pad, u, theme.ink, 0.65, "right")
      const pips = Math.min(hud.lives, 8)
      for (let k = 0; k < pips; k++) {
        ctx.fillStyle = theme.accent
        ctx.fillRect(w - pad - (k + 1) * u * 5 + u, pad + u * 10, u * 4, u * 4)
      }
      if (pips === 0) this.text(`NO ${lives}`, w - pad, pad + u * 9, u, theme.accent, 0.9, "right")
    }
    if (hud.combo > 1) {
      const size = u * (hud.combo >= 8 ? 2 : 1.5) + (seen.pop > 0.6 ? u * 0.5 : 0)
      this.text(`${hud.combo} CHAIN`, pad, u * 26, size, hud.combo >= 8 ? theme.accent : theme.warm)
    }

    const badge = "MYAKU · BLOOD WASM"
    this.text(badge, w - pad, h - u * 9, u, theme.ink, 0.6, "right")
    const hintRoom = w - pad * 3 - (textWidth(badge) + textWidth(hud.controls_hint)) * u > 0
    if (hintRoom && !overlay.attract) this.text(hud.controls_hint, pad, h - u * 9, u, theme.ink, 0.45)

    if (overlay.attract) {
      this.text("DEMO", pad, h - u * 9, u, theme.warm, 0.8)
      if (this.time % 1.2 < 0.75) this.banner("PRESS START", h * 0.8, w, u * 2, theme.warm)
    } else if (hud.game_over) {
      ctx.fillStyle = "rgba(2,2,12,0.6)"
      ctx.fillRect(0, h * 0.36, w, h * 0.28)
      this.banner("GAME OVER", h * 0.4, w, u * 3, theme.accent)
      this.banner(`SCORE ${hud.score}`, h * 0.4 + u * 28, w, u, theme.ink)
      if (this.time % 1.1 < 0.75) this.banner(hud.status, h * 0.4 + u * 40, w, u, theme.warm)
    } else if (hud.status && seen.statusAge < 3) {
      const fade = clamp((3 - seen.statusAge) * 2, 0, 1)
      this.banner(hud.status, h - u * 22, w, u, theme.ink, fade)
    }
  }

  /** Centred text, stepped down until it fits. */
  banner(content, y, w, size, color, alpha = 1) {
    const px = Math.max(1, Math.min(Math.round(size), Math.floor((w * 0.94) / textWidth(content))))
    this.text(content, w / 2, y, px, color, alpha, "center")
  }
}

/** One full-canvas layer, wider than the screen when it has room to drift. */
function paintLayer(w, h, drift, paint, lift = 0) {
  const canvas = makeCanvas(w * (1 + drift * 3), h * (1 + lift * 2))
  paint(canvas.getContext("2d"), canvas.width, canvas.height)
  return { canvas, drift, lift }
}

function paintSky(c, w, h, [top, bottom]) {
  const sky = c.createLinearGradient(0, 0, 0, h)
  sky.addColorStop(0, top)
  sky.addColorStop(1, bottom)
  c.fillStyle = sky
  c.fillRect(0, 0, w, h)
}

function paintArcade(w, h, theme, unit) {
  return [paintLayer(w, h, 0, (c) => {
    paintSky(c, w, h, theme.sky)
    const horizon = h * 0.52
    const sun = c.createLinearGradient(0, horizon - h * 0.3, 0, horizon)
    sun.addColorStop(0, "#ffc53d")
    sun.addColorStop(0.55, "#ff2bd6")
    sun.addColorStop(1, "#5a1cff")
    c.globalAlpha = 0.5
    c.fillStyle = sun
    c.beginPath()
    c.arc(w / 2, horizon, h * 0.3, Math.PI, 0)
    c.fill()
    c.globalAlpha = 1
    c.fillStyle = theme.sky[0]
    for (let k = 0; k < 7; k++) c.fillRect(0, horizon - k * h * 0.036 - h * 0.012, w, h * (0.012 - k * 0.0013))
    // The floor grid runs to the vanishing point.
    c.fillStyle = "#07021a"
    c.fillRect(0, horizon, w, h - horizon)
    c.lineWidth = Math.max(1, unit * 0.4)
    c.strokeStyle = "rgba(25,230,255,0.4)"
    c.beginPath()
    for (let k = -24; k <= 24; k++) {
      c.moveTo(w / 2 + k * w * 0.022, horizon)
      c.lineTo(w / 2 + k * w * 0.17, h)
    }
    for (let k = 0; k < 14; k++) {
      const y = horizon + (h - horizon) * (k / 14) ** 2.1
      c.moveTo(0, y)
      c.lineTo(w, y)
    }
    c.stroke()
    const haze = c.createLinearGradient(0, horizon - h * 0.12, 0, horizon + h * 0.2)
    haze.addColorStop(0, "rgba(255,43,214,0)")
    haze.addColorStop(0.4, "rgba(255,43,214,0.28)")
    haze.addColorStop(1, "rgba(255,43,214,0)")
    c.fillStyle = haze
    c.fillRect(0, horizon - h * 0.12, w, h * 0.32)
  })]
}

function paintShrine(w, h, theme, unit) {
  const ridge = (c, lw, base, height, seed, color) => {
    const noise = seededNoise(seed)
    c.fillStyle = color
    c.beginPath()
    c.moveTo(0, h * 2)
    const bumps = 9
    let px = 0
    let py = base - height * noise()
    c.lineTo(px, py)
    for (let k = 1; k <= bumps; k++) {
      const x = (k / bumps) * lw
      const y = base - height * noise()
      c.quadraticCurveTo(px + (x - px) * 0.3, Math.min(py, y) - height * 0.2, x, y)
      px = x
      py = y
    }
    c.lineTo(lw, h * 2)
    c.fill()
  }
  const roof = (c, x, y, width, tall) => {
    c.beginPath()
    c.moveTo(x - width, y)
    c.quadraticCurveTo(x - width * 0.45, y - tall * 0.25, x - width * 0.3, y - tall)
    c.lineTo(x + width * 0.3, y - tall)
    c.quadraticCurveTo(x + width * 0.45, y - tall * 0.25, x + width, y)
    c.fill()
  }
  const pagoda = (c, x, ground, s) => {
    for (let k = 0; k < 4; k++) {
      const width = s * (1.15 - k * 0.2)
      const y = ground - s * 0.85 * k
      c.fillRect(x - width * 0.5, y - s * 0.9, width, s * 0.95)
      roof(c, x, y - s * 0.55, width * 0.95, s * 0.36)
    }
    c.fillRect(x - s * 0.03, ground - s * 4.7, s * 0.06, s * 1.4)
  }
  const torii = (c, x, ground, s) => {
    c.fillRect(x - s * 0.72, ground - s * 1.7, s * 0.14, s * 1.7)
    c.fillRect(x + s * 0.58, ground - s * 1.7, s * 0.14, s * 1.7)
    c.fillRect(x - s * 0.86, ground - s * 1.38, s * 1.72, s * 0.12)
    c.beginPath()
    c.moveTo(x - s * 1.12, ground - s * 1.98)
    c.quadraticCurveTo(x, ground - s * 1.74, x + s * 1.12, ground - s * 1.98)
    c.lineTo(x + s * 1.02, ground - s * 1.66)
    c.lineTo(x - s * 1.02, ground - s * 1.66)
    c.fill()
  }
  const torch = (c, x, y, s) => {
    const halo = c.createRadialGradient(x, y, 0, x, y, s * 3)
    halo.addColorStop(0, "rgba(255,190,100,0.75)")
    halo.addColorStop(0.2, "rgba(255,140,60,0.3)")
    halo.addColorStop(1, "rgba(255,110,40,0)")
    c.fillStyle = halo
    c.fillRect(x - s * 3, y - s * 3, s * 6, s * 6)
    c.fillStyle = "#ffe9b8"
    c.fillRect(x - s * 0.12, y - s * 0.16, s * 0.24, s * 0.32)
  }
  return [
    paintLayer(w, h, 0, (c) => {
      paintSky(c, w, h, theme.sky)
      const noise = seededNoise(11)
      c.fillStyle = "#cfe0ff"
      for (let k = 0; k < 110; k++) {
        c.globalAlpha = 0.15 + noise() * 0.6
        const s = Math.max(1, Math.round(unit * 0.5 * noise()))
        c.fillRect(noise() * w, noise() * h * 0.65, s, s)
      }
      c.globalAlpha = 1
      const mx = w * 0.7
      const my = h * 0.27
      const mr = h * 0.115
      const halo = c.createRadialGradient(mx, my, mr * 0.7, mx, my, mr * 4.6)
      halo.addColorStop(0, "rgba(220,228,255,0.5)")
      halo.addColorStop(0.35, "rgba(150,165,255,0.14)")
      halo.addColorStop(1, "rgba(120,130,255,0)")
      c.fillStyle = halo
      c.fillRect(0, 0, w, h)
      c.fillStyle = "#e9edff"
      c.beginPath()
      c.arc(mx, my, mr, 0, TAU)
      c.fill()
      c.fillStyle = "rgba(170,182,225,0.45)"
      for (const [dx, dy, r] of [[-0.35, -0.2, 0.22], [0.3, 0.25, 0.3], [0.05, -0.5, 0.13], [-0.25, 0.45, 0.15]]) {
        c.beginPath()
        c.arc(mx + dx * mr, my + dy * mr, r * mr, 0, TAU)
        c.fill()
      }
    }),
    paintLayer(w, h, 0.08, (c, lw) => ridge(c, lw, h * 0.72, h * 0.22, 5, "#1c1c4a"), 0.03),
    paintLayer(w, h, 0.18, (c, lw) => {
      ridge(c, lw, h * 0.84, h * 0.1, 23, "#14143a")
      c.fillStyle = "#14143a"
      pagoda(c, lw * 0.26, h * 0.82, h * 0.082)
      pagoda(c, lw * 0.79, h * 0.84, h * 0.062)
    }, 0.08),
    paintLayer(w, h, 0.36, (c, lw) => {
      ridge(c, lw, h * 0.97, h * 0.07, 41, "#0b0b26")
      c.fillStyle = "#0b0b26"
      torii(c, lw * 0.44, h * 0.98, h * 0.16)
      torii(c, lw * 0.86, h * 0.98, h * 0.12)
      for (const at of [0.12, 0.34, 0.54, 0.7, 0.93]) {
        c.fillStyle = "#0b0b26"
        c.fillRect(lw * at - h * 0.006, h * 0.83, h * 0.012, h * 0.17)
        torch(c, lw * at, h * 0.82, h * 0.045)
      }
    }, 0.16),
  ]
}

function paintLab(w, h, theme) {
  return [paintLayer(w, h, 0, (c) => {
    paintSky(c, w, h, theme.sky)
    const pool = c.createRadialGradient(w * 0.62, h * 0.55, 0, w * 0.62, h * 0.55, w * 0.55)
    pool.addColorStop(0, "rgba(60,120,255,0.3)")
    pool.addColorStop(1, "rgba(60,120,255,0)")
    c.fillStyle = pool
    c.fillRect(0, 0, w, h)
  })]
}

function paintStudio(w, h, theme) {
  return [paintLayer(w, h, 0, (c) => {
    paintSky(c, w, h, theme.sky)
    const pool = c.createRadialGradient(w / 2, h * 0.45, 0, w / 2, h * 0.45, Math.max(w, h) * 0.6)
    pool.addColorStop(0, "rgba(90,130,210,0.22)")
    pool.addColorStop(1, "rgba(90,130,210,0)")
    c.fillStyle = pool
    c.fillRect(0, 0, w, h)
  })]
}

// ---------------------------------------------------------------------------------------------
// Sound: the engine's PCM through WebAudio

class Speaker {
  constructor() {
    this.context = null
    this.buffers = []
    this.lastPlayed = new Array(SFX.COUNT).fill(-1)
    this.muted = false
    this.volume = 0.55
  }

  /** Browsers only start audio from a user gesture, so call this from one. */
  unlock(engine) {
    const AudioContext = globalThis.AudioContext ?? globalThis.webkitAudioContext
    if (!AudioContext || !engine) return
    if (!this.context) {
      this.context = new AudioContext({ latencyHint: "interactive" })
      const rate = this.context.sampleRate
      for (let kind = 0; kind < SFX.COUNT; kind++) {
        const pcm = engine.synth(kind, rate)
        const buffer = this.context.createBuffer(1, pcm.length, rate)
        buffer.copyToChannel(pcm, 0)
        this.buffers.push(buffer)
      }
      this.gain = this.context.createGain()
      const limiter = this.context.createDynamicsCompressor()
      this.gain.connect(limiter)
      limiter.connect(this.context.destination)
    }
    if (this.context.state === "suspended") this.context.resume()
  }

  play(mask) {
    if (!this.context || this.muted || mask === 0 || this.context.state !== "running") return
    const now = this.context.currentTime
    this.gain.gain.value = this.volume
    for (let kind = 0; kind < SFX.COUNT; kind++) {
      if (!(mask & (1 << kind)) || now - this.lastPlayed[kind] < 0.035) continue
      this.lastPlayed[kind] = now
      const source = this.context.createBufferSource()
      source.buffer = this.buffers[kind]
      // Tunes stay in key; one-shots vary so repeats don't sound stamped out.
      const melodic = kind === SFX.COMBO || kind === SFX.WAVE || kind === SFX.FAIL
      source.playbackRate.value = melodic ? 1 : 0.95 + Math.random() * 0.1
      source.connect(this.gain)
      source.start()
    }
  }

  close() {
    this.context?.close()
    this.context = null
  }
}

// ---------------------------------------------------------------------------------------------
// Player

const KEYS = {
  ArrowLeft: BUTTON.LEFT, KeyA: BUTTON.LEFT, ArrowRight: BUTTON.RIGHT, KeyD: BUTTON.RIGHT,
  ArrowUp: BUTTON.UP, KeyW: BUTTON.UP, ArrowDown: BUTTON.DOWN, KeyS: BUTTON.DOWN,
  Space: BUTTON.A, Enter: BUTTON.A, KeyJ: BUTTON.A,
  ShiftLeft: BUTTON.B, ShiftRight: BUTTON.B, KeyK: BUTTON.B, KeyX: BUTTON.B, KeyR: BUTTON.RESET,
}

const isTyping = (target) => target instanceof Element && target.closest("input,textarea,select,[contenteditable]") !== null

/**
 * Runs Myaku on `canvas` and returns a player at once; `player.ready` settles when it is live.
 *
 * Options (all optional):
 *   wasmUrl        URL, ArrayBuffer or WebAssembly.Module. Default "myaku_web.wasm".
 *   gameId         0 pinball, 1 runner, 2 breaker. Default 0. Ignored when `sceneJson` is set.
 *   sceneJson      Scene2D JSON, as text or an object.
 *   seed           Same seed, same game. Default is random.
 *   autoAudio      Unlock sound on the first key or tap. Default true.
 *   attractMode    Let the autopilot play, silently, until someone starts. Default false.
 *   wakeOnInput    In attract mode, a key or tap starts a real game. Default true.
 *   keyboard       Listen for keys on `window`. Default: true, or false in attract mode.
 *   pointer        Listen for pointer events on the canvas. Default true.
 *   autoStart      Drive itself with requestAnimationFrame. Default true. Set false and call
 *                  `player.frame(seconds)` to run inside another render loop, such as Three.js.
 *   autoResize     Match the canvas's CSS size. Default true. Set false for a CanvasTexture.
 *   maxPixelRatio  Cap on device pixel ratio when resizing. Default 2.
 *   onHudUpdate    Called with the HUD object when anything but the clock changes.
 *   onFrame        Called after every drawn frame, e.g. to set `texture.needsUpdate = true`.
 *   onError        Called with load and runtime errors. Default console.error.
 */
export function createMyakuWebPlayer(canvas, options = {}) {
  return new MyakuWebPlayer(canvas, options)
}

function definedOptions(options) {
  const out = {}
  if (!options) return out
  for (const [key, value] of Object.entries(options)) {
    if (value !== undefined) out[key] = value
  }
  return out
}

export class MyakuWebPlayer {
  constructor(canvas, options) {
    const given = definedOptions(options)
    this.canvas = canvas
    this.options = {
      wasmUrl: "myaku_web.wasm", gameId: 0, sceneJson: null, seed: null,
      autoAudio: true, attractMode: false, wakeOnInput: true, keyboard: !given.attractMode, pointer: true,
      autoStart: true, autoResize: true, maxPixelRatio: 2,
      onHudUpdate: null, onFrame: null, onError: (error) => console.error(error),
      ...given,
    }
    this.renderer = new Renderer(canvas)
    this.speaker = new Speaker()
    this.engine = null
    this.hud = null
    this.running = false
    this.attract = this.options.attractMode
    this.keys = 0
    this.taps = 0
    this.pointer = { px: 0, py: 0, down: false, button: 0 }
    this.virtual = { ...NO_INPUT }
    this.virtualPointer = null
    this.source = this.options.sceneJson != null ? { scene: this.options.sceneJson } : { gameId: this.options.gameId }
    this.accumulatorMs = 0
    this.recoveries = 0
    this.cleanup = []
    this.tickFrame = (now) => this.loop(now)
    this.listen()
    this.ready = this.start()
    // The caller hears about failures through onError even if it never awaits `ready`.
    this.ready.catch((error) => this.options.onError(error))
  }

  async start() {
    try {
      const engine = await loadMyakuEngine(this.options.wasmUrl)
      if (this.destroyed) return this
      this.engine = engine
      this.load()
      if (this.options.autoStart) this.play()
      else this.frame(0)
      return this
    } catch (error) {
      this.destroy()
      throw error
    }
  }

  // --- Loading -------------------------------------------------------------------------------

  load() {
    const seed = this.options.seed ?? Math.floor(Math.random() * 0xffffffff)
    if (this.source.scene != null) this.engine.loadScene(this.source.scene)
    else this.engine.loadArcade(this.source.gameId, seed)
    this.hud = this.engine.hud()
    this.pilot = createAutopilot(this.hud.game_id)
    this.renderer.reset()
    this.accumulatorMs = 0
    this.taps = 0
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

  /** Switches to a Scene2D, as JSON text or an object. Throws if Myaku rejects it. */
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

  /** Hands the controls to the autopilot, or to a person in a fresh game. */
  setAttractMode(on) {
    if (this.attract === on) return
    this.attract = on
    this.restart()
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
    this.frame(clampedMs / 1000)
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
    const { engine } = this
    const frameMs = Number.isFinite(dt) ? clamp(dt * 1000, 0, MAX_FRAME_DELTA_MS) : 0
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
      const input = this.attract
        ? this.pilot({ hud, bodies: engine.bodies() })
        : this.readInput()
      engine.setInput(input)
      cues |= engine.step(fixedTickDt)
      this.taps = 0
      hud = engine.hud()
      steps += 1
    }
    if (steps > 0) {
      if (!this.attract) this.speaker.play(cues)
      const changed = hudChanged(this.hud, hud)
      this.hud = hud
      if (changed) this.notify(this.options.onHudUpdate, hud)
    }
    const alpha = clamp(this.accumulatorMs / fixedTickMs, 0, 1)
    engine.setAlpha?.(alpha)
    let renderHud = this.hud
    let bodies
    let particles
    try {
      renderHud = engine.hud()
      bodies = engine.bodies()
      particles = engine.particles()
    } finally {
      engine.setAlpha?.(-1)
    }
    this.renderer.frame({ hud: renderHud, bodies, particles }, frameMs / 1000, { attract: this.attract })
    this.notify(this.options.onFrame, this)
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
    this.ready = loadMyakuEngine(this.options.wasmUrl).then((engine) => {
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
    const ratio = Math.min(globalThis.devicePixelRatio || 1, this.options.maxPixelRatio)
    const w = Math.round(canvas.clientWidth * ratio)
    const h = Math.round(canvas.clientHeight * ratio)
    if (canvas.width !== w || canvas.height !== h) {
      canvas.width = w
      canvas.height = h
    }
  }

  // --- Input ---------------------------------------------------------------------------------

  /**
   * Holds controls from outside the keyboard: touch buttons, a gamepad, a 3D cabinet. Fields:
   * `left right up down a b reset` (booleans), `moveX moveY` (-1..1). Each call replaces the
   * whole state, so call it with `{}` to let go.
   */
  setVirtualInput(input = {}) {
    const bits = [["left", 1], ["right", 2], ["up", 4], ["down", 8], ["a", 16], ["b", 32], ["reset", 64]]
    const buttons = bits.reduce((mask, [name, bit]) => (input[name] ? mask | bit : mask), 0)
    this.press(buttons & ~this.virtual.buttons)
    this.virtual = { ...NO_INPUT, moveX: input.moveX ?? 0, moveY: input.moveY ?? 0, buttons }
  }

  /** Points at the picture: `u`, `v` in 0..1 from its top left, as from a raycast's UV. */
  setVirtualPointer(u, v, down) {
    if (down && !this.virtualPointer?.down) this.press(0, true)
    this.virtualPointer = { px: u * this.canvas.width, py: v * this.canvas.height, down }
  }

  /** Remembers a press until the next frame, so a tap between frames still counts. */
  press(buttons, wake = buttons !== 0) {
    this.taps |= buttons
    if (!wake) return
    if (this.attract && this.options.wakeOnInput) this.setAttractMode(false)
    if (this.options.autoAudio) this.speaker.unlock(this.engine)
  }

  readInput() {
    const pointer = this.virtualPointer ?? this.pointer
    const world = this.renderer.toWorld(pointer.px, pointer.py)
    return {
      moveX: this.virtual.moveX,
      moveY: this.virtual.moveY,
      buttons: this.keys | this.virtual.buttons | this.taps | (pointer.down ? this.pointerButton(pointer) : 0),
      pointerX: world.x,
      pointerY: world.y,
      pointerDown: pointer.down,
    }
  }

  /** Pinball flips the side you touch, or pulls the plunger; the runner jumps. */
  pointerButton(pointer) {
    if (this.hud.game_id === 1) return BUTTON.A
    if (this.hud.game_id !== 0) return 0
    if (this.hud.game_over || this.renderer.toWorld(pointer.px, 0).x > 4.3 || this.ballWaiting()) return BUTTON.A
    return pointer.px < this.canvas.width / 2 ? BUTTON.LEFT : BUTTON.RIGHT
  }

  ballWaiting() {
    const bodies = this.engine.bodies()
    const at = findBody(bodies, ROLE.HERO)
    return at >= 0 && bodies.data[at + 1] > 4.36 && bodies.data[at + 2] < -4.5
  }

  on(target, type, handler, options) {
    target.addEventListener(type, handler, options)
    this.cleanup.push(() => target.removeEventListener(type, handler, options))
  }

  listen() {
    if (this.options.keyboard && typeof window !== "undefined") {
      this.on(window, "keydown", (event) => {
        const bit = KEYS[event.code]
        if (!bit || event.metaKey || event.ctrlKey || event.altKey || isTyping(event.target)) return
        event.preventDefault()
        if (event.repeat) return
        this.keys |= bit
        this.press(bit)
      })
      this.on(window, "keyup", (event) => {
        const bit = KEYS[event.code]
        if (bit) this.keys &= ~bit
      })
      this.on(window, "blur", () => {
        this.keys = 0
        this.pointer.down = false
      })
    }
    if (!this.options.pointer || !this.canvas.addEventListener) return
    const track = (event) => {
      const box = this.canvas.getBoundingClientRect()
      this.pointer.px = ((event.clientX - box.left) / box.width) * this.canvas.width
      this.pointer.py = ((event.clientY - box.top) / box.height) * this.canvas.height
    }
    this.on(this.canvas, "pointerdown", (event) => {
      if (event.button !== 0 && event.pointerType === "mouse") return
      track(event)
      this.canvas.setPointerCapture(event.pointerId)
      const waking = this.attract
      this.press(0, true)
      // The tap that starts a game should not also be its first move.
      this.pointer.down = !waking
    })
    this.on(this.canvas, "pointermove", track)
    for (const type of ["pointerup", "pointercancel"]) {
      this.on(this.canvas, type, (event) => {
        track(event)
        this.pointer.down = false
      })
    }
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
    this.destroyed = true
    this.pause()
    this.detachListeners()
    this.speaker.close()
    this.engine = null
  }
}

const HUD_WATCHED = [
  "game_id", "title", "subtitle", "controls_hint", "score", "best", "combo", "lives", "wave", "body_count",
  "game_over", "status",
]

function hudChanged(before, after) {
  return HUD_WATCHED.some((key) => before[key] !== after[key])
}
