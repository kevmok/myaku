#!/usr/bin/env bash
# CI Determinism Audit (DS-12):
# 1. Verifies built Blood native binaries import ZERO platform libm transcendental symbols.
# 2. Verifies REAL emitted LLVM IR for apps/player (covering phys2/phys3/engine code) plus
#    a strict IEEE-754 canary has non-empty shards, zero fast-math attributes/instruction flags,
#    zero llvm.fmuladd contractions, and zero llvm.fma contractions outside stdlib's explicit wrapper.
# 3. Verifies simulation packages contain zero wall-clock, Map/Set, or explicit fma calls.
set -euo pipefail
command -v blood >/dev/null 2>&1 || export PATH="$PATH:$HOME/.blood/bin"
export PATH="$PATH:/opt/homebrew/bin:$HOME/.local/bin"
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
workspace_toolchain=$(sed -n 's/.*toolchain:[[:space:]]*"\([^"]*\)".*/\1/p' "$root/workspace.blood" | head -n 1)
[[ -n "$workspace_toolchain" ]] || { echo "[audit] FAIL: cannot read toolchain pin from workspace.blood" >&2; exit 1; }
resolved_blood=$(cd "$root" && blood --version)
if [[ "$resolved_blood" != "blood $workspace_toolchain "* && "$resolved_blood" != "blood $workspace_toolchain" ]]; then
    echo "[audit] FAIL: resolved blood '$resolved_blood' does not match workspace.blood toolchain '$workspace_toolchain'" >&2
    exit 1
fi
echo "[audit] verified compiler: $resolved_blood (workspace pin $workspace_toolchain)"
scratch=$(mktemp -d "${TMPDIR:-/tmp}/myaku-det-audit.XXXXXX")
trap 'rm -rf "$scratch"' EXIT

if [[ -z "$bin_path" ]]; then
    bin_path="$scratch/myaku-player"
    echo "[audit] building apps/player --release -> $bin_path"
    (cd "$root" && blood build --frozen --release apps/player -o "$bin_path")
fi

[[ -f "$bin_path" ]] || { echo "[audit] FAIL: binary not found: $bin_path" >&2; exit 1; }

# Forbidden platform libm transcendental/special symbols (macOS _sym, Linux sym, GLIBC @, BSD $).
# Blood implements all transcendentals in pure Blood; SDL3 dylib owns its own internal symbols.
# Darwin also exports __sincos[f]_stret, with a further underscore in Mach-O.
forbidden_re='^_?((sin|cos|tan|asin|acos|atan|atan2|sinh|cosh|tanh|asinh|acosh|atanh|exp|exp2|expm1|log|log2|log10|log1p|pow|cbrt|hypot|erf|erfc|tgamma|lgamma)[fl]?|(__)?sincos(pi)?[fl]?(_stret)?)($|@|\$)'

echo "[audit] scanning undefined symbols via nm -u on $bin_path"
# GNU nm prefixes undefined symbols with a type column (U).
nm -u "$bin_path" | awk '{print $NF}' > "$scratch/nm_u.txt"
bad_syms=$(grep -E "$forbidden_re" "$scratch/nm_u.txt" || true)
if [[ -n "$bad_syms" ]]; then
    echo "[audit] FAIL: forbidden libm transcendental imports found:" >&2
    echo "$bad_syms" >&2
    exit 1
fi
echo "[audit] ok: 0 forbidden libm transcendental imports"

audit_ir_dir() {
    local label="$1"
    local ir_dir="$2"
    local ir_files
    ir_files=$(find "$ir_dir" -type f -name '*.ll' | sort)
    [[ -n "$ir_files" ]] || { echo "[audit] FAIL: no .ll files emitted for $label" >&2; exit 1; }
    local shard_count=0
    while IFS= read -r f; do
        if [[ ! -s "$f" ]]; then
            echo "[audit] FAIL: empty LLVM IR shard for $label: $f" >&2
            exit 1
        fi
        shard_count=$((shard_count + 1))
    done <<< "$ir_files"
    if grep -rnE '"unsafe-fp-math"="true"|"no-nans-fp-math"="true"|"no-infs-fp-math"="true"|"less-precise-fpmad"="true"' "$ir_dir"; then
        echo "[audit] FAIL: fast-math attribute enabled in $label LLVM IR" >&2
        exit 1
    fi
    if grep -rnE '(^|[^[:alnum:]_])(fadd|fmul|fsub|fdiv|frem|fneg|fcmp|call|select|phi)[[:space:]]+(fast|nnan|ninf|nsz|arcp|contract|afn|reassoc)([^[:alnum:]_]|$)' "$ir_dir"; then
        echo "[audit] FAIL: fast-math instruction flag found in $label LLVM IR" >&2
        exit 1
    fi
    if grep -rn 'llvm\.fmuladd\.' "$ir_dir"; then
        echo "[audit] FAIL: llvm.fmuladd contraction found in $label LLVM IR" >&2
        exit 1
    fi
    # Check all non-stdlib shards (std ships an explicit fma_f64 wrapper not called by sim code).
    local user_ir
    user_ir=$(find "$ir_dir" -type f -name '*.ll' ! -name '*-shard_std_*.ll' | sort)
    if [[ -n "$user_ir" ]]; then
        if printf '%s\n' "$user_ir" | xargs grep -n 'llvm\.fma\.'; then
            echo "[audit] FAIL: llvm.fma contraction found in $label user LLVM IR" >&2
            exit 1
        fi
    fi
    echo "[audit] ok: strict IEEE-754 IR verified for $label across $shard_count non-empty shards"
}

