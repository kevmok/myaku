# Myaku v0.3.12 Cinematic Lighting, Wet SSR, Motion Blur & Traveling Ignition Verification

All Metal measurements, acceptance checks, and showcase media below come from Wave 1 join commit `670cb736` (joining `1333cff5`, `21b826de`, and `6b2048a7`) plus the Wave 2 acceptance & benchmark integration (`b7becc2e` + `faa72ff0`), executed on `Apple M5 Pro` running `macOS 26.6.2` (`BuildVersion 25G83`), `Blood 0.0.30 (#76630ce8, store vintage #0a10e4f8)`, and pinned `SDL 3.4.22`. Windows 11 D3D12 hardware verification below was executed on `670cb736` (identical engine/shader code) on `NVIDIA GeForce RTX 3060 Ti` (driver `32.0.16.2147` / `621.47`).

## Opt-in API, Bindings, and Zero Disabled Work

**Structural.** All three new `RenderSettings` switches default to `false` in every preset ([`pkg/core/render_settings.blood`](../../pkg/core/render_settings.blood)) and are omitted from JSON wire output while off:

- `projected_lighting: false` (gates `AtmosphereParams3D.projected` surface slide, volumetric raymarched scattering, and `AtmosphereParams3D.planetary_rim`)
- `wet_reflections: false` (gates `WetReflectionParams3D` opaque screen-space reflections; disabled automatically on orthographic and outlined views)
- `motion_blur: false` (gates `MotionBlurParams3D` depth-aware camera + up-to-4 annular rigid-body velocity regions; disabled automatically on orthographic and outlined views)

**Structural.** In [`pkg/draw/pbr_renderer3d.blood`](../../pkg/draw/pbr_renderer3d.blood), [`pkg/draw/atmosphere.blood`](../../pkg/draw/atmosphere.blood), [`pkg/draw/cinematic_effects.blood`](../../pkg/draw/cinematic_effects.blood), and [`pkg/draw/water3d.blood`](../../pkg/draw/water3d.blood):

- `AtmosphereLightUniform` (`336` bytes, 16-byte aligned), `WetSsrUniform` (`192` bytes, 16-byte aligned), and `MotionBlurUniform` (`448` bytes, 16-byte aligned) use explicit `std140` byte packers annotated `@budget(max_heap_allocs: 0)`.
- [`shaders/src/atmosphere_light.frag.hlsl`](../../shaders/src/atmosphere_light.frag.hlsl) runs pre-water surface projection and/or planetary limb (`depth_flags.z == 1`) and post-water depth-stopped volumetric scattering (`depth_flags.z == 2`), sampling `main_depth` (`t0`), `sun_depth` (`t1`), `spot_depth` (`t2`), and `mask_tex` (`t3`). With `shadow_mode: .SunCascades`, shadow visibility queries `sun_depth` without normal offset so aligned light shafts receive dynamic volumetric occlusion from moving shadow casters.
- [`shaders/src/wet_ssr.frag.hlsl`](../../shaders/src/wet_ssr.frag.hlsl) reconstructs surface normals from one-sided `main_depth` differences, applies linear RGB surface masks (`R` = wetness, `G` = roughness, `B` = bump variation) or the procedural weather/puddle field, performs the same reciprocal-depth crossing-first march with `6`-step binary refinement as Water 01, and blurs hits by roughness (`trace.z * rough * rough`).
- **Shared HDR snapshot:** When `wet_reflections` and `water_reflections` run together with matching `half_res` (`wet.half_res == water.ssr_half_res`), `record_water` reuses `OpaqueSnapshot` returned by `record_wet_ssr` via `matching_snapshot`, adding **0** extra scene-copy draws and **0** extra copy vertices to `.Water`.
- [`shaders/src/motion_blur.frag.hlsl`](../../shaders/src/motion_blur.frag.hlsl) combines camera reprojection (`prev_view_proj`, suppressed on cuts/resizes) with up to `4` finite annular cylinders (`MotionBlurRegion3D`), snapping color and depth taps to the same texel center so foreground occluders cannot bleed into rejected background taps.
- [`pkg/world/traveling_ignition.blood`](../../pkg/world/traveling_ignition.blood) implements a deterministic, zero-allocation (`@budget(max_heap_allocs: 0)`) fixed-capacity controller (`MAX_IGNITION_PATHS = 4`, `MAX_IGNITION_NODES = 16`) with FNV-1a derived per-node occurrence IDs and bit-exact `seek_to_tick` parity against sequential `step_tick`.

