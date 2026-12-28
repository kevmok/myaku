# Add fields, a grapple, and a portal pair to a fixed tick

Use Blood 0.0.25. Run `blood test --release pkg/toys` from the workspace root.
The [controller test](field_controller_tests.blood) runs an input tape through a gate and replays it from an attached rope.

## Bind the world

1. Spawn the dynamic rider on layer 2. Put hookable solids on layer 1.
2. At the structural barrier, call `toys.FieldBody3D.bind(scene,id,catalog)` for each participant. Keep the returned values in entity slot order. Rebind after a shape, material, or catalog change.
3. Use one `toys.FieldController3D {}` per rider and portal pair. Keep that value across ticks. A host that schedules the components separately can use `toys.Grapple3D.new()` and `toys.PortalTransit3D.new()`.
4. Place the openings in clear space. Build the surrounding wall from separate colliders. A gate cannot cut a hole through an existing solid.

The binding caches mass, inverse inertia, collision filters, and the catalog's `.Metal` tag. A missing catalog ID disables magnetism. All motion reads check the entity generation.

## Drive a dynamic rider

In this example, `input` is a latched `core.InputFrame` and `aim` is the camera ray direction in world space. Left press fires from the rider's center. Left release or right press drops the hook. The wheel reels in or pays out. For a gamepad, write the trigger difference to `GrappleInput3D.reel` each tick.

```blood
let events = toys.FieldEvents.new(scene.tick(),first_seq)
let command = toys.GrappleInput3D.from_frame(input,aim)
let .Some(sample) = toys.apply_fields3d(mut scene,rider,zones,vortices,magnets) else { return }
let pull = controller.before_physics(mut scene,rider,solids,sample,
	toys.GravityRates3D {},toys.GrappleConfig3D { mask: 1 },command,mut events)
scene.step()
let pass = controller.after_physics(mut scene,rider,gates,solids,mut events)
```

For multiple riders, run all pre-physics calls before the single world step. Then run all post-physics calls. Keep a stable actor order in each phase. Use one shared `FieldEvents` or pass `events.next_seq` to the next buffer in schedule order. Each buffer holds 48 events. Drain `events.items()` before reuse and check `events.overflow`. Preserve the input tick throughout both phases.

Read `pull.tension` in newtons. To draw the rope, iterate `controller.rope.pins()` and call `pin.position(scene)`. The pins run from the rider to the hook. Each pin follows its body's translation and rotation.

Include every hookable body and possible bend in `solids`. Exclude the rider layer from the grapple mask. The solver checks visibility along every span. A clear shortcut removes a bend. For a new bend, the solver searches the padded edges of the blocker's local bounds. Rounded shapes and hulls use that conservative box. An unbound blocker, a plane or terrain obstruction, or a seventeenth required bend releases the rope with `.Obstructed`. A successful portal crossing also releases the rope.

## Configure the pair

```blood
let gates = toys.PortalPair3D {
	a: toys.Portal3D {}
	b: toys.Portal3D {
		pose: phys3.Pose3D { position: math.Vec3.X.scale(10.0) }
		half_width: 1.5
		half_height: 2.0
	}
}
```

Keep both frames fixed during a tick. Local +Z faces out. A body enters from positive Z. Its projected shape must fit both local XY rectangles at the swept center crossing. The mapping applies a local Y half-turn between the two frames. The owner keeps its entity ID, orientation relative to the opening, spin, and remaining travel.

Supply the colliders near both openings in the post-physics `solids` slice. The ghost tests convex shapes and planes using the owner's collision filters. The first remote contact can transmit an impulse before the center crosses. Equal times favor the lower entity slot. Use convex proxies for remote heightfields. The remote solver handles one blocking contact per tick. It does not solve a second stack of resting contacts.

Use `pass.ghost` for the remote pose while the body straddles the gate. Clip the ghost to the positive side of `ghost.clip`. Clip the owner to its own opening. Do not spawn a second body. After the swap, the ghost represents the trailing part on the original side. A reversal during `cooldown_ticks` holds the owner at the exit and removes inward velocity.

## Adapt a kinematic controller

The existing `myaku_char.CharacterController3D.step` writes its pose and clears world velocity. Use the explicit sweep in [the kinematic portal test](portal_tests.blood).

1. Save the rider's pre-move pose. Publish the controller velocity with `scene.set_velocity_quiet` before calling `rope.step`.
2. Divide the returned impulse by `GrappleConfig3D.controller_mass`. Add the vertical change to `ctrl.state.velocity.y` and the airborne horizontal change to `ctrl.state.air_carry_vel`. Let the controller perform its own slide.
3. Publish the post-slide velocity with `set_velocity_quiet`. Call `transit.step_from(mut scene,gates,rider,start,solids,mut events)` before the world step.
4. Copy the resulting position and velocity from `scene.body_motion(rider.id)` into the controller. On crossing, clear the old ground and platform carry. Transform the facing and camera by `gates.mapping(pass.from_a)` and release the rope.
5. Set the kinematic body's world velocity to zero before `scene.step()` to avoid a second move.

The existing slide controller assumes Y-up. For arbitrary gravity, use the dynamic example or feed the frame's rotated up axis to a controller that supports it.

## Set gravity and forces

Give each gravity volume a unique ID. A directional source supplies acceleration directly. A point source pulls toward its target with constant signed acceleration and returns zero at the target. The inward feather blends each priority tier over the lower tiers. Equal priorities share weight. `GravityFrame3D` turns the character and camera independently. Use `controller.gravity.character` and `controller.gravity.camera` as orientation frames. The method leaves rigid-body spin to physics.

Apply each force list once per body in authored order. A Rankine vortex reaches its signed peak force at the core radius. A magnet uses softened inverse-square attraction. Use negative strength for repulsion. For a force away from the center, push the sampled force and world-space offset through `Wrench3D` or `Wrench2D`.

For a planar world, call the independent 2D functions. Set `BodyDef2D.surface` to `.Metal` for magnetic bodies.

```blood
let magnet = toys.Magnet2D { center: math.Vec2.ZERO, strength: 3.0, max_force: 12.0 }
let vortex = toys.Vortex2D { center: math.Vec2.ZERO, core_radius: 2.0, peak_force: 4.0 }
let _ = toys.apply_fields2d(mut planar,id,[],[vortex],[magnet])
planar.step()
```

## Replay a checkpoint

Save `scene.checkpoint()` and a value copy of each controller together. Restore the same authored field lists, bindings, and portal frames. Replay the fixed input frames. Mix `controller.state_hash()` into `scene.state_hash()` with `core.fnv1a_u64` in actor order. Rebuild ghosts and event buffers each tick.

For allocation checks, warm both alternating physics contact buffers after a restore. If causal recording is active, reserve the pending ledger with `scene.reserve_causal` before applying impulses.
