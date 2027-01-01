#!/usr/bin/env bash
# Build offline from a pinned Linux checkout. See README.md for provisioning.
set -euo pipefail
export LC_ALL=C
unset BLOOD_TOOLCHAIN_ACTIVE LD_LIBRARY_PATH LD_PRELOAD LD_AUDIT LIBRARY_PATH VERSION
umask 022
die() { echo "package_appimage: $*" >&2; exit 1; }
usage() { echo "usage: $0 [--version X.Y.Z] [--out DIR] [--appdir-only] [--verify]"; }
here=$(cd "$(dirname "$0")" && pwd -P)
root=$(cd "$here/../.." && pwd -P)
engine=$(sed -n 's/^pub const ENGINE_VERSION: str = "\([^"]*\)".*/\1/p' "$root/pkg/core/manifest.blood")
version=$engine out='' verify=false dir_only=false
while (($#)); do
    case $1 in
        --version|--out) [[ -n ${2:-} && $2 != -* ]] || { usage >&2; exit 2; } ;;
    esac
    case $1 in
        --version) version=${2#v}; shift 2 ;;
        --out) out=$2; shift 2 ;;
        --verify) verify=true; shift ;;
        --appdir-only) dir_only=true; shift ;;
        -h|--help) usage; exit ;;
        *) usage >&2; exit 2 ;;
    esac
