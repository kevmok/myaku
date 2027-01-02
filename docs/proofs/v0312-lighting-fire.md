# Myaku v0.3.12 Cinematic Lighting, Wet SSR, Motion Blur & Traveling Ignition Verification

All Round 1 fix Metal benchmark measurements, showcase media, acceptance suites, and cross-backend D3D12 checks below come from Phase 1 join commit `066384ab` (joining R1-F1 `5e70b87f`, R1-F2 `42c579dd`, and R1-F3 `8a40c35f` on top of Wave 1 `670cb736` and Wave 2 `73767cea`) plus the Phase 2 tracks R1-F4 (Thor Windows 11 D3D12 re-verification), R1-F5 (`fc83a61e`, hardened Metal acceptance suite in [`pkg/draw/metal_tests/cinematic_lighting_metal_tests.blood`](../../pkg/draw/metal_tests/cinematic_lighting_metal_tests.blood)), and R1-F6 (`e1433f22`, benchmark/media harness in [`pkg/draw/metal_tests/cinematic_bench_tests.blood`](../../pkg/draw/metal_tests/cinematic_bench_tests.blood)). macOS Metal checks executed on `Apple M5 Pro` running `macOS 26.6.2` (`BuildVersion 25G83`), `Blood 0.0.30 (#76630ce8, store vintage #0a10e4f8)`, and pinned `SDL 3.4.22`; Windows D3D12 checks executed on `Windows 11 Pro x64` with `NVIDIA GeForce RTX 3060 Ti` (driver `621.47`), `Blood 0.0.30`, and `SDL 3.4.22`.

## Opt-in API, Bindings, and Zero Disabled Work

**Structural.** All three new `RenderSettings` switches default to `false` in every preset ([`pkg/core/render_settings.blood`](../../pkg/core/render_settings.blood)) and are omitted from JSON wire output while off:

- `projected_lighting: false` (gates `AtmosphereParams3D.projected` surface slide, volumetric raymarched scattering, and `AtmosphereParams3D.planetary_rim`)
- `wet_reflections: false` (gates `WetReflectionParams3D` opaque screen-space reflections; disabled automatically on orthographic views and on **both** outline paths: `style_lines(desc)` and `desc.sota.outlines`)
- `motion_blur: false` (gates `MotionBlurParams3D` depth-aware camera + up-to-4 annular rigid-body velocity regions; disabled automatically on orthographic views and on **both** outline paths: `style_lines(desc)` and `desc.sota.outlines`)

**Structural.** In [`pkg/draw/pbr_renderer3d.blood`](../../pkg/draw/pbr_renderer3d.blood), [`pkg/draw/atmosphere.blood`](../../pkg/draw/atmosphere.blood), [`pkg/draw/cinematic_effects.blood`](../../pkg/draw/cinematic_effects.blood), and [`pkg/draw/water3d.blood`](../../pkg/draw/water3d.blood):

- `AtmosphereLightUniform` (`336` bytes, 16-byte aligned), **`WetSsrUniform` (`224` bytes, 16-byte aligned)**, and `MotionBlurUniform` (`448` bytes, 16-byte aligned) use explicit `std140` byte packers annotated `@budget(max_heap_allocs: 0)` and checked by `validate_std140_layouts_v0312()`.
- **Outline auto-exclusion:** `record_pbr_with_post` computes `cinematic_outlined = outlined || (!bypass && desc.sota.outlines)` and passes it to `cinematic_plan(...)`, so both built-in `style_lines(desc)` and `desc.sota.outlines` suppress Wet SSR and Motion Blur automatically.
- **Projected lighting with ray-OBB volume clipping & receiver bias** ([`shaders/src/atmosphere_light.frag.hlsl`](../../shaders/src/atmosphere_light.frag.hlsl)): runs pre-water surface projection and/or planetary limb (`depth_flags.z == 1`) and post-water depth-stopped volumetric scattering (`depth_flags.z == 2`), sampling `main_depth` (`t0`), `sun_depth` (`t1`), `spot_depth` (`t2`), and `mask_tex` (`t3`).
  - Volumetric rays clip against the projector's oriented bounding box (`clip_slab` on right/up/axis intervals) so shafts remain visible even when the camera sits beyond `max_distance`.
  - Surface slide projection (`depth_flags.z == 1`) reconstructs receiver geometric normal and screen-space tangents (`dx`, `dy`) from one-sided linear depth deltas for proper shadow receiver normal offset bias (eliminating horizontal shadow-acne banding on projected floors), while volumetric air samples (`depth_flags.z == 2`) keep zero receiver normal offset.
