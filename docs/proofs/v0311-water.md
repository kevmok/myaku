# Myaku v0.3.11 Interactive Lake & Surface Water Verification

All measurements in this ledger come from source commit `0234072e` on `Apple M5 Pro` running `macOS 26.6.2` (`BuildVersion 25G83`), `Blood 0.0.30 (#76630ce8, store vintage #0a10e4f8)`, and pinned `SDL 3.4.22`.

## Opt-in API, Bindings, and Cell Caps

**Structural.** `RenderSettings.water_reflections` defaults to `false` in every preset ([`pkg/core/render_settings.blood`](../../pkg/core/render_settings.blood)) and is omitted from JSON wire output while off. Every new field on `WaterDef3D` ([`pkg/content/outdoor3d.blood`](../../pkg/content/outdoor3d.blood)) and `WaterParams3D` ([`pkg/draw/water3d.blood`](../../pkg/draw/water3d.blood)) defaults to off or baseline behavior:

- `ssr_enabled: false` (`ssr_strength: 0.75`, `ssr_max_distance: 60.0`, `ssr_thickness: 0.35`, `ssr_max_steps: 24`, `ssr_edge_fade: 0.06`, `ssr_tint: [1.0, 1.0, 1.0]`, `ssr_half_res: false`)
- `adaptive_grid: false` (`adaptive_density: 0.65`, `adaptive_max_cells: 160`, combined hard cap `MAX_WATER_ADAPTIVE_TOTAL_CELLS = 32768`)
- `displacing_wakes: false` (`MAX_WATER_PULSES = 8`, `MAX_WATER_CONTINUOUS_EMITTERS = 4`)
- `wavelet_strength: 0.0` (`wavelet_scale: 1.0`, `wavelet_speed: 1.0`)

**Structural.** In [`shaders/src/water3d.frag.hlsl`](../../shaders/src/water3d.frag.hlsl) and [`pkg/draw/water3d.blood`](../../pkg/draw/water3d.blood), the opaque HDR reflection copy binds to dedicated sampler slot `t5, space2` (`scene_color`), preserving `ripple_normal_tex` on `t1, space2`. Screen-space reflection UV probes clamp all four edges to `[0.002, 0.998]`. `record_water` disables SSR automatically when `!allow_ssr` (`water_reflections == false`), `cam.ortho_half_height > 0.0`, or `style_lines(desc)` is active, falling back to IBL or hemisphere reflection.

**Structural.** `sample_water_surface`, `sample_water_float_pose`, `WaterParams3D.sync_pulses`, `WaterParams3D.apply_interactions`, `water_adaptive_grid_dims`, `water_adaptive_focus_uv`, and `water_adaptive_warp_1d` are all annotated `@budget(max_heap_allocs: 0)` in [`pkg/draw/water3d.blood`](../../pkg/draw/water3d.blood) and [`pkg/draw/water_surface.blood`](../../pkg/draw/water_surface.blood).

## Grid Cell & Vertex Budget vs. Prototype

| Configuration | Water Extent (m) | Grid Dimensions | Water Cells | Grid Vertices | Total `Water` Pass Vertices¹ | Delta vs. Baseline Cells | Delta vs. Prototype Cells |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sleeping Island v2 prototype (unshipped, `docs/roadmap.md`) | — | `416 × 432` | `179,712` | `1,078,272` | — | — | `0.0%` |
| Baseline uniform (`defaults OFF`) | `192 × 192` | `256 × 256` | `65,536` | `393,216` | `393,228` | `0.0%` | `-63.5%` |
| Adaptive grid (`adaptive_max_cells: 160`) | `192 × 192` | `160 × 160` | `25,600` | `153,600` | `153,612` | `-60.9%` | `-85.8%` |
| Adaptive hard cap (`MAX_WATER_ADAPTIVE_TOTAL_CELLS`) | any | capped | `≤ 32,768` | `≤ 196,608` | — | — | `-81.8%` |
| Calm water fast path (`wave_amplitude: 0.0`, no wakes) | `192 × 192` | `1 × 1` | `1` | `6` | `18` | `-100.0%` | `-100.0%` |

