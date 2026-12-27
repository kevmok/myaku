#!/usr/bin/env bash
# Cooks every GLB of the Cyberpunk Neon 3D asset pack into assets/showcase/cyberpunk/.
# Needs Baku (`ba`) on PATH. Uses its own session, so it can run beside other Baku workers.
#
#   recipes/baku/cook_cyberpunk.sh                  cook the whole pack
#   recipes/baku/cook_cyberpunk.sh vending crate    cook only the named assets
set -euo pipefail

SESSION="myaku-s10-cyberpunk"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT="$ROOT/assets/showcase/cyberpunk"
MAX_BYTES=350000
ASSETS=(
  storefront_a storefront_b
  neon_myaku neon_sign_cyan neon_sign_amber
  pavement vending lamp_post cable_arch
  bollard steam_vent crate
  skyline_tower
)
if (($#)); then ASSETS=("$@"); fi

cd "$ROOT"
mkdir -p "$OUT"
trap 'ba --session "$SESSION" session.shutdown >/dev/null 2>&1 || true' EXIT

for name in "${ASSETS[@]}"; do
  glb="$OUT/cyber_$name.glb"
  if ! log="$(ba --session "$SESSION" script "recipes/baku/cyberpunk_$name.js" --root "$ROOT" 2>&1)"; then
    printf '%s\n' "$log" >&2
    exit 1
  fi
  bytes="$(wc -c <"$glb" | tr -d ' ')"
  if ((bytes >= MAX_BYTES)); then
    echo "cyber_$name.glb is $bytes bytes; the budget is under $MAX_BYTES" >&2
    exit 1
  fi
  printf 'cooked %-28s %7d bytes\n' "cyber_$name.glb" "$bytes"
done
