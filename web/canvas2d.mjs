// Mirrors pkg/draw/camera2d.blood. All coordinates use the top-left origin.
export function fitPixelCanvas(
  { logicalW = 320, logicalH = 180, belowMin = 'aspect_fit_fallback' },
  drawableW, drawableH,
) {
  if (belowMin !== 'aspect_fit_fallback' && belowMin !== 'clamp_1x') {
    throw new RangeError('Unknown belowMin policy')
  }
  const fit = {
    logicalW, logicalH, drawableW, drawableH, belowMin, scale: 0, isBelowMinimum: false,
    offsetX: 0, offsetY: 0, destW: 0, destH: 0,
    visibleRect: { x: 0, y: 0, width: 0, height: 0 },
  }
  if (![logicalW, logicalH, drawableW, drawableH].every(validSize)) return fit

  const k = Math.floor(Math.min(drawableW / logicalW, drawableH / logicalH))
  fit.isBelowMinimum = k === 0
  if (k || belowMin === 'clamp_1x') {
    fit.scale = k || 1
    fit.destW = logicalW * fit.scale
    fit.destH = logicalH * fit.scale
  } else {
    // W18 uses u64 products, which can exceed the exact integer range of Number.
    const [w, h, dw, dh] = [logicalW, logicalH, drawableW, drawableH].map(BigInt)
    fit.destW = dw * h > dh * w ? Math.max(1, Number((dh * w + h / 2n) / h)) : drawableW
    fit.destH = dw * h > dh * w ? drawableH : Math.max(1, Number((dw * h + w / 2n) / w))
  }
  fit.offsetX = Math.trunc((drawableW - fit.destW) / 2) || 0
  fit.offsetY = Math.trunc((drawableH - fit.destH) / 2) || 0
  const x = Math.max(0, fit.offsetX)
  const y = Math.max(0, fit.offsetY)
  fit.visibleRect = {
    x, y,
    width: Math.min(drawableW, fit.offsetX + fit.destW) - x,
    height: Math.min(drawableH, fit.offsetY + fit.destH) - y,
  }
  return fit
}

function validSize(n) {
  return Number.isInteger(n) && n > 0 && n <= 0x7fffffff
}

const vertexSource = `#version 300 es
layout(location=0) in vec4 rect;
layout(location=1) in vec4 region;
layout(location=2) in vec4 color;
layout(location=3) in vec4 clipRect;
uniform vec2 size;
out vec2 uv;
flat out vec4 tint;
flat out int textured;
void main() {
  vec2 corner = vec2(gl_VertexID & 1, gl_VertexID >> 1);
  vec2 p = clamp(rect.xy + corner * rect.zw, clipRect.xy, clipRect.zw);
  uv = mix(region.xy, region.zw, (p - rect.xy) / rect.zw);
  textured = int(region.x >= 0.0);
  tint = color;
  gl_Position = vec4(p / size * vec2(2., -2.) + vec2(-1., 1.), 0., 1.);
}`

const fragmentSource = `#version 300 es
precision highp float;
uniform highp sampler2D atlas;
in vec2 uv;
flat in vec4 tint;
flat in int textured;
out vec4 pixel;
void main() {
  pixel = textured == 1 ? texture(atlas, uv) * tint : tint;
}`

function createProgram(gl) {
  const program = gl.createProgram()
  for (const [type, source] of [[gl.VERTEX_SHADER, vertexSource], [gl.FRAGMENT_SHADER, fragmentSource]]) {
    const shader = gl.createShader(type)
    gl.shaderSource(shader, source)
    gl.compileShader(shader)
    gl.attachShader(program, shader)
    gl.deleteShader(shader)
  }
  gl.linkProgram(program)
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
    const logs = gl.getAttachedShaders(program).map(s => gl.getShaderInfoLog(s))
    throw new Error([gl.getProgramInfoLog(program), ...logs].join('\n'))
  }
  return program
}

function texture(gl, { width, height, rgba = null }) {
  const tex = gl.createTexture()
  gl.bindTexture(gl.TEXTURE_2D, tex)
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST)
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST)
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE)
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE)
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, width, height, 0, gl.RGBA, gl.UNSIGNED_BYTE, rgba)
  return tex
}

