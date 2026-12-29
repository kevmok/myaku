# Modular 3D VFX

Use this path for slash arcs, sword trails, projectile wakes, bursts and animated sprites. The host consumes typed simulation events, maps an event to an effect and advances that effect once per fixed tick. Rendering the same tick for several cameras leaves its history unchanged. For Studio VFX Floor, CLI audits, MCP 1-render sweeps, bundles, limits, and readability checks, see [vfx-studio.md](vfx-studio.md).

## Play an effect

Load the three JSON files once during setup with `std.sys.Fs`. A host with packaged assets can call `VfxLibrary.decode(recipes, looks, sets)` with the three UTF-8 strings. Both entry points validate the library and return a `VfxError` with a path and a message on failure.

```blood
let library = author.VfxLibrary.load("prefabs/vfx")?
let fx = library.play(author.VfxPlay {
    preset: "trail.projectile", look: "frost", at: [0.0, 1.2, 0.0], seed: 83
}, 60)?
let batches: Vec<world.VfxBatch> = []
let first = fx.append_batches(mut batches)
```

The tick rate must match the simulation. Use a stable seed derived from the triggering event. Each layer has a separate random stream. For a swing, play `slash.arc_heavy` at its pivot. For an impact, play `impact.spark_burst@heavy` at contact. For a sword ribbon, pass the blade tip to `trail.sword` each tick.

```blood
// Once per simulation tick, even when no frame is presented.
fx.step(projectile_position)

// Once per view after building the usual PbrSceneDesc.
let count = fx.write_batches(draw.vfx_view_3d(desc.camera), first, mut batches)
desc.vfx_batches = std.mem.take(mut batches)
// Submit or capture the PBR frame here, then reclaim the buffers.
batches = std.mem.take(mut desc.vfx_batches)
```

If the scene description persists, append and write directly into `desc.vfx_batches`. Each effect owns a contiguous range starting at its returned index. Keep those indices stable. A draw uses only the populated prefix of each buffer. `step` and `write_batches` have zero-allocation budgets after setup. `count` is the number of triangle vertices written for the effect.

Call `fx.release()` to stop trail samples, attached sprites, pending layers and new births. Keep stepping until `fx.finished()` so trails and particles can fade. One-shot layers expire on their own. Call `fx.restart(origin, event_seed)` on a prewarmed slot to replace the previous history, pending births and targets. Its batch range and texture bindings stay intact. Games that cache compiled layers can use `library.resolve(request)?` and `world.VfxEffect3D.new(layers, origin, tick_rate, seed)`.

## Authoring

- [Recipes](../prefabs/vfx/recipes.json) declare ordered layers. Each selects one geometry and a color slot. `delay_ticks` offsets activation. `seconds` is the duration of an arc or sprite, maximum burst lifetime, trail history lifetime or nominal emitter particle lifetime. A sprite or arc with `attached: true` stays at its final values until release. Emitter `end_slot` optionally changes RGB over each particle's life.
- [Looks](../prefabs/vfx/looks.json) map names to linear HDR RGB triples. Override a recipe's look, scale or intensity per play. An empty look selects the recipe default.
- [Sets](../prefabs/vfx/sets.json) map event names to recipes and semantic attachments. `library.rule("swordsman", "foot_plant", "surface.water")` selects the splash. An exact surface match takes priority over the unfiltered fallback. Resolve `rule.at` to a joint, contact or projectile in the host. Playback and event deduplication stay outside gameplay systems.

To direct a particle burst, set `axis` and the limits `cos_min` and `cos_max` inside `burst`. They bound the dot product between the launch direction and the normalized axis. The defaults `[0,1,0]`, `-1` and `1` cover a sphere. A minimum of zero gives an upward hemisphere. Equal bounds form a ring. The `water.breaker` recipe combines an expanding foam ring, a crown of spray, high droplets and a delayed second ripple. Use `water.splash` for smaller footsteps.

The placement form decodes as `author.VfxPlay`.

```json
{"preset":"fire.campfire","at":[3,4.35,9.65],"look":"ember","seed":488}
```

The optional stage is `system` for an arc, bolt, sprite or trail, `particle` for a burst, or `emitter` for a continuous source. Unknown fields, incompatible stages, absent slots, ambiguous rules and invalid feature combinations fail validation. A recipe can allocate at most 32 layers and 131,072 transient vertices (8 MiB). Trail history accepts 2–256 points, 1–8 subdivisions per gap and 3–16 tube sides.

## Geometry and shading

For lightning, play `magic.lightning` and call `fx.aim(.Some(hit_position))` as a target moves. `fx.aim(.None)` restores the authored `bolt.offset` from the moving source. A bolt uses 8, 16, 32 or 64 segments and up to eight forks. Set `width` in metres, `roughness` in fractions of the span from 0 to 0.5 and `hold_ticks` to the number of ticks between shape changes. A luminous core and its halo can share the same spine by using the same subdivision and cadence. A zero-length span writes no triangles.

