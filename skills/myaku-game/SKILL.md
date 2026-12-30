---
name: myaku-game
description: Create, edit, debug and verify a Myaku game with the 3-tool Code Mode MCP server (search, describe, execute), deterministic Lua transactions, speculative sweeps, and standalone CLI fallback.
---

# Working on a Myaku game

Read the game's `AGENTS.md`, `game.json` and the relevant scenario. **Prefer
Myaku's 3-tool Code Mode MCP server** (`search`, `describe`, `execute`) over
multi-turn CLI ping-pong loops. It keeps upfront schema cost small (~500
tokens), runs multi-step experiments in a single deterministic transaction,
and rolls the world back bit-for-bit on any failure. Fall back to the
standalone CLI only when MCP is unavailable or for CI shell scripts.

## Create or change a playable game

For a new playable project run `myaku new --list`, then
`myaku new lantern --template topdown2d` or choose `platformer2d`,
`character3d`, `arcade2d`, `toy2d`, `cozy3d` or `sandbox3d`. Work inside the
generated directory. Open it in Studio with `myaku studio`. For stdio, pass
`--scene scenes/main.json`. Keep the named markers in the scene. Preserve
action indices when rebinding `actions.json`.

- Read `game.json` to get the kit and entry scene. Run
  `myaku.gameplay.verify({kit="topdown2d"})` with the project's kit after
  a proposed edit. In a dry run this tests the edited scene and restores it.
  The operation checks the ordered events in `scenarios/play.json`, victory
  and a midpoint restore. It returns the hash as a decimal string.
- For a longer recording use `myaku play --headless` in the game directory.
  The agent operation accepts 3,600 ticks and the CLI accepts 36,000.
  `myaku play --capture NEW_DIR --stride 3` renders the winning route.
  Installed projects pin an immutable SDK via `myaku.toolchain.json` and
  `package.lock` (zero copied `engine/pkg/`); run `myaku play --headless`,
  `myaku play --capture NEW_DIR --stride 3`, `myaku sdk run .`, or MCP
  `project.run` to verify edits in an isolated stage. Run `myaku sdk fetch .`
  once on a clean machine to opt in to caching locked `.Blood` deps, and
  `myaku sdk pin . --sdk DIR` to update `myaku.toolchain.json` and
  `package.lock` together (legacy vendored projects with `engine/pkg/` still
  run via `blood run .` and `myaku play --headless`).
  The installed player runs compiled kit code and reads the game files.
- Use `myaku.gameplay.loot_preview` for a bounded, seeded sample of a loot
  table. Use `myaku schema all` to regenerate the editor schemas.
- For a 3D blockout start with `myaku level new scenes/blank.json`. Load
  that file and dry-run `myaku.level.apply(myaku.level.example())`. Check
  `myaku.level.audit()` for structural clearances and
  `myaku.level.walk({start={x=0,z=3},goal={x=0,z=-4},ticks=120})` for
  an observed crossing. The walk uses the controller with no pathfinding.
  Keep sculpted terrain separate from a 3D kit's flat entry scene.
- Use `myaku plugins new ID SCENE ENTITY` for a local numeric override.
  Review the manifest and pin the whole selection with `myaku plugins lock ID...`.
  Attach with `--plugins` to discover `myaku.ext.<id>.*` under `ext`.
  `myaku plugins bake OP SCENE scenes/alternate.json` writes the defaults to
  a fresh scene. Try it with `myaku play --scene scenes/alternate.json`.

## Connect via Code Mode MCP (preferred)

Generate client configuration for your editor or agent:

```sh
myaku mcp --print-client-config claude
myaku mcp --print-client-config codex
myaku mcp --print-client-config cursor
myaku mcp --print-client-config vscode
```

Add `--allow-writes` only when the session should be permitted to save scene
JSON files, pack `.mpak` assets, or commit `language: "blood"` module reloads.

Available transports:

- **Stdio (default, zero-config local agents):** `myaku mcp` (or
  `myaku mcp --stdio [--workspace DIR] [--allow-writes] [--init-starter] [--scene PATH] [--reload-verify CMD]`).
  Protocol frames go to `stdout` only; engine, Metal and SDL diagnostics stay
  on `stderr`. `--workspace DIR` (or `MYAKU_WORKSPACE`) jails file operations to
  that game directory instead of `.`; with `--init-starter` and `--allow-writes`,
  an empty or missing workspace is populated with starter scenes without ever
  overwriting existing files. `--reload-verify` applies to `mcp` only.
- **Hardened loopback HTTP (multi-agent attachment):** `myaku mcp --http`
  (optional `--workspace DIR`, `--port PORT`, `--host 127.0.0.1`, `--scene PATH`,
  `--token-file PATH` inside the workspace, `--allow-writes`, `--init-starter`,
  `--reload-verify CMD`). Binds strictly to `127.0.0.1`, requires a per-session
  256-bit `Bearer` token (`401` when missing or wrong), and rejects every
  request carrying an `Origin` header (`403`).
