// node web/test_web2d_chrome.mjs (Node 22+, no npm dependencies)
import { spawn } from 'node:child_process'
import { once } from 'node:events'
import { mkdtemp, readFile, rm } from 'node:fs/promises'
import { createServer } from 'node:http'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { createInterface } from 'node:readline'
import { findChrome } from './chrome_cdp.mjs'

const chromePath = findChrome()
const host = '127.0.0.1'

async function browserSuite() {
  const { Canvas2D, fitPixelCanvas } = await import('/canvas2d.mjs')
  const { attachInput2D, resolvePixelPointer, shapeStick } = await import('/input2d.mjs')
  function check(ok, message) {
    if (!ok) throw new Error(message)
  }
  const near = (a, b) => Math.abs(a - b) < 0.00001
  const nextFrame = () => new Promise(requestAnimationFrame)
  const canvas = document.querySelector('canvas')
  const camera = { centerX: 3.5, centerY: -1.25, zoomPxPerMeter: 10 }

  // Adjacent regions with no padding: a 4x4 tile, a transparent H glyph and a marker.
  const tile = (x, y) => [25 + 50 * x, 67 + 53 * y, 255 - 13 * (4 * y + x), 255]
  const glyph = (x, y) => x === 0 || x === 2 || y === 1
  const black = [0, 0, 0, 255], white = [255, 255, 255, 255]
  const marker = y => [219, 13 + y * 31, 132, 255]
  const rgba = new Uint8Array(8 * 4 * 4)
  for (let y = 0; y < 4; y++) {
    for (let x = 0; x < 8; x++) {
      const color = x < 4 ? tile(x, y) : x === 7 ? marker(y) : glyph(x - 4, y) ? white : [0, 0, 0, 0]
      rgba.set(color, (y * 8 + x) * 4)
    }
  }
  const renderer = new Canvas2D(canvas, { atlas: { width: 8, height: 4, rgba } })
  const input = attachInput2D(renderer, { camera })
  const gl = renderer.gl
  const version = gl.getParameter(gl.VERSION)
  check(version.includes('WebGL 2'), version)
  const size = (width, height) => {
    canvas.style.width = width + 'px'
    canvas.style.height = height + 'px'
  }
  const mouse = (type, x, y, button = 0) => canvas.dispatchEvent(
    new MouseEvent(type, { clientX: x, clientY: y, button, bubbles: true }))
  const spaceFor = (drawableW, drawableH) =>
    ({ drawableW, drawableH, rect: { width: drawableW, height: drawableH, left: 0, top: 0 } })

  function policies() {
    const aspect = fitPixelCanvas({}, 200, 120)
    check(aspect.isBelowMinimum && !aspect.scale && aspect.offsetY === 3 &&
      aspect.destW === 200 && aspect.destH === 113, 'aspect fallback')
    const center = resolvePixelPointer(100, 59.5, spaceFor(200, 120), aspect)
    check(center.canvasX === 160 && center.canvasY === 90, 'aspect pointer')
    const crop = fitPixelCanvas({ belowMin: 'clamp_1x' }, 201, 119)
    const hit = resolvePixelPointer(0.5, 0.5, spaceFor(201, 119), crop)
    check(crop.offsetX === -59 && crop.offsetY === -30 && crop.scale === 1 &&
      crop.visibleRect.width === 201 && hit.pixelX === 59 && hit.pixelY === 30, 'odd crop')
    check(fitPixelCanvas({}, 1000, 1).destW === 2 && fitPixelCanvas({}, 1, 1000).destH === 1,
      'extreme aspect')
    check(!fitPixelCanvas({}, 0, 100).destW && !fitPixelCanvas({ logicalW: 0 }, 1, 1).scale, 'empty')
    const rotated = resolvePixelPointer(170, 90, spaceFor(320, 180), fitPixelCanvas({}, 320, 180),
      { ...camera, roll: Math.PI / 2, zoomPxPerMeter: 9.8, pixelArtIntegerScale: true })
    check(near(rotated.worldX, 3.5) && near(rotated.worldY, -2.25), 'inverse camera roll')
  }

  // Hard-coded native draw2d_tests.blood vectors. Set real CSS dimensions at
  // each CDP device scale factor, including fractional layout and page offsets.
  const sizes = [
    [320, 180, 1, 0, 0], [640, 360, 2, 0, 0], [960, 540, 3, 0, 0],
    [1000, 600, 3, 20, 30], [1280, 800, 4, 0, 40], [1920, 1080, 6, 0, 0],
  ]
  let interiors = 0, bars = 0, dispatched = 0, fits = 0
  function sweep(dpr) {
    check(devicePixelRatio === dpr, 'CDP DPR ' + dpr)
    for (const [w, h, k, ox, oy] of sizes) {
      size(w / dpr, h / dpr)
      const space = input.syncSize()
      const fit = renderer.fit
      check(canvas.width === w && canvas.height === h && fit.scale === k &&
        fit.offsetX === ox && fit.offsetY === oy && fit.destW === k * 320 &&
        fit.destH === k * 180 && !fit.isBelowMinimum, 'W18 fit ' + [w, h, dpr])
      fits++
      const { left, top, width, height } = space.rect
      const clientX = x => left + x * width / w
      const clientY = y => top + y * height / h
      for (let y = 0; y < 180; y++) {
        for (let x = 0; x < 320; x++) {
          const p = resolvePixelPointer(clientX(ox + k * (x + 0.5)), clientY(oy + k * (y + 0.5)),
            space, fit, camera)
          if (!p.aimValid || p.pixelX !== x || p.pixelY !== y ||
              !near(p.worldX, 3.5 + (x - 159.5) / 10) || !near(p.worldY, -1.25 + (89.5 - y) / 10)) {
            throw new Error('Missed interior ' + [w, h, dpr, x, y])
          }
          interiors++
        }
      }
      for (let y = 0; y < h; y++) {
        const full = y < oy || y >= oy + k * 180
        for (let x = 0; x < w; x++) {
          if (!full && x === ox) x += k * 320
          if (x >= w) break
          const p = resolvePixelPointer(clientX(x + 0.5), clientY(y + 0.5), space, fit, camera)
          if (p.inCanvas || p.aimValid || p.reject !== 'letterbox_bar') throw new Error('Bar accepted')
          bars++
        }
      }
      for (const [x, y] of [[1, h / 2], [w - 2, h / 2], [w / 2, 1], [w / 2, h - 2]]) {
        if (x >= ox && x < w - ox && y >= oy && y < h - oy) continue
        mouse('mousedown', clientX(x), clientY(y))
        mouse('mouseup', clientX(x), clientY(y))
        const frame = input.poll()
        check(frame.reject === 'letterbox_bar' && !frame.pointerPressed && !frame.pointerReleased &&
          !frame.pointerDown, 'Bar click delivered')
        dispatched++
      }
    }
  }

  async function resize() {
    size(501, 301)
    await nextFrame()
    await nextFrame()
    check(canvas.width === Math.round(501 * devicePixelRatio) &&
      canvas.height === Math.round(301 * devicePixelRatio), 'ResizeObserver')
    const stale = renderer.fit
    size(500, 300)
    const rect = canvas.getBoundingClientRect()
    const p = input.resolve(rect.left + 250, rect.top + 150)
    check(p.pixelX === 160 && p.pixelY === 90 && renderer.fit !== stale &&
      canvas.width === 500 * devicePixelRatio, 'same-task resize')
    const space = input.syncSize()
    check(resolvePixelPointer(100, 100, space, stale).reject === 'invalid_canvas', 'stale fit')
    check(input.resolve(100, 100, true).reject === 'ui_consumed', 'HUD input priority')
    return renderer.fit.scale
  }

  async function dprChange() {
    await nextFrame()
    await nextFrame()
    check(devicePixelRatio === 2 && canvas.width === 1000 && canvas.height === 600 &&
      renderer.fit.scale === 3, 'DPR observer ' + [devicePixelRatio, canvas.width, canvas.height, renderer.fit.scale])
    const { left, top } = canvas.getBoundingClientRect()
    const p = input.resolve(left + 10.75, top + 15.75)
    check(near(p.canvasX, 0.5) && near(p.canvasY, 0.5), 'DPR remap')
  }

  const sprites = [{ x: 84, y: 32, width: 3, height: 2, u0: 7 / 8, v0: 0.5, u1: 1, v1: 1, z: 1 }]
  for (let y = 0; y < 180; y += 4) {
    for (let x = 0; x < 320; x += 4) {
      sprites.push({ x, y, width: 4, height: 4, u0: 0, v0: 0, u1: 0.5, v1: 1 })
    }
  }
  const hud = [
    { x: 102, y: 81, width: 7, height: 5, z: 4, color: [0, 0, 1, 1],
      clip: { x: 103, y: 82, width: 2, height: 2 } },
    { x: 102, y: 81, width: 3, height: 4, z: 2, u0: 0.5, v0: 0, u1: 7 / 8, v1: 1 },
  ]

  function pixels() {
    let blocks = 0, blackBars = 0, covered = 0, visible = 0
    for (const [w, h, k, ox, oy] of [[327, 189, 1, 3, 4], [655, 373, 2, 7, 6], [1000, 600, 3, 20, 30]]) {
      size(w / devicePixelRatio, h / devicePixelRatio)
      input.syncSize()
      check(renderer.fit.scale === k, 'unexpected render scale')
      for (const overlay of [false, true]) {
        check(renderer.render({ sprites, hud: overlay ? hud : [] }), 'draw paused')
        const data = renderer.readbackRgba()
        check(gl.getError() === gl.NO_ERROR && data.length === w * h * 4, 'WebGL draw/read error')
        for (let y = 0; y < h; y++) {
          for (let x = 0; x < w; x++) {
            const cx = Math.floor((x - ox) / k), cy = Math.floor((y - oy) / k)
            let color = black
            if (cx >= 0 && cx < 320 && cy >= 0 && cy < 180) {
              color = cx >= 84 && cx < 87 && cy >= 32 && cy < 34 ? marker(cy - 30) : tile(cx % 4, cy % 4)
              if (!overlay && (x - ox) % k === 0 && (y - oy) % k === 0) blocks++
            } else if (!overlay) blackBars++
            if (overlay && x >= 102 && x < 105 && y >= 81 && y < 85) {
              const ink = glyph(x - 102, y - 81)
              if (x >= 103 && y >= 82 && y < 84) {
                color = [0, 0, 255, 255]
                if (ink) covered++
              } else if (ink) {
                color = white
                visible++
              }
            }
            const i = (y * w + x) * 4
            for (let c = 0; c < 4; c++) {
              if (data[i + c] !== color[c]) {
                throw new Error(`scale ${k} HUD=${overlay} (${x},${y}) expected ${color} got ${data.slice(i, i + 4)}`)
              }
            }
          }
        }
      }
    }
    return { blocks, blackBars, covered, visible }
  }

  async function recovery() {
    const ext = gl.getExtension('WEBGL_lose_context')
    check(ext, 'WEBGL_lose_context unavailable')
    const before = renderer.readbackRgba()
    rgba.fill(0)
    sprites.length = hud.length = 0
    const event = type => new Promise(resolve => canvas.addEventListener(type, resolve, { once: true }))
    const lost = event('webglcontextlost')
    ext.loseContext()
    check(!renderer.render(), 'draw submitted before loss notification')
    check((await lost).defaultPrevented && renderer.paused, 'loss not handled')
    await nextFrame()
    check(!renderer.render() && renderer.readbackRgba() === null, 'unsafe lost-context operation')
    const restored = event('webglcontextrestored')
    ext.restoreContext()
    await restored
    await nextFrame()
    const after = renderer.readbackRgba()
    check(!renderer.paused && gl.getError() === gl.NO_ERROR && after.length === before.length,
      'restore failed')
    for (let i = 0; i < before.length; i++) {
      if (before[i] !== after[i]) throw new Error('Recovery mismatch at byte ' + i)
    }
    return before.length
  }

  function devices() {
    const { left, top } = canvas.getBoundingClientRect()
    const x = left + 100, y = top + 100
    for (const b of [0, 1, 2]) mouse('mousedown', x, y, b)
    const wheel = init => canvas.dispatchEvent(new WheelEvent('wheel', { clientX: x, clientY: y, ...init }))
    wheel({ deltaX: 240, deltaY: 360 })
    const down = input.poll()
    check(down.pointerHeld === 7 && down.pointerPressed === 7 && down.wheelX === 2 &&
      down.wheelY === -3 && down.aimValid, 'mouse and wheel')
    // Native reports 1.0 for one notch away from the user.
    wheel({ deltaY: -120 })
    check(input.poll().wheelY === 1, 'one 120 px notch')
    wheel({ deltaY: -30 })
    wheel({ deltaY: -30 })
    check(input.poll().wheelY === 0.5, 'partial notches accumulate')
    for (const deltaMode of [WheelEvent.DOM_DELTA_LINE, WheelEvent.DOM_DELTA_PAGE]) {
      wheel({ deltaMode, deltaX: 1, deltaY: -1 })
      const step = input.poll()
      check(step.wheelX === 1 && step.wheelY === 1, 'wheel steps in mode ' + deltaMode)
    }
    for (const b of [0, 1, 2]) mouse('mouseup', x, y, b)
    const up = input.poll()
    check(up.pointerReleased === 7 && !up.pointerDown && !up.wheelY, 'mouse release')
    check(typeof navigator.getGamepads === 'function', 'no Gamepad API')
    const pad = { connected: true, mapping: 'standard', axes: [0.36, 0.48, 0.6, 0],
      buttons: Array.from({ length: 17 }, () => ({ pressed: false, value: 0 })) }
    pad.buttons[0].pressed = true
    pad.buttons[7].value = 0.75
    Object.defineProperty(navigator, 'getGamepads', { configurable: true, value: () => [null, pad] })
    const frame = input.poll()
    check(near(frame.moveX, 0.3) && near(frame.moveY, 0.4) && near(frame.lookX, 0.5 ** 1.8) &&
      frame.actionChime && frame.triggerPrimary === 0.75 && !input.poll().gamepadPressed, 'standard pad')
    pad.connected = false
    check(input.poll().gamepadReleased === 1 && !shapeStick(0.1, 0.1)[0] &&
      !shapeStick(0.9, 0.1, 0.2, true)[1], 'disconnect and deadzone')
    delete navigator.getGamepads
  }

  function release(type) {
    const held = input.poll()
    check(held.keys.has('KeyW') && held.moveY === -1, 'missing keydown')
    const target = type === 'blur' ? window : document
    target.dispatchEvent(new Event(type))
    const up = input.poll()
    check(!up.keys.size && !up.moveY && up.released.has('KeyW') && !input.poll().released.size,
      'stuck key after ' + type)
    window.dispatchEvent(new Event('focus'))
  }

  // Every backing size an auto-sized canvas passes through, over real frames.
  // Before pinning, each one fed the next at any DPR but 1.
  async function autoSized(dpr) {
    check(near(devicePixelRatio, dpr), 'CDP DPR ' + dpr)
    const layouts = {
      unstyled: ['', '', 300, 150, 300],
      capped: ['', 'max-width:100%;min-width:320px', 300, 150, 320],
      // One pixel of rounding on the width moves a tall canvas by more than one.
      responsive: ['width:200.4px', 'width:100%', 300, 900, 200.4],
    }
    const seen = {}
    for (const [name, [outer, style, width, height, cssWidth]] of Object.entries(layouts)) {
      const box = Object.assign(document.body.appendChild(document.createElement('div')), { style: outer })
      const auto = Object.assign(document.createElement('canvas'), { width, height, style })
      box.append(auto)
      const view = new Canvas2D(auto, { atlas: { width: 8, height: 4, rgba } })
      const controls = attachInput2D(view)
      const sizes = new Set()
      for (let i = 0; i < 20; i++) {
        await nextFrame()
        controls.poll()
        window.dispatchEvent(new Event('resize'))
        sizes.add(auto.width + 'x' + auto.height)
      }
      seen[name] = [...sizes].join()
      const want = cssWidth * dpr
      check(sizes.size === 1 && Math.abs(auto.width - want) <= 0.5 &&
        Math.abs(auto.getBoundingClientRect().width - cssWidth) < 0.05 &&
        view.fit.drawableW === auto.width, `${name} canvas at DPR ${dpr}: ${seen[name]}, expected width ${want}`)
      if (name === 'responsive') {
        box.style.width = '260px'
        controls.poll()
        check(auto.width === Math.round(260 * dpr), 'a responsive canvas stopped following its container')
      }
      controls.dispose()
      view.dispose()
      box.remove()
    }
    // A canvas attached while hidden must still have a size once it is shown.
    const late = Object.assign(document.body.appendChild(document.createElement('canvas')), { style: 'display:none' })
    const view = new Canvas2D(late, { atlas: { width: 8, height: 4, rgba } })
    const controls = attachInput2D(view)
    controls.poll()
    late.style.display = 'block'
    controls.poll()
    check(late.width === Math.round(300 * dpr) && late.height === Math.round(150 * dpr), 'hidden canvas collapsed to ' + late.width)
    controls.dispose()
    view.dispose()
    late.remove()
    return seen
  }

  // The same unstyled canvas moves between displays of different density.
  const roaming = []
  let roamer
  async function roam(dpr) {
    if (!roamer) {
      const view = new Canvas2D(document.body.appendChild(document.createElement('canvas')), { atlas: { width: 8, height: 4, rgba } })
      roamer = { view, controls: attachInput2D(view) }
    }
    for (let i = 0; i < 5; i++) await nextFrame()
    roaming.push(roamer.view.canvas.width / dpr)
    return roaming
  }

  function keyboard() {
    const key = (type, init, target = document.activeElement) => {
      const event = new KeyboardEvent(type, { bubbles: true, cancelable: true, ...init })
      target.dispatchEvent(event)
      return event
    }
    for (const code of ['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight']) {
      check(key('keydown', { code }).defaultPrevented, code + ' scrolls the page')
      check(key('keydown', { code, repeat: true }).defaultPrevented, code + ' repeat scrolls the page')
      key('keyup', { code })
    }
    check(!key('keydown', { code: 'KeyA' }).defaultPrevented, 'KeyA was blocked')
    key('keyup', { code: 'KeyA' })
    check(!key('keydown', { code: 'ArrowLeft', altKey: true }).defaultPrevented, 'Alt+Left was blocked')
    key('keyup', { code: 'ArrowLeft' })
    const field = document.body.appendChild(document.createElement('input'))
    field.focus()
    check(!key('keydown', { code: 'Space' }).defaultPrevented, 'Space was blocked in a text field')
    key('keyup', { code: 'Space' })
    field.remove()
    input.poll()

    // macOS: Cmd down, A down, A up (never sent), Cmd up.
    key('keydown', { code: 'ShiftLeft', key: 'Shift' })
    key('keydown', { code: 'MetaLeft', key: 'Meta' })
    key('keydown', { code: 'KeyA', key: 'a', metaKey: true })
    check(input.poll().keys.has('KeyA'), 'Cmd+A not held')
    key('keyup', { code: 'MetaLeft', key: 'Meta' })
    const up = input.poll()
    check(!up.keys.has('KeyA') && up.released.has('KeyA') && !up.moveX, 'Cmd+A left KeyA stuck')
    check(up.keys.has('ShiftLeft') && !up.keys.has('MetaLeft'), 'Cmd release changed the held modifiers')
    key('keyup', { code: 'ShiftLeft', key: 'Shift' })
    input.poll()
  }

  policies()
  window.suite = {
    sweep, resize, dprChange, pixels, recovery, devices, release, autoSized, roam, keyboard,
    idle: () => { input.poll() },
    totals: () => ({ interiors, bars, dispatched, fits }),
    dispose() { input.dispose(); renderer.dispose() },
  }
  return version
}

