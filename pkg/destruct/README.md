# Destruction geometry and fracture assets

## Try the headless tools

```sh
myaku destruct watertight
myaku destruct bake beam --seed 42 --sites 8 --out beam.mpak
myaku destruct inspect beam.mpak
myaku destruct watertight beam.mpak
myaku asset verify beam.mpak
```

With no input, `watertight` bakes and reads back a 2D plate and a 3D beam in memory.
Give it a recipe to check an authored source or a pack to check the stored fragments.
The command exits 0 on success, 1 on invalid data or an I/O failure, and 2 for invalid arguments.

## Author a fracture

Use `plate`, `box`, `beam` or a JSON file. This example describes an L-shaped plate.
Coordinates are local to the intact object.

```json
{
  "outline": [[0,0], [3,0], [3,1], [1,1], [1,3], [0,3]],
  "options": {
    "seed": 42,
    "sites": 6,
    "surface_id": "surface.oak",
    "cap_negative": "surface.stone",
    "cap_positive": "surface.brass",
    "strength": 4.5
  }
}
```

For 3D, supply an indexed, closed mesh with outward triangle winding. This tetrahedron
has unit volume and a center of mass at (0.5, 0.25, 0.75).

```json
{
  "vertices": [[0,0,0], [2,0,0], [0,1,0], [0,0,3]],
  "triangles": [[0,2,1], [0,1,3], [0,3,2], [1,2,3]]
}
```

```sh
myaku destruct bake wall.json --out wall.mpak --method vacd
myaku destruct bake wall.json --out wall-cut.mpak --seed 7 --sites 12
```

- `--method vacd` keeps just the convex decomposition. The default Voronoi pass
  intersects each convex piece with the same global seeded pattern. Command-line
  counts and seeds override the recipe. Defaults are 8 sites and seed 1.
- The site count (1–64) controls the pattern. A cell can miss the source, cross
  several pieces, or need subdivision to fit a collider. Use the returned part count.
- Material indices 0, 1 and 2 select the source skin and the negative and positive
  sides of a cut. The default catalog supplies the source density. Each bond records
  two shard indices, their edge or face indices, the shared length or area, and
  that measure multiplied by `strength`. Each index starts at zero.
- The 2D baker accepts a simple counterclockwise ring of 3–256 vertices with no
  collinear consecutive edges or repeated closing vertex. It ear-clips the ring and
  removes diagonals where the result stays convex.
- The 3D baker welds duplicate positions, checks directed edge pairs and partitions
  a bounding box along triangle planes. It keeps cells of winding number one and
  checks their volume and center against the source triangles. Limits are 6,144
  input positions, 2,048 triangles, 256 distinct planes and 2,048 intermediate cells.
  Each intermediate hull must fit 32 vertices and 60 faces. Highly detailed meshes
  can exceed these limits. A bake fails on overflow and leaves an existing pack intact.
- Both formats allow up to 256 output pieces. Keep model coordinates near the local
  origin. Features near the relative welding tolerance can collapse and fail validation.

## Runtime API

Keep one `destruct.SliceBudget` per simulation world. Include its value in checkpoints
and its `state_hash()` in the world digest. Both dimensions share one attempt per tick,
including misses. Restore the budget on rollback.

```blood
let beam = destruct.beam3()?
let budget = destruct.SliceBudget.new()
let cut = destruct.CutMaterial { negative: 1, positive: 2, seam: 7 }
let pair = budget.cut3(12, beam, math.Vec3.new(1.0, 0.25, 0.0), 0.0, cut)?
let piece = pair.negative
let mass = destruct.mass3(piece)?
let local = destruct.centered_vertices3(piece, mass.center)?
```

`beam3()` makes a 6 × 1 × 1 beam. `box3(half_x, half_y, half_z, material)` and
`box2(half_x, half_y, material)` accept custom half-extents. The plane or line
equation is `dot(normal, point) = distance`. The negative half keeps the smaller
dot products. A miss or coplanar plane returns `GeometryError.NoSplit`.

`cut2` and `cut3` take convex input and return two closed pieces. They reject
results exceeding 8 planar or 32 spatial vertices. The underlying `slice2` and
`slice3` are pure geometry operations without a tick guard. Their scratch space is
fixed. A cut reuses the same intersection positions on both sides. A 2D edge
starts at its vertex and ends at the next. The new 3D cap is the last polygon
in each half and has the opposite winding of its mate.

Place the fragment at its transformed center of mass and use the first
`piece.count` points in `local` for a centered hull. Iterate `piece.face_count`
faces and each face's first `count` indices for the visual mesh. `mass2` returns
area, center and polar inertia at unit density. `mass3` returns volume and center.
Physics registration and presentation remain with the caller.

## Storage and verification

`bake2`, `bake3`, `bake_mesh3` and `bake_recipe` return a `FractureAsset`.
`pack_fracture` writes three versioned raw chunks into a standalone MPAK v1.
`fracture/meta.json` holds options, counts and source moments.
`fracture/shards.bin` holds the active vertices, boundaries, indices and moments.
`fracture/graph.bin` holds the bonds. Binary integers and IEEE bits are little-endian.

`read_fracture(move bytes)` verifies the manifest, chunk CRC32C and BLAKE3 digests,
padding and lengths. It recomputes topology, moments and adjacency from geometry.
It returns `polygons` or `solids` in cook order and the corresponding `bonds`.
Distribute the cooked bytes to peers for replay. Cross-platform recooking parity
has not been established.

```sh
blood test --release pkg/destruct apps/lab/destruct_tests.blood
```
