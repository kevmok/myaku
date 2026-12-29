// Headless proof that a built myaku_web3d.wasm plays: bun smoke3d.mjs myaku_web3d.wasm [scene.json ...]
// Also runs under Node 18+. Exits 1 on the first broken promise.

import { readFile } from "node:fs/promises"
import { makeCanvas } from "../../web/runtime/test_canvas.mjs"
import {
  ACTION, BODY_STRIDE, BUTTON_3D, FIXED_TICK_HZ, FIXED_TICK_MS, GAMES_3D, MAX_FRAME_DELTA_MS, PARTICLE_STRIDE, ROLE_3D,
  SCENE_3D_GAME_ID, SFX_3D, createMyakuWeb3DPlayer, loadMyaku3DEngine,
} from "./myaku-web3d-player.mjs"

const [wasmPath, ...scenePaths] = process.argv.slice(2)
if (!wasmPath) {
  console.error("usage: smoke3d.mjs myaku_web3d.wasm [scene.json ...]")
  process.exit(2)
}

const TICKS = 300
const DT = 1 / 60
const SHARED_KEYS = [
  "game_id", "title", "subtitle", "status", "controls_hint", "score", "tick", "bodies", "state_hash", "follow",
  "cam_x", "cam_y", "cam_z", "cam_yaw", "cam_pitch", "cam_distance", "sun_x", "sun_y", "sun_z",
  "shadow_x", "shadow_y", "shadow_z", "shadow_radius", "shake_x", "shake_y", "shake_roll", "particles",
]
const GAME_KEYS = [
  ["shots", "toppled", "total_blocks", "friction_mode", "sweep_summary", "peak_impulse"],
  ["collected", "total_orbs", "speed_mps", "elapsed_s", "completed"],
  ["spawn_kind", "lighting", "dynamic_count"],
  ["undrawn"],
]

function expect(condition, message) {
  if (!condition) throw new Error(message)
}

const wasm = await readFile(wasmPath)
const module = await WebAssembly.compile(wasm)
expect(WebAssembly.Module.imports(module).length === 0, "the module must import nothing")
const names = WebAssembly.Module.exports(module).map((e) => e.name)
for (const name of [
  "memory", "blood_alloc", "blood_free", "myaku_web3d_load_game", "myaku_web3d_load_scene_json", "myaku_web3d_set_input",
  "myaku_web3d_step", "myaku_web3d_set_alpha", "myaku_web3d_copy_bodies", "myaku_web3d_copy_particles",
  "myaku_web3d_get_hud_json", "myaku_web3d_last_error", "myaku_web3d_synth_sfx",
]) expect(names.includes(name), `missing export ${name}`)
console.log(`wasm      ${wasm.length} bytes, 0 imports, ${names.length} exports`)

function checkFrame(engine, hud) {
  for (const key of [...SHARED_KEYS, ...GAME_KEYS[hud.game_id]]) expect(key in hud, `HUD lacks ${key}`)
  expect(/^[0-9a-f]{16}$/.test(hud.state_hash), `bad state hash ${hud.state_hash}`)
  const bodies = engine.bodies()
  expect(bodies.count > 0 && bodies.data.length === bodies.count * BODY_STRIDE, "no bodies")
  expect(bodies.data.every(Number.isFinite), "a body value is not finite")
  const particles = engine.particles()
  expect(particles.data.length === particles.count * PARTICLE_STRIDE, "bad particle rows")
  expect(particles.data.every(Number.isFinite), "a particle value is not finite")
}

/** How far the farthest row is from where it first appeared. `homes` remembers, row by row. */
function farthest(homes, { count, data }) {
  let most = 0
  for (let i = 0; i < count; i++) {
    const at = i * BODY_STRIDE
    const home = (homes[i] ??= [data[at], data[at + 1], data[at + 2]])
    most = Math.max(most, Math.hypot(data[at] - home[0], data[at + 1] - home[1], data[at + 2] - home[2]))
  }
  return most
}

