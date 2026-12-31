// The host owns network I/O and scratch memory. Blood owns validation,
// the authoritative clock, event order and checkpoint data.
const decoder = new TextDecoder('utf-8', { fatal: true })
const encoder = new TextEncoder()

const liveExports = [
  'myaku_web_v2_start_live', 'myaku_web_v2_step_live', 'myaku_web_v2_state_json', 'myaku_web_v2_read_asset',
]

async function fetchBytes(url, kind) {
  const response = await fetch(url)
  if (!response.ok) throw new Error(kind + ' fetch failed (HTTP ' + response.status + ') ' + url)
  return new Uint8Array(await response.arrayBuffer())
}

// BigInt arguments wrap silently at the WASM boundary, and Numbers above 2^53
// have already lost bits.
function u64(value, name) {
  const n = BigInt(value)
  if (n !== BigInt.asUintN(64, n) || (typeof value === 'number' && !Number.isSafeInteger(value))) {
    throw new RangeError(name + ' must be an exact u64. Pass a BigInt or decimal string')
  }
  return n
}

/** The packed asset ID of a project-relative path, FNV-1a 64 as in pkg/assets. */
export function assetIdFromPath(path) {
  let id = 0xcbf29ce484222325n
  for (const byte of encoder.encode(path)) id = BigInt.asUintN(64, (id ^ BigInt(byte)) * 0x100000001b3n)
  return id || 1n
}

/** The game WASM predates live sessions. It can still replay tapes. */
export class LiveApiUnavailableError extends Error {
  constructor(missing) {
    super('This game.wasm is replay-only. Missing exports: ' + missing.join(', '))
    this.name = 'LiveApiUnavailableError'
  }
}

export class MyakuWebHost {
  static async load(wasmURL, mpakURL) {
    return MyakuWebHost.fromBytes(await fetchBytes(wasmURL, 'wasm'), await fetchBytes(mpakURL, 'mpak'))
  }

  /** Instantiate from buffers the caller already holds, typically verified ones. */
  static async fromBytes(wasmBytes, mpakBytes) {
    const module = await WebAssembly.compile(wasmBytes)
    if (WebAssembly.Module.imports(module).length) throw new Error('v2 WASM must have zero imports')
    const wasm = (await WebAssembly.instantiate(module)).exports
    const host = new MyakuWebHost(wasm)
    try {
      host.#load(wasm.myaku_web_v2_load_mpak, new Uint8Array(mpakBytes))
      return host
    } catch (error) {
      host.close()
      throw error
    }
  }

  #wasm
  #handle
  #ptr = 0
  #capacity = 0