- **Wet opaque SSR with height bounds, tint, and Fresnel** ([`shaders/src/wet_ssr.frag.hlsl`](../../shaders/src/wet_ssr.frag.hlsl)): adds `WetReflectionDef3D.tint` (`[1.0, 1.0, 1.0]` default) and world-space floor height bounds `mask_min_y` (`-10000.0`), `mask_max_y` (`10000.0`), and `mask_y_fade` (`0.25`) packed into `WetSsrUniform` (`tint_pad` at byte `192`, `height_bounds` at byte `208`). Applies smooth outward vertical fading so raised brass wheel spokes and brazier domes receive zero wet patches when bounded to the floor, reconstructs surface normals from one-sided `main_depth` differences, applies linear RGB surface masks (`R` = wetness, `G` = roughness, `B` = bump variation) or the procedural weather/puddle field, performs reciprocal-depth crossing-first marching with `6`-step binary refinement, blurs hits by roughness (`trace.z * rough * rough`), multiplies both traced hits and environment fallback by `tint`, and weights reflections with Schlick Fresnel (retaining `4%` normal-incidence reflectance with an oblique puddle boost).
- **Shared HDR snapshot:** When `wet_reflections` and `water_reflections` run together with matching `half_res` (`wet.half_res == water.ssr_half_res`), `record_water` reuses `OpaqueSnapshot` returned by `record_wet_ssr` via `matching_snapshot`, adding **0** extra scene-copy draws and **0** extra copy vertices to `.Water`.
- **Annulus ray-plane open-spoke motion blur** ([`shaders/src/motion_blur.frag.hlsl`](../../shaders/src/motion_blur.frag.hlsl)): intersects the camera ray with each finite annular cylinder plane (`t_plane`, up to `4` `MotionBlurRegion3D` volumes), keeps the front face strict (`z < t_plane - half_width`) so foreground occluders (such as brake calipers and fenders) never enter a wheel pixel's sum, classifies background pixels seen through open spoke gaps (`gap`), jitters taps with interleaved gradient noise (`coverage_ign`), snaps color and depth taps to texel centers, and preserves stationary background when both center and tap fall in open gaps while allowing bright spokes to blur smoothly across dark gaps.
- **Hardened traveling ignition** ([`pkg/world/traveling_ignition.blood`](../../pkg/world/traveling_ignition.blood)): deterministic, zero-allocation (`@budget(max_heap_allocs: 0)`) fixed-capacity controller (`MAX_IGNITION_PATHS = 4`, `MAX_IGNITION_NODES = 16`, full **`MAX_IGNITION_EVENTS_PER_TICK = 64`** so all `4 × 16` nodes can ignite on the same tick) with FNV-1a derived per-node occurrence IDs, strict finite/positive segment & node-distance validation, hardened `seek_to_tick` / distance-to-tick guards against invalid inputs, and bit-exact `seek_to_tick` parity against sequential `step_tick`.
- **End-to-end Player forwarding, accessibility gating, schema, & asset/MCP collection:** `WetReflectionDef3D` (`tint`, `mask_min_y`, `mask_max_y`, `mask_y_fade`) is wired through [`pkg/content/outdoor3d.blood`](../../pkg/content/outdoor3d.blood), [`schemas/scene3d.schema.json`](../../schemas/scene3d.schema.json), and [`pkg/author/schema_gen.blood`](../../pkg/author/schema_gen.blood). Player runtime forwarding loads, uploads, and forwards `projected_light.mask_tex` (`.Srgb`), `wet_reflections.surface_mask_tex` (`.Linear`), `tint`, and height bounds in [`apps/player/project_host.blood`](../../apps/player/project_host.blood), [`apps/player/sandbox3d_live.blood`](../../apps/player/sandbox3d_live.blood), and [`apps/player/sandbox3d_view.blood`](../../apps/player/sandbox3d_view.blood), and gates scene-authored motion blur by `AccessibilitySettings.motion_blur` (`apply_accessibility_3d`, honoring both `MotionComfort` and explicit off preferences). Asset packaging and MCP path-jail collection include both mask textures in [`pkg/author/content_pack.blood`](../../pkg/author/content_pack.blood), [`apps/lab/mcp_bridge.blood`](../../apps/lab/mcp_bridge.blood), and [`pkg/myaku_mcp/procgen_ops.blood`](../../pkg/myaku_mcp/procgen_ops.blood).

## Exact Per-Pass Draw & Vertex Telemetry

**Observed.** Per-effect **deltas** (`+2/+6` `AtmosphereLight`, `+2/+6` `WetReflections`, `+1/+3` `MotionBlur`, `+5/+15` combined, `+0/+0` extra `.Water` copy) match across every fixture, resolution, and tick. Absolute vertex totals depend on the scene tick and active VFX/ignition state, so each fixture is reported separately:

