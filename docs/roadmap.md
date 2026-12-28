# Myaku (脈) — Engineering Roadmap (`v0.3.x` → `v0.4.0`)

> **Living Roadmap** distilled from the 52-brief SOTA literature corpus (`R01`–`R52`) and four cross-checked architectural syntheses (`SYN-1`–`SYN-4`), verified directly against the live Myaku codebase on Blood `0.0.25` + SDL3 GPU.
>
> **Versioning Philosophy:** Keep iterative engine hardening and out-of-the-box game-building systems on the **`v0.3.x`** line (`v0.3.1`, `v0.3.2`, `v0.3.3`, `v0.3.4`, `v0.3.5`, `v0.3.6`, `v0.3.7+` as needed). Reserve **`v0.4.0`** strictly for the **Cross-Platform Public Launch** milestone (macOS Universal notarized `.app`/`.dmg`, Linux/Steam Deck `SPIR-V` + `steamrt4`, Windows `DXIL` + `/MT` static CRT + signing, cook-time mesh optimization, and mip-tail streaming).
>
> **Non-Negotiable Invariants:** Every item below strictly obeys [AGENTS.md](../AGENTS.md): one pure `step(mut world, inputs_for_tick) -> events`, 100% pure Blood, SDL3 isolated inside `pkg/platform/`, 2D (`phys2`/`space2`/`anim2`) and 3D (`phys3`/`space3`/`motion`) cleanly separated, `@derive(std.SoA)` pools + `@budget(max_heap_allocs: 0)` hot kernels + strict IEEE-754 determinism (`!calls_libm`), `myaku-player` vs. `myaku-lab` symbol isolation, zero runtime dependency on Bloodshot/Baku, and explicit `.Structural` / `.Observed` / `.Causal` evidence tags.

---

## Shipped Baseline (`v0.3.0`)

Already merged, verified, and released in `v0.3.0`:
- Zero-mocap V2 procedural bipedal gait (`pkg/motion/gait.blood`, `spring.blood`) + active-rocker `SlopeFootIkState` (`0.0005–0.0013 mm` sole clearance) + `LocomotionFsm` hybrid backend (`.BakedClips` / `.ProceduralGait`) + `MAX_JOINTS = 128` CPU/GPU skinning + Quaternius UAL1 / KayKit retarget presets.
- Data-oriented `pkg/fsm` (`clz`-LCA, pushdown stack, history `H`/`H*`, hitstop-safe cancel windows, 11-check linter, Mermaid/DOT).
- Two-tier `pkg/plugin` (10-phase static Blood DAG + deterministic sandboxed Lua 5.1 mods with per-mod `SipKey`, isolated `SeededRng`, fuel metering, atomic rollback) + `pkg/tags` (Euler-tour `TagId`, `TagBits256`, 5-stage `DamageContainer`).
- `pkg/char` stair/platform/push fixes, `core.snap_frame_dt_ns`, `vfx3d` analytic curl noise + velocity streaks, `pkg/tilemap` 16→6 Dual-Grid wired to `phys2/internal_edges.blood`, rollback-safe triggers + swept hitboxes.
- Zero-extra-uniform-byte Metal shader upgrades (micro-shadowing, 4-wave Gerstner + Jacobian foam + RGB Beer-Lambert water, 1-slider Time-of-Day + clouds/stars, Mikkelsen hex-tiling, `C¹` soft particles).
- Progressive `--help`, `myaku doctor`, Elm-style diagnostics, 56-op Code Mode MCP (`scene.spawn`, `place_on`, `align_flush`, `scene.digest`, `observe.digest`), Studio Time-of-Day + 9-mood Gait Workbench, `SDL_GetBasePath`/`pref_path` auto-`.mpak`, `myaku-player --version`, linear music crossfades + speaker-latency `AudioClock`, `pkg/core/stick.blood`, Pure-Blood CPU LDR-FLIP (`pkg/observe/flip.blood`), fixed `1/60 s` browser WASM parity + `instantiateStreaming`, GitHub Actions CI/Release workflows, and `docs/cheatsheet.md`.

---

## `v0.3.1` — P0 Correctness, Wiring & Authoring Polish

Surgical P0 bug fixes and wiring gaps audited directly against `v0.3.0`:

