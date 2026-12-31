#!/usr/bin/env bash
# First-time setup: tools/sdl3_pin.sh --fetch
# Checkout shell:   eval "$(tools/sdl3_pin.sh --env)"
set -euo pipefail
export LC_ALL=C
die() { echo "sdl3_pin: $*" >&2; exit 1; }
usage() { die "usage: $0 [--fetch] [--print-lib-dir|--print-dylib|--env|--github-env]"; }

fetch=false
mode=""
while (($#)); do
    case "$1" in
        --fetch) fetch=true ;;
        --print-lib-dir|--print-dylib|--env|--github-env)
            [[ -z "$mode" ]] || usage
            mode=$1 ;;
        *) usage ;;
    esac
    shift
done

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
if [[ ! -f "$cache/$archive" && "$fetch" != true ]]; then
    die "missing cached SDL3 $version archive at $cache/$archive; run 'tools/sdl3_pin.sh --fetch' to download and verify it"
fi
mkdir -p "$lib"
tmp=$(mktemp -d "$cache/.stage.XXXXXX")
mounted=false
cleanup() {
    if [[ "$mounted" == true ]]; then
        hdiutil detach "$tmp/mount" -quiet || true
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
    (cd "$tmp" && verify_archive) || die "downloaded archive SHA-256 mismatch for $archive"
    mv "$tmp/$archive" "$cache/$archive"
else
    (cd "$cache" && verify_archive) ||
        die "SHA-256 mismatch for $cache/$archive; remove it and rerun 'tools/sdl3_pin.sh --fetch'"
fi

if [[ $os == Darwin ]]; then
    source "$root/tools/sdl3_macos.sh"
    # Keep the original slice versioned for cheap, authenticated cache hits.
    # Never trust a locally signed library just because its signature is valid.
    slice_name="SDL3-$version"
    original="$cache/$slice_name"
    [[ ! -L "$original" ]] || die "refusing linked framework binary"
    if [[ ! -f "$original" ]]; then
        cp "$cache/$archive" "$tmp/$archive"
        (cd "$tmp" && verify_archive) ||
            die "SHA-256 mismatch for $cache/$archive; remove it and rerun 'tools/sdl3_pin.sh --fetch'"
        mkdir "$tmp/mount"
        hdiutil attach "$tmp/$archive" -nobrowse -readonly -mountpoint "$tmp/mount" -quiet
        mounted=true
        cp "$tmp/mount/SDL3.xcframework/macos-arm64_x86_64/SDL3.framework/Versions/A/SDL3" "$tmp/$slice_name"
        hdiutil detach "$tmp/mount" -quiet
        mounted=false
        (cd "$tmp" && echo "e044f364e4ad7b607fdbf8c020fbdc086ad5208e195f34b9c0c5cf6cc2795385  $slice_name" | shasum -a 256 -c - >&2) ||
            die "extracted framework binary SHA-256 mismatch from $cache/$archive"
        mv "$tmp/$slice_name" "$original"
    fi
    cp "$original" "$tmp/$sdl"
    (cd "$tmp" && echo "e044f364e4ad7b607fdbf8c020fbdc086ad5208e195f34b9c0c5cf6cc2795385  $sdl" | shasum -a 256 -c - >&2) ||
        die "SHA-256 mismatch for $original; remove it and rerun 'tools/sdl3_pin.sh'"
    chmod u+w "$tmp/$sdl"
    install_name_tool -id "$link" "$tmp/$sdl"
    codesign --force --sign - "$tmp/$sdl"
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
    install_name_tool -id "$dylib" "$tmp/libSDL3.dylib"
    codesign --force --sign - "$tmp/libSDL3.dylib"
    codesign --verify --strict "$tmp/libSDL3.dylib"
    if ! cmp -s "$tmp/libSDL3.dylib" "$link_dir/libSDL3.dylib"; then
        mv -f "$tmp/libSDL3.dylib" "$link_dir/libSDL3.dylib"
    fi
    loader=DYLD_LIBRARY_PATH
else
    dylib="$lib/libSDL3.so.0"
    link_dir="$cache/link"
    link_so="$link_dir/libSDL3.so"
    stamp="$cache/.built-$digest"
    [[ ! -L "$dylib" && ! -L "$stamp" && ! -L "$link_dir" && ! -L "$link_so" ]] ||
        die "refusing linked Linux SDL cache entry ($dylib, $stamp, or $link_so); remove it and rerun 'tools/sdl3_pin.sh'"
    verify_linux_soname() {
        local file=$1 expected=${2:-libSDL3.so.0}
        command -v readelf >/dev/null 2>&1 || die "missing readelf to verify Linux SDL3 SONAME"
        readelf -d "$file" | awk -v want="[$expected]" '/\(SONAME\)/ && index($0, want) > 0 { found = 1 } END { exit !found }' ||
            die "unexpected SONAME in $file (expected [$expected])"
    }
    linux_cache_ok() {
        [[ ! -L "$dylib" && -f "$dylib" && ! -L "$stamp" && -f "$stamp" ]] || return 1
        [[ ! -L "$link_so" && -f "$link_so" ]] || return 1
        [[ -L "$lib/libSDL3.so" && "$(readlink "$lib/libSDL3.so")" == "libSDL3.so.0" ]] || return 1
        (cd "$cache" && sha256sum -c "$stamp" >/dev/null 2>&1) || return 1
        (verify_linux_soname "$dylib" "libSDL3.so.0") >/dev/null 2>&1 || return 1
        (verify_linux_soname "$link_so" "$dylib") >/dev/null 2>&1 || return 1
    }
    if ! linux_cache_ok; then
        cp "$cache/$archive" "$tmp/$archive"
        (cd "$tmp" && verify_archive) ||
            die "SHA-256 mismatch for $cache/$archive; remove it and rerun 'tools/sdl3_pin.sh --fetch'"
        tar -xzf "$tmp/$archive" -C "$tmp"
        cmake -S "$tmp/SDL3-$version" -B "$tmp/build" -G Ninja \
            -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$tmp/install" -DCMAKE_INSTALL_LIBDIR=lib \
            -DSDL_SHARED=ON -DSDL_STATIC=OFF -DSDL_TEST_LIBRARY=OFF -DSDL_EXAMPLES=OFF >&2
        cmake --build "$tmp/build" >&2
        cmake --install "$tmp/build" >&2
        built_so=$(python3 -c 'import os,sys; print(os.path.realpath(sys.argv[1]))' "$tmp/install/lib/libSDL3.so.0")
        [[ -f "$built_so" ]] || die "missing built SDL shared library at $tmp/install/lib/libSDL3.so.0"
        verify_linux_soname "$built_so" "libSDL3.so.0"
        cp "$built_so" "$tmp/libSDL3.so.0"
        # Blood clears LD_LIBRARY_PATH for some native test cohorts. Give the
        # linker a separate stub whose DT_SONAME points directly at the verified
        # libSDL3.so.0 path while keeping the portable image's SONAME intact.
        mkdir -p "$link_dir"
        if command -v patchelf >/dev/null 2>&1; then
            cp "$built_so" "$tmp/link-libSDL3.so"
            patchelf --set-soname "$dylib" "$tmp/link-libSDL3.so"
        else
            python3 - "$tmp/build" "$dylib" "$tmp/link-libSDL3.so" <<'PY'
import itertools, shlex, subprocess, sys

def link_argv(command, soname, output):
    # Ninja wraps CMake's link step in ": && ... && :". Never run a shell.
    lexer = shlex.shlex(command, posix=True, punctuation_chars="&")
    lexer.whitespace_split = True
    lexer.commenters = ""
    for separator, tokens in itertools.groupby(lexer, lambda token: token == "&&"):
        argv = list(tokens)
        if separator or argv[0] == ":" or "-shared" not in argv or "-o" not in argv[:-1]:
            continue
        argv[argv.index("-o") + 1] = output
        for i, token in enumerate(argv):
            if token == "-Wl,-soname,libSDL3.so.0":
                argv[i] = "-Wl,-soname," + soname
                return argv
            if token == "-soname" and argv[i + 1:i + 2] == ["libSDL3.so.0"]:
                argv[i + 1] = soname
                return argv
    raise SystemExit("cannot find SDL3 shared linker invocation with -o and libSDL3.so.0 SONAME in Ninja command")

cwd, soname, output = sys.argv[1:]
commands = subprocess.check_output(["ninja", "-t", "commands", "libSDL3.so.0"], cwd=cwd, text=True)
command = next((line for line in reversed(commands.splitlines()) if "-shared" in line), "")
subprocess.run(link_argv(command, soname, output), cwd=cwd, check=True)
PY
        fi
        verify_linux_soname "$tmp/link-libSDL3.so" "$dylib"
        [[ ! -L "$dylib" && ! -L "$stamp" && ! -L "$link_so" ]] || die "refusing linked Linux SDL cache entries"
        mv -f "$tmp/libSDL3.so.0" "$dylib"
        mv -f "$tmp/link-libSDL3.so" "$link_so"
        ln -sfn "libSDL3.so.0" "$lib/libSDL3.so"
        (cd "$cache" && sha256sum "lib/libSDL3.so.0" "link/libSDL3.so" > "$tmp/.built")
        mv -f "$tmp/.built" "$stamp"
    fi
    [[ ! -L "$dylib" && -f "$dylib" && ! -L "$link_so" && -f "$link_so" && -L "$lib/libSDL3.so" && "$(readlink "$lib/libSDL3.so")" == "libSDL3.so.0" ]] ||
        die "missing SDL shared library"
    verify_linux_soname "$dylib" "libSDL3.so.0"
    verify_linux_soname "$link_so" "$dylib"
    loader=LD_LIBRARY_PATH
fi

case "$mode" in
    --print-lib-dir) echo "$link_dir" ;;
    --print-dylib) echo "$dylib" ;;
    --github-env)
        printf 'MYAKU_SDL3_CACHE=%s\nLIBRARY_PATH=%s%s\n%s=%s%s\n' \
            "$cache" "$link_dir" "${LIBRARY_PATH:+:$LIBRARY_PATH}" \
            "$loader" "$lib" "${!loader:+:${!loader}}"
        ;;
    --env)
        printf 'export MYAKU_SDL3_CACHE=%q\nexport LIBRARY_PATH=%q"${LIBRARY_PATH:+:$LIBRARY_PATH}"\nexport %s=%q"${%s:+:$%s}"\n' \
            "$cache" "$link_dir" "$loader" "$lib" "$loader" "$loader"
        ;;
    '') echo "[Structural] SDL $version SHA-256 $digest, $dylib" ;;
esac