- **Live Metal window co-pilot:** `myaku dev [SESSION_DIR] --mcp-http`
  (optional `--port PORT`, `--host 127.0.0.1`, `--scene PATH`,
  `--token-file PATH`, `--allow-writes`, `--frames N`, `--hidden`). Runs the
  same hardened loopback HTTP server and drains inbound MCP requests at clean
  frame/tick boundaries between simulation steps and Metal renders.

Both protocol eras (`2026-07-28` stateless and `2025-11-25` stateful with
`Mcp-Session-Id`) are supported.

## Code Mode workflow: `search` -> `describe` -> `execute`

Always work through the three tools in order:

1. **`search({ query, namespace?, limit? })`** — find relevant `myaku.*`
   operations across all **116 built-in operations** by keyword or synonym
   (for example `"tower collapse"`, `"screenshot"`, `"wav synth"`,
   `"steam deck locale"`, or `"sweep"`), optionally filtered to a namespace
   (`scene`, `scene2d`, `level`, `gameplay`, `sim`, `physics`, `nav`,
   `observe`, `render`, `procgen`, `vfx`, `audio`, `ui`, `assets`, `net`,
   `studio`, `qa.playtest`, `qa.feel`, `project`, `motion`, `ai`, `pcg`,
   `destruct`, `qa`, `ext`; `limit` up to `128`).
2. **`describe({ paths })`** — inspect exact parameter types, **concrete
   return shapes** (no untyped `any` payloads), error recovery hints, and
   short Lua 5.1 examples before writing a script. Wildcards like `physics.*`
   are supported.
3. **`execute({ language?, code, target?, dry_run?, commit?, base_revision?, max_steps? })`** —
   run a sandboxed **Lua 5.1** script in one deterministic transaction, or
   replace an allowlisted Blood module with `language: "blood"`.

### Transaction and sandbox rules

- **Dry-run by default:** `dry_run` defaults to `true` and `commit` defaults
  to `false`. Mutations are explored and rolled back cleanly unless you
  explicitly pass `dry_run: false, commit: true`. Disk writes (`scene.save`,
  `assets.pack`) and Blood reload commits also require `--allow-writes` on
  the server.
- **Bit-exact automatic rollback:** if Lua throws, `myaku.sim.expect(...)`
  fails, a GPU render produces NaN HDR readback, or `max_steps` /
  `max_host_calls` / `max_gpu_renders` is exceeded, the entire world rolls back
  bit-for-bit (`rollback_verified: true`, `post_hash == pre_hash`) with a
  structured causal trace.
- **Safe Lua 5.1 sandbox:** `os`, `io`, `dofile`, `loadfile`, `require`,
  `debug`, and `package` are removed. Safe Lua standard libraries (`string`,
  `table`, `math`, and `bit`) remain available alongside the global `myaku`
  table.
- **Speculative A/B tuning (`myaku.sim.sweep`):** test multiple parameter
  candidates from one checkpoint inside a single `execute` call instead of
  iterating across turns (example assumes `scenes/physics_diorama3d.json` is
  loaded):

```lua
local base = myaku.sim.checkpoint()
local best = myaku.sim.sweep({
  candidates = { 0.2, 0.4, 0.6, 0.8 },
  each = function(friction)
    myaku.sim.restore(base)
    myaku.scene.patch("block_t0_1", { friction = friction })
    myaku.sim.step(240)
    return myaku.physics.why_collapse({ baseline = base, slop = 0.02 })
  end,
  valid = function(r) return not r.found_anomaly end,
  pick = "first",
  apply = true,
})
if best.found then
  return { found = true, friction = best.candidate, summary = best.result.summary }
end
return { found = false, trials = #best.trials }
```

- **Anti-bloat media (`ResourceLink` default):** `myaku.render.shot()`,
  `contact_sheet()`, `compare_lighting()`, and `record_clip()` return compact
  metrics plus a `myaku://artifacts/...` `ResourceLink` so image bytes do not
  flood context. Pass `inline = true` to `myaku.render.shot()` only when you
  genuinely need the capped PNG image attached inline.
- **Evidence labels stay explicit:** keep *Structural*, *Observed*, and
  *Causal* evidence clearly distinguished in summaries.
- **Pass `base_revision`** when committing edits so stale assumptions fail
  cleanly with `revision_conflict`.

### Project, VFX, Audio, UI, 2D &amp; Engine Bridge Loops

- **One Executable Game (`myaku.project.apply`, `myaku.project.run`):**
  Validate and atomically apply edits to custom compiled 2D/3D Blood projects
  (`project.apply`, rolling back automatically on broken edits) and execute
  compiled scenarios (`project.run`) producing the exact same deterministic
  state hashes as `myaku play --headless` and `--strict-pak` `myaku-player`.
