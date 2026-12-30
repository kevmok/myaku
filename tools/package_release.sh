#!/usr/bin/env bash
set -euo pipefail
command -v blood >/dev/null 2>&1 || export PATH="$PATH:$HOME/.blood/bin"
export LC_ALL=C

usage() { echo "usage: tools/package_release.sh [--project DIR] [--out DIR] [--lab-bin PATH] [--asset-allow PATH] [--verify]"; }
die() { echo "package_release: $*" >&2; exit 1; }
out=
project_dir=
lab_bin_arg=
asset_allow_arg=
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
        --asset-allow)
            [[ -z "$asset_allow_arg" && -n "${2:-}" && "$2" != -* ]] || { usage >&2; exit 2; }
            asset_allow_arg=$2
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
source "$root/tools/sdl3_macos.sh"
use_pinned_sdl
lab="$scratch/myaku"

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

verify_shipping_binary() {
    local bin=$1
    local symbols_bin=$2
    local expected_entry_re=$3
    local extra_required_re=${4:-}
    local why_cwd=${5:-$root}
    local why_db=${6:-}
    local dep

    strings "$bin" > "$scratch/strings"
    if grep -E 'ObjectIdFragUniform|ObjectId3DFragUniform|capture_scene_rgba|capture_object_id_rgba|capture_frame_rgba|capture_visibility_|capture_vfx_overdraw|read_object_ids|run_object_id_readback|init_with_diagnostics|record_picking_draws|record_object_id_draws|terrain_id_draws|cook_clip|register_cooked_|cook_impacts|attach_cooked_footsteps|bloodshot_export|TearHost|SandboxInspector|Showcase10|feature_clips_10|sizzle_audio|smoke_10|ArcaneLibrary|showcase/media' "$scratch/strings"; then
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
    nm "$symbols_bin" > "$scratch/symbols"
    grep -Eq "$expected_entry_re" "$scratch/symbols" ||
        die "missing expected entry symbol '$expected_entry_re' in --symbols build (nm gate would be vacuous)"
    if [[ -n "$extra_required_re" ]]; then
        grep -Eq "$extra_required_re" "$scratch/symbols" ||
            die "missing expected project symbol '$extra_required_re' in --symbols build"
    fi
    if grep -E '_blood[$](audio_cook_audio_cook|author_author|draw_diag_draw_diag|inspector_inspector|lab_lab|lab_app_lab_app|observe_observe|plugin_plugin|codemode_codemode|myaku_mcp_myaku_mcp|mcp_mcp|mcp\.stdio_mcp\.stdio|lua_lua|jsonrpc_jsonrpc|http_http|baku_baku)[.$]|capture_scene_rgba|capture_object_id_rgba|capture_frame_rgba|capture_visibility_|capture_vfx_overdraw|read_object_ids|run_object_id_readback|init_with_diagnostics|record_picking_draws|record_object_id_draws|terrain_id_draws|cook_clip|register_cooked_|cook_impacts|attach_cooked_footsteps' "$scratch/symbols"; then
        die "Author/inspector/draw_diag/audio_cook/lab/observe/plugin/MCP/CodeMode/Lua/HTTP/Baku symbols in shipping executable"
    fi
    nm "$bin" > "$scratch/shipped-symbols"
    if grep -E '_blood_(ui|mac)_' "$scratch/shipped-symbols" "$scratch/symbols"; then
        die "Blood UI native host in shipping executable"
    fi
    # ui.authority, ui.tokens and ui.doc are allowed: gameui depends on them.
    if grep -E '_blood[$](studio_studio|studio_app_studio_app|studio_bloodui_studio_bloodui|studio_sdl_gameui_studio_sdl_gameui|ui_ui|ui\.(app|engine|desktop|handoff|inbox|render_plan|terminal|web|smoke|kit|motion|canvas)_ui\.(app|engine|desktop|handoff|inbox|render_plan|terminal|web|smoke|kit|motion|canvas))[.$]|VfxFloor|VfxAudition|AuditionTake|VfxOverdrawUniform|vfx_overdraw|vfx_sheet|vfx_bundle|studio_vfx' "$scratch/symbols"; then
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
    for dep in audio_cook author draw_diag inspector lab lab_app observe plugin myaku_mcp codemode mcp lua jsonrpc http studio studio_app studio_bloodui studio_sdl_gameui baku ui ui.app compat_tool; do
        (
            cd "$why_cwd"
            if [[ -n "$why_db" ]]; then export BLOOD_DB="$why_db"; fi
            blood pkg why "$dep"
        ) > "$scratch/why" 2>&1 || true
        if grep -E '^ *player -> ' "$scratch/why" | grep -Fv -- '-[test]->'; then die "player depends on $dep"; fi
    done
}

