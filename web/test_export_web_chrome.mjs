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
import { findChrome, webgpuArgs, withChrome } from './chrome_cdp.mjs'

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
  assert.equal(manifest.engine_version, '0.3.10')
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

const types = { '.html': 'text/html', '.mjs': 'text/javascript', '.js': 'text/javascript',
  '.json': 'application/json', '.wasm': 'application/wasm', '.mpak': 'application/octet-stream' }
const manifestName = 'export_manifest.json'
const creatorName = 'shaders/creator.frag.wgsl.pack.json'
const bundle = dir => new Map(inventory(dir).map(path => [path, read(dir, path)]))

// A later deploy: edit some files, then refresh every digest the way the CLI would.
function redeploy(files, edits, fields = {}) {
  const next = new Map(files)
  for (const [path, edit] of Object.entries(edits)) next.set(path, Buffer.from(edit(next.get(path).toString())))
  const manifest = JSON.parse(next.get(manifestName))
  for (const row of manifest.files) Object.assign(row, { bytes: next.get(row.path).length, sha256: hash(next.get(row.path)) })
  manifest.bundle_sha256 = hash(JSON.stringify(manifest.files))
  next.set(manifestName, Buffer.from(JSON.stringify({ ...manifest, ...fields }) + '\n'))
  return next
}

// A self-consistent bundle whose every script and shader reveals that it ran.
function marked(files, label) {
  const edits = {}
  for (const path of files.keys()) {
    if (path.endsWith('.mjs')) edits[path] = source => `${source}\n;(globalThis.ran ??= []).push('${label} ${path}')\n`
  }
  if (label === 'evil') {
    edits['audio_worklet.js'] = source => source.replace('const capacity = 8192;', 'const capacity = 4096;')
    edits[creatorName] = source => {
      const pack = JSON.parse(source)
      pack.wgsl_source = pack.wgsl_source.replace('* u0[0];', '* u0[0] * vec4f(0.0, 1.0, 0.0, 1.0);')
      pack.sha256 = hash(pack.wgsl_source)
      return JSON.stringify(pack)
    }
  }
  const next = redeploy(files, edits)
  for (const path of Object.keys(edits)) assert(!next.get(path).equals(files.get(path)), path + ' was not marked')
  return next
}

