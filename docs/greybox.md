# Level geometry and character metrics

[The greybox package](../pkg/greybox) builds Y-up geometry in metres. Studio,
the CLI and Code Mode share the same level operations. They validate a proposed
scene before replacing the current one. The geometry kernels have no filesystem
or renderer dependency. A separate walk probe runs the character controller
against a private copy of the collision world.

## Build and walk River Gate

From a project root, use new file names for both outputs.

```sh
myaku level new scenes/blank.json
myaku level example > river.plan.json
myaku level apply --scene scenes/blank.json --plan river.plan.json --out scenes/river.json
myaku metrics audit --scene scenes/river.json
myaku level walk --scene scenes/river.json --from 0,3 --to 0,-4 --ticks 120 --json
myaku studio scenes/river.json
```

The plan cuts a doorway through a wall, carves a channel, raises a bank,
adds stairs and a curved bridge, then scatters props. Its twelve **Structural**
checks measure named fixtures. The **Observed** walk drives a capsule straight
across the bridge and through the opening. It cannot jump or route around a
wall. Success requires ground contact within 10 cm horizontally and 40 cm
vertically of the goal. Use `X,Y,Z` coordinates on stacked floors. A blocked
route exits with status 1. The maximum duration is 600 ticks.

Omit `--scene` on `level apply` to start from a 16 m square floor. Omit
`--out` for a preview, or use `--save` to update an explicit input file.
`myaku level schema` prints the [plan schema](../schemas/level.schema.json).
Plans allow 1–64 operations, up to 256 additions and 256 KiB of JSON.

### Use the mouse

To try the same example interactively, open `myaku studio scenes/blank.json`,
select **Build level**, then **Build River Gate example**. For a layout of
your own, use the tools individually.

1. Pick **Wall**, set **Snap** and drag between endpoints. Click a wall
   with **Door** to cut the opening. A red preview means it will not fit.
   **Block** uses opposite corners. **Stairs** runs from bottom to top.
2. Select **Convert floor to terrain**. Drag **Carve** or **Raise** across
   the ground. Each stroke is one edit. Generated 3D game entry scenes use
   a flat floor, so keep terrain in a separate scene.
3. Click knots for a **Spline path** and change **Lift** for each successive
   knot. Press **Enter** to build. Drag a patch of **Trees**, **Rocks** or
   **Grass** and change the seed for another distribution.
4. Check **Clearance**, then choose **Test walk** and click the ground.
   Move with **WASD** or the arrow keys, jump with **Space** and orbit with a
   right drag. **Esc** returns to editing with the camera and playhead intact.
   Use **Inspect** for [transform and X-ray tools](viewport-tools.md).

### Use an agent

Open the blank scene in Studio or run
`myaku mcp --stdio --scene scenes/blank.json`. Use `describe` on `level.*`
and try this Lua with `execute` in a dry run.

```lua
local edit = myaku.level.apply(myaku.level.example())
local audit = myaku.level.audit()
local walk = myaku.level.walk({start = {x = 0, z = 3}, goal = {x = 0, z = -4}, ticks = 120})
assert(audit.passed and walk.reached)
return {revision = edit.new_revision, checks = #audit.checks, ticks = walk.ticks}
```

A dry run restores the scene. Commit the transaction to keep the edit live.
The agent can then see the same scene in Studio. Use **Save Scene** or an
authorized `myaku.scene.save` call to persist it. The agent walk accepts
up to 512 bodies.

### Plan operations

| Operation | Meaning |
| --- | --- |
| `block` | A box with full dimensions, bottom centre and yaw in degrees. |
| `door` | A through cut in the target wall's local X direction, leaving two sides and a lintel. |
| `stairs` | A flight of up to 64 treads. |
| `csg` | Ordered brush recipe with exact box cells for the scene collider format. The Blood cooker below also produces general convex meshes. |
| `path` | A spline sampled into walkable slabs, with up to 64 knots and 128 segments. |
| `terrain` | A square heightfield with up to 256 cells per side, optionally replacing a floor. |
| `carve` | Smooth a stroke into the heightfield. Negative depth raises it. |
| `scatter` | Place rocks, trees or grass using a seed and minimum spacing. |

### Use the geometry library

Add `Dep { name: "greybox", source: .Path { path: "../greybox" } }` to a sibling package. Its authoring parameters support `std.Json` and `std.JsonSchema`. A host can decode a recipe with `std.json.decode<greybox.CsgParams>(text)?` or inspect `greybox.CsgParams.json_schema()`.