package_custom_project() {
    local proj=$1
    local dst=$2
    local lab_bin=$3
    local run_smoke=${4:-true}
    local explicit_asset_allow=${5:-$asset_allow_arg}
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
    elif rel.endswith(".png"):
        if len(data) < 24 or data[:8] != b"\x89PNG\r\n\x1a\n":
            raise SystemExit(f"invalid PNG header in {rel}")
    elif rel.endswith(".wav"):
        if len(data) < 44 or data[:4] != b"RIFF" or data[8:12] != b"WAVE":
            raise SystemExit(f"invalid WAV header in {rel}")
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

def validate_shipping_asset_path(p):
    lower = p.lower()
    for ext in (".blood", ".o", ".a", ".dylib", ".so", ".dll"):
        if lower.endswith(ext):
            raise SystemExit(f"forbidden source or binary asset path in manifest: {p}")
    parts = lower.split("/")
    banned_top = {
        "engine", "src", "dev", "tools", "tests", "showcase", "fixtures", "fixture",
        "plugins", "dist", "target", "build", "starters",
    }
    if parts[0] in banned_top:
        raise SystemExit(f"forbidden non-shipping asset root in manifest: {p}")
    if parts[-1] in {"package.lock", "myaku.lock", "blood-lint.json"}:
        raise SystemExit(f"forbidden project metadata file in manifest: {p}")
    for part in parts:
        if part.startswith(".") or part in {"showcase", "fixture", "fixtures"}:
            raise SystemExit(f"forbidden asset path component in manifest: {p}")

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
validate_safe_rel(assets_rel, label="assets_manifest")
validate_shipping_asset_path(assets_rel)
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

# Preflight: detect pre-v0.3.9 starters that still depend on pkg/author in the shipping root
# (ignoring `test_deps`, which staging strips before building).
def strip_test_deps_block(text):
    out, i, n = [], 0, len(text)
    while i < n:
        mm = re.search(r'\btest_deps\s*:\s*\[', text[i:])
        if not mm:
            out.append(text[i:])
            break
        out.append(text[i : i + mm.start()])
        j, depth, in_str = i + mm.end(), 1, False
        while j < n and depth > 0:
            ch = text[j]
            if in_str:
                if ch == "\\" and j + 1 < n:
                    j += 2
                    continue
                if ch == '"':
                    in_str = False
            else:
                if ch == '"':
                    in_str = True
                elif ch == "/" and j + 1 < n and text[j + 1] == "/":
                    nl = text.find("\n", j)
                    j = n if nl == -1 else nl + 1
                    continue
                elif ch == "[":
                    depth += 1
                elif ch == "]":
                    depth -= 1
            j += 1
        i = j
    return "".join(out)

staged_src_texts = []
for src_file in sorted(pathlib.Path(stage_dir, "src").rglob("*.blood")):
    staged_src_texts.append((src_file.relative_to(stage_dir).as_posix(), src_file.read_text()))
pkg_prod_text = strip_test_deps_block(pkg_text)
has_author_dep = bool(re.search(r'Dep\s*\{[^}]*name:\s*"author"', pkg_prod_text))
legacy_src_hits = [
    rel for rel, txt in staged_src_texts
    if re.search(r'\bimpl\s+author\.ProjectGame\b|\bauthor\.(run_project_cli|ProjectScenarioSpec|ProjectInput|ProjectCheckpoint|PresentSnapshot)\b', txt)
]
if has_author_dep or legacy_src_hits:
    where = "package.blood" if has_author_dep else ", ".join(legacy_src_hits)
    raise SystemExit(
        f"legacy pre-v0.3.9 starter detected ({where} references pkg/author, which is forbidden in v0.3.9 shipping builds).\n"
        "Migrate the project before packaging (see docs/playable-kits.md#migrating-a-v038-starter-to-v039):\n"
        "  1. In package.blood, remove Dep { name: \"author\", ... } and ensure project (caps: []) + project_cli (caps: [.Fs, .Stdio]) are listed.\n"
        "  2. In src/*.blood, replace author.Project*/Present*/Error with project.*, delete StarterProjectAdapter (and its to_proj_*/from_proj_input helpers), remove the `if project_cli.has_dev_flag(...) { return author.run_project_dev_cli(...) }` branch from main(), and call project_cli.run_project_cli(mut game, ...).\n"
        "  3. For dev-only reload/snapshot flags (--dump-snapshots, --emit-reload-checkpoint, --verify-reload-checkpoint), keep author only in a separate dev/ workspace member (`blood build --frozen dev`).\n"
        "  4. Re-run tools/package_release.sh --project <dir> --verify."
    )

combined_src = "\n".join(txt for _, txt in staged_src_texts)
has_content_paths = bool(re.search(r'\bpub\s+fn\s+project_content_paths\s*\(', combined_src))
creator_game_type = ""
creator_presenter_type = ""
m_c2 = re.search(
    r'pub\s+fn\s+project_creator_bundle_2d\s*\([^)]*\)\s*->\s*Result<\s*project_host\.HostBundle<\s*([A-Za-z0-9_.]+)\s*,\s*([A-Za-z0-9_.]+)\s*>',
    combined_src,
    flags=re.DOTALL,
)
m_c3 = re.search(
    r'pub\s+fn\s+project_creator_bundle_3d\s*\([^)]*\)\s*->\s*Result<\s*project_host\.HostBundle<\s*([A-Za-z0-9_.]+)\s*,\s*([A-Za-z0-9_.]+)\s*>',
    combined_src,
    flags=re.DOTALL,
)
if (
    m_c2 is not None
    and re.search(r'\bpub\s+fn\s+v2_meta\s*\(', combined_src)
    and re.search(r'\bpub\s+fn\s+v2_scenarios\s*\(', combined_src)
    and re.search(r'\bpub\s+fn\s+v2_create\s*\(', combined_src)
):
    contract_mode = "creator_2d"
    creator_game_type = m_c2.group(1)
    creator_presenter_type = m_c2.group(2)
elif (
    m_c3 is not None
    and re.search(r'\bpub\s+fn\s+v2_meta\s*\(', combined_src)
    and re.search(r'\bpub\s+fn\s+v2_scenarios\s*\(', combined_src)
    and re.search(r'\bpub\s+fn\s+v2_create\s*\(', combined_src)
):
    contract_mode = "creator_3d"
    creator_game_type = m_c3.group(1)
    creator_presenter_type = m_c3.group(2)
elif re.search(r'\bpub\s+fn\s+load_project_game\s*\(', combined_src):
    contract_mode = "v1"
elif re.search(r'\bpub\s+fn\s+project_factory\s*\(', combined_src):
    contract_mode = "v2_factory"
elif re.search(r'\bpub\s+fn\s+load_project_factory\s*\(', combined_src):
    contract_mode = "v2_load_factory"
elif (
    re.search(r'\bpub\s+fn\s+v2_meta\s*\(', combined_src)
    and re.search(r'\bpub\s+fn\s+v2_scenarios\s*\(', combined_src)
    and re.search(r'\bpub\s+fn\s+v2_create\s*\(', combined_src)
):
    contract_mode = "v2_with"
else:
    raise SystemExit(
        "project src/ does not export a shipping entry point: expected `pub fn project_creator_bundle_2d/3d(...)` (creator), "
        "`pub fn load_project_game(...)` (v1), or `pub fn project_factory()` / `pub fn load_project_factory()` / `pub fn v2_meta()+v2_scenarios()+v2_create(...)` (v2)"
    )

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
validate_shipping_asset_path(entry_scene)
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
    validate_shipping_asset_path(p)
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
kit_slug = game.get("kit", "")
if not isinstance(kit_slug, str):
    kit_slug = ""
print(proj_canon)
print(bin_name)
print(m.group(1))
print(assets_rel)
print(kit_slug)
print(contract_mode)
print("1" if has_content_paths else "0")
print(creator_game_type)
print(creator_presenter_type)
for p in pack_paths:
    print("PACK:" + p)
PY
) || die "failed to validate project $proj"

    local bin_name proj_pkg assets_rel kit_slug contract_mode has_content_paths creator_game_type creator_presenter_type
    proj=$(printf '%s\n' "$meta" | sed -n '1p')
    bin_name=$(printf '%s\n' "$meta" | sed -n '2p')
    proj_pkg=$(printf '%s\n' "$meta" | sed -n '3p')
    assets_rel=$(printf '%s\n' "$meta" | sed -n '4p')
    kit_slug=$(printf '%s\n' "$meta" | sed -n '5p')
    contract_mode=$(printf '%s\n' "$meta" | sed -n '6p')
    has_content_paths=$(printf '%s\n' "$meta" | sed -n '7p')
    creator_game_type=$(printf '%s\n' "$meta" | sed -n '8p')
    creator_presenter_type=$(printf '%s\n' "$meta" | sed -n '9p')
    [[ -n "$proj" && -n "$bin_name" && -n "$proj_pkg" && -n "$assets_rel" && -n "$contract_mode" ]] || die "empty project metadata"

    local pack_paths=()
    while IFS= read -r line; do
        [[ "$line" == PACK:* ]] && pack_paths+=("${line#PACK:}")
    done <<< "$meta"
    ((${#pack_paths[@]} > 0)) || die "asset manifest declared no packable assets"

    # Never auto-generate the expected asset policy from pack_paths. Always resolve and enforce
    # an independently reviewed allowlist before building or packing, regardless of --verify.
    local asset_allow=""
    if [[ -n "$explicit_asset_allow" ]]; then
        [[ -f "$explicit_asset_allow" ]] || die "--asset-allow file not found: $explicit_asset_allow"
        asset_allow=$(cd "$(dirname "$explicit_asset_allow")" && pwd -P)/$(basename "$explicit_asset_allow")
    else
        case "$kit_slug" in
            topdown2d) asset_allow="$root/tests/isolation/generated.topdown2d.assets.allow" ;;
            toy2d|arcade2d|platformer2d|sandbox3d|cozy3d|character3d)
                asset_allow="$root/tests/isolation/generated.assets.allow" ;;
            *)
                die "custom project packaging requires an independently reviewed asset allowlist; pass --asset-allow PATH" ;;
        esac
    fi
    python3 - "$asset_allow" "${pack_paths[@]}" <<'PY' || die "asset allowlist check failed"
