# Studio history, trajectory preview and CPU timings

Build from the repository root with Blood 0.0.28 and the pinned SDL library.

```sh
mkdir -p .myaku/bin
eval "$(tools/sdl3_pin.sh --env)"
blood build --release apps/studio -o .myaku/bin/myaku-studio
.myaku/bin/myaku-studio --scene scenes/sandbox3d.json
```

### Windows and Linux

The installed Windows Studio reads the DXIL main and overlay indexes from `sdk/shaders/cooked` next to the installation's `bin` directory. The Linux AppImage reads the SPIR-V main index from its SDK and the four overlay stages from `usr/share/myaku/studio`. Keep each installation together when moving it. A project's working directory is never used for these shader lookups.

For a standalone development build, place the cooked files under `shaders/cooked` beside the executable. On Windows, use [cook_dxil.ps1](../tools/windows/README.md#dxil) with that output directory. On Linux, use the checked-in SPIR-V manifests and stages. Studio checks the stage IDs, layouts, formats and bytes before linking the pipelines. macOS uses its embedded Metal stages.

## A short tour

Use a 1280 × 720 window for the full controls. This tour uses the 3D physics sandbox.

1. Press **Space** to pause. Drag **Tick** to 20. Click **Pin in**, drag to 55 and click **Pin out**. **Play** repeats ticks 20 through 54. **Step +1** uses the same loop. Click **Clear 20–55** to remove it. Before setting the end, click **Unpin** at or before the start to cancel.
2. Select **ball_steel_1** and click **Ghost**. Studio pauses and projects the next 90 input steps. Drag **Lift m/s** to change the trial's initial vertical velocity by −12 to +12 m/s. The dashed slate path uses recorded input alone. The cyan path adds the lift, with translucent collider poses every 15 steps and amber marks at impacts. **Trial +1t** means the first position difference occurs one input step after the anchor. At zero lift the paths coincide. Drag **Tick** with the preview open to move its starting point.
3. Click **Ghost** again or resume playback to dismiss the trial. The slider never commits an edit. With no selection, Ghost chooses the first dynamic body. Use the hierarchy to change it. Preview marks stay hidden during a gizmo drag or a before/after comparison.
4. Click **CPU** to inspect the most recent completed frame. Click any occupied sparkline column to freeze that frame or use **Freeze**. **Live** follows new frames again. Capture continues while frozen. The profiler works in both Scene and Model Workbench.

The pin and ghost buttons appear at 760 points wide. The CPU button appears at 640 points wide and its chart needs 440 points of height. The trajectory strip needs 300 points of height. At narrow widths the panel shortens its labels.

## Compare two jumps

Run `myaku new shrine --template platformer2d` and open Studio from
inside `shrine`. Leave **Tape** on. Scrub to tick 48 and click **Ghost**.
The next jump begins at tick 51. The dashed path follows the original
12-tick press. **Jump hold (ticks)** defaults to zero, so the trial skips
that jump. Drag it to 12 to line up the trajectories, then return it to
zero to see the fall. Each preview runs up to 90 ticks on private copies.

Choose **Try jump** and play to tick 126. Rewind to 48 and choose
**Reset trial** to replay the original. Set **Pin in** at 48 and **Pin out**
at 144 to repeat the landing. The trial changes neither the scene revision
nor `scenarios/play.json`. Edit the recording itself to keep a different
button sequence. [The starter guide](playable-kits.md) covers its format.

## What is recorded

In a physics sandbox the scrubber starts with at least 240 ticks and grows
with playback. Dragging backward keeps the previous end. Keys and deltas use
simulation ticks relative to the start of one recording. An input step
counter travels with each checkpoint because pause can consume input without
advancing physics. The table below describes physics history. Generated game
previews instead seek through a finite input recording with their own game
checkpoints, including inventory, enemies and progression.

| History at 60 Hz | Interval | Longest ordinary replay |
| --- | ---: | ---: |
| Most recent 2 seconds | 4 ticks | 3 ticks |
| Most recent 30 seconds | 30 ticks | 29 ticks |
| Most recent 10 minutes | 300 ticks | 299 ticks |

The ring reserves 31 fine slots, 61 medium slots and 121 keys. The extra slot at each tier covers the left edge. Slots that coincide use the coarser tier. A lookup probes all three and checks the stored tick, including after wraparound. A forward drag can use a checkpoint retained from before a rewind.

The physics resume accessors store 20 2D or 36 3D body columns as exact 32-bit words in dense column order. Each delta references its own 300-tick key. A bit mask selects changed 64-byte blocks, followed by XOR words in increasing block order. The final partial block has no padding. Reconstructing a pose requires at most one delta. Joint generations, free-list order, warm contact manifolds and the deterministic random stream travel separately in typed storage. Each restore checks the format version, length and layout fingerprint before mutating the solver. These are trusted in-process snapshots of complete ticks.

Lab saves the tape cursor, selection, grab and drag state, camera, pending input and event totals. Restore clears transient cues and observation history. Silent replay uses the same input handlers, scheduled strikes and solver as ordinary play. It skips presentation and write-journal formatting. A seek creates no feed entry. An authored edit invalidates the ring and pinned pose, preserves the input cursor, and saves the exact edited state. Before the edit, Studio can replay the new authored scene from its start. Crossing the edit resumes the saved in-flight state. A recorded reset starts a new physical timeline. Feed reverts recover the corresponding input tape. Transaction snapshots omit derived arenas.

A loop keeps one independent checkpoint, including its exact input step. When a late edit invalidates that checkpoint, playback rebuilds the prefix in chunks of at most 600 input steps and repins the start. The same per-call limit applies to a scrub outside the retained range, across long holds or into unrecorded time. Studio reports the tick it actually reached.

Ghost projections run on a scratch world. They reuse the unmodified baseline while the anchor, input cursor, revision, entity and world hash stay fixed. A layout change inside a recorded tape requires a fresh fork. The two sandbox adapters operate in metres per second. A separate lab adapter for the platformer uses its native pixels per tick and built-in tape. The platformer and 2D sandbox adapters are exercised headlessly.

## Reading the CPU chart

The 16,384-entry ring records 16-byte enter and exit events on the Studio main thread. The writer uses monotonic nanosecond timestamps and a fixed stack. Malformed, overwritten or incomplete spans never become bars. The 180 most recent frames run from oldest on the left to newest on the right.

The sparkline shows elapsed time from frame start through finish, less observed display and fence waits. Guides mark the 240, 120 and 60 Hz budgets at 4.17, 8.33 and 16.67 ms. Bars cap at 33.33 ms with a light overflow tip so that one long startup frame cannot flatten the rest. Peak and selected-frame readings retain the original measurements. The flamegraph uses the whole frame interval, including waits. The lower row shows nested spans. Very short labels are elided. Frame pacing after finish falls outside this interval.

These are observed host wall times. A swapchain acquire or fence measures how long the host waited. GPU execution timing is unavailable. No GPU duration is inferred from submission or those waits. Only recording is allocation-free after initialization. Building visible labels and retaining a frozen display copy are separate UI work.

## Export a Chrome or Perfetto trace

From the repository root, capture 180 frames. At 60 Hz that covers three seconds.

```sh
myaku studio scenes/sandbox3d.json --auto-exit-frames 180 --trace-out cpu.json
```

Open `cpu.json` in [Perfetto](https://ui.perfetto.dev/) or a Chrome trace
viewer. Pick **Frame**, then expand **Engine** or **Render** to inspect the
nested CPU work. **Acquire** and **Wait** measure the host's wait time.
Frame arguments give the absolute frame number, `work_ns` and `wait_ns`.
The trace contains observed host intervals only. GPU execution time remains unknown.
The 2D presenter records the whole `Render` interval together. It has no
separate measurement for acquiring and submitting a frame. A zero `wait_ns`
there means no wait was separately timed.

For an interactive run, omit `--auto-exit-frames`. Studio writes the trace once
on exit, even with the CPU panel closed or frozen. The trace uses the most recent
180 completed frame records and the 16,384-event ring. In `otherData`,
`recorded_frames` counts all finished frames, `evicted_frames` counts those
outside the history, and `skipped_frames` counts unusable records within it.

Give the trace its own file. Studio refuses paths that would replace a benchmark, screenshot, token file, review pin bundle or the bundle's `.handoff.json` companion.
Incomplete or overwritten intervals are omitted. Timestamps start at the first
exported frame. The Chrome JSON fields `ts` and `dur` are in microseconds.

Use a distinct filename for each output. You can write a benchmark with
`--bench-out bench.json` in the same run. The trace flag alone leaves the
camera and playback under your control.

On Linux, run a presentation benchmark under `xvfb-run -a` without `--hidden`
when you have no desktop. Some Vulkan drivers never present to a hidden
window. If none of the first 60 attempts presents a frame, Studio writes
the incomplete benchmark and trace and exits with a diagnostic. Supplying
`--auto-exit-frames` sets your own limit. CPU traces count completed iterations,
including attempts dropped by the display. Check the benchmark's
`completed_target` and `dropped_frames` before interpreting display timings.

## Reproduce the checks

Run these from the repository root. The window tests use the native Studio platform and GPU.

```sh
blood test pkg/lab/resume_tests.blood pkg/lab/checkpoint_ring_tests.blood pkg/lab/trajectory_tests.blood pkg/observe/prof_ring_tests.blood pkg/studio/playback_tests.blood
blood test pkg/myaku_mcp/studio_history_tests.blood pkg/myaku_mcp/studio_ops_tests.blood
blood test apps/lab/studio_history_tests.blood apps/studio/history_tests.blood
blood test pkg/observe/prof_trace_tests.blood apps/lab/studio_trace_tests.blood
blood test apps/studio/desk_live_tests.blood -k 'a Studio window'
```

The full timing runs use release optimization, five or six warm-up samples, then 100 measured samples. Run the two commands separately. Without the environment flag the tests run a shorter workload, still checking 10,000 successive state hashes against ordinary dispatch.

```sh
MYAKU_HISTORY_BENCH=1 blood test pkg/lab/studio_history_bench_tests.blood --release --show-output --timeout 120
MYAKU_HISTORY_BENCH=1 blood test pkg/myaku_mcp/studio_history_tests.blood --release --show-output --timeout 120
```

## Measurements

Apple M5 Pro, arm64, macOS 26.6.2, Blood 0.0.25. Both 3D fixtures ran 36,000 ticks at 60 Hz. Capacity includes unused delta reserves, three tiers of headers, joint and contact sidecars, and scratch. Setup counts requested heap bytes during construction plus the ring object. Encoded delta size includes masks and just the occupied XOR payload. The 12 MB target concerns the checkpoint arena. These figures exclude the live world, input tape, optional branch and loop copies, diagnostic snapshots, UI, and allocator bookkeeping.

| Scene | Reserved bytes | Setup bytes | Encoded deltas |
| --- | ---: | ---: | ---: |
| Sandbox3D, 12 bodies with contacts | 1,892,008 | 2,020,400 | 59,616 |
| 256 moving spheres on separate lanes | 9,448,904 | 9,577,296 | 760,288 |

The 256 spheres translate and rotate without colliding. The simulation and history writer allocated zero times across 35,968 steps after 32 warm-up ticks. The contact sandbox also checks a warmed 900-step interval across three key boundaries. The tests use Blood heap counters and zero-allocation budgets. A larger scene or a denser contact pile can grow the solver sidecars. The result does not impose a universal memory cap. The full authoring session also maintains its normal journals and diagnostic snapshots.

The table reports milliseconds from a release run. Each seek includes restore and the indicated number of replay steps. The lab test compares all 10,000 hashes from a nonempty tape against the normal schedule, then verifies the hash at the end of each timed replay. The session test records a separate 4,500-step input tape and proves each replay count by trying one fewer step first. It includes locking and engine bookkeeping. Neither test includes rendering.

| Operation | Median ms | p95 ms | Maximum ms |
| --- | ---: | ---: | ---: |
| Lab, 3 steps | 0.028 | 0.028 | 0.029 |
| Lab, 29 steps | 0.227 | 0.229 | 0.239 |
| Lab, 299 steps | 2.301 | 2.312 | 2.345 |
| Studio session, 3 steps | 0.054 | 0.056 | 0.096 |
| Studio session, 29 steps | 0.344 | 0.429 | 0.768 |
| Studio session, 299 steps | 5.101 | 5.695 | 7.096 |
| Studio session, 90-step 3D trial | 1.196 | 1.616 | 1.835 |
| Sandbox2D, 90-step trial | 0.770 | 0.983 | 1.116 |
| Sandbox3D, 90-step trial | 0.506 | 0.620 | 0.662 |
| Platformer2D, 90-step trial | 0.041 | 0.046 | 0.049 |

The first baseline plus trial took 1.338 ms in Sandbox2D and 1.307 ms in Sandbox3D. Timed trials vary lift on every call. The measured hot seeks were below 0.5 ms, medium seeks below the 2–6 ms estimate and cold seeks within 299 steps. The 90-step trials met the 4 ms target in this run. Wall times depend on the scene and system load. During concurrent builds, individual trials exceeded 4 ms. Rollouts are synchronous and can miss the frame deadline under load.
