# Gameplay cameras

Keep one set of state per viewport. Advance it once per fixed tick, after physics. A
`CameraSample` uses the same eye, target, up, projection and cut fields as a timeline.

## Platformer

The defaults assume a 320 × 180 logical-pixel viewport with Y increasing downwards.
Set `half_view` in world units at the current zoom. Use a stable foot or body anchor.
The tracker ignores small corrections, holds the takeoff height through short jumps,
and commits a reversal only after the subject travels far enough.

```blood
// Keep tracking and trauma between ticks.
let tracking = myaku_cam.FramingState2D {}
let trauma = myaku_cam.TraumaState.new(42)
let shake = myaku_cam.TraumaConfig.action()
let zone = myaku_cam.FramingZone2D {}

// Per tick. Add trauma from an impact event once.
let centre = tracking.step(zone, myaku_cam.Point2.new(x, y), vx, grounded, hz)
trauma.step(1.0 / hz.to_f32(), shake)
let clean = myaku_cam.CameraSample.gameplay_2d(centre, 1.0)
let view = clean.with_trauma(trauma, shake)
let pixels = myaku_cam.Point2.new(view.eye.x, view.eye.y).pixel_snap(1.0)
```

The result is a centre. Subtract the half-view to obtain the top-left origin. Apply
level bounds and pixel rounding at presentation time. Keep the full precision state
for the next tick. Reset `tracking` on a teleport that should cut instantly.

## Free orbit, lock-on and obstruction

Supply a chest anchor, an input-derived direction **from anchor to eye**, and an
optional opponent position. Pass `.None` when a target disappears or the game
decides to break line of sight. The lock holds short dropouts, then eases back.
The default perspective is 55 degrees vertical at 16:9. For another lens, set the
sample's FOV and pass `perspective_gate(fov_deg, aspect)` to both configs on setup
or resize.

```blood
let arm = myaku_cam.SpringArmState {}
let preview = myaku_cam.ArmPreview {}
let lock = myaku_cam.LockOnState {}
let cfg = myaku_cam.SpringArmConfig {}
let aim = myaku_cam.LockOnConfig {}

// Per tick. Use core.EntityId.invalid() if the layer mask already excludes the hero.
let free = cfg.view(chest, boom)
let desired = lock.step(aim, free, opponent, hz)
let _ = preview.approach(mut arm, world, cfg, desired, hero_id, anchor_velocity, hz)
let result = arm.step_world(world, cfg, desired, hero_id, hz)
let view = result.with_trauma(trauma, shake)
```

Collision takes priority over ideal framing. `result.distance` can be zero. Use
`result.fade` to fade the near subject. When `result.resolved` is false even the
near plane could not fit. Hide the view or choose a fallback camera. The result's
`with_trauma` limits displacement to the clearance left around the near plane.
For a different physics backend, `arm.step` takes two borrowed query callbacks.

The optional preview costs an extra set of probes when moving. Supply the anchor
velocity in world units per second, or zero it during a cut or a change of rig.
It can only shorten the boom. Always run the current tick's obstruction check
afterwards. The probe radius covers the near plane. Extra padding is measured
along the cast to keep a grazing contact from collapsing the boom.

## Interruptible priorities

The highest priority wins. Equal priorities prefer the latest activation tick, then
the lowest stable ID. A zero-duration blend cuts. No active camera gives `.None`
and the next acquisition cuts. Keep `CameraBrain` and `CameraBlend` between ticks.

```blood
let brain = myaku_cam.CameraBrain {}
let blend = myaku_cam.CameraBlend.new()

// Per tick, between rig evaluation and arm.step_world.
let cameras = [
    myaku_cam.VirtualCamera { id: 1 }
    myaku_cam.VirtualCamera {
        id: 2, priority: 10, active: lock.locked, activated_tick: lock_start
        transition: .Blend { duration_ticks: 16, ease: .EaseOut }
    }
]
let active = brain.step(cameras)
let frame = blend.step(brain, if active == .Some(2) { desired } else { free })
let safe = arm.step_world(world, cfg, frame, hero_id, hz)
```

Use a single arm step for the chosen view. For optional free-follow smoothing,
run `CameraRigState.follow` with `RigDamping.action()` before collision.

The selector, framing, lock and arm kernels use fixed-step arithmetic. Angular
swing and shake belong to presentation. Keep rendered samples out of gameplay.
Each state supports copying, JSON checkpoints and allocation-free `state_hash()`.
For a camera replay include blend history, trauma and the arm that processed
the blended frame in the presentation checkpoint.
