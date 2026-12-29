# Modular 3D VFX

Use this path for slash arcs, sword trails, projectile wakes, bursts and animated sprites. The host consumes typed simulation events, maps an event to an effect and advances that effect once per fixed tick. Rendering the same tick for several cameras leaves its history unchanged. For Studio VFX Floor, CLI audits, MCP 1-render sweeps, bundles, limits, and readability checks, see [vfx-studio.md](vfx-studio.md).

## Preview an effect in Studio

```sh
blood build apps/studio -o .myaku/bin/myaku-studio
.myaku/bin/myaku-studio --mode vfx --vfx-dir prefabs/vfx --vfx-recipe flame.dark_crown --vfx-look cinder
```

The floor opens without loading a level or character. Choose a recipe and look in the left dock. Scrub to a frame to pause, step by one tick, restart, or play at 0.1×, 0.25×, 0.5× or 1×. The timeline runs at 60 Hz. Use Void to isolate the silhouette or Charcoal and Grey to see the floor lighting. Toggle bloom to check the shape beneath the glow. Studio watches `recipes.json`, `looks.json` and `sets.json` in the selected directory. An invalid edit leaves the previous effect visible and displays the error in the dock. Saving a valid edit replaces the effect.

Try `slash.blade_sweep` for a pair of animated socket positions derived from the first arc, `impact.ground_crack` for an expanding decal and spinning shards, or the 3-hit stylized water-slash showcase (`slash.water_arc`, `slash.water_thrust`, `water.heavy_droplets`, `water.impact_splash`, look `tidal`, set `water_blade`, and audition take `prefabs/vfx/auditions/water_slash_combo.json`).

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

## Bind masks, meshes and lights

For layers with assets, prepare the effect and its per-layer textures together. This needs `std.sys.Fs` at load time (`procgen.prepare_vfx_procedural` omits disk I/O) and `draw.Gpu` at upload time. Call `procgen.bind_vfx_assets` again if the renderer is replaced.

```blood
let request = author.VfxPlay { preset: "flame.dark_crown", seed: 83 }
let data = procgen.prepare_vfx(library, request, "prefabs/vfx", 60)?
let first = data.effect.append_batches(mut batches)
let end = batches.len()
procgen.bind_vfx_assets(mut renderer, data.textures, mut batches[first..end])?
let lamps = Vec.with_capacity<world.VfxImpactLight>(draw.PBR_LOCAL_LIGHTS)
```

Clear `lamps` once per frame. Call `data.effect.write_lights(mut lamps)` for each effect, then assign or swap `lamps` into `desc.vfx_lights` (`draw.PbrSceneDesc.vfx_lights`). Allocate `lamps` and `desc.local_lights` during setup so hot-path extraction performs zero heap allocations. Inside `PbrRenderer3D`, `draw.merge_top6_lights` merges transient flashes with authored scene lights, keeping the brightest flashes by peak channel times intensity with stable occurrence-ID ties while authored scene lights retain their slots. On Studio VFX Floor, `vfx_audition_bind_textures(mut audition, mut renderer, force)` and `vfx_audition_write_lights(audition, mut lamps)` wrap these calls for the active recipe or audition take. A layer's `light` takes a linear RGB `color` or a palette `slot`, local `offset`, `intensity`, `range` and a fade `curve`. The flash uses intensity times one minus the sampled curve over the layer duration.

Use `restart_transform(model, seed)` to orient an effect at birth, then `step_transform(model)` on each fixed tick. The layer applies `rotation_deg_xyz` about X, Y and Z in order, then its local `offset`, before the attachment transform. For a `trail` with `facing: "blade"`, supply world-space base and tip positions with `push_blade_edge(base, tip)` at birth and after each step. The pool records both endpoints, so a stationary hilt still produces a sweep. The lower-level API is `TrailPool3D.push_edge`.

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

