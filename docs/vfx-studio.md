# VFX Studio

Shipping runtime code (`pkg/world/`, `pkg/draw/vfx_gpu.blood`, `pkg/procgen/vfx_texgen.blood`, `pkg/procgen/vfx_flipbook_gen.blood`) is 100% pure Blood with zero Studio, MCP, Lua, or Baku dependencies. Authoring UI (`apps/studio/`, `apps/lab/studio_vfx*.blood`), CLI audits (`apps/lab/vfx_cli.blood`, `apps/lab/vfx_export_cli.blood`), the lab overdraw pass (`pkg/draw/vfx_overdraw.blood`), `myaku_mcp`/`codemode` (`myaku.vfx.*`), and the offline Baku baker (`recipes/baku/vfx_flipbook.js`) stay strictly outside `myaku-player`.

## Try it

```sh
# 1. Open VFX Floor on a built-in preset or deterministic AuditionTake tick
blood run apps/studio -- --mode vfx --vfx slash.arc_heavy --vfx-tick 6
blood run apps/studio -- --mode vfx --take prefabs/vfx/auditions/swordsman_heavy.json --vfx-tick 37
blood run apps/studio -- --mode vfx --take prefabs/vfx/auditions/water_slash_combo.json --vfx-tick 116

# 2. Validate, format-check, and audit the shipped VFX library
blood run apps/lab -- vfx check --dir prefabs/vfx
blood run apps/lab -- vfx fmt --dir prefabs/vfx --check
blood run apps/lab -- vfx audit --dir prefabs/vfx --json

# 3. Export LuaLS stubs for CodeMode scripts
blood run apps/lab -- codemode lua-stubs
```

Add `--allow-vfx-writes` only when explicitly permitting Studio to save `prefabs/vfx/{recipes,looks,sets}.json`. External edits are detected by BLAKE3 content hashing at a `16 ms` poll cadence (`VFX_POLL_INTERVAL_NS = 16_000_000`, `<= 1 MiB` per file), keeping the last-good VFX live on parse errors and raising an explicit `Conflict` instead of overwriting dirty local state.

## Surfaces

### Studio (`myaku-studio --mode vfx`)

VFX Floor provides **4 peer tabs** sharing one selection, camera, playhead, seed, and undo history:

| Tab | Label | Purpose |
| :--- | :--- | :--- |
| `StackTimeline` | `Stack` | Default view: layer stack (`M`/`S`/`↑`/`↓`/`Dup`/`Del`), integer-tick timeline bars, Simple/Pro sliders (dynamic max bounds), floor backdrop, `60Hz`/`120Hz` rate, and approximate audio map notice |
| `LookKitbash` | `Look` | 6 starter presets, 15 HDR look swatches (including `cinder` and `tidal`) with tone-mapped core/edge chips, and `Set Default Look` |
| `CodeRecipe` | `Code` | Read-only canonical recipe JSON, Blood `library.play(...)` snippet, live uniform sliders, validation errors, and local/disk conflict diff |
| `PatchbayFlow` | `Flow` | Derived 5-column read-mostly routing view (`Rule -> Layer -> Stage -> Feature -> Slot`) with `Structural` (static dependency) vs `Observed` (take firing) badges; auto-collapses the right dock when the center pane would fall below `600 pt` (e.g. `1280×800 @ 1.25×` = `1024 pt`) |

Transport and editing shortcuts on VFX Floor (suppressed while a slider/widget holds capture):

| Shortcut | Action |
| :--- | :--- |
| `Space` | Play / Pause (in `OneShot` at the last tick, seeks to `0` and plays) |
| `,` / `.` | Step back / forward 1 tick (pauses) |
| `L` | Cycle loop mode (`Once` / `Loop` / `Auto`); both `Loop` and `Auto` enforce `period >= rate / 2` ticks (e.g. `30` ticks @ `60 Hz`) |
| `B` | Toggle metric floor grid |
| `F` | Frame default camera |
| `Shift+R` | Restart at tick `0` (keeps seed) |
| `Ctrl+Shift+R` / `Cmd+Shift+R` | Restart at tick `0` and advance seed |
| `Ctrl+Z` / `Cmd+Z` | Undo VFX edit (including `Revert`) |
| `Ctrl+Shift+Z` / `Cmd+Shift+Z` | Redo VFX edit |
| `Esc` | Cancel active slider drag (including `vfx_seed` / `vfx_scrub`) without committing |