import pathlib, sys
allow_path = pathlib.Path(sys.argv[1])
packed = sorted(sys.argv[2:])
raw_lines = allow_path.read_text().splitlines()
if not raw_lines:
    raise SystemExit(f"empty asset allowlist: {allow_path}")
allow = []
prev = None
for line in raw_lines:
    if not line or line != line.strip():
        raise SystemExit(f"blank or padded line in asset allowlist {allow_path}: {line!r}")
    if prev is not None and line <= prev:
        raise SystemExit(f"unsorted or duplicate entry in asset allowlist {allow_path}: {line!r}")
    prev = line
    allow.append(line)
extra = [p for p in packed if p not in allow]
missing = [p for p in allow if p not in packed]
if extra or missing:
    parts = []
    if extra:
        parts.append("unallowlisted assets: " + ", ".join(extra))
    if missing:
        parts.append("missing allowlisted assets: " + ", ".join(missing))
    raise SystemExit(f"asset manifest does not match allowlist {allow_path}: " + "; ".join(parts))
PY

    dst=${dst:-"$root/dist/${bin_name}-macos"}
    mkdir -p "$dst"
    dst=$(cd "$dst" && pwd -P)
    check_contents "$dst" "$bin_name"

    local ws="$scratch/project-ws"
    rm -rf "$ws"
    mkdir -p "$ws/project_pkg/src" "$ws/host_pkg" "$ws/pkg"
    cp "$root/package.lock" "$ws/package.lock"
    cp -R "$stage_dir/src/." "$ws/project_pkg/src/"
    find "$ws/project_pkg/src" -name '*_tests.blood' -delete

    # Copy only the transitive shipping pkg/ dependency closure into the isolated temporary workspace.
    python3 "$root/tools/stage_shipping_ws.py" "$root" "$ws" "$stage_dir/package.blood" "$proj_pkg" "$proj"

    local file
    for file in "$root"/apps/player/*.blood; do
        case "${file##*/}" in
            package.blood|*_tests.blood) continue ;;
            main.blood)
                sed 's/^pub fn main()/priv fn player_default_main()/' "$file" > "$ws/host_pkg/main.blood" ;;
            *) cp "$file" "$ws/host_pkg/" ;;
        esac
    done
    local content_paths_expr="[]"
    if [[ "$has_content_paths" == "1" ]]; then
        content_paths_expr="${proj_pkg}.project_content_paths()"
    fi
    local required_proj_re
    case "$contract_mode" in
        creator_2d)
            required_proj_re="_blood[\$]${proj_pkg}_${proj_pkg}\\."
            cat > "$ws/host_pkg/shipping_main.blood" <<EOF
namespace player

priv struct GeneratedCreatorSession2D {
    game: ${proj_pkg}.${creator_game_type}
    presenter: ${proj_pkg}.${creator_presenter_type}
    mode: project_host.PresenterMode<${proj_pkg}.${creator_game_type}, ${proj_pkg}.${creator_presenter_type}>
    audio_start: project_host.AudioStartPolicy
    action_map_id: core.ActionMapId
}

