# Myaku v0.3.11 Interactive Lake & Surface Water Verification

All Round 1 Metal measurements, acceptance checks, and showcase media below come from the Round 1 fix series (`90ba426a` + R1-F3/R1-F5 integration `9073a007`) including the committed reproducible harness in [`pkg/draw/metal_tests/water_bench_tests.blood`](../../pkg/draw/metal_tests/water_bench_tests.blood), executed on `Apple M5 Pro` running `macOS 26.6.2` (`BuildVersion 25G83`), `Blood 0.0.30 (#76630ce8, store vintage #0a10e4f8)`, and pinned `SDL 3.4.22`. The Windows 11 D3D12 hardware verification section below was re-run on `90ba426a` (identical shader/renderer/unit code to `9073a007`).

## Opt-in API, Bindings, and Cell Caps

**Structural.** `RenderSettings.water_reflections` defaults to `false` in every preset ([`pkg/core/render_settings.blood`](../../pkg/core/render_settings.blood)) and is omitted from JSON wire output while off. Enabling SSR requires **both** `water.ssr_enabled: true` on the scene **and** `RenderSettings.water_reflections: true` (`+water_reflections` or `myaku compare --toggle water_reflections --scene <path>`). Every new field on `WaterDef3D` ([`pkg/content/outdoor3d.blood`](../../pkg/content/outdoor3d.blood)) and `WaterParams3D` ([`pkg/draw/water3d.blood`](../../pkg/draw/water3d.blood)) defaults to off or baseline behavior:

- `ssr_enabled: false` (`ssr_strength: 0.75`, `ssr_max_distance: 60.0`, `ssr_thickness: 0.35`, `ssr_max_steps: 24`, `ssr_edge_fade: 0.06`, `ssr_tint: [1.0, 1.0, 1.0]`, `ssr_half_res: false`)
- `adaptive_grid: false` (`adaptive_density: 0.65`, `adaptive_max_cells: 160`, combined hard cap `MAX_WATER_ADAPTIVE_TOTAL_CELLS = 32768`)
- `displacing_wakes: false` (`MAX_WATER_PULSES = 8`, `MAX_WATER_CONTINUOUS_EMITTERS = 4`)
- `wavelet_strength: 0.0` (`wavelet_scale: 1.0`, `wavelet_speed: 1.0`)

**Structural.** In [`shaders/src/water3d.frag.hlsl`](../../shaders/src/water3d.frag.hlsl) and [`pkg/draw/water3d.blood`](../../pkg/draw/water3d.blood), the opaque HDR reflection copy binds to dedicated sampler slot `t5, space2` (`scene_color`), preserving `ripple_normal_tex` on `t1, space2`. Screen-space ray marching performs a crossing-first march with `6`-step binary refinement on depth crossings before applying thickness, continues past depth discontinuities instead of aborting on the first overshoot, computes per-pixel wake crests, and clamps all four screen-edge probes to `[0.002, 0.998]`. `record_water` disables SSR automatically when `!allow_ssr` (`water_reflections == false`), `cam.ortho_half_height > 0.0`, or `style_lines(desc)` is active, falling back to IBL or hemisphere reflection with **zero** extra draws or texture copies. When `ssr_active == true`, `ensure_water_reflection_src` executes **1** fullscreen triangle reflection-copy (or half-res downsample) pass, and `record_water` accurately accounts for **`+1` draw call and `+3` vertices** in `.Water` pass telemetry.

**Structural.** `InteractionImpulse` ([`pkg/world/interaction_field.blood`](../../pkg/world/interaction_field.blood)) preserves `initial_ttl_ticks` across steps and reinsertions. `pack_water_pulses_from_field` ([`pkg/draw/water_surface.blood`](../../pkg/draw/water_surface.blood)) derives linear `age_s = (elapsed + 1) * dt_s` while `interaction_fade` only fades amplitude over the final `12` ticks, so splash wakes expand continuously without premature attenuation. Dynamic game splashes wire `world.InteractionField` via `WaterParams3D.apply_interactions` / `PbrSceneDesc.apply_interactions`; authored `wake_emitters` work automatically in scene JSON.

