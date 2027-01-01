#!/usr/bin/env bash
# Package portable macOS Apple Silicon distribution artifacts for Myaku:
#   1. myaku-v<VER>-macos-arm64.tar.gz   (CLI + MCP server + myaku-studio + libSDL3 + starter pack + SKILL.md)
#   2. myaku-v<VER>-macos-arm64.mcpb     (One-click Claude Desktop binary extension, Manifest 0.3)
#   3. install.sh                        (SHA-256 verified macOS one-line installer)
#   4. SHA256SUMS.txt                    (Checksums for release archives)
set -euo pipefail
command -v blood >/dev/null 2>&1 || export PATH="$PATH:$HOME/.blood/bin"
export LC_ALL=C

usage() { echo "usage: tools/package_dist.sh [--version X.Y.Z] [--out DIR] [--verify]"; }
die() { echo "package_dist: $*" >&2; exit 1; }

root=$(cd "$(dirname "$0")/.." && pwd -P)

# Shared by the portable archives, Universal app and Linux AppImage. Keep
# creator-only web sources out of the native SDK and the player asset pack.
web_payload() (
    local mode=$1 share=$2
    cd "$root"
    if [[ $mode == --stage-web ]]; then
        for dir in web web_sdk web_shaders web-SHA256SUMS.txt; do
            [[ ! -e "$share/$dir" && ! -L "$share/$dir" ]] || die "web destination already exists: $share/$dir"
        done
        if [[ -n "${MYAKU_MATERIAL_COOK_BIN:-}" && -x "$MYAKU_MATERIAL_COOK_BIN" ]]; then
            "$MYAKU_MATERIAL_COOK_BIN" --cook-web3d-shipping "$share/web_shaders"
        else
            blood run --frozen tools/material_cook -- --cook-web3d-shipping "$share/web_shaders"
        fi
    fi
    python3 - "$mode" "$share" <<'PY'
from pathlib import Path
import hashlib, json, re, shutil, sys

stage = sys.argv[1] == "--stage-web"
share = Path(sys.argv[2])
web_sdk = json.loads(Path("tools/web_sdk.json").read_text(encoding="utf-8"))

def build_web_lock_bytes() -> bytes:
    raw = Path("package.lock").read_text(encoding="utf-8").replace("\r\n", "\n")
    blocks = {}
    for m in re.finditer(r'(?m)^([ \t]*LockedDep\s*\{[\s\S]*?^\s*\})', raw):
        blk = m.group(1)
        nm = re.search(r'name:\s*"([^"]+)"', blk)
        if not nm:
            continue
        name = nm.group(1)
        if name in web_sdk["blood"]:
            if name in blocks:
                sys.exit(f"duplicate LockedDep {name} in package.lock")
            blocks[name] = blk
    missing = [d for d in web_sdk["blood"] if d not in blocks]
    if missing:
        sys.exit(f"missing web Blood deps in package.lock: {missing}")
    ordered = [blocks[d] for d in web_sdk["blood"]]
    return ("Lock {\n  deps: [\n" + "\n".join(ordered) + "\n  ]\n}\n").encode("utf-8")

files = {}
generated = {}
for name in ("index.html", "myaku_web.mjs", "host.mjs", "canvas2d.mjs", "input2d.mjs",
             "audio_web.mjs", "audio_worklet.js", "storage_web.mjs", "renderer3d_webgpu.mjs"):
    files["web/" + name] = Path("web", name)
for pkg in web_sdk["dirs"]:
    src = Path("pkg", pkg)
    for path in src.glob("*.blood"):
        if not path.name.endswith("_tests.blood"):
            files["web_sdk/" + path.as_posix()] = path
    if "web_sdk/pkg/" + pkg + "/package.blood" not in files:
        sys.exit(f"missing package manifest for {pkg}")
files["web_sdk/package.lock"] = None
generated["web_sdk/package.lock"] = build_web_lock_bytes()
for name in ("wgsl_manifest.json", "pbr3d.vert.wgsl.pack.json", "pbr3d.frag.wgsl.pack.json",
             "depth.vert.wgsl.pack.json"):
    files["web_shaders/" + name] = None

rows = []
for rel, src in sorted(files.items()):
    path = share / rel
    if stage and src:
        if src.is_symlink() or not src.is_file():
            sys.exit(f"invalid web source {src}")
        path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(src, path)
    elif stage and rel in generated:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(generated[rel])
    if path.is_symlink() or not path.is_file() or not path.stat().st_size:
        sys.exit(f"invalid web payload {rel}")
    data = path.read_bytes()
    if src and data != src.read_bytes():
        sys.exit(f"stale web payload {rel}")
    if rel in generated and data != generated[rel]:
        sys.exit(f"stale generated web payload {rel}")
    rows.append(f"{hashlib.sha256(data).hexdigest()}  {rel}\n")
allowed = {share / rel for rel in files}
allowed.update(p for path in files for p in (share / path).parents)
for name in ("web", "web_sdk", "web_shaders"):
    base = share / name
    if base.is_symlink() or any(p.is_symlink() or p not in allowed for p in base.rglob("*")):
        sys.exit(f"unexpected file or link in {base}")
inventory = share / "web-SHA256SUMS.txt"
if stage:
    inventory.write_bytes("".join(rows).encode())
if inventory.is_symlink() or inventory.read_bytes() != "".join(rows).encode():
    sys.exit("web payload SHA-256 inventory mismatch")
print(f"[Structural] Verified {len(rows)} web payload files")
PY
)

