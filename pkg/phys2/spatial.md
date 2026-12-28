# 2D spatial queries and collision groups

The host owns the spatial index, visibility polygon, and shadowcaster. Allocate each once. Rebuild them from authoritative inputs after a checkpoint restore. The queries reuse their own scratch buffers. Consume returned slices before mutating the owner.

## SpatialHash2D

```blood
let index = phys2.SpatialHash2D.new(2.0, 32768, 12288, 24576)?
index.rebuild([
    phys2.SpatialItem2D.point(projectile, x, y)
    phys2.SpatialItem2D { id: target, bounds: target_bounds }
])?
index.query_aabb(attack_bounds)?
let targets = index.hits()
```

The constructor takes a positive finite cell size, a power-of-two bucket count, the maximum object count, and the maximum total cell entries. Supply trusted memory budgets. Each point takes one entry. A closed box takes one per cell in the inclusive range `floor(min / size)..=floor(max / size)` on each axis. A maximum exactly on a grid line includes the cell on its positive side. Cell coordinates must fit in `i32`.

Use unique, valid `core.EntityId` values. Input sorted by slot and generation gives a linear rebuild in objects, buckets, and entries. Unordered input also incurs an in-place sort. A rejected batch preserves the previous index. Both `query_point(x, y)` and `query_aabb(bounds)` return exact closed overlaps through `hits()`, sorted by slot and generation. Each ID appears once. Wide queries and heavily colliding buckets fall back to a bounded scan.

### Measured workload

```sh
BLOOD_NO_VERDICT_CACHE=1 blood test --release pkg/phys2 -k '12288 moving objects' --show-output
```

On a 10-core Apple M1 Pro with Blood 0.0.25, five uncached runs measured a median of 0.300 ms per tick. The range was 0.278 to 0.321 ms. Each run timed 64 ticks after one warmup. Each tick moved 9,216 points and 3,072 boxes in a formation, rebuilt the index with the capacities above, and checked all nine IDs in each of 128 neighborhood queries. Each run scattered 1,032,192 entries and passed all 8,192 queries. In a separate timing run, the single-threaded rebuild took about 79% of frame time in this test. The timing excludes rigid-body solving and rendering.

## VisibilityPolygon2D

```blood
let sight = phys2.VisibilityPolygon2D.new(256)
sight.add_loop(perimeter)?
sight.add_segment(a, b)?
sight.compute(eye, bounds)?
let boundary = sight.vertices()
```

Supply finite `math.Vec2` points and an `Aabb2D` with the eye strictly inside it. The four bounds are automatic. Add multiple two-sided perimeters in either winding. The loop closes itself and needs at least three nonzero edges. Call `clear()` before replacing the walls. Reuse the same walls for multiple eyes.

The result has counterclockwise `f64` vertices and an implicit closing edge. The sweep handles shared endpoints, overlapping collinear walls, and interior crossings. It computes the regularized visible area. Zero-length walls and radial spans cast no area shadow. An eye on a wall fails with `OriginOnWall`. Use local coordinates so endpoint differences remain representable in `f64`. The sweep scans active edges at each angular interval and each visible crossing. It reserves eight output vertices per input edge slot, including the four bounds. A capacity error clears the computed boundary.

## Shadowcast2D

```blood
let field = phys2.Shadowcast2D.new(width, height)?
field.compute(opaque, x, y, radius)?
let visible = field.is_visible(tx, ty)
let clear = field.line_of_sight(opaque, x, y, tx, ty)
```

Supply a row-major boolean slice with one value per tile. True blocks light. Each dimension must be in 1 through 65,535. The grid holds at most 16,777,216 tiles. The field includes its origin and uses Chebyshev radius. The scan exposes wall faces at the edge of the visible sector. For a floor target in range, the field agrees with center-to-center line of sight.

Line of sight ignores endpoint opacity and has no radius limit. It returns the same result in either direction. A grazing ray must pass on the same side at every half-cell tie. Out-of-range endpoints return false.

## World2D collision groups

```blood
let a = w.spawn_body(phys2.BodyDef2D { shape: shape_a, group_index: -7 })?
let accepted = w.set_group_index(b, -7)
let reason = w.explain_filter(a, b)
let admitted = reason.allows()
```

Equal positive `i16` groups admit a pair despite the masks. Equal negative groups reject it. Zero or unequal groups use both directional masks. Body-kind and sensor rules still apply. Mask-only picking and casts keep their existing behavior.

Read the group through `w.group_index(id)` or the body snapshot. A stale handle returns `.None` from the getter and false from the setter. Apply edits at tick boundaries. The next step emits any contact changes. Checkpoints retain group values, and group zero preserves existing state hashes.

A Scene2D body can specify `layer` and `mask` as unsigned 32-bit integers and `group_index` as a signed 16-bit integer. Their defaults are 1, 4294967295 and 0. A zero mask rejects all ordinary pairs. A positive group can still admit an eligible pair with matching nonzero indices. Visual-only entities have no collider. Leave all three fields unset on them.

```sh
myaku why --filter floor crate_wood_1 --tick 0
myaku patch crate_wood_1 '{"mask":0,"group_index":-7}' --dry-run
myaku inspect crate_wood_1
```

Pass `--scene PATH` for a different scene. A patch containing `null` clears the corresponding optional field. The lab journals changes under `filter` and reapplies them on undo, redo and reset. Code can update all three values at a tick boundary with `w.set_collision_filter(id, layer, mask, group_index)`.

`why --filter` shows the two current filters and their decision as **Structural** evidence. A mask mismatch includes both directional decisions. The **Observed** line reports the contact manifold from the last completed step, including its point count and sensor status. A filter edit can change eligibility before the next step updates that manifold. An admitted pair can still have no contact. A rejected pair is a successful query.
