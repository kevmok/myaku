# Controls and accessibility

The [action map](action-map.md) owns physical bindings, stable action indices and recording. Use its resolved `core.InputFrame` for each seat and simulation tick. The controls below also work when that frame comes from a tape or a peer. Keep device identity, rumble, prompts, preferences and caption history local.

## Tick input

Keep one trigger per gesture and one buffer per seat. Make the trigger, buffer and active context stack part of the state you restore when rewinding. Advance them on idle ticks too. Call `update_frame` after `InputFrame.for_tick` so short presses between polls survive and catch-up ticks repeat only the held level.

```blood
let contexts = core.ContextStack.new()
let _ = contexts.push(core.ContextLayer { id: 1, priority: core.CTX_GAMEPLAY })
let press = core.TriggerState.new()
let buffer = core.InputBuffer.new()
```

During a fixed tick, `frame` is the resolved seat frame. `can_act` is a gameplay condition such as landing or finishing an animation.

```blood
let f = contexts.filter_actions(1, frame)
if press.update_frame(core.ACTION_PRIMARY, .Down, f) == .Performed {
    buffer.record(core.ACTION_PRIMARY, f.tick, 1.0)
}
let perform = can_act && buffer.consume(core.ACTION_PRIMARY, f.tick).is_some()
```

- `peek` and `consume` select the newest matching event, including events exactly nine ticks old. `consume` spends one entry. The 32-slot ring discards the oldest insertion on overflow.
- `TriggerState.update(index, kind, bits, tick)` accepts an already resolved `u32` level mask. `update_frame` also reads short taps. Duplicate and backward ticks return `.Idle`. A trigger records its own previous level.
- `.Down` fires on press. `.Hold` fires after the requested elapsed ticks and optionally repeats each tick. `.Tap` and `.SlowTap` fire on release. `.MultiTap` measures the interval between presses. `.Pulse` fires immediately and at the configured interval. `.Chord { with: core.ACTION_INTERACT, window_ticks: 3 }` requires overlapping presses in either order within three ticks. `.Blocked { by: core.ACTION_PAUSE }` cancels until release. Durations are integer ticks and operands are action indices.
- Push contexts at state transitions. The priority order is `CTX_REBIND` (100), `CTX_GLOBAL` (95), `CTX_MODAL` (90), `CTX_MENU` (80), then `CTX_GAMEPLAY` (0). Newest wins ties. `bound` selects the bits the context receives. `consume` removes none, those bits, or all bits from lower layers. Use `.All` while capturing a rebind. `filter_actions` applies to the three mapped masks. Route movement, pointer and legacy shortcut flags separately. Use `digest()` in lab traces.

## Bindings, device prompts and text

Install `input.set_action_map(map)?` once. Call `input.begin_rebind()` before polling, then `input.take_rebind()`. Escape cancels. `None` with `input.is_rebinding()` still true means capture is pending. When a physical control arrives, call `input.rebind(mut map, index, control, 0)`. If the result is `.Conflict { owners }`, build `gameui.build_rebind_conflict(mut tree, map, result)` and retry with that same owners mask only after the player chooses `gameui.REBIND_STEAL`. Stale confirmation cannot displace another owner. `.WouldUnbind` requires adding an alternative first. Persist `std.json.encode(map)` after `.Applied`.

Use `gameui.action_glyph(map, index, input.device.active)` or `gameui.build_action_glyph(mut tree, map, index, input.device.active)`. The builder gives the prompt a `glyph.<index>` tag for auditing. Refresh cached text on a binding change or `input.device.revision` change. Only analog magnitudes above 0.50 switch devices. Face labels follow the controller's physical layout. For keyboard layouts use `platform.mapped_key_label(map, index)` with `gameui.action_glyph_with_label`. A Steam Input host can obtain `input.steam_handle()` and supply a fresh origin label the same way. The engine has no Steamworks dependency.

With a focused window, `input.start_text_input(window)` requests text input and the system keyboard where available. Drain `input.take_text_edits()` for `.Insert(text)`, `.Backspace`, `.Submit` and `.Cancel`. Close the field with `input.stop_text_input()`. Check `input.screen_keyboard_shown()` separately from input activation. Text entry consumes control events. Focus loss cancels the field, clears held controls and stops all motors.

## Drop-in seats and vibration

Automatic assignment remains the default. For co-op, call `input.enable_roster(true)` once to reserve the keyboard and mouse for seat zero, or pass `false` for pads only. Use the multi-seat poller even for one slot.

```blood
let polled = platform.poll_input_seats(mut input, tick, 4, sequence)
let changes = input.advance_roster(session_tick)
let suspended = input.seat_roster() is .Some(roster) && roster.soft_paused()
input.set_paused(paused || suspended)
```

Poll once per presentation frame. Advance the roster once per fixed **session** tick, including during suspension. Assignments affect the next poll. Hold Start for 30 elapsed ticks to join, release it, then hold for 45 ticks to leave. Roster mode reserves Start, so bind pause to an additional control if needed. A disconnected seat remains reserved for 300 ticks. Reclaim uses an instance, serial or device path. A pad without a stable identifier may need to join again. `joined`, `left`, `suspended` and `resumed` are bitmasks. Use `core.seat_color(i)` for matching HUD badges.

Route each typed simulation occurrence to its owning `core.SeatId`. Use the same `myaku_audio.OccurrenceKey` for prediction, confirmation and replay. The last argument marks a prediction.

