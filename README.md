<p align="center">
  <img alt="Myaku (脈)" src="assets/logo.png" width="128" />
</p>

<h1 align="center">Myaku (脈)</h1>

<p align="center">
  <strong>Deterministic 2D &amp; 3D native game engine built for systems engineers and coding agents.</strong><br/>
  MIT · 0% royalties · Zero telemetry · 100% Pure <a href="https://github.com/anomalyco/blood">Blood</a> · Metal on Apple Silicon · 3-tool Code Mode MCP · bit-exact rollback
</p>

<p align="center">
  <a href="https://myaku.kevinmok.com">Live Showcase</a> ·
  <a href="docs/cheatsheet.md"><strong>Developer Cheatsheet</strong></a> ·
  <a href="#get-started">Get Started</a> ·
  <a href="https://github.com/kevmok/myaku/releases/tag/v0.3.6">Release v0.3.6</a> ·
  <a href="#code-mode-mcp">Code Mode MCP</a> ·
  <a href="docs/architecture.md">Architecture</a>
</p>

<p align="center">
  <img src="showcase/media/styles/cozy_isometric.png" width="49%" alt="Cozy Miniature Isometric rendered natively on Apple Metal in Myaku" />
  <img src="showcase/media/styles/pixel_platformer_2d.png" width="49%" alt="Moonlit Shrine 2D Pixel Platformer with GPU 2D Radiance Cascades GI" />
</p>
<p align="center">
  <img src="showcase/media/styles/cyberpunk_neon.png" width="49%" alt="Cyberpunk Neon 3D with wet clearcoat reflections and Karis bloom" />
  <img src="showcase/media/styles/topdown_rpg_2d.png" width="49%" alt="Lantern Crypt 2D Action RPG with moving JFA SDF torch shadows" />
</p>

---

## Studio release candidates