  constructor(wasm) {
    this.#wasm = wasm
    this.#handle = wasm.myaku_web_v2_create()
    if (!this.#handle) throw new Error('v2 session creation failed')
  }

  close() {
    if (!this.#handle) return
    this.#wasm.myaku_web_v2_destroy(this.#handle)
    if (this.#ptr) this.#wasm.blood_free(this.#ptr, this.#capacity)
    this.#handle = 0n
  }

  #reserve(size) {
    if (!this.#handle) throw new Error('closed v2 session')
    if (this.#capacity >= size && this.#ptr) return
    const capacity = Math.max(1024, size)
    const ptr = this.#wasm.blood_alloc(capacity, 16) >>> 0
    if (!ptr) throw new Error('v2 scratch allocation failed')
    if (this.#ptr) this.#wasm.blood_free(this.#ptr, this.#capacity)
    this.#ptr = ptr
    this.#capacity = capacity
  }

  #readBytes(copy) {
    this.#reserve(1)
    let size = copy(this.#handle, this.#ptr, this.#capacity) >>> 0
    if (size > this.#capacity) {
      this.#reserve(size)
      size = copy(this.#handle, this.#ptr, this.#capacity) >>> 0
      if (size > this.#capacity) throw new Error('unstable v2 output size')
    }
    // Any Blood call can grow memory and detach an earlier view.
    return new Uint8Array(this.#wasm.memory.buffer, this.#ptr, size)
  }

  #read(copy) { return decoder.decode(this.#readBytes(copy)) }

  #lastError() { return this.#read(this.#wasm.myaku_web_v2_last_error) }

  #write(bytes) {
    this.#reserve(bytes.length)
    new Uint8Array(this.#wasm.memory.buffer, this.#ptr, bytes.length).set(bytes)
  }

  #load(load, bytes) {
    this.#write(bytes)
    if (load(this.#handle, this.#ptr, bytes.length) !== 0) throw new Error(this.#lastError() || 'v2 load failed')
  }

  #hash(operation) {
    if (!this.#handle) throw new Error('closed v2 session')
    const hash = operation(this.#handle)
    const error = this.#lastError()
    if (error) throw new Error(error)
    return BigInt.asUintN(64, hash).toString()
  }

  #frame(operation) {
    const hash = this.#hash(operation)
    return { hash, events: JSON.parse(this.#read(this.#wasm.myaku_web_v2_events)) }
  }

  #live(name) {
    const missing = liveExports.filter(key => typeof this.#wasm[key] !== 'function')
    if (missing.length) throw new LiveApiUnavailableError(missing)
    return this.#wasm[name]
  }

  loadTape(json) {
    this.#load(this.#wasm.myaku_web_v2_load_tape, encoder.encode(json))
  }

  step() { return this.#frame(this.#wasm.myaku_web_v2_step) }

  save() { return this.#hash(this.#wasm.myaku_web_v2_save) }
  restore() { return this.#hash(this.#wasm.myaku_web_v2_restore) }

  hasLiveApi() { return liveExports.every(name => typeof this.#wasm[name] === 'function') }

  /** Start a fresh game at tick 0. Drive it with stepLive(), one input per tick. */
  startLive(seed) {
    const start = this.#live('myaku_web_v2_start_live')
    const value = u64(seed, 'seed')
    if (!this.#handle) throw new Error('closed v2 session')
    if (start(this.#handle, value) !== 0) throw new Error(this.#lastError() || 'v2 live start failed')
  }

  /** Advance one tick with a v2 tick input object, in the shape of a tape's run.input. */
  stepLive(input) {
    const step = this.#live('myaku_web_v2_step_live')
    const bytes = encoder.encode(JSON.stringify(input))
    this.#write(bytes)
    return this.#frame(handle => step(handle, this.#ptr, bytes.length))
  }

  /** The current simulation state. Presentation only: integers above 2^53 round. */
  readStateJson() {
    const text = this.#read(this.#live('myaku_web_v2_state_json'))
    if (!text) throw new Error(this.#lastError() || 'no v2 session state')
    return JSON.parse(text)
  }

  /** A copy of one packed asset's exact bytes. See assetIdFromPath(). */
  readAssetBytes(assetId) {
    const read = this.#live('myaku_web_v2_read_asset')
    const id = u64(assetId, 'assetId')
    const bytes = this.#readBytes((handle, ptr, capacity) => read(handle, id, ptr, capacity)).slice()
    if (!bytes.length) {
      const error = this.#lastError()
      if (error) throw new Error(error)
    }
    return bytes
  }

  // Pass original JSON text to preserve arbitrary u64 seeds and action IDs.
  replay(json) {
    this.loadTape(json)
    const parsed = JSON.parse(json)
    const ticks = parsed.total_ticks
    // Blood reads an explicit null as an omitted checkpoint.
    const checkpoint = parsed.checkpoint_tick ?? Math.floor(ticks / 2)
    const forward = []
    const suffix = []
    let saved
    for (let tick = 0; tick < ticks; tick++) {
      if (tick === checkpoint) saved = this.save()
      forward.push(this.step())
    }
    if (this.restore() !== saved) throw new Error('checkpoint hash mismatch at tick ' + checkpoint)
    for (let i = checkpoint; i < ticks; i++) {
      const frame = this.step()
      if (JSON.stringify(frame) !== JSON.stringify(forward[i])) throw new Error('restored divergence at tick ' + (i + 1))
      suffix.push(frame)
    }
    return { forward, suffix }
  }
}