### Track 1 — 5 Verified `pkg/phys3` Joint & Active-Ragdoll Fixes (`D01–D05`, `D12a`)
- **`D01` (`pkg/phys3/joints.blood`):** Add `MotorMode3D.PositionAndVelocity` + `Motor3D.target_rate: f32` (clamped `±25 rad/s`), passing `bias = bias_rate * err - motor.target_rate` in `prepare_motor_angular` and prismatic motors (~30× tracking lag improvement: `~15° → 0.5°`).
- **`D02` (`pkg/phys3/joints.blood`, `solver.blood`):** Clamp `harmonic_softness` frequency to `min(frequency_hz, 0.25 / h)` (Box2D v3 `b2MakeSoft` stability ceiling).
- **`D03` (`pkg/phys3/joints.blood`):** Clear stale `warm[]` impulse slots (`warm[2]` hinge, `warm[0..2]` swing-twist, `warm[5]` prismatic) when `motor.mode` changes in setters (zero phantom kick on anim↔ragdoll transitions).
- **`D04` (`pkg/phys3/joints.blood`, `broadphase.blood`, `world.blood`):** Add `collide_connected: bool = false` on 3D joint defs + preallocated sorted excluded-pair filter in `StepScratch` / `may_collide` (kills adjacent-socket ragdoll crackle while preserving limb-vs-torso self-collision).
- **`D05` (`pkg/phys3/joints.blood`):** Clamp `.Position`/`.PositionAndVelocity` motor targets into `JointRange` and swing cone ellipse `(sy/swing_y)^2 + (sz/swing_z)^2 <= 1` before emitting rows (stops motors fighting limits and tripping `BreakRule3D`).
- **`D12a` (`pkg/phys3/joints.blood`):** Add sleep-compatible mode in `correct_sockets` so resting limp ragdolls can sleep instead of `hold_island` forever.

### Track 2 — Input Stick Wiring, N-Deep Modal Focus & Net Handshake Hashes (`P0-8`, `D06`, `D12b`, `B16`)
- **Wire `pkg/core/stick.blood` into `pkg/platform/input.blood`:** Replace independent per-axis `STICK_DEADZONE = 0.15` (`stick_amount`) with `core.shape_stick` (`ScaledRadial`, `deadzone = 0.20`, unit-disc clamp), and replace per-axis keyboard+stick sum/clamp (`+41%` diagonal speed bug) with unit-normalized digital input + `analog_priority = 0.30` merge.
- **Fix `pkg/gameui` 1-deep modal focus stack (`D06`, `pkg/gameui/state.blood`):** Replace single `saved_focus` + `modal_open` transition with a bounded N-deep `modal_stack: Vec<ModalFocusFrame>` keyed by `input_root(t)` changes so nested modals restore focus cleanly all the way down.
- **Multiplayer handshake hashes (`D12b`/`B16`, `pkg/net/wire.blood`, `session.blood`):** Add `fsm_hash`, `sim_plugin_set_hash`, `tags_hash` (hard match with `RejectReason.FsmHashMismatch` / `PluginMismatch` / `TagTableMismatch`) and advisory `presentation_plugin_hash` to `HandshakeInfo` and `validate_handshake`.

### Track 3 — Zero-Alloc Core Hashing, Camera Hash/`TraumaState`, & `inertial.blood` Fixes (`D10`, `D11`, `D12c`)
- **Shared zero-alloc FNV-1a (`pkg/core/hash.blood`):** Promote canonical `@budget(max_heap_allocs: 0)` FNV-1a helpers (`fnv1a_u8/u32/u64/f32/bool/bytes`, normalizing `-0.0 → +0.0` and canonical NaN) for reuse across `cam`, `motion`, `fsm`, and `net`.
- **Camera hash & live `TraumaState` (`pkg/cam/rig.blood`, `pkg/cam/trauma.blood`):** Rewrite `CameraRigState.state_hash` to use zero-alloc `core.hash` FNV-1a (eliminating `hash_text(s.to_json())` heap allocations); replace `std.f32.exp` in `damp_point` with pure-IEEE `fast_negexp`; support 2D shot roll (`angle_deg`); add render-only `TraumaState` (Eiserloh `trauma²`/`trauma³` + 1D gradient Perlin + Nijman damped 3D directional recoil kick).
- **`pkg/motion/inertial.blood` (`D10`):** Replace `std.f32.exp` in `coast()` with pure-IEEE `fast_negexp` (`!calls_libm`), and add opt-in `include_root: bool = false` for smooth ragdoll→get-up root reconciliation.

