# Level geometry and character metrics

[The greybox package](../pkg/greybox) cooks Y-up geometry in metres. It needs no filesystem, renderer, scene loader or simulation state. Add `Dep { name: "greybox", source: .Path { path: "../greybox" } }` to a sibling package. Its authoring parameters support `std.Json` and `std.JsonSchema`. A host can decode a recipe with `std.json.decode<greybox.CsgParams>(text)?` or inspect `greybox.CsgParams.json_schema()`.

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
