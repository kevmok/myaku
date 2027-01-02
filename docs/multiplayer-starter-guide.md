# Build a two-seat rally

Use the installed Myaku SDK and Blood 0.0.30 in an empty directory.

```sh
myaku new my-rally --template multiplayer
cd my-rally
myaku sdk fetch .              # only when the locked packages are missing
myaku play . --headless --json
myaku play .
```

Move the near paddle with Left and Right. Hold Space to return the ball.
The far paddle is a practice bot. Change bindings in `actions.json` while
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

The check runs locally with two clients. It holds back the far paddle's
swing for one tick. The near client predicts a point, then corrects it to
a return. Only the later confirmed point plays a cue. Compare `practice`,
`hosted`, `neutral` and `authoritative` in the JSON. Each should have the
same hash, score, events and one cue. The referee stamps the authoritative
result. The neutral server only closes inputs.

## Edit the rules

Open `src/main.blood`. `RallyState` owns everything needed to resume play.
`step_seats` advances it once using the two ordered seat inputs. Both practice
and multiplayer call that step. `Presenter` reads the game and owns the
camera, mesh and material handles. Keep device input and drawing out of
the shared step.

1. Change `pub const BOUNCE_SPEED: f32 = 5.4` to `6.2`.
2. Add `pub ball_spin: f32 = 0.0` inside `RallyState`. In the paddle hit
   branch replace `s.velocity_x = offset * 2.0` with these two lines.

```blood
s.ball_spin = offset * 0.5
s.velocity_x = offset * 2.0 + s.ball_spin
```

Repeat the check. Both `schema_hash` and the final hash should change.
The faster ball scores earlier. `checkpoint_matched` should stay true after
restoring tick 32 into a fresh game, and `rollbacks` should still be 1.
The derived schema and `AutoStateCodec` include spin automatically.
Leave `src/mp_check.blood`, the checkpoint code and the debugger alone.

## Choose session policies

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
