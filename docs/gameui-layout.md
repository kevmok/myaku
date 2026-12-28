# `pkg/gameui` Layout, Animation, Rich Text, Waypoints & Spatial Focus (`v0.3.5` Track 2)

This document covers the `v0.3.5` track 2 upgrades in `pkg/gameui/` and gives the exact call sequence for wiring them into a lab showcase or player menu.

## Architecture Overview

| File | Responsibility |
|---|---|
| `pkg/gameui/types.blood` | `SizeSpec.Grow { weight, min_px, max_px }`, `NavDir`, `NavRepeatConfig`, `NavLatch.apply_dt` / `apply_with_repeat` (radial hysteresis + DAS/ARR). |
| `pkg/gameui/layout.blood` | Zero-clone flat `child_pool`, intrusive sibling insertion, flat `wrap_lines` byte spans, Clay-style 6-pass layout (`child_pool -> Fit X -> Grow X -> Wrap -> Fit Y -> Arrange Y`). |
| `pkg/gameui/scroll.blood` | Logical scroll offsets, `scroll_reveal(t, id, margin_px)`, `visual_scroll_offset(id)` backed by `UiAnimCache` springs, and scroll-adjusted geometry helpers. |
| `pkg/gameui/state.blood` | Retained `UiState`, N-deep `modal_stack`, Fleury previous-frame hit-test (`prev_geo`), `UiAnimCache` stepping (`step_anim`, `update_with_dt`, `draw_animated`), spatial-nav dispatch, and `last_focused_by_root` memory. |
| `pkg/gameui/spring.blood` | Pure-IEEE Holden Padé [0/3] `ui_fast_negexp`, critically damped half-life springs (`critical_spring_step`, `Spring1D`), `GhostBarState`, and Fleury `UiAnimCache` (120-frame eviction). |
| `pkg/gameui/spatial_nav.blood` | 2D cone + edge + W3C overlap spatial navigation (`spatial_cost`, `find_spatial_neighbor`, `move_focus_dir`) restricted to the active modal (`input_root`). |
| `pkg/gameui/rich_text.blood` | Single-pass brace rich text parser with 8-deep fixed stacks, data-driven `GlyphMap`, deterministic 30 Hz `{shake}` and pure-IEEE `{wave}`, `TypewriterState`, and `plain_text`. |
| `pkg/gameui/world_ui.blood` | Behind-camera-safe clip-to-screen projection and parametric `.Box` / `.Squircle` clamping (`project_waypoint`) with `8 px` hysteresis. |

All existing public APIs (`UiTree.layout`, `UiState.update`, `UiState.draw`, `UiState.observe`, `NavLatch.apply`, `SizeSpec.{Fixed, Intrinsic, Fill}`, nested `modal_stack`) keep backward-compatible defaults.

## Key Design Decisions

### 1. Flat `child_pool` & Clay 6-Pass Layout
- During tree construction, `push_node` appends children in $O(1)$ using `first_child` / `last_child` / `next_sibling` (zero per-node `Vec<u32>` allocations).
- Pass 0 (`build_child_pool`) compacts every container's children contiguously into `UiTree.child_pool`.
- Pass 1 computes intrinsic widths bottom-up (`Fit X`).
- Pass 2 places root widths and runs iterative min/max water-filling across `Row` children (`Fill` acts as `Grow { weight: 1.0, min_px: 0.0, max_px: inf }`).
- Pass 3 word-wraps opt-in `wrap_text` nodes (`wrapped_label` or `set_wrap(true)`) into `UiTree.wrap_lines` byte spans (`WrapLine { start, end }`) with zero per-line string allocations. Inside `.Scroll`, Pass 2/3 reserve `TRACK_WIDTH` (`10 px`) conservatively so wrapped text stays clear of the scrollbar.
- Pass 4 recomputes intrinsic heights bottom-up (`Fit Y`) using wrapped line counts.
- Pass 5 places roots by `Anchor`, solves `Col` / `Scroll` vertical `Grow` water-filling, computes `max_scroll`, and finalizes `clip` rects.

