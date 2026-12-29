#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.blood/bin:$PATH"
export LC_ALL=C

usage() { echo "usage: tools/package_release.sh [--project DIR] [--out DIR] [--verify]"; }
die() { echo "package_release: $*" >&2; exit 1; }
out=
project_dir=
verify=false
while (($#)); do
    case "$1" in
        --out)
            [[ -z "$out" && -n "${2:-}" && "$2" != -* ]] || { usage >&2; exit 2; }
            out=$2
            shift 2 ;;
        --project)
            [[ -z "$project_dir" && -n "${2:-}" && "$2" != -* ]] || { usage >&2; exit 2; }
            project_dir=$2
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
scratch=$(mktemp -d "${TMPDIR:-/tmp}/myaku-release.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
sdl=libSDL3.0.dylib
link="@executable_path/$sdl"
lab="$scratch/myaku-lab"

shopt -s nullglob dotglob
check_contents() {
    local dir=$1
    local expected_bin=$2
    local file
    for file in "$dir"/*; do
        [[ -f "$file" && ! -L "$file" ]] || die "unexpected output $file"
        case "${file##*/}" in
            "$expected_bin"|assets.mpak|libSDL3.0.dylib|README.txt) ;;
            *) die "unexpected output $file" ;;
        esac
    done
}