/** Lets the game play itself for TICKS ticks. The same arguments must give the same answer. */
function play(engine, load, checked) {
  load(engine)
  const dt = 1 / engine.hud().tick_rate
  const homes = []
  let cues = 0
  let particles = 0
  let slowest = 0
  let moved = 0
  for (let i = 0; i < TICKS; i++) {
    engine.setInput({ buttons: BUTTON_3D.AUTOPILOT })
    const from = performance.now()
    cues |= engine.step(dt)
    slowest = Math.max(slowest, performance.now() - from)
    if (!checked) continue
    checkFrame(engine, engine.hud())
    particles = Math.max(particles, engine.particles().count)
    moved = Math.max(moved, farthest(homes, engine.bodies()))
  }
  return { hud: engine.hud(), cues, particles, moved, slowest }
}

const cueNames = Object.keys(SFX_3D)
const listCues = (mask) => cueNames.filter((name) => name !== "COUNT" && mask & (1 << SFX_3D[name])).join(" ").toLowerCase()

/** Nothing a player can mash should trap or make a NaN. */
function mash(engine, ticks) {
  let noise = 12345
  const random = () => (noise = (Math.imul(noise, 1103515245) + 12345) >>> 0) / 4294967296
  const spread = (size) => (random() - 0.5) * size
  for (let i = 0; i < ticks; i++) {
    engine.setInput({
      moveX: spread(4), moveY: spread(4), buttons: random() * 16, yaw: spread(20),
      ray: [spread(20), random() * 12, spread(20), spread(2), spread(2) - 0.6, spread(2)],
      // Every few ticks, any action but a reset, so the clutter builds up.
      action: random() < 0.2 ? [ACTION.PRIMARY, 3, 5, 6, 10, 11, 12][Math.floor(random() * 7)] : ACTION.NONE,
    })
    engine.step(random() * 0.04)
    if (i % 20 === 0) checkFrame(engine, engine.hud())
  }
  engine.setInput({ moveX: NaN, moveY: Infinity, yaw: NaN, ray: [NaN, 0, 0, 0, Infinity, 0], action: ACTION.PRIMARY })
  for (const dt of [NaN, -1, Infinity, 0, 1e9]) engine.step(dt)
  checkFrame(engine, engine.hud())
}

for (const { id, title } of GAMES_3D) {
  const engine = await loadMyaku3DEngine(module)
  const load = (e) => e.loadGame(id, 7)
  const first = play(engine, load, true)
  const second = play(await loadMyaku3DEngine(module), load, false)
  const { hud, moved, cues, particles } = first
  expect(hud.game_id === id && hud.title === title, `${title}: wrong HUD`)
  expect(hud.tick_rate === FIXED_TICK_HZ, `${title}: wrong tick rate`)
  expect(hud.tick === TICKS, `${title}: ran ${hud.tick} ticks, not ${TICKS}`)
  expect(moved > 1, `${title}: nothing moved more than ${moved.toFixed(2)} m`)
  expect(hud.score > 0, `${title}: scored nothing in ${TICKS} ticks`)
  expect(cues !== 0 && particles > 0, `${title}: silent or without particles`)
  expect(JSON.stringify(hud) === JSON.stringify(second.hud), `${title}: the same seed and inputs diverged`)
  console.log(`${title.padEnd(22)}${TICKS} ticks, score ${hud.score}, ${hud.bodies} bodies, moved ${moved.toFixed(1)} m, slowest tick ${second.slowest.toFixed(1)} ms, hash ${hud.state_hash} replayed, cues: ${listCues(cues)}`)

  engine.loadGame(id, 99)
  mash(engine, 1500)
  engine.setInput({ action: ACTION.RESET })
  for (let i = 0; i < 3; i++) engine.step(DT)
  expect(engine.hud().score === 0, `${title}: reset kept the score`)
}

{
  const engine = await loadMyaku3DEngine(module)
  engine.loadGame(0, 7)
  engine.setInput({ action: ACTION.AGENT_SWEEP })
  for (let i = 0; i < 200; i++) {
    engine.step(DT)
    engine.setInput()
  }
  const { sweep_summary: summary, shots } = engine.hud()
  expect(/^Sweep: f=0\.22 \(\d+ fell\) · f=0\.50 \(\d+ fell\) · f=0\.84 \(\d+ fell ✓\)$/.test(summary), `odd sweep: ${summary}`)
  expect(shots === 1, "the sweep fired no demo shot")
  console.log(`agent     ${summary}`)

  // The autopilot must be able to finish the course, or attract mode never shows the ending.
  engine.loadGame(1, 7)
  for (let i = 0; i < 1800 && !engine.hud().completed; i++) {
    engine.setInput({ buttons: BUTTON_3D.AUTOPILOT })
    engine.step(DT)
  }
  const run = engine.hud()
  expect(run.completed && run.collected === run.total_orbs, `the marble stopped at ${run.collected} lanterns`)
  console.log(`marble    course finished in ${run.elapsed_s} s with ${run.collected} of ${run.total_orbs} lanterns and ${run.falls} falls`)
}

