# Web exports in Myaku

Use the installed Myaku CLI with Blood 0.0.30 and `wasm-ld` on `PATH`. The project can live anywhere. Choose a fresh output name in an existing directory.

```sh
myaku export web ./game --out ./site --fetch --verify --json
myaku export web ./game --out ./site-3d --tier web3d \
  --material tools/material_cook/tint.frag.hlsl \
  --material-desc tools/material_cook/tint.json --verify
myaku export web --verify ./site
myaku export web --help
```

## Prepare the creator package

Keep `game.json`, the shipping asset graph and the declared entry module in the project root layout. Put the pure simulation and browser ABI in `web/package.blood` and its sibling sources. Without this package, the exporter uses the root `package.blood`. A desktop presenter that imports `project_host` or `project_cli` needs a separate web package.

Declare engine dependencies by package name. Myaku supplies them from the web SDK, so creators can skip cloning the engine and setting up a shared Blood workspace. For example, a 3D project can use this `web/package.blood` alongside its own simulation and session code.

```blood
Package {
    name: "town_web"
    caps: []
    deps: [
        Dep { name: "core" }
        Dep { name: "project" }
        Dep { name: "assets" }
        Dep { name: "web_host", allow_ffi: true }
        Dep { name: "phys3" }
        Dep { name: "world" }
        Dep { name: "surface" }
        Dep { name: "myaku_cam" }
        Dep { name: "math", source: .Blood }
    ]
    ffi: Ffi { symbols: ["myaku_web_v2_*"] }
}
```

Declare only the packages your code imports. For 2D games the SDK includes `phys2`, `tilemap` and `myaku_anim2`. Existing `.Path` entries for supported engine packages also resolve by name. Myaku rewrites their paths in a private workspace and leaves the original manifests untouched.

Exports use the local package cache by default. On a new machine, add `--fetch` once to download the required Blood packages at the SDK's locked versions. Subsequent exports can run offline. The exporter checks matching pins in the project's `package.lock` and `web/package.lock`, including transitive dependencies. Unrelated desktop packages stay out of the web build.

The cdylib root owns the exported session functions. Bind them to your game, tape and asset IDs. See the [v2 session implementation](../pkg/web_host/v2_wasm_abi.blood) and the [external creator fixture](../web/test_export_web_chrome.mjs) for a complete binding to Arcade Aim's simulation.

| CLI tier | Declaration | Payload and requirements |
| --- | --- | --- |
| `pure-sim` | `PureSimWasm` | v2 replay and pack access with no graphics requirement |
| `web2d` | `Web2D` | Adds a WebGL2 canvas, fitted sprite and HUD renderer, and browser input |
| `web3d` | `Web3D` | Adds WebGPU and offline WGSL packs alongside the 2D APIs |
| Rejected | `UnsupportedNative` | Native packages, host capabilities, unresolved dependencies and unsupported FFI stop the build with a `[Structural]` diagnostic |

The default is `web3d` for `dimension: "3d"` and `web2d` otherwise. An explicit tier selects the browser services without changing the game's simulation dimension.

* `--sdk DIR` selects a web SDK or engine checkout with `pkg/web_host` and `package.lock`. By default the CLI looks for the installed `share/myaku/web_sdk`, then checks `MYAKU_SDK_DIR` and a detected checkout. A desktop-only SDK may lack `web_host`.
* `--web-runtime DIR` selects the directory containing the HTML template and browser modules. The default search checks the installation's `share/myaku/web`, then the SDK or checkout's `web/`.
* `--asset-allow PATH` requires an exact sorted list of shipping paths, one per line, including the cooked assets manifest. See [assets.allow](../tests/creator/arcade_aim2d/assets.allow).
* Web3D uses the pre-cooked audited shipping WGSL in `share/myaku/web_shaders` (for installed builds) or builds `tools/material_cook` from the checkout. Supply `--wgsl-dir DIR` to reuse a cooked shipping index and three packs; the CLI validates every shipping and creator pack directly via `web_host.verify_web_wgsl_pack_json`. Pass `--material` and `--material-desc` together to add an ABI 1 Pbr3D creator fragment (custom material cooking requires a checkout or neighboring `material_cook` executable).
* After `bootMyakuWeb()` resolves, a 2D creator can decode packed sprite textures via `app.host.readAssetBytes(assetId)` and upload them directly with `app.renderer.setAtlas({ width, height, rgba })` without booting twice.

