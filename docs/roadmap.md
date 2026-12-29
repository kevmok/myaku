# Myaku (脈) engineering roadmap

| Release | Scope |
| --- | --- |
| `v0.3.1` | Shipped together on macOS Apple Silicon. Engine fixes, gameplay, animation, Studio, rendering, audio, networking and player parity share one release. |
| `v0.3.2` | Smooth Baku character bodies & rigs, first-class bone sockets, `HumanoidMap` gait wiring, hardened drop-in glTF import, controller motion signals, charge/guard timing primitives, mesh-first HDR VFX and standalone Studio VFX Test Floor. |
| `v0.3.3` | AI-first end-to-end game authoring (116 Code Mode MCP ops across 23 namespaces), One Executable Game contract (`myaku.project.{apply,run}` + `--strict-pak` player), unified VFX Studio × `v0.3.2` HDR shells/flipbooks/`AuditionTake`, declarative audio/UI/2D authoring, and gameplay-core + game-feel primitives. |
| `v0.3.4+` | GPU vertex-delta skinning for morph targets, stabilization, polish, performance work and showcase games. |
| `v0.4.0` | Cross-Platform Public Launch with native macOS, Linux, Steam Deck and Windows distribution. |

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

## `v0.3.3+` — Stabilization, polish and showcase games

Use complete showcase games to find problems that small fixtures miss. Prioritize reproducible failures, replay compatibility, frame pacing, controller navigation, save recovery, network resilience and clearer authoring feedback. Keep a failing input tape or scene with each fix.

### Character course

Use one 3D course to compare heavier acceleration and braking, cinematic camera inertia and an inexpensive knockdown or death response. Keep the character, inputs and tick rate fixed. Test each option independently against the default. Record stopping distance, foot slip, wall clearance, camera recovery, ragdoll cost and replay hashes.

## `v0.4.0` — Cross-Platform Public Launch

Native distribution beyond Apple Silicon remains planned. Browser exports are available now through `tools/export_web.sh` and `tools/export_web3d.sh`.

1. **macOS.** Build Universal arm64 and x86_64 binaries against a pinned SDL3 framework. Sign, notarize and staple the app and disk image.
2. **Linux and Steam Deck.** Cook Vulkan SPIR-V offline, validate Mesa and Steam Runtime compatibility, check the shared-library allowlist and package a Steam depot and AppImage. Run the handheld checks on hardware.
3. **Windows.** Cook D3D12 DXIL offline, ship with SDL3.dll and a static CRT, and sign the executables.
4. **Assets and delivery.** Optimize mesh LODs and vertex ordering at cook time. Prioritize small mip levels during streaming, budget transfer memory, capture reproducible crash bundles and check compressed WebAssembly sizes and artifact provenance.

## Engineering constraints

The [architecture](architecture.md) and [repository rules](../AGENTS.md) apply throughout. Keep one pure simulation step, first-party code in Blood, SDL3 inside `pkg/platform`, and separate 2D and 3D systems. Use typed pools, zero-allocation hot kernels, strict floating-point determinism and explicit 16-byte `std140` push layouts. Keep lab code out of the player and Bloodshot and Baku out of runtime dependencies. Label structural, observed and causal evidence separately.
