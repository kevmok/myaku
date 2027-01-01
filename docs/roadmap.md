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
| `v0.4.0` | Reserved for the next major engine milestone once `v0.3.4`–`v0.3.9` are battle-tested by real external games. Cooking, streaming, physics scaling, typography, and pack/marketplace ecosystem work remain demand-driven. |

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

| Internal Step | Shippable outcome & exit evidence |
| --- | --- |
| **Net 01** | **Two-seat local authoritative `MemoryNet` session:** versioned v2 inputs (including pointer/aim mapping), bounded state schema, and deterministic multi-seat replay. |
| **Net 02** | **Protocol chunking, snapshot-ack & Tear regression:** 1,200 B fragmentation, independent ack channel, and Tear shrinking handshake/drop/reorder races over the real session. |
| **Net 03** | **Multi-seat lobby & reconnect lifecycle:** join/leave/ready/disconnect grace recovery and adaptive jitter/lead estimation on `MemoryNet`. |
| **Net 04** | **Honest transport capability boundary & secure dev UDP:** NAT port-rebind handling, epoch retry, join token, and explicit unavailable GNS status with zero silent UDP downgrade. |
| **Net 05** | **Optional native GNS transport binding:** feature-gated direct Blood FFI to a prebuilt flat GNS API strictly inside `pkg/platform/` (zero handwritten first-party C shim). |
| **Net 06** | **Native GNS reliability, disconnect & framing checks:** verified reliable/unreliable lanes, clean disconnect, and fault recovery on supported desktop builds. |
| **Net 07** | **Narrow two-player WAN match & link-cut recovery:** proven remote connection, 5 s link-cut recovery, and matching replay with explicit connectivity model (relay, general replication, rollback, and browser networking stay separate). |
| **Net 08** | **`myaku net host` / `join` CLI & external-game multiplayer proof:** run an external creator two-player match cleanly from installed binaries without a checkout. |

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
| **Procgen 01** | Pure-Blood SDF auto-rig and auto-skinner (authoring in `pkg/studio`, surface extraction in `pkg/procgen`) | Optional Blender-free creature sculptor: take an SDF + limb zones + body lines → auto-generate skeleton, skin weights, and `MultiGait`-compatible rigged `.glb` passing `myaku temporal --quality-audit`. |

### `v0.3.9` — Creator Verification, Hardening & Specialized Workflows

| Internal Step | Shippable outcome | Exit evidence |
| --- | --- | --- |
| **Verify 01** | [Bounded invariants](verify-invariants.md) and [Studio CPU traces](studio-history.md#export-a-chrome-or-perfetto-trace) | Add Blood `pkg/verify` property and model-check tests across `pkg/world`, `pkg/phys2`/`phys3`, `pkg/author`, and `pkg/net`; add Chrome/Perfetto JSON trace export from `pkg/observe/prof_ring.blood` (zero player bloat). |
| **Studio 15** | [Hybrid animation handoff](hybrid-handoff.md) | Match a moving 3D shot to sprite combat and back with stable facing, foot placement, weapon tips, and one contact event (keeping `phys2`/`phys3` cleanly separate). |
| **Studio 16** | [AI creator verification](creator-trial.md) | Reproduce a requested action, one protected revision, and offline delivery from an installed external project (with and without optional generators). Publish failures, timing, and quality evidence. |

---

### Demand-driven engine scaling (`v0.4.0+`)

`v0.4.0` stays reserved until `v0.3.4`–`v0.3.9` are proven by real external games. Additional engine scaling and ecosystem work is scheduled only as real games hit measured triggers:
- Cook-time mesh LODs, vertex-cache reordering, GPU compressed textures (BC5/BC7), mip residency streaming, and transfer memory budgets (gated on real VRAM/bandwidth measurements).
- Physics scaling upgrades (`MeshBVH` static `.glb` colliders, persistent broadphase, pruned CCD, compound shapes) validated against brute-force deterministic references.
- Pure-Blood compressed streaming audio codecs, tiled polygon navmesh + additive sub-scene streaming, full Unicode/CJK/RTL shaping & IME, and Studio 2D editor parity.
- Official Myaku asset packs and community pack registry/marketplace (built on `pkg/plugin` `ContentOnly` + `myaku.lock`; deferred until external creators pull for them).

## Engineering constraints

The [architecture](architecture.md) and [repository rules](../AGENTS.md) apply throughout. Keep one pure simulation step, first-party code in Blood, SDL3 inside `pkg/platform`, and separate 2D and 3D systems. Use typed pools, zero-allocation hot kernels, strict floating-point determinism and explicit 16-byte `std140` push layouts. Keep lab code out of the player and Bloodshot and Baku out of runtime dependencies. Label structural, observed and causal evidence separately.