impl CreatorHostSession2D for GeneratedCreatorSession2D {
    fn dimension(_s: GeneratedCreatorSession2D) -> project.ProjectDimension { .Dim2D }
    fn audio_start(s: GeneratedCreatorSession2D) -> project_host.AudioStartPolicy { s.audio_start }
    fn action_map_id(s: GeneratedCreatorSession2D) -> core.ActionMapId { s.action_map_id }
    fn tick(s: GeneratedCreatorSession2D) -> u64 { s.game.tick() }
    fn init_assets(mut s: GeneratedCreatorSession2D, mut store: project_host.HostAssetStore) -> Result<(), project_host.HostError> {
        let cb = match s.mode {
            .Creator2D { callbacks } => callbacks
            _ => return .Err(.ModeMismatch { detail: "expected Creator2D mode" })
        }
        if cb.init_assets is .Some(f) {
            let before = s.game.state_hash()
            if f(mut s.presenter, s.game, mut store) is .Err(err) { return .Err(err.clone()) }
            let after = s.game.state_hash()
            if after != before { return .Err(.PresenterMutation { tick: s.game.tick(), before_hash: before, after_hash: after }) }
        }
        .Ok(())
    }
    fn resolve_input(s: GeneratedCreatorSession2D, frame: core.InputFrame, vm: project_host.ViewportMetrics, prior_held: u8) -> (project.ProjectTickInput, u8, core.ResolvedAim) {
        let view: Option<core.ViewTransform2D> = match s.mode {
            .Creator2D { callbacks } => {
                let af = callbacks.aim_transform
                af(s.presenter, s.game, move vm)
            }
            _ => .None
        }
        project_host.route_live_input_2d(frame, vm, view, s.action_map_id, prior_held)
    }
    fn step_and_present(mut s: GeneratedCreatorSession2D, input: project.ProjectTickInput, mut scratch: project.TypedEvents, alpha: f32, vm: project_host.ViewportMetrics) -> Result<project_host.CreatorFrame2D, project_host.HostError> {
        try {
            input.validate_with_map_id(s.action_map_id) catch { err => fail project_host.HostError.Project { err } }
            let ev = project_host.step_checked(mut s.game, input, mut scratch)?
            s.present_current(move ev, alpha, vm)?
        }
    }
    fn present_current(mut s: GeneratedCreatorSession2D, move ev: project_host.ValidatedEvents, alpha: f32, vm: project_host.ViewportMetrics) -> Result<project_host.CreatorFrame2D, project_host.HostError> {
        let cb = match s.mode {
            .Creator2D { callbacks } => callbacks
            _ => return .Err(.ModeMismatch { detail: "expected Creator2D mode" })
        }
        let tick = s.game.tick()
        let before = s.game.state_hash()
        let pv = project_host.PresentView.from_parts(tick, before, s.game.status(), alpha, vm)
        let pf = cb.present
        let frame = pf(mut s.presenter, s.game, move ev, move pv)
        let after = s.game.state_hash()
        if after != before { return .Err(.PresenterMutation { tick, before_hash: before, after_hash: after }) }
        .Ok(frame.clone())
    }
}

priv fn upload_and_bind_generated_2d(
    mut s: GeneratedCreatorSession2D
    mut store: project_host.HostAssetStore
    mut surface: project_host.HostSurface2D
    mut audio: myaku_audio.AudioEngine
) -> Result<(), project_host.HostError> needs { draw.Gpu } {
    let cb = match s.mode {
        .Creator2D { callbacks } => callbacks
        _ => return .Err(.ModeMismatch { detail: "expected Creator2D mode" })
    }
    let .Some(plan_fn) = cb.plan_assets else { return .Ok(()) }
    let handles = project_host.CreatorAssetHandles2D {}
    match plan_fn(s.presenter, s.game, mut store) {
        .Ok(plan) => {
            for tex in plan.textures {
                let slot = match try surface.upload_cpu_texture(tex) {
                    .Ok(sl) => sl
                    .Err(err) => return .Err(err.clone())
                }
                let .Some(handle) = surface.texture_handle(slot) else {
                    return .Err(.InvalidTexture { detail: "uploaded texture slot \$slot missing handle" })
                }
                handles.textures.push(handle)
            }
            for clip in plan.audio_clips {
                handles.audio_clips.push(audio.register_clip(clip.clone()))
            }
        }
        .Err(err) => return .Err(err.clone())
    }
    if cb.bind_assets is .Some(bind_fn) {
        let before = s.game.state_hash()
        if bind_fn(mut s.presenter, move handles) is .Err(err) { return .Err(err.clone()) }
        let after = s.game.state_hash()
        if after != before { return .Err(.PresenterMutation { tick: s.game.tick(), before_hash: before, after_hash: after }) }
    }
    .Ok(())
}

