// Headless lifecycle, callback, input, and options tests for both 2D and 3D web players.
// Runs directly under Node 18+ with zero browser dependencies: node apps/web/runtime/player_tests.mjs

import assert from "node:assert/strict"
import { readFile } from "node:fs/promises"
import { createMyakuWebPlayer, FIXED_TICK_MS } from "./myaku-web-player.mjs"
import { createMyakuWeb3DPlayer } from "../../web3d/runtime/myaku-web3d-player.mjs"

const encoder = new TextEncoder()
const decoder = new TextDecoder()

function makeEmitter() {
  const listeners = new Map()
  return {
    addEventListener(type, handler) {
      if (!listeners.has(type)) listeners.set(type, new Set())
      listeners.get(type).add(handler)
    },
    removeEventListener(type, handler) {
      listeners.get(type)?.delete(handler)
    },
    emit(type, event = {}) {
      for (const handler of [...(listeners.get(type) ?? [])]) handler(event)
    },
    listenerCount() {
      let total = 0
      for (const set of listeners.values()) total += set.size
      return total
    },
  }
}

function makeStub2DContext() {
  const gradient = { addColorStop() {} }
  const noop = () => {}
  return new Proxy({}, {
    get(_target, prop) {
      if (prop === "createLinearGradient" || prop === "createRadialGradient") return () => gradient
      if (prop === "measureText") return () => ({ width: 20 })
      if (prop === "getImageData") return () => ({ data: new Uint8ClampedArray(4) })
      return noop
    },
    set() {
      return true
    },
  })
}

function makeStubWebGL2Context() {
  const noop = () => {}
  const constants = { ACTIVE_UNIFORMS: 0x8b86, LINK_STATUS: 0x8b82, COMPILE_STATUS: 0x8b81 }
  return new Proxy(constants, {
    get(target, prop) {
      if (prop in target) return target[prop]
      if (prop === "getProgramParameter") return (_program, pname) => (pname === constants.ACTIVE_UNIFORMS ? 0 : true)
      if (prop === "getShaderParameter") return () => true
      if (prop === "getProgramInfoLog" || prop === "getShaderInfoLog") return () => ""
      if (prop === "getAttribLocation") return () => 0
      if (prop === "getUniformLocation") return () => ({})
      if (prop === "checkFramebufferStatus") return () => 0x8cd5
      if (prop === "createProgram" || prop === "createShader" || prop === "createBuffer" ||
          prop === "createTexture" || prop === "createFramebuffer" || prop === "createVertexArray" ||
          prop === "createRenderbuffer") return () => ({})
      return noop
    },
    set() {
      return true
    },
  })
}

function makeCanvas(kind) {
  const emitter = makeEmitter()
  const captures = []
  const ctx2d = makeStub2DContext()
  const gl2 = makeStubWebGL2Context()
  return {
    ...emitter,
    width: 640,
    height: 360,
    clientWidth: 640,
    clientHeight: 360,
    style: {},
    captures,
    setPointerCapture(id) {
      captures.push(id)
    },
    getBoundingClientRect() {
      return { left: 0, top: 0, width: 640, height: 360 }
    },
    getContext(type) {
      if (kind === "2d" && type === "2d") return ctx2d
      if (kind === "3d" && type === "webgl2") return gl2
      return null
    },
  }
}

