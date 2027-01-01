# Check, keep and compare animation takes

These tools answer five questions about a character's motion and its effects:

| Question | Tool |
| --- | --- |
| Does this rig have the joints the action needs? | `myaku retarget --check-rig` |
| Can I keep a retargeted clip and load it later without its source? | `myaku retarget --save-clip` and `--load-clip` |
| How do two takes differ at the same moment? | **Compare takes** in Studio's Model Workbench |
| Does a foot slide or a joint snap, and when? | `myaku temporal --quality-audit` |
| Can I take in regenerated effects and keep the timing I set by hand? | `myaku vfx reimport` |

These five tools were introduced in `myaku` and `myaku-studio` v0.3.6. None of them needs an AI model, a network or another tool.

Every command here exits 0 on success, 1 when a check fails or a change is refused, and 2 on bad arguments. Add `--json` for one machine-readable report on stdout.

Name each file directly. Both `retarget` and `temporal` refuse parent segments (`..`), drive-relative paths such as `C:walk.mrt` and symbolic links in file or directory names. The same checks apply to paths in a structured selector and to saved clips passed via `--source` or `--load-clip`.

## Check a rig before you bake

```sh
myaku retarget --source assets/models/humanoid_base.glb \
  --target assets/models/hero_explorer.glb --check-rig --require WristGuard
```

```text
[FAIL] [Structural] retarget.WristGuard.Left.LeftHand: source=LeftHand (Exact), target=missing (Missing), target missing LeftHand (wrist)
[FAIL] [Structural] retarget.WristGuard.Right.RightHand: source=RightHand (Exact), target=missing (Missing), target missing RightHand (wrist)
Result: FAIL (0/2 checks passed)
```

`--require` names what the take has to do. Repeat it for more than one action.

| Action | Joints it needs on both rigs |
| --- | --- |
| `PointingRight` | The right hand and all three joints of the right index finger |
| `WristGuard` | Both hands |
| `LowerBodyRun` | The hips, and the upper leg, lower leg and foot on both sides |

`--check-rig` stops after the rig check. Without it, `--require` still blocks the bake when a joint is missing. A rig without fingers can still run, because `LowerBodyRun` does not ask for them.

A pass means the joints exist and are connected. It does not mean the pose looks right. Look at a pointing hand before you accept it.

For your own joint chains, or to pin a joint by its number, use the structured selector: `--clip '@{"check_rig":true,"chains":[{"action":"Grip","chain":["RightHand"]}],"target_bones":[{"bone":"RightHand","joint":6}]}'`. Flags add to what the selector says. Name each required action only once across both forms. A saved clip can only be reloaded against its target, so omit rig checks and save options when loading.

## Keep a retargeted clip

```sh
myaku retarget --source assets/models/character_walker.glb \
  --target assets/models/hero_explorer.glb --clip Walk --save-clip walk.mrt
myaku retarget --load-clip walk.mrt --target assets/models/hero_explorer.glb
```

The second command does not need `character_walker.glb`. With `--json`, both print the clip's SHA-256, duration, marker count and `root_displacement`, which is how far the hips travel in one pass. The values match.

A path that ends in `.mpak` writes a pack instead. The clip's name inside the pack is `assets/animations/retarget.mrt`. To load another one, add `--clip NAME.mrt`.

A saved clip is bound to the exact skeleton it was baked for. Loading refuses:

| Error | Cause |
| --- | --- |
| `Truncated`, `ChecksumMismatch` | The file is damaged or was edited. |
| `JointCountMismatch`, `JointOrderMismatch`, `HierarchyMismatch` | The rig has other joints, or the same joints in another order. |
| `BindPoseMismatch` | A rest pose moved, even by a millimetre. |
| `BoundsNotMet` | The clip does not keep the accuracy that it declares. |

Saving refuses a take with stepped keys (`SteppedSource`). The codec blends between samples, so it would smooth a pose that you meant to hold. When a save fails, the file that was there stays as it was.

Clip paths must end in `.mrt` or `.mpak`.

## Compare two takes in Studio

1. Open the model: `myaku studio --mode workbench --model assets/models/hero_explorer.glb`.
2. Select a clip under **Clips**. This is the take you are working on.
3. Under **Compare takes**, click another clip or the path of a saved `.mrt` in the workspace. For example, select **Walk** and compare it with the `walk.mrt` saved above.

The model keeps playing your clip. The second take is a magenta skeleton over it, on the same character and through the same camera.

- **Frame** now covers the longer take. Both takes are always at the same absolute time. Neither one loops on its own.
- When one take is over, the panel says so, for example **ended 0.18 s ago**. That take holds its last pose.
- The panel lists each planted foot and how it knows. `Structural` comes from the clip's own markers. `Observed` is measured from the pose. **Hip gap** is the distance between the two hips.
- **Play** stops at the end of the longer take. Press it again to start over.