**Structural.** `sample_water_surface`, `sample_water_float_pose`, `WaterParams3D.sync_pulses`, `WaterParams3D.apply_interactions`, `water_adaptive_grid_dims`, `water_adaptive_focus_uv`, and `water_adaptive_warp_1d` are all annotated `@budget(max_heap_allocs: 0)` in [`pkg/draw/water3d.blood`](../../pkg/draw/water3d.blood) and [`pkg/draw/water_surface.blood`](../../pkg/draw/water_surface.blood).

## Grid Cell & Vertex Budget vs. Prototype

| Configuration | Water Extent (m) | Grid Dimensions | Water Cells | Grid Vertices | Total `Water` Pass Vertices¹ | `Water` Pass Draws² | Delta vs. Baseline Cells | Delta vs. Prototype Cells |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sleeping Island v2 prototype (unshipped, `docs/roadmap.md`) | — | `416 × 432` | `179,712` | `1,078,272` | — | — | — | `0.0%` |
| `m=0` Baseline uniform (`defaults OFF`) | `192 × 192` | `256 × 256` | `65,536` | `393,216` | `393,228` | `2` | `0.0%` | `-63.5%` |
| `m=1` SSR Only (single-flag causal control) | `192 × 192` | `256 × 256` | `65,536` | `393,216` | `393,231` | `3` | `0.0%` | `-63.5%` |
| `m=2` / `m=3` Adaptive grid (`adaptive_max_cells: 160`, SSR ON) | `192 × 192` | `160 × 160` | `25,600` | `153,600` | `153,615` | `3` | `-60.9%` | `-85.8%` |
| Adaptive hard cap (`MAX_WATER_ADAPTIVE_TOTAL_CELLS`) | any | capped | `≤ 32,768` | `≤ 196,608` | — | — | — | `-81.8%` |
| `m=4` Calm water fast path (`wave_amplitude: 0.0`, no wakes) | `192 × 192` | `1 × 1` | `1` | `6` | `18` | `2` | `-100.0%` | `-100.0%` |

¹ The benchmark fixture keeps two active `world.InteractionField` splash impulses (`.Splash` and `.ImpactShock`), so `water_ripples` appends two flat foam-quad rings (`12` vertices) on top of the water plane vertices in all five modes. Modes with `ssr_active == true` (`m=1`, `m=2`, `m=3`) also include `+3` vertices for the fullscreen reflection-copy triangle.

² `Water` pass draws count: `1` water plane draw + `1` splash-ring batch draw (`m=0`, `m=4`), plus `1` fullscreen reflection-copy / half-res downsample draw when `ssr_active == true` (`m=1`, `m=2`, `m=3`).

**Structural.** `water_adaptive_grid_dims` enforces `MAX_WATER_ADAPTIVE_TOTAL_CELLS = 32768` and returns `(1, 1)` whenever `amplitude <= 1e-5 && !has_pulses`.

## Real-Metal Interactive Moving-Camera Benchmarks

**Observed** (40 fresh-process interleaved Latin-square runs from committed [`pkg/draw/metal_tests/water_bench_tests.blood`](../../pkg/draw/metal_tests/water_bench_tests.blood)).

### Methodology & Exclusions

