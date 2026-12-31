// Run from the checkout with Blood and the pinned SDL environment. No npm dependencies.
import { execFileSync, spawn } from 'node:child_process';
import { createHash, randomUUID } from 'node:crypto';
import { once } from 'node:events';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

// Runs inside Google Chrome. All reference values are independent of the GPU buffers.
async function verify(MyakuWebGpu3D) {
  function check(ok, reason) { if (!ok) throw new Error(reason); }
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
  function shade([nx, ny, nz], color, metal, p) {
    const nl = Math.max(0, 0.6*ny + 0.8*nz), nv = Math.max(1e-4, nz);
    const nh = Math.max(0, (0.6*ny + 1.8*nz) / Math.sqrt(3.6));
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
    const s = 0.8 - nv*nl, st = s > 0 ? s / Math.max(nv, nl) : s;
    const rgb = color.map((value, i) => {
      const f0 = metal ? value : 0.04, rho = metal ? 0 : value;
      const fresnel = t => f0 + (1-f0)*(1-t)**5;
      const multiple = rho*rho*avg / (1 - rho*(1-avg));
      const eon = (rho*a*(1+p*st) + multiple*(1-fon(nv))*(1-fon(nl))/(1-avg)) / Math.PI;
      const direct = 3*nl*((1-f0)*eon + ndf*visibility*fresnel(Math.sqrt(0.9)));
      const hemi = y => [0.09,0.07,0.05][i] + (0.5*y+0.5)*[0.1,0.16,0.25][i];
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
  renderer.destroy();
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

async function launch(dir, files) {
  const prefix = '/' + randomUUID() + '/';
  const report = Promise.withResolvers();
  const server = createServer(async (req, res) => {
    if (!req.url.startsWith(prefix)) return res.writeHead(404).end();
    const path = req.url.slice(prefix.length);
    if (req.method === 'POST' && path === 'report') {
      let body = '';
      for await (const chunk of req) body += chunk;
      res.end();
      report.resolve(body);
    } else if (!path) {
      res.setHeader('Content-Type', 'text/html');
      res.end(`<!DOCTYPE html><script type="module">
        try {
          const { MyakuWebGpu3D } = await import('./renderer3d_webgpu.mjs');
          const lines = await (${verify})(MyakuWebGpu3D);
          await fetch('./report', {method:'POST', body:JSON.stringify({lines})});
        } catch(e) {
          await fetch('./report', {method:'POST', body:JSON.stringify({error:String(e)+'\\n'+e.stack})});
        }
      </script>`);
    } else if (files.has(path)) {
      res.setHeader('Content-Type', path.endsWith('.mjs') ? 'text/javascript' : 'application/json');
      res.end(files.get(path));
    } else res.writeHead(404).end();
  });
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  const chrome = spawn(process.env.CHROME_BIN ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    ['--headless=new', '--enable-unsafe-webgpu', '--no-first-run', '--no-default-browser-check',
      '--disable-background-networking', '--user-data-dir=' + join(dir, 'profile'),
      `http://127.0.0.1:${server.address().port}${prefix}`], { stdio: ['ignore','ignore','pipe'] });
  let log = '';
  chrome.stderr.on('data', chunk => { log = (log + chunk).slice(-3000); });
  chrome.on('error', report.reject);
  chrome.on('exit', code => report.reject(new Error('Chrome exited ' + code + '\n' + log)));
  const timeout = setTimeout(() => report.reject(new Error('WebGPU timed out\n' + log)), 60000);
  try {
    const result = JSON.parse(await report.promise);
    if (result.error) throw new Error(result.error);
    console.log(result.lines.join('\n'));
  } finally {
    clearTimeout(timeout);
    server.close();
    server.closeAllConnections();
    if (chrome.pid && chrome.exitCode === null && !chrome.signalCode) {
      chrome.kill();
      await once(chrome, 'exit');
    }
  }
}

const dir = mkdtempSync(join(tmpdir(), 'myaku-web3d-'));
try { await launch(dir, cook(dir)); }
finally { rmSync(dir, { recursive: true, force: true, maxRetries: 3 }); }
