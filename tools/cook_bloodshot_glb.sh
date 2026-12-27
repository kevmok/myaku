#!/usr/bin/env bash
set -euo pipefail
export PATH="$HOME/.blood/bin:/opt/homebrew/bin:$HOME/.local/bin:$PATH"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BIN="$ROOT/.myaku/bin/cook_bloodshot_glb"
if [ ! -x "$BIN" ]; then
  mkdir -p "$ROOT/.myaku/bin"
  (cd "$ROOT/tools/cook_bloodshot_glb" && blood build -o "$BIN" >/dev/null)
fi
exec "$BIN" "$@"
