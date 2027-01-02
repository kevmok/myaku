// Everything after verification runs from the exact buffers that were hashed. This
// module has no static imports, because an import would fetch a runtime file before
// it could be checked. The page's copy of this file only verifies. It then hands
// over to mountVerified() in the verified copy.
const engineVersion = '0.3.11'
const shaderIndex = 'shaders/wgsl_manifest.json'
const shaderPacks = ['pbr3d.vert', 'pbr3d.frag', 'depth.vert'].map(stage => stage + '.wgsl.pack.json')
const creatorPack = 'shaders/creator.frag.wgsl.pack.json'
const gameJsonId = 0x2dc91f31209c9009n // assetIdFromPath('game.json')
const fields = [
  'bundle_sha256', 'creator_material', 'dimension', 'engine_version', 'entry_mpak', 'entry_wasm',
  'files', 'mpak_sha256', 'project_name', 'project_version', 'schema_version', 'tier',
  'wasm_sha256', 'wgsl_manifest',
]
const semver = /^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?(\+[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?$/
const sha256 = /^[a-f0-9]{64}$/
const decoder = new TextDecoder('utf-8', { fatal: true })
const parse = bytes => JSON.parse(decoder.decode(bytes))

async function digest(bytes) {
  if (!globalThis.crypto?.subtle) throw new Error('SHA-256 requires HTTPS or loopback HTTP')
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes))
  return Array.from(hash, byte => byte.toString(16).padStart(2, '0')).join('')
}

async function fetchBytes(url) {
  const response = await fetch(url, { cache: 'no-store' })
  if (!response.ok) throw new Error(url.pathname + ' fetch failed (HTTP ' + response.status + ')')
  return new Uint8Array(await response.arrayBuffer())
}

function requireField(ok, field) {
  if (!ok) throw new Error('Invalid Myaku export_manifest.json: ' + field)
}

async function validate(manifest) {
  requireField(manifest && Object.keys(manifest).sort().join() === fields.join(), 'fields')
  for (const field of fields) {
    requireField(['files', 'schema_version'].includes(field) || typeof manifest[field] === 'string', field)
  }
  requireField(manifest.schema_version === 1, 'schema_version')
  requireField(semver.test(manifest.engine_version), 'engine_version')
  if (manifest.engine_version !== engineVersion) {
    throw new Error('Myaku ' + engineVersion + ' runtime cannot boot a ' + manifest.engine_version + ' bundle')
  }
  requireField(manifest.project_name.trim(), 'project_name')
  requireField(manifest.project_version.trim(), 'project_version')
  // An empty dimension is only valid when game.json omits it. See checkGame().
  requireField(['', '2d', '3d'].includes(manifest.dimension), 'dimension')
  requireField(['pure-sim', 'web2d', 'web3d'].includes(manifest.tier), 'tier')
  requireField(manifest.entry_wasm === 'game.wasm', 'entry_wasm')
  requireField(manifest.entry_mpak === 'assets.mpak', 'entry_mpak')

  const gpu = manifest.tier === 'web3d'
  requireField(manifest.wgsl_manifest === (gpu ? shaderIndex : ''), 'wgsl_manifest')
  requireField(manifest.creator_material === '' || (gpu && manifest.creator_material === creatorPack), 'creator_material')
  const paths = ['assets.mpak', 'audio_web.mjs', 'audio_worklet.js', 'game.wasm', 'host.mjs',
    'index.html', 'myaku_web.mjs', 'storage_web.mjs']
  if (manifest.tier !== 'pure-sim') paths.push('canvas2d.mjs', 'input2d.mjs')
  if (gpu) paths.push('renderer3d_webgpu.mjs', shaderIndex, ...shaderPacks.map(file => 'shaders/' + file))
  if (manifest.creator_material) paths.push(creatorPack)
  paths.sort()

  requireField(Array.isArray(manifest.files) && manifest.files.length === paths.length, 'files')
  const table = manifest.files.map((row, i) => {
    requireField(row && Object.keys(row).sort().join() === 'bytes,path,sha256' && row.path === paths[i] &&
      Number.isSafeInteger(row.bytes) && row.bytes > 0 &&
      typeof row.sha256 === 'string' && sha256.test(row.sha256), 'files entry ' + paths[i])
    return { bytes: row.bytes, path: row.path, sha256: row.sha256 }
  })
  const listed = path => table.find(row => row.path === path).sha256
  requireField(manifest.wasm_sha256 === listed('game.wasm'), 'wasm_sha256')
  requireField(manifest.mpak_sha256 === listed('assets.mpak'), 'mpak_sha256')
  if (await digest(new TextEncoder().encode(JSON.stringify(table))) !== manifest.bundle_sha256) {
    throw new Error('Bundle SHA-256 mismatch')
  }
}

// bundle_sha256 covers the file table, not the descriptive fields. Compare those
// with the game.json inside the verified pack. The WASM host validates the archive.
function checkGame(manifest, mpak) {
  const view = new DataView(mpak.buffer, mpak.byteOffset, mpak.byteLength)
  const toc = Number(view.getBigUint64(12, true))
  let game
  for (let i = 0; i < view.getUint32(8, true); i++) {
    const entry = toc + i * 80
    if (view.getBigUint64(entry, true) !== gameJsonId) continue
    const start = Number(view.getBigUint64(entry + 16, true))
    game = parse(mpak.subarray(start, start + Number(view.getBigUint64(entry + 24, true))))
  }
  if (!game) throw new Error('assets.mpak has no game.json')
  for (const [field, packed] of [
    ['project_name', game.name], ['project_version', game.version], ['dimension', game.dimension ?? ''],
  ]) {
    if (manifest[field] !== packed) throw new Error('export_manifest.json ' + field + ' differs from the packed game.json')
  }
}