- **Default `320×180` smoke test (`tick 120`, `MTL_DEBUG_LAYER=1`):** Asserts exact pass counts and deltas across `m=0..4` (`+2/+6`, `+2/+6`, `+1/+3`, `+5/+15`), unchanged `.Water` draw/vertex counts (`2` draws) in `m=4`, and `0` unexpected PSO creates (absolute vertex total not printed by the smoke test).
- **`960×720` Cathedral compare capture (`tick 120`, `MTL_DEBUG_LAYER=1`):** `m=0` baseline `99` draws / **`272,583`** verts (`water 2 draws`, `atmo/wet/blur 0`) vs. `m=4` combined `104` draws (`+5`) / **`272,598`** verts (`+15`) (`water 2 draws`, `atmo 2`, `wet 2`, `blur 1`, `0` unexpected PSO creates).
- **`1280×720` & `1920×1080` benchmark final-frame telemetry (`tick 177`, `40/40` processes, identical across all 4 rounds at both resolutions):**

| Mode | Flags Enabled | Total Draws (`Δ`) | `AtmosphereLight` (draws / verts) | `WetReflections` (draws / verts) | `MotionBlur` (draws / verts) | `Water` (draws / verts)¹ | Final-Frame Verts (`Δ`) | PSO Hitches |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `m=0` Baseline | all `v0.3.12` flags OFF | `99` (`+0`) | `0 / 0` (omitted) | `0 / 0` (omitted) | `0 / 0` (omitted) | `2 / 1,560` | `276,591` (`+0`) | `0` |
| `m=1` Projected Only | `projected_lighting` | `101` (`+2`) | `2 / 6` | `0 / 0` (omitted) | `0 / 0` (omitted) | `2 / 1,560` | `276,597` (`+6`) | `0` |
| `m=2` Wet SSR Only | `wet_reflections` | `101` (`+2`) | `0 / 0` (omitted) | `2 / 6` | `0 / 0` (omitted) | `2 / 1,560` | `276,597` (`+6`) | `0` |
| `m=3` Motion Blur Only | `motion_blur` | `100` (`+1`) | `0 / 0` (omitted) | `0 / 0` (omitted) | `1 / 3` | `2 / 1,560` | `276,594` (`+3`) | `0` |
| `m=4` Combined (Shared) | all 3 + `water_reflections` (`half_res: false`) | `104` (`+5`) | `2 / 6` | `2 / 6` | `1 / 3` | `2 / 1,560` | `276,606` (`+15`) | `0` |

¹ Because the cathedral scene renders soft mist/sparks and VFX flame billboards in every mode, `depth_needed` is `true` for all 5 modes (`Water` draws = `1` color + `1` depth write). In `m=4`, `water_reflections` shares the full-res opaque HDR snapshot already captured by `wet_reflections`, so `.Water` stays at `2` draws / `1,560` vertices (**0 extra copy draws, 0 extra copy vertices**).

**Causal.** Disabling any `v0.3.12` switch completely omits its pass (`0` draws, `0` vertices, and no texture copy): enabling each flag individually adds exactly `+2/6` (`projected_lighting`: pre-water surface + post-water scatter), `+2/6` (`wet_reflections`: fullscreen opaque copy + wet SSR resolve), or `+1/3` (`motion_blur`: fullscreen depth-aware blur). Enabling all three plus `water_reflections` at matching resolution adds exactly `+5` draws and `+15` vertices (`2 + 2 + 1 = 5`).

## Real-Metal Interactive Moving-Camera Benchmarks (`066384ab` + R1-F6 Harness)

**Observed** (`40` fresh-process interleaved Latin-square runs on `066384ab` with the updated R1-F6 harness in [`pkg/draw/metal_tests/cinematic_bench_tests.blood`](../../pkg/draw/metal_tests/cinematic_bench_tests.blood)).

### Methodology & Exclusions

- **Fixture:** Enclosed cathedral nave with procedural flagstone albedo aisles (flat top at `y = 0.0`, wet SSR bounded to `mask_min_y: -0.25, mask_max_y: 0.12, mask_y_fade: 0.08`, `tint: [1.0, 1.0, 1.0]`) flanking a depressed reflective water canal (`level_y = 0.01`, `wave_amplitude = 0.012`, `adaptive_max_cells: 64`, `ssr_enabled: true`, `ssr_half_res: false`) and dry raised stone curbs. Includes `10` `courtyard_pillar.glb` colonnade columns with overhead vault beams, `arch_stone.glb` sanctuary arch, glowing `128×128` linear procedural stained-glass rose window (`cast_shadow: false`) paired with a matching `ProjectedLightParams3D` (`scatter_steps: 32`, `shadow_mode: .SunCascades`), suspended wrought-iron censer pendulum swinging across the shaft, `14` `pedestal_carved.glb` braziers (`2` paths × `7` pairs) driven by `world.TravelingIgnition3D` with emissive cores, VFX flame quads, rising sparks, `VfxImpactLight`s, low nave mist particles, and a foreground spinning 8-spoke brass wheel (`16.0` rad/s) matched to a `MotionBlurRegion3D` (`angular_speed_rad_s: 16.0`, `shutter_fraction: 0.75`, `max_blur_px: 22.0`).
- **Camera:** Moving perspective fly camera sweeping smoothly across the nave (`fov_y_rad: 0.90`, `x: ±0.55 m`, `y: 2.21–2.49 m`, `z: 9.35–11.05 m`) over `60` timed frames per trial (`tick = 0..177`) after `10` untimed warmup frames (priming `prev_camera_vp` before timing begins).
- **Interleaving:** `40` fresh OS processes (`BLOOD_NO_VERDICT_CACHE=1`), `4` rotated Latin-square rounds per resolution (`0 1 2 3 4`, `1 2 3 4 0`, `2 3 4 0 1`, `3 4 0 1 2`), alternating `1280×720` and `1920×1080` each round (`n = 4 × 60 = 240` timed frames per mode per resolution).
- **Measurement:** Wall-clock `std.perf.now_ns()` around `acquire_command_buffer` → `PbrRenderer3D.record_pbr` (offscreen `Bgra8UnormSrgb` color target) → `submit_and_acquire_fence` → `wait_for_fence`. `submit_p50` stops immediately after `submit_and_acquire_fence`.
- **Exclusions:** **Zero RGBA/HDR readback** during timed frames; `Gpu.create_device(false)` (Metal API validation disabled for timing); excludes startup asset I/O, PSO prewarm, window swapchain acquire/vsync, and display presentation. `draw.Gpu` exposes no hardware GPU timestamp or clock counters, so timings represent synchronized host+GPU frame completion.
- **Reproduce command:**

