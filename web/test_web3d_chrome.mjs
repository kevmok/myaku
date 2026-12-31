// Run from the checkout with Blood and the pinned SDL environment. No npm dependencies.
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { webgpuArgs, withChrome } from './chrome_cdp.mjs';

// Runs inside Google Chrome. All reference values are independent of the GPU buffers.
async function verify() {
  'use strict';
  const { MyakuWebGpu3D } = await import('./renderer3d_webgpu.mjs');
  function check(ok, reason) { if (!ok) throw new Error(reason); }
  async function failure(promise) {
    try { await promise; } catch (error) { return error.message; }
    throw new Error('Expected a rejection');
  }
  const manifest = './wgsl_manifest.json';
  const renderer = await MyakuWebGpu3D.load(manifest, './tint.wgsl.pack.json');
  const { device, modules } = renderer;
  const slots = Object.entries(modules).map(([name, m]) =>
    name + '=' + m.bindings.map(s => s.group + '/' + s.binding + ':' + (s.bytes || s.kind)).join(',')).join(' ');
  check(slots === 'pbr3d.vert=0/0:192 pbr3d.frag=1/0:112,1/1:80 depth.vert=0/0:64 creator.frag=1/0:16,1/1:texture,1/2:sampler',
    'unexpected reflection ' + slots);
  const base = await renderer.render();
  const swapped = await renderer.render({ swapDepth: true });
  const tint = await renderer.render({ parameters: { tint_color: [0.2,0.4,0.8,1] } });
  const map = await renderer.render({ textures: { detail_tex: [72,24,192,255] } });
  const { width, height } = base;
  check(width === 256 && height === 160, 'unexpected dimensions');

  // Native direct_light (height-correlated GGX + EON), neutral split-sum,
  // hemisphere ambient, filmic curve, and the single display transfer.
  const reference = { l: [0,0.6,0.8], sun: [3,3,3], sky: [0.19,0.23,0.3], ground: [0.09,0.07,0.05] };
  function shade([nx, ny, nz], color, metal, p, { l, sun, sky, ground } = reference) {
    const dot = nx*l[0] + ny*l[1] + nz*l[2], half = Math.sqrt(2 + 2*l[2]);
    const nl = Math.max(0, dot), nv = Math.max(1e-4, nz);
    const nh = Math.max(0, (dot + nz) / half);
    const a2 = p ** 4;
    const ndf = a2 / (Math.PI * (1 - nh*nh*(1 - a2)) ** 2);
    const smith = v => Math.sqrt(v*v*(1-a2) + a2);
    const visibility = 0.5 / Math.max(1e-6, nl*smith(nv) + nv*smith(nl));
    const a = 1 / (1 + (0.5 - 2/(3*Math.PI))*p);
    const avg = a * (1 + (2/3 - 28/(15*Math.PI))*p);
    function fon(mu) {
      const c = 1 - mu;
      return a * (1 + p*c*(0.0571085289 + c*(0.491881867 + c*(-0.332181442 + c*0.0714429953))));
    }
    const s = l[2] - nv*nl, st = s > 0 ? s / Math.max(nv, nl) : s;
    const rgb = color.map((value, i) => {
      const f0 = metal ? value : 0.04, rho = metal ? 0 : value;
      const fresnel = t => f0 + (1-f0)*(1-t)**5;
      const multiple = rho*rho*avg / (1 - rho*(1-avg));
      const eon = (rho*a*(1+p*st) + multiple*(1-fon(nv))*(1-fon(nl))/(1-avg)) / Math.PI;
      const direct = sun[i]*nl*((1-f0)*eon + ndf*visibility*fresnel((1+l[2])/half));
      const hemi = y => ground[i] + (0.5*y+0.5)*(sky[i]-ground[i]);
      const x = direct + hemi(ny)*rho + 0.25*metal*hemi(2*nz*ny)*fresnel(nz);
      const c = Math.min(1, x*(2.51*x + 0.03)/(x*(2.43*x + 0.59) + 0.14));
      return Math.round(255 * (c < 0.0031308 ? 12.92*c : 1.055*c**(1/2.4) - 0.055));
    });
    return [...rgb, 255];
  }

  const front = shade([0,0,1], [0.8,0.08,0.025], 0, 0.55);
  const back = shade([0,0,1], [0.04,0.24,0.85], 1, 0.42);
  const floor = shade([0,0.6,0.8], [0.18,0.21,0.25], 0, 0.8);
  const spheres = [[169,46,32,[0.9,0.49,0.08],1,0.38], [227,52,22,[0.15,0.63,0.38],0,0.6]];
  let shaded = 0, maxError = 0, overlap = 0, creator = 0, spherePixels = 0;
  for (let i = 0; i < width * height; i++) {
    const x = i % width, y = Math.floor(i / width);
    const red = x >= 20 && x < 102 && y >= 42 && y < 114;
    const blue = x >= 64 && x < 142 && y >= 66 && y < 132;
    const custom = x >= 161 && x < 239 && y >= 92 && y < 142;
    const at = i * 4;
    function compare(frame, expected, tolerance) {
      for (let c = 0; c < 4; c++) {
        const delta = Math.abs(frame.rgba[at+c] - expected[c]);
        if (delta > tolerance) throw new Error(`pixel ${x},${y}: got ${frame.rgba.slice(at, at+4)}, expected ${expected}`);
        maxError = Math.max(maxError, delta);
      }
    }
    function changed(frame) {
      for (let c = 0; c < 4; c++) if (frame.rgba[at+c] !== base.rgba[at+c]) return true;
      return false;
    }
    for (const frame of [base, swapped, tint, map]) {
      const z = frame.depth[i];
      check(z >= 0 && z <= 1 && z === frame.depthOnly[i], 'depth-only divergence ' + i);
    }
    check(base.depth[i] === tint.depth[i] && base.depth[i] === map.depth[i], 'creator depth changed ' + i);
    check(changed(swapped) === (red && blue), 'Z swap mask ' + i);
    check(changed(tint) === custom && changed(map) === custom, 'material mask ' + i);
    if (custom) {
      creator++;
      compare(base, [255,255,255,255], 0);
      compare(tint, [51,102,204,255], 0);
      compare(map, [72,24,192,255], 0);
      check(base.depth[i] === 72/256, 'creator depth ' + i);
    } else if (red || blue) {
      if (red && blue) overlap++;
      compare(base, red ? front : back, 1);
      compare(swapped, blue ? back : front, 1);
      check(base.depth[i] === (red ? 48 : 144)/256 && swapped.depth[i] === (blue ? 48 : 144)/256,
        'box depth ' + i);
      shaded++;
    } else {
      let sphere = false;
      for (const [cx,cy,r,color,metal,p] of spheres) {
        const nx = (x+0.5-cx)/r, ny = (cy-y-0.5)/r;
        const rr = nx*nx + ny*ny;
        if (rr > 1) continue;
        sphere = true;
        // Exclude the tessellated silhouette from the analytical sphere mask.
        if (rr > 0.75) continue;
        const nz = Math.sqrt(1-rr);
        compare(base, shade([nx,ny,nz], color, metal, p), 2);
        check(Math.abs(base.depth[i]*256 - (100-r*nz)) < 0.06, 'sphere depth ' + i);
        spherePixels++;
        shaded++;
      }
      if (!sphere) {
        compare(base, y >= 80 ? floor : [0,0,0,255], y >= 80 ? 1 : 0);
        const z = y >= 80 ? (240 - 0.75*(y+0.5-80))/256 : 1;
        check(Math.abs(base.depth[i] - z) < 1e-6, 'ground or clip depth ' + i);
        if (y >= 80) shaded++;
      }
    }
  }
  check(overlap === 1824 && creator === 3900 && spherePixels > 3400, 'incomplete test masks');
  const adapter = device.adapterInfo;
  const gpu = [adapter.vendor, adapter.architecture, adapter.description].filter(Boolean).join(' ');

  // Overlapping calls share one readback buffer. Each must return its own frame, with
  // the values its arguments had when it was called.
  const equal = (a, b) => ['rgba', 'depth', 'depthOnly'].every(key => a[key].every((x, i) => x === b[key][i]));
  const tint_color = [0.2,0.4,0.8,1];
  const calls = [{}, { swapDepth: true }, { parameters: { tint_color } }, { textures: { detail_tex: [72,24,192,255] } }, {}];
  const pending = calls.map(options => renderer.render(options));
  tint_color.fill(0);
  const overlapping = await Promise.all(pending);
  for (const [i, expected] of [base, swapped, tint, map, base].entries()) {
    check(equal(overlapping[i], expected), 'overlapping render ' + i + ' returned another frame');
  }

  // A creator scene seen by a perspective camera four units from a 2x2 PBR quad,
  // with a 4x4 creator quad behind it. Both edges land on exact pixels.
  function quad(half) {
    const vertices = new Float32Array(48);
    for (let i = 0; i < 4; i++) vertices.set([i % 2 ? half : -half, i > 1 ? -half : half, 0, 0,0,1, i % 2, i >> 1, 1,0,0,1], i * 12);
    return vertices;
  }
  const loose = half => {
    const v = quad(half);
    return Float32Array.from([0,1,2,2,1,3].flatMap(i => [...v.subarray(i * 12, i * 12 + 12)]));
  };
  const move = (x, y, z, sx = 1) => [sx,0,0,0, 0,1,0,0, 0,0,1,0, x,y,z,1];
  const camera = { view: move(0,0,-4), projection: [0.625,0,0,0, 0,1,0,0, 0,0,-1.125,-1, 0,0,-1.125,0] };
  const lights = { sun: { direction: [0,3,4], color: [1,0.5,0.25], intensity: 2 }, hemisphere: { sky: [0.2,0.1,0.3], ground: [0.4,0,0.1] } };
  const scene = { background: [0,0,0.5,1], meshes: [
    { vertices: (v => v.map((x, i) => i % 12 ? x : x / 2))(quad(1)), indices: new Uint16Array([0,1,2,2,1,3]),
      transform: move(0,0,0,2), color: [0.7,0.3,0.1], metallic: 0, roughness: 0.6 },
    { vertices: loose(2), transform: move(2,0,-4), material: 'creator' },
  ] };
  const parameters = { tint_color: [0.2,0.4,0.8,1] };
  const lit = shade([0,0,1], [0.7,0.3,0.1], 0, 0.6, { l: [0,0.6,0.8], sun: [2,1,0.5], sky: [0.2,0.1,0.3], ground: [0.4,0,0.1] });
  // Expected color and depth in a frame whose 256x160 layout is scaled by k.
  function expected(x, y, k) {
    const inside = (left, right) => x >= left*k && x < right*k && y >= 60*k && y < 100*k;
    return inside(108, 148) ? [lit, 0.84375] : inside(128, 168) ? [[51,102,204,255], 0.984375] : [[0,0,128,255], 1];
  }
  function matchScene(rgba, w, h, k, label) {
    let covered = 0;
    for (let i = 0; i < w * h; i++) {
      const x = i % w, y = Math.floor(i / w), [color] = expected(x, y, k);
      for (let c = 0; c < 4; c++) {
        check(Math.abs(rgba[4*i+c] - color[c]) <= 1, `${label} ${x},${y}: got ${rgba.slice(4*i, 4*i+4)}, expected ${color}`);
      }
      covered += +(color[2] !== 128);
    }
    return covered;
  }
  const custom = await renderer.render({ scene, camera, lights, parameters });
  const customPixels = matchScene(custom.rgba, width, height, 1, 'creator scene');
  check(customPixels === 2400, 'creator scene coverage ' + customPixels);
  for (const [i, z] of custom.depth.entries()) {
    check(z === expected(i % width, Math.floor(i / width), 1)[1] && z === custom.depthOnly[i], 'creator scene depth ' + i);
  }

  // 256 separately colored meshes force the uniform and geometry buffers to grow.
  const cell = quad(1).map((x, i) => i % 12 === 0 ? x * 8 : i % 12 === 1 ? x * 5 : x);
  const grid = await renderer.render({ scene: { meshes: Array.from({ length: 256 }, (_, i) => ({
    vertices: cell, indices: new Uint32Array([0,1,2,2,1,3]), roughness: 0.55,
    transform: move(16 * (i % 16) + 8, -10 * (i >> 4) - 5, -100), color: [(i % 16) / 16, (i >> 4) / 16, 0.5],
  })) } });
  for (let i = 0; i < 256; i++) {
    const at = 4 * ((10 * (i >> 4) + 5) * width + 16 * (i % 16) + 8);
    const color = shade([0,0,1], [(i % 16) / 16, (i >> 4) / 16, 0.5], 0, 0.55);
    check([0,1,2,3].every(c => Math.abs(grid.rgba[at+c] - color[c]) <= 1), 'mesh ' + i + ' of 256');
  }
  check(equal(await renderer.render(), base), 'buffer growth changed the reference frame');

  // Present into a visible canvas, resized between frames.
  const canvas = document.querySelector('canvas');
  await renderer.present({ canvas });
  canvas.width = 512;
  canvas.height = 320;
  await Promise.all([
    renderer.present({ canvas, scene: { background: [1,0,0,1] } }),
    renderer.present({ canvas, scene, camera, lights, parameters }),
  ]);
  // Checked against a screenshot: a script may only read the canvas in the frame that drew it.
  globalThis.matchPresented = rgba => matchScene(rgba, 512, 320, 2, 'screenshot');

  // A rejected call must not block or corrupt the ones queued behind it.
  const flat = document.createElement('canvas');
  flat.getContext('2d');
  const mesh = scene.meshes[0];
  const rejected = [
    [failure(renderer.present({ canvas: flat })), 'different rendering context'],
    [failure(renderer.present({})), 'needs a canvas'],
    [failure(renderer.render({ scene: { meshes: [{ ...mesh, vertices: new Float32Array(13) }] } })), '48-byte vertices'],
    [failure(renderer.render({ scene: { meshes: [{ ...mesh, indices: new Uint16Array([0,1,4]) }] } })), 'in-range'],
    [failure(renderer.render({ camera: { ...camera, view: [NaN] } })), 'camera view'],
    [failure(renderer.render({ lights: { sun: { direction: [0,0,0] } } })), 'sun direction'],
  ];
  const after = renderer.render();
  for (const [failed, message] of rejected) {
    const text = await failed;
    check(text.includes(message), `expected ${message}, got ${text}`);
  }
  check(equal(await after, base), 'a rejected call changed the next frame');

  // Verified packs need no network, and a lost device is reported.
  const read = async file => (await fetch('./' + file)).json();
  const index = await read('wgsl_manifest.json');
  const packs = new Map(await Promise.all(index.modules.map(async ({ file }) => [file, await read(file)])));
  const tintPack = await read('tint.wgsl.pack.json');
  const { fetch: network } = window;
  window.fetch = () => { throw new Error('unexpected fetch'); };
  const local = await MyakuWebGpu3D.loadFromPacks(index, packs, { creator: tintPack });
  window.fetch = network;
  check(equal(await local.render(), base), 'loadFromPacks frame differs');
  check((await failure(MyakuWebGpu3D.loadFromPacks(index, new Map()))).includes('Missing pbr3d.vert'), 'missing pack');
  local.destroy();
  const { reason } = await local.deviceLost;
  check(reason === 'destroyed' && (await failure(local.render())).includes('device lost'), 'device loss');
  const shipping = await MyakuWebGpu3D.load(manifest);
  const plain = await shipping.render();
  shipping.destroy();
  check(plain.depth[100 * width + 190] > 0.8 && plain.depth[80 * width + 80] === 48/256,
    'optional creator removal should expose the ground and preserve box depth');
  for (const [file, message] of [['broken', 'WGSL compilation'], ['tampered', 'sha256 mismatch'],
                                  ['misaligned', 'stride'], ['overlap', 'incorrect group']]) {
    let failure = '';
    try {
      const invalid = await MyakuWebGpu3D.load(manifest, './' + file + '.json');
      invalid.destroy();
    } catch (error) { failure = error.message; }
    check(failure.includes(message), `${file} should fail before draw with ${message}, got ${failure}`);
  }
  return [
    `[Structural] Chrome WebGPU ${gpu} modules=4 WGSL errors=0 stride=256 ${slots}`,
    `[Observed] RGBA8 ${width}x${height} shaded=${shaded} sphereInterior=${spherePixels} maxChannelError=${maxError} depth32float=[0,1] depthOnlyMismatch=0`,
    `[Causal] Z flip=${overlap} tint=${creator} texture=${creator} outsideDiff=0 invalidWGSL/digest/stride/binding rejected before draw`,
    `[Observed] Creator scene, perspective camera and lights: ${customPixels} mesh pixels offscreen, 256-mesh scene`,
    `[Causal] ${calls.length} overlapping renders returned their own frames, ${rejected.length} invalid calls left the queue intact, device loss=${reason}`,
  ];
}

