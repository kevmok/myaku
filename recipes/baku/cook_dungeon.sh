#!/usr/bin/env bash
# Reproducibly cook all 12 Slice 10 Track 10-1C Dark Dungeon (Diablo III/IV style) GLBs
# via Baku into assets/showcase/dungeon/ using dedicated session `myaku-s10-dungeon`.
set -euo pipefail

export PATH="$HOME/.blood/bin:/opt/homebrew/bin:$HOME/.local/bin:$PATH"

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

SESSION="${BAKU_DUNGEON_SESSION:-myaku-s10-dungeon}"
OUT_DIR="$ROOT/assets/showcase/dungeon"
mkdir -p "$OUT_DIR"

cleanup() {
  ba --session "$SESSION" session.shutdown >/dev/null 2>&1 || true
}
trap cleanup EXIT

RECIPES=(
  "dungeon_flagstone"
  "dungeon_pillar"
  "dungeon_arch_alcove"
  "dungeon_wall_low"
  "dungeon_brazier"
  "dungeon_sconce"
  "dungeon_altar"
  "dungeon_portcullis"
  "dungeon_door"
  "dungeon_urn"
  "dungeon_crate"
  "dungeon_bones"
)

echo "Cooking ${#RECIPES[@]} dark dungeon assets via Baku session '$SESSION'..."
for name in "${RECIPES[@]}"; do
  recipe="recipes/baku/${name}.js"
  out="assets/showcase/dungeon/${name}.glb"
  echo "  -> $out"
  ba --session "$SESSION" script "$recipe" --root "$ROOT" --module_paths "$ROOT/recipes/baku" --params "{\"out\":\"$out\"}" >/dev/null
done

echo "Done cooking all ${#RECIPES[@]} dark dungeon GLBs in $OUT_DIR"
ls -lh "$OUT_DIR"/*.glb
