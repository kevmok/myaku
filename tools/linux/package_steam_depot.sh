#!/usr/bin/env bash
# Run inside the sniper SDK after tools/sdl3_pin.sh --fetch. Set
# SNIPER_SDK_DIGEST=sha256:... to record the SDK image used for the build.
# --from accepts a trusted, unpacked package_dev_tarball.sh myaku directory.
set -euo pipefail
export LC_ALL=C
unset LD_LIBRARY_PATH LD_PRELOAD LD_AUDIT LIBRARY_PATH BLOOD_TOOLCHAIN_ACTIVE
die() { echo "package_steam_depot: $*" >&2; exit 1; }
usage() { die "usage: $0 [--from MYAKU_DIR] [OUTPUT_DIR (default depot)]"; }
src=
if [[ ${1:-} == --from ]]; then
    [[ $# -ge 2 && -d $2 ]] || usage
    src=$(realpath "$2")
    shift 2
fi
[[ $# -le 1 ]] || usage
[[ $(uname -sm) == 'Linux x86_64' ]] || die "requires Linux x86_64"
out=$(realpath -m "${1:-depot}")
[[ ! -L ${1:-depot} && ! -e $out ]] || die "refusing to replace output"
tools=$(cd "$(dirname "$0")" && pwd -P)
mkdir -p "$(dirname "$out")"
work=$(mktemp -d "$(dirname "$out")/.depot.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
if [[ -z $src ]]; then
    # Rebuild a /tmp cache from its pinned archive. Reusing that SO would
    # preserve the original absolute __FILE__ paths even with new CFLAGS.
    if [[ $HOME == */tmp/* || ${MYAKU_SDL3_CACHE:-} == */tmp/* ]]; then
        seed=${MYAKU_SDL3_CACHE:-$HOME/.cache/myaku/sdl3-3.4.22}
        build=$(mktemp -d /var/tmp/myaku-build.XXXXXXXX)
        trap 'rm -rf "$build" "$work"' EXIT
        mkdir "$build/home" "$build/sdl"
        cp "$seed/SDL3-3.4.22.tar.gz" "$build/sdl/"
        env HOME="$build/home" MYAKU_SDL3_CACHE="$build/sdl" TMPDIR="$build" \
            BLOOD_PKG_CACHE="${BLOOD_PKG_CACHE:-$HOME/.cache/blood/v1/pkgs}" \
            CFLAGS="${CFLAGS:-} -ffile-prefix-map=$build=." \
            "$tools/package_dev_tarball.sh" "$work/build.tar.gz"
    else
        "$tools/package_dev_tarball.sh" "$work/build.tar.gz"
    fi
    tar -xzf "$work/build.tar.gz" -C "$work" --no-same-owner
    src="$work/myaku"
fi
stage="$work/depot"
mkdir -p "$stage/lib"
install -m 755 "$src/myaku-player" "$stage/myaku-player"
install -m 644 "$src/libSDL3.so.0" "$stage/lib/libSDL3.so.0"
install -m 644 "$src/assets.mpak" "$stage/game.mpak"
patchelf --force-rpath --set-rpath "\$ORIGIN/lib" "$stage/myaku-player"

cat > "$stage/run.sh" <<'LAUNCH'
#!/bin/sh
set -eu
unset LD_LIBRARY_PATH LD_PRELOAD LD_AUDIT LIBRARY_PATH BLOOD_TOOLCHAIN_ACTIVE
umask 077
depot=$(dirname "$(realpath -- "$0")")
case ${XDG_DATA_HOME:-} in
    /*) ;;
    *) XDG_DATA_HOME=${HOME:?HOME required}/.local/share ;;
esac
case $XDG_DATA_HOME in /*) ;; *) exit 1 ;; esac
save=$(realpath -m -- "$XDG_DATA_HOME/myaku")
case "$save/" in "$depot/"*) echo "Refusing saves inside the depot" >&2; exit 1 ;; esac
export XDG_DATA_HOME
mkdir -p -- "$save"
cd -P -- "$save"
test -w .
exec "$depot/myaku-player" --strict-pak --pak "$depot/game.mpak" "$@"
LAUNCH
chmod 755 "$stage/run.sh"
python3 - "$tools/steam_deck_1280x800.json" > "$stage/depot_manifest.json" <<'PY'
import json, os, sys
with open(sys.argv[1]) as f:
    profile = json.load(f)
print(json.dumps(dict(launch="run.sh", player="myaku-player", pak="game.mpak",
                      sdk_digest=os.getenv("SNIPER_SDK_DIGEST") or None, profile=profile), indent=2))
PY
(cd "$stage" && sha256sum myaku-player lib/libSDL3.so.0 game.mpak run.sh depot_manifest.json > SHA256SUMS.txt)
"$tools/verify_steam_deck.sh" --structural-only "$stage"
(
    export HOME="$work/home" XDG_DATA_HOME="$work/data"
    [[ $("$stage/run.sh" --backend-version) == 3004022 ]] || die 'wrong SDL version'
    "$stage/run.sh" --verify-assets
)
mv -T "$stage" "$out"
echo "[Observed] Staged $out and opened its strict asset pack. Run verify_steam_deck.sh for runtime checks."