## Check a level

Run these commands from the project root.

```sh
myaku metrics audit
myaku metrics audit --scene scenes/metrics_zoo3d.json --json
myaku sandbox3d --scene scenes/metrics_zoo3d.json
```

The [reference scene](../scenes/metrics_zoo3d.json) has 15 passing checks. Move `door.tight.right` from X = −1.5 to −1.75 in a copy and its clear width drops from 0.80 m to 0.55 m. The default capsule needs 0.71 m. The audit returns exit code 0 on success, 1 for failed checks or invalid scenes, and 2 for command usage errors.

The [lab adapter](../apps/lab/metrics.blood) resolves prefabs and measures static box colliders. Use the following entity IDs to designate fixtures. A level box or plane named `floor` sets the reference elevation to its top, with Y = 0 as the fallback. Use a common yaw for the members of a group. Local +X runs from left to right and local Z runs through the doorway. A missing member, unsupported collider, misaligned opening or scene without recognized fixtures is an error. Other IDs are ignored.

| Entity IDs | Measured geometry | Default requirement |
| --- | --- | --- |
| `door.NAME.left`, `.right`, `.lintel` | Gap between inside faces and clearance below the lintel | ≥ 0.71 m wide and ≥ 1.81 m high |
| `corridor.NAME.left`, `.right` | Gap between inside faces | ≥ 0.71 m |
| `ceiling.NAME` | Underside above floor | ≥ 1.81 m |
| `step.NAME` | Rise above floor and tread along local Z | ≤ 0.40 m rise and ≥ 0.15 m tread |
| `slope.NAME` or `ramp.NAME` | Y component of rotated local +Y | ≥ 0.6427876, about 50° maximum slope |
| `drop.NAME` | Height above the landing floor for flat snap | ≤ 0.12 m |
| `jump.NAME` | Ledge height above floor | ≤ 1.60 m |
| `gap.NAME.left`, `.right` | Clear distance between same-height platforms | ≤ 4.80 m |

These are **Structural** checks against [`CharacterConfig3D`](../pkg/char/lib.blood). Door clearance includes skin on both sides. Jump limits use the unobstructed, constant-gravity envelope at full speed, with no platform carry. The audit does not simulate a route or detect unrelated obstacles. The JSON report includes each fixture ID, metric, measured value, comparison, limit, unit and pass flag. Text rounds to millimetres unless that would conceal a failure.

For custom characters or tools, pass measurements directly. Use the controller's resolved configuration, including its derived slope cosine.

```blood
let report = greybox.audit_metrics([
    greybox.Measurement { id: "arch", metric: .DoorWidth, value: 0.8 },
    greybox.Measurement { id: "arch", metric: .DoorHeight, value: 1.95 }
], myaku_char.CharacterConfig3D {})?
assert report.passed
```

## Cut a doorway

```blood
let wall = greybox.Brush.box(greybox.BoxParams {
    min: greybox.Point3.new(-3.0, 0.0, -0.25)
    max: greybox.Point3.new(3.0, 3.0, 0.25)
})
let opening = greybox.Brush.box(greybox.BoxParams {
    min: greybox.Point3.new(-0.5, -0.1, -1.0)
    max: greybox.Point3.new(0.5, 2.0, 1.0)
    material: "surface.oak"
})
let solid = wall.difference(opening)?
assert solid.mesh.is_watertight() && solid.colliders.len() == 3
if solid.static_boxes("surface.stone") is .Some(bodies) {
    for body in bodies { let _ = world.spawn_body(body)? }
}
```

- `Brush { planes }` intersects 4–64 half-spaces of the form `dot(normal, point) <= distance`. Normals can be oblique or unnormalized. `bake()`, `union(other)`, `intersection(other)` and `difference(other)` produce a `Solid`. A completely removed brush produces empty geometry.
- For multiple edits call `greybox.csg(greybox.CsgParams { base: wall, steps: [greybox.CsgStep { operation: .Difference, brush: opening }] })?`. Steps are ordered. Recipes accept up to 64 edits and 256 convex cells.
- `solid.mesh.positions` contains welded `math.Vec3` positions. Each outward triangle has three `indices`, a flat `normal`, three `uv` pairs and a `material`. A cut face inherits the cutter's material and axes. Split vertices at seams when converting to an interleaved draw buffer.
- `solid.colliders` holds zero-radius `phys3.ConvexShape3D.Hull` values in mesh coordinates. Use `phys3.Pose3D {}` for identity placement in GJK/EPA queries. Convex cells over `phys3.MAX_HULL_VERTS` (32) are partitioned into tetrahedra. The current world-body API supports boxes directly. `static_boxes(surface_id)` returns `.None` if any cell lacks the eight exact axis-aligned corners, keeping bevels and ramps out of box approximations.
- The cooker clips in `f64`, welds within 0.0000001 m, removes shared interfaces and splits T-junctions before rounding to `f32`. Keep coordinates strictly inside ±1,048,576 m. Empty input solids, open boundaries, collapsed triangles and non-manifold edges fail with `greybox.Error`.