function makeStubWasm(kind, options = {}) {
  const memory = new WebAssembly.Memory({ initial: 4 })
  let bump = 1024
  const state = {
    gameId: 0,
    title: kind === "2d" ? "PULSE PINBALL" : "TOWER STRIKE 3D",
    subtitle: "SUB",
    controls_hint: "HINT",
    status: "READY",
    score: 0,
    tick: 0,
    follow: Boolean(options.follow),
    lastError: "",
    sceneCalls: [],
    alphaCalls: [],
    hudReadsWithAlpha: [],
    throwOnStep: Boolean(options.throwOnStep),
    hudOverrides: null,
  }
  const writeString = (ptr, cap, text) => {
    const bytes = encoder.encode(text)
    if (bytes.length > cap) return 0
    new Uint8Array(memory.buffer, ptr, bytes.length).set(bytes)
    return bytes.length
  }
  const currentHud = () => {
    const base = kind === "2d"
      ? {
          game_id: state.gameId,
          title: state.title,
          subtitle: state.subtitle,
          controls_hint: state.controls_hint,
          score: state.score,
          best: state.score,
          combo: 0,
          lives: 3,
          wave: 1,
          tick: state.tick,
          body_count: 1,
          state_hash: state.tick.toString(16).padStart(16, "0"),
          cam_x: 0,
          cam_y: 0,
          cam_zoom: 1,
          view_w: 16,
          view_h: 10,
          shake: 0,
          flash: 0,
          game_over: false,
          status: state.status,
          aim_x: 0,
          aim_y: 0,
          aim_active: false,
          particles: 0,
        }
      : {
          game_id: state.gameId,
          title: state.title,
          subtitle: state.subtitle,
          controls_hint: state.controls_hint,
          status: state.status,
          score: state.score,
          tick: state.tick,
          bodies: 1,
          state_hash: state.tick.toString(16).padStart(16, "0"),
          follow: state.follow,
          cam_x: 0,
          cam_y: 0,
          cam_z: 0,
          cam_yaw: 0,
          cam_pitch: 0.4,
          cam_distance: 14,
          sun_x: -0.5,
          sun_y: -0.7,
          sun_z: -0.4,
          shadow_x: 0,
          shadow_y: 0,
          shadow_z: 0,
          shadow_radius: 14,
          shake_x: 0,
          shake_y: 0,
          shake_roll: 0,
          particles: 0,
          shots: 0,
          toppled: 0,
          total_blocks: 10,
          friction_mode: "high",
          friction: 0.84,
          sweep_summary: "",
          sweeping: false,
          peak_impulse: 0,
        }
    return state.hudOverrides ? { ...base, ...state.hudOverrides } : base
  }
  const loadArcadeOrGame = (id) => {
    if (id > 2) {
      state.lastError = "unknown game"
      return -1
    }
    state.gameId = id
    state.title = kind === "2d"
      ? ["PULSE PINBALL", "SHRINE RUNNER", "GRAVITY BREAKER"][id]
      : ["TOWER STRIKE 3D", "SHRINE MARBLE 3D", "COURTYARD SANDBOX 3D"][id]
    state.subtitle = `SUB_${id}`
    state.controls_hint = `HINT_${id}`
    state.lastError = ""
    return 0
  }
  const loadScene = (ptr, len) => {
    const text = decoder.decode(new Uint8Array(memory.buffer, ptr, len))
    state.sceneCalls.push(text)
    if (text === "" || text === "bad") {
      state.lastError = `rejected scene (${JSON.stringify(text)})`
      return -3
    }
    state.gameId = 3
    state.title = JSON.parse(text).name ?? "SCENE"
    state.lastError = ""
    return 0
  }
  const step = () => {
    if (state.throwOnStep) {
      state.throwOnStep = false
      throw new Error("wasm trap")
    }
    state.tick += 1
    return 0
  }
  const setAlpha = (alpha) => {
    state.alphaCalls.push(alpha)
  }
  const getHud = (ptr, cap) => {
    if (state.alphaCalls.length > 0) state.hudReadsWithAlpha.push(state.alphaCalls[state.alphaCalls.length - 1])
    return writeString(ptr, cap, JSON.stringify(currentHud()))
  }
  const lastError = (ptr, cap) => writeString(ptr, cap, state.lastError)
  const copyBodies = () => 1
  const copyParticles = () => 0
  const synth = () => 0
  const alloc = (bytes) => {
    const ptr = bump
    bump += Math.max(16, Math.ceil(bytes / 16) * 16)
    if (bump > memory.buffer.byteLength) memory.grow(Math.ceil((bump - memory.buffer.byteLength) / 65536))
    return ptr
  }
  const prefix = kind === "2d" ? "myaku_web" : "myaku_web3d"
  const exports = {
    memory,
    blood_alloc: alloc,
    blood_free() {},
    [`${prefix}_load_scene_json`]: loadScene,
    [`${prefix}_set_input`]() {},
    [`${prefix}_step`]: step,
    [`${prefix}_set_alpha`]: setAlpha,
    [`${prefix}_copy_bodies`]: copyBodies,
    [`${prefix}_copy_particles`]: copyParticles,
    [`${prefix}_get_hud_json`]: getHud,
    [`${prefix}_last_error`]: lastError,
    [`${prefix}_synth_sfx`]: synth,
  }
  if (kind === "2d") exports.myaku_web_load_arcade = loadArcadeOrGame
  else exports.myaku_web3d_load_game = loadArcadeOrGame
  return { exports, state }
}

const origWindow = globalThis.window
const origDocument = globalThis.document
const origElement = globalThis.Element
const origRAF = globalThis.requestAnimationFrame
const origCAF = globalThis.cancelAnimationFrame
const origInstantiate = WebAssembly.instantiate

const stubWindow = makeEmitter()
globalThis.window = stubWindow
globalThis.document = {
  activeElement: null,
  createElement: () => makeCanvas("2d"),
}
globalThis.Element = class Element {}
globalThis.requestAnimationFrame = () => 1
globalThis.cancelAnimationFrame = () => {}

