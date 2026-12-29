// Headless proof that a built myaku_web.wasm plays: bun smoke.mjs myaku_web.wasm [scene.json ...]
// Also runs under Node 18+. Exits 1 on the first broken promise.

import { readFile } from "node:fs/promises"
import {
  BODY_STRIDE, BUTTON, FIXED_TICK_HZ, FIXED_TICK_MS, GAMES, MAX_FRAME_DELTA_MS, PARTICLE_STRIDE, ROLE, SCENE_GAME_ID,
  SFX, createAutopilot, loadMyakuEngine,
} from "./myaku-web-player.mjs"

const [wasmPath, ...scenePaths] = process.argv.slice(2)
if (!wasmPath) {
  console.error("usage: smoke.mjs myaku_web.wasm [scene.json ...]")
  process.exit(2)
}

const TICKS = 300
const HUD_KEYS = [
  "game_id", "title", "subtitle", "score", "best", "combo", "lives", "wave", "tick", "body_count", "state_hash",
  "cam_x", "cam_y", "cam_zoom", "shake", "flash", "game_over", "status", "controls_hint", "aim_x", "aim_y", "aim_active",
]

function expect(condition, message) {
  if (!condition) throw new Error(message)
}

const wasm = await readFile(wasmPath)
const module = await WebAssembly.compile(wasm)
expect(WebAssembly.Module.imports(module).length === 0, "the module must import nothing")
const names = WebAssembly.Module.exports(module).map((e) => e.name)
for (const name of [
  "memory", "blood_alloc", "blood_free", "myaku_web_load_scene_json", "myaku_web_load_arcade", "myaku_web_set_input",
  "myaku_web_step", "myaku_web_set_alpha", "myaku_web_copy_bodies", "myaku_web_copy_particles", "myaku_web_get_hud_json",
  "myaku_web_synth_sfx", "myaku_web_last_error",
]) expect(names.includes(name), `missing export ${name}`)
console.log(`wasm       ${wasm.length} bytes, 0 imports, ${names.length} exports`)

function checkFrame(engine, hud) {
  for (const key of HUD_KEYS) expect(key in hud, `HUD lacks ${key}`)
  expect(/^[0-9a-f]{16}$/.test(hud.state_hash), `bad state hash ${hud.state_hash}`)
  const bodies = engine.bodies()
  expect(bodies.count > 0 && bodies.data.length === bodies.count * BODY_STRIDE, "no bodies")
  expect(bodies.data.every(Number.isFinite), "a body value is not finite")
  const particles = engine.particles()
  expect(particles.data.length === particles.count * PARTICLE_STRIDE, "bad particle rows")
  expect(particles.data.every(Number.isFinite), "a particle value is not finite")
}

/** Plays `ticks` ticks and returns what happened. The same arguments must give the same answer. */
function play(engine, gameId, seed, ticks) {
  engine.loadArcade(gameId, seed)
  const pilot = createAutopilot(gameId)
  let hud = engine.hud()
  let cues = 0
  let particles = 0
  let path = 0
  let last = null
  for (let i = 0; i < ticks; i++) {
    engine.setInput(pilot({ hud, bodies: engine.bodies() }))
    cues |= engine.step(1 / 60)
    hud = engine.hud()
    checkFrame(engine, hud)
    particles = Math.max(particles, engine.particles().count)
    const { count, data } = engine.bodies()
    const hero = Array.from({ length: count }, (_, k) => k * BODY_STRIDE).find((at) => data[at + 13] === ROLE.HERO)
    if (hero !== undefined) {
      const here = [data[hero + 1], data[hero + 2]]
      if (last) path += Math.hypot(here[0] - last[0], here[1] - last[1])
      last = here
    } else {
      last = null
    }
  }
  return { hud, cues, particles, path }
}

const cueNames = Object.keys(SFX)
const listCues = (mask) => cueNames.filter((_, kind) => kind < SFX.COUNT && mask & (1 << kind)).join(" ").toLowerCase()