// Embed bundles in a page that is not part of them, on a server that lets the
// browser cache everything for ten minutes.
async function embedded(two, three) {
  const evil = marked(three, 'evil'), good = marked(three, 'good')
  const site = { '/bundle/': good, '/web2d/': two }
  const counts = new Map()
  let trap = false
  const bootstrap = three.get('myaku_web.mjs')
  let hasWebGpu = true
  await withChrome((req, res) => {
    const send = (bytes, type, cache) => res.writeHead(200, { 'Content-Type': type, 'Cache-Control': cache }).end(bytes)
    if (req.url === '/') return send('<!doctype html><link rel="icon" href="data:,"><style>body{margin:0}</style>', 'text/html', 'no-store')
    if (req.url === '/bootstrap.mjs') return send(bootstrap, 'text/javascript', 'no-store')
    const prefix = Object.keys(site).find(key => req.url.startsWith(key))
    const path = req.url.slice(prefix?.length)
    if (!site[prefix]?.has(path)) return res.writeHead(404).end()
    counts.set(path, (counts.get(path) ?? 0) + 1)
    const source = trap && counts.get(path) > 1 ? evil : site[prefix]
    send(source.get(path), types[extname(path)], 'max-age=600')
  }, async ({ evaluate, send, logs }) => {
    hasWebGpu = await evaluate('(async () => !!(await navigator.gpu?.requestAdapter()))()')
    const targetBundle = hasWebGpu ? three : two
    const goodBundle = hasWebGpu ? good : marked(two, 'good')
    const evilBundle = hasWebGpu ? evil : marked(two, 'evil')
    site['/bundle/'] = goodBundle
    // Boots from bootstrap, exercises every verified file, and reports what ran.
    const boot = (module, dir) => evaluate(`(async () => {
      globalThis.ran = []
      const blobs = new Set(), { createObjectURL, revokeObjectURL } = URL
      URL.createObjectURL = blob => { const url = createObjectURL.call(URL, blob); blobs.add(url); return url }
      URL.revokeObjectURL = url => { blobs.delete(url); revokeObjectURL.call(URL, url) }
      try {
        const { bootMyakuWeb } = await import('${module}')
        const mount = document.body.appendChild(document.createElement('div'))
        const app = await bootMyakuWeb({ mount, manifestUrl: '${dir}export_manifest.json' })
        let creator = [255, 255, 255, 255]
        if (app.gpu) {
          const { width, rgba } = await app.gpu.render()
          creator = [...rgba.slice(4 * (100 * width + 190), 4 * (100 * width + 190) + 4)]
        }
        if (!await app.audio.activate()) throw app.audio.error
        const { capacity } = await app.audio.stats()
        await app.storage.save('probe', new Uint8Array([1]))
        await app.storage.delete('probe')
        const live = blobs.size
        await app.close()
        return { ran, creator, capacity, live, leaked: blobs.size, left: mount.childElementCount }
      } finally {
        Object.assign(URL, { createObjectURL, revokeObjectURL })
      }
    })()`)
    const modules = [...targetBundle.keys()].filter(path => path.endsWith('.mjs'))
    const genuine = (result, first) => {
      assert.deepEqual(result.ran.toSorted(), [...first, ...modules.map(path => 'good ' + path)].sort())
      assert.deepEqual([result.creator, result.capacity], [[255, 255, 255, 255], 8192])
      assert(result.live > 0 && result.leaked === 0 && result.left === 0, 'close() left blob URLs or canvases')
    }
    const once = () => assert.deepEqual([...counts].sort(), [...targetBundle.keys()].map(path => [path, 1]).sort())

    // Fill the HTTP cache from the old deploy, then replace it. Even the page's own
    // import of the bootstrap still comes from that cache.
    site['/bundle/'] = evilBundle
    await evaluate(`Promise.all(${JSON.stringify([...targetBundle.keys()])}.map(path => fetch('/bundle/' + path).then(r => r.arrayBuffer())))`)
    site['/bundle/'] = goodBundle
    counts.clear()
    assert.match(await evaluate(`fetch('/bundle/host.mjs').then(r => r.text())`), /evil host\.mjs/)
    assert.equal(counts.size, 0, 'the cache trap is not armed')
    genuine(await boot('/bundle/myaku_web.mjs', '/bundle/'), ['evil myaku_web.mjs'])
    once()
    console.log(`[Causal] max-age=600 with a stale deploy cached: ${modules.length} modules, worklet and creator shader ran from the new bundle, ${counts.size}/${counts.size} files requested once`)

    // Now only the first response for each file is genuine.
    counts.clear()
    trap = true
    genuine(await boot('/bootstrap.mjs', '/bundle/'), [])
    once()
    assert.match(await evaluate(`fetch('/bundle/host.mjs', { cache: 'no-store' }).then(r => r.text())`), /evil host\.mjs/)
    trap = false
    console.log(`[Causal] Server mutates every second response: 0 second requests across ${targetBundle.size} files, blob URLs revoked on close`)

    const attempt = () => evaluate(`(async () => {
      const { bootMyakuWeb } = await import('/bootstrap.mjs')
      try { await (await bootMyakuWeb({ manifestUrl: '/web2d/export_manifest.json' })).close() } catch (e) { return e.message }
    })()`)
    assert.equal(await attempt(), undefined)
    const rejected = [
      [{ engine_version: '0.3.5' }, /runtime cannot boot a 0\.3\.5 bundle/], [{ engine_version: 'latest' }, /engine_version/],
      [{ engine_version: '' }, /engine_version/], [{ schema_version: 2 }, /schema_version/],
      [{ dimension: '3d' }, /dimension differs/], [{ dimension: '4d' }, /dimension/], [{ dimension: '' }, /dimension differs/],
      [{ project_version: '9.9.9' }, /project_version differs/], [{ project_version: ' ' }, /project_version/],
      [{ project_name: 'other' }, /project_name differs/], [{ project_name: '' }, /project_name/],
      [{ tier: 'web4d' }, /tier/], [{ tier: 'pure-sim' }, /files/],
      [{ creator_material: creatorName }, /creator_material/], [{ wgsl_manifest: 'shaders/wgsl_manifest.json' }, /wgsl_manifest/],
      [{ bundle_sha256: '0'.repeat(64) }, /Bundle SHA-256/], [{ wasm_sha256: '0'.repeat(64) }, /wasm_sha256/],
      [{ extra: '' }, /fields/],
    ]
    for (const [fields, message] of rejected) {
      site['/web2d/'] = redeploy(two, {}, fields)
      assert.match(String(await attempt()), message, JSON.stringify(fields))
    }
    site['/web2d/'] = redeploy(two, { 'storage_web.mjs': () => '' })
    assert.match(String(await attempt()), /files entry storage_web\.mjs/)
    site['/web2d/'] = two
    console.log(`[Causal] ${rejected.length} altered manifests and one empty runtime file stopped browser boot with every digest refreshed`)

    // Mounts with no CSS at all, over real frames on fractional and high-density displays.
    const sizes = []
    for (const dpr of [2, 1.25, 0.8]) {
      await send('Emulation.setDeviceMetricsOverride', { width: 1100, height: 720, mobile: false, deviceScaleFactor: dpr })
      sizes.push(dpr + ' → ' + await evaluate(`(async () => {
        const { bootMyakuWeb } = await import('/bootstrap.mjs')
        const seen = new Set()
        const pairs = [['/web2d/', 'div'], ['/web2d/', 'canvas']]
        if (${hasWebGpu}) pairs.push(['/bundle/', 'div'], ['/bundle/', 'canvas'])
        for (const [dir, tag] of pairs) {
          const mount = document.body.appendChild(document.createElement(tag))
          if (tag === 'canvas') Object.assign(mount, { width: 640, height: 360 })
          const app = await bootMyakuWeb({ mount, manifestUrl: dir + 'export_manifest.json' })
          for (let i = 0; i < 20; i++) {
            await new Promise(requestAnimationFrame)
            app.input.poll()
            seen.add(app.canvas.width + 'x' + app.canvas.height)
          }
          const [box, overlay] = [app.canvas, app.renderer?.canvas ?? app.canvas].map(c => c.getBoundingClientRect())
          if (Math.abs(box.width - 640) > 0.01 || Math.abs(box.height - 360) > 0.01) throw Error('CSS box ' + box.width)
          for (const key of ['left', 'top', 'width', 'height']) {
            if (Math.abs(box[key] - overlay[key]) > 0.51) throw Error('HUD overlay ' + key + ' ' + overlay[key])
          }
          if (dir === '/bundle/' && !!app.renderer !== (tag === 'div')) throw Error('unexpected 2D overlay')
          await app.close()
          mount.remove()
        }
        return [...seen].join()
      })()`))
      assert.equal(sizes.at(-1), `${dpr} → ${Math.round(640 * dpr)}x${Math.round(360 * dpr)}`)
    }
    await send('Emulation.clearDeviceMetricsOverride')
    console.log(`[Causal] Unstyled container and canvas mounts, 2D and 3D, 20 frames each: DPR ${sizes.join(', ')}`)
    assert.deepEqual(logs.filter(l => ['exception', 'error'].includes(l.type)), [])
  }, { args: [...webgpuArgs, '--enable-unsafe-swiftshader', '--mute-audio', '--autoplay-policy=no-user-gesture-required'] })
  return hasWebGpu
}

