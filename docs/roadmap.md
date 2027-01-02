# Myaku (脈) engineering roadmap

| Release | Scope |
| --- | --- |
| `v0.3.1` | Shipped together on macOS Apple Silicon. Engine fixes, gameplay, animation, Studio, rendering, audio, networking and player parity share one release. |
| `v0.3.2` | Smooth Baku character bodies & rigs, first-class bone sockets, `HumanoidMap` gait wiring, hardened drop-in glTF import, controller motion signals, charge/guard timing primitives, mesh-first HDR VFX and standalone Studio VFX Test Floor. |
| `v0.3.3` | AI-first end-to-end game authoring (116 Code Mode MCP ops across 23 namespaces), One Executable Game contract (`myaku.project.{apply,run}` + `--strict-pak` player), unified VFX Studio × `v0.3.2` HDR shells/flipbooks/`AuditionTake`, declarative audio/UI/2D authoring, and gameplay-core + game-feel primitives. |
| `v0.3.4` | **Creator Engine (macOS, Blood `0.0.28`):** Blood `0.0.26 → 0.0.28`, release/MCP/project safety, pure Option B creator contract & full input, shipping-only player isolation, pinned SDL `3.4.22` & safe Metal upload cleanup, creator-controlled live host, independently installable pinned SDK, installed shell-free play, responsive MCP, creator-frame capture, strict target shaders, and external creator packaging + First Creator Proof (internal Waves 0–9). |
| `v0.3.5` | **3-OS Core Runtime & Creator Capabilities:** Cross-OS deterministic replay certification, Linux/Vulkan & Windows/D3D12 players (evaluating Blood `0.0.27+` `Ffi.archives` for pinned multi-OS SDL3) + durable Windows saves, offline creator HLSL materials & post passes, user `.gltf` with external resources, GPU morph targets, pixel-perfect 2D presenter, Z-ordered `gameui`, hitch-resistant Blood audio, Blood `0.0.28` `pkg/mcp/{tasks,http,testing}` upgrades, and reproducible player fault reports (internal Waves 10–21). |
| `v0.3.6` | **Four-Platform Launch, Web Target, Multiplayer & Core Studio Authoring:** Unified release combining Three-Desktop distribution (Universal macOS `.app`/`.dmg`, Linux AppImage + Steam Deck depot, Windows x64 ZIP, exact-byte promotion), First-Class Web Target (`Web 01–12`: pure v2 WASM, Chrome parity, WebGL2 2D, zero-COOP audio, HLSL→WGSL WebGPU 3D, OPFS/IDB, `myaku export web`), Authoritative Multiplayer & Optional Native GNS (`Net 01–08`: `MemoryNet`, chunking/Tear, lobby/grace, secure dev UDP, direct FFI GNS, `myaku net host/join`), and [Core Studio Authoring](studio-authoring.md) (`Studio 01–05`: rig diagnostics, `.mrt` clips, dual-take comparison, motion quality audits, protected VFX reimport). |
| `v0.3.7` | **Expressive Animation, Live Action Studio & Audio Workbench:** Procedural expression envelopes (`lift`/`beat`/`spring`) over GPU morphs & bones (`Motion 01`), Studio live external-project runner (`Studio 18`), skinned mesh deformation QA (`Observe 01`), Blood gesture scheduling (`Studio 09`) + live animation state/blend inspector, synchronized Animation+Audio+VFX action preview (`Studio 10`), Audio Workbench (`Studio 11`) + Doppler/binaural acoustics, and Studio viewport spatial review pins + semantic `compare` (`Studio 17`: `gameplay_equal` vs. `visual`). |
| `v0.3.8` | **Procedural Creatures, Secondary Motion & Optional Authoring Bridges:** Live XPBD secondary motion authoring (`Studio 14`), optional local tool connections & Baku rig round trip (`Studio 06–07`), optional Ajian / remote GPU worker / Kimodo CUDA motion generation (`Studio 08`, `Studio 12–13`), and Studio’s pure-Blood SDF auto-rig and auto-skinner using `pkg/procgen` surfaces and `MultiGait` (`Procgen 01`). |
| `v0.3.9` | **Creator Verification, Hardening & Specialized Workflows:** Blood `pkg/verify` property/model-check tests on core invariants + Perfetto JSON trace export from `ProfRing` (`Verify 01`), hybrid 3D↔2D animation handoff (`Studio 15`), and end-to-end AI creator verification (`Studio 16`). |
| `v0.3.10` | **Blood `0.0.30` Upgrade:** Toolchain upgrade to Blood `0.0.30` and all 26 official packages, updated recovery and web initialization fixes, typed physics revision guards (`NUMERICS_REV_3D`), frozen `v0.3.10` starter compatibility baseline, and CI pin-drift verification ([upgrade report](blood-0.0.30-upgrade-plan.md), [release notes](releases/v0.3.10.md)). |
| `v0.3.11` | **Interactive Lake & Surface Water:** Generalizes the unshipped Sleeping Island v2 experimental lake patch into opt-in screen-space reflections, adaptive foreground tessellation, displacing ripple emitters, shared CPU/GPU height queries, and optional filtered wavelets with clean fallbacks and real-time budgets (`Water 01–05`). |
| `v0.3.12` | **Cinematic Lighting & Fire:** Opt-in projected light shafts & scattering, roughness/wetness-masked reflections on opaque wet surfaces, and deterministic traveling ignition cues from *The Cathedral*, verified alongside water rendering and five film regression scenes (*Into the Wild*, *After Midnight*, *Redline*, *The Forgotten Kingdom*, *Beyond the Atmosphere*). |
| `v0.4.0` | **[Multiplayer for creator games](#multiplayer-for-creator-games).** One game build supports offline play, player hosting and dedicated servers with Consensus and rollback. Prove the full flow with two- and four-player ping pong (`Net 09–13`). |
| `v0.4.1` | **[Multiplayer creator tools](#multiplayer-creator-tools).** Build a playable match from a starter, diagnose rollback problems before joining and inspect a disputed point tick by tick (`Net 14–16`). |
| `v0.4.2` | **[Self-hosted multiplayer services](#self-hosted-multiplayer-services).** Run the complete multiplayer stack on one VPS or deploy and replace individual services independently (`Net 17–20`). |
| `v0.4.3` · planned | **[Secure connections and player hosting](#secure-connections-and-player-hosting).** Protect public sessions and prove direct connections and relay fallback across networks (Net 21, 28). |
| `v0.4.4` · planned | **[Lobbies, spectators and compatibility](#lobbies-spectators-and-compatibility).** Watch a match, queue for the next turn and join with compatible builds and content (Net 22, 23, 25). |
| `v0.4.5` · planned | **[Bandwidth, server capacity and testing](#bandwidth-server-capacity-and-testing).** Manage bandwidth, scale rooms and reproduce multiplayer failures under load (Net 24, 26, 27). |
| `v0.4.6` · planned | **[Game-defined inputs and larger matches](#game-defined-inputs-and-larger-matches).** Let creators define inputs and commands in Blood. Prove a 12-player race and target 64 active players in one match (Net 29–30). |
| `v0.4.7` · planned | **[Corrections, late joins and live editing](#corrections-late-joins-and-live-editing).** Smooth corrections, verify the state a player joins and change gameplay together in a development session (Net 31, 32, 35). |
| `v0.4.8` · planned | **[Selective prediction and private state](#selective-prediction-and-private-state).** Choose what each client predicts and enforce what the server reveals (Net 33–34). |
| On measured demand | **[World streaming and sharding](#demand-driven-engine-scaling-v040).** Stream regions on one server first. Split a world across servers only when a real game needs it (Net 36). |
| After `v0.4.2` · candidate | **[Player-perspective semantic senses](#player-perspective-semantic-senses).** Give agents a spoiler-free, player-POV perception snapshot (bearing, distance, light/occlusion gating, HUD text, heard cues, and declared `state`/`can`/`lacks` affordances) plus semantic play orders compiled into canonical v2 input tapes (`Observe 02–04`). |

## Shipped in `v0.3.3`

- **One Executable Game Contract & MCP Trust Hardening (`pkg/author/project_contract.blood`, `pkg/myaku_mcp/project_ops.blood`, `apps/player/project_host.blood`).** External 2D and 3D Blood projects compile, run, hot-reload, and roll back cleanly on broken edits via `myaku.project.{inspect,apply,run}`, matching bit-exact simulation hashes across MCP, `myaku play --headless`, and `--strict-pak` standalone `myaku-player` bundles.
- **VFX Studio × `v0.3.2` Unification (`pkg/world/vfx_order.blood`, `pkg/procgen/vfx_assets.blood`, `apps/lab/studio_vfx.blood`, `recipes/baku/vfx_flipbook.js`).** Unifies `v0.3.2` mesh/shell/displacement/self-occlusion features with VFX Studio's live overdraw, LUT, procedural + Baku flipbook baker (`WaterSplash`), and animated-rig `AuditionTake` combos (32 recipes, 15 HDR looks, 4 rule sets).
- **P1 Sensory Authoring Loop (`pkg/audio/bank_runtime.blood`, `pkg/gameui/doc_loader.blood`, `pkg/anim2/doc.blood`, `pkg/author/scene2d_edit.blood`, `pkg/myaku_mcp/{audio,ui_author,scene2d,bridge_cli}_ops.blood`).** Expands Code Mode to **116 built-in operations across 23 namespaces**, adding declarative JSON audio banks + WAV capture, declarative UI docs + audit, 2D editing/animation parity, and CLI→MCP engine bridges (`motion`, `ai`, `pcg`, `destruct`, `assets.receipt`).
- **Gameplay Core, Game Feel & Hardening.** Smooth 2D/3D traversal, Studio atomic save & PIE transaction isolation, deterministic `SurfaceTable`, and 4,042 native+Metal release tests passing under `MTL_DEBUG_LAYER=1`.

## Shipped in `v0.3.2`

See [docs/character-vfx-plan.md](character-vfx-plan.md) for the full release specification, metrics and reproduction commands.

- **Offline Smooth Character Building Blocks (`recipes/baku/`).** `rig_standard.js` (27-bone canonical humanoid layout with 23 `Exact` bones + 4 non-deforming sockets, JS Laplacian weight smoothing, deterministic GLB export), `body_kit.js` (watertight voxel-remeshed loft anatomy & generic creature builders), `wardrobe_kit.js` (padded PBR atlases, ribbons, rings, garment lofts) and `humanoid_base.js` → `assets/models/humanoid_base.glb` (5,398 tris, genus 0, 96.2% multi-bone weighted, grounded soles, `Idle` + `ArticulationCheck`).
- **Core Animation, Sockets, Hardened glTF & Timing (`pkg/motion/`, `pkg/draw/`, `pkg/char/`).** First-class `SocketTable` with `@budget(max_heap_allocs: 0)` world evaluation; `HumanoidMap`-backed `BipedJointMap` with explicit missing-bone diagnostics; auto-topological joint sorting with lockstep `JOINTS_0`/IBM remapping; animated ancestor wrapper composition; rigid unskinned bone-parented accessories; per-draw DQS→LBS fallback on animated scale; glTF morph-target `weights` channels imported and sampled (GPU vertex-delta skinning is queued for the next milestone); presentation-only `PoseStepper`; `pkg/char` realized velocity/direction/acceleration/facing-error/landing-impact signals; and generic configurable `ChargeState` + `GuardState` timing primitives alongside `CombatStateMachine`.
- **Mesh-First HDR VFX & Studio Workbench (`pkg/world/`, `pkg/procgen/`, `pkg/author/`, `pkg/draw/`, `shaders/`, `pkg/studio/`, `apps/studio/`, `apps/lab/`).** Parametric `.Shell` geometry (`Cylinder`/`Crown`, `Cone`, `Hemisphere`, `WorldQuad`/`Decal`), `.Mesh` and `.MeshBurst` debris, zero-alloc `VfxCurve` easing, rooted normal-axis scrolling displacement in `vfx.vert.hlsl`, procedural (`wispy_fbm`, `voronoi_cracks`, `cellular_smoke`) and disk PNG/KTX2 masks, inline multi-stop HDR ramps supporting opaque pitch-black cores with blazing HDR rims in one draw call, full 3D transforms, dual-socket `TrailPool3D.push_edge`, and transient impact point lights merged into `PbrRenderer3D`. `myaku-studio` now drives live `ProceduralGaitPreview`, `TimeOfDayControl` and socket prop preview in Model Workbench, adds standalone `--mode vfx` Test Floor (hot-reload, scrubbing, slow-mo, bloom/backdrop toggles), and the CLI exposes `myaku retarget` and `myaku temporal --model PATH.glb`.
- **Post-review hardening.** Gait rotations in character space for A-pose and clavicle rigs (`87e6ffd`), plus gait scale and facing basis; a genus-0 `humanoid_base.glb` with constant-track pruning; `blood pkg fetch` on clean CI and release runners; self-occlusion for non-additive VFX; wrapper continuity through root motion, ACL compression and inertial blending; and multi-skin caching. See [the hardening table](character-vfx-plan.md#post-review-hardening).

## Shipped in `v0.3.1`

This release builds on the procedural gait, hierarchical state machines, gameplay tags, tilemaps and rollback tools in `v0.3.0`. The six engineering tracks below shipped together. See the [developer cheatsheet](cheatsheet.md) for commands and the [starter replay guide](v0.3.1-replays.md) for reference hashes.

### 1. Correctness and authoring

- **Joint motors and ragdolls.** Position-and-velocity motors accept a target rate. The solver bounds spring frequency, clears stale impulses when a motor changes mode, limits targets to joint ranges and filters connected bodies. Sleeping limbs can stay at rest.
- **Input and network agreement.** Radial stick shaping and normalized keyboard input keep diagonal movement consistent. Nested modals restore focus one level at a time. Peers check simulation plugins, state machines and tags during the handshake. Presentation-only differences are advisory.
- **Determinism.** Allocation-free FNV-1a helpers canonicalize signed zero and NaN. Camera damping and inertial blending use deterministic arithmetic. Shake stays in presentation, and root blending is available during recovery.
- **Authoring.** `myaku schema` exports editor schemas. Relational expectations check placement, clearance, framing and settling. Agents can batch protected scene edits, rotate or scale a spawn and frame the camera. `myaku examples` and `myaku studio` open a scene from the CLI.

### 2. Animation, game feel and gameplay cameras

[Play the shrine and compare animation takes](animation-and-feel.md). Both spatial systems use fixed ticks and typed events. Each keeps its own collision queries and animation data.

- `pkg/feel` derives jump velocity and gravity from height and time. Coyote time, input buffering and corner correction are observable with `myaku why`. Impact profiles coordinate hitstop and camera feedback.
- `pkg/cam` blends priority rigs and supports 2D framing zones, 3D spring arms, lock-on targets and reduced shake.
- `pkg/anim2` handles sprite sheets, Aseprite imports, two-bone IK, FABRIK, scarf chains, ghost trails and ribbons.
- `pkg/motion` adds masked layers, synchronized clips, stride and orientation warping, humanoid retargeting, upper-body reactions, multi-leg IK, active balance, ragdoll recovery and face animation. Voice analysis drives mouth shapes.

[The Gate Test, Shrine Duel and Lantern Crossing](showcase-motion.md) use scripted performances to check foot placement, blade contact, motion on wet ground and camera cuts.

### 3. Playable kits, levels, Studio and mods

- [Seven starters](playable-kits.md) ship with inputs and a win condition. Run `myaku new --list` for `toy2d`, `arcade2d`, `topdown2d`, `platformer2d`, `sandbox3d`, `cozy3d` and `character3d`. Each generated project includes a local Blood SDK.
- [Gameplay systems](gameplay.md) cover stats, effects, inventory, interaction, progression, spawning, loot and quests. [Action maps](action-map.md) separate controls from physical bindings.
- [Greybox tools](greybox.md) build routes from convex brushes, splines, carved terrain and scatter. A slope-aware grid, `myaku metrics audit` and `myaku level walk` help check clearances.
- Studio adds [transform handles](viewport-tools.md), depth-tested X-ray overlays, [history, ghost paths and profiling](studio-history.md). [Prefab variants](prefab-variants.md), semantic scene merging and [project-local mods](local-plugins.md) keep edits reproducible.

### 4. Destruction, rendering, VFX and procedural worlds

- [Destruction](../pkg/destruct/README.md) combines 2D polygons, 3D convex hulls, watertight cutting, fracture baking, structural failure and budgeted debris. `myaku destruct watertight` checks a fracture pack.
- Perspective rendering uses reverse depth. The default PBR renderer and nine stylized presets support outlines, contact shadows, weather and foliage bending. Studio draws its grid and gizmos against the matching depth buffer before scaling up low-resolution styles.
- [VFX](vfx.md) covers trail tubes, slash arcs, erosion masks, gradients and flipbooks. [Procedural geometry](../pkg/procgen/SCULPT.md) includes editable fields, two contouring methods, trees, materials and hard-surface meshes.
- [Thirteen interactive lab worlds](worlds.md) demonstrate buoyancy, changing gravity, magnetic fields, grapples, vehicles, climbing, mantling and destructible terrain. The portable starter workspace also includes 11 authored showcase scenes.

### 5. Audio, UI, AI, generated levels, narrative, saves and multiplayer

- [Audio](audio-mix.md) adds synthesized foley, occlusion, reverb, mix snapshots and beat-aligned music transitions. [Game UI](gameui-layout.md) adds weighted layout, animated controls, rich text, waypoints and directional focus.
- [Accessibility and input](controls-accessibility.md) cover buffered actions, device glyphs, haptics, captions, sound direction, color vision and local co-op seats.
- [Decision AI](decision-ai.md) coordinates attackers, scores choices and explains counterfactuals. [Procedural generation](pcg.md) verifies lock-and-key graphs, navigation, physical traversal and replay.
- [Narrative and durable saves](narrative-save.md) preserve dialogue choices, event-driven quests and timeline state. [Network play](net-play.md) adds loopback UDP clients, packet faults, packed deltas, reconnects and replayable traces. [Automated QA](automated-qa.md) records failures and shrinks input tapes.

The [play and verification guide](playable-showcases.md) uses Lantern Crypt and Outpost to exercise these systems. The linked guides record the following reference results.

| Check | Reproducible result on macOS arm64 |
| --- | --- |
| [Lantern Crypt](playable-showcases.md#check-a-mid-dialogue-save) | A save with the choice pending at tick 1,247 resumes to byte-identical MSAV at tick 1,533. |
| [Decision AI](decision-ai.md) | Three guardians share a two-token budget. In the drill, changing only HP to 0.2 changes the tick 10 decision from melee to retreat. |
| [Dungeon generation](pcg.md) | Seeds 0–9,999 pass all three gates. Corpus hash `16689796727935703985`. |
| [Handheld preflight](controls-accessibility.md#handheld-audit) | 24 accessibility views and 132 playable menus at 1280×800. Hardware checks and Valve certification remain separate. |
| [Network play](net-play.md) | The 600-tick partition and reconnect recording matches the memory reference. The 96-entity fixtures measure 8.25 B per 2D update and 13.25 B per 3D update, excluding the shared header. |
| [Automated QA](automated-qa.md) | A 216,000-tick soak agrees with a restored twin for every remaining tick. A planted failure shrinks from 338 ticks to 36 and disappears with injection disabled. |

### 6. Stylized PBR, live procedural editing and player parity

The lab and shipping player share the 3D renderer, scene palette, toon materials, HDR sky, lighting, terrain, generated meshes and decorative particles. CPU simulation retains gameplay particles and emits deterministic birth records for GPU effects.

Code Mode has **73 built-in operations**. MCP advertises exactly `search`, `describe` and `execute`. Use `myaku.procgen.*`, `myaku.render.art_direction` and `myaku.vfx.*` to [compare seeds, edit a scene and cook an `.mpak`](stylized-procgen.md). Enabled local mods add operations through the same three tools.

`bash tools/package_release.sh --verify` loads a packed procedural scene in `myaku-player` and checks dependencies, symbols and strings for authoring code. `bash tools/package_dist.sh --verify` checks the macOS installer, all seven generated projects, Studio and the MCP extension.

## Roadmap principles & release policy

Myaku is an early-stage game engine built for **creator freedom**, not a closed template box. From `v0.3.4` onward, releases follow five rules:

1. **Core engine first; creators bring their own assets.** Prioritize the real external-game loop (Option B: pure deterministic simulation plugged into MCP/CLI/replay, while creators own rendering, custom HLSL shaders, styles, UI, and audio freely). Official Myaku asset packs and marketplace features are deferred until external creator demand justifies them.
2. **Atomic internal waves; meaningful non-skipping `0.3.x` public releases.** Internally, work executes as small, disjoint, independently revertible waves gated by fast dev checks. Public tags (`v0.3.4`, `v0.3.5`, `v0.3.6`) bundle cohesive user-facing milestones with one unified cross-family hardening pass and one full cold release gate—never skipping version numbers or burning `v0.4.0` early. If an optional internal step misses its gate, slide it to the next `v0.3.x` release rather than weakening quality.
3. **Two clean install tiers.** Prebuilt Myaku installs remain compiler-free by default; compiling external Blood projects uses an explicit creator opt-in or an auto-detected verified `blood` toolchain (never silent background downloads during MCP runs or piped installs).
4. **Promote exact soaked bytes.** Public desktop launch candidates (`v0.3.6`) are built via unpublished workflow-dispatch runs with final version metadata and soaked for ≥72 hours; launch promotes those exact attested bytes without rebuilding.
5. **Bloat freeze through `v0.3.6`.** Zero net-new showcase worlds, starter kits, official asset packs, or redundant MCP ops outside Option B parity while closing core engine and cross-platform gaps.

### First creator proof (`v0.3.4` exit bar)

Before tagging `v0.3.4`, an external Blood game outside the Myaku checkout must prove the full creator loop: edit a gameplay rule, aim with the mouse, play custom event-driven audio, and change only the visual style. Running the same non-default seed and recorded inputs across MCP, CLI, and a packaged standalone executable (from a clean install with no checkout) must match every authoritative tick and event while rendering the creator's own frames and sound.

---

## `v0.3.4` — Creator Engine (macOS, Blood `0.0.28`) · Internal Waves 0–9

Cross-platform feasibility probes (Blood `0.0.26 → 0.0.28` migration, multi-backend shader reflection across MSL/SPIR-V/DXIL, Windows/Linux/Intel macOS toolchains, and signing credentials) run alongside Wave 0 so `v0.3.5`–`v0.3.6` desktop portability is de-risked without blocking `v0.3.4`.

| Internal Step | Shippable outcome | Exit evidence |
| --- | --- | --- |
| **W0 · Step 04** | Blood **`0.0.26`** upgrade & repeatable macOS release | Replace removed `std.bytes.Writer` sites, clean fetch/frozen rebuild of workspace and generated kits; check/lint, native, VM, real Metal suites (`MTL_DEBUG_LAYER=1`), binary fixtures, existing Web snapshot exports, and repaired `package_dist.sh` / `package_release.sh` verifiers pass; single-source `ENGINE_VERSION` wiring. |
| **W1 · Step 05** | Predictable MCP project edits | Consistent inner/outer `dry_run` and commit-intent enforcement across schema, runner, and server; snapshot base file digests before build and preserve prior files on stale edits or failed multi-file commits. |
| **W1 · Step 06** | Safe external project opening | CLI, MCP, and Studio share bounded upward project-root resolution for nested scenes; missing/ambiguous paths fail cleanly with zero starter hijacks and zero open-time file writes; kit preview labeled honestly. |
| **W2 · Step 07** | Portable pure project protocol | Split pure `ProjectGame` simulation protocol + v1 compatibility adapter from CLI/file tool code; require selected scenario seed before game init; preserve `v0.3.3` scenario and checkpoint bytes. |
| **W3 · Step 08** | Full-fidelity Option B input | Single canonical tick adapter from `core.InputFrame` feeding v2 scenarios/MCP (mouse, resolved/view-mapped aim, look, wheel, triggers, custom action bits, same-tick taps); v1 kit inputs projected before coalescing so all `v0.3.3` kit saves and hashes stay bit-exact. |
| **W3 · Step 09** | Shipping-only runtime boundary | Separate player-facing content readers from authoring/scaffold/edit modules in `pkg/author`; both `myaku-player` and generated custom games pass dependency-allowlist, symbol, and negative forbidden-fixture isolation gates (repeated on every target). |
| **W3 · Step 10** | Safe Metal upload cleanup & pinned SDL | Pin actual SDL3 (`3.4.22`) link/runtime inputs; inject partial GPU upload failure under Metal validation, retire safely without global warmed-path waits, and render subsequent frames cleanly. |
| **W4 · Step 11** | Creator-controlled live host (macOS) | Checkout dev runner executes the creator's actual presenter, custom UI, and event-driven audio (no forced engine HUD or startup chime) wired to the same pure headless simulation and checked step guard. |
| **W5 · Step 12** | Independently installable, pinned SDK | Build SDK artifact directly from the runtime/host dependency closure (with notices, platform links, locks, and shader data); support side-by-side versioned SDKs, offline rebuilds from project pins in a private stage, and existing vendored projects. |
| **W5.5 · Bump** | Blood **`0.0.28`** toolchain upgrade | Install Blood `0.0.28` side-by-side (local/Atlas/Thor), add `Grant.source: .Blood`, handle `mcp.Event.Request` & fallible `reply_resource_contents`, update SDK/lockfile/test pins (keeping `v0.3.3` `0.0.25` compat baselines), and verify with `check`/`lint`/`mcp`/SDK/compat fast gate — unlocking ~33–39% faster warm tests & ~90% faster `blood check` for Waves 6–9. |
| **W6 · Step 13** | Installed creator play without a checkout | Blood-native build/launch using portable paths (zero `/bin/sh` or checkout assumptions); from an empty directory with only declared tools on `PATH`, create a minimal project, run headless, and present live changed gameplay. |
| **W7 · Step 14** | Responsive compiled MCP runner | Run resolved project builds off-tick with cancellation, conflict checks, capability-filtered discovery, and verified build-cache invalidation so builds never freeze live ticks or publish stale results. |
| **W8 · Step 15** | Creator-frame inspection | Opt-in lab capture returns bounded PNG artifact links and tick/event digests from the creator's actual presenter; unsupported capture fails explicitly; ordinary headless runs require zero GPU. |
| **W8 · Step 16** | Strict target shader loading (macOS) | Resolve logical stages (94 main + 4 Studio) from `.mpak` using target metadata across 2D, PBR, and custom project paths; missing, corrupt, and wrong-backend negative tests fail without silent fallback. |
| **W9 · Step 17** | Package external creator games & **First Creator Proof** | Installed `myaku package --verify` builds against the project lock and reviewed closure; moving the output binary and `.mpak` to an empty directory runs custom code, user PNG/GLB/WAV assets, frames, events, and matching hashes with no compiler or checkout. Final unified hardening + full cold release gate cuts **`v0.3.4`**. |

---

## `v0.3.5` — 3-OS Core Runtime & Creator Capabilities · Internal Waves 10–21

### 3-OS core runtime (Waves 10–13)

| Internal Step | Shippable outcome | Exit evidence |
| --- | --- | --- |
| **W10 · Step 18** | Cross-OS replay certification (D2) | Promote macOS, Linux, and Windows headless native jobs to required checks; identical inputs, content, tick rate, and FP modes produce matching per-tick hashes, occurrence sequences, and restored suffixes across `phys2`, `phys3`, `f64` combat, and external fixtures. |
| **W11 · Step 19** | Linux x64 Vulkan player | Validated unshifted SPIR-V (safe for all 25 storage-buffer stages), `linux: Link`, real bindings, minimize/resume/display-loss handling, and Vulkan validation-layer readback from a strict `.mpak` packaged as a dev tarball. |
| **W12 · Step 20** | Windows x64 D3D12 player | Validated DXIL cook, `windows: Link` + `SDL3.dll` resolution, WARP + hardware smoke, no-audio-device startup, controller, and DPI checks with explicit hardware floor. |
| **W13 · Step 21** | Durable Windows save slots | Portable atomic commit primitive (`FlushFileBuffers` + write-through replace in `pkg/platform/durable` and `pkg/save/atomic_io`) verified against interrupted write, replacement, backup, and recovery tests. |

### Creator rendering, assets, 2D, UI, audio & fault capture (Waves 14–21)

| Internal Step | Shippable outcome | Exit evidence |
| --- | --- | --- |
| **W14 · Step 22** | Creator offline HLSL materials | Reflected, versioned offline material pack budgeted against actual PBR slots (10 samplers / 3 UBOs) running on Metal, Vulkan, and D3D12; bad ABI fails at cook; declared pipelines prewarm without gameplay hitch. |
| **W15 · Step 23** | Creator post-processing | Opt-in custom post pass at an explicit pre-HUD color/size boundary with distinct source/destination targets; creators can bypass built-in styles; default, styled, scaled, and capture views agree across all 3 OSes. |
| **W16 · Step 24** | User `.gltf` import with external resources | Contained `.gltf` + external `.bin`/image resolution, size limits, deterministic path/case rules, named extension diagnostics, strict-pak dependency closure, and preserved authored vertex colors. |
| **W17 · Step 25** | GPU morph targets (defined skinned profile) | Imported default weights and animated vertex deltas across lit, shadow, depth, and `128×72` ID passes checked at weights `0 / 0.5 / 1.0` after tangent splits; unsupported permutations fail explicitly. |
| **W18 · Step 26** | Pixel-perfect 2D presenter | Creator atlas and existing animation data render on a fitted integer-scaled logical canvas with accurate pointer transforms and native-resolution UI (no v1 kit schema break; keeps flat `Batch2D` default and existing `SpriteLit2DRenderer` intact). |
| **W19 · Step 27** | Correct `gameui` Z-ordered compositing | Single Z-ordered GPU UI stream so covered modal text never bleeds through front panels; hit order matches draw order and modal dismissal restores focus. |
| **W20 · Step 28** | Hitch-resistant Blood audio output | Dedicated Blood producer + bounded sample-timed queue + safe shutdown and `@budget(max_heap_allocs: 0)` warmed mixing; verified output continuity and event latency under render stalls plus safe device removal/degradation. |
| **W21 · Step 29** | Reproducible player fault reports | Opt-in bounded gameplay-input ring with build/content IDs, seed, and checkpoint reference in `apps/player` (zero authoring code, secrets, or full traces); injected faults replay in lab. Final unified hardening + 3-OS release gate cuts **`v0.3.5`**. |

---

## `v0.3.6` — Four-Platform Launch, Web Target, Multiplayer & Core Studio Authoring

All four completed milestones below are consolidated into **`v0.3.6`**.

### Part 1 — Three-Desktop Distribution & Promotion · Internal Waves 22–28

| Internal Step | Shippable outcome | Exit evidence |
| --- | --- | --- |
| **W22 · Step 30** | Linux creator distribution | AppImage installs, builds, plays, and packages an external game outside the source tree with verified library allowlist. |
| **W23 · Step 31** | Steam Deck depot & hardware verification | Verified Steam Linux Runtime loader & SDL link policy, plus hardware checks at `1280×800` for readability, controls, suspend/resume, save paths, and frame pacing. |
| **W24 · Step 32** | Signed Windows creator distribution | Signed ZIP/installer shipping CLI (`/SUBSYSTEM:CONSOLE`, MCP stdio intact), Studio, and player (`/SUBSYSTEM:WINDOWS`) on a clean Windows 10/11 VM; verified PE imports and Authenticode signatures. Ships against built-in Windows 10/11 OS UCRT (zero MSVC redistributable DLLs) unless Blood `0.0.28+` adds native static `/MT` linking. |
| **W25 · Step 33** | Universal macOS distribution | Verified `arm64` + `x86_64` slices across all executables and pinned `SDL3.xcframework`, deployment floor, native vs Rosetta replay parity, and declared Intel support matrix. |
| **W26 · Step 34** | Trusted macOS installation | Inside-out Developer ID signing, notarized and stapled Universal `.app`/`.dmg` verified under synthetic `com.apple.quarantine` + `spctl --assess`, bundled framework resolution, and foreign-CWD launch. |
| **W27 · Step 35** | Repeatable launch-candidate pipeline | One workflow-dispatch commit produces, signs, and attests all three desktop distributions; rehearsed blocked-promotion, upgrade/rollback, `v0.3.3` migration, and external-game verification gates. |
| **W28 · Launch** | **`v0.3.6` Three-Desktop Public Launch** | Fresh final-version candidate passes the full 3-OS matrix and ≥72 h soak (soak resets on changed bytes); exact attested artifacts promoted with published support limits, hardware performance metrics, migration chain, and compatibility policy. |

*Launch cut policy:* If launch timing tightens, optional `v0.3.5` features (extended `.gltf`, morphs, richer stock UI, or dedicated audio worker) may slide past `v0.3.6` before compromising the real creator presenter path, player isolation, durable saves, or real-hardware checks.

---

### Part 2 — First-Class Web Target · `Web 01–12` (consolidated in `v0.3.6`)

Existing browser snapshot exporters (`tools/export_web.sh` and `tools/export_web3d.sh`) stay maintained and isolated alongside the first-class v2 Web Target consolidated into `v0.3.6`.

| Internal Step | Shippable outcome & exit evidence |
| --- | --- |
| **Web 01** | **Pure v2 WebAssembly build & dep guard:** compile a pure v2 Blood game to `wasm32` with declared compatibility tier; reject native-only dependencies at build time. |
| **Web 02** | **Headless browser replay parity:** execute a non-default v2 input tape in headless Chromium and match native per-tick hashes, occurrence sequences, and restored suffixes. |
| **Web 03** | **Minimal browser host boundary & `.mpak` fetch:** browser host ABI loads verified `.mpak` bundles over `fetch` with explicit fail-closed missing/corrupt-asset diagnostics. |
| **Web 04** | **Web 2D fitted canvas & sprite rendering:** render a packed creator 2D sprite game onto an integer-fitted logical canvas with native-resolution UI. |
| **Web 05** | **Browser input, resize & device-loss recovery:** accurate pointer/aim view transforms, keyboard/gamepad mapping, HiDPI resize, context-loss recovery, and readback checks. |
| **Web 06** | **Web audio output:** activated Blood mixer drives bounded browser audio without requiring `COOP`/`COEP` shared memory. |
| **Web 07** | **Web audio jitter & lifecycle resilience:** measured jitter within budget plus clean tab suspend/resume and audio-context interruption recovery. |
| **Web 08** | **Offline HLSL → WGSL shipping shader cook & reflection:** translate the shipping 3D shader subset offline, validate bindings and 256-byte uniform alignment, and fail closed on unsupported features. |
| **Web 09** | **Web 3D PBR scene & depth parity:** render a supported PBR scene in headless Chromium passing `[0, 1]` depth and image-comparison masks against native reference. |
| **Web 10** | **Web 3D creator offline HLSL material pass:** load and verify an external creator offline material pack translated to WGSL with matching parameter/texture sensitivity. |
| **Web 11** | **Browser persistence & quota handling:** async save/reload over OPFS/IndexedDB with missing-storage and quota-exhaustion fail-closed tests. |
| **Web 12** | **Host-independent `myaku export web` CLI & browser matrix:** export external creator projects identically from macOS, Linux, and Windows; publish explicit browser support matrix. |

---

### Part 3 — Authoritative Multiplayer & Optional Native GNS · `Net 01–08` (consolidated in `v0.3.6`)

**Shipped foundation.** Reuse these components for [Net 09–13](#multiplayer-for-creator-games). The [v0.3.6 release](releases/v0.3.6.md) established the two-seat sandbox and transport tests. The [host/join protocol](multiplayer.md#connectivity-model) waits for guest input on each tick. Preserve that behavior while adding the separate Consensus path.

| Internal Step | Shippable outcome & exit evidence |
| --- | --- |
| **Net 01** | **Two-seat local authoritative `MemoryNet` session:** versioned v2 inputs (including pointer/aim mapping), bounded state schema, and deterministic multi-seat replay. |
| **Net 02** | **Protocol chunking, snapshot-ack & Tear regression:** 1,200 B fragmentation, independent ack channel, and Tear shrinking handshake/drop/reorder races over the real session. |
| **Net 03** | **Multi-seat lobby & reconnect lifecycle:** join/leave/ready/disconnect grace recovery and adaptive jitter/lead estimation on `MemoryNet`. |
| **Net 04** | **Authenticated development UDP.** Join tokens, NAT port rebinding and epoch retries. Payloads are unencrypted. An unavailable GNS request fails explicitly without falling back to UDP. |
| **Net 05** | **Optional native GNS transport binding:** feature-gated direct Blood FFI to a prebuilt flat GNS API strictly inside `pkg/platform/` (zero handwritten first-party C shim). |
| **Net 06** | **Native GNS checks.** Tested reliable and unreliable delivery, framing and disconnects in the [optional binding](multiplayer.md#native-gamenetworkingsockets). The installed host/join commands use UDP. |
| **Net 07** | **Two-process recovery.** [Loopback UDP tests](../apps/lab/net_host_join_tests.blood) simulated a five-second outage and a port change, then checked replay agreement. Both processes ran on one machine. Real two-machine WAN behavior remains unverified by this test. |
| **Net 08** | **Installed `myaku net host` and `join`.** An external project's action map, scenario inputs and seed drove the [engine sandbox](multiplayer.md#what-runs) without a source checkout. [Net 09](multiplayer-consensus-plan.md#net-09--offline-singles) adds two independent seats to the creator's own compiled gameplay. |

---

### Part 4 — Core Studio Authoring · `Studio 01–05` (consolidated in `v0.3.6`)

The [authoring guide](studio-authoring.md) covers the five workflows in this release. They work offline and keep the authoring tools out of the player.

| Internal Step | One shippable outcome | Exit evidence |
| --- | --- | --- |
| **Studio 01** | Rig compatibility diagnostics | A missing index chain blocks a required skeletal point before baking. A run on the same rig remains valid. |
| **Studio 02** | Persistent retargeted clips | Reload a saved bake offline with matching markers and bounded pose error. Reject an incompatible rig. |
| **Studio 03** | Motion Workbench comparison | Scrub a model clip alongside another clip or a workspace `.mrt` at the same time and camera. |
| **Studio 04** | Motion quality diagnostics | Locate planted drift, a jump and a missing gesture in separate failing fixtures. Pass the clean control. |
| **Studio 05** | Protected reimport | Require the preview revision and acceptance token. Preserve a hand-edited cue offset across regeneration and refuse missing bindings. |

---

## `v0.3.7`–`v0.3.9` — Studio, Animation, Procedural Creatures & Verification Train

`v0.3.7`, `v0.3.8`, and `v0.3.9` ship as **three separate public releases**, each with one unified cross-family hardening pass, one cold release gate, and real-Metal showcase media. Candidates referencing `Studio 06–16` follow the [implementation plan](studio-authoring-plan.md) and [creator trial](studio-authoring-research.md). No generator, worker, profiler HUD, or model ships in `myaku-player` or the default install.

### `v0.3.7` — Expressive Animation, Live Action Studio & Audio Workbench

100% native in Myaku with zero external AI tools required—closing the live external-project Studio, animation, audio, and human-to-agent visual review loop.

| Internal Step | Shippable outcome | Exit evidence |
| --- | --- | --- |
| **Motion 01** | Expressive procedural envelopes (`pkg/motion` + Lua MCP) | Composable `lift`/`beat`/`spring` additive channels drive `v0.3.5` GPU morph targets and bone offsets deterministically; identical seed/inputs reproduce byte-identical weights and poses without hand-baked morph clips. |
| **Studio 18** | Studio live external-project runner | Open any external Option B Blood game in `myaku-studio` for live play/pause/scrub, ghost paths, spatial review pins, and Motion/Audio/VFX workbenches without modifying shipping player binaries. |
| **Observe 01** | Skinned mesh deformation QA (extending `Studio 04`) | `myaku temporal --quality-audit` reports stretched, squeezed, or self-folded skin triangles (`stretch_ratio`, `fold_count`) and anatomical joint over-twist/flip faults with exact clip, joint, tick, and magnitude. |
| **Studio 09** | Blood gesture scheduling + live state/blend inspector | Detect a same-arm conflict while allowing the other arm to move independently; Studio Motion Workbench visualizes live `LocomotionFsm`/`pkg/fsm` transitions, blend weights, and active hit/cancel windows on the timeline. |
| **Studio 10** | Synchronized action preview | Replay a contact with animation, sound, VFX, and camera response together on one timeline. Seeking forward/backward creates no gameplay hit or duplicate sound. |
| **Studio 11** | Audio Workbench + 3D acoustics polish | Audition, adjust, and undo one cue mix in context while preserving unrelated bindings; extend `pkg/audio` 3D acoustics with Doppler shift and analytical binaural headphone cues. |
| **Studio 17** | Viewport spatial review pins + semantic `compare` | Pause on any Studio frame, pin `(tick, camera, pixel_xy, entity_id, comment)` directly on the viewport, and export/send to an agent; `myaku compare` classifies diffs into `definitions` / `gameplay` / `visual` so cosmetic edits prove `gameplay_equal: true`. |

### `v0.3.8` — Procedural Creatures, Secondary Motion & Optional Authoring Bridges

Asset and motion iteration velocity—combining live XPBD cloth physics, Baku rig round-trips, strictly opt-in motion generators (Ajian, remote GPU worker, Kimodo CUDA), and pure-Blood procedural auto-rigging.

| Internal Step | Shippable outcome | Exit evidence |
| --- | --- | --- |
| **Studio 14** | Secondary motion authoring | Tune and replay a scarf/cape through a sharp turn with XPBD cloth within declared stretch, intersection, and frame/warmed-alloc budgets. |
| **Studio 06** | Optional local tool connections | Connect and remove a user-selected tool. Opening a project launches nothing. |
| **Studio 07** | Baku rig round trip | Reimport a Blender/Baku edit with verified scale, facing, morph targets, and socket alignment. Reopen without Blender. |
| **Studio 08** | Ajian Motion import | Convert an editable gesture recipe into a reviewable candidate feeding `Studio 03`/`04`/`05`. Reject a dropped required gesture. |
| **Studio 12** | Optional remote authoring job | Cancel a request and retry at the same revision (e.g., remote GPU host). A late result cannot replace the retry. |
| **Studio 13** | Kimodo motion generation | Review a constrained turn on the target rig (CUDA worker or local file exchange; synthetic mocks in hosted CI + live CUDA proof on GPU hosts) and package the result on a machine without inference tools. |
| **Procgen 01** | Pure-Blood SDF auto-rig & auto-skinner (`pkg/procgen`) | Optional Blender-free creature sculptor: take an SDF + limb zones + body lines → auto-generate skeleton, skin weights, and `MultiGait`-compatible rigged `.glb` passing `myaku temporal --quality-audit`. |

### `v0.3.9` — Creator Verification, Hardening & Specialized Workflows

| Internal Step | Shippable outcome | Exit evidence |
| --- | --- | --- |
| **Verify 01** | Formal invariant & profiler hardening | Add Blood `pkg/verify` property and model-check tests across `pkg/world`, `pkg/phys2`/`phys3`, `pkg/author`, and `pkg/net`; add Chrome/Perfetto JSON trace export from `pkg/observe/prof_ring.blood` (zero player bloat). |
| **Studio 15** | Hybrid animation handoff | Match a moving 3D shot to sprite combat and back with stable facing, foot placement, weapon tips, and one contact event (keeping `phys2`/`phys3` cleanly separate). |
| **Studio 16** | AI creator verification | Reproduce a requested action, one protected revision, and offline delivery from an installed external project (with and without optional generators). Publish failures, timing, and quality evidence. |

---

### `v0.3.11` — Interactive Lake & Surface Water

Planned after the `v0.3.10` Blood `0.0.30` upgrade patch. Built-in [`water3d`](../pkg/draw/water3d.blood) ([vertex](../shaders/src/water3d.vert.hlsl) and [fragment](../shaders/src/water3d.frag.hlsl)) already ships a flat rectangle [`WaterDef3D`](../pkg/content/outdoor3d.blood) with a uniform grid capped at 256 cells per axis, 4-wave Gerstner displacement and Jacobian crest foam ([`water_waves.hlsli`](../shaders/src/water_waves.hlsli)), two scrolled layers of [`procgen.water_ripples`](../pkg/procgen/coast.blood) or a custom normal map, RGB Beer-Lambert absorption, depth-based shoreline fade and lace foam, backlit crest scattering, sun and local-lamp specular glitter, IBL or hemisphere sky reflections, height fog, up to 8 flat foam-quad splash rings from `world.InteractionField`, optional depth write-back, and cooked Metal/Vulkan stages.

The Sleeping Island v2 lake work in local ignored `.myaku/sleeping-island-v2/lake/` is an experimental film patch on `v0.3.9` commit `ed564c7d`, not a built-in engine feature. It adds a hardcoded 416 × 432 foreground-weighted grid, film-specific analytical wavelets and wake/waterfall ripples, hand-copied CPU wave heights for floating lotus pads (omitting Gerstner horizontal XZ offset), and reciprocal-depth screen-space reflection tracing that reuses [`ensure_refraction_src`](../pkg/draw/vfx_gpu.blood) while overwriting normal-map slot `t1`. It ran as an offline 4K Metal capture with readback (`56.4–57.4 ms` warm mean frame time, `647–660` peak draws, `44.7M–46.3M` peak scene vertices), without interactive benchmarks, DXIL cooking, orthographic tests, or general camera support.

| Internal Step | Shippable outcome | Exit evidence |
| --- | --- | --- |
| **Water 01** | Opt-in screen-space reflections with clean bindings | Dedicated scene-color copy binding preserves `ripple_normal_tex` on `t1`. Replace prototype tint, distance, drift, and missing bottom-edge bounds with parameterized controls and `0.002..0.998` clamping on all edges. Update [`shader_targets.blood`](../pkg/draw/shader_targets.blood), cook and reflect Metal and Vulkan via [`cook_shaders.sh`](../tools/cook_shaders.sh), and pass D3D12 via [`cook_dxil.ps1`](../tools/windows/cook_dxil.ps1). Verify reverse-Z and orthographic guards, `style_lines` skip behavior, `myaku compare --toggle`, and IBL fallback in [`outdoor_metal_tests.blood`](../pkg/draw/metal_tests/outdoor_metal_tests.blood). |
| **Water 02** | Camera-weighted adaptive water grid | Replace the hardcoded 416 × 432 shot-fixed warp with bounded, view-aligned or parameter-driven foreground density that preserves horizon coverage and the 1 × 1 flat fast path when `wave_amplitude` is zero. Keep color and depth-write passes vertex-identical and cap cells well below the prototype's 179,712-cell mesh. |
| **Water 03** | Displacing wake packets and ripple emitters | Generalize the film's hardcoded wake and feeder coordinates into a bounded emitter and pulse buffer fed by `world.InteractionField` (`.Splash`, `.ImpactShock`, and continuous emitters). Displace vertices, perturb shading normals, and drive crest highlights alongside existing quad rings with zero warmed heap allocations. |
| **Water 04** | Shared deterministic CPU/GPU surface queries | Provide one IEEE-754 height, horizontal XZ offset, and slope evaluator matching [`water_waves.hlsli`](../shaders/src/water_waves.hlsli) and active pulses so floating props and flora avoid hand-copied constants. Keep visual bobbing presentation-only unless a game opts into a separate `phys3` buoyancy contract. Test CPU-vs-GPU parity and zero warmed allocations. |
| **Water 05** | Optional filtered breeze wavelet layer | Expose derivative-filtered multi-octave wavelets as an opt-in blend alongside `ripple_normal_tex` rather than replacing authored normal maps. Validate calm-water fast path, grazing shimmer bounds, and `WaterDef3D` schema rejection rules in [`outdoor3d_tests.blood`](../pkg/content/outdoor3d_tests.blood). |

**Limitations and deferred scope.** Screen-space traces cannot reflect offscreen, behind-camera, or occluded objects, and translucent geometry or post-water VFX drawn after `record_water` stay absent from the captured HDR color copy. True planar reflection passes, submerged-geometry refraction distortion, dynamic underwater caustics, foam advection, full fluid simulation, and general waterfall or splash solvers remain deferred. [`tools/material_cook/wgsl.blood`](../tools/material_cook/wgsl.blood) does not translate `water3d` today, so WebGPU water reflection parity stays out of `v0.3.11` unless separately scoped.

**Fallback and performance scope.** Every new feature stays opt-in and off by default on `WaterDef3D` and `RenderSettings` so existing scenes, `v0.3.3` replay hashes, and low-end targets pay zero extra copy or vertex cost. When reflections are disabled, unsupported (such as under `style_lines`, WebGPU, or tight GPU budgets), or miss screen bounds, shading falls back cleanly to the existing IBL cubemap or hemisphere sky. Enforce explicit cell, emitter, and trace-step caps, allow half-resolution scene copies if frame budgets require them, keep `myaku-player` shipping allowlists clean, and measure interactive GPU pass timings at `1280×720` and `1920×1080` across moving cameras (plus `1280×800` on Steam Deck when hardware is available) before shipping.

---

### `v0.3.12` — Cinematic Lighting & Fire

**Observed in The Cathedral.** A local `v0.3.9` lab build at `ed564c7d` replaced the water pass with a depth-aware HDR pass. The film projected a rose window through mist, approximated reflections on wet stone and sent flames down two fixed paths. At 60 Hz the sword touched stone on tick 300 and seven pairs of braziers caught in sequence. The 840-frame 4K Metal capture averaged 52.9 ms per warm frame including readback. Interactive performance and other backends remain unverified.

| Candidate | Reuse and acceptance test |
| --- | --- |
| Projected light and scattering | Extend [atmospheric lighting](../pkg/draw/atmosphere.blood) with a world-space light mask and bounded scattering up to visible depth. Move a caster between the light and the floor. Check that shafts stop at opaque geometry, projections stay anchored through camera cuts and the same controls work for a leafy canopy. |
| Reflections on wet stone | Share the scene-color and depth work from Water 01 where pass order permits. Mask opaque reflections by wetness and roughness, with environment fallback on misses. Test dry and wet tiles beside animated water at grazing angles. Preserve water normals and depth writes. |
| Traveling ignition | First build a two-path fixture with existing [VFX recipes](../pkg/content/vfx_recipe.blood), trails, flame flipbooks, sparks, delays and impact lights. Add a reusable path control only if those cannot express propagation by distance. Drive visuals and sound from one typed impact occurrence. After seek or replay, each pair must ignite once at the same tick, with no light or flame leaking through foreground geometry. |

**Outdoor regression.** Recreate the leaf crossing from *Into the Wild* in a small test scene. Track a floating leaf from shade into a sunbeam at a grazing camera angle. Check for light leaking through the bank, a stretched copy of the leaf in the water and lost normal detail when shafts and reflections run together. A flat stream suffices for this check. The film used a custom analytical waterfall.

**Night driving regression.** Use the taxi pass from *After Midnight* to test wet asphalt. Track a moving tail light across a puddle and painted lane markings, then raise the camera until the light leaves the frame. Check that the reflection breaks up with the surface roughness, stays behind the tires and fades into the environment fallback without a flash or a duplicate edge.

**Smoke and motion regression.** Recreate the *Redline* slide with two moving tire contacts and a backlit smoke trail. Start with existing VFX emitters. Check that the trail stays where the tires passed, thins as it rises and stops at opaque depth. Compare the rotating spokes with a stationary brake caliper at 30 and 60 fps. Any motion blur should preserve the caliper and fender edges and reset on camera cuts. The film approximated smoke and wheel motion using its own path and shader.

**Falling masonry and dust.** Recreate the first falling stone from *The Forgotten Kingdom* with a rigid body and a shared impact event. Check that the shadow meets the paving at contact, the impact sound plays once and dust passes behind the stone as the camera moves through it. Replay the impact and compare the settled pose and dust timing. The film used a choreographed fall and a depth-limited dust shader.

**Orbital lighting.** Use the pullback from *Beyond the Atmosphere* to test a camera moving from a bright engine to a distant rotating station. Let a scene opt out of ground fog while retaining a planet's atmospheric rim. Check that the hull hides exhaust and sunlight, the horizon stays stable under camera rotation and small windows stay legible as the station recedes. The film used a custom planet shader and a local fog override.

**Release criteria.** Keep film-specific masks, camera cues and glints in scene content. Integrate optional effects through the [HDR pass sequence](../pkg/draw/pbr_renderer3d.blood) with dedicated bindings. Verify water, refraction and effects together, perspective and orthographic depth, and unchanged replay hashes. Check Metal, Vulkan and D3D12 shader layouts. Compare moving-camera GPU times at 720p and 1080p with each effect enabled and disabled. Disabled effects must add no copies or draws.

---

## `v0.4.0` — Released

### Multiplayer for creator games

**One game, one launch.** A game can offer practice, private player hosting and server joins from the same running client. For compatible deterministic games, switching between sessions requires zero gameplay code changes. The room selects its networking policy before play. The [v0.4.0 release notes](https://github.com/kevmok/myaku/releases/tag/v0.4.0) describe the tested modes and limits.

**Start with [Net 09 in the multiplayer design doc](multiplayer-consensus-plan.md#net-09--offline-singles).** Read the [decisions and scope](multiplayer-consensus-plan.md#decisions-and-scope), [engine architecture](architecture.md#multiplayer-reference--purrnet-cheetah) and [Cheetah references](multiplayer-consensus-plan.md#what-to-borrow-from-cheetah) first. Net 01–08 provide the [current sandbox and host/join protocol](multiplayer.md#what-runs). The v0.4.0 proof must run the creator's compiled Blood game online.

The [Cheetah walkthrough](https://www.youtube.com/watch?v=K68FaBjMdlc&t=192s), [Consensus guide](https://purrnet.dev/docs/cheetah/multiplayer/consensus) and [source](https://github.com/PurrNet/Cheetah) explain the reference design. Myaku implements its own protocol in Blood. One dedicated process can finalize inputs and optionally referee the match. Prefer **Authoritative Consensus** (coordinator plus live referee) for eligible games. Measure both configurations in Net 12 and keep the room operator's choice explicit.

| Step | Outcome and evidence |
| --- | --- |
| [**Net 09**](multiplayer-consensus-plan.md#net-09--offline-singles) | **Playable singles and [automatic state management](multiplayer-consensus-plan.md#automatic-state-management).** Give each paddle an independent input. Swap a controller for a recording without editing gameplay. Derive checkpoints, restore and hashes from declared match state. Verify every tick and event after restoring a spinning ball. |
| [**Net 10**](multiplayer-consensus-plan.md#net-10--consensus-and-rollback) | **Consensus and rollback.** Predict locally, adapt input lead per seat within bounds and close each tick once at a shared deadline. Use MemoryNet and Tear to distinguish a late swing from a lost confirmation, with no duplicate point cues. |
| [**Net 11**](multiplayer-consensus-plan.md#net-11--doubles) | **Doubles and [developer-controlled recovery](multiplayer-consensus-plan.md#recovery-and-host-migration).** Enforce serve and return order across four seats. Test pausing, continued play, bot takeover, reconnects, replacement and forfeit. A neutral room keeps its authority when the creator leaves. |
| [**Net 12**](multiplayer-consensus-plan.md#net-12--hosting-and-fairness) | **Self-hosting, fairness and host migration.** Compare player hosting and dedicated Consensus with the referee on and off. Measure disputed returns and costs on uneven links. Expose connection measurements to custom matchmakers and enforce the room's [latency policy](multiplayer-consensus-plan.md#latency-and-matchmaking). After Net 11, prove planned handoff and recovery from sudden host loss. |
| [**Net 13**](multiplayer-consensus-plan.md#net-13--one-installed-client) | **One installed client.** Practice, host and join both kinds of server without restarting. Show reconnects, host transfer and the configured fallback in game. Verify cross-platform replay for supported builds and show that no inputs or effects leak between matches. |

The game sets [separate policies for seat loss and host loss](multiplayer-consensus-plan.md#recovery-and-host-migration), including grace periods, eligible successors and what happens if migration fails. Myaku handles catch-up and transfer. Resume only with one host and the complete confirmed history.

**[Match verification and anti-cheat](multiplayer-consensus-plan.md#match-verification-and-anti-cheat).** Developers choose Casual, Consensus, Verified, Competitive or Custom per playlist. Net 12 tests all five against one rally, exports a match record and compares independent headless replay with a live referee. Net 13 must reject incompatible rooms before play and preserve the chosen checks through host migration.

Games can pair players and select servers using their own rules. Private matches warn about poor links and let friends play. Ranked rooms can enforce stricter limits. Define the [replaceable service interfaces](multiplayer-consensus-plan.md#self-hosted-multiplayer-services) in Net 12–13. Keep direct joins available without a directory or queue. The first proof uses a shared public match. Keep hidden state, selective prediction and server sharding as separate follow-ups driven by game requirements.

## `v0.4.1` — Released

### Multiplayer creator tools

Use the [v0.4.0 match and replay format](#multiplayer-for-creator-games) to take a creator from a new project to an explained multiplayer bug. These tools follow Net 13 and do not gate the v0.4.0 release.

| Step | Outcome and evidence |
| --- | --- |
| [**Net 14**](multiplayer-consensus-plan.md#net-14--creator-workflow) | **[Automatic multiplayer with optional controls](multiplayer-consensus-plan.md#automatic-multiplayer-with-optional-controls).** From an installed SDK, scaffold a two-seat game. Add ball spin and play locally and online without writing serialization, replication or rollback code. Override prediction and verify the same final score and events for the same confirmed inputs. |
| [**Net 15**](multiplayer-consensus-plan.md#net-15--determinism-diagnostics) | **Determinism diagnostics and recommendations.** A native offline analyzer combines creator requirements, replay checks, measured costs and network fault tests. Recommend a session model and a verification profile per playlist. Explain alternatives, blockers and fixes through CLI, JSON and MCP. Preserve explicit choices and never switch silently. |
| [**Net 16**](multiplayer-consensus-plan.md#net-16--multiplayer-debugging) | **Multiplayer debugging.** Rewind a disputed return, compare predicted and finalized inputs, locate the first divergent field and profile rollback cost per seat. Reproduce findings from a saved trace in the lab and CLI. Inspect exported match records and verification reports without a lab trace. |

**Release check.** Follow the [creator walkthrough](multiplayer-consensus-plan.md#v041-creator-walkthrough) outside the engine checkout. Keep existing projects playable and debug capture out of the shipping player.

## `v0.4.2` — Released

### Self-hosted multiplayer services

**Current deployment limit.** Use loopback or a protected network with v0.4.2. The [release notes](https://github.com/kevmok/myaku/releases/tag/v0.4.2) describe the single-machine proof and remaining limits. Public internet support is planned for [v0.4.3](#secure-connections-and-player-hosting).

**Full self-hosting is required.** Net 17–20 builds on the [v0.4.0 session interfaces](#multiplayer-for-creator-games) and [v0.4.1 creator tools](#multiplayer-creator-tools). Ship first-party implementations that work together on a single VPS without a Myaku account, platform login or managed backend. Developers can deploy each service separately or substitute a platform or custom provider without changing gameplay.

| Step | Outcome and evidence |
| --- | --- |
| [**Net 17**](multiplayer-consensus-plan.md#net-17--guest-identity-discovery-and-rooms) | **Identity, discovery, lobbies and invites.** Browse servers as a guest, join a private room by code and replace the invitation provider independently. |
| [**Net 18**](multiplayer-consensus-plan.md#net-18--matchmaking) | **Matchmaking.** Ship configurable queues and party matching. Allow game-defined selection rules or a completely custom matchmaker. |
| [**Net 19**](multiplayer-consensus-plan.md#net-19--standalone-relay) | **Standalone relay.** Forward packets for player hosts and dedicated servers without requiring the other services. Keep authority and routing independent. |
| [**Net 20**](multiplayer-consensus-plan.md#net-20--complete-self-hosted-deployment) | **Deployment proof.** Run the full flow on one VPS with external providers unavailable, including reconnects, host migration, live refereeing and independent headless verification. Recover pending results after a verifier restart. Move one service to a second machine without editing gameplay. |

## `v0.4.3` — Planned

### Secure connections and player hosting

Developers can allow [hosting on a player's device or running a community server](multiplayer-consensus-plan.md#who-can-host) independently per playlist. A game can allow both for friends and reserve ranked play for trusted servers. Direct and relayed connections follow the same hosting rules.

**For agents implementing Net 21–28.** Treat ping pong as one example. Keep new services independent of paddle fields and the four-seat limit. Read the [input contract](multiplayer-consensus-plan.md#net-29--game-defined-inputs-and-commands) and [room capacity requirements](multiplayer-consensus-plan.md#net-30--larger-multiplayer-sessions) before adding packet, lobby or replay formats.

**Across Net 21–36.** Apply [Decision 30 on modular multiplayer](multiplayer-consensus-plan.md#modular-multiplayer) as each system ships. Provide first-party defaults, documented replacement interfaces and conformance tests. Start with transport and relay in Net 21 and 28. Check required capabilities in Net 25 and run mixed implementations through Net 27. Report which guarantees hold, including deterministic replay and rollback.

| Step | Outcome and evidence |
| --- | --- |
| [**Net 21**](multiplayer-consensus-plan.md#net-21--secure-multiplayer-by-default) | **Secure multiplayer by default.** Require encrypted, authenticated connections and individual seat authorization for public play. Support self-hosted and custom providers. Keep Development local. Prove direct and relayed play, reconnects and host migration without a downgrade. |
| [**Net 28**](multiplayer-consensus-plan.md#net-28--automatic-connectivity) | **Automatic connectivity.** Default new projects to Auto. Offer Direct only, Relay only and Custom. Prove that two friends on separate networks can join by invite without port forwarding, then recover from a route change mid-match with the same seats and score. |

**Release check.** Connect two installed clients on different networks by invite. Test player hosting and community servers separately, together and with both disabled. Confirm that an invite or direct address cannot bypass a ranked playlist's server rules. Switch to a self-hosted relay during a rally and preserve the host, seats and finalized history.

## `v0.4.4` — Planned

### Lobbies, spectators and compatibility

| Step | Outcome and evidence |
| --- | --- |
| [**Net 22**](multiplayer-consensus-plan.md#net-22--dynamic-joining-and-lobby-queues) | **Dynamic joining and lobby queues.** Let games switch among Closed, Immediate, Safe point, Replacement and Custom during play. Prove [King of the Court](multiplayer-consensus-plan.md#king-of-the-court) in one persistent room. Spectators can queue while watching, take the next turn and return to watching without reconnecting. |
| [**Net 23**](multiplayer-consensus-plan.md#net-23--spectator-modes-and-permissions) | **Spectator modes and permissions.** Combine Live, Delayed, Restricted, Free camera, Director and Custom views. Let games set capacity, camera access and rewind rules. Prove that a queued viewer can take a turn without exposing hidden or delayed play. |
| [**Net 25**](multiplayer-consensus-plan.md#net-25--version-and-content-compatibility) | **Version and content compatibility.** Developers choose Strict, Gameplay compatible (default) or Custom per playlist and decide whether to offer approved community downloads. Explain mismatches before play and preserve each replay's original requirements. |

**Release check.** Run King of the Court across compatible builds. Let a queued spectator take the next turn without reconnecting. Explain an incompatible content pack before the seat changes hands.

## `v0.4.5` — Planned

### Bandwidth, server capacity and testing

| Step | Outcome and evidence |
| --- | --- |
| [**Net 24**](multiplayer-consensus-plan.md#net-24--bandwidth-management) | **Bandwidth management.** Default to Hybrid with Automatic and Manual options. Set budgets per player, spectator and room. Use `myaku net bandwidth` to explain traffic, recommend changes and estimate hosting costs. Test congestion and recovery without altering finalized gameplay. |
| [**Net 26**](multiplayer-consensus-plan.md#net-26--server-lifecycle-and-autoscaling) | **Server lifecycle and autoscaling.** Support Persistent, On-demand (default), Match-based and Custom rooms in one process. Prove independent recovery, optional autoscaling on self-hosted or provider infrastructure and graceful shutdown without interrupting active matches. |
| [**Net 27**](multiplayer-consensus-plan.md#net-27--network-testing-and-load-testing) | **Network testing and load testing.** Run the same creator game scenario in memory, in local processes and across machines. Give developers, CI and agents one CLI and MCP workflow for reproducing failures. Measure hundreds of concurrent headless players across rooms. |

**Release check.** Run the same doubles scenario in memory, in local processes and across machines. Measure concurrent players, room costs and replay correctness while adding and retiring servers.

## `v0.4.6` — Planned

### Game-defined inputs and larger matches

| Step | Outcome and evidence |
| --- | --- |
| [**Net 29**](multiplayer-consensus-plan.md#net-29--game-defined-inputs-and-commands) | **Developer-defined inputs and commands.** Generate defaults from typed Blood declarations. Allow independent overrides for encoding, precision, prediction, late or missing inputs, buffering, validation and command permissions. Preserve replay and diagnostics. Move table aim and swings into the ping-pong example. |
| [**Net 30**](multiplayer-consensus-plan.md#net-30--larger-multiplayer-sessions) | **Larger multiplayer sessions.** Developers set capacity per playlist independently of local controllers, spectators and queues. Benchmark their game and recommend a count without enforcing it. Target 64 active players in one match and prove larger rooms work across the protocol. |

**Release check.** Build an external racing game using the installed SDK. Run the same rules offline, player-hosted, in neutral Consensus and on a dedicated referee. Replay a 12-driver race with a disconnect and a one-shot command. Add a new control without changing engine code. Run the separate 64-seat capacity test and keep the original singles and doubles tapes passing.

## `v0.4.7` — Planned

### Corrections, late joins and live editing

| Step | Outcome and evidence |
| --- | --- |
| [**Net 31**](multiplayer-consensus-plan.md#net-31--visual-correction-smoothing) | **Visual correction smoothing.** Adapt to latency, jitter and correction distance by default. Let developers tune, replace or disable smoothing at runtime per object, component, player or situation. Measure added visual delay and verify unchanged simulation results and cue counts. |
| [**Net 32**](multiplayer-consensus-plan.md#net-32--verified-late-joining) | **Verified late joining.** Choose full replay, verified checkpoints or an explicitly trusted fast join. Show progress and enforce the required evidence before granting control. |
| [**Net 35**](multiplayer-consensus-plan.md#net-35--multiplayer-live-editing) | **Multiplayer live editing.** Give collaborators and AI agents scoped, revocable permissions in the lab. Extend tuning and Blood code edits to assets, UI, maps, entities, physics and validated state migration. Explain when a change can run live, needs a synchronized pause or migration, or requires a restart. Keep editing out of shipping players. |

**Release check.** Change ball spin by 15% during a two-client playtest with a referee. Force a correction across the edit, join a third client, undo the change and reproduce the result from the recorded revisions. Add stamina to existing players and replay across the migration. Prove that a failed build or migration leaves everyone on the previous revision.

## `v0.4.8` — Planned

### Selective prediction and private state

| Step | Outcome and evidence |
| --- | --- |
| [**Net 33**](multiplayer-consensus-plan.md#net-33--selective-prediction) | **Selective prediction.** Let developers choose full, owned, nearby, delayed or custom prediction for supported sessions. Measure rollback work and correction cost as objects cross the prediction boundary. |
| [**Net 34**](multiplayer-consensus-plan.md#net-34--hidden-state-and-visibility) | **Hidden state and visibility.** Give a trusted authority control over per-player, team and spectator data. Prove private hands stay private across joins, rewinds, reconnects and replay exports. |

**Release check.** Compare prediction modes on the race. Run a private card game with a dedicated authority, inspect each recipient's data and prove that full-world Consensus refuses the incompatible session before play.

---

## Candidate — `Observe 02–04`

### Player-perspective semantic senses

Myaku already provides screenshot-free authoring and debugging observation through [`pkg/observe/visibility.blood`](../pkg/observe/visibility.blood) (`128×72` object-ID + depth readback), [`myaku.scene.digest`](../pkg/myaku_mcp/engine_ops.blood), [`pkg/observe/digest.blood`](../pkg/observe/digest.blood), [`pkg/gameplay/focus.blood`](../pkg/gameplay/focus.blood), [`pkg/gameplay/interact.blood`](../pkg/gameplay/interact.blood), and `myaku qa`. Those surfaces are intentionally **omniscient** for authoring, physics debugging, and causal proofs. This candidate adds a strictly **player-knowledge** view on top so coding agents can playtest discoverability, navigation, and interaction loops without screenshots—and without cheating via god-view scene dumps.

| Internal Step | Shippable outcome | Exit evidence |
| --- | --- | --- |
| **Observe 02** | Opt-in affordance & visibility contract (`Senses`) | Pure-Blood opt-in descriptor hook on `project` / `gameplay` exposing per-entity `{ name, state, can: [{ verb, action, reach, near, lacks }], focused, secret }` without mutating simulation state. Keep separate 2D (screen-plane) and 3D (camera-frustum) perception adapters over the `128×72` visibility/depth pass, adding bearing, distance, occlusion, edge-clipping, light/contrast legibility (`dim` / too small without leaking names), HUD text readback from `gameui`, and recently emitted audio cues. Strictly withhold unseen and `secret` items from the player view; expose god-view data only under an explicit `--all` / test-only flag. |
| **Observe 03** | Semantic play driver & canonical v2 tape emission | Add `myaku sense` (CLI + JSON) and `myaku.observe.senses` (Code Mode MCP) supporting turn-by-turn semantic orders (`look`, `face NAME`, `go NAME`, `<verb> <target>`, `--map` seen-so-far mental map, `--find NAME`, `--try` control probing). Every order drives real player actions through the simulation step and records a deterministic canonical v2 `ProjectTickInputTape` with per-step diffs (`changed`, `newly_seen`, `heard`) and explicit `unknown` disclaimers (colour, materials, animation polish still require `render.shot` / `look compare`). |
| **Observe 04** | Blind playtest & parity verification | Prove on both a 2D kit and a 3D scene that an agent using only player-POV `sense` discovers a hidden/locked objective, resolves its prerequisite (`lacks`), and emits a v2 tape that replays bit-identically in `myaku play --headless` and `--strict-pak` `myaku-player`. Verify every output tags *Structural* (declared affordances) vs. *Observed* (visibility, legibility, HUD/audio readback) evidence separately, and prove zero `observe`/sense symbols leak into `myaku-player`. |

**Release criteria.** Reading senses must never mutate world state or alter `state_hash()`. Keep 2D and 3D spatial perception adapters cleanly separate, keep all analysis/driver code in `pkg/observe`, `pkg/lab`, and `pkg/myaku_mcp` (excluded from shipping `myaku-player` allowlists), and require recorded tapes to pass standard `ProjectTickInputTape` replay verification.

## Demand-driven engine scaling (`v0.4.0+`)

Additional engine scaling and ecosystem work is scheduled only as real games hit measured triggers.
- [**Net 36**](multiplayer-consensus-plan.md#net-36--world-streaming-and-sharding) — Stream regions of a persistent world. If a measured single-server limit remains, move authority between self-hosted servers and prove cross-boundary actions, recovery and replay against the single-server reference.
- Cook-time mesh LODs, vertex-cache reordering, GPU compressed textures (BC5/BC7), mip residency streaming, and transfer memory budgets (gated on real VRAM/bandwidth measurements).
- Physics scaling upgrades (`MeshBVH` static `.glb` colliders, persistent broadphase, pruned CCD, compound shapes) validated against brute-force deterministic references.
- Pure-Blood compressed streaming audio codecs, tiled polygon navmesh + additive sub-scene streaming, full Unicode/CJK/RTL shaping & IME, and Studio 2D editor parity.
- Official Myaku asset packs and community pack registry/marketplace (built on `pkg/plugin` `ContentOnly` + `myaku.lock`; deferred until external creators pull for them).

## Engineering constraints

The [architecture](architecture.md) and [repository rules](../AGENTS.md) apply throughout. Keep one pure simulation step, first-party code in Blood, SDL3 inside `pkg/platform`, and separate 2D and 3D systems. Use typed pools, zero-allocation hot kernels, strict floating-point determinism and explicit 16-byte `std140` push layouts. Keep lab code out of the player and Bloodshot and Baku out of runtime dependencies. Label structural, observed and causal evidence separately.
