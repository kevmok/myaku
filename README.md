<p align="center">
  <img alt="Myaku (脈)" src="assets/logo.png" width="128" />
</p>

<h1 align="center">Myaku (脈)</h1>

<p align="center">
  <strong>Deterministic 2D &amp; 3D native game engine built for systems engineers and coding agents.</strong><br/>
  MIT · 0% royalties · Zero telemetry · 100% Pure <a href="https://github.com/anomalyco/blood">Blood</a> · SDL3 GPU (Metal · Vulkan · D3D12) · 3-tool &lt;500-token Code Mode MCP · bit-exact rollback
</p>

<p align="center">
  <a href="https://myaku.kevinmok.com">Live Showcase</a> ·
  <a href="docs/cheatsheet.md"><strong>Developer Cheatsheet</strong></a> ·
  <a href="#get-started">Get Started</a> ·
  <a href="https://github.com/kevmok/myaku/releases/latest">Latest release</a> ·
  <a href="#code-mode-mcp">Code Mode MCP</a> ·
  <a href="docs/architecture.md">Architecture</a>
</p>

<p align="center">
  <img src="showcase/media/styles/cozy_isometric.png" width="49%" alt="Cozy Miniature Isometric rendered natively on Apple Metal in Myaku" />
  <img src="showcase/media/styles/pixel_platformer_2d.png" width="49%" alt="Moonlit Shrine 2D Pixel Platformer with GPU 2D Radiance Cascades GI" />
</p>
<p align="center">
  <img src="showcase/media/styles/cyberpunk_neon.png" width="49%" alt="Cyberpunk Neon 3D with wet clearcoat reflections and Karis bloom" />
  <img src="showcase/media/styles/topdown_rpg_2d.png" width="49%" alt="Lantern Crypt 2D Action RPG with moving JFA SDF torch shadows" />
</p>

---

## Create a playable game

