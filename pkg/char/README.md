# Add traversal to a fixed-tick demo

Spawn a kinematic capsule with the same radius and half-height as the controller. For the defaults on a floor at Y = 0, set the center to Y = 0.905. Use a separate collision layer for the player.

```blood
let cfg = myaku_char.CharacterConfig3D {
	move_model: .QuakeSource
	traversal: myaku_char.TraversalConfig { v_air_cap: 0.6, regrab_ticks: 12 }
}
let ctrl = myaku_char.CharacterController3D.new(body, center, cfg)
```

Build one input per tick. Supply world-space axes in the range -1 to 1. Sample the water height and the nearest eligible ladder from the simulation.

```blood
let input = myaku_char.CharacterInput3D {
	move_x: right
	move_z: forward
	move_y: up
	jump_pressed: jump_edge
	crouch: crouch_held
	mantle_pressed: mantle_edge
	traction: if on_ice { 0.05 } else { 1.0 }
	submergence: if in_pool { ctrl.submergence_at(water_y) } else { 0.0 }
	ladder: if grab_held && in_ladder_zone { .Some(ladder) } else { .None }
}
let dt = world.dt()
ctrl.step(mut world, input, dt)
world.step()
```

- Leave `move_model` at `.Direct` for the original movement. With `.QuakeSource`, jump and steer perpendicular to your velocity to gain speed. Send `knockback` once as a velocity change in m/s.
- Hold crouch under a beam. On release, check `ctrl.state.crouch_half_height` for a blocked stand. Use `ctrl.active_half_height() + cfg.radius` for the current center-to-foot distance.
- Move toward a ledge and press mantle. Try a 1 m ledge or a 0.2 m thick fence. Allow overhead clearance for the full `mantle_height` lift. Each tick rechecks the route and landing. Changed geometry can cancel the climb.
- Use `move_y` to swim or climb. Swimming starts at 55% submergence and ends at 30%. For a wall at X = 0.6, use `myaku_char.Ladder3D { top: math.Vec3 { x: 0.6, y: 1.0 }, normal: math.Vec3 { x: -1.0 } }`. Limit the grab zone to the ladder's width and height. Climb up to mantle onto the top. Jump to kick away.
- For 2D, use `CharacterController2D` with a kinematic box, `CharacterInput2D`, and `Ladder2D { x: 0.6, top_y: 1.0, normal_x: -1.0 }`. Omit `move_z`. The box half-height includes its full vertical extent above the center.

For replay, checkpoint the controller and physics world together with `clone_checkpoint()`. Record the input fields or reproduce the same samples. Compare both `state_hash()` values each tick. If you enable causal recording, call `world.reserve_causal(256)` before the first tick.
