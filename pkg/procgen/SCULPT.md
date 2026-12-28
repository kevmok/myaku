# Editable 3D geometry

`SdfField` is the gameplay state. It holds a validated flat recipe and an ordered brush log. Distances use metres, Y points up, and negative samples mean solid. `SculptWorld` adds a disposable lattice, a dirty queue and a single reusable output mesh. It has no renderer or physics-world dependency.

## Live island

Start with `let world = procgen.SculptWorld.island(42)`. The grid spans X ±12 m, Y −4 to 8 m and Z ±8 m at 0.25 m pitch, in 72 chunks of 16³ cells. Put water at Y = 0. A camera at (8, 7, 18) looking at (0, 1.9, 0) with a 35° vertical field of view looks through the arch.

Drain the initial meshes and repeat after accepted edits. A caller that keeps CPU copies can use this loop, with `chunks` initially empty.

```blood
let chunks: Vec<procgen.SdfMesh> = []
while world.rebuild_next() is .Some(id) {
    let mesh = world.mesh()
    if id == chunks.len() {
        chunks.push(mesh.to_owned())
    } else {
        chunks[id] = mesh.to_owned()
    }
}
```

For a renderer, upload the view directly before calling `rebuild_next` again. Its lifetime ends on the next mutation. Replace the old mesh even when the new one is empty. Chunk IDs are stable, X-fast, then Y, then Z. Draining a fixed number per frame is safe. Queries see every accepted edit immediately.

`mesh.vertices` holds world-space `position` and outward unit `normal` as `math.Vec3`. `mesh.indices` is a zero-based `Vec<u32>` of outward CCW triangles. Use the numeric `material` and `secondary` as palette slots and interpolate from the first toward the second by `blend`. The island uses 1 for cliff, 2 for turf, 3 for sand and 4 for exposed stone. Map slots to the game's Surface IDs at the host boundary. For a single-material draw path, group triangles by their dominant slot. World-space triplanar texture coordinates work across seams.

```blood
let eye = math.Vec3.new(-4.4, 2.3, 6.9)
if world.field().raycast(eye, math.Vec3.NEG_Z, 15.0) is .Some(hit) {
    let cut = procgen.Brush {
        kind: .Carve, center: hit.point, radius: 1.15, blend: 0.25, material: 4
    }
    let accepted = world.brush(cut)
    // Process accepted edits at fixed-tick boundaries. Drain dirty meshes separately.
}
```

Use `.Fill` to add material. A positive blend width rounds the intersection. `contact_sphere(center, radius)` returns a signed separation and outward normal for push-out. `cast_sphere(origin, radius, direction, max_distance)` and `raycast` normalize direction, report travel in metres and return zero travel on initial overlap. Sphere offsets approximate Euclidean clearance for displaced or intersecting solids. Tracing uses the field's gradient bound, a 0.1 mm field tolerance and a 512-step cap. Very shallow grazing rays or extreme displacement slopes can exhaust the cap and return `.None`. The triangle approximation can differ from the continuous field by a fraction of a voxel.

## Other fields and checkpoints

A recipe is a postfix tree. Each primitive pushes one sample, a unary node modifies the top, and a binary node replaces the last two samples with their result. To make a drilled box with sharp edges, compose a box and a capsule followed by subtraction.

```blood
let recipe = procgen.SdfRecipe { seed: 7, nodes: [
    procgen.SdfNode.Box {
        center: procgen.SdfPoint {}, half: procgen.SdfPoint.new(1.24, 1.26, 1.27), material: 1
    },
    procgen.SdfNode.Capsule {
        a: procgen.SdfPoint { z: -2.0 }, b: procgen.SdfPoint { z: 2.0 }, radius: 0.63, material: 4
    },
    procgen.SdfNode.Subtract {}
] }
let grid = procgen.ChunkGrid {
    origin: math.Vec3.splat(-2.0), cell_size: 0.125, cells: 32, method: .DualContour
}
let field = procgen.SdfField.new(recipe, 128)?
let world = procgen.SculptWorld.new(move field, grid)?
```

These constructors return `Option`. Use `recipe.carve_cave(procgen.CavePath { mouth, end, radius, ... })` to append a seeded chain of editable, smoothly joined capsules. `world.replace_recipe(recipe)` validates the replacement and reapplies existing edits before invalidating all chunks. For a fresh world without those edits, construct a new field.

Save `std.json.encode(world.checkpoint())` or store the typed `SculptCheckpoint`. Restore with `procgen.SculptWorld.restore(checkpoint, grid)`. Replay commands through `world.apply_edit(brush.edit(sequence))` starting at `world.field().revision() + 1`. Invalid data, stale or skipped sequences and exhausted edit capacity leave the field unchanged. The hash includes the recipe, seed, capacity and ordered edits. Mesh resolution, cache and rebuild progress are excluded. The checkpoint version and hash are checked on restore.

## Limits and validation

- A recipe supports up to 256 nodes and 32 simultaneous operands. A field supports up to 4,096 edits. The island reserves 512. The grid allows 1–64 cells per chunk edge and up to 65,536 chunks. All chunks share a resolution. Leave an empty cell around closed solids to avoid clipping at the outer grid boundary.
- Construction reserves scratch for the worst case of four disconnected loops per cell and 18 indices per owned cell. A cached lattice uses eight bytes per padded site, enabled up to `cache_limit` sites (default 1,048,576, hard cap 4,194,304). Larger grids or a zero limit use chunk scratch only. Brush application, queries, hashing and chunk rebuilds allocate nothing after construction. Copying a mesh, serializing, auditing and replacing a recipe are cold operations.
- Surface Nets uses centroid placement. Dual Contouring refines edge crossings and uses a truncated Jacobi solve around the mass point. Both split disconnected crossing loops and choose ambiguities from the shared bilinear face. They only resolve sign changes visible at the chosen pitch. Sub-cell walls, tiny cavities and difficult saddle configurations can need finer sampling.
- For whole-object QA, create `let audit = procgen.MeshAudit.new()` and call `audit.add(mesh)` once per current chunk. Inspect `audit.report().closed()`, `inconsistent_vertices`, edge counts, signed volume and bounds. A single open chunk is expected to have boundary edges.
- Run `blood test pkg/procgen --release --show-output` for the field and mesh tests and the 32³ and 96×48×64 timing probes. Timings exclude renderer upload and cold validation.