```blood
let key = myaku_audio.OccurrenceKey { session_id: session, producer: .Gameplay, id: event.id }
let _ = input.haptic_pulse(seat, key, platform.HapticPulse { channel: .Impact, level: 0.8 }, false)
input.update_haptics(dt_seconds)
```

Call `update_haptics` once after all presentation events. Refresh continuous `haptic_bed` effects every frame. `cancel_haptics(session, from_tick, confirmed)` cancels superseded predictions. `set_paused(true)`, focus loss, disconnect and `close()` stop motors. Call `input.close()` before closing the native session. Physical rumble and LED support vary by controller.

## Preferences and the menu

Load `core.AccessibilitySettings.parse(json)?` and persist `std.json.encode(menu.settings)` separately from saves. Version 1 rejects unknown fields and unsupported versions and clamps numeric limits. The five presets are `.Standard`, `.MotionComfort`, `.LowVision`, `.DeafHoH` and `.ReducedMotorEffort`.

```blood
let menu = gameui.AccessibilityMenu.new(prefs)
let ui = gameui.UiState.new(1)
```

Keep those two values across frames. Build a fresh tree each frame while `!menu.closed`.

```blood
let tree = gameui.UiTree.new(gameui.UiTheme.accessible(menu.settings))
gameui.build_accessibility_menu(mut tree, menu, map, input.device.active)
tree.layout(viewport)
menu.update(mut ui, tree, frame)
let commands = ui.draw(tree)
gameui.draw_accessibility_preview(mut commands, tree, menu)
input.set_accessibility(menu.settings)
```

Use movement or the D-pad to navigate, primary to select, left/right to adjust sliders, and Done or pause to exit. Rasterize text at the theme's metrics. Southpaw swaps movement and look. `input.pad_controls(seat)` supplies shaped look and latched triggers. Actions named `sprint`, `crouch` and `aim` honor their hold/toggle settings before recording. Resolve `prefs.trigger(kind)` when configuring gestures for no holds, no chords, one-handed play or hold-to-repeat. Keep the resulting gesture definitions stable during a replay. Camera, post-processing, audio and offline speed options are applied by the respective hosts; `aim_assist_scale` (`0.0..=1.0`, exposed as `"Aim assist"` on the Controls tab) must also be applied by the host when aiming (for example, multiplying `myaku_feel.BulletMagnetConfig.assist_scale`).

## Captions and sound radar

Create `gameui.CaptionQueue.new(60)` for a 60 Hz game. Pass each event through `gameui.CaptionCue.from_event(event, key_id, .Dialogue)` or populate `CaptionCue` with its occurrence ID, session, producer, priority, optional speaker and spatial data. Azimuth is camera-relative in radians, clockwise from straight ahead. Provide `caption.<key_id>` and optional `speaker.<speaker_id>` translations.

```blood
let _ = captions.push_localized(cue, catalog)
gameui.draw_captions(mut commands, captions, tick, catalog, prefs, gameui.UiTheme.captions(prefs), viewport)
gameui.draw_sound_radar(mut commands, captions, tick, prefs, gameui.UiTheme.accessible(prefs), viewport)
```

Use `push(cue, displayed_chars)` on an allocation-free path, with the character count prepared ahead of time. The queue remembers 512 occurrence keys independently of its 16 active entries. It combines repeated key and speaker pairs within 45 ticks, prioritizes dialogue and critical cues, and displays at most two 42-column lines. Reading time is at least 1.2 seconds at 17–20 characters per second. The default black scrim has alpha 192. The radar keeps 32 spatial events and ranks up to six 30° sectors by priority and distance. Repeated footsteps on opposite sides can share one caption while keeping both indicators. It leaves spatial audio unchanged. Supply matching font atlases when caption and menu scales differ.

## Handheld audit

Run `myaku ui audit --steam-deck` from the project root. It tests 24 accessibility tab and preset combinations, then 132 arrangements of the Crypt and Outpost menus. The second pass loads the project's font and uses the same controller layout as play. It covers inventory scrolling, every item description, remapping and both conflict outcomes, a maximum-width seed in the map picker, confirmation dialogs, and the pause screens with and without a save slot.

The live probe follows focus into scrolling lists and checks that each row becomes fully visible before activation. A clipped row with no successful reveal fails the audit. A covered panel keeps its widget IDs reserved. Only the active modal contributes on-screen geometry. A plain single-frame audit still reports all clipped rows.

In the lab, call `observe.audit_accessibility_menu(menu, map, device)` for each open tab and preset. For another arranged tree use `observe.audit_gamepad_ui(tree, mut probe, map, device, observe.UiAuditOptions.steam_deck())` with a disposable `UiState` configured like the game. The profile uses 1280×800, warns below 12 px text or 44 px targets, and fails below 9 px text or 24 px targets.

Observed checks follow directional navigation from initial focus, verify the focus stroke and actions, and compare tagged prompts with the active pad bindings. The observations-only `audit_ui` entry point lacks a live tree and skips those probes. Structural checks transform palette tokens in linear RGB using the [Machado matrices](https://raw.githubusercontent.com/njsmith/colorspacious/master/colorspacious/cvd.py) at full severity. Contrast floors are 4.5 for normal text and 3 for large text and focus. A simulated status luminance difference under 0.045 prompts a review of redundant labels or symbols. Hardware testing is still needed for physical text readability, Steam overlay behavior, rumble and LEDs.
