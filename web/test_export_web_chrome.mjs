// Node 22, pinned Blood environment, wasm-ld on PATH and real Google Chrome.
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import {
  cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, renameSync, rmSync, writeFileSync,
} from 'node:fs'
import { tmpdir } from 'node:os'
import { extname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'
import { withChrome } from './chrome_cdp.mjs'

const root = fileURLToPath(new URL('../', import.meta.url))
const proof = join(root, 'tests/creator/arcade_aim2d')
const scratch = mkdtempSync(join(tmpdir(), 'myaku-web-export-'))
const cli = join(scratch, process.platform === 'win32' ? 'myaku.exe' : 'myaku')
const text = path => readFileSync(path, 'utf8')
const hash = bytes => createHash('sha256').update(bytes).digest('hex')
const read = (dir, name) => readFileSync(join(dir, name))
const inventory = dir => readdirSync(dir, { recursive: true, withFileTypes: true })
  .filter(entry => entry.isFile())
  .map(entry => join(entry.parentPath, entry.name).slice(dir.length + 1).replaceAll('\\', '/')).sort()

function fixture(dir, crlf) {
  cpSync(proof, dir, { recursive: true })
  const web = join(dir, 'web')
  mkdirSync(web)
  const deps = ['web_host', 'assets', 'core', 'project'].map(name =>
    'Dep { name: "' + name + '", source: .Path { path: "../../../../pkg/' + name + '" }, caps: []' +
    (name === 'web_host' ? ', allow_ffi: true' : '') + ' }')
  writeFileSync(join(web, 'package.blood'), [
    'Package { name: "arcade_aim2d", caps: []',
    'deps: [' + deps.join(',\n') + ']',
    'test_deps: [Dep { name: "platform", source: .Path { path: "../absent" }, caps: [.Fs] }]',
    'ffi: Ffi { symbols: ["myaku_web_v2_*"] } }',
  ].join('\n'))
  // @export functions belong to the cdylib root. Bind the Batch 1 ABI source
  // to this creator's real simulation, never the engine's copy of the game.
  cpSync(join(dir, 'src/sim.blood'), join(web, 'sim.blood'))
  const abi = text(join(root, 'pkg/web_host/v2_wasm_abi.blood'))
    .replace('namespace web_host', 'namespace arcade_aim2d')
    .replace('verify_pack(move copy, required)', 'web_host.verify_pack(move copy, required)')
  assert.match(abi, /web_host\.verify_pack/)
  writeFileSync(join(web, 'lib.blood'), abi)
  if (crlf) {
    for (const name of inventory(dir).filter(path => /\.(json|blood)$/.test(path))) {
      const path = join(dir, name)
      writeFileSync(path, text(path).replace(/\r?\n/g, '\r\n'))
    }
  }
}

function run(args, cwd = root, success = true) {
  const res = spawnSync(cli, ['export', 'web', ...args], { cwd, encoding: 'utf8', timeout: 180000 })
  if (res.error) throw res.error
  assert.equal(res.signal, null)
  const log = res.stdout + res.stderr
  if (success) assert.equal(res.status, 0, log)
  else {
    assert.notEqual(res.status, 0, log)
    assert.match(log, /\[Structural\]/)
  }
  return res.stdout
}

function build(project, dir, tier, extra = [], cwd = root) {
  const manifest = JSON.parse(run([project, '--out', dir, '--tier', tier, ...extra, '--verify', '--json'], cwd))
  assert.equal(manifest.engine_version, '0.3.7')
  assert.equal(manifest.tier, tier)
  assert.equal(manifest.schema_version, 1)
  assert.equal(manifest.bundle_sha256, hash(JSON.stringify(manifest.files)))
  assert.equal(text(join(dir, 'export_manifest.json')), JSON.stringify(manifest) + '\n')
  assert.deepEqual(Object.keys(manifest), Object.keys(manifest).sort())
  assert.deepEqual(inventory(dir).filter(path => path !== 'export_manifest.json'), manifest.files.map(f => f.path))
  for (const { path, bytes, sha256 } of manifest.files) {
    const data = read(dir, path)
    assert.equal(data.length, bytes, path)
    assert.equal(hash(data), sha256, path)
    if (/\.(html|m?js|json)$/.test(path)) assert(!data.includes(13), path)
  }
  const wasm = read(dir, 'game.wasm')
  assert.deepEqual(WebAssembly.Module.imports(new WebAssembly.Module(wasm)), [])
  assert.equal(hash(wasm), manifest.wasm_sha256)
  assert.equal(hash(read(dir, 'assets.mpak')), manifest.mpak_sha256)
  for (const name of inventory(dir)) {
    const data = read(dir, name)
    for (const needle of [scratch, root, project, '.myaku-web-build-', 'alpha_path', 'nested_path']) {
      assert(!data.includes(needle), name + ' leaked ' + needle)
    }
  }
  assert.doesNotMatch(JSON.stringify(manifest), /timestamp|\d{4}-\d\d-\d\dT|darwin|linux|win32/i)
  return manifest
}

function identical(a, b) {
  assert.deepEqual(inventory(a), inventory(b))
  for (const path of inventory(a)) assert(read(a, path).equals(read(b, path)), path + ' differs')
}

function flip(dir, name, offset = -1) {
  const bytes = read(dir, name)
  bytes[offset < 0 ? bytes.length - 1 : offset] ^= 1
  writeFileSync(join(dir, name), bytes)
}

async function browser(dir, tier) {
  const routes = new Set(inventory(dir))
  const types = { '.html': 'text/html', '.mjs': 'text/javascript', '.js': 'text/javascript',
    '.json': 'application/json', '.wasm': 'application/wasm', '.mpak': 'application/octet-stream' }
  await withChrome((req, res) => {
    const path = req.url === '/' ? 'index.html' : req.url.slice(1)
    if (!routes.has(path)) return res.writeHead(404).end()
    res.writeHead(200, { 'Content-Type': types[extname(path)], 'Cache-Control': 'no-store' }).end(read(dir, path))
  }, async ({ evaluate, logs }) => {
    const info = await evaluate(`(async () => {
      const app = await window.myaku
      return [navigator.userAgent, crossOriginIsolated, typeof SharedArrayBuffer, app.manifest.tier,
        !!app.input.poll, !!app.renderer.gl, !!app.storage.save, !!app.audio.activate, !!app.gpu]
    })()`)
    assert.match(info[0], /HeadlessChrome/)
    assert.deepEqual(info.slice(1), [false, 'undefined', tier, true, true, true, true, tier === 'web3d'])
    if (tier === 'web2d') {
      const tape = text(join(proof, 'scenarios/proof.json'))
      const expected = JSON.parse(text(join(proof, 'proof_expected.json'))).expected_base_a
      const { forward, suffix } = await evaluate('(async () => (await window.myaku).host.replay(' + JSON.stringify(tape) + '))()')
      assert.equal(forward.length, 240)
      assert.equal(forward[95].hash, expected.checkpoint_96_hash)
      assert.equal(forward.at(-1).hash, '1418091351257077657')
      assert.equal(forward.at(-1).hash, expected.state_hash)
      assert.deepEqual(suffix, forward.slice(96))
      assert.deepEqual(forward.flatMap(f => f.events), expected.events.map(e => ({ ...e, value: String(e.value) })))
      console.log('[Observed] Chrome HTTP, no isolation or SAB, 240/240 ticks, 144 restored, checkpoint 96',
        forward[95].hash, 'final', forward.at(-1).hash, '5/5 ordered events')
      flip(dir, 'assets.mpak')
      assert.match(run(['--verify', dir], root, false), /assets\.mpak.*SHA-256/)
      const message = await evaluate(`(async () => {
        const { bootMyakuWeb } = await import('./myaku_web.mjs')
        try { await (await bootMyakuWeb()).close() } catch (e) { return e.message }
      })()`)
      assert.match(message, /assets\.mpak.*SHA-256 mismatch/)
      flip(dir, 'assets.mpak')
      // Keep the manifest valid JSON with a valid hex digest after the bit flip.
      const file = 'export_manifest.json'
      const raw = text(join(dir, file))
      const digest = JSON.parse(raw).bundle_sha256
      const offset = raw.indexOf(digest) + digest.search(/[0-9]/)
      flip(dir, file, offset)
      assert.match(JSON.parse(text(join(dir, file))).bundle_sha256, /^[a-f0-9]{64}$/)
      assert.match(run(['--verify', dir], root, false), /bundle SHA-256 mismatch/)
      flip(dir, file, offset)
      run(['--verify', dir])
      console.log('[Causal] One-byte asset change rejected by CLI and browser, manifest byte rejected by CLI')
    } else {
      const result = await evaluate(`(async () => {
        const { gpu } = await window.myaku
        const base = await gpu.render()
        const swap = await gpu.render({ swapDepth: true })
        const tint = await gpu.render({ parameters: { tint_color: [0.2, 0.4, 0.8, 1] } })
        let depthPixels = 0, tintPixels = 0
        for (let i = 0; i < base.depth.length; i++) {
          if (base.depth[i] !== base.depthOnly[i] || base.depth[i] !== tint.depth[i]) throw Error('depth mismatch')
          const x = i % base.width, y = Math.floor(i / base.width)
          const changed = frame => [0,1,2,3].some(c => base.rgba[4*i+c] !== frame.rgba[4*i+c])
          if (changed(swap) !== (x >= 64 && x < 102 && y >= 66 && y < 114)) throw Error('Z mask')
          if (changed(tint) !== (x >= 161 && x < 239 && y >= 92 && y < 142)) throw Error('tint mask')
          depthPixels += +changed(swap)
          tintPixels += +changed(tint)
        }
        const at = 4 * (100 * base.width + 190)
        return [Object.keys(gpu.modules).length, depthPixels, tintPixels, base.depth[80*base.width+80],
          ...tint.rgba.slice(at, at+4)]
      })()`)
      assert.deepEqual(result, [4, 1824, 3900, 48 / 256, 51, 102, 204, 255])
      const missingGpu = await evaluate(`(async () => {
        const { bootMyakuWeb } = await import('./myaku_web.mjs')
        Object.defineProperty(navigator, 'gpu', { configurable: true, value: undefined })
        try { await (await bootMyakuWeb()).close() } catch (e) { return e.message }
        finally { delete navigator.gpu }
      })()`)
      assert.match(missingGpu, /WebGPU required/)
      console.log('[Causal] Chrome WebGPU, 4 modules, 1824 depth-sensitive pixels, 3900 tint-sensitive pixels')
    }
    await evaluate('(async () => (await window.myaku).close())()')
    assert.deepEqual(logs.filter(l => ['exception', 'error'].includes(l.type)), [])
  }, { args: ['--enable-unsafe-webgpu', '--enable-unsafe-swiftshader'] })
}

try {
  execFileSync('blood', ['build', '--frozen', 'apps/lab', '-o', cli], { cwd: root, stdio: 'inherit' })
  assert.match(run(['--help']), /--tier pure-sim\|web2d\|web3d/)
  const a = join(scratch, 'tmpA/alpha_path')
  const b = join(scratch, 'tmpB/different/nested_path')
  fixture(a, false)
  fixture(b, true)
  const outA = join(scratch, 'outA'), outB = join(scratch, 'outB')
  const two = build(a, outA, 'web2d')
  const other = build(b, outB, 'web2d')
  assert.equal(two.bundle_sha256, other.bundle_sha256)
  identical(outA, outB)
  console.log('[Observed] Web2D identical LF/CRLF external exports', two.bundle_sha256)
  const native = join(scratch, 'native')
  cpSync(proof, native, { recursive: true })
  const rejected = join(scratch, 'rejected')
  assert.match(run([native, '--out', rejected], root, false), /project_cli/)
  assert(!existsSync(rejected))
  const pkg = join(a, 'web/package.blood')
  const clean = text(pkg)
  writeFileSync(pkg, clean.replace('caps: []', 'caps: [.Fs]'))
  assert.match(run([a, '--out', rejected], root, false), /native capability \.Fs/)
  assert(!existsSync(rejected))
  writeFileSync(pkg, clean)
  assert.match(run([a, '--out', outA], root, false), /already exists/)
  identical(outA, outB)
  console.log('[Structural] Native project_cli and .Fs refused without output, existing bundle preserved')
  const out3d = join(scratch, 'out3d')
  const material = ['--material', 'tools/material_cook/tint.frag.hlsl', '--material-desc', 'tools/material_cook/tint.json']
  const three = build(a, out3d, 'web3d', material)
  assert.equal(three.wgsl_manifest, 'shaders/wgsl_manifest.json')
  assert.equal(three.creator_material, 'shaders/creator.frag.wgsl.pack.json')
  const repeat = join(scratch, 'repeat3d')
  build(b, repeat, 'web3d', [...material, '--wgsl-dir', join(out3d, 'shaders')])
  identical(out3d, repeat)
  console.log('[Observed] Web3D identical shipping and pre-cooked exports', three.bundle_sha256)
  const extra = join(repeat, 'shaders/unlisted.json')
  writeFileSync(extra, '{}')
  assert.match(run(['--verify', repeat], root, false), /unexpected bundle files/)
  rmSync(extra)
  rmSync(join(repeat, 'shaders/depth.vert.wgsl.pack.json'))
  assert.match(run(['--verify', repeat], root, false), /missing or unexpected/)
  flip(repeat, 'shaders/pbr3d.vert.wgsl.pack.json')
  assert.match(run([b, '--out', rejected, '--tier', 'web3d', '--wgsl-dir', join(repeat, 'shaders')], root, false), /WGSL/)
  assert(!existsSync(rejected))
  // A root-only creator with no web/ subpackage, from an unrelated cwd.
  for (const name of readdirSync(join(b, 'web'))) renameSync(join(b, 'web', name), join(b, name))
  rmSync(join(b, 'web'), { recursive: true })
  rmSync(join(b, 'src'), { recursive: true })
  mkdirSync(join(b, 'src'))
  renameSync(join(b, 'lib.blood'), join(b, 'src/main.blood'))
  const pure = join(scratch, 'pure')
  build(b, pure, 'pure-sim', ['--sdk', resolve(root), '--web-runtime', join(root, 'web'),
    '--asset-allow', join(b, 'assets.allow')], scratch)
  assert(!existsSync(join(pure, 'canvas2d.mjs')) && !existsSync(join(pure, 'shaders')))
  assert(read(pure, 'game.wasm').equals(read(outA, 'game.wasm')))
  assert(!readdirSync(scratch).some(name => name.startsWith('.myaku-web-')))
  await browser(outA, 'web2d')
  await browser(out3d, 'web3d')
} finally {
  rmSync(scratch, { recursive: true, force: true, maxRetries: 3 })
}