Audio cue lane: Audition takes schedule **planned cues** via an onset-compensated forward transport lane (`(prev_tick, cur_tick]`; scrubbing/backward jumps emit 0 cues; `fired_keys` clears on every loop wrap). Surface IDs without a dedicated physical modal model (`surface.water` -> `Glass`, `surface.sand`/`surface.snow` -> `Felt`) are explicitly flagged as an **approximate surface map** (`approximate`).

`Save` requires `--allow-vfx-writes`, is disabled and refused while reload status is `Conflict`, re-hashes disk files right before writing, rejects symlinks on uncanonicalized path components, and rolls back earlier files if a multi-file save fails partway. `Keep Mine` adopts the staged disk version as the accepted baseline so local edits stay dirty until saved and `Revert` restores disk cleanly; `Compare` switches automatically to `Code` and lists concrete `field: mine -> disk` changes plus removed recipes.

| Flag | Default | Description |
| :--- | :--- | :--- |
| `--mode scene\|workbench\|vfx` | `scene` | Opens VFX Floor when set to `vfx` |
| `--vfx PRESET` | `slash.arc_heavy` | Initial preset ID in VFX Floor |
| `--vfx-tick T` | none | Paused deterministic tick (`0..600`) |
| `--take PATH` | none | Workspace-jailed `AuditionTake` JSON |
| `--allow-vfx-writes` | `false` | Permit explicit Save to `prefabs/vfx/{recipes,looks,sets}.json` |
| `--mcp-http 127.0.0.1:PORT` | none | Serve loopback MCP HTTP (`0` picks a free port) |
| `--token-file PATH` | none | Write Bearer token inside the workspace |

### CLI (`myaku vfx` & `myaku codemode`)

Exit codes: `0` success, `1` validation/format/audit/budget failure, `2` usage or invalid arguments.

| Command | Purpose |
| :--- | :--- |
| `myaku vfx check [--dir PATH] [--json]` | Strict decode + schema/budget validation (`prefabs/vfx` default) |
| `myaku vfx fmt [--dir PATH] [--check]` | Canonical deterministic JSON formatting |
| `myaku vfx audit [--dir PATH] [--json]` | Budget, surface-filter, and VRAM audit (`32 MiB` warn / `64 MiB` fail) |
| `myaku vfx export-sheet --recipe ID [--dir PATH] [--look ID] [--out-png PATH] [--out-meta PATH] [--cell WxH] [--fps NUM/DEN] [--frames N] [--tick-rate HZ] [--seed N] [--blend auto\|additive_black\|premultiplied_alpha\|straight_alpha] [--allow-lossy-straight-alpha] [--tone-map filmic\|khronos_neutral\|agx\|none] [--loop] [--flash-audit] [--json]` | Deterministic CPU sprite-sheet PNG + metadata |
| `myaku vfx bundle pack --dir PATH --package-id ID --title TEXT --out PATH [--version VER] [--license SPDX] [--attribution TEXT] [--recipe ID]... [--json]` | Pack content-only `myaku-vfx-bundle` v1 with BLAKE3 checks |
| `myaku vfx bundle verify --file PATH [--json]` | Verify `myaku-vfx-bundle` v1 schema, bounds, and BLAKE3 checks |
| `myaku vfx bundle import --file PATH --dir PATH [--on-conflict error\|replace\|rename] [--rename-prefix PREFIX] [--dry-run] [--json]` | Import bundle into a VFX library directory (`audit_summary` ignored) |
| `myaku codemode lua-stubs` | Emit typed LuaLS stubs from the `OpSpec` catalog |

### MCP (`search`, `describe`, `execute`)