## Publish and verify

The CLI copies sources into a private workspace, rewrites engine paths, strips test dependencies and checks the frozen resolver graph with `web_host.guard_web`. It validates the WASM header, zero imports and nonempty exports. The packer checks WAVs, normalizes text to LF, updates JSON asset receipts, sorts POSIX paths and verifies the archive and each receipt.

Line endings change only in files with these extensions, in any letter case: `.json`, `.gltf`, `.txt`, `.csv`, `.md`, `.cfg`, `.ini` and `.toml`. Every other packed file keeps its exact bytes, including text formats such as `.glsl`, `.hlsl`, `.xml` and `.svg`. If you need one of those to pack identically from Windows and Unix checkouts, fix its line endings in Git.

The exporter publishes by renaming a private sibling directory. It refuses existing output paths and symlinks. All tiers include `index.html`, `export_manifest.json`, `game.wasm`, `assets.mpak`, `host.mjs`, `myaku_web.mjs`, `audio_web.mjs`, `audio_worklet.js` and `storage_web.mjs`. Graphics tiers add `canvas2d.mjs` and `input2d.mjs`. Web3D adds `renderer3d_webgpu.mjs`, `shaders/wgsl_manifest.json` and the `pbr3d.vert`, `pbr3d.frag`, `depth.vert` and optional `creator.frag` files ending in `.wgsl.pack.json`.

`--json` prints the schema 1 manifest. Its `files` array covers every other file in ascending path order. `bundle_sha256` hashes the UTF-8 compact JSON array with keys `bytes`, `path`, `sha256` in that order and no trailing newline. The manifest itself ends with one LF. Save the expected digest separately when distributing a build.

`--verify` after export reopens the published tree. `myaku export web --verify OUT_DIR` repeats that check read-only without a project or compiler. It rejects missing or extra files, checks every size and SHA-256, reopens WASM and the archive, and reconstructs the canonical manifest using the packed game metadata. These checks detect corruption. They do not authenticate the publisher.

## Write a web creator material

`--material` accepts a small HLSL subset that the cooker turns into WGSL. It is much narrower than the desktop material path. A fragment that cooks for desktop can still be refused here, and the build stops before any output appears.

The body is one return statement:

```hlsl
Texture2D<float4> detail_tex : register(t0, space2);
SamplerState detail_sampler : register(s0, space2);
cbuffer CreatorParams : register(b0, space3) { float4 tint_color : packoffset(c0); };
float4 fs_main(Varyings v) : SV_Target0 {
    return detail_tex.Sample(detail_sampler, v.uv) * v.tint * tint_color;
}
```

```text
expression = term { ("+" | "-") term }
term       = operand { "*" operand }
operand    = "v.tint" | TEXTURE ".Sample(" ITS_SAMPLER ", v.uv)" | PARAMETER
```

`*` binds tighter than `+` and `-`. Nothing else is an expression. That excludes number literals, swizzles, parentheses, unary minus, division, function calls, local variables and every varying except `v.tint` and `v.uv`. Both `* 0.5` and `v.world_normal.z` are errors. Pass a constant as a parameter instead.

