# Myaku `v0.3.2` — Smooth Character Bodies, Core Animation/Socket/Import Wiring, and Mesh-First VFX + Studio Workbench

> **Status:** Shipped in `v0.3.2` (on macOS Apple Silicon / Metal, Blood `0.0.25`, Baku `0.7.5`).
> **Design rule:** Pure, composable engine and offline authoring building blocks only — zero hardcoded genre presets, zero throwaway test levels, zero Studio/lab/Baku symbols in `myaku-player`, strict IEEE-754 determinism (`!calls_libm`), and `@budget(max_heap_allocs: 0)` on warmed hot kernels.

---

## Summary of Shipped Building Blocks

### Phase 1 — Smooth Character Body & Rig Building Blocks in Baku (`recipes/baku/`, `assets/models/`)

Replaces rigid 14-bone box characters and one-off costume scripts with parameterized, reusable geometry and rigging primitives in headless Blender 5.3 (Baku):

| Module / Asset | Delivered Capabilities |
| --- | --- |
| `recipes/baku/rig_standard.js` | Parameterized 27-bone canonical humanoid layout (23 canonical body bones matching `pkg/motion/humanoid.blood` `SLOT_NAMES` with `MappingSource.Exact` + 4 non-deforming named socket leaf bones `HandSocketR`, `HandSocketL`, `BackSocket`, `HeadSocket`) in strict topological order, relaxed ~34° A-pose; generic `buildArmature` (works for humanoid and non-humanoid/creature/prop rigs), `rigPoser` (FK/aim/2-bone IK/NLA clips), region-masked 3D capsule multi-bone weighting (`maxInfluences = 4`), deterministic pure-JS topology-aware Laplacian weight smoother (`smoothWeightsOnMesh`), and Myaku-safe GLB export (`exportMyakuGlb`, tangent sanitization, `-0.0 -> +0.0` canonicalization, constant tracks cut to their first and last key). |
| `recipes/baku/body_kit.js` | Seamless watertight anatomical humanoid body via sculpted muscle/form lofts + Blender `VOXEL` remesh + organic smooth + symmetric decimation, parameterized by plain numeric body dimensions (`height`, `headRatio`, `build`, `shoulderWidth`, `hipWidth`, `headScale`, etc.). `meshReport` returns `V − E + F` and genus, and `buildHumanoidBody` throws unless the skin is genus 0. Also exports generic creature builders `buildLoftShell`, `buildLimbChain`, and `addMuscleBlob`. |
| `recipes/baku/wardrobe_kit.js` | Reusable padded PBR swatch/surface atlas bakers, Catmull-Rom cloth ribbons (`clothRibbon`), band rings (`bandRing`), and garment/armor loft builders (`garmentLoft`, `dressBody`) attaching cleanly to any `rig_standard` skeleton with smooth capsule weights. `dressBody` names any bone in a part's weights that the body skin lacks. |
| `recipes/baku/humanoid_base.js` → `assets/models/humanoid_base.glb` | Reference base humanoid (`5,398` triangles, `3,265` exported / `2,701` welded vertices, `8,097` edges, `V − E + F = 2`, one closed genus-0 shell, `0` open edges, `0` degenerate faces, `0` flipped UVs, soles at `0.000 m`, height `1.798 m`, `96.2%` multi-bone weighted, `0` vertices weighted to sockets, `27` joints with all `23` body bones mapped `Exact` + `4` sockets, `Idle` 3.0 s + `ArticulationCheck` 5.0 s, `700,100` bytes deterministic across fresh sessions). Visually verified across 6 Baku contact-sheet views (Front A-pose, Side silhouette, Back 3/4, Deep crouch, Overhead twist, Sprint stride) and 6 close-ups of both hands (back, palm, fingertips). |
| `pkg/motion/character_asset_tests.blood` | Verifies both legacy `character_walker.glb` and new `humanoid_base.glb` (geometry, genus 0, tangents, soles, two-key constant tracks, >90% multi-bone weighting, `Exact` humanoid mapping, all 4 sockets via `SocketTable.from_gltf` with zero-alloc world evaluation, `BipedJointMap.from_skeleton` validity, and `Idle`/`ArticulationCheck` deformation & volume preservation). |

