#!/usr/bin/env bash
# Export Myaku 3D for the browser: compile apps/web3d to WebAssembly and bundle it with the
# zero-dependency WebGL2 player and a page, ready for any static host.
#   myaku_web3d.wasm        core, world, phys3 and author, no SDL3
#   myaku-web3d-player.mjs  the embeddable ES module
#   index.html              the three 3D games, or one scene with --scene
set -euo pipefail
command -v blood >/dev/null 2>&1 || export PATH="$PATH:$HOME/.blood/bin"
command -v wasm-ld >/dev/null 2>&1 || export PATH="$PATH:/opt/homebrew/opt/lld/bin"
export LC_ALL=C

usage() {
    cat <<'TEXT'
usage: tools/export_web3d.sh [--out DIR] [--scene FILE.json] [--no-verify]

  --out DIR      where to write the bundle (default dist/web3d-export)
  --scene FILE   export this Scene3D instead of the three games
  --no-verify    skip the WebAssembly smoke test
TEXT
}
die() { echo "export_web3d: $*" >&2; exit 1; }

out=""
scene=""
verify=true
while (($#)); do
    case "$1" in
        --out)
            [[ -n "${2:-}" && "$2" != -* ]] || { usage >&2; exit 2; }
            out="$2"
            shift 2 ;;
        --scene)
            [[ -n "${2:-}" && "$2" != -* ]] || { usage >&2; exit 2; }
            scene="$2"
            shift 2 ;;
        --no-verify)
            verify=false
            shift ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done

root=$(cd "$(dirname "$0")/.." && pwd -P)
if [[ -n "$scene" ]]; then
    [[ -f "$scene" ]] || die "no such scene: $scene"
    scene=$(cd "$(dirname "$scene")" && pwd -P)/$(basename "$scene")
fi
out=${out:-"$root/dist/web3d-export"}
mkdir -p "$out"
out=$(cd "$out" && pwd -P)
cd "$root"

command -v blood >/dev/null || die "blood is not installed (expected ~/.blood/bin/blood)"
command -v wasm-ld >/dev/null || die "wasm-ld is missing; run: brew install lld"
js=$(command -v bun || command -v node || true)

scratch=$(mktemp -d "${TMPDIR:-/tmp}/myaku-web3d.XXXXXX")
trap 'rm -rf "$scratch"' EXIT

blood build --frozen web3d --target wasm32-unknown-unknown --emit cdylib --release -o "$scratch/myaku_web3d.wasm"
cp apps/web3d/runtime/myaku-web3d-player.mjs "$scratch/"

config='{ "scene": null, "title": "Myaku 3D" }'
if [[ -n "$scene" ]]; then
    cp "$scene" "$scratch/scene.json"
    config='{ "scene": "scene.json", "title": "Myaku 3D Scene" }'
fi
sed "s|/\*MYAKU_CONFIG\*/.*/\*END\*/|$config|" apps/web3d/runtime/index.html > "$scratch/index.html"
grep -qF "const CONFIG = $config" "$scratch/index.html" || die "index.html lost its MYAKU_CONFIG marker"

# Test before publishing, so a bad scene or build never replaces a good bundle.
if $verify; then
    [[ -n "$js" ]] || die "the smoke test needs bun or node (or pass --no-verify)"
    "$js" apps/web3d/runtime/smoke3d.mjs "$scratch/myaku_web3d.wasm" ${scene:+"$scratch/scene.json"}
fi

rm -f "$out/scene.json"
cp "$scratch"/* "$out/"

bytes=$(wc -c < "$out/myaku_web3d.wasm" | tr -d ' ')
zipped=$(gzip -9c "$out/myaku_web3d.wasm" | wc -c | tr -d ' ')
echo "ok: exported $out"
echo "    myaku_web3d.wasm $bytes bytes ($zipped gzipped)"
echo "    serve it with: python3 -m http.server --directory '$out'"
