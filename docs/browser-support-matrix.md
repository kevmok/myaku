# Myaku v0.3.6 browser support

`[Structural]` describes a code path or prerequisite. `[Observed]` records a completed run. `[Causal]` marks a deliberate change and its measured effect. The [web export guide](web-target.md) covers setup and hosting.

## Browser coverage

| Browser and host | Evidence | Scope |
| --- | --- | --- |
| Headless Google Chrome 158.0.8127.110 on macOS arm64 | [Observed] | All five suites below. Exported 2D and 3D bundles on loopback HTTP, replay, WebGL2, WebGPU on Apple Metal with canvas presentation, audio and storage. The dedicated 2D suite uses SwiftShader. |
| Headless Chromium 156.0.8078.159 on Debian 12 arm64, in a container with no GPU | [Observed] in part | The 2D and audio and storage suites passed. Bundles exported on macOS booted and passed the export suite's browser checks, including presentation on SwiftShader WebGPU. The WebGPU suite failed one check, described below. The replay suite and the exporter itself were not run there. |
| Google Chrome on Linux, x86-64 Linux, or Linux with a GPU | Unverified | The harness looks for Chrome and Chromium in the usual paths. No result is recorded. |
| Chrome on Windows, headed Chrome, Edge, Firefox and Safari | Unverified | No compatibility claim follows from the headless runs. Wheel units, OPFS writing and WebGPU availability differ between these browsers. |
| Android, iOS, embedded webviews and mobile browsers | Unverified | Touch controls, device limits, background audio and storage policies have no coverage here. |

The WebGPU runs pass `--enable-unsafe-webgpu`. On Linux they also select SwiftShader for Vulkan and ANGLE. Without that, headless Chromium with no GPU lost its WebGPU device on the first canvas present, even for a page that only clears the canvas.

The Linux WebGPU failure is a tolerance in the reference scene. SwiftShader's interpolated sphere depth is up to 0.066 world units from the exact sphere, and the test allows 0.06. Apple Metal measures 0.034. Eight pixels exceed the limit. With the limit raised to 0.08 for diagnosis, the rest of the suite passed on SwiftShader, including the full presented frame. The committed test keeps 0.06, so it still fails on that adapter.

The external creator test compared two directory depths and LF versus CRLF JSON and Blood sources on the same Mac. The resulting Web2D bundles were byte-identical. Fresh and pre-cooked Web3D bundles also matched. Separate Linux and Windows compiler runs remain unverified.

## Capability checks

| Feature | Measured behavior | Failure or boundary |
| --- | --- | --- |
| Static hosting | [Observed] `crossOriginIsolated === false` and `typeof SharedArrayBuffer === "undefined"` without COOP or COEP | Use HTTPS or loopback HTTP for Web Crypto. Missing resources, invalid metadata or digest mismatches stop boot. |
| Verified boot | [Causal] With an older deploy in the HTTP cache, and again with a server that altered every second response, all 17 files of a web3d bundle were requested once and only the verified bytes ran. 18 altered manifests with refreshed digests, and one empty runtime file, stopped boot. | The page and its first `myaku_web.mjs` load before verification. Content security policies are untested. |
| Pure v2 WASM | [Observed] Zero imports. Native and Chrome matched 240 tick hashes, five events and 144 restored frames. The exported game matched checkpoint 96 at `1340580804787649961` and finished at `1418091351257077657`. [Causal] A `null` checkpoint restored from the middle tick, like an omitted one. | Native filesystem, network, process and stdio capabilities are rejected. [Causal] One altered pack byte stopped CLI verification and browser boot. An altered manifest digest stopped CLI verification. |
| Live WASM session | [Observed] 240 live steps matched the tape's hashes and events, and a packed PNG was read back exactly, on macOS with a module that has the live exports. [Structural] A stand-in module covers 64-bit seeds, buffer growth and missing exports. | A replay-only module throws `LiveApiUnavailableError`. The replay suite says so when its module has no live exports. |
| Canvas size and DPR | [Observed] 24 size and DPR combinations, 1,382,400 interior pointer round trips, zero bar clicks delivered. [Causal] At DPR 2, 1.25 and 0.8, unstyled mounts held one size over 20 frames: 1280 × 720, 800 × 450 and 512 × 288. | DPR is emulated through the DevTools protocol. No physical display or browser zoom was tested. |
| WebGL2 and input | [Causal] Context loss and restoration reproduced 2,400,000 RGBA bytes. A 120-pixel wheel notch read as 1.0. Space did not scroll a tall page, and arrow keys had their default action cancelled. Releasing Command released held keys. | Required for graphics tiers. No WebGL1 fallback. The Space check used a trusted Chrome key press. Arrow, wheel, Command and gamepad events were synthetic. |
| WebGPU | [Observed] Four modules, 256-byte dynamic uniform alignment, zero depth-only mismatches at 256 × 160. [Causal] Swapping depth changed 1,824 pixels. Creator tint changed 3,900. Five overlapping renders each returned their own frame. | Web3D requires a WebGPU adapter. Missing WebGPU, invalid WGSL, bindings, stride or digest stop rendering. Only the rigid PBR subset and supported ABI 1 creator fragments are covered. |
| WebGPU canvas | [Observed] A screenshot of a creator scene with its own camera and lights matched all 163,840 expected pixels at 512 × 320. The exported page showed a scene under a half-transparent WebGL2 HUD. | A canvas passed as `mount` gets no HUD overlay. Device loss is reported, and recovery needs a new boot. |
| AudioWorklet | [Observed] Activated 48 kHz stereo PCM, bounded queue, zero underruns in the normal playback sample. [Causal] Forced starvation, overflow, suspension and resume exercised queue recovery. After a failed worklet request the next gesture started audio. | Activation requires a gesture. Unavailable audio returns `false` and the host can continue silently. OS interruption was simulated. |
| OPFS and IndexedDB | [Observed] Both backends saved, reloaded, overwrote, listed and deleted slots byte-exactly. [Causal] Corruption and quota controls preserved or rejected data as expected. Without `createWritable`, saves used IndexedDB. A temporary OPFS failure was retried and did not split saves. Orphaned temporary files were removed only when no save was running. | The missing `createWritable`, quota and failure cases are simulated in Chrome. Quota exhaustion never silently switches stores. Missing storage, invalid slots and corrupt records return explicit errors. |

## Reproduce the receipts

Use Node 22, Google Chrome, the pinned Blood and SDL environment, and `wasm-ld` on `PATH`. Run from the checkout. The suites use `CHROME_BIN` when it is set, then `CHROME_PATH`, then the standard Google Chrome location on macOS, or `google-chrome`, `google-chrome-stable`, `chromium` and `chromium-browser` in `/usr/bin` on Linux. A container that runs as root needs a wrapper script that adds `--no-sandbox`.

```sh
node web/test_export_web_chrome.mjs
node web/test_replay_and_mpak.mjs
node web/test_web2d_chrome.mjs
node web/test_audio_and_storage_chrome.mjs
node web/test_web3d_chrome.mjs
```

The first suite builds the lab CLI and serves its actual exports. The other suites measure the native replay reference, canvas and input, audio and persistence, and the WebGPU renderer independently.
