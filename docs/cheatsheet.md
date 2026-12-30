# Myaku (脈) Developer Cheatsheet — v0.3.3

> **100% Pure Blood (`0.0.25`) · SDL3 GPU (Metal on Apple Silicon) · MIT License · 0% Royalties · Zero Telemetry**
> Seven playable starters · 11 showcase scenes · 13 interactive lab worlds · 116 built-in Code Mode operations · bit-exact rollback (`post_hash == pre_hash`) · isolated `myaku-player`

---

## 1. 60-Second Install

The installer pins v0.3.3. For local development, follow [Build from a checkout](playable-kits.md#build-from-a-checkout).

```sh
# macOS Apple Silicon (installs the CLI, Studio, player, SDK and starter scenes in ~/.myaku)
curl -fsSL https://github.com/kevmok/myaku/releases/download/v0.3.3/install.sh | sh

# Wire into your coding agent (3-tool Code Mode MCP)
claude mcp add myaku -- "$HOME/.myaku/bin/myaku" mcp --allow-writes
codex  mcp add myaku -- "$HOME/.myaku/bin/myaku" mcp --allow-writes
myaku mcp --print-client-config cursor --allow-writes
myaku mcp --print-client-config vscode --allow-writes
```

- **Claude Desktop (zero terminal):** Download `myaku-v0.3.3-macos-arm64.mcpb` → drag into **Settings → Extensions** → accept `~/MyakuGames`.
- **From source (custom `.blood` gameplay / Linux / contributors):** Use Blood `0.0.26` on `v0.3.4` (`0.0.25` on `v0.3.3`), SDL3 `3.4.22`, and Clang 16+. The [source build](../README.md#build-test--verify) runs native and VM-only tests separately.
- **Upgrading existing `v0.3.3` projects to `v0.3.4`:**
  1. **Local plugins (`myaku.lock`):** Because `LOCAL_TOOLCHAIN` moved from `blood-0.0.25` to `blood-0.0.26`, existing `myaku.lock` hashes go stale even when plugin manifests are unchanged. Review your plugins and run `myaku plugins lock <id> [...]` to refresh `myaku.lock`.
  2. **Generated `v0.3.3` source projects:** Untouched `v0.3.3` projects remain pinned to Blood `0.0.25` and keep building on `0.0.25` without changes. To upgrade a `v0.3.3` project to `v0.3.4` / Blood `0.0.26`, refresh its vendored `engine/`, `workspace.blood`, and `package.lock` from a fresh `v0.3.4` starter of the same template (**warning:** this replaces local edits under `engine/`):
     ```sh
     myaku new upgrade_ref --template <same-template> --out /tmp/myaku-upgrade-ref
     rm -rf engine && cp -R /tmp/myaku-upgrade-ref/engine ./engine
     cp /tmp/myaku-upgrade-ref/workspace.blood /tmp/myaku-upgrade-ref/package.lock /tmp/myaku-upgrade-ref/blood-lint.json .
     rm -rf /tmp/myaku-upgrade-ref
     blood pkg fetch && blood check --frozen && blood build --frozen . && myaku play . --headless --json
     ```
     (If you also run `blood lint --frozen` on a `v0.3.3` `src/main.blood`, Blood `0.0.26` warns on `silent_catch` in `handle_emit_reload_checkpoint`; change `_ => return .Some(1)` to report `e.kind` before returning `.Some(1)`.)
  3. **Installed compiled live play:** Outside a Myaku source checkout, `myaku play <dir>` on a compiled `src/main.blood` project returns `installed_host_unavailable` until `v0.3.13` — use `myaku play <dir> --headless` (or `--headless --json`), `blood run .`, or `cd <myaku-checkout> && myaku play /path/to/game`.
- **Canonical v2 Tick Input Tapes & Action-Map Identity (`v0.3.8`):**
  - **Wire format (`ProjectTickInputTape`, `schema_version: 2`):** Carries `seed`, `action_map_version` (`1`), fixed-width 16-char lowercase hex `action_map_hash` (must match the project's `actions.json` or `ActionMap.defaults().identity()` when `actions.json` is absent; `"0000000000000000"` is accepted only in explicitly unbound library calls with `expected_map = .None`), `total_ticks`, and `runs` of `{ ticks, input }` with continuous `tick`, strictly increasing `sequence`, per-seat continuous `prev_action_bits`, 32-slot `action_bits`/`action_tap_bits`, `pointer_*`, `wheel_*`, `look_*`, `trigger_*`, `ui_consumed_pointer`, and resolved `aim` (`"none"`, `"world2d"`, or `"ray3d"`).
    ```json
    {
      "schema_version": 2,
      "seed": 42,
      "action_map_version": 1,
      "action_map_hash": "<16-char-hex-digest-from-actions.json-or-defaults>",
      "total_ticks": 4,
      "runs": [
        { "ticks": 4, "input": { "tick": 0, "sequence": 0, "move_x": 1.0, "action_bits": 1, "action_map_hash": "<16-char-hex-digest-from-actions.json-or-defaults>", "aim": { "kind": "world2d", "valid": true, "x": 0.8, "y": -1.6 } } }
      ]
    }
    ```
  - **Lossless v2 vs v1 projection & `ProjectGameV2` migration:** `ProjectGameV2.step` now accepts canonical `project.ProjectTickInput` directly (`fn step(mut g: Self, input: project.ProjectTickInput, mut out_events: project.TypedEvents)` — call `input.to_v1()` inside `step` to preserve legacy discrete controls). `ProjectGameV2` runners (`myaku play`, `myaku-player`, MCP `project.run`/`gameplay.verify`) and 2D/3D sandbox replay (`myaku replay`/`why`/`inspect`/`compare`, MCP `sim.replay`) consume canonical v2 tapes losslessly (including resolved `World2D`/`Ray3D` aim, slot 31, wheel, look, triggers, and `ui_consumed_pointer`). Legacy v1 `ProjectGame` / kit runners project v2 tapes to discrete `ProjectInput` (dropping aim/pointer/wheel/look/triggers, rejecting `seat != 0`, and verifying as `Smoke` with checkpoint replay).
  - **Action-map migration (`actions.json`):** `ActionMap.parse` now rejects duplicate bindings on the same action (`DuplicateAlias`) and case-insensitive duplicate action names, and computes `action_map_hash` from all 32 slots' indices and canonical names (renaming an action changes its digest; rebinding keys/buttons alone keeps the same digest). When `actions.json` is omitted, project CLIs and tools validate bound v2 tapes against `ActionMap.defaults().identity()`.
- **Strict Shipping Isolation & `dev/` Reload Target (`v0.3.9`):**
  - Shipping builds (`myaku-player` and `tools/package_release.sh --project`) strictly exclude `author`, `inspector`, `draw_diag`, `audio_cook`, `lab`, `observe`, `plugin`, `codemode`, `myaku_mcp`, `studio`, and `lua`.
  - Generated starters implement `project.ProjectGame` + `project_cli.run_project_cli` at the shipping root (`.`) and keep dev-only flags (`--dump-snapshots`, `--emit-reload-checkpoint`, `--verify-reload-checkpoint`) in a separate `dev/` member. For `myaku dev --reload-build`, target `dev` (`blood build --frozen dev -o .myaku/bin/runner`).
  - Migrating a `v0.3.8` starter or `author.*` tool code? See [Migrating a v0.3.8 starter to v0.3.9](playable-kits.md#migrating-a-v038-starter-to-v039) and the `author` → `content`/`procgen`/`project` symbol table.
- **Content-Addressed Immutable SDKs & `myaku.toolchain.json` Pins (`v0.3.12`):**
  - `install.sh` installs each release's verified shipping SDK side-by-side into `$MYAKU_HOME/sdks/<version>-<digest12>/` and atomically updates `$MYAKU_HOME/sdks/current.json` without deleting or mutating prior SDK versions (pre-`0.3.12` manifest-less archives still install into `$MYAKU_HOME/sdk/`).
  - Installed `myaku new <name> --template <kit|2d|3d>` (or `--sdk DIR`) verifies the SDK and writes `myaku.toolchain.json` + `package.lock` (zero copied `engine/pkg/` tree). `myaku play` (including `--capture`), MCP `project.run`/`project.apply`, `myaku studio`, and `tools/package_release.sh --project` share one pin resolver: `myaku.toolchain.json` always outranks `current.json` / installed latest, verifies the SDK outside the writable stage, verifies active Blood compiler version/commit/stdlib vintage before compiling, materializes only the allowlisted closure into a fresh private stage, and fails closed on corruption, missing notices, or symlinks.
  - Explicit opt-in SDK commands: `myaku sdk fetch [DIR]` downloads locked `.Blood` packages into `BLOOD_PKG_CACHE` when requested by the user (zero silent downloads in `play`, MCP, or installer); `myaku sdk run [DIR]` compiles & runs minimal pinned `2d`/`3d` starters offline; `myaku sdk pin [DIR] [--sdk DIR]` atomically updates `myaku.toolchain.json` and `package.lock` together when switching SDK versions. Note: schema v1 digests are per-host-target (`host_target`). Existing vendored v1 projects (`engine/pkg/` + `workspace.blood`) remain readable as pinned inputs.

---

## 2. CLI Commands (`myaku` / `myaku-studio` / `tools/`)

For the [v0.3.3 showcases](playable-showcases.md) use the lab binary from this checkout. The examples use `myaku` for `.myaku/bin/myaku`.

| Task | Command | What to check |
| --- | --- | --- |
| Play the Crypt | `myaku crypt --seed 3 --route --save run.msav` | Use P to inspect the satchel. Add `--tour --lag 120ms` for scripted co-op. |
| Inspect a map | `myaku crypt --atlas --seed 3` | Replay the verified controller inputs. |
| Hear the shelter | `myaku outpost --tour --preset captions --wav walk.wav` | Compare with `--dry`. |
| Inspect a rival | `myaku ai why --counterfactual hp=0.2` | Hold the token, tick and prior decision fixed. |
| Check a seed range | `myaku pcg verify --seed 0 --count 1024` | Graph, navigation, physical traversal and replay. |
| Test handheld menus | `myaku ui audit --steam-deck` | Focus, glyphs, scroll reveals, contrast and text size. |
| Play two clients | `myaku net play --clients 2 --lag 120ms --trace link.json` | Use P for a partition and R to reconnect. |
| Search for faults | `myaku qa fuzz --seed 42 --runs 24 --ticks 600 --minimize --out-dir qa` | A failing tape and its verified reduction are saved on a finding. |

### General commands

| Task | Command | Notes |
|---|---|---|
| **Playable game** | `myaku new lantern --template topdown2d` · `myaku new --list` | [Seven kits](playable-kits.md) and their controls. The minimal `2d` and `3d` templates remain available. |
| **Play** | `myaku play lantern` · `myaku play lantern --headless` · `myaku play lantern --capture frames` | Play live, verify a winning recording, or write PNGs to a new directory. |
| **Worlds** | `cd ~/.myaku/starter` then `myaku worlds crossing --style anime-cel` | [13 interactive demos](worlds.md) with bundled VFX and material recipes. |
| **Edit** | `cd lantern` then `myaku studio` | Opens the project entry scene. Use [Tape and Ghost](studio-history.md) to try another jump in a platformer. |
| **Level** | `myaku level example > river.plan.json` · `myaku level apply --plan river.plan.json --out scenes/river.json` | [Build River Gate](greybox.md) or draw it with Studio's Build tools. |
| **Walk** | `myaku metrics audit --scene scenes/river.json` · `myaku level walk --scene scenes/river.json --from 0,3 --to 0,-4` | Structural measurements and an observed controller traversal. |
| **Local mod** | `myaku plugins new torch scenes/main.json lantern` · `myaku plugins list` | Review the [manifest](local-plugins.md) before `myaku plugins lock torch` and `myaku studio --plugins`. |
| **Schemas** | `myaku schema all --out schemas` | Scene, prefab, content, actions, scenario, level plan and plugin schemas. |
| **Scene merge** | `myaku merge-scene BASE OURS THEIRS PATH` | [Semantic Git driver](prefab-variants.md) updates OURS on a clean merge. |
| **Live Dev** | `myaku dev [DIR] [--mcp-http --allow-writes]` | Live Metal window + hardened `127.0.0.1` MCP HTTP |
| **Studio** | `myaku studio [PATH]` | [Edit a 2D scene or kit](studio-2d.md), open a 3D scene or use `--mode workbench --model PATH.glb`. |
| **Doctor** | `myaku doctor` / `myaku --headless` | Toolchain, SDL3, shader cook, workspace health |
| **Step & Gate** | `myaku step 60` · `myaku expect 'pos-within crate 0 0 0 0.05'` | Headless tick advance + deterministic snapshot assertions |
| **Why (Causal)** | `myaku why crate --tick 60` · `myaku why --collapse --ticks 120` | `[Structural]` / `[Observed]` / `[Causal]` root-cause proof |
| **Nav Why** | `myaku nav why [--3d] [--lock-door] [--agent-size N]` | Explains path or exact blocking obstacle + clearance |
| **Patch / Diff** | `myaku patch crate '{"mass":2}' --dry-run\|--save` · `myaku compare` | Checked edit, A/B replay diff, `--verify-checkpoint` |
| **Look & FLIP** | `myaku look compare A.png B.png` · `myaku ui audit --locale fr` | Luminance, RMSE, CPU LDR-FLIP (`flip.*`), WCAG/focus audit |
| **Audio & UI Docs** | `myaku audio cues\|render-wav\|audit` · `myaku ui preview\|example\|audit --preset arcane_sanctum` | Declarative `AudioBankDoc` PCM WAV synthesis/QA and `UiDocument` multi-scale Steam Deck audit |
| **VFX & Receipts** | `myaku vfx fmt\|check\|audit --dir prefabs/vfx` · `myaku receipt create\|verify` | Unified VFX library validation and deterministic BLAKE3 `AssetReceipt` provenance |
| **Record** | `myaku record courtyard3d --out clip.mp4 --ticks 120` | Synced BT.709 H.264 + 48 kHz AAC (`--still T` for PNG) |
| **Export Web** | `tools/export_web.sh [--scene PATH]` · `tools/export_web3d.sh` | Zero-import `wasm32` (`~232 KB` 2D / `~534 KB` 3D gz) |
| **Export Native** | `myaku asset pack out.mpak` · `tools/package_release.sh --verify` | Packs `.mpak`, proves 0 lab/MCP/Lua symbols in `myaku-player` |
| **Export Replay** | `myaku export bloodshot OUT_DIR --ticks 45` | Deterministic frame/trace export for offline analysis |

---

## 3. Code Mode MCP with 3 tools, 116 built-in operations and Lua 5.1 recipes

| Tool | Role | Key Rules |
|---|---|---|
| `search({ query, namespace?, limit? })` | Find `myaku.*` operations by keyword or synonym | Covers all 116 built-in ops across 23 namespaces (`limit` up to `128`) plus enabled `ext` operations. |
| `describe({ paths })` | Exact params, concrete return shapes, Lua examples | Supports wildcards (`physics.*`, `render.*`); zero untyped `any` |
| `execute({ language?, code, dry_run?, commit?, base_revision? })` | Sandboxed Lua 5.1 tx or `language: "blood"` reload | **Dry-run by default**; bit-exact rollback (`post_hash == pre_hash`) on any error/NaN; media returns `myaku://artifacts/...` `ResourceLink` |

### Placement & Spatial Composition (Lua 5.1)

```lua
myaku.scene.load("scenes/sandbox3d.json")
local crate = myaku.scene.spawn({ id = "crate_top", prefab = "wood_crate", pos = { 0, 2, 0 } })
myaku.scene.place_on("crate_top", "plinth_center")        -- settle flush atop target AABB
myaku.scene.align_flush("crate_top", "wall_north", "z-")  -- align face-to-face without overlap
myaku.scene.patch("crate_top", { friction = 0.65, mass = 2.0 })
return myaku.scene.inspect("crate_top")
```

### One-Turn Speculative A/B Sweep (`sim.sweep` + `why_collapse`)

```lua
local base = myaku.sim.checkpoint()
local best = myaku.sim.sweep({
  candidates = { 0.2, 0.4, 0.6, 0.8 },
  each = function(friction)
    myaku.sim.restore(base)
    myaku.scene.patch("crate_baku_1", { friction = friction })
    myaku.sim.step(240)
    return myaku.physics.why_collapse({ baseline = base, slop = 0.02 })
  end,
  valid = function(r) return not r.found_anomaly end,
  pick = "first",
  apply = true,
})
return best.found and { stable_friction = best.candidate } or { failed = #best.trials }
```

### Causal & Perceptual Observation (`observe.digest`, `visibility`, `diff_frames`)

```lua
myaku.sim.step(90)
local digest = myaku.observe.digest({ entity = "hero", tolerance = 0.02 }) -- error-bounded motion summary
local vis    = myaku.observe.visibility()                                  -- 128x72 object-ID coverage & occlusion
local shot   = myaku.render.shot({ width = 320, height = 180 })            -- returns ResourceLink (no base64 bloat)
return { segments = digest.segments, missing = vis.missing_expected, uri = shot.uri }
```

### `myaku.*` Operation Index (116 Built-In Operations)

- **`scene` (15):** `load` `entities` `digest` `inspect` `spawn` `place_on` `align_flush` `patch` `apply` `frame_camera` `set_light` `set_presentation` `validate` `save` `reload` (`spawn` & `place_on` support both 3D and 2D worlds)
- **`scene2d` (6):** `spawn` `place_on` `tilemap_edit` `trigger_link` `light_edit` `anim2_doc`
- **`project` (2):** `apply` `run` (compiled custom project edit + headless verification matching `myaku play --headless` and `--strict-pak` player)
- **`level` (4):** `example` `apply` `audit` `walk` · **`gameplay` (2):** `verify` `loot_preview`
- **`sim` (10):** `meta` `step` `checkpoint` `restore` `hash` `replay` `compare` `expect` `sweep` `random`
- **`physics` (4):** `why` `why_collapse` `impulses` `raycast` · **`nav` (4):** `path` `why` `audit` `obstacles`
- **`observe` (5):** `visibility` `temporal` `digest` `luma_stats` `diff_frames`
- **`render` (5):** `shot` `contact_sheet` `compare_lighting` `record_clip` `art_direction`
- **`procgen` (6):** `rock` `tree` `tile` `prop` `clear` `cook`
- **`vfx` (15):** `recipes` `describe` `validate` `play` `remove` `preview` `scrub` `emit` `patch` `inspect` `audit` `sweep` `contact_sheet` `compare_ab` `save`
- **`audio` (4):** `cues` `emit` `render_wav` `audit`
- **`ui` (5):** `audit` `locales` `emit` `preview` `audit_doc`
- **`assets` (3):** `validate` `pack` `receipt` · **`net` (3):** `tear_campaign` `compare_peers` `desync`
- **`studio` (10):** `focus` `feed` `revert` `model` `bones` `clip` `view` `materials` `patch_material` `vfx`
- **`qa.playtest` (3):** `soak` `fuzz` `shrink` · **`qa.feel` (3):** `frame_data` `telegraph` `ab_replay`
- **`motion` (2):** `retarget` `temporal` · **`ai` (2):** `why` `audit` · **`pcg` (1):** `verify` · **`destruct` (2):** `bake` `watertight`
- **`ext.<id>`:** locked project operations when the host opts in with `--plugins`

---

## 4. Pure-Blood Core Modules (`pkg/`)

All gameplay and engine modules are 100% pure Blood (`0.0.25`), using `@derive(std.SoA)` pools, explicit schedules, `needs`/`provide` boundaries, and `@budget(max_heap_allocs: 0)` on warmed hot kernels.

| Module | Purpose & Key Primitives |
|---|---|
| **`pkg/core`** | Fixed-tick `SimClock`, `EntityId`, `EventOccurrenceId`, `SeededRng`, `InputFrame`, `EvidenceLevel` (`.Structural` / `.Observed` / `.Causal`) |
| **`pkg/phys2`** | Dedicated 2D rigid-body physics: dynamic AABB tree, SAT/GJK, TOI CCD, PGS solver, internal-edge fix, causal impulse & collapse chains |
| **`pkg/phys3`** | Dedicated 3D rigid-body physics (strictly separate from `phys2`): GJK/EPA, heightfields, joints, XPBD cloth, causal collapse replay |
| **`pkg/motion`** | 128-joint skeletons, V2 zero-mocap bipedal gait (`2.46 µs/char`, spring-mass flight, soft IK, 9 moods), Hybrid `LocomotionFsm`, UAL1/KayKit retargeting, ACL codec, DQS/LBS skinning, `MotionLedger` |
| **`pkg/fsm`** | `clz`-LCA hierarchical statecharts (`0.06 ms` / 1,000 FSMs), pushdown stack, cancel windows, 11-check static linter, Mermaid/DOT export |
| **`pkg/tags`** | `O(1)` Euler-tour hierarchical gameplay tags, bitset tag queries, 5-stage `DamageContainer` hook pipeline |
| **`pkg/plugin`** | Static Blood plugins, sandboxed Lua and opt-in local manifests for Studio and Code Mode |
| **`pkg/gameplay`** | Stats, effects, inventory, targeting, flow, ledger, content tables, spawn direction and progression |
| **`pkg/kits` and `pkg/kitview`** | Playable simulations and their player-safe rendering |
| **`pkg/greybox`** | Brushes, splines, terrain, seeded scatter, clearance measurements and controller walks |
| **`pkg/tilemap`** | Dual-Grid 16→6 tilemaps wired to `phys2` ghost-vertex chains, autotiling bitmasks, pixel-perfect camera snapping |
| **`pkg/audio`** | 48 kHz pure-Blood mixer: buses, sidechain ducker, beat-grid adaptive music, procedural synth/footsteps/impact/scrape, rollback dedup ledger |
| **`pkg/cam`** | 2D/3D camera rigs, Catmull-Rom splines, presets, damped follow/swing, camera timelines (`*.cam.json`) |
| **`pkg/nav`** | 2D grids, 3D navgrids, A* + funnel smoothing, flow fields, ORCA local avoidance, `nav why` causal obstacle diagnostics |
| **`pkg/draw` & `pkg/light2d`** | 128-joint GPU skinning, SDL3 GPU PBR 3D (PCSS, micro-shadowing, XeGTAO, 4-wave Gerstner/Beer-Lambert water, 1-slider ToD, Mikkelsen hex-tiling, curl-noise streaks, AgX/Filmic), 2D Radiance Cascades GI, JFA SDF shadows |
| **`pkg/gameui` & `pkg/i18n`** | Layout + theme + gamepad focus UI, HUD/pause/inspector widgets, JSON locale tables + pseudo-localization |
| **`pkg/observe`** | 4-dimension `TraceLog`, temporal pop/slip analyzer, `128×72` object-ID visibility, trajectory `digest`, `ui audit`, `look compare`, **CPU LDR-FLIP** (`flip.blood`) |
| **`pkg/net`** | Authoritative snapshot replication, prediction/reconciliation, `MemoryNet` + `UdpNet`, `Tear` deterministic fault-injection & shrinking |
| **`pkg/platform`** | **Sole home of SDL3 FFI** (`Window`, `Input`, `Draw`, `Audio`, `NetTransport`); zero `SDL3` imports anywhere above |

---

## 5. Core Invariants & Shipping Gate

1. **One pure step:** `step(mut world, inputs_for_tick) -> events` — never poll SDL or fire direct audio/VFX side effects in sim code.
2. **Keep 2D & 3D spatial systems separate:** Share core IDs, events, audio, observation, netcode, and rendering; keep `phys2` and `phys3` distinct.
3. **Respect Blood semantics:** `@derive(std.SoA)` pools, enums/`match` (no captured stored closures), `@budget(max_heap_allocs: 0)` hot kernels, 16B `std140` pushed uniforms (`abi.Hlsl` for storage buffers).
4. **Verify before ship:** `blood check && blood lint && tools/audit_determinism.sh && tools/package_release.sh --verify` — guarantees strict IEEE-754 IR, zero libm transcendental imports, and zero lab/MCP/Lua/Studio symbols in `myaku-player`.

---

## 6. Honest Non-Goals & Current Limitations (v0.3.3)

Myaku is **pre-1.0** and intentionally narrow. It is probably **not** the right engine if you need:

- **A mature GUI-first editor with an asset store today:** Use Godot, Unity, or Unreal. (`myaku-studio` is an early live scene/model workbench.)
- **AAA photoreal open-world streaming or console certification:** Out of scope. Myaku targets crisp, deterministic indie 2D/3D worlds.
- **Guaranteed API stability across minor versions:** Pre-1.0 APIs will break as we learn from real games; every release includes migration notes.
- **Prebuilt Windows / Linux binaries on day one:** `v0.3.3` prebuilt bundles are macOS Apple Silicon (Metal) only. Non-Mac users can run the zero-import WebAssembly demos in the browser immediately; Vulkan (SPIR-V) and D3D12 (DXIL) cross-platform binaries are next on the roadmap.
- **A bet that hides the language:** The engine is 100% pure Blood (`0.0.25`), which is a young language. You do **not** need Blood to build games with the Lua 5.1 sandbox or declarative JSON scenes, and the entire repo is MIT-licensed.