// One instanced strip per quad. Clip before rasterization, preserving the original
// UV mapping. Stable z order includes both glyphs and solid panels in one batch.
function pack(quads) {
  const data = new Float32Array(quads.length * 16)
  let i = 0
  for (const q of quads.toSorted((a, b) => (a.z ?? 0) - (b.z ?? 0))) {
    const { x, y, width, height, u0 = -1, v0 = 0, u1 = 1, v1 = 1, clip } = q
    if (!(width > 0 && height > 0) || (clip && !(clip.width > 0 && clip.height > 0))) continue
    data.set([x, y, width, height, u0, v0, u1, v1], i)
    data.set(q.color ?? [1, 1, 1, 1], i + 8)
    data.set(clip ? [clip.x, clip.y, clip.x + clip.width, clip.y + clip.height]
      : [x, y, x + width, y + height], i + 12)
    i += 16
  }
  return data.subarray(0, i)
}

/**
 * Owns a WebGL2 canvas. Atlas is {width, height, rgba} in top-down RGBA8.
 * render({sprites, hud}) accepts {x,y,width,height,z?,clip?,color?,u0?,v0?,u1?,v1?}.
 * UVs are normalized atlas edges. Omit UVs for a solid straight-alpha [0,1] color.
 * World quads use logical pixels, HUD quads and clips use backing-store pixels.
 * alpha: true clears to transparent so the canvas can overlay a WebGPU canvas.
 */
export class Canvas2D {
  #config
  #atlas
  #gpu
  #world = pack([])
  #hud = pack([])
  #events = new AbortController()

  constructor(canvas, { atlas, logicalW = 320, logicalH = 180, belowMin, alpha = false } = {}) {
    this.canvas = canvas
    this.#config = { logicalW, logicalH, belowMin, alpha }
    this.fit = fitPixelCanvas(this.#config, canvas.width, canvas.height)
    const gl = canvas.getContext('webgl2', {
      alpha, antialias: false, depth: false, preserveDrawingBuffer: true,
    })
    if (!gl) throw new Error('WebGL2 required for Canvas2D')
    this.gl = gl
    const limit = gl.getParameter(gl.MAX_TEXTURE_SIZE)
    if (![logicalW, logicalH, atlas?.width, atlas?.height].every(n => validSize(n) && n <= limit)
        || !(atlas.rgba instanceof Uint8Array) || atlas.rgba.length !== atlas.width * atlas.height * 4) {
      throw new RangeError('Invalid logical size or RGBA8 atlas')
    }
    this.#atlas = { width: atlas.width, height: atlas.height, rgba: new Uint8Array(atlas.rgba) }
    const options = { signal: this.#events.signal }
    canvas.addEventListener('webglcontextlost', event => {
      event.preventDefault()
      this.#gpu = null
    }, options)
    canvas.addEventListener('webglcontextrestored', () => {
      this.#initialize()
      this.render()
    }, options)
    this.#initialize()
  }

  #initialize() {
    const gl = this.gl
    const program = createProgram(gl)
    const size = gl.getUniformLocation(program, 'size')
    const vao = gl.createVertexArray()
    gl.bindVertexArray(vao)
    const buffer = gl.createBuffer()
    gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
    for (let i = 0; i < 4; i++) {
      gl.enableVertexAttribArray(i)
      gl.vertexAttribPointer(i, 4, gl.FLOAT, false, 64, i * 16)
      gl.vertexAttribDivisor(i, 1)
    }
    const target = texture(gl, { width: this.fit.logicalW, height: this.fit.logicalH })
    const fbo = gl.createFramebuffer()
    gl.bindFramebuffer(gl.FRAMEBUFFER, fbo)
    gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, target, 0)
    if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE) {
      throw new Error('Incomplete logical framebuffer')
    }
    const atlas = texture(gl, this.#atlas)
    gl.disable(gl.DITHER)
    gl.enable(gl.BLEND)
    gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ONE, gl.ONE_MINUS_SRC_ALPHA)
    gl.clearColor(0, 0, 0, this.#config.alpha ? 0 : 1)
    this.#gpu = { program, size, vao, buffer, target, fbo, atlas }
  }

