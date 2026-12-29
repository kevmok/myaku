# VFX Studio

Shipping runtime code (`pkg/world/`, `pkg/draw/vfx_gpu.blood`, `pkg/procgen/vfx_texgen.blood`, `pkg/procgen/vfx_flipbook_gen.blood`) is 100% pure Blood with zero Studio, MCP, Lua, or Baku dependencies. Authoring UI (`apps/studio/`, `apps/lab/studio_vfx*.blood`), CLI audits (`apps/lab/vfx_cli.blood`, `apps/lab/vfx_export_cli.blood`), the lab overdraw pass (`pkg/draw/vfx_overdraw.blood`), `myaku_mcp`/`codemode` (`myaku.vfx.*`), and the offline Baku baker (`recipes/baku/vfx_flipbook.js`) stay strictly outside `myaku-player`.

## Try it

```sh
# 1. Open VFX Floor on a built-in preset or deterministic AuditionTake tick
blood run apps/studio -- --mode vfx --vfx slash.arc_heavy --vfx-tick 6
blood run apps/studio -- --mode vfx --take prefabs/vfx/auditions/swordsman_heavy.json --vfx-tick 37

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
| `myaku vfx audit [--dir PATH] [--json]` | Budget, socket, surface-filter, and VRAM audit (`32 MiB` warn / `64 MiB` fail) |
| `myaku vfx export-sheet --recipe ID [options...]` | Deterministic sprite-sheet PNG + metadata (`--blend auto\|additive_black\|premultiplied_alpha\|straight_alpha`, `--flash-audit`, `--loop`) |
| `myaku vfx bundle pack\|verify\|import [options...]` | Portable content-only `myaku-vfx-bundle` v1 with BLAKE3 checks and conflict policies (`error\|replace\|rename`) |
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
| `std140` uniforms | `VfxVertUniform`: `96 B`; `VfxFragUniform` & `VfxOverdrawUniform`: `144 B` |
| `VfxDigest` JSON | `schema_version = 1`, minified `<= 4,096 B` |
| `myaku-vfx-bundle` v1 | `<= 256 KiB` JSON, `<= 24 MiB` total, `<= 16` recipes, `<= 32` looks/sets, `<= 16` textures (`<= 2048 px` side, `<= 8 MiB` each, `<= 16 MP` total); embedded `audit_summary` is never trusted |
| Visibility readback | Default `128×72`; parameterized escalation `256×144` via `capture_visibility_sized` (weapon ID mask only, zero fake VFX IDs) |
| Flipbook + MV contract | `myaku.flipbook/v1`: `columns/rows` in `1..16`, `cell_padding_px >= 2`, linear `Rgba8Unorm` forward flow (`i -> i+1`), neutral `(128, 128, 0, 255)` |
| Hot-path allocations | `step`, `write_batches`, `merge_top6_lights`, `reduce_flash_material`, and `to_bytes` carry `@budget(max_heap_allocs: 0)` after setup; baking, export, bundle I/O, and JSON reload allocate |

## Limitations & Non-Guarantees

- **Photosensitivity screening:** `pkg/observe/flash.blood` emits the mandatory disclaimer `"Screening only; not certification."` It screens tone-mapped SDR captures against ITU-R/WCAG 2.2 luminance and saturated-red deltas and does **not** certify Harding/PEAT compliance.
- **`reduce_flash` envelope:** `world.reduce_flash_material` / `PbrSceneDesc.reduce_flash` is a presentation-only attenuation (compresses `emissive > 1.0` and caps at `1.5`, clamps `burn` channels to `1.0`, scales additive `opacity > 0.65` by `0.65`) and never alters simulation state.
- **Overdraw telemetry:** `pkg/draw/vfx_overdraw.blood` reports *Observed* fragment counts only and never fabricates GPU milliseconds.
- **Offline Baku baker:** [vfx_flipbook.js](../recipes/baku/vfx_flipbook.js) runs strictly offline in Blender/Baku. Use the pure-Blood analytic fallback in [vfx_flipbook_gen.blood](../pkg/procgen/vfx_flipbook_gen.blood) when Baku is unavailable (`vfx.smoke_puff_flipbook`, `vfx.fire_tongue_flipbook`).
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
