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
64 characters total. Use `--template 3d` for a 3D game.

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

The host checkpoints at a tick boundary, builds a separate candidate,
boots it in isolation and verifies the restored schema, scene revision,
generation, tick, state hash and one smoke tick. Only a validated candidate
can take over. Keep the previous process available until handoff succeeds.
On rollback, read the audit reason, verify the live generation stayed
unchanged, fix that failure and start a fresh attempt. Never force a swap
or overwrite a failed restore with an empty world.

`myaku dev . --reload-build 'BUILD COMMAND' --reload-candidate BIN` does this
to the live session and exits 1 on a rollback. BIN must answer
`--verify-reload-checkpoint PATH` with the JSON that
`myaku verify-reload-checkpoint PATH` prints. Plain `myaku dev .` starts the
session over at tick zero.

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