bundle_sdl_and_sign() {
    local bin=$1
    local dst_dir=$2
    local original
    original=$(otool -L "$bin" | awk '/\/libSDL3[.]0[.]dylib / {print $1}')
    [[ "$original" == /* && -f "$original" ]] || die "cannot locate linked SDL3 ($original)"
    cp "$original" "$scratch/$sdl"
    chmod u+w "$scratch/$sdl"
    install_name_tool -id "$link" "$scratch/$sdl"
    mv -f "$scratch/$sdl" "$dst_dir/$sdl"
    install_name_tool -change "$original" "$link" "$bin"
    local binary
    for binary in "$dst_dir/$sdl" "$bin"; do
        codesign --force --sign - "$binary"
        codesign --verify --strict "$binary"
    done
}

verify_shipping_binary() {
    local bin=$1
    local symbols_bin=$2
    local expected_entry_re=$3
    local extra_required_re=${4:-}
    local why_cwd=${5:-$root}
    local dep

    otool -L "$bin" | tail -n +2 > "$scratch/links"
    grep -Fq "$link " "$scratch/links" || die "missing bundled SDL3 link"
    if grep -E '/opt/homebrew|/usr/local' "$scratch/links"; then die "nonportable dependency"; fi
    strings "$bin" > "$scratch/strings"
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
    nm "$symbols_bin" > "$scratch/symbols"
    grep -Eq "$expected_entry_re" "$scratch/symbols" ||
        die "missing expected entry symbol '$expected_entry_re' in --symbols build (nm gate would be vacuous)"
    if [[ -n "$extra_required_re" ]]; then
        grep -Eq "$extra_required_re" "$scratch/symbols" ||
            die "missing expected project symbol '$extra_required_re' in --symbols build"
    fi
    if grep -E '_blood[$](lab|lab_app|observe|plugin|codemode|myaku_mcp|mcp([._]stdio)?|lua|jsonrpc|http|baku)_' "$scratch/symbols"; then
        die "Lab/observe/plugin/MCP/CodeMode/Lua/HTTP/Baku symbols in shipping executable"
    fi
    nm "$bin" > "$scratch/shipped-symbols"
    if grep -E '_blood_(ui|mac)_' "$scratch/shipped-symbols" "$scratch/symbols"; then
        die "Blood UI native host in shipping executable"
    fi
    # ui.authority, ui.tokens and ui.doc are allowed: gameui depends on them.
    if grep -E '_blood[$](studio[a-z0-9_]*|ui|ui[._](app|engine|desktop|handoff|inbox|render_plan|terminal|web|smoke|kit|motion|canvas)[a-z0-9_.]*)_|VfxFloor|VfxAudition|AuditionTake|VfxOverdrawUniform|vfx_overdraw|vfx_sheet|vfx_bundle|studio_vfx' "$scratch/symbols"; then
        die "Studio or Blood UI symbols in shipping executable"
    fi
    # Catches a dependency even when dead code removal hides its symbols.
    (cd "$why_cwd" && blood pkg why ui.authority) > "$scratch/why" 2>&1 || die "dependency query failed"
    grep -Eq '^ *player -> gameui -> ui\.authority$' "$scratch/why" || die "dependency gate would be vacuous"
    for dep in lab lab_app observe plugin myaku_mcp codemode mcp lua jsonrpc http studio studio_app studio_bloodui studio_sdl_gameui baku ui ui.app; do
        (cd "$why_cwd" && blood pkg why "$dep") > "$scratch/why" 2>&1 || true
        if grep -E '^ *player -> ' "$scratch/why"; then die "player depends on $dep"; fi
    done
}

package_custom_project() {
    local proj=$1
    local dst=$2
    local lab_bin=$3
    local run_smoke=${4:-true}
    [[ -d "$proj" ]] || die "project directory not found: $proj"
    proj=$(cd "$proj" && pwd -P)
    for req in game.json package.blood assets.manifest.json src; do
        [[ -e "$proj/$req" ]] || die "project missing required $req in $proj"
    done
    local meta
    meta=$(python3 - "$proj" <<'PY'
import json, pathlib, re, sys
proj = pathlib.Path(sys.argv[1])
game = json.loads((proj / "game.json").read_text())
manifest = json.loads((proj / "assets.manifest.json").read_text())
pkg_text = (proj / "package.blood").read_text()
m = re.search(r'name:\s*"([a-zA-Z0-9_]+)"', pkg_text)
if not m:
    raise SystemExit("cannot parse package name from package.blood")
raw_name = game.get("name", "custom-game").lower()
bin_name = re.sub(r'[^a-z0-9_-]+', '-', raw_name).strip('-_') or "custom-game"
print(bin_name)
print(m.group(1))
print(game.get("assets_manifest", "assets.manifest.json"))
PY
) || die "failed to read project metadata from $proj"
    local bin_name proj_pkg assets_rel
    bin_name=$(printf '%s\n' "$meta" | sed -n '1p')
    proj_pkg=$(printf '%s\n' "$meta" | sed -n '2p')
    assets_rel=$(printf '%s\n' "$meta" | sed -n '3p')
    [[ -n "$bin_name" && -n "$proj_pkg" ]] || die "empty project binary or package name"

    dst=${dst:-"$root/dist/${bin_name}-macos"}
    mkdir -p "$dst"
    dst=$(cd "$dst" && pwd -P)
    check_contents "$dst" "$bin_name"

    local ws="$scratch/project-ws"
    rm -rf "$ws"
    mkdir -p "$ws/project_pkg/src" "$ws/host_pkg" "$ws/pkg"
    cp "$root/package.lock" "$ws/package.lock"
    cp -R "$proj/src/." "$ws/project_pkg/src/"

    # Copy only the transitive shipping pkg/ dependency closure into the isolated temporary workspace.
    python3 - "$root" "$ws" "$proj/package.blood" "$proj_pkg" <<'PY'
import json, pathlib, re, shutil, sys
root = pathlib.Path(sys.argv[1])
ws = pathlib.Path(sys.argv[2])
proj_pkg_file = pathlib.Path(sys.argv[3])
proj_pkg = sys.argv[4]

forbidden = {"pkg/lab", "pkg/observe", "pkg/plugin", "pkg/codemode", "pkg/myaku_mcp", "pkg/studio"}

# Rewrite project package.blood to resolve engine deps against ../pkg and drop entry.
pkg_src = proj_pkg_file.read_text()
pkg_src = pkg_src.replace("engine/pkg/", "../pkg/")
pkg_src = re.sub(r'^\s*entry:\s*"[^"]*"\s*\n?', '', pkg_src, flags=re.MULTILINE)
(ws / "project_pkg" / "package.blood").write_text(pkg_src)

# Rewrite apps/player/package.blood to add the exact project package and shipping_main entry.
host_pkg_src = (root / "apps/player/package.blood").read_text()
host_pkg_src = host_pkg_src.replace("../../pkg/", "../pkg/")
host_pkg_src = host_pkg_src.replace(
    "    deps: [\n",
    f'    deps: [\n        Dep {{ name: "{proj_pkg}", source: .Path {{ path: "../project_pkg" }} }}\n',
    1,
)
(ws / "host_pkg" / "package.blood").write_text(host_pkg_src)

ws_root = (root).resolve()
visited = set()
blood_deps = set()
queue = [
    (ws / "host_pkg" / "package.blood", root / "apps/player"),
    (ws / "project_pkg" / "package.blood", ws / "project_pkg"),
]
shipping_members = []
while queue:
    mpath, orig_dir = queue.pop(0)
    text = mpath.read_text()
    for bname in re.findall(r'Dep\s*\{\s*name:\s*"([^"]+)",\s*source:\s*\.Blood', text):
        blood_deps.add(bname)
    for rel in re.findall(r'\.Path\s*\{\s*path:\s*"([^"]+)"\s*\}', text):
        if rel == "../project_pkg":
            continue
        if rel.startswith("../pkg/"):
            target = (root / rel[3:]).resolve()
        else:
            target = (orig_dir / rel).resolve()
        try:
            rel_to_root = target.relative_to(ws_root).as_posix()
        except ValueError:
            raise SystemExit(f"unsupported external path dep: {rel}")
        if rel_to_root in visited:
            continue
        if rel_to_root in forbidden or not rel_to_root.startswith("pkg/"):
            raise SystemExit(f"forbidden or unexpected dependency in shipping closure: {rel_to_root}")
        visited.add(rel_to_root)
        shipping_members.append(rel_to_root)
        dst = ws / rel_to_root
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copytree(target, dst, dirs_exist_ok=True, ignore=shutil.ignore_patterns("*_tests.blood", "*.o", "*.a"))
        queue.append((target / "package.blood", target))

# Filter package.lock to the transitive closure of shipping .Blood deps so zero
# non-shipping packages (http, tls, lua, mcp, jsonrpc) appear in the temp workspace lock.
lock_text = (root / "package.lock").read_text()
blocks = {}
for m in re.finditer(r'    LockedDep\s*\{.*?\n    \}', lock_text, flags=re.DOTALL):
    blk = m.group(0)
    nm = re.search(r'name:\s*"([^"]+)"', blk)
    if not nm:
        continue
    deps_m = re.search(r'deps:\s*\[([^\]]*)\]', blk)
    sub = re.findall(r'"([^"]+)"', deps_m.group(1)) if deps_m else []
    blocks[nm.group(1)] = (blk, sub)

needed_blood = set()
bq = list(blood_deps)
while bq:
    name = bq.pop(0)
    if name in needed_blood:
        continue
    needed_blood.add(name)
    if name in blocks:
        for sub in blocks[name][1]:
            if sub not in needed_blood:
                bq.append(sub)

forbidden_blood = {"http", "tls", "tls.io", "lua", "mcp", "mcp.stdio", "jsonrpc", "html", "schedule"}
bad_blood = needed_blood & forbidden_blood
if bad_blood:
    raise SystemExit(f"forbidden .Blood dependency in shipping closure: {sorted(bad_blood)}")

filtered_blocks = [blocks[n][0] for n in sorted(needed_blood) if n in blocks]
(ws / "package.lock").write_text("Lock {\n  deps: [\n" + "\n".join(filtered_blocks) + "\n  ]\n}\n")

shipping_members.sort()
all_members = ["project_pkg", "host_pkg"] + shipping_members
(ws / "workspace.blood").write_text(f'Workspace {{ toolchain: "0.0.25", members: {json.dumps(all_members)} }}\n')
PY

    local file
    for file in "$root"/apps/player/*.blood; do
        case "${file##*/}" in
            package.blood|*_tests.blood) continue ;;
            main.blood)
                sed 's/^pub fn main()/priv fn player_default_main()/' "$file" > "$ws/host_pkg/main.blood" ;;
            *) cp "$file" "$ws/host_pkg/" ;;
        esac
    done
    cat > "$ws/host_pkg/shipping_main.blood" <<EOF