done
[[ $version == "$engine" && $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "expected ENGINE_VERSION $engine"
[[ $(uname -sm) == 'Linux x86_64' ]] || die 'requires Linux x86_64'
for tool in blood readelf patchelf python3 sha256sum; do command -v "$tool" >/dev/null || die "missing $tool"; done
base="myaku-v$version-linux-x86_64"
out=$(realpath -m "${out:-$root/dist/$base}")
[[ ! -e $out || ( -d $out && -z $(ls -A "$out") ) ]] || die "use a fresh output directory"
work=$(realpath "$(mktemp -d)")
trap 'rm -rf "$work"' EXIT
release=$work/release
app=$release/$base.AppDir
bin=$app/usr/bin
lib=$app/usr/lib
share=$app/usr/share/myaku
mkdir -p "$bin" "$lib" "$share/notices" "$share/starter/assets/fonts"

# Both continuous artifacts are pinned by content. Never let appimagetool
# silently fetch a newer runtime. Verify the private copies we actually use.
if ! $dir_only; then
    command -v file >/dev/null || die "appimagetool requires file"
    tool=${APPIMAGETOOL:-$(command -v appimagetool || true)}
    runtime=${APPIMAGE_RUNTIME:-}
    [[ -f $tool && -f $runtime ]] || die 'set APPIMAGETOOL and APPIMAGE_RUNTIME or use --appdir-only'
    cp -- "$tool" "$work/tool"
    cp -- "$runtime" "$work/runtime"
    (cd "$work" && sha256sum -c - <<'SUMS'
e8c1169c4af66c3184d7ee110713d4be04befe671fa358e2c1591ee840553b03  tool
617aa77314d57c8b8e4fae9c3f0b35af7b30d5529cb69e98f64f92510ed98a46  runtime
SUMS
    )
    chmod +x "$work/tool"
fi
cd "$root"
export SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(git log -1 --format=%ct 2>/dev/null || echo 0)}
[[ $SOURCE_DATE_EPOCH =~ ^[0-9]+$ ]] || die 'invalid SOURCE_DATE_EPOCH'
# build_sdk probes from a private directory without workspace.blood.
# Resolve the pin there too, without changing the user's global default.
export BLOOD_TOOLCHAIN=local
if [[ $(blood --version) != 'blood 0.0.30 '* && -x $HOME/.blood/toolchains/v0.0.30/blood ]]; then
    export PATH="$HOME/.blood/toolchains/v0.0.30:$PATH"
fi
[[ $(blood --version) == 'blood 0.0.30 '* ]] || die 'expected Blood 0.0.30'
sdl=$(tools/sdl3_pin.sh --print-dylib)
cp "$sdl" "$lib/libSDL3.so.0"
ln -s libSDL3.so.0 "$lib/libSDL3.so"
# Never link against the fixture stub in cache/link. Repair cached builds
# only for this exact verified SDL path. Reject every other path in audit.
export LIBRARY_PATH=$lib LD_LIBRARY_PATH=$lib
for target in lab studio player; do
    exe=$bin/myaku-$target
    if [[ $target == lab ]]; then exe=$bin/myaku; fi
    blood build --frozen --release "apps/$target" -o "$exe"
    patchelf --replace-needed "$sdl" libSDL3.so.0 "$exe"
    patchelf --set-rpath "\$ORIGIN/../lib" "$exe"
done
blood build --frozen --release tools/build_sdk -o "$work/build_sdk"
blood build --frozen --release tools/shipping_audit -o "$work/shipping_audit"

# Keep the reviewed source and stage sets. Project the same shader names
# onto Vulkan in a private checkout view, before either SDK tool hashes it.
view=$work/view
mkdir -p "$view/shaders/cooked"
cp -R --parents tests/isolation package.lock LICENSE THIRD_PARTY_NOTICES.md "$view"
cat tests/isolation/{sources,shippable.sources}.allow | xargs cp --parents -t "$view"
sed 's/\.metal$/.spv/' tests/isolation/shaders.allow | sort > "$view/tests/isolation/shaders.allow"
xargs cp --parents -t "$view" < "$view/tests/isolation/shaders.allow"
cp shaders/cooked/spirv_manifest.json "$view/shaders/cooked/manifest.json"
"$work/build_sdk" --root "$view" --out "$share/sdk" --version "$version"
# The SDK defaults pin the Linux source archive only. Installed packaging
# also requires the exact compiled runtime. Bind it before publishing pins,
# then have both independent Blood verifiers check the final v1 digest.
python3 - "$share/sdk/sdk-manifest.json" "$lib/libSDL3.so.0" <<'PY'
import hashlib, json, sys
from pathlib import Path
manifest, sdl = map(Path, sys.argv[1:])
m = json.loads(manifest.read_bytes())
link, = [l for l in m["target_links"] if l["platform"] == "linux" and l["library"] == "SDL3"]
if m["schema_version"] != 1 or link["version"] != "3.4.22" or link["soname"] != sdl.name:
    sys.exit("unexpected Linux SDK link")
link.update(slice_name=sdl.name, slice_sha256=hashlib.sha256(sdl.read_bytes()).hexdigest())

# pkg/project_build/sdk.blood compute_sdk_digest, over build_sdk's sorted rows.
h = hashlib.sha256(b"myaku-sdk-manifest-v1\n")
def number(n, width=8):
    h.update(n.to_bytes(width, "big"))
def string(s):
    data = s.encode()
    number(len(data))
    h.update(data)
def strings(row, keys):
    for key in keys.split():
        string(row[key])

number(m["schema_version"], 4)
strings(m, "engine_version sdk_id compiler_version compiler_commit stdlib_vintage host_target")
for key in ("abi_version", "project_contract_v1", "project_contract_v2", "input_schema_v2", "host_abi_version"):
    number(m[key], 4)
strings(m, "shader_manifest_path shader_manifest_sha256 lock_file lock_sha256")
number(len(m["packages"]))
for p in m["packages"]:
    strings(p, "name rel_path")
    number(p["optional"], 1)
    number(len(p["caps"]))
    for cap in sorted(p["caps"]):
        string(cap)
    number(p["allow_ffi"], 1)
number(len(m["target_links"]))
for row in m["target_links"]:
    strings(row, "platform library version archive archive_sha256 slice_name slice_sha256 soname")
for group in ("notices", "files"):
    number(len(m[group]))
    for row in m[group]:
        string(row["path"])
        number(row["bytes"])
        string(row["sha256"])
m["sdk_digest"] = h.hexdigest()
manifest.write_text(json.dumps(m, indent=2) + "\n")
PY
"$work/build_sdk" --verify "$share/sdk"
(cd "$view" && "$work/shipping_audit" --sdk "$share/sdk")
# Studio-only overlays live alongside the SDK. Keep them out of the player pack.
mkdir "$share/studio"
cp shaders/cooked/studio_spirv_manifest.json "$share/studio/"
python3 - "$share/studio" <<'PY'
import hashlib, json, pathlib, shutil, sys
dest = pathlib.Path(sys.argv[1])
stages = json.loads((dest / "studio_spirv_manifest.json").read_bytes())["shaders"]
for stage in stages:
    src = pathlib.Path(stage["cooked"])
    if src.parent != pathlib.Path("shaders/cooked") or src.suffix != ".spv" or stage["group"] != "StudioDev":
        sys.exit("unexpected Studio stage")
    if hashlib.sha256(src.read_bytes()).hexdigest() != stage["sha256"]:
        sys.exit(f"stale Studio shader {src}")
    shutil.copyfile(src, dest / src.name)
PY
tools/package_dist.sh --stage-web "$share"
cp LICENSE THIRD_PARTY_NOTICES.md "$share/notices/"
cp assets/fonts/{JetBrainsMono-Regular.ttf,OFL.txt} "$share/starter/assets/fonts/"

# Materialize the locked .Blood sources for a cold offline creator. Only
# export SDK package hashes and receipts from a fresh, offline resolution.
cache=${BLOOD_PKG_CACHE:-$HOME/.cache/blood/v1/pkgs}
mkdir "$work/cache" "$share/pkgs"
cp -R "$cache/git" "$work/cache/"
BLOOD_PKG_CACHE="$work/cache" blood pkg fetch --offline
sed -n 's/.*hash: "blake3:\([0-9a-f]\{64\}\)".*/\1/p' "$share/sdk/sdk.lock" > "$work/hashes"
[[ -s $work/hashes ]] || die 'empty SDK dependency closure'
while read -r hash; do cp -R "$work/cache/$hash" "$share/pkgs/"; done < "$work/hashes"
cp "$work/cache"/.{git,ws,tag}-* "$share/pkgs/"
compiler=$(realpath "$(command -v blood)")
cp "${compiler%/*}/LICENSE" "$share/notices/Blood-LICENSE"

cat > "$app/AppRun" <<'RUN'
#!/bin/sh
set -eu
unset LD_LIBRARY_PATH LD_PRELOAD LD_AUDIT BLOOD_DB BLOOD_PKG_CACHE
self=$(/usr/bin/readlink -f -- "$0")
usr=${self%/*}/usr
case "$usr" in *:*) echo "Unsupported search path separator in AppDir" >&2; exit 1;; esac
export MYAKU_SDL3_CACHE="$usr"
export MYAKU_HOME="$usr" MYAKU_SDK_DIR="$usr/share/myaku/sdk" LIBRARY_PATH="$usr/lib"
name=${ARGV0:-$0}
case ${name##*/} in
    myaku-studio|myaku-player) cmd=${name##*/} ;;
    *) case ${1:-} in
        --studio) cmd=myaku-studio; shift ;;
        --player) cmd=myaku-player; shift ;;
        *) cmd=myaku ;;
    esac ;;