`world.TrailPool3D.new(max_trails, history)` owns preallocated SoA rings. Use `start`, `push_point`, `push_edge(id, base, tip)` (dual-anchor weapon ribbons), `world.step_trails_3d` and `release` with a generational handle. The history records world positions independently of the camera. A teleport starts a new strip. Set `tip_length` in metres to taper width and coverage toward the leading point, including the last point left behind when a projectile hits. Camera strips face the eye per point or use the orthographic view direction. The fixed axis is the strip plane normal. Tubes transport their radial basis by double reflection. Set tessellation to 1 for straight segments or increase it for centripetal Catmull–Rom interpolation.

Beyond arcs, bolts, trails, sprites, bursts, and emitters, `world.VfxGeometry3D` supports `.Shell` (procedural cones/cylinders/spheres/tori via `VfxShellKind`), `.Mesh` (custom triangle lists), `.Decal` (opaque-pass ground/crack quads drawn through the dedicated `vfx_decal` PSO), and `.MeshBurst` (preallocated SoA 3D debris chunks).

U crosses a strip or wraps around a tube. V can follow normalized age, recorded distance in metres divided by `tile_length`, the stretched visible length or each recorded segment. `uv_offset` shifts V. Stored distance keeps the phase of surviving points constant as the ring wraps. For arcs, U follows the sweep and V crosses three radial rows with zero alpha on both edges. `axis_u` points along the angular centre at zero rotation. Positive angles turn toward `axis_v`. The shipped slash uses XY, and ground rings use XZ.

The renderer draws `world.VfxBatch` values in order over the legacy soft particles, inside the HDR scene before bloom and tone mapping. It accepts double-sided triangle lists of 64-byte `world.VfxVertex` records. Supply straight alpha and linear RGB. The shader premultiplies after applying masks. Alpha and additive layers share the prewarmed `vfx` pipeline; `.Decal` layers use the second prewarmed `vfx_decal` pipeline (`2` VFX PSOs total). Depth clipping uses the opaque depth texture and the camera's projection coefficients. `soft_fade` is measured in eye-space metres. `ignore_depth` disables clipping.

- `noise`, `uv_distort`, `scroll`, `polar_mask`, `glow`, `spark` and `ribbon` work with no external textures. Scroll clamps U and fades outside the sweep. Polar radii are normalized to the disc, angles are in radians.
- `erode` translates the coverage and burn thresholds together. `band` is the width in mask values. `gradient` reads a horizontal LUT, with a built-in neutral ramp. `posterize` quantizes the mapping.
- Bit 14 (`gradient_by_rgb`, `VFX_GRADIENT_BY_RGB = 16384`) maps max RGB channel density through `gradient_lut` (enabling opaque dark cores with HDR rims in a single draw). Bit 15 (`refract`, `VFX_REFRACT = 32768`) samples a captured scene background when `motion_vectors` is inactive and is skipped under `style_lines`.
- After appending the batches, set `texture`, `gradient_lut` and `motion_vectors` to indices from `PbrRenderer3D.upload_texture`. Use linear data for LUTs and motion vectors. The writer preserves these bindings.
- `flipbook` uses row-major `columns` and `rows`. The fractional frame blends adjacent cells with half-texel guards and clamps at the last frame. Optional `motion_vectors` uses the same grid, with forward flow from the current frame in RG. Values 0–1 encode signed displacement from −1 to +1 times `max_displacement_px` in base-atlas pixels. Without a bound motion texture, the shader uses ordinary frame blending. Atlases follow the `myaku.flipbook/v1` manifest contract (`cell_padding_px >= 2`, neutral `(128, 128, 0, 255)` flow), generated offline via [vfx_flipbook.js](../recipes/baku/vfx_flipbook.js) or with the pure-Blood analytic fallback in [vfx_flipbook_gen.blood](../pkg/procgen/vfx_flipbook_gen.blood) (`vfx.smoke_puff_flipbook`, `vfx.fire_tongue_flipbook`). See [vfx-studio.md](vfx-studio.md) for Studio authoring, CLI audits, bundles, limits, and `256×144` readability verification.

Existing `Scene3D.vfx` entries use the 48-byte particle renderer. The two outdoor demos project velocity onto the active camera's right and up vectors. Optional fields are `stretch_seconds`, `rotation_rate` in radians per second, `shape` (0 glow, 1 spark, 2 ring), `fade_contrast` (0 linear or an exponent ≥1), `curl_strength`, `curl_scale` and `curl_octaves` (1–4). Only weather allows a negative vertical speed.

## Reproduce the captures

Run from the checkout root on a Mac with SDL3. The optional environment variable writes five PNGs to an existing directory. The tests also check HDR readbacks, draw ordering, oversized uploads, depth intersections, burn width and motion-vector interpolation.

```sh
tools/cook_shaders.sh --spirv-cross
out=$(mktemp -d)
BLOOD_NO_VERDICT_CACHE=1 MYAKU_VFX_CAPTURE="$out" MTL_DEBUG_LAYER=1 blood test \
  pkg/draw/metal_tests/vfx_metal_tests.blood \
  pkg/draw/metal_tests/vfx_showcase_tests.blood --engine native --show-output
```