namespace player

pub fn main() -> u8 needs { std.sys.Stdio, std.sys.Fs, std.sys.Env } {
    let base = provide { platform.Native } { platform.base_path() }
    let inputs = load_shipping_project_inputs(std.os.args(), base, ${proj_pkg}.project_content_paths()) catch {
        ShippingStartError { detail, exit_code } => {
            std.sys.Stdio.eprintln("${bin_name}: \$detail")
            return exit_code
        }
    }
    if inputs.exit_now {
        return inputs.exit_code
    }
    let game = ${proj_pkg}.load_project_game(inputs.scene_json, inputs.content, inputs.play_json) catch {
        e => {
            std.sys.Stdio.eprintln("${bin_name}: project load failed: \$e")
            return 1
        }
    }
    provide { platform.Native, platform.SdlGpu, platform.SdlAudio } {
        run_project_host_entry(mut game, move inputs)
    }
}
EOF

    local bin="$dst/$bin_name"
    local symbols_bin="$scratch/${bin_name}-symbols"
    local pak="$dst/assets.mpak"
    (cd "$ws" && blood build --frozen --release host_pkg -o "$bin")
    (cd "$ws" && blood build --frozen --release --symbols host_pkg -o "$symbols_bin")

    # Pack every manifest-declared project asset (plus assets.manifest.json itself).
    local pack_paths=()
    while IFS= read -r line; do
        [[ -n "$line" ]] && pack_paths+=("$line")
    done < <(python3 - "$proj/$assets_rel" "$assets_rel" <<'PY'
import json, pathlib, sys
mpath = pathlib.Path(sys.argv[1])
self_rel = sys.argv[2]
manifest = json.loads(mpath.read_text())
seen = set()
out = []
for entry in manifest.get("entries", []):
    p = entry["path"]
    if p.startswith("/") or "\\" in p or ".." in p.split("/") or p.startswith("showcase/"):
        raise SystemExit(f"unsafe or forbidden asset path in manifest: {p}")
    if p not in seen:
        seen.add(p)
        out.append(p)
if self_rel not in seen:
    out.append(self_rel)
for p in out:
    print(p)
PY
)
    ((${#pack_paths[@]} > 0)) || die "asset manifest declared no packable assets"
    (cd "$proj" && "$lab_bin" asset pack "$pak" "${pack_paths[@]}")
    "$lab_bin" asset verify "$pak"

    bundle_sdl_and_sign "$bin" "$dst"
    verify_shipping_binary \
        "$bin" \
        "$symbols_bin" \
        '_blood[$]player_player\.main[$]' \
        "_blood[\$]${proj_pkg}_${proj_pkg}\\.load_project_game[\$]" \
        "$ws"

    cat > "$scratch/README.txt" <<EOF
${bin_name} for macOS
Keep the executable, assets.mpak and libSDL3.0.dylib together.
Run with --strict-pak to forbid any loose-file disk fallback:

    ./${bin_name} --pak ./assets.mpak --strict-pak
    ./${bin_name} --pak ./assets.mpak --strict-pak --headless --json
EOF
    mv -f "$scratch/README.txt" "$dst/README.txt"
    check_contents "$dst" "$bin_name"
    for file in "$bin_name" "$sdl" assets.mpak README.txt; do
        [[ -s "$dst/$file" ]] || die "missing $file"
    done
    if $verify && $run_smoke; then
        local empty
        empty=$(mktemp -d "$scratch/custom-empty.XXXXXX")
        (cd "$empty" && "$bin" --pak "$pak" --strict-pak --frames 3) 2>&1 | tee "$scratch/custom-live.log"
        grep -Eq '^myaku-player: presented=[1-3] \(frames=3\); exiting cleanly$' "$scratch/custom-live.log" ||
            die "custom shipping binary did not present frames strictly from .mpak"
        (cd "$empty" && "$bin" --pak "$pak" --strict-pak --headless --json) > "$scratch/custom-headless.json"
        python3 - "$scratch/custom-headless.json" <<'PY'
import json, sys
report = json.load(open(sys.argv[1]))
assert report["passed"] and report["checkpoint_matched"], report
PY
        rm -rf "$empty"
    fi
    echo "Custom project release verified at $dst"
}

cd "$root"
blood build --dev apps/lab -o "$lab"

if [[ -n "$project_dir" ]]; then
    package_custom_project "$project_dir" "$out" "$lab" true
    exit 0
fi

out=${out:-"$root/dist/myaku-player-macos"}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)

# Permit rebuilding an existing package, but never follow output symlinks
# or delete unrelated contents to make the allowlist pass.
check_contents "$out" myaku-player
player="$out/myaku-player"
pak="$out/assets.mpak"

blood build --release apps/player -o "$player"
player_symbols="$scratch/myaku-player-symbols"
blood build --release --symbols apps/player -o "$player_symbols"
"$lab" asset pack "$pak"
# MPAK stores path hashes. Check the actual table against the shipping paths
# and reject showcase/ entries in that list before signing.
"$lab" asset verify "$pak" --shipping

bundle_sdl_and_sign "$player" "$out"
verify_shipping_binary "$player" "$player_symbols" '_blood[$]player_player\.main[$]' '' "$root"

cat > "$scratch/README.txt" <<'README'
Myaku for macOS
Keep the executable, assets.mpak and libSDL3.0.dylib together.
assets.mpak is discovered automatically next to myaku-player from any working directory.

    ./myaku-player --locale fr
    ./myaku-player --sandbox3d --locale en

Esc opens the pause menu.
README
mv -f "$scratch/README.txt" "$out/README.txt"
check_contents "$out" myaku-player
for file in myaku-player "$sdl" assets.mpak README.txt; do
    [[ -s "$out/$file" ]] || die "missing $file"
done
if $verify; then
    player_ver=$("$player" --version)
    [[ "$player_ver" == "myaku-player 0.3.2" ]] || die "expected 'myaku-player 0.3.2', got '$player_ver'"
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

    # End-to-end AI-built custom game shipping check: scaffold, modify ONLY src/main.blood,
    # build standalone shipping binary via --project, verify zero forbidden symbols/strings,
    # and run strictly from .mpak in an empty directory proving modified gameplay ships.
    custom_proj="$scratch/custom-game"
    custom_out="$scratch/custom-out"
    "$lab" new custom-game --template toy2d --out "$custom_proj" --engine-path "$root"
    (cd "$custom_proj" && blood build --frozen . -o "$scratch/custom-baseline")
    (cd "$custom_proj" && "$scratch/custom-baseline" --scenario play --json) > "$scratch/custom-baseline.json"
    python3 - "$custom_proj/src/main.blood" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
src = p.read_text()
old = "        g.custom_triggers += 1"
new = (
    "        g.custom_triggers += 1\n"
    "        g.custom_bonus += 7\n"
    '        events.emit("custom_spark", "hero", g.custom_bonus)'
)
assert src.count(old) == 1, "expected unique apply_custom_rules hook in src/main.blood"
p.write_text(src.replace(old, new, 1))
PY
    (cd "$custom_proj" && blood build --frozen . -o "$scratch/custom-modified")
    (cd "$custom_proj" && "$scratch/custom-modified" --scenario play --json) > "$scratch/custom-modified.json"
    package_custom_project "$custom_proj" "$custom_out" "$lab" false
    custom_empty=$(mktemp -d "$scratch/custom-empty.XXXXXX")
    (cd "$custom_empty" && "$custom_out/custom-game" --pak "$custom_out/assets.mpak" --strict-pak --frames 3) 2>&1 | tee "$scratch/custom-live.log"
    grep -Eq '^myaku-player: presented=[1-3] \(frames=3\); exiting cleanly$' "$scratch/custom-live.log" ||
        die "custom shipping binary failed strict-pak live presentation"
    (cd "$custom_empty" && "$custom_out/custom-game" --pak "$custom_out/assets.mpak" --strict-pak --headless --json) > "$scratch/custom-shipped.json"
    python3 - "$scratch/custom-baseline.json" "$scratch/custom-modified.json" "$scratch/custom-shipped.json" <<'PY'
import json, sys
base = json.load(open(sys.argv[1]))
mod = json.load(open(sys.argv[2]))
ship = json.load(open(sys.argv[3]))
assert base["passed"] and mod["passed"] and ship["passed"]
assert ship["checkpoint_matched"]
assert mod["state_hash"] != base["state_hash"], "editing src/main.blood must change state_hash"
assert ship["state_hash"] == mod["state_hash"], f"shipped hash {ship['state_hash']} != modified hash {mod['state_hash']}"
assert "custom_spark" in ship["event_names"], "missing custom_spark event in shipped binary"
PY
    # Also verify --strict-pak refuses launching without any .mpak archive.
    nopak_dir="$scratch/custom-nopak"
    mkdir -p "$nopak_dir"
    cp "$custom_out/custom-game" "$custom_out/$sdl" "$nopak_dir/"
    if (cd "$custom_empty" && "$nopak_dir/custom-game" --strict-pak --headless --json) > "$scratch/nopak.out" 2>&1; then
        die "custom shipping binary unexpectedly succeeded under --strict-pak without an .mpak"
    fi
fi
echo "Release verified at $out"