The v0.3.3 checkout includes seven playable starters. Start with the
[local build instructions](docs/playable-kits.md#build-from-a-checkout)
if your installed release predates these commands.

```sh
myaku new lantern --template topdown2d
myaku play lantern
myaku play lantern --headless
cd lantern
myaku studio
```

In Lantern Crypt, walk north and then east, pick up the lantern with **E**
and brave the embers. **Space** swings your sword and **Shift** dashes.
The recorded route wins after a death and respawn. Move the pickup in
Studio and replay the route to check your edit.

- [Choose a game and edit its rules](docs/playable-kits.md). Run `myaku new --list` for all seven.
- [Build and walk River Gate](docs/greybox.md) with Studio, the CLI or an agent.
- [Rewind a missed jump](docs/studio-history.md#compare-two-jumps) or [transform a 3D selection](docs/viewport-tools.md).
- [Make a local mod](docs/local-plugins.md) with a Studio slider and an agent operation.
- [Reproduce all six demo GIFs](docs/v0.3.3-replays.md) and check the seven reference hashes.

## Why Myaku?

Most engines treat pixels as their only output, forcing engineers and AI agents alike to eyeball screenshots and guess why a physics stack collapsed or a character's foot slid on a slope.

**Myaku** (*myaku*, 脈 — "pulse") is a pure-Blood, fixed-tick 2D & 3D desktop engine whose entire simulation orbits one pure step (`step(mut world, inputs_for_tick) -> events`), paired with a **3-tool Code Mode MCP** (`search`, `describe`, `execute`) in under 500 tokens:

- **Deterministic rollback transactions:** Every agent script runs inside a sandboxed Lua 5.1 VM with bit-exact rollback (`post_hash == pre_hash`) on any error, failed assertion, or NaN HDR render.
- **Speculative A/B sweeps in one turn:** Trial multiple physics, gait, or lighting hypotheses from a single checkpoint inside one `execute` call (`myaku.sim.sweep`) and commit only the winner.
- **Causal proofs, not blind screenshots:** Impulse collapse chains (`myaku.physics.why_collapse`), pathfinding explanations (`myaku.nav.why`), `128×72` object-ID AI vision (`myaku.observe.visibility`), planted-foot slip audits, UI contrast/overlap audits, CPU LDR-FLIP perceptual diffs, and Tear fault-injection multiplayer testing.
- **Zero shipping bloat &amp; 0% royalties:** Shipping builds (`myaku-player`) compile out every MCP, Lua, HTTP, Studio, and inspector symbol — enforced by automated `nm`/`strings` gates (`tools/package_release.sh --verify`).

---

## Try the v0.3.5 showcases from source

Follow two knights through a verified dungeon in **Lantern Crypt**, walk from a rain-soaked pier into shelter in **Outpost**, or cut the link between two local UDP clients. The [play and verification guide](docs/playable-showcases.md) includes controls, recording commands and reproducible checks for saves, audio, accessibility and network recovery.

Run these commands from this checkout after installing the [build prerequisites](#prerequisites).

```sh
mkdir -p .myaku/bin
blood build --release apps/lab -o .myaku/bin/myaku
.myaku/bin/myaku crypt --seed 3 --route --tour --lag 120ms
.myaku/bin/myaku outpost --tour --preset captions
.myaku/bin/myaku net play --clients 2 --lag 120ms
```

Omit `--tour` to take control. Use `crypt --atlas` to browse seeds and watch the physical replay. These commands use the lab built from source. The downloadable release below remains v0.3.0.

## What's New in `v0.3.0`

- **Out-of-the-Box Locomotion &amp; State Machines:** Zero-mocap V2 procedural bipedal gait (spring-mass flight, heel-kick recovery, soft IK, 9 moods, `2.46 µs/char`), `pkg/fsm` `clz`-LCA hierarchical statecharts (`0.06 ms` / 1,000 FSMs, Mermaid/DOT export, 11-check static linter), and Hybrid `LocomotionFsm` + **128-joint GPU skinning** with Quaternius UAL1 / KayKit CC0 retargeting.
- **Two-Tier Plugins &amp; GameplayTags:** Static Blood DAG plugins + deterministic sandboxed Lua 5.1 mods (BLAKE3 `SipKey`, isolated RNG, capability guards, atomic rollback quarantine) paired with `O(1)` Euler-tour `pkg/tags` and 5-stage `DamageContainer` hooks.
- **56-op Semantic MCP &amp; Onboarding DX:** Zero-coordinate `scene.spawn` / `place_on` / `align_flush`, `scene.digest` (3.16× smaller than raw entity dumps), `observe.digest`, `myaku doctor`, 23-line `--help`, and Elm-style diagnostics.
- **Physics, Dual-Grid 2D &amp; 10× Metal Shaders:** Dual-Grid 16→6 tilemaps wired to ghost-vertex chains, analytic curl-noise velocity streaks, 59.94 Hz delta-snapped pacing, micro-shadowing, 4-wave Gerstner / RGB Beer-Lambert water, 1-slider Time-of-Day, Mikkelsen hex-tiling, and Pure-Blood CPU LDR-FLIP perceptual CI.

See the [**Developer Cheatsheet (`docs/cheatsheet.md`)**](docs/cheatsheet.md) for a one-page reference of CLI commands, Lua MCP recipes, and `pkg/` modules.

---

<a id="get-started"></a>

## Get Started (macOS Apple Silicon)

Pick the way you work. No Blood compiler, Homebrew, or Unity/Unreal install is required for the prebuilt bundle, which ships with `myaku`, `myaku-studio`, `libSDL3.0.dylib`, embedded Metal shaders, and all **11 built-in showcase worlds**.

### Option 1 — Claude Desktop (No Terminal)

1. Download [**`myaku-v0.3.0-macos-arm64.mcpb`**](https://github.com/kevmok/myaku/releases/latest/download/myaku-v0.3.0-macos-arm64.mcpb).
2. Open **Claude Desktop → Settings → Extensions** and drag in the `.mcpb` file (or double-click it).
3. Accept the default `~/MyakuGames` folder (Myaku seeds starter 2D &amp; 3D scenes automatically if empty).
4. Ask Claude: *"Load `scenes/sandbox3d.json`, spawn a crate stack flush on the floor, take a Metal shot, and check if it collapses."*

### Option 2 — Claude Code, Codex, OpenCode, or Terminal (1-Line Install)

Install `myaku` + `myaku-studio` + `libSDL3.0.dylib` + all 11 showcase worlds into `~/.myaku` (SHA-256 verified):

```sh
curl -fsSL https://github.com/kevmok/myaku/releases/latest/download/install.sh | sh
myaku doctor
```

Then connect your coding agent:

```sh
# Claude Code
claude mcp add myaku -- "$HOME/.myaku/bin/myaku" mcp --allow-writes

# Codex
codex mcp add myaku -- "$HOME/.myaku/bin/myaku" mcp --allow-writes

# Any other MCP client (prints ready-to-paste JSON or TOML)
myaku mcp --print-client-config cursor --allow-writes
myaku mcp --print-client-config vscode --allow-writes
```

### Option 3 — Cursor or VS Code (1-Click After Running `install.sh`)

Run the 1-line installer above once, then click to register Myaku in your editor:

- [**Install Myaku MCP in Cursor**](https://cursor.com/install-mcp?name=myaku&config=eyJjb21tYW5kIjoiL2Jpbi9zaCIsImFyZ3MiOlsiLWMiLCJleGVjIFwiJEhPTUUvLm15YWt1L2Jpbi9teWFrdVwiIG1jcCAtLXN0ZGlvIC0tYWxsb3ctd3JpdGVzIl19)
- [**Install Myaku MCP in VS Code**](https://vscode.dev/redirect?url=vscode%3Amcp%2Finstall%3F%257B%2522name%2522%3A%2522myaku%2522%2C%2522type%2522%3A%2522stdio%2522%2C%2522command%2522%3A%2522%2Fbin%2Fsh%22%2C%2522args%2522%3A%255B%2522-c%2522%2C%2522exec%2520%255C%2522%2524HOME%252F.myaku%252Fbin%252Fmyaku%255C%2522%2520mcp%2520--stdio%2520--allow-writes%2522%255D%257D)

### Watch Live Edits in a Native Apple Metal Window

Open a live interactive window while your agent edits the world over hardened loopback HTTP (`127.0.0.1`, per-session 256-bit Bearer token, strict `Origin` rejection), or open Myaku Studio directly:

```sh
myaku dev ~/.myaku/starter --mcp-http --allow-writes
myaku-studio --scene ~/.myaku/starter/scenes/cozy_iso3d.json
```

---

<a id="code-mode-mcp"></a>

## Code Mode MCP with three tools and 73 built-in operations

The three tools also expose enabled local extensions under `myaku.ext.<id>.*`.

| Tool | Purpose |
|---|---|
| `search` | Find `myaku.*` operations by keyword, synonym, or namespace (`scene`, `level`, `gameplay`, `sim`, `physics`, `nav`, `observe`, `render`, `procgen`, `vfx`, `net`, `ui`, `assets`, `studio`, `ext`). |
| `describe` | Read exact parameter types, concrete return shapes, error recovery hints, and Lua 5.1 examples before running code. |
| `execute` | Run sandboxed Lua 5.1 inside a bit-exact rollback transaction (dry-run by default), or transactionally verify &amp; reload a compiled Blood module (`language: "blood"`). |

See [Stylized procedural scenes](docs/stylized-procgen.md) for a Lua sweep, a Metal contact sheet, and a shipping player build from the same scene.

### Example: Zero-Coordinate Spawn &amp; Speculative A/B Sweep in One Turn

```lua
myaku.scene.load("scenes/sandbox3d.json")
myaku.scene.spawn({ id = "crate_top", prefab = "crate_oak", place_on = "crate_baku_1" })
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

return best.found and { stable_friction = best.candidate } or { failed_trials = #best.trials }
```

All media calls (`myaku.render.shot`, `contact_sheet`, `compare_lighting`, `record_clip`) return compact metrics plus a `myaku://artifacts/...` `ResourceLink` by default so image bytes never flood agent context.

---

## Interactive lab worlds

Open [the guide to all 13 lab worlds](docs/worlds.md) for controls, repeatable Metal captures and a checkpoint example. In Foxfire Crossing you can run across a bridge, break a support, watch the deck fall into the waves and carve the shoreline. Switch styles with **Q / E** and weather with **F**.

```sh
blood run apps/lab -- worlds crossing --style anime-cel
```

For engine integration, see [destruction and fracture packs](pkg/destruct/README.md), [modular VFX](docs/vfx.md) and [editable terrain](pkg/procgen/SCULPT.md).

## 11 Built-In Native Worlds (2D + 3D)

All 11 worlds ship inside the portable starter pack and render natively on Apple Metal at 1080p60 with synced procedural audio. Watch them live on the [**Showcase Site**](https://myaku.kevinmok.com).

Watch [The Gate Test](showcase/media/features/15_the_gate_test.mp4) and its rainy bridge rematch, [Lantern Crossing](showcase/media/features/16_lantern_crossing.mp4). The [six-second shrine duel](showcase/media/features/14_shrine_duel.mp4) loops the three original exchanges. The [motion showcase guide](docs/showcase-motion.md) explains how to render the films and compare the baked and procedural climbs.

| World | Mode | Key Rendering &amp; Simulation Tech |
|---|---|---|
| **Cozy Miniature Isometric** | Orthographic 3D | Afternoon HDR sun, PCSS shadows, 6 lanterns, lilypad pond, Filmic tone map |
| **Moonlit Shrine Platformer** | 2D Pixel (6×) | Crisp 320×180 pixel art + live GPU **2D Radiance Cascades GI**, coyote/wall-kick physics |
| **Stylized Sky-Shrine** | Stylized 3D | Depth-and-normal ink outlines layered over PBR stone and atmospheric mist |
| **Lantern Crypt RPG** | 2D Top-Down (6×) | Moving torchlight casting **JFA SDF shadows** around pillars + deterministic A* patrols |
| **Dark Dungeon** | Isometric ARPG | 5 point lamps, PCSS shadows, XeGTAO stone joints, low floor fog |
| **Cyberpunk Neon** | 3D Nocturnal | Wet clearcoat asphalt reflections, Karis bloom, AgX tone map, rain &amp; steam |
| **Arcane Library 2D** | 2D Pixel GI (6×) | Swaying lanterns and emissive crystals driving real-time 2D GI + display-res bloom |
| **Coastal Outpost** | 3D Outdoor | Golden-hour HDR sky, 4-wave Gerstner/Beer-Lambert water, Mikkelsen hex-tiling, shoreline foam |
| **Desert Canyon** | 3D Biome Swap | Exact same outpost transformed to red rock purely through declarative scene data |
| **Physics Diorama** | 3D Physics | Continuous collision detection (CCD) marble strike + stacked oak + XPBD cloth |
| **Neon Arcade 2D** | 2D HDR Arcade | High-contrast emissive vector primitives, deterministic hitstop, curl-noise GPU sparks |

---

## Build From Source (Custom Blood Gameplay Modules &amp; Contributors)

Prebuilt macOS arm64 users do **not** need Blood unless they want to compile custom `.blood` gameplay modules or contribute to the engine itself.

### Prerequisites

- [**Blood `0.0.25`**](https://github.com/anomalyco/blood/releases) (`blood --version`)
- **SDL3** (`brew install sdl3` on macOS)
- **Clang 16+** (Xcode Command Line Tools on macOS)

### Build, Test &amp; Verify

```sh
git clone https://github.com/kevmok/myaku.git
cd myaku

# Type-check and lint (0 errors, 0 lint findings)
blood check && blood lint

# Run Apple Metal and native tests, then the std.Tape cases that require the VM
MTL_DEBUG_LAYER=1 blood test --engine native --skip-tag fuzz
blood test --engine vm --tag fuzz pkg/codemode pkg/myaku_mcp

# Build standalone lab/MCP binary & check environment health
mkdir -p .myaku/bin
blood build --release apps/lab -o .myaku/bin/myaku
blood build --release apps/player -o .myaku/bin/myaku-player
.myaku/bin/myaku doctor

# Build & launch Myaku Studio (live 3D Scene + Model Workbench over SDL3 Metal + gameui)
blood build --release apps/studio -o .myaku/bin/myaku-studio
.myaku/bin/myaku-studio --scene scenes/cozy_iso3d.json

# Verify shipping player isolation (zero MCP/Lua/HTTP/lab symbols + foreign-CWD auto-.mpak)
tools/package_release.sh --verify

# Build & verify portable macOS tarball + .mcpb bundle + install.sh + SHA256SUMS.txt
tools/package_dist.sh --verify
```

### Export to the Browser (2D &amp; 3D WebAssembly)

`tools/export_web.sh` (2D, `phys2`, ~220 KB gzipped) and `tools/export_web3d.sh` (3D, `phys3`, ~423 KB gzipped) compile Myaku's real Pure-Blood simulation packages to zero-import `wasm32-unknown-unknown` (`brew install lld`) and bundle them with zero-dependency browser players.

```sh
tools/export_web.sh                                                    # three 2D arcade games -> dist/web-export
tools/export_web.sh --scene scenes/neon2d.json --out /tmp/neon         # one Scene2D
tools/export_web3d.sh                                                  # three 3D WebGL2 demos -> dist/web3d-export
tools/export_web3d.sh --scene scenes/sandbox3d.json --out /tmp/box3d   # one Scene3D
```

---

## Honest Non-Goals

Myaku is **pre-1.0** and intentionally narrow. It is probably **not** the right engine if you need:

- **A mature GUI-first editor with an asset store today:** Use Godot, Unity, or Unreal. (`myaku-studio` is a focused live scene &amp; model workbench, not a sprawling editor suite.)
- **AAA photoreal open-world streaming or console certification:** Out of scope. Myaku targets crisp, deterministic indie 2D &amp; 3D worlds.
- **Frozen pre-1.0 APIs:** Minor releases may break internal Blood APIs as we learn from real games; every release ships migration notes.
- **Prebuilt Windows / Linux binaries today:** `v0.3.0` prebuilt bundles are macOS Apple Silicon (Metal) only. Non-Mac users can run the zero-import WebAssembly demos in any browser now; Vulkan (SPIR-V) and D3D12 (DXIL) native bundles are next on the roadmap.
- **Hiding the language bet:** The engine is 100% pure Blood (`0.0.25`), which is a young language. You do **not** need Blood to build games using the Lua 5.1 sandbox or declarative JSON scenes, and everything is MIT-licensed.

---

## Architecture &amp; Docs

- [**Animation, game feel and gameplay cameras**](docs/animation-and-feel.md) — v0.3.2 branch controls, recording commands and Blood integration guides
- [**`docs/cheatsheet.md`**](docs/cheatsheet.md) — CLI, MCP, and `pkg/` developer reference
- [Playable kits](docs/playable-kits.md), [gameplay primitives](docs/gameplay.md), [action maps](docs/action-map.md), and [prefab variants](docs/prefab-variants.md)
- [Playable showcases](docs/playable-showcases.md) — Lantern Crypt, Outpost, network play and QA
- [`docs/architecture.md`](docs/architecture.md) — Engine architecture, subsystems, and invariant blueprint
- [`skills/myaku-game/SKILL.md`](skills/myaku-game/SKILL.md) — Agent skill guide for Code Mode MCP &amp; CLI workflows
- [`AGENTS.md`](AGENTS.md) — Engineering constraints and invariants
- [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) — Attribution for vendored MIT/Apache/SIL-OFL libraries and offline recipes

## License

Myaku is licensed under the [**MIT License**](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for third-party attributions.
