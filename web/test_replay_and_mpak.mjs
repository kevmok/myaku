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
  writeFileSync(join(scratch, 'workspace.blood'), `Workspace { members: [${members}] }`)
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
  blood(['build', '--frozen', 'arcade_aim2d.main', '--release', '-o', exe], { cwd: scratch })
  const input = JSON.stringify({
    graph, tape,
    actions: [...readFileSync(join(proof, 'actions.json'))],
    marker: [...readFileSync(join(proof, 'assets/marker2d.png'))],
    cue: [...readFileSync(join(proof, 'assets/hit_cue.wav'))],
  })
  return JSON.parse(execFileSync(exe, { cwd: scratch, input, encoding: 'utf8', stdio: ['pipe', 'pipe', 'inherit'] }))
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
        return { ...reference, errors, alternate: alternate.forward.map(f => f.hash), agent: navigator.userAgent }
      } finally {
        host.close()
      }
    })()`)
    assert.match(result.agent, /HeadlessChrome/)
    assert.deepEqual(logs.filter(l => ['exception', 'error'].includes(l.type)), [])
    assert.deepEqual(result.forward, forward)
    assert.deepEqual(result.suffix, suffix)
    console.log(`[Observed] native = Chrome | seed 8731 | ${forward.length}/240 hashes | 5/5 ordered events | checkpoint 96 | ${suffix.length}/144 restored frames | final ${forward.at(-1).hash}`)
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