All agent calls go through the 3 MCP tools (`search`, `describe`, `execute`). Run a 1-render orthographic 3×3 sweep (2–9 variants) via Lua inside `execute` with `max_gpu_renders`:

```lua
local res = myaku.vfx.sweep({
  preset = "slash.arc_heavy",
  tick = 6,
  cell_size = 128,
  variants = {
    { label = "arcane_1x", look = "arcane", intensity = 1.0 },
    { label = "frost_1x",  look = "frost",  intensity = 1.0 },
    { label = "ember_15x", look = "ember",  intensity = 1.5 },
  },
})
return res
```

Additional CodeMode ops in `pkg/myaku_mcp/vfx_ops.blood`: `recipes`, `describe`, `validate`, `play`, `remove`, `preview`, `scrub`, `emit`, `patch`, `save`, `inspect`, `audit`, `contact_sheet`, `compare_ab`.

## Limits & Layouts

| Surface | Exact limit / contract |
| :--- | :--- |
| Recipe complexity | `<= 32` layers, `<= 131,072` transient vertices (`8 MiB`), `<= 65,536` sustained particles |
| VFX GPU pipelines | Strictly `2` PSOs (`vfx` + `vfx_decal`); `vfx_overdraw` is lab-only via `init_with_diagnostics` |
| Upload staging | `VFX_PAGE_VERTICES = 12,288` verts/page, `VFX_DECAL_VERTICES = 4,096` verts (`256 KiB`) |
| `std140` uniforms | `VfxVertUniform`: `112 B`; `VfxFragUniform`: `160 B` (`VfxOverdrawUniform`: `160 B`) |
| Fragment samplers | `5` independent slots on `space2`: `scene_depth` (`t0`/`s0`), `base_tex` (`t1`/`s1`), `gradient_lut` (`t2`/`s2`), `motion_tex` (`t3`/`s3`), `refract_tex` (`t4`/`s4`) so `refract` coexists with `motion_vectors` |
| Built-in VFX meshes | `shard`, `droplet` (`teardrop`), and `slash` in [vfx_mesh.blood](../pkg/author/vfx_mesh.blood); non-additive self-occlusion sorts in [vfx_order.blood](../pkg/world/vfx_order.blood) |
| Shader features | 17 flags including Bit 14 (`gradient_by_rgb`), Bit 15 (`refract`), and Bit 16 (`fresnel_rim` cel-shaded dark silhouette + glossy specular highlight; `fresnel_power` in `(0, 15.9375]`, `fresnel_strength` in `[0, 2.55]`) |
| Texture source exclusivity | At most one non-empty source per layer among `mask_path`, `mask_preset`, `tex_recipe`, and `flipbook_preset` |
| Studio VFX Floor bindings | `vfx_audition_bind_textures(mut a, mut r, force)` (via `procgen.prepare_vfx` / `prepare_vfx_procedural` + `bind_vfx_assets`), `vfx_audition_write_lights(a, mut out)` (zero-alloc `world.VfxImpactLight`), and deterministic standalone blade-edge preview for `facing: "blade"` / `"edge"` trails (e.g. `slash.blade_sweep`) |
| Shipped library | `32` recipes (incl. restored `flame.dark_crown`, `slash.blade_sweep`, `impact.ground_crack` + 3-hit water-slash showcase), `15` HDR looks (incl. `cinder`, `tidal`), `4` sets (incl. `water_blade`), `2` audition takes (`swordsman_heavy.json`, 3-action combo `water_slash_combo.json` hitting at ticks `16`, `64`, `112`) |
| `VfxDigest` JSON | `schema_version = 1`, minified `<= 4,096 B` |
| `myaku-vfx-bundle` v1 | `<= 256 KiB` JSON, `<= 24 MiB` total, `<= 16` recipes, `<= 32` looks/sets, `<= 16` textures (`<= 2048 px` side, `<= 8 MiB` each, `<= 16 MP` total); embedded `audit_summary` is never trusted |
| Visibility readback | Default `128×72`; parameterized escalation `256×144` via `capture_visibility_sized` (weapon ID mask only, zero fake VFX IDs) |
| Flipbook + MV contract | `myaku.flipbook/v1`: `columns/rows` in `1..16`, `cell_padding_px >= 2`, linear `Rgba8Unorm` forward flow (`i -> i+1`), neutral `(128, 128, 0, 255)` |
| Hot-path allocations | `step`, `write_batches`, `merge_top6_lights`, `reduce_flash_material`, and `to_bytes` carry `@budget(max_heap_allocs: 0)` after setup; baking, export, bundle I/O, and JSON reload allocate |