A `shell` can be an open `cylinder` (also `crown`), `cone`, `hemisphere` (also `dome`) or `world_quad` (also `decal`). Set `radial_segments` and `height_segments` to control tessellation. On a cylinder, `radius_bottom` and `radius_top` set the end radii, and `flare` adds a quadratic bow measured in metres at mid-height. U wraps once and V runs from root to tip. A quad spans twice `radius_bottom` along X and `height` along Z. Use `normal_offset` to lift it and `depth_bias` for the eye-space depth comparison. For uneven terrain, pass the populated vertex slice to `world.conform_decal` after extraction, with an offset and an XZ height query returning `Option<f32>`.

A `mesh` declares `mesh_id`, expanded triangle `vertex_count`, optional `builtin` (`"shard"`, `"droplet"`/`"teardrop"`, or `"slash"` in [vfx_mesh.blood](../pkg/author/vfx_mesh.blood)), optional `scale`, a GLB `path` relative to the recipe directory and a zero-based `primitive`. For generated geometry use `library.play` and register `mesh.vfx_mesh(id)?` with `fx.register_mesh` during setup; built-in meshes are registered automatically by `VfxLibrary.play`. A `mesh_burst` has a `launch` block with the same cone, gravity, drag and size controls as a burst, plus `angular_velocity` in radians per second. Omit its nested `mesh` to use the built-in shard. Each launched copy counts toward the vertex budget.

Non-additive blended layers sort triangles per view inside [vfx_order.blood](../pkg/world/vfx_order.blood) for clean self-occlusion without depth writes. Load-time winding checks mark watertight meshes (`closed_surface`) to render back faces before front faces, and `mesh_burst` instances sort rigid pieces whole far-to-near before sorting triangles within each piece. Open or bowed shells sort far-to-near by centroid depth.

The `scale_curve`, `spin_curve`, `opacity_curve` and `erode_curve` fields select `linear` (default), `ease_in`, `ease_out`, `smoothstep`, `bell` or `knots`. For knots, supply four normalized values in the matching field such as `opacity_knots`. Values are interpolated at evenly spaced times between the two endpoints. For scrolling vertex noise use `style.displace_amplitude` in metres, `displace_scale`, two-component `displace_pan` in UV units per second, and `displace_power` for the V weight. The base stays fixed. Zero amplitude disables displacement.

Set `style.mask_preset` to `wispy_fbm`, `voronoi_cracks` or `cellular_smoke` with optional `mask_seed` and `mask_scale`. Alternatively, `mask_path` loads a PNG or uncompressed linear R8 or RGBA8 KTX2. Opaque grayscale exports use red for coverage. Inline `gradient_stops` give increasing `t`, HDR `rgb` and optional `alpha` values. The loader bakes a 256×1 linear texture and restores the peak RGB in the shader. With `additive` false, an opaque black stop occludes the scene while neighbouring HDR stops feed bloom in the same draw.

For lightning, play `magic.lightning` and call `fx.aim(.Some(hit_position))` as a target moves. `fx.aim(.None)` restores the authored `bolt.offset` from the moving source. A bolt uses 8, 16, 32 or 64 segments and up to eight forks. Set `width` in metres, `roughness` in fractions of the span from 0 to 0.5 and `hold_ticks` to the number of ticks between shape changes. A luminous core and its halo can share the same spine by using the same subdivision and cadence. A zero-length span writes no triangles.

`world.TrailPool3D.new(max_trails, history)` owns preallocated SoA rings. Use `start`, `push_point`, `push_edge(id, base, tip)` (dual-anchor weapon ribbons), `world.step_trails_3d` and `release` with a generational handle. The history records world positions independently of the camera. A teleport starts a new strip. Set `tip_length` in metres to taper width and coverage toward the leading point, including the last point left behind when a projectile hits. Camera strips face the eye per point or use the orthographic view direction. The fixed axis is the strip plane normal. Tubes transport their radial basis by double reflection. Set tessellation to 1 for straight segments or increase it for centripetal Catmull–Rom interpolation.

Beyond arcs, bolts, trails, sprites, bursts, and emitters, `world.VfxGeometry3D` supports `.Shell` (procedural cones/cylinders/spheres/tori via `VfxShellKind`), `.Mesh` (custom triangle lists), `.Decal` (opaque-pass ground/crack quads drawn through the dedicated `vfx_decal` PSO), and `.MeshBurst` (preallocated SoA 3D debris chunks).

