// node web/test_audio_and_storage_chrome.mjs (Node 22+, no npm dependencies)
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const chrome = process.env.CHROME_PATH ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';

// Chrome's debugging pipe uses NUL-delimited CDP messages on fds 3 and 4.
function connect(child) {
  let seq = 0;
  let buffer = '';
  const pending = new Map();
  const exceptions = [];
  child.stdio[4].setEncoding('utf8').on('data', chunk => {
    buffer += chunk;
    let end;
    while ((end = buffer.indexOf('\0')) !== -1) {
      const { id, result, error, method, params } = JSON.parse(buffer.slice(0, end));
      buffer = buffer.slice(end + 1);
      if (method === 'Runtime.exceptionThrown') exceptions.push(params.exceptionDetails);
      const waiter = pending.get(id ?? method);
      if (!waiter) continue;
      pending.delete(id ?? method);
      if (error) waiter.reject(new Error(error.message));
      else waiter.resolve(result ?? params);
    }
  });
  const wait = key => new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('CDP timeout ' + key)), 20000);
    pending.set(key, {
      resolve(value) { clearTimeout(timer); resolve(value); },
      reject(error) { clearTimeout(timer); reject(error); },
    });
  });
  function send(method, params, sessionId) {
    const id = ++seq;
    child.stdio[3].write(JSON.stringify({ id, method, params, sessionId }) + '\0');
    return wait(id);
  }
  return { send, wait, exceptions };
}

async function verify(child, origin) {
  const { send, wait, exceptions } = connect(child);
  const { targetId } = await send('Target.createTarget', { url: 'about:blank' });
  const { sessionId } = await send('Target.attachToTarget', { targetId, flatten: true });
  const page = (method, params) => send(method, params, sessionId);
  await page('Page.enable');
  await page('Runtime.enable');
  async function run(fn, ...args) {
    const { result, exceptionDetails } = await page('Runtime.evaluate', {
      expression: '(' + fn + ')(...' + JSON.stringify(args) + ')',
      awaitPromise: true, returnByValue: true, userGesture: true,
    });
    if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
    for (const receipt of result.value) console.log(receipt);
  }
  await Promise.all([wait('Page.loadEventFired'), page('Page.navigate', { url: origin })]);
  await run(structural);
  await run(audio);
  await run(storage, 'save');
  await Promise.all([wait('Page.loadEventFired'), page('Page.reload')]);
  await run(storage, 'reload');
  if (exceptions.length) throw new Error(JSON.stringify(exceptions));
}

function structural() {
  const apis = {
    crossOriginIsolated: window.crossOriginIsolated,
    SharedArrayBuffer: typeof SharedArrayBuffer,
    AudioWorkletNode: typeof AudioWorkletNode,
    OPFS: typeof navigator.storage?.getDirectory,
    indexedDB: typeof window.indexedDB?.open,
  };
  if (apis.crossOriginIsolated !== false || apis.SharedArrayBuffer !== 'undefined' ||
      [apis.AudioWorkletNode, apis.OPFS, apis.indexedDB].some(type => type !== 'function')) {
    throw new Error(JSON.stringify(apis));
  }
  return ['[Structural] no COOP/COEP ' + JSON.stringify(apis)];
}