- **Fixture:** Sculpted `161 × 161` terrain lake basin (`cell_size: 0.95 m`, hex-tiled PBR ground layers with wet-band darkening), `192 × 192 m` water plane (`[-96, 96]` XZ), `assets/outdoor/sky_golden_hour.hdr` IBL + rotated directional sun, `ocean_ripple_normal.png`, hero `arch_stone.glb` on a sandbar island, 5 `spire_redrock.glb` pillars, swaying `tree_pine.glb`/`tree_acacia.glb`/`bush_coastal.glb` and shoreline rocks/rubble (instanced), 2 glowing stone cairn `LocalLight3D`s (`intensity: 4.5`), and 4 floating buoys posed each frame via `draw.sample_water_float_pose`.
- **Camera:** Moving perspective fly camera sweeping smoothly across the foreground lake bay (`fov_y_rad: 0.92`, `y: 1.99–2.31 m`, `x: -2.8..+2.4 m`, `z: 10.45–11.35 m`) over `60` warm frames per trial after `10` untimed warmup frames.
- **Configurations (explicitly separating single-flag causal vs. bundled comparisons):**
  - `m=0` **Baseline (defaults OFF):** `wave_amplitude: 0.036`, Gerstner waves + ripple normal map, `water_reflections: false`, `ssr_enabled: false`, `adaptive_grid: false`, `displacing_wakes: false`, `wavelet_strength: 0.0`.
  - `m=1` **SSR Only (single-flag causal control):** Identical to `m=0` **except** `water_reflections: true, ssr_enabled: true` (`ssr_strength: 0.90`, `ssr_max_distance: 75.0`, `ssr_thickness: 0.65`, `ssr_max_steps: 32`, `ssr_edge_fade: 0.06`, `ssr_half_res: false`). Isolates the exact single-flag cost of full-res SSR + its `+1` fullscreen copy draw (`+3` verts).
  - `m=2` **Full Lake (Full-Res SSR, bundled comparison):** `m=1` **plus** `adaptive_grid: true` (`adaptive_density: 0.65`, `adaptive_max_cells: 160`), `displacing_wakes: true` (2 seamless 1.0 s-period continuous emitters + 2 `InteractionField` impulses), and `wavelet_strength: 0.45`.
  - `m=3` **Full Lake (Half-Res SSR, bundled vs. `m=0`; single-flag `ssr_half_res` causal vs. `m=2`):** Identical to `m=2` with `ssr_half_res: true`.
  - `m=4` **Calm Water Fast Path (`1×1`):** `wave_amplitude: 0.0`, `adaptive_grid: true`, `displacing_wakes: false`, `water_reflections: false`, `ssr_enabled: false`.
- **Interleaving:** 40 fresh OS processes (`BLOOD_NO_VERDICT_CACHE=1`), 4 rotated Latin-square rounds per resolution (`0 1 2 3 4`, `1 2 3 4 0`, `2 3 4 0 1`, `3 4 0 1 2`), alternating `1280×720` and `1920×1080` each round (`n = 4 × 60 = 240` timed frames per config per resolution).
- **Measurement:** Wall-clock `std.perf.now_ns()` around `acquire_command_buffer` → `PbrRenderer3D.record_pbr` (rendering to an offscreen `Bgra8UnormSrgb` color target) → `submit_and_acquire_fence` → `wait_for_fence`. `submit_p50` stops immediately after `submit_and_acquire_fence` (before fence wait).
- **Exclusions:** **Zero RGBA/HDR readback** during timed frames; `Gpu.create_device(false)` (Metal API validation disabled for timing); excludes startup asset I/O, PSO prewarm, window swapchain acquire/vsync, and display presentation. `draw.Gpu` exposes no GPU hardware timestamp counters, so timings represent synchronized host+GPU frame completion.
- **Reproduce command** (committed harness at `HEAD` on top of `90ba426a`):

```bash
bash -c '
set -euo pipefail
eval "$(tools/sdl3_pin.sh --env)"
BLOOD=/Users/kevin/.blood/toolchains/v0.0.30/blood
ORDERS=("0 1 2 3 4" "1 2 3 4 0" "2 3 4 0 1" "3 4 0 1 2")
for r in 0 1 2 3; do
  for m in ${ORDERS[$r]}; do
    BLOOD_NO_VERDICT_CACHE=1 MYAKU_WATER_BENCH=1 MYAKU_WATER_BENCH_MODE=$m MYAKU_WATER_BENCH_RES=720 MYAKU_WATER_BENCH_FRAMES=60 \
      "$BLOOD" test --frozen pkg/draw/metal_tests/water_bench_tests.blood --release --show-output --timeout 120
  done
  for m in ${ORDERS[$r]}; do
    BLOOD_NO_VERDICT_CACHE=1 MYAKU_WATER_BENCH=1 MYAKU_WATER_BENCH_MODE=$m MYAKU_WATER_BENCH_RES=1080 MYAKU_WATER_BENCH_FRAMES=60 \
      "$BLOOD" test --frozen pkg/draw/metal_tests/water_bench_tests.blood --release --show-output --timeout 120
  done
done
'
```

### `1280×720` Interactive Moving-Camera Results (`n = 240` per mode, 4 rounds)