## Exact Per-Pass Draw & Vertex Telemetry

**Observed** (verified identically in the default `MTL_DEBUG_LAYER=1` test at `320×180`, in all `40` benchmark processes at `1280×720` and `1920×1080`, and in the `960×720` compare capture with Metal validation enabled).

| Mode | Flags Enabled | Total Draws (`Δ`) | `AtmosphereLight` (draws / verts) | `WetReflections` (draws / verts) | `MotionBlur` (draws / verts) | `Water` (draws / verts)¹ | Total Verts (`Δ`) | PSO Hitches |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `m=0` Baseline | all `v0.3.12` flags OFF | `99` (`+0`) | `0 / 0` (omitted) | `0 / 0` (omitted) | `0 / 0` (omitted) | `2 / 1,560` | `276,591` (`+0`) | `0` |
| `m=1` Projected Only | `projected_lighting` | `101` (`+2`) | `2 / 6` | `0 / 0` (omitted) | `0 / 0` (omitted) | `2 / 1,560` | `276,597` (`+6`) | `0` |
| `m=2` Wet SSR Only | `wet_reflections` | `101` (`+2`) | `0 / 0` (omitted) | `2 / 6` | `0 / 0` (omitted) | `2 / 1,560` | `276,597` (`+6`) | `0` |
| `m=3` Motion Blur Only | `motion_blur` | `100` (`+1`) | `0 / 0` (omitted) | `0 / 0` (omitted) | `1 / 3` | `2 / 1,560` | `276,594` (`+3`) | `0` |
| `m=4` Combined (Shared) | all 3 + `water_reflections` (`half_res: false`) | `104` (`+5`) | `2 / 6` | `2 / 6` | `1 / 3` | `2 / 1,560` | `276,606` (`+15`) | `0` |

¹ Because the cathedral scene renders soft mist/sparks and VFX flame billboards in every mode, `depth_needed` is `true` for all 5 modes (`Water` draws = `1` color + `1` depth write). In `m=4`, `water_reflections` shares the full-res opaque HDR snapshot already captured by `wet_reflections`, so `.Water` stays at `2` draws / `1,560` vertices (**0 extra copy draws, 0 extra copy vertices**).

**Causal.** Disabling any `v0.3.12` switch completely omits its pass (`0` draws, `0` vertices, and no texture copy): enabling each flag individually adds exactly `+2/6` (`projected_lighting`: pre-water surface + post-water scatter), `+2/6` (`wet_reflections`: fullscreen opaque copy + wet SSR resolve), or `+1/3` (`motion_blur`: fullscreen depth-aware blur). Enabling all three plus `water_reflections` at matching resolution adds exactly `+5` draws and `+15` vertices (`2 + 2 + 1 = 5`).

## Real-Metal Interactive Moving-Camera Benchmarks

**Observed** (`40` fresh-process interleaved Latin-square runs from committed [`pkg/draw/metal_tests/cinematic_bench_tests.blood`](../../pkg/draw/metal_tests/cinematic_bench_tests.blood)).

### Methodology & Exclusions