```bash
bash -c '
set -euo pipefail
eval "$(tools/sdl3_pin.sh --env)"
BLOOD=/Users/kevin/.blood/toolchains/v0.0.30/blood
ORDERS=("0 1 2 3 4" "1 2 3 4 0" "2 3 4 0 1" "3 4 0 1 2")
for r in 0 1 2 3; do
  for m in ${ORDERS[$r]}; do
    BLOOD_NO_VERDICT_CACHE=1 MYAKU_CINEMATIC_BENCH=1 MYAKU_CINEMATIC_BENCH_MODE=$m \
      MYAKU_CINEMATIC_BENCH_RES=720 MYAKU_CINEMATIC_BENCH_FRAMES=60 \
      "$BLOOD" test --frozen pkg/draw/metal_tests/cinematic_bench_tests.blood --release --show-output --timeout 120
  done
  for m in ${ORDERS[$r]}; do
    BLOOD_NO_VERDICT_CACHE=1 MYAKU_CINEMATIC_BENCH=1 MYAKU_CINEMATIC_BENCH_MODE=$m \
      MYAKU_CINEMATIC_BENCH_RES=1080 MYAKU_CINEMATIC_BENCH_FRAMES=60 \
      "$BLOOD" test --frozen pkg/draw/metal_tests/cinematic_bench_tests.blood --release --show-output --timeout 120
  done
done
'
```

### `1280×720` Interactive Moving-Camera Results (`n = 240` per mode, 4 rounds, final-frame `tick 177` telemetry)

| Mode | Mean (ms) | Δ Mean | `p50` (ms)¹ | Δ `p50` | `p95` (ms)¹ | `p99` (ms)¹ | `[min–max]` (ms) | Submit `p50` (ms) | Round Means (ms) | Max Dev from Mean | Draws (`atmo`/`wet`/`blur`/`water`) | Final-Frame Verts | PSO Hitches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | --- | ---: | --- | ---: | ---: |
| `m=0` Baseline (all OFF) | 4.806 | +0.000 | 5.489 | +0.000 | 7.188 | 9.109 | `[1.461–11.676]` | 0.266 | `[3.285, 4.560, 6.268, 5.112]` | `±1.522` | `99 (0/0/0/2)` | 276,591 | 0 |
| `m=1` Projected Only (`32` steps) | 11.003 | +6.196 | 10.355 | +4.865 | 14.978 | 15.794 | `[3.254–18.094]` | 0.316 | `[8.604, 11.427, 12.470, 11.509]` | `±2.399` | `101 (2/0/0/2)` | 276,597 | 0 |
| `m=2` Wet SSR Only (single-flag) | 6.986 | +2.180 | 7.770 | +2.281 | 8.294 | 11.496 | `[2.125–12.908]` | 0.304 | `[7.239, 6.249, 7.068, 7.388]` | `±0.737` | `101 (0/2/0/2)` | 276,597 | 0 |
| `m=3` Motion Blur Only (`10` taps) | 8.087 | +3.281 | 8.473 | +2.984 | 11.001 | 12.921 | `[2.429–15.227]` | 0.308 | `[7.368, 7.750, 6.668, 10.561]` | `±2.474` | `100 (0/0/1/2)` | 276,594 | 0 |
| `m=4` Combined (Shared SSR Copy) | 14.611 | +9.804 | 15.564 | +10.075 | 17.145 | 18.545 | `[9.618–20.386]` | 0.347 | `[14.999, 14.295, 14.225, 14.924]` | `±0.389` | `104 (2/2/1/2)` | 276,606 | 0 |

### `1920×1080` Interactive Moving-Camera Results (`n = 240` per mode, 4 rounds, final-frame `tick 177` telemetry)