| Mode | Mean (ms) | Δ Mean | `p50` (ms)¹ | Δ `p50` | `p95` (ms)¹ | `p99` (ms)¹ | `[min–max]` (ms) | Submit `p50` (ms) | Round Means (ms) | Max Dev from Mean | Draws (`water`) | Water Verts | Total Verts | PSO Hitches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| `m=0` Baseline (defaults OFF) | 3.727 | +0.000 | 3.030 | +0.000 | 6.401 | 6.542 | `[1.552–7.128]` | 0.211 | `[3.060, 3.773, 3.757, 4.317]` | `±0.667` | 105 (2) | 393,228 | 1,546,584 | 0 |
| `m=1` SSR Only (single-flag) | 4.685 | +0.958 | 5.307 | +2.277 | 6.868 | 8.616 | `[1.919–10.613]` | 0.208 | `[3.907, 4.712, 4.812, 5.309]` | `±0.778` | 106 (3) | 393,231 | 1,546,587 | 0 |
| `m=2` Full Lake (Full-Res SSR, bundled) | 5.142 | +1.415 | 6.181 | +3.151 | 7.173 | 9.341 | `[2.122–11.575]` | 0.223 | `[4.237, 5.361, 5.172, 5.798]` | `±0.906` | 106 (3) | 153,615 | 1,306,971 | 0 |
| `m=3` Full Lake (Half-Res SSR, bundled) | 5.045 | +1.318 | 6.243 | +3.213 | 7.636 | 8.829 | `[2.060–11.313]` | 0.219 | `[4.182, 5.510, 5.092, 5.396]` | `±0.863` | 106 (3) | 153,615 | 1,306,971 | 0 |
| `m=4` Calm Water Fast Path (`1×1`) | 3.600 | −0.127 | 2.374 | −0.656 | 6.382 | 8.201 | `[1.487–10.940]` | 0.213 | `[3.102, 3.653, 3.493, 4.154]` | `±0.553` | 105 (2) | 18 | 1,153,374 | 0 |

### `1920×1080` Interactive Moving-Camera Results (`n = 240` per mode, 4 rounds)

| Mode | Mean (ms) | Δ Mean | `p50` (ms)¹ | Δ `p50` | `p95` (ms)¹ | `p99` (ms)¹ | `[min–max]` (ms) | Submit `p50` (ms) | Round Means (ms) | Max Dev from Mean | Draws (`water`) | Water Verts | Total Verts | PSO Hitches |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| `m=0` Baseline (defaults OFF) | 6.727 | +0.000 | 7.407 | +0.000 | 8.390 | 11.963 | `[2.477–12.917]` | 0.221 | `[5.054, 6.586, 7.755, 7.515]` | `±1.674` | 105 (2) | 393,228 | 1,546,584 | 0 |
| `m=1` SSR Only (single-flag) | 9.984 | +3.257 | 9.575 | +2.168 | 13.752 | 14.957 | `[3.434–17.239]` | 0.249 | `[7.093, 11.191, 10.892, 10.762]` | `±2.892` | 106 (3) | 393,231 | 1,546,587 | 0 |
| `m=2` Full Lake (Full-Res SSR, bundled) | 10.972 | +4.245 | 10.736 | +3.329 | 14.159 | 15.758 | `[3.697–18.547]` | 0.248 | `[7.944, 10.040, 11.298, 14.608]` | `±3.635` | 106 (3) | 153,615 | 1,306,971 | 0 |
| `m=3` Full Lake (Half-Res SSR, bundled) | 9.530 | +2.803 | 9.118 | +1.711 | 12.916 | 13.926 | `[3.776–15.299]` | 0.245 | `[7.809, 9.126, 9.834, 11.351]` | `±1.821` | 106 (3) | 153,615 | 1,306,971 | 0 |
| `m=4` Calm Water Fast Path (`1×1`) | 6.365 | −0.362 | 7.162 | −0.245 | 8.433 | 9.635 | `[2.445–13.109]` | 0.208 | `[5.406, 6.090, 5.962, 8.001]` | `±1.636` | 105 (2) | 18 | 1,153,374 | 0 |

¹ `p50`, `p95`, `p99`, and `Submit p50` report the arithmetic mean of the 4 per-round percentiles (`[min–max]` spans all 240 frames).