for (const path of scenePaths) {
  const text = await readFile(path, "utf8")
  const authored = JSON.parse(text)
  const engine = await loadMyaku3DEngine(module)
  const load = (e) => e.loadScene(text)
  load(engine)
  const start = engine.hud()
  expect(start.game_id === SCENE_3D_GAME_ID && start.title === authored.name, `${path}: wrong HUD`)
  expect(start.tick_rate === authored.tick_rate, `${path}: wrong tick rate`)
  // Prefabs may make an entity visual-only, so the JSON alone only bounds the count.
  expect(start.bodies > 0 && start.bodies <= authored.entities.length, `${path}: ${start.bodies} bodies for ${authored.entities.length} entities`)
  const { hud, moved } = play(engine, load, true)
  const again = play(await loadMyaku3DEngine(module), load, false)
  expect(JSON.stringify(hud) === JSON.stringify(again.hud), `${path}: the replay diverged`)
  const { count, data } = engine.bodies()
  const balls = Array.from({ length: count }, (_, i) => data[i * BODY_STRIDE + 17]).filter((role) => role === ROLE_3D.BALL)
  expect(balls.length > 0, `${path}: no ball was thrown`)
  mash(engine, 600)
  engine.setInput({ action: ACTION.RESET })
  engine.step(1 / start.tick_rate)
  expect(engine.hud().bodies === start.bodies, `${path}: reset left ${engine.hud().bodies} bodies`)
  console.log(`scene     ${authored.name}: ${start.bodies} bodies, ${TICKS} ticks, moved ${moved.toFixed(1)} m, hash ${hud.state_hash} replayed`)
  if (start.undrawn > 0) {
    console.warn(`warning   ${authored.name}: ${start.undrawn} of ${authored.entities.length} entities are mesh-only and will not be drawn; this player loads no .glb files`)
  }
}

{
  const engine = await loadMyaku3DEngine(module)
  engine.loadGame(0, 1)
  for (const bad of ["", "{", '{"schema_version":1}', "\ud800"]) {
    let message = ""
    try {
      engine.loadScene(bad)
    } catch (error) {
      message = error.message
    }
    expect(message.length > 10, `a bad scene was accepted: ${JSON.stringify(bad)}`)
  }
  expect(engine.hud().game_id === 0, "a bad scene replaced the running game")

  const peaks = []
  for (const name of cueNames.filter((n) => n !== "COUNT")) {
    for (const rate of [44100, 48000]) {
      const pcm = engine.synth(SFX_3D[name], rate)
      const peak = pcm.reduce((most, v) => Math.max(most, Math.abs(v)), 0)
      const rms = Math.sqrt(pcm.reduce((sum, v) => sum + v * v, 0) / pcm.length)
      expect(pcm.length > rate * 0.05 && pcm.every(Number.isFinite), `cue ${name}: bad PCM`)
      expect(peak > 0.15 && peak <= 1 && rms > 0.01, `cue ${name}: peak ${peak}, rms ${rms}`)
      if (rate === 48000) peaks.push(`${name.toLowerCase()} ${peak.toFixed(2)}`)
    }
  }
  expect(engine.synth(99).length === 0, "an unknown cue made sound")
  console.log(`synth     ${peaks.length} cues at 48 kHz, peaks: ${peaks.join(", ")}`)
}