Click another clip to change the second take, or **Stop comparing** to put it away. Comparing makes no edit, so nothing appears in the activity feed.

If you save the file while you compare, Studio finds both takes again by name and keeps the time. If the new file is broken, Studio reports it and leaves the model, the selection and the comparison as they were. If the new file no longer has one of the clips, the comparison ends with a message.

Studio scans the workspace for saved takes and skips hidden directories and links. A damaged take or one bound to another skeleton leaves the current comparison in place. Procedural gait has no takes, so switching to **Procedural** ends the comparison.

In Blood, use `studio.CompareTakeState.load_saved` to load the bytes of a saved take against the selected model. Use `studio.CompareTakeState.load` to compare with a clip from another GLB.

## Find a sliding foot or a snapping joint

```sh
myaku temporal --quality-audit --model assets/models/hero_explorer.glb --clip Idle
myaku temporal --quality-audit --model assets/models/hero_explorer.glb --clip Walk --root-speed 1.3
myaku temporal --quality-audit --model assets/models/hero_explorer.glb --all-clips --json
myaku temporal --quality-audit --clip-file walk.mrt --model assets/models/hero_explorer.glb --root-speed 1.3
```

```text
0 findings over 61 ticks, 122 planted-foot samples, 0 ambiguous samples
  [PASS] [Structural] temporal.rig: hips=1, feet=10,13
  [PASS] [Observed] motion-quality.foot-slide: 122 planted samples stayed within 0.040 m
  [PASS] [Observed] motion-quality.angular-jump: 854 joint orientations stayed within 51.000 rad/s and 0.850 rad per isolated step
```

The example output is for **Idle**. On the shipped explorer, `--all-clips` with zero added speed reports ground slides in **Walk** and **Run** and exits 1. **Idle** and **Interact** have no findings. Adding 1.3 m/s to **Walk** still flags two low, fast foot movements. Review those windows for intended swing before editing the take.

The audit plays one pass at 60 Hz, starting with the model’s first playable skeletal clip if you omit the selector. Use `--clip NAME` for one clip or `--all-clips` for every playable skeletal clip in model order. An unknown name fails. With `--all-clips --json`, the report contains a `clips` array and an overall `passed` flag. Any failed clip makes the command exit 1.

Studio, `temporal` and `retarget` number duplicate clip names in file order. Use `--clip Idle` for the first and `--clip "Idle (2)"` for the second. The numbering skips names already in the file.

Use `--clip-file PATH.mrt` with `--model TARGET.glb` to audit the saved poses and markers against the exact target skeleton. Choose only one of `--clip`, `--all-clips` and `--clip-file`.

The `walk.mrt` saved above walks in place. Its `root_displacement` is zero. At 1.3 m/s the saved take reports four findings and exits 1. Two measure drift during saved plants and two flag fast motion near the ground. The audit keeps the saved markers when you change the speed.

| Flag | Default | Meaning |
| --- | --- | --- |
| `--root-speed MPS` | `0` | Forward travel the game adds to an in-place walk or run, in metres per second. Leave it at zero if the clip already travels. |
| `--foot-slide-limit M` | `0.04` | How far a planted foot may drift from where it landed, in metres |
| `--angular-jump-limit RAD_S` | `51` | Maximum angular speed in radians per second. Isolated jumps also have a 0.85 rad step limit. Raising the speed limit raises the step limit to one 60 Hz tick of that speed. |

Both limits must be at least 0.001. Angular speed must stay below π radians per tick (about 188.5 rad/s at 60 Hz). A single jump at 24 or 30 Hz can span two or three samples at 60 Hz. The audit measures short turns between calm samples in both GLB and saved clips. For GLB clips it also checks the original keys. Each finding gives the joint, start and end time, measurement, unit and limit. Add `--inject-slip` to test a sideways skate. JSON reports the added speed as `injected_slip_mps`.

The GLB audit and the retargeter infer a plant near the rest ankle height at speeds up to **0.85 m/s**. Both GLB and saved-clip audits also check faster horizontal motion near the ground, even if the foot has no plant markers. The report gives `coverage.ambiguous_samples` and `ambiguous_intervals` with start and end times, drift and peak speed. A single slower step between fast steps keeps the interval open. Drift over the limit fails even in two frames. Smaller movements warn and prevent a foot-slide pass. Check the reported interval against the intended stride before changing the clip.

Two checks need Blood code, because a clip does not say what it is meant to show. Pass them to `observe.MotionQualityAudit`:

- `gestures` lists what an arm has to do in a time window, such as pointing ahead between 1 s and 2 s. A gesture that never happens is a finding.
- `cuts` lists deliberate camera cuts. A camera cut is not a finding, and it does not hide one.

## Take in regenerated effects and keep your timing

Say you moved the gravel burst of a dodge to the frame where the heel lands. Then you regenerate the effect library, and the generator puts its own delay back.

