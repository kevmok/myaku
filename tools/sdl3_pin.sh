#!/usr/bin/env bash
# Checkout: eval "$(tools/sdl3_pin.sh --env)" before running Blood.
set -euo pipefail
export LC_ALL=C
die() { echo "sdl3_pin: $*" >&2; exit 1; }

version=3.4.22
os=$(uname -s)
case "$os" in
    Darwin) ext=dmg; digest=9f5e89a9280b25ed82fc74f647d56fc75e5aac10da3e79851db43c9725365231 ;;
    Linux) ext=tar.gz; digest=60311d7eb782ba4db8dcf29c01c25e04071973a464a31dd96016dcdbe3ec9427 ;;
    *) die "unsupported host: $os" ;;
esac
[[ ${SDL3_VERSION:-$version} == "$version" && ${SDL3_SHA256:-$digest} == "$digest" ]] ||
    die "workflow pin differs from SDL $version ($os)"
archive="SDL3-$version.$ext"
root=$(cd "$(dirname "$0")/.." && pwd -P)
cache=${MYAKU_SDL3_CACHE:-$HOME/.cache/myaku/sdl3-$version}
cache=$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$cache")
case "$cache/" in
    "$root/"*|/opt/homebrew/*|/usr/local/*|/Library/Frameworks/*|*:*|*$'\n'*) die "invalid cache: $cache" ;;
esac
lib="$cache/lib"
link_dir="$lib"
[[ ! -L "$lib" && ! -L "$cache/$archive" ]] || die "refusing linked cache entries"
mkdir -p "$lib"
tmp=$(mktemp -d "$cache/.stage.XXXXXX")
cleanup() {
    if [[ -d "$tmp/mount" ]]; then
        hdiutil detach "$tmp/mount" -quiet || return
    fi
    rm -rf "$tmp"
}
trap cleanup EXIT

verify_archive() {
    if [[ $os == Darwin ]]; then
        echo "$digest  $archive" | shasum -a 256 -c - >&2
    else
        echo "$digest  $archive" | sha256sum -c - >&2
    fi
}
if [[ ! -f "$cache/$archive" ]]; then
    echo "Downloading official $archive to $cache" >&2
    curl -fsSL --retry 3 "https://github.com/libsdl-org/SDL/releases/download/release-$version/$archive" -o "$tmp/$archive"
    (cd "$tmp" && verify_archive)
    mv "$tmp/$archive" "$cache/$archive"
else
    (cd "$cache" && verify_archive)
fi

if [[ $os == Darwin ]]; then
    source "$root/tools/sdl3_macos.sh"
    # Keep the original slice for cheap, authenticated cache hits. Never
    # trust a locally signed library just because its signature is valid.
    original="$cache/SDL3"
    [[ ! -L "$original" ]] || die "refusing linked framework binary"
    if [[ ! -f "$original" ]]; then
        mkdir "$tmp/mount"
        hdiutil attach "$cache/$archive" -nobrowse -readonly -mountpoint "$tmp/mount" -quiet
        cp "$tmp/mount/SDL3.xcframework/macos-arm64_x86_64/SDL3.framework/Versions/A/SDL3" "$tmp/SDL3"
        mv "$tmp/SDL3" "$original"
    fi
    (cd "$cache" && echo "e044f364e4ad7b607fdbf8c020fbdc086ad5208e195f34b9c0c5cf6cc2795385  SDL3" | shasum -a 256 -c - >&2)
    cp "$original" "$tmp/$sdl"
    chmod u+w "$tmp/$sdl"
    codesign --remove-signature "$tmp/$sdl"
    install_name_tool -id "$link" "$tmp/$sdl"
    codesign --sign - "$tmp/$sdl"
    dylib="$lib/$sdl"
    [[ ! -L "$dylib" ]] || die "refusing linked dylib"
    if ! cmp -s "$tmp/$sdl" "$dylib"; then mv -f "$tmp/$sdl" "$dylib"; fi
    ln -sfn "$sdl" "$lib/libSDL3.dylib"
    lipo "$dylib" -verify_arch arm64 x86_64
    verify_macos_image "$dylib"
    # Blood clears loader variables for some native test cohorts. Give the
    # linker an absolute ID for the verified image, without embedding a cache
    # path in the portable dylib itself.
    link_dir=$(sdl_link_dir "$dylib")
    [[ ! -L "$link_dir" && ! -L "$link_dir/libSDL3.dylib" ]] || die "refusing linked cache entries"
    mkdir -p "$link_dir"
    cp "$dylib" "$tmp/libSDL3.dylib"
    codesign --remove-signature "$tmp/libSDL3.dylib"
    install_name_tool -id "$dylib" "$tmp/libSDL3.dylib"
    codesign --sign - "$tmp/libSDL3.dylib"
    codesign --verify --strict "$tmp/libSDL3.dylib"
    if ! cmp -s "$tmp/libSDL3.dylib" "$link_dir/libSDL3.dylib"; then
        mv -f "$tmp/libSDL3.dylib" "$link_dir/libSDL3.dylib"
    fi
    loader=DYLD_LIBRARY_PATH
else
    dylib="$lib/libSDL3.so.0"
    if [[ ! -f "$dylib" || ! -f "$cache/.built-$digest" ]]; then
        tar -xzf "$cache/$archive" -C "$tmp"
        cmake -S "$tmp/SDL3-$version" -B "$tmp/build" -G Ninja \
            -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$cache" -DCMAKE_INSTALL_LIBDIR=lib \
            -DSDL_TEST_LIBRARY=OFF -DSDL_EXAMPLES=OFF >&2
        cmake --build "$tmp/build" >&2
        cmake --install "$tmp/build" >&2
        touch "$cache/.built-$digest"
    fi
    [[ -f "$dylib" && -f "$lib/libSDL3.so" ]] || die "missing SDL shared library"
    loader=LD_LIBRARY_PATH
fi

case "${1:-}" in
    --print-lib-dir) echo "$link_dir" ;;
    --print-dylib) echo "$dylib" ;;
    --github-env)
        printf 'MYAKU_SDL3_CACHE=%s\nLIBRARY_PATH=%s\n%s=%s\n' "$cache" "$link_dir" "$loader" "$lib"
        ;;
    --env)
        printf 'export MYAKU_SDL3_CACHE=%q\nexport LIBRARY_PATH=%q\nexport %s=%q\n' "$cache" "$link_dir" "$loader" "$lib"
        ;;
    '') echo "[Structural] SDL $version SHA-256 $digest, $dylib" ;;
    *) die "usage: $0 [--print-lib-dir|--print-dylib|--env|--github-env]" ;;
esac
