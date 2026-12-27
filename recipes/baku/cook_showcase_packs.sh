#!/usr/bin/env bash
# Cook the Slice 10 showcase Baku packs (offline only; never a runtime dependency):
#   assets/showcase/cozy_iso/cozy_*.glb      (recipes/baku/cozy_pack.js)
#   assets/showcase/stylized/shrine_*.glb    (recipes/baku/shrine_pack.js)
#   assets/showcase/diorama/diorama_*.glb    (recipes/baku/diorama_pack.js)
# Every asset is cooked in its own fresh scene on a dedicated Baku session, so parallel Baku
# workers never collide. Usage: recipes/baku/cook_showcase_packs.sh [asset-name ...]
set -euo pipefail
export PATH="$HOME/.blood/bin:/opt/homebrew/bin:$HOME/.local/bin:$PATH"

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SESSION="${BAKU_SESSION:-myaku-s10-packs}"
cd "$ROOT"

COZY=(cottage bridge fence garden_bed tree bush lantern_post barrel stepping_stone lilypad)
SHRINE=(torii banner brazier peak)
DIORAMA=(table block_oak block_walnut domino ramp marble_gloss orb_glass banner_pole)

mkdir -p assets/showcase/cozy_iso assets/showcase/stylized assets/showcase/diorama

cleanup() {
  ba --session "$SESSION" session.shutdown >/dev/null 2>&1 || true
}
trap cleanup EXIT

FILTER=("$@")
should_cook() {
  [ "${#FILTER[@]}" -eq 0 ] && return 0
  for w in ${FILTER[@]+"${FILTER[@]}"}; do [ "$w" = "$1" ] && return 0; done
  return 1
}

cook() {
  local recipe="$1" prefix="$2" asset="$3" out
  should_cook "${prefix}_${asset}" || return 0
  out="$(ba --session "$SESSION" script "recipes/baku/$recipe" --params "{\"asset\":\"$asset\"}" --root "$ROOT" 2>&1)" || true
  if ! printf '%s' "$out" | grep -q '"result"'; then
    echo "FAILED ${prefix}_${asset}: $out" >&2
    exit 1
  fi
  echo "cooked ${prefix}_${asset}"
}

for a in "${COZY[@]}"; do cook cozy_pack.js cozy "$a"; done
for a in "${SHRINE[@]}"; do cook shrine_pack.js shrine "$a"; done
for a in "${DIORAMA[@]}"; do cook diorama_pack.js diorama "$a"; done