async function fetchVerified(base) {
  const manifest = parse(await fetchBytes(base))
  await validate(manifest)
  const files = new Map(await Promise.all(manifest.files.map(async file => {
    const bytes = await fetchBytes(new URL(file.path, base))
    if (bytes.length !== file.bytes || await digest(bytes) !== file.sha256) {
      throw new Error(file.path + ' size or SHA-256 mismatch')
    }
    return [file.path, bytes]
  })))
  checkGame(manifest, files.get(manifest.entry_mpak))
  return { manifest, files }
}

// Blob URLs snapshot the verified bytes. They live until close(), because the
// audio worklet loads on a later user gesture.
class VerifiedScripts {
  #files
  #urls = []

  constructor(files) { this.#files = files }

  url(path) {
    const url = URL.createObjectURL(new Blob([this.#files.get(path)], { type: 'text/javascript' }))
    this.#urls.push(url)
    return url
  }

  load(path) { return import(this.url(path)) }

  revoke() { for (const url of this.#urls.splice(0)) URL.revokeObjectURL(url) }
}

/** Mount into a container or canvas. Audio stays inactive until a user gesture.
 * The creator supplies PCM and drives the v2 session and presentation clocks. */
export async function bootMyakuWeb({
  manifestUrl = new URL('./export_manifest.json', import.meta.url),
  mount = document.body,
  renderBlock = frames => new Float32Array(frames * 2),
  atlas = { width: 1, height: 1, rgba: new Uint8Array([255, 255, 255, 255]) },
} = {}) {
  const { manifest, files } = await fetchVerified(new URL(manifestUrl, document.baseURI))
  const scripts = new VerifiedScripts(files)
  try {
    const { mountVerified } = await scripts.load('myaku_web.mjs')
    return await mountVerified({ manifest, files, scripts, mount, renderBlock, atlas })
  } catch (error) {
    scripts.revoke()
    throw error
  }
}

/** Internal. bootMyakuWeb() calls this in the verified copy. It never fetches. */
export async function mountVerified({ manifest, files, scripts, mount, renderBlock, atlas }) {
  const { MyakuWebHost } = await scripts.load('host.mjs')
  const { MyakuWebAudio } = await scripts.load('audio_web.mjs')
  const { MyakuWebStorage } = await scripts.load('storage_web.mjs')
  const host = await MyakuWebHost.fromBytes(files.get(manifest.entry_wasm), files.get(manifest.entry_mpak))
  const audio = new MyakuWebAudio(renderBlock, { workletUrl: scripts.url('audio_worklet.js') })
  const storage = new MyakuWebStorage()
  let canvas, overlayCanvas, renderer = null, input, gpu
  let restoreMountPosition = null
  async function close() {
    input?.dispose()
    renderer?.dispose()
    gpu?.destroy()
    for (const created of [canvas, overlayCanvas, renderer?.canvas]) if (created && created !== mount) created.remove()
    if (restoreMountPosition !== null) mount.style.position = restoreMountPosition
    host.close()
    await audio.close()
    scripts.revoke()
  }
  try {
    if (manifest.tier === 'web3d') {
      if (!navigator.gpu) throw new Error('WebGPU required for web3d')
      const { MyakuWebGpu3D } = await scripts.load('renderer3d_webgpu.mjs')
      const packs = new Map(shaderPacks.map(file => [file, parse(files.get('shaders/' + file))]))
      gpu = await MyakuWebGpu3D.loadFromPacks(parse(files.get(shaderIndex)), packs, {
        creator: manifest.creator_material && parse(files.get(creatorPack)),
      })
    }
    if (manifest.tier !== 'pure-sim') {
      const { Canvas2D, fitPixelCanvas } = await scripts.load('canvas2d.mjs')
      const { attachInput2D } = await scripts.load('input2d.mjs')
      const createCanvas = style => {
        const created = Object.assign(document.createElement('canvas'), { width: 640, height: 360 })
        Object.assign(created.style, style)
        mount.append(created)
        return created
      }
      const mounted = mount instanceof HTMLCanvasElement
      canvas = mounted ? mount : createCanvas()
      if (!gpu) {
        renderer = new Canvas2D(canvas, { atlas })
        input = attachInput2D(renderer)
      } else {
        // One canvas cannot hold both WebGL2 and WebGPU. gpu.present() gets the visible
        // one, and a container mount also gets a transparent 2D overlay for the HUD.
        if (!mounted) {
          if (getComputedStyle(mount).position === 'static') {
            restoreMountPosition = mount.style.position
            mount.style.position = 'relative'
          }
          overlayCanvas = createCanvas({ position: 'absolute', pointerEvents: 'none', margin: 0 })
          renderer = new Canvas2D(overlayCanvas, { atlas, alpha: true })
        }
        input = attachInput2D({
          canvas,
          resize(width, height) {
            this.fit = fitPixelCanvas({ logicalW: width, logicalH: height }, width, height)
            if (!renderer) return
            renderer.resize(width, height)
            const box = getComputedStyle(canvas)
            Object.assign(renderer.canvas.style, {
              left: canvas.offsetLeft + 'px', top: canvas.offsetTop + 'px', width: box.width, height: box.height,
            })
          },
        })
      }
    }
    return { manifest, host, audio, storage, canvas, renderer, input, gpu, close }
  } catch (error) {
    await close()
    throw error
  }
}
