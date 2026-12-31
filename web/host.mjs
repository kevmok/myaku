// The host owns network I/O and scratch memory. Blood owns validation,
// the authoritative clock, event order and checkpoint data.
const decoder = new TextDecoder('utf-8', { fatal: true })
const encoder = new TextEncoder()

async function fetchBytes(url, kind) {
  const response = await fetch(url)
  if (!response.ok) throw new Error(kind + ' fetch failed (HTTP ' + response.status + ') ' + url)
  return new Uint8Array(await response.arrayBuffer())
}

export class MyakuWebHost {
  static async load(wasmURL, mpakURL) {
    const module = await WebAssembly.compile(await fetchBytes(wasmURL, 'wasm'))
    if (WebAssembly.Module.imports(module).length) throw new Error('v2 WASM must have zero imports')
    const wasm = (await WebAssembly.instantiate(module)).exports
    const host = new MyakuWebHost(wasm)
    try {
      host.#load(wasm.myaku_web_v2_load_mpak, await fetchBytes(mpakURL, 'mpak'))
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

  #read(copy) {
    this.#reserve(1)
    let size = copy(this.#handle, this.#ptr, this.#capacity) >>> 0
    if (size > this.#capacity) {
      this.#reserve(size)
      size = copy(this.#handle, this.#ptr, this.#capacity) >>> 0
      if (size > this.#capacity) throw new Error('unstable v2 output size')
    }
    // Any Blood call can grow memory and detach an earlier view.
    return decoder.decode(new Uint8Array(this.#wasm.memory.buffer, this.#ptr, size))
  }

  #load(load, bytes) {
    this.#reserve(bytes.length)
    new Uint8Array(this.#wasm.memory.buffer, this.#ptr, bytes.length).set(bytes)
    if (load(this.#handle, this.#ptr, bytes.length) !== 0) {
      throw new Error(this.#read(this.#wasm.myaku_web_v2_last_error) || 'v2 load failed')
    }
  }

  #hash(operation) {
    if (!this.#handle) throw new Error('closed v2 session')
    const hash = operation(this.#handle)
    const error = this.#read(this.#wasm.myaku_web_v2_last_error)
    if (error) throw new Error(error)
    return BigInt.asUintN(64, hash).toString()
  }

  loadTape(json) {
    this.#load(this.#wasm.myaku_web_v2_load_tape, encoder.encode(json))
  }

  step() {
    const hash = this.#hash(this.#wasm.myaku_web_v2_step)
    return { hash, events: JSON.parse(this.#read(this.#wasm.myaku_web_v2_events)) }
  }

  save() { return this.#hash(this.#wasm.myaku_web_v2_save) }
  restore() { return this.#hash(this.#wasm.myaku_web_v2_restore) }

  // Pass original JSON text to preserve arbitrary u64 seeds and action IDs.
  replay(json) {
    this.loadTape(json)
    const { total_ticks: ticks, checkpoint_tick: checkpoint = Math.floor(ticks / 2) } = JSON.parse(json)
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