### 2. Fleury `UiAnimCache`, Holden Springs & Reduced Motion
- `ui_fast_negexp` and `critical_spring_step` use pure IEEE-754 arithmetic (zero `libm` calls) and preserve velocity across mid-flight reversals.
- Default half-lives (`UiAnimParams`): focus `0.045s`, hover `0.035s`, press `0.025s`, scroll `0.065s`, eviction TTL `120` untouched frames.
- `GhostBarState` defaults to a `0.35s` hold after a drop followed by a `0.180s` half-life decay; heals raise both bars immediately.
- Setting `s.set_reduced_motion(true)` snaps all widget springs, scroll springs, ghost bars, and rich-text offsets instantaneously to zero/target.

### 3. Stable Hit-Test (Previous-Frame Geometry)
- `UiState.update` retains the layout and scroll ancestors by widget ID. An immediate `scroll_to` or `scroll_into_view` adjusts the displayed rows before the next click. With `step_anim`, hit testing instead uses the visible spring offset at the last draw. A wheel event arriving with a press cannot move that press onto another row.
- If a host rebuilds its tree after processing input, call `s.remember_layout(new_tree)` before drawing it. Pass `true` as the second argument for an animated draw. Studio uses this after changing the selection or rebuilding the hierarchy.
- Next frame's `surface_at` / `hit_test` tests against frame N-1's geometry so animated or shifting widgets do not thrash or drop clicks.
- Default `strict_prev_hit_test = false` falls back to live geometry only for brand-new widgets absent from frame N-1 (so frame-1 clicks work); set `s.set_strict_prev_hit_test(true)` to require prior-frame visibility.

### 4. Spatial Navigation, Scroll Reveal & DAS/ARR
- `NavLatch.apply_dt` (or `apply_with_repeat`) uses radial hysteresis (`0.35` engage / `0.25` release), dominant-axis cardinal selection, `0.28s` DAS, and `0.09s` ARR. Directions held when `enabled` turns `true` stay suppressed until released.
- Opt into 2D spatial focus with `s.set_spatial_nav(true, SpatialNavConfig {})`.
- `spatial_cost` gates candidates to the forward `60°` cone (`min_cos = 0.50`, relaxed when orthogonal AABB overlap `> 0`) and evaluates `hypot(d_par, 2.5 * d_perp) + 0.5 * d_perp - 6.0 * sqrt(overlap) - 24.0 * align` over scroll-adjusted rects strictly inside `input_root(t)` (the active modal).
- Sliders continue to consume Left/Right for nudging while Up/Down moves focus spatially.
- `scroll_reveal(t, id, margin_px)` moves logical scroll targets minimally to reveal the widget plus `margin_px`; `step_anim` springs `visual_scroll_offset(id)` smoothly toward that target. `scroll_to(id, offset)` snaps both immediately.
- Opt into container focus memory across modal close/reopen with `s.set_remember_root_focus(true)`.

### 5. Brace Rich Text & Data-Driven Glyph Resolution
- Supported tags (8-deep fixed stacks): `{#RRGGBB}...{#}`, `{wave:amp,freq}...{/wave}`, `{shake:amp}...{/shake}`, `{big}...{/big}`, `{small}...{/small}`, `{wait:sec}`, `{speed:mul}...{/speed}`, `{glyph:action}`, `{trigger:id}`, plus `{{` / `}}` escapes.
- Unknown or malformed tags degrade safely as literal text without failing.
- `{glyph:action}` resolves purely through a caller-supplied `GlyphMap` (data table, no runtime dependency on `platform/` or sibling glyph modules). Unmapped actions fall back to `"[action]"`.
- `{shake}` quantizes time into `30 Hz` buckets (`floor(time_s * 30.0)`) hashed with `core.fnv1a_u64` so 60 Hz and 240 Hz match identically.
- `doc.plain_text` holds tag-stripped text (with resolved glyphs) for `myaku ui audit` and accessibility captions.
- `TypewriterState` pauses `3×` on `, ; :` and `6×` on `. ! ?`, honors `{wait}` / `{speed}`, and emits zero-alloc `UiTextEvent.{TypeBlip, Trigger}` values.

### 6. Behind-Camera Waypoints
- `project_waypoint(clip, viewport, options, prev_offscreen)` checks `clip.w <= 0.0`, negates NDC for behind-camera targets (pushing exact center `(0, 0, z, w <= 0)` to NDC `(0, -1)`, i.e., bottom screen edge), and clamps parametrically onto `.Box` or L4 `.Squircle` padded bounds with an `8 px` hysteresis band.

## Exact Lab Showcase Call Sequence

Use this per-frame sequence in a live lab or player demo loop:

