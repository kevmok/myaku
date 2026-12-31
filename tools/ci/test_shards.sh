#!/usr/bin/env bash
# Shared test shard selector and validator for ci.yml and release.yml.
set -euo pipefail
export LC_ALL=C

root=$(cd "$(dirname "$0")/../.." && pwd -P)
manifest="$root/tools/ci/test_shards.json"

usage() {
  echo "usage: tools/ci/test_shards.sh (--verify | --shard N | --run-shard N)" >&2
  exit 2
}

[[ $# -ge 1 ]] || usage

case "$1" in
  --verify)
    [[ $# -eq 1 ]] || usage
    python3 - "$root" "$manifest" <<'PY'
import json, pathlib, sys

root = pathlib.Path(sys.argv[1])
data = json.loads(pathlib.Path(sys.argv[2]).read_text())
if data.get("schema_version") != 1:
    sys.exit("test_shards: expected schema_version == 1")
shards = data.get("shards")
if not isinstance(shards, list) or len(shards) != 4:
    sys.exit(f"test_shards: expected 4 shards, got {len(shards) if isinstance(shards, list) else type(shards)}")

seen = {}
ids = []
for shard in shards:
    sid = shard.get("id")
    targets = shard.get("targets")
    if not isinstance(sid, int) or not isinstance(targets, list) or not targets:
        sys.exit(f"test_shards: invalid shard entry {shard!r}")
    ids.append(sid)
    for target in targets:
        if target in seen:
            sys.exit(f"test_shards: duplicate target '{target}' in shards {seen[target]} and {sid}")
        seen[target] = sid
        p = root / target
        if not p.exists():
            sys.exit(f"test_shards: missing target path '{target}' (shard {sid})")

if sorted(ids) != [0, 1, 2, 3]:
    sys.exit(f"test_shards: expected shard ids [0, 1, 2, 3], got {ids}")

for forbidden in ("pkg/audio", "apps/lab/net_host_join_tests.blood"):
    if forbidden in seen:
        sys.exit(f"test_shards: '{forbidden}' must remain isolated with BLOOD_JOBS=1")

print(f"[ok] {len(shards)} shards, {len(seen)} unique existing targets verified")
PY
    ;;
  --shard)
    [[ $# -eq 2 && "$2" =~ ^[0-3]$ ]] || usage
    python3 - "$manifest" "$2" <<'PY'
import json, pathlib, sys
data = json.loads(pathlib.Path(sys.argv[1]).read_text())
sid = int(sys.argv[2])
for shard in data["shards"]:
    if shard["id"] == sid:
        for t in shard["targets"]:
            print(t)
        sys.exit(0)
sys.exit(f"test_shards: unknown shard id {sid}")
PY
    ;;
  --run-shard)
    [[ $# -eq 2 && "$2" =~ ^[0-3]$ ]] || usage
    targets=()
    while IFS= read -r target; do
      [[ -n "$target" ]] && targets+=("$target")
    done < <("$0" --shard "$2")
    [[ ${#targets[@]} -gt 0 ]] || { echo "test_shards: empty shard $2" >&2; exit 1; }
    echo "Running shard $2 (${#targets[@]} targets): ${targets[*]}"
    exec blood test --frozen --release --engine native --skip-tag fuzz "${targets[@]}"
    ;;
  *)
    usage
    ;;
esac