| Mode | Mean (ms) | Δ Mean | `p50` (ms)¹ | Δ `p50` | `p95` (ms)¹ | `p99` (ms)¹ | `[min–max]` (ms) | Submit `p50` (ms) | Round Means (ms) | Max Dev from Mean | Draws (`atmo`/`wet`/`blur`/`water`) | Final-Frame Verts | PSO Hitches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | --- | ---: | --- | ---: | ---: |
| `m=0` Baseline (all OFF) | 10.540 | +0.000 | 10.020 | +0.000 | 14.380 | 15.064 | `[3.870–17.626]` | 0.346 | `[10.465, 12.210, 9.415, 10.069]` | `±1.670` | `99 (0/0/0/2)` | 276,591 | 0 |
| `m=1` Projected Only (`32` steps) | 18.796 | +8.256 | 18.670 | +8.650 | 22.238 | 25.201 | `[12.848–26.944]` | 0.421 | `[18.260, 19.609, 18.371, 18.946]` | `±0.812` | `101 (2/0/0/2)` | 276,597 | 0 |
| `m=2` Wet SSR Only (single-flag) | 12.669 | +2.129 | 12.950 | +2.930 | 15.786 | 16.722 | `[5.512–18.302]` | 0.405 | `[11.728, 12.878, 13.374, 12.696]` | `±0.941` | `101 (0/2/0/2)` | 276,597 | 0 |
| `m=3` Motion Blur Only (`10` taps) | 13.971 | +3.431 | 14.657 | +4.637 | 16.876 | 19.099 | `[8.239–25.738]` | 0.390 | `[12.621, 13.062, 15.785, 14.417]` | `±1.814` | `100 (0/0/1/2)` | 276,594 | 0 |
| `m=4` Combined (Shared SSR Copy) | 22.253 | +11.713 | 22.139 | +12.119 | 27.138 | 27.979 | `[14.849–29.148]` | 0.426 | `[21.292, 22.221, 21.890, 23.607]` | `±1.354` | `104 (2/2/1/2)` | 276,606 | 0 |

¹ `p50`, `p95`, `p99`, and `Submit p50` report the arithmetic mean of the 4 per-round percentiles (`[min–max]` spans all 240 frames).

**Causal.**
- **Dominant cost — Projected Light + 32-step volumetric scattering (`m=0 → m=1`):** Full-resolution `32`-step raymarching with ray-OBB volume clipping, `sun_depth` cascade visibility lookups, and depth-normal receiver bias adds **`+6.196 ms` mean at `720p`** and **`+8.256 ms` mean at `1080p`** (~63% of the combined delta at `720p` and ~70% at `1080p`).
- **Wet Opaque SSR (`m=0 → m=2`):** Adds `+2.180 ms` mean at `720p` (`±0.737 ms` round deviation) and `+2.129 ms` mean at `1080p` (`±0.941 ms` round deviation) including world-space height gating, tint multiplication, and Schlick Fresnel weighting.
- **Depth-Aware Motion Blur (`m=0 → m=3`, `10` samples):** Adds `+3.281 ms` mean at `720p` and `+3.431 ms` mean at `1080p` with annulus ray-plane intersection, gap handling, and IGN tap jitter.
- **Shared-copy draw/vertex reduction (no isolated shared-vs-unshared timing A/B):** Reusing the opaque HDR snapshot when `wet.half_res == water.ssr_half_res` is causally proven to eliminate `1` fullscreen scene-copy draw and `3` vertices (`.Water` stays at `2` draws / `1,560` vertices in `m=4`). Because `m=4` also enables `water_reflections` on top of the three `v0.3.12` switches and no isolated shared-vs-unshared timing A/B was run, the millisecond difference between `m=4` and the sum of `m=1..3` is not attributed to snapshot sharing alone.
- **60 fps (`16.67 ms`) budget comparison:** On the fixed `066384ab` shaders, **`720p` combined `m=4` mean (`14.611 ms`, tight `±0.389 ms` round spread) and `p50` (`15.564 ms`) stay under `16.67 ms`**, while **`p95` (`17.145 ms`), `p99` (`18.545 ms`), and `max` (`20.386 ms`) exceed `16.67 ms`**. At `1080p`, combined `m=4` averages **`22.253 ms` (`p95 = 27.138 ms`, `p99 = 27.979 ms`, `max = 29.148 ms`)**, exceeding `16.67 ms` when `scatter_steps: 32` runs at full resolution alongside full-res Wet SSR, full-res Water SSR, and `10`-tap Motion Blur.

## Real-Metal Showcase Media & Integrity Checks

**Observed.** Captured from `MYAKU_CINEMATIC_CAPTURE=/tmp/v0312_r1cap` in [`pkg/draw/metal_tests/cinematic_bench_tests.blood`](../../pkg/draw/metal_tests/cinematic_bench_tests.blood) on `066384ab` + R1-F6 harness with Metal API validation enabled (`Gpu.create_device(true)`). Composites were rendered with macOS CoreGraphics/CoreText and the GIF was encoded using `ffmpeg` with a full-range **256-color palette** (`palettegen=max_colors=256:stats_mode=full`, `paletteuse=dither=bayer:bayer_scale=4`).