async function audio() {
  const { MyakuWebAudio } = await import('/audio_web.mjs');
  const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
  const check = (condition, message) => { if (!condition) throw new Error(message); };
  async function until(test, message) {
    const deadline = performance.now() + 2500;
    while (!test()) {
      check(performance.now() < deadline, message);
      await sleep(10);
    }
  }

  let calls = 0;
  let cursor = 0;
  let starts = 0;
  const mixer = new Float32Array(8192);
  const host = new MyakuWebAudio(frames => {
    calls++;
    if (frames === 4096) starts++;
    for (let i = 0; i < frames; i++) {
      const sample = Math.sin(2 * Math.PI * 440 * cursor++ / 48000);
      mixer[i * 2] = 0.5 * sample;
      mixer[i * 2 + 1] = -0.25 * sample;
    }
    return mixer.subarray(0, 2 * frames);
  });
  check(!host.context && !calls, 'Pre-gesture audio');
  check(await host.activate(), 'Audio activation failed: ' + host.error);
  const ctx = host.context;
  const splitter = ctx.createChannelSplitter(2);
  host.node.connect(splitter);
  const analysers = [0, 1].map(channel => {
    const analyser = ctx.createAnalyser();
    splitter.connect(analyser, channel);
    return analyser;
  });
  function peaks() {
    return analysers.map(analyser => {
      const samples = new Float32Array(analyser.fftSize);
      analyser.getFloatTimeDomainData(samples);
      return Math.max(...samples);
    });
  }
  await sleep(1250);
  const steady = await host.stats();
  const levels = peaks();
  const detail = JSON.stringify({ ...steady, stereoPeaks: levels });
  check(steady.framesRendered >= 48000 && levels[0] > 0.49 && levels[1] > 0.24 &&
        levels[1] < 0.26 && steady.peakLevel > 0.49, 'PCM output ' + detail);
  check(!steady.underruns && !steady.overflowDrops && steady.highWaterFrames <= 4096 &&
        steady.queuedFrames <= steady.capacity && starts === 1, 'Queue ' + detail);
  // Allow one 1024-frame refill period at p95, and one full prefill at worst.
  check(steady.jitterSamples > 300 && steady.p95CallbackJitterMs <= 1024 * 1000 / ctx.sampleRate &&
        steady.maxInterCallbackJitterMs <= 4096 * 1000 / ctx.sampleRate, 'Jitter ' + detail);
  const receipts = ['[Observed] 440 Hz live stereo ' + detail];

  function visibility(hidden) {
    Object.defineProperty(document, 'hidden', { configurable: true, value: hidden });
    document.dispatchEvent(new Event('visibilitychange'));
  }
  async function cycle(hide) {
    const before = await host.stats();
    const count = starts;
    if (hide) visibility(true);
    else await ctx.suspend();
    await until(() => ctx.state === 'suspended' && !host.playing, 'Failed to suspend');
    const paused = calls;
    await sleep(120);
    check(calls === paused, 'Mixer ran while suspended');
    if (hide) visibility(false);
    else await ctx.resume();
    await until(() => ctx.state === 'running' && host.playing, 'Failed to resume');
    await sleep(200);
    const after = await host.stats();
    check(starts === count + 1 && after.epoch === before.epoch + 2 &&
          after.framesRendered > before.framesRendered + 4096 && peaks().every(p => p > 0.1) &&
          after.underruns === 0 && after.overflowDrops === 0 && after.highWaterFrames <= 4096,
          'Recovery ' + JSON.stringify(after));
    return after.framesRendered;
  }
  const visible = await cycle(true);
  const resumed = await cycle(false);
  // Simulate the OS-only state on Chrome while leaving the processor running
  // so it can confirm the flush. Running twice must not retrigger a cue.
  Object.defineProperty(ctx, 'state', { configurable: true, value: 'interrupted' });
  ctx.dispatchEvent(new Event('statechange'));
  const interrupted = calls;
  await sleep(120);
  check(!host.playing && calls === interrupted && (await host.stats()).queuedFrames === 0 &&
        peaks().every(value => value === 0), 'Interruption did not silence the queue');
  delete ctx.state;
  ctx.dispatchEvent(new Event('statechange'));
  ctx.dispatchEvent(new Event('statechange'));
  await host.activate();
  await sleep(180);
  const recovered = await host.stats();
  check(starts === 4 && recovered.framesRendered > resumed + 4096 && !recovered.underruns &&
        peaks().every(value => value > 0.1), 'Interrupted state recovery');
  visibility(true);
  visibility(false);
  await sleep(200);
  const rapid = await host.stats();
  check(ctx.state === 'running' && starts === 5 && rapid.framesRendered > recovered.framesRendered + 4096 &&
        !rapid.underruns && rapid.highWaterFrames <= 4096, 'Rapid visibility recovery');

  // Deliberately overfill a separate real processor. FIFO stats see the entire
  // oversized block before or after rendering, with the same exact drop count.
  const probe = new AudioWorkletNode(ctx, 'myaku-pcm', {
    numberOfInputs: 0, outputChannelCount: [2],
  });
  probe.connect(ctx.destination);
  const query = () => new Promise(resolve => {
    probe.port.onmessage = ({ data }) => { if (data.type === 'stats') resolve(data); };
    probe.port.postMessage({ type: 'stats' });
  });
  const oversized = new Float32Array(9000 * 2);
  probe.port.postMessage({ type: 'pcm', epoch: 0, pcm: oversized }, [oversized.buffer]);
  const full = await query();
  check(oversized.byteLength === 0 && full.highWaterFrames === 8192 && full.overflowDrops === 808,
        'Transfer or overflow ' + JSON.stringify(full));
  probe.port.postMessage({ type: 'flush', epoch: 1 });
  const flushed = await query();
  check(flushed.queuedFrames === 0, 'Flush');
  const tiny = new Float32Array(2);
  probe.port.postMessage({ type: 'pcm', epoch: 1, pcm: tiny }, [tiny.buffer]);
  await sleep(100);
  const starved = await query();
  check(starved.underruns > 0 && !starved.queuedFrames, 'Starvation went undetected');
  probe.port.close();
  probe.disconnect();

  const atClose = calls;
  await host.close();
  visibility(true);
  visibility(false);
  delete document.hidden;
  await sleep(150);
  check(ctx.state === 'closed' && calls === atClose && !host.error, 'Post-close activity ' + host.error);
  receipts.push('[Causal] ' + JSON.stringify({
    visibilityResumeFrames: visible, contextResumeFrames: resumed,
    simulatedInterruptionResumeFrames: recovered.framesRendered, rapidResumeFrames: rapid.framesRendered, starts,
    forcedStarvationUnderruns: starved.underruns,
    postCloseCalls: calls - atClose, overflowDrops: full.overflowDrops, flushedFramesRemaining: flushed.queuedFrames,
  }));
  return receipts;
}

