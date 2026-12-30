#!/usr/bin/env bash
set -euo pipefail
command -v blood >/dev/null 2>&1 || export PATH="$PATH:$HOME/.blood/bin"
export LC_ALL=C

usage() { echo "usage: tools/package_release.sh [--project DIR] [--out DIR] [--lab-bin PATH] [--verify]"; }
die() { echo "package_release: $*" >&2; exit 1; }
out=
project_dir=
lab_bin_arg=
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
        --lab-bin)
            [[ -z "$lab_bin_arg" && -n "${2:-}" && "$2" != -* ]] || { usage >&2; exit 2; }
            lab_bin_arg=$2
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
expected_version=$(sed -n 's/^pub const ENGINE_VERSION: str = "\([^"]*\)".*/\1/p' "$root/pkg/core/manifest.blood")
[[ -n "$expected_version" ]] || die "cannot read ENGINE_VERSION from pkg/core/manifest.blood"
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
    local symbols_bin=${3:-}
    local original
    original=$(otool -L "$bin" | awk '/\/libSDL3[.]0[.]dylib / {print $1}')
    [[ "$original" == /* && -f "$original" ]] || die "cannot locate linked SDL3 ($original)"
    cp "$original" "$scratch/$sdl"
    chmod u+w "$scratch/$sdl"
    install_name_tool -id "$link" "$scratch/$sdl"
    mv -f "$scratch/$sdl" "$dst_dir/$sdl"
    install_name_tool -change "$original" "$link" "$bin"
    if [[ -n "$symbols_bin" ]]; then
        local sym_orig
        sym_orig=$(otool -L "$symbols_bin" | awk '/\/libSDL3[.]0[.]dylib / {print $1}')
        [[ "$sym_orig" == /* ]] || die "cannot locate linked SDL3 in symbols twin ($sym_orig)"
        install_name_tool -change "$sym_orig" "$link" "$symbols_bin"
        codesign --force --sign - "$symbols_bin"
        codesign --verify --strict "$symbols_bin"
    fi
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
    local why_db=${6:-}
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
    if grep -E '_blood[$](author|inspector|lab|lab_app|observe|plugin|codemode|myaku_mcp|mcp([._]stdio)?|lua|jsonrpc|http|baku)_' "$scratch/symbols"; then
        die "Author/inspector/lab/observe/plugin/MCP/CodeMode/Lua/HTTP/Baku symbols in shipping executable"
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
    if [[ "$why_cwd" != "$root" && -z "$why_db" ]]; then
        why_db=$(mktemp -d "$scratch/why-db.XXXXXX")/db
    fi
    (
        cd "$why_cwd"
        if [[ -n "$why_db" ]]; then export BLOOD_DB="$why_db"; fi
        blood pkg why ui.authority
    ) > "$scratch/why" 2>&1 || die "dependency query failed: $(cat "$scratch/why")"
    grep -Eq '^ *player -> gameui -> ui\.authority$' "$scratch/why" || die "dependency gate would be vacuous"
    for dep in author inspector lab lab_app observe plugin myaku_mcp codemode mcp lua jsonrpc http studio studio_app studio_bloodui studio_sdl_gameui baku ui ui.app compat_tool; do
        (
            cd "$why_cwd"
            if [[ -n "$why_db" ]]; then export BLOOD_DB="$why_db"; fi
            blood pkg why "$dep"
        ) > "$scratch/why" 2>&1 || true
        if grep -E '^ *player -> ' "$scratch/why"; then die "player depends on $dep"; fi
    done
}

package_custom_project() {
    local proj=$1
    local dst=$2
    local lab_bin=$3
    local run_smoke=${4:-true}
    [[ -d "$proj" ]] || die "project directory not found: $proj"

    local stage_dir="$scratch/project-stage"
    local pack_root="$scratch/project-pack"
    rm -rf "$stage_dir" "$pack_root"
    mkdir -p "$stage_dir/src" "$pack_root"

    # Canonicalize project root and validate/stage every project input with per-component
    # symlink refusal, realpath containment, regular-file checks, O_NOFOLLOW reads, and
    # asset-manifest integrity checks before reading or copying anything into staging.
    local meta
    meta=$(python3 - "$proj" "$stage_dir" "$pack_root" <<'PY'
import json, os, pathlib, re, stat, struct, sys

proj_raw = sys.argv[1]
stage_dir = sys.argv[2]
pack_root = sys.argv[3]
proj_canon = os.path.realpath(proj_raw)
if not os.path.isdir(proj_canon):
    raise SystemExit(f"project root is not a directory: {proj_raw}")

WIN_RESERVED = {"aux", "con", "prn", "nul"} | {f"com{i}" for i in range(1, 10)} | {f"lpt{i}" for i in range(1, 10)}

def is_within(base, target):
    try:
        return os.path.commonpath([base, target]) == base and target != base
    except ValueError:
        return False

def validate_safe_rel(rel, label="path"):
    if not isinstance(rel, str) or not rel:
        raise SystemExit(f"invalid {label}: expected non-empty relative string")
    if "\\" in rel or ":" in rel or "\x00" in rel or rel.startswith("/"):
        raise SystemExit(f"unsafe {label}: {rel!r}")
    for ch in rel:
        o = ord(ch)
        if o < 32 or (127 <= o <= 159):
            raise SystemExit(f"control character in {label}: {rel!r}")
    parts = rel.split("/")
    for part in parts:
        if not part or part in (".", "..") or part.startswith(".") or part.endswith(".") or part.strip() != part:
            raise SystemExit(f"unsafe path component {part!r} in {label}: {rel!r}")
        stem = part.split(".", 1)[0].strip().lower()
        if stem in WIN_RESERVED or (stem.startswith(("com", "lpt")) and stem[3:] in ("¹", "²", "³")):
            raise SystemExit(f"reserved device name {part!r} in {label}: {rel!r}")
    return parts

def check_path(rel, require_file=True, allow_missing=False, label="path"):
    parts = validate_safe_rel(rel, label=label)
    cur = proj_canon
    for i, part in enumerate(parts):
        cur = os.path.join(cur, part)
        if os.path.islink(cur):
            raise SystemExit(f"refusing symlink in {label}: {rel} (at {cur})")
        if not os.path.lexists(cur):
            if allow_missing:
                return None
            raise SystemExit(f"missing required {label}: {rel}")
        rp = os.path.realpath(cur)
        if not is_within(proj_canon, rp):
            raise SystemExit(f"{label} escapes project root: {rel}")
        st = os.lstat(cur)
        if stat.S_ISLNK(st.st_mode):
            raise SystemExit(f"refusing symlink in {label}: {rel}")
        if i < len(parts) - 1:
            if not stat.S_ISDIR(st.st_mode):
                raise SystemExit(f"non-directory parent in {label}: {rel}")
        elif require_file:
            if not stat.S_ISREG(st.st_mode) or not os.path.isfile(cur):
                raise SystemExit(f"{label} must be a regular file (not dir/FIFO/device/link): {rel}")
        else:
            if not stat.S_ISDIR(st.st_mode):
                raise SystemExit(f"{label} must be a regular directory: {rel}")
    return cur

def read_nofollow(full_path, label):
    flags = os.O_RDONLY | getattr(os, "O_NOFOLLOW", 0)
    try:
        fd = os.open(full_path, flags)
    except OSError as exc:
        raise SystemExit(f"cannot open {label} without following symlinks: {exc}")
    try:
        st = os.fstat(fd)
        if not stat.S_ISREG(st.st_mode):
            raise SystemExit(f"{label} is not a regular file")
        chunks = []
        while True:
            chunk = os.read(fd, 65536)
            if not chunk:
                break
            chunks.append(chunk)
        return b"".join(chunks)
    finally:
        os.close(fd)

def write_staged(base, rel, data):
    dst = os.path.join(base, *rel.split("/"))
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, "wb") as f:
        f.write(data)

def verify_asset_bytes(rel, data):
    if rel.endswith(".json"):
        try:
            json.loads(data.decode("utf-8"))
        except Exception as exc:
            raise SystemExit(f"invalid JSON asset {rel}: {exc}")
    elif rel.endswith(".glb"):
        if len(data) < 12 or data[:4] != b"glTF":
            raise SystemExit(f"invalid GLB header in {rel}")
        ver, length = struct.unpack_from("<II", data, 4)
        if ver != 2 or length != len(data):
            raise SystemExit(f"corrupt GLB version/length in {rel}")
    elif rel.endswith(".ttf"):
        if len(data) < 12 or data[:4] not in (b"\x00\x01\x00\x00", b"OTTO", b"true", b"ttcf"):
            raise SystemExit(f"invalid TTF/OTF header in {rel}")
    elif len(data) == 0:
        raise SystemExit(f"empty asset file {rel}")

# 1. Validate core project files before reading any of them.
game_path = check_path("game.json", require_file=True, allow_missing=False, label="game.json")
pkg_path = check_path("package.blood", require_file=True, allow_missing=False, label="package.blood")
ws_path = check_path("workspace.blood", require_file=True, allow_missing=True, label="workspace.blood")
lock_path = check_path("package.lock", require_file=True, allow_missing=True, label="package.lock")
src_root = check_path("src", require_file=False, allow_missing=False, label="src/")

# 2. Walk src/ with followlinks=False, rejecting any symlink or special file anywhere under src/,
#    and stage regular files safely into stage_dir/src/.
for dirpath, dirnames, filenames in os.walk(src_root, followlinks=False):
    rel_dir = os.path.relpath(dirpath, src_root)
    if rel_dir != ".":
        check_path("src/" + rel_dir.replace(os.sep, "/"), require_file=False, label="src dir")
    for dname in list(dirnames):
        d_full = os.path.join(dirpath, dname)
        if os.path.islink(d_full):
            raise SystemExit(f"refusing symlink under src/: {d_full}")
        dst_st = os.lstat(d_full)
        if not stat.S_ISDIR(dst_st.st_mode):
            raise SystemExit(f"refusing non-directory under src/: {d_full}")
        if not is_within(proj_canon, os.path.realpath(d_full)):
            raise SystemExit(f"src/ directory escapes project root: {d_full}")
    for fname in filenames:
        f_full = os.path.join(dirpath, fname)
        rel_from_src = os.path.relpath(f_full, src_root).replace(os.sep, "/")
        rel_from_proj = f"src/{rel_from_src}"
        if os.path.islink(f_full):
            raise SystemExit(f"refusing symlink under src/: {rel_from_proj}")
        f_st = os.lstat(f_full)
        if not stat.S_ISREG(f_st.st_mode) or not os.path.isfile(f_full):
            raise SystemExit(f"refusing non-regular file under src/: {rel_from_proj}")
        if not is_within(proj_canon, os.path.realpath(f_full)):
            raise SystemExit(f"src/ file escapes project root: {rel_from_proj}")
        data = read_nofollow(f_full, rel_from_proj)
        write_staged(stage_dir, rel_from_proj, data)

# 3. Parse and validate game.json, package.blood, and custom/default assets_manifest.
game_bytes = read_nofollow(game_path, "game.json")
try:
    game = json.loads(game_bytes.decode("utf-8"))
except Exception as exc:
    raise SystemExit(f"invalid game.json: {exc}")
if not isinstance(game, dict):
    raise SystemExit("game.json must be a JSON object")

assets_rel_raw = game.get("assets_manifest")
if assets_rel_raw is None or assets_rel_raw == "":
    assets_rel = "assets.manifest.json"
else:
    if not isinstance(assets_rel_raw, str):
        raise SystemExit("game.json assets_manifest must be a string")
    assets_rel = assets_rel_raw
if not assets_rel.endswith(".json"):
    raise SystemExit(f"assets_manifest must end with .json: {assets_rel}")
manifest_path = check_path(assets_rel, require_file=True, allow_missing=False, label="assets_manifest")

entry_module = game.get("entry_module")
if entry_module:
    if not isinstance(entry_module, str) or not entry_module.startswith("src/") or not entry_module.endswith(".blood"):
        raise SystemExit(f"invalid entry_module in game.json: {entry_module!r}")
    check_path(entry_module, require_file=True, allow_missing=False, label="entry_module")

pkg_bytes = read_nofollow(pkg_path, "package.blood")
write_staged(stage_dir, "package.blood", pkg_bytes)
pkg_text = pkg_bytes.decode("utf-8")
m = re.search(r'name:\s*"([a-zA-Z0-9_]+)"', pkg_text)
if not m:
    raise SystemExit("cannot parse package name from package.blood")
if ws_path is not None:
    _ = read_nofollow(ws_path, "workspace.blood")
if lock_path is not None:
    _ = read_nofollow(lock_path, "package.lock")

manifest_bytes = read_nofollow(manifest_path, assets_rel)
try:
    manifest = json.loads(manifest_bytes.decode("utf-8"))
except Exception as exc:
    raise SystemExit(f"invalid asset manifest {assets_rel}: {exc}")
if not isinstance(manifest, dict):
    raise SystemExit(f"asset manifest {assets_rel} must be a JSON object")
if manifest.get("schema_version") != 1:
    raise SystemExit(f"unsupported asset manifest schema_version: {manifest.get('schema_version')!r}")
if not isinstance(manifest.get("project_id"), str) or not manifest["project_id"].strip():
    raise SystemExit(f"asset manifest {assets_rel} missing project_id")
if manifest.get("dimension") not in ("2d", "3d"):
    raise SystemExit(f"asset manifest {assets_rel} invalid dimension: {manifest.get('dimension')!r}")
entry_scene = manifest.get("entry_scene")
if not isinstance(entry_scene, str) or not entry_scene.endswith(".json"):
    raise SystemExit(f"asset manifest {assets_rel} invalid entry_scene: {entry_scene!r}")
validate_safe_rel(entry_scene, label="entry_scene")
m_entry_mod = manifest.get("entry_module", "")
if m_entry_mod:
    if not isinstance(m_entry_mod, str) or not m_entry_mod.startswith("src/") or not m_entry_mod.endswith(".blood"):
        raise SystemExit(f"asset manifest {assets_rel} invalid entry_module: {m_entry_mod!r}")
    check_path(m_entry_mod, require_file=True, allow_missing=False, label="manifest entry_module")

entries = manifest.get("entries")
if not isinstance(entries, list) or not entries:
    raise SystemExit(f"asset manifest {assets_rel} must declare non-empty entries")

index = {}
pack_paths = []
seen = set()
for idx, entry in enumerate(entries):
    if not isinstance(entry, dict):
        raise SystemExit(f"asset manifest entry {idx} must be an object")
    p = entry.get("path")
    kind = entry.get("kind")
    required = entry.get("required", True)
    deps = entry.get("depends_on", [])
    if not isinstance(kind, str) or not kind.strip():
        raise SystemExit(f"asset manifest entry {idx} missing kind")
    if not isinstance(required, bool):
        raise SystemExit(f"asset manifest entry {p!r} required must be a boolean")
    if not isinstance(deps, list) or not all(isinstance(d, str) for d in deps):
        raise SystemExit(f"asset manifest entry {p!r} depends_on must be a string list")
    validate_safe_rel(p, label=f"manifest entry {idx}")
    if p.startswith("showcase/"):
        raise SystemExit(f"forbidden showcase asset path in manifest: {p}")
    if p in index:
        raise SystemExit(f"duplicate asset path in manifest: {p}")
    index[p] = (idx, required, deps)
    full = check_path(p, require_file=True, allow_missing=(not required), label=f"manifest asset '{p}'")
    if full is None:
        continue
    data = read_nofollow(full, p)
    verify_asset_bytes(p, data)
    write_staged(pack_root, p, data)
    if p not in seen:
        seen.add(p)
        pack_paths.append(p)

if entry_scene not in index or not index[entry_scene][1]:
    raise SystemExit(f"asset manifest {assets_rel} entry_scene '{entry_scene}' must be declared with required=true")

# Validate depends_on references and acyclicity (Kahn).
incoming = {p: 0 for p in index}
for p, (_, _, deps) in index.items():
    dep_seen = set()
    for d in deps:
        if d not in index:
            raise SystemExit(f"asset '{p}' depends on undeclared '{d}'")
        if d in dep_seen:
            raise SystemExit(f"asset '{p}' repeats dependency '{d}'")
        dep_seen.add(d)
        incoming[d] += 1
ready = [p for p, deg in incoming.items() if deg == 0]
visited_cnt = 0
while ready:
    cur = ready.pop()
    visited_cnt += 1
    for d in index[cur][2]:
        incoming[d] -= 1
        if incoming[d] == 0:
            ready.append(d)
if visited_cnt != len(index):
    raise SystemExit(f"asset dependency cycle in {assets_rel}")

if assets_rel not in seen:
    write_staged(pack_root, assets_rel, manifest_bytes)
    pack_paths.append(assets_rel)

raw_name = game.get("name", "custom-game")
if not isinstance(raw_name, str):
    raise SystemExit("game.json name must be a string")
bin_name = re.sub(r'[^a-z0-9_-]+', '-', raw_name.lower()).strip('-_') or "custom-game"
print(proj_canon)
print(bin_name)
print(m.group(1))
print(assets_rel)
for p in pack_paths:
    print("PACK:" + p)
PY
) || die "failed to validate project $proj"

    local bin_name proj_pkg assets_rel
    proj=$(printf '%s\n' "$meta" | sed -n '1p')
    bin_name=$(printf '%s\n' "$meta" | sed -n '2p')
    proj_pkg=$(printf '%s\n' "$meta" | sed -n '3p')
    assets_rel=$(printf '%s\n' "$meta" | sed -n '4p')
    [[ -n "$proj" && -n "$bin_name" && -n "$proj_pkg" && -n "$assets_rel" ]] || die "empty project metadata"

    local pack_paths=()
    while IFS= read -r line; do
        [[ "$line" == PACK:* ]] && pack_paths+=("${line#PACK:}")
    done <<< "$meta"
    ((${#pack_paths[@]} > 0)) || die "asset manifest declared no packable assets"

    dst=${dst:-"$root/dist/${bin_name}-macos"}
    mkdir -p "$dst"
    dst=$(cd "$dst" && pwd -P)
    check_contents "$dst" "$bin_name"

    local ws="$scratch/project-ws"
    rm -rf "$ws"
    mkdir -p "$ws/project_pkg/src" "$ws/host_pkg" "$ws/pkg"
    cp "$root/package.lock" "$ws/package.lock"
    cp -R "$stage_dir/src/." "$ws/project_pkg/src/"

    # Copy only the transitive shipping pkg/ dependency closure into the isolated temporary workspace.
    python3 - "$root" "$ws" "$stage_dir/package.blood" "$proj_pkg" <<'PY'
import json, pathlib, re, shutil, sys
root = pathlib.Path(sys.argv[1])
ws = pathlib.Path(sys.argv[2])
proj_pkg_file = pathlib.Path(sys.argv[3])
proj_pkg = sys.argv[4]

forbidden = {"pkg/author", "pkg/inspector", "pkg/lab", "pkg/observe", "pkg/plugin", "pkg/codemode", "pkg/myaku_mcp", "pkg/studio"}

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
    f'    deps: [\n        Dep {{ name: "{proj_pkg}", source: .Path {{ path: "../project_pkg" }}, caps: [.Fs, .Stdio] }}\n',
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
        def skip_nested_and_dev(dirpath, names):
            cur = pathlib.Path(dirpath).resolve()
            ignored = []
            for n in names:
                if n.endswith("_tests.blood") or n.endswith(".o") or n.endswith(".a"):
                    ignored.append(n)
                    continue
                child = cur / n
                if child.is_dir() and child != target and (child / "package.blood").is_file():
                    ignored.append(n)
            return ignored

        shutil.copytree(target, dst, dirs_exist_ok=True, ignore=skip_nested_and_dev)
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
(ws / "workspace.blood").write_text(f'Workspace {{ toolchain: "0.0.26", members: {json.dumps(all_members)} }}\n')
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
    local ws_db
    ws_db=$(mktemp -d "$scratch/ws-db.XXXXXX")/db
    (cd "$ws" && BLOOD_DB="$ws_db" blood pkg fetch && BLOOD_DB="$ws_db" blood build --frozen --release host_pkg -o "$bin")
    (cd "$ws" && BLOOD_DB="$ws_db" blood build --frozen --release --symbols host_pkg -o "$symbols_bin")

    # Pack validated project assets from the symlink-free staging root (plus assets_rel itself).
    (cd "$pack_root" && "$lab_bin" asset pack "$pak" "${pack_paths[@]}")
    "$lab_bin" asset verify "$pak"

    bundle_sdl_and_sign "$bin" "$dst" "$symbols_bin"
    verify_shipping_binary \
        "$bin" \
        "$symbols_bin" \
        '_blood[$]player_player\.main[$]' \
        "_blood[\$]${proj_pkg}_${proj_pkg}\\.load_project_game[\$]" \
        "$ws" \
        "$ws_db"
    if $verify; then
        # Expected paths come from the declared input manifest, not the packed archive.
        local asset_allow="$scratch/project.assets.allow"
        printf '%s\n' "${pack_paths[@]}" | LC_ALL=C sort -u > "$asset_allow"
        local std_allow="$root/tests/isolation/generated.assets.allow"
        if cmp -s "$asset_allow" "$std_allow"; then
            asset_allow="$std_allow"
        fi
        (cd "$root" && "$audit_bin" --generated macos "$bin" "$symbols_bin" "$pak" "$ws" "$proj_pkg" "$asset_allow") ||
            die "shipping_audit --generated failed"
    fi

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
audit_bin="$scratch/shipping_audit"
if $verify; then
    blood build --frozen --release tools/shipping_audit -o "$audit_bin"
fi
if [[ -n "$lab_bin_arg" ]]; then
    [[ -x "$lab_bin_arg" ]] || die "--lab-bin is not executable: $lab_bin_arg"
    lab="$lab_bin_arg"
else
    blood build --frozen --dev apps/lab -o "$lab"
fi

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

blood build --frozen --release apps/player -o "$player"
player_symbols="$scratch/myaku-player-symbols"
blood build --frozen --release --symbols apps/player -o "$player_symbols"
"$lab" asset pack "$pak"
# MPAK stores path hashes. Check the actual table against the shipping paths
# and reject showcase/ entries in that list before signing.
"$lab" asset verify "$pak" --shipping

bundle_sdl_and_sign "$player" "$out" "$player_symbols"
verify_shipping_binary "$player" "$player_symbols" '_blood[$]player_player\.main[$]' '' "$root"
if $verify; then
    "$audit_bin" --baseline-report || die "shipping_audit --baseline-report failed"
    "$audit_bin" --run-negative-controls || die "shipping_audit --run-negative-controls failed"
    "$audit_bin" --generic macos "$player" "$player_symbols" "$pak" || die "shipping_audit --generic failed"
fi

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
    [[ "$player_ver" == "myaku-player $expected_version" ]] || die "expected 'myaku-player $expected_version', got '$player_ver'"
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
    custom_db="$scratch/custom-game-db"
    "$lab" new custom-game --template toy2d --out "$custom_proj" --engine-path "$root"
    (cd "$custom_proj" && BLOOD_DB="$custom_db" blood pkg fetch && BLOOD_DB="$custom_db" blood build --frozen . -o "$scratch/custom-baseline")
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
    (cd "$custom_proj" && BLOOD_DB="$custom_db" blood build --frozen . -o "$scratch/custom-modified")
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

    # Negative test: tools/package_release.sh --project MUST reject a manifest-listed asset
    # that is a symlink pointing outside the project root.
    outside_secret="$scratch/outside-secret.json"
    printf '{"secret":true}\n' > "$outside_secret"
    sym_proj="$scratch/custom-symlink"
    sym_out="$scratch/custom-symlink-out"
    cp -R "$custom_proj" "$sym_proj"
    rm -f "$sym_proj/scenarios/smoke.json"
    ln -s "$outside_secret" "$sym_proj/scenarios/smoke.json"
    if bash "$root/tools/package_release.sh" --project "$sym_proj" --out "$sym_out" > "$scratch/symlink-escape.log" 2>&1; then
        die "package_release.sh --project unexpectedly accepted a symlink escaping the project root"
    fi
    grep -Eqi 'symlink' "$scratch/symlink-escape.log" || {
        cat "$scratch/symlink-escape.log" >&2
        die "package_release.sh --project failed without reporting the symlink violation"
    }

    # Verify custom assets_manifest path in game.json and skipping absent required=false entries.
    alt_proj="$scratch/custom-alt-manifest"
    alt_out="$scratch/custom-alt-out"
    cp -R "$custom_proj" "$alt_proj"
    python3 - "$alt_proj" <<'PY'
import json, pathlib, sys
proj = pathlib.Path(sys.argv[1])
game = json.loads((proj / "game.json").read_text())
game["assets_manifest"] = "custom.assets.json"
(proj / "game.json").write_text(json.dumps(game, indent=2) + "\n")
manifest = json.loads((proj / "assets.manifest.json").read_text())
(proj / "assets.manifest.json").unlink()
manifest["entries"].append({"path": "optional/missing.json", "kind": "raw_data", "required": False})
(proj / "custom.assets.json").write_text(json.dumps(manifest, indent=2) + "\n")
PY
    package_custom_project "$alt_proj" "$alt_out" "$lab" true
fi
echo "Release verified at $out"