// A fresh profile and an ephemeral debugging port isolate concurrent test runs.
async function connect(chrome) {
  for await (const line of createInterface({ input: chrome.stderr })) {
    const endpoint = line.match(/DevTools listening on (ws:\/\/\S+)/)?.[1]
    if (!endpoint) continue
    const port = new URL(endpoint).port
    const pages = await (await fetch(`http://${host}:${port}/json/list`)).json()
    const page = pages.find(target => target.type === 'page')
    const socket = new WebSocket(page.webSocketDebuggerUrl)
    await once(socket, 'open')
    const pending = new Map()
    const errors = []
    let id = 0
    socket.onmessage = event => {
      const msg = JSON.parse(event.data)
      if (msg.method === 'Runtime.exceptionThrown') {
        const detail = msg.params.exceptionDetails
        errors.push(detail.exception?.description ?? detail.text)
      }
      if (!pending.has(msg.id)) return
      const { resolve, reject } = pending.get(msg.id)
      pending.delete(msg.id)
      if (msg.error) reject(new Error(msg.error.message))
      else resolve(msg.result)
    }
    socket.onclose = () => {
      for (const { reject } of pending.values()) reject(new Error('Chrome disconnected'))
    }
    function send(method, params = {}) {
      return new Promise((resolve, reject) => {
        pending.set(++id, { resolve, reject })
        socket.send(JSON.stringify({ id, method, params }))
      })
    }
    async function evaluate(expression) {
      const out = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true })
      if (out.exceptionDetails) throw new Error(out.exceptionDetails.exception?.description ?? out.exceptionDetails.text)
      if (errors.length) throw new Error(errors.join('\n'))
      return out.result.value
    }
    function loaded() {
      return new Promise(resolve => {
        function onMessage(event) {
          if (JSON.parse(event.data).method !== 'Page.loadEventFired') return
          socket.removeEventListener('message', onMessage)
          resolve()
        }
        socket.addEventListener('message', onMessage)
      })
    }
    return { socket, send, evaluate, loaded }
  }
  throw new Error('Chrome exited before DevTools connected')
}

