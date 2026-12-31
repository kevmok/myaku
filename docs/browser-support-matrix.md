# Myaku 0.3.7 browser support

`[Structural]` describes a code path or prerequisite. `[Observed]` records a completed run. `[Causal]` marks a deliberate change and its measured effect. The [web export guide](web-target.md) covers setup and hosting.

## Browser coverage

| Browser and host | Evidence | Scope |
| --- | --- | --- |
| Headless Google Chrome 158.0.8127.110 on macOS arm64 | [Observed] | Exported 2D and 3D bundles on loopback HTTP, replay, WebGL2, WebGPU on Apple Metal, audio and storage. The dedicated 2D suite uses SwiftShader. WebGPU tests enable Chrome's unsafe WebGPU flag. |
| Headless Google Chrome on Linux | [Structural] | The loopback harness supports Linux. Repeat the suites with a working WebGL2 and WebGPU adapter before claiming parity. No Linux run was available for this receipt. |
| Chrome on Windows, headed Chrome, Edge, Firefox and Safari | Untested | No browser or GPU compatibility claim from the headless macOS run. |
| Android, iOS, embedded webviews and mobile browsers | Untested | Touch controls, device limits, background audio and storage policies have no coverage here. |

The external creator test compared two directory depths and LF versus CRLF JSON and Blood sources on the same Mac. The resulting Web2D bundles were byte-identical. Fresh and pre-cooked Web3D bundles also matched. Separate Linux and Windows compiler runs remain unverified.

## Capability checks

| Feature | Measured behavior | Failure or boundary |
| --- | --- | --- |
| Static hosting | [Observed] `crossOriginIsolated === false` and `typeof SharedArrayBuffer === "undefined"` without COOP or COEP | Use HTTPS or loopback HTTP for Web Crypto. Missing resources, invalid metadata or digest mismatches stop boot. |
| Pure v2 WASM | [Observed] Zero imports. Native and Chrome matched 240 tick hashes, five events and 144 restored frames. The exported game matched checkpoint 96 at `1340580804787649961` and finished at `1418091351257077657`. | Native filesystem, network, process and stdio capabilities are rejected. [Causal] One altered pack byte stopped CLI verification and browser boot. An altered manifest digest stopped CLI verification. |
| WebGL2 and input | [Observed] 24 size and DPR combinations, 1,382,400 interior pointer round trips, zero bar clicks delivered. [Causal] Context loss and restoration reproduced 2,400,000 RGBA bytes. | Required for graphics tiers. No WebGL1 fallback. Gamepad coverage uses simulated standard input. |
| WebGPU | [Observed] Four modules, 256-byte dynamic uniform alignment, zero depth-only mismatches at 256 × 160. [Causal] Swapping depth changed 1,824 pixels. Creator tint changed 3,900. | Web3D requires a WebGPU adapter. Missing WebGPU, invalid WGSL, bindings, stride or digest stop rendering. Only the rigid PBR subset and supported ABI 1 creator fragments are covered. |
| AudioWorklet | [Observed] Activated 48 kHz stereo PCM, bounded queue, zero underruns in the normal playback sample. [Causal] Forced starvation, overflow, suspension and resume exercised queue recovery. | Activation requires a gesture. Unavailable audio returns `false` and the host can continue silently. OS interruption was simulated. |
| OPFS and IndexedDB | [Observed] Both backends saved, reloaded, overwrote, listed and deleted slots byte-exactly. [Causal] Corruption and quota controls preserved or rejected data as expected. | Select OPFS first, with IndexedDB fallback during initialization. Quota exhaustion never silently switches stores. Missing storage, invalid slots and corrupt records return explicit errors. |

## Reproduce the receipts

Use Node 22, Google Chrome, the pinned Blood and SDL environment, and `wasm-ld` on `PATH`. Set both `CHROME_BIN` and `CHROME_PATH` to the browser executable when using a non-default installation. Run from the checkout.

```sh
node web/test_export_web_chrome.mjs
node web/test_replay_and_mpak.mjs
node web/test_web2d_chrome.mjs
node web/test_audio_and_storage_chrome.mjs
node web/test_web3d_chrome.mjs
```

The first suite builds the lab CLI and serves its actual exports. The other suites measure the native replay reference, canvas and input, audio and persistence, and the WebGPU renderer independently.