¹ The benchmark fixture keeps two active `world.InteractionField` splash impulses (`.Splash` and `.ImpactShock`), so `water_ripples` appends two flat foam-quad rings (`12` vertices) on top of the water plane vertices in all four modes.

**Structural.** `water_adaptive_grid_dims` enforces `MAX_WATER_ADAPTIVE_TOTAL_CELLS = 32768` and returns `(1, 1)` whenever `amplitude <= 1e-5 && !has_pulses`.

## Real-Metal Interactive Moving-Camera Benchmarks

**Observed** (interleaved **Causal** A/B/C/D comparisons across single-flag water configurations on the identical scene, camera path, and frame count).

### Methodology & Exclusions

- **Fixture:** Sculpted `161 × 161` terrain lake basin (`cell_size: 0.95 m`, hex-tiled PBR ground layers with wet-band darkening), `192 × 192 m` water plane (`[-96, 96]` XZ), `assets/outdoor/sky_golden_hour.hdr` IBL + rotated directional sun, `ocean_ripple_normal.png`, hero `arch_stone.glb`, 5 `spire_redrock.glb` pillars, swaying `tree_pine.glb`/`tree_acacia.glb`/`bush_coastal.glb` and shoreline rocks/rubble (instanced into `12` batches, saving `149` draws), 2 glowing stone cairn `LocalLight3D`s, and 4 floating buoys posed each frame via `draw.sample_water_float_pose`.
- **Camera:** Moving perspective fly camera sweeping smoothly across the foreground lake bay (`fov_y_rad: 0.92`, `y: 2.15–2.55 m`, `x: -5.5..+4.9 m`, `z: 10.2–11.2 m`) over 60 warm frames per trial after 10 untimed warmup frames.
- **Configurations:**
  - `m=0` **Baseline (defaults OFF):** `wave_amplitude: 0.036`, Gerstner waves + ripple normal map, `water_reflections: false`, `ssr_enabled: false`, `adaptive_grid: false`, `displacing_wakes: false`, `wavelet_strength: 0.0`.
  - `m=1` **Full Interactive Lake (Full-Res SSR):** `water_reflections: true`, `ssr_enabled: true`, `ssr_half_res: false`, `ssr_max_steps: 32`, `ssr_max_distance: 75.0`, `ssr_thickness: 0.65`, `adaptive_grid: true`, `adaptive_density: 0.65`, `adaptive_max_cells: 160`, `displacing_wakes: true` (2 continuous emitters + 2 `InteractionField` impulses), `wavelet_strength: 0.85`.
  - `m=2` **Full Interactive Lake (Half-Res SSR):** Identical to `m=1` with `ssr_half_res: true`.
  - `m=3` **Calm Water Fast Path:** `wave_amplitude: 0.0`, `adaptive_grid: true`, `displacing_wakes: false`, `water_reflections: false`, `ssr_enabled: false`.
- **Interleaving:** 32 fresh OS processes (`BLOOD_NO_VERDICT_CACHE=1`), 4 rotated Latin-square rounds per resolution (`0 1 2 3`, `1 2 3 0`, `2 3 0 1`, `3 0 1 2`), alternating `1280×720` and `1920×1080` each round (`n = 4 × 60 = 240` timed frames per config per resolution).
- **Measurement:** Wall-clock `std.perf.now_ns()` around `acquire_command_buffer` → `PbrRenderer3D.record_pbr` (rendering to an offscreen `Bgra8UnormSrgb` color target) → `submit_and_acquire_fence` → `wait_for_fence`. `submit_p50` stops immediately after `submit_and_acquire_fence` (before fence wait).
- **Exclusions:** **Zero RGBA/HDR readback** during timed frames; `Gpu.create_device(false)` (Metal API validation disabled for timing); excludes startup asset I/O, PSO prewarm, window swapchain acquire/vsync, and display presentation. `draw.Gpu` exposes no GPU hardware timestamp counters, so timings represent synchronized host+GPU frame completion.
- **Reproduce command** (at commit `0234072e` with a temporary harness invoking `w2c_run_bench` in `pkg/draw/metal_tests/`):