  get paused() {
    return !this.#gpu || this.gl.isContextLost()
  }

  resize(width, height) {
    const canvas = this.canvas
    if (this.fit.drawableW === width && this.fit.drawableH === height &&
        canvas.width === width && canvas.height === height) return this.fit
    if (canvas.width !== width) canvas.width = width
    if (canvas.height !== height) canvas.height = height
    this.fit = fitPixelCanvas(this.#config, canvas.width, canvas.height)
    this.render()
    return this.fit
  }

  #draw(data, width, height) {
    if (!data.length) return
    const gl = this.gl
    gl.viewport(0, 0, width, height)
    gl.uniform2f(this.#gpu.size, width, height)
    gl.bufferData(gl.ARRAY_BUFFER, data, gl.STREAM_DRAW)
    gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, data.length / 16)
  }

  render(frame) {
    if (frame) {
      this.#world = pack(frame.sprites ?? [])
      this.#hud = pack(frame.hud ?? [])
    }
    const { drawableW, drawableH, logicalW, logicalH, offsetX, offsetY, destW, destH } = this.fit
    if (this.paused || !destW || !destH) return false
    const gl = this.gl
    const { program, vao, buffer, fbo, atlas } = this.#gpu
    gl.useProgram(program)
    gl.bindVertexArray(vao)
    gl.bindBuffer(gl.ARRAY_BUFFER, buffer)
    gl.bindTexture(gl.TEXTURE_2D, atlas)
    gl.bindFramebuffer(gl.FRAMEBUFFER, fbo)
    gl.clear(gl.COLOR_BUFFER_BIT)
    this.#draw(this.#world, logicalW, logicalH)

    gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER, null)
    gl.clear(gl.COLOR_BUFFER_BIT)
    const bottom = drawableH - offsetY - destH
    gl.blitFramebuffer(0, 0, logicalW, logicalH, offsetX, bottom,
      offsetX + destW, bottom + destH, gl.COLOR_BUFFER_BIT, gl.NEAREST)
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, null)
    this.#draw(this.#hud, drawableW, drawableH)
    return true
  }

  // Synchronous diagnostic readback in the same top-down order as the atlas.
  readbackRgba() {
    if (this.paused || !this.fit.destW) return null
    const gl = this.gl
    const { drawableW: w, drawableH: h } = this.fit
    const pixels = new Uint8Array(w * h * 4)
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER, null)
    gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, pixels)
    const row = new Uint8Array(w * 4)
    for (let y = 0; y < Math.floor(h / 2); y++) {
      const a = y * row.length
      const b = (h - 1 - y) * row.length
      row.set(pixels.subarray(a, a + row.length))
      pixels.copyWithin(a, b, b + row.length)
      pixels.set(row, b)
    }
    return pixels
  }

  setAtlas(atlas) {
    const gl = this.gl
    const limit = gl.getParameter(gl.MAX_TEXTURE_SIZE)
    if (![atlas?.width, atlas?.height].every(n => validSize(n) && n <= limit)
        || !(atlas.rgba instanceof Uint8Array) || atlas.rgba.length !== atlas.width * atlas.height * 4) {
      throw new RangeError('Invalid RGBA8 atlas')
    }
    this.#atlas = { width: atlas.width, height: atlas.height, rgba: new Uint8Array(atlas.rgba) }
    if (this.#gpu) {
      gl.deleteTexture(this.#gpu.atlas)
      this.#gpu.atlas = texture(gl, this.#atlas)
    }
  }

  dispose() {
    this.#events.abort()
    if (!this.#gpu) return
    const gl = this.gl
    const { program, vao, buffer, fbo, target, atlas } = this.#gpu
    gl.deleteProgram(program)
    gl.deleteVertexArray(vao)
    gl.deleteBuffer(buffer)
    gl.deleteFramebuffer(fbo)
    gl.deleteTexture(target)
    gl.deleteTexture(atlas)
    this.#gpu = null
  }
}