- **Unified VFX Studio &amp; `AuditionTake` (`myaku.vfx.*`, `myaku.studio.vfx`):**
  List/validate/emit/patch/save recipes (`vfx.{recipes,describe,validate,emit,patch,save}`),
  preview/scrub/inspect/audit (`vfx.{play,remove,preview,scrub,inspect,audit}`),
  and render 1-pass orthographic Metal grids (`vfx.{sweep,contact_sheet,compare_ab}`)
  with procedural masks, HDR ramps, Fresnel cel-rim, and `AuditionTake` rig
  context. CLI equivalent: `myaku vfx fmt|check|audit --dir prefabs/vfx`.
- **Declarative Audio (`myaku.audio.*`):** Inspect cues (`audio.cues`),
  validate/store/save `AudioBankDoc` JSON (`audio.emit`, omitting `save_path`
  for dry-run artifact validation), bounce stereo 48 kHz WAVs (`audio.render_wav`),
  and verify LUFS / true-peak / clicks / DC offset / beat sync (`audio.audit`).
  CLI: `myaku audio cues|render-wav|audit`.
- **Declarative UI (`myaku.ui.*`):** Validate/store/save `UiDocument` JSON
  (`ui.emit`), render PNG previews (`ui.preview`), and audit contrast, focus
  order, Steam Deck hit targets, and pseudo-localization across scales
  (`ui.audit_doc`). CLI: `myaku ui preview|example|audit --doc|--preset`.
- **2D Authoring Parity (`myaku.scene2d.*`):** Spawn/place entities
  (`scene2d.spawn`, `scene2d.place_on`, also routed automatically from
  `scene.{spawn,place_on}` on loaded 2D worlds), edit Dual-Grid / Tiled
  tilemaps (`scene2d.tilemap_edit`), link triggers to doors (`scene2d.trigger_link`),
  edit 2D Radiance Cascades light docs (`scene2d.light_edit`), and compile
  `Anim2Doc` flipbooks/cutouts/Aseprite sheets (`scene2d.anim2_doc`).
- **Engine Bridges &amp; Receipts (`motion`, `ai`, `pcg`, `destruct`, `assets.receipt`):**
  Run skeletal retargeting &amp; foot-slip audits (`motion.{retarget,temporal}`),
  counterfactual AI explanations (`ai.why` returns Observed by default and
  Causal with `counterfactual_hp`; `ai.audit` is Causal), dungeon softlock
  verification (`pcg.verify`), fracture baking/watertight checks
  (`destruct.{bake,watertight}`), and BLAKE3 provenance receipts
  (`assets.receipt`, CLI: `myaku receipt create|verify`).

### Transactional Blood module reload (`language: "blood"`)

To replace an allowlisted module under `src/` (never `pkg/`, `apps/`,
`tools/`, `.git/`, `.myaku/`, `package.blood`, or `workspace.blood`):

- Call `execute` with `language: "blood"`, `target: "src/your_module.blood"`,
  and the complete replacement source in `code`.
- Start with `dry_run: true`: checks run in an isolated temporary copy and the
  workspace module is never written.
- Committing (`dry_run: false, commit: true`) requires `--allow-writes` on the
  server **and** either a configured verifier (`reload_verify`) or a dev
  session with `reload_build` and `reload_candidate`. Without one of those, a
  type-check-only pass is refused with `verification_unavailable`.
- On any build, smoke, or hash failure, both the module and dev-session files
  are restored from backup (or a rollback/restoration failure is reported if
  restoration itself fails).

## Standalone CLI fallback and CI automation

Use the standalone CLI when MCP is not connected or when writing reproducible
shell checks. Keep one failing assertion, one entity ID and a short tick range
in context.

### Start a reproducible session

Create a sibling of the engine checkout. Names start with a lowercase ASCII
letter, then use lowercase letters, digits, underscores or hyphens, up to
64 characters total. A name must not end in `-` or `_`, and must not be a
Windows device name: `con`, `prn`, `aux`, `nul`, `com1` to `com9` or `lpt1`
to `lpt9`. Use `--template 3d` for a 3D game.

```sh
myaku new river-run --template 2d
cd river-run
myaku dev .
myaku step 60
myaku expect 'tick 60'
myaku expect 'exists crate'
myaku expect 'min-count 2'
```

These checks assume a fresh session at tick zero. `step N` advances by N
fixed ticks. Use the seed, step count and expectations in
`scenarios/smoke.json` for repeatable runs. Run subsequent commands from
the same project root. Keep `.myaku/dev-session.json` disposable and out of
git. Serialize writers. A failed step must leave the last checkpoint intact.

Each expectation checks the current snapshot without stepping it.
Quote one rule per invocation:

