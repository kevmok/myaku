#!/usr/bin/env bash
# Run frozen v0.3.10 compatibility reference corpus (Gate V) across all 7 kits in parallel.
# Pre-builds tools/compat and apps/lab once to prevent parallel DB contention.
set -euo pipefail
export LC_ALL=C

root=$(cd "$(dirname "$0")/../.." && pwd -P)
ref_dir="${1:-tests/compat/v0310}"
max_jobs="${GATE_V_JOBS:-2}"

if [[ ! "$max_jobs" =~ ^[1-9][0-9]*$ ]]; then
  echo "run_gate_v: GATE_V_JOBS must be a positive integer, got '$max_jobs'" >&2
  exit 2
fi

cd "$root"
manifest="$ref_dir/manifest.json"
[[ -f "$manifest" ]] || { echo "run_gate_v: missing $manifest" >&2; exit 1; }

kits=()
while IFS= read -r slug; do
  [[ -n "$slug" ]] && kits+=("$slug")
done < <(python3 - "$manifest" <<'PY'
import json, sys
m = json.load(open(sys.argv[1]))
kits = m.get("kits", [])
if len(kits) != 7 or len(set(kits)) != 7:
    sys.exit(f"run_gate_v: expected 7 unique kits in manifest, got {kits}")
for slug in kits:
    print(slug)
PY
)

tmp="$(mktemp -d "${TMPDIR:-/tmp}/myaku-gate-v.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

compat_bin="$tmp/compat_tool"
lab_bin="$tmp/myaku-lab"

echo "[Gate V] Building tools/compat and apps/lab once..."
blood build --frozen tools/compat -o "$compat_bin"
blood build --frozen apps/lab -o "$lab_bin"

echo "[Gate V] Verifying ${#kits[@]} kits with GATE_V_JOBS=${max_jobs}: ${kits[*]}"

pids=()
slugs=()
failed=0

wait_one() {
  local pid="$1"
  local slug="$2"
  local rc=0
  wait "$pid" || rc=$?
  echo "=== Gate V kit: ${slug} (exit=${rc}) ==="
  cat "$tmp/${slug}.log"
  if [[ "$rc" -ne 0 ]]; then
    failed=1
  fi
}

for slug in "${kits[@]}"; do
  while [[ ${#pids[@]} -ge "$max_jobs" ]]; do
    wait_one "${pids[0]}" "${slugs[0]}"
    if [[ ${#pids[@]} -gt 1 ]]; then
      pids=("${pids[@]:1}")
      slugs=("${slugs[@]:1}")
    else
      pids=()
      slugs=()
    fi
  done
  "$compat_bin" --reference "$ref_dir" --kit "$slug" --lab-bin "$lab_bin" > "$tmp/${slug}.log" 2>&1 &
  pids+=("$!")
  slugs+=("$slug")
done

if [[ ${#pids[@]} -gt 0 ]]; then
  for i in "${!pids[@]}"; do
    wait_one "${pids[$i]}" "${slugs[$i]}"
  done
fi

if [[ "$failed" -ne 0 ]]; then
  echo "[Gate V] FAIL: one or more kits failed" >&2
  exit 1
fi
echo "[Gate V] PASS: all ${#kits[@]} kits verified"
