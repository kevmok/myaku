# Myaku v0.3.9 verification

Unless a section names another system, the measurements come from development runs on an Apple M5 Pro with macOS 26.6.2, Blood 0.0.28 and SDL 3.4.22. The [creator trial](../creator-trial.md) and [Studio trace instructions](../studio-history.md#export-a-chrome-or-perfetto-trace) give the commands. Release candidates have their own receipts.

## A dodge and a protected revision

Compare the [two unlabelled takes at game speed](v039-heelguard-pair.mp4) or [the same frames side by side](v039-heelguard-pair.png). Both use the on-time input. The stills show ticks 20, 24, 32, 40 and 48, in order. The silent video plays all 64 ticks at 60 Hz. The slower release GIF holds on the important poses.

**Structural.** The [measured trial](v039-heelguard.json) used the source recorded in `9876751d` and a development installation outside the checkout. Both filesets contain the game, SDL, an identical 888,925-byte asset pack, license and notices. Each run started a fresh project. The optional local generator baked a 33-sample motion curve before packaging. The game needs neither the generator nor an inference service.

**Observed.** One complete run took 92.238 seconds including edits, deliberate rejection cases, recovery, capture, packaging and replay. It ran the manual condition first. The evidence index verified 791 file hashes including 640 rendered PNGs. The two final takes differ by 1,514 pixels at the strike. In all four offline graphical replays, the player presented 64 frames, fired one cue, rejected none and reported a mixer peak of 0.35158905. Mixer output does not establish what a listener heard.

A separate run without `--generate` took 47.747 seconds and created no generated take. All 395 file hashes verified. The five delivered files, both player reports, the saved pose measurements and all 320 captured PNGs were byte-identical to the manual condition above.

For each condition, a fresh directory received only `saved/` and `assets.allow`. With network access denied, the installed SDK and cached compiler rebuilt the project and packaged it without rerunning generation. Each rebuilt five-file bundle matched its own original byte for byte. All four standalone headless reports matched with the compiler removed from the search path.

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

### Unlabelled comparison

Two AI reviewers rated the left and right takes before reading the project or learning which was generated. A was hand-keyed and B used the local curve generator. One reviewer sampled every fourth frame, inspected frames 16–51 consecutively and enlarged the heel at landing. The other inspected all 64 frames. Both used the stills too. Neither assessed real-time playback or heard audio.

| Criterion | First reviewer | Second reviewer |
| --- | --- | --- |
| Intent | Tie. Both read as a forward dodge. | Tie. Both keep the sword raised and counterbalance with the other arm. |
| Weight | Tie. Similar landing and little compression afterward. | Slightly B. The lean lasts about two frames longer. |
| Stiffness | Tie. Similar held poses in the air. | Slightly B. The return to guard looks softer. |
| Spacing | Tie. Similar travel and recovery. | Tie. The paths and landing match closely. |
| Hand contacts | Tie. Both grips hold under the crossguard. | Tie. Neither loses the hilt. |
| Camera readability | Tie. Sword and landing stay visible. | Tie. The blade stays in frame. |

Both saw gravel at heel contact. The second reviewer also noted about 16 px of rear-foot slide on both takes. That estimate is a visual observation, separate from the measured blade and hand landmarks above. These ratings describe one pair of clips.

## Hybrid duel

**Observed.** At `cc1411d6`, a development build of Studio ran from a relocated app layout with an empty working directory and Metal validation enabled. The [three 1920 × 1080 audits](v039-hybrid-metal.json) contain eight cuts. The GPU object-ID pass and painted cels differed by at most 2.06 px at the near blade tip and 2.30 px at the far tip. Both tips were measurable at every cut. Silhouette overlap was at least 82.58%. The [guide](../hybrid-handoff.md) describes the controls and an independent run on an M1 Max.

| Take | Cut ticks | Hits | Misses | Contact ID | Final fight hash |
| --- | --- | ---: | ---: | --- | --- |
| Hit | 181, 320 | 1 | 0 | `123600.0` | `2d533952f3a3026e` |
| Miss | 181, 329 | 0 | 1 | None | `fe64bd6181ca786f` |
| Full | 181, 329, 486, 625 | 1 | 1 | `245600.0` | `d2aa6c9f30a6e4b6` |

**Structural.** The rig and sprite use shared landmarks. The largest projected error for the planted foot was 0.0017 px rounded up. The facing agreed at every cut and the scale ratio stayed within 0.000002 of one. These checks measure projection consistency. The separate pixel comparison tests the rendered tips.

**Causal.** Replaying the hit with `--enter 11 --leave 18` moved the cuts to ticks 192 and 323. The final fight hash, 17 dispatched events and single hit ID stayed unchanged. The default hit take also produced the same result in a 520-frame window test, including time held after the last recorded tick. The [installed check](../../tools/ci/verify_hybrid.sh) repeats the cut change and checks a miss.

**Observed.** On Windows 11, a relocated D3D12 development build at `cc1411d6` returned all three hashes above. Its 1280 × 720 full take had a maximum projected error of 1.209 px and a maximum measured blade-tip error of 2.305 px. The lowest silhouette overlap was 82.6%. A separate run saved the contact at tick 309, and a visible window presented the first twelve frames of the hit take. Five pure tests in Blood's grouped runner exited with code 53 on this machine. All seven CLI tests passed with the standalone runner.

**Observed.** The [Linux full take](v039-hybrid-vulkan.json) at 1280 × 720 returned the same hash and contact ID on software Vulkan. The largest projected and rendered errors were 1.209 px and 2.305 px, respectively, and the lowest silhouette overlap was 82.6%. A separate run captured tick 309 and presented four frames under Xvfb.

**Causal.** Releasing both loaded blades at once previously allowed a second strike to hit without a registered answer, leaving Vesper in the duel. The [overlap test](../../pkg/studio/hybrid_tests.blood) now exercises both hand orders with zero to four ticks between releases. Each run has one block, one answering contact and one exit. A separate [playback check](../../apps/lab/commands_hybrid_tests.blood) reaches tick 310 twice with a restart in between. Each pass dispatches 16 events and starts 20 voices. Scrubbing back over the contact produces no repeat.

**Observed.** At `4fc0fa31`, the three default Metal audits matched the original eight measurements exactly. A [late return](v039-hybrid-late.json) with `--enter 11 --leave 600` cut back on tick 368 when the duel ended. The audit now requests each rendering pass directly at the same pose and camera. It rejects identical captures. At 1080p, 3.50% of pixels outside the expanded silhouettes changed at this return, versus 2.21% at the default return. Both blade tips stayed within 2.31 px. The hit hash and ID matched the default take.

**Observed.** At 1280×720 on Linux software Vulkan the same late take cut at ticks 192 and 368 with contact `123600.0` and hash `2d533952f3a3026e`. On return, the captured near and far blade tips differed by 1.25 px and 1.50 px. The silhouettes overlapped by 83.18% and the backdrop changed by 3.58%.

## Installed web export

**Structural.** The [web SDK inventory](../../tools/web_sdk.json) from [461cd259](https://github.com/kevmok/myaku/commit/461cd2597a9b43bd546ebaf2972797c06bcdace7) supplies 33 packages separately from the native SDK. The Mac development payload at `a74d279c` contained 368 Blood files and a `web_sdk/package.lock` for `abi`, `materials`, `math`, `motion` and `noise`. Its lockfile SHA-256 was `0e7b4838fb0f16136f333f040fff1ad448bd6ccd111de34bf6e99472541c566d`.

**Observed.** An external Arcade Aim project declared named dependencies on `world`, `phys2` and `phys3`. The WebAssembly session constructor stepped each physics world once and advanced a 3D particle system. It returned a nonzero handle with no host imports. The separate [Chrome check](../../web/test_export_web_chrome.mjs) reproduced all 240 ticks, including 144 after checkpoint restoration. It measured 1,824 depth-sensitive and 3,900 tint-sensitive WebGPU pixels.

**Causal.** With an empty package cache and network access denied, the [exporter](../web-target.md) refused the build and requested `--fetch`. With that flag and network access, the same CLI fetched the pinned dependencies and produced a verified Web3D bundle. Removing the flag and denying network access again produced all 15 payload files and the manifest byte for byte. The bundle SHA-256 was `55d90d75e9350acbf214f085b8c8c84de0295641cbc21ac6daa1d34de60f4f10`. No project file changed.

**Observed.** On Windows 11 at `65801afb`, PowerShell 5.1 and 7.7.1 staged the same 382 files, including the five-package lock above. The 14 web host tests passed. Two of 11 export tests initially failed because the available LLVM-MinGW compiler lacked the WebAssembly backend. All 11 passed with a WebAssembly-capable Clang 23.1.7 and `wasm-ld` on the test process's search path. The clean export environment omits `BLOOD_CC`. A second Mac without the required tools could verify dependency fetching but could not finish the build.

## Studio CPU capture

**Observed.** Open the [compressed Chrome trace](v039-studio-trace.json.gz) directly in Perfetto. The source recorded in `8b86dd81` ran `scenes/sandbox3d.json` on Metal with validation enabled, immediate presentation, a 960×540 point window and a 1920×1080 drawable. Studio completed 60 warm-up and 126 measured frames with no presentation drops. The ring retained frames 6–185 and skipped none. Perfetto imported 2,160 slices, including 180 frames, with no nonzero error counters.

| Host interval | Median | 95th percentile |
| --- | ---: | ---: |
| Frame | 8.06 ms | 9.11 ms |
| Work | 2.14 ms | 2.37 ms |
| Time waiting for the swapchain or a fence | 5.70 ms | 6.83 ms |

These are host intervals. The trace contains no GPU execution timestamps. Each row has its own distribution. The medians need not sum to the frame median.

## Desktop startup

**Observed.** The v0.3.7 and v0.3.8 Linux release candidates both failed to open Studio with `GpuError.ShaderCreationFailed`. The old path selected Metal stages for a Vulkan device. Both releases retain their original artifacts and carry a warning. An early v0.3.9 build on Windows reproduced the same error on D3D12.

**Observed.** The Linux build from `150cb9f7` used the extracted AppImage layout with the new executable and four additional Studio stages. Ubuntu 24.04 x86-64 ran under emulation on the Mac, with Mesa 25.2.8 software Vulkan and Xvfb. The visible [3D sandbox](v039-vulkan-3d.png) completed 60 warm-up and eight measured frames with zero drops. Perfetto read all 68 frames and 816 slices. The [2D sandbox](v039-vulkan-2d.png), [model turntable](v039-vulkan-model.png) and [VFX floor](v039-vulkan-vfx.png) each exported three frames and a screenshot. This checks functionality under software rendering. It gives no native GPU performance estimate.

**Causal.** Removing the Studio overlay directory from a test copy stopped startup before any trace was written. On this Vulkan stack, a hidden window returned no drawable. A hidden benchmark recorded 60 drops and wrote an incomplete report with an error. The same scene under a visible virtual display completed its benchmark.

**Observed.** On Metal and software Vulkan, Studio opened two external projects outside the checkout with `--external-scenario proof`. Pingpong3D reported three ghost paths on the Mac. Heelguard exposes no position snapshots and opened paused at tick zero. All four sessions recorded three frames with three submissions, zero skips and zero evictions. Every project file had the same SHA-256 before and after opening. When moving Heelguard to Linux, Studio rejected the original Mac SDK pin. We ran `myaku sdk pin` on the Linux copy before checking it for writes.

**Structural.** A fresh `tools/cook_shaders.sh --spirv-cross` run on each side of `4cf00ce0` produced byte-identical outputs for all 98 Metal and 98 Vulkan stages and their indexes. Windows compiles its own DXIL. The [Windows self-test](../../tools/windows/README.md#dxil) checks the raster inputs in addition to validating shader bytes and resource bindings.

### Standalone recordings

**Observed.** With an empty working directory, Studio previously required a local scene even when given an explicit external game. From the game's own directory it could open the project but had no viewport to capture. The recording view in `6fcab53a` now works without a sandbox. A relocated Mac app opened both projects from an empty directory and from each project's own directory. Software Vulkan opened each from an empty directory. All six runs captured three frames with no skips or evictions. File lists and SHA-256 hashes stayed identical within each project.

| Metal capture | Recording at tick 0 |
| --- | --- |
| [Pingpong3D](v039-studio-pingpong3d.png) | Three ghost paths and a model available in Motion across a 240-tick scenario |
| [Heelguard](v039-studio-heelguard.png) | A 64-tick timeline and an explicit notice that there are no entity poses |

**Causal.** A [controlled test](../../apps/lab/studio_v037_tests.blood) opens a V2 factory with no presenter. Opening the project alone starts no build. Attaching a recording changes the offscreen image, toggling ghosts changes the path pixels, and closing the recording restores the initial image. The same custom data fails the ordinary scene loader. Both paths reject malformed JSON.

### Windows D3D12

**Structural.** Both earlier Windows ZIPs contain 98 DXIL stages matching their recorded digests. In each archive, 18 fragment stages with user inputs lack `SV_Position` at register 0. This is a check of the actual packaged input signatures. The rendering reproduction below used a development build.

**Causal.** On a GeForce RTX 3060 Ti, `d8656b47` reached pipeline creation and failed with `0x80070057`. A diagnostic build that also opened all ten style presets kept the executable fixed and changed only the cooked shaders. Reserving register 0 for `SV_Position` in 16 fragment stages restored the viewport. Moving the position input ahead of the UV in the last two stages made all ten presets link. The previous checks had accepted each shader in isolation.

**Structural.** On Windows 11 with NVIDIA driver 621.47 and DXC 1.10.2611.19, `c23bdbb3` passed compilation, validation and reflection for 98 stages and 25 storage layouts. The self-test rejected all three negative controls, including the missing position input. A separate regression test checks that the VFX recipe loader accepts a native Windows path while still requiring the file directly under `prefabs/vfx`.

**Observed.** An unmodified release build of Studio at `c23bdbb3` ran from a relocated kit with a space in its path. Each run used the project data from the same commit, saved a screenshot and exported three CPU frames with zero skips and zero evictions. The VFX run used a visible window. The others ran hidden.

| View | Trace slices | Screenshot |
| --- | ---: | --- |
| 3D scene | 36 | Lit crates, ramp and balls with shadows |
| 2D scene | 24 | Walls, crates, balls and labels |
| Model Workbench | 33 | Textured `hero_explorer` |
| VFX Workbench | 33 | `slash.arc_heavy` on the mannequin at tick 9 |

The 2D scene has no separate Compose, Acquire or Submit spans. Slice counts describe instrumentation coverage only.

## Release review

The first round found five major issues. Both reviewers rechecked the fixes at `df5a2370` and reported no remaining major or blocking findings. Competing releases now yield one answering strike, restarting restores all 20 voice starts and trace exports protect review pins and their handoffs. The project opener compares portable entry paths, and a late return captures both rendering passes at the same pose. The reviewers tested these changes on macOS. They inspected the Windows path fix in code and checked audio dispatch without listening to the device.

## Local release gate

The uncached run began at `50d93872` with `BLOOD_NO_VERDICT_CACHE=1` and Metal validation. It ran 4,953 native release tests. One failed. A Lab test still expected 21 sensory operations and appended them to a catalog that already included them. The motion envelope had brought the count to 22. At `182ee4e5` the test checks that the default catalog registers each path exactly once. The package test checks the exact set and definitions. All seven tests in the affected files passed on the uncached rerun. Only tests and comments changed. The remaining gates continued from that revision.

**Structural.** Check and lint passed. The registry verified 80 package targets in four shards and 27 headless app targets. The determinism audit found no forbidden math imports. The shipping audit reported zero findings and player isolation passed. Both Mac archives contained all 368 web SDK sources and the same lockfile.

**Observed.** Seven VM fuzz tests, 42 web target tests, 15 JavaScript player tests and all five browser checks passed. Seven starter kits matched 42 scenarios and 21 codec checks. The installed full hybrid take matched the four recorded 1080p cuts exactly. All 18 automated creator reports passed and their 212 artifacts matched their digests. The manual and generated Heelguard runs took 97.366 seconds together. All 791 file hashes verified and all 640 PNGs matched the development trial byte for byte. Both games rebuilt offline and reproduced all four replay reports. Perfetto imported 2,160 slices from the last 180 frames with zero error counters. Separate-account execution, independent window capture and OS audio loopback remain outside the automated creator gate.

**Causal.** All nine shipping controls detected their injected fault and recovered. The starter kit check caught the changed state at tick 10. The five-fixture replay matrix had digest `1713912309513124162` and flagged the changed combat input at tick 42.

## Simulation and shipping boundaries

**Structural.** The [verification package](../verify-invariants.md) uses test-only dependencies. Five bounded searches visit 36,580 histories including five roots. The seeded property tests run 640 trials with 28,672 operations. The verification package, trace exporter, capture tool and procedural generator stay outside the installed game SDK.

**Causal.** Each suite must catch its corresponding planted defect. The checks cover bounded histories in one model per domain. They do not prove all possible game histories.

### Untouched 2D project

Both installations built `tests/creator/arcade_aim2d` from `b9f16848` for macOS arm64. The v0.3.8 bundle and v0.3.9 development SDK each pinned a fresh copy and packaged it with the fixture's `assets.allow`. The two bundles have the same five filenames and lengths, dependency lists, package lock, seven assets, 81 shaders, asset pack bytes and headless report. The replay hash was `1418091351257077657`. Engine version and build identity differ in the executables.

| Measurement | v0.3.8 | v0.3.9 development |
| --- | ---: | ---: |
| Game executable, bytes | 3,270,361 | 3,270,361 |
| Before the Mach-O signature, bytes | 3,244,864 | 3,244,864 |
| Asset pack, bytes | 896,349 | 896,349 |
| Median launch through one presented frame and exit | 0.43 s | 0.43 s |
| Median maximum resident set | 97.05 MiB | 96.94 MiB |
| Median peak footprint | 197.00 MiB | 196.94 MiB |

The [raw samples](v039-2d.tsv) alternate the launch order. Pair 0 warmed each build, then nine pairs contributed to the medians. Each process ran from the same empty directory under `/usr/bin/time -l` with an empty search path, network access denied and `--strict-pak --frames 1`. Wall time includes sandbox startup and teardown. The memory differences are too small to support a speed or memory improvement claim.
