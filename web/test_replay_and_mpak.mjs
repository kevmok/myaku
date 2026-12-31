// From the pinned environment: node web/test_replay_and_mpak.mjs
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { copyFileSync, cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { withChrome } from './chrome_cdp.mjs'

const root = fileURLToPath(new URL('../', import.meta.url))
const proof = join(root, 'tests/creator/arcade_aim2d')
const scratch = mkdtempSync(join(tmpdir(), 'myaku-v2-'))
const read = path => readFileSync(path, 'utf8')
const blood = (args, options) => execFileSync('blood', args, {
  cwd: root, encoding: 'utf8', stdio: ['pipe', 'pipe', 'inherit'], ...options,
})

function resolveGraph(rootPackage) {
  const nodes = []
  const pending = new Set([rootPackage])
  for (const name of pending) {
    const info = JSON.parse(blood(['pkg', 'info', '--json', '--frozen', name]))
    assert.equal(info.name, name)
    const path = info.source.kind === 'workspace' ? join(root, info.source.path) : info.cache_path
    const manifest = read(join(path, 'package.blood'))
    nodes.push({ ...info, manifest })
    for (const dep of info.deps) pending.add(dep)
  }
  return nodes
}

// Disposable native entry point. Keep all Stdio outside the pure package,
// compile the actual creator simulation without its desktop presenter, and
// cook both original proof assets with the production Blood writer.
const driver = `namespace arcade_aim2d

@derive(std.Json)
priv struct Request {
    graph: Vec<web_host.WebPackage>
    tape: str
    actions: Vec<u8>
    marker: Vec<u8>
    cue: Vec<u8>
}

@derive(std.Json)
priv struct Frame {
    hash: str
    events: Vec<web_host.Occurrence>
}

@derive(std.Json)
priv struct ResultDoc {
    forward: Vec<Frame>
    suffix: Vec<Frame>
    pack: Vec<u8>
    incomplete: Vec<u8>
}

pub fn main() -> u8 fails { std.sys.IoError, std.Malformed, std.json.Bad, project.Error, assets.Error } {
    provide { std.sys.Host } {
        let request = std.json.decode<Request>(std.sys.Stdio.read_all_bytes(8388608)?.to_str()?)?
        let guard = web_host.guard_web("web_host", .PureSimWasm, request.graph)
        if guard.tier != .PureSimWasm {
            std.sys.Stdio.eprintln(guard.diagnostic)
            return 1
        }
        let b = assets.MpakBuilder.new()
        let _ = b.add_asset_by_path("actions.json", .RawBlob, 1, request.actions)?
        let _ = b.add_asset_by_path("assets/marker2d.png", .Texture, 1, request.marker)?
        let incomplete = b.build()?
        let _ = b.add_asset_by_path("assets/hit_cue.wav", .AudioClip, 1, request.cue)?
        let tape = project.ProjectTickInputTape.parse_json(request.tape)?
        let replay = web_host.Replay.new(ArcadeAim2D.new(tape.seed), tape)?
        let forward: Vec<Frame> = []
        let suffix: Vec<Frame> = []
        let cp = tape.resolved_checkpoint_tick()
        for tick in 0..tape.total_ticks {
            if tick == cp { replay.save()? }
            let hash = replay.step()?
            forward.push(Frame { hash: "$hash", events: replay.events.clone() })
        }
        replay.restore(ArcadeAim2D.new(tape.seed))?
        for i in cp..tape.total_ticks {
            let hash = replay.step()?
            suffix.push(Frame { hash: "$hash", events: replay.events.clone() })
        }
        std.sys.Stdio.write_out(std.json.encode(ResultDoc { forward, suffix, pack: b.build()?, incomplete }))?
        0
    }
}`

function nativeReference(tape, graph) {
  const game = join(scratch, 'game')
  mkdirSync(game)
  const names = ['core', 'assets', 'project', 'web_host']
  const members = ['game', ...names].map(n => JSON.stringify(n)).join(', ')
  const toolchainLine = read(join(root, 'workspace.blood')).match(/^\s*toolchain:\s*"[^"]+"/m)?.[0]
  const toolchain = toolchainLine ? `${toolchainLine}\n  ` : ''
  writeFileSync(join(scratch, 'workspace.blood'), `Workspace {\n  ${toolchain}members: [${members}]\n}`)
  const deps = names.map(name => {
    cpSync(join(root, 'pkg', name), join(scratch, name), { recursive: true })
    const path = '../' + name
    const ffi = name === 'web_host' ? ', allow_ffi: true' : ''
    return `Dep { name: "${name}", source: .Path { path: "${path}" }, caps: []${ffi} }`
  })
  writeFileSync(join(game, 'package.blood'), `Package {
    name: "arcade_aim2d"
    entry: "arcade_aim2d.main"
    caps: [.Stdio]
    deps: [${deps.join(',\n')}]
  }`)
  copyFileSync(join(proof, 'src/sim.blood'), join(game, 'sim.blood'))
  writeFileSync(join(game, 'main.blood'), driver)
  const exe = join(scratch, process.platform === 'win32' ? 'reference.exe' : 'reference')
  const scratchEnv = { ...process.env }
  delete scratchEnv.BLOOD_DB
  blood(['build', '--frozen', 'arcade_aim2d.main', '--release', '-o', exe], { cwd: scratch, env: scratchEnv })
  const input = JSON.stringify({
    graph, tape,
    actions: [...readFileSync(join(proof, 'actions.json'))],
    marker: [...readFileSync(join(proof, 'assets/marker2d.png'))],
    cue: [...readFileSync(join(proof, 'assets/hit_cue.wav'))],
  })
  return JSON.parse(execFileSync(exe, { cwd: scratch, input, encoding: 'utf8', stdio: ['pipe', 'pipe', 'inherit'] }))
}

// A JavaScript stand-in for the v2 exports. It checks how the host marshals live
// calls even when this checkout's WASM is replay-only.
async function liveMarshalling() {
  const { MyakuWebHost, LiveApiUnavailableError, assetIdFromPath } = await import('/host.mjs')
  const check = (ok, message) => { if (!ok) throw new Error(message) }
  const thrown = run => { try { run() } catch (e) { return e } throw new Error('Expected an error') }
  const memory = new WebAssembly.Memory({ initial: 1 })
  const asset = Uint8Array.from({ length: 5000 }, (_, i) => i * 7)
  const calls = []
  let top = 16, error = '', tick
  const input = (ptr, size) => new TextDecoder().decode(new Uint8Array(memory.buffer, ptr, size))
  const output = (data, ptr, capacity) => {
    const bytes = typeof data === 'string' ? new TextEncoder().encode(data) : data
    if (capacity >= bytes.length) new Uint8Array(memory.buffer, ptr, bytes.length).set(bytes)
    return bytes.length
  }
  const exports = {
    memory,
    blood_alloc(size) {
      const ptr = top
      top += size + 15 & ~15
      // Growth detaches every earlier view, as in the real module.
      if (top > memory.buffer.byteLength) memory.grow(1)
      return ptr
    },
    blood_free() {},
    myaku_web_v2_create: () => 7n,
    myaku_web_v2_destroy() {},
    myaku_web_v2_last_error: (handle, ptr, capacity) => output(error, ptr, capacity),
    myaku_web_v2_events: (handle, ptr, capacity) => output(JSON.stringify([{ tick }]), ptr, capacity),
    myaku_web_v2_start_live(handle, seed) { calls.push([handle, seed]); tick = 0; error = ''; return 0 },
    myaku_web_v2_step_live(handle, ptr, size) {
      const { move_x } = JSON.parse(input(ptr, size))
      error = move_x > 1 ? 'move_x out of range' : ''
      if (!error) tick++
      return error ? 0n : -1n
    },
    myaku_web_v2_state_json: (handle, ptr, capacity) => output(JSON.stringify({ tick, pad: 'x'.repeat(3000) }), ptr, capacity),
    myaku_web_v2_read_asset(handle, id, ptr, capacity) {
      error = id === assetIdFromPath('a.png') ? '' : 'missing asset ID ' + id
      return error ? 0 : output(asset, ptr, capacity)
    },
  }
  const host = new MyakuWebHost(exports)
  check(host.hasLiveApi(), 'live exports not detected')
  host.startLive('18446744073709551615')
  check(calls[0][0] === 7n && calls[0][1] === 2n ** 64n - 1n, 'seed lost bits ' + calls[0])
  for (const seed of [-1, 2n ** 64n, 2 ** 60]) check(thrown(() => host.startLive(seed)) instanceof RangeError, 'accepted seed ' + seed)
  check(calls.length === 1, 'an invalid seed reached WASM')
  const frame = host.stepLive({ move_x: 0.5 })
  check(frame.hash === '18446744073709551615' && frame.events[0].tick === 1, 'live frame ' + JSON.stringify(frame))
  check(thrown(() => host.stepLive({ move_x: 2 })).message === 'move_x out of range', 'live input error')
  check(host.stepLive({ move_x: 0 }).events[0].tick === 2, 'an input error ended the session')
  check(host.readStateJson().tick === 2 && host.readStateJson().pad.length === 3000, 'state larger than scratch')
  const bytes = host.readAssetBytes(assetIdFromPath('a.png'))
  host.readStateJson()
  check(bytes.length === 5000 && bytes.every((x, i) => x === asset[i]), 'asset bytes alias scratch memory')
  check(thrown(() => host.readAssetBytes(5)).message === 'missing asset ID 5', 'missing asset')
  host.close()
  check(/closed/.test(thrown(() => host.startLive(1)).message) && /closed/.test(thrown(() => host.stepLive({})).message), 'closed session')

  const { myaku_web_v2_read_asset, ...older } = exports
  const replayOnly = new MyakuWebHost(older)
  check(!replayOnly.hasLiveApi(), 'partial live API accepted')
  for (const call of [h => h.startLive(1), h => h.stepLive({}), h => h.readStateJson(), h => h.readAssetBytes(1)]) {
    const e = thrown(() => call(replayOnly))
    check(e instanceof LiveApiUnavailableError && e.message.includes('myaku_web_v2_read_asset'), 'untyped error ' + e)
  }
  return calls.length
}

// Replay the tape's inputs one live tick at a time. Mirrors ProjectTickInput.advance_held.
async function livePlay(tape) {
  const { MyakuWebHost, assetIdFromPath } = await import('/host.mjs')
  const bytes = async path => new Uint8Array(await (await fetch(path)).arrayBuffer())
  const host = await MyakuWebHost.fromBytes(await bytes('/game.wasm'), await bytes('/game.mpak'))
  try {
    if (!host.hasLiveApi()) return null
    const { seed, runs } = JSON.parse(tape)
    const inputs = runs.flatMap(({ ticks, input }) => Array.from({ length: ticks }, (_, i) => {
      if (!i) return input
      const mouse = input.look_source === 'mouse_delta'
      return { ...input, tick: input.tick + i, sequence: input.sequence + i, prev_action_bits: input.action_bits,
        action_tap_bits: 0, pointer_pressed: 0, pointer_released: 0, pointer_down: !!(input.pointer_held & 1),
        wheel_x: 0, wheel_y: 0, action_chime: false, action_pause: false, action_reset: false,
        action_speed_up: false, action_speed_down: false, quit_requested: false,
        ...(mouse && { look_x: 0, look_y: 0, look_source: 'none' }) }
    }))
    host.startLive(seed)
    const before = JSON.stringify(host.readStateJson())
    let rejected
    try { host.stepLive({ ...inputs[0], move_x: 'left' }) } catch (e) { rejected = e.message }
    const frames = inputs.map(input => host.stepLive(input))
    const asset = [...host.readAssetBytes(assetIdFromPath('assets/marker2d.png'))]
    let missing
    try { host.readAssetBytes(assetIdFromPath('absent.png')) } catch (e) { missing = e.message }
    // A presenter only has to send what changed. The session stamps tick and action map.
    host.startLive(seed)
    const minimal = host.stepLive({ sequence: 1, move_x: 1 })
    return { frames, asset, rejected, missing, moved: before !== JSON.stringify(host.readStateJson()), minimal: minimal.hash }
  } finally {
    host.close()
  }
}

async function main() {
  const graph = resolveGraph('web_host')
  const tape = read(join(proof, 'scenarios/proof.json'))
  const expected = JSON.parse(read(join(proof, 'proof_expected.json'))).expected_base_a
  const { forward, suffix, pack, incomplete } = nativeReference(tape, graph)
  assert.equal(forward.length, 240)
  assert.equal(forward[95].hash, expected.checkpoint_96_hash)
  assert.equal(forward.at(-1).hash, expected.state_hash)
  assert.deepEqual(forward.flatMap(f => f.events), expected.events.map(e => ({ ...e, value: String(e.value) })))
  assert.deepEqual(suffix, forward.slice(96))

  const path = join(scratch, 'game.wasm')
  blood(['build', '--frozen', 'web_host', '--target', 'wasm32-unknown-unknown', '--emit', 'cdylib', '--release', '-o', path])
  const wasm = readFileSync(path)
  assert.deepEqual(WebAssembly.Module.imports(new WebAssembly.Module(wasm)), [])
  console.log(`[Structural] PureSimWasm ${graph.map(p => p.name).join(', ')} | ${wasm.length} bytes | 0 imports`)

  const corrupt = Buffer.from(pack)
  corrupt[corrupt.length - 1] ^= 1
  const routes = new Map([
    ['/', ['text/html', '<!doctype html><link rel="icon" href="data:,">']],
    ['/host.mjs', ['text/javascript', readFileSync(join(root, 'web/host.mjs'))]],
    ['/game.wasm', ['application/wasm', wasm]],
    ['/game.mpak', ['application/octet-stream', Buffer.from(pack)]],
    ['/broken.mpak', ['application/octet-stream', corrupt]],
    ['/incomplete.mpak', ['application/octet-stream', Buffer.from(incomplete)]],
    ['/proof.json', ['application/json', tape]],
  ])
  await withChrome((req, res) => {
    const resource = routes.get(req.url)
    if (!resource) return res.writeHead(404).end()
    res.writeHead(200, { 'Content-Type': resource[0], 'Cache-Control': 'no-store' }).end(resource[1])
  }, async ({ evaluate, logs }) => {
    const result = await evaluate(`(async () => {
      const { MyakuWebHost } = await import('/host.mjs')
      const load = path => MyakuWebHost.load('/game.wasm', path)
      const errors = []
      for (const path of ['/missing.mpak', '/broken.mpak', '/incomplete.mpak']) {
        try { (await load(path)).close() }
        catch (e) { errors.push(e.message) }
      }
      const host = await load('/game.mpak')
      try {
        const text = await (await fetch('/proof.json')).text()
        const reference = host.replay(text)
        const changed = JSON.parse(text)
        const { input } = changed.runs.find(r => r.input.tick === 119)
        input.action_tap_bits = (input.action_tap_bits ^ 0x80000000) >>> 0
        const alternate = host.replay(JSON.stringify(changed))
        // Blood resolves both an omitted and a null checkpoint to the midpoint.
        const midpoints = [undefined, null].map(checkpoint_tick =>
          host.replay(JSON.stringify({ ...JSON.parse(text), checkpoint_tick })))
        return { midpoints, ...reference, errors, alternate: alternate.forward.map(f => f.hash), agent: navigator.userAgent }
      } finally {
        host.close()
      }
    })()`)
    assert.match(result.agent, /HeadlessChrome/)
    assert.deepEqual(logs.filter(l => ['exception', 'error'].includes(l.type)), [])
    assert.deepEqual(result.forward, forward)
    assert.deepEqual(result.suffix, suffix)
    console.log(`[Observed] native = Chrome | seed 8731 | ${forward.length}/240 hashes | 5/5 ordered events | checkpoint 96 | ${suffix.length}/144 restored frames | final ${forward.at(-1).hash}`)
    for (const midpoint of result.midpoints) {
      assert.deepEqual(midpoint.forward, forward)
      assert.deepEqual(midpoint.suffix, forward.slice(120))
    }
    console.log(`[Causal] checkpoint_tick null = omitted | restored ${result.midpoints[1].suffix.length} frames from the midpoint of ${forward.length}`)
    await evaluate(`(${liveMarshalling})()`)
    console.log('[Structural] live host calls | u64 seeds, scratch growth, typed error for a replay-only module')
    const live = await evaluate(`(${livePlay})(${JSON.stringify(tape)})`)
    if (live) {
      assert.deepEqual(live.frames, forward)
      assert.deepEqual(live.asset, [...readFileSync(join(proof, 'assets/marker2d.png'))])
      assert(live.moved && live.rejected && /^\d+$/.test(live.minimal))
      assert.match(live.missing, /missing asset/)
      console.log(`[Observed] live = tape | ${live.frames.length}/240 stepLive hashes | packed PNG ${live.asset.length} bytes exact | rejected input kept the session`)
    } else {
      console.log('[Structural] This WASM has no live exports. Live play was not exercised.')
    }
    assert.equal(result.errors.length, 3)
    assert.match(result.errors[0], /mpak fetch failed \(HTTP 404\)/)
    assert.match(result.errors[1], /corrupt chunk \(CRC32C\/BLAKE3 mismatch\)/)
    assert.match(result.errors[2], /missing required asset ID \d+/)
    const first = result.alternate.findIndex((hash, i) => hash !== forward[i].hash) + 1
    assert.equal(first, 120)
    console.log(`[Causal] ${result.errors.join(' | ')} | bit 31 at input 119 first diverged at tick ${first}`)
  })
}

try {
  await main()
} finally {
  rmSync(scratch, { recursive: true, force: true })
}
