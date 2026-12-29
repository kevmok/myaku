#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.blood/bin:$PATH"
export LC_ALL=C

usage() { echo "usage: tools/package_release.sh [--out DIR] [--verify]"; }
die() { echo "package_release: $*" >&2; exit 1; }
out=
verify=false
while (($#)); do
    case "$1" in
        --out)
            [[ -z "$out" && -n "${2:-}" && "$2" != -* ]] || { usage >&2; exit 2; }
            out=$2
            shift 2 ;;
        --verify)
            if $verify; then usage >&2; exit 2; fi
            verify=true
            shift ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

root=$(cd "$(dirname "$0")/.." && pwd -P)
out=${out:-"$root/dist/myaku-player-macos"}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
cd "$root"

# Permit rebuilding an existing package, but never follow output symlinks
# or delete unrelated contents to make the allowlist pass.
shopt -s nullglob dotglob
check_contents() {
    local file
    for file in "$out"/*; do
        [[ -f "$file" && ! -L "$file" ]] || die "unexpected output $file"
        case "${file##*/}" in
            myaku-player|assets.mpak|libSDL3.0.dylib|README.txt) ;;
            *) die "unexpected output $file" ;;
        esac
    done
}
check_contents
scratch=$(mktemp -d "${TMPDIR:-/tmp}/myaku-release.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
player="$out/myaku-player"
lab="$scratch/myaku-lab"
pak="$out/assets.mpak"
sdl=libSDL3.0.dylib
link="@executable_path/$sdl"

blood build --release apps/player -o "$player"
player_symbols="$scratch/myaku-player-symbols"
blood build --release --symbols apps/player -o "$player_symbols"
blood build --dev apps/lab -o "$lab"
"$lab" asset pack "$pak"
# MPAK stores path hashes. Check the actual table against the shipping paths
# and reject showcase/ entries in that list before signing.
"$lab" asset verify "$pak" --shipping

original=$(otool -L "$player" | awk '/\/libSDL3[.]0[.]dylib / {print $1}')
[[ "$original" == /* && -f "$original" ]] || die "cannot locate linked SDL3 ($original)"
cp "$original" "$scratch/$sdl"
chmod u+w "$scratch/$sdl"
install_name_tool -id "$link" "$scratch/$sdl"
mv -f "$scratch/$sdl" "$out/$sdl"
install_name_tool -change "$original" "$link" "$player"
for binary in "$out/$sdl" "$player"; do
    codesign --force --sign - "$binary"
    codesign --verify --strict "$binary"
done

otool -L "$player" | tail -n +2 > "$scratch/links"
grep -Fq "$link " "$scratch/links" || die "missing bundled SDL3 link"
if grep -E '/opt/homebrew|/usr/local' "$scratch/links"; then die "nonportable dependency"; fi
strings "$player" > "$scratch/strings"
if grep -E 'ObjectIdFragUniform|ObjectId3DFragUniform|bloodshot_export|TearHost|SandboxInspector|Showcase10|feature_clips_10|sizzle_audio|smoke_10|ArcaneLibrary|showcase/media' "$scratch/strings"; then
    die "lab diagnostics in shipping executable"
fi
if grep -E 'recipes/bloodshot|cook_bloodshot_glb|Bloodshot|Baku' "$scratch/strings"; then
    die "asset cooking tools in shipping executable"
fi
if grep -E 'myaku://artifacts|Mcp-Session-Id|server/discover|io\.modelcontextprotocol|codemode|myaku_mcp|forbidden_origin|forbidden_host|why_collapse|DiskArtifactStore|LiveMcpBridge|JailedPath|MyakuEngineHost|__myaku_dispatch|lua\.Vm|HttpMcpState|LoopbackHttp|jsonrpc|mcp_stdio' "$scratch/strings"; then
    die "MCP/CodeMode/Lua/HTTP strings in shipping executable"
fi
if grep -E 'myaku-studio-contract/|NeutralStudio|ModelWorkbench|VfxFloor|VfxAudition|AuditionTake|VfxOverdrawUniform|vfx_overdraw|vfx_sheet|vfx_bundle|studio_vfx|ui metal:|blood_ui_|ui_app|studio_app|studio_bloodui|studio_sdl_gameui' "$scratch/strings"; then
    die "Studio or Blood UI strings in shipping executable"
fi
if grep -E 'myaku\.plugin\.abi@|myaku\.ext\.|__myaku_extensions' "$scratch/strings"; then
    die "local plugin host in shipping executable"
fi
if awk '{print $1}' "$scratch/links" | grep -Fvx -e "$link" -e /usr/lib/libSystem.B.dylib; then
    die "unexpected linked library in shipping executable"
fi
nm "$player_symbols" > "$scratch/symbols"
grep -Eq '_blood[$]player_player\.main[$]' "$scratch/symbols" ||
    die "missing expected player symbol in --symbols build (nm gate would be vacuous)"
if grep -E '_blood[$](lab|lab_app|observe|plugin|codemode|myaku_mcp|mcp([._]stdio)?|lua|jsonrpc|http)_' "$scratch/symbols"; then
    die "Lab/observe/plugin/MCP/CodeMode/Lua/HTTP symbols in shipping executable"
fi
nm "$player" > "$scratch/shipped-symbols"
if grep -E '_blood_(ui|mac)_' "$scratch/shipped-symbols" "$scratch/symbols"; then
    die "Blood UI native host in shipping executable"
fi
# ui.authority, ui.tokens and ui.doc are allowed: gameui depends on them.
if grep -E '_blood[$](studio[a-z0-9_]*|ui|ui[._](app|engine|desktop|handoff|inbox|render_plan|terminal|web|smoke|kit|motion|canvas)[a-z0-9_.]*)_|VfxFloor|VfxAudition|AuditionTake|VfxOverdrawUniform|vfx_overdraw|vfx_sheet|vfx_bundle|studio_vfx' "$scratch/symbols"; then
    die "Studio or Blood UI symbols in shipping executable"
fi
# Catches a dependency even when dead code removal hides its symbols.
blood pkg why ui.authority > "$scratch/why" 2>&1 || die "dependency query failed"
grep -Eq '^ *player -> gameui -> ui\.authority$' "$scratch/why" || die "dependency gate would be vacuous"
for dep in lab lab_app observe plugin myaku_mcp codemode mcp lua jsonrpc http studio studio_app studio_bloodui studio_sdl_gameui ui ui.app; do
    blood pkg why "$dep" > "$scratch/why" 2>&1 || true
    if grep -E '^ *player -> ' "$scratch/why"; then die "player depends on $dep"; fi
done

cat > "$scratch/README.txt" <<'README'
Myaku for macOS
Keep the executable, assets.mpak and libSDL3.0.dylib together.
assets.mpak is discovered automatically next to myaku-player from any working directory.

    ./myaku-player --locale fr
    ./myaku-player --sandbox3d --locale en

Esc opens the pause menu.
README
mv -f "$scratch/README.txt" "$out/README.txt"
check_contents
for file in myaku-player "$sdl" assets.mpak README.txt; do
    [[ -s "$out/$file" ]] || die "missing $file"
done
if $verify; then
    player_ver=$("$player" --version)
    [[ "$player_ver" == "myaku-player 0.3.1" ]] || die "expected 'myaku-player 0.3.1', got '$player_ver'"
    verify_scene() {
        local empty
        empty=$(mktemp -d "$scratch/empty.XXXXXX")
        (cd "$empty" && "$player" "$@" --frames 3) 2>&1 | tee "$scratch/player.log"
        grep -Eq '^myaku-player: presented=[1-3] \(frames=3\); exiting cleanly$' "$scratch/player.log" ||
            die "no presentation evidence"
        rmdir "$empty"
    }
    # Foreign-CWD auto-.mpak discovery (no --pak flag) and explicit --pak verification.
    verify_scene --locale fr
    verify_scene --sandbox3d --locale pseudo
    verify_scene --pak "$pak" --locale fr
    verify_scene --sandbox3d --pak "$pak" --locale pseudo

    # Exercise the authoring-to-player boundary without leaving files in the checkout.
    project="$scratch/project"
    mkdir -p "$project"/{scenes,assets/models,assets/fonts}
    cp game.json "$project/"
    cp -R prefabs "$project/"
    cp scenes/sandbox3d.json "$project/scenes/"
    cp assets/models/{crate_beveled,pedestal}.glb "$project/assets/models/"
    cp assets/fonts/JetBrainsMono-Regular.ttf "$project/assets/fonts/"
    "$lab" mcp --stdio --allow-writes --workspace "$project" --scene scenes/sandbox3d.json > "$scratch/cook.log" <<'MCP'
{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}},"name":"execute","arguments":{"commit":true,"dry_run":false,"code":"myaku.procgen.tree({id='tree',preset='autumn'}) myaku.procgen.rock({id='rock',toon=true}) myaku.procgen.tile({id='ground'}) myaku.procgen.prop({id='box'}) myaku.render.art_direction({palette='stylized',style='anime-cel'}) myaku.vfx.play({preset='slash.arc_quick'}) return myaku.procgen.cook('build/stage.mpak')"}}}
MCP
    [[ -s "$project/build/stage.mpak" ]] || { cat "$scratch/cook.log" >&2; die "MCP stage cook failed"; }
    verify_scene --sandbox3d --scene scenes/sandbox3d.json --pak "$project/build/stage.mpak"
    if grep -E 'not found|cannot read|fallback|drawing plain shapes|skipping scatter' "$scratch/player.log"; then
        die "cooked scene needed an asset fallback"
    fi
fi
echo "Release verified at $out"
