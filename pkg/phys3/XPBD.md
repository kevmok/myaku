# XPBD ropes, cloth, and accessories

`phys3.XpbdWorld3D` advances one fixed tick per call. Positions use meters, masses use kilograms, and forces use newtons. The host supplies pin targets and collision inputs before each tick.

## Scarf and lantern

Build both accessories once. The scarf has two particles per row, starting at the collar. The lantern has a cord and a separate weighted particle for the bob.

```blood
let w = phys3.XpbdWorld3D.new(phys3.XpbdConfig3D { substeps: 8, iterations: 2 })
let left = math.Vec3 { x: -0.1, y: 2.0 }
let right = math.Vec3 { x: 0.1, y: 2.0 }
let scarf = w.add_scarf_strip(left, right, math.Vec3 { y: -0.1 }, 8)
let lamp = w.add_hanging_lantern(math.Vec3 { x: 2.0, y: 2.0 },
	phys3.SoftLanternConfig3D { length: 1.2, links: 6, mass: 0.45, break_force: 18.0 })
```

For each tick, supply world-space collar points and a hook position. Pass `true` as the final argument of `step_with_capsules` or `step_coupled_with_capsules` for moving anchors. The solver interpolates from each pin’s last position across the substeps, matching the capsule motion. The default applies the final target immediately for fixed anchors or teleports. Here `before` and `after` are the previous and current world poses of the chest joint.

```blood
w.constraints[scarf.left_pin].anchor = collar_left
w.constraints[scarf.right_pin].anchor = collar_right
w.constraints[lamp.pin].anchor = hook
let chest = phys3.SoftCapsule3D.from_poses(before, after,
	math.Vec3 { y: -0.25 }, math.Vec3 { y: 0.25 }, 0.12)
w.step_with_capsules([chest],true)
let bob = w.particle_pos(lamp.bob.to_u64())
let tail_left = w.particle_pos(scarf.particles[16].to_u64())
```

The scarf has structural, diagonal, and bend constraints. Its long-range attachments allow 3% slack. The lantern's `links` count includes the final tether, `lamp.hanger`. When that tether breaks, the cord stays attached to the hook and the bob falls free.

## Rope and cloth attachments

`add_lra` adds a long-range attachment to each movable particle in a rest pose. It chooses the nearest zero-inverse-mass particle in the supplied list. The first anchor in the list wins ties. A list without anchors adds no constraints.

```blood
let rope = w.add_rope(hook, math.Vec3 { y: -0.1 }, 12, 0.05, 0.01, 0.0001, 0.02, true)
w.add_lra(rope, 0.02, 0.0)
let cloth = w.add_cloth(origin, 8, 6, 0.1, 0.02, 0.0001, 0.02, true)
w.add_lra(cloth, 0.03, 0.0)
```

The last two arguments are fractional slack and compliance. For a curved or folded rest pose, supply the desired maximum length directly.

```blood
w.add_constraint(phys3.SoftConstraint3D {
	kind: .Tether, a: root, b: tip, rest: 1.5, compliance: 0.0, break_force: 30.0
})
```

A tether pulls only when stretched. Zero compliance gives a hard limit at projection time. Positive compliance permits elastic extension. Later contacts or other constraints can move a particle beyond the limit until the next solve. A particle with zero inverse mass stays fixed unless a pin moves it.

## Tick inputs

| Method | Inputs after the world |
| --- | --- |
| `step_standalone()` | World-space pins only |
| `step_with_capsules(capsules)` | World-space pins and an ordered capsule slice |
| `step_coupled(rigid)` | Rigid colliders and world-space or body-local pins |
| `step_coupled_with_capsules(rigid, capsules)` | Rigid coupling followed by the capsule slice |

For a body-local pin, set `w.constraints[lamp.pin].body = .Some(body_id)` and set its `anchor` to the local offset. Supply the rigid world on every tick. If the body is missing, the solver treats the offset as a world-space target.

A `SoftCapsule3D` has world-space endpoints `a` and `b` and a `radius`. Equal endpoints define a sphere. For motion, set `previous: .Some((old_a, old_b))` or use `from_poses`. A static capsule omits `previous`. For a proxy of a soft segment, `exclude: .Some((id_a, id_b))` skips its own endpoints.

The solver samples linear endpoint motion at each substep. Friction opposes tangential motion relative to the contacting point. Collisions act only on movable particles. The host defines capsule order and supplies any self-collision proxies. Fast motion can cross a particle between samples. Increase the substep count for fast or thin colliders.

## Break events and replay

`Distance`, `Bend`, and `Tether` support `break_force`. A nonpositive value disables breakage. After the last iteration of each substep, the solver breaks a link if `abs(lambda) / (h * h) > break_force`. Here `h` is the fixed tick duration divided by the substep count. The multiplier accumulates across iterations and resets each substep. `constraint_force(i)` reports the last substep's magnitude.

`w.break_events()` returns the latest tick's events in substep order, then constraint order. Each `SoftBreakEvent3D` includes the force at failure, the midpoint, the two particle IDs, and the zero-based substep. Its occurrence uses the tick before increment and the constraint index as `seq`. Scope the occurrence to its soft world when combining event streams.

Append constraints with `add_constraint`. Keep their order and indices stable. A broken constraint retains its slot, skips later solves, and emits once. Read the events before the next tick clears the buffer.

`clone_checkpoint()` copies the world and the latest events. `state_hash()` includes the threshold and broken state. It excludes the event buffer and scratch values that reset before the next solve. Replay the same pin edits, rigid poses, and ordered capsule inputs after restore. Compare hashes after every tick and compare break events separately.

The builders and checkpoint copy allocate storage. The fixed-tick methods have a zero-heap-allocation budget. Run `blood test --release pkg/phys3 -k XPBD` and `blood lint pkg/phys3` to check this code.
