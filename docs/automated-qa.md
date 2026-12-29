# Automated playtests and frame comparisons

Run these commands with the lab CLI. The QA runner drives the same 60 Hz
`kits.PlatformerWorld2D.step` controller as the playable shrine. It needs no
window, GPU or audio device. The test harness and fault hooks live in the lab.
The CLI currently accepts only `PlatformerScene2D` levels. The default is the
built-in `platformer2d` scene. Use `--scene scenes/platformer2d.json` to test
a file, including any local edits.

## Start with a clean control

```sh
myaku qa soak --ticks 3600 --seed 1868 --out-dir /tmp/shrine-soak
myaku qa fuzz --seed 42 --runs 12 --ticks 360 --out-dir /tmp/shrine-control
```

Use `--json` with any QA command to get a machine-readable result. Soak, fuzz
and replay exit 1 on a failing check. A warning alone leaves the exit status at
0. A failing campaign stops on its first violation and still writes the
requested artifacts. Use a fresh output directory for each campaign.

### Soak and midpoint restore

`qa soak` follows the level's authored inputs and fills the remaining time
with seeded runs, pauses, jumps and dashes. The defaults are the level's seed
and 3,600 ticks. The limit is 1,000,000 ticks. For one simulated hour, run

```sh
myaku qa soak --scene platformer2d --ticks 216000 --seed 42 --check-every 60 \
  --out-dir /tmp/shrine-hour
```

At the halfway point the runner clones the world and the detector state. The
D3 check compares the kit's full `state_hash()` at restore and on every
remaining tick, including a split in the middle of a held button. It also
checks that the twin reports the same violation. The report gives both final
hashes, the split tick and the number of ticks actually compared. An early
failure can leave the checkpoint untested.

The runner renders the first 120 ticks (or the whole run if shorter) through
`platformer_audio` and checks for finite, non-silent, unclipped stereo PCM.
At that sample it also builds a 1280×720 `gameui` HUD with the current tick
and gem count and runs `observe.audit_ui`. These are two bounded samples.
Use `--no-audio-qa` or `--no-ui-audit` to skip them. Fuzz campaigns skip both.

### How fuzzing chooses inputs

`qa fuzz` defaults to seed 42, 24 runs and 600 ticks per run. A campaign can
request up to 10,000 runs, 60,000 ticks per run and 10 million ticks in total.
The first run starts with up to 240 authored ticks, at most half its budget.
Generated segments hold movement, jump and dash combinations for 4–90 ticks,
clipped at the run limit. The first tick of each segment is a button edge.

The fuzzer scores new states across the campaign in four independent sets.

| Channel | Observation |
| --- | --- |
| Position | World cell containing the hero's feet, 16 px by default |
| Motion and contacts | Speed bucket, facing, grounded state, wall side and slide |
| Event sequence | Rolling triples from counter changes and timestamps, including simultaneous events in stable order |
| Gameplay state | Pose, ground contact, active dash, gems collected, wisp and gate state |

New position, distance, speed and collection records also earn points.
Each completed run can retain its highest-scoring novel segment boundary
with the input prefix, world and detector state. Up to 64 checkpoints are
kept. When possible, 60% of subsequent starts are selected from that corpus
and get a new suffix. The reported tick and dwell totals count only executed
ticks. Saved tapes always include the prefix needed to replay from spawn.

For a longer search with no injection, run

```sh
myaku qa fuzz --scene platformer2d --seed 42 --runs 24 --ticks 600 \
  --minimize --out-dir /tmp/shrine-search
```

Run 5 exposed two overlaps. At tick 155 the platform moved into the airborne
hero. Once the controller swept that movement, tick 401 exposed a respawn on
a ledge the platform had since reached. The controller now pushes or stops
at contact and keeps respawn anchors clear of the platform's travel.

Both tapes replay cleanly. With the original moving platform enabled, all
24 runs passed. The 216,000-tick soak compared all 108,000 restored ticks
without a mismatch. The native regression cases are in
[the kit tests](../pkg/kits/moving_platform_tests.blood).

## Reproduce and shrink a failure

This planted out-of-bounds check exercises the full path from input generation
to a replay with the injection disabled.

```sh
# Expected exit 1. Keep both the discovery and the verified reduction.
myaku qa fuzz --seed 42 --runs 16 --ticks 480 --fault oob --minimize \
  --out-dir /tmp/shrine-oob

# The standalone minimizer also works on a tape from a soak.
myaku qa shrink /tmp/shrine-oob/failing_tape.json --max-probes 256 \
  --save-tape /tmp/shrine-min.json

# The original fault should reproduce with exit 1. The control should exit 0.
myaku qa replay /tmp/shrine-min.json --verify-checkpoint
myaku qa replay /tmp/shrine-min.json --verify-checkpoint --fault none
```

On the seeded fixture, the fault triggered at tick 338 after 20 input
segments. The reduced case used 3 segments and failed on tick 36 with the
same `out-of-bounds/right` signature. Both verification runs agreed. The
same 36 ticks passed with injection disabled.

A version 1 `QaTape` embeds the level, seed, settings including any planted
fault, ordered held inputs and expected first failure. It accepts up to 65,536
segments and 1,000,000 ticks. The scene ID is a label, so replay works even
if the original file moves. Use `--scene PATH` on replay or shrink to replace
the level explicitly. The lab format is separate from the player input tapes.