async function run({ send, evaluate, loaded }, url) {
  await send('Runtime.enable')
  await send('Page.enable')
  await send('Page.bringToFront')
  const ready = loaded()
  const { errorText } = await send('Page.navigate', { url })
  if (errorText) throw new Error(errorText)
  await ready
  const version = await evaluate(`(${browserSuite})()`)
  const browser = await send('Browser.getVersion')
  console.log(`[Observed] ${browser.product}, ${version}`)
  const setDpr = deviceScaleFactor => send('Emulation.setDeviceMetricsOverride',
    { width: 1100, height: 720, mobile: false, deviceScaleFactor })
  for (const dpr of [1, 1.5, 2, 3]) {
    await setDpr(dpr)
    await evaluate(`suite.sweep(${dpr})`)
  }
  const { interiors, bars, dispatched, fits } = await evaluate('suite.totals()')
  console.log(`[Structural] ${fits}/24 W18 fits (6 sizes × DPR 1/1.5/2/3), aspect_fit_fallback, clamp_1x, empty`)
  console.log(`[Causal] ${interiors} interior round trips, 0 missed, ${bars} bar pixels, ${dispatched} bar clicks, 0 delivered`)
  await setDpr(1)
  const scale = await evaluate('suite.resize()')
  await setDpr(2)
  await evaluate('suite.dprChange()')
  console.log(`[Causal] ResizeObserver + same-task resize, DPR 1→2, scale ${scale}→3, stale fit rejected`)
  for (const dpr of [2, 1.25, 0.8]) {
    await setDpr(dpr)
    const sizes = await evaluate(`suite.autoSized(${dpr})`)
    console.log(`[Causal] DPR ${dpr}, 20 resizing frames each, one backing size: ${Object.entries(sizes).map(e => e.join(' ')).join(', ')}`)
  }
  let widths
  for (const dpr of [1, 2, 0.8, 1.25, 1]) {
    await setDpr(dpr)
    widths = await evaluate(`suite.roam(${dpr})`)
  }
  if (widths.some(width => width !== 300)) throw new Error('Unstyled CSS width drifted across DPR changes ' + widths)
  console.log(`[Causal] One unstyled canvas across DPR 1, 2, 0.8, 1.25, 1 kept its ${widths[0]} px CSS width`)
  await setDpr(2)
  const { blocks, blackBars, covered, visible } = await evaluate('suite.pixels()')
  console.log(`[Observed] ${blocks} exact 1×/2×/3× blocks, ${blackBars} black bar pixels, ${visible} visible HUD glyph pixels, 0/${covered} covered pixels leaked`)
  await evaluate('suite.devices()')
  await evaluate('suite.keyboard()')
  // A trusted key press, which can actually scroll a tall page.
  await evaluate(`document.body.insertAdjacentHTML('beforeend', '<div id="tall" style="position:absolute;top:0;width:1px;height:9000px"></div>')`)
  const space = { code: 'Space', key: ' ', text: ' ', windowsVirtualKeyCode: 32 }
  await send('Input.dispatchKeyEvent', { type: 'keyDown', ...space })
  await send('Input.dispatchKeyEvent', { type: 'keyUp', ...space })
  const scrolled = await evaluate(`new Promise(done => setTimeout(() => { done(scrollY); document.querySelector('#tall').remove() }, 300))`)
  if (scrolled) throw new Error('Space scrolled the page by ' + scrolled)
  await evaluate('suite.idle()')
  console.log('[Causal] 120 px notch = 1.0, Space and arrows never scroll, text fields and shortcuts keep them, Cmd release frees KeyA')
  for (const type of ['blur', 'visibilitychange']) {
    const key = { code: 'KeyW', key: 'w', windowsVirtualKeyCode: 87 }
    await send('Input.dispatchKeyEvent', { type: 'keyDown', ...key })
    await evaluate(`suite.release('${type}')`)
    await send('Input.dispatchKeyEvent', { type: 'keyUp', ...key })
  }
  console.log('[Causal] blur + visibilitychange, 0 stuck keys, mouse and wheel edges, simulated standard gamepad passed')
  const bytes = await evaluate('suite.recovery()')
  await evaluate('suite.dispose()')
  console.log(`[Causal] WEBGL_lose_context paused and restored, ${bytes}/${bytes} identical RGBA bytes, 0 unhandled errors`)
}