pub fn main() -> u8 needs { std.sys.Stdio, std.sys.Fs, std.sys.Env } {
    let base = provide { platform.Native } { platform.base_path() }
    let inputs = provide { platform.Native } {
        load_creator_shipping_inputs(std.os.args(), base) catch {
            ShippingStartError { detail, exit_code } => {
                std.sys.Stdio.eprintln("${bin_name}: \$detail")
                return exit_code
            }
        }
    }
    if inputs.exit_now {
        return inputs.exit_code
    }
    let meta = ${proj_pkg}.v2_meta()
    let scenarios = ${proj_pkg}.v2_scenarios()
    if inputs.opts.headless {
        return run_creator_host_headless_entry(meta, scenarios, ${proj_pkg}.v2_create, move inputs)
    }
    let fail_code: u8 = if inputs.opts.strict_pak { EXIT_VERIFY_FAIL } else { 1 }
    let init = resolve_creator_live_init(meta, scenarios, inputs) catch {
        LiveError { detail } => { std.sys.Stdio.eprintln("${bin_name}: \$detail"); return fail_code }
    }
    let bundle = ${proj_pkg}.project_creator_bundle_2d(init, build_creator_host_config(inputs)) catch {
        e => { std.sys.Stdio.eprintln("${bin_name}: creator 2D bundle init failed: \$e"); return fail_code }
    }
    let session = GeneratedCreatorSession2D { game: move bundle.game, presenter: move bundle.presenter, mode: bundle.mode, audio_start: bundle.audio_start, action_map_id: bundle.action_map_id }
    provide { platform.Native, platform.SdlGpu, platform.SdlAudio } {
        let env = open_creator_host_2d(inputs.manifest, inputs.controls, inputs.opts.max_frames, session.action_map_id) catch {
            LiveError { detail } => { std.sys.Stdio.eprintln("${bin_name}: \$detail"); return fail_code }
        }
        if session.init_assets(mut inputs.asset_store) is .Err(e) {
            close_creator_host_2d(move env)
            std.sys.Stdio.eprintln("${bin_name}: creator 2D asset init failed: \$e")
            return fail_code
        }
        if upload_and_bind_generated_2d(mut session, mut inputs.asset_store, mut env.surface, mut env.audio) is .Err(e) {
            close_creator_host_2d(move env)
            std.sys.Stdio.eprintln("${bin_name}: creator 2D asset setup failed: \$e")
            return fail_code
        }
        run_creator_host_entry_2d(mut session, move env, inputs.manifest, inputs.opts.max_frames)
    }
}
EOF
            ;;
        creator_3d)
            required_proj_re="_blood[\$]${proj_pkg}_${proj_pkg}\\."
            cat > "$ws/host_pkg/shipping_main.blood" <<EOF
namespace player

priv struct GeneratedCreatorSession3D {
    game: ${proj_pkg}.${creator_game_type}
    presenter: ${proj_pkg}.${creator_presenter_type}
    mode: project_host.PresenterMode<${proj_pkg}.${creator_game_type}, ${proj_pkg}.${creator_presenter_type}>
    audio_start: project_host.AudioStartPolicy
    action_map_id: core.ActionMapId
}

impl CreatorHostSession3D for GeneratedCreatorSession3D {
    fn dimension(_s: GeneratedCreatorSession3D) -> project.ProjectDimension { .Dim3D }
    fn audio_start(s: GeneratedCreatorSession3D) -> project_host.AudioStartPolicy { s.audio_start }
    fn action_map_id(s: GeneratedCreatorSession3D) -> core.ActionMapId { s.action_map_id }
    fn tick(s: GeneratedCreatorSession3D) -> u64 { s.game.tick() }
    fn init_assets(mut s: GeneratedCreatorSession3D, mut store: project_host.HostAssetStore) -> Result<(), project_host.HostError> {
        let cb = match s.mode {
            .Creator3D { callbacks } => callbacks
            _ => return .Err(.ModeMismatch { detail: "expected Creator3D mode" })
        }
        if cb.init_assets is .Some(f) {
            let before = s.game.state_hash()
            if f(mut s.presenter, s.game, mut store) is .Err(err) { return .Err(err.clone()) }
            let after = s.game.state_hash()
            if after != before { return .Err(.PresenterMutation { tick: s.game.tick(), before_hash: before, after_hash: after }) }
        }
        .Ok(())
    }
    fn resolve_input(s: GeneratedCreatorSession3D, frame: core.InputFrame, vm: project_host.ViewportMetrics, prior_held: u8) -> (project.ProjectTickInput, u8, core.ResolvedAim) {
        let view: Option<core.ViewTransform3D> = match s.mode {
            .Creator3D { callbacks } => {
                let af = callbacks.aim_transform
                af(s.presenter, s.game, move vm)
            }
            _ => .None
        }
        project_host.route_live_input_3d(frame, vm, view, s.action_map_id, prior_held)
    }
    fn step_and_present(mut s: GeneratedCreatorSession3D, input: project.ProjectTickInput, mut scratch: project.TypedEvents, alpha: f32, vm: project_host.ViewportMetrics) -> Result<project_host.CreatorFrame3D, project_host.HostError> {
        try {
            input.validate_with_map_id(s.action_map_id) catch { err => fail project_host.HostError.Project { err } }
            let ev = project_host.step_checked(mut s.game, input, mut scratch)?
            s.present_current(move ev, alpha, vm)?
        }
    }
    fn present_current(mut s: GeneratedCreatorSession3D, move ev: project_host.ValidatedEvents, alpha: f32, vm: project_host.ViewportMetrics) -> Result<project_host.CreatorFrame3D, project_host.HostError> {
        let cb = match s.mode {
            .Creator3D { callbacks } => callbacks
            _ => return .Err(.ModeMismatch { detail: "expected Creator3D mode" })
        }
        let tick = s.game.tick()
        let before = s.game.state_hash()
        let pv = project_host.PresentView.from_parts(tick, before, s.game.status(), alpha, vm)
        let pf = cb.present
        let frame = pf(mut s.presenter, s.game, move ev, move pv)
        let after = s.game.state_hash()
        if after != before { return .Err(.PresenterMutation { tick, before_hash: before, after_hash: after }) }
        .Ok(frame.clone())
    }
}

