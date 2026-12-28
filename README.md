<p align="center">
  <img alt="Myaku (脈)" src="assets/logo.png" width="128" />
</p>

<h1 align="center">Myaku (脈)</h1>

<p align="center">
  <strong>Open-source 2D &amp; 3D native game engine built for coding agents.</strong><br/>
  100% pure <a href="https://github.com/anomalyco/blood">Blood</a> on SDL3 GPU (Metal · Vulkan · D3D12). Connect any MCP agent in 60 seconds.
</p>

<p align="center">
  <a href="https://myaku.kevinmok.com">Live Showcase</a> ·
  <a href="#get-started">Get Started</a> ·
  <a href="https://github.com/kevmok/myaku/releases/latest">Releases (macOS arm64)</a> ·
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

## Why Myaku?

Most game engines treat pixels as their only output, forcing AI agents to burn context dumping screenshots and guessing why a physics tower fell or why a character's feet slid on a slope.

**Myaku** (*myaku*, 脈 — "pulse") pairs a native 2D & 3D desktop engine with **3-tool Code Mode MCP** (`search`, `describe`, `execute`) under 500 tokens:

- **Zero compiler required to play & build:** Download a single ~6.7 MB portable macOS Apple Silicon bundle (`myaku` + `libSDL3.0.dylib` + starter worlds) with embedded Metal shaders.
- **Deterministic rollback transactions:** Every agent script runs inside a sandboxed Lua 5.1 VM with bit-exact rollback (`post_hash == pre_hash`) on any error, failed assertion, or NaN HDR render.
- **Speculative A/B sweeps in one turn:** Agents can trial five physics or lighting fixes from a single checkpoint inside one `execute` call (`myaku.sim.sweep`) and commit only the winner.
- **Causal proofs, not blind screenshots:** Impulse collapse chains (`myaku.physics.why_collapse`), pathfinding explanations (`myaku.nav.why`), 128×72 object-ID AI vision (`myaku.observe.visibility`), planted-foot slip audits, UI contrast/overlap audits, and Tear fault-injection multiplayer testing.
- **Zero shipping bloat & 0% royalties:** When you ship your game with `myaku-player`, all MCP, Lua, HTTP, and lab inspector code is compiled out completely — verified by automated symbol gates (`tools/package_release.sh --verify`).

---

<a id="get-started"></a>

## Get Started (macOS Apple Silicon)

Pick the way you work. No Blood compiler, Homebrew, or Unity/Unreal install is required for the prebuilt bundle.

### Option 1 — Claude Desktop (No Terminal)