| Artifact | Dimensions & Timing | Size (bytes) | SHA-256 | Integrity & Visual Check |
| --- | --- | ---: | --- | --- |
| [`v0312-cathedral-compare.png`](../releases/media/v0.3.12/v0312-cathedral-compare.png) | `1920 × 720` RGBA PNG (two `960 × 720` captures + caption strip) | `1,363,547` | `7b4c67d70d91560fe04627ad9445792f6e11d50e7da52772f37690ebc444856a` | Inspected at high resolution: exact caption telemetry (`272,583` / `272,598` verts, `RMSE 0.1461`), clean acne-free stained-glass floor projection & volumetric shafts with bold swinging censer shadow, **zero** checkered wet patches on raised wheel spokes or brazier domes, matched `16.0` rad/s rotational motion blur on the foreground wheel. |
| [`v0312-lighting-showcase.gif`](../releases/media/v0.3.12/v0312-lighting-showcase.gif) | `640 × 360`, `20 fps`, `60` frames (`3.000 s` loop), `256`-color palette (`stats_mode=full`) + Bayer dither (`bayer_scale=4`) | `6,242,008` | `a1c29e6e4f69fad2a0c57286eac474e4924247b54269a6c6c0dbde9a9e8e753f` | All `60/60` frames decode cleanly via `ffprobe`/`ffmpeg`; `signalstats YAVG` min `69.18` (frame `59`), max `83.46` (frame `30`), mean `77.17` (`[0, 15, 30, 45, 59] = [75.88, 78.64, 83.46, 74.77, 69.18]`, peaking mid-loop rather than rising monotonically); 4-frame overview (`0, 15, 30, 45`) and 6 consecutive frames (`20..25`) visually inspected at high resolution. |
| [`v0312-regressions-strip.png`](../releases/media/v0.3.12/v0312-regressions-strip.png) | `1920 × 420` RGBA PNG (`36 px` title bar + five `384 × 384` real-Metal panels) | `661,983` | `153c3a6d5aba159824bda1f985d284865b63786104f84e325b1e37eff3ca1916` | Inspected at high resolution: *Into the Wild*, *After Midnight* (floor-bounded wet asphalt puddle SSR), *Redline* (smooth open-spoke rotational blur emerging from the dark rotor with razor-sharp red brake caliper and black fender), *The Forgotten Kingdom* (subtitle honestly labeled `phys3 impact · depth dust · baseline`), and *Beyond the Atmosphere*. |

**Causal.** At identical camera pose (`phase = 0.0`), `time_s = 1.35`, `tick = 120` (all `7` brazier pairs ignited), `m=0` (`99` draws, `272,583` verts, `2` water draws) vs. `m=4` (`104` draws, `272,598` verts, `2` water draws, `atmo = 2`, `wet = 2`, `blur = 1`, with one prior pose priming camera motion history) yielded HDR RGB `RMSE = 0.14606629043580663` (`0` unexpected gameplay PSO creates). The GIF visibly demonstrates the two-path `TravelingIgnition3D` front advancing down both nave aisles, lighting successive pairs of braziers whose emissive cores reflect solely in the wet flagstones (`y = 0.0`) while the bolder swinging censer casts a clear moving shadow column down the volumetric stained-glass shafts.

## Acceptance Tests & Cross-Backend Verification (Metal + D3D12)

### macOS Metal (`Apple M5 Pro`, `MTL_DEBUG_LAYER=1`)