async function withStubbedWasm(stubs, fn) {
  let index = 0
  WebAssembly.instantiate = async () => {
    const next = stubs[Math.min(index, stubs.length - 1)]
    index += 1
    return { instance: { exports: next.exports } }
  }
  try {
    return await fn()
  } finally {
    WebAssembly.instantiate = origInstantiate
  }
}

const flush = () => new Promise((resolve) => setTimeout(resolve, 0))

async function test(name, fn) {
  const before = stubWindow.listenerCount()
  await fn()
  assert.equal(stubWindow.listenerCount(), before, `${name}: leaked window listeners`)
  console.log(`pass  ${name}`)
}

try {
  // --- 2D player tests ---
  await test("2D S4-B09 + S4-B34: failed scene load clears engine and cleans listeners", async () => {
    const stub = makeStubWasm("2d")
    const canvas = makeCanvas("2d")
    const errors = []
    await withStubbedWasm([stub], async () => {
      const player = createMyakuWebPlayer(canvas, {
        wasmUrl: new ArrayBuffer(8),
        sceneJson: "bad",
        autoStart: false,
        onError: (err) => errors.push(err),
      })
      await assert.rejects(() => player.ready, /rejected scene/)
      await flush()
      assert.equal(player.engine, null)
      assert.equal(errors.length, 1)
      assert.equal(canvas.listenerCount(), 0)
      assert.equal(stubWindow.listenerCount(), 0)
    })
  })

  await test("2D S4-B34: empty sceneJson is passed to loadScene rather than falling back to game 0", async () => {
    const stub = makeStubWasm("2d")
    const canvas = makeCanvas("2d")
    const errors = []
    await withStubbedWasm([stub], async () => {
      const player = createMyakuWebPlayer(canvas, {
        wasmUrl: new ArrayBuffer(8),
        sceneJson: "",
        autoStart: false,
        onError: (err) => errors.push(err),
      })
      await assert.rejects(() => player.ready, /rejected scene/)
      await flush()
      assert.deepEqual(stub.state.sceneCalls, [""])
      assert.equal(player.engine, null)
      assert.equal(errors.length, 1)
      assert.equal(canvas.listenerCount(), 0)
    })
  })

  await test("2D S4-B34: explicit undefined options preserve defaults", async () => {
    const stub = makeStubWasm("2d")
    const canvas = makeCanvas("2d")
    await withStubbedWasm([stub], async () => {
      const player = createMyakuWebPlayer(canvas, {
        wasmUrl: new ArrayBuffer(8),
        gameId: undefined,
        sceneJson: undefined,
        seed: undefined,
        keyboard: undefined,
        attractMode: undefined,
        onError: undefined,
        autoStart: false,
      })
      await player.ready
      assert.equal(player.options.gameId, 0)
      assert.equal(player.options.sceneJson, null)
      assert.equal(player.options.seed, null)
      assert.equal(player.options.keyboard, true)
      assert.equal(player.options.attractMode, false)
      assert.equal(typeof player.options.onError, "function")
      assert.equal(player.hud.game_id, 0)
      player.destroy()
    })
  })

  await test("2D S4-B10: load and HUD text changes emit onHudUpdate", async () => {
    const stub = makeStubWasm("2d")
    const canvas = makeCanvas("2d")
    const updates = []
    await withStubbedWasm([stub], async () => {
      const player = createMyakuWebPlayer(canvas, {
        wasmUrl: new ArrayBuffer(8),
        autoStart: false,
        onHudUpdate: (hud) => updates.push({ title: hud.title, subtitle: hud.subtitle, hint: hud.controls_hint }),
      })
      await player.ready
      assert.equal(updates.length, 1)
      assert.equal(updates[0].title, "PULSE PINBALL")

      player.loadGame(1)
      assert.equal(updates.length, 2)
      assert.equal(updates[1].title, "SHRINE RUNNER")

      for (const field of ["title", "subtitle", "controls_hint"]) {
        stub.state[field] = `NEW_${field}`
        player.frame(1 / 60)
        assert.equal(updates.length, 3 + ["title", "subtitle", "controls_hint"].indexOf(field), `${field} did not trigger onHudUpdate`)
      }
      player.destroy()
    })
  })

  await test("2D S4-B11: callback throws report to onError without recovery; wasm throws still recover", async () => {
    const first = makeStubWasm("2d")
    const second = makeStubWasm("2d")
    const canvas = makeCanvas("2d")
    const errors = []
    let throwFrame = true
    let throwHud = true
    await withStubbedWasm([first, second], async () => {
      const player = createMyakuWebPlayer(canvas, {
        wasmUrl: new ArrayBuffer(8),
        autoStart: false,
        onHudUpdate: () => {
          if (throwHud) {
            throwHud = false
            throw new Error("hud callback boom")
          }
        },
        onFrame: () => {
          if (throwFrame) {
            throwFrame = false
            throw new Error("frame callback boom")
          }
        },
        onError: (err) => errors.push(err.message),
      })
      await player.ready
      assert.deepEqual(errors, ["hud callback boom", "frame callback boom"])
      assert.equal(player.recoveries, 0)
      assert.ok(player.engine !== null)

      player.frame(1 / 60)
      assert.equal(player.hud.tick, 1)
      assert.equal(player.recoveries, 0)

      // Real callback throw during advance on a HUD change still does not recover.
      throwHud = true
      first.state.title = "CHANGED"
      player.frame(1 / 60)
      assert.equal(errors.at(-1), "hud callback boom")
      assert.equal(player.recoveries, 0)
      assert.equal(player.hud.tick, 2)

      // Real wasm step throw must trigger recovery.
      first.state.throwOnStep = true
      player.frame(1 / 60)
      assert.equal(player.recoveries, 1)
      assert.equal(errors.at(-1), "wasm trap")
      await player.ready
      assert.ok(player.engine !== null)
      assert.equal(player.hud.tick, 0)
      player.destroy()
    })
  })

  await test("2D S4-B33 + S4-B08: ignores non-primary mouse buttons and sandwiches setAlpha", async () => {
    const stub = makeStubWasm("2d")
    const canvas = makeCanvas("2d")
    await withStubbedWasm([stub], async () => {
      const player = createMyakuWebPlayer(canvas, { wasmUrl: new ArrayBuffer(8), autoStart: false })
      await player.ready

      canvas.emit("pointerdown", { button: 2, pointerType: "mouse", pointerId: 10, clientX: 50, clientY: 50 })
      canvas.emit("pointerdown", { button: 1, pointerType: "mouse", pointerId: 11, clientX: 50, clientY: 50 })
      assert.deepEqual(canvas.captures, [])
      assert.equal(player.pointer.down, false)

      canvas.emit("pointerdown", { button: 0, pointerType: "mouse", pointerId: 12, clientX: 50, clientY: 50 })
      assert.deepEqual(canvas.captures, [12])
      assert.equal(player.pointer.down, true)

      stub.state.alphaCalls.length = 0
      stub.state.hudReadsWithAlpha.length = 0
      player.frame(1 / 120)
      assert.equal(stub.state.alphaCalls.length, 2)
      assert.ok(Math.abs(stub.state.alphaCalls[0] - 0.5) < 1e-6)
      assert.equal(stub.state.alphaCalls[1], -1)
      assert.ok(Math.abs(stub.state.hudReadsWithAlpha[0] - 0.5) < 1e-6)
      assert.ok(FIXED_TICK_MS > 16)
      player.destroy()
    })
  })

  // --- 3D player tests ---
  await test("3D S4-B09 + S4-B34: failed scene load clears engine, destroys renderer, and cleans listeners", async () => {
    const stub = makeStubWasm("3d")
    const canvas = makeCanvas("3d")
    const errors = []
    await withStubbedWasm([stub], async () => {
      const player = createMyakuWeb3DPlayer(canvas, {
        wasmUrl: new ArrayBuffer(8),
        sceneJson: "bad",
        autoStart: false,
        onError: (err) => errors.push(err),
      })
      await assert.rejects(() => player.ready, /rejected scene/)
      await flush()
      assert.equal(player.engine, null)
      assert.equal(player.renderer, null)
      assert.equal(errors.length, 1)
      assert.equal(canvas.listenerCount(), 0)
      assert.equal(stubWindow.listenerCount(), 0)
    })
  })

  await test("3D S4-B34: empty sceneJson and undefined options are handled accurately", async () => {
    const badStub = makeStubWasm("3d")
    const badCanvas = makeCanvas("3d")
    await withStubbedWasm([badStub], async () => {
      const player = createMyakuWeb3DPlayer(badCanvas, {
        wasmUrl: new ArrayBuffer(8),
        sceneJson: "",
        autoStart: false,
        onError: () => {},
      })
      await assert.rejects(() => player.ready, /rejected scene/)
      assert.deepEqual(badStub.state.sceneCalls, [""])
      assert.equal(player.engine, null)
      assert.equal(badCanvas.listenerCount(), 0)
    })

    const okStub = makeStubWasm("3d")
    const okCanvas = makeCanvas("3d")
    await withStubbedWasm([okStub], async () => {
      const player = createMyakuWeb3DPlayer(okCanvas, {
        wasmUrl: new ArrayBuffer(8),
        gameId: undefined,
        sceneJson: undefined,
        seed: undefined,
        lighting: undefined,
        onError: undefined,
        autoStart: false,
      })
      await player.ready
      assert.equal(player.options.gameId, 0)
      assert.equal(player.options.seed, 1)
      assert.equal(player.options.lighting, "day")
      assert.equal(typeof player.options.onError, "function")
      player.destroy()
    })
  })

  await test("3D S4-B11: callback throws report to onError without recovery; wasm throws still recover", async () => {
    const first = makeStubWasm("3d")
    const second = makeStubWasm("3d")
    const canvas = makeCanvas("3d")
    const errors = []
    let throwFrame = true
    let throwHud = true
    await withStubbedWasm([first, second], async () => {
      const player = createMyakuWeb3DPlayer(canvas, {
        wasmUrl: new ArrayBuffer(8),
        autoStart: false,
        onHudUpdate: () => {
          if (throwHud) {
            throwHud = false
            throw new Error("3d hud boom")
          }
        },
        onFrame: () => {
          if (throwFrame) {
            throwFrame = false
            throw new Error("3d frame boom")
          }
        },
        onError: (err) => errors.push(err.message),
      })
      await player.ready
      assert.deepEqual(errors, ["3d hud boom", "3d frame boom"])
      assert.equal(player.recoveries, 0)
      assert.ok(player.engine !== null)

      throwHud = true
      first.state.title = "CHANGED 3D"
      player.frame(1 / 60)
      assert.equal(errors.at(-1), "3d hud boom")
      assert.equal(player.recoveries, 0)
      assert.equal(player.hud.tick, 1)

      first.state.throwOnStep = true
      player.frame(1 / 60)
      assert.equal(player.recoveries, 1)
      assert.equal(errors.at(-1), "wasm trap")
      await player.ready
      assert.ok(player.engine !== null)
      assert.equal(player.hud.tick, 0)
      player.destroy()
    })
  })

  await test("3D S4-B33 + S4-B08: captures pointer in attract mode and sandwiches setAlpha with follow HUD", async () => {
    const stub = makeStubWasm("3d", { follow: true })
    const canvas = makeCanvas("3d")
    await withStubbedWasm([stub], async () => {
      const player = createMyakuWeb3DPlayer(canvas, {
        wasmUrl: new ArrayBuffer(8),
        attractMode: true,
        autoStart: false,
      })
      await player.ready

      canvas.emit("pointerdown", { button: 2, pointerType: "mouse", pointerId: 20, clientX: 50, clientY: 50 })
      assert.deepEqual(canvas.captures, [])
      canvas.emit("pointerdown", { button: 0, pointerType: "mouse", pointerId: 21, clientX: 50, clientY: 50 })
      assert.deepEqual(canvas.captures, [21])

      stub.state.alphaCalls.length = 0
      stub.state.hudReadsWithAlpha.length = 0
      player.frame(1 / 120)
      assert.equal(stub.state.alphaCalls.length, 2)
      assert.ok(Math.abs(stub.state.alphaCalls[0] - 0.5) < 1e-6)
      assert.equal(stub.state.alphaCalls[1], -1)
      assert.ok(Math.abs(stub.state.hudReadsWithAlpha[0] - 0.5) < 1e-6)
      player.destroy()
    })
  })

  await test("index.html S4-B31 + S4-B32 guards are in place", async () => {
    const html2d = await readFile(new URL("./index.html", import.meta.url), "utf8")
    assert.match(html2d, /let failed = false/)
    assert.match(html2d, /if \(!failed\)\s*\{[\s\S]*createMyakuWebPlayer\(/)

    const html3d = await readFile(new URL("../../web3d/runtime/index.html", import.meta.url), "utf8")
    assert.match(html3d, /import \{[^}]*LIGHTING[^}]*\}/)
    assert.match(html3d, /Object\.values\(LIGHTING\)\.includes\(rawLight\)\s*\?\s*rawLight\s*:\s*LIGHTING\.DAY/)
    assert.match(html3d, /let failed = false/)
    assert.match(html3d, /if \(!failed\)\s*\{[\s\S]*createMyakuWeb3DPlayer\(/)
  })

  console.log("ok: player tests passed")
} finally {
  globalThis.window = origWindow
  globalThis.document = origDocument
  globalThis.Element = origElement
  globalThis.requestAnimationFrame = origRAF
  globalThis.cancelAnimationFrame = origCAF
  WebAssembly.instantiate = origInstantiate
}