if ! $skip_ir; then
    player_ir="$scratch/player_ir"
    echo "[audit] verifying real apps/player --release LLVM IR"
    (cd "$root" && blood build --frozen --release --emit ir apps/player -o "$player_ir" >/dev/null)
    audit_ir_dir "apps/player" "$player_ir"

    lab_ir="$scratch/lab_ir"
    echo "[audit] verifying real apps/lab --release LLVM IR"
    (cd "$root" && blood build --frozen --release --emit ir apps/lab -o "$lab_ir" >/dev/null)
    audit_ir_dir "apps/lab" "$lab_ir"

    # Confirm real phys2, phys3, and both verify_fp_env definitions exist independently in apps/lab IR shards.
    for req_label_pat in \
        'phys2:^define .*@blood\$phys2_' \
        'phys3:^define .*@blood\$phys3_' \
        'phys2.verify_fp_env:^define .*@blood\$phys2_phys2\.verify_fp_env\$' \
        'phys3.verify_fp_env:^define .*@blood\$phys3_phys3\.verify_fp_env\$'; do
        req_label="${req_label_pat%%:*}"
        req_pat="${req_label_pat#*:}"
        if ! grep -rqE "$req_pat" "$lab_ir"; then
            echo "[audit] FAIL: expected $req_label IR definition not found in apps/lab shards" >&2
            exit 1
        fi
    done
    echo "[audit] ok: confirmed real phys2, phys3, and both verify_fp_env IR definitions independently present"

    # Verify a standalone strict-FP canary under the exact pinned workspace toolchain and --frozen.
    canary_dir="$scratch/canary"
    canary_ir="$scratch/canary_ir"
    mkdir -p "$canary_dir"
    cat > "$canary_dir/workspace.blood" <<WS
Workspace {
    toolchain: "$workspace_toolchain"
    members: ["."]
}
WS
    cat > "$canary_dir/package.lock" <<'LOCK'
Lock {
    deps: []
}
LOCK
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
    x.sin() + y.cos() + x.exp()
}
pub fn main() -> u8 {
    let v = fma_canary(1.1, 2.2, 3.3) + trig_canary(0.5, 0.7)
    if v.is_finite() { 0u8 } else { 1u8 }
}
BLOOD
    canary_blood=$(cd "$canary_dir" && blood --version)
    if [[ "$canary_blood" != "$resolved_blood" ]]; then
        echo "[audit] FAIL: canary resolved blood '$canary_blood' != workspace blood '$resolved_blood'" >&2
        exit 1
    fi
    echo "[audit] verifying pinned --frozen canary --release LLVM IR ($canary_blood)"
    (cd "$canary_dir" && BLOOD_DB="$scratch/canary-db" blood build --frozen --release --emit ir canary.main -o "$canary_ir" >/dev/null)
    audit_ir_dir "canary" "$canary_ir"
fi

# Verify no Map/Set imports, explicit fma calls, or wall-clock calls slipped into sim packages.
packages=(phys2 phys3 destruct toys char feel motion anim2 cam gameplay kits world surface ai nav project content)
echo "[audit] scanning ${packages[*]} for wall-clock/Map/Set/explicit fma"
for package in "${packages[@]}"; do
    if grep -rnHE --include='*.blood' --exclude='*_tests.blood' \
        'std\.f32\.fma|std\.f64\.fma|std\.time\.Timer|Instant\.|now_ns|HashMap|HashSet|BTreeMap|BTreeSet|(^|[^[:alnum:]_])(Map|Set)(\.new|<)' \
        "$root/pkg/$package" > "$scratch/matches"; then
        # Schedule lints use sets to report structural findings outside simulation.
        if grep -vF "$root/pkg/world/schedule.blood:" "$scratch/matches"; then
            echo "[audit] FAIL: forbidden nondeterministic primitive found in pkg/$package" >&2
            exit 1
        fi
    elif [[ $? != 1 ]]; then
        echo "[audit] FAIL: could not scan pkg/$package" >&2
        exit 1
    fi
done
echo "[audit] ok: 0 forbidden primitives in ${packages[*]}"
echo "[audit] PASS: determinism audit clean"