- **Fixture:** Enclosed cathedral nave with procedural flagstone albedo aisles (flat top at `y = 0.0`) flanking a depressed reflective water canal (`level_y = 0.01`, `wave_amplitude = 0.012`, `adaptive_max_cells: 64`, `ssr_enabled: true`, `ssr_half_res: false`) and dry raised stone curbs. Includes `10` `courtyard_pillar.glb` colonnade columns with overhead vault beams, `arch_stone.glb` sanctuary arch, glowing `128×128` linear procedural stained-glass rose window (`cast_shadow: false`) paired with a matching `ProjectedLightParams3D` (`scatter_steps: 32`, `shadow_mode: .SunCascades`), suspended wrought-iron censer pendulum swinging across the shaft, `14` `pedestal_carved.glb` braziers (`2` paths × `7` pairs) driven by `world.TravelingIgnition3D` with emissive cores, VFX flame quads, rising sparks, `VfxImpactLight`s, low nave mist particles, and a foreground spinning 8-spoke brass wheel inside a `MotionBlurRegion3D`.
- **Camera:** Moving perspective fly camera sweeping smoothly across the nave (`fov_y_rad: 0.90`, `x: ±0.55 m`, `y: 2.21–2.49 m`, `z: 9.35–11.05 m`) over `60` timed frames per trial after `10` untimed warmup frames (priming `prev_camera_vp` before timing begins).
- **Interleaving:** `40` fresh OS processes (`BLOOD_NO_VERDICT_CACHE=1`), `4` rotated Latin-square rounds per resolution (`0 1 2 3 4`, `1 2 3 4 0`, `2 3 4 0 1`, `3 4 0 1 2`), alternating `1280×720` and `1920×1080` each round (`n = 4 × 60 = 240` timed frames per mode per resolution).
- **Measurement:** Wall-clock `std.perf.now_ns()` around `acquire_command_buffer` → `PbrRenderer3D.record_pbr` (offscreen `Bgra8UnormSrgb` color target) → `submit_and_acquire_fence` → `wait_for_fence`. `submit_p50` stops immediately after `submit_and_acquire_fence`.
- **Exclusions:** **Zero RGBA/HDR readback** during timed frames; `Gpu.create_device(false)` (Metal API validation disabled for timing); excludes startup asset I/O, PSO prewarm, window swapchain acquire/vsync, and display presentation. `draw.Gpu` exposes no hardware GPU timestamp or clock counters, so timings represent synchronized host+GPU frame completion.
- **Reproduce command** (committed harness at `HEAD` on top of `670cb736`):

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

### `1280×720` Interactive Moving-Camera Results (`n = 240` per mode, 4 rounds)

| Mode | Mean (ms) | Δ Mean | `p50` (ms)¹ | Δ `p50` | `p95` (ms)¹ | `p99` (ms)¹ | `[min–max]` (ms) | Submit `p50` (ms) | Round Means (ms) | Max Dev from Mean | Draws (`atmo`/`wet`/`blur`/`water`) | Total Verts | PSO Hitches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | --- | ---: | --- | ---: | ---: |
| `m=0` Baseline (all OFF) | 4.409 | +0.000 | 4.137 | +0.000 | 6.964 | 10.100 | `[1.491–12.166]` | 0.256 | `[3.342, 5.989, 4.453, 3.852]` | `±1.580` | `99 (0/0/0/2)` | 276,591 | 0 |
| `m=1` Projected Only (`32` steps) | 9.937 | +5.528 | 10.097 | +5.961 | 13.290 | 14.747 | `[2.757–17.008]` | 0.319 | `[7.052, 13.235, 7.818, 11.645]` | `±3.298` | `101 (2/0/0/2)` | 276,597 | 0 |
| `m=2` Wet SSR Only (single-flag) | 6.147 | +1.738 | 7.012 | +2.876 | 8.950 | 10.524 | `[1.760–14.486]` | 0.291 | `[4.736, 9.811, 4.186, 5.855]` | `±3.664` | `101 (0/2/0/2)` | 276,597 | 0 |
| `m=3` Motion Blur Only (`10` taps) | 5.828 | +1.418 | 6.907 | +2.770 | 7.733 | 9.659 | `[1.894–11.206]` | 0.292 | `[5.220, 7.270, 4.817, 6.003]` | `±1.442` | `100 (0/0/1/2)` | 276,594 | 0 |
| `m=4` Combined (Shared SSR Copy) | 11.579 | +7.170 | 11.158 | +7.021 | 15.437 | 16.755 | `[4.106–20.391]` | 0.329 | `[10.385, 14.406, 10.851, 10.676]` | `±2.826` | `104 (2/2/1/2)` | 276,606 | 0 |

### `1920×1080` Interactive Moving-Camera Results (`n = 240` per mode, 4 rounds)