for (const { id, title } of GAMES) {
  const engine = await loadMyakuEngine(module)
  const first = play(engine, id, 7, TICKS)
  const second = play(await loadMyakuEngine(module), id, 7, TICKS)
  const other = play(engine, id, 8, TICKS)
  const { hud, path, cues, particles } = first
  expect(hud.game_id === id && hud.title === title, `${title}: wrong HUD`)
  expect(hud.tick_rate === FIXED_TICK_HZ, `${title}: wrong tick rate`)
  expect(path > 5, `${title}: the hero barely moved (${path.toFixed(2)} m)`)
  expect(hud.score > 0, `${title}: scored nothing in ${TICKS} ticks`)
  expect(cues !== 0, `${title}: raised no sound cues`)
  expect(particles > 0, `${title}: spawned no particles`)
  expect(hud.state_hash === second.hud.state_hash, `${title}: the same seed and inputs diverged`)
  expect(JSON.stringify(hud) === JSON.stringify(second.hud), `${title}: replayed HUD differs`)
  expect(hud.state_hash !== other.hud.state_hash, `${title}: the seed changed nothing`)
  console.log(`${title.padEnd(16)}${TICKS} ticks, ${path.toFixed(1)} m travelled, score ${hud.score}, ${hud.body_count} bodies, hash ${hud.state_hash}, cues: ${listCues(cues)}`)

  // Nothing a player can mash should trap, stall the clock, or make a NaN.
  let noise = 12345
  const random = () => (noise = (Math.imul(noise, 1103515245) + 12345) >>> 0) / 4294967296
  engine.loadArcade(id, 99)
  for (let i = 0; i < 3600; i++) {
    engine.setInput({
      moveX: random() * 4 - 2, moveY: random() * 4 - 2, buttons: random() * 64,
      pointerX: random() * 30 - 15, pointerY: random() * 20 - 5, pointerDown: random() < 0.8,
    })
    engine.step(random() * 0.05)
    if (i % 20 === 0) checkFrame(engine, engine.hud())
  }
  engine.setInput({ moveX: NaN, moveY: Infinity, pointerX: NaN, pointerY: -Infinity })
  for (const dt of [NaN, -1, Infinity, 0, 1e9]) engine.step(dt)
  checkFrame(engine, engine.hud())
  engine.setInput({ buttons: BUTTON.RESET })
  for (let i = 0; i < 12; i++) engine.step(1 / 60)
  expect(engine.hud().score === 0, `${title}: reset kept the score`)
}

for (const path of scenePaths) {
  const text = await readFile(path, "utf8")
  const authored = JSON.parse(text)
  const engine = await loadMyakuEngine(module)
  engine.loadScene(text)
  const solid = authored.entities.filter((entity) => !entity.visual_only).length
  const start = engine.hud()
  expect(start.game_id === SCENE_GAME_ID && start.title === authored.name, `${path}: wrong HUD`)
  expect(start.tick_rate === authored.tick_rate, `${path}: wrong tick rate`)
  expect(start.body_count === solid, `${path}: ${start.body_count} bodies for ${solid} solid entities`)
  expect(engine.bodies().count === authored.entities.length, `${path}: not every entity is drawn`)

  const pick = () => {
    const { count, data } = engine.bodies()
    for (let i = 0; i < count; i++) {
      const at = i * BODY_STRIDE
      if (data[at + 12] === 2) return { index: i, x: data[at + 1], y: data[at + 2] }
    }
    return null
  }
  const loose = pick()
  if (loose) {
    for (let i = 0; i < 90; i++) {
      engine.setInput({ pointerX: loose.x, pointerY: loose.y + i * 0.02, pointerDown: true })
      engine.step(1 / start.tick_rate)
    }
    const at = loose.index * BODY_STRIDE
    const { data } = engine.bodies()
    expect(data[at + 13] === ROLE.SELECTED, `${path}: the grab selected nothing`)
    expect(data[at + 2] > loose.y + 0.4, `${path}: the grabbed body did not follow the pointer`)
  }
  checkFrame(engine, engine.hud())
  engine.setInput({ buttons: BUTTON.RESET })
  engine.step(1 / start.tick_rate)
  engine.setInput({})
  expect(engine.hud().tick === 0 && engine.hud().state_hash === start.state_hash, `${path}: reset did not restore the scene`)
  console.log(`scene      ${authored.name}: ${authored.entities.length} entities, ${solid} bodies, ${authored.springs.length} springs, grab and reset work`)
}

{
  const engine = await loadMyakuEngine(module)
  engine.loadArcade(0, 1)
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
  for (let kind = 0; kind < SFX.COUNT; kind++) {
    for (const rate of [44100, 48000]) {
      const pcm = engine.synth(kind, rate)
      const peak = pcm.reduce((most, v) => Math.max(most, Math.abs(v)), 0)
      const rms = Math.sqrt(pcm.reduce((sum, v) => sum + v * v, 0) / pcm.length)
      expect(pcm.length > rate * 0.05 && pcm.every(Number.isFinite), `cue ${kind}: bad PCM`)
      expect(peak > 0.15 && peak <= 1 && rms > 0.01, `cue ${kind}: peak ${peak}, rms ${rms}`)
      if (rate === 48000) peaks.push(`${cueNames[kind].toLowerCase()} ${peak.toFixed(2)}`)
    }
  }
  expect(engine.synth(9).length === 0, "an unknown cue made sound")
  console.log(`synth      ${SFX.COUNT} cues at 48 kHz, peaks: ${peaks.join(", ")}`)
}