`qa shrink` uses Zeller's `ddmin` over ordered segments. It tries partitions
and their complements at increasing granularity, then tries shorter holds
on the final segment. A candidate must produce the same **first** failure
kind and subject, including the specific bound, solid or pool. Each probe
starts at spawn. The probe budget defaults to 256 and accepts 1–4,096.
Budget exhaustion produces a warning. Reduction can leave the input unchanged
and does not guarantee a globally shortest tape.

Two independent replays outside the search budget must agree on the target,
tick, digest of all per-tick state hashes and final hash. Only then does
`qa shrink` exit 0 and write `--save-tape`. Its JSON includes the verified tape on success.
`qa replay` also runs twice. Add `--verify-checkpoint` to check D3. A recorded
checkpoint failure enables this check automatically. If a fix
removes the saved failure, the reproduction check warns and the clean game
can pass.

## Detectors and evidence

| Check | Default trigger |
| --- | --- |
| `nan-transform` | Non-finite velocity, animation, spring, scarf, lantern or spark state |
| `out-of-bounds` | Hero overlaps a static solid or moving platform, crosses either horizontal boundary or fails to respawn below the lake. Jumps above the viewport are legal. |
| `tunneling` | More than 16 px of movement in one tick without a fall and respawn |
| `physics-explosion` | Speed above 1,000 px/s |
| `pool-leak` | More than 420 sparks, 24 ghosts or 512 total entries, or an unexpected scarf, lantern, gem or spring pool size |
| `hard-stuck` | 180 ticks of horizontal input within 2 px of the starting position, excluding passive grounded pushes into a wall |
| `oscillation-trap` | 300 ticks in at most three cells without progress, with at least two direction reversals, a jump and a dash. Reversing once to leave a wall is an escape attempt. |
| `logical-softlock` | 3,600 ticks without a new cell, gem, wisp or gate transition before reaching the gate |
| `determinism-mismatch` | The restored checkpoint or a subsequent step diverges |

`--check-every K` on soak samples speed and pool limits every K ticks and on
the last tick. Other physics and progress checks still run every tick. Use
`--max-entities N` to change the combined pool limit and `--cell-size F` for
1–256 px cells. Set `--stuck-ticks`, `--osc-ticks` or `--softlock-ticks` to
zero to disable that detector.

Measurements are **Observed**. No progress alone is a warning. An
`UnreachableComponent` finding from `myaku_nav.Grid2D` escalates a static
enclosure to an **Observed** structural-reachability failure (not **Causal**,
because static grid disconnection is not a paired counterfactual replay). The
grid omits jump arcs and moving platforms, so its result is limited to that
geometry.

The optional `--fault` switch on soak, fuzz and replay accepts `none`, `nan`,
`oob`, `tunnel`, `stuck`, `pool-leak` and `softlock`. The last option adds a
solid enclosure to the simulated level. Soak and replay also accept `drift`
to perturb the restored checkpoint. Shrinking retains the recorded settings.

## Artifacts and hotspots

- `--out-dir DIR` writes `soak_report.json` or `fuzz_report.json`, plus
  `telemetry.json` and `heatmap.png`. Failures also save `failing_tape.json`.
  A verified inline reduction adds `shrunk_tape.json`.
- `--save-tape PATH` on soak or fuzz saves the verified reduction if available,
  otherwise the failing inputs or the last clean run.
- `--telemetry-json PATH` writes up to 16 hotspots for each of dwell, deaths,
  stuck findings and anomalies. The inline report includes up to 10 per list.
  Ties follow row and column order. Each entry includes the cell center and
  all counters. Deaths use the position before respawn.
- `--heatmap PATH.png` maps log-scaled dwell to Magma. A visit counts entry
  into a cell, while dwell counts simulated ticks. Off-grid samples clamp to
  the edge. The library also provides separate XZ telemetry grids by floor
  for 3D callers.

## Compare frames with LDR-FLIP

```sh
myaku look compare ref.png test.png
myaku look compare ref.png test.png --flip --heatmap /tmp/flip.png
myaku look compare ref.png test.png --flip --profile cross-backend --ppd 67.02
```

The file form runs headlessly on equal-size RGB or RGBA PNGs. The character
stage form with `--ticks-a` and `--ticks-b` still needs a GPU to capture frames.
An optional `--lut` grades side B before both comparisons. The default CLI
keeps the existing luminance, clipping and RGB error report. `--flip` adds
the CPU sRGB LDR-FLIP checks below, all labeled **Observed**. Both sets of
checks must pass. A requested heatmap is written even when the frames fail
comparison. It cannot overwrite either input.

| Check | Same backend (default) | Cross backend |
| --- | ---: | ---: |
| `flip.mean` | 0.002 | 0.015 |
| `flip.p95` | 0.010 | 0.040 |
| `flip.p99` | 0.030 | 0.100 |
| `flip.max` (warning only) | 0.150 | 0.300 |
| `flip.visible_area` (pixels with error ≥ 0.25) | 0.000% | 0.050% |

`--ppd` sets pixels per degree (default 67.0206, range 4–512). On look
comparisons, `--heatmap`, `--profile` and `--ppd` all require `--flip`.