// Verify fixed-tick accumulator parity across 60 / 120 / 144 / 240 Hz displays.
{
  const runAtHz = async (hz, seconds) => {
    const engine = await loadMyaku3DEngine(module)
    engine.loadGame(0, 7)
    let accMs = 0
    const frameMs = Math.min(1000 / hz, MAX_FRAME_DELTA_MS)
    for (let f = 0; f < hz * seconds; f++) {
      accMs += frameMs
      while (accMs + 1e-6 >= FIXED_TICK_MS) {
        accMs -= FIXED_TICK_MS
        engine.setInput({ buttons: BUTTON_3D.AUTOPILOT })
        engine.step(1 / FIXED_TICK_HZ)
      }
    }
    return engine.hud()
  }
  const ref = await runAtHz(60, 2)
  expect(ref.tick === 120, `60 Hz ran ${ref.tick} ticks instead of 120`)
  for (const hz of [120, 144, 240]) {
    const cur = await runAtHz(hz, 2)
    expect(cur.tick === ref.tick && cur.state_hash === ref.state_hash, `${hz} Hz diverged from 60 Hz (${cur.tick} vs ${ref.tick}, ${cur.state_hash} vs ${ref.state_hash})`)
  }
  console.log(`parity    60/120/144/240 Hz -> ${ref.tick} ticks, hash ${ref.state_hash}`)
}

// Exercise the real player input loop, including frames with zero or multiple marble ticks.
{
  const roll = async (hz) => {
    const player = createMyakuWeb3DPlayer(makeCanvas("3d"), {
      wasmUrl: module, gameId: 1, seed: 7, autoStart: false, autoAudio: false,
    })
    await player.ready
    try {
      const initialYaw = player.hud.cam_yaw
      player.setVirtualInput({ up: true, right: true })
      for (let frame = 0; frame < 2 * hz; frame++) player.frame(1 / hz)
      expect(player.recoveries === 0 && player.hud.tick === 120, `${hz} Hz: incomplete marble run`)
      expect(Math.abs(player.camera.steeringYaw - initialYaw) > 0.01, `${hz} Hz: marble steering never turned`)
      return player.hud.state_hash
    } finally {
      player.destroy()
    }
  }
  const hash = await roll(60)
  for (const hz of [30, 120, 144]) {
    const actual = await roll(hz)
    expect(actual === hash, `${hz} Hz marble steering diverged from 60 Hz (${actual} vs ${hash})`)
  }
  console.log(`steering  30/60/120/144 Hz -> 120 marble ticks, hash ${hash}`)
}

// Verify 3D presentation alpha interpolation without changing state_hash.
{
  const engine = await loadMyaku3DEngine(module)
  engine.loadGame(1, 7)
  engine.setInput({ buttons: BUTTON_3D.UP })
  for (let i = 0; i < 20; i++) engine.step(DT)
  const baseHash = engine.hud().state_hash
  const sample = (alpha) => {
    engine.setAlpha(alpha)
    const hud = engine.hud()
    const bodies = engine.bodies()
    const data = bodies.data.slice()
    engine.setAlpha(-1)
    return { hud, count: bodies.count, data }
  }
  const s0 = sample(0)
  const s5 = sample(0.5)
  const s1 = sample(1)
  expect(s0.hud.state_hash === baseHash && s5.hud.state_hash === baseHash && s1.hud.state_hash === baseHash, "setAlpha changed state_hash")
  expect(s0.count === s5.count && s5.count === s1.count, "body count changed with alpha")
  let moved = 0
  for (let i = 0; i < s0.count; i++) {
    const at = i * BODY_STRIDE
    const dz = s1.data[at + 2] - s0.data[at + 2]
    if (Math.abs(dz) > 0.005) {
      expect(Math.abs(s5.data[at + 2] - (s0.data[at + 2] + s1.data[at + 2]) * 0.5) < 1e-3, "alpha 0.5 body position was not midway")
      moved += 1
    }
  }
  expect(moved > 0, "alpha 0 and 1 gave identical 3D poses")
  expect(Math.abs(s1.hud.cam_z - s0.hud.cam_z) > 0.005, "alpha 0 and 1 gave identical follow cam_z")
  expect(Math.abs(s5.hud.cam_z - (s0.hud.cam_z + s1.hud.cam_z) * 0.5) < 2e-3, "alpha 0.5 follow cam_z was not midway")
  console.log(`interp    alpha 0/0.5/1 smooth across ${moved} moving 3D bodies and follow camera`)
}

console.log("ok: web3d smoke passed")