// Verify fixed-tick accumulator parity across 60 / 120 / 144 / 240 Hz displays.
{
  const runAtHz = async (hz, seconds) => {
    const engine = await loadMyakuEngine(module)
    engine.loadArcade(0, 7)
    const pilot = createAutopilot(0)
    let hud = engine.hud()
    let accMs = 0
    const frameMs = Math.min(1000 / hz, MAX_FRAME_DELTA_MS)
    for (let f = 0; f < hz * seconds; f++) {
      accMs += frameMs
      while (accMs + 1e-6 >= FIXED_TICK_MS) {
        accMs -= FIXED_TICK_MS
        engine.setInput(pilot({ hud, bodies: engine.bodies() }))
        engine.step(1 / FIXED_TICK_HZ)
        hud = engine.hud()
      }
    }
    return hud
  }
  const ref = await runAtHz(60, 2)
  expect(ref.tick === 120, `60 Hz ran ${ref.tick} ticks instead of 120`)
  for (const hz of [120, 144, 240]) {
    const cur = await runAtHz(hz, 2)
    expect(cur.tick === ref.tick && cur.state_hash === ref.state_hash, `${hz} Hz diverged from 60 Hz (${cur.tick} vs ${ref.tick}, ${cur.state_hash} vs ${ref.state_hash})`)
  }
  console.log(`parity     60/120/144/240 Hz -> ${ref.tick} ticks, hash ${ref.state_hash}`)
}

// Verify presentation alpha interpolation and 2D runner hero-minus-camera monotonicity at 120 Hz.
{
  const engine = await loadMyakuEngine(module)
  engine.loadArcade(1, 1)
  engine.setInput({ moveX: 1 })
  for (let i = 0; i < 20; i++) engine.step(1 / FIXED_TICK_HZ)
  const baseHash = engine.hud().state_hash
  const findHero = () => {
    const { count, data } = engine.bodies()
    for (let i = 0; i < count; i++) {
      const at = i * BODY_STRIDE
      if (data[at + 13] === ROLE.HERO) return { x: data[at + 1], y: data[at + 2] }
    }
    throw new Error("runner hero missing")
  }
  const sample = (alpha) => {
    engine.setAlpha(alpha)
    const hud = engine.hud()
    const hero = findHero()
    engine.setAlpha(-1)
    return { hud, hero }
  }
  const s0 = sample(0)
  const s5 = sample(0.5)
  const s1 = sample(1)
  expect(s0.hud.state_hash === baseHash && s5.hud.state_hash === baseHash && s1.hud.state_hash === baseHash, "setAlpha changed state_hash")
  expect(Math.abs(s1.hero.x - s0.hero.x) > 0.01, "alpha 0 and 1 gave the same hero position")
  expect(Math.abs(s5.hero.x - (s0.hero.x + s1.hero.x) * 0.5) < 1e-3, "alpha 0.5 hero position was not midway")
  expect(s1.hud.cam_x > s0.hud.cam_x, "alpha 0 and 1 gave the same camera position")
  expect(Math.abs(s5.hud.cam_x - (s0.hud.cam_x + s1.hud.cam_x) * 0.5) < 2e-3, "alpha 0.5 camera position was not midway")

  // Run at 120 Hz: within each tick pair, hero-minus-camera offset must advance monotonically.
  let accMs = 0
  const frameMs = 1000 / 120
  let prevOffset = null
  let prevDelta = 0
  let reversals = 0
  let halfSteps = 0
  for (let f = 0; f < 60; f++) {
    accMs += frameMs
    while (accMs + 1e-6 >= FIXED_TICK_MS) {
      accMs -= FIXED_TICK_MS
      engine.setInput({ moveX: 1 })
      engine.step(1 / FIXED_TICK_HZ)
    }
    const alpha = Math.min(1, Math.max(0, accMs / FIXED_TICK_MS))
    const { hud, hero } = sample(alpha)
    const offset = hero.x - hud.cam_x
    if (prevOffset !== null) {
      const delta = offset - prevOffset
      if (Math.abs(delta) > 1e-4) {
        if (alpha > 0.1 && alpha < 0.9) halfSteps += 1
        if (prevDelta * delta < 0) reversals += 1
        prevDelta = delta
      }
    }
    prevOffset = offset
  }
  expect(halfSteps > 10, `120 Hz produced too few interpolated frames (${halfSteps})`)
  expect(reversals === 0, `2D runner hero-minus-camera reversed direction ${reversals} times at 120 Hz`)
  console.log(`interp     alpha 0/0.5/1 smooth, 120 Hz ${halfSteps} mid-tick frames, 0 camera reversals`)
}

console.log("ok: web smoke passed")
