# Float a body in Myaku

## Lantern Reach

Use the same length and density units for the body and the water. The default
water density is 1. A level box with density 0.5 settles halfway under calm
water. Bind each dynamic body once after you spawn it.

```blood
let w = phys3.World3D.new(phys3.WorldConfig3D { tick_rate_hz: 60 })
let id = w.spawn_body(phys3.BodyDef3D {
	shape: .Box { half_x: 1.0, half_y: 0.35, half_z: 0.75 }
	position: math.Vec3.Y.scale(0.32)
	material: phys3.Material3D { density: 0.5 }
})?
let .Some(buoy) = toys.Buoy3D.bind(w, id) else { return }
let sea = toys.GerstnerField { level: 0.0, amplitude: 0.15 }
```

Before each physics step, visit the buoys in entity order. Apply each wrench
once. Step the world after you process all bodies. A dry body returns a zero
wrench, so `apply` can return false without waking the body.

```blood
let .Some(load) = buoy.waves(w, sea) else { return }
let _ = load.wrench().apply(mut w, id)
w.step()
```

Use `sea.level`, `sea.amplitude`, and `w.tick().to_f32() * w.dt()` for the
renderer at the same tick. Set the amplitude to zero for a flat lake.
For a current or an inclined plane, call `buoy.forces(w, surface)` with a
`toys.WaterSurface3D` in place of `buoy.waves`.

## Query a plane or a wave

The wet side satisfies `normal.dot(point) <= distance`. Scale the distance
with the normal. A zero normal or an unsupported shape returns `None`.
A dry result has zero displacement and uses the body origin as its centroid.

```blood
let plane = toys.WaterPlane2D { normal: math.Vec2.new(0.25, 1.0), distance: 2.0 }
let .Some(wet) = toys.submerged_2d(body.shape, body.pose, plane) else { return }
let lift = wet.buoyancy(1.0, math.Vec2.new(0.0, -9.8))
```

- Use `submerged_2d(shape, pose, plane)` for circles, boxes, and `Shape2D.Poly`.
  It returns displaced area and wetted perimeter length. For drag, bind a
  `Buoy2D` and call `buoy.forces(scene, toys.WaterSurface2D { plane })`.
- Use `submerged_3d(w, shape, pose, plane)` for spheres, boxes, and hulls
  registered in `w`. It returns displaced volume and wetted surface area.
  Both queries return the world centroid and its offset from the body origin.
  Supply polygon and hull vertices relative to the center of mass.
- Use `eval_gerstner(source_xz, amplitude, seconds)` for a shader vertex.
  Use `sea.sample(world_xz, seconds)` for a world position. The latter inverts
  horizontal displacement and returns height, normal, particle velocity, foam,
  and the source coordinates. The equations follow
  [water_waves.hlsli](../../shaders/src/water_waves.hlsli).
- For a custom footprint, pass body-local probes to
  `sea.hull_surface(pose, probes, seconds)`. The method fits a plane to the
  sampled heights and averages the water velocity. By default, `waves` uses
  the eight box corners, the registered hull vertices, or the sphere center.
  Clipping is exact for the fitted plane. A single plane averages out
  separate crests under a long hull.

## Tune drag and restore a checkpoint

Pass `toys.HydroParams` as the last argument to `waves` or `forces`. Set
`length` to the reference hull length. Adjust `friction` for tangential flow,
`pressure` and `suction` for normal flow, and `linear_speed` for low-speed
damping. Set `slamming` to zero to disable entry impulses.

The solver evaluates drag at each wet edge or face centroid. It samples eight
arc intervals on circles and 32 equal-area patches on spherical caps.
Buoyancy acts opposite gravity at the displaced centroid. The energy limit
scales drag and slamming together. It leaves buoyancy unchanged.

Call one force method per buoy per tick, including dry ticks. Each call
updates the previous wet area and incoming flux for each patch. Copy the buoy
with the world checkpoint and restore both before replay.

```blood
let checkpoint = w.checkpoint()
let saved = buoy
let hash = core.fnv1a_u64(w.state_hash(), buoy.state_hash())
// After speculative steps
w.restore(checkpoint)
buoy = saved
assert hash == core.fnv1a_u64(w.state_hash(), buoy.state_hash())
```

Rebind after a change to the body's mass or collision geometry. Keep the same
water settings and tick inputs during replay. Run `blood test --release pkg/toys`
to check clipping, waves, drag, equilibrium, and rollback.
