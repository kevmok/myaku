// Call activate() from a user gesture. No context, producer calls or timers before it.
// renderBlock(frames) returns borrowed, interleaved stereo Float32Array at 48 kHz.
export class MyakuWebAudio {
  constructor(renderBlock) {
    this.renderBlock = renderBlock;
    this.context = this.node = null;
    this.closed = this.playing = false;
    this.epoch = this.request = 0;
    this.pending = new Map();
    this.onState = () => this.sync();
    this.onVisibility = () => {
      this.sync();
      const change = document.hidden ? this.context.suspend() : this.context.resume();
      change.catch(error => { if (!this.closed) this.error = error; });
    };
  }

  async activate() {
    if (this.closed) return false;
    if (!globalThis.AudioContext || !globalThis.AudioWorkletNode) return false;
    try {
      if (!this.context) {
        this.context = new AudioContext({ sampleRate: 48000 });
        this.context.addEventListener('statechange', this.onState);
        document.addEventListener('visibilitychange', this.onVisibility);
      }
      // Resume synchronously in the gesture, before awaiting module loading.
      const state = document.hidden ? this.context.suspend() : this.context.resume();
      this.loading ??= this.init();
      await Promise.all([state, this.loading]);
      this.sync();
      return !this.closed;
    } catch (error) {
      // Hosts can continue silently on browsers without a usable audio device/worklet.
      this.error = error;
      await this.close();
      return false;
    }
  }

  async init() {
    const ctx = this.context;
    await ctx.audioWorklet.addModule(new URL('./audio_worklet.js', import.meta.url));
    if (this.closed) return;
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
    this.playing = false;
    document.removeEventListener('visibilitychange', this.onVisibility);
    this.context?.removeEventListener('statechange', this.onState);
    if (this.node) {
      this.node.port.onmessage = this.node.onprocessorerror = null;
      this.node.port.close();
      this.node.disconnect();
    }
    for (const { reject } of this.pending.values()) reject(new Error('Audio closed'));
    this.pending.clear();
    if (this.context && this.context.state !== 'closed') await this.context.close();
  }
}
