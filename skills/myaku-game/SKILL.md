---
name: myaku-game
description: Create, edit, debug and verify a Myaku game with the standalone CLI, deterministic sessions, checked scene patches and safe Blood reload.
---

# Working on a Myaku game

Read the game's `AGENTS.md`, `game.json` and the relevant scenario. Use
`myaku --help` to check which commands this build exposes. The session
commands below require the Slice 7 CLI. Keep one failing assertion, one
entity ID and a short tick range in context.

## Start a reproducible session

Create a sibling of the engine checkout. Names start with a lowercase ASCII
letter, then use lowercase letters, digits, underscores or hyphens, up to
64 characters total. A name must not end in `-` or `_`, and must not be a
Windows device name: `con`, `prn`, `aux`, `nul`, `com1` to `com9` or `lpt1`
to `lpt9`. Use `--template 3d` for a 3D game.

```sh
myaku new river-run --template 2d
cd river-run
myaku dev .
myaku step 60
myaku expect 'tick 60'
myaku expect 'exists crate'
myaku expect 'min-count 2'
```

These checks assume a fresh session at tick zero. `step N` advances by N
fixed ticks. Use the seed, step count and expectations in
`scenarios/smoke.json` for repeatable runs. Run subsequent commands from
the same project root. Keep `.myaku/dev-session.json` disposable and out of
git. Serialize writers. A failed step must leave the last checkpoint intact.

Each expectation checks the current snapshot without stepping it.
Quote one rule per invocation. For example, to check a settled 2D crate
at the origin, use the following rules with the game's actual target values.

```sh
myaku expect 'pos-within crate 0 0 0 0.05'
myaku expect 'speed-below crate 0.1'
myaku expect 'no-temporal-defects'
```

Positions use X Y Z and an inclusive radius in metres. Use Z = 0 in 2D.
Speed is strictly below the limit in m/s. `hash N` compares a decimal u64
from a known-good run at the same tick. Missing temporal evidence fails the
check. Keep the expected and observed values when a rule fails.

## Diagnose with the smallest useful query

1. Check identity, scene revision, input tape and tick. Pass the scene
   explicitly to sandbox commands, which have their own defaults.
2. Ask `myaku inspect crate --scene scenes/main.json --tick 60` for state,
   then `myaku why crate --scene scenes/main.json --tick 60` for provenance.
   For 3D, use `inspect-3d` and `explain crate mass` to trace overrides.
3. Use `nav why` for reachability, `temporal` for motion defects, `ui audit`
   for focus and legibility, and `look` or `look compare` for lighting.
   Check which scene or demo each diagnostic actually ran.
4. Only escalate to pixels for a visual question. Use
   `myaku shot .myaku/pose.png` for the session, `capture-2d` or `capture-3d`
   for a specific replay tick, and `record` for timing or camera motion.
   `record SCENARIO --still TICK --out OUT.png` renders one tick of a clip.
   Review the shortest useful interval.

Keep evidence labels intact. Structural describes authored relationships.
Observed reports measured state. Causal needs a demonstrated cause, such
as a controlled replay that changes only the suspect input.

## Edit and verify

Keep authored placement separate from settled simulation state. Preview
the field diff and compare the proposed edit on identical inputs first.

```sh
myaku patch crate '{"mass":2}' --scene scenes/main.json --dry-run
myaku compare --scene-a scenes/main.json --scene-b scenes/main.json --patch-b crate '{"mass":2}' --ticks 60 --changed-only
myaku patch crate '{"mass":2}' --scene scenes/main.json --save
myaku replay --scene scenes/main.json --ticks 60 --verify-checkpoint
```

Use `patch-3d`, `compare-3d` and `replay-3d` for 3D. On a revision conflict,
reload and review the new diff. Repeat the original expectation from the
same starting state and report the changed fields and tick.

## Replace Blood code safely

```sh
myaku dev . --reload-build 'BUILD COMMAND' --reload-candidate ./BIN
```

A reload checks a new binary against the live session. It does not swap
one running program for another. In order, it:

1. Checkpoints the session, which must already exist. `--scene` and `--seed`
   are refused here, because they would start the session over.
2. Runs the build command, then looks for the candidate file. A candidate is
   always a path and is never searched for on `PATH`.
3. Runs the candidate once with `--verify-reload-checkpoint PATH`. It must
   print the JSON that `myaku verify-reload-checkpoint PATH` prints, then exit.
4. Compares schema, scene revision, generation, tick, state hash and the
   hash after one more tick.

When they all match, the session moves to a new generation and the command
exits 0. Every `myaku` you run afterwards is still the program you ran
before. To use the candidate you launch it yourself, as in `./BIN step 60`
when BIN is a `myaku` build. Keep the old binary until the new one has proven
itself.

Otherwise the command exits 1 and the session file keeps its exact bytes.
Read the audit reason, verify the generation stayed unchanged, fix that
failure and start a fresh attempt. Never force a reload or overwrite a
failed restore with an empty world. Plain `myaku dev .` starts the session
over at tick zero.

Blood 0.0.23 requires local path dependencies to share a workspace.
For a direct headless build of the default starter, stage real copies in a
temporary directory. This leaves both checkouts untouched.

```sh
stage=$(mktemp -d)
mkdir -p "$stage/game" "$stage/myaku/pkg"
cp -R package.blood src "$stage/game/"
cp -R ../myaku/pkg/core "$stage/myaku/pkg/"
printf '%s\n' 'Workspace { toolchain: "0.0.23", members: ["game", "myaku/pkg/core"] }' > "$stage/workspace.blood"
(cd "$stage" && blood run game_river_run.main)
```

Use the entry from your own `package.blood`. The headless entry exercises
the pure step. Verify actual scene behavior through the dev session.

## Preserve engine boundaries

- One pure `step(mut world, inputs_for_tick) -> events`. Give typed events
  deterministic occurrence IDs. Audio, rendering and particles consume them.
- Use typed `@derive(std.SoA)` pools, named schedules and allocation-free
  warmed kernels. Keep 2D and 3D spatial code separate.
- Keep one Surface identity for visual material, physics and foley.
  Preserve stable entity IDs and shallow prefab overrides.
- Keep SDL inside `platform/`, and inspector and trace code in the lab.
  Keep gameplay in Blood and declarative placement in JSON.