**Causal.**
- **Single-flag SSR cost (`m=0 → m=1`):** Enabling only `water_reflections: true, ssr_enabled: true` adds exactly **`+1` fullscreen copy draw** (`105 → 106`, `.Water` `2 → 3`) and **`+3` vertices** (`393,228 → 393,231`), with `0` gameplay PSO creations, costing **`+0.958 ms` mean at `720p`** (`+0.847 ms` in quiet Round 0) and **`+3.257 ms` mean at `1080p`** (`+2.039 ms` in quiet Round 0).
- **Bundled Full Lake (`m=0 → m=2`):** Turning on full-res SSR + adaptive grid + displacing wakes + `wavelet_strength: 0.45` cuts water vertices by **`60.9%`** (`393,228 → 153,615`), adds `+1` copy draw (`105 → 106`), keeps gameplay PSO creations at `0`, and adds **`+1.415 ms` mean at `720p`** (`+1.177 ms` in Round 0) and **`+4.245 ms` mean at `1080p`** (`+2.890 ms` in Round 0).
- **Single-flag `ssr_half_res` (`m=2 → m=3`):** Switching only `ssr_half_res` from `false` to `true` saves **`0.097 ms` mean at `720p`** (`0.055 ms` in Round 0) and **`1.442 ms` mean at `1080p`** (`0.135 ms` in Round 0).
- **Calm Water Fast Path (`m=0 → m=4`):** Zeroing `wave_amplitude` with `adaptive_grid: true` and `displacing_wakes: false` selects the `1 × 1` (`6` grid-vertex + `12` splash-ring-vertex = `18` total) fast path, saving **`−0.127 ms` mean at `720p`** and **`−0.362 ms` mean at `1080p`** across the 4 rounds.

> **Contention & spread note:** Rounds 1–3 climbed monotonically relative to Round 0 (e.g., `1080p` `m=0` rose `5.054 → 6.586 → 7.755 → 7.515 ms`; `m=2` rose `7.944 → 10.040 → 11.298 → 14.608 ms`), yielding max round-mean deviations of **`±0.906 ms` at `720p`** and **`±3.635 ms` at `1080p`**. A follow-up single `1080p m=0` probe immediately afterward measured `13.218 ms` mean (`submit_p50 = 0.580 ms` vs. `0.221 ms`), confirming external host GPU/desktop load rose during Rounds 1–3.
>
> **Hypothesis on bimodal `p50`:** Because the camera sweeps between open-bay angles and denser island/arch/tree angles across 60 frames with synchronous fence waits, Apple Silicon GPU clock scaling may contribute to bimodal `p50` vs. `mean` distributions (most visible at `720p`, e.g., `m=0` `p50 = 3.030 ms` vs. `mean = 3.727 ms`, `p95 = 6.401 ms`). This is a **hypothesis** only—no hardware GPU clock telemetry was recorded.

## Real-Metal Showcase Media & Integrity Checks

**Observed.** Recaptured from commit `90ba426a` via `MYAKU_WATER_CAPTURE=/tmp/v0311_cap` in [`pkg/draw/metal_tests/water_bench_tests.blood`](../../pkg/draw/metal_tests/water_bench_tests.blood) with Metal validation enabled (`Gpu.create_device(true)`), `wavelet_strength: 0.45`, `ssr_strength: 0.90`, and `InteractionImpulse` TTL `150` ticks (`2.5 s` at 60 Hz, stepped `3` ticks per `20 fps` GIF frame with two staggered splashes at ticks `0` and `27`).

| Artifact | Dimensions & Timing | Size (bytes) | SHA-256 | Integrity Check |
| --- | --- | ---: | --- | --- |
| [`v0311-lake-compare.png`](../releases/media/v0.3.11/v0311-lake-compare.png) | `1920 × 720` RGBA PNG (two `960 × 720` captures + caption bar) | `1,685,077` | `2e7a065e4e94a56a40665d9be977a03a14dc6358956c2378e22e17015aa11090` | Decodes cleanly via `ffprobe`; visually inspected at high resolution. |
| [`v0311-lake-showcase.gif`](../releases/media/v0.3.11/v0311-lake-showcase.gif) | `640 × 360`, `20 fps`, `60` frames (`3.000 s` loop), palette `256` colors (`stats_mode=full`) + Bayer dither (`bayer_scale=4`) | `6,933,465` | `18455e4cb7ebc70bc5cd5e7c63131a444697cdc6142ce0a35f0405aaa5a13099` | All 60 frames decode cleanly via `ffprobe`/`ffmpeg`; `signalstats YAVG` min `142.8`, max `148.5`, mean `144.9` (zero black frames); 4-frame (`0, 15, 30, 45`) and consecutive wake-progression (`27..32`) contact sheets visually inspected (cyan buoy and red buoy shadow colors preserved). |