Preview first. This writes nothing:

```sh
myaku vfx reimport --preview --project my-game --from regenerated --protect dodge/gravel
```

```text
[PASS] [Structural] reimport.protected.dodge/gravel.delay_ticks: keeps 3, the candidate had 9
Result: PASS (1/1 checks passed)
  recipes.dodge.layers.gravel.seconds: 0.25 -> 0.75
  recipes.dodge.layers.order: ["gravel","spark"] -> ["spark","gravel"]
  prefabs/vfx/recipes.json: a4d6dac7cf23 -> 2af735683dce
base_revision=c6d74fb8… proposed_revision=43e528b9… acceptance_token=158e5687…
Nothing was written. To accept this, repeat it with --commit --expected-revision c6d74fb8… --accept 158e5687…
```

Repeat the same project, candidate and protection flags. Replace `REV` with the preview’s `base_revision` and `TOKEN` with its `acceptance_token`. Copy all 64 characters of each value.

```sh
myaku vfx reimport --commit --project my-game --from regenerated --protect dodge/gravel --expected-revision REV --accept TOKEN
```

`--from` names a directory with the new `recipes.json` and `looks.json`. If it has no `sets.json`, the project keeps its own. `--protect` takes `RECIPE/LAYER` for the delay, or `RECIPE/LAYER:offset` for the position. Repeat it for each cue.

What a reimport guarantees:

- **Protected cues keep your value,** even when the generator reorders layers and recipes. They are found by ID and not by position.
- **A missing cue stops everything.** If the new library has no such recipe or layer, nothing is written (`missing_binding`).
- **You commit what you reviewed.** The base revision identifies the project library. Changes to that library cause `revision_conflict`. The token binds the reviewed proposal and protected fields. A mismatch causes `acceptance_mismatch`. Preview again before committing.
- **Other files keep their bytes.** Only the effect documents that differ are replaced. If one of them cannot be written, the others are rolled back.

To go back:

```sh
myaku vfx reimport --undo --project my-game
```

Undo restores the exact bytes from before the commit, including your whitespace. It works in a later session, because the commit keeps a record in `.myaku/vfx-reimport/`. If you edited the library after the commit, undo is refused (`nothing_to_undo`) and your edit stays.

The engine also leaves an empty lock file in `.myaku/project-commit/`. The command cannot name a recipe or layer whose ID contains `/`.

## What the evidence labels mean

| Label | Meaning | Example |
| --- | --- | --- |
| `Structural` | Read from a file or a rig. Nothing was played. | A joint is missing. |
| `Observed` | Measured from sampled motion, or read back from disk. | A planted foot slid 1.8 m. |
| `Causal` | Shown by a controlled change: the same input with and without one difference. | Reserved for tests. These commands never print it. |

## Open an external game

From an installed SDK, run `myaku studio --project-root /path/to/game` to inspect an Option B project. Studio reads the manifest and offers **Build and play** in the **Game** panel. Choose that action only for a project whose code you trust.

To build and record a trusted project immediately, run `myaku studio --external-project /path/to/game --external-scenario proof`. Replace `proof` with the project's scenario name. This also works in an empty working directory. A project with a pinned SDK needs that version installed.

Use the timeline to scrub the recording. **Ghosts** shows the paths of entities that the game includes in its position snapshots. A game that supplies only events and hashes still has a timeline. **Scene** is available when there is a sandbox behind the recording. [See both kinds of recording](proofs/v039-verification.md#standalone-recordings).

## Related Studio workflows

The [roadmap](roadmap.md) assigns release numbers to the outcomes in the [authoring plan](studio-authoring-plan.md). Use the Studio numbers to match the earlier plan to the current tools.

- [v0.3.7](releases/v0.3.7.md) adds gesture scheduling, synchronized previews, the Audio Workbench, review pins and the external-project runner (Studio 09–11 and 17–18).
- [v0.3.8](releases/v0.3.8.md) adds opt-in tool connections, Baku and Ajian exchange, remote jobs, Kimodo candidates and secondary motion (Studio 06–08 and 12–14). Opening a project starts no external tools.
- v0.3.9 covers the [hybrid animation handoff](hybrid-handoff.md) and [installed creator trial](creator-trial.md) (Studio 15–16). You can [export CPU timings](studio-history.md#export-a-chrome-or-perfetto-trace) from Studio while rehearsing a scene.

The [shipping audit](../tools/shipping_audit) checks that authoring services stay out of the game player. A packaged game can play accepted takes offline.

## Run the tests

```sh
blood test --frozen --release --engine native \
  apps/lab/studio_authoring_tests.blood \
  apps/lab/commands_motion_tests.blood \
  apps/studio/desk_tests.blood
```

The first file runs all five features on the shipped rigs, with a passing and a failing case for each. It needs no display. To drive the comparison in a real window on a Mac, run `apps/studio/desk_live_tests.blood`.