```bash
eval "$(tools/sdl3_pin.sh --env)"
BLOOD=/Users/kevin/.blood/toolchains/v0.0.30/blood
ORDERS=("0 1 2 3" "1 2 3 0" "2 3 0 1" "3 0 1 2")
for r in 0 1 2 3; do
  for m in ${ORDERS[$r]}; do
    BLOOD_NO_VERDICT_CACHE=1 $BLOOD test pkg/draw/metal_tests --exact -k "draw_metal.w2c_bench_720p_m${m}_r${r}" --release --timeout 120
  done
  for m in ${ORDERS[$r]}; do
    BLOOD_NO_VERDICT_CACHE=1 $BLOOD test pkg/draw/metal_tests --exact -k "draw_metal.w2c_bench_1080p_m${m}_r${r}" --release --timeout 120
  done
done
```

### `1280×720` Interactive Moving-Camera Results (`n = 240` per mode)

| Mode | Mean (ms) | Δ Mean | `p50` (ms) | Δ `p50` | `p95` (ms) | `p99` (ms) | `[min–max]` (ms) | Submit `p50` (ms) | Round Means (ms) | Draws (`water`) | Water Verts | Total Verts | PSO Hitches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: |
| `m=0` Baseline (defaults OFF) | 3.179 | +0.000 | 1.782 | +0.000 | 5.882 | 5.969 | `[1.527–5.982]` | 0.208 | `[3.268, 3.177, 3.157, 3.113]` | 109 (2) | 393,228 | 1,722,507 | 0 |
| `m=1` Full Lake (Full-Res SSR) | 4.213 | +1.034 | 4.720 | +2.938 | 6.419 | 6.518 | `[2.039–9.524]` | 0.213 | `[4.276, 4.157, 4.186, 4.232]` | 109 (2) | 153,612 | 1,482,891 | 0 |
| `m=2` Full Lake (Half-Res SSR) | 4.166 | +0.987 | 4.110 | +2.328 | 6.396 | 6.507 | `[2.017–6.582]` | 0.213 | `[4.164, 4.172, 4.171, 4.158]` | 109 (2) | 153,612 | 1,482,891 | 0 |
| `m=3` Calm Water Fast Path | 2.994 | −0.185 | 1.660 | −0.122 | 5.775 | 5.905 | `[1.455–9.244]` | 0.209 | `[3.039, 2.946, 2.944, 3.046]` | 109 (2) | 18 | 1,329,297 | 0 |

### `1920×1080` Interactive Moving-Camera Results (`n = 240` per mode)

| Mode | Mean (ms) | Δ Mean | `p50` (ms) | Δ `p50` | `p95` (ms) | `p99` (ms) | `[min–max]` (ms) | Submit `p50` (ms) | Round Means (ms) | Draws (`water`) | Water Verts | Total Verts | PSO Hitches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: |
| `m=0` Baseline (defaults OFF) | 5.157 | +0.000 | 6.369 | +0.000 | 6.979 | 7.085 | `[2.545–9.932]` | 0.213 | `[5.101, 5.215, 5.174, 5.136]` | 109 (2) | 393,228 | 1,722,507 | 0 |
| `m=1` Full Lake (Full-Res SSR) | 7.259 | +2.102 | 7.716 | +1.346 | 8.067 | 10.878 | `[3.588–11.862]` | 0.217 | `[7.236, 7.368, 7.146, 7.285]` | 109 (2) | 153,612 | 1,482,891 | 0 |
| `m=2` Full Lake (Half-Res SSR) | 7.115 | +1.958 | 7.582 | +1.212 | 8.000 | 10.846 | `[3.559–11.195]` | 0.217 | `[7.191, 7.197, 6.984, 7.090]` | 109 (2) | 153,612 | 1,482,891 | 0 |
| `m=3` Calm Water Fast Path | 4.906 | −0.251 | 6.250 | −0.119 | 6.830 | 9.906 | `[2.409–10.626]` | 0.212 | `[4.880, 4.905, 4.952, 4.886]` | 109 (2) | 18 | 1,329,297 | 0 |

