# shellcheck shell=bash
# Shared by sdl3_pin.sh and the macOS packagers.
sdl=libSDL3.0.dylib
link="@executable_path/$sdl"

sdl_link_dir() {
    echo "${1%/lib/*}/link"
}

verify_macos_image() {
    local file=$1
    codesign --verify --strict "$file"
    xcrun vtool -show-build "$file" | awk '
        /^[^ ]/ && /:$/ {
            if (slices > 0 && (!mac || !found)) exit 1
            slices++
            mac = 0
            found = 0
            legacy = 0
            next
        }
        $1 == "cmd" {
            legacy = ($2 == "LC_VERSION_MIN_MACOSX")
            if (legacy) mac = 1
        }
        $1 == "platform" && $2 == "MACOS" { mac = 1 }
        $1 == "minos" || (legacy && $1 == "version") {
            split($2, v, ".")
            if (v[1] > 15 || (v[1] == 15 && (v[2]+0 || v[3]+0))) exit 1
            found = 1
        }
        END { if (slices == 0 || !mac || !found) exit 1 }
    ' || die "missing or unsupported macOS deployment target (requires minos <= 15.0): $file"
    otool -arch all -L "$file" | awk -v link="$link" '
        !/^\t/ && /:$/ {
            if (slices > 0 && !found) exit 1
            slices++
            found = 0
            next
        }
        /^\t/ && /\/opt\/homebrew|\/usr\/local/ { exit 1 }
        /^\t/ && $1 == link { found = 1 }
        END { if (slices == 0 || !found) exit 1 }
    ' || die "nonportable dependency or missing $link in $file"
}

# Only rewrite the exact checked link input. Re-check the final load commands
# for both the shipped executable and its symbols twin.
bundle_sdl_and_sign() {
    local binary dir actual
    : "${root:?}" "${scratch:?}"
    for binary in "$@"; do
        dir=$(dirname "$binary")
        if ! cmp -s "$pinned_sdl" "$dir/$sdl"; then
            cp "$pinned_sdl" "$scratch/.sdl-copy"
            mv -f "$scratch/.sdl-copy" "$dir/$sdl"
        fi
        cmp "$pinned_sdl" "$dir/$sdl"
        verify_macos_image "$dir/$sdl"
        if otool -L "$binary" | grep -Fq "$pinned_sdl ("; then
            install_name_tool -change "$pinned_sdl" "$link" "$binary"
        fi
        codesign --force --sign - "$binary"
        verify_macos_image "$binary"
        otool -L "$binary" | awk '
            NR == FNR { if ($1 == "macos") allowed[$2] = 1; next }
            FNR > 1 && !($1 in allowed) { print; exit 1 }
        ' "$root/tests/isolation/libraries.allow" - || die "unexpected linked library in $binary"
        actual=$(cd "$scratch/foreign" && "$binary" --backend-version) || die "$binary failed --backend-version"
        [[ "$actual" == 3004022 ]] || die "$binary loaded backend $actual"
        echo "[Observed] ${binary##*/} foreign-CWD backend_version() == $actual"
    done
}

use_pinned_sdl() {
    unset DYLD_LIBRARY_PATH DYLD_FALLBACK_LIBRARY_PATH DYLD_FRAMEWORK_PATH DYLD_INSERT_LIBRARIES
    pinned_sdl=$("$root/tools/sdl3_pin.sh" --print-dylib)
    LIBRARY_PATH=$(sdl_link_dir "$pinned_sdl")
    export LIBRARY_PATH
    mkdir -p "$scratch/foreign"
}

# Universal app lane. Keep the existing dylib packagers independent.
macos_init() {
    export LC_ALL=C
    unset BLOOD_TOOLCHAIN_ACTIVE LIBRARY_PATH DYLD_LIBRARY_PATH DYLD_FALLBACK_LIBRARY_PATH \
        DYLD_FRAMEWORK_PATH DYLD_FALLBACK_FRAMEWORK_PATH DYLD_INSERT_LIBRARIES DYLD_ROOT_PATH
    root=$(cd "$(dirname "$0")/../.." && pwd -P)
    version=$(sed -n 's/^pub const ENGINE_VERSION: str = "\([^"]*\)".*/\1/p' "$root/pkg/core/manifest.blood")
    [[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "invalid ENGINE_VERSION"
    out=$root/dist/universal
    if [[ $# == 2 && $1 == --out && -n $2 ]]; then
        out=$2
    elif [[ $# != 0 ]]; then
        die "usage: $0 [--out DIR]"
    fi
    mkdir -p "$out"
    out=$(cd "$out" && pwd -P)
    cd "$root" || die "cannot enter checkout"
    # These outputs are consumed by the sourcing script.
    # shellcheck disable=SC2034
    app="$out/Myaku.app"
    # shellcheck disable=SC2034
    dmg="myaku-v$version-macos-universal.dmg"
    # shellcheck disable=SC2034
    programs=(myaku myaku-player myaku-studio)
    scratch=$(mktemp -d "${TMPDIR:-/tmp}/myaku-mac.XXXXXX")
    mounted=false
    trap macos_cleanup EXIT
}

macos_cleanup() {
    if $mounted; then
        hdiutil detach "$scratch/mount" -quiet || { echo "detach $scratch/mount before cleanup" >&2; exit 1; }
    fi
    rm -rf "$scratch"
}

macos_mount() {
    mkdir "$scratch/mount"
    hdiutil attach -readonly -nobrowse -mountpoint "$scratch/mount" -quiet "$1"
    mounted=true
}

verify_universal() {
    local file=$1 kind=$2 cpu floor
    local id=@rpath/SDL3.framework/Versions/A/SDL3
    [[ -f "$file" && ! -L "$file" ]] || die "missing regular file $file"
    lipo "$file" -verify_arch arm64 x86_64
    for cpu in arm64 x86_64; do
        otool -arch "$cpu" -L "$file" | awk -v id="$id" -v kind="$kind" '
            NR == 1 { next }
            $1 == id { found++; next }
            !/^	\/(System\/Library|usr\/lib)\// || /\.\.\// { print > "/dev/stderr"; exit 1 }
            END { if (found != (kind == "matrix" ? 0 : 1)) exit 1 }
        ' || die "$cpu unexpected dependencies in $file"
        floor=$(otool -arch "$cpu" -l "$file" | awk -v kind="$kind" '
            $1 == "cmd" { cmd = $2 }
            cmd == "LC_BUILD_VERSION" && $1 == "platform" && ($2 == "1" || $2 == "MACOS") { mac = 1 }
            cmd == "LC_BUILD_VERSION" && $1 == "minos" && mac { min = $2 }
            cmd == "LC_VERSION_MIN_MACOSX" && $1 == "version" { min = $2 }
            cmd == "LC_RPATH" && $1 == "path" {
                if ($2 == "@executable_path/../Frameworks") paths++
                else if (kind != "framework" || $2 != "@loader_path/Frameworks") exit 1
            }
            END {
                if (kind == "app" && paths != 1) exit 1
                if (kind != "framework" && min != "15.0") exit 1
                split(min, v, ".")
                if (!min || v[1] > 15 || (v[1] == 15 && (v[2]+0 || v[3]+0))) exit 1
                print min
            }
        ') || die "$cpu unexpected deployment target or rpath in $file"
        echo "[Structural] ${file##*/} $cpu minos=$floor portable dependencies ($kind)"
    done
}