async function storage(phase) {
  const { MyakuWebStorage, MyakuStorageError } = await import('/storage_web.mjs');
  const receipts = [];
  const check = (condition, message) => { if (!condition) throw new Error(message); };
  const same = (a, b) => a?.length === b.length && b.every((v, i) => a[i] === v);
  async function rejects(promise, name) {
    try {
      await promise;
    } catch (error) {
      if (error instanceof MyakuStorageError && error.name === name) return;
      throw error;
    }
    throw new Error('Expected ' + name);
  }
  async function corrupt(backend, truncate) {
    const damage = bytes => {
      if (truncate) return bytes.slice(0, 4);
      bytes[bytes.length - 5] ^= 1;
      return bytes;
    };
    if (backend === 'opfs') {
      const root = await navigator.storage.getDirectory();
      const dir = await root.getDirectoryHandle('myaku_saves_v1');
      const handle = await dir.getFileHandle('slot1.sav');
      const bytes = new Uint8Array(await (await handle.getFile()).arrayBuffer());
      const stream = await handle.createWritable();
      await stream.write(damage(bytes));
      await stream.close();
    } else {
      await new Promise((resolve, reject) => {
        const request = indexedDB.open('myaku_saves_v1');
        request.onerror = () => reject(request.error);
        request.onsuccess = () => {
          const db = request.result;
          const tx = db.transaction('slots', 'readwrite');
          const slots = tx.objectStore('slots');
          const get = slots.get('slot1');
          get.onsuccess = () => slots.put(damage(get.result), 'slot1');
          tx.oncomplete = () => { db.close(); resolve(); };
          tx.onabort = () => reject(tx.error);
        };
      });
    }
  }

  const slot = 'slot1';
  for (const backend of ['opfs', 'indexedDB']) {
    const store = new MyakuWebStorage(backend === 'opfs' ? {} : { storage: null });
    const v1 = Uint8Array.from({ length: 1027 }, (_, i) => (i * 31 + backend.length) & 255).subarray(1);
    const v2 = new Uint8Array([255, 0, 17, 128, 42]);
    if (phase === 'save') {
      await store.save(slot, v1);
      check(store.backend === backend && same(await store.load(slot), v1), 'Initial ' + backend);
      continue;
    }
    check(same(await store.load(slot), v1) && store.backend === backend, 'Reload ' + backend);
    check(same(await store.list(), [slot]), 'List');
    await store.save(slot, v2);
    check(same(await store.load(slot), v2), 'Overwrite');
    await store.delete(slot);
    check(await store.load(slot) === null && !(await store.list()).length, 'Delete');
    receipts.push('[Observed] ' + backend + ' save / page reload / overwrite / delete / list byte-exact');

    await store.save(slot, v1);
    // Inject at publication, after OPFS staging or after enqueueing a real IDB put.
    const opfs = backend === 'opfs';
    const proto = opfs ? FileSystemFileHandle.prototype : IDBObjectStore.prototype;
    const method = opfs ? 'move' : 'put';
    const original = proto[method];
    proto[method] = function (...args) {
      if (!opfs) original.apply(this, args);
      throw new DOMException('Injected full disk', 'QuotaExceededError');
    };
    try {
      await rejects(store.save(slot, v2), 'QuotaExceeded');
    } finally {
      proto[method] = original;
    }
    check(same(await store.load(slot), v1), 'Quota clobbered ' + backend);
    if (opfs) {
      const streams = FileSystemWritableFileStream.prototype;
      const write = streams.write;
      proto.move = undefined;
      try {
        await store.save(slot, v2);
        check(same(await store.load(slot), v2), 'No-move overwrite');
        let writes = 0;
        streams.write = function (bytes) {
          if (++writes % 2) return write.call(this, bytes); // temporary file
          throw new DOMException('Injected write failure', 'QuotaExceededError');
        };
        await rejects(store.save(slot, v1), 'QuotaExceeded');
        await rejects(store.save('new', v1), 'QuotaExceeded');
        check(same(await store.load(slot), v2) && same(await store.list(), [slot]), 'No-move quota');
        receipts.push('[Causal] OPFS without move preserved overwrite and left no failed first save');
      } finally {
        streams.write = write;
        proto.move = original;
      }
    }
    for (const truncate of [false, true]) {
      await corrupt(backend, truncate);
      await rejects(store.load(slot), 'CorruptSlot');
      await store.save(slot, v1);
    }
    await store.delete(slot);
    receipts.push('[Causal] ' + backend + ' QuotaExceeded preserved v1, bit flip and truncation → CorruptSlot');
  }
  if (phase === 'reload') {
    const denied = new MyakuWebStorage({ storage: null, indexedDB: null });
    await rejects(denied.save(slot, new Uint8Array(1)), 'StorageUnavailable');
    await rejects(denied.load(slot), 'StorageUnavailable');
    for (const bad of ['../escape', 'a/b', 'a\\b', '', '\0', '..', 'a\n']) {
      await rejects(denied.save(bad, new Uint8Array(1)), 'InvalidSlotName');
      await rejects(denied.load(bad), 'InvalidSlotName');
      await rejects(denied.delete(bad), 'InvalidSlotName');
    }
    receipts.push('[Causal] disabled save/load → StorageUnavailable, 7 illegal names → InvalidSlotName before I/O');
  }
  return receipts;
}