**Causal.** Flipping only the water options from `m=0` to `m=1` (`Full-Res SSR + Adaptive + Wakes + Wavelets`) adds `+1.034 ms` mean at `720p` and `+2.102 ms` mean at `1080p` while cutting water vertices by `60.9%` (`393,228 → 153,612`) and keeping total draw calls identical (`109`) and gameplay PSO creations at `0`. Switching `ssr_half_res` from `false` to `true` (`m=1 → m=2`) saves `0.047 ms` mean / `0.610 ms` `p50` at `720p` and `0.144 ms` mean / `0.134 ms` `p50` at `1080p`. Zeroing `wave_amplitude` with `adaptive_grid: true` and `displacing_wakes: false` (`m=3`) triggers the `1 × 1` (`6` grid-vertex + `12` splash-ring-vertex) fast path and beats baseline by `−0.185 ms` mean at `720p` and `−0.251 ms` mean at `1080p`.

> **Note on bimodal `p50`:** Because the camera sweeps between open-bay frames and denser island/arch/tree angles across 60 frames with synchronous fence waits, Apple Silicon GPU clock scaling creates a bimodal distribution (especially visible at `720p` where `m=0` `p50=1.782 ms` vs. `mean=3.179 ms`, `p95=5.882 ms`). Both `mean` and `round_means` remain tightly grouped across all 4 rotated rounds (within `±0.11 ms` per mode).

## Real-Metal Showcase Media & Integrity Checks

**Observed.** Captured with Metal validation enabled (`Gpu.create_device(true)`) from the same lakeside scene and `WaterParams3D` configurations as `m=0` and `m=1` above.

| Artifact | Dimensions & Timing | Size (bytes) | SHA-256 | Integrity Check |
| --- | --- | ---: | --- | --- |
| [`v0311-lake-compare.png`](../releases/media/v0.3.11/v0311-lake-compare.png) | `1920 × 720` RGBA PNG (two `960 × 720` captures) | `1,577,861` | `b54eeec51479bc9c45f802635613d2b917ae53e7e2895b4cac81ef0caa995948` | Decodes cleanly via `ffprobe`; visually inspected. |
| [`v0311-lake-showcase.gif`](../releases/media/v0.3.11/v0311-lake-showcase.gif) | `640 × 360`, `20 fps`, `60` frames (`3.000 s` loop), palette `96` colors + Bayer dither | `4,648,686` | `f8156e89676640e2d2dc97d6d863037c786392fa7c65edb852dbc128f5e09857` | All 60 frames decode cleanly via `ffmpeg`; `signalstats YAVG` min `130.2`, max `138.2`, mean `134.3` (zero black frames); 4-frame contact sheet visually inspected. |

**Causal.** Side-by-side comparison at identical camera pose (`phase = 0.10`), `time_s = 1.45`, terrain, buoys, and `InteractionField`: `m=0` (`393,228` water vertices, `110` draw calls) vs. `m=1` (`153,612` water vertices, `110` draw calls) produced HDR RGB `RMSE = 0.38503565253601`, introducing upside-down SSR reflections of the redrock pillars, pine silhouettes, stone arch, and floating buoys plus concentric displacing wake rings and crest highlights.

## Acceptance Tests & Cross-Backend Verification (Metal + D3D12)

### macOS Metal (`Apple M5 Pro`, `MTL_DEBUG_LAYER=1`, commit `e84fa67a`)