**Causal.** Side-by-side comparison at identical camera pose (`phase = 0.0`), `time_s = 1.45`, terrain, buoys, and `InteractionField`: `m=0` (`107` total draws, `2` water draws, `393,228` water vertices, `1,454,706` total vertices) vs. `m=2` (`108` total draws, `3` water draws including `+1` SSR copy draw, `153,615` water vertices including `+3` SSR copy vertices, `1,215,093` total vertices) produced HDR RGB `RMSE = 0.19898486667744647` (`0` unexpected gameplay PSO creates). Crossing-first SSR with `6`-step bisection refinement eliminates the coarse-step reflection bands seen prior to `3b890ac0` and yields continuous upside-down reflections of the stone arch, redrock pillars, pines, lanterns, and all four buoys, though single-ray thickness-rejected hits behind thin occluders (trees/pillars) still fall back to sky/IBL over rippled water without temporal accumulation. The staggered `150`-tick splashes produce smooth, pop-free concentric wake expansion rocking the floating buoys across the 3-second loop. (The compare capture at `phase = 0.0` shows `107/108` draws vs. `105/106` at the final benchmark frame `phase = 59/60` due to camera frustum culling; both show the exact `+1` SSR copy draw and `+3` vertices.)

## Independent Cross-Family Review Summary

- **Round 1 (`5db47094`, `claude-opus-5-6` + `gpt-6.3-astra`):** `REVISE` — surfaced wake linear-clock pop (`InteractionImpulse.initial_ttl_ticks`), coarse-step SSR depth-crossing gaps, vertex `wave_meta.z` crest smearing, `compare --toggle --effects` CLI wiring, Courtyard `ripple_normal_tex` upload, CPU/GPU camera-detail / `base_xz` normal / pulse sanitization parity, `+1` SSR copy draw telemetry, workspace lint findings, and reproducible benchmark harness gaps.
- **Round 2 (`53093ca2`, `gpt-6.3-astra` + `claude-opus-5-6`):** `gpt-6.3-astra` returned **`APPROVE`** (12/12 Round 1 findings resolved, 0 Blocker/Major regressions). `claude-opus-5-6` confirmed all code findings resolved (0 Blockers, 0 runtime regressions) and flagged two non-code items—overstated `"speckle-free"` doc wording and 96-color GIF palette loss on the cyan buoy and red buoy shadow—both resolved in the post-R2 doc + 256-color GIF update above (`18455e4c...`).

## Acceptance Tests & Cross-Backend Verification (Metal + D3D12)

### macOS Metal (`Apple M5 Pro`, `MTL_DEBUG_LAYER=1`, commit `9073a007`)

- **Structural** (`blood check --frozen`): `ok: check`.
- **Structural** (`blood lint --frozen`): `ok: 0 lint findings` across the entire workspace.
- **Observed** (`MTL_DEBUG_LAYER=1 blood test --frozen pkg/draw/metal_tests/outdoor_metal_tests.blood pkg/draw/metal_tests/water_bench_tests.blood`): `29/29` passed (`28/28` outdoor Metal tests—including the 22-pixel continuous distant-pillar flat-water SSR reflection test, `±0.08 m` adaptive depth-write bracket, multi-timestamp/multi-distance CPU-vs-GPU displacement & detail parity at `80 m` and `140 m`, far-field wavelet temporal RMSE bound + control, and exact `+1` SSR copy draw / `+3` verts telemetry—plus `1/1` default fast smoke check in `water_bench_tests.blood` asserting exact draw/vertex counts across all 5 modes and `0` unexpected gameplay PSO creates).
- **Observed** (`blood test --frozen pkg/draw/water_surface_tests.blood pkg/core/render_settings_tests.blood pkg/content/outdoor3d_tests.blood pkg/author/outdoor3d_tests.blood`): `57/57` passed.
- **Observed** (`blood test --frozen pkg/world/living_world_tests.blood`): `4/4` passed.
- **Observed** (`blood test --frozen apps/lab/lab_app_tests.blood pkg/lab/slice6_demo_tests.blood`): `163/163` passed (including `myaku compare --toggle water_reflections` CLI validation, off→on and on→off toggling with `--effects`, non-SSR scene refusal, Courtyard `ripple_normal_tex` upload & render diff, `CourtyardDemo.state_hash` toggle sensitivity, and live Metal `observe.compare_effect_toggle("water_reflections", ...)`).

