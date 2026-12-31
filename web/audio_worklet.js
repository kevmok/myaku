// The host sends interleaved stereo. Credits bound both the ring and PCM in transit.
const capacity = 8192;
const refill = 1024;
const now = globalThis.performance ? () => performance.now() : () => Date.now();

class MyakuPcmProcessor extends AudioWorkletProcessor {
  constructor() {
    super();
    this.ring = new Float32Array(capacity * 2);
    this.jitter = new Float64Array(1024);
    this.samples = this.framesRendered = this.underruns = this.overflowDrops = 0;
    this.maxInterCallbackJitterMs = this.peakLevel = this.highWaterFrames = 0;
    this.flush(0);
    this.port.onmessage = ({ data }) => {
      if (data.type === 'flush') this.flush(data.epoch);
      if (data.type === 'stats') this.report(data.id);
      if (data.type === 'pcm' && data.epoch === this.epoch) this.push(data.pcm);
    };
  }

  flush(epoch) {
    this.epoch = epoch;
    this.head = this.queuedFrames = this.consumed = 0;
    this.active = false;
    this.previous = null;
  }

  push(pcm) {
    if (!(pcm instanceof Float32Array) || !pcm.length || pcm.length % 2) return;
    const frames = Math.min(pcm.length / 2, capacity - this.queuedFrames);
    this.overflowDrops += pcm.length / 2 - frames;
    let tail = (this.head + this.queuedFrames) % capacity;
    for (let i = 0; i < frames; i++) {
      this.ring[tail * 2] = pcm[i * 2];
      this.ring[tail * 2 + 1] = pcm[i * 2 + 1];
      tail = (tail + 1) % capacity;
    }
    this.queuedFrames += frames;
    this.highWaterFrames = Math.max(this.highWaterFrames, this.queuedFrames);
    this.active = true;
  }

  report(id) {
    // Nearest-rank p95 over the latest 1024 active intervals. Max is lifetime.
    const window = this.jitter.slice(0, this.samples).sort();
    this.port.postMessage({
      type: 'stats', id, epoch: this.epoch, framesRendered: this.framesRendered,
      underruns: this.underruns, overflowDrops: this.overflowDrops,
      peakLevel: this.peakLevel, queuedFrames: this.queuedFrames,
      highWaterFrames: this.highWaterFrames, capacity, jitterSamples: window.length,
      jitterClock: globalThis.performance ? 'performance.now' : 'Date.now',
      p95CallbackJitterMs: window[Math.ceil(window.length * 0.95) - 1] ?? 0,
      maxInterCallbackJitterMs: this.maxInterCallbackJitterMs,
    });
  }

  process(_, [[left, right]]) {
    // Web Audio supplies zeroed channels, including during startup and after flush.
    if (!this.active) return true;
    const time = now();
    if (this.previous !== null) {
      const delta = Math.abs(time - this.previous - this.period);
      this.jitter[this.samples++ % this.jitter.length] = delta;
      this.maxInterCallbackJitterMs = Math.max(this.maxInterCallbackJitterMs, delta);
    }
    this.previous = time;
    this.period = left.length * 1000 / sampleRate;

    const count = Math.min(left.length, this.queuedFrames);
    if (count < left.length) this.underruns++;
    for (let i = 0; i < count; i++) {
      left[i] = this.ring[this.head * 2];
      right[i] = this.ring[this.head * 2 + 1];
      this.peakLevel = Math.max(this.peakLevel, Math.abs(left[i]), Math.abs(right[i]));
      this.head = (this.head + 1) % capacity;
    }
    this.framesRendered += count;
    this.queuedFrames -= count;
    this.consumed += count;
    if (this.consumed >= refill || (!this.queuedFrames && this.consumed)) {
      this.port.postMessage({ type: 'refill', frames: this.consumed, epoch: this.epoch });
      this.consumed = 0;
    }
    return true;
  }
}

registerProcessor('myaku-pcm', MyakuPcmProcessor);