- **Hardened Metal acceptance & 5-film regression suite (`R1-F5` `fc83a61e`, joined on `066384ab`):**
  - `MTL_DEBUG_LAYER=1 blood test --frozen pkg/draw/metal_tests/cinematic_lighting_metal_tests.blood`: **`17/17` passed** (`0` Metal validation errors, `0` unexpected PSO creates, `0` lint findings).
  - **Causal proof points newly locked in by R1-F5:**
    - *Distant short-range projector shaft:* camera `~14.2 m` from a `max_distance = 5.0` projector yields causal `RMSE = 0.0706` (sample-region mean luma `0.0 → 0.4199`, full-frame `0.0 → 0.0137`).
    - *Surface shadow acne & moving caster:* slanted-sun (`normalize(0.0, 0.55, -0.83)`) shadow-casting floor under `SunCascades` vs. `.None` stays below `acne_rmse < 0.002` and `acne_max < 0.02` (catching slope shadow-acne striping that fails on the pre-fix shader); moving caster away vs. over beam shifts lit luma `0.9321 → 0.0`.
    - *Open-spoke annular motion blur:* with no backing disc behind the spokes, open-gap 3×3 sample luma shifts from `0.0011` (off) to `0.3934` (`30 fps`) and `0.1057` (`60 fps`), while foreground caliper/fender body and edge diffs stay `< 1e-4`.
    - *Wet floor height bounds & tint:* floor `RMSE = 0.2807` while raised slab top at `y = 1.1` stays strictly dry (`RMSE = 0.0`); white vs. red `tint` yields `RMSE = 0.1223` (RGB lift `[0.4714, 0.7835, 0.9382]` → `[0.4714, 0.0328, 0.0385]`).
    - *`PbrDefault` + `sota.outlines = true` exclusion:* `WetReflections = 0` draws, `MotionBlur = 0` draws, HDR/RGBA8 byte-identical to both switches off.
    - *The Forgotten Kingdom dust occlusion & typed impact parity:* typed `phys3.PhysicsEvent3D` emits strictly `1` impact at tick `38` (occurrence ID `158913789952`), deduplicated by `core.OccurrenceLedger` (`cue_fires = 1`, `suppressed_duplicates = 1`); tick-0 replay reproduces bit-identical pose, state hash, `282/282` dust vertices, and vertex position/color hash `11119786709126426301`; foreground slab occlusion over `(72,42)–(81,51)` shows uncovered dust `RMSE = 0.2726`, covered `RMSE = 0.0`, and visible dust outside slab (`max_outside = 0.0674`).
- **Benchmark/capture harness (`R1-F6` `e1433f22`, joined on `066384ab`):**
  - `MTL_DEBUG_LAYER=1 blood test --frozen pkg/draw/metal_tests/cinematic_bench_tests.blood`: **`1/1` passed** (`0` Metal validation errors, `0` unexpected PSO creates, `0` lint findings, exact pass deltas across `m=0..4`, `seek_to_tick` state-hash parity).
- **Workspace & Lab/Player tests (joined on `066384ab` + Phase 2):**
  - `blood check --frozen` passed; workspace `blood lint --frozen` reported `0` findings; `tools/ci/test_shards.sh --verify` and `tools/ci/verify_player_isolation.sh` passed.
  - `pkg/world/traveling_ignition_tests.blood` (`7/7`, including `64`-node simultaneous tick capacity, invalid `seek_to_tick`, and overflow/unreachable validation), `pkg/myaku_mcp/procgen_ops_tests.blood` (`4/4`, asserting `84` shipping shaders + all `3` new fragments), `apps/player/player_tests.blood` (`57/57`, asserting `84` shipping shaders, all `3` new fragments, and `AccessibilitySettings.motion_blur` / `MotionComfort` gating), and `apps/lab/lab_app_tests.blood` (`156/156`).

### Cross-Family Review Summary (2-Round Protocol)

- **Round 1 (`73767cea`, `claude-opus-5-6` + `gpt-6.3-astra`):** `REQUEST CHANGES` — flagged `2` Blockers (stale `81` shader expectations in Player/MCP tests, `32` vs. `64` ignition simultaneous event cap) and `10` Majors (distant shaft range, floor surface shadow acne, open-spoke motion blur, wet surface height bounds, wet `tint` forwarding, Player/packaging forwarding, invalid `seek_to_tick`, path overflow validation, `desc.sota.outlines` exclusion, *Forgotten Kingdom* dust/impact test strength, and ledger precision) plus Visual `REVISE`.
- **Round 2 (`ff6f7c13`, `claude-opus-5-6` + `gpt-6.3-astra`):** All Round 1 Blockers and Majors verified **`RESOLVED`** (`302/302` independent tests passed, shader cook bit-identical, media SHA-256 verified) and independent visual critique of all three recaptured media assets returned **`APPROVE`**. Both reviewers surfaced the newly introduced Player `AccessibilitySettings.motion_blur` omission, Astra flagged the unmeasured shared-copy millisecond subtraction, and Opus noted the vertical-sun acne test direction; all three surgical fixes were landed and verified immediately after Round 2 without altering shaders, media, or benchmark binaries.

### Windows 11 D3D12 (`NVIDIA GeForce RTX 3060 Ti`, driver `621.47`, commit `066384ab`)

- **Structural (`cook_dxil.ps1 -SelfTest` on `066384ab`):** Passed `DXC 101/101, dxv 101/101, SDL D3D12 reflection 101/101, storage 25/25 in space0` with **`[Causal] 3/3 rejected`** (corrupt bitcode, shifted storage binding, omitted `SV_Position`). Confirmed `SV_Position` in register `0` and zero storage buffers on all three new fragments, `WetSsrUniform` exact `224` bytes (`tint_pad` @ `192`, `height_bounds` @ `208`), and exact DXIL digests:
  - `atmosphere_light.fragment`: `t0..t3`/`s0..s3` (`space2`), `cb0..cb2` (`space3`), SHA-256 `0a5a900beef806f698c77ccfe8921d9c502cb29679b740060391d35475ef8c16`, FNV-1a `ac8afe7893abc179`
  - `wet_ssr.fragment`: `t0..t3`/`s0..s3` (`space2`), `cb0..cb1` (`space3`), SHA-256 `eee269a2c5e04622818d22aa7f993af24a106c7957584e90fac5ead7cf98a9b1`, FNV-1a `79550ff0561783cd`
  - `motion_blur.fragment`: `t0..t1`/`s0..s1` (`space2`), `cb0` (`space3`), SHA-256 `80c6180d8d529860ad3c16924e8c149477a6318bb847ac5651f12fcd35831c88`, FNV-1a `2821f7074ca68a7e`
