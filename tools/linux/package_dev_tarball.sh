#!/usr/bin/env bash
# Build from a checkout with tools/sdl3_pin.sh --fetch already completed.
# No SDK, source tree, compiler, lab executable or loose shaders in the tarball.
set -euo pipefail
export LC_ALL=C
die() { echo "package_dev_tarball: $*" >&2; exit 1; }
[[ $# -le 1 ]] || die "usage: $0 [output.tar.gz]"
[[ $(uname -sm) == 'Linux x86_64' ]] || die 'requires Linux x86_64'
out=$(realpath -m "${1:-myaku-linux-x64-dev.tar.gz}")
[[ ! -e $out ]] || die "output already exists: $out"
cd "$(dirname "$0")/../.."
root=$PWD
unset BLOOD_TOOLCHAIN_ACTIVE LD_LIBRARY_PATH LIBRARY_PATH
pin=$(tools/sdl3_pin.sh --env)
eval "$pin"
[[ $(blood --version) == 'blood 0.0.28 '* ]] || die 'expected Blood 0.0.28'
for tool in python3 patchelf readelf; do command -v "$tool" >/dev/null || die "missing $tool"; done
work=$(realpath "$(mktemp -d)")
trap 'rm -rf "$work"' EXIT
stage="$work/myaku"
mkdir "$stage"
sdl_dylib=$(tools/sdl3_pin.sh --print-dylib)
# The native test stub has an absolute SONAME. Link packages against the
# portable library and also repair any executable reused from the build cache.
export LIBRARY_PATH="${sdl_dylib%/*}"
cp "$sdl_dylib" "$stage/libSDL3.so.0"
cp LICENSE THIRD_PARTY_NOTICES.md "$stage/"
blood build --frozen --release apps/player -o "$stage/myaku-player"
blood build --frozen --dev apps/lab -o "$work/packer"

# Use the same generated creator entry and filtered workspace as shipping.
fixture="$root/tests/creator/arcade_aim2d"
ws="$work/creator-ws"
mkdir -p "$ws/project_pkg/src" "$ws/host_pkg"
python3 tools/stage_shipping_ws.py "$root" "$ws" "$fixture/package.blood" arcade_aim2d "$fixture"
python3 - "$work" <<'PY'
import hashlib, json, pathlib, shutil, sys
work = pathlib.Path(sys.argv[1])
ws = work / "creator-ws"
project = pathlib.Path("tests/creator/arcade_aim2d")
for source, dest in [(project / "src", ws / "project_pkg/src"), (pathlib.Path("apps/player"), ws / "host_pkg")]:
    for path in source.glob("*.blood"):
        if path.name == "package.blood" or path.name.endswith("_tests.blood"):
            continue
        text = path.read_text()
        if dest.name == "host_pkg" and path.name == "main.blood":
            # Only main may provide FFI. The generated adapter replaces the default entry.
            start = text.index("pub fn main()")
            text = text[:start] + text[text.index("priv fn run_player(", start):]
        (dest / path.name).write_text(text)
template = pathlib.Path("pkg/project_build/shipping.blood").read_text().split('CREATOR_MAIN: str = r#"', 1)[1].split('"#', 1)[0]
for token, value in {"DIM":"2d", "UPPER":"2D", "GAME":"arcade_aim2d.ArcadeAim2D",
                     "PRESENTER":"arcade_aim2d.ArcadePresenter2D", "PROJECT":"arcade_aim2d"}.items():
    template = template.replace(f"@{token}@", value)
(ws / "host_pkg/shipping_main.blood").write_text(template)

# Feed the existing Blood packer a single backend at its canonical index
# path. Map the independent shipping allowlist onto the Vulkan extension.
allowed = pathlib.Path("tests/isolation/generic.assets.allow").read_text().splitlines()
generic = [p for p in allowed if not p.startswith("shaders/")]
shaders = [p.removesuffix(".metal") + ".spv" for p in allowed if p.endswith(".metal")]
if len(set(shaders)) != 81:
    sys.exit("expected exactly 81 shipping shaders")
creator = (project / "assets.allow").read_text().splitlines()
for name, source, files in [("sandbox", pathlib.Path("."), generic), ("creator", project, creator)]:
    base = work / name
    for rel in files + shaders:
        path = pathlib.Path(rel)
        if path.is_absolute() or ".." in path.parts:
            sys.exit(f"unsafe asset {rel}")
        target = base / path
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path if rel in shaders else source / path, target)
    index = "shaders/cooked/manifest.json"
    shutil.copyfile("shaders/cooked/spirv_manifest.json", base / index)
    (work / (name + ".paths")).write_text("\n".join(files + shaders + [index]) + "\n")

# Bind the fixture's required files to its archive using the v1 receipts.
path = work / "creator/assets.manifest.json"
graph = json.loads(path.read_text())
if sorted(row["path"] for row in graph["entries"]) != [p for p in creator if p != path.name]:
    sys.exit("creator inventory differs from assets.allow")
graph["receipts"] = []
for row in graph["entries"]:
    rel = row["path"]
    data = (path.parent / rel).read_bytes()
    h = 0xcbf29ce484222325
    for b in rel.encode():
        h = ((h ^ b) * 0x100000001b3) & 0xffffffffffffffff
    graph["receipts"].append(dict(path=rel, asset_id=h or 1, bytes=len(data), sha256=hashlib.sha256(data).hexdigest()))
path.write_text(json.dumps(graph))
PY
(cd "$ws" && blood build --frozen --release host_pkg -o "$stage/creator-player")
for name in sandbox creator; do
    pak="$stage/assets.mpak"
    if [[ $name == creator ]]; then pak="$stage/creator.mpak"; fi
    mapfile -t paths < "$work/$name.paths"
    (cd "$work/$name" && "$work/packer" asset pack "$pak" "${paths[@]}")
    "$work/packer" asset verify "$pak"
done
unset LD_LIBRARY_PATH LIBRARY_PATH
[[ -z $(patchelf --print-rpath "$stage/libSDL3.so.0") ]] || die "unexpected search path in pinned SDL"
for exe in "$stage/myaku-player" "$stage/creator-player"; do
    patchelf --replace-needed "$sdl_dylib" libSDL3.so.0 "$exe"
    patchelf --set-rpath "\$ORIGIN" "$exe"
    [[ $(patchelf --print-rpath "$exe") == "\$ORIGIN" ]] || die "unexpected search path"
    readelf -d "$exe" | awk '/\(NEEDED\)/ && index($0, "/") { print > "/dev/stderr"; bad = 1 } END { exit bad }' ||
        die "non-relocatable dependency in $exe"
    readelf -h "$exe" | grep -q 'Advanced Micro Devices X86-64' || die "wrong ELF architecture"
    [[ $(ldd "$exe" | awk '/libSDL3.so.0 =>/{print $3}') == "$stage/libSDL3.so.0" ]] || die "wrong SDL resolution"
    [[ $("$exe" --backend-version) == 3004022 ]] || die "wrong SDL version"
done
"$stage/myaku-player" --strict-pak --verify-assets
"$stage/creator-player" --strict-pak --pak "$stage/creator.mpak" --headless --scenario proof --json
(cd "$stage" && sha256sum ./* > "$work/SHA256SUMS")
mv "$work/SHA256SUMS" "$stage/"
tar -C "$work" -czf "$out" myaku
echo "[Structural] Linux x64 dev tarball $out"