### Valve 220 input

```blood
let brush = greybox.Brush.parse_valve220(block, greybox.Valve220Params {
    metres_per_unit: 0.0254
})?
let solid = brush.bake()?
```

Pass one brace-delimited brush block with one [Valve 220 face](https://book.leveldesignbook.com/appendix/resources/formats/map) per line. Entity keys and file I/O belong to the host. For already parsed data, call `Brush.from_valve220(faces, params)` with `ValveFace` records. The three points are [clockwise](https://www.gamers.org/dEngine/quake/QDP/QPrimer.html) when viewed from outside. By default the importer maps (X, Y, Z) to (X, Z, −Y) and uses one metre per unit. Set `z_up: false` for Y-up data. Texture coordinates are in texels, with the face axes, signed scales and offsets applied once. Divide by the texture dimensions for normalized UVs. The rotation field is metadata.

## Sample, carve and scatter

```blood
let frames = greybox.spline(greybox.SplineParams {
    points: [greybox.Point3.new(-2.0, 0.0, -3.0), greybox.Point3.new(1.0, 0.1, 1.0),
        greybox.Point3.new(-2.0, 0.0, 3.0)]
    segments: 64
})?
let carved = greybox.carve_terrain(field, greybox.CarveParams {
    path: [greybox.Point3.from_vec3(f.position) for f in frames]
    radius: 1.4, bed_radius: 0.5, depth: 0.25, smoothness: 0.1
})?
let sites = greybox.scatter(greybox.ScatterParams {
    min_x: -3.0, min_z: -3.0, max_x: 3.0, max_z: 3.0
    radius: 0.4, seed: 87, max_points: 100
})?
for site in sites {
    if site.on_terrain(carved) is .Some(p) { assert p.is_finite() }
}
```

**Frames.** The [camera rail](../pkg/cam/spline.blood) supplies [centripetal Catmull-Rom](https://www.cemyuksel.com/research/catmullrom_param/) positions and tangents at equal arc distances. [Wang's double reflection](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/12/Computation-of-rotation-minimizing-frames.pdf) transports the normal. The binormal is tangent × normal. There are `segments + 1` frames. For a closed path omit the duplicate start point and set `closed: true`. The cooker distributes residual roll to match the seam. `Frame.transport` also works on individual path samples without heap allocation.

**Terrain.** Start with a `phys3.HeightfieldData`. For an authored terrain `t`, pass `author.resolve_terrain_heights(t)` into `HeightfieldData.new` with scale 1, since resolution already applies the authored scale. A single carve point makes a bowl. A polyline follows interpolated Y minus depth. A polynomial smooth minimum blends the bed into the terrain and a smooth shoulder falls off to zero at the outer radius. The result keeps grid spacing, origin and material labels, with row-major metre heights and scale 1. Use the same `carved.heights` for `author.sample_terrain` and visual geometry. To persist the edit set `t.procedural = .None`, `t.height_scale = 1.0` and `t.heights = carved.heights.clone()`. Recompute splats when assigning layers by height or slope.

**Scatter.** [Bridson sampling](https://www.cs.ubc.ca/~rbridson/docs/bridson-siggraph07-poissondisk.pdf) uses a local seeded stream, annulus rejection without trigonometry, an active list and a sparse grid. At fixed attempts the expected cost is linear in the number of points. The minimum spacing applies in XZ after rounding. The result can contain fewer than `max_points` when the active list empties. The default is 30 attempts per active point. The limits are 128 attempts and 65,536 points. `on_terrain` returns `.None` off the grid.

Run `blood test pkg/greybox apps/lab/metrics_tests.blood` for [brush and controller examples](../pkg/greybox/brush_tests.blood) and [scene integration tests](../apps/lab/metrics_tests.blood).
