#!/usr/bin/env bash
set -euo pipefail
die() { echo "build_universal: $*" >&2; exit 1; }
source "$(dirname "$0")/../sdl3_macos.sh"
macos_init "$@"
[[ $(uname -m) == arm64 && $(blood --version) == "blood 0.0.30 "* ]] || die "requires arm64 Blood 0.0.30"
[[ ! -e $out/universal ]] || die "use a fresh --out directory"

# Authenticate a private copy before mounting, including on cache hits.
archive=SDL3-3.4.22.dmg
cache=${MYAKU_SDL3_CACHE:-$HOME/.cache/myaku/sdl3-3.4.22}
[[ -f $cache/$archive ]] || "$root/tools/sdl3_pin.sh" --fetch
cp "$cache/$archive" "$scratch/$archive"
check_sha() {
    [[ $(shasum -a 256 "$1" | cut -d' ' -f1) == "$2" ]] || die "SHA-256 mismatch for $1"
    echo "[Structural] ${1##*/} SHA-256 $2"
}
check_sha "$scratch/$archive" 9f5e89a9280b25ed82fc74f647d56fc75e5aac10da3e79851db43c9725365231
macos_mount "$scratch/$archive"
stage="$scratch/universal"
mkdir -p "$stage/MacOS" "$stage/Frameworks"
framework="$stage/Frameworks/SDL3.framework"
ditto --noextattr --noqtn "$scratch/mount/SDL3.xcframework/macos-arm64_x86_64/SDL3.framework" "$framework"
hdiutil detach "$scratch/mount" -quiet
mounted=false
check_sha "$framework/Versions/A/SDL3" e044f364e4ad7b607fdbf8c020fbdc086ad5208e195f34b9c0c5cf6cc2795385
verify_universal "$framework/Versions/A/SDL3" framework

# The cooker runs on the build host. Stage its data before installing the
# cross-compiler wrapper which resolves SDL against the app framework.
(
    eval "$(tools/sdl3_pin.sh --env)"
    tools/package_dist.sh --stage-web "$stage/share/myaku"
)

# Only replace the platform manifest's -lSDL3. Do not edit the workspace
# or put an absolute library path in the loader's search list.
export BLOOD_DIRECT_LD=0 BLOOD_CC="$scratch/clang" BLOOD_CPU=generic MACOSX_DEPLOYMENT_TARGET=15.0
cat > "$BLOOD_CC" <<'WRAPPER'
#!/bin/bash
set -eu
args=()
for arg in "$@"; do
    if [[ $arg == -lSDL3 ]]; then
        args+=("-F$(dirname "$0")/universal/Frameworks" -framework SDL3 -Wl,-rpath,@executable_path/../Frameworks)
    else
        args+=("$arg")
    fi
done
exec /usr/bin/clang "${args[@]}"
WRAPPER
chmod +x "$BLOOD_CC"

build_pair() {
    local entry=$1 binary=$2 kind=$3
    echo "Building $entry (arm64 + x86_64)"
    blood build --frozen --release "$entry" -o "$scratch/arm64"
    blood build --frozen --release --target x86_64-apple-darwin "$entry" -o "$scratch/x86_64"
    lipo -create "$scratch/arm64" "$scratch/x86_64" -output "$binary"
    codesign --force --sign - "$binary"
    verify_universal "$binary" "$kind"
}
build_pair apps/player "$stage/MacOS/myaku-player" app
build_pair apps/lab "$stage/MacOS/myaku" app
build_pair apps/studio "$stage/MacOS/myaku-studio" app
build_pair tools/replay_matrix "$stage/replay_matrix" matrix
mv "$stage" "$out/universal"
echo "[Structural] Universal executables load @rpath/SDL3.framework/Versions/A/SDL3 via @executable_path/../Frameworks"
