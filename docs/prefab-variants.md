# Prefab variants and scene merges

A v2 prefab derives from one prefab by ID. A v1 prefab still defines a complete body.
Both live in `prefabs/*.json` and work in the same v1 scene. Existing files need no
migration. The [prefab schema](../schemas/prefab3d.schema.json) describes both formats.

## Try a variant

Keep the shipped [oak crate](../prefabs/crate_oak.json) and add
`prefabs/crate_steel.json` alongside it.

```json
{
  "schema_version": 2,
  "id": "crate_steel",
  "derives": {
    "base_prefab": "crate_oak",
    "overrides": [
      {"node": "root", "surface_id": "surface.brushed_steel", "mass": 18}
    ],
    "pack_overlays": [
      {"id": "winter", "overlay_rank": 4, "overrides": [{"mass": 20}]}
    ],
    "local_overlay": [{"mass": 21}]
  }
}
```

Save this scene as `scenes/yard.json`.

```json
{
  "schema_version": 1, "name": "Yard", "tick_rate": 60,
  "gravity_x": 0, "gravity_y": -9.81, "gravity_z": 0,
  "entities": [
    {"id": "box", "prefab": "crate_steel", "x": 0, "y": 2, "z": 0, "mass": 22}
  ],
  "springs": [], "ball_sockets": []
}
```

Run these commands from the project root.

```sh
myaku explain box.mass --scene scenes/yard.json
myaku patch-3d box '{"mass":null}' --scene scenes/yard.json --dry-run
myaku replay-3d --scene scenes/yard.json --ticks 12 --verify-checkpoint
```

The explanation marks the scene's 22 kg as resolved, then shows 21 kg from the
project, 20 kg from `winter`, 18 kg from the variant and 6 kg from `crate_oak`.
The preview reports `EditImpact.InPlace`. Replace `--dry-run` with `--save` to remove
the scene override. The next explanation resolves to 21 kg. To change variants
and clear the instance mass in one edit, use `'{"prefab":"crate_oak","mass":null}'`.

## Read the LIVRPS stack

`myaku explain ENTITY.FIELD` shows the layers that have a value for that field,
strongest first. Its evidence is structural. No simulation has to run.

| Rank | Source | How it wins |
| --- | --- | --- |
| 0 | Scene instance | A property of the placed entity |
| 1 | Local project overlay | `derives.local_overlay` |
| 2 | Pack overlay | Higher `overlay_rank`, then lexicographically greater pack ID |
| 3 | Variant | `derives.overrides`, from leaf toward root |
| 4 | Nested instance | A containing prefab sets an exposed property on a part |
| 5 | Keyed feature | Additive defaults, with one owner per node and field |
| 6 | Base prefab | The complete v1 definition |
| 7 | Unified Surface | The resolved surface supplies contact, visual and audio defaults |

Each override targets `root` unless it names a node. Write only the fields that
change. Supported fields are `kind`, `shape`, `mesh_path`, `surface_id`, `half_x`,
`half_y`, `half_z`, `radius`, `mass`, `friction`, `restitution`, `visual_only`,
`visible`, `scale_x`, `scale_y` and `scale_z`. In a variant, an omitted field
inherits. Setting `friction` or `restitution` to `null` explicitly selects the final
Surface default, bypassing weaker prefab contacts. Zero is a real value. In an
instance patch, `null` clears the instance override and reveals the next layer.

The loader reads all definitions, compiles the graph and validates the flattened
bodies before simulation. A child can itself be a base. Equal opinions from the
same pack and rank resolve toward the leaf. Pack overlays are local data in the
definition. There is no remote pack installation step.

## Nest and expose a part

Add `prefabs/wheel.json` and `prefabs/cart.json` as separate documents.

```json
{
  "schema_version": 2,
  "id": "wheel",
  "derives": {
    "base_prefab": "crate_oak",
    "overrides": [{"shape": "sphere", "radius": 0.35}],
    "exposed": ["friction"]
  }
}
```

