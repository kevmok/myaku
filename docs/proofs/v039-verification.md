# Myaku v0.3.9 verification

The measurements below come from development runs on an Apple M5 Pro with macOS 26.6.2, Blood 0.0.28 and SDL 3.4.22. The [creator trial](../creator-trial.md) and [Studio trace instructions](../studio-history.md#export-a-chrome-or-perfetto-trace) give the commands. Release candidates have their own receipts.

## A dodge and a protected revision

Compare the [two unlabelled takes at game speed](v039-heelguard-pair.mp4) or [the same frames side by side](v039-heelguard-pair.png). Both use the on-time input. The stills show ticks 20, 24, 32, 40 and 48, in order. The silent video plays all 64 ticks at 60 Hz. The slower release GIF holds on the important poses.

**Structural.** The [measured trial](v039-heelguard.json) used the source recorded in `9876751d` and a development installation outside the checkout. Both filesets contain the game, SDL, an identical 888,925-byte asset pack, license and notices. Each run started a fresh project. The optional local generator baked a 33-sample motion curve before packaging. The game needs neither the generator nor an inference service.

**Observed.** One complete run took 92.238 seconds including edits, deliberate rejection cases, recovery, capture, packaging and replay. It ran the manual condition first. The evidence index verified 791 file hashes including 640 rendered PNGs. The two final takes differ by 1,514 pixels at the strike. In all four offline graphical replays, the player presented 64 frames, fired one cue, rejected none and reported a mixer peak of 0.35158905. Mixer output does not establish what a listener heard.

A separate run without `--generate` took 47.747 seconds and created no generated take. All 395 file hashes verified. The five delivered files, both player reports, the saved pose measurements and all 320 captured PNGs were byte-identical to the manual condition above.

| Camera-space measurement in pixels | Initial | Manual | Generated |
| --- | ---: | ---: | ---: |
| Minimum blade rise | 89.8 | 84.6 | 84.2 |
| Minimum weapon-tip clearance | 55.08 | 64.44 | 65.34 |
| Maximum left-hand reach | 51.48 | 71.76 | 73.32 |
| Anticipation | 0 | 6.5 | 6.5 |
| Largest shoulder step | 11.30 | 18.45 | 21.05 |

**Causal.** With seed 8731, changing only the press from tick 16 to 24 changes the tick-24 strike from an evade to a hit. Moving only the gravel eight ticks earlier preserves every pose, cue and gameplay hash. Of 256 before/after frame comparisons, 64 changed. All changed pixels lie near the heel during ticks 40–55 for the on-time input or 48–63 for the late input. Each interval covers both the old and the corrected eight-tick burst.

| First failed step during development | Elapsed | Correction |
| --- | ---: | --- |
| Initial manual capture could not read tick 8 | 4.169 s | Capture all 64 frames in the proof tool. Cross-check every eighth against the installed CLI. |
| Initial manual replay lacked the expected action-map identity | 3.786 s | Bind the recorded v2 tape to the project's action map before verification. |

The two timed failures and the successful run total 100.193 seconds. An earlier sampling-only run took 67.150 seconds and could not establish full-frame coverage. These timings exclude fixture development, a compiler refusal while correcting error handling, compilation of the harness and manual investigation. The exercise covers one external project and a deterministic generator. It gives no productivity estimate or independent artist rating. The [larger pilot](../studio-authoring-research.md#trial-protocol) remains separate.

## Studio CPU capture

**Observed.** Open the [compressed Chrome trace](v039-studio-trace.json.gz) directly in Perfetto. The source recorded in `8b86dd81` ran `scenes/sandbox3d.json` on Metal with validation enabled, immediate presentation, a 960×540 point window and a 1920×1080 drawable. Studio completed 60 warm-up and 126 measured frames with no presentation drops. The ring retained frames 6–185 and skipped none. Perfetto imported 2,160 slices, including 180 frames, with no nonzero error counters.

| Host interval | Median | 95th percentile |
| --- | ---: | ---: |
| Frame | 8.06 ms | 9.11 ms |
| Work | 2.14 ms | 2.37 ms |
| Time waiting for the swapchain or a fence | 5.70 ms | 6.83 ms |

These are host intervals. The trace contains no GPU execution timestamps. Each row has its own distribution. The medians need not sum to the frame median.

## Desktop startup

**Observed.** The v0.3.7 and v0.3.8 Linux release candidates both failed to open Studio with `GpuError.ShaderCreationFailed`. The old path selected Metal stages for a Vulkan device. Both drafts retain their original artifacts and carry a warning. An early v0.3.9 build on Windows reproduced the same error on D3D12.

**Observed.** The Linux build from `150cb9f7` used the extracted AppImage layout with the new executable and four additional Studio stages. Ubuntu 24.04 x86-64 ran under emulation on the Mac, with Mesa 25.2.8 software Vulkan and Xvfb. The visible 3D sandbox completed 60 warm-up and eight measured frames with zero drops. Perfetto read all 68 frames and 816 slices. The 2D sandbox, model turntable and VFX floor each exported three frames and a screenshot. This checks functionality under software rendering. It gives no native GPU performance estimate.

**Causal.** Removing the Studio overlay directory from a test copy stopped startup before any trace was written. On this Vulkan stack, a hidden window returned no drawable. A hidden benchmark recorded 60 drops and wrote an incomplete report with an error. The same scene under a visible virtual display completed its benchmark.

**Structural.** A fresh `tools/cook_shaders.sh --spirv-cross` run on each side of `4cf00ce0` produced byte-identical outputs for all 98 Metal and 98 Vulkan stages and their indexes. Windows compiles its own DXIL. The [Windows self-test](../../tools/windows/README.md#dxil) checks the raster inputs in addition to validating shader bytes and resource bindings.

## Simulation and shipping boundaries

**Structural.** The [verification package](../verify-invariants.md) uses test-only dependencies. Five bounded searches visit 36,580 histories including five roots. The seeded property tests run 640 trials with 28,672 operations. The verification package, trace exporter, capture tool and procedural generator stay outside the installed game SDK.

**Causal.** Each suite must catch its corresponding planted defect. The checks cover bounded histories in one model per domain. They do not prove all possible game histories.
