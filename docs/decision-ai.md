# Decision AI

`myaku_ai` is a player-safe Blood package. It takes fixed-tick observations and emits
movement intents, decisions and typed combat events. The game owns collision,
navigation, damage and presentation. The lab owns recording and formatting.

## Inspect a decision

```sh
myaku ai why --counterfactual hp=0.2
myaku ai why --guardian 2 --tick 60
myaku ai audit --ticks 240
```

Both commands run a reproducible combat drill in the Lantern Crypt nave. It uses
the scene's pillar positions, three stationary guardians and a moving, periodically
noisy player. The drill only consumes its scripted inputs. For a live game, save
the returned decision trace for the tick of interest.

* **Structural** describes the authored policy. The audit checks claim sizes, flat
  or binary-only curves, the behavior tree, finite HTN decompositions and a winning
  sample for each of the six actions. A missing sample asks for investigation.
  These fixtures do not exhaust all possible world states.
* **Observed** reports the actual tick, guardian, token grant, awareness, selected
  action, runner-up, signed score margin and inertia. The lab verifies an exact
  replay of the decision before reconstructing the Q16 factor table. Each row
  ends at its first zero veto. An incumbent held by inertia can have a negative
  margin.
* **Causal** changes only the guardian's normalized HP and re-scores that decision
  with the same target, tick, token, other inputs and previous decision. At the
  default guardian 1 and tick 10, `hp=0.2` (13107 in Q16) changes `MeleeAttack`
  to `Retreat`. `hp=1` leaves the decision unchanged. This intervention tests
  the scorer alone. It cannot predict a later strike or the result of a fight.

`why` accepts guardian indices 0–2, ticks 0–2000 and finite HP fractions 0–1.
Omit the counterfactual to see only structural and observed evidence. `audit`
accepts 120–2000 ticks, defaults to 240 and fails if any check fails. It compares
every output from an independent replay and every output after a midpoint
restore. It also counts grants, strikes, maximum wait, token use, planner work
and sight tests, and checks the HP intervention against an unchanged baseline.

## Drive a game encounter

Add a path dependency on `pkg/ai` named `myaku_ai` with `caps: []`. Construct one
simulation per encounter, then call it once per fixed tick.

```blood
let sim = myaku_ai.EncounterSim.lantern_crypt()
let input = myaku_ai.EncounterInput {
    tick: 0, player_x: 72.0, player_z: 107.0
    guardian_x: [52.0, 92.0, 72.0]
    guardian_z: [107.0, 107.0, 132.0]
    guardian_hp_q16: [65536, 65536, 65536]
    guardian_los: [true, true, true]
}
let out = sim.step(input)
let guardian = out.decisions[1]
let token = out.token_grants[1]
let changed = sim.actions().counterfactual_hp(guardian.trace, 13107)
```

Use logical pixels in the X/Z plane, mapping 2D Y to Z. Pass the current positions
and normalized HP each tick. A zero facing vector faces the player. Pass
`guardian_facing_x` and `guardian_facing_z` for directional vision, and optionally
supply `guardian_visible_points` (0–5), `player_light_q16`, `player_motion_q16`,
`player_noisy`, `player_target_net_id`, `player_hp_q16` and `guardian_can_aggress`.
Use `sim.step_with_walls(input, boxes)` for budgeted occlusion against
`OccluderBox2D { cx, cz, half_w, half_h }` in addition to external LOS. The
separate `has_los_phys2` and `has_los_phys3` adapters accept a collision mask and
target entity.

| Index | NetId | Tokens | Range | Windup ticks | Speed per tick |
| --- | --- | --- | --- | --- | --- |
| 0 | 101 | 1 | 36 | 12 | 0.65 |
| 1 | 102 | 1 | 36 | 10 | 0.70 |
| 2 | 103 | 2 | 42 | 18 | 0.45 |

