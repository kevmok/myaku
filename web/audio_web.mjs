// Call activate() from a user gesture. No context, producer calls or timers before it.
// renderBlock(frames) returns borrowed, interleaved stereo Float32Array at 48 kHz.
// workletUrl overrides the sibling audio_worklet.js, such as with a verified blob URL.
export class MyakuWebAudio {
  constructor(renderBlock, { workletUrl } = {}) {
    this.renderBlock = renderBlock;
    this.workletUrl = workletUrl;
    this.context = this.node = null;
    this.closed = this.playing = false;
    this.epoch = this.request = 0;
    this.pending = new Map();
    this.transition = Promise.resolve();
    this.onState = () => this.sync();
    this.onVisibility = () => {
      this.sync();
      const ctx = this.context;
      if (!ctx) return;
      this.transition = this.transition.then(async () => {
        if (this.closed || this.context !== ctx || ctx.state === 'closed') return;
        const want = document.hidden ? 'suspended' : 'running';
        if (ctx.state === want) return;
        await (document.hidden ? ctx.suspend() : ctx.resume());
        if (!this.closed && this.context === ctx) this.sync();
      }).catch(error => { if (!this.closed) this.error = error; });
    };
  }

  async activate() {
    if (this.closed) return false;
    if (!globalThis.AudioContext || !globalThis.AudioWorkletNode) return false;
    let ctx = this.context;
    try {
      if (!ctx) {
        ctx = this.context = new AudioContext({ sampleRate: 48000 });
        ctx.addEventListener('statechange', this.onState);
        document.addEventListener('visibilitychange', this.onVisibility);
      }
      // Resume synchronously in the gesture, before awaiting module loading.
      const state = document.hidden ? ctx.suspend() : ctx.resume();
      this.loading ??= this.init();
      await Promise.all([state, this.loading]);
      if (this.context !== ctx) return false;
      this.error = undefined;
      this.sync();
      return !this.closed;
    } catch (error) {
      // Hosts can continue silently on browsers without a usable audio device/worklet.
      // A failed worklet fetch stays failed for its context, so the next gesture
      // starts over with a new one. Skip that if another call already has.
      this.error = error;
      if (this.context === ctx) await this.release();
      return false;
    }
  }

  async init() {
    const ctx = this.context;
    await ctx.audioWorklet.addModule(this.workletUrl ?? new URL('./audio_worklet.js', import.meta.url));
    if (this.context !== ctx) return;
    this.node = new AudioWorkletNode(ctx, 'myaku-pcm', {
      numberOfInputs: 0, numberOfOutputs: 1, outputChannelCount: [2],
    });
    this.node.onprocessorerror = () => {
      this.error = new Error('PCM worklet failed');
      void this.close();
    };
    this.node.port.onmessage = ({ data }) => {
      if (data.type === 'stats') {
        this.pending.get(data.id)?.resolve(data);
        this.pending.delete(data.id);
      } else if (data.type === 'refill' && data.epoch === this.epoch && this.playing) {
        this.send(data.frames);
      }
    };
    this.node.connect(ctx.destination);
  }

  sync() {
    if (!this.node || this.closed) return;
    const running = !document.hidden && this.context.state === 'running';
    if (running === this.playing) return;
    this.playing = running;
    // Invalidate all prior credits and discard queued cues, even across a short hide.
    this.node.port.postMessage({ type: 'flush', epoch: ++this.epoch });
    if (running) this.send(4096);
  }

  send(frames) {
    if (this.closed) return;
    if (document.hidden || this.context.state !== 'running') return this.sync();
    try {
      // Never transfer (and detach) a borrowed mixer view or a WASM memory buffer.
      const block = this.renderBlock(frames);
      if (this.closed) return;
      if (!(block instanceof Float32Array) || block.length !== frames * 2) {
        throw new TypeError('Expected interleaved stereo Float32Array');
      }
      const pcm = new Float32Array(block);
      this.node.port.postMessage({ type: 'pcm', epoch: this.epoch, pcm }, [pcm.buffer]);
    } catch (error) {
      this.error = error;
      void this.close();
    }
  }

  async stats() {
    if (!this.node || this.closed) throw new Error('Audio is inactive');
    const id = ++this.request;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.node.port.postMessage({ type: 'stats', id });
    });
  }

  async close() {
    if (this.closed) return;
    this.closed = true;
    await this.release();
  }

  async release() {
    const { context, node } = this;
    this.context = this.node = this.loading = null;
    this.playing = false;
    document.removeEventListener('visibilitychange', this.onVisibility);
    context?.removeEventListener('statechange', this.onState);
    if (node) {
      node.port.onmessage = node.onprocessorerror = null;
      node.port.close();
      node.disconnect();
    }
    for (const { reject } of this.pending.values()) reject(new Error('Audio closed'));
    this.pending.clear();
    if (context && context.state !== 'closed') await context.close();
  }
}
