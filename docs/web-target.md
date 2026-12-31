# Web exports in Myaku 0.3.7

Use the lab CLI with Blood 0.0.28 and `wasm-ld` on `PATH`. Run from the Myaku checkout or supply a web-capable SDK and the runtime directory. The project can live outside the checkout. Choose a fresh output name in an existing directory.

```sh
myaku export web ./game --out ./site --verify --json
myaku export web ./game --out ./site-3d --tier web3d \
  --material tools/material_cook/tint.frag.hlsl \
  --material-desc tools/material_cook/tint.json --verify
myaku export web --verify ./site
myaku export web --help
```

## Prepare the creator package

Keep `game.json`, the shipping asset graph and the declared entry module in the project root layout. Put the pure simulation and browser ABI in `web/package.blood` and its sibling sources. Without this package, the exporter uses the root `package.blood`. A desktop presenter that imports `project_host` or `project_cli` needs a separate web package.

Declare `caps: []` and use path dependencies on the required subset of `core`, `assets`, `project` and `web_host`. Declare `ffi: Ffi { symbols: ["myaku_web_v2_*"] }` for the exported session functions. The cdylib root owns the exports. Bind them to your game, tape and asset IDs. See the [v2 session implementation](../pkg/web_host/v2_wasm_abi.blood) and the [external creator fixture](../web/test_export_web_chrome.mjs) for a complete binding to Arcade Aim's simulation.

| CLI tier | Declaration | Payload and requirements |
| --- | --- | --- |
| `pure-sim` | `PureSimWasm` | v2 replay and pack access with no graphics requirement |
| `web2d` | `Web2D` | Adds a WebGL2 canvas, fitted sprite and HUD renderer, and browser input |
| `web3d` | `Web3D` | Adds WebGPU and offline WGSL packs alongside the 2D APIs |
| Rejected | `UnsupportedNative` | Native packages, host capabilities, unresolved dependencies and unsupported FFI stop the build with a `[Structural]` diagnostic |

The default is `web3d` for `dimension: "3d"` and `web2d` otherwise. An explicit tier selects the browser services without changing the game's simulation dimension.

* `--sdk DIR` selects the engine root containing `pkg/{core,assets,project,web_host}`. Otherwise the CLI checks `MYAKU_SDK_DIR`, a detected checkout and the installed SDK store. A desktop-only SDK may lack `web_host`.
* `--web-runtime DIR` selects the directory containing the HTML template and browser modules. The default search checks the installation's `share/myaku/web`, then the SDK or checkout's `web/`.
* `--asset-allow PATH` requires an exact sorted list of shipping paths, one per line, including the cooked assets manifest. See [assets.allow](../tests/creator/arcade_aim2d/assets.allow).
* Web3D builds `tools/material_cook` from the checkout or uses `material_cook` beside the installed CLI. Supply `--wgsl-dir DIR` to reuse a cooked shipping index and three packs. The cooker still verifies every pack. Pass `--material` and `--material-desc` together to add an ABI 1 Pbr3D creator fragment.

## Publish and verify

The CLI copies sources into a private workspace, rewrites engine paths, strips test dependencies and checks the frozen resolver graph with `web_host.guard_web`. It validates the WASM header, zero imports and nonempty exports. The packer checks WAVs, normalizes text to LF, updates JSON asset receipts, sorts POSIX paths and verifies the archive and each receipt. Binary assets retain their exact bytes.

The exporter publishes by renaming a private sibling directory. It refuses existing output paths and symlinks. All tiers include `index.html`, `export_manifest.json`, `game.wasm`, `assets.mpak`, `host.mjs`, `myaku_web.mjs`, `audio_web.mjs`, `audio_worklet.js` and `storage_web.mjs`. Graphics tiers add `canvas2d.mjs` and `input2d.mjs`. Web3D adds `renderer3d_webgpu.mjs`, `shaders/wgsl_manifest.json` and the `pbr3d.vert`, `pbr3d.frag`, `depth.vert` and optional `creator.frag` files ending in `.wgsl.pack.json`.

`--json` prints the schema 1 manifest. Its `files` array covers every other file in ascending path order. `bundle_sha256` hashes the UTF-8 compact JSON array with keys `bytes`, `path`, `sha256` in that order and no trailing newline. The manifest itself ends with one LF. Save the expected digest separately when distributing a build.

`--verify` after export reopens the published tree. `myaku export web --verify OUT_DIR` repeats that check read-only without a project or compiler. It rejects missing or extra files, checks every size and SHA-256, reopens WASM and the archive, and reconstructs the canonical manifest using the packed game metadata. These checks detect corruption. They do not authenticate the publisher.

## Run in a browser

Serve the entire output through a static server with JavaScript MIME types for `.mjs` and `.js`. Use loopback HTTP for development and HTTPS for deployment so Web Crypto is available. No COOP, COEP, shared memory or npm install is required.

The template exposes a promise at `window.myaku`. An embedding page can instead import `bootMyakuWeb` from `./myaku_web.mjs` and call it with `{ manifestUrl, mount }`. Use `app.host.replay(tapeText)` with the original tape text to preserve 64-bit IDs. The creator drives rendering and input through `renderer`, `input` and optional `gpu`. Provide an RGBA8 `atlas` and a 48 kHz stereo `renderBlock(frames)` callback for custom sprites and sound. Call `app.audio.activate()` from a gesture, use `app.storage` for saves and `await app.close()` on teardown. The template boots a session. It does not synthesize a presenter or start a game loop.

See the [browser support matrix](browser-support-matrix.md) for measured coverage. The snapshot players in `apps/web` and `apps/web3d` and their shell exporters remain independent. The two Bloodshot export command spellings retain their existing behavior.
