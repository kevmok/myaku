#!/usr/bin/env bash
# Shared native test targets for push, nightly and release workflows.
set -euo pipefail
export LC_ALL=C

root=$(cd "$(dirname "$0")/../.." && pwd -P)
manifest="$root/tools/ci/test_shards.json"

usage() {
  echo "usage: tools/ci/test_shards.sh (--verify | --shard N | --run-shard N | --headless-apps | --run-headless-apps)" >&2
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
apps = data.get("headless_apps")
if not isinstance(apps, list) or not apps:
    sys.exit("test_shards: missing headless app tests")
for target in apps:
    if target in seen or target == "apps/lab/net_host_join_tests.blood":
        sys.exit(f"test_shards: duplicate or isolated app target '{target}'")
    if not target.startswith("apps/") or not target.endswith("_tests.blood") or not (root / target).is_file():
        sys.exit(f"test_shards: invalid app test '{target}'")
    seen[target] = "headless_apps"
print(f"[ok] {len(apps)} headless app targets verified")
PY
    ;;
  --headless-apps)
    [[ $# -eq 1 ]] || usage
    python3 -c 'import json, sys; print(*json.load(sys.stdin)["headless_apps"], sep="\n")' < "$manifest"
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
  --run-shard|--run-headless-apps)
    if [[ $1 == --run-shard ]]; then
      [[ $# -eq 2 && "$2" =~ ^[0-3]$ ]] || usage
      selector=(--shard "$2")
      skip=fuzz
      # Several MCP tests compile whole projects. Limit concurrent builds to
      # keep them within their per-test deadlines on high-core-count hosts.
      if [[ $2 == 2 ]]; then
        export BLOOD_JOBS="${BLOOD_JOBS:-3}"
      fi
    else
      [[ $# -eq 1 ]] || usage
      selector=(--headless-apps)
      skip=gpu
    fi
    targets=()
    while IFS= read -r target; do
      [[ -n "$target" ]] && targets+=("$target")
    done < <("$0" "${selector[@]}")
    [[ ${#targets[@]} -gt 0 ]] || { echo "test_shards: no targets for ${selector[*]}" >&2; exit 1; }
    echo "Running ${selector[*]} (${#targets[@]} targets): ${targets[*]}"
    exec blood test --frozen --release --engine native --skip-tag "$skip" "${targets[@]}"
    ;;
  *)
    usage
    ;;
esac