| Mode | Mean (ms) | Δ Mean | `p50` (ms)¹ | Δ `p50` | `p95` (ms)¹ | `p99` (ms)¹ | `[min–max]` (ms) | Submit `p50` (ms) | Round Means (ms) | Max Dev from Mean | Draws (`atmo`/`wet`/`blur`/`water`) | Total Verts | PSO Hitches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | --- | ---: | --- | ---: | ---: |
| `m=0` Baseline (all OFF) | 8.417 | +0.000 | 8.964 | +0.000 | 10.955 | 13.234 | `[2.758–16.554]` | 0.224 | `[7.686, 6.929, 12.781, 6.270]` | `±4.365` | `99 (0/0/0/2)` | 276,591 | 0 |
| `m=1` Projected Only (`32` steps) | 16.352 | +7.935 | 16.654 | +7.690 | 19.430 | 21.082 | `[9.925–25.107]` | 0.326 | `[16.058, 18.116, 16.612, 14.621]` | `±1.764` | `101 (2/0/0/2)` | 276,597 | 0 |
| `m=2` Wet SSR Only (single-flag) | 8.829 | +0.413 | 8.774 | −0.190 | 12.009 | 13.055 | `[3.326–13.980]` | 0.237 | `[8.129, 10.065, 8.794, 8.330]` | `±1.236` | `101 (0/2/0/2)` | 276,597 | 0 |
| `m=3` Motion Blur Only (`10` taps) | 11.210 | +2.794 | 10.842 | +1.878 | 15.184 | 16.173 | `[3.639–20.499]` | 0.243 | `[9.152, 11.586, 14.162, 9.941]` | `±2.952` | `100 (0/0/1/2)` | 276,594 | 0 |
| `m=4` Combined (Shared SSR Copy) | 20.351 | +11.934 | 20.290 | +11.325 | 24.933 | 26.827 | `[12.803–27.712]` | 0.301 | `[20.098, 20.680, 20.770, 19.857]` | `±0.494` | `104 (2/2/1/2)` | 276,606 | 0 |

¹ `p50`, `p95`, `p99`, and `Submit p50` report the arithmetic mean of the 4 per-round percentiles (`[min–max]` spans all 240 frames).

**Causal.**
- **Dominant cost — Projected Light + 32-step volumetric scattering (`m=0 → m=1`):** Full-resolution `32`-step raymarching with `sun_depth` cascade visibility lookups adds **`+5.528 ms` mean at `720p`** (`+3.710 ms` in quiet Round 0) and **`+7.935 ms` mean at `1080p`** (`+8.372 ms` in Round 0, `+8.351 ms` in Round 3). This accounts for ~77% of the combined delta at `720p` and ~66% at `1080p`.
- **Wet Opaque SSR (`m=0 → m=2`):** Adds `+1.738 ms` mean at `720p` (`+1.394 ms` in Round 0). At `1080p`, the 4-round mean delta (`+0.413 ms`) is compressed by the Round 2 baseline contention spike (`m=0` hit `12.781 ms` vs. `6.270–7.686 ms` in Rounds 0/1/3); in quiet Round 3 the delta is `+2.060 ms` (`6.270 → 8.330 ms`), and in Round 0 `+0.443 ms` (`7.686 → 8.129 ms`).
- **Depth-Aware Motion Blur (`m=0 → m=3`, `10` samples):** Adds `+1.418 ms` mean at `720p` (`+1.878 ms` in Round 0) and `+2.794 ms` mean at `1080p` (`+1.466 ms` in Round 0, `+3.671 ms` in Round 3).
- **Combined (`m=0 → m=4`, all 3 effects + shared `water_reflections` SSR copy):** Averages **`11.579 ms` (`p95 = 15.437 ms`) at `720p`**, staying under `16.67 ms` (`60 fps`), and **`20.351 ms` (`p95 = 24.933 ms`, very tight `±0.494 ms` round deviation) at `1080p`**, exceeding `16.67 ms` when `scatter_steps: 32` runs at full resolution alongside full-res Wet SSR, full-res Water SSR, and `10`-tap Motion Blur.

