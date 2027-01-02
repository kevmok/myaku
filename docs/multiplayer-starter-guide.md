# Build a two-seat rally

Use Myaku SDK 0.4.0 or newer and Blood 0.0.30 in an empty directory.
If `myaku new` reports a missing consensus or automatic state codec API,
install a compatible SDK and run the command again.

```sh
myaku new my-rally --template multiplayer
cd my-rally
myaku sdk fetch .              # only when the locked packages are missing
myaku play . --headless --json
myaku play .
```

Move the near paddle with Left and Right. Hold Space to return the ball.
The far paddle is a practice bot. A player wins at 11 points and the next
game starts automatically. Change bindings in `actions.json` while
keeping action indices stable. `multiplayer3d` is an alias for `multiplayer`.

## Check a delayed return

Run `myaku sdk run .` from the pinned project. With no arguments the game
runs `--mp-check --json`. The SDK stages the packages named in
`myaku.toolchain.json` and `package.lock`. For a checkout-generated project
with its own `workspace.blood`, run the entry directly instead.

```sh
blood test --frozen --release --engine native .
blood run --frozen . -- --mp-check --json
```

The check sends proposals and decisions through `MemoryNet` with one tick
of latency each way (about 33 ms round trip at 60 Hz). Use
`--mp-check --latency-ticks 2 --json` for a slower link. The near client's
return packet takes one extra tick. The client predicts a point, then
corrects it to a return. Only the later confirmed point plays a cue.
Compare `practice`, `hosted`, `neutral` and `authoritative` in the JSON.
Each should have the same hash, score, events and one cue.

## Export and inspect a match

For a pinned project, pass game arguments after `--`. The game runs from
the project root, so a relative record path lands beside `game.json`.

```sh
myaku sdk run . -- --mp-check --record-out match.json --json
```

For a checkout-generated project, build and run from the project root.

```sh
blood build --frozen . -o rally
./rally --contract-json
./rally --room refereed
./rally --mp-check --record-out match.json --json
```

In either project, analyze the rally and inspect the record. Use
`--trusted-operator local` for the record you just created on this machine.
Only trust an operator whose identity you can verify.

```sh
myaku net analyze . --seats 2 --seed 1
myaku net debug inspect-record match.json --project . --trusted-operator local
```

`--contract-json` prints the project's `ClientBuildContract` alone. It
matches `build_contract` in the check report. A successful export sets
`record_written` and saves a Verified `PortableMatchRecord` from the
refereed room. The record includes the starting state, every finalized
decision, both clients' hashes at each tick and the referee's scores and
hashes. At 60 Hz the 75 decisions are numbered 0 through 74.

The analyzer runs your project to check repeatability, checkpoint restore,
rollback and prediction changes. `checkpoint_bytes` measures the encoded
tick-32 checkpoint. `bandwidth_kbps` counts both players' proposal and
decision payloads over the simulated match. If a restore loses a field,
the check prints JSON and exits with status 1. The skipped checks have
`null` values for `rollback_passed` and `causal_passed`.
Look at `checkpoint_first_divergent_tick` and
`checkpoint_first_divergent_field` before exporting again. The inspector
compares the saved contract with the project you pass to `--project`.
Keep the matching project revision available to inspect old recordings.

## Edit the rules

Open `src/main.blood`. `RallyState` owns everything needed to resume play.
`step_seats` advances it once using the two ordered seat inputs. Both practice
and multiplayer call that step. `Presenter` reads the game and owns the
camera, mesh and material handles. Keep device input and drawing out of
the shared step.

The contract hashes the rule constants, including serve and return speeds,
paddle movement and bounds, table dimensions, ball radius, win score and
tick rate. **Bump `revision` in `v2_meta()` whenever you change a rule
formula.** Add new tuning constants to `rules_hash()`. Project name, entry
scene and seat count identify the content.

1. Change `pub const BOUNCE_SPEED: f32 = 5.4` to `6.2`.
2. In `v2_meta()`, change `revision: 1` to `revision: 2`.
3. Add `pub ball_spin: f32 = 0.0` inside `RallyState`. In the paddle hit
   branch replace `s.velocity_x = offset * RETURN_GAIN` with these two lines.

```blood
s.ball_spin = offset * 0.5
s.velocity_x = offset * RETURN_GAIN + s.ball_spin
```

Repeat the check. Both `schema_hash` and the final hash should change.
The faster ball scores earlier. `checkpoint_matched` should stay true after
restoring tick 32 into a fresh game, and `rollbacks` should still be 1.
The derived schema and `AutoStateCodec` include spin automatically.
Leave `src/mp_check.blood`, the checkpoint code and the debugger alone.

## Choose session policies

Use `--room practice`, `--room hosted`, `--room neutral` or `--room refereed`
to enter a local session and print its admitted room descriptor. Practice
runs offline. Hosted uses a player coordinator. Neutral finalizes inputs
without a referee. Refereed runs the game on the coordinator and stamps
each decision.

`choose_room` in `src/mp_check.blood` maps a menu choice to the Net 13
session controller. It uses local room descriptions and simulated timing.
A live game can supply its own room listings. Keep protocol settings off
the player menu.

- `mp_recovery_policy` selects `continue_with_bot` and gives a disconnected
  seat 240 ticks (four seconds at 60 Hz) to reconnect. Change `grace_ticks`
  there. The preset returns control at a safe boundary after catch-up.
- `mp_host_loss_policy` allows a planned handoff. `LowestSeatIndex` selects
  the other eligible player. Dedicated rooms keep server authority.
- `mp_playlists` defaults to Casual quickplay. The Verified ladder compares
  an independent replay with the operator record. The Custom tournament
  adds `TournamentBounceRule` version 1, requiring at least one return.
  The local test supplies its own operator evidence. A live ladder needs
  independently trusted provenance.
- Change the return value of `mp_prediction_override` from `.HoldLastTarget`
  to `.ExtrapolateTargetOneTick`. Run the check again. `selected_x` moves
  from −0.25 m to 0 m. Restore `.HoldLastTarget` to match `default_x`.
  The check also runs the library default with no override and compares
  the finalized rally across all three runs.