- **Observed (`066384ab` on RTX 3060 Ti, Blood `0.0.30`, SDL `3.4.22`):**
  - Strict Blood manifest/blob validation: **`1/1` passed** (all `101` blobs + both manifests).
  - Windows unit suites: **`84/84` passed** (`cinematic_effects 6`, `traveling_ignition 7`, `content/outdoor3d 31`, `author/outdoor3d 11`, `shader_targets 12`, `shader6 11`, `build_sdk 6`).
  - Live D3D12 device (`direct3d12`, `dxil=true`): **`101/101` native shader creations**, `139` unique prewarmed PSOs, `156` cache hits, `0` misses, **`0` unexpected gameplay PSO creations** (D3D12 debug layer disabled).
- **Causal (live `320×180` RTX 3060 Ti GPU readbacks on `066384ab`, RGB8 RMSE on `0..255` scale):**
  - Disabled repeat (`0/0/0` draws): `RMSE = 0.0000` (byte-exact RGBA8 & HDR16F)
  - Distant volumetric shaft (nearest distance `18 m` vs. `max_distance = 5 m`): `RMSE = 12.6951`
  - Wet SSR `tint` white vs. red: `RMSE = 32.6801`
  - Raised surface height bound included vs. excluded: `RMSE = 32.9173`; height-excluded vs. wet off: `RMSE = 0.0000` (byte-exact)
  - Wet SSR traced vs. environment-only fallback: `RMSE = 15.5052`
  - Moving-camera motion blur ON vs. OFF: `RMSE = 10.2001`; camera cut vs. blur OFF: `RMSE = 0.0000` (byte-exact)
  - `desc.sota.outlines = true` auto-exclusion: `WetReflections` / `MotionBlur` draws dropped `2 / 1 → 0 / 0`

## Honest caveats / Not proven

- **Visible single-frame sampling limits (no temporal accumulation):**
  - **Volumetric scattering stippling:** `atmosphere_light.frag.hlsl` jitters its raymarch with single-frame interleaved gradient noise (`coverage_ign`) and no temporal reprojection; fine diagonal dither stippling remains visible inside the cathedral stained-glass god-ray shafts.
  - **Single-ray wet & water SSR limits:** Screen-space ray marching only sees the pre-water opaque HDR color buffer (missing offscreen geometry, back-facing surfaces, and post-water transparent VFX flame quads — brazier reflections in the flagstones come from their opaque emissive cores). Without temporal accumulation, broken/sparkly reflection fragments remain visible on the rippled foreground canal in `v0312-cathedral-compare.png`.
  - **Depth-aware motion blur approximations:** `motion_blur.frag.hlsl` supports at most `4` finite annular cylinders with uniform depth-threshold rejection and no per-object velocity G-buffer; fast camera or wheel motion uses `coverage_ign` jittered linear taps along the instantaneous velocity vector.
- **720p tail & 1080p all-on frame budget:** With the fixed `066384ab` shaders at full resolution (`scatter_steps: 32`, full-res Wet SSR, full-res Water SSR, `10`-tap Motion Blur), `1280×720 m=4` stays under `16.67 ms` on **mean (`14.611 ms`) and `p50` (`15.564 ms`)**, while **`p95` (`17.145 ms`), `p99` (`18.545 ms`), and `max` (`20.386 ms`) exceed `16.67 ms`**. At `1920×1080`, `m=4` averages **`22.253 ms` (`p95 = 27.138 ms`)**. Lowering `scatter_steps` or adding half-res volumetric scattering is the primary lever for strict 720p60/1080p60 headroom.
- **Platform & hardware coverage:** Timed 720p/1080p frame-rate curves are Apple M5 Pro Metal only; Windows 11 D3D12 (`RTX 3060 Ti`) live verification ran without the D3D12 debug layer; WebGPU WGSL translation and Steam Deck (`1280×800`) hardware remain untested.
- **Single-still `compare --toggle motion_blur` limit:** `myaku compare --toggle motion_blur` renders a single static still with no prior camera pose and no local `MotionBlurRegion3D` volumes in `CourtyardStage`, so static single-still toggles report zero pixel diff; causal 30/60 fps motion blur and camera-cut reset are verified directly in the Metal test suites.
- **No GPU timestamp or clock queries:** `draw.Gpu` has no hardware timestamp or GPU clock query API; timings measure synchronized host record, submit, and fence wait with zero RGBA/HDR readback.
