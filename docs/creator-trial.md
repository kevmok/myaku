# Studio 16 installed creator trial

Heelguard is the executable **Integrate** brief from the [trial protocol](studio-authoring-research.md#trial-protocol), with rollback and delivery checks. It uses one developer-owned 2D project and a fixed side camera. The input is a single primary press (Space). The task is to sharpen a dodge, keep the right-hand sword raised and let the left hand counterbalance. Once accepted, **move only gravel to heel contact**.

## Run on an Apple silicon Mac

Use a logged-in graphical session with audio, Metal, macOS `sandbox-exec`, the pinned Blood 0.0.28 compiler and its cached packages. Run at the checkout root. Point `app` at a separate installed copy outside the checkout. Each invocation needs a new evidence directory with an existing parent.

```sh
eval "$(tools/sdl3_pin.sh --env)"
app=/Applications/Myaku.app/Contents
trial=$(mktemp -d /tmp/myaku-trial.XXXXXX)
blood build --frozen tools/creator_proof -o "$trial/proof"
"$trial/proof" --studio-trial --cli "$app/MacOS/myaku" \
  --sdk "$app/Resources/sdk" --evidence "$trial/results" --generate
```

Omit `--generate` for the hand-authored run alone. Add `--json` to print the index on stdout. The harness validates the CLI version and SDK, pins a new external project per condition, and runs installed commands with fresh working directories. Only the harness needs this checkout. It takes the short impact WAV from the existing arcade fixture. The tools shard includes this package. Run its tests with `blood test --frozen --engine native tools/creator_proof`.

The control always goes first. Both start with the same working dodge and an eight-tick gravel delay. The control installs a hand-keyed drive curve. The optional condition bakes sparse local tick and weight pairs with cubic smoothstep into a different 33-sample curve. This is a deterministic procedural generator, without a model, provider, network or GPU requirement for generation. The selected samples are compiled into the game. The sparse keys and generator stay outside it.

## Read the evidence

The [v0.3.9 run record](proofs/v039-verification.md) includes frame measurements, failure reports and two matched takes for comparison.

`results/trial.json` contains the first failing step and error on a handled trial failure, or the complete artifact SHA-256 index on success. The monotonic elapsed milliseconds include installation checks, setup, edits, deliberate failures, correction, undo, redo, fresh builds, captures and offline playback. Subtract adjacent step offsets to time a step. Preserve a failed directory and charge separate attempts and any manual work separately. A killed process can leave only partial artifacts and the last stderr step. The clock excludes developing this fixture and compiling the harness.

Each condition has a working `game/`, a clean `saved/` copy and a relocated `moved/` bundle.

- **Structural** — The installed MCP `project.apply` requests and replies identify every write. The take changes only `src/take.blood`. Reusing revision zero in that session must fail with `revision_conflict` at revision one. An uncompilable gravel edit must roll back. The next edit changes only `GRAVEL_DELAY` from 8 to 0 in `src/gravel.blood`. Compare the `*.files.json` hashes, including the WAV, tape, action map, rules, presenter, lock and pin. Only disposable `.myaku/` state is omitted. Undo publishes the prior file bytes through the same tool. Redo and a new build from the copied sources must reproduce the corrected trace.
- **Observed** — The SDK runs the checked simulation and presenter on each bound v2 tape. Inspect `*.trace.json` for every sample, event (`tick:sequence:kind:subject:value`), dispatched cue, burst count and origin. Kinds 1–4 mean dodge, evade, hit and heel. `*.metrics.json` reports camera-space blade rise, top/right tip clearance, left wrist reach, anticipation and peak shoulder movement. These are geometric measurements. The diagnostic renderer captures all 64 ticks at 640×360 and 60 Hz. Every frame must match the simulation hash at that tick. Every eighth PNG must also match the image and receipt from the installed `myaku play --capture` command, which keeps its eight-frame limit. Compare `initial-proof/`, `accepted-proof/`, `saved-proof/` and the two matching late folders. The player logs record one accepted cue per run, a silent startup and nonzero mixer peak. There is no microphone or speaker-loopback measurement.
- **Causal** — Changing the press from tick 16 to 24 changes the strike outcome at tick 24. Only ages 4–15 are invulnerable. The heel lands at x 428 on the y 280 floor. Every authoritative hash, state and occurrence must match across cosmetic edits and generation for each input. The gravel edit also preserves every pose and cue. Pixel changes must be confined to the heel region during the original and corrected eight-tick bursts. The optional take must change the rendered frame at tick 24 while preserving identical packed assets.

| Tape at 60 Hz, seed 8731 | Protected ticks | Strike | Heel and cue | Gravel before → after | Final hash |
| --- | --- | --- | --- | --- | --- |
| proof | 20–31 | evade | 40 | 48 → 40 | `9621176448529186009` |
| late | 28–39 | hit | 48 | 56 → 48 | `9095801474076880238` |

Both scenarios run 64 ticks with an isolated restore at tick 28. The package command enforces the seven-path `assets.allow` inventory plus the SDK shipping shaders and index. The verifier checks the five bundle files against the build receipt. The harness moves the bundle, then launches headless and graphical strict-pak replays from an empty directory with a stripped environment and network access denied.

## Transfer and replay

A successful macOS release build produces a separate `studio-trial-<run id>` Actions artifact. It contains two runtime bundles, the timing and hash index, replay reports and pose measurements. From the same source revision, run the [replay check](../tools/ci/replay_studio_trial.sh) on a second Apple silicon Mac with `jq`. It compares all ten file digests and replays both scenarios in each bundle. Keep the artifact separate from the SDK and the release downloads.

```sh
gh run download "$run_id" -R kevmok/myaku -n "studio-trial-$run_id" -D "$trial/received"
bash tools/ci/replay_studio_trial.sh "$trial/received"
```

For a manual transfer, copy **only** one condition's entire `moved/` directory, preserving executable permissions. Keep the license, notices, runtime library and pack beside `heelguard`. For example, use `ditto -c -k --keepParent "$trial/results/manual/moved" "$trial/manual.zip"` and extract on another Apple silicon Mac account with `ditto -x -k manual.zip .`. Repeat in a separate directory for the generated condition. Follow the receiving Mac's normal trust policy. Compare the file hashes against the index before running.

```sh
player="$PWD/moved/heelguard"
cd "$(mktemp -d)"
for tape in proof late; do
  env -i PATH=/nonexistent /usr/bin/sandbox-exec -p '(version 1)(allow default)(deny network*)' \
    "$player" --strict-pak --headless --scenario "$tape" --json
  env -i PATH=/nonexistent /usr/bin/sandbox-exec -p '(version 1)(allow default)(deny network*)' \
    "$player" --strict-pak --scenario "$tape" --frames 64
done
```

Record the account and machine distinction, OS, exit codes, reports and stderr. Compare the hashes above and check `cues_fired=1`, `cues_rejected=0` and `audio_peak` above 0.001. For a separate creator rebuild, copy `saved/` and `assets.allow`, install the matching SDK and compiler with cached dependencies, and run `myaku sdk run saved` and `myaku package saved --out fresh --verify --asset-allow "$PWD/assets.allow" --json`. Both conditions rebuild without generation.

The automated run stays on one account. The transfer check is a separate step. The [paired pilot](studio-authoring-research.md#trial-protocol) still needs independent projects, randomized sessions, complete timings and anonymized human review at speed and frame by frame. This fixture covers a single native game. It cannot establish productivity or browser and multiplayer support.