async function browser(dir, tier) {
  const routes = new Set(inventory(dir))
  const counts = new Map()
  await withChrome((req, res) => {
    const path = req.url === '/' ? 'index.html' : req.url.slice(1)
    if (!routes.has(path)) return res.writeHead(404).end()
    counts.set(path, (counts.get(path) ?? 0) + 1)
    res.writeHead(200, { 'Content-Type': types[extname(path)], 'Cache-Control': 'no-store' }).end(read(dir, path))
  }, async ({ evaluate, send, logs }) => {
    const info = await evaluate(`(async () => {
      const app = await window.myaku
      return [navigator.userAgent, crossOriginIsolated, typeof SharedArrayBuffer, app.manifest.tier,
        !!app.input.poll, !!app.renderer.gl, !!app.storage.save, !!app.audio.activate, !!app.gpu]
    })()`)
    assert.match(info[0], /HeadlessChrome/)
    assert.deepEqual(info.slice(1), [false, 'undefined', tier, true, true, true, true, tier === 'web3d'])
    // The browser loads the page and its bootstrap before anything can verify them.
    for (const path of routes) assert.equal(counts.get(path), ['index.html', 'myaku_web.mjs'].includes(path) ? 2 : 1, path)
    if (tier === 'web2d') {
      const tape = text(join(proof, 'scenarios/proof.json'))
      const expected = JSON.parse(text(join(proof, 'proof_expected.json'))).expected_base_a
      const { forward, suffix } = await evaluate('(async () => (await window.myaku).host.replay(' + JSON.stringify(tape) + '))()')
      assert.equal(forward.length, 240)
      assert.equal(forward[95].hash, expected.checkpoint_96_hash)
      assert.equal(forward.at(-1).hash, '1418091351257077657')
      assert.equal(forward.at(-1).hash, expected.state_hash)
      assert.deepEqual(suffix, forward.slice(96))
      const atlasPixel = await evaluate(`(async () => {
        const app = await window.myaku
        app.renderer.setAtlas({ width: 1, height: 1, rgba: new Uint8Array([32, 160, 224, 255]) })
        app.renderer.render({ sprites: [{ x: 0, y: 0, width: 320, height: 180, u0: 0, v0: 0, u1: 1, v1: 1 }] })
        const px = app.renderer.readbackRgba()
        const i = (Math.floor(app.canvas.height / 2) * app.canvas.width + Math.floor(app.canvas.width / 2)) * 4
        return [...px.slice(i, i + 4)]
      })()`)
      assert.deepEqual(atlasPixel, [32, 160, 224, 255])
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
      // The stock page shows a creator scene with a translucent HUD bar over its left half.
      const box = await evaluate(`(async () => {
        const { gpu, canvas, renderer } = await window.myaku
        const vertices = Float32Array.from([[-1,1], [1,1], [-1,-1], [-1,-1], [1,1], [1,-1]]
          .flatMap(([x, y]) => [x/2, y/2, 0.5, 0,0,1, 0,0, 1,0,0,1]))
        const unit = [1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1]
        await gpu.present({ canvas, scene: { background: [0,0.2,0,1], meshes: [{ vertices, material: 'creator' }] },
          camera: { view: unit, projection: unit }, parameters: { tint_color: [0.2,0.4,0.8,1] } })
        renderer.render({ hud: [{ x: 0, y: 0, width: canvas.width / 2, height: canvas.height, color: [1,0,0,0.5] }] })
        await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))
        const { x, y, width, height } = canvas.getBoundingClientRect()
        return { x, y, width, height }
      })()`)
      const { data } = await send('Page.captureScreenshot', { format: 'png', clip: { ...box, scale: 1 } })
      const shown = await evaluate(`(async () => {
        const image = await createImageBitmap(await (await fetch('data:image/png;base64,${data}')).blob())
        const ctx = new OffscreenCanvas(image.width, image.height).getContext('2d')
        ctx.drawImage(image, 0, 0)
        return [[0.1, 0.1], [0.4, 0.5], [0.6, 0.5], [0.9, 0.1]].map(([x, y]) =>
          [...ctx.getImageData(x * image.width, y * image.height, 1, 1).data])
      })()`)
      for (const [i, color] of [[128,26,0,255], [153,51,102,255], [51,102,204,255], [0,51,0,255]].entries()) {
        assert(shown[i].every((x, c) => Math.abs(x - color[c]) <= 2), `screenshot ${i}: ${shown[i]}, expected ${color}`)
      }
      console.log('[Observed] Screenshot of the exported page: WebGPU scene, background and 50% HUD overlay', shown.join(' | '))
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
  }, { args: [...webgpuArgs, '--enable-unsafe-swiftshader'] })
}

function chromeDiscovery() {
  const find = (platform, env, ...present) => findChrome({ platform, env, exists: path => present.includes(path) })
  assert.equal(find('linux', { CHROME_BIN: '/opt/chrome' }, '/usr/bin/google-chrome'), '/opt/chrome')
  for (const path of ['/usr/bin/google-chrome', '/usr/bin/google-chrome-stable', '/usr/bin/chromium', '/usr/bin/chromium-browser']) {
    assert.equal(find('linux', {}, path), path)
  }
  const mac = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
  assert.equal(find('darwin', {}, mac), mac)
  assert.throws(() => find('linux', {}), /Set CHROME_BIN/)
}

try {
  chromeDiscovery()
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
  const hasWebGpu = await embedded(bundle(outA), bundle(out3d))
  await browser(outA, 'web2d')
  if (hasWebGpu) await browser(out3d, 'web3d')
  else console.log('[Pending] Skipped Web3D browser boot (no WebGPU adapter in headless Chrome)')
} finally {
  rmSync(scratch, { recursive: true, force: true, maxRetries: 3 })
}
