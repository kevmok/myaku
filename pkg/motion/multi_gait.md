# Multi-leg gait

`myaku_motion.MultiGait` places and solves 1–64 two-segment legs at a fixed tick rate. The game moves the root, chooses its local up and supplies collision results. The controller returns world-space geometry and contact edges. It has no renderer or physics dependency.

## A robot on the Lab floor

Construct one controller per actor. Replace `.HexTripod` with `.QuadTrot`, `.QuadWalk` or `.SpiderTetrapod` for the other ready-made layouts. The optional arguments to `new` are the tick rate (default 60 Hz) and a uniform size multiplier (default 1). Construction and custom binding can fail with `myaku_motion.MultiGaitError`.

```blood
let gait = myaku_motion.MultiGait.new(.HexTripod)?
```

Keep `gait` across ticks. For a straight path at 0.9 m/s on the world floor, the fixed update is as follows.

```blood
let velocity = math.Vec3.Z.scale(0.9)
let frame = gait.step_plane(myaku_motion.MultiGaitInput {
    tick, root_pos: velocity.scale(tick.to_f32() / 60.0), linear_vel: velocity
})
if frame.advanced {
    let body = math.Mat4.from_rotation_translation(frame.torso_rot, frame.torso_world)
    for i in 0..gait.leg_count() {
        let leg = gait.leg(i)
        // Connect leg.hip_world to leg.knee_world, then to leg.tip_world.
        // Orient the foot pad to leg.normal_world.
    }
}
```

Use `body` for the chassis. The joint positions already include that transform. The default hips sit at ±0.16 m across the body and span ±0.33 m along it. A chassis roughly 0.34 m wide and 0.74 m long covers the mounts. The quadruped rides at 0.56 m and the wider insect and spider layouts at 0.42 m. For smooth display between simulation ticks, interpolate two saved sets of positions.

`root_pos` denotes a point at ground level under the torso. Local +Y points away from the supporting surface, +Z is forward and +X is anatomical left. Both velocities are world vectors, in metres/s and radians/s respectively. Supply the actual root transform every tick, including turns. For a wall at X = 0 with outward normal +X, use this frame and plane.

```blood
let wall = myaku_motion.quat_from_basis(math.Vec3.NEG_Y, math.Vec3.X, math.Vec3.Z)
let frame = gait.step_plane(myaku_motion.MultiGaitInput {
    tick, root_pos: position, root_rot: wall, linear_vel: velocity
}, math.Vec3.ZERO, math.Vec3.X)
```

For a ceiling facing down, use basis `(-X, -Y, +Z)` and the ceiling's world point and normal. Use `reset()` for a teleport or scene cut. The game owns adhesion, gravity and steering across corners.

## Host collision queries

1. Call `gait.probes(input, i)` for each leg before advancing. It returns `.None` for an invalid frame or index. Each `MultiGaitProbes` has three finite world rays named `down`, `outward` and `hook`. They point along local down, radially outward, and back up and inward from beyond a ledge.
2. Cast against the game's surfaces, filtering the actor. Each ray gives `origin_world`, unit `direction_world` and `distance_world`. Populate the matching fields of a `MultiGaitHits` with `.Some(MultiGaitHit { point_world, normal_world })` or `.None`. Reuse a buffer with one triplet per leg. For a plane, `probes.on_plane(point, normal)` fills a triplet.
3. Call `gait.step(input, hits)` once with those triplets in index order. It tries down, outward, then hook. It rejects degenerate normals, faces outside `min_ground_dot`, and points outside the limb's reach at landing. After mid-swing it rechecks the committed landing site. An absent future foothold leaves a reachable stance anchor fixed. A missing landing never produces a plant.

Foot prediction uses `linear_vel + angular_vel × offset` over the remaining swing plus half a stance, capped by `lead_limit_m`. During early swing, splitting a cubic Bézier curve lets a new endpoint preserve current position and velocity. Clearance follows `16 t² (1 − t)²` along local up at lift. Both endpoint slopes are zero. Stance anchors are fixed in world space, so moving platforms require separate support tracking.

## Timing and authoring

Indices alternate left and right, front to rear. Quadrupeds use LF, RF, LH, RH in bits 0, 1, 2, 3. An odd last leg sits on the rear centreline. The following groups share a nominal beat.

| Kind | Lift order |
|---|---|
| `.QuadWalk` | LH → LF → RH → RF |
| `.QuadDiagonalWalk` | LH → RF → RH → LF |
| `.QuadTrot`, `.QuadRunningTrot` | LH + RF → LF + RH |
| `.QuadPace` | LH + LF → RH + RF |
| `.QuadCanter` | LH → RH + LF → RF |
| `.QuadTransverseGallop` | LH → RH → LF → RF |
| `.QuadRotaryGallop` | LH → RH → RF → LF |
| `.QuadBound`, `.QuadHalfBound` | Both hinds, then both forelegs together or staggered |
| `.QuadPronk` | All four together |
| `.HexTripod` | L1 + R2 + L3 → R1 + L2 + R3 |
| `.SpiderTetrapod` | L1 + R2 + L3 + R4 → R1 + L2 + R3 + L4 |
| `.Alternating { legs: n }` | Alternating sides down the body |
| `.Wave { legs: n }` | Rear to front on the left, then on the right |

Copy `gait.settings()` and each `gait.leg_def(i)`, adjust the values, and call `MultiGait.bind(config, defs)?` to author another layout. Keep the perimeter order above for the Newell plane fit. Hips are offsets from the torso centre, feet are offsets from the ground root, and poles are directions in torso axes. For a matching skeleton, build the palette with the torso transform and pass `leg.ik_goal()` to `solve_two_bone_ik`. Use zero chain softness for the closest match at extension.

`phase_offset` specifies lift time in turns and `duty_factor` specifies the stance fraction. Presets shorten the cycle at high travel speeds, except for waves. Set `stride_limit_m` to zero for a fixed period. A cadence change at a cycle boundary preserves the duration of any active swing. At rest the deadzone suppresses tapping. Off-schedule drift can queue a step.

The coordinator prioritizes greater normalized error plus stretch, breaking ties by lower leg index. Bit j of leg i's `lockout_mask` inhibits an ordinary lift of i while j swings. Ordinary lifts preserve at least `leg_count − max_swingers` contacts when available. Legs without support may reach down first. Stretch strictly above 0.94 can bypass these limits and cooldown when a different usable contact exists.

## Outputs and replay

- The first tick may be any `u64`. It seeds contacts silently. Later ticks must be consecutive. An invalid transform, velocity, tick or sample count leaves state unchanged and returns `advanced == false`.
- `contact_mask`, `support_count` and `swinging_mask` describe current support and flight. An unsupported leg can belong to neither set. `lift_mask` and `plant_mask` are edges. Use actor, tick, leg index and edge kind as the occurrence key for effects.
- `blocked_mask` marks waiting requests. `emergency_mask` marks actual override lifts. `miss_mask` records missing or rejected probe results. `unreachable_mask` marks IK clamps. Compare `max_reach_ratio` and `max_miss_m` with the individual pose values.
- `gait.clone_state()` makes an independent checkpoint. Restore it with the same input and contact tape. `state_hash()` covers the layout, clock, swing controls, support, torso spring, knee pole history and cached joint positions. Setup and cloning allocate. Probing, stepping, resetting and hashing have zero-heap budgets.

Run `blood test pkg/motion/multi_gait_tests.blood --release` from the repository root for the gait tests.