### Track 4 — JSON Schemas, Relational `sim.expect`, Batched MCP & Onboarding Polish (`B03–B06`, `B09–B10`)
- **IDE JSON Schemas (`B10`):** Support optional `"$schema"` on `Scene2D`, `Scene3D`, and `Prefab3D` under `deny_unknown_fields` (preserving byte-identical encode when omitted), derive `std.JsonSchema` (with `Presentation3D` via `Presentation3DWire`), emit `schemas/{scene2d,scene3d,prefab3d}.schema.json` via `myaku schema`, and wire `.vscode/settings.json`.
- **Relational `sim.expect` (`B09`, `pkg/author/reload.blood`):** Add `on-top-of A B [SLACK]`, `flush A B AXIS [SLACK]`, `clearance A B MIN`, `not-penetrating A B [MAX]`, `in-frame A [MARGIN]`, and `settles-by A TICK`.
- **AI Authoring Polish (`B06` / `R25`):** Add rotation (`yaw_deg`/`qx..qw`) & scale support on `scene.spawn` / `EntityPatch3D`, batched `myaku.scene.apply` with `protect` immutable-entity guards + atomic rollback, and `myaku.scene.frame_camera` (MCP `tools/list` stays strictly 3 tools).
- **Onboarding & Examples (`B03–B05`):** Zero-flag `myaku studio [SCENE]` (loopback HTTP + `0600` `.myaku/studio.token`), `myaku examples [list|run|copy]`, and "Gorgeous Frame 1" daylight/sky/camera fallback logged as `[Structural]`.

---

## `v0.3.2` — Animation, Game Feel & Gameplay Cameras (`SYN-1`)

**Implemented on the v0.3.2 integration branch.** See the [playable controls, package guides and Metal review commands](animation-and-feel.md). Release and tagging are separate.

