// The CSS rect and actual backing dimensions are both needed: rounding a fractional
// CSS size to whole device pixels makes the effective scale differ on each axis.
export function resolvePixelPointer(clientX, clientY, space, fit, camera = {}, uiConsumed = false) {
  const reject = (reason, drawableX = 0, drawableY = 0) =>
    ({ inCanvas: false, aimValid: false, reject: reason, drawableX, drawableY })
  const { rect, drawableW, drawableH } = space
  if (uiConsumed) return reject('ui_consumed')
  if (!drawableW || !drawableH) return reject('no_drawable')
  if (!(rect.width > 0 && rect.height > 0)) return reject('invalid_metrics')
  const { logicalW, logicalH, visibleRect: v } = fit
  if (drawableW !== fit.drawableW || drawableH !== fit.drawableH || !v.width || !v.height) {
    return reject('invalid_canvas')
  }
  const drawableX = (clientX - rect.left) * drawableW / rect.width
  const drawableY = (clientY - rect.top) * drawableH / rect.height
  if (!Number.isFinite(drawableX) || !Number.isFinite(drawableY)) return reject('invalid_pointer')
  if (drawableX < v.x || drawableY < v.y || drawableX >= v.x + v.width || drawableY >= v.y + v.height) {
    return reject('letterbox_bar', drawableX, drawableY)
  }
  const x = drawableX - fit.offsetX
  const y = drawableY - fit.offsetY
  const canvasX = fit.scale ? x / fit.scale : x * logicalW / fit.destW
  const canvasY = fit.scale ? y / fit.scale : y * logicalH / fit.destH
  const { centerX = 0, centerY = 0, zoomPxPerMeter, pixelArtIntegerScale, roll = 0 } = camera
  let zoom = Number.isFinite(zoomPxPerMeter) && zoomPxPerMeter > 0 ? zoomPxPerMeter : 1
  if (pixelArtIntegerScale) zoom = Math.max(1, Math.round(zoom))
  const dx = (canvasX - logicalW / 2) / zoom
  const dy = (logicalH / 2 - canvasY) / zoom
  const c = Math.cos(roll), s = Math.sin(roll)
  const worldX = centerX + c * dx + s * dy
  const worldY = centerY - s * dx + c * dy
  if (!Number.isFinite(worldX) || !Number.isFinite(worldY)) return reject('invalid_canvas')
  return {
    inCanvas: true, aimValid: true, reject: null, drawableX, drawableY, canvasX, canvasY,
    pixelX: Math.min(logicalW - 1, Math.floor(canvasX)),
    pixelY: Math.min(logicalH - 1, Math.floor(canvasY)), worldX, worldY,
  }
}

// core.shape_stick: ScaledRadial, then the platform's right-stick bowtie and gamma.
export function shapeStick(x, y, deadzone = 0.20, aim = false) {
  if (!Number.isFinite(x)) x = 0
  if (!Number.isFinite(y)) y = 0
  const d = Number.isFinite(deadzone) ? Math.min(0.35, Math.max(0.12, deadzone)) : 0.20
  const m = Math.hypot(x, y)
  if (m <= d) return [0, 0]
  const k = Math.min(1, (m - d) / (1 - d)) / m
  x *= k
  y *= k
  if (aim) {
    const width = (1 - d) * 0.35
    const dx = d + width * Math.abs(y)
    const dy = d + width * Math.abs(x)
    if (Math.abs(x) < dx) x = 0
    if (Math.abs(y) < dy) y = 0
    const gamma = Math.min(1, Math.hypot(x, y)) ** 0.8
    x *= gamma
    y *= gamma
  }
  return [x || 0, y || 0]
}

function pollPads(pads, keys, deadzone) {
  let move = [0, 0], look = [0, 0], buttons = 0
  let triggerPrimary = 0, triggerSecondary = 0
  for (const pad of pads) {
    if (!pad?.connected || pad.mapping !== 'standard') continue
    const [x, y, rx, ry] = pad.axes
    if (Math.hypot(x, y) > Math.hypot(...move)) move = [x, y]
    const aim = shapeStick(rx, ry, deadzone, true)
    if (Math.hypot(...aim) > Math.hypot(...look)) look = aim
    for (let i = 0; i < Math.min(32, pad.buttons.length); i++) {
      if (pad.buttons[i].pressed) buttons |= 1 << i
    }
    triggerPrimary = Math.max(triggerPrimary, pad.buttons[7]?.value || 0)
    triggerSecondary = Math.max(triggerSecondary, pad.buttons[6]?.value || 0)
  }
  const held = (code, arrow, button) => Number(keys.has(code) || keys.has(arrow) || !!(buttons & (1 << button)))
  const dx = held('KeyD', 'ArrowRight', 15) - held('KeyA', 'ArrowLeft', 14)
  const dy = held('KeyS', 'ArrowDown', 13) - held('KeyW', 'ArrowUp', 12)
  const length = Math.hypot(dx, dy)
  move = shapeStick(...move, deadzone)
  if (length && Math.hypot(...move) < 0.30) move = [dx / length, dy / length]
  return {
    moveX: move[0], moveY: move[1], lookX: look[0], lookY: look[1],
    triggerPrimary: Math.min(1, triggerPrimary), triggerSecondary: Math.min(1, triggerSecondary),
    gamepadHeld: buttons >>> 0,
  }
}