---

### Phase 2 — First-Class Sockets, `HumanoidMap` Gait, Hardened glTF Import, Motion Signals, Action Timing & Studio/CLI Wiring

| Area | Files | Delivered Capabilities |
| --- | --- | --- |
| **First-Class Bone Sockets** | `pkg/motion/socket.blood`, `pkg/motion/socket_tests.blood`, `pkg/draw/gltf_import.blood`, `pkg/studio/model.blood` | `BoneSocket` and `SocketTable` discovering leaf socket bones (`*Socket*`) and non-joint socket child nodes from glTF plus programmatic `register`/`register_local`. Zero-allocation `eval_world` / `eval_all` directly from `JointPalette` (`@budget(max_heap_allocs: 0)`). |
| **`HumanoidMap` Gait Wiring** | `pkg/motion/gait.blood`, `pkg/motion/humanoid_tests.blood`, `pkg/motion/locomotion_fsm_tests.blood` | `BipedJointMap.from_skeleton` now resolves joints via `auto_map_humanoid` instead of hardcoded `hero_explorer` names or raw index fallbacks (`1..13`), exposing explicit `mapping_valid` and `missing_bones` diagnostics. |
| **Hardened Drop-In glTF Import** | `pkg/motion/{skeleton,clip,blend,inertial,dqs}.blood`, `pkg/draw/{gltf_import,gltf_scene,mesh3d,skinned3d,pbr_renderer3d}.blood`, `pkg/motion/morph_tests.blood` | Stable topological joint auto-sorting in `Skeleton.from_gltf` with lockstep IBM and `JOINTS_0` remapping (`gltf_joint_to_sorted` / `sorted_to_gltf_joint`) while still rejecting cycles (`.CycleDetected`); animated skipped ancestor wrapper folding/composition instead of failing `.AnimatedSkippedAncestor`; rigid unskinned bone-parented accessory support (`RigidAttachment3D`); per-draw-item `SkinBinding3D` automatic DQS→LBS fallback when bones animate non-uniform scale; and glTF morph-target `weights` channels (`MorphChannel`, zero-alloc `MorphWeights` sampling, and vertex-aligned morph target deltas). `v0.3.2` imports and samples the weights but does not deform the mesh with them; see [Morph targets](#morph-targets). |
| **Presentation Frame Stepping** | `pkg/motion/anim_stack.blood`, `pkg/motion/anim_stack_tests.blood` | Opt-in presentation-only `PoseStepper` (`pose_hold_ticks`, default `1`) for stepped comic/anime timing ("on twos"/"on fours") while simulation, root motion, hitboxes, and inputs stay at full 60/120 Hz (`@budget(max_heap_allocs: 0)`). |
| **Controller Motion Signals** | `pkg/char/lib.blood`, `pkg/char/signals_tests.blood` | Deterministic per-tick `MotionSignals3D` and `MotionSignals2D` on `step_observed`: realized velocity/speed (post-collision), facing-local movement direction, longitudinal acceleration & braking/accelerating flags, shortest signed facing error, and landing impact velocity (`just_landed` / `just_left_ground`). Preserves v0.3.1 hashes by default (`MotionSignalConfig.hash_history` opt-in). |
| **Action Timing Primitives** | `pkg/motion/combat.blood`, `pkg/motion/combat_timing_tests.blood` | Pure, parameter-driven `ChargeState` (configurable min/full/overcharge ticks, `ChargeCurve` (`Linear`, `EaseIn`, `EaseOut`, `Smoothstep`, `Pow`), up to 8 tiers, hitstop-aware, zero-alloc `step(ChargeInput, mut events)`) and `GuardState` (configurable deflect window, optional block fallback, anti-spam window shrinking & recovery, optional cooldown, hitstop-aware, zero-alloc `step(GuardInput, mut events)` and `resolve_incoming_hit`). |
| **Studio Workbench & CLI Wiring** | `apps/studio/{desk,panels,commands}.blood`, `apps/lab/{studio_host,studio_models,studio_stage,commands,commands_s4,commands_motion,main}.blood` | Connects `Desk`'s `ProceduralGaitPreview` (all 9 moods + speed) and `TimeOfDayControl` (sky/IBL/exposure) directly to `StudioHost` / `WorkbenchPicture`; adds selectable socket list & live preview baton in Model Workbench; exposes `myaku retarget --source SRC.glb --target DST.glb [--clip NAME] [--ticks N] [--json]` and `myaku temporal --model PATH.glb` with `[Structural]`/`[Observed]` evidence reports. |

---

### Phase 3 — Mesh-First HDR VFX Building Blocks & Standalone `myaku-studio --mode vfx` Test Floor

Extends the single prewarmed premultiplied/additive HDR VFX pipeline (`VfxRenderer`, zero PSO misses, `@budget(max_heap_allocs: 0)` hot loops):

| Area | Files | Delivered Capabilities |
| --- | --- | --- |
| **Parametric Shells, Custom Meshes & Mesh Bursts** | `pkg/world/vfx_shell.blood`, `pkg/world/vfx_effect.blood`, `pkg/author/vfx_mesh.blood`, `pkg/world/vfx_shell_tests.blood` | `.Shell` geometry (`Cylinder`/`Crown`, `Cone`, `Hemisphere`/`Dome`, `WorldQuad`/`Decal` with `v ∈ [0,1]` base→tip UVs and depth-biased/terrain-conforming ground decal support); `.Mesh` geometry feeding arbitrary `.glb` or `pkg/procgen` meshes into `VfxVertex` buffers; ballistic spinning `.MeshBurst` debris chunks within the 131,072 transient vertex budget. |
| **Non-Linear Curves & Vertex Displacement** | `pkg/world/{vfx_effect,vfx_material}.blood`, `shaders/src/vfx.vert.hlsl`, `pkg/draw/vfx_gpu.blood` | Zero-alloc `VfxCurve` (`Linear`, `EaseOut`, `EaseIn`, `Smoothstep`, `Bell`, 4-knot `Knots`) on scale, opacity, erode threshold, and spin; optional scrolling noise vertex displacement along vertex normals in `vfx.vert.hlsl` weighted by `pow(uv.y, power)` so flame crowns stay rooted at `v=0` while tips writhe organically (112-byte `std140` `VfxVertUniform`, cooked via `tools/cook_shaders.sh --spirv-cross`). |
| **Procedural/Disk Masks & Multi-Stop HDR Ramps** | `pkg/procgen/{texgen,tex_patterns,vfx_assets}.blood`, `pkg/author/vfx_recipe.blood`, `shaders/src/vfx.frag.hlsl`, `pkg/draw/vfx_gpu.blood` | Tileable procedural VFX masks (`wispy_fbm`, `voronoi_cracks`, `cellular_smoke`) alongside PNG and uncompressed R8/RGBA8 KTX2 disk masks; inline multi-stop HDR color ramps (`gradient_stops`) auto-baked into 256×1 LUTs with HDR peak scaling in `VfxFragUniform` (160-byte `std140`), enabling opaque pitch-black cores with blazing HDR rims in one draw call. |
| **3D Transforms, Dual-Socket Trails & Transient Lights** | `pkg/world/{vfx_effect,vfx_ribbon3d}.blood`, `pkg/draw/pbr_renderer3d.blood` | `VfxEffect3D.step_transform(Mat4)` + per-layer local offset/orientation; `TrailPool3D.push_edge(base, tip)` for edge-hugging dual-socket blade trails; optional transient point-light flashes (`VfxLightSpec`) collected zero-alloc and merged into `PbrRenderer3D.local_lights`. |
| **Standalone Studio VFX Test Floor & Showcase Recipes** | `pkg/studio/vfx_floor.blood`, `apps/lab/studio_vfx.blood`, `apps/studio/vfx_floor.blood`, `prefabs/vfx/{recipes,looks}.json` | `myaku-studio --mode vfx [--vfx-dir DIR] [--vfx-recipe ID] [--vfx-look LOOK]` renders any `VfxRecipe` on a lit neutral dark checkerboard floor with file hot-reload across all three JSON libraries, frame scrubbing, slow-mo (`0.1x`/`0.25x`/`0.5x`/`1.0x`), bloom toggle, three backdrops (`Void`/`Charcoal`/`Grey`), and recipe/look pickers. Ships `flame.dark_crown`, `slash.blade_sweep`, and `impact.ground_crack` showcase recipes. |

---

## Morph targets

`v0.3.2` imports glTF morph-target `weights` channels as `MorphChannel` and samples them into `MorphWeights` without allocating. The importer also keeps the vertex deltas, aligned with the mesh vertices. The renderer does not apply them yet, so a morph-animated mesh draws in its base shape. GPU vertex-delta skinning is queued for the next milestone.

---

## Post-Review Hardening

| Area | Change |
| --- | --- |
| **Gait on A-pose and clavicle rigs** (`87e6ffd`) | `GaitController` turns the upper body and arms in character space instead of each bone's local frame. Arms on rigs such as `humanoid_base.glb` now hang beside the torso, swing against the legs and flex forward. |
| **Gait scale and facing** | Gait follows the rig's own scale and facing basis. |
| **Reference humanoid** | The voxel remesh had fused neighbouring fingers at four points, giving the mesh genus 4. Wider finger gaps bring it to genus 0. The recipe and `character_asset_tests.blood` both check this. |
| **Constant-track pruning** | 120 of 162 tracks never move and now keep two keys each. Keyframe data drops from 261,360 to 85,256 bytes, and every sampled value stays within `1e-6` of the full export. |
| **Clean CI runners** | The CI and release jobs run `blood pkg fetch` before their first `blood` build or check. The release gate also runs the `pkg/world`, `pkg/motion` and VFX pipeline tests. |
| **VFX self-occlusion** | Non-additive VFX layers occlude themselves correctly. |
| **Wrapper continuity** | Animated wrapper nodes carry through root motion, ACL compression and inertial blending. |
| **Multi-skin caching** | Models with several skins cache each one separately. |

---

## Verification & Release Gates

Run from the repository root on macOS Apple Silicon (Blood `0.0.25`, SDL3, Metal, Baku `0.7.5`, `glslang` + `spirv-val` + `spirv-cross`):

```sh
# 1. Re-cook and verify shaders
tools/cook_shaders.sh --spirv-cross

# 2. Check & lint (0 findings)
blood pkg fetch
blood check --frozen
blood lint --frozen

# 3. Native + Metal test suites (including VFX captures & Studio Workbench/VFX floor)
mkdir -p .myaku/review/vfx
MYAKU_VFX_CAPTURE=.myaku/review/vfx MTL_DEBUG_LAYER=1 \
  blood test --frozen --engine native --all-reaching --release --skip-tag fuzz --timeout 120
blood test --frozen --engine vm --tag fuzz --timeout 120

# 4. Rebuild the reference humanoid and its two review sheets
ba --session myaku-humanoid script recipes/baku/humanoid_base.js --root "$PWD" \
  --params '{"qa":".myaku/review/humanoid_base_qa.png","handQa":".myaku/review/humanoid_base_hand_qa.png"}'
ba --session myaku-humanoid session.shutdown

# 5. Cross-track CLI evidence checks on humanoid_base.glb
blood build --release apps/lab -o .myaku/bin/myaku
.myaku/bin/myaku temporal --model assets/models/humanoid_base.glb --ticks 90 --digest
.myaku/bin/myaku retarget --source assets/models/character_walker.glb --target assets/models/humanoid_base.glb --clip Walk --ticks 90

# 6. Determinism & shipping player isolation gates
tools/audit_determinism.sh
tools/package_release.sh --verify
```
