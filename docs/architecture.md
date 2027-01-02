# Myaku (脈) — Architecture Blueprint

> **Status:** Living architecture document (Rounds 1–5 complete — ready for Slice 0 prototyping).
> **Scope:** Canonical architecture for **Myaku** (*myaku*, 脈 — "pulse / vein / thread of connection"), an AI-native, 99–100% Blood, 2D + 3D native desktop (Steam-grade) game engine.
> **Provenance note:** Toolchain and package capabilities below were checked against locally installed `blood 0.0.21` and upstream `anomalyco/blood` (`0.0.23`+), `anomalyco/bloodshot`, `anomalyco/Baku`, `anomalyco/tear`, and `typeonce-dev/ritmo` sources. Proposed engine APIs, schemas, budgets, and CLI transcripts are design targets awaiting prototype verification.

---

## Plain-English Overview (How Everything Works)

If you skip all the technical sections below, here is the whole engine in five ideas:

1. **You play it live; the AI investigates *your exact play session*.**
   You open a real desktop window, play around in a 2D or 3D physics sandbox (throwing crates, testing jumps, fighting enemies), and hit pause whenever something feels off. Instead of feeding the AI dozens of screenshots or raw audio files that clog its context, the engine gives the AI compact, structured reports of what actually happened and *why*—then replays your exact recording to prove a fix worked.
2. **100% Blood engine + one thin OS bridge (`SDL3`).**
   Everything *we* write—physics, animation, lighting, audio mixing, multiplayer logic, menus, and AI tools—is written in Blood. Because Mac, Windows, and Linux/Steam Deck all require talking to OS drivers for windows, controllers, speakers, and graphics cards, we connect to one precompiled library (`SDL3`) through thin Blood bindings kept isolated in one folder.
3. **One "Surface" drives look, physics, and sound together.**
   Rather than setting appearance, bounciness, and sound in three separate places, a reusable Surface (like `oak` or `steel`) bundles all three. Switching a crate from wood to steel updates how it looks, how heavy it feels, and how it sounds when dropped.
4. **2D and 3D stay clean and separate where they should, shared everywhere else.**
   A crisp 2D pixel-art game skips 3D lighting and 3D math completely so it stays fast. Both 2D and 3D share the same single window, menus/controller support, sound mixer, save/replay loop, multiplayer foundation, and AI CLI. Display rendering runs at native monitor refresh (120 / 144 / 240+ Hz via interpolation), while physics/rules run on a configurable fixed tick clock (60 Hz default, or 120 Hz per game).
5. **Best-in-class tools around the edges instead of reinventing everything:**
   - **Baku** (headless Blender) builds and bakes 3D models/rigs offline before they enter the game.
   - **Bloodshot** (MIT-licensed Blood film studio) gives us reusable pure-Blood code for meshes, audio, and motion checks—and later can turn recorded game moments into cinematic trailers.
   - **Tear** stress-tests multiplayer and tricky timing bugs by shrinking thousands of random events down to a 5-step repro.

---

## 1. Core Thesis & Non-Negotiable Principles

**Thesis:** Build a real-time 2D + 3D game engine whose primary debugging surface is a **queryable execution trace**. Pixels and speakers are one consumer of the simulation; an AI coding agent is another—and both observe the exact same play session.

### Architectural Principles
1. **One pure simulation core:** Everything orbits `step(mut world, inputs_for_tick) -> events`.
   - Single player feeds local inputs.
   - AI testing feeds scripted inputs.
   - Replay feeds recorded inputs.
   - Multiplayer feeds networked inputs.
   - Rollback restores a checkpoint and supplies corrected inputs.
   - `Tear` controls *when* inputs, packets, and disconnects arrive.
   - The Observer explains *what* changed and *why*.
   - `Bloodshot` can turn recorded performances into offline films/trailers.
2. **100% Blood first-party code:** All engine, physics, animation, rendering, audio mixing, netcode protocol, UI, authoring, and CLI code is written in Blood (tracking latest Blood).
3. **Thin, isolated platform boundaries:** External OS/platform libraries live behind narrow, typed Blood services (`Window`, `Input`, `Draw`, `Audio`, `NetTransport`). Only the `platform/` packages know SDL3 (or Steam networking) exists.
4. **Effectful, safe, and data-oriented:** Exploit Blood's native `needs`/`provide` effects, typed `fails`, zero-GC ownership, `@derive(std.SoA)`, `@derive(std.Json, std.JsonSchema)`, `std.FieldPatch<T>`, `@derive(bind.Pack)`, `@derive(abi.C, abi.Metal, abi.Wgsl, abi.Hlsl)`, and `@budget(max_heap_allocs: 0)`.
5. **Playable sandboxes from day one:** Both a **2D physics sandbox** and a **3D physics sandbox** stay in the repo permanently as interactive playgrounds and regression suites.
6. **Every diagnostic states its evidence level:** Never confuse a static dependency guess with an observed write or a proven causal chain.

---

## 2. Ecosystem Map (`Blood` + `SDL3` + `Baku` + `Bloodshot` + `Tear`)

```text
                        OFFLINE ASSET WORKSHOP
                          Baku (Blender 5.3)
                  Models · rigs · PBR baking · QA
                                  │
                     GLB + maps + asset manifest
                                  ▼
                       Myaku Asset Compiler
                 Validation · conversion · packing
                                  │
                                  ▼
   ┌────────────────────────────────────────────────────────────┐
   │                      MYAKU ENGINE                          │
   │                                                            │
   │   Gameplay · Phys2 · Phys3 · Animation · Audio · Netcode   │
   │                                                            │
   │             step(mut world, inputs_for_tick)               │
   │                             │                              │
   │          ┌──────────────────┼──────────────────┐           │
   │          ▼                  ▼                  ▼           │
   │      Renderer           Observer          Replication      │
   │     2D/3D + UI       Trace · CLI/MCP      Multiplayer      │
   └────────────────────────────────────────────────────────────┘
           │                     │                    │
           ▼                     ▼                    ▼
         SDL3                Bloodshot               Tear
    Window · Input       MIT modules (adapted)   Multi-peer fault
    SDL GPU · Audio      + optional replay films injection & shrink
```