Start with `EncounterConfig.lantern_crypt()` to tune the defaults. Pass the
edited config to `EncounterSim.from_config`, which returns `.None` for invalid
rosters, claims, ranges or timing. NetId 1 belongs to the player.

* Apply `move_x` and `move_z` through the game's mover. Patrol routing stays
  with the game. Waiting guardians can use `circling` to animate a flank.
* A grant starts a windup. `token.granted` is a one-tick edge, while `claim`
  counts reserved slots. Apply a strike only on `attack_triggered` or its
  corresponding `AttackStrike` event. Consume one of those signals once.
  A lost target, low HP, disabled aggression, expired windup or missing sight
  confirmation on the strike tick cancels the attack.
* Read the first `event_count` entries of `events`. Supply `first_event_seq`
  from the world's event stream, reserving space for six occurrences. A repeated
  or older tick, or an overflowing sequence range, returns `accepted = false`
  with no events or state mutation. Skipped ticks are never simulated implicitly.
* For camera-aware offscreen attack fairness without importing camera or UI
  packages into `myaku_ai`, classify each enemy's clip coordinates with
  `myaku_ai.classify_viewport_visibility(clip_x, clip_y, clip_w, edge_margin_ndc)`
  and step `myaku_ai.OffscreenTracker` (or standalone `step_offscreen_agent`)
  with an `OffscreenPolicy` and `OffscreenObservation { visibility, wants_attack, attack_committed }`.
  Feed `decision.eligible(attack_committed)` into `TokenCandidate.eligible` /
  `guardian_can_aggress` so already-committed windups survive camera spin while
  fresh offscreen starts stay gated. Drive HUD/audio edge warnings from
  `decision.show_edge_warning`, and flank stalled offscreen enemies back into
  view when `decision.reposition_into_view` triggers (keep `wants_attack: true`
  as combat intent while repositioning so the stall counter stays active).

## Work and replay contracts

The default encounter rejects irrelevant stimuli, checks a close cone or a
distant forward box, then spends at most three round-robin sight tests per tick.
Each segment test visits at most the supplied box count. Distance, view angle,
light, movement and visible points determine recognition time. Sight and sound
retain independent attack, decay, sustain and release envelopes.

A 32×18 `TacticalGrid` with 10-pixel cells rebuilds Q16 influence from four
NetId-ordered stamps. Each sixth tick the two-slot pool considers eligible
guardians by band, player targeting, action score, wait and ascending NetId.
After 48 waiting ticks, oldest goes first across all bands. An overdue heavy
claim can reserve free capacity while existing windups finish. New simultaneous
attackers need 60 degrees of separation. Release starts an 18-tick pool cooldown
and a 24-tick personal cooldown. Progress assumes continued eligibility and
eventual release of outstanding claims.

Utility scoring uses 256-entry Q16 tables, at most eight factors per action,
headroom compensation and authored weights. A zero breaks inertia immediately.
Otherwise a challenger must clear the eight-tick dwell and beat the incumbent
by more than 15%. Equal scores use action order and target NetId. The authored
tree visits at most ten nodes. Generic trees and HTN compound sets support up to
64 nodes and 64 compounds respectively. The explicit-stack attack planner has
five work units per guardian and space for two operators. The encounter executes
only the first operator of a complete plan and replans from the next observation.

Save `sim.checkpoint()` alongside the game state and restore with
`sim.restore(checkpoint)` before replaying later inputs. The digest covers the
configuration, tick, token state, perception cursor and tracks, decisions,
blackboard values and versions, and running tree paths. The grid, planner
scratch and output tables are regenerated. Construction and checkpoint copies
may allocate. The warmed step, hash and re-score paths have zero-allocation
budgets. The focused tests measure 500 warmed steps and 1,500 interventions
with the heap counter. Replay tests compare identical inputs in the same build.
Spatial queries use floating-point inputs, so these tests provide no
cross-platform floating-point guarantee.

```sh
blood --frozen test --engine native pkg/ai apps/lab/commands_ai_tests.blood
```
