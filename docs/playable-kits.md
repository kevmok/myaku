# Create a playable game

The v0.3.3 tools include the CLI, player, Studio and a copy of the Blood
simulation packages used by generated games. Run `myaku --version` to check
which build is on your path. To work from a checkout,
[build the three executables](#build-from-a-checkout) in one directory.

## First five minutes

```sh
myaku new lantern --template topdown2d
cd lantern
myaku play
```

Walk north from the entrance, then east to the lantern. Press **E** when the
pickup prompt appears. The embers cost a heart. Dying sends you back to the
entrance with your lantern. Light the seal across the bridge, break the urn
for brass and open the chest. Press **P** to pause, **R** to restart and
**Esc** to quit. Run the recorded route with the window closed.

```sh
myaku play --headless
myaku studio
```

A fresh game records one death and one respawn, keeps the lantern, crafts a
key and earns 20 XP. The winning tick is 494. In Studio, use **Markers** to
select the lantern and nudge it right. Play the recording with **Space**,
then save the starting layout. Run the headless check again to see whether
the same route still works. For a separate version that leaves the original
untouched, [make a local mod](local-plugins.md#give-a-game-its-first-mod).

## Choose a starter

Run `myaku new --list` or use `myaku new NAME --template KIT`. The existing
`2d` and `3d` choices still create minimal projects. Use **WASD**, the arrow
keys, D-pad or left stick to move. The gamepad south, west and east buttons
correspond to **Space**, **E** and **Shift** by default.

| Kit | Game | Goal and controls |
| --- | --- | --- |
| `topdown2d` | Lantern Crypt | **E** interacts, **Space** slashes and **Shift** dashes. Light the seal and reach the chest. |
| `platformer2d` | Moonlit Cedar Shrine | Hold **Space** for a higher jump, **Shift** to dash. Collect gems and reach the gate. |
| `character3d` | Cinder Crown | Survive three waves. **Space** slashes, **Shift** dodges, **E** spends two sparks for a healing burst. Shards two and five each add a gold heart. |
| `toy2d` | Bell Garden | Roll through all three bells and boost with **Space**. |
| `arcade2d` | Comet Watch | Dodge left and right and hold **Space** to clear the drones. |
| `sandbox3d` | Breakwater | Face a target, throw the ball with **Space** and recall it with **E**. |
| `cozy3d` | Honeybell Hollow | Press **E** near seeds to gather them, then plant all three plots. |

## What to edit

- `game.json` selects the kit, entry scene, `entry_module` (`src/main.blood`),
  `dimension` (`"2d"` or `"3d"`), `assets_manifest` (`assets.manifest.json`),
  window and 60 Hz tick rate.
- `assets.manifest.json` declares the project asset graph (`game.json`,
  `actions.json`, `scenes/main.json`, `scenarios/*.json`, fonts, and content
  tables) with explicit `depends_on` edges verified by
  `author.verify_project_asset_manifest` and packed by release builds.
- `scenes/main.json` holds editable geometry and named markers. Keep names
  such as `hero`, `lantern` and `guard_0_start` when moving them. Use
  [2D Studio](studio-2d.md) for sprite and marker views. In a 3D kit, **Game**
  replays the player view, **Inspect** exposes scene entities, and **Build**
  adds geometry. The three 3D games use a flat floor. Create a sibling
  [level](greybox.md) to sculpt a heightfield.
- [`actions.json`](action-map.md) maps inputs to stable 32-bit action indices.
  Rebind a key or button while retaining the action's identity.
- Lantern Crypt reads seven files across five [gameplay tables](gameplay.md).
  Try changing the reward amount in `content/quest/crypt.json` to 60. The
  thresholds in `content/curve/levels.json` then take the hero to level 3.
  Keep every possible brass drop in `content/loot/urn.json` large enough to
  pay for `content/recipe/key.json`.
- `scenarios/play.json` is the winning input recording. `scenarios/smoke.json`
  checks scene structure and stepping. Use the play recording to check game rules.
- `schemas/` and `.vscode/settings.json` provide editor completion.
  `myaku schema all` refreshes the full schema set. Use `--out DIR` for
  a separate copy.
- `package.blood` lives at the project root alongside `src/main.blood` and
  `package.lock`. Projects scaffolded from an installed Myaku bundle (or with
  `--sdk DIR`) write `myaku.toolchain.json` pinning an immutable, digest-verified
  SDK under `$MYAKU_HOME/sdks/<version>-<digest12>/` (with no copied `engine/pkg/`
  tree and no `dev/` member); `myaku play --headless`, `myaku play --capture`,
  MCP `project.run`/`project.apply`, `myaku studio`, and
  `tools/package_release.sh --project` resolve that pin before installed latest,
  verify the active compiler version/commit/stdlib vintage, and materialize only
  the allowlisted runtime+host closure into a private stage (using an ephemeral
  private non-shipping capture runner for `--capture` / snapshot dumps). Run
  `myaku sdk fetch .` once on a fresh machine if locked `.Blood` packages are not
  cached yet (opt-in), `myaku sdk run .` for minimal `2d`/`3d` starters, and
  `myaku sdk pin . --sdk DIR` to switch `myaku.toolchain.json` and `package.lock`
  together.
  Projects scaffolded from a source checkout (`--engine-path <checkout>`) and
  preserved v1 vendored projects (`engine/pkg/` + `workspace.blood` without
  `myaku.toolchain.json`) remain supported as pinned legacy inputs: `src/main.blood`
  implements `project.ProjectGame` over the pure shipping simulation, exposes an
  editable `apply_custom_rules` hook (plus custom presentation entity/light/trail/FX
  lists), and delegates `main()` to `project_cli.run_project_cli` (zero `author`
  dependency in the shipping root). Checkout vendored starters also include a
  separate `dev/` workspace member for dev-only tooling flags (`--dump-snapshots`,
  `--emit-reload-checkpoint`, `--verify-reload-checkpoint`); for `myaku dev
  --reload-build`, target `dev` (`blood build --frozen dev -o .myaku/bin/runner`).
  `dev/` is never included in standalone shipping bundles.

## Record and check a route

Each run supplies a positive number of ticks and a set of held controls.
Omitted controls are neutral. X and Y use −1, 0 or 1, with positive Y down.
These are the opening runs in Lantern Crypt, abbreviated to the active axes.

```json
[
  { "ticks": 40, "keys": { "y": -1 } },
  { "ticks": 40, "keys": { "x": 1 } }
]
```

Keep the full array in `runs`. The `expect` array names events in order, such
as `Loot`, `Damaged`, `Died` and `Respawned`. Other events may occur between
them. The verifier requires a win and compares each event occurrence and
state hash after restoring the midpoint. Kit recordings require 1 to 4,096
runs and 1 to 4,096 expected events, with at most 36,000 ticks in total.
A failed check exits with a diagnostic. To compare routes,
copy the recording to another file and edit that copy.

```sh
cp scenarios/play.json scenarios/other.json
myaku play --headless --scenario scenarios/other.json
myaku play --headless --scenario expected_loss
myaku play --capture frames --stride 3
```

Every starter kit declares six `ProjectGame` scenarios covering all scenario
kinds: `play` (`win`), `smoke` (`smoke`), `expected_loss` (`expected_loss`),
`interruption` (`interruption`), `menu` (`menu`), and `save_restore`
(`save_restore`).

When a project has a root `package.blood` and an `entry_module` (`src/main.blood`),
`myaku play` builds a fresh executable in a private temporary directory outside
the project and removes the directory on exit. Headless runs use
`blood build --frozen .` when `package.lock` is present. `--scenario` accepts
either a declared scenario name or a path to a scenario JSON file.

`--capture` reads a `PresentSnapshot` for each tick from the compiled game.
For kits, it checks the replay's state flags and `kit.` entity positions against
each snapshot, including the final tick. Capture stops if they diverge.
The renderer layers custom 2D entities, lights and trails or 3D entities,
lights and FX markers over the kit view. Reserve the `kit.` prefix for kit
entities. Standalone games render snapshots directly through `Renderer2D`
or `Renderer3D`.

Supply `--scene` to play, verify or capture a baked scene with the same game
rules. Explicit paths are relative to your working directory.

## Package a standalone shipping build

Build a custom project into a self-contained macOS bundle (executable,
manifest-packed `assets.mpak`, `libSDL3.0.dylib`, and `README.txt`) with the
exact `src/*.blood` compiled into the shipping `ProjectGame` / `ProjectGameV2` host:

```sh
tools/package_release.sh --project path/to/game --out dist/my-game-macos --verify
./dist/my-game-macos/my-game --pak ./dist/my-game-macos/assets.mpak --strict-pak
./dist/my-game-macos/my-game --pak ./dist/my-game-macos/assets.mpak --strict-pak --headless --json
```

For custom projects whose packed assets differ from the standard starter lists
(`tests/isolation/generated.assets.allow` or `tests/isolation/generated.topdown2d.assets.allow`),
pass an independently reviewed, C-locale sorted allowlist with `--asset-allow PATH`.

`--strict-pak` disables all loose-file disk fallback and requires every asset
to be served from the verified `.mpak` archive. Both `myaku-player` and every
standalone `--project` binary pass `tools/shipping_audit` plus `otool -L`,
`strings`, `nm` (stripped and `--symbols`), and `blood pkg why` ensuring zero
`author`, `inspector`, `draw_diag`, `audio_cook`, `lab`, `observe`, `plugin`,
`myaku_mcp`, `codemode`, `lua`, `http`, `jsonrpc`, `studio`, or `baku` code ships.

## Migrating a v0.3.8 starter to v0.3.9

Starting in `v0.3.9`, `pkg/author` is forbidden in the shipping package graph.
Starters generated on `v0.3.8` (or earlier) still run locally against their
vendored `engine/`, but `tools/package_release.sh --project` rejects them until
migrated:

1. **Root `package.blood`:** Remove `Dep { name: "author", ... }` and ensure
   `project` (`caps: []`) and `project_cli` (`caps: [.Fs, .Stdio]`) are declared.
2. **Game code (`src/*.blood`):** Replace `author.Project*`, `author.Present*`,
   and `author.Error` (in `checkpoint`/`restore`) with `project.*`, delete
   `StarterProjectAdapter` along with its `to_proj_*`/`from_proj_input` helpers
   (simplifying `[to_proj_scenario(spec) for spec in starter_scenarios(...)]` to
   `starter_scenarios(...)`), remove the `if project_cli.has_dev_flag(cli_args) { return author.run_project_dev_cli(...) }`
   branch from `main()`, and pass `mut game` directly to
   `project_cli.run_project_cli(mut game, cli_args, expected_map)`.
3. **Optional `dev/` sidecar:** If you use `myaku dev --reload-build` or
   `--dump-snapshots`, add `dev/package.blood` (depending on `..`, `author`,
   `project`, `project_cli`) and `dev/main.blood` (delegating dev flags to
   `author.run_project_v1_dev_cli` / `author.run_project_factory_dev_cli_with`),
   add `"dev"` to `workspace.blood` `members`, and target `dev` in reload builds
   (`blood build --frozen dev -o .myaku/bin/runner`).
4. **Verify packaging:** Run `tools/package_release.sh --project <dir> --verify`.

### v0.3.9 `author` API migration table (for tools and plugins)

Blood `0.0.26` does not support bare type aliases (`pub type A = B`), so runtime
schemas moved out of `pkg/author` into pure `pkg/content` (`caps: []`) and load-time
VFX IO moved to `pkg/procgen`:

| Old (`v0.3.8`) | New (`v0.3.9`) | Notes |
| --- | --- | --- |
| `author.Scene2D`, `EntityDef2D`, `SpringDef2D`, `TriggerLink2D` | `content.Scene2D`, `EntityDef2D`, `SpringDef2D`, `TriggerLink2D` | Pure `caps: []` |
| `author.Scene3D`, `EntityInstance3D`, `ResolvedEntity3D`, `Presentation3D`, `ArtDirection` | `content.Scene3D`, `EntityInstance3D`, `ResolvedEntity3D`, `Presentation3D`, `ArtDirection` | Pure `caps: []`; `draw.ArtDirection` remains GPU-side |
| `author.Prefab3D`, `PrefabLibrary`, `PrefabVariant3D`, `NodeOverride3D`, `BrushNode3D` | `content.Prefab3D`, `PrefabLibrary`, `PrefabVariant3D`, `NodeOverride3D`, `BrushNode3D` | Pure `caps: []` |
| `author.ContentPackManifest` (`slots: Map<str, str>`) | `content.ContentPackManifest` (`slots: Vec<ContentPackSlot>`) | Deterministic sorted `Vec`; use `slot_path`, `sorted_slot_names`, `from_slot_pairs`, `content.resolve_slot_texts`, `content.content_hash` |
| `author.VfxLibrary`, `VfxRecipe`, `VfxLook` (`slots: Map<str, Vec<f32>>`), `VfxSet`, `VfxPlay`, `VfxError` | `content.VfxLibrary`, `VfxRecipe`, `VfxLook` (`slots: Vec<VfxColorSlot>`), `VfxSet`, `VfxPlay`, `VfxError` | Use `slot_get`/`slot_set`/`slot_remove`/`slot_names` on `VfxLook`; JSON wire format & BLAKE3 hashes unchanged |
| `author.VfxLibrary.load(dir)` / `author.vfx_glb_mesh` / `VfxStyleDef.gradient_lut()` | `procgen.load_vfx_library(dir)` / `procgen.vfx_glb_mesh` / `procgen.vfx_gradient_lut(style)` | Keeps `pkg/content` free of `Fs` and `draw` |
| `author.ProjectGame`, `ProjectInput`, `ProjectEvents`, `ProjectCheckpoint`, `PresentSnapshot*` | `project.ProjectGame`, `ProjectInput`, `ProjectEvents`, `ProjectCheckpoint`, `PresentSnapshot*` | Pure simulation protocol (`pkg/project`, `caps: []`); use `project_cli` for runtime CLI |
| `gameui.build_inspector*`, `build_net_inspector`, `StudioBench*` | `inspector.build_inspector*`, `build_net_inspector`, `StudioBench*` | Lab/Studio UI split into `pkg/inspector` |
| `draw.DebugDraw`, `DebugRenderer`, `Lab*` capture/readback/picking/overdraw (`capture_scene_rgba`, `capture_frame_rgba`, `capture_visibility_128x72`, `capture_vfx_overdraw`, `AsyncVisibilityRing`, `AsyncColorReadbackRing`, `embedded_msl_shaders*`, `embedded_studio_msl_shaders`, `embedded_vfx_overdraw_msl_shaders`) | `draw_diag.DebugDraw`, `DebugRenderer`, `LabRenderer2D`, `LabRenderer3D`, `LabPbrRenderer3D`, `LabSpriteLit2DRenderer`, `capture_radiance*`, `AsyncVisibilityRing`, `AsyncColorReadbackRing`, `embedded_msl_shaders*`, `embedded_studio_msl_shaders`, `embedded_vfx_overdraw_msl_shaders` | Lab-only GPU diagnostics, picking, and readbacks split into `pkg/draw_diag` |
| `myaku_audio.AudioEngine.{cook_clip, register_cooked_*, cook_impacts, attach_cooked_footsteps}` | `audio_cook.{cook_clip, register_cooked_*, cook_impacts, attach_cooked_footsteps}` | Lab-only PCM cooking split into `pkg/audio_cook` |
| `author.from_content_error(e)` | Bridge helper in `pkg/author` | Converts `content.Error` to `author.Error` |

## Check the same game from an agent

Run `myaku studio` or `myaku mcp --stdio --scene scenes/main.json` from
the game directory. Use `search` and `describe` under `gameplay`, then pass
this Lua to `execute` in a dry run.

```lua
local result = myaku.gameplay.verify({kit = "topdown2d"})
assert(result.first_win > 0)
local loot = {
  id = 1, pity_after = 10,
  entries = {{item = 1, weight = 10000}, {item = 2, weight = 1, rare = true}}
}
local drops = myaku.gameplay.loot_preview({table = loot, rolls = 100, seed = 12})
assert(drops.longest_drought < 10)
return {run = result, drops = drops}
```

Verification uses a private simulation of the current authored scene, so a
script can test a proposed edit without moving the playhead. It reads the
project's recording and tables. Supply a `scenario` object to try different
inputs. The agent check is capped at 3,600 ticks and 512 entities. The
independent loot sample uses its own seed.

## Build from a checkout

With Blood 0.0.30 and SDL3 installed, run these commands at the repo root.
Keep the three binaries together. Generate the project from the checkout
so the CLI can copy its local SDK. The portable tarball also bundles that SDK.

```sh
mkdir -p .myaku/bin
blood build --release apps/lab -o .myaku/bin/myaku
blood build --release apps/studio -o .myaku/bin/myaku-studio
blood build --release apps/player -o .myaku/bin/myaku-player
export PATH="$PWD/.myaku/bin:$PATH"
myaku new --list
```