U crosses a strip or wraps around a tube. V can follow normalized age, recorded distance in metres divided by `tile_length`, the stretched visible length or each recorded segment. `uv_offset` shifts V. Stored distance keeps the phase of surviving points constant as the ring wraps. For arcs, U follows the sweep and V crosses three radial rows with zero alpha on both edges. `axis_u` points along the angular centre at zero rotation. Positive angles turn toward `axis_v`. The shipped slash uses XY, and ground rings use XZ.

The renderer draws `world.VfxBatch` values in order over the legacy soft particles, inside the HDR scene before bloom and tone mapping. It accepts double-sided triangle lists of 64-byte `world.VfxVertex` records. Supply straight alpha and linear RGB. The shader premultiplies after applying masks. Alpha and additive layers share the prewarmed `vfx` pipeline; `.Decal` layers use the second prewarmed `vfx_decal` pipeline (`2` VFX PSOs total). Vertex uniforms use a `112 B` `std140` `VfxVertUniform` (`view_proj`, `offsets` with eye.xy, `motion`, `displace_opts` with pan, root power and eye.z). Fragment uniforms use a `160 B` `std140` `VfxFragUniform` (adding `mask_opts`: ramp peak, vertical falloff, eye-space depth bias, root fade). Five fragment samplers bind independently on `space2`: `scene_depth` (`t0`/`s0`), `base_tex` (`t1`/`s1`), `gradient_lut` (`t2`/`s2`), `motion_tex` (`t3`/`s3`), and `refract_tex` (`t4`/`s4`). Depth clipping uses the opaque depth texture and the camera's projection coefficients. `soft_fade` is measured in eye-space metres. `ignore_depth` disables clipping.

- `noise`, `uv_distort`, `scroll`, `polar_mask`, `glow`, `spark` and `ribbon` work with no external textures. Scroll clamps U and fades outside the sweep. Polar radii are normalized to the disc, angles are in radians.
- `erode` translates the coverage and burn thresholds together. `band` is the width in mask values. `gradient` reads a horizontal LUT, with a built-in neutral ramp. `posterize` quantizes the mapping.
- Bit 14 (`gradient_by_rgb`, `VFX_GRADIENT_BY_RGB = 16384`) maps max RGB channel density through `gradient_lut` (enabling opaque dark cores with HDR rims in a single draw).
- Bit 15 (`refract`, `VFX_REFRACT = 32768`) samples a dedicated 1:1 scene copy bound to `refract_tex` (`t4`/`s4`), so refraction coexists simultaneously with `motion_vectors` (`t3`/`s3`) on the same draw. Non-additive refraction is skipped under `style_lines`.
- Bit 16 (`fresnel_rim`, `VFX_FRESNEL_RIM = 65536`) adds a cel-shaded dark oceanic silhouette rim and a glossy specular highlight driven by `fresnel_power` (default `2.5`, valid range `(0, 15.9375]`) and `fresnel_strength` (default `0.85`, valid range `[0, 2.55]`), packed into the upper 16 bits of `flags.y`/`flags.z`. Pairing non-additive `fresnel_rim` ribbons/shells with HDR foam burn crests keeps water VFX readable on both dark obsidian floors and bright sunlit stone courtyards.
- After appending the batches, set `texture`, `gradient_lut` and `motion_vectors` to indices from `PbrRenderer3D.upload_texture` (or author one of the mutually exclusive texture sources per layer: `style.mask_path`, `style.mask_preset`, `style.tex_recipe`, or `style.flipbook_preset` — at most one non-empty source per layer — for `vfx_assets.blood` resolution, including `vfx.water_foam_pack` and `vfx.water_splash_flipbook`). Use linear data for LUTs and motion vectors. The writer preserves these bindings.
- `flipbook` uses row-major `columns` and `rows`. The fractional frame blends adjacent cells with half-texel guards and clamps at the last frame. Optional `motion_vectors` uses the same grid, with forward flow from the current frame in RG. Values 0–1 encode signed displacement from −1 to +1 times `max_displacement_px` in base-atlas pixels. Without a bound motion texture, the shader uses ordinary frame blending. Atlases follow the `myaku.flipbook/v1` manifest contract (`cell_padding_px >= 2`, neutral `(128, 128, 0, 255)` flow), generated offline via [vfx_flipbook.js](../recipes/baku/vfx_flipbook.js) (`ba script recipes/baku/vfx_flipbook.js --root . --params '{"id":"vfx.smoke_bake",...}'`, or `node recipes/baku/vfx_flipbook.js --self-test` offline) using a disposable scene copy and converting Blender Cycles Vector pass `ZW = (current - next)` (bottom-left Y-up) to top-left forward flow `(-rawZ, +rawW)`. The pure-Blood analytic fallback lives in [vfx_flipbook_gen.blood](../pkg/procgen/vfx_flipbook_gen.blood) (`vfx.smoke_puff_flipbook`, `vfx.fire_tongue_flipbook`, `vfx.water_splash_flipbook`). See [vfx-studio.md](vfx-studio.md) for Studio authoring, CLI audits, bundles, limits, and `256×144` readability verification.

