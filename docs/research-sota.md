# Myaku (脈) — SOTA Game Engine Research Compendium (20-Track DeepSeek Synthesis)

**Date:** 2026-12-26  
**Scope:** Synthesis of 20 parallel practical + academic research briefs (`DS-01` through `DS-20`) covering **Lighting & Rendering**, **Physics**, **Animation**, and **Pathfinding & Navigation** for **Myaku** (`/Users/kevin/code/github/kevmok/myaku`, 100% Blood + thin SDL3 GPU bindings, HLSL→MSL, native desktop Steam-grade 2D + 3D, AI-first deterministic observability).  
**Codebase baseline inspected by researchers:** `9432a3d` / `de75cb8` (note: Slice 6 Wave 1 commits `fc83260` `6-1A` and `a6592ac` `6-1C` have since landed `RGBA16F` HDR targets, mip uploads, additive/premultiplied blending, CPU SH9 + GGX IBL, and multi-material textured glTF scenes; noted inline below).  
**Full raw briefs (680 KB total, exact formulas & HLSL/Blood blueprints):**  
`/Users/kevin/.t3/userdata/providers/antigravity/ac0a3dfd6dddb20962cecff6ee5fe65e19d3923be20e52c5ab52ff877f7e4c32/antigravity-acp/brain/1b54a7c5-655f-468f-9660-009eba9d8926/scratch/ds-raw/DS-01.md` through `DS-20.md`.

---

## 0. Plain-English Executive Summary

Twenty parallel research tracks compared every major technique used in commercial engines (Unreal, Unity, Box2D v3, Jolt, Recast/Detour, Filament, Frostbite, Call of Duty, Gears of War, For Honor) and recent academic papers (2023–2026: **EON**, **AgX**, **Holographic Radiance Cascades**, **XeGTAO**, **AVBD**, **Dead Blending**, **Polyanya**).

Five headline takeaways change how we build Myaku next:

1. **The research fleet caught 5 real, silent bugs in Myaku's current code before they became technical debt** — including a foot-slip detector blind spot (can miss 1.14 m of ice-skating!), a 2D physics substepping bug that double-counts collision events, a missing 3D tumbling term, a latent bounce-deleting bug when speculative contacts turn on, and a GPU stall on the AI visibility buffer.
2. **Blood 0.0.23 gives Myaku cross-platform determinism practically for free.** Verified directly against the `blood 0.0.23` compiler: it emits zero fast-math/FMA contractions and implements `sin`/`cos`/`atan2`/`exp`/`log`/`pow` in pure Blood with zero system `libm` symbols. Strict IEEE-754 `f32` works cross-platform without fixed-point physics (while pathfinding still uses exact integer Q16.16 costs so priority-queue ties never drift).
3. **Biggest visual leap per line of code (beyond Slice 6):**
   - **One line of math** converts screen-space ambient occlusion into multi-bounce indirect light (`A / (1 - ρ(1 - A))`), paired with **XeGTAO** + bent normals.
   - **AgX** tone mapping + **thresholdless Jimenez bloom with normalized Karis averaging** eliminates harsh neon clipping and flickering fireflies across 2D and 3D.
   - **Fdez-Agüera / Kulla-Conty multi-scattering** + **EON rough diffuse** keeps rough metals and cloth bright and natural instead of artificially dark.
   - For **2D lighting**, **Jump-Flood SDF + 2D Radiance Cascades** gives completely noise-free, replay-deterministic colored bounce lighting and soft shadows — and running bloom at **display resolution** keeps crisp pixel art sharp.