const files = new Map()
for (const file of ['canvas2d.mjs', 'input2d.mjs']) {
  files.set('/' + file, await readFile(new URL(file, import.meta.url)))
}
const server = createServer((req, res) => {
  if (req.url === '/') {
    res.writeHead(200, { 'Content-Type': 'text/html' })
    res.end('<!doctype html><canvas style="position:absolute;left:17px;top:11px;width:320px;height:180px"></canvas>')
  } else if (files.has(req.url)) {
    res.writeHead(200, { 'Content-Type': 'text/javascript' })
    res.end(files.get(req.url))
  } else res.writeHead(404).end()
})
const profile = await mkdtemp(join(tmpdir(), 'myaku-web2d-'))
let chrome, cdp, timeout
try {
  server.listen(0, host)
  await once(server, 'listening')
  chrome = spawn(chromePath, [
    '--headless=new', '--no-first-run', '--no-default-browser-check', '--disable-background-networking',
    '--remote-debugging-port=0', '--enable-unsafe-swiftshader', '--use-angle=swiftshader',
    '--user-data-dir=' + profile, 'about:blank',
  ], { stdio: ['ignore', 'ignore', 'pipe'] })
  await once(chrome, 'spawn')
  await Promise.race([
    (async () => {
      cdp = await connect(chrome)
      await run(cdp, `http://${host}:${server.address().port}/`)
    })(),
    new Promise((_, reject) => {
      timeout = setTimeout(() => reject(new Error('Web2D Chrome test timed out')), 45000)
    }),
  ])
} finally {
  clearTimeout(timeout)
  cdp?.socket.close()
  if (chrome?.pid && chrome.exitCode === null && chrome.signalCode === null) {
    const exit = once(chrome, 'exit')
    chrome.kill()
    const force = setTimeout(() => chrome.kill('SIGKILL'), 3000)
    await exit
    clearTimeout(force)
  }
  server.close()
  server.closeAllConnections()
  await rm(profile, { recursive: true, force: true, maxRetries: 5 })
}
