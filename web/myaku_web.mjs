import { MyakuWebHost } from './host.mjs'
import { MyakuWebAudio } from './audio_web.mjs'
import { MyakuWebStorage } from './storage_web.mjs'

const shaderIndex = 'shaders/wgsl_manifest.json'
const creatorPack = 'shaders/creator.frag.wgsl.pack.json'
const fields = [
  'bundle_sha256', 'creator_material', 'dimension', 'engine_version', 'entry_mpak', 'entry_wasm',
  'files', 'mpak_sha256', 'project_name', 'project_version', 'schema_version', 'tier',
  'wasm_sha256', 'wgsl_manifest',
]

async function digest(bytes) {
  if (!globalThis.crypto?.subtle) throw new Error('SHA-256 requires HTTPS or loopback HTTP')
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes))
  return Array.from(hash, byte => byte.toString(16).padStart(2, '0')).join('')
}

async function get(url) {
  const response = await fetch(url, { cache: 'no-store' })
  if (!response.ok) throw new Error(url.pathname + ' fetch failed (HTTP ' + response.status + ')')
  return response
}

async function validate(manifest) {
  const bad = () => { throw new Error('Invalid Myaku export_manifest.json') }
  if (!manifest || Object.keys(manifest).sort().join() !== fields.join() ||
      fields.some(key => !['files', 'schema_version'].includes(key) && typeof manifest[key] !== 'string') ||
      manifest.schema_version !== 1 || !manifest.engine_version || !manifest.project_name.trim() ||
      !['', '2d', '3d'].includes(manifest.dimension) || !['pure-sim', 'web2d', 'web3d'].includes(manifest.tier) ||
      manifest.entry_wasm !== 'game.wasm' || manifest.entry_mpak !== 'assets.mpak' ||
      !Array.isArray(manifest.files)) bad()

  const gpu = manifest.tier === 'web3d'
  const paths = ['assets.mpak', 'audio_web.mjs', 'audio_worklet.js', 'game.wasm', 'host.mjs',
    'index.html', 'myaku_web.mjs', 'storage_web.mjs']
  if (manifest.tier !== 'pure-sim') paths.push('canvas2d.mjs', 'input2d.mjs')
  if (manifest.wgsl_manifest !== (gpu ? shaderIndex : '')) bad()
  if (gpu) {
    paths.push('renderer3d_webgpu.mjs', shaderIndex)
    for (const stage of ['pbr3d.vert', 'pbr3d.frag', 'depth.vert']) paths.push('shaders/' + stage + '.wgsl.pack.json')
  }
  if (manifest.creator_material) {
    if (!gpu || manifest.creator_material !== creatorPack) bad()
    paths.push(creatorPack)
  }
  paths.sort()
  if (manifest.files.length !== paths.length) bad()
  const table = manifest.files.map((row, i) => {
    if (!row || Object.keys(row).sort().join() !== 'bytes,path,sha256' ||
        !Number.isSafeInteger(row.bytes) || row.bytes <= 0 || row.path !== paths[i] ||
        typeof row.sha256 !== 'string' || !/^[a-f0-9]{64}$/.test(row.sha256) ||
        (row.path === 'game.wasm' && row.sha256 !== manifest.wasm_sha256) ||
        (row.path === 'assets.mpak' && row.sha256 !== manifest.mpak_sha256)) bad()
    return { bytes: row.bytes, path: row.path, sha256: row.sha256 }
  })
  if (await digest(new TextEncoder().encode(JSON.stringify(table))) !== manifest.bundle_sha256) {
    throw new Error('Bundle SHA-256 mismatch')
  }
}

// The Batch 1 host accepts URLs. Use immutable snapshots so its instantiation
// and pack load consume the exact buffers that passed verification.
async function createHost(files) {
  const wasm = URL.createObjectURL(new Blob([files.get('game.wasm')], { type: 'application/wasm' }))
  const mpak = URL.createObjectURL(new Blob([files.get('assets.mpak')]))
  try {
    return await MyakuWebHost.load(wasm, mpak)
  } finally {
    URL.revokeObjectURL(wasm)
    URL.revokeObjectURL(mpak)
  }
}

/** Mount into a container or canvas. Audio stays inactive until a user gesture.
 * The creator supplies PCM and drives the v2 session and presentation clocks. */
export async function bootMyakuWeb({
  manifestUrl = new URL('./export_manifest.json', import.meta.url),
  mount = document.body,
  renderBlock = frames => new Float32Array(frames * 2),
  atlas = { width: 1, height: 1, rgba: new Uint8Array([255, 255, 255, 255]) },
} = {}) {
  const base = new URL(manifestUrl, document.baseURI)
  const url = path => new URL(path, base)
  const manifest = await (await get(base)).json()
  await validate(manifest)
  const files = new Map()
  await Promise.all(manifest.files.map(async file => {
    const bytes = await (await get(url(file.path))).arrayBuffer()
    if (bytes.byteLength !== file.bytes || await digest(bytes) !== file.sha256) {
      throw new Error(file.path + ' size or SHA-256 mismatch')
    }
    if (file.path === manifest.entry_wasm || file.path === manifest.entry_mpak) files.set(file.path, bytes)
  }))

  const host = await createHost(files)
  const audio = new MyakuWebAudio(renderBlock)
  const storage = new MyakuWebStorage()
  let canvas, renderer, input, gpu
  async function close() {
    input?.dispose()
    renderer?.dispose()
    gpu?.destroy()
    if (canvas && canvas !== mount) canvas.remove()
    host.close()
    await audio.close()
  }
  try {
    if (manifest.tier === 'web3d') {
      if (!navigator.gpu) throw new Error('WebGPU required for web3d')
      const { MyakuWebGpu3D } = await import('./renderer3d_webgpu.mjs')
      gpu = await MyakuWebGpu3D.load(url(shaderIndex), manifest.creator_material && url(creatorPack))
    }
    if (manifest.tier !== 'pure-sim') {
      const { Canvas2D } = await import('./canvas2d.mjs')
      const { attachInput2D } = await import('./input2d.mjs')
      canvas = mount instanceof HTMLCanvasElement ? mount : document.createElement('canvas')
      if (canvas !== mount) {
        canvas.width = 640
        canvas.height = 360
        mount.append(canvas)
      }
      renderer = new Canvas2D(canvas, { atlas })
      input = attachInput2D(renderer)
    }
    return { manifest, host, audio, storage, canvas, renderer, input, gpu, close }
  } catch (error) {
    await close()
    throw error
  }
}