/**
 * Attach to a CSS-sized, borderless Canvas2D. poll() consumes edges once per tick.
 * Change camera fields in place as the view moves. consumePointer can reserve HUD hits.
 */
export function attachInput2D(renderer, { camera = {}, deadzone, consumePointer } = {}) {
  const { canvas } = renderer
  const events = new AbortController()
  const options = { signal: events.signal }
  const keys = new Set(), pressed = new Set(), released = new Set()
  let held = 0, downs = 0, ups = 0, lastButtons = 0
  let wheelX = 0, wheelY = 0, pointer = null
  let focused = document.hasFocus()
  let lastDpr, animationFrame

  function syncSize() {
    const rect = canvas.getBoundingClientRect()
    const dpr = window.devicePixelRatio
    lastDpr = dpr
    const drawableW = Math.round(rect.width * dpr)
    const drawableH = Math.round(rect.height * dpr)
    renderer.resize(drawableW, drawableH)
    return { rect, drawableW, drawableH }
  }

  // Chrome can change device scale without a CSS resize or media-query event.
  // Only measure layout on change. Events and poll() also sync before mapping.
  function watchResolution() {
    if (lastDpr !== window.devicePixelRatio) syncSize()
    animationFrame = requestAnimationFrame(watchResolution)
  }
  const observer = new ResizeObserver(syncSize)
  observer.observe(canvas)
  window.addEventListener('resize', syncSize, options)
  syncSize()
  watchResolution()

  function resolve(clientX, clientY, uiConsumed = false) {
    const space = syncSize()
    return resolvePixelPointer(clientX, clientY, space, renderer.fit, camera, uiConsumed)
  }

  function releaseAll() {
    for (const code of keys) released.add(code)
    keys.clear()
    pressed.clear()
    ups |= held
    held = downs = wheelX = wheelY = 0
    pointer = null
  }
  window.addEventListener('blur', () => { focused = false; releaseAll() }, options)
  window.addEventListener('focus', () => { focused = true }, options)
  document.addEventListener('visibilitychange', releaseAll, options)
  window.addEventListener('keydown', e => {
    if (!focused || document.hidden || e.defaultPrevented || e.repeat || keys.has(e.code)) return
    keys.add(e.code)
    pressed.add(e.code)
  }, options)
  window.addEventListener('keyup', e => {
    if (keys.delete(e.code)) released.add(e.code)
  }, options)

  function point(e) {
    pointer = { x: e.clientX, y: e.clientY, consumed: e.defaultPrevented || !!consumePointer?.(e) }
    return resolve(pointer.x, pointer.y, pointer.consumed)
  }
  // Mouse events preserve individual edges when multiple buttons are chorded.
  canvas.addEventListener('mousemove', point, options)
  canvas.addEventListener('mouseleave', () => { pointer = null }, options)
  canvas.addEventListener('mousedown', e => {
    if (e.button > 2 || !point(e).inCanvas) return
    const bit = 1 << e.button
    downs |= bit & ~held
    held |= bit
  }, options)
  window.addEventListener('mouseup', e => {
    if (e.button > 2 || !(held & (1 << e.button))) return
    if (e.target === canvas) point(e)
    else pointer = null
    ups |= 1 << e.button
    held &= ~(1 << e.button)
  }, options)
  canvas.addEventListener('contextmenu', e => e.preventDefault(), options)
  canvas.addEventListener('wheel', e => {
    if (!point(e).inCanvas) return
    // Browser deltas are positive down. Normalize line/page units to CSS pixels.
    const unit = e.deltaMode === 1 ? 16 : e.deltaMode === 2 ? canvas.clientHeight : 1
    wheelX += e.deltaX * unit
    wheelY -= e.deltaY * unit
    e.preventDefault()
  }, { ...options, passive: false })

  function poll() {
    const space = syncSize()
    const aim = pointer
      ? resolvePixelPointer(pointer.x, pointer.y, space, renderer.fit, camera, pointer.consumed)
      : { inCanvas: false, aimValid: false, reject: 'invalid_pointer' }
    const pads = focused && !document.hidden ? navigator.getGamepads?.() ?? [] : []
    const controls = pollPads(pads, keys, deadzone)
    const gamepadPressed = (controls.gamepadHeld & ~lastButtons) >>> 0
    const frame = {
      ...controls, ...aim, keys: new Set(keys), pressed: new Set(pressed), released: new Set(released),
      gamepadPressed, gamepadReleased: (lastButtons & ~controls.gamepadHeld) >>> 0,
      actionChime: pressed.has('Space') || pressed.has('KeyM') || !!(gamepadPressed & 1),
      actionPause: pressed.has('KeyP') || !!(gamepadPressed & (1 << 9)),
      actionReset: pressed.has('KeyR'), actionSpeedUp: pressed.has('KeyE'),
      actionSpeedDown: pressed.has('KeyQ'), quitRequested: pressed.has('Escape'),
      pointerHeld: held, pointerPressed: downs, pointerReleased: ups,
      pointerDown: !!((held | downs) & 1), wheelX, wheelY,
    }
    pressed.clear()
    released.clear()
    downs = ups = wheelX = wheelY = 0
    lastButtons = controls.gamepadHeld
    return frame
  }

  return {
    poll, resolve, syncSize,
    dispose() {
      events.abort()
      cancelAnimationFrame(animationFrame)
      observer.disconnect()
      releaseAll()
    },
  }
}