function cook(dir) {
  const root = fileURLToPath(new URL('../', import.meta.url));
  const run = (...args) => execFileSync('blood', ['run','--frozen','tools/material_cook','--', ...args],
    { cwd: root, encoding: 'utf8' });
  run('--cook-web3d-shipping', dir);
  run('--wgsl', 'tools/material_cook/tint.frag.hlsl', 'tools/material_cook/tint.json', join(dir, 'tint.wgsl.pack.json'));
  const read = name => readFileSync(join(dir, name), 'utf8');
  const files = new Map([['wgsl_manifest.json', read('wgsl_manifest.json')]]);
  for (const { file } of [...JSON.parse(read('wgsl_manifest.json')).modules, { file: 'tint.wgsl.pack.json' }]) {
    run('--verify-wgsl', join(dir, file));
    files.set(file, read(file));
  }
  const p = JSON.parse(read('tint.wgsl.pack.json'));
  const wgsl_source = p.wgsl_source + '\nfn broken( {';
  files.set('tampered.json', JSON.stringify({ ...p, wgsl_source }));
  files.set('broken.json', JSON.stringify({ ...p, wgsl_source, sha256: createHash('sha256').update(wgsl_source).digest('hex') }));
  files.set('misaligned.json', JSON.stringify({ ...p, uniform_stride_bytes: 16 }));
  p.bindings[2].binding = 1;
  files.set('overlap.json', JSON.stringify(p));
  files.set('renderer3d_webgpu.mjs', readFileSync(new URL('./renderer3d_webgpu.mjs', import.meta.url), 'utf8'));
  return files;
}

