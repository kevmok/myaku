#!/usr/bin/env bash
# Requires Blood, jq and shasum. A normal cook verifies the checked-in hashes
# before publishing. Use --update-manifest after an intentional recipe change.
set -euo pipefail
export PATH="$HOME/.blood/bin:/opt/homebrew/bin:$HOME/.local/bin:$PATH"

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
BIN="$ROOT/.myaku/bin"
OUT=assets/showcase/bloodshot
MANIFEST=recipes/bloodshot/showcase_manifest.json
if [[ $# -gt 1 || ( $# -eq 1 && $1 != --update-manifest ) ]]; then
  echo "usage: $0 [--update-manifest]" >&2
  exit 2
fi
mkdir -p "$BIN"
(cd recipes/bloodshot && blood build -o "$BIN/bloodshot_recipes")
(cd tools/cook_bloodshot_glb && blood build -o "$BIN/cook_bloodshot_glb")
stage="$(mktemp -d "$ROOT/.myaku/showcase.XXXXXXXX")"
trap 'rm -rf "$stage"' EXIT
cd "$stage"
mkdir -p "$OUT"

record() {
  local file=$1 limit=$2 tris=$3 recipe=$4 bytes digest
  shift 4
  bytes=$(wc -c < "$file")
  digest=$(shasum -a 256 "$file")
  if (( bytes <= 0 || bytes >= limit || tris > 2500 )); then
    echo "Invalid asset or budget exceeded: $file ($bytes bytes, $tris triangles)" >&2
    exit 1
  fi
  jq -cn --arg recipe "$recipe" --arg output "$file" --arg sha "${digest%% *}" \
    --argjson bytes "$bytes" --argjson limit "$limit" --argjson tris "$tris" \
    '{recipe:$recipe, args:$ARGS.positional, output:$output, sha256:$sha, bytes:$bytes, max_bytes:$limit}
     + (if $tris > 0 then {post_cook_args:[], triangles:$tris, max_triangles:2500} else {} end)' \
    --args -- "$@" >> entries.jsonl
}

sky() {
  local file="$OUT/sky_$1.hdr"
  set -- sky_dome --set "mood=$1" --set "seed=$2" --set width=512 --set height=256 --set "out=$file"
  "$BIN/bloodshot_recipes" "$@"
  record "$file" 500000 0 "$@"
}

tile() {
  local prefix="$OUT/tile_$2" channel
  set -- pbr_tiles --set "kind=$1" --set "seed=$3" --set size=256 --set "out_prefix=$prefix"
  "$BIN/bloodshot_recipes" "$@"
  for channel in albedo normal orm; do
    record "${prefix}_$channel.png" 262144 0 "$@"
  done
}

rock() {
  local file="$OUT/$1.glb" report tris
  set -- rock_sdf --set "seed=$4" --set "form=$2" --set "finish=$3" --set "wear=$5" --set "color=$6" --set "out=$file"
  "$BIN/bloodshot_recipes" "$@"
  report=$("$ROOT/tools/cook_bloodshot_glb.sh" --in "$file" --out "$file")
  echo "$report"
  if [[ $report != *" added_tangents=1 "* || $report != *" baked_ao_maps=1 "* || ! $report =~ tris=([1-9][0-9]*) ]]; then
    echo "Missing MikkTSpace tangents, cavity AO or triangles in $file" >&2
    exit 1
  fi
  tris=${BASH_REMATCH[1]}
  record "$file" 300000 "$tris" "$@"
}

sky cyberpunk_night 108
sky dungeon_crypt 109
sky cozy_afternoon 108
sky stylized_shrine 112
sky studio_softbox 113

tile wet_asphalt wet_asphalt 217
tile dungeon_stone dungeon_stone 211
tile cobblestone cozy_cobble 214
tile garden_grass cozy_grass 213
tile garden_soil cozy_soil 214
tile oasis_sand oasis_sand 215

rock arch_redrock arch sandstone 1018 0.42 0.78,0.36,0.21
rock dungeon_rubble rubble slate 1002 0.55 0.26,0.29,0.34
rock dungeon_boulder boulder basalt 1003 0.54 0.15,0.18,0.22
rock cozy_island_rock boulder limestone 1004 0.36 0.78,0.69,0.54
rock shrine_crag spire summit 1005 0.39 0.55,0.65,0.76

jq --slurpfile assets entries.jsonl \
  '{schema_version:1, upstream_reference, cook_command:"recipes/bloodshot/cook_showcase.sh",
    post_cooker:"tools/cook_bloodshot_glb.sh", assets:$assets}' \
  "$ROOT/recipes/bloodshot/manifest.json" > manifest.json
if [[ ${1:-} == --update-manifest ]]; then
  cp manifest.json "$ROOT/$MANIFEST"
elif ! diff -u "$ROOT/$MANIFEST" manifest.json; then
  echo "Showcase manifest drift. Check recipes before updating the manifest." >&2
  exit 1
fi
mkdir -p "$ROOT/$OUT"
chmod 644 "$OUT"/*
cp "$OUT"/* "$ROOT/$OUT/"
echo "Verified and cooked $(jq '.assets | length' manifest.json) showcase assets in $OUT"