esac
# A mounted image is read-only and Blood checks the cache owner. Publish
# only a complete seed, keeping concurrent first runs independent.
if [ "$cmd" != myaku-player ] && command -v blood >/dev/null; then
    digest=$(/usr/bin/sha256sum "$MYAKU_SDK_DIR/sdk.lock")
    export BLOOD_PKG_CACHE="$HOME/.cache/myaku/pkgs-${digest%% *}"
    if [ ! -d "$BLOOD_PKG_CACHE" ]; then
        /usr/bin/mkdir -p "$HOME/.cache/myaku"
        seed=$(/usr/bin/mktemp -d "$HOME/.cache/myaku/.seed.XXXXXXXX")
        trap '/usr/bin/rm -rf "$seed"' EXIT
        /usr/bin/cp -R "$usr/share/myaku/pkgs/." "$seed/"
        /usr/bin/mv -Tn "$seed" "$BLOOD_PKG_CACHE"
        /usr/bin/rm -rf "$seed"
        trap - EXIT
    fi
fi
exec "$usr/bin/$cmd" "$@"
RUN
chmod 755 "$app/AppRun"
cat > "$app/myaku.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Myaku
Exec=myaku --studio
Icon=myaku
Categories=Development;
Terminal=false
DESKTOP
cp assets/logo.png "$app/myaku.png"
ln -s myaku.png "$app/.DirIcon"

# Give the generic player a compiler-free sandbox using the same 81 stages
# as package_dev_tarball. The canonical index in the view is already Vulkan.
sed 's/\.metal$/.spv/' tests/isolation/generic.assets.allow > "$work/assets"
mapfile -t assets < "$work/assets"
for path in "${assets[@]}"; do
    [[ $path == shaders/* ]] || cp --parents "$path" "$view"
done
unset LIBRARY_PATH LD_LIBRARY_PATH
"$here/verify_appimage.sh" --audit-elf "$app"
[[ $("$bin/myaku-player" --backend-version) == 3004022 ]] || die 'SDL version mismatch'
(cd "$view" && "$bin/myaku" asset pack "$bin/assets.mpak" "${assets[@]}")
"$bin/myaku-player" --strict-pak --verify-assets
chmod -R a+rX "$app"
(cd "$app" && find . -type f ! -path ./SHA256SUMS.txt -print0 | sort -z | xargs -0 sha256sum) > "$work/payload"
mv "$work/payload" "$app/SHA256SUMS.txt"
find "$app" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
artifact=$app
digest_target=$base.AppDir/SHA256SUMS.txt
if ! $dir_only; then
    artifact=$release/$base.AppImage
    digest_target=$base.AppImage
    env -u VERSION ARCH=x86_64 "$work/tool" --appimage-extract-and-run --no-appstream \
        --runtime-file "$work/runtime" "$app" "$artifact"
    chmod 755 "$artifact"
    touch -d "@$SOURCE_DATE_EPOCH" "$artifact"
fi
(cd "$release" && sha256sum "$digest_target" > SHA256SUMS.txt)
if $verify; then "$here/verify_appimage.sh" "$artifact"; fi
if [[ -n ${MYAKU_GPG_KEY_ID:-} ]]; then
    (cd "$release" && gpg --batch --armor --local-user "$MYAKU_GPG_KEY_ID" --detach-sign SHA256SUMS.txt)
fi
mkdir -p "$out"
mv "$artifact" "$release"/SHA256SUMS.txt* "$out/"
echo "[Structural] packaged $out/${artifact##*/}"