priv fn upload_and_bind_generated_3d(
    mut s: GeneratedCreatorSession3D
    mut store: project_host.HostAssetStore
    mut surface: project_host.HostSurface3D
    mut audio: myaku_audio.AudioEngine
) -> Result<(), project_host.HostError> needs { draw.Gpu } {
    let cb = match s.mode {
        .Creator3D { callbacks } => callbacks
        _ => return .Err(.ModeMismatch { detail: "expected Creator3D mode" })
    }
    let .Some(plan_fn) = cb.plan_assets else { return .Ok(()) }
    let handles = project_host.CreatorAssetHandles3D {}
    match plan_fn(s.presenter, s.game, mut store) {
        .Ok(plan) => {
            for tex in plan.textures {
                match try surface.upload_texture(tex) {
                    .Ok(t) => handles.textures.push(t)
                    .Err(err) => return .Err(err.clone())
                }
            }
            for mat_plan in plan.materials {
                let mat = mat_plan.material
                if mat_plan.albedo_slot is .Some(slot) {
                    if slot >= handles.textures.len() { return .Err(.InvalidTexture { detail: "material albedo slot \$slot out of bounds" }) }
                    mat.albedo = handles.textures[slot]
                }
                if mat_plan.normal_slot is .Some(slot) {
                    if slot >= handles.textures.len() { return .Err(.InvalidTexture { detail: "material normal slot \$slot out of bounds" }) }
                    mat.normal = handles.textures[slot]
                }
                if mat_plan.orm_slot is .Some(slot) {
                    if slot >= handles.textures.len() { return .Err(.InvalidTexture { detail: "material orm slot \$slot out of bounds" }) }
                    mat.orm = handles.textures[slot]
                }
                if mat_plan.emissive_slot is .Some(slot) {
                    if slot >= handles.textures.len() { return .Err(.InvalidTexture { detail: "material emissive slot \$slot out of bounds" }) }
                    mat.emissive = handles.textures[slot]
                }
                handles.materials.push(surface.upload_material(mat))
            }
            for mesh in plan.meshes {
                match try surface.upload_mesh(mesh) {
                    .Ok(m) => handles.meshes.push(m)
                    .Err(err) => return .Err(err.clone())
                }
            }
            for model in plan.models {
                match try surface.upload_model(model) {
                    .Ok(mdl) => handles.models.push(mdl)
                    .Err(err) => return .Err(err.clone())
                }
            }
            for clip in plan.audio_clips {
                handles.audio_clips.push(audio.register_clip(clip.clone()))
            }
        }
        .Err(err) => return .Err(err.clone())
    }
    if cb.bind_assets is .Some(bind_fn) {
        let before = s.game.state_hash()
        if bind_fn(mut s.presenter, move handles) is .Err(err) { return .Err(err.clone()) }
        let after = s.game.state_hash()
        if after != before { return .Err(.PresenterMutation { tick: s.game.tick(), before_hash: before, after_hash: after }) }
    }
    .Ok(())
}

pub fn main() -> u8 needs { std.sys.Stdio, std.sys.Fs, std.sys.Env } {
    let base = provide { platform.Native } { platform.base_path() }
    let inputs = provide { platform.Native } {
        load_creator_shipping_inputs(std.os.args(), base) catch {
            ShippingStartError { detail, exit_code } => {
                std.sys.Stdio.eprintln("${bin_name}: \$detail")
                return exit_code
            }
        }
    }
    if inputs.exit_now {
        return inputs.exit_code
    }
    let meta = ${proj_pkg}.v2_meta()
    let scenarios = ${proj_pkg}.v2_scenarios()
    if inputs.opts.headless {
        return run_creator_host_headless_entry(meta, scenarios, ${proj_pkg}.v2_create, move inputs)
    }
    let fail_code: u8 = if inputs.opts.strict_pak { EXIT_VERIFY_FAIL } else { 1 }
    let init = resolve_creator_live_init(meta, scenarios, inputs) catch {
        LiveError { detail } => { std.sys.Stdio.eprintln("${bin_name}: \$detail"); return fail_code }
    }
    let bundle = ${proj_pkg}.project_creator_bundle_3d(init, build_creator_host_config(inputs)) catch {
        e => { std.sys.Stdio.eprintln("${bin_name}: creator 3D bundle init failed: \$e"); return fail_code }
    }
    let session = GeneratedCreatorSession3D { game: move bundle.game, presenter: move bundle.presenter, mode: bundle.mode, audio_start: bundle.audio_start, action_map_id: bundle.action_map_id }
    provide { platform.Native, platform.SdlGpu, platform.SdlAudio } {
        let env = open_creator_host_3d(inputs.manifest, inputs.controls, inputs.opts.max_frames, session.action_map_id) catch {
            LiveError { detail } => { std.sys.Stdio.eprintln("${bin_name}: \$detail"); return fail_code }
        }
        if session.init_assets(mut inputs.asset_store) is .Err(e) {
            close_creator_host_3d(move env)
            std.sys.Stdio.eprintln("${bin_name}: creator 3D asset init failed: \$e")
            return fail_code
        }
        if upload_and_bind_generated_3d(mut session, mut inputs.asset_store, mut env.surface, mut env.audio) is .Err(e) {
            close_creator_host_3d(move env)
            std.sys.Stdio.eprintln("${bin_name}: creator 3D asset setup failed: \$e")
            return fail_code
        }
        run_creator_host_entry_3d(mut session, move env, inputs.manifest, inputs.opts.max_frames)
    }
}
EOF
            ;;
        v1)
            required_proj_re="_blood[\$]${proj_pkg}_${proj_pkg}\\."
            cat > "$ws/host_pkg/shipping_main.blood" <<EOF
namespace player