4. **Stay Forward + Instanced on SDL3 GPU (don't build a Visibility Buffer).** SDL3 GPU intentionally omits bindless, mesh shaders, and indirect draw counts. The real throughput win is instancing + draw-key sorting + async readback ring buffers, then Tiled/Clustered lighting only when light counts demand it.
5. **AI-native observability gets three killer differentiators that commercial engines lack:**
   - **`myaku why --collapse`** (zero-overhead replay manifold diff that pinpoints the exact frame and contact ID flip that caused a physics stack to fall).
   - **Shared-ledger animation verification + retargeting** (cumulative support-relative foot-slip, angular pop detection, per-limb IDs, and error-bounded trajectory digests so agents read 10-second clips in a few hundred tokens).
   - **Self-explaining navigation (`myaku nav why` / `myaku nav audit`)** that never returns a silent `None` — every failure returns a typed `NavFail` cause, bottleneck cell/portal, cost breakdown, and actionable `howto` fix.

---

## 1. Real Bugs & Gaps Caught in Myaku's Existing Code (Fix Priority #1)

These were verified directly against Myaku's source code by the DeepSeek fleet and should be fixed early in Slice 7/8:

| # | Area | Exact File & Line | Bug / Defect Verified in Code | Fix |
|---|---|---|---|---|
| **B1** | Animation QA | `pkg/observe/temporal.blood:338` (`analyze_motion_ledger_slip`) | **Foot-slip blind spot (~60× under-reporting):** measures foot slip *tick-to-tick only* in world space. A foot sliding 19 mm/tick against a 20 mm threshold accumulates **1.14 m of ice-skating over 60 ticks** and reports **0 findings**, and breaks on moving platforms/slopes. | Accumulate displacement **relative to the supporting surface** across the full planted interval (`FootPlant → FootLift`), gate on both peak velocity and cumulative plant drift, and add angular-domain joint pop checks (`DS-16`). |
| **B2** | 2D Physics | `pkg/phys2/lib.blood` / `solver.blood` (`World2D.step`) | **Wrong substepping + ledger pollution:** runs broadphase `find_pairs`, `match_contacts`, and `emit_impacts` *inside* every substep — 2–3× slower AND emits duplicate `ContactBegan`/`Impact` events in a single tick into the causal ledger. | Adopt **Box2D v3 Soft Step**: run broadphase + narrowphase **once per tick**, track substep anchor separation in velocity/relaxation substeps, emit contact events once per tick (`DS-08`). |
| **B3** | 3D Physics | `pkg/phys3/solver.blood` | **Missing gyroscopic torque term:** asymmetric spinning 3D rigid bodies will not exhibit Dzhanibekov/tumbling dynamics. | Add Catto's GDC 2015 **implicit body-frame gyroscopic solve** (`ω̇ = I⁻¹(T - ω×Iω)`) per tick (`DS-08`). |
| **B4** | 2D Physics CCD & Sleep | `pkg/phys2/solver.blood:548` & `pkg/phys2` sleep wake | **(a) Latent bounce-killer:** `prepare_contacts` checks `if p.penetration < 0.0` before restitution; enabling speculative contacts would park falling balls at `v≈0` and silently kill all bounce. **(b) Missing `began` wake:** `phys2` lacks `phys3`'s `ContactLink.began` wake flag, so moving a static floor into a sleeping stack leaves it embedded. | **(a)** Separate restitution solver stage against captured pre-solve velocity (Box2D v3 `b2_stageRestitution`). **(b)** Add `ContactLink.began` wake + farthest-point linear+angular sleep metric (`DS-10`). |
| **B5** | GPU Readback & Timings | `pkg/draw/readback.blood:71`, `telemetry.blood:5`, `pkg/platform/platform_tests.blood:6` | **Synchronous fence stall** on the `128×72` visibility buffer readback stalls the GPU pipeline; `telemetry.blood` assumes no GPU timestamps because ABI is pinned to SDL 3.4.22 (timestamps land in SDL 3.6). | Replace synchronous stall with a **3-slot async staging ring** (`SDL_DownloadFromGPUTexture` + non-blocking `SDL_QueryGPUFence`) (`DS-06`). Keep blocking path only for deterministic headless `capture` frames. |

---

## 2. Domain 1 — Lighting, Shading & Rendering (`DS-01` .. `DS-07`)

### Track-by-Track Technical Decisions

| Track | Topic | Recommended Stack (MVP → SOTA) | Avoid / Defer |
|---|---|---|---|
| **DS-01** | **PBR BRDF & Energy Conservation** | Separate artist `perceptualRoughness` from `α = p²` at the type level. **GGX + height-correlated Smith + Schlick Fresnel** + **256×256 RG16F DFG LUT** + **Fdez-Agüera** multi-scattering for IBL (`1 - E_spec` OpenPBR dielectric albedo coupling). Upgrade diffuse from Lambert to **EON (2024/2025 JCGT, OpenPBR 1.1.2)** for rough surfaces; add **Tokuyoshi-Kaplanyan geometric specular AA** + normal-map variance mip filtering; gate shaders on **white-furnace CI tests**. | Classic Oren-Nayar; additive diffuse+specular without `(1 - E_spec)` coupling (gains energy). |
| **DS-02** | **IBL, Procedural Skies & Reflections** | **CPU-baked deterministic Blood SH9 irradiance + prefiltered GGX IBL** *(already started in Slice 6 `6-1C` `ibl_cpu.blood`!)* + deterministic CPU DFG LUT baked into `.mpak`. Upgrade sky to **Hillaire (2020) sky-view LUT** (fragment pass, no compute required) + true `SDL_GPU_TEXTURETYPE_CUBE` + trilinear mip filtering. Add **parallax-corrected box probes** for interiors and optional **planar / Hi-Z DDA SSR** for puddles/floors. | Heavy multi-pass compute cubemap generation on frame 1; hardware RT assumptions. |
| **DS-03** | **Real-Time Shadows** | **Stabilized 3–4 cascade CSM** with light-space texel snapping + **Vogel disk PCF with Interleaved Gradient Noise (IGN)** + normal-offset & receiver-plane depth bias. Use **2D-array shadow layers** for cascades, spotlights (4–8), and 6-face point lights (1–2 hero). Add **PCSS** (16+16 taps) strictly on nearest 1–2 cascades and hero spots. | VSM/ESM (light leaking), dual-paraboloid/octahedral point shadows, full UE5 Virtual Shadow Maps, temporal shadow accumulation (breaks replay determinism). |
| **DS-04** | **GI & Ambient Occlusion** | Upgrade Slice 6 SSAO to **XeGTAO / GTAO** (Jimenez 2016, MIT HLSL, compiles cleanly via `shadercross`) + **bent normals** + **1-line closed-form multi-bounce AO** (`A / (1 - ρ(1 - A))`) + Frostbite specular occlusion. For 3D dynamic GI (Slice 8+): **DDGI** probes against SDF/BVH (no hardware RT needed). For 2D GI: **JFA SDF → 2D Radiance Cascades**. | Voxel Cone Tracing (150 MB–1 GB, 15+ ms), Lumen-style surface caches, noisy SSGI requiring temporal SVGF denoising. |
| **DS-05** | **HDR, Tone Mapping, Bloom, Fog & Stylized** | Canonical pipeline: `Linear HDR RGBA16F → exposure → thresholdless Jimenez 6-mip bloom (normalized Karis average) → AgX default (Khronos PBR Neutral for 2D/inspection) → single exact sRGB OETF → optional .cube LUT → SMAA 1× → HUD/UI last → dither`. Ship **analytic height fog**, **toon ramp shading**, and **hybrid inverted-hull (characters) + Sobel depth/normal (world) outlines**. | ACES default (hue skew on saturated neons/blues), naive thresholded bloom (flickering fireflies), TAA enabled in deterministic capture mode, froxel volumetric fog until measured need. |
| **DS-06** | **GPU Architecture, Culling & Zero-Stutter** | **Stay Forward.** Upgrade in strict order: **Instancing** (eliminate per-item uniform push + pipeline bind + draw) → `u64` draw-key sorting → **async 3-slot readback ring** for `128×72` visibility → **Tiled / Clustered Forward+** when scenes exceed 8 local lights. Keep a **deterministic CPU-cull reference path** so GPU culling never diverges replays. Upgrade to KTX2/BC7 textures and pre-baked PSO warm sets. | Visibility Buffer primary renderer (needs bindless/mesh shaders/`drawIndirectCount` absent in SDL3 GPU; loses at stylized triangle density). |
| **DS-07** | **2D Lighting, Radiance Cascades & VFX** | Logical-res 2D G-buffer (`albedo`, `normal`, `emissive`) → **JFA SDF** (deterministic lex tie-break, ~0.3 ms) for crisp soft shadows & AO → **2D Radiance Cascades / Holographic RC (2025)** (6 cascades, `K=2` bounces, world-snapped, zero temporal history = 100% replay-deterministic colored GI!). Render **bloom & color grading at display resolution** after integer upscale so pixel art stays razor sharp. **CPU SoA @ 60 Hz instanced particles/trails** (48 B/instance, 3-frame upload ring) + eye-space soft particles. | Temporal-filtered 2D GI (breaks deterministic replay), logical-res bloom on pixel art (melts pixels), GPU compute particles before CPU SoA hits a measured ceiling. |

*Note on Slice 6 alignment:* Slice 6 `6-1A` (`fc83260`) already added `RGBA16F`, mip uploads, and additive/premultiplied blends; `6-1C` (`a6592ac`) already added CPU SH9 + GGX IBL and multi-material glTF scenes. **Quick cheap wins still open for Slice 6 Wave 2 or early Slice 8:** AgX tone curve + Khronos Neutral toggle, normalized Karis average on bloom downsample 0, and the 1-line multi-bounce AO formula `A / (1 - ρ(1 - A))`.

---

## 3. Domain 2 — Physics (`DS-08` .. `DS-12`)

### Track-by-Track Technical Decisions

| Track | Topic | Recommended Stack (MVP → SOTA) | Avoid / Defer |
|---|---|---|---|
| **DS-08** | **Constraint Solvers** | Evolve existing SI solver to **Box2D v3 Soft Step** (~250 LOC delta): move broadphase/narrowphase **outside** substeps (fixes B2!), add mass-independent `(hertz, damping_ratio)` softness + substep anchor separation tracking + relaxation pass. Keep `phys3`'s 8-sweep coupled manifold block-LCP; add **Catto's implicit body-frame gyroscopic solve** (fixes B3!). | Rewriting rigid bodies in XPBD or AVBD (keep XPBD for soft bodies only); Featherstone for ordinary rigid piles. |
| **DS-09** | **Broadphase & Narrowphase** | Upgrade to **Dynamic AABB Tree** broadphase (handles mixed static/dynamic + ray/shape casts cleanly). Zero-alloc fixed-scratch **GJK + EPA** (Jolt-style 4-point simplex with Voronoi bitmask, NaN-safe `<` comparisons, one collapse restart) + **Gregorius SAT / Sutherland-Hodgman face clipping** for crisp box/hull manifolds + **Terdiman/Jolt internal-edge removal** (and Box2D chain ghost vertices in 2D) to kill phantom ghost collisions on flat seams. | Per-pair heap allocations; raw GJK/EPA without face clipping for box stacks (causes jitter). |
| **DS-10** | **CCD, Tunneling & Sleeping** | **4-phase rollout:** (P1) Widen narrowphase to speculative distance + move restitution into a **separate Box2D v3 stage** (fixes B4a!) + gate `Impact` ledger events on actual contact + add `phys2` `ContactLink.began` wake + farthest-point sleep metric (fixes B4b!). (P2) **Linear-cast CCD** for fast dynamic-vs-static bodies (`0.25×` core fallback). (P3) **Bilateral TOI** strictly for `is_bullet` dynamic-vs-dynamic. (P4) Persistent islands + manifold recycling only if profiling shows >3% tick cost. | Conservative advancement; using high substep counts to fix tunneling; velocity-dependent speculative distance; including island IDs in `state_hash`. |
| **DS-11** | **Joints, Ragdolls & Soft Bodies** | Generalize `phys3/joints.blood` into a flat **SI constraint-row kernel** (hard equality, one-sided limits, motors, implicit harmonic soft rows) with **`(frequency_hz, damping_ratio)` as the sole public spring API**. Ragdolls: maximal-coordinate with **hinge + swing-twist cone limits** (Jolt-style) + 2–4 substeps + clamped implicit PD drives. Soft bodies/cloth/ropes: **separate XPBD particle lane** (distance/bend/volume/shape-matching), one-way coupling first, opt-in two-way later. | Euler-angle 6-DOF limits for human limbs (gimbal lock/pop); explicit `F = kx - dv` springs; rewriting rigid bodies to XPBD. |
| **DS-12** | **Determinism & Character Controllers** | **Strict IEEE-754 `f32` (no fixed-point!)** — verified `blood 0.0.23` emits zero FMA/fast-math and zero `libm` symbols. Add `FpEnv` guard + `DeterminismDomain` handshake + CI `nm -u` / IR attribute checks. Add `Shape3D.Capsule` + exact capsule cast → build **kinematic collide-and-slide character controller** (`pkg/char`, integer tick coyote/jump-buffer timers, every `dv` tagged with `ImpulseSource.Controller` for `why()`). Ship **Causal² replay manifold diff (`myaku why --collapse`)** — zero runtime overhead, explains exact `feature_id` warm-start drops in ~100 tokens! | Fixed-point physics; floating-capsule default controller; branching `if record_causal` inside hot inner body loops (hoist out of loop / compile out in `myaku-player`). |

---

## 4. Domain 3 — Animation & AI Motion Verification (`DS-13` .. `DS-16`)

### Track-by-Track Technical Decisions

| Track | Topic | Recommended Stack (MVP → SOTA) | Avoid / Defer |
|---|---|---|---|
| **DS-13** | **Skinning, Blending & Inertialization** | **Dual-Quaternion Skinning (DQS)** default for rigid 3D skeletons (prevents candy-wrapper twist collapse); keep **LBS** for 2D and rigs with animated scale/shear. Replace raw crossfade with **Bollo offset inertialization** (Slice 7/8A) then **Holden Dead Blending** (single-clip transitions without retaining old clip!). 1D/polar-2D/barycentric blend spaces + **ACL-style quantized tracks** (constant elision, range reduction, smallest-3 quats). Never inertialize root motion. | Default crossfading on rapid locomotion cuts (accumulates blend trees / ghost events); DQS on non-uniformly scaled rigs without fallback. |
| **DS-14** | **IK, Foot Planting & Secondary Motion** | **Analytic two-bone IK** (`pkg/motion/ik.blood`) + **bounded pelvis drop** + **cubic-inertialized foot lock** + swing-twist cone limits (aim/shoulders/hips) + **fixed-dt semi-implicit spring chains** with position projection for hair/capes/tails. Write every kernel using **only IEEE-754 `+ − × ÷ √`** (zero `exp`/`sin`/`cos` in authoritative IK/springs → guaranteed D2 cross-platform bit-exactness!). | CCD IK (strictly dominated by analytic/FABRIK); general Jacobian DLS until multi-contact grips need it; closed-form `exp`/`cos` springs in deterministic sim. |
| **DS-15** | **Motion Matching, Root Motion & Game Feel** | Keep `MotionMachine` + blend trees as the backbone. Priority 1 (massive game feel): **root-motion extraction** + **motion warping** (exact attack/vault target alignment with ledger error reporting) + **combat phase/cancel/input-buffer data** + **participant-scoped hitstop** (unscaled time, max-not-stack). Priority 2 (Slice 8+): small curated-DB (15–30 clips) offline-indexed **Motion Matching** (2-layer AABB / PCA-KD index verified identical against brute force). | Learned Motion Matching (needs huge cleaned mocap dataset; solves a RAM problem small Blood DBs don't have). |
| **DS-16** | **AI Verification & Retargeting** | **Fix B1 immediately:** support-relative cumulative foot-slip over full `FootPlant→FootLift` intervals (`pkg/observe/temporal.blood` + `FootSlipSample` support-frame fields). Add **angular-domain pop checks** (catches 90° limb snaps with stationary root), **per-body-part semantic IDs** (head/torso/limbs/weapon in `128×72`, with opt-in `256×144` escalation), **error-bounded trajectory digest compression** (`pkg/observe/digest.blood` — fulfills `architecture.md`'s token-compact animation reading!), swept-weapon hit-window checks, and **shared-ledger retargeting** (`pkg/observe/retarget.blood`) so the retargeter and QA verifier use the *exact same* contact lock and slip function. | Learned foot-contact detectors like UnderPressure (worse than Myaku's authored Intent markers); separate retarget vs QA pipelines that disagree. |

---

## 5. Domain 4 — Pathfinding, Steering & Observable Navigation (`DS-17` .. `DS-20`)

### Track-by-Track Technical Decisions

| Track | Topic | Recommended Stack (MVP → SOTA) | Avoid / Defer |
|---|---|---|---|
| **DS-17** | **2D Pathfinding, Any-Angle & Flow Fields** | **Slice 7 Core:** SoA **Grid A\*** (~24–30 B/cell) with **indexed 4-ary heap**, fixed-point octile costs, and **true-clearance gating** per agent size class + **Flow Fields / Dijkstra maps** cached per `(goal, size_class, map_version)` for O(1)/agent crowds. **Slice 8 Accelerators:** **JPS+** (static uniform grids) + **HPA\*** (huge maps). **Slice 8+ Exact End-State:** **Polyanya** compromise-free convex 2D navmesh. | Full JPS+ Goal Bounding before profiling (high memory); Continuum Crowds before plain flow fields + local avoidance. |
| **DS-18** | **3D NavMesh, Funnel & Dynamic Worlds** | **Slice 7 Core:** **Analytic layered 2.5D navgrid** built directly from `phys3` shapes (`Sphere | Box | Plane` + `Capsule`) in ~800 LOC (skips 8,000 LOC of triangle voxelization!) wrapped in Recast/Detour-shaped `NavQuery` (`Poly`/`Link`/portals/off-mesh links) + mandatory **60-line Simple Stupid Funnel** + `phys3.raycast3d` height grounding. **3-tier dynamics:** Tier 1 cost-only (mud/fire) → Tier 2 flag flips (doors) → Tier 3 deterministic tile rebake (`N` tiles/tick, never ms budgets). **Slice 8+:** Offline Recast voxelizer behind the exact same `NavQuery` API when arbitrary triangle terrain arrives. | Edge-midpoint pathing (zig-zaggy); runtime polygon CSG carving (poisons determinism & breaks `state_hash`); wall-clock ms budgets for tile rebuilds. |
| **DS-19** | **Local Avoidance, ORCA & Context Steering** | **Default grounded AI (both 2D and 3D XZ):** **2D ORCA** (reciprocal velocity half-planes + static wall half-planes) feeding the kinematic character controller, with a tiny residual **PBD depenetration** pass only. **Hero / hazard / non-humanoid / 3D flyers:** **Lexicographic Context Steering** (minimize danger → maximize interest → tie-break toward current heading — *never* `interest * (1 - danger)`!). Pick **one** primary mode per archetype — never stack ORCA + Context + Physics separation on the same agent. | Social Force model (stiff, explodes/clogs); old RVO; per-agent `HashMap` RVO2 port; stacking multiple primary avoidance layers; making ORCA the player controller. |
| **DS-20** | **Deterministic, Tactical & Self-Explaining Nav** | **7 Non-Negotiable Determinism Rules:** (1) All nav costs in exact **`i64` Q16.16** (zero `f32` comparisons); (2) canonical heap key `(f_q16, h_q16, content_index)`; (3) expansion-count budgets (not ms), frontier/cache/revisions hashed into checkpoints; (4) `navmesh_hash` in net session handshake; (5) server-authoritative `PathHandle`; (6) `NetId`-sorted ORCA neighbors with pair-hash side tie-break; (7) **`PathResult` NEVER returns bare `Option`** — mandatory typed `NavFail` enum (`UnreachableComponent`, `ClearanceTooNarrow`, `DoorLocked`, `ExpansionBudgetHit`, `OffNavStart`, etc.) + cost-attribution vector + `howto` remediation + optimality certificate exposed via **`myaku nav why` / `myaku nav audit`**. Add tactical influence/cover layers when enemy AI lands. | Floating-point `f = g + h` comparisons; insertion-order heap ties; `HashMap` iteration over neighbors; silent `None` path failures. |

---

## 6. Consolidated Execution Roadmap (Slice 7 + Slice 8)

Once **Slice 6** finishes and merges cleanly to `main`, execute in two clean slices via a fresh pure-orchestrator thread (`gemini-4-neon`, `thought_level: "xhigh"`):

### Slice 7 — Navigation, Authoring DX, Clips & Critical Correctness Fixes
*Combines the planned Slice 7 features (`docs/architecture.md`) with the zero-regret architectural foundations from `DS-12`, `DS-16`, `DS-17..DS-20`:*
- **Track 7A — `pkg/nav` Deterministic 2D & 2.5D Core (`DS-17`, `DS-18`, `DS-20`):**
  - Exact `i64` Q16.16 costs, canonical `(f, h, content_index)` 4-ary indexed heap, expansion-count budgets.
  - 2D SoA Grid A\* with true clearance + cached Flow Fields.
  - 3D analytic layered 2.5D navgrid directly from `phys3` shapes + 60-line Simple Stupid Funnel + 3-tier dynamics (cost / flag / deterministic tiles-per-tick rebake) + off-mesh links.
  - Local avoidance: 2D ORCA (`NetId`-sorted, pair-hash tie-break, grounded 2D & 3D XZ) + Lexicographic Context Steering (`DS-19`).
  - Mandatory typed `NavFail` + cost attribution + `howto` diagnostics (`myaku nav why`, `myaku nav audit`), `navmesh_hash` in handshake.
- **Track 7B — Cinematic Cameras & One-Command Video Clips (`architecture.md` Slice 7):**
  - `pkg/cam`: deterministic spline dolly, target-tracking orbit, look-at damping, and camera cuts keyed to tick timelines.
  - `myaku record <scenario> --ticks N --out clip.mp4`: headless Metal frame sequence + deterministic WAV audio muxed via `ffmpeg` (BT.709, verified sync) with zero external editor required.
- **Track 7C — Game Authoring CLI & Safe Live Blood Reload (`architecture.md` Slice 7 / Systole pattern):**
  - `myaku new <game>`, `myaku dev <game>`, `myaku step`, `myaku expect`, `myaku shot` session workflow for building standalone games outside `apps/lab`.
  - Transactional process-replacement Blood hot reload: checkpoint state → build candidate binary → boot & validate restored state + schema version → swap live process or rollback cleanly on failure.
- **Track 7D — Critical Correctness & Observability Fixes (`B1`–`B5`):**
  - **B1 (`DS-16`):** Fix cumulative support-relative planted-foot slip + angular pop checks + per-body-part semantic IDs + `pkg/observe/digest.blood` trajectory compression.
  - **B2 & B3 (`DS-08`):** Move `World2D` collision/event emission outside substeps (Box2D v3 Soft Step core) + add implicit body-frame gyroscopic torque to `phys3`.
  - **B4 (`DS-10`):** Fix `phys2` speculative restitution stage + `ContactLink.began` sleeper wake + farthest-point sleep metric.
  - **B5 (`DS-06`):** Non-blocking 3-slot async staging ring for live `128×72` GPU visibility readback (preserving blocking path for headless deterministic captures).

### Slice 8 — SOTA Visual, Physics & Motion Polish (Research-Driven Upgrades)
*High-impact SOTA upgrades synthesized from all 20 tracks — only after Slice 7 is green on `main`:*
- **Track 8A — SOTA 3D Lighting & Post (`DS-01`, `DS-02`, `DS-03`, `DS-04`, `DS-05`, `DS-06`):**
  - **BRDF & Sky:** Fdez-Agüera multi-scattering + EON rough diffuse + Tokuyoshi-Kaplanyan specular AA + white-furnace CI test; Hillaire sky-view LUT + true `TextureCube` trilinear mips.
  - **AO & Post:** Upgrade SSAO to **XeGTAO** with bent normals + 1-line multi-bounce AO `A/(1-ρ(1-A))` + Frostbite specular occlusion; **AgX** default + Khronos PBR Neutral mode; **normalized Karis** thresholdless 6-mip bloom; **SMAA 1×**; analytic height fog & hybrid toon/crease outlines.
  - **Shadows & Throughput:** Stabilized 4-cascade CSM + Vogel/IGN PCF + receiver-plane bias (optional PCSS on cascade 0/hero spot); instanced draw submission + `u64` draw-key sorting.
- **Track 8B — SOTA 2D Lighting & VFX (`DS-07`):**
  - Logical-res 2D G-buffer + deterministic JFA SDF soft shadows & AO + **2D Radiance Cascades** (6 cascades, `K=2` bounces, zero temporal history) + **display-resolution bloom** for razor-sharp pixel art + instanced CPU SoA particles/trails.
- **Track 8C — SOTA Physics & Character Controller (`DS-09`, `DS-10`, `DS-11`, `DS-12`):**
  - `Shape3D.Capsule` + exact capsule cast + deterministic kinematic collide-and-slide `pkg/char` controller with `ImpulseSource.Controller` + **`myaku why --collapse`** zero-overhead replay manifold diff.
  - Speculative contacts + fast-body linear-cast CCD + bilateral TOI for `is_bullet`.
  - Dynamic AABB tree + zero-alloc GJK/EPA + Gregorius SAT face clipping + internal-edge removal.
  - Flat SI constraint-row kernel (`Hz`/`zeta`), hinge + swing-twist ragdoll limits, and separate XPBD particle lane (ropes/cloth/soft blobs).
  - `FpEnv` guard + CI IR/libm determinism audit.
- **Track 8D — SOTA Motion, IK & Feel (`DS-13`, `DS-14`, `DS-15`, `DS-16`):**
  - **Dual-Quaternion Skinning (DQS)** default for rigid 3D rigs + **Bollo inertialization** → **Holden Dead Blending**.
  - Pure IEEE `+−×÷√` **analytic two-bone IK** + cubic-inertialized foot lock + bounded pelvis drop + semi-implicit secondary spring chains.
  - **Root motion + motion warping** + combat cancel/input-buffer + participant-scoped hitstop.
  - **Shared-ledger retargeting (`pkg/observe/retarget.blood`)** verified by the exact same cumulative foot-slip checker.

---

## 7. Index of Full Raw DeepSeek Research Briefs

All 20 complete unedited research briefs (exact equations, HLSL shaders, Blood structs, edge-case traps, and primary citations) live in:  
`/Users/kevin/.t3/userdata/providers/antigravity/ac0a3dfd6dddb20962cecff6ee5fe65e19d3923be20e52c5ab52ff877f7e4c32/antigravity-acp/brain/1b54a7c5-655f-468f-9660-009eba9d8926/scratch/ds-raw/`

- **Lighting & Rendering:** `DS-01.md` (PBR/EON/Multi-Scattering), `DS-02.md` (IBL/Sky/Reflections), `DS-03.md` (CSM/PCSS/Shadows), `DS-04.md` (XeGTAO/Multi-Bounce/DDGI), `DS-05.md` (AgX/Karis Bloom/SMAA/Fog/Stylized), `DS-06.md` (SDL3 GPU Arch/Instancing/Async Readback), `DS-07.md` (2D Radiance Cascades/JFA SDF/VFX)
- **Physics:** `DS-08.md` (Box2D v3 Soft Step/Gyroscopic), `DS-09.md` (Dynamic AABB/GJK-EPA/SAT/Internal Edges), `DS-10.md` (Speculative CCD/Bilateral TOI/Sleeping), `DS-11.md` (Constraint-Row Joints/Swing-Twist Ragdolls/XPBD Soft Lane), `DS-12.md` (IEEE f32 Determinism/Kinematic Character/`why --collapse`)
- **Animation:** `DS-13.md` (DQS/Inertialization/Dead Blending/ACL), `DS-14.md` (Deterministic Two-Bone IK/Foot Lock/Springs), `DS-15.md` (Root Motion/Motion Warping/Hitstop/Motion Matching), `DS-16.md` (Cumulative Foot-Slip/Angular Pops/Trajectory Digest/Shared-Ledger Retargeting)
- **Pathfinding & Navigation:** `DS-17.md` (2D Grid A\*/Flow Fields/JPS+/Polyanya), `DS-18.md` (3D Analytic 2.5D Navgrid/Funnel/3-Tier Dynamics), `DS-19.md` (ORCA/Lexicographic Context Steering/PBD), `DS-20.md` (Q16.16 Determinism/Typed `NavFail`/`myaku nav why`)
