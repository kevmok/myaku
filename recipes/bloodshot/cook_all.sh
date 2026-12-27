#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.blood/bin:/opt/homebrew/bin:$HOME/.local/bin:$PATH"

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
FACTORY="$ROOT/recipes/bloodshot"
OUT="$ROOT/assets/outdoor"
COOKER="$ROOT/tools/cook_bloodshot_glb.sh"

mkdir -p "$OUT"

# Build the factory binary once so cooking 20+ assets is instant.
FACTORY_BIN="$ROOT/.myaku/bin/bloodshot_recipes"
COOKER_BIN="$ROOT/.myaku/bin/cook_bloodshot_glb"
mkdir -p "$ROOT/.myaku/bin"
(cd "$FACTORY" && blood build -o "$FACTORY_BIN")
(cd "$ROOT/tools/cook_bloodshot_glb" && blood build -o "$COOKER_BIN")

run_factory() {
  "$FACTORY_BIN" "$@"
}

cook_glb() {
  local path="$1"
  shift
  "$COOKER_BIN" --in "$path" --out "$path" "$@"
}

echo "=== Cooking Biome 1: Coastal Highland ==="
run_factory rock_sdf --set seed=101 --set form=boulder --set wear=0.35 --set color=0.45,0.44,0.41 --set out="$OUT/boulder_coastal.glb"
cook_glb "$OUT/boulder_coastal.glb"

run_factory rock_sdf --set seed=202 --set form=arch --set wear=0.42 --set color=0.42,0.43,0.42 --set out="$OUT/arch_stone.glb"
cook_glb "$OUT/arch_stone.glb"

run_factory rock_sdf --set seed=303 --set form=pebbles --set wear=0.65 --set color=0.48,0.47,0.44 --set out="$OUT/pebble_cluster.glb"
cook_glb "$OUT/pebble_cluster.glb"

run_factory tree_growth --set species=pine --set seed=404 --set snow=0.0 --set foliage_color=0.11,0.26,0.14 --set bark_color=0.25,0.18,0.12 --set out="$OUT/tree_pine.glb"
cook_glb "$OUT/tree_pine.glb" --foliage

run_factory tree_growth --set species=shrub --set seed=505 --set snow=0.0 --set foliage_color=0.17,0.34,0.16 --set bark_color=0.24,0.17,0.12 --set out="$OUT/bush_coastal.glb"
cook_glb "$OUT/bush_coastal.glb" --foliage

run_factory pbr_tiles --set kind=trail --set seed=11 --set size=256 --set out_prefix="$OUT/tile_trail"
run_factory pbr_tiles --set kind=sand --set seed=12 --set size=256 --set out_prefix="$OUT/tile_sand"
run_factory pbr_tiles --set kind=grass --set seed=13 --set size=256 --set out_prefix="$OUT/tile_grass"
run_factory pbr_tiles --set kind=rock --set seed=14 --set size=256 --set out_prefix="$OUT/tile_cliff"
run_factory pbr_tiles --set kind=ocean_normal --set seed=15 --set size=256 --set out="$OUT/ocean_ripple_normal.png"

run_factory sky_dome --set mood=twilight --set seed=21 --set width=512 --set height=256 --set out="$OUT/sky_twilight.hdr"
run_factory sky_dome --set mood=daylight --set seed=22 --set width=512 --set height=256 --set out="$OUT/sky_daylight.hdr"
run_factory sky_dome --set mood=golden_hour --set seed=23 --set width=512 --set height=256 --set out="$OUT/sky_golden_hour.hdr"

echo "=== Cooking Biome 2: Arid Red-Rock Canyon ==="
run_factory rock_sdf --set seed=606 --set form=spire --set wear=0.30 --set color=0.68,0.36,0.22 --set out="$OUT/spire_redrock.glb"
cook_glb "$OUT/spire_redrock.glb"

run_factory rock_sdf --set seed=707 --set form=boulder --set wear=0.45 --set color=0.64,0.38,0.24 --set out="$OUT/boulder_redrock.glb"
cook_glb "$OUT/boulder_redrock.glb"

run_factory tree_growth --set species=acacia --set seed=808 --set snow=0.0 --set foliage_color=0.36,0.44,0.18 --set bark_color=0.34,0.23,0.16 --set out="$OUT/tree_acacia.glb"
cook_glb "$OUT/tree_acacia.glb" --foliage

run_factory pbr_tiles --set kind=sand --set seed=31 --set size=256 --set out_prefix="$OUT/tile_dune"
run_factory pbr_tiles --set kind=sandstone --set seed=32 --set size=256 --set out_prefix="$OUT/tile_sandstone"
run_factory pbr_tiles --set kind=scrub --set seed=33 --set size=256 --set out_prefix="$OUT/tile_scrub"
run_factory pbr_tiles --set kind=basalt --set seed=34 --set size=256 --set out_prefix="$OUT/tile_basalt"

run_factory sky_dome --set mood=arid --set seed=41 --set width=512 --set height=256 --set out="$OUT/sky_arid.hdr"

echo "=== Checking size budgets ==="
chmod 644 "$OUT"/*
for f in "$OUT"/*.glb; do
  sz=$(stat -f%z "$f")
  if [ "$sz" -ge 307200 ]; then
    echo "ERROR: GLB exceeds 300 KB budget: $f ($sz bytes)" >&2
    exit 1
  fi
done
for f in "$OUT"/*.hdr; do
  sz=$(stat -f%z "$f")
  if [ "$sz" -ge 512000 ]; then
    echo "ERROR: HDR exceeds 500 KB budget: $f ($sz bytes)" >&2
    exit 1
  fi
done
echo "=== Done cooking all assets in $OUT ==="