### Windows 11 D3D12 (`NVIDIA GeForce RTX 3060 Ti`, driver `621.47`, commit `90ba426a`)

- **Structural** (`tools/windows/cook_dxil.ps1 -SelfTest`): `DXC 98/98, dxv 98/98, SDL D3D12 reflection 98/98, storage 25/25 in space0`. Confirmed `SV_Position` in register `0`, `base_xz` matched across stages at `TEXCOORD2`, `water3d.fragment` reflects `num_samplers: 6` (`t0..t5`/`s0..s5` in `space2`), `num_uniform_buffers: 3` (`cb0..cb2` in `space3`), and `num_storage_buffers: 0` (`water3d.fragment` SHA-256 `80926ffef1558b801c43cf96962bf51b93c777ea74cc444d5d88bbe609211fef`, FNV-1a `87e126aa1c6e2d11`; `water3d.vertex` SHA-256 `657dc6098ce6c51c0c050e9885151d66ee17b9a38ae1e4dd50813bf3ac7fb612`, FNV-1a `e79a311a0b2fa73b`).
- **Causal** (`cook_dxil.ps1 -SelfTest`): `3/3` negative controls rejected (corrupt bitcode byte, shifted storage `t0 -> t1`, omitted `SV_Position`).
- **Observed** (`Blood 0.0.30` Windows x86_64): `57/57` unit tests passed, `1/1` staged DXIL manifest+blob test passed, `98/98` live D3D12 shader creations passed, and `6/6` DXIL-adapted live water checks passed on `RTX 3060 Ti` (`136` prewarmed PSOs, `28/0` cache hits/misses, `0` unexpected gameplay pipeline creations).
- **Causal** (live RTX 3060 Ti D3D12): full-res SSR shifted water pixels by `RMSE = 0.028011`, changing `ssr_tint` to `[0, 0, 0]` produced `RMSE = 0.032241` (exercising the sixth sampler `t5`), half-res SSR produced `RMSE = 0.019715`, open-sky fallback RMSE was `0.0` (IBL on and off), and repeating the disabled baseline matched bit-for-bit.

## Honest caveats / Not proven

- **SSR scene-space limits:** Screen-space ray marching only sees the opaque HDR color buffer copied before water runs. It cannot reflect offscreen geometry, back-facing/occluded surfaces, or post-water transparents/particles/VFX, and it turns off automatically for orthographic cameras and outlined styles (`style_lines`).
- **Single-ray SSR without temporal accumulation:** Crossing-first marching with `6`-step binary refinement eliminates the coarse-step depth-crossing gaps and reduces speckle compared to pre-`3b890ac0` marching, but single-ray SSR still lacks temporal accumulation: where thickness-rejected hits behind thin foreground occluders (such as trees or rock pillars) fall back to sky/IBL over rippled water, isolated outlier pixels remain visible in mid-water reflections.
- **Host contention during Round 1 benchmark:** Rounds 1–3 of the 40-trial benchmark experienced rising external host GPU load (round-mean deviation up to `±0.906 ms` at `720p` and `±3.635 ms` at `1080p`), confirmed by a follow-up `1080p` baseline probe hitting `13.218 ms` mean. Quiet Round 0 baselines are cited alongside the full 4-round averages; re-running on an idle machine will tighten the spread.
- **Deferred platforms and hardware:**
  - WebGPU `water3d` WGSL translation is deferred and untested here.
  - Steam Deck (`1280×800`) hardware performance and visual readability are untested.
  - Windows D3D12 hardware verification on `90ba426a` ran without the D3D12 debug layer enabled and without timed 720p/1080p frame-rate curves.
- **No GPU timestamp or clock queries:** `draw.Gpu` has no hardware timestamp or GPU clock query API. All benchmark timings are wall-clock synchronized host record + submit + fence wait (with zero RGBA readback), and the Apple Silicon GPU clock-scaling explanation for bimodal `p50` is an unverified hypothesis.
- **Prototype baseline caveat:** The Sleeping Island v2 `416 × 432` cell count (`179,712`) is cited from [`docs/roadmap.md`](../roadmap.md) (`56.4–57.4 ms` offline 4K capture with readback); it was not re-executed on this branch because it lives outside the engine in local ignored files.
