# shellcheck shell=bash
# Shared by sdl3_pin.sh and the two macOS packagers.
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
            codesign --remove-signature "$binary"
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