## Limitations & Non-Guarantees

- **Photosensitivity screening:** `pkg/observe/flash.blood` emits the mandatory disclaimer `"Screening only; not certification."` It screens tone-mapped SDR captures against ITU-R/WCAG 2.2 luminance and saturated-red deltas and does **not** certify Harding/PEAT compliance.
- **`reduce_flash` envelope:** `world.reduce_flash_material` / `PbrSceneDesc.reduce_flash` is a presentation-only attenuation (compresses `emissive > 1.0` and caps at `1.5`, clamps `burn` channels to `1.0`, scales additive `opacity > 0.65` by `0.65`) and never alters simulation state.
- **Overdraw telemetry:** `pkg/draw/vfx_overdraw.blood` reports *Observed* fragment counts only and never fabricates GPU milliseconds.
- **Offline Baku baker:** [vfx_flipbook.js](../recipes/baku/vfx_flipbook.js) runs strictly offline in Blender/Baku (`ba script recipes/baku/vfx_flipbook.js --root . --params '{"id":"vfx.smoke_bake",...}'`, or `node recipes/baku/vfx_flipbook.js --self-test` for mock verification) inside a disposable scene copy (never modifying the active scene's compositor graph), converting Cycles Vector pass `ZW = (current - next)` (bottom-left Y-up) to top-left forward flow `(-rawZ, +rawW)`. Use the pure-Blood analytic fallback in [vfx_flipbook_gen.blood](../pkg/procgen/vfx_flipbook_gen.blood) when Baku is unavailable (`vfx.smoke_puff_flipbook`, `vfx.fire_tongue_flipbook`, `vfx.water_splash_flipbook`, plus `vfx.water_foam_pack` in [vfx_texgen.blood](../pkg/procgen/vfx_texgen.blood)).
- **Metal test coverage:** `capture_visibility_sized` reuses the existing ID pipelines and is exercised indirectly through `capture_visibility_128x72`; weapon/HUD readability contrast checks and `cell_uv()` padding/flow bounds run as pure-CPU tests on `256×144` buffers and 4×4 atlases.

## Verification & Evidence

| Claim | Level | Verification |
| :--- | :--- | :--- |
| Weapon/HUD `256×144` contrast loss & clipping | Observed | [vfx_readability_tests.blood](../pkg/observe/vfx_readability_tests.blood) |
| Deterministic 4×4 flipbook + forward RG MV + gutter padding | Structural / Observed | [vfx_flipbook_gen_tests.blood](../pkg/procgen/vfx_flipbook_gen_tests.blood) |
| Metal VFX shader parity, Bit 14 `gradient_by_rgb`, `reduce_flash`, MV warp | Observed | [vfx_metal_tests.blood](../pkg/draw/metal_tests/vfx_metal_tests.blood) |
| Shipping isolation (zero `Baku`, Studio, MCP, overdraw in `myaku-player`) | Structural | `tools/package_release.sh --verify` |
| Causal A/B effect deltas | Causal | Requires single-field `VfxEffectKey` diff + repeated matching replay hashes (`observe.eval_causal_diff`) |

```sh
BLOOD_NO_VERDICT_CACHE=1 MTL_DEBUG_LAYER=1 blood test \
  pkg/observe/vfx_readability_tests.blood \
  pkg/procgen/vfx_flipbook_gen_tests.blood \
  pkg/draw/metal_tests/vfx_metal_tests.blood --engine native
tools/package_release.sh --verify
```

See [vfx.md](vfx.md) for the core runtime API, geometry primitives, and shader flags.