if [[ ${1:-} == --stage-web || ${1:-} == --verify-web ]]; then
    [[ $# == 2 && $2 == /* ]] || die "expected an absolute share/myaku directory"
    web_payload "$1" "$2"
    exit
fi

manifest_version=$(sed -n 's/^pub const ENGINE_VERSION: str = "\([^"]*\)".*/\1/p' "$root/pkg/core/manifest.blood")
[[ -n "$manifest_version" ]] || die "cannot read ENGINE_VERSION from pkg/core/manifest.blood"

version="$manifest_version"
out=""
verify=false
while (($#)); do
    case "$1" in
        --version)
            [[ -n "${2:-}" && "$2" != -* ]] || { usage >&2; exit 2; }
            version="${2#v}"
            shift 2 ;;
        --out)
            [[ -n "${2:-}" && "$2" != -* ]] || { usage >&2; exit 2; }
            out="$2"
            shift 2 ;;
        --verify)
            verify=true
            shift ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done
[[ "$version" == "$manifest_version" ]] || die "--version '$version' disagrees with pkg/core/manifest.blood ENGINE_VERSION '$manifest_version'"

out=${out:-"$root/dist/release-v$version"}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
cd "$root"

[[ -f "$root/LICENSE" ]] || die "missing LICENSE at repo root"
[[ -f "$root/install.sh" ]] || die "missing install.sh at repo root"
[[ -f "$root/site/public/assets/logo.png" ]] || die "missing 128x128 icon at site/public/assets/logo.png"

scratch=$(mktemp -d "${TMPDIR:-/tmp}/myaku-dist.XXXXXX")
trap 'rm -rf "$scratch"' EXIT

source "$root/tools/sdl3_macos.sh"
use_pinned_sdl

echo "Building portable release myaku (apps/lab), myaku-studio (apps/studio), myaku-player (apps/player), build_sdk, and shipping_audit..."
mkdir -p "$scratch/bin"
myaku_bin="$scratch/bin/myaku"
studio_bin="$scratch/bin/myaku-studio"
kit_player="$scratch/bin/myaku-player"
build_sdk_bin="$scratch/bin/build_sdk"
shipping_audit_bin="$scratch/bin/shipping_audit"
blood build --frozen --release apps/lab -o "$myaku_bin"
blood build --frozen --release apps/studio -o "$studio_bin"
blood build --frozen --release apps/player -o "$kit_player"
blood build --frozen --release tools/build_sdk -o "$build_sdk_bin"
blood build --frozen --release tools/shipping_audit -o "$shipping_audit_bin"

bundle_sdl_and_sign "$myaku_bin" "$studio_bin" "$kit_player"

ver_out=$("$myaku_bin" --version)
[[ "$ver_out" == "myaku $version" ]] || die "expected 'myaku $version', got '$ver_out'"
studio_ver_out=$("$studio_bin" --version)
[[ "$studio_ver_out" == "myaku-studio $version" ]] || die "expected 'myaku-studio $version', got '$studio_ver_out'"
[[ "$("$kit_player" --version)" == "myaku-player $version" ]] || die "player version mismatch"
"$studio_bin" --help >/dev/null || die "myaku-studio --help failed"

# Assemble self-contained starter workspace (all 11 showcase worlds + sandboxes, cams, prefabs, assets, font, locales).
starter="$scratch/starter"
mkdir -p "$starter/scenes/cams" "$starter/prefabs/vfx" "$starter/assets/fonts" "$starter/assets/models" "$starter/locales" "$starter/recipes/materials"
cat > "$starter/game.json" <<GAMEJSON
{
  "name": "Myaku Starter",
  "version": "$version",
  "tick_rate": 60,
  "window_width": 1280,
  "window_height": 720,
  "window_title": "Myaku Starter",
  "audio_sample_rate": 48000,
  "swapchain_mode": "sdr_linear",
  "font_path": "assets/fonts/JetBrainsMono-Regular.ttf",
  "entry_scene": "scenes/sandbox3d.json"
}
GAMEJSON

showcase_scenes=(
    cozy_iso3d.json
    platformer2d.json
    courtyard_stylized3d.json
    topdown_rpg2d.json
    dungeon3d.json
    cyberpunk3d.json
    arcane_library2d.json
    outpost3d.json
    outpost3d_arid.json
    physics_diorama3d.json
    neon2d.json
)
for scene in sandbox2d.json sandbox3d.json courtyard3d.json metrics_zoo3d.json "${showcase_scenes[@]}"; do
    [[ -f "$root/scenes/$scene" ]] || die "missing starter scene scenes/$scene"
    cp "$root/scenes/$scene" "$starter/scenes/$scene"
done
cp "$root"/scenes/cams/*.cam.json "$starter/scenes/cams/"
cp "$root"/prefabs/*.json "$starter/prefabs/"
cp "$root"/prefabs/vfx/{recipes,looks,sets}.json "$starter/prefabs/vfx/"
cp "$root/recipes/materials/celadon.json" "$starter/recipes/materials/"
cp "$root/assets/fonts/JetBrainsMono-Regular.ttf" "$root/assets/fonts/OFL.txt" "$starter/assets/fonts/"
cp "$root"/assets/models/*.glb "$starter/assets/models/"
cp -R "$root/assets/outdoor" "$starter/assets/outdoor"
cp -R "$root/assets/showcase" "$starter/assets/showcase"
cp "$root/locales/en.json" "$root/locales/fr.json" "$starter/locales/"
mkdir -p "$starter/plugins" "$starter/.vscode"
cp -R "$root/plugins/bounce" "$starter/plugins/"
cp "$root/myaku.lock" "$starter/"
cp -R "$root/schemas" "$starter/"
cp "$root/.vscode/settings.json" "$starter/.vscode/"
cat > "$starter/AGENTS.md" <<'STARTER_AGENTS'
# Myaku Starter Workspace

Use Myaku's 3-tool Code Mode MCP server (`search`, `describe`, `execute`) to inspect, edit,
simulate, and render scenes in this workspace.

Included showcase worlds (11) & sandboxes:
- `scenes/cozy_iso3d.json` — Cozy Miniature Isometric (orthographic 3D, PCSS shadows, 6 lanterns, lilypad pond)
- `scenes/platformer2d.json` — Moonlit Shrine Platformer (2D pixel art + live GPU 2D Radiance Cascades GI)
- `scenes/courtyard_stylized3d.json` — Stylized Sky-Shrine (3D ink outlines over PBR stone & mist)
- `scenes/topdown_rpg2d.json` — Lantern Crypt RPG (2D top-down + moving JFA SDF torch shadows)
- `scenes/dungeon3d.json` — Dark Dungeon (isometric ARPG, 5 lamps, PCSS, XeGTAO, low floor fog)
- `scenes/cyberpunk3d.json` — Cyberpunk Neon (wet clearcoat asphalt, Karis bloom, AgX tone map)
- `scenes/arcane_library2d.json` — Arcane Library 2D (pixel 2D GI + swaying lanterns & bloom)
- `scenes/outpost3d.json` — Coastal Outpost (golden-hour HDR sky, terrain layers, Gerstner water & foam)
- `scenes/outpost3d_arid.json` — Desert Canyon (data-only biome swap of Coastal Outpost)
- `scenes/physics_diorama3d.json` — Physics Diorama (CCD marble strike, stacked oak, XPBD cloth)
- `scenes/neon2d.json` — Neon Arcade 2D (HDR emissive vector primitives, hitstop, GPU sparks)
- `scenes/sandbox3d.json` — 3D physics sandbox (crates, ramp, steel ball, pendulum, spring)
- `scenes/sandbox2d.json` — 2D physics sandbox (wooden crates, ramp, bouncing balls)
- `scenes/courtyard3d.json` — 3D PBR courtyard with textured stone, lanterns, and shadows
- `scenes/metrics_zoo3d.json` — controller clearances for `myaku metrics audit`

Review `plugins/bounce/plugin.json` before opting in with `myaku studio --plugins`.
Use `myaku new --list` to see the seven playable projects you can create.

Start with `search({ query: "load scene" })` or load a scene directly in Lua:
`myaku.scene.load("scenes/sandbox3d.json")`.
STARTER_AGENTS

# ---------------------------------------------------------------------------
# Artifact 1: CLI + MCP + Studio macOS arm64 tarball
# ---------------------------------------------------------------------------
tar_stage="$scratch/tarball/myaku"
mkdir -p "$tar_stage/bin" "$tar_stage/skills/myaku-game"
cp -p "$myaku_bin" "$studio_bin" "$kit_player" "$scratch/bin/$sdl" "$tar_stage/bin/"
# Export the content-addressed shipping runtime+host SDK closure directly from the
# reviewed isolation policy (zero pkg/author, zero tests, zero Studio shaders) and audit it.
"$build_sdk_bin" --root "$root" --out "$tar_stage/sdk" --version "$version"
"$shipping_audit_bin" --sdk "$tar_stage/sdk"
web_payload --stage-web "$tar_stage/share/myaku"
cp -R "$starter" "$tar_stage/starter"
cp "$root/skills/myaku-game/SKILL.md" "$tar_stage/skills/myaku-game/SKILL.md"
cp "$root/LICENSE" "$root/THIRD_PARTY_NOTICES.md" "$tar_stage/"
printf 'Myaku v%s (macOS Apple Silicon)\n\n' "$version" > "$tar_stage/README.txt"
cat >> "$tar_stage/README.txt" <<'README'
Keep bin/myaku, bin/myaku-player, bin/myaku-studio and bin/libSDL3.0.dylib together.
Keep share/, the immutable sdks/ (or sdk/) closure and starter/ directory next to bin to create
and build pinned playable projects (`myaku.toolchain.json`).

Quickstart:
  ./bin/myaku doctor
  ./bin/myaku new first --template 2d
  ./bin/myaku sdk fetch first
  ./bin/myaku play first --headless --json
  ./bin/myaku play first --frames 3
  ./bin/myaku play first
  ./bin/myaku package first --out first-release --verify
  ./bin/myaku new second --template 3d
  ./bin/myaku play second --headless --json
  ./bin/myaku play second --frames 3
  ./bin/myaku new lantern --template topdown2d
  ./bin/myaku play lantern --headless
  ./bin/myaku play lantern --headless --json
  (cd lantern && ../bin/myaku studio)
  (cd starter && ../bin/myaku worlds crossing --style anime-cel)
  ./bin/myaku --version
  ./bin/myaku mcp --stdio --workspace ./starter --allow-writes
  ./bin/myaku dev ./starter --mcp-http --allow-writes
  ./bin/myaku-studio --scene ./starter/scenes/cozy_iso3d.json
  ./bin/myaku-studio --mode workbench --model ./starter/assets/models/hero_explorer.glb
  ./bin/myaku mcp --print-client-config claude --allow-writes

Install the pinned Blood compiler on PATH for compiled projects. The fetch
step can be skipped when the locked dependencies are already cached.
Change STEP_SCORE in first/src/main.blood to 2 and replay to see a faster bounce.

Full guide: https://github.com/kevmok/myaku
README

tar_name="myaku-v${version}-macos-arm64.tar.gz"
tar -C "$scratch/tarball" -czf "$out/$tar_name" myaku

# ---------------------------------------------------------------------------
# Artifact 2: Claude Desktop .mcpb binary extension (Manifest 0.3)
# ---------------------------------------------------------------------------
mcpb_stage="$scratch/mcpb"
mkdir -p "$mcpb_stage/bin" "$mcpb_stage/skills/myaku-game"
cp -p "$myaku_bin" "$scratch/bin/$sdl" "$mcpb_stage/bin/"
cp -R "$tar_stage/share" "$mcpb_stage/share"
cp -R "$starter" "$mcpb_stage/starter"
cp "$root/skills/myaku-game/SKILL.md" "$mcpb_stage/skills/myaku-game/SKILL.md"
cp "$root/site/public/assets/logo.png" "$mcpb_stage/icon.png"
cp "$root/LICENSE" "$root/THIRD_PARTY_NOTICES.md" "$mcpb_stage/"

cat > "$mcpb_stage/manifest.json" <<MANIFEST
{
  "manifest_version": "0.3",
  "name": "myaku",
  "display_name": "Myaku Game Engine",
  "version": "$version",
  "description": "Open-source 2D and 3D native Metal game engine for AI agents over 3-tool Code Mode MCP.",
  "long_description": "Build, simulate, debug, and render native 2D and 3D desktop games with Claude using Myaku's 3-tool Code Mode MCP server (search, describe, execute). Includes deterministic rollback transactions, speculative physics sweeps, causal diagnostics, and native Apple Metal rendering with zero external dependencies.",
  "author": {
    "name": "Kevin Mok",
    "url": "https://github.com/kevmok/myaku"
  },
  "repository": {
    "type": "git",
    "url": "https://github.com/kevmok/myaku"
  },
  "homepage": "https://github.com/kevmok/myaku",
  "documentation": "https://github.com/kevmok/myaku#readme",
  "support": "https://github.com/kevmok/myaku/issues",
  "icon": "icon.png",
  "keywords": ["game-engine", "2d", "3d", "metal", "physics", "code-mode", "blood"],
  "license": "MIT",
  "server": {
    "type": "binary",
    "entry_point": "bin/myaku",
    "mcp_config": {
      "command": "\${__dirname}/bin/myaku",
      "args": [
        "mcp",
        "--stdio",
        "--workspace",
        "\${user_config.workspace_dir}",
        "--allow-writes",
        "--init-starter"
      ]
    }
  },
  "user_config": {
    "workspace_dir": {
      "type": "directory",
      "title": "Game Project Folder",
      "description": "Folder where Myaku creates and edits your game scenes and assets. Empty folders are seeded automatically with 2D and 3D starter scenes.",
      "default": "\${HOME}/MyakuGames",
      "required": true
    }
  },
  "tools": [
    {
      "name": "search",
      "description": "Search Myaku engine operations by keyword or namespace."
    },
    {
      "name": "describe",
      "description": "Inspect exact parameter types, return shapes, and Lua examples for Myaku operations."
    },
    {
      "name": "execute",
      "description": "Run a sandboxed Lua 5.1 script against the live game engine inside a deterministic rollback transaction."
    }
  ],
  "compatibility": {
    "claude_desktop": ">=0.10.0",
    "platforms": ["darwin"]
  }
}
MANIFEST

mcpb_name="myaku-v${version}-macos-arm64.mcpb"
rm -f "$out/$mcpb_name"
(cd "$mcpb_stage" && zip -q -r "$out/$mcpb_name" .)

# ---------------------------------------------------------------------------
# Artifact 3 & 4: install.sh + SHA256SUMS.txt
# ---------------------------------------------------------------------------
# The downloadable installer must default to its own release, including when
# testing an unpublished build. Replace only the exact release version fields.
python3 - "$root/install.sh" "$out/install.sh" "$version" <<'PYEOF'
import pathlib, sys
src, dst, ver = sys.argv[1:]
lines = pathlib.Path(src).read_text().splitlines(keepends=True)
out_lines = []
replaced_default = 0
replaced_curl = 0
replaced_env_comment = 0
for line in lines:
    if line.startswith('VERSION="${MYAKU_VERSION:-v'):
        out_lines.append(f'VERSION="${{MYAKU_VERSION:-v{ver}}}"\n')
        replaced_default += 1
    elif line.startswith("#   curl -fsSL https://github.com/kevmok/myaku/releases/download/v"):
        out_lines.append(f"#   curl -fsSL https://github.com/kevmok/myaku/releases/download/v{ver}/install.sh | sh\n")
        replaced_curl += 1
    elif line.startswith("#   MYAKU_VERSION     Release tag to install,"):
        out_lines.append(f"#   MYAKU_VERSION     Release tag to install, e.g. v{ver} (default: v{ver})\n")
        replaced_env_comment += 1
    else:
        out_lines.append(line)
assert replaced_default == 1, f"expected 1 VERSION default in install.sh, replaced {replaced_default}"
assert replaced_curl == 1, f"expected 1 curl example in install.sh, replaced {replaced_curl}"
assert replaced_env_comment == 1, f"expected 1 MYAKU_VERSION comment in install.sh, replaced {replaced_env_comment}"
pathlib.Path(dst).write_text("".join(out_lines))
PYEOF
chmod +x "$out/install.sh"
(
    cd "$out"
    shasum -a 256 "$tar_name" "$mcpb_name" > SHA256SUMS.txt
)

if $verify; then
    echo "Verifying tarball, installer, and .mcpb bundle from isolated temp directories..."

    # 1. Verify install.sh end-to-end into an isolated MYAKU_HOME (no PATH edits).
    test_home="$scratch/test_install_home"
    MYAKU_HOME="$test_home" MYAKU_VERSION="" MYAKU_ARCHIVE_DIR="$out" MYAKU_NO_PATH=1 sh "$out/install.sh"
    web_payload --verify-web "$test_home/share/myaku"
    [[ "$("$test_home/bin/myaku" --version)" == "myaku $version" ]] || die "installed myaku --version mismatch"
    [[ "$("$test_home/bin/myaku-studio" --version)" == "myaku-studio $version" ]] || die "installed myaku-studio --version mismatch"
    "$test_home/bin/myaku-studio" --help >/dev/null || die "installed myaku-studio --help failed"

    # 1a. Verify the installed immutable SDK slot, current.json pointer, and shipping_audit --sdk.
    [[ -f "$test_home/sdks/current.json" && ! -L "$test_home/sdks/current.json" ]] || die "missing installed sdks/current.json"
    installed_sdk_dir=$(python3 - "$test_home" "$version" <<'PYEOF'
import json, pathlib, sys
home, ver = pathlib.Path(sys.argv[1]), sys.argv[2]
cur = json.loads((home / "sdks" / "current.json").read_text())
assert cur["schema_version"] == 1 and cur["sdk_version"] == ver, cur
slot = home / "sdks" / cur["slot"]
assert slot.is_dir() and not slot.is_symlink(), slot
m = json.loads((slot / "sdk-manifest.json").read_text())
assert m["engine_version"] == ver and m["sdk_digest"] == cur["sdk_digest"], (cur, m)
print(slot)
PYEOF
    )
    "$shipping_audit_bin" --sdk "$installed_sdk_dir"

    # Exercise the installed immutable SDK without access to a source checkout.
    mkdir -p "$scratch/games"
    # The subshell must stop on the first error. Putting it on the left of
    # || would disable errexit throughout the entire sequence.
    set +e
    (
        set -e
        cli="$test_home/bin/myaku"
        cd "$scratch/games"
        "$cli" metrics audit
        verify_installed_live() {
            local game="$1" log="$scratch/$1-inst-live.log"
            env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
                MYAKU_HOME="$test_home" "$cli" play "$game" --frames 3 > "$log" 2>&1
            grep -Eq '^myaku-player: presented=[1-3] \(frames=3\); exiting cleanly$' "$log"
        }
        for kit in toy2d arcade2d topdown2d platformer2d cozy3d sandbox3d character3d; do
            env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR \
                MYAKU_HOME="$test_home" "$cli" new "$kit" --template "$kit"
            test -f "$kit/myaku.toolchain.json"
            test -f "$kit/package.lock"
            test ! -e "$kit/engine"
            test ! -e "$kit/workspace.blood"
            env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
                MYAKU_HOME="$test_home" "$cli" play "$kit" --headless --json > "$scratch/$kit-cli.json"
            env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
                MYAKU_HOME="$test_home" "$cli" play "$kit" --headless > "$scratch/$kit-headless.log"
            python3 - "$kit" "$scratch/$kit-cli.json" "$scratch/$kit-headless.log" "$root/tests/compat/v0310/untouched_cli_digests.json" "$version" "$kit/myaku.toolchain.json" <<'PYEOF'
import json, re, sys
kit, cli_path, human_path, ref_path, ver, pin_path = sys.argv[1:]
cli = json.load(open(cli_path))
ref = json.load(open(ref_path))[kit]["play"]
pin = json.load(open(pin_path))
assert pin["schema_version"] == 1 and pin["sdk_version"] == ver, pin
for field in (
    "project_name", "dimension", "scenario", "kind", "passed", "ticks",
    "first_win_tick", "first_loss_tick", "paused_ticks", "menu_opened",
    "state_hash", "events_count", "matched_events", "event_names",
    "checkpoint_tick", "checkpoint_matched",
):
    assert field in cli, f"{kit} missing required report field {field}"
assert cli["passed"] is True and cli["checkpoint_matched"] is True, cli
for field in (
    "project_name", "scenario", "passed", "ticks", "first_win_tick",
    "first_loss_tick", "paused_ticks", "menu_opened", "state_hash",
    "events_count", "matched_events", "event_names", "checkpoint_tick",
    "checkpoint_matched",
):
    assert cli[field] == ref[field], f"{kit} installed pinned SDK diverged on {field}: got {cli[field]!r}, expected {ref[field]!r}"
human = open(human_path).read()
assert re.search(rf'(?:^|\s)state_hash={ref["state_hash"]}(?:\s|$)', human), (
    f"{kit} human output missing exact token state_hash={ref['state_hash']}: {human!r}"
)
PYEOF
            verify_installed_live "$kit"
            (cd "$kit" && MYAKU_HOME="$test_home" "$cli" studio --hidden --auto-exit-frames 3 --screenshot-out "$scratch/$kit.png")
            test -s "$scratch/$kit.png"
        done

        # Verify minimal 2d/3d templates emit pinned SDK projects without checkout paths,
        # carry pinned instructions and run through the installed headless and interactive hosts.
        cold_home="$scratch/cold-home"
        cold_pkg_cache="$scratch/cold-pkg-cache"
        mkdir -p "$cold_home" "$cold_pkg_cache"
        for tmpl in 2d 3d; do
            env -u MYAKU_SDK_DIR MYAKU_HOME="$test_home" "$cli" new "min_$tmpl" --template "$tmpl"
            test -f "min_$tmpl/myaku.toolchain.json"
            test -f "min_$tmpl/package.lock"
            test -s "min_$tmpl/assets.manifest.json"
            if grep -Fq "../myaku" "min_$tmpl/package.blood"; then die "min_$tmpl/package.blood leaked ../myaku"; fi
            grep -Fq "myaku sdk run" "min_$tmpl/AGENTS.md" || die "min_$tmpl/AGENTS.md missing pinned instructions"
            env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
                MYAKU_HOME="$test_home" "$cli" play "min_$tmpl" --headless --json > "$scratch/min_$tmpl-cli.json"
            grep -Fq '"passed":true' "$scratch/min_$tmpl-cli.json"
            grep -Fq '"checkpoint_verified":true' "$scratch/min_$tmpl-cli.json"
            verify_installed_live "min_$tmpl"
        done

        # A declared asset can sort ahead of smoke without being a runnable checkpoint.
        cp min_2d/scenarios/{smoke,boss}.json
        python3 - min_2d/assets.manifest.json <<'PYEOF'
import json, pathlib, sys
path = pathlib.Path(sys.argv[1])
graph = json.loads(path.read_text())
graph["entries"].append({"path": "scenarios/boss.json", "kind": "scenario", "required": True})
graph["entries"].sort(key=lambda e: e["path"])
path.write_text(json.dumps(graph))
PYEOF
        for game in min_2d toy2d; do
            env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
                MYAKU_HOME="$test_home" "$cli" package "$game" --out "$scratch/$game-release" --verify --json > "$scratch/$game-package.json"
            python3 - "$scratch/$game-package.json" <<'PYEOF'
import json, sys
receipt = json.load(open(sys.argv[1]))
assert receipt["verified"] and receipt["scenario"] == "play", receipt
PYEOF
        done

        # Empty HOME cannot resolve a workspace pin via the user's default toolchain.
        compiler_version=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["compiler_version"])' "$installed_sdk_dir/sdk-manifest.json")
        cold_path="$HOME/.blood/toolchains/v$compiler_version:$PATH"
        cold_cli() {
            env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
                HOME="$cold_home" PATH="$cold_path" BLOOD_TOOLCHAIN=local BLOOD_PKG_CACHE="$cold_pkg_cache" MYAKU_HOME="$test_home" "$cli" "$@"
        }
        if cold_cli play toy2d --headless --json > "$scratch/cold-cache-toy2d.log" 2>&1; then
            die "pinned play succeeded with an empty package cache"
        fi
        grep -Fq "myaku sdk fetch" "$scratch/cold-cache-toy2d.log"

        # Seed only the local Git mirror, leaving all extracted packages absent.
        # A cache restored without Git metadata can still exercise fetch from its verified packages.
        warm_cache=${BLOOD_PKG_CACHE:-$HOME/.cache/blood/v1/pkgs}
        if [[ -d "$warm_cache/git" ]]; then
            mkdir -p "$cold_pkg_cache/git"
            cp -R "$warm_cache/git/." "$cold_pkg_cache/git/"
        else
            cp -R "$warm_cache/." "$cold_pkg_cache/"
        fi
        cold_cli sdk fetch toy2d > "$scratch/cold-fetch.log"
        grep -Fq "sdk fetch ok" "$scratch/cold-fetch.log"
        # Offline play can extract from a mirror itself. Remove it before checking recovery.
        if [[ -d "$cold_pkg_cache/git" ]]; then mv "$cold_pkg_cache/git" "$scratch/fetch-mirror"; fi
        python3 - "$installed_sdk_dir/sdk.lock" "$cold_pkg_cache" <<'PYEOF'
import pathlib, re, sys
lock, cache = map(pathlib.Path, sys.argv[1:])
hashes = re.findall(r'hash:\s*"blake3:([0-9a-f]{64})"', lock.read_text())
assert hashes and all((cache / digest / "package.blood").is_file() for digest in hashes), "incomplete SDK fetch"
PYEOF
        cold_cli play toy2d --headless --json > "$scratch/cold-recovered.json"
        cmp "$scratch/toy2d-cli.json" "$scratch/cold-recovered.json"

        # Astra M6 / Opus M9: pinned kit --capture works via private non-shipping dev runner.
        env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
            MYAKU_HOME="$test_home" "$cli" play toy2d --capture "$scratch/toy2d-pinned-cap" --stride 30 > "$scratch/toy2d-pinned-cap.log"
        grep -Fq "frames=" "$scratch/toy2d-pinned-cap.log"
        test -n "$(find "$scratch/toy2d-pinned-cap" -name '*.png' | head -n 1)"

        # Opus B1 / Astra M3: unpacked portable tarball (bin/, sdk/, starter/ — no install.sh!) with empty HOME.
        portable_dir="$scratch/portable-unpack"
        mkdir -p "$portable_dir"
        tar -xzf "$out/$tar_name" -C "$portable_dir"
        portable_cli="$portable_dir/myaku/bin/myaku"
        env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u MYAKU_HOME -u BLOOD_DB \
            HOME="$cold_home" "$portable_cli" new toy2d --template toy2d --out "$scratch/games/portable_toy"
        env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u MYAKU_HOME -u BLOOD_DB \
            HOME="$cold_home" PATH="$cold_path" BLOOD_TOOLCHAIN=local BLOOD_PKG_CACHE="$warm_cache" \
            "$portable_cli" play "$scratch/games/portable_toy" --headless --json > "$scratch/portable-toy.json"
        cmp "$scratch/toy2d-cli.json" "$scratch/portable-toy.json"
        (cd "$scratch/games/portable_toy" && env -u MYAKU_HOME -u MYAKU_SDK_DIR HOME="$cold_home" \
            "$portable_cli" studio --hidden --auto-exit-frames 3 --screenshot-out "$scratch/portable-toy.png")
        test -s "$scratch/portable-toy.png"

        # Wave 5 Final: two side-by-side immutable SDKs (0.3.3-prev + current), older pin outranks newer default,
        # relocation to path with spaces + non-ASCII, offline rebuild twice from fresh stages, preserved v1 vendored project,
        # and causal tamper/missing-notice/switch-pin controls.
        prev_sdk_export="$scratch/sdk-0.3.3-prev"
        "$build_sdk_bin" --root "$root" --out "$prev_sdk_export" --version "0.3.3-prev"
        (cd "$root" && "$shipping_audit_bin" --sdk "$prev_sdk_export")
        prev_slot_name=$(python3 - "$prev_sdk_export/sdk-manifest.json" <<'PYEOF'
import json, sys
m = json.load(open(sys.argv[1]))
print(f'{m["engine_version"]}-{m["sdk_digest"][:12]}')
PYEOF
        )
        prev_sdk_slot="$test_home/sdks/$prev_slot_name"
        cp -R "$prev_sdk_export" "$prev_sdk_slot"
        MYAKU_HOME="$test_home" "$cli" new prev_toy --template toy2d --sdk "$prev_sdk_slot"
        reloc_parent="$scratch/games/Myaku 游戏"
        reloc_proj="$reloc_parent/space dir"
        mkdir -p "$reloc_parent"
        mv "$scratch/games/prev_toy" "$reloc_proj"
        # Rebuild offline twice from separate fresh stages after wiping local build cache.
        rm -rf "$reloc_proj/.myaku"
        env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
            MYAKU_HOME="$test_home" "$cli" play "$reloc_proj" --headless --json > "$scratch/reloc-run1.json"
        rm -rf "$reloc_proj/.myaku"
        env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
            MYAKU_HOME="$test_home" "$cli" play "$reloc_proj" --headless --json > "$scratch/reloc-run2.json"
        cmp "$scratch/reloc-run1.json" "$scratch/reloc-run2.json"
        # Causal 1: corrupt 1 byte in older SDK -> fail closed with digest_mismatch (zero fallback to newer current.json).
        cp "$prev_sdk_slot/pkg/core/ids.blood" "$scratch/core-ids.orig"
        printf 'X' >> "$prev_sdk_slot/pkg/core/ids.blood"
        set +e
        MYAKU_HOME="$test_home" "$cli" play "$reloc_proj" --headless --json > "$scratch/corrupt-sdk.log" 2>&1
        corrupt_rc=$?
        set -e
        test "$corrupt_rc" -ne 0
        grep -Fq "digest_mismatch" "$scratch/corrupt-sdk.log"
        mv "$scratch/core-ids.orig" "$prev_sdk_slot/pkg/core/ids.blood"
        # Causal 2: remove THIRD_PARTY_NOTICES.md -> fail closed with missing_notice.
        mv "$prev_sdk_slot/THIRD_PARTY_NOTICES.md" "$scratch/notices.orig"
        set +e
        MYAKU_HOME="$test_home" "$cli" play "$reloc_proj" --headless --json > "$scratch/missing-notice.log" 2>&1
        notice_rc=$?
        set -e
        test "$notice_rc" -ne 0
        grep -Fq "missing_notice" "$scratch/missing-notice.log"
        mv "$scratch/notices.orig" "$prev_sdk_slot/THIRD_PARTY_NOTICES.md"
        # Opus M5: package_release.sh --project refuses a pinned project when its pinned SDK is absent.
        set +e
        env -u MYAKU_HOME -u MYAKU_SDK_DIR HOME="$cold_home" \
            BLOOD_PKG_CACHE="${BLOOD_PKG_CACHE:-$HOME/.cache/blood/v1/pkgs}" \
            bash "$root/tools/package_release.sh" --lab-bin "$myaku_bin" --project "$reloc_proj" --out "$scratch/pkg-pin-fail" > "$scratch/pkg-pin-fail.log" 2>&1
        pkg_pin_fail_rc=$?
        set -e
        test "$pkg_pin_fail_rc" -ne 0
        grep -Fq "pin_not_found" "$scratch/pkg-pin-fail.log"
        # Causal 3: switch pin to current version via `myaku sdk pin` -> succeeds while prior SDK remains untouched.
        python3 - "$prev_sdk_slot" "$scratch/prev-before.sha" <<'PYEOF'
import hashlib, pathlib, sys
root = pathlib.Path(sys.argv[1])
rows = []
for p in sorted(root.rglob("*")):
    if p.is_file():
        rows.append(f"{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.relative_to(root).as_posix()}")
pathlib.Path(sys.argv[2]).write_text("\n".join(rows) + "\n")
PYEOF
        MYAKU_HOME="$test_home" "$cli" sdk pin "$reloc_proj" --sdk "$installed_sdk_dir"
        env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
            MYAKU_HOME="$test_home" "$cli" play "$reloc_proj" --headless --json > "$scratch/switched-run.json"
        cmp "$scratch/reloc-run1.json" "$scratch/switched-run.json"
        python3 - "$prev_sdk_slot" "$scratch/prev-before.sha" <<'PYEOF'
import hashlib, pathlib, sys
root = pathlib.Path(sys.argv[1])
rows = []
for p in sorted(root.rglob("*")):
    if p.is_file():
        rows.append(f"{hashlib.sha256(p.read_bytes()).hexdigest()}  {p.relative_to(root).as_posix()}")
actual = "\n".join(rows) + "\n"
assert actual == pathlib.Path(sys.argv[2]).read_text(), "prior immutable SDK mutated on pin switch"
PYEOF

        # Preserved legacy v1 vendored project (engine/pkg + workspace.blood, no myaku.toolchain.json).
        vendored_proj="$scratch/games/vendored_toy2d"
        (cd "$root" && "$myaku_bin" new vendored_toy2d --template toy2d --engine-path "$root" --out "$vendored_proj")
        test -d "$vendored_proj/engine/pkg"
        test ! -e "$vendored_proj/myaku.toolchain.json"
        (
            cd "$vendored_proj"
            unset LIBRARY_PATH DYLD_LIBRARY_PATH LD_LIBRARY_PATH MYAKU_SDL3_CACHE
            export BLOOD_DB="$scratch/db-vendored"
            blood pkg fetch
            blood check --frozen
            blood lint --frozen
            blood build --frozen . -o "$scratch/vendored_toy2d.exe"
            "$scratch/vendored_toy2d.exe" --scenario play --json > "$scratch/vendored-built.json"
        )
        env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE -u MYAKU_SDK_DIR -u BLOOD_DB \
            MYAKU_HOME="$test_home" "$cli" play "$vendored_proj" --headless --json > "$scratch/vendored-cli.json"
        python3 - "$scratch/vendored-built.json" "$scratch/vendored-cli.json" <<'PYEOF'
import json, sys
a, b = json.load(open(sys.argv[1])), json.load(open(sys.argv[2]))
assert a["state_hash"] == b["state_hash"] and b["passed"] is True and b["checkpoint_matched"] is True, (a, b)
PYEOF

        # Checkout compiled live play (2D + 3D) with the verified pinned SDK must present >= 1 frame.
        for kit in toy2d cozy3d; do
            (cd "$root" && MYAKU_HOME="$test_home" "$myaku_bin" play "$scratch/games/$kit" --frames 3) > "$scratch/$kit-checkout-live.log" 2>&1
            grep -Eq '^myaku-player: presented=[1-3] \(frames=3\); exiting cleanly$' "$scratch/$kit-checkout-live.log"
        done
        # Installed CLI compiler-free prebuilt play (valid prebuilt kit without compiled entry, blood absent from PATH).
        prebuilt_proj="$scratch/games/prebuilt_toy2d"
        cp -R "$scratch/games/toy2d" "$prebuilt_proj"
        rm -rf "$prebuilt_proj/src" "$prebuilt_proj/package.blood" "$prebuilt_proj/workspace.blood" "$prebuilt_proj/package.lock" "$prebuilt_proj/myaku.toolchain.json" "$prebuilt_proj/engine"
        python3 - "$prebuilt_proj/game.json" <<'PYEOF'
import json, pathlib, sys
p = pathlib.Path(sys.argv[1])
m = json.loads(p.read_text())
m["entry_module"] = ""
p.write_text(json.dumps(m, indent=2) + "\n")
PYEOF
        (cd "$scratch/games" && env PATH="/usr/bin:/bin" "$cli" play "$prebuilt_proj" --frames 3) > "$scratch/installed-prebuilt-live.log" 2>&1
        grep -Eq '^myaku-player: presented=[1-3] \(frames=3\); exiting cleanly$' "$scratch/installed-prebuilt-live.log"
        cd topdown2d
        "$cli" plugins new torch scenes/main.json lantern
        "$cli" plugins lock torch
        "$cli" plugins bake myaku.ext.torch.place scenes/main.json scenes/alternate.json
        "$cli" play --scene scenes/alternate.json --headless
        "$cli" studio --plugins --hidden --auto-exit-frames 3
        "$cli" level example > river.plan.json
        "$cli" level apply --plan river.plan.json --out scenes/river.json
        "$cli" metrics audit --scene scenes/river.json
        "$cli" level walk --scene scenes/river.json --from 0,3 --to 0,-4
        cd "$test_home/starter"
        "$cli" plugins bake myaku.ext.bounce.launch scenes/sandbox3d.json scenes/bouncy3d.json
        # This world loads all three VFX libraries from the installed workspace.
        "$cli" worlds bridge --ticks 48 --width 320 --height 180 --out "$scratch/bridge.png"
        test -s "$scratch/bridge.png"
        "$cli" worlds workshop --material recipes/materials/celadon.json --ticks 28 --width 320 --height 180 --out "$scratch/celadon.png"
        test -s "$scratch/celadon.png"
    ) >"$scratch/starter-runs.log" 2>&1
    result=$?
    set -e
    if (( result )); then tail -40 "$scratch/starter-runs.log"; die "installed starter verification failed"; fi

    # 1b. Verify all 11 built-in showcase scenes are bundled in starter/scenes/.
    for scene in "${showcase_scenes[@]}"; do
        [[ -s "$test_home/starter/scenes/$scene" ]] || die "missing bundled showcase scene $scene"
    done

    # 1c. Verify `myaku doctor` (TTY and JSON) from the installed starter workspace.
    (cd "$test_home/starter" && "$test_home/bin/myaku" doctor) >/dev/null || die "installed myaku doctor failed"
    doctor_json=$(cd "$test_home/starter" && "$test_home/bin/myaku" doctor --json)
    python3 - "$doctor_json" "$version" <<'PYEOF'
import json, sys
doc = json.loads(sys.argv[1])
assert doc["version"] == sys.argv[2], doc
assert doc["passed"] is True, doc
print("myaku doctor --json verified OK:", doc["version"])
PYEOF

    # 2. Verify symlink dyld @executable_path resolution for both binaries.
    mkdir -p "$scratch/symlink_bin"
    ln -sf "$test_home/bin/myaku" "$scratch/symlink_bin/myaku"
    ln -sf "$test_home/bin/myaku-studio" "$scratch/symlink_bin/myaku-studio"
    [[ "$("$scratch/symlink_bin/myaku" --version)" == "myaku $version" ]] || die "symlinked myaku failed"
    [[ "$("$scratch/symlink_bin/myaku-studio" --version)" == "myaku-studio $version" ]] || die "symlinked myaku-studio failed"

    # 2b. Verify `myaku-player --version`, compiler-free prebuilt play, and foreign-CWD auto-.mpak discovery.
    player_dir="$scratch/player_release"
    bash "$root/tools/package_release.sh" --lab-bin "$myaku_bin" --out "$player_dir"
    player_ver_out=$("$player_dir/myaku-player" --version)
    [[ "$player_ver_out" == "myaku-player $version" ]] || die "expected 'myaku-player $version', got '$player_ver_out'"
    foreign_cwd="$scratch/foreign_player_cwd"
    mkdir -p "$foreign_cwd"
    (cd "$foreign_cwd" && env PATH="/usr/bin:/bin" "$player_dir/myaku-player" --frames 3) 2>&1 | tee "$scratch/player_auto.log"
    grep -Eq '^myaku-player: presented=[1-3] \(frames=3\); exiting cleanly$' "$scratch/player_auto.log" ||
        die "myaku-player foreign-CWD auto-.mpak 2D presentation failed"
    (cd "$foreign_cwd" && env PATH="/usr/bin:/bin" "$player_dir/myaku-player" --sandbox3d --frames 3) 2>&1 | tee "$scratch/player_auto3d.log"
    grep -Eq '^myaku-player: presented=[1-3] \(frames=3\); exiting cleanly$' "$scratch/player_auto3d.log" ||
        die "myaku-player foreign-CWD auto-.mpak 3D presentation failed"
    # Confirm auto-discovery actually opens and verifies the sibling assets.mpak (tampered copy exits 3).
    tampered_dir="$scratch/player_tampered"
    cp -R "$player_dir" "$tampered_dir"
    python3 - "$tampered_dir/assets.mpak" <<'PYEOF'
import sys
p = sys.argv[1]
data = bytearray(open(p, "rb").read())
data[-1] ^= 0x01
open(p, "wb").write(data)
PYEOF
    set +e
    (cd "$foreign_cwd" && "$tampered_dir/myaku-player" --frames 1) >/dev/null 2>&1
    tamper_rc=$?
    set -e
    [[ "$tamper_rc" -eq 3 ]] || die "expected exit 3 on tampered sibling assets.mpak, got $tamper_rc"
    echo "myaku-player --version & foreign-CWD auto-.mpak discovery verified OK"

    # 3. Verify .mcpb unzip, manifest.json validity, empty workspace auto-seeding,
    #    Code Mode MCP initialize -> tools/list -> execute + real Apple Metal render_shot!
    mcpb_verify="$scratch/mcpb_verify"
    mkdir -p "$mcpb_verify"
    unzip -q "$out/$mcpb_name" -d "$mcpb_verify"
    web_payload --verify-web "$mcpb_verify/share/myaku"
    python3 - "$mcpb_verify" "$version" <<'PYEOF'
import json, os, sys
root, ver = sys.argv[1], sys.argv[2]
with open(os.path.join(root, "manifest.json")) as f:
    m = json.load(f)
assert m["manifest_version"] == "0.3", m["manifest_version"]
assert m["version"] == ver, m["version"]
assert m["server"]["type"] == "binary"
ep = os.path.join(root, m["server"]["entry_point"])
assert os.path.isfile(ep) and os.access(ep, os.X_OK), ep
assert os.path.isfile(os.path.join(root, m["icon"])), m["icon"]
assert "workspace_dir" in m["user_config"]
print("MCPB manifest.json validated OK")
PYEOF

    fresh_ws="$scratch/fresh_claude_desktop_workspace"
    empty_cwd="$scratch/empty_cwd"
    mkdir -p "$empty_cwd"
    # Run from an empty cwd with zero repo files — exactly how Claude Desktop launches .mcpb binaries!
    python3 - "$mcpb_verify/bin/myaku" "$fresh_ws" "$empty_cwd" "$version" <<'PYEOF'
import json, os, subprocess, sys
bin_path, ws, cwd, version = sys.argv[1:]
reqs = [
    {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {
        "protocolVersion": "2025-11-25",
        "capabilities": {},
        "clientInfo": {"name": "mcpb-verify", "version": version}
    }},
    {"jsonrpc": "2.0", "method": "notifications/initialized"},
    {"jsonrpc": "2.0", "id": 2, "method": "tools/list", "params": {}},
    {"jsonrpc": "2.0", "id": 3, "method": "tools/call", "params": {
        "name": "search",
        "arguments": {"query": "", "limit": 10}
    }},
    {"jsonrpc": "2.0", "id": 4, "method": "resources/read", "params": {
        "uri": "myaku://catalog"
    }},
    {"jsonrpc": "2.0", "id": 5, "method": "tools/call", "params": {
        "name": "execute",
        "arguments": {
            "language": "lua",
            "dry_run": False,
            "commit": True,
            "code": (
                "myaku.scene.load('scenes/sandbox3d.json')\n"
                "assert(#myaku.vfx.recipes().presets > 0)\n"
                "assert(myaku.vfx.play({preset='slash.arc_quick'}).layers > 0)\n"
                "myaku.sim.step(10)\n"
                "local shot = myaku.render.shot({ width = 320, height = 180, inspector = true })\n"
                "return { tick = myaku.sim.meta().tick, uri = shot.uri, width = shot.width, height = shot.height }\n"
            )
        }
    }}
]
payload = "\n".join(json.dumps(r) for r in reqs) + "\n"
proc = subprocess.run(
    [bin_path, "mcp", "--stdio", "--workspace", ws, "--allow-writes", "--init-starter"],
    input=payload.encode(),
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
    cwd=cwd,
    timeout=60,
)
if proc.returncode != 0:
    print("STDERR:", proc.stderr.decode(errors="replace"), file=sys.stderr)
    sys.exit(f"myaku mcp exited {proc.returncode}")
lines = [ln for ln in proc.stdout.decode().splitlines() if ln.strip()]
assert len(lines) == 5, f"expected 5 responses, got {len(lines)}"
r1, r2, search_res, catalog_res, execution = [json.loads(ln) for ln in lines]
assert r1["result"]["serverInfo"]["name"] == "myaku", r1
assert r1["result"]["serverInfo"]["version"] == version, r1
tool_names = [t["name"] for t in r2["result"]["tools"]]
assert tool_names == ["search", "describe", "execute"], tool_names
search_hits = json.loads(search_res["result"]["content"][0]["text"])
assert search_hits["total_ops"] == 117 and len(search_hits["matches"]) == 10, search_hits
hits = json.loads(catalog_res["result"]["contents"][0]["text"])
paths = {op["path"] for op in hits["matches"]}
namespaces = {op["ns"] for op in hits["matches"]}
assert len(hits["matches"]) == len(paths) == hits["total_ops"] == 117, (
    len(hits["matches"]), len(paths), hits["total_ops"]
)
assert len(namespaces) == 23, sorted(namespaces)
result = execution["result"]
assert not result.get("isError", False), result
body = json.loads(result["content"][0]["text"])
assert body["ok"] is True and body["committed"] is True, body
val = body["value"]
assert val["tick"] == 10 and val["width"] == 320 and val["height"] == 180 and val["uri"].startswith("myaku://artifacts/"), val
assert os.path.isfile(os.path.join(ws, "scenes/sandbox3d.json")), "starter not seeded"
print("MCPB live Metal stdio verify OK:", val)
PYEOF
fi

echo ""
echo "Distribution artifacts ready in $out:"
ls -lh "$out"
cat "$out/SHA256SUMS.txt"
