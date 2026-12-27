# Myaku (脈) — Slice 9 Plan: Biome-Agnostic Outdoor Worlds & Procedural Asset Factory

**Status:** Approved & queued behind **Slices 7 & 8** (do not merge into `/Users/kevin/code/github/kevmok/myaku` until Slice 8 is 100% verified on `main`).  
**Prerequisite Baseline:** Slices 0–8 complete on `main` — specifically consuming:
- **Slice 7:** `pkg/nav` deterministic 2D/2.5D pathfinding + ORCA, `pkg/cam` spline/orbit timelines, `myaku record` BT.709 MP4 + synced WAV capture, `myaku new` + safe live reload, cumulative support-relative foot-slip verifier (`B1`).
- **Slice 8:** Instanced 3D drawing (`u64` draw-key sorting), 4-cascade CSM shadows, AgX + Khronos Neutral + normalized Karis bloom + SMAA 1×, XeGTAO + bent normals + multi-bounce AO, analytic height fog, `Shape3D.Capsule` + kinematic `pkg/char` controller, DQS + Dead Blending + pure-IEEE deterministic two-bone IK & foot lock, and separate XPBD soft-body lane.

---

## Core Design Principles

1. **100% Biome-Agnostic & Data-Driven:** Zero hardcoded biomes, climates, tree species, or color palettes inside engine packages (`pkg/draw`, `pkg/phys3`, `pkg/author`, `pkg/world`). Any game or AI agent chooses its own biome purely through scene data, `Surface` bindings, heightmaps, `.hdr` skies, liquid presets (or none), and procedural recipes — proven in `smoke-9` via a data-only biome swap test.
2. **Offline Asset Factory Only (`AGENTS.md` Invariant #7):** Neither **Bloodshot** nor **Baku** is ever a runtime dependency of `myaku-player` or engine packages. Bloodshot's MIT-licensed Blood modules / CLI run strictly offline at asset-cook time (`recipes/bloodshot/`), with proper attribution in `THIRD_PARTY_NOTICES.md`.
3. **Native Steam-First Focus:** No browser/WASM split. All rendering targets Myaku's native SDL3 GPU (Metal / Vulkan / D3D12) HLSL→MSL pipeline, with shareable 60 FPS clips produced natively via `myaku record`.
4. **Honest AI Verification:** Every new visual/world capability is covered by deterministic checks (`smoke-9`) proving terrain↔physics agreement, zero floating/sunken scatter, real water shoreline foam/depth delta, instanced draw budgets, and zero foot-slip regressions on sloped terrain.

---

## Track 9A — Generic Terrain, Water/Liquids, Cloud `.hdr` Skies & Extended PBR (`pkg/draw`, `pkg/phys3`, `pkg/author`)

### 1. Continuous Heightmap Terrain (Visual + Physics 1:1)
- **`pkg/phys3` Heightfield Collider:** Add `Shape3D.Heightfield` (deterministic grid heights, exact cell-triangle lookup, raycast & capsule/sphere/box collision queries) using strict IEEE-754 `f32` (`+ − × ÷ √` only, D2-safe across platforms).
- **`pkg/draw` Terrain Mesh & 4-Layer Splat Shader (`terrain3d.vert/frag.hlsl`):**
  - Chunked heightmap mesh built deterministically from the exact same height grid used by `phys3` (zero visual/collision drift).
  - Height + slope + authored splat-weight blending across up to **4 unified `Surface` layers** (e.g., trail/sand/grass/rock, snow/ice/slate/pebbles, dune/sandstone/scrub/clay, basalt/ash/moss/dirt) with **triplanar projection on steep slopes** so cliffs never stretch UVs.
  - Queries `Surface` at contact point so footsteps, friction, and impact foley automatically switch as characters cross ground materials.
  - Integrates with Slice 8's 4-cascade CSM shadows, XeGTAO, height fog, and AgX tone mapping.

### 2. Data-Driven Water / Liquid Plane (`water3d.vert/frag.hlsl`)
- Optional per-scene liquid layer (`WaterDef3D`: `enabled`, `level_y`, `shallow_color`, `deep_color`, `clarity_depth`, `foam_width`, `foam_color`, `ripple_normal_tex`, `ripple_scale`, `ripple_speed`, `emissive_factor` for lava/acid/magical pools).
- Dual-layer scrolling normal ripples + Schlick Fresnel sky/IBL reflection + crisp directional sun glitter path.
- **Depth-buffer shoreline contact:** Reads linear scene depth to compute true water depth per pixel → smooth shallow-to-deep Beers-Law absorption, **soft shoreline foam collar** around terrain/props/docks (eliminating hard flat-plane clipping), and wet-shore roughness darkening band just above `level_y`.

### 3. Equirectangular `.hdr` Cloud Sky Domes
- Pure-Blood Radiance RGBE `.hdr` loader (`pkg/assets` / `pkg/draw`) feeding `RGBA16F` sky & prefiltered IBL directly — evaluated from 3D world ray directions in `sky.frag.hlsl` for **zero zenith/polar cloud pinch**.
- Seamless switching between procedural `SkyParams` (Slice 6/8) and baked physical cloud `.hdr` skies (daylight, golden hour, twilight, overcast, alien/stylized).

### 4. Extended PBR Material Properties (`gltf_scene.blood` + `pbr3d.frag.hlsl`)
- Wire `KHR_materials_clearcoat`, `KHR_materials_ior`, and `KHR_materials_transmission` (already emitted by Bloodshot GLBs and standard glTF 2.0) so wet rock, ice, puddles, glazed ceramics, and glass refract and catch layered specular highlights cleanly.

---

## Track 9B — Offline Bloodshot Procedural Asset Factory (`recipes/bloodshot/`, `tools/`)

### Division of Labor
- **`recipes/bloodshot/` (100% Blood, offline):** Deterministic procedural geometry, sparse SDF sculpting (`1024³` organic rocks, cliffs, arches, ice/crystals, ruins), branching trees & leaf/needle atlases, seamless PBR ground/surface tile packs, FFT ocean ripple normal maps, and physical cloud `.hdr` sky domes.
- **`recipes/baku/` (Headless Blender 5.3, offline):** Hero rigged/skinned characters, clothing, custom UVs, blendshapes, and hand-crafted animation clips (where stock Bloodshot's static GLB / untextured mannequin exporter stops).

### Concrete Deliverables
1. **Version-pinned offline toolchain & manifest:** Document/pin compatible Bloodshot commit/version (zero runtime coupling; `THIRD_PARTY_NOTICES.md` MIT attribution). Add `recipes/bloodshot/manifest.json` storing recipe name, `--set` parameters, output paths, expected SHA-256 hashes, and triangle/byte budgets.
2. **Typed `--set` procedural recipes (pure Blood):**
   - `rock_sdf.blood` — sparse SDF sculpted boulders, cliffs, and arches with baked vertex/texture cavity wear (`--set seed=... --set form=boulder|arch|spire --set wear=...`).
   - `tree_growth.blood` — procedural branching trees + needle/leaf alpha-cutout card atlases + per-vertex wind-sway weights in `COLOR_0.r` (`--set species=pine|oak|palm|deadwood --set seed=... --set snow=...`).
   - `pbr_tiles.blood` — seamless tileable PBR maps (albedo/normal/ORM) + ocean FFT ripple normal map (`--set kind=pebbles|snow|sand|rock|bark|ocean_normal --set seed=...`).
   - `sky_dome.blood` — seam-free physical cloud `.hdr` sky domes (`--set mood=daylight|golden_hour|twilight|overcast|arid`).
3. **Myaku GLB Post-Cooker (`tools/cook_bloodshot_glb`):**
   - Bridges stock Bloodshot `--export-glb` gaps automatically: injects `alphaMode: "MASK"` + `alphaCutoff` + `doubleSided` for foliage recipes, packs real AO into ORM `.R` channel, generates MikkTSpace tangents, canonicalizes vertex/JSON ordering for byte-identical determinism, and validates against `myaku asset validate`.

---

## Track 9C — Living World Dressing, Soft FX & Dressed Hero Character (`pkg/draw`, `pkg/lab`, `recipes/baku/`)

### 1. Deterministic Instanced World Scatter + Wind Sway
- Data-driven `ScatterLayerDef3D` in `Scene3D` (seed, prefab/mesh, density, min/max slope, min/max altitude, clearance above `water.level_y`, exclusion paths/zones, scale/yaw jitter).
- Placement snaps deterministically onto the `phys3` heightfield so props never float or sink on hillsides.
- Submitted via Slice 8's GPU instancing path (hundreds of trees/bushes/pebbles/grass tufts in single instanced draws) with GPU vertex **wind sway** modulated by height/vertex sway weight + global deterministic wind phase (`RenderSettings` / world tick).

### 2. Soft Depth-Faded Particles & Cozy World FX
- Upgrade particle shaders (`particles.frag.hlsl`) with **eye-space linear depth fade** so fire/smoke/mist/splashes blend smoothly against terrain, logs, and characters (no harsh flat intersections).
- Reusable declarative VFX recipes: campfire/brazier (core flame + rising smoke + sparks + flickering local point light) and biome-configurable ambient weather motes (embers, mist, snow, dust, pollen).

### 3. Cohesive Dressed Hero Character (`recipes/baku/hero_explorer.js`)
- Replace the plain untextured grey test mannequin with one clean, textured, stylized explorer character (layered tunic/hood/boots, clean UVs & ORM maps, optional XPBD soft-body scarf/cloak strip driven by Slice 8's soft lane).
- Exports crisp rigged GLB with `Idle`, `Walk`, `Run`, and `Interact/Rest` clips — rendered with Slice 8's **Dual-Quaternion Skinning (DQS)**, **Dead Blending** transitions, and **pure-IEEE deterministic two-bone foot IK** locked to sloped terrain.

---

## Track 9D — Built-In Outdoor Showcase, Data-Only Biome Swap & `smoke-9` (`scenes/`, `apps/lab/`)

### 1. Built-In Sample Showcase: `scenes/outpost3d.json` ("Lantern Watch Outpost")
- An original Myaku playable outdoor scene showcasing every engine pillar simultaneously:
  - Rolling terrain with a winding trail from a shoreline pier up to a stone lantern outpost, distant fogged horizon hills, glistening bay with shoreline foam, wind-swaying procedural trees & scattered shoreline rocks, a warm twilight hearth/brazier, and an AI companion navigating the trail around obstacles (`pkg/nav` + ORCA).
  - Full playable hero movement over slopes/hills (`pkg/char` + two-bone foot IK + `Surface`-driven footsteps).
  - Live mood & effect switchboard (`daylight` / `golden_hour` / `twilight` + all `RenderSettings` switches).
- **One-Command Showcase Trailer:** `myaku record outpost3d --ticks 360 --out outpost_demo.mp4` uses Slice 7's `pkg/cam` spline rail + deterministic ocean/wind/fire/footstep audio to output a phone-ready 60 FPS BT.709 MP4.

### 2. Proof of Biome-Agnosticism: Data-Only Biome Swap (`scenes/outpost3d_arid.json` or biome patch)
- A second biome preset (e.g., sunlit red-rock canyon / warm arid oasis or misty alpine snow) driven **100% by scene data + Bloodshot recipe `--set` parameters + `.hdr` sky** with zero engine code branches — proving users and agents can build any world they imagine.

### 3. Honest Verification Gates (`smoke-9`)
1. **Terrain↔Physics 1:1 Check:** Sample 64 random coordinates across the heightfield; assert rendered mesh height and `phys3.raycast3d` agree within `1e-4 m`, and all scattered props rest within tolerance (0 floating / 0 buried).
2. **Shoreline Foam & Water Depth Check:** Verify distinct RGB deltas between dry shore, foam band, shallow tinted water, and deep reflective water on real Metal; verify toggling `water.enabled = false` cleanly removes the liquid pass.
3. **Cloud Sky & Extended PBR Check:** Verify `.hdr` sky loads with finite HDR luminance and zero polar seam discontinuity; verify `clearcoat`/`transmission` toggles produce measurable deltas.
4. **Instancing & Zero-Stutter Gate:** Render 300+ scattered trees/rocks/pebbles in `<= 12` instanced draw calls with `0` gameplay PSO creations.
5. **Slope Locomotion & Nav Gate:** Walk hero + NPC across sloped terrain for 240 ticks; assert `0` cumulative support-relative foot-slip findings (`B1`), valid `pkg/nav` pathing around rocks/trees, and clean biome-swap determinism hash across both biome presets.
6. **Clip & Release Gate:** `myaku record` produces valid BT.709 H.264 MP4 + non-silent synced audio; `tools/package_release.sh --verify` passes with zero lab/Bloodshot/Baku dependencies in `myaku-player`.