1. Download [**`myaku-v0.2.0-macos-arm64.mcpb`**](https://github.com/kevmok/myaku/releases/latest/download/myaku-v0.2.0-macos-arm64.mcpb) (6.9 MB).
2. Open **Claude Desktop → Settings → Extensions** and drag in the `.mcpb` file (or double-click it).
3. Accept the default `~/MyakuGames` folder (Myaku seeds 2D and 3D starter scenes automatically if it is empty).
4. Ask Claude: *"Load `scenes/sandbox3d.json`, take a screenshot, and build a taller crate tower with glowing twilight lighting."*

### Option 2 — Claude Code, Codex, OpenCode, or Terminal (1-Line Install)

Install `myaku` + `myaku-studio` + `libSDL3.0.dylib` + starter worlds into `~/.myaku` (SHA-256 verified):

```sh
curl -fsSL https://github.com/kevmok/myaku/releases/latest/download/install.sh | sh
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

### Option 4 — Just Paste This Into Your AI

Not sure which button to click? Paste this message into Claude Code, Codex, Cursor, or OpenCode:

> Install Myaku with `curl -fsSL https://github.com/kevmok/myaku/releases/latest/download/install.sh | sh`, register `~/.myaku/bin/myaku mcp --allow-writes` as an MCP server, open the starter 3D scene in `~/.myaku/starter`, render a Metal screenshot, and launch the live window so I can see it.

### Watch Live Edits in a Native Apple Metal Window

Open a live interactive window while your agent edits the world over hardened loopback HTTP (`127.0.0.1`, per-session 256-bit Bearer token, strict `Origin` rejection):

```sh
myaku dev ~/.myaku/starter --mcp-http --allow-writes
```

---

<a id="code-mode-mcp"></a>

## Code Mode MCP: 3 Tools, 51 Engine Ops, Under 500 Tokens

Instead of dumping 100+ individual MCP tool schemas into your agent's context window, Myaku exposes only three tools:

| Tool | Purpose |
|---|---|
| `search` | Find `myaku.*` operations by keyword, synonym, or namespace (`scene`, `sim`, `physics`, `nav`, `observe`, `render`, `net`, `ui`, `assets`, `studio`). |
| `describe` | Read exact parameter types, concrete return shapes, error recovery hints, and Lua 5.1 examples before running code. |
| `execute` | Run sandboxed Lua 5.1 inside a bit-exact rollback transaction (dry-run by default), or transactionally verify & reload a compiled Blood module (`language: "blood"`). |

### Example: Fix a Collapsing Tower in One Agent Turn

```lua
myaku.scene.load("scenes/sandbox3d.json")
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

## 11 Built-In Native Worlds (2D + 3D)

Every world below renders natively on Apple Metal at 1080p60 with synced procedural audio. Watch them live on the [**Showcase Site**](https://myaku.kevinmok.com).

| World | Mode | Key Rendering & Simulation Tech |
|---|---|---|
| **Cozy Miniature Isometric** | Orthographic 3D | Afternoon HDR sun, PCSS shadows, 6 lanterns, lilypad pond, Filmic tone map |
| **Moonlit Shrine Platformer** | 2D Pixel (6×) | Crisp 320×180 pixel art + live GPU **2D Radiance Cascades GI**, coyote/wall-kick physics |
| **Stylized Sky-Shrine** | Stylized 3D | Depth-and-normal ink outlines layered over PBR stone and atmospheric mist |
| **Lantern Crypt RPG** | 2D Top-Down (6×) | Moving torchlight casting **JFA SDF shadows** around pillars + deterministic A* patrols |
| **Dark Dungeon** | Isometric ARPG | 5 point lamps, PCSS shadows, XeGTAO stone joints, low floor fog |
| **Cyberpunk Neon** | 3D Nocturnal | Wet clearcoat asphalt reflections, Karis bloom, AgX tone map, rain & steam |
| **Arcane Library 2D** | 2D Pixel GI (6×) | Swaying lanterns and emissive crystals driving real-time 2D GI + display-res bloom |
| **Coastal Outpost** | 3D Outdoor | Golden-hour HDR sky, split-sum IBL, terrain layers, shoreline foam |
| **Desert Canyon** | 3D Biome Swap | Exact same outpost transformed to red rock purely through declarative scene data |
| **Physics Diorama** | 3D Physics | Continuous collision detection (CCD) marble strike + stacked oak + XPBD cloth |
| **Neon Arcade 2D** | 2D HDR Arcade | High-contrast emissive vector primitives, deterministic hitstop, GPU sparks |

---

## Build From Source (Custom Blood Gameplay Modules & Linux/Contributors)

Prebuilt macOS arm64 users do **not** need Blood unless they want to compile custom `.blood` gameplay modules or contribute to the engine itself.

### Prerequisites

- [**Blood `0.0.25`**](https://github.com/anomalyco/blood/releases) (`blood --version`)
- **SDL3** (`brew install sdl3` on macOS)
- **Clang 16+** (Xcode Command Line Tools on macOS)

### Build, Test & Verify

```sh
git clone https://github.com/kevmok/myaku.git
cd myaku

# Type-check and lint (must be 0 findings)
blood check && blood lint

# Run native Apple Metal test suites
MTL_DEBUG_LAYER=1 blood test --engine native

# Build standalone lab/MCP binary
blood build --release apps/lab -o .myaku/bin/myaku

# Build & launch Myaku Studio (live 3D Scene + Model Workbench over SDL3 Metal + gameui)
blood build --release apps/studio -o .myaku/bin/myaku-studio
.myaku/bin/myaku-studio --mode scene --scene scenes/cozy_iso3d.json --mcp-http 127.0.0.1:7788 --token-file /tmp/myaku-studio.token

# Verify shipping player isolation (zero MCP/Lua/HTTP/lab symbols in myaku-player)
tools/package_release.sh --verify

# Build portable macOS tarball + .mcpb bundle + install.sh + SHA256SUMS.txt
tools/package_dist.sh --verify
```

### Export to the Browser (2D & 3D WebAssembly)

`tools/export_web.sh` (2D, `phys2`, ~220 KB gzipped) and `tools/export_web3d.sh` (3D, `phys3`, ~423 KB gzipped) compile Myaku's real Pure-Blood simulation packages to zero-import `wasm32-unknown-unknown` (`brew install lld`) and bundle them with zero-dependency browser players.

```sh
tools/export_web.sh                                                    # three 2D arcade games -> dist/web-export
tools/export_web.sh --scene scenes/neon2d.json --out /tmp/neon         # one Scene2D
tools/export_web3d.sh                                                  # three 3D WebGL2 demos -> dist/web3d-export
tools/export_web3d.sh --scene scenes/sandbox3d.json --out /tmp/box3d   # one Scene3D
```

Embed either player in any page (or drive a Three.js `CanvasTexture`):

```js
import { createMyakuWebPlayer } from "./myaku-web-player.mjs"
const player2d = createMyakuWebPlayer(canvas2d, { wasmUrl: "myaku_web.wasm", gameId: 0, attractMode: true })

import { createMyakuWeb3DPlayer } from "./myaku-web3d-player.mjs"
const player3d = createMyakuWeb3DPlayer(canvas3d, { wasmUrl: "myaku_web3d.wasm", gameId: 0, attractMode: true })
```

---

## Architecture & Docs

- [`docs/architecture.md`](docs/architecture.md) — Engine architecture, subsystems, and invariant blueprint
- [`skills/myaku-game/SKILL.md`](skills/myaku-game/SKILL.md) — Agent skill guide for Code Mode MCP & CLI workflows
- [`AGENTS.md`](AGENTS.md) — Engineering constraints and invariants
- [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) — Attribution for vendored MIT/Apache/SIL-OFL libraries and offline recipes

## License

Myaku is licensed under the [**MIT License**](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for third-party attributions.