- **Observed** (`MTL_DEBUG_LAYER=1 blood test --frozen pkg/draw/metal_tests/outdoor_metal_tests.blood`): `27/27` passed (including 6 new `Water 01–05` GPU acceptance tests covering opt-in zero-copy OFF baseline, `t1` ripple-normal preservation during `t5` SSR, `ssr_half_res` leak-free cleanup under `Counted`, orthographic & `style_lines` guards, edge-miss IBL/hemisphere fallback, `1 × 1` calm adaptive fast path, `≤ 32,768` cell cap + depth-write identity, `InteractionField` displacing wakes + continuous emitters with `@budget(max_heap_allocs: 0)`, CPU `sample_water_surface` vs. GPU depth-write height/XZ parity at `±0.08 m`, and filtered breeze wavelets alongside `ripple_normal_tex` with grazing shimmer bounds).
- **Observed** (`blood test --frozen apps/lab/lab_app_tests.blood`): `150/150` passed, including `myaku compare --toggle water_reflections` option validation and live Metal `observe.compare_effect_toggle("water_reflections", ...)` with HDR metrics.
- **Observed** (`blood test --frozen pkg/draw/water_surface_tests.blood pkg/core/render_settings_tests.blood pkg/content/outdoor3d_tests.blood pkg/author/outdoor3d_tests.blood`): `65/65` passed; `blood check --frozen && blood lint --frozen` reported `0` findings.

### Windows 11 D3D12 (`NVIDIA GeForce RTX 3060 Ti`, driver `621.47`, commit `0234072e`)

- **Structural** (`tools/windows/cook_dxil.ps1 -SelfTest`): `DXC 98/98, dxv 98/98, SDL D3D12 reflection 98/98, storage 25/25 in space0`. Confirmed `water3d.fragment` reflects `num_samplers: 6` (`t0..t5`/`s0..s5` in `space2`), `num_uniform_buffers: 3` (`cb0..cb2` in `space3`), `num_storage_buffers: 0`, and `SV_Position` in register `0` (`sha256: c4cdd448dd3ac1282c8430829e0206d580b66f4aac9a14bd3345d103a5eefe30`, `fnv1a: 847558698cefc3da`).
- **Causal** (`cook_dxil.ps1 -SelfTest`): `3/3` negative controls rejected (corrupt bitcode byte, shifted storage `t0 -> t1`, omitted `SV_Position`).
- **Observed** (`Blood 0.0.30` Windows x86_64): `47/47` unit tests passed, `1/1` staged DXIL manifest+blob test passed, and `5/5` live D3D12 water rendering checks passed on `RTX 3060 Ti` (`136` prewarmed PSOs, `1,390/0` cache hits/misses, `0` unexpected gameplay pipeline creations).
- **Causal** (live RTX 3060 Ti D3D12): full-res SSR shifted water pixels by `RMSE = 0.039279`, changing `ssr_tint` to `[0, 0, 0]` produced `RMSE = 0.009557` (exercising the sixth sampler `t5`), half-res SSR rendered cleanly, and repeating the disabled baseline matched bit-for-bit.

## Honest caveats / Not proven

- **SSR scene-space limits:** Screen-space ray marching only sees the opaque HDR color buffer copied before water runs. It cannot reflect offscreen geometry, back-facing/occluded surfaces, or post-water transparents/particles/VFX, and it turns off automatically for orthographic cameras and outlined styles (`style_lines`).
- **Single-ray SSR aliasing at high wavelet strength:** With `wavelet_strength: 0.85` and no temporal accumulation, single-ray-per-pixel SSR shows faint stippling along steep wavelet facets where adjacent rays straddle high-contrast silhouette boundaries (e.g., dark pines vs. bright sky). Games wanting mirror-smooth lake reflections can lower `wavelet_strength` or `ssr_strength`.
- **Deferred platforms and hardware:**
  - WebGPU `water3d` WGSL translation is deferred and untested here.
  - Steam Deck (`1280×800`) hardware performance and visual readability are untested.
  - Windows D3D12 hardware verification ran without the D3D12 debug layer enabled and did not collect timed 720p/1080p frame-rate curves (benchmark curves above are Apple M5 Pro Metal).
- **No GPU timestamp queries:** `draw.Gpu` has no hardware timestamp query API, so all benchmark timings are wall-clock synchronized host record + submit + fence wait (with zero RGBA readback). Isolated GPU-only shader durations are not measured.
- **Prototype baseline caveat:** The Sleeping Island v2 `416 × 432` cell count (`179,712`) is cited from [`docs/roadmap.md`](../roadmap.md) (`56.4–57.4 ms` offline 4K capture with readback); it was not re-executed on this branch because it lives outside the engine in local ignored files.