| Part | Limit |
| --- | --- |
| Descriptor | `abi_version` 1, profile `Pbr3D`, `parameter_slot` 0, one uniform buffer |
| Textures | 0 to 4, `Texture2D<float4>` in `space2`, slots numbered from 0 without gaps, one sampler each |
| Parameters | At least 1, each `float` or `float4`, each in its own 16-byte register in ascending order, 112 bytes in total, finite defaults |
| Names | Every texture, sampler and parameter must be used. HLSL and WGSL reserved words are refused. |
| Source | 65,536 bytes, ASCII tokens, `//` comments only, no preprocessor, no backslash, NUL or `__` |
| Input struct | The exact rigid `Varyings` declaration from [tint.frag.hlsl](../tools/material_cook/tint.frag.hlsl) |

An expression made only of `float` parameters fills all four output channels with the result.

## Run in a browser

Serve the entire output through a static server with JavaScript MIME types for `.mjs` and `.js`. Use loopback HTTP for development and HTTPS for deployment so Web Crypto is available. No COOP, COEP, shared memory or npm install is required.

The template exposes a promise at `window.myaku`. An embedding page can instead import `bootMyakuWeb` from `./myaku_web.mjs`:

```js
import { bootMyakuWeb } from './site/myaku_web.mjs'
const app = await bootMyakuWeb({ mount: document.querySelector('#game'), manifestUrl: './site/export_manifest.json' })
```

`mount` is a container or a canvas. Pass `atlas` for an RGBA8 sprite atlas and `renderBlock(frames)` for 48 kHz stereo sound. Await `app.close()` on teardown. It releases the session, GPU, audio, listeners and every canvas that boot created. The template boots a session. It does not start a game loop.

| Field | Contents |
| --- | --- |
| `host` | The WASM session, described below |
| `canvas` | The visible canvas. Absent for `pure-sim`. |
| `renderer` | WebGL2 sprites and HUD. In `web3d` it is a transparent overlay above `canvas`, or `null` when `mount` is itself a canvas. |
| `gpu` | The WebGPU renderer, `web3d` only |
| `input` | `poll()` once per tick for keys, pointer, wheel and gamepads |
| `audio` | Call `activate()` from a gesture. After a failed activation the next gesture tries again. |
| `storage` | `save`, `load`, `list` and `delete` for byte-exact slots |

The canvas keeps its CSS size at every device pixel ratio. When a page does not style the canvas, boot pins the size it already had, so a larger backing store cannot stretch the page.

Held Space and arrow keys do not scroll the page while the game has focus. Browser shortcuts with Control, Alt or Command still work, and so does typing in another control. Releasing Command releases every held game key, because macOS never reports those key releases. A wheel notch of 120 pixels reads as `1.0`. Line and page deltas pass through unchanged.

### What boot verifies

Boot requests each file in the manifest once with `cache: 'no-store'`, checks its size and SHA-256, and keeps those bytes. The WASM, archive, shaders, modules and audio worklet all run from the kept bytes through blob URLs. A stale HTTP cache or a second, different response cannot change what runs. `app.close()` revokes the URLs.

Boot also rejects a manifest when any of these fail:

* It has exactly the schema 1 fields, and `engine_version` equals the version the runtime was built for.
* `tier` decides the exact file list, entry names, WGSL index and creator material.
* `files` is sorted, unique and nonempty, and hashes to `bundle_sha256`. The WASM and archive digests agree with their rows.
* `project_name`, `project_version` and `dimension` equal the packed `game.json`. `dimension` is `2d`, `3d`, or empty when `game.json` omits it.

The page and its first copy of `myaku_web.mjs` load before anything can check them, so they are the root of trust. In the stock template those two files are requested twice, once by the browser and once for verification. These checks catch corruption, partial deploys and stale caches. They do not authenticate the publisher.

A page with a content security policy needs `blob:` and `'wasm-unsafe-eval'` in `script-src`. [Structural] No test covers a policy.

### Replay a tape or play live

`app.host.replay(tapeText)` runs a v2 tape twice, once forward and once from its checkpoint, and throws if the two differ. Pass the original text to preserve 64-bit IDs. An absent or `null` `checkpoint_tick` means the middle tick.