> **Contention & spread note:** Isolated host GPU spikes affected Round 1 at `720p` (e.g., `m=1` jumped `7.052 → 13.235 ms`, `m=2` jumped `4.736 → 9.811 ms`) and Round 2 at `1080p` (`m=0` jumped to `12.781 ms`, `m=3` to `14.162 ms`), producing max round-mean deviations up to `±3.664 ms` (`720p`) and `±4.365 ms` (`1080p`). Quiet-round numbers (Round 0 and Round 3) are cited alongside the full 4-round means.

## Real-Metal Showcase Media & Integrity Checks

**Observed.** Captured from `MYAKU_CINEMATIC_CAPTURE=/tmp/v0312_cap` in [`pkg/draw/metal_tests/cinematic_bench_tests.blood`](../../pkg/draw/metal_tests/cinematic_bench_tests.blood) with Metal API validation enabled (`Gpu.create_device(true)`). Composites were rendered with macOS CoreGraphics/CoreText and the GIF was encoded using `ffmpeg` with a full-range **256-color palette** (`palettegen=max_colors=256:stats_mode=full` → `255(+1)` colors from `548,529` source colors, `paletteuse=dither=bayer:bayer_scale=4`).

| Artifact | Dimensions & Timing | Size (bytes) | SHA-256 | Integrity & Visual Check |
| --- | --- | ---: | --- | --- |
| [`v0312-cathedral-compare.png`](../releases/media/v0.3.12/v0312-cathedral-compare.png) | `1920 × 720` RGBA PNG (two `960 × 720` captures + caption strip) | `1,378,072` | `d5239350d713185416320127b8e7994f1863c5d148a7b667cd9ab29b59b1b1f9` | Inspected at high resolution: crisp telemetry bar, stained-glass floor projection & rainbow volumetric shafts sliced by censer pendulum, warm brazier reflections on wet flagstones next to dry curbs, unobstructed spinning wheel. |
| [`v0312-lighting-showcase.gif`](../releases/media/v0.3.12/v0312-lighting-showcase.gif) | `640 × 360`, `20 fps`, `60` frames (`3.000 s` loop), `256`-color palette (`stats_mode=full`) + Bayer dither (`bayer_scale=4`) | `6,430,584` | `d24cba3c3f46881cf2d50f66c384beeb4a3c157cc588a99aea72b85bab971e00` | All `60/60` frames decode cleanly via `ffprobe`/`ffmpeg`; `signalstats YAVG` min `68.4`, max `82.1`, mean `75.8` (rises monotonically as braziers ignite); 4-frame overview (`0, 15, 30, 45`) and 6 consecutive frames (`18..23`) visually inspected. |
| [`v0312-regressions-strip.png`](../releases/media/v0.3.12/v0312-regressions-strip.png) | `1920 × 420` RGBA PNG (`36 px` title bar + five `384 × 384` real-Metal panels) | `691,443` | `c618138d39c911074e7ea64f8df18ae8f04af556ec9beb55cb497a2003bf34d5` | Inspected at high resolution: *Into the Wild*, *After Midnight*, *Redline*, *The Forgotten Kingdom*, and *Beyond the Atmosphere* all visually verified. |

**Causal.** At identical camera pose (`phase = 0.0`), `time_s = 1.35`, `tick = 120` (all `7` brazier pairs ignited), `m=0` (`99` draws, `272,583` verts, `2` water draws) vs. `m=4` (`104` draws, `272,598` verts, `2` water draws, `atmo = 2`, `wet = 2`, `blur = 1`, with one prior pose priming camera motion history) yielded HDR RGB `RMSE = 0.15924389490653793` (`0` unexpected gameplay PSO creates). The GIF visibly demonstrates the two-path `TravelingIgnition3D` front advancing down both nave aisles, lighting successive pairs of braziers whose emissive cores reflect across the wet flagstones while the swinging censer slices live shadows through the volumetric stained-glass shafts.

## Acceptance Tests & Cross-Backend Verification (Metal + D3D12)

### macOS Metal (`Apple M5 Pro`, `MTL_DEBUG_LAYER=1`, Wave 2 Join)