| Tool / Project | Role | Boundary Rule |
|---|---|---|
| **Blood (latest)** | Implementation language for 100% of engine & game code | Track latest upstream (`std.JsonSchema`, `FieldPatch<T>`, `pkg/audio`, `pkg/audio.sfx`, `pkg/materials`, `pkg/abi`). |
| **SDL3** | Precompiled cross-platform desktop host (Metal / Vulkan / D3D12 via SDL GPU, windows, controllers, `SDL_OpenAudioDeviceStream`) | Accessed through thin Blood-written C FFI bindings inside `platform/` only. No handwritten C unless FFI forces a shim. |
| **Baku** (`anomalyco/Baku`) | Headless Blender 5.3 AI asset workshop (`ba bake.maps`, `ba export.glb`, `ba spatial.clearance`, `ba lint`, contact sheets) | Authoring-time only; never ships in the game binary. |
| **Bloodshot** (`anomalyco/bloodshot`, MIT) | Source of adaptable pure-Blood modules (procedural meshes, `src/verify/temporal.blood` 4-frame pop/oscillation checks, audio analysis/SFX ideas) + optional offline cinematic replay renderer | **Not a runtime dependency.** Extract/adapt specific MIT routines with attribution and tests; keep offline path tracing separate from the real-time game loop. |
| **SGL for Blood** (`stevepryde/sgl-blood`, MIT / Apache-2.0) | Source of 5 small (~3.5k LOC total), zero-FFI pure-Blood asset libraries (`font`, `gltf`, `mikktspace`, `ktx2`, `bcdec`) + architectural reference (`sgl.physics` queries, `sgl.net` simulated transport, `sgl.r3d/diagnostics.blood` GPU probes) | **Adopt only the standalone zero-FFI leaf libraries** (with attribution & tests). Do *not* adopt SGL's ~258k-LOC renderer stack (`wgpu`/Slang/Naga/ObjC/C++ + macOS-only host) for Myaku's core; keep `Presentation Snapshot` clean so SGL could plug in later as an optional secondary renderer if desired. |
| **Tear** (`anomalyco/tear`) | Deterministic multi-node protocol, concurrency, and race-condition testing with shrinking & exact replay tokens | Drives `myaku-lab` (Server + Clients + `MemoryNet`) via explicit scheduler commands; native Blood `tear-host` adapter optional later. |
| **[PurrNet Cheetah](https://github.com/PurrNet/Cheetah)** | Primary multiplayer architecture reference for deterministic matches, input finality, prediction, rollback and replay diagnostics | Study the [Consensus model](https://purrnet.dev/docs/cheetah/multiplayer/consensus) and hosted alternatives. Myaku owns the Blood simulation and protocol. No Cheetah runtime, wire compatibility or hosted service required. |
| **Ritmo** (`typeonce-dev/ritmo`) | Design inspiration for agent-first ergonomics | Blood replaces Ritmo's TS-level Effect/lint emulation with native `needs`/`fails`/ownership; we adopt & extend its saved/transient split, schedule lag lints, causal `why()`, mid-tick stepping, `MemoryNetworkLink`, and task playbooks. |

---

## 3. High-Level Engine Architecture & Package Boundaries

```text
         Game source + authored JSON/assets (scenes, prefabs, rigs, cues)
                                    │
                            Validate / cook
                                    │
                         Immutable game revision
                                    │
  Input / Network ────► Fixed-step simulation ◄──────── Scenario / CLI
                                    │
                      ┌─────────────┴─────────────┐
                   space2                      space3
              (2D transforms,              (3D transforms,
             phys2, sprites)            phys3, rigs, meshes)
                      └─────────────┬─────────────┘
                                    │
                           Presentation snapshot
                   ┌────────────────┼────────────────┐
                   ▼                ▼                ▼
               Renderer          Audio            Observer
            (2D/3D/UI GPU)   (Real-time mixer)  (Trace + 128×72
                                                 visibility + QA)
```

### Package Layout

| Package | Responsibility |
|---|---|
| `core` | Stable IDs (`Entity`, `NetId`, `AssetId`, `SeatId`), fixed-step ticks, independent seeded RNG streams, transactional commands, revisioning |
| `world` | Generational handles, sparse-to-dense typed `@derive(std.SoA)` component pools, explicit named system schedules, deferred structural barriers |
| `space2` / `phys2` | 2D transforms, hierarchy, pure-Blood 2D rigid-body physics, spatial queries, sprite/tile extraction |
| `space3` / `phys3` | 3D transforms, skeletons/rigs, pure-Blood 3D rigid-body physics, spatial queries, mesh extraction |
| `motion` | Clip playback, blending, phase/event timelines, constraints, semantic landmarks (shared across 2D & 3D) |
| `draw` | Narrow Blood-owned graphics service (uploads, quads, indexed meshes, depth, blending, offscreen targets, readback) & render graph |
| `audio` | Audio director (semantic events → cues, spatialization, priority), zero-alloc real-time mixer, adaptive music transport |
| `gameui` | Single-window GPU HUD, menus, gamepad/Steam Deck focus, text atlases, and lab-only sandbox inspector overlay |
| `net` | `transport`, `wire`, `session`, `replication`, `prediction`, `rollback`, `diagnostics` |
| `platform` | Blood-written SDL3 bindings (`Window`, `Input`, `Draw`, `Audio`) and later Steam networking transport |
| `observe` | 4-dimension trace (`Intent`/`Execution`/`Presentation`/`Provenance`), `128×72` semantic visibility pass, audio QA, hierarchical diffing |
| `author` | `@derive(std.Json, std.JsonSchema)` schemas, `FieldPatch<T>` edit protocol, undo history, catalog, asset cooker (`bind.Pack`) |
| `lab` | Scenarios, input tapes, deterministic replay, `myaku` CLI (and later MCP wrapper), Tear scheduler bridge |

### Blood-Specific Implementation Choices
- **Separate 2D and 3D spatial systems:** Share identity, time, assets, animation semantics, observation, patching, netcode, and the render pipeline—never force 2D and 3D transforms, collisions, or draw sorting into one awkward type.
- **Typed SoA pools, not a dynamic ECS:** In Blood, `@derive(std.SoA)` seals generated columns to the owning namespace. Each storage module owns its hot kernels and exposes narrow views/bulk ops. Behavior dispatch uses explicit schedules and enums/`match` (fitting Blood's second-class closures).
- **Compact domain math vocabulary:** Because Blood has no arithmetic operator overloading, wrap `pkg/math` in high-level domain ops (`transform_point`, `project`, `compose`, `sweep`, `integrate`) to avoid verbose `.add().mul().sub()` chains.
- **Why not implement `pkg/gpu.Gpu` externally?** In Blood `0.0.21`, `gpu.Gpu`'s linear handles have private payloads and its `RenderPass` exposes a single color target without a separate depth attachment. Owning a narrow `draw` service lets us drive SDL3 GPU cleanly for 2D + 3D while reusing `pkg/gpu`'s `FrameRing`/`LeaseTracker` patterns where useful.
- **Two entry points, zero-overhead shipping:** Compile `myaku-player` (direct schedule, live host, no diagnostic capture) and `myaku-lab` (inspectable schedule, mid-tick stepper, probes, CLI/replay) over the exact same simulation kernels. Verify hot loops with `@budget(max_heap_allocs: 0)`.
- **Data patches over hot dylibs:** Transactional, revision-checked data patches are the instant live-edit path. On code edits, rebuild and deterministically replay the input tape. Reserve Blood's `--emit dylib --state-type` hot code reload as an optional later dev feature.

---

## 4. State Categories, Schedules & Determinism

### Three Explicit State Categories
| Category | Examples | Lifecycle |
|---|---|---|
| **Authored** | Scenes, prefabs, clips, materials, sound cues, music graphs | Versioned git-friendly source files |
| **Authoritative** | Bodies, velocities, health, RNG, timers, pending commands, physics warm-start state that affects outcomes | Hashed per tick; saved in checkpoints |
| **Transient** | GPU handles, windows, audio streams, inspector buffers, rebuildable caches | Rebuilt by the host; excluded from saves |

### Schedule Access Lints & Mid-Tick Stepping
Systems declare compact access metadata distinguishing `read_current(C)`, `read_previous(C)`, `read_write(C)`, `emit(E)`, and `consume(E)`.
- Static/diagnostic lints catch **accidental 1-frame lag** (`Animate` reading current `Contacts` before `StepPhysics` writes them), unused events, and unreachable states—without false alarms on intentional `read_previous` dependencies.
- **Mid-tick cursor:** `myaku pause` → `myaku until StepPhysics` → `myaku inspect` → `myaku next` → `myaku check` → `myaku finish` pauses cleanly *between* systems once temporary borrows expire.

### Progressive Determinism Guarantees
- **D1 (Day 1):** Same executable + machine reproduces the exact same recording.
- **D2 (Verified cross-platform):** Supported desktop targets (macOS arm64, Linux x86-64/Steam Deck, Windows x64) produce matching authoritative tick hashes (requires audited float/FMA settings, canonical pair ordering, deterministic tie-breaking, and cross-OS golden tests).
- **D3 (Checkpoint equivalence):** Run to tick 500 → capture checkpoint → run to tick 1000 matches restoring that checkpoint and running to tick 1000 bit-for-bit on every authoritative hash.

---

## 5. Pure-Blood Physics (`phys2` & `phys3`)

Two standalone Blood libraries (`phys/common`, `phys/phys2`, `phys/phys3`) with zero dependency on rendering, windowing, or UI.

- **Data layout:** Generational handles for `Body`, `Collider`, and `Joint`. Hot solver fields live in SoA columns; names/authoring metadata stay outside solver loops.
- **Fixed-step pipeline (configurable `tick_rate`, 60 Hz default or 120 Hz + configurable substeps, with independent 120–240+ Hz display interpolation):**
  `apply queued commands → integrate forces → broadphase → narrowphase manifolds → match persistent contacts & warm-start → sequential impulse velocity/friction solver → integrate poses & bounded penetration correction → sleep & contact events → publish immutable observations`.
- **Solver choice:** Start with a **sequential impulse solver with warm starting** (solid for rigid bodies, stacks, bounce, friction, motors, springs, grabbers). Reserve XPBD for later soft-body/cloth/rope needs.
- **Staged capabilities:**
  - *Initial `phys2`:* circle, oriented box, segment; brute-force reference → sweep-and-prune; distance spring, hinge, mouse grab; ray/overlap/shape casts; capsule sweep-and-slide character.
  - *Initial `phys3`:* sphere, plane, oriented box; brute-force → sweep-and-prune; distance spring, ball-socket, physics grabber; ray/overlap/shape casts; capsule character with slopes/steps.
  - *Explicit later cliffs (never block first sandboxes):* stacking stress milestones, continuous collision detection (CCD) for fast projectiles, general convex hulls (GJK/EPA), arbitrary triangle meshes, ragdolls.
- **Self-explaining physics (on-demand replay probes):** Attribute per-body velocity changes to individual impulses (`gravity`, `floor contact`, `spring.3`, `explosion.2`) and diagnose stack collapses (`first divergent body`, penetration depth, contact-point drops).

---

## 6. Anti-Context-Rot Observability (Visual, Kinematic, Audio & Network)

Every subsystem reports across **four synchronized dimensions**:

| Dimension | Captures |
|---|---|
| **Intent** | Authored action phases, hit windows, planted feet, framing goals, sound/music rules, tolerances |
| **Execution** | Post-blend/IK/physics poses, contacts, hitstop, cue resolution, voice allocation, server/client state |
| **Presentation** | Interpolated rendered pose, camera projection, silhouette visibility, rendered waveform/onset/pan |
| **Provenance** | Causal chain back to inputs, systems, assets, and patches (`observation → system → clip/material → edit site`) |

### Three Honest Evidence Levels for `why()`
1. **Structural (static):** System declares reading X and writing Y.
2. **Observed (write journal):** System actually modified this entity's field at tick `T`.
3. **Causal (instrumented replay):** This specific input, contact impulse, spring, or patch produced the delta.

### Seeing Animations & Scenes Without Frame-by-Frame Screenshots
- **Compact Motion Digests:** Capture dense samples locally in bounded buffers; run anomaly detectors first (velocity pops, foot slip vs. supporting surface, swept hitbox vs. damage lag, penetration, camera overshoot—pairing zero-config default checks with optional authored constraints); compress tracks into error-bounded curve segments anchored at extrema, contacts, and phase transitions; link findings directly to authored edit sites.
- **Tiny Offscreen Semantic Visibility Buffer (`128×72` ID + depth pass):** Render selected subjects isolated and in-scene (sprite alpha masks in 2D; proxy/actual meshes in 3D) to compute visible % per limb/weapon, exact occluder IDs, silhouette change, limb separation, and screen-edge/HUD overlap—returning numbers instead of pixels. *(Start with CPU-projected estimates labeled as estimates, then validate against hardware ID passes.)*
- **Escalation Ladder (pixels only when math isn't enough):**
  1. Compact digest & `--changed-only` diff
  2. Selected trajectory / skeleton geometry
  3. Targeted 4–6 pose contact sheet (worst violation + neighbors) or onion-skin arc composite
  4. 1–2 beauty stills (lighting, materials, charm/appeal)
  5. Short clip (only if temporal feel remains ambiguous)

---

## 7. Real-Time Audio & Adaptive Music

Builds directly on Blood's `pkg/audio` (`audio.Studio.render_block`, `BeatGrid`, `Groove`, `SfzPlayer`, `foley_sync.blood`, `verify/qa.blood`) and `pkg/audio.sfx` (`ModalMaterial { Wood, Glass, Metal, Bell, Felt }`, `strike`, `clack`, `friction`, `GrainScan`).

- **Three explicit clocks:** Simulation (configurable `60 Hz` = 800 audio frames/tick, or `120 Hz` = 400 audio frames/tick, rational mapping for other rates), Presentation (`60–240+ Hz`), and Audio (`48 kHz`). Commands carry target sample timestamps for sub-block accuracy.
- **Audio Director vs. Zero-Alloc Mixer:**
  - *Director:* Resolves semantic events (`Impact { oak, stone, impulse }`) → deterministic cue variants, aggregates resting contacts with cooldowns, manages priority & voice stealing (e.g. 64 physical voices / 256 emitters, music & dialogue protected), runs 2D pan and 3D attenuation/occlusion queries outside the mixer.
  - *Mixer:* Dedicated producer feeding `SDL_OpenAudioDeviceStream` (no foreign callbacks; decoupled from render hiccups; provisional starting targets: stereo float32, 48 kHz, 256-frame blocks, 2–3 queued blocks). Mixing kernel forbids I/O, decoding, string lookups, locks, and heap allocations (`@budget(max_heap_allocs: 0)` in warmed tests).
  - *Bus tree:* `Master → Music / Dialogue / SFX (Weapons, Foley, Environment) / Ambience / UI`, plus shared Reverb/Delay sends and dialogue-driven sidechain ducking.
- **Hybrid Procedural + Pre-Baked Foley:** Cook deterministic variation banks at asset-cook time from reproducible JSON recipes (`ModalMaterial` strikes, complex impacts), then modulate gain, pitch, scrape/roll intensity, filters, and occlusion live.
- **Adaptive Music:**
  - *Vertical layering:* Synchronized stems (`explore`/`tension`/`combat`) sharing one sample clock. *(Note: cook interactive stems dry/independently rather than using `Score.bounce_stems`'s shared bus compression, avoiding phantom pumping when drums mute.)*
  - *Horizontal transitions:* `MusicIntent` (`state`, `intensity`, `urgency`) quantized to beat/bar/phrase boundaries via `BeatGrid` with hysteresis.
  - *Memory:* Short SFX resident in RAM; long music/dialogue streamed (~69 MB per 3-minute stereo float32 stem). Keep ordinary adaptive music local in multiplayer (sync only for rhythm games).
- **Audio Observability:** Trace `SoundEvent → VoiceDecision → AudioMeasurement → MusicTransition` using Blood's `foley_sync` and `verify/qa` offline on captured blocks to catch missing cues, voice starvation, late onset (`onset_ns`), inverted stereo pan, clipping/LUFS violations, dialogue masking, rollback double-fires, and missed bar boundaries.

---

## 8. Netcode & `Tear` Verification

### Strategy: Authoritative Server First, Rollback Ready
- **Build Authoritative Server + Client Prediction + Snapshot Interpolation first** (fixed-tick server sim, ~20 Hz snapshots, adaptive remote interpolation buffer, local player prediction against static terrain + grabbed objects, server reconciliation). Scales naturally to heavy 3D physics sandboxes and cross-OS Steam co-op.
- **Support deterministic rollback for eligible 2D and 3D games** on the same `step(world, inputs)` boundary. Verify checkpoint equivalence (D3), replay parity across supported platforms (D2) and resimulation cost for each game. Keep authoritative snapshots available for games that need them.

### Multiplayer reference — PurrNet Cheetah

Use [Cheetah's match model](https://purrnet.dev/docs/cheetah/how-it-works) as the reference for what creators should get from a deterministic session. They write the rules once, consume inputs by seat and emit typed events. The engine owns timing, prediction, correction and replay. A predicted hit can disappear on replay. A confirmed point must survive it and play its cue once.

Keep three decisions separate when evaluating a design.

- **Authority.** A Consensus coordinator decides which inputs count for each tick. A referee runs the game and decides the official result. One dedicated server can do both from the same finalized inputs. A player host can also referee private games. A packet forwarder alone decides neither.
- **Response to latency.** Clients can predict ahead and replay from a checkpoint when a decision disagrees with them. Even a player's own submitted input can miss the coordinator's deadline. Distinguish submission, prediction and finality in the trace.
- **Delivery.** `NetTransport` moves datagrams. The [routing policy](multiplayer-consensus-plan.md#net-28--automatic-connectivity) selects an allowed path to the room. Switching between a direct path and a relay preserves session identity, seat ownership, authority, deadlines and finalized inputs. Keep route measurements outside the simulation.

The [v0.4.0 roadmap](roadmap.md#multiplayer-for-creator-games) targets one running client that can switch between compatible sessions with zero gameplay code changes. The [multiplayer plan](multiplayer-consensus-plan.md) uses singles and doubles ping pong to test that requirement. The [current host/join contract](multiplayer.md) still covers the engine sandbox.

The [v0.4.1 creator tools](roadmap.md#multiplayer-creator-tools) use the same session and replay data for project setup, determinism checks and tick-by-tick debugging. Compare finalized states at the same tick before reporting a desync. A prediction that converges after replay is an expected correction.

The [v0.4.2 multiplayer services](roadmap.md#self-hosted-multiplayer-services) let developers run identity, discovery, lobbies, invitations, matchmaking and relay on one VPS or deploy each separately. Keep provider choices outside the simulation so replacing a service preserves gameplay and replay behavior.

Extend this pattern to the [full multiplayer stack](multiplayer-consensus-plan.md#modular-multiplayer). Give each system a documented, versioned Blood interface, a first-party implementation and shared conformance tests. Bind compatible implementations outside the pure step. Check the combined capabilities against the playlist before play. Keep third-party runtimes optional and make ownership of simulation, finality and replay explicit.

The [v0.4.3 hosting plan](roadmap.md#secure-connections-and-player-hosting) gives each game control over [who may host](multiplayer-consensus-plan.md#who-can-host). Treat hosting on a player's device and operating a community server as independent playlist permissions. A relay changes the route. It grants no hosting or refereeing privileges.

For [dynamic joining and lobby queues](multiplayer-consensus-plan.md#net-22--dynamic-joining-and-lobby-queues), separate room membership, viewing permission, queue position and control of a gameplay seat. A room can outlive a match. The game chooses who plays next. The session records when control changes, and the simulation consumes inputs only from active seats.

For [spectators](multiplayer-consensus-plan.md#net-23--spectator-modes-and-permissions), the session controls which confirmed ticks and game data reach each viewer. Cameras, broadcast cuts and rewind operate on that permitted history. They cannot advance the match, submit player inputs or hold up confirmation.

Keep [bandwidth management](multiplayer-consensus-plan.md#net-24--bandwidth-management) in the session and transport layers. Preserve the agreed tick rate, canonical inputs and exact recovery state. Adapt optional replication and spectator updates within the game's limits. Keep bandwidth measurements and hosting prices outside the simulation.

Separate the [room lifecycle](multiplayer-consensus-plan.md#net-26--server-lifecycle-and-autoscaling) from the server process that runs it. One process can host multiple independent rooms. The operator controls capacity and placement outside the simulation. Adding or retiring servers must preserve each active room's authority, history and recovery policy.

### Planned multiplayer contracts beyond ping pong

The [v0.4.6 plan](roadmap.md#game-defined-inputs-and-larger-matches) moves the meaning of inputs into the game. A creator declares [typed inputs and commands](multiplayer-consensus-plan.md#net-29--game-defined-inputs-and-commands) in Blood. Myaku supplies the seat, tick, sequence, connection epoch and agreed schema, orders the canonical inputs and calls the same pure step once. Table coordinates and swings belong in the ping-pong project. A relay or neutral coordinator can handle a new game without compiling its rules.

Developers set [online seat capacity](multiplayer-consensus-plan.md#net-30--larger-multiplayer-sessions) per playlist. Myaku reports measured recommendations without enforcing them. Negotiate the configured capacity at admission and size the protocol's seat sets accordingly, including beyond the initial 64-player target. A local device slot maps to an authorized seat. Local device limits, spectator counts and room queues do not constrain the range of online seat IDs.

The [v0.4.7 plan](roadmap.md#corrections-late-joins-and-live-editing) keeps [correction smoothing](multiplayer-consensus-plan.md#net-31--visual-correction-smoothing) in presentation. A [late join](multiplayer-consensus-plan.md#net-32--verified-late-joining) must establish the required state and revision history before gaining a seat.

[Shared edits](multiplayer-consensus-plan.md#net-35--multiplayer-live-editing) use the lab's transactional patches and validated rebuilds. Keep presentation-only changes local. Validate structural changes by migrating a copy of the confirmed checkpoint before committing. Record the revision, migration and effective tick so rollback and replay cross the same transition. Failed validation leaves the previous revision active. Shipping players contain no editing service.

The [v0.4.8 plan](roadmap.md#selective-prediction-and-private-state) separates [what a client predicts](multiplayer-consensus-plan.md#net-33--selective-prediction) from [what the authority discloses](multiplayer-consensus-plan.md#net-34--hidden-state-and-visibility). Apply visibility before transmission. Full-world Consensus requires public state. [Spatial sharding](multiplayer-consensus-plan.md#net-36--world-streaming-and-sharding) divides authority within one world only when a real game outgrows one server.

### Day-One Invariants (Preventing a Later Rewrite)
1. **Seat-indexed inputs.** Pair session metadata with a game-defined payload. The standard action map remains available. Gameplay never polls SDL directly.
2. **Local handles ≠ network identity:** Separate `Entity { slot, gen }` from session-scoped `NetId` and explicit authority policy.
3. **Simulation emits typed `Events`, never side effects:** Deterministic occurrence IDs let presentation deduplicate/cancel predicted audio & VFX during rollback or reconciliation.
4. **Three distinct schemas:** `Checkpoint` (exact sim resume, incl. solver warm-start) ≠ `Network Snapshot` (quantized client-relevant state) ≠ `Presentation Snapshot` (interpolated draw/audio state).
5. **Thin `service NetTransport`:** `MemoryNet` (seeded latency, jitter, drop, duplicate, reorder) → dev UDP → **Valve `GameNetworkingSockets` / Steam Datagram Relay** for Steam shipping. *(Do not rely on Blood's early/unaudited `pkg/quic`/`pkg/tls` for untrusted internet security.)*
6. **Session versioning.** Check protocol, gameplay revision, inputs, state schema, tick rate, rules, physics and required content at admission. The [developer's compatibility policy](multiplayer-consensus-plan.md#net-25--version-and-content-compatibility) determines which build and presentation differences are allowed. Record the agreed requirements for replay. Synchronize live development patches at an agreed tick.

### Multiplayer Observation & `Tear` Fault Injection
- **[Network testing](multiplayer-consensus-plan.md#net-27--network-testing-and-load-testing).** The lab drives the creator's compiled game through its normal seat inputs and session interfaces. Share scenarios and assertions across in-memory, local process and distributed runs. Capture the actual delivery schedule for replay. Keep orchestration and fault injection out of the shipping player.
- **Hierarchical state hashes** (`World → System → Pool → Entity → Field`) enable token-cheap `myaku compare server client.2` and `myaku desync peer.a peer.b` diffs.
- **`Tear` integration:** Expose a deterministic Blood `myaku-lab` process running `Server + Client A + Client B + MemoryNet` with explicit scheduler operations (`SubmitInput`, `AdvanceNode`, `DeliverPacket`, `DropPacket`, `DuplicatePacket`, `Disconnect`, `Reconnect`, `ApplyRevision`, `CheckInvariants`), driven by a thin Tear wrapper first (native Blood v4 JSON-lines `tear-host` package later). Tear shrinks 10,000-step packet/disconnect races down to 5 steps; our Observer pinpoints the exact offending system and tick.

---

## 9. Game Authoring, CLI & AI Discovery

**Principle:** A game is a normal, git-friendly folder of readable source files. The live sandbox, the `myaku` CLI (and later MCP), and any graphical editor are all clients of the **exact same transactional edit protocol**.

### Project Structure
```text
my-game/
├── package.blood          # Blood package manifest
├── game.json              # Game metadata, tick_rate (60 or 120), entry scene
├── src/                   # Blood gameplay systems & custom mechanics
├── scenes/                # Scene JSON files (partitionable for large worlds)
├── prefabs/               # Shallow reusable entity definitions
├── assets/                # models/, textures/, sprites/, animations/, materials/
├── audio/                 # buses.json, cues/, banks/, music/, sources/
├── recipes/               # Reproducible Baku / procedural texture / sound recipes
├── scenarios/             # Deterministic regression & feel-check scenarios
├── tests/                 # Blood tests & Tear suites
├── AGENTS.md              # Project-specific agent conventions
└── .myaku/                # Disposable local cache, cooked bind.Pack blobs, recordings
```

### Data vs. Code Boundary (Powered by Upstream Blood)
- **Single-source schemas:** Leverage upstream Blood's `@derive(std.Json, std.JsonSchema)`, `@std.Json(deny_unknown_fields)`, and `std.FieldPatch<T>` so Blood authoring structs drive decoding, strict validation, partial patches, CLI schemas, and inspector metadata.
- **Declarative JSON** owns placement, prefabs, physics materials, audio cues/recipes, music graphs, animation timelines, and Baku asset manifests.
- **Blood code** owns mechanics, movement rules, combat logic, and custom algorithms. *(No mini-scripting language inside JSON.)*

### Round-Trip Editing & Discovery
- **Authored vs. Running vs. Proposed:** Dragging a crate while paused offers explicit actions (*Move in simulation*, *Save starting placement*, *Create prefab*)—never silently overwriting a level with settled physics debris.
- **Transactional edits:** Revision-checked (`base_revision`), validated, applied at tick boundaries, undoable, and persisted with deterministic formatting and persistent entity IDs.
- **Shallow prefabs:** Prefab → Instance overrides only (`myaku explain forest.crate_07 mass` prints default vs. override).
- **Generated catalog & playbooks:** Expose `myaku catalog`, `myaku schema`, `myaku find`, `myaku references`, `myaku inspect`, `myaku explain`, `myaku why`, `myaku trace`, `myaku patch --dry-run`, `myaku compare --changed-only`, `myaku record` (one-command gameplay clip capture for human review & trailers), `myaku sound generate|audition`, `myaku music preview|verify`, and `myaku asset import|validate`, paired with concise engine `SKILL.md` playbooks so agents never scan hundreds of files. Any coding agent (Claude Code, Codex, Antigravity, etc.) works out of the box with no mandatory heavy editor.

---

## 10. In-Game UI / HUD & Sandbox Inspector Overlay

**Core call:** **One SDL3 window, one graphics backend, one shared UI package (`gameui`)** for the shipping HUD, menus, and development sandbox inspector. Do not embed full `pkg/ui` (its manifest compiles native AppKit/Metal, Linux/wgpu, and Win32/D3D12 hosts, duplicating SDL3 and breaking fullscreen/handheld focus).

### Selectively Reused Blood UI Foundations
- `ui.tokens`: grapheme handling, text wrapping, fixed-point coordinates, theme roles, contrast helpers.
- `ui.authority`: stable control identity, displayed input routes, picking, control lifetimes.
- `ui.doc`: editable UTF-8 text, selection, and undo history.
- `ui.render_plan`: pass validation and resource-lease patterns (adapted to our game render passes).
- `pkg/ui/inspect/layout_lint.blood`: reference patterns for overflow, overlap, focus, and contrast diagnostics.

### Declarative UI With Retained Interaction State
- Each frame builds a flat/lightweight UI tree (`Row`, `Col`, `Stack`, `Scroll`, fixed/intrinsic/fill sizing, anchors, safe areas, clip rects, 9-slice panels, `Text`, `Image`, `Button`, `Slider`, `Toggle`, numeric fields) with a two-pass measure-and-arrange layout.
- Persistent interaction state (focused widget, scroll offset, pointer capture, text selection, menu stack, transitions) lives in tables keyed by stable widget IDs.
- Widgets emit **typed actions** (no stored closures, fitting Blood's second-class closures). Inspector sliders submit the **exact same revision-checked edit transactions** as the CLI (continuous drag previews collapse into one undoable edit on release).
- **Clean shipping separation:** `myaku-player` compiles `gameui + HUD + menus` only; `myaku-lab` adds the inspector, timeline, console, and editing overlays—zero debug UI ships in release builds.

### Text, Input Priority & Steam Deck Readiness
- **Text progression:** Bitmap fonts (integer-scaled nearest) for pixel art; offline-cooked grayscale coverage glyph atlases for initial HUD/inspector; optional MSDF atlases for scalable world labels/titles; full shaping (`TextService` for Arabic/Indic/ligatures/bidi/IME) before localized releases. Always render UI text at native output resolution even when the world renders at a lower internal resolution.
- **Input routing priority stack:** `Modal dialog → Focused inspector/menu → Captured widget / viewport gizmo → Gameplay controls` (clicking a slider never fires a weapon; modals capture & restore focus; per-seat focus contexts for local multiplayer).
- **Steam & High-DPI:** Separate window coords, drawable pixels, and scale via SDL3 high-DPI APIs; full gamepad-only menu navigation with visible focus highlights; enforce Valve's Steam Deck `1280×800` compatibility floor (≥9 px rendered char height as a hard lint floor, design much larger with user UI scaling) and test across `1280×720`, `1280×800`, `1920×1080`, `2560×1440`, and `3440×1440`.

### AI-Readable UI (`myaku ui audit`)
Use **exact layout geometry** (`WidgetObservation`: desired/arranged/clipped rects, text bounds, line count, focus neighbors, source ref) + **focus-graph traversal** + **composited background contrast** (`pkg/color`) + the **`128×72` semantic visibility buffer** (for HUD-over-player overlap) to catch UI bugs without screenshot dumps:
- Unreachable controls under gamepad-only navigation
- Clipped/truncated text at 125–150% UI scale or long locales (e.g., German)
- Overlapping buttons or undersized hit targets
- Low text contrast against live gameplay backgrounds (e.g., white HUD text over snow)
- HUD covering the player silhouette or focal action target

---

## 11. 2D & 3D Lighting, Shaders & Art Pipeline

**Core call:** **One color-managed linear renderer with three selectable art directions** (`flat`, `stylized`, `physical`) so a pixel-art 2D game pays zero runtime cost for realistic 3D lighting, while sharing cameras, texture management, compositing, and observation.

### Color-Managed Linear Pipeline
```text
Authored textures
  ├── Color textures (base color, sprites, UI) → decode sRGB
  └── Data textures (normal, roughness, metallic, depth, ID) → keep linear
                               │
                        Linear lighting
                    Optional HDR scene target
                        Exposure & bloom
               Tone mapping / art direction (filmic / AgX, or bypass for pixel art)
                    Optional calibrated .cube LUT (validated via pkg/color)
                       Display-linear composition
                  Game HUD, menus & lab inspector (unaffected by scene exposure/bloom)
                   Single final sRGB encode (SDL_GPUSwapchainComposition)
```
- Use `pkg/color` as the CPU reference for transfers, exposure, contrast, and `.cube` LUT validation. Ensure sRGB encoding happens **exactly once** (`SDR_LINEAR` vs. `SDR` swapchain modes).

### Explicit Render Pass Sequence & Staged 2D/3D Features
```text
Upload → [Shadow depth] → Opaque world + depth (3D meshes + 2.5D sprites)
       → Transparent world / particles → 2D world layers
       → [Lighting / post] → Tone map & scale → Game HUD/menus → [Lab overlay] → Present

Async diagnostic branch → Object/material IDs + depth + luminance histogram + selected readback
```
Unused passes are pruned automatically.
- **2D:** Slice 1 ships batched textured quads, sprite atlases (edge-extruded, mip-safe, pivots, 9-slice, clip events), tile chunks, basic SDF shapes, explicit layers + stable painter order, and integer-scaled pixel-art mode (with independently scaled menus/text). Later: sprite normal maps, 2D point/spot lights, emissive bloom, 2D polygon shadow casters, and Baku-rendered 8-direction 3D→2D sprite + normal sheets.
- **3D:** Slice 2 ships forward rendering with indexed static meshes, perspective/ortho cameras, depth + backface culling, 1 directional sun, hemisphere ambient, 1 bounded camera-fitted shadow map, and compact `Material` (`unlit | lit | toon`, base color, normal, metallic, roughness, emissive, opacity, double-sided). Later, only as scenes demand: IBL skyboxes, point/spot lights, CSM, Forward+/clustered lighting, SSAO, fog, bloom.

### Shaders on SDL3 GPU & Cross-Backend Layout Safety
- **Single production shader language: HLSL** compiled offline via `SDL_shadercross` → `SPIR-V` (Vulkan), `DXIL` (D3D12), and `MSL` (Metal; precompiled metallibs where Apple tools are present). Never ship a shader compiler in `myaku-player`.
- **Verified Blood `abi.Hlsl` vs. SDL GPU uniform trap:** Blood's `@derive(abi.Hlsl)` validates HLSL `StructuredBuffer`/scalar-packed layout, whereas SDL GPU pushed uniforms (`SDL_PushGPUFragmentUniformData`) require **`std140`** layout. Rule: use `abi.Hlsl` for storage buffers, use explicit 16-byte-lane `std140` structs for pushed uniforms, validate offsets/bindings during shader cooking, and run a hardware uniform-pattern smoke test on every GPU backend.
- **Role of `pkg/shader`:** Keep it for CPU-renderable procedural textures, experimental fragment effects, and headless shader previews—don't maintain parallel WGSL and HLSL production pipelines initially.
- **Preventing PSO stutter:** Key pipelines by `(shader_rev, vertex_layout, formats, blend, depth, cull, samples, flags)`, keep material scalars in uniforms (not permutations), precreate scene pipeline manifests during load, and track unexpected first-use pipeline creations in `myaku-lab`.

### Unified `Surface` Identity & Art Pipeline
Connect visual materials (`pkg/materials` OpenPBR recipes + Baku baked maps), physics collision materials, and audio foley banks behind **one authored `Surface` record**:
```text
surface.oak
  visual_material:    oak_quartersawn   (OpenPBR subset / baked maps)
  collision_material: wood_medium       (friction, restitution, density)
  impact_bank:        oak.impacts       (ModalMaterial.Wood variants)
  scrape_bank:        oak.scrapes
  footstep_bank:      oak.steps
```
Switching a crate from `surface.oak` to `surface.brushed_steel` updates its look, physics feel, and sound consistently. Unsupported OpenPBR properties stay in source metadata with explicit approximation warnings.

### AI-Readable Lighting & Look-Dev (`myaku look compare`)
Collect lightweight **async GPU measurements** (never stalling every frame on readback), tagged by frame and revision, to flag visual regressions against approved baselines:
- Exposure-relative luminance percentiles, highlight clipping %, and crushed-black coverage
- Foreground/background silhouette contrast along object boundaries (using ID mask + color target)
- Missing textures / fallback draws and wrong color-space imports (e.g., `FAIL oak.normal imported as sRGB`)
- Draw calls, triangles, material-switch batches, pass timings, VRAM estimates, and PSO creation stutter
- Escalate to 1–2 before/after beauty stills only when artistic judgment is needed.

---

## 12. Save Games, World Helpers & Shipping

Three practical production concerns to keep cleanly separated as real games grow on top of the engine (none block Slices 0–2):

- **Save games vs. player settings:**
  - *Save games* serialize the `Authoritative` game state (Section 4) with an explicit `save_version` and forward migrations so game updates never corrupt older player saves.
  - *Player settings* (audio bus volumes, display/UI scale, graphics mode, keyboard & controller remapping) live in a separate per-user config file independent of saves.
- **Game-world helpers (pure Blood libraries, added as games need them):**
  - *Trigger zones:* Sensor colliders from `phys2`/`phys3` emitting typed `Entered` / `Exited` events (e.g., enter doorway → close gate → transition music to `combat`).
  - *Pathfinding:* Simple 2D grid / flow-field helpers (like Ritmo's math kit) and later 3D navigation meshes + steering helpers so NPCs walk around obstacles cleanly.
  - *Visual effects (VFX) & cinematic cameras:* Reusable particle/trail/hit-flash presets driven by declarative recipes + simple camera rails/shakes/cuts for gameplay and trailers.
- **Packaging & crash reports (Steam shipping):**
  - Build command bundles the `myaku-player` binary, cooked `bind.Pack` assets, precompiled shaders, and platform `SDL3` library into double-clickable macOS `.app`, Windows `.exe`, and Linux/Steam Deck packages.
  - Write compact crash/trap logs (capture Blood trap code, build revision, active scene, and recent input ring) so player bug reports can be replayed directly in `myaku-lab`.

---

## 13. Phased Vertical-Slice Roadmap

| Slice | Core & Physics | UI & Rendering / Art | Audio & Authoring | Ecosystem / Verification |
|---|---|---|---|---|
| **0. Platform** | Blood + SDL3 window, input, headless runner, async GPU readback fence & object-ID test | Input routing, DPI, real TrueType text via SGL `font` + glyph atlas; SDL GPU swapchain, HLSL cook, quad/cube, `std140`/color validation | SDL stream, stereo PCM, project manifest, basic loader | Blood latest (`0.0.23`+) + SDL3 (macOS / Linux / Windows smoke) |
| **1. Playable 2D Sandbox** | `phys2` (circles, boxes, platforms, springs, mouse grab/throw), pause/step/replay, `why()` + CLI | Selection, inspector, sliders, undo/save, controller focus; sprite batching, atlases, shapes, pixel-art scaling, unlit | WAV playback, simple mixer, procedural `ModalMaterial` bank, pan/gain; scene JSON, spawn/move/undo/save | `blood test`, seat-indexed inputs, D3 checkpoint round-trip test, adapted `sgl.physics` query edge-case tests |
| **2. Playable 3D Sandbox** | `phys3` (spheres, boxes, planes, ramps, ray-pick grabber), orbit/fly cameras | Ray picking, transform gizmos, material/surface inspection; static GLB + animated GLB validation via SGL `gltf` & `mikktspace`, sun + hemisphere, depth, shadow map, lit materials | 3D attenuation, impact & scrape foley, fixed bus graph; prefabs, overrides, unified `Surface`, Baku import | Baku `.glb` export, SGL standalone `gltf` & `mikktspace` (plus `ktx2`/`bcdec` as needed) |
| **3. Multiplayer Sandbox** | Authoritative server + 2 local clients, prediction, remote interpolation, `compare`/`desync` CLI | Per-seat input contexts, connection indicators, net inspector; per-pass timings, PSO caching, asset budgets | Event IDs, rollback audio deduplication, audio replay diagnostics; revisioned patches, catalog | `MemoryNet`, initial `Tear` fault-injection suite |
| **4. Characters & Animation** | Controllable 2D/3D characters, clips/blending, Intent/Execution/Presentation ledger, `128×72` visibility | HUD anchors, prompts, `myaku ui audit` (gamepad/contrast/scale); skinning, sprite lighting, `myaku look compare` | Footstep sync, dialogue ducking, adaptive vertical/horizontal music; animation/cue manifests, playbooks | Baku character pipeline, adapted Bloodshot `temporal.blood` checks |
| **5. Production & Steam** | Real remote connections, delta compression, optional rollback mode, hot code reload | Localization, full text shaping, Steam Input, lab-overlay release stripping; IBL, CSM, grading, fog, bloom | Streaming music, richer acoustics, SFZ/live instruments as needed; scene partitions, asset cooker | Steam `GameNetworkingSockets`, broader Tear campaigns, optional Bloodshot replay films |
| **6. Graphics, Lighting & Juice** | Non-physics decorative scenery, multi-material glTF scene hierarchy, instanced CPU sprite particles, hitstop & camera shake | Textured PBR 3D (albedo/normal/ORM/emissive/alpha-cut), `RGBA16F` HDR target + downsample/upsample **Bloom** + filmic tone map (shared 2D/3D, HUD crisp on top), procedural sky + IBL reflections, local point/spot lamps + spot shadows, Fresnel glass, half-res **SSAO** + bilateral blur, cozy 3D Courtyard & neon 2D showcase scenes | Typed `RenderSettings` ("every effect is a switch": `sky`, `sun_shadows`, `ao`, `lamps`, `ibl`, `film`, `bloom`), textured Baku showcase recipes | Pre-tone-map HDR metrics & `myaku compare --toggle <effect>` in `pkg/observe/look.blood`, `smoke-6` & Metal showcase captures |
| **7. World Helpers, Clips & Authoring DX** | Pure-Blood `pkg/nav` (2D grid/A*/flow-field + 3D navgrid/steering), trigger-zone recipes | Cinematic camera rails, keyframes, look-at & FOV timelines; one-command `myaku record` deterministic MP4 + synced audio clip capture | `myaku new` starter scaffold, Systole-style safe process-replacement live Blood code reload (save → launch candidate → validate → swap) | Deterministic pathfinding, camera & clip-export tests + agent `SKILL.md` playbooks |
| **8. SOTA Lighting, Physics & Motion** | `Shape3D.Capsule` + kinematic `pkg/char` collide-and-slide (`ImpulseSource.Controller`), Dynamic AABB Trees, GJK/EPA, 2D/3D internal-edge seam glide, linear-cast & rotational TOI CCD, flat SI Swing-Twist ragdolls, separate XPBD soft-body lane, `FpEnv` + `why --collapse` | Energy-conserving multi-scatter GGX + 1,152-sample DFG LUT, physical Hillaire sky + matched `TextureCube` IBL, 4-cascade stabilized CSM + PCSS, XeGTAO + bent normals + multi-bounce AO, AgX & Khronos Neutral + 6-mip Karis bloom + SMAA + height fog + outlines + instancing; `pkg/light2d` & Metal GPU JFA SDF + 6-cascade `K=2` 2D Radiance Cascades + display-res pixel-art bloom; 48-byte SoA soft particles & ribbon trails; GPU/CPU Dual-Quaternion Skinning (DQS) | Bollo Inertialization & Holden Dead Blending (`MotionMachine`), pure-IEEE `+−×÷√` two-bone IK + foot lock + capsule push-out + implicit Euler springs, root motion/warping + combat cancel/unscaled hitstop + Motion Matching + ACL quantized codec + shared-ledger cross-proportion retargeting | `tools/audit_determinism.sh` (strict IEEE-754 IR & zero `libm` check), `capture-8`, `smoke-8` (44/44) & Metal Visual QA |
| **9. Outdoor Worlds & Procedural Asset Factory** | `Shape3D.Heightfield` strict IEEE-754 terrain collider (1:1 visual/physics), deterministic terrain-snapped scatter, sloped-ground two-bone foot IK + XPBD cloth/scarf | Chunked 4-layer `Surface`-splat `terrain3d` + triplanar cliffs, depth-buffered `water3d` (ripples, Fresnel/sun glitter, Beers-Law tint, shoreline foam & wet-shore band), pure-Blood `.hdr` RGBE 3D-ray cloud sky domes, `KHR_materials_clearcoat/ior/transmission`, GPU wind sway & eye-space soft weather/fire FX | Offline Bloodshot procedural asset factory (`recipes/bloodshot/`: SDF rocks/arches, procedural trees/foliage, seamless PBR tiles, ocean ripples, cloud `.hdr` skies) + deterministic GLB cooker + Baku stylized hero (`hero_explorer.js`) | Biome-agnostic `scenes/outpost3d.json` + data-only biome swap test, 60 FPS `myaku record` trailer, `smoke-9` & `THIRD_PARTY_NOTICES.md` |
| **10. Clay-Grade Multi-Style Showcase, Videos & Gallery** | 9 cohesive playable showcase worlds (3 brand-new: Cyberpunk Neon 3D, Dark Dungeon Diablo III/IV Style, Cozy Miniature Isometric + 6 polished existing worlds) | Bespoke style lighting/post presets, wet clearcoat neon reflections, ARPG chiaroscuro torch/XeGTAO crypts, crisp orthographic miniature diorama, 2× supersampled beauty stills & multi-pass multimodal Art-Director iteration | Offline Baku + Bloodshot hero architecture & prop packs per style, reproducible `tools/render_showcase.sh`, 9 style 1080p60 MP4s + 13 "What Your Agent Can Do" feature clips + 45–60s Hero Sizzle Reel + zero-build `showcase/index.html` | `ffprobe` BT.709/audio gate, Art-Director visual QA sign-off, `smoke-10`, full workspace Metal suite & zero `showcase/` bloat in `myaku-player` |