async function launch(files) {
  const requests = [];
  files.set('', `<!doctype html><link rel="icon" href="data:,"><style>body{margin:0}canvas{display:block;width:512px;height:320px}</style>
    <canvas width="256" height="160"></canvas>`);
  await withChrome((req, res) => {
    const path = req.url.slice(1);
    if (!files.has(path)) return res.writeHead(404).end();
    requests.push(path);
    const type = !path ? 'text/html' : path.endsWith('.mjs') ? 'text/javascript' : 'application/json';
    res.writeHead(200, { 'Content-Type': type, 'Cache-Control': 'no-store' }).end(files.get(path));
  }, async ({ evaluate, send, logs }) => {
    // One load() call requests the index, each shipping pack and the creator once.
    await evaluate(`(async () => (await (await import('./renderer3d_webgpu.mjs')).MyakuWebGpu3D
      .load('./wgsl_manifest.json', './tint.wgsl.pack.json')).destroy())()`);
    const packs = [...files.keys()].filter(name => /^(wgsl_manifest|.+\.wgsl\.pack)\.json$/.test(name));
    assert.deepEqual(requests.filter(name => name.endsWith('.json')).sort(), packs.sort());
    console.log((await evaluate(`(${verify})()`)).join('\n'));

    // Read what the compositor shows, not what the canvas API returns.
    const { data } = await send('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: 512, height: 320, scale: 1 } });
    const presented = await evaluate(`(async () => {
      const image = await createImageBitmap(await (await fetch('data:image/png;base64,${data}')).blob());
      const ctx = new OffscreenCanvas(image.width, image.height).getContext('2d');
      ctx.drawImage(image, 0, 0);
      return matchPresented(ctx.getImageData(0, 0, 512, 320).data);
    })()`);
    assert.equal(presented, 9600);
    console.log(`[Observed] Screenshot of the presented 512x320 canvas: all 163840 pixels match, ${presented} on meshes`);
    assert.deepEqual(logs.filter(l => ['exception', 'error'].includes(l.type)), []);
  }, { args: webgpuArgs });
}

const dir = mkdtempSync(join(tmpdir(), 'myaku-web3d-'));
try { await launch(cook(dir)); }
finally { rmSync(dir, { recursive: true, force: true, maxRetries: 3 }); }
