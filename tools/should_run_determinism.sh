#!/usr/bin/env bash
# Decides whether Gate D (tools/audit_determinism.sh) must run for a CI event.
# Exit codes:
#   0  = MUST run Gate D (fail-safe default on any uncertainty or forced release)
#   10 = Safe to skip Gate D (PR touches zero simulation/compiler/build-flag inputs)
#   2  = Usage error
set -euo pipefail
export LC_ALL=C

usage() {
    echo "usage: tools/should_run_determinism.sh [--event NAME] [--base-ref REF] [--head-ref REF] [--version X.Y.Z]"
}

event="${GITHUB_EVENT_NAME:-manual}"
base_ref="${GITHUB_BASE_REF:-}"
head_ref="HEAD"
version=""

while (($#)); do
    case "$1" in
        --event)
            [[ -n "${2:-}" ]] || { usage >&2; exit 2; }
            event="$2"
            shift 2 ;;
        --base-ref)
            [[ -n "${2:-}" ]] || { usage >&2; exit 2; }
            base_ref="$2"
            shift 2 ;;
        --head-ref)
            [[ -n "${2:-}" ]] || { usage >&2; exit 2; }
            head_ref="$2"
            shift 2 ;;
        --version)
            [[ -n "${2:-}" ]] || { usage >&2; exit 2; }
            version="${2#v}"
            shift 2 ;;
        -h|--help)
            usage
            exit 0 ;;
        *)
            usage >&2
            exit 2 ;;
    esac
done

root=$(cd "$(dirname "$0")/.." && pwd -P)
cd "$root"

if [[ -z "$version" ]]; then
    version=$(sed -n 's/^pub const ENGINE_VERSION: str = "\([^"]*\)".*/\1/p' "$root/pkg/core/manifest.blood")
fi

# Forced-D milestones from docs/creator-path-wave-plan.md Section 5.
case "$version" in
    0.3.4|0.3.5|0.3.10|0.3.17|0.3.18|0.3.20|0.3.27|0.3.28|0.3.32|0.3.35|0.4.0)
        echo "[audit] RUN: forced determinism audit for milestone v$version"
        exit 0 ;;
esac

if [[ "$event" != "pull_request" ]]; then
    echo "[audit] RUN: event '$event' always runs determinism audit"
    exit 0
fi

if [[ -z "$base_ref" ]]; then
    echo "[audit] RUN: pull_request without base ref (fail-safe)"
    exit 0
fi

resolved_base="$base_ref"
if ! git rev-parse --verify --quiet "${resolved_base}^{commit}" >/dev/null; then
    if git rev-parse --verify --quiet "origin/${base_ref}^{commit}" >/dev/null; then
        resolved_base="origin/${base_ref}"
    else
        echo "[audit] RUN: cannot resolve base ref '$base_ref' (fail-safe)"
        exit 0
    fi
fi

if ! git rev-parse --verify --quiet "${head_ref}^{commit}" >/dev/null; then
    echo "[audit] RUN: cannot resolve head ref '$head_ref' (fail-safe)"
    exit 0
fi

if ! merge_base=$(git merge-base "$resolved_base" "$head_ref" 2>/dev/null) || [[ -z "$merge_base" ]]; then
    echo "[audit] RUN: no merge-base between '$resolved_base' and '$head_ref' (fail-safe)"
    exit 0
fi

scratch=$(mktemp -d "${TMPDIR:-/tmp}/myaku-should-d.XXXXXX")
trap 'rm -rf "$scratch"' EXIT

if ! git diff --name-only --no-renames "$merge_base" "$head_ref" > "$scratch/changed.txt"; then
    echo "[audit] RUN: git diff --name-only failed (fail-safe)"
    exit 0
fi

if [[ ! -s "$scratch/changed.txt" ]]; then
    echo "[audit] SKIP: clean empty diff between $merge_base and $head_ref"
    exit 10
fi

# Materialize filtered inputs into a file (no pipe to grep -q under pipefail).
grep -vE '(_tests\.blood$|^pkg/core/manifest\.blood$)' "$scratch/changed.txt" > "$scratch/d_inputs.txt" || true

d_pattern='^(package\.blood|workspace\.blood|package\.lock|starters/playable\.lock|tools/(audit_determinism|should_run_determinism|package_release|package_dist)\.sh|\.github/workflows/(ci|release)\.yml|pkg/platform/package\.blood|pkg/(core|world|phys2|phys3|destruct|toys|char|feel|motion|anim2|cam|gameplay|kits|surface|ai|nav|combat|fsm|tags|pcg|tilemap|chem|systemic2|narrative|quest|sequencer|save|net|plugin|project|content)/.*\.blood|pkg/author/project_contract\.blood|pkg/lab/(tape|tape3d|kit_recording|qa_tape|checkpoint_ring|checkpoint_frames)\.blood|apps/player/(project_host|kit_live|sandbox2d|sandbox3d|package)\.blood|apps/lab/(kit_starter|package)\.blood|tests/creator/.*\.blood)$'

if [[ -s "$scratch/d_inputs.txt" ]] && grep -Eq "$d_pattern" "$scratch/d_inputs.txt"; then
    echo "[audit] RUN: simulation, compiler, or build-flag input changed"
    exit 0
fi

if grep -Fxq 'pkg/core/manifest.blood' "$scratch/changed.txt"; then
    if ! git diff -U0 "$merge_base" "$head_ref" -- pkg/core/manifest.blood > "$scratch/manifest.diff"; then
        echo "[audit] RUN: git diff on pkg/core/manifest.blood failed (fail-safe)"
        exit 0
    fi
    grep -E '^[+-][^+-]' "$scratch/manifest.diff" > "$scratch/manifest.changes" || true
    if [[ -s "$scratch/manifest.changes" ]] && grep -qvE '^[+-]pub const ENGINE_VERSION: str =' "$scratch/manifest.changes"; then
        echo "[audit] RUN: non-version change in pkg/core/manifest.blood"
        exit 0
    fi
fi

echo "[audit] SKIP: no simulation/compiler/build-flag inputs changed (event=$event version=$version)"
exit 10
