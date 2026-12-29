// Minimal event and drawing surfaces for headless player tests.
export function makeEmitter() {
  const listeners = new Map()
  return {
    addEventListener(type, handler) {
      if (!listeners.has(type)) listeners.set(type, new Set())
      listeners.get(type).add(handler)
    },
    removeEventListener(type, handler) {
      listeners.get(type)?.delete(handler)
    },
    emit(type, event = {}) {
      for (const handler of [...(listeners.get(type) ?? [])]) handler(event)
    },
    listenerCount() {
      let total = 0
      for (const set of listeners.values()) total += set.size
      return total
    },
  }
}

function makeStub2DContext() {
  const gradient = { addColorStop() {} }
  const noop = () => {}
  return new Proxy({}, {
    get(_target, prop) {
      if (prop === "createLinearGradient" || prop === "createRadialGradient") return () => gradient
      if (prop === "measureText") return () => ({ width: 20 })
      if (prop === "getImageData") return () => ({ data: new Uint8ClampedArray(4) })
      return noop
    },
    set() {
      return true
    },
  })
}

function makeStubWebGL2Context() {
  const noop = () => {}
  const constants = { ACTIVE_UNIFORMS: 0x8b86, LINK_STATUS: 0x8b82, COMPILE_STATUS: 0x8b81 }
  return new Proxy(constants, {
    get(target, prop) {
      if (prop in target) return target[prop]
      if (prop === "getProgramParameter") return (_program, pname) => (pname === constants.ACTIVE_UNIFORMS ? 0 : true)
      if (prop === "getShaderParameter") return () => true
      if (prop === "getProgramInfoLog" || prop === "getShaderInfoLog") return () => ""
      if (prop === "getAttribLocation") return () => 0
      if (prop === "getUniformLocation") return () => ({})
      if (prop === "checkFramebufferStatus") return () => 0x8cd5
      if (prop === "createProgram" || prop === "createShader" || prop === "createBuffer" ||
          prop === "createTexture" || prop === "createFramebuffer" || prop === "createVertexArray" ||
          prop === "createRenderbuffer") return () => ({})
      return noop
    },
    set() {
      return true
    },
  })
}

export function makeCanvas(kind) {
  const emitter = makeEmitter()
  const captures = []
  const ctx2d = makeStub2DContext()
  const gl2 = makeStubWebGL2Context()
  return {
    ...emitter,
    width: 640,
    height: 360,
    clientWidth: 640,
    clientHeight: 360,
    style: {},
    captures,
    setPointerCapture(id) {
      captures.push(id)
    },
    getBoundingClientRect() {
      return { left: 0, top: 0, width: 640, height: 360 }
    },
    getContext(type) {
      if (kind === "2d" && type === "2d") return ctx2d
      if (kind === "3d" && type === "webgl2") return gl2
      return null
    },
  }
}