Live play uses four more exports. Packages that bind the current [v2 session implementation](../pkg/web_host/v2_wasm_abi.blood) have them:

| WASM export | Host method |
| --- | --- |
| `myaku_web_v2_start_live(handle, seed) -> i32` | `startLive(seed)` starts again from tick 0. Use a `BigInt` or decimal string above 2^53. |
| `myaku_web_v2_step_live(handle, bytes) -> u64` | `stepLive(input)` advances one tick and returns `{ hash, events }` |
| `myaku_web_v2_state_json(handle, out) -> u32` | `readStateJson()` returns the state for drawing. Integers above 2^53 lose precision. |
| `myaku_web_v2_read_asset(handle, asset_id, out) -> u32` | `readAssetBytes(id)` returns a copy of one packed file |

Check `host.hasLiveApi()` first. On an older package the four methods throw `LiveApiUnavailableError`, and replay still works. `stepLive` takes the `run.input` shape from a tape. The session stamps `tick` and fills in an omitted `action_map_hash`, so a presenter sends only `sequence` and what changed. A rejected input throws and leaves the session on the same tick. `save()` and `restore()` also work during live play. Get an asset ID from its shipping path with `assetIdFromPath(path)` in `host.mjs`.

```js
let sequence = 0
app.host.startLive(8731)
setInterval(() => {
  const { moveX, moveY } = app.input.poll()
  const { events } = app.host.stepLive({ sequence: ++sequence, move_x: moveX, move_y: moveY })
  draw(app.host.readStateJson(), events)
}, 1000 / 60)
```

### Present a 3D scene

`gpu.present()` draws to a canvas. `gpu.render()` takes the same scene and returns 256 × 160 color and depth for tests.

```js
await app.gpu.present({
  canvas: app.canvas,
  scene: { background: [0, 0, 0, 1], meshes: [{ vertices, indices, transform, color: [0.8, 0.1, 0.1], metallic: 0, roughness: 0.5 }] },
  camera: { view, projection },
  lights: { sun: { direction: [0, 0.6, 0.8], color: [1, 1, 1], intensity: 3 }, hemisphere: { sky, ground } },
})
```

* `vertices` is a `Float32Array` with 12 floats per vertex: position, normal, UV and tangent. `indices` is an optional `Uint16Array` or `Uint32Array`.
* Matrices are 16 column-major numbers. Projection depth runs from 0 to 1.
* `direction` points toward the sun.
* `material: 'creator'` selects the cooked creator fragment. Set its values with `parameters: { tint_color: [r, g, b, a] }`.
* An omitted scene, camera or light falls back to the built-in reference scene.

Calls run one at a time in order, and each uses the arguments it had when called. An invalid call rejects without affecting the next. `gpu.deviceLost` resolves when the browser drops the device. Boot again to recover. Present again after the canvas changes size, because resizing clears it.

The renderer covers opaque rigid meshes with one sun and one hemisphere light. It has no shadows, skinning, transparency or PBR texture maps, and it copies all geometry every frame. Creator textures are a single RGBA texel each, set through `textures`. The shipping PBR shader assumes the viewer is along +Z, so highlights and environment reflections are correct only for a camera that looks down -Z. Diffuse light and depth are correct for any camera.

### Where saves live

Storage uses OPFS when the browser can write to it and IndexedDB otherwise. A browser that exposes OPFS without `createWritable` uses IndexedDB. The choice is fixed per page load, and a full disk never moves saves to the other store. A temporary failure while choosing throws `StorageUnavailable` and is retried on the next call. Leftover temporary files from an interrupted save are removed when no other tab is saving.

Saves do not migrate. If a browser update adds `createWritable`, existing IndexedDB saves stay where they are and the game no longer sees them.

See the [browser support matrix](browser-support-matrix.md) for measured coverage. The snapshot players in `apps/web` and `apps/web3d` and their shell exporters remain independent. The two Bloodshot export command spellings retain their existing behavior.