The 2D and 3D tracks share fixed ticks and event semantics. The defaults favor responsive, stylized movement, quick camera recovery, restrained shake and active balance with recoverable falls. The [3D follow-up](#3d-follow-up-after-v032) will compare the alternatives on a separate character course.

- **Out-of-the-Box Feel Kit (`pkg/feel/`):** Pittman `JumpTuning` (derive gravity & impulse from exact jump height/time) + 4 platformer presets, `ForgivenessState` (coyote time + jump buffer + corner correction with `JumpTrigger` provenance in `why`), and `ImpactFeel` weight table wired to `cam.TraumaState` + hitstop.
- **Gameplay Camera Brain & Rigs (`pkg/cam/`):** Cinemachine-style priority `CameraBrain` reusing `SwingPlan`, `FramingZone2D` (deadzone + platform snap + dual-forward-focus), 3D `SpringArmConfig` (spherecast + 4 whiskers + fast-in/slow-out), and `LockOnConfig`.
- **5-Line `AnimStack` & Locomotion Warping (`pkg/motion/`):** 128-bit `JointMask { lo: u64, hi: u64 }`, marker-based `SyncGroup`, Local/Mesh masked & additive layers, per-layer `DeadBlendState`, Stride Warping, Orientation Warping (90° anti-flip), and Root Yaw Offset (`locomotion_warp.blood`).
- **Universal Humanoid Retargeting (`pkg/motion/humanoid.blood`, `pkg/observe/retarget.blood`):** 56-slot heuristic auto-mapper (Mixamo/UE5/VRM/Godot/Rigify/Quaternius/KayKit) + rest-pose silhouette canonicalization (`a_j = shortest_arc(d_dst, r_face * d_src)` curing T-pose↔A-pose & `-Z`↔`+Z` flips).
- **Upper-Body Life, Multi-Leg IK & Active Ragdolls (`pkg/motion/`, `pkg/phys3/`):** Hierarchical look-at (soft cone clamp + top-down half-life lead), asymmetric breathing, hit-reaction springs, weapon sway/recoil, hand-on-wall IK (`upper_body.blood`); Hildebrand quadruped / hexapod / arachnid / $N$-leg lockout IK (`multi_gait.blood`); 16-body active ragdoll + capture-point stumble/balance ladder + chordal get-up (`ragdoll.blood`, `balance.blood`, `getup.blood`).
- **Stylized Face/Lip-Sync & 2D Procedural Animation (`pkg/motion/face.blood`, `pkg/audio/viseme.blood`, `pkg/anim2/`):** Decoupled 2D UV-atlas face tiles + integer-tick blinks/saccades + 4-biquad formant lip-sync; separate 2D `pkg/anim2` (unit-complex transcendental-free 2-bone IK + FABRIK, tick-counter `FlipSheet2D` + Aseprite import, Celeste `chain2.blood` hair/scarves, `GhostTrail2D`/`Ribbon2D`, `Batch2D` extensions).

### 3D follow-up after v0.3.2

Schedule this as a separate track once the default feel has been reviewed. Start with a 3D character course covering acceleration, braking, reversal, target changes, wall clearance and combat impacts. Reuse the same course, character, inputs and simulation rate for both takes.

- **Heavier movement.** Add an opt-in profile with slower acceleration, longer braking distances, momentum through turns and stronger weight transfer. Match foot plants to actual travel.
- **Cinematic camera.** Add independently selectable follow inertia, longer framing transitions and stronger impact kicks. Keep collision pull-in immediate, support reduced shake, and keep presentation offsets out of aiming and simulation hashes.
- **Simple knockdown and death.** Add a low-cost response that skips active balance. A knockdown settles before a clearance-checked get-up. A death stays limp and can sleep. Allow each character to choose its response independently of camera and movement.
- **Review.** Compare side-by-side Metal clips and a playable A/B toggle. Record stopping distance, camera recovery time, foot slip, wall clipping, ragdoll cost and replay hashes. Changing one option must leave the other defaults intact.

---

## `v0.3.3` — Gameplay Kits, Level Authoring & Studio Power Tools (`SYN-2`)

*Recommended execution: dedicated T3 orchestrator thread using `SYN-2-plugins-dx-authoring.md`.*

- **Orthogonal Gameplay Kits (`pkg/gameplay/`):** Six rollback-clean integer-tick primitives (`StatLedger`, `EffectSet`, `Container`, `Focus`, `Flow`, `Ledger`), five JSON-schema content tables (`ItemDef`, `LootTable` + pity, `Recipe`, `QuestDef`, `CurveTable`), `SpawnDirector` (L4D intensity + RoR2 credits), `Progression`, and `InputFrame.action_bits: u32` + `ActionMap`.
- **7 Playable Starter Templates & First-Party Kits:** `toy2d`, `platformer2d`, `topdown2d`, `arcade2d`, `sandbox3d`, `cozy3d`, `character3d` (`myaku new --template ...`) with verified headless vertical-slice scenarios.
- **Level Authoring & Greybox Ergonomics (`pkg/greybox/`):** Golus `fwidth` anti-aliased triplanar grid shader (`0.25m/1m/4m` + slope warning tint), `metrics_zoo3d.json` + `myaku metrics audit`, Valve 220 convex half-space CSG brushes, Yuksel centripetal Catmull-Rom + Wang RMF splines, `smin` terrain carving, and Bridson $O(N)$ scatter.
- **Studio Power Tools & Extensibility (`pkg/studio/`, `pkg/draw/`, `pkg/lab/`):** Full plane/ring/scale/`G`/`R`/`S` gizmos, vertex-pulled `TriangleList` dual-pass X-ray `pkg/draw/debug_draw.blood`, 16-byte zero-alloc `ProfRing` micro-flamegraph, 3-tier geometric checkpoint ring (`K0=4, K1=30, K2=300`) + SoA 64B XOR deltas + Bret Victor ghost trajectories, `myaku.ext.<plugin_id>.*` Code Mode plugin op registration + JSON Schema/UI Schema Studio drawers, Prefab Variants v2 (LIVRPS 8-level stack + `EditImpact` InPlace/Respawn), and semantic 3-way `myaku merge-scene`.

---

## `v0.3.4` — Rendering, VFX, Procedural Worlds, Physics Toys & Destruction (`SYN-3`)

*Recommended execution: dedicated T3 orchestrator thread using `SYN-3-rendering-physics-world.md` (with visual Metal render passes & GIF reviews).*

- **Modular Destruction (`pkg/destruct/`):** Widen `phys2` narrowphase to 8-vert `Shape2D.Poly` + expose existing 32-vert `Shape3D.Hull` (`phys3/gjk_epa.blood`); pure-IEEE watertight 2D/3D slicing & directed edge-key capping (`geom2`/`geom3`); offline Voronoi/VACD `.mpak` fracture baker + `myaku destruct watertight`; structural connectivity BFS + RFG strata stress/buckling + COM overturning + creak events (`structgraph`); 4-state budgeted `DebrisPool`; opt-in 2D Noita-style `64×64` dirty-rect checkerboard `ca2` falling-sand debris sink; command-stream netcode.
- **Rendering & 1-Click NPR Art Direction (`pkg/draw/`, `shaders/src/`):** Reverse-Z Infinite perspective (`D32Float`, `near→1, ∞→0`), 1-click `StylePreset` (`AnimeCel` + Face SDF, `Pixel3dCozy` t3ssel8r texel-snap + overscan blit, `LigneClaire` Roberts Cross, `PainterlyOil` anisotropic Kuwahara, `InkHatch`, `Mono1Bit`, `RetroPs1` `noperspective` affine, `DioramaPastel`, `LowPolyFog`), clip-space distance-scaled inverted-hull outlines, IGN dithered stipple LOD + `fwidth` cutout AA, half-res screen-space contact shadows, `WeatherParams3D` (rain porosity/ripples + windward snow), and 4-entity arc-length-preserving foliage bend (`WindInteractUniform`).
- **Modular VFX (`pkg/world/`, `pkg/draw/`, `shaders/src/`):** `TrailPool3D` (camera/fixed/Wang RMF tubes + centripetal Catmull-Rom), parametric 3-row slash arcs (`vfx_arc.blood`), dedicated 64-byte `VfxVertex` + single feature-bitmask `vfx.{vert,frag}.hlsl` uber-shader (erosion, rim burn, gradient LUT, polar masks, MV flipbooks), and Recipe/Look/Set JSON presets.
- **Zero-Asset Procedural Worlds (`pkg/procgen/`):** Flat SDF sculpting AST, chunked Naive Surface Nets + Dual Contouring (3×3 Jacobi QEF), hybrid Space-Colonization / Weber-Penn procedural trees (Pipe Model + Bishop frames + wind weights), Werkkzeug-style deterministic PBR `texgen.blood` (`oak`, `brick`, `rock`, `fabric`, `brushed_metal`), and hard-surface `MeshBuilder` (`bevel_box`, `lathe`, `sweep`, `extrude`) + `mikktspace`.
- **Physics Toys, Traversal & 2D Combat Scale (`pkg/toys/`, `pkg/char/`, `pkg/phys2/`, `pkg/phys3/`):** Clipped 2D/3D buoyancy + CPU-shared Gerstner waves + Kerner drag, Rankine vortices, magnetic fields, conveyors, *Mario Galaxy* priority gravity zones, unilateral grapple/rope with corner wrap, *Portal* $R_y(\pi)$ transforms, arcade raycast vehicles (Pacejka-lite + drift mini-turbo), XPBD unilateral `.Tether` LRA + breakable tension + `SoftCapsule3D`; `pkg/char` `QuakeSource` air-strafing, crouch, swept ledge mantle, swim, and climb; `SpatialHash2D` (10k+ entities) & exact `atan2`-free 2D visibility / symmetric shadowcasting.

---

## `v0.3.5` — Audio, Game UI, Decision AI, Verifiable PCG, Narrative/Saves & Net DX (`SYN-4`)

**Integrated in the v0.3.5 source branch.** The [play and verification guide](playable-showcases.md) covers the two scenes, route browser, network lab and automated QA. Use Blood 0.0.25. This milestone leaves public distribution and platform signing to v0.4.0.

| Check | Reproducible result on macOS arm64 |
| --- | --- |
| [Lantern Crypt](playable-showcases.md#check-a-mid-dialogue-save) | A save with the choice pending at tick 1,247 resumes to byte-identical MSAV at tick 1,533. |
| [Decision AI](decision-ai.md) | Three guardians share a two-token budget. In the drill, changing only HP to 0.2 changes the tick 10 decision from melee to retreat. |
| [Dungeon generation](pcg.md) | Seeds 0–9,999 pass all three gates. Corpus hash `16689796727935703985`. |
| [Handheld preflight](controls-accessibility.md#handheld-audit) | 24 accessibility views and 132 playable menus at 1280×800. Hardware checks and Valve certification remain separate. |
| [Network play](net-play.md) | The 600-tick partition and reconnect recording matches the memory reference. The 96-entity fixtures measure 8.25 B per 2D update and 13.25 B per 3D update, excluding the shared header. |
| [Automated QA](automated-qa.md) | A 216,000-tick soak agrees with a restored twin for every remaining tick. A planted failure shrinks from 338 ticks to 36 and disappears with injection disabled. |

### Implemented systems

- **Procedural Audio, Acoustics & HDR Mix (`pkg/audio/`):** Zero-asset foley/retro synth (`TptSvf`, `ShuffleBag8`, 20-clip footsteps, `ScrapeSynth`, wind/rain/fire/creak, `SfxrParams`), sparse 6/8-ray 10–15 Hz occlusion + 64 KB `HadamardFdn4` Eyring reverb, authored HDR loudness window (`hdr.blood`, `-24 LUFS` cook normalization) + bus snapshots (`normal`, `underwater`, `pause_menu`, `low_health`), declarative `MusicGraph` JSON + sample-accurate `BeatHook` cursors + `BeatAutocalibration`.
- **Juicy UI, Action Input & Accessibility (`pkg/gameui/`, `pkg/core/`, `pkg/platform/`, `pkg/draw/`):** Clay zero-clone `child_pool` + `Grow` layout, Fleury `UiAnimCache` driven by Holden half-life springs, 2D spatial gamepad navigation (cone + edge + W3C overlap + DAS/ARR), brace rich text (`{wave}`, 30 Hz `{shake}`, `{glyph:action}`), behind-camera-safe world waypoints; tick-quantized `TriggerKind`, priority `ContextStack`, 9-tick `InputBuffer`, auto-glyph swapping (`0.50` gate), 8-channel `HapticMixer` (rollback-deduped + focus-loss stop), multi-seat hold-to-join co-op; `core.AccessibilitySettings` + Machado linear-RGB CVD simulation / Fidaner Daltonization + occurrence-deduped closed captions + 360° sound radar + `UiAuditOptions.steam_deck()`.
- **Decision AI & Verifiable PCG (`pkg/ai/`, `pkg/pcg/`):** Attack-Token Coordinator + Q16 `TacticalGrid` influence maps + 256-entry Q16 LUT IAUS + closure-free `BtTree` + explicit-stack forward HTN + 3-stage perception + `myaku ai why --counterfactual`; Dormans lock-and-key mission DAG + Quilez biomes + Spelunky critical-path rooms + 64-bit Bitset AC-3 WFC with Tarjan articulation-point path constraint + trig-free Bridson scatter + 3-level `myaku pcg verify` solvability gate.
- **Narrative, Quests, Sequencer & Crash-Safe Saves (`pkg/narrative/`, `pkg/quest/`, `pkg/sequencer/`, `pkg/save/`):** Ruskin specificity-bucketed barks, flat bytecode dialogue VM (`i18n` `LineKeyId`s), event-sourced out-of-order-safe Quest DAG, `24,000` ticks/s rational timeline sequencer (`1 tick == 2 samples @ 48 kHz`), and chunked atomic `MSAV` saves (`.tmp` → `F_FULLFSYNC` → `.bak` → `rename` → parent `dir_fd` `fsync`).
- **Effortless Multiplayer DX & Automated QA (`pkg/net/`, `pkg/lab/`):** Live `FaultyTransport` over the `NetTransport` service + 1-click `myaku net play --clients 2 --lag 120ms`, declarative `NetSchema` + SoA `dirty_mask` + 32-bit Smallest-Three delta bitpacking (`59 B → 8–16 B/entity`), `ClockNudge`, `CoopTopology`, plus 4-channel state-novelty playtest fuzzing & Zeller `ddmin` tape shrinking.

---

## `v0.3.6` — Stylized Art Direction, Live Procgen MCP & Shipping Player Parity

*Recommended execution: dedicated T3 orchestrator thread branched on top of `v0.3.4` (`pkg/procgen`, `StylePreset`, `vfx`), folding all three tracks into one cohesive release diff.*

- **Track 1 — Stylized `.Toon` Shading & Shared Scene `ArtDirection` Palette (`pkg/draw/`, `shaders/src/`):**
  - Fix [`pkg/draw/pbr_assets.blood`](../pkg/draw/pbr_assets.blood) (`PbrMaterialGpu.from_surface`) so `.Toon` preserves a distinct shading mode inside `PbrRenderer3D` instead of collapsing into `.Lit`.
  - Add a shared scene-level `ArtDirection` uniform block (cool shadow hue-shift tint, warm sun tint, horizon haze tint, foliage translucency, rim highlight, slope-based moss/surface blend) consumed consistently across terrain, foliage, rocks, and characters alongside `v0.3.4`'s `StylePreset`.
  - Support an optional deterministic GPU-evaluated analytic decorative particle lane (seeded from deterministic event birth records `(origin, vel, birth_tick, drag, gravity)`) alongside CPU-simulated gameplay particles.
- **Track 2 — Live Procedural, Style & VFX Authoring in Code Mode MCP (`pkg/codemode/`, `pkg/procgen/`, `pkg/draw/`):**
  - Expose `pkg/procgen` recipes (SDF rocks/cliffs, trees/foliage, `texgen` PBR tiles, hard-surface `MeshBuilder`), `ArtDirection`/`StylePreset`, and `vfx` recipes directly through the 3-tool Code Mode MCP (`search`/`describe`/`execute` Lua 5.1, keeping `tools/list` strictly at 3 tools).
  - Support live in-process parameter permutation & checkpointed A/B sweeps during dev/MCP (zero Blender round-trip) with deterministic cook/cache to `.mpak` for shipping.
- **Track 3 — Shipping Player Visual & Procedural Parity (`apps/player/`, `pkg/draw/`, `pkg/author/`):**
  - Promote `PbrRenderer3D`, HDR sky/bloom/shadows/AO, `ArtDirection`/`StylePreset`, and reusable runtime procedural scene builders out of `apps/lab/` into `pkg/` and wire them into `apps/player/` (upgrading `apps/player/sandbox3d_live.blood` off the basic `Renderer3D`-only path).
  - Strictly preserve zero lab/MCP/Lua/Studio symbols in `myaku-player`, verified via `tools/package_release.sh --verify`.

---

## `v0.3.7+` — Stabilization & Community Iteration Buffer

Reserve `v0.3.7+` for follow-up polish, bug fixes, showcase games, and performance tuning uncovered while building real games with `v0.3.1`–`v0.3.6`, without prematurely burning major/minor version numbers.

---

## `v0.4.0` — Cross-Platform Public Launch & Distribution (Planned)

*Deferred until the `v0.3.x` engine surface stabilizes.*

1. **macOS Universal Signed & Notarized Distribution:** Replace arm64-only Homebrew `libSDL3.0.dylib` (`minos 26.0`) with pinned official Universal `SDL3.xcframework` (`arm64` + `x86_64`), build 2 legs → `lipo` → assemble `Myaku.app` (`SDL_FILESYSTEM_BASE_DIR_TYPE=resource`) → inside-out Developer ID sign once → notarize/staple `.app` → build/notarize/staple `.dmg`.
2. **Linux / Steam Deck & Windows Shipping Targets:** Offline `SDL_shadercross` shader cooking to **SPIR-V** (Vulkan / Mesa RADV) and **DXIL** (D3D12) alongside MSL; Linux `steamrt4` + `glibc 2.28` (`ldd` allowlist gate) plain-dir Steam depot + `.AppImage`; Windows `/MT` static CRT + `SDL3.dll` + Azure Artifact Signing + `/SUBSYSTEM:WINDOWS` console attach.
3. **Cook-Time Asset Optimization & Streaming (`pkg/meshopt/`, `pkg/assets/`):** Pure-Blood QEM LOD simplification, Forsyth 16-entry LRU vertex-cache + overdraw + vfetch repacking; persistent 16–32 MB `SDL_GPUTransferBuffer` upload ring (256 B row / 512 B offset alignment); always-resident `64×64→1×1` mip-tail-first `.mpak` v1 streaming; deterministic crash-replay `.mpak` bundle capture; Brotli `.wasm.br` size gates (`2D <= 150 KB`, `3D <= 320 KB`); SteamPipe depot automation & `actions/attest` provenance.