```blood
// One-time setup:
let ui = gameui.UiState.new(1)
ui.set_spatial_nav(true, gameui.SpatialNavConfig {})
ui.set_remember_root_focus(true)
// Optional: ui.set_reduced_motion(accessibility.reduced_motion)
// Optional: ui.set_strict_prev_hit_test(true)
let latch = gameui.NavLatch.new()
let glyphs = gameui.GlyphMap.from_bindings([
    gameui.GlyphBinding { action: "confirm", label: "[A]" }
    gameui.GlyphBinding { action: "interact", label: "[X]" }
])
let tip_doc = gameui.parse_rich_text("Press {glyph:interact} {#FFC857}{wave:2,6}Inspect{/wave}{#}{trigger:ping}", 0xE8ECF2, glyphs)
gameui.layout_rich_text(mut tip_doc, gameui.UiTheme.dark(), 240.0)
let tw = gameui.TypewriterState.new()
let text_events: Vec<gameui.UiTextEvent> = []
let hp_bar = gameui.GhostBarState.new(1.0)
let waypoint_offscreen = false

// Per frame (dt_s in seconds, time_s elapsed presentation time):
let tree = gameui.UiTree.new(gameui.UiTheme.dark())
tree.begin_modal("inv.modal", .Fixed { px: 640.0 }, .Fixed { px: 340.0 })
tree.begin_row("inv.body")
tree.set_size(.Fill, .Grow { weight: 1.0 })
tree.begin_scroll("inv.list", .Fill)
tree.set_size(.Grow { weight: 1.0 }, .Fill)
for i in 0u64..12 {
    tree.selectable("inv.item.$i", "Item $i", i == selected, 0.0)
}
tree.end_scroll()
tree.begin_col("inv.detail")
tree.set_size(.Grow { weight: 1.5, min_px: 220.0 }, .Fill)
tree.wrapped_label("inv.tip", tip_doc.plain_text)
tree.button("inv.drop", "Drop Item")
tree.set_size(.Fill, .Intrinsic)
tree.end()
tree.end()
tree.end()
tree.layout(viewport)

// 1. Convert polled InputFrame to UiInput with DAS/ARR + radial hysteresis.
let ui_in = gameui.UiInput.from_frame(polled)
latch.apply_dt(polled, true, dt_s, mut ui_in)

// 2. Route input (stable prev-frame hit-test, spatial nav, scroll reveal) + step springs.
let frame = ui.update_with_dt(tree, ui_in, dt_s)
for action in frame.actions {
    // Handle .Clicked / .Selected / .SliderCommitted / .SliderCancelled here.
}

// 3. Step secondary presentation state (typewriter, ghost bar, offscreen waypoint).
text_events.clear()
tw.step(tip_doc, dt_s, gameui.TypewriterConfig {}, mut text_events)
hp_bar.step(dt_s, ui.reduced_motion)
let wp = gameui.project_waypoint(clip_pos, viewport, gameui.WaypointOptions {}, waypoint_offscreen)
waypoint_offscreen = wp.offscreen

// 4. Emit draw list with retained spring animation + animated rich text.
let cmds = ui.draw_animated(tree)
gameui.rich_text_draw_cmds(tip_doc, detail_x, detail_y, time_s, tw.visible, ui.reduced_motion, 255, mut cmds)

// 5. Audit observations against plain_text (no rich-text markup leakage).
let obs = ui.observe(tree)
```

## Known Limitations

- `UiTree.draw` keeps non-animated exact positions/colors for deterministic pixel-exact tests; call `UiState.draw_animated` to render spring-interpolated hover, press squash, focus fade, and smooth scroll offsets.
- `spatial_nav_enabled`, `remember_root_focus`, and `strict_prev_hit_test` default to `false` to preserve compatibility with existing linear pre-order focus tests and frame-1 click tests.
- `GlyphMap` resolves `{glyph:action}` from caller-supplied data only; automatic device-class tracking and SDL gamepad label queries belong to the separate glyph/platform track.
- `rich_text_draw_cmds` emits a `UiDrawCmd.Glyph` with a code point and scale for each visible glyph. Player, Studio and lab apply the scaled bearings, baseline and dimensions from the same atlas. Complex script shaping and RTL reordering are outside this path.
- `ui_sin_approx` and `ui_atan2_approx` are lightweight pure-IEEE approximations (`< 0.0012` / `< 0.004 rad` error), keeping `pkg/gameui` free of `libm` calls.