pub fn main() -> u8 needs { std.sys.Stdio, std.sys.Fs, std.sys.Env } {
    let base = provide { platform.Native } { platform.base_path() }
    let inputs = provide { platform.Native } {
        load_shipping_project_inputs(std.os.args(), base, ${content_paths_expr}) catch {
            ShippingStartError { detail, exit_code } => {
                std.sys.Stdio.eprintln("${bin_name}: \$detail")
                return exit_code
            }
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
            ;;
        v2_factory)
            required_proj_re="_blood[\$]${proj_pkg}_${proj_pkg}\\."
            cat > "$ws/host_pkg/shipping_main.blood" <<EOF
namespace player

pub fn main() -> u8 needs { std.sys.Stdio, std.sys.Fs, std.sys.Env } {
    let base = provide { platform.Native } { platform.base_path() }
    let inputs = provide { platform.Native } {
        load_shipping_project_inputs(std.os.args(), base, ${content_paths_expr}) catch {
            ShippingStartError { detail, exit_code } => {
                std.sys.Stdio.eprintln("${bin_name}: \$detail")
                return exit_code
            }
        }
    }
    if inputs.exit_now {
        return inputs.exit_code
    }
    provide { platform.Native, platform.SdlGpu, platform.SdlAudio } {
        run_project_host_entry_factory(${proj_pkg}.project_factory(), move inputs)
    }
}
EOF
            ;;
        v2_load_factory)
            required_proj_re="_blood[\$]${proj_pkg}_${proj_pkg}\\."
            cat > "$ws/host_pkg/shipping_main.blood" <<EOF
namespace player

pub fn main() -> u8 needs { std.sys.Stdio, std.sys.Fs, std.sys.Env } {
    let base = provide { platform.Native } { platform.base_path() }
    let inputs = provide { platform.Native } {
        load_shipping_project_inputs(std.os.args(), base, ${content_paths_expr}) catch {
            ShippingStartError { detail, exit_code } => {
                std.sys.Stdio.eprintln("${bin_name}: \$detail")
                return exit_code
            }
        }
    }
    if inputs.exit_now {
        return inputs.exit_code
    }
    let factory = ${proj_pkg}.load_project_factory(inputs.scene_json, inputs.content, inputs.play_json) catch {
        e => {
            std.sys.Stdio.eprintln("${bin_name}: project load failed: \$e")
            return 1
        }
    }
    provide { platform.Native, platform.SdlGpu, platform.SdlAudio } {
        run_project_host_entry_factory(factory, move inputs)
    }
}
EOF
            ;;
        v2_with)
            required_proj_re="_blood[\$]${proj_pkg}_${proj_pkg}\\."
            cat > "$ws/host_pkg/shipping_main.blood" <<EOF
namespace player

pub fn main() -> u8 needs { std.sys.Stdio, std.sys.Fs, std.sys.Env } {
    let base = provide { platform.Native } { platform.base_path() }
    let inputs = provide { platform.Native } {
        load_shipping_project_inputs(std.os.args(), base, ${content_paths_expr}) catch {
            ShippingStartError { detail, exit_code } => {
                std.sys.Stdio.eprintln("${bin_name}: \$detail")
                return exit_code
            }
        }
    }
    if inputs.exit_now {
        return inputs.exit_code
    }
    provide { platform.Native, platform.SdlGpu, platform.SdlAudio } {
        run_project_host_entry_factory_with(${proj_pkg}.v2_meta(), ${proj_pkg}.v2_scenarios(), ${proj_pkg}.v2_create, move inputs)
    }
}
EOF
            ;;
        *) die "unsupported contract mode: $contract_mode" ;;
    esac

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

    bundle_sdl_and_sign "$bin" "$symbols_bin"
    verify_shipping_binary \
        "$bin" \
        "$symbols_bin" \
        '_blood[$]player_player\.main[$]' \
        "$required_proj_re" \
        "$ws" \
        "$ws_db"
    if $verify; then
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
    if $verify; then
        echo "Custom project release verified at $dst"
    else
        echo "Custom project release built at $dst"
    fi
}

cd "$root"
audit_bin="$scratch/shipping_audit"
if $verify; then
    blood build --frozen --release tools/shipping_audit -o "$audit_bin"
fi
if [[ -n "$lab_bin_arg" ]]; then
    [[ -x "$lab_bin_arg" ]] || die "--lab-bin is not executable: $lab_bin_arg"
    cp "$lab_bin_arg" "$lab"
else
    blood build --frozen --dev apps/lab -o "$lab"
fi

bundle_sdl_and_sign "$lab"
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

bundle_sdl_and_sign "$player" "$player_symbols"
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
    blood build --frozen --dev apps/studio -o "$scratch/myaku-studio"
    bundle_sdl_and_sign "$scratch/myaku-studio"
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

    # Verify custom assets_manifest path, multi-file src/ module, legitimate game prose
    # ending in reserved words ("A letter from the author.", "You found the inspector."),
    # creator symbols (`Inspector`, `inspector_talk`), a custom package name starting with a
    # forbidden word (`inspector_gadget`), `author` in `test_deps` (stripped at staging),
    # creator recipes/ asset folder, and explicit --asset-allow policy.
    alt_proj="$scratch/inspector-gadget"
    alt_out="$scratch/inspector-gadget-out"
    cp -R "$custom_proj" "$alt_proj"
    cat > "$alt_proj/src/score.blood" <<'BLOOD'
namespace inspector_gadget

pub struct Inspector {
    pub badge: u64 = 7
}

pub fn Inspector.talk(npc: Inspector) -> str {
    if npc.badge > 0 {
        "Secret Lab — A letter from the author. You found the inspector."
    } else {
        "Quiet."
    }
}

pub fn inspector_talk() -> str {
    let npc = Inspector {}
    npc.talk()
}
BLOOD
    mkdir -p "$alt_proj/recipes"
    printf '{"id":"iron_sword","damage":12}\n' > "$alt_proj/recipes/sword.json"
    python3 - "$alt_proj" "$scratch/alt.assets.allow" <<'PY'
