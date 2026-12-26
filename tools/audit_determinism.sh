#!/usr/bin/env bash
# CI Determinism Audit (DS-12):
# Verifies that built Blood native binaries import ZERO platform libm transcendental
# symbols (sin/cos/tan/atan2/exp/log/pow/asin/acos/atan/sinh/cosh/tanh) and that
# Blood emits strict IEEE-754 IR with no fast-math flags or FMA contractions in sim code.
set -euo pipefail
export PATH="$HOME/.blood/bin:/opt/homebrew/bin:$HOME/.local/bin:$PATH"
export LC_ALL=C

usage() {
    echo "usage: tools/audit_determinism.sh [--binary PATH] [--skip-ir]"
}

bin_path=""
skip_ir=false
while (($#)); do
    case "$1" in
        --binary)
            [[ -n "${2:-}" ]] || { usage >&2; exit 2; }
            bin_path="$2"
            shift 2 ;;
        --skip-ir)
            skip_ir=true
            shift ;;
        -h|--help)
            usage
            exit 0 ;;
        *)
            usage >&2
            exit 2 ;;
    esac
done

root=$(cd "$(dirname "$0")/.." && pwd -P)
scratch=$(mktemp -d "${TMPDIR:-/tmp}/myaku-det-audit.XXXXXX")
trap 'rm -rf "$scratch"' EXIT

if [[ -z "$bin_path" ]]; then
    bin_path="$scratch/myaku-player"
    echo "[audit] building apps/player --release -> $bin_path"
    (cd "$root" && blood build --release apps/player -o "$bin_path")
fi

[[ -f "$bin_path" ]] || { echo "[audit] FAIL: binary not found: $bin_path" >&2; exit 1; }

# Forbidden platform libm transcendental symbols (both macOS _sym and Linux sym forms).
# Blood implements all transcendentals in pure Blood; SDL3 dylib owns its own internal symbols.
forbidden_re='^_?(sinf?|cosf?|tanf?|atan2f?|expf?|logf?|powf?|asinf?|acosf?|atanf?|sinhf?|coshf?|tanhf?|log2f?|log10f?|exp2f?|cbrtf?|erff?|hypotf?)($|@)'

echo "[audit] scanning undefined symbols via nm -u on $bin_path"
nm -u "$bin_path" > "$scratch/nm_u.txt"
bad_syms=$(grep -E "$forbidden_re" "$scratch/nm_u.txt" || true)
if [[ -n "$bad_syms" ]]; then
    echo "[audit] FAIL: forbidden libm transcendental imports found:" >&2
    echo "$bad_syms" >&2
    exit 1
fi
echo "[audit] ok: 0 forbidden libm transcendental imports"

# Check pure-Blood trig/math canary IR attributes & zero implicit FMA contractions.
if ! $skip_ir; then
    canary_dir="$scratch/canary"
    canary_ir="$scratch/canary_ir"
    mkdir -p "$canary_dir"
    cat > "$canary_dir/package.blood" <<'PKG'
Package {
    name: "canary"
    entry: "canary.main"
    deps: []
}
PKG
    cat > "$canary_dir/main.blood" <<'BLOOD'
namespace canary
pub fn fma_canary(a: f32, b: f32, c: f32) -> f32 {
    a * b + c
}
pub fn trig_canary(x: f32, y: f32) -> f32 {
    let s = x.sin()
    let c = y.cos()
    let e = x.exp()
    s + c + e
}
pub fn main() -> u8 {
    let v = fma_canary(1.1, 2.2, 3.3) + trig_canary(0.5, 0.7)
    if v.is_finite() { 0u8 } else { 1u8 }
}
BLOOD
    echo "[audit] verifying strict IEEE-754 LLVM IR attributes and zero implicit FMA in canary"
    if (cd "$canary_dir" && blood build --release --emit ir canary.main -o "$canary_ir" >/dev/null 2>&1); then
        ir_files=$(find "$canary_ir" -type f -name '*.ll' | sort)
        [[ -n "$ir_files" ]] || { echo "[audit] FAIL: no .ll files emitted in $canary_ir" >&2; exit 1; }
        if grep -rnE '"unsafe-fp-math"="true"|"no-nans-fp-math"="true"|"no-infs-fp-math"="true"|"less-precise-fpmad"="true"' "$canary_ir"; then
            echo "[audit] FAIL: fast-math attribute enabled in emitted LLVM IR" >&2
            exit 1
        fi
        if grep -rnE '\b(fadd|fmul|fsub|fdiv) (fast|reassoc|contract|nsz|nnan|ninf|arcp|afn)\b' "$canary_ir"; then
            echo "[audit] FAIL: fast-math instruction flag found in emitted LLVM IR" >&2
            exit 1
        fi
        if grep -rn 'llvm\.fmuladd\.' "$canary_ir"; then
            echo "[audit] FAIL: llvm.fmuladd contraction found in emitted LLVM IR" >&2
            exit 1
        fi
        # Check non-stdlib shards (std ships an explicit fma_f64 wrapper not called by sim code).
        user_ir=$(find "$canary_ir" -type f -name '*.ll' ! -name '*-shard_std_*.ll' | sort)
        if [[ -n "$user_ir" ]] && grep -n 'llvm\.fma\.' $user_ir; then
            echo "[audit] FAIL: llvm.fma contraction found in user LLVM IR" >&2
            exit 1
        fi
        shard_count=$(printf '%s\n' "$ir_files" | wc -l | tr -d ' ')
        echo "[audit] ok: strict IEEE-754 IR verified across $shard_count shards, 0 fast-math/fmuladd/user-fma"
    else
        echo "[audit] FAIL: canary LLVM IR emission failed" >&2
        exit 1
    fi
fi

# Verify no Map/Set imports or wall-clock calls slipped into deterministic sim packages.
echo "[audit] scanning pkg/phys2, pkg/phys3, pkg/char for wall-clock/Map/Set/explicit fma"
if grep -rnE 'std\.f32\.fma|std\.f64\.fma|Instant\.|now_ns|HashMap|BTreeMap|\bMap<|\bSet<' "$root/pkg/phys2" "$root/pkg/phys3" "$root/pkg/char" \
    --exclude='*_tests.blood' 2>/dev/null; then
    echo "[audit] FAIL: forbidden nondeterministic primitive found in physics/char package" >&2
    exit 1
fi
echo "[audit] ok: 0 forbidden primitives in pkg/phys2, pkg/phys3, pkg/char"
echo "[audit] PASS: determinism audit clean"