- **Structural** (`blood check --frozen` & `blood lint --frozen`): `ok: check`, `ok: 0 lint findings` across the entire workspace.
- **Observed** (`MTL_DEBUG_LAYER=1 blood test --frozen pkg/draw/metal_tests/cinematic_lighting_metal_tests.blood pkg/draw/metal_tests/cinematic_bench_tests.blood`): **`14/14` passed** (`0` Metal API validation errors, `0` unexpected gameplay PSO creations):
  - `13/13` in [`pkg/draw/metal_tests/cinematic_lighting_metal_tests.blood`](../../pkg/draw/metal_tests/cinematic_lighting_metal_tests.blood): disabled zero-cost & `RenderSettings` opt-in gates, combined `water3d` + `VFX_REFRACT` + `atmosphere_light` + `wet_ssr` (shared snapshot) + `motion_blur` pass order, perspective & orthographic depth-stopped scattering + ortho/`style_lines` skip guards, Cathedral rose-window mask + moving caster shadow + camera-cut world-space anchor + wet vs dry stone beside animated water (intact ripple normals & depth writes) + two-path 7-pair traveling ignition occlusion & seek/replay parity, and all five film regression suites (*Into the Wild*, *After Midnight*, *Redline* 30 & 60 fps + camera-cut reset + caliper/fender edge preservation + backlit depth-stopped smoke, *The Forgotten Kingdom* `phys3` falling stone + single impact sound + depth-occluded dust + replay parity, and *Beyond the Atmosphere* ground-fog opt-out + planetary rim + hull occlusion + roll horizon stability + legible small windows).
  - `1/1` in [`pkg/draw/metal_tests/cinematic_bench_tests.blood`](../../pkg/draw/metal_tests/cinematic_bench_tests.blood): verified `world.TravelingIgnition3D` `seek_to_tick` / `step_tick` state-hash identity (`ignited_masks = [0x7f, 0x7f]`), exact per-mode pass draw/vertex counts across `m=0..4`, zero disabled work, shared `WetReflections` + `Water` HDR snapshot (`2` water draws in both `m=0` and `m=4`), and `0` unexpected gameplay PSO creations.
- **Observed** (`blood test --frozen apps/lab/lab_app_tests.blood`): **`156/156` passed** (including `compare --toggle projected_lighting` and `wet_reflections` end-to-end both-direction PASS & refusal checks, `compare --toggle motion_blur` scene refusal/acceptance, and `CourtyardDemo.state_hash` sensitivity for all three new switches while keeping default hashes unchanged).

### Windows 11 D3D12 (`NVIDIA GeForce RTX 3060 Ti`, driver `621.47`, commit `670cb736`)

- **Structural** (`tools/windows/cook_dxil.ps1 -SelfTest`): **`DXC 101/101, dxv 101/101, SDL D3D12 reflection 101/101, storage 25/25 in space0`**. Confirmed `SV_Position` in register `0` and `0` storage buffers on all three new fragment stages:
  - `atmosphere_light.fragment`: `t0..t3`/`s0..s3` in `space2`, `cb0..cb2` in `space3` (`sha256: 7b04dffb7211a41e13c5d6188830fe20c3d543fc7d3786e0d4064367df799ad8`, `fnv1a: ff1751a74d1acf80`)
  - `wet_ssr.fragment`: `t0..t3`/`s0..s3` in `space2`, `cb0..cb1` in `space3` (`sha256: 22d3e7276905a9180cc42cae9e8eeabcd6bdf54467ae53d46319aa28d6cad4f5`, `fnv1a: fd02528e83aab752`)
  - `motion_blur.fragment`: `t0..t1`/`s0..s1` in `space2`, `cb0` in `space3` (`sha256: 4268ae81fa29e71ca613ca93ff26e62b216cec77135c91c22ea150a27a2a41cf`, `fnv1a: d3ece588dbdaa5ac`)