```json
{
  "schema_version": 2,
  "id": "cart",
  "derives": {
    "base_prefab": "crate_oak",
    "nests": [
      {"node": "left", "prefab_id": "wheel", "overrides": [{"friction": 0.4}]},
      {"node": "right", "prefab_id": "wheel"}
    ],
    "features": [{"id": "grip", "overrides": [{"node": "left", "friction": 0.5}]}],
    "overrides": [{"node": "left", "friction": 0.3}]
  }
}
```

Place `cart`, `cart/left` and `cart/right` as separate entities with their own
transforms and stable scene IDs. A reference to `cart` creates just the root.
A joint refers to the placed entity ID. For example, add
`{"id":"wheel_l","prefab":"cart/left","x":1,"y":1,"z":0}` to the entity array.
`myaku explain wheel_l.friction --scene scenes/yard.json` shows the winning 0.3
above the nested 0.4, feature 0.5 and oak Surface default.

Each nested node name uses letters, digits, underscores or hyphens. `root` is
reserved. Nested paths compose with `/`. Scene instances and containing prefabs
can override only exposed fields. An omitted `exposed` inherits the parent's
list, initially all fields. An empty array permits none. A derived prefab may
still change its own root fields. `removed_nodes` removes inherited paths and their
descendants. Missing targets and overrides stranded by removal produce
`OrphanedOverride`. Repair tools can call `PrefabLibrary.parse_for_repair` and
inspect `quarantine` for the owner and original typed patch. Normal loading fails
until the target is repaired. `VariantCycle` reports the reference chain,
`UnknownBase` identifies a missing dependency and `VariantTooDeep` limits
derivation and nesting to 16 edges. Each expanded prefab permits up to 1,024 nodes.

## Apply an edit in the lab

The lab and player allocate bodies in ascending order of placement
`(overlay_rank, scene_index, entity_id)`. The optional placement rank defaults to
zero and is independent of a pack's field precedence. The authored array stays in
place. Decorative entities have no physics handle.

`Sandbox3D.apply_author_edit` checks the revision and stages the validated change.
Dry runs, commits, undo and redo share the same classification.

| Impact | Example | Live behavior |
| --- | --- | --- |
| `InPlace` | Change mass, Surface, extents, pose or visibility | Keep the body and joints. Resizing recomputes density for the authored mass. |
| `Respawn` | Switch a box to a sphere, change body kind or toggle `visual_only` | Retire the old body handle and rebind its joints. Keep the scene ID, selection and picking ID across body replacement. |
| `Structural` | Spawn or remove an entity | Update membership and retain unrelated handles. |

At a tick boundary, a successful receipt includes any `EntityRemap` entries with
the old and new optional handles. During a paused, partially executed tick, a
respawn or structural edit returns `queued = true` and leaves the revision intact.
The next `begin_tick` commits it and records the result in `boundary_edit`.
One edit may be pending. A failed edit leaves live state and edit history intact.

## Use Git's three-way merge driver

Register the driver once in each checkout that has `myaku` on its PATH.

```sh
git config merge.myaku.name 'Myaku semantic scene merge'
git config merge.myaku.driver 'myaku merge-scene %O %A %B %P'
```

Add the following rule to the project's `.gitattributes`.

```gitattributes
scenes/*.json merge=myaku
```

Git supplies the base, ours, theirs and logical scene path in that order.
The logical path locates the project's prefab directory. On success the driver
atomically replaces only `%A` and exits 0. A no-op retains its original bytes.
A conflict, invalid document, dangling joint or missing prefab returns 1 and
leaves the inputs untouched. Bad arguments return 2.

The driver matches 2D and 3D entities, joints, lights, custom surfaces, scatter
layers and VFX emitters by ID. Independent property edits combine even after a
one-sided reorder. Other arrays merge as whole values. Concurrent additions
follow their closest surviving predecessor, preserving each side's order with
ours first at a tie. Divergent edits to one field, conflicting additions of an
ID, deletion against modification and incompatible orders require a decision.
The diagnostic includes the path, reason and values, for example
`entities.box.mass` with `edit/edit`. Git retains the three stages for inspection
with `git show :1:scenes/yard.json`, `:2:` and `:3:`. Resolve the file and stage it
with `git add scenes/yard.json`.