The [v0.3.7](docs/releases/v0.3.7.md) and [v0.3.8](docs/releases/v0.3.8.md) candidates add external project playback, motion and audio workbenches, secondary motion and opt-in authoring tools. For Studio on Linux or Windows, use the [v0.3.9](docs/releases/v0.3.9.md) candidate with the [desktop startup fixes](docs/proofs/v039-verification.md#desktop-startup).

The [v0.3.10 source candidate](docs/releases/v0.3.10.md) uses Blood `0.0.30`. Re-record 2D and 3D sandbox sessions and rebuild multiplayer peers together.

- Play the [hybrid duel](docs/hybrid-handoff.md) with `myaku hybrid --calm`. Step into range, catch the shield with one blade and strike with the other.
- [Record a CPU trace](docs/studio-history.md#export-a-chrome-or-perfetto-trace) for Perfetto with `myaku studio scenes/sandbox3d.json --trace-out cpu.json`.
- [Reproduce a dodge and a protected revision](docs/creator-trial.md) in an external game and check both versions offline.

## What shipped in `v0.3.6`

`v0.3.6` unifies **four complete milestones** into a single four-platform release on Blood `0.0.28` and pinned SDL `3.4.22`—keeping all seven `v0.3.3` starter kits bit-exact (`42/42` scenarios, `21/21` codecs), keeping the MCP contract frozen at **3 tools / 116 operations**, and keeping `myaku-player` strictly free of authoring/AI code:

- **Three-Desktop Distribution & Promotion Gate (macOS Universal, Linux AppImage + Steam Deck, Windows x64).** Universal macOS `arm64` + `x86_64` `.app`/`.dmg` with Rosetta parity (`1713912309513124162`) and inside-out signing/notarization support; deterministic Linux `x86_64` AppImage + Steam Deck `1280×800` depot (`156/156` UI audit views, suspend/resume seat preservation); Windows `x86_64` ZIP with PE32+/CRT/DXIL/Authenticode auditing and zero MSVC redistributable DLLs; and pure-Blood exact-byte promotion verification (`tools/promotion`).
- **First-Class Web Target (`Web 01–12`).** Pure v2 `wasm32` builds (`0` host imports) with native-parity headless Chrome replay (`240/240` ticks, `144/144` restored frames), verified `.mpak` fetch, pixel-exact WebGL2 2D fitted canvas & HiDPI input, zero-COOP AudioWorklet playback, OPFS/IndexedDB persistence, pure-Blood offline HLSL→WGSL shader cooking & WebGPU PBR/material passes, and deterministic host-independent `myaku export web` ([web guide](docs/web-target.md), [browser matrix](docs/browser-support-matrix.md)).
- **Authoritative Multiplayer & Optional Native GNS (`Net 01–08`).** Two-seat authoritative `MemoryNet` with 1,200 B chunking, independent snapshot-ack, and Tear regression shrinking; multi-seat lobby, disconnect grace, and adaptive jitter/lead control; secure dev UDP with NAT port-rebind recovery, join tokens, and zero silent GNS→UDP downgrade; optional direct Blood FFI `pkg/platform/gns_native` (zero C shim, verified against Valve `GameNetworkingSockets v1.4.1`); and installed two-process `myaku net host` / `myaku net join` with 5 s link-cut recovery ([multiplayer guide](docs/multiplayer.md)).
- **Core Studio Authoring Foundations (`Studio 01–05`).** Offline rig compatibility diagnostics (`myaku retarget --check-rig`), persistent target-bound `.mrt` retargeted clips (`--save-clip` / `--load-clip`), Studio Motion Workbench dual-take comparison (`Compare takes` for `.glb` + workspace `.mrt` with floor root paths and **Travel**/**Reach** readouts), motion quality audits (`myaku temporal --quality-audit` for foot slides, `0.85 m/s` ambiguous ground slides, and 24–120 Hz angular jumps), and protected VFX reimport with preview-bound `--accept` tokens and project-locked exact-byte `--undo` ([Studio authoring guide](docs/studio-authoring.md)).

```sh
# Check rig chains, save a target-bound retargeted clip, and audit motion quality
myaku retarget --source assets/models/character_walker.glb --target assets/models/hero_explorer.glb --clip Walk --save-clip walk.mrt
myaku temporal --quality-audit --model assets/models/hero_explorer.glb --clip Walk --root-speed 1.3
myaku temporal --quality-audit --model assets/models/hero_explorer.glb --all-clips --json
myaku temporal --quality-audit --clip-file walk.mrt --model assets/models/hero_explorer.glb --root-speed 1.3

# Preview, commit with acceptance token, and byte-exact undo a protected VFX reimport
myaku vfx reimport --preview --project DIR --from GENERATED --protect RECIPE/LAYER
myaku vfx reimport --commit  --project DIR --from GENERATED --protect RECIPE/LAYER --expected-revision REV --accept TOKEN
myaku vfx reimport --undo    --project DIR
```

## What shipped in `v0.3.5`

`v0.3.5` delivers the **3-OS Core Runtime & Creator Capabilities** milestone on Blood `0.0.28` and pinned SDL `3.4.22`, keeping all seven `v0.3.3` starter kits bit-exact (`42/42` scenarios, `21/21` codecs) and verifying **4,425 / 4,425** native release tests alongside live Windows 11 x64 + RTX 3060 Ti hardware checks.

- **3-OS Replay Parity (`D2`), Linux Vulkan SPIR-V & Windows D3D12/DXIL.** Headless `tools/replay_matrix` certifies exact bit-for-bit cross-OS replay parity across macOS `arm64` and Windows `x86_64` (`--include-external` digest `1713912309513124162`, default `6998611865872986725`) with a 3-OS GitHub Actions matrix. All 101 shader stages cook and validate across MSL, unshifted Vulkan SPIR-V, and Windows DXIL (`101/101` native SDL GPU D3D12 shader creations on RTX 3060 Ti), paired with swapchain safety, silent no-audio startup, and durable Windows NTFS save barriers (`FlushFileBuffers` + `MoveFileExW`).
- **Creator Materials, Pre-HUD Post-Processing, External `.gltf` & GPU Morph Targets.** Offline `tools/material_cook` compiles and reflects ABI 1 creator HLSL materials with zero post-prewarm PSO creations and rollback-safe handle liveness; opt-in pre-HUD creator post-processing (`PostColorSpace`, `render_scale`, `bypass_builtin_style`) preserves HUD pixels; `pkg/gltf` supports contained external `.gltf` resources and `COLOR_0` across disk and `.mpak`; GPU morph targets (`≤8` dense targets + 4-influence LBS) deform across lit, shadow, depth, and `128×72` ID passes with zero added shader stages while preserving static GLB compatibility.
- **Pixel-Perfect 2D, Z-Ordered `gameui`, Hitch-Resistant Audio & Fault Reports.** Integer-scaled `PixelCanvas2D` with letterbox click suppression and pixel-exact `anim2` UVs; interleaved clipped Z-ordered `gameui` compositing across 2D and 3D PBR (`0` occluded glyph pixels); dedicated zero-alloc Blood audio producer (`0` underruns across 10×100 ms render stalls) with epoch-fenced bank retirement; opt-in `≤600`-tick / `≤1 MiB` reproducible player fault reports bound to resolved assets and creator identity; and Blood `0.0.28` `pkg/mcp/{tasks,http,testing}` adoption with fair finished-task eviction.

## What shipped in `v0.3.4`

`v0.3.4` turns Myaku into a standalone **Creator Engine** on macOS Apple Silicon targeting Blood `0.0.28` and official pinned SDL `3.4.22`, while keeping all seven `v0.3.3` starter kits bit-exact (`42/42` scenarios, `21/21` codecs). See the [upgrade guide](docs/cheatsheet.md#upgrading-existing-v033-projects-to-v034) before migrating an existing `v0.3.3` game.

- **Pure Seeded Creator Protocol & Quiet Presenter Host.** Extracted `pkg/project` (`caps: []`), canonical `ProjectTickInputTape` (`schema_version: 2`, mouse/aim/wheel/32-slot bindings), and unified shipping `pkg/project_host` (`AudioStartPolicy.Quiet`, `RestoreAudioPolicy.{Rewind,Rollback}`) with strict shipping isolation (`pkg/content`, `pkg/inspector`, `pkg/draw_diag`, `pkg/audio_cook`, `tools/shipping_audit` baseline `0` findings).
- **Side-by-Side Immutable SDK, Shell-Free Installed Play & Pure-Blood Packager.** `install.sh` installs digest-verified SDKs under `~/.myaku/sdks/<ver>-<digest12>/`; projects pin their SDK in `myaku.toolchain.json` (`myaku sdk pin` / `myaku sdk fetch`), build/run headlessly or live without a Myaku checkout or shell scripts, and ship relocated `--strict-pak` bundles via `myaku package --verify`.
- **Responsive MCP Worker, Capability-Filtered Discovery & Opt-In Frame Capture.** Long-running `project.run`/`project.apply` operations execute off the tick loop with `DELETE`/`notifications/cancelled` cancellation, child reaping, mid-publication input-digest guards, single-source-of-truth capability filtering across all 5 hosts, and opt-in session-private Metal frame capture (`capture=true`).
- **Strict Target Shader Loading & Automated First Creator Proof.** Logical stage registry (`97` main / `84` shipping + `4` Studio stages) intersects backend support strictly with zero lab/Studio shaders in shipping packs; `tools/creator_proof --first-creator-proof` verifies 2D (`arcade_aim2d`) and 3D (`pingpong3d`) creator games across 18 installed CLI/MCP/relocated-player reports and 974 SHA-256 artifacts.

## What shipped in `v0.3.3`

`v0.3.3` builds on `v0.3.2` with AI-first end-to-end game authoring across **116 built-in Code Mode MCP operations** (23 namespaces), unified VFX Studio + `v0.3.2` HDR mesh effects, one executable game contract from MCP to standalone `--strict-pak` player, and declarative audio, UI and 2D authoring loops.

- **One Executable Game Contract & MCP Trust Hardening.** `myaku.project.{inspect,apply,run}` compiles, verifies, and safely rolls back custom Blood `src/main.blood` games (2D & 3D) with identical deterministic hashes across MCP `project.run`, `myaku play --headless`, and standalone `--strict-pak` `myaku-player` builds. Manifest-driven `.mpak` cooking bundles scenes, prefabs, fonts, textures, and audio banks with strict shipping-player isolation (`0` lab/MCP/Lua/Studio symbols).
- **VFX Studio × `v0.3.2` Unification & Stylized Water-Slash Pipeline.** Restores `v0.3.2` parametric shells (`flame.dark_crown`, `slash.blade_sweep`, `impact.ground_crack`), self-occlusion ordering (`vfx_order`), procedural + Baku (`ba`) flipbook baking (`WaterSplash`), animated-rig `AuditionTake` combos (`water_slash_combo`), live VFX overdraw inspection, and 32 recipes / 15 HDR looks / 4 rule sets verified under `MTL_DEBUG_LAYER=1` (`warm hot-reload p95 = 3.38 ms` in release).
- **P1 Sensory Authoring Loop (Audio, UI, 2D Parity & CLI→MCP Bridges).** Declarative JSON audio banks (`myaku.audio.*`) with WAV capture and adaptive music graphs, declarative `gameui` documents + layout/focus audit (`myaku.ui.*`), 2D scene editing & `Anim2Doc` sprite-sheet authoring (`myaku.scene2d.*`), and MCP bridges for `motion`, `ai`, `pcg`, `destruct`, and `assets.receipt`.
- **Gameplay Core & Game Feel Primitives.** Smooth 2D/3D traversal (mantle/vault/ledge/arc), Studio transaction & atomic save isolation, PIE checkpoint pinning, deterministic surface tables, and audio voice rotation.

## What shipped in `v0.3.2`

`v0.3.2` builds on `v0.3.1` with composable character authoring, drop-in third-party rig hardening, mesh-first HDR VFX primitives and a dedicated Studio VFX audition floor. See [docs/character-vfx-plan.md](docs/character-vfx-plan.md) for the complete architecture, metrics and verification commands.

- **Smooth Character Bodies & Rigs in Baku.** Reusable `recipes/baku/{rig_standard,body_kit,wardrobe_kit}.js` build seamless voxel-remeshed bodies (~5.4k tris, >95% multi-bone weighted, grounded soles) on a 27-bone canonical humanoid rig (23 `Exact` bones + 4 named sockets), verified by `assets/models/humanoid_base.glb` and 6-view deformation QA.
- **Sockets, `HumanoidMap` Gait & Hardened glTF Import.** First-class `pkg/motion/socket.blood` (`@budget(max_heap_allocs: 0)`), `HumanoidMap`-driven procedural gait with explicit diagnostics, automatic non-topological joint sorting with `JOINTS_0`/IBM remapping, animated ancestor composition, rigid bone-parented accessories, per-draw DQS→LBS fallback on animated scale, glTF morph `weights` channels, presentation-only `PoseStepper`, controller motion signals (`pkg/char`), and generic hold-to-charge / deflect-guard timing primitives (`pkg/motion/combat.blood`).
- **Live Studio Wiring & CLI.** `myaku-studio` connects `ProceduralGaitPreview`, `TimeOfDayControl` and socket prop previews directly to the Metal Model Workbench, adds a standalone `--mode vfx` Test Floor with hot-reload/scrubbing/slow-mo/bloom/backdrops, and exposes `myaku retarget` and `myaku temporal --model PATH.glb`.
- **Mesh-First HDR VFX.** Parametric `.Shell` crowns/cones/domes/decals, arbitrary `.Mesh` & ballistic `.MeshBurst` debris, zero-alloc easing curves, normal-axis scrolling vertex displacement, procedural (`wispy_fbm`, `voronoi_cracks`, `cellular_smoke`) & disk PNG/KTX2 masks, inline multi-stop HDR ramps (opaque pitch-black core + blazing HDR rim in one draw call), full 3D transforms, dual-socket blade trails and transient impact point lights.

## What shipped in `v0.3.1`

Build a playable game, edit it in Studio, and use the same input recording to check what changed. Myaku runs gameplay at fixed ticks in Blood `0.0.25`. The macOS bundle includes the tools and starter SDK.

- **Start with a game.** [Seven playable starters](docs/playable-kits.md) include editable rules, controls and a recorded route to victory. [Greybox a level](docs/greybox.md), rewind a jump in Studio, or [add a local mod](docs/local-plugins.md).
- **Tune movement.** [Jump forgiveness, impact feedback and camera rigs](docs/animation-and-feel.md) work alongside `pkg/anim2` sprite animation, 3D retargeting, layered motion and active ragdolls. Joint limits, stick input and nested focus have new regression checks.
- **Shape the world.** Try [13 interactive labs](docs/worlds.md) with fracture, debris, grapples, vehicles and procedural terrain. Ten rendering styles, weather, trails and slash effects share the renderer with the shipping player.
- **Play and verify.** [Lantern Crypt and Outpost](docs/playable-showcases.md) exercise co-op, dialogue, saves, spatial audio and accessible menus. Inspect AI decisions, test generated routes and replay network failures.
- **Author through MCP.** [Three tools](#code-mode-mcp) expose **116 built-in operations** across 2D/3D authoring, compiled project execution (`myaku.project.{apply,run}`), unified VFX Studio + `AuditionTake`, declarative audio (`myaku.audio.*`), declarative UI (`myaku.ui.*`), 2D parity (`myaku.scene2d.*`), QA playtest/feel, and CLI engine bridges (`motion`, `ai`, `pcg`, `destruct`, `assets.receipt`). Generate assets, tune parameters, verify deterministically, and pack into a manifest-verified `.mpak` for the standalone player.

See the [release roadmap](docs/roadmap.md) for the engineering details, stabilization work and cross-platform launch plan.

## Create a playable game

[Install the macOS bundle](#get-started) or [build the tools from source](docs/playable-kits.md#build-from-a-checkout). Then try Lantern Crypt.

```sh
myaku new lantern --template topdown2d
# For v0.3.4+ pinned projects on a fresh machine. Skip once cached.
if [ -f lantern/myaku.toolchain.json ]; then myaku sdk fetch lantern; fi
myaku play lantern --headless
myaku play lantern --headless --json
cd lantern
myaku studio
```

The installer keeps verified SDKs side by side under `~/.myaku/sdks/<version>-<digest12>/`. New games record the SDK in `myaku.toolchain.json` and dependencies in `package.lock`. With Blood `0.0.28` on `PATH`, one explicit fetch populates `BLOOD_PKG_CACHE` for headless play, live play, capture and packaging. You can then work offline without a Myaku checkout. Legacy vendored projects skip the SDK fetch step.

In Lantern Crypt, walk north and then east, pick up the lantern with **E**
and brave the embers. **Space** swings your sword and **Shift** dashes.
The recorded route wins after a death and respawn. Move the pickup in
Studio and replay the route to check your edit.

- [Choose a game and edit its rules](docs/playable-kits.md). Run `myaku new --list` for all seven.
- [Build and walk River Gate](docs/greybox.md) with Studio, the CLI or an agent.
- [Rewind a missed jump](docs/studio-history.md#compare-two-jumps) or [transform a 3D selection](docs/viewport-tools.md).
- [Check, keep and compare animation takes](docs/studio-authoring.md), and take in regenerated effects without losing your timing.
- [Make a local mod](docs/local-plugins.md) with a Studio slider and an agent operation.
- [Reproduce all six demo GIFs](docs/v0.3.1-replays.md) and check the seven reference hashes.

## Inspect a run

The simulation advances through `step(mut world, inputs_for_tick) -> events`. Gameplay emits typed events, and presentation consumes them. A checkpoint and the same inputs let you replay a failure and test a change.

- **Structural** checks inspect scene data, references and collision filters.
- **Observed** results include contacts, visibility from the 128×72 object-ID pass, foot slip, UI audits and perceptual image differences.
- **Causal** reports trace recorded impulses or compare a controlled change with the original run. Use `myaku.sim.sweep` to try alternatives from one checkpoint.

Code Mode runs Lua 5.1 in a sandbox. Dry runs and failed transactions roll back to the original state hash. The [player isolation check](tools/package_release.sh) scans dependencies, symbols and strings for lab, MCP, Lua, HTTP, Studio and inspector code.

## Play the showcases

Follow two knights through a verified dungeon in **Lantern Crypt**, walk from a rain-soaked pier into shelter in **Outpost**, or cut the link between two local UDP clients. The [play and verification guide](docs/playable-showcases.md) includes controls, recording commands and reproducible checks for saves, audio, accessibility and network recovery.

Run these commands from this checkout after installing the [build prerequisites](#prerequisites).

```sh
mkdir -p .myaku/bin
blood build --release apps/lab -o .myaku/bin/myaku
.myaku/bin/myaku crypt --seed 3 --route --tour --lag 120ms
.myaku/bin/myaku outpost --tour --preset captions
.myaku/bin/myaku net play --clients 2 --lag 120ms
```

To play a match between two processes or two machines, run `myaku net host` on one and `myaku net join` on the other. The [multiplayer guide](docs/multiplayer.md) covers tokens, reconnecting and what the reports prove.

Omit `--tour` to take control. Use `crypt --atlas` to browse seeds and watch the physical replay. The [developer cheatsheet](docs/cheatsheet.md) covers CLI commands, Lua examples and engine packages.

---

<a id="get-started"></a>

## Get Started (macOS Apple Silicon)

The portable bundle includes `myaku`, `myaku-studio`, `myaku-player`, SDL3, embedded Metal shaders, the starter SDK and **11 showcase scenes**. You can play and edit without a compiler. The smaller Claude Desktop extension bundles the MCP server and starter scenes.

### Option 1 — Claude Desktop (No Terminal)

1. Download [**`myaku-v0.3.5-macos-arm64.mcpb`**](https://github.com/kevmok/myaku/releases/download/v0.3.5/myaku-v0.3.5-macos-arm64.mcpb).
2. Open **Claude Desktop → Settings → Extensions** and drag in the `.mcpb` file (or double-click it).
3. Accept the default `~/MyakuGames` folder (Myaku seeds starter 2D &amp; 3D scenes automatically if empty).
4. Ask Claude: *"Load `scenes/sandbox3d.json`, spawn a crate stack flush on the floor, take a Metal shot, and check if it collapses."*

### Option 2 — Claude Code, Codex, OpenCode, or Terminal (1-Line Install)

The installer checks the archive’s SHA-256 digest and places the portable bundle in `~/.myaku`.

```sh
curl -fsSL https://github.com/kevmok/myaku/releases/download/v0.3.5/install.sh | sh
myaku doctor
```

Then connect your coding agent:

```sh
# Claude Code
claude mcp add myaku -- "$HOME/.myaku/bin/myaku" mcp --allow-writes

# Codex
codex mcp add myaku -- "$HOME/.myaku/bin/myaku" mcp --allow-writes

# Any other MCP client (prints ready-to-paste JSON or TOML)
myaku mcp --print-client-config cursor --allow-writes
myaku mcp --print-client-config vscode --allow-writes
```

### Option 3 — Cursor or VS Code (1-Click After Running `install.sh`)

Run the 1-line installer above once, then click to register Myaku in your editor:

- [**Install Myaku MCP in Cursor**](https://cursor.com/install-mcp?name=myaku&config=eyJjb21tYW5kIjoiL2Jpbi9zaCIsImFyZ3MiOlsiLWMiLCJleGVjIFwiJEhPTUUvLm15YWt1L2Jpbi9teWFrdVwiIG1jcCAtLXN0ZGlvIC0tYWxsb3ctd3JpdGVzIl19)
- [**Install Myaku MCP in VS Code**](https://vscode.dev/redirect?url=vscode%3Amcp%2Finstall%3F%257B%2522name%2522%3A%2522myaku%2522%2C%2522type%2522%3A%2522stdio%2522%2C%2522command%2522%3A%2522%2Fbin%2Fsh%22%2C%2522args%2522%3A%255B%2522-c%2522%2C%2522exec%2520%255C%2522%2524HOME%252F.myaku%252Fbin%252Fmyaku%255C%2522%2520mcp%2520--stdio%2520--allow-writes%2522%255D%257D)

### Watch Live Edits in a Native Apple Metal Window

Open a live interactive window while your agent edits the world over hardened loopback HTTP (`127.0.0.1`, per-session 256-bit Bearer token, strict `Origin` rejection), or open Myaku Studio directly:

```sh
myaku dev ~/.myaku/starter --mcp-http --allow-writes
myaku-studio --scene ~/.myaku/starter/scenes/cozy_iso3d.json
```

---

<a id="code-mode-mcp"></a>

## Code Mode MCP with three tools and 116 built-in operations

The three tools also expose enabled local extensions under `myaku.ext.<id>.*`.

| Tool | Purpose |
|---|---|
| `search` | Find `myaku.*` operations by keyword, synonym, or namespace (`scene`, `scene2d`, `level`, `gameplay`, `sim`, `physics`, `nav`, `observe`, `render`, `procgen`, `vfx`, `audio`, `ui`, `assets`, `net`, `studio`, `qa.playtest`, `qa.feel`, `project`, `motion`, `ai`, `pcg`, `destruct`, `ext`). |
| `describe` | Read exact parameter types, concrete return shapes, error recovery hints, and Lua 5.1 examples before running code. |
| `execute` | Run sandboxed Lua 5.1 inside a bit-exact rollback transaction (dry-run by default), or transactionally verify &amp; reload a compiled Blood module (`language: "blood"`). |

### AI-First Authoring &amp; Verification Loops (`116` Built-In Ops)

- **One Executable Game (`myaku.project.{apply,run}`):** Apply validated project edits with atomic rollback and run compiled custom 2D/3D games headlessly with identical state hashes across MCP `project.run`, `myaku play --headless`, and `--strict-pak` shipped `myaku-player`.
- **Unified VFX Studio &amp; `AuditionTake` (`myaku.vfx.*`, `myaku.studio.vfx`):** 15 VFX ops (`recipes`, `describe`, `validate`, `play`, `remove`, `preview`, `scrub`, `emit`, `patch`, `inspect`, `audit`, `sweep`, `contact_sheet`, `compare_ab`, `save`) sharing unified shader ABI + Fresnel cel-rim, `vfx_order`, procedural masks/LUTs, and 1-render orthographic Metal contact sheets (`myaku vfx fmt|check|audit`).
- **Declarative Audio (`myaku.audio.*`):** Inspect cues (`audio.cues`), emit validated `AudioBankDoc` JSON (`audio.emit`), bounce 48 kHz stereo PCM WAVs (`audio.render_wav`), and audit LUFS / true peak / clicks / DC offset / beat sync (`audio.audit`, or `myaku audio cues|render-wav|audit`).
- **Declarative UI (`myaku.ui.*`):** Emit validated `UiDocument` JSON (`ui.emit`), rasterize scaled locale previews (`ui.preview`), and audit contrast, focus order, Steam Deck targets, and pseudo-localization across scales (`ui.audit_doc`, or `myaku ui preview|example|audit --doc|--preset`).
- **2D Authoring Parity (`myaku.scene2d.*` &amp; 2D `scene.{spawn,place_on}`):** Full 2D entity spawn/place-on (`scene2d.spawn`, `scene2d.place_on`, plus 2D fallback on `scene.{spawn,place_on}`), Dual-Grid &amp; Tiled `.tmj` editing (`scene2d.tilemap_edit`), trigger-to-door links (`scene2d.trigger_link`), 2D Radiance Cascades light docs (`scene2d.light_edit`), and compiled `Anim2Doc` validation (`scene2d.anim2_doc`).
- **Engine Bridges &amp; Provenance (`motion`, `ai`, `pcg`, `destruct`, `assets.receipt`):** Skeletal retargeting &amp; foot-slip audits (`motion.{retarget,temporal}`), Lantern Crypt counterfactual AI explanations (`ai.{why,audit}`), dungeon softlock/clearance verification (`pcg.verify`), watertight fracture baking (`destruct.{bake,watertight}`), and deterministic BLAKE3 provenance receipts (`assets.receipt`, or `myaku receipt create|verify`).

See [Stylized procedural scenes](docs/stylized-procgen.md) for a Lua sweep, a Metal contact sheet, and a shipping player build from the same scene.

### Example: Zero-Coordinate Spawn &amp; Speculative A/B Sweep in One Turn

```lua
myaku.scene.load("scenes/sandbox3d.json")
myaku.scene.spawn({ id = "crate_top", prefab = "crate_oak", place_on = "crate_baku_1" })
local base = myaku.sim.checkpoint()

local best = myaku.sim.sweep({
  candidates = { 0.2, 0.4, 0.6, 0.8 },
  each = function(friction)
    myaku.sim.restore(base)
    myaku.scene.patch("crate_baku_1", { friction = friction })
    myaku.sim.step(240)
    return myaku.physics.why_collapse({ baseline = base, slop = 0.02 })
  end,
  valid = function(r) return not r.found_anomaly end,
  pick = "first",
  apply = true,
})

return best.found and { stable_friction = best.candidate } or { failed_trials = #best.trials }
```

All media calls (`myaku.render.shot`, `contact_sheet`, `compare_lighting`, `record_clip`) return compact metrics plus a `myaku://artifacts/...` `ResourceLink` by default so image bytes never flood agent context.

---

## Interactive lab worlds

Open [the guide to all 13 lab worlds](docs/worlds.md) for controls, repeatable Metal captures and a checkpoint example. In Foxfire Crossing you can run across a bridge, break a support, watch the deck fall into the waves and carve the shoreline. Switch styles with **Q / E** and weather with **F**.

Run from the repository root or the installed starter directory so the lab can load the scenes and VFX presets.

```sh
cd ~/.myaku/starter
myaku worlds crossing --style anime-cel
```

For engine integration, see [destruction and fracture packs](pkg/destruct/README.md), [modular VFX](docs/vfx.md) and [editable terrain](pkg/procgen/SCULPT.md).

## 11 Built-In Native Worlds (2D + 3D)

All 11 worlds ship inside the portable starter pack and render natively on Apple Metal at 1080p60 with synced procedural audio. Watch them live on the [**Showcase Site**](https://myaku.kevinmok.com).

Watch [The Gate Test](showcase/media/features/15_the_gate_test.mp4) and its rainy bridge rematch, [Lantern Crossing](showcase/media/features/16_lantern_crossing.mp4). The [six-second shrine duel](showcase/media/features/14_shrine_duel.mp4) loops the three original exchanges. The [motion showcase guide](docs/showcase-motion.md) explains how to render the films and compare the baked and procedural climbs.

| World | Mode | Key Rendering &amp; Simulation Tech |
|---|---|---|
| **Cozy Miniature Isometric** | Orthographic 3D | Afternoon HDR sun, PCSS shadows, 6 lanterns, lilypad pond, Filmic tone map |
| **Moonlit Shrine Platformer** | 2D Pixel (6×) | Crisp 320×180 pixel art + live GPU **2D Radiance Cascades GI**, coyote/wall-kick physics |
| **Stylized Sky-Shrine** | Stylized 3D | Depth-and-normal ink outlines layered over PBR stone and atmospheric mist |
| **Lantern Crypt RPG** | 2D Top-Down (6×) | Moving torchlight casting **JFA SDF shadows** around pillars + deterministic A* patrols |
| **Dark Dungeon** | Isometric ARPG | 5 point lamps, PCSS shadows, XeGTAO stone joints, low floor fog |
| **Cyberpunk Neon** | 3D Nocturnal | Wet clearcoat asphalt reflections, Karis bloom, AgX tone map, rain &amp; steam |
| **Arcane Library 2D** | 2D Pixel GI (6×) | Swaying lanterns and emissive crystals driving real-time 2D GI + display-res bloom |
| **Coastal Outpost** | 3D Outdoor | Golden-hour HDR sky, 4-wave Gerstner/Beer-Lambert water, Mikkelsen hex-tiling, shoreline foam |
| **Desert Canyon** | 3D Biome Swap | Exact same outpost transformed to red rock purely through declarative scene data |
| **Physics Diorama** | 3D Physics | Continuous collision detection (CCD) marble strike + stacked oak + XPBD cloth |
| **Neon Arcade 2D** | 2D HDR Arcade | High-contrast emissive vector primitives, deterministic hitstop, curl-noise GPU sparks |

---

## Build From Source (Custom Blood Gameplay Modules &amp; Contributors)

Prebuilt macOS arm64 users do **not** need Blood unless they want to compile custom `.blood` gameplay modules or contribute to the engine itself.

### Prerequisites

- [**Blood `0.0.30`**](https://github.com/anomalyco/blood/releases/tag/v0.0.30) (`blood --version`)
- **SDL 3.4.22** from the verified release archive below (`python3` is required by `tools/sdl3_pin.sh`; Linux builds also need `cmake`, `ninja-build`, `pkg-config`, `binutils` (`readelf`), and X11/Wayland/audio/Vulkan development headers: `libasound2-dev libdbus-1-dev libudev-dev libx11-dev libxext-dev libxrandr-dev libxi-dev libxfixes-dev libxcursor-dev libxss-dev libxtst-dev libwayland-dev libxkbcommon-dev libvulkan-dev`)
- **Clang** on non-Windows ARM64 requires Apple Clang 17+ or upstream Clang 18+. Other targets require Clang 16+.

On macOS, checkout binaries load the verified library from the cache. Set `MYAKU_SDL3_CACHE` to an external directory before setup to override its location. Play and packaging scripts never silently download SDL3—run `tools/sdl3_pin.sh --fetch` once to populate and verify the cache, then `eval "$(tools/sdl3_pin.sh --env)"` per shell. The packaging scripts copy the library beside each executable and remove the cache path from its load commands. Use `--backend-version` on the CLI, Studio, or a player to check the loaded version.

### Build, Test &amp; Verify

```sh
git clone https://github.com/kevmok/myaku.git
cd myaku

# First-time setup: download and SHA-256 verify SDL 3.4.22 into ~/.cache/myaku.
tools/sdl3_pin.sh --fetch

# Run once per shell (offline once cached).
native_env=$(tools/sdl3_pin.sh --env) && eval "$native_env"
blood run --frozen apps/player -- --backend-version  # 3004022

# Type-check and lint (0 errors, 0 lint findings)
blood check && blood lint

# Run Apple Metal and native tests, then the std.Tape cases that require the VM
MTL_DEBUG_LAYER=1 blood test --engine native --skip-tag fuzz
blood test pkg/codemode pkg/myaku_mcp
bash tools/audit_determinism.sh

# Build standalone lab/MCP binary & check environment health
mkdir -p .myaku/bin
blood build --release apps/lab -o .myaku/bin/myaku
blood build --release apps/player -o .myaku/bin/myaku-player
.myaku/bin/myaku doctor

# Build & launch Myaku Studio (live 3D Scene + Model Workbench over SDL3 Metal + gameui)
blood build --release apps/studio -o .myaku/bin/myaku-studio
.myaku/bin/myaku-studio --scene scenes/cozy_iso3d.json

# Verify shipping player isolation (zero MCP/Lua/HTTP/lab symbols + foreign-CWD auto-.mpak)
tools/package_release.sh --verify

# Build & verify portable macOS tarball + .mcpb bundle + install.sh + SHA256SUMS.txt
tools/package_dist.sh --verify
```

### Export to the Browser (2D &amp; 3D WebAssembly)

For a creator project with a [web package and v2 session bindings](docs/web-target.md), run `myaku export web ./game --out ./site --fetch --verify`. Declare engine packages such as `phys2`, `phys3` and `world` by name. Myaku uses its bundled web SDK. Omit `--fetch` once the required Blood packages are cached.

`tools/export_web.sh` (2D, `phys2`, ~232 KB gzipped) and `tools/export_web3d.sh` (3D, `phys3`, ~534 KB gzipped) compile Myaku's real Pure-Blood simulation packages to zero-import `wasm32-unknown-unknown` (`brew install lld`) and bundle them with zero-dependency browser players.

```sh
tools/export_web.sh                                                    # three 2D arcade games -> dist/web-export
tools/export_web.sh --scene scenes/neon2d.json --out /tmp/neon         # one Scene2D
tools/export_web3d.sh                                                  # three 3D WebGL2 demos -> dist/web3d-export
tools/export_web3d.sh --scene scenes/sandbox3d.json --out /tmp/box3d   # one Scene3D
```

---

## Honest Non-Goals

- **Editor scope.** Studio focuses on scenes, models, levels, replay and inspection. It has no asset store or general-purpose visual scripting suite.
- **Production scale.** Myaku targets indie 2D and 3D games. AAA open-world streaming and console certification are outside the current scope.
- **API stability.** Pre-1.0 Blood APIs can change between releases. Check the release notes before upgrading a custom game.
- **Native platforms.** The `v0.3.5` prebuilt release bundle targets macOS on Apple Silicon with Metal, alongside Linux Vulkan SPIR-V dev packaging (`tools/linux/`) and Windows x64 D3D12/DXIL runtime & tooling (`tools/windows/`). The browser demos use WebAssembly. Signed universal macOS, Linux, Steam Deck and Windows public distribution is planned for `v0.3.6`.
- **Toolchain.** Blood is a young language. Compiling custom engine or gameplay code requires Blood `0.0.30`. The prebuilt tools can run declarative scenes and sandboxed Lua without the compiler.

---

## Architecture &amp; Docs

- [**Animation, game feel and gameplay cameras**](docs/animation-and-feel.md) — v0.3.1 controls, recording commands and Blood integration guides
- [**`docs/cheatsheet.md`**](docs/cheatsheet.md) — CLI, MCP, and `pkg/` developer reference
- [Playable kits](docs/playable-kits.md), [gameplay primitives](docs/gameplay.md), [action maps](docs/action-map.md), and [prefab variants](docs/prefab-variants.md)
- [Playable showcases](docs/playable-showcases.md) — Lantern Crypt, Outpost, network play and QA
- [`docs/architecture.md`](docs/architecture.md) — Engine architecture, subsystems, and invariant blueprint
- [`skills/myaku-game/SKILL.md`](skills/myaku-game/SKILL.md) — Agent skill guide for Code Mode MCP &amp; CLI workflows
- [`AGENTS.md`](AGENTS.md) — Engineering constraints and invariants
- [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) — Attribution for vendored MIT/Apache/SIL-OFL libraries and offline recipes

## License

Myaku is licensed under the [**MIT License**](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for third-party attributions.