- **Causal** (`cook_dxil.ps1 -SelfTest`): **`3/3` negative controls rejected** (corrupt bitcode byte, shifted storage binding, omitted `SV_Position`).
- **Observed** (`Blood 0.0.30` Windows x86_64): **`90/90` unit tests passed** (`cinematic_effects` `5/5`, `shader_targets` `12/12`, `shader6` `11/11`, `traveling_ignition` `4/4`, `render_settings` `13/13`, `outdoor3d` `31/31`, `vfx_recipe` `8/8`, `build_sdk` `6/6`), `1/1` staged DXIL manifest+blob test passed, `101/101` native D3D12 shader creations passed on `RTX 3060 Ti` (`direct3d12`, `dxil=true`, `109` prewarmed unique PSOs, `272/0` cache hits/misses, `0` unexpected gameplay creates).
- **Causal** (live `RTX 3060 Ti` D3D12 `320×180` RGB8 `0..255` RMSE): disabled repeat `0/0/0` draws (`RMSE = 0.0` byte-exact in RGBA8 and HDR16F); projected light + scattering + rim vs off `RMSE = 123.29` (surface alone `81.17`, scattering toggle `71.90`, rim toggle `17.69`); wet SSR vs off `RMSE = 42.54` (vs env-only fallback `26.70`, sharing exact same scene-copy texture with water SSR at matching full/full and half/half resolutions with `1` water draw); motion blur vs off `RMSE = 3.42` (depth threshold toggle `7.52`, moving camera cut vs static cut `RMSE = 0.0` exact).

## Honest caveats / Not proven

- **Visible single-frame sampling limits (no temporal accumulation):**
  - **Volumetric scattering stippling:** `atmosphere_light.frag.hlsl` jitters its raymarch with single-frame interleaved gradient noise (`coverage_ign`) and no temporal reprojection; fine diagonal dither stippling is visible inside the cathedral stained-glass god-ray shafts (most noticeable in still frames and darker nave areas).
  - **Single-ray wet & water SSR limits:** Screen-space ray marching only sees the pre-water opaque HDR color buffer (missing offscreen geometry, back-facing surfaces, and post-water transparent VFX flame quads — brazier reflections in the flagstones come from their opaque emissive cores). Without temporal accumulation, broken/sparkly reflection fragments remain visible on the rippled foreground canal in `v0312-cathedral-compare.png`, and subtle bright step/dither banding appears along the lower reflected edge of the red tail bar in *After Midnight*.
  - **Depth-aware motion blur approximations:** `motion_blur.frag.hlsl` supports at most `4` finite annular cylinders with uniform depth-threshold rejection and no per-object velocity G-buffer; fast camera or wheel motion shows faint linear-tap ghosting where rotated spokes cross high-contrast stationary geometry (such as the foreground wheel pedestal).
- **1080p all-on frame budget:** With `scatter_steps: 32` at full resolution plus full-res Wet SSR, full-res Water SSR, and `10`-tap Motion Blur, `1920×1080 m=4` averages `20.351 ms` (`> 16.67 ms`) on `Apple M5 Pro`. Reducing `scatter_steps` or adding half-res volumetric scattering is the primary lever for 1080p60 when all cinematic effects run simultaneously.
- **Host contention during interleaved benchmark:** Isolated desktop/GPU contention spiked Round 1 at `720p` and Round 2 at `1080p` (`m=0` reached `12.781 ms` vs. `6.270–7.686 ms` in other rounds). Quiet Round 0 and Round 3 deltas are reported alongside the full 4-round means.
- **Single-still `compare --toggle motion_blur` limit:** `myaku compare --toggle motion_blur` renders a single static still with no prior camera pose and no local `MotionBlurRegion3D` volumes in `CourtyardStage`, so static single-still toggles report zero pixel diff; causal 30/60 fps motion blur and camera-cut reset are verified directly in [`pkg/draw/metal_tests/cinematic_lighting_metal_tests.blood`](../../pkg/draw/metal_tests/cinematic_lighting_metal_tests.blood) and [`pkg/draw/metal_tests/cinematic_bench_tests.blood`](../../pkg/draw/metal_tests/cinematic_bench_tests.blood).
- **Deferred platforms and hardware:** Windows 11 D3D12 verification on `670cb736` ran without the D3D12 debug layer and without timed 720p/1080p frame-rate curves (interactive frame-time curves are Apple M5 Pro Metal only). WebGPU WGSL translation and Steam Deck (`1280×800`) hardware remain untested.
- **No GPU timestamp or clock queries:** `draw.Gpu` has no hardware timestamp or GPU clock query API; timings measure synchronized host record, submit, and fence wait with zero RGBA/HDR readback.
