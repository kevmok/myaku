# Animation, game feel and gameplay cameras

Myaku v0.3.1 adds reusable Blood packages, an interactive platformer and reproducible Metal review scenes. The [roadmap](roadmap.md#character-course) tracks heavier movement, cinematic inertia and simple knockdown or death as an independent follow-up.

## Play the shrine

From the repository root on macOS, use Blood 0.0.25 with SDL3. The examples and the voice fixture load from this checkout. Movie recording also needs FFmpeg and FFprobe.

```sh
mkdir -p .myaku/bin .myaku/review
blood build --release apps/lab -o .myaku/bin/myaku
.myaku/bin/myaku examples run platformer2d
```

The example starts on a recorded run. Moving or dashing hands control to you and restarts the course.

| Input | What it does |
|---|---|
| A/D or Left/Right | Run |
| W or Up | Jump. Release early for a short hop on a tuned profile. |
| S or Down | Fast fall |
| Space | Dash |
| Q/E | Cycle through Shrine, Precision, Action, Heavy and Floaty. Each starts at the same checkpoint. |
| R | Restart the selected profile |
| P | Return to the authored tape |

The tape keeps the original shrine movement settings so older scene inputs still work. The four derived profiles are opt-in. The shrine maps one world unit to 16 logical pixels.

```sh
.myaku/bin/myaku why hero jump --scene platformer2d --tick 211
.myaku/bin/myaku record platformer2d --ticks 480 --width 960 --height 540 --out .myaku/review/shrine.mp4
```

The first command returns **Observed** provenance for a wall kick. It reads the scene tape. It cannot explain a live play session that was never recorded. A press can produce a ground jump, coyote jump, buffered jump or wall jump. A tick without a launch can still have an active buffer.

## Record the review scenes

Run the following from the same checkout. Omit `--ticks` for the complete authored motion. Standard playback is 60 Hz. One simulated tick produces one frame. A different frame rate retimes the action. The dialogue scene instead follows the PCM sample clock so its default duration stays six seconds.

```sh
for shot in jump-presets gameplay-camera-base gameplay-camera locomotion-base locomotion \
            retarget upper-body traversal recovery dialogue cutout
do
    .myaku/bin/myaku feature-clip "$shot" --width 960 --height 540 \
        --out ".myaku/review/$shot.mp4" --poster ".myaku/review/$shot.png" || exit 1
done
```

| Take | Frames at 60 Hz | What to watch |
|---|---:|---|
| `jump-presets` | 252 | The same held jump, early release and fast fall on all four profiles. Use an integer multiple of 320×180. |
| `gameplay-camera-base` and `gameplay-camera` | 390 | The same desired camera and actor paths through the windbreak, then a lock-on and impact. The reference bypasses wall correction. |
| `locomotion-base` and `locomotion` | 480 | Compare clip warping off and on over the same 360° strafe, planted turn, upper-body action during sprint and stop. |
| `retarget` | 270 | The explorer and a shorter, opposite-facing T-pose courier play the same motion. Check arm swing, rest alignment and stance. |
| `upper-body` | 480 | Gaze, breathing, running aim, recoil, hit reaction and a hand meeting the wall. |
| `traversal` | 600 | Four legs on steps, six on alternating slabs, eight on the inside of an arch. A glowing foot indicates support. |
| `recovery` | 510 | Light nudge, catch step, fall, contact, pose match, rise and return to balance. |
| `dialogue` | 360 | A courier reads a map. Watch the eyes during pauses and the mouth during voiced sounds. |
| `cutout` | 360 | An articulated courier catches and releases a moth. Watch the feet, shadow palette, scarf and motion trails. |

The reference takes are controlled comparisons made in this branch. Both views of each pair use the same inputs and clock. `locomotion-base` keeps the rest of the current pose pipeline active. The camera comparison isolates the camera's obstruction response without changing the world. Visual smoothness still needs human review. A passing capture checks image content, audio, frame count, color metadata and sync.

## Use the packages in a game

### Jump and impact

```blood
let jump = myaku_feel.JumpTuning.snappy_action().derive(60)
let config = myaku_char.CharacterConfig2D {}.with_jump(jump)
```

Both character controllers accept the same derived values. The 2D and 3D sweeps stay separate. Ascent and descent round to whole simulation ticks. The launch speed uses the first finite difference of the parabola so that a held jump reaches its requested height on the chosen apex tick. `precision()`, `heavy_weight()` and `floaty_arcade()` select the other profiles.

For an existing motor, call `ForgivenessState.begin_tick` before the sweep and `finish_tick` with the resulting grounded state. Count the walk-off and press ticks in their respective windows. Freeze both timers during participant hitstop. Use `corner_correction` with a collision query that tests the full lateral and upward motion.

On a confirmed hit emit a `myaku_feel.ImpactEvent` with the original occurrence ID. `ImpactFeel.preset` has four weights. The optional `myaku_feel.impact` adapter applies hitstop only to participants. Warm the stop state for the maximum number of participants. Feed ordered occurrences to a presentation-side `ImpactCursor` for shake and recoil. It rejects duplicate and older IDs. Reset it on an intentional seek. Keep the clean frame for gameplay aim. See the [camera guide](../pkg/cam/README.md) for framing, blends, lock-on and obstruction queries.

### Air dash, magnetism, combat windows and 3D look-ahead

- **Air dash & floor-only resets (`myaku_char`):** Set `dash: myaku_char.DashConfig { max_charges: 1 }` on `CharacterConfig2D` or `CharacterConfig3D` and pass `dash_pressed` in `CharacterInput2D`/`3D`. Leaving `max_charges: 0` keeps legacy controller behavior and `state_hash` unchanged. Charges refill strictly on walkable ground (`step.dash_refilled == true`), never on wall slides; call `ctrl.refill_dash()` for springs or dash crystals.
- **Bullet & pickup magnetism (`myaku_feel`, `caps: []`):** Call `solve_bullet_magnet_2d` / `solve_bullet_magnet_3d` with `BulletMagnetConfig` (scaling `assist_scale` by `core.AccessibilitySettings.aim_assist_scale`) and a borrowed `has_los: core.EntityId -> bool` callback. Targets behind the aim ray or outside the range/cone never invoke `has_los`, multiple aim points on one entity deduplicate, corrections are bounded by `max_cone_deg * assist_scale`, and near-equidistant distinct entities within `tie_margin_deg` return `.AmbiguousTie` without snapping. Use `step_pickup_magnet_2d` / `step_pickup_magnet_3d` with `PickupMagnetConfig`, `PickupMagnetState` (D3 `state_hash`), and a borrowed `has_los: () -> bool` callback for loot attraction and sprint-past snap capture (checks LOS at latch by default; set `cancel_on_los_lost: true` for wall-safe pulls).
- **Forgiving hurtboxes & combat frame windows (`phys2`, `phys3`, `myaku_motion`):** Call `Capsule2D.inset(radius_scale, end_inset)` or `phys3.Capsule3D.inset(...)` to shrink visual colliders into non-inverting torso hurtboxes, and use `phys3.sweep_blade_vs_hurtbox_3d` + `phys3.HitLog16` to match `phys2/combat2d.blood` in 3D. On `myaku_motion.CombatAction`, populate optional `invuln_windows: Vec<TickWindow>` and `telegraph_window: Option<TickWindow>` and query `is_invulnerable`, `is_telegraphing`, `in_startup`, and `is_active` with zero allocations. `CombatEvent.InvulnEntered` / `InvulnExited` emit only when `invuln_windows` is non-empty.
- **3D camera velocity look-ahead (`myaku_cam`):** Step `LookAhead3DState.step(config, anchor, vel, locked_on, tick_rate_hz)` ahead of `SpringArmConfig.view` or `SpringArmState.step_world`. `speed_deadband`, `flip_distance_m` reversal hysteresis, `planar` Y suppression, and `lock_on_scale` keep camera lead steady across jumps, wall pushes, and lock-on transitions.

### Clip locomotion and retargeting

For a biped with Idle, Walk, Run and an optional fourth action clip, construct the preset and joint palette once. The last three lines below belong in the fixed update.

```blood
let rig = myaku_motion.LocomotionPreset.biped(skeleton, clips)?
let palette = myaku_motion.JointPalette.from_skeleton(skeleton)
if action_pressed { let _ = rig.trigger_action(3) }
let step = rig.step(skeleton, clips, input)
myaku_motion.compute_palette(skeleton, rig.runtime.solved_pose, math.Mat4.IDENTITY, mut palette)
```

Use `mapped_biped` if the joint indices are known. `input` carries the actual root pose, local travel direction, speed in metres per second and separate ground samples for the feet. Explicit markers win over fallback alternating contacts. When using unmarked cycles, left stance begins at phase zero.

The preset reserves an upper-body layer in `runtime.stack`. For larger stacks, size `AnimStack.new` at load. Masks cover up to 128 joints. Each slot supports local or mesh space, override or additive blending, a weight and an interruption fade. A sync group follows the leader's marker interval. Use only its playback span to collect footsteps. Apply grounding before publishing the final palette. Read `rig.runtime.solved_pose` for rendering. Keep that result out of the next base transition.

Use the [explorer review](../pkg/lab/locomotion_review.blood) for a complete input tape and directional clip setup. The source asset has a forward walk. The Lab prepares four directional cycles at load. Both takes select the nearest authored direction so the feet still step backwards with warping off. With warping enabled, the runtime refuses orientation changes beyond 90°, adjusts reach against the ground samples and releases root yaw on exit. Inspect `runtime.warp.refused` for an unsupported direction. Procedural gaits supply their own footsteps and bypass clip warping.

The walker and explorer share the [Baku stride recipe](../recipes/baku/biped_actions.js). A walk cycle travels 1.36 m in one second. Its pelvis rises 31 mm as weight passes over each supporting foot. The explorer's run covers 1.50 m in two thirds of a second. In the [outpost](../pkg/lab/outpost_demo.blood), each ankle locks from heel strike until just before the toe rolls (0.32 of a walk cycle or 0.25 of a run cycle). Keep those markers and the playback speeds in sync when rebaking the clips.

`myaku_motion.auto_map_humanoid(skeleton, [])` returns a 56-slot profile. Inspect `map.source(bone)`, `map.joint(bone)`, `facing_known` and `rejected_overrides` before relying on a guess. The mapper recognizes common Mixamo, UE, VRM, Godot, Rigify, Quaternius and KayKit conventions. Missing fingers, twist joints and ambiguous names need review. Pin a slot with `HumanoidOverride`.

For a bake, call `observe.retarget_clip_with_ledger`. Explicit source/target joint pairs take priority. `RetargetConfig.canonicalize_rest` reconciles T/A arm directions and opposite facing. Supply external root velocity only for in-place clips. Check `report.pass()`, missing contacts, reach and slip before accepting an asset. The [regression fixtures](../pkg/observe/retarget_tests.blood) cover different leg lengths, opposite travel, arm silhouettes and spine counts.

### Additional motion

- [Upper body](../pkg/motion/upper_body.md) covers the order of breathing, gaze, weapon recoil and shoulder-probed hand placement.
- [Multi-leg motion](../pkg/motion/multi_gait.md) explains contact queries, gait phases, lockouts and root ownership. The [course](../pkg/lab/traversal_review.blood) uses the same foothold panels for the rendered track and finite collision probes.
- [Physical recovery](../pkg/motion/physical/README.md) covers the 16-body schedule, support assistance, pose matching and recovery boundaries.
- [Faces and dialogue](../pkg/motion/face.md) explains the atlas and four-band speech estimate. For exact mouth closures supply authored cues.
- [2D animation](../pkg/anim2/README.md) covers flipbooks, Aseprite metadata, cutout IK, skinning, secondary motion, sprite color and object picking.

## Verify a checkout

```sh
blood check --frozen
blood lint --frozen
MTL_DEBUG_LAYER=1 blood test --frozen --engine native --all-reaching --release --skip-tag fuzz --timeout 120
blood test --frozen --engine vm --tag fuzz --timeout 120
tools/audit_determinism.sh
tools/package_release.sh --verify
```

The seven tape-driven tests use the VM. Their seeded native counterparts are part of the native run. The audit inspects emitted LLVM IR and forbidden imports. Packaging checks the player symbol list and shipping asset table and exercises both 2D and 3D across working directories. Review movies, voice assets and authoring overlays belong to the Lab.
