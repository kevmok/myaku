# Action maps

Gameplay reads a seat's `core.InputFrame` once per fixed tick. Bind up to 32 actions per map. Keep each index stable across the game, replays and peers. Players can change their controls without changing what an index means.

## Defaults

`platform.InputState.new()` installs `core.ActionMap.defaults()`.

| Index | Name | Keyboard | Gamepad | Blood constant |
| --- | --- | --- | --- | --- |
| 0 | primary | Space | South | `core.ACTION_PRIMARY` |
| 1 | interact | E | West | `core.ACTION_INTERACT` |
| 2 | alternate | Either Shift | East | `core.ACTION_ALTERNATE` |
| 3 | restart | R | North | `core.ACTION_RESTART` |
| 4 | pause | P | Start | `core.ACTION_PAUSE` |

`move_x` is positive right and `move_y` is positive down. WASD, the arrows, the D-pad and the left stick still drive movement. Opposite digital directions cancel and diagonals stay on the unit disc. Binding a movement key to an action preserves its movement.

The original chime, pause, reset and speed flags keep their existing physical controls. For example, E still sets `action_speed_up` and M still sets `action_chime`. These flags are independent of the map. Use the indexed queries for remappable gameplay.

## Install a map

A map replaces the full list of actions. This example moves primary to J or Space and adds a dash on bit 31.

```json
{
  "schema_version": 1,
  "actions": [
    { "index": 0, "name": "primary", "keys": ["j", "space"], "buttons": ["south"] },
    { "index": 31, "name": "dash", "keys": ["shift"], "buttons": ["right_shoulder"] }
  ]
}
```

The host owns file I/O. Pass the JSON text to an existing input state.

```blood
pub fn configure_input(mut state: platform.InputState, text: str) fails { core.ActionMapError } {
    state.load_action_map(text)?
}
```

To edit defaults in Blood, call `let map = core.ActionMap.defaults()`, change `map.actions`, then call `state.set_action_map(map)?`. To inspect the data first, use `core.ActionMap.parse(text)?` and `map.index_of("dash")`. Use `std.json.encode(map)` to save a map. Both installation paths validate before replacing the active bindings. The next poll resolves any controls already held.

Each row needs a unique index in `0..31` inclusive, a unique nonempty name without surrounding whitespace and at least one key or button. The version defaults to 1. Unknown controls, unknown fields and unsupported versions fail validation. An empty `actions` array disables mapped actions. Several controls can drive one action and one control can drive several actions.

- Keyboard names are physical positions `a` through `z`, `0` through `9`, `space`, `enter`, `backspace`, `tab`, `shift`, `ctrl`, `alt`, `left`, `right`, `up` and `down`. Either side of a modifier counts.
- Gamepad names are `south`, `east`, `west`, `north`, `back`, `start`, `left_stick`, `right_stick`, `left_shoulder`, `right_shoulder`, `dpad_up`, `dpad_down`, `dpad_left` and `dpad_right`. Stick names refer to clicks.

`poll_input` merges the keyboard and all pads. With one seat, `poll_input_seats` takes the keyboard and pad 0. With two to four seats, seat 0 owns the keyboard except the arrows, seat 1 owns arrows and pad 0, and later pads fill the remaining seats. Extra pads share the last seat. Releasing or disconnecting one source leaves an action held while another source on that seat still holds it.

## Polls and fixed ticks

Maintain a separate latch per seat. Call `latched.latch_actions(polled)` on every poll, even when no tick runs. For each due tick, build `core.InputFrame.for_tick(polled, latched, tick, first)` with `first` true only on the first tick of this poll. After at least one tick, reset the latch with `core.InputFrame.empty(next_tick, seat)`. Keep it intact if no tick ran.

| During the tick | `action_pressed(i)` | `action_held(i)` | `action_released(i)` |
| --- | --- | --- | --- |
| Press | true | true | false |
| Keep holding | false | true | false |
| Release | false | false | true |
| Press then release | true | false | true |
| Release then press | true | true | true |

Queries take a `u32` index and return false outside the 32 slots. They cost a few bit operations and allocate nothing. Multiple edges of the same kind within one tick coalesce. A catch-up tick repeats the final held level without firing the edges again.

For scripted frames, `prev_action_bits` holds the starting level and `action_bits` holds the ending level. Set `action_tap_bits` for any action that saw both edges. To fold several changes, initialize both level masks to the previous tick's final level, start with zero taps and call `frame.set_action_bits(next_level)` for each change.

## Recording and networking

Record resolved tick frames with `lab.TapeEvent.from_input_frame(frame, world_x, world_y)` or `lab.TapeAction3D.from_input_frame(frame, ui_consumed_pointer)`. Each row carries the three masks. Include the held level on each tick it lasts and the previous level on the release tick. Missing ticks are neutral. Older version 1 tapes omit these masks, which read as zero and preserve legacy hashes.

`myaku_net.rollback_input_from_frame(frame, epoch)?` and `myaku_net.rollback_input_to_frame(input)` copy all three masks. Movement and aim retain their existing quantization. Prediction repeats the last confirmed held level and clears the edges. A correction to any mask can trigger resimulation.

The v1 wire envelope keeps input tag 4 and 28-byte rows for batches with zero masks. Other batches use tag 12, a one-byte layout version of 1 and a little-endian `u16` count. Each 40-byte row appends `action_bits`, `prev_action_bits` and `action_tap_bits` as little-endian `u32` values to the legacy row. One packet fits 49 legacy rows or 34 extended rows. Old readers reject the new tag, so peers using mapped actions need the extended reader.