Existing `Scene3D.vfx` entries use the 48-byte particle renderer. The two outdoor demos project velocity onto the active camera's right and up vectors. Optional fields are `stretch_seconds`, `rotation_rate` in radians per second, `shape` (0 glow, 1 spark, 2 ring), `fade_contrast` (0 linear or an exponent ≥1), `curl_strength`, `curl_scale` and `curl_octaves` (1–4). Only weather allows a negative vertical speed.

## Showcase Library & 3-Hit Water-Slash Combo

`prefabs/vfx/` ships **32 recipes**, **15 HDR looks**, and **4 rule sets** (`swordsman`, `caster`, `ranged`, `water_blade`), including the restored `v0.3.2` flagship looks/recipes (`cinder`, `flame.dark_crown`, `slash.blade_sweep`, `impact.ground_crack`) and the stylized ocean `tidal` water-slash combo:

- `slash.water_arc` — Non-additive sweeping 3D water arc with `fresnel_rim`, `gradient_stops` (deep abyssal blue -> turquoise -> HDR seafoam crest), outer `foam_crest`, flared `water_shell_wake` crown, gravity-arcing `droplet` `mesh_burst`, streaks, and transient aqua flash light.
- `slash.water_thrust` — Forward 3D lance `cone` shell + counter-spinning caustic `crown` collar + additive inner spear + `droplet` jet + thrust flash light.
- `water.heavy_droplets` — Reusable fountain of glossy 3D `droplet` meshes with `fresnel_rim` plus fine spray beads.
- `water.impact_splash` — Caustic ground `decal` pool + flared `crown` splash + animated 4×4 `splash_flipbook` (`flipbook` + `motion_vectors` + `refract` + `fresnel_rim` simultaneously) + `droplet` `mesh_burst` + seafoam flash and impact light.
- `prefabs/vfx/auditions/water_slash_combo.json` — 180-tick @ 60 Hz 3-hit combo take driving `water_blade` against `dummy_0` (`draw.blade`, `swing.water_1`, `swing.water_2`, `swing.water_thrust`, `hit.droplets`, `hit.water_splash`).

## Reproduce the captures

Run from the checkout root on a Mac with SDL3. The optional environment variable writes eight effect PNGs to an existing directory. The Studio host test also writes the standalone floor. The tests also check HDR readbacks, draw ordering, oversized uploads, depth intersections, burn width and motion-vector interpolation.

```sh
tools/cook_shaders.sh --spirv-cross
out=$(mktemp -d)
BLOOD_NO_VERDICT_CACHE=1 MYAKU_VFX_CAPTURE="$out" MTL_DEBUG_LAYER=1 blood test \
  pkg/draw/metal_tests/vfx_metal_tests.blood \
  pkg/draw/metal_tests/vfx_showcase_tests.blood apps/lab/studio_host_tests.blood --engine native --show-output
```