```sh
myaku expect 'pos-within crate 0 0 0 0.05'
myaku expect 'speed-below crate 0.1'
myaku expect 'no-temporal-defects'
```

Positions use X Y Z and an inclusive radius in metres. Use Z = 0 in 2D.
Speed is strictly below the limit in m/s. `hash N` compares a decimal u64
from a known-good run at the same tick. Missing temporal evidence fails the
check. Keep the expected and observed values when a rule fails.

### Diagnose with the smallest useful query

1. Check identity, scene revision, input tape and tick. Pass the scene
   explicitly to sandbox commands, which have their own defaults.
2. Ask `myaku inspect crate --scene scenes/main.json --tick 60` for state,
   then `myaku why crate --scene scenes/main.json --tick 60` for provenance.
   For 3D, use `inspect-3d` and `explain crate mass` to trace overrides.
3. Use `nav why` for reachability, `temporal` for motion defects, `ui audit`
   for focus and legibility, and `look` or `look compare` for lighting.
   Check which scene or demo each diagnostic actually ran.
4. Only escalate to pixels for a visual question. Use
   `myaku shot .myaku/pose.png` for the session, `capture-2d` or `capture-3d`
   for a specific replay tick, and `record` for timing or camera motion.
   `record SCENARIO --still TICK --out OUT.png` renders one tick of a clip.
   Review the shortest useful interval.

Keep evidence labels intact. Structural describes authored relationships.
Observed reports measured state. Causal needs a demonstrated cause, such
as a controlled replay that changes only the suspect input.

### Edit and verify

Keep authored placement separate from settled simulation state. Preview
the field diff and compare the proposed edit on identical inputs first.

```sh
myaku patch crate '{"mass":2}' --scene scenes/main.json --dry-run
myaku compare --scene-a scenes/main.json --scene-b scenes/main.json --patch-b crate '{"mass":2}' --ticks 60 --changed-only
myaku patch crate '{"mass":2}' --scene scenes/main.json --save
myaku replay --scene scenes/main.json --ticks 60 --verify-checkpoint
```

Use `patch-3d`, `compare-3d` and `replay-3d` for 3D. On a revision conflict,
reload and review the new diff. Repeat the original expectation from the
same starting state and report the changed fields and tick.

### Replace Blood code via CLI

```sh
myaku dev . --reload-build 'BUILD COMMAND' --reload-candidate ./BIN
```

A reload checks a new binary against the live session. It does not swap
one running program for another. In order, it:

1. Checkpoints the session, which must already exist. `--scene` and `--seed`
   are refused here, because they would start the session over.
2. Runs the build command, then looks for the candidate file. A candidate is
   always a path and is never searched for on `PATH`.
3. Runs the candidate once with `--verify-reload-checkpoint PATH`. It must
   print the JSON that `myaku verify-reload-checkpoint PATH` prints, then exit.
4. Compares schema, scene revision, generation, tick, state hash and the
   hash after one more tick.

When they all match, the session moves to a new generation and the command
exits 0. Every `myaku` you run afterwards is still the program you ran
before. To use the candidate you launch it yourself, as in `./BIN step 60`
when BIN is a `myaku` build. Keep the old binary until the new one has proven
itself.

Otherwise the command exits 1 and the session file keeps its exact bytes.
Read the audit reason, verify the generation stayed unchanged, fix that
failure and start a fresh attempt. Never force a reload or overwrite a
failed restore with an empty world. Plain `myaku dev .` starts the session
over at tick zero.

Blood 0.0.25 requires local path dependencies to share a workspace.
For a direct headless build of the default starter, stage real copies in a
temporary directory. This leaves both checkouts untouched.

```sh
stage=$(mktemp -d)
mkdir -p "$stage/game" "$stage/myaku/pkg"
cp -R package.blood src "$stage/game/"
cp -R ../myaku/pkg/core "$stage/myaku/pkg/"
printf '%s\n' 'Workspace { toolchain: "0.0.25", members: ["game", "myaku/pkg/core"] }' > "$stage/workspace.blood"
(cd "$stage" && blood run game_river_run.main)
```

Use the entry from your own `package.blood`. The headless entry exercises
the pure step. Verify actual scene behavior through the dev session.

## Preserve engine boundaries

- One pure `step(mut world, inputs_for_tick) -> events`. Give typed events
  deterministic occurrence IDs. Audio, rendering and particles consume them.
- Use typed `@derive(std.SoA)` pools, named schedules and allocation-free
  warmed kernels. Keep 2D and 3D spatial code separate.
- Keep one Surface identity for visual material, physics and foley.
  Preserve stable entity IDs and shallow prefab overrides.
- Keep SDL inside `platform/`, and inspector and trace code in the lab.
  Keep gameplay in Blood and declarative placement in JSON.
