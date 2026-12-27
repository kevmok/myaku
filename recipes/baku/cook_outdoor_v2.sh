#!/usr/bin/env bash
# Run from any directory. Optionally supply one or more asset stems to recook.
set -euo pipefail
export PATH="$HOME/.blood/bin:/opt/homebrew/bin:$HOME/.local/bin:$PATH"
cd "$(dirname "$0")/../.."
dest=assets/showcase/outdoor_v2
mkdir -p "$dest"
session=myaku-s10-outdoor-v2
trap 'ba --session "$session" session.shutdown >/dev/null' EXIT
if (( $# == 0 )); then
  set -- pier_planks hearth_stones tree_pine_full tree_acacia_full \
    boulder_coastal_v2 boulder_redrock_v2 hoodoo_redrock_v2 butte_redrock_v2 ground_tuft_coastal ground_tuft_arid
fi
for asset in "$@"; do
  ba --session "$session" script recipes/baku/outdoor_v2_pack.js --root "$PWD" --params "{\"asset\":\"$asset\"}"
  size=$(wc -c < "$dest/$asset.glb")
  if (( size >= 350000 )); then
    echo "$asset exceeds the 350 KB budget ($size bytes)" >&2
    exit 1
  fi
done
