# Drive a four-wheel car on a moving track

Use a fixed tick. Step each car once in entity slot order, then call `World3D.step` once.
The car queues the chassis wrench and the reactions on dynamic supports.

```blood
test "drive, drift and release" {
	let scene = phys3.World3D.new(phys3.WorldConfig3D { tick_rate_hz: 60 })
	let road = scene.spawn_body(phys3.BodyDef3D {
		kind: .Static
		shape: .Plane { normal_x: 0.0, normal_y: 1.0, normal_z: 0.0, distance: 0.0 }
		layer: 4
		surface_velocity: math.Vec3.Z.scale(2.0)
	})?
	let pose = phys3.Pose3D { position: math.Vec3.Y.scale(0.66) }
	let body = scene.spawn_body(toys.vehicle_chassis(pose))?
	let car = toys.Vehicle3D.new(body, toys.VehicleTuning3D { mask: 4 })
	let events: Vec<toys.VehicleMiniTurboEvent> = []
	for tick in 0..180 {
		let drift = tick >= 100 && tick < 170
		let steer = if tick == 100 { 0.5 } else if drift { -0.45 } else { 0.0 }
		let input = toys.VehicleInput3D { throttle: 1.0, steer, drift }
		let .Some(result) = car.step(mut scene, input) else { assert false; return }
		if result.mini_turbo is .Some(event) { events.push(event) }
		scene.step()
	}
	assert events.len() == 1 && events[0].occurrence.tick == 170
	let .Some(frame) = scene.body_pose_interpolated(body, 0.5) else { assert false; return }
	for i in 0..4 {
		let .Some(wheel) = car.wheel_pose(frame, i) else { assert false; return }
		assert wheel.pose.position.is_finite()
	}
	assert scene.set_surface_velocity(road, math.Vec3.ZERO)
}
```

- Use +Y up, +Z forward and +X left. Read wheels in front-left, front-right, rear-left, rear-right order. Wheel poses include steering and spin in radians.
- Set `throttle` and `steer` between -1 and 1. Set `brake` between 0 and 1. Use `handbrake` to lock the rear wheels or `hop` to jump.
- Press `drift` with steering to hop and lock the turn. Countersteer to widen the turn. Hold at least 0.65 seconds above 3 m/s with two loaded wheels. Release on the track for a turbo.
- Start with the 1,200 kg chassis and sphere probes. Set `probe: .Ray` for a thin contact. Use metres, seconds and newtons. Set `sticky_force` for extra downforce on the track.
- Give the belt a body-local velocity in metres per second. Contact friction carries the load. Set the velocity to zero to stop the belt.
- Save `scene.checkpoint()` and `car.clone_checkpoint()` together. Restore with `scene.restore(cp)` and assign the saved car. Compare both state hashes. Deduplicate turbo events by body and occurrence.