import json, pathlib, sys
proj = pathlib.Path(sys.argv[1])
allow_out = pathlib.Path(sys.argv[2])
game = json.loads((proj / "game.json").read_text())
game["name"] = "inspector-gadget"
game["assets_manifest"] = "custom.assets.json"
(proj / "game.json").write_text(json.dumps(game, indent=2) + "\n")
pkg_p = proj / "package.blood"
pkg_txt = pkg_p.read_text().replace("game_custom_game", "inspector_gadget")
pkg_txt = pkg_txt.replace(
    "\n}\n",
    '\n    test_deps: [\n        Dep { name: "author", source: .Path { path: "engine/pkg/author" } }\n    ]\n}\n',
    1,
)
pkg_p.write_text(pkg_txt)
manifest = json.loads((proj / "assets.manifest.json").read_text())
(proj / "assets.manifest.json").unlink()
manifest["entries"].append({"path": "recipes/sword.json", "kind": "data", "required": True})
manifest["entries"].append({"path": "optional/missing.json", "kind": "raw_data", "required": False})
(proj / "custom.assets.json").write_text(json.dumps(manifest, indent=2) + "\n")
main_p = proj / "src" / "main.blood"
main_src = main_p.read_text().replace("namespace game_custom_game", "namespace inspector_gadget", 1)
assert "g.custom_bonus += 7" in main_src
main_p.write_text(main_src.replace(
    'events.emit("custom_spark", "hero", g.custom_bonus)',
    'events.emit("custom_spark", inspector_talk(), g.custom_bonus)',
    1,
))
expected = sorted([
    "actions.json",
    "assets/fonts/JetBrainsMono-Regular.ttf",
    "custom.assets.json",
    "game.json",
    "recipes/sword.json",
    "scenarios/play.json",
    "scenarios/smoke.json",
    "scenes/main.json",
])
allow_out.write_text("\n".join(expected) + "\n")
PY
    package_custom_project "$alt_proj" "$alt_out" "$lab" true "$scratch/alt.assets.allow"

    # Negative control (Astra R2-M2): dev/inputs.json and mismatched --asset-allow MUST fail
    # even WITHOUT --verify.
    dev_manifest_proj="$scratch/custom-dev-manifest"
    dev_manifest_out="$scratch/custom-dev-manifest-out"
    cp -R "$custom_proj" "$dev_manifest_proj"
    mkdir -p "$dev_manifest_proj/dev"
    mv "$dev_manifest_proj/assets.manifest.json" "$dev_manifest_proj/dev/inputs.json"
    python3 - "$dev_manifest_proj/game.json" "$scratch/dev-manifest.allow" <<'PY'
import json, pathlib, sys
p = pathlib.Path(sys.argv[1])
g = json.loads(p.read_text())
g["assets_manifest"] = "dev/inputs.json"
p.write_text(json.dumps(g, indent=2) + "\n")
pathlib.Path(sys.argv[2]).write_text("\n".join(sorted([
    "actions.json", "assets/fonts/JetBrainsMono-Regular.ttf", "dev/inputs.json",
    "game.json", "scenarios/play.json", "scenarios/smoke.json", "scenes/main.json",
])) + "\n")
PY
    if bash "$root/tools/package_release.sh" --project "$dev_manifest_proj" --out "$dev_manifest_out" --lab-bin "$lab" --asset-allow "$scratch/dev-manifest.allow" > "$scratch/dev-manifest.log" 2>&1; then
        die "package_release.sh unexpectedly accepted assets_manifest=dev/inputs.json without --verify"
    fi
    grep -Eqi 'forbidden non-shipping asset root' "$scratch/dev-manifest.log" || {
        cat "$scratch/dev-manifest.log" >&2
        die "package_release.sh failed without reporting forbidden dev/ assets_manifest root"
    }
    if bash "$root/tools/package_release.sh" --project "$alt_proj" --out "$scratch/mismatch-out" --lab-bin "$lab" --asset-allow "$root/tests/isolation/generated.assets.allow" > "$scratch/mismatch-allow.log" 2>&1; then
        die "package_release.sh unexpectedly accepted mismatched --asset-allow without --verify"
    fi
    grep -Eqi 'does not match allowlist|unallowlisted assets' "$scratch/mismatch-allow.log" || {
        cat "$scratch/mismatch-allow.log" >&2
        die "package_release.sh failed without reporting asset allowlist mismatch"
    }

    # Negative control (Astra B2): adding engine/pkg/author/reload.blood to assets.manifest.json MUST fail.
    leak_proj="$scratch/custom-leak-asset"
    leak_out="$scratch/custom-leak-out"
    cp -R "$custom_proj" "$leak_proj"
    python3 - "$leak_proj/assets.manifest.json" <<'PY'
import json, pathlib, sys
p = pathlib.Path(sys.argv[1])
m = json.loads(p.read_text())
m["entries"].append({"path": "engine/pkg/author/reload.blood", "kind": "data", "required": True})
p.write_text(json.dumps(m, indent=2) + "\n")
PY
    if bash "$root/tools/package_release.sh" --project "$leak_proj" --out "$leak_out" --lab-bin "$lab" --verify > "$scratch/leak-asset.log" 2>&1; then
        die "package_release.sh unexpectedly accepted engine/pkg/author/reload.blood in assets.manifest.json"
    fi
    grep -Eqi 'forbidden|reload\.blood' "$scratch/leak-asset.log" || {
        cat "$scratch/leak-asset.log" >&2
        die "package_release.sh failed without reporting forbidden authoring source asset"
    }

    # Negative control (Opus B1): pre-v0.3.9 starter depending on author MUST fail with actionable migration guidance.
    legacy_proj="$scratch/custom-legacy-v038"
    legacy_out="$scratch/custom-legacy-out"
    cp -R "$custom_proj" "$legacy_proj"
    python3 - "$legacy_proj" <<'PY'
import pathlib, sys
proj = pathlib.Path(sys.argv[1])
pkg = (proj / "package.blood").read_text()
(proj / "package.blood").write_text(pkg.replace(
    '    deps: [\n',
    '    deps: [\n        Dep { name: "author", source: .Path { path: "engine/pkg/author" } }\n',
    1,
))
src = (proj / "src/main.blood").read_text()
(proj / "src/main.blood").write_text(src.replace("impl project.ProjectGame for StarterGame", "impl author.ProjectGame for StarterGame", 1))
PY
    if bash "$root/tools/package_release.sh" --project "$legacy_proj" --out "$legacy_out" --lab-bin "$lab" --verify > "$scratch/legacy-v038.log" 2>&1; then
        die "package_release.sh unexpectedly accepted a pre-v0.3.9 author-dependent starter"
    fi
    grep -Eq 'migrating-a-v038-starter-to-v039|legacy pre-v0\.3\.9 starter' "$scratch/legacy-v038.log" || {
        cat "$scratch/legacy-v038.log" >&2
        die "package_release.sh failed without actionable v0.3.8 -> v0.3.9 migration instructions"
    }
fi
echo "Release verified at $out"