const files = new Map([['/', '<!doctype html><title>Myaku Web-C</title>']]);
for (const file of ['audio_web.mjs', 'audio_worklet.js', 'storage_web.mjs']) {
  files.set('/' + file, await readFile(new URL(file, import.meta.url)));
}
const server = createServer((req, res) => {
  res.writeHead(files.has(req.url) ? 200 : 404, {
    'Content-Type': req.url === '/' ? 'text/html' : 'text/javascript',
  });
  res.end(files.get(req.url));
});
const profile = await mkdtemp(join(tmpdir(), 'myaku-web-c-'));
let child;
try {
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  child = spawn(chrome, [
    '--headless=new', '--no-first-run', '--no-default-browser-check', '--mute-audio',
    '--remote-debugging-pipe', '--autoplay-policy=no-user-gesture-required',
    '--user-data-dir=' + profile, 'about:blank',
  ], { stdio: ['ignore', 'ignore', 'pipe', 'pipe', 'pipe'] });
  let log = '';
  child.stderr.on('data', chunk => { log = (log + chunk).slice(-2000); });
  await once(child, 'spawn');
  await Promise.race([
    verify(child, 'http://127.0.0.1:' + server.address().port + '/'),
    once(child, 'exit').then(() => { throw new Error('Chrome exited early ' + log); }),
  ]);
} finally {
  if (child?.pid && child.exitCode === null && child.signalCode === null) {
    const exited = once(child, 'exit');
    child.kill();
    await exited;
  }
  server.close();
  server.closeAllConnections();
  await rm(profile, { recursive: true, force: true, maxRetries: 3 });
}
