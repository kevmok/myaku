# Upper-body motion

`UpperBodyRig` is an optional fixed-tick layer for an existing `LocalPose`. Run it once on the freshly evaluated pose after locomotion, animation layers and foot IK. Build the final rendering palette afterwards. Keep the base player's transition history unmodified.

## Explorer integration

Bind once at load. The rig owns scratch and can be reused sequentially for actors with the same skeleton and configuration. Each actor needs its own `UpperBodyState`.

```blood
let rig = myaku_motion.UpperBodyRig.biped(skel, myaku_motion.UpperBodyConfig.explorer(60))?
let state = myaku_motion.UpperBodyState.new()
```

For a `LocomotionPreset` named `preset`, the fixed-tick path can be as short as this.

```blood
let _ = preset.step(skel, clips, movement)
let input = myaku_motion.UpperBodyInput {
    tick, root_pos: movement.root_pos, root_rot: movement.root_rot
    speed_mps: movement.speed, gaze_world: .Some(target_world), exertion: 0.35
}
let report = rig.step(skel, mut state, input, [], mut preset.runtime.solved_pose)
myaku_motion.compute_palette(skel, preset.runtime.solved_pose, math.Mat4.IDENTITY, mut palette)
```

For a standalone `AnimStack`, pass its output pose in place of `preset.runtime.solved_pose`. A renderer using a separate model matrix applies the actor transform once. The layer never changes gameplay aim, the actor transform, root motion or foot locks.

## Spaces and contacts

- The rig uses model metres and +Y up. `HumanoidMap.forward` gives the rest facing direction. With +Z forward, anatomical left is +X. World points equal `root_pos + root_rot * (scale * point_model)`. Use a positive uniform `scale`, and give `speed_mps` and `strafe_mps` in model metres per second.
- Before `step`, call `rig.probes(preset.runtime.solved_pose, input)` for optional left and right shoulder sphere casts. The game performs the casts using `origin_world`, unit `direction_world`, `distance_world` and `radius_world`, filtering out the actor. Supply each actual surface point and outward normal as `input.left_wall` or `input.right_wall` of type `Option<myaku_motion.WallContact>`. A miss is `.None`.
- Brushes start at walking speeds from 0.25 to 3.8 m/s. A wider hold range, distance hysteresis and a short gap allowance suppress chatter. A release retains the filtered model-space target and elbow pole while the blend decays. `report.left` and `report.right` expose the weight, engagement, actual hand centre and filtered target. Full contact takes priority over the weapon on that arm.
- For other rigs use `UpperBodyRig.biped(skel)`, or `UpperBodyRig.bind(skel, map, config)` for manual humanoid overrides. Bindings require a non-root spine and a descendant head. Missing torso segments redistribute their shares. The paths to the head and palms must turn rigidly with positive uniform scale.
- A hand joint can rotate to match the wall. The default convention assumes palms facing down in a T-pose and inward when hanging. A mesh bound directly to the forearm uses a virtual palm with no independent wrist rotation. The explorer preset measures it from the Baku hand centres. For other wristless meshes, override `left_palm_model` and `right_palm_model` with elbow-to-palm vectors in the rest model, or use the proportional estimate.

## Motion and replay

`gaze_world` is a point. Reducing `gaze_weight` or dropping the target fades the gaze back to the clip. `breath_weight` scales the additive breathing, useful for clips that already breathe. `exertion` ranges from 0 to 1 and drives rate, depth and clavicle lift. Supply camera angular rates in radians per second and firing impulses through `WeaponInput`. The default weapon arm is the right one.

Replace the empty slice in `step` with that tick's `[myaku_motion.UpperBodyHit]` in stable event order. Each hit specifies a world point, a direction along the incoming blow and a strength. Emit a unit-strength hit or a unit `fire` pulse once per occurrence. The springs carry recovery into later ticks.

The first tick may be any `u64`. Each subsequent call advances exactly one tick. Invalid frames, mismatched poses and out-of-order ticks return `advanced == false` without changing state or pose. Retry the same expected tick with corrected data, or call `state.reset()` on a deliberate discontinuity. For rollback, save `let saved = state` alongside the base player's checkpoint and restore with `state = saved`. Replay with the same bindings, input tape, hits and contacts. `state.state_hash()` includes all dynamic channels, contact history and pole memory. The authored rig and reusable scratch stay outside the checkpoint.

## Verification

Run `blood test pkg/motion/upper_body_tests.blood --release --show-output` from the workspace root. The timing test warms 100 actors and measures 120 ticks each with and without bilateral wall IK. It includes base pose copying, upper-body motion and state hashing. Sphere casts, rendering and GPU work are excluded. The tests also compare the skinned explorer hands with the solver, check a wristed rig, exercise both facing conventions, and replay an interrupted action through a restored checkpoint.

**Observed on Apple M5 Pro, arm64, Blood 0.0.25** — A local release run took 1.52 µs per actor-tick without wall probes and 4.21 µs with two probes and two solves. The guarded and release runs produced matching benchmark hashes on this machine. Timings depend on host load and are informational.
