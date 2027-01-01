#!/usr/bin/env bash
set -euo pipefail
die() { echo "rosetta_parity: $*" >&2; exit 1; }
source "$(dirname "$0")/../sdl3_macos.sh"
macos_init "$@"
[[ $(uname -m) == arm64 && $(arch -x86_64 /usr/bin/uname -m) == x86_64 ]] || die "requires Apple Silicon and Rosetta 2"
matrix="$out/universal/replay_matrix"
verify_universal "$matrix" matrix
mkdir "$scratch/foreign"

# The fifth fixture invokes 'blood run' on a private driver. Blood itself
# runs natively, so explicitly target and execute the same CPU as the parent.
export MYAKU_BLOOD BLOOD_CPU=generic
MYAKU_BLOOD=$(command -v blood)
cat > "$scratch/blood" <<'DRIVER'
#!/bin/bash
set -eu
[[ $# == 7 && $1 == --db && $3 == run && $4 == --frozen && $5 == driver && $6 == -- ]] || exit 2
target=x86_64-apple-darwin
if [[ $MYAKU_CPU == arm64 ]]; then target=aarch64-apple-darwin; fi
"$MYAKU_BLOOD" --db "$2" build --frozen --release --target "$target" driver -o "$PWD/proof" >&2
lipo "$PWD/proof" -verify_arch "$MYAKU_CPU"
echo "$MYAKU_CPU" > "$MYAKU_PROOF"
exec arch "-$MYAKU_CPU" "$PWD/proof" "$7"
DRIVER
chmod +x "$scratch/blood"

run_matrix() {
    local cpu=$1
    shift
    : > "$scratch/cpu"
    PATH="$scratch:$PATH" MYAKU_CPU="$cpu" MYAKU_PROOF="$scratch/cpu" arch "-$cpu" "$matrix" --include-external "$@"
    [[ $(cat "$scratch/cpu") == "$cpu" ]] || die "external driver skipped architecture check"
}

for cpu in arm64 x86_64; do
    for name in "${programs[@]}"; do
        actual=$(cd "$scratch/foreign" && env -i PATH=/usr/bin:/bin arch "-$cpu" "$out/universal/MacOS/$name" --backend-version)
        [[ $actual == 3004022 ]] || die "$name $cpu backend=$actual"
        echo "[Observed] $cpu $name foreign-CWD backend=$actual"
    done
    run_matrix "$cpu" --out "$scratch/$cpu.json"
    python3 - "$scratch/$cpu.json" "$cpu" <<'PY'
import json, sys
m = json.load(open(sys.argv[1]))
if (m["creator_mode"] != "checkout" or m["matrix_digest"] != "13198612514747319256"
        or any(f["target_arch"] != sys.argv[2] or f["target_os"] != "macos" for f in m["fixtures"])):
    sys.exit("unexpected replay target, creator mode or digest")
print(f'[Observed] {sys.argv[2]} checkout matrix_digest={m["matrix_digest"]}')
PY
done
arch -arm64 "$matrix" --compare "$scratch/arm64.json" "$scratch/x86_64.json"
echo "[Observed] arm64 and Rosetta x86_64 matched every tick, event and checkpoint suffix"

run_matrix x86_64 --flip-input combat2d_f64:42 --out "$scratch/changed.json" >/dev/null
rc=0
diff=$(arch -x86_64 "$matrix" --compare "$scratch/arm64.json" "$scratch/changed.json") || rc=$?
[[ $rc == 1 ]] || die "expected compare exit 1, got $rc"
python3 -c 'import json, sys
d = json.loads(sys.argv[1])
if d["fixture"] != "combat2d_f64" or d["first_diff_tick"] != 42: sys.exit("unexpected first difference")' "$diff"
echo "[Causal] Rosetta flip compare rc=$rc $diff"
run_matrix x86_64 --out "$scratch/undo.json" >/dev/null
cmp "$scratch/x86_64.json" "$scratch/undo.json"
echo "[Causal] removing the flip restored the byte-identical Rosetta receipt"
