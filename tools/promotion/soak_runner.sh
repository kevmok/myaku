#!/usr/bin/env bash
# Run from the candidate checkout on each desktop. Never mutate the download.
set -euo pipefail
export LC_ALL=C
die() { echo "soak_runner: $*" >&2; exit 1; }
candidate="" manifest="" out="" cycles=145 interval=1800
while (($#)); do
    [[ $# -ge 2 && -n $2 ]] || die "missing value for $1"
    case $1 in
        --candidate-dir) candidate=$2 ;;
        --manifest) manifest=$2 ;;
        --out) out=$2 ;;
        --cycles) cycles=$2 ;;
        --interval-secs) interval=$2 ;;
        *) die "unknown option $1" ;;
    esac
    shift 2
done
[[ -d $candidate && -f $manifest && -n $out ]] || die "expected --candidate-dir DIR --manifest FILE --out FILE"
if [[ -d $candidate/artifacts ]]; then candidate=$candidate/artifacts; fi
[[ $cycles =~ ^[1-9][0-9]{0,7}$ && $interval =~ ^(0|[1-9][0-9]{0,3})$ ]] || die "invalid count or interval"
(( interval <= 3600 )) || die "must check at least hourly"
[[ ! -e $out && ! -L $out ]] || die "choose a new output file"
rows=$out.health.jsonl
(set -C; : > "$rows") || die "choose a new health log"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
sidecar=$(dirname "$manifest")/candidate-manifest.sha256
digest() { openssl dgst -sha256 -r < "$1" | cut -d' ' -f1; }
initial=$(digest "$manifest")
printf '%s  candidate-manifest.json\n' "$initial" > "$scratch/pin"
version=$(jq -er '.version | select(test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))' "$manifest")
[[ $(git rev-parse HEAD) == "$(jq -er .commit_sha "$manifest")" ]] || die "checkout differs from frozen commit"

# Re-read the original pin and the complete inventory on both sides of each probe.
check_bytes() {
    cmp "$scratch/pin" "$sidecar"
    [[ $(digest "$manifest") == "$initial" ]] || die "manifest changed"
    blood run --frozen tools/promotion -- hash-dir --dir "$candidate" --json > "$scratch/files"
    jq -e --slurpfile actual "$scratch/files" '
        [.targets[].artifacts[] | {name,bytes,sha256}] | sort_by(.name) == $actual[0].files
    ' "$manifest" >/dev/null || die "ArtifactByteMismatch"
}

probe() {
    local stage=$scratch/stage cli
    mkdir "$stage"
    case $(uname -s) in
        Darwin)
            tar -xzf "$candidate/myaku-v$version-macos-arm64.tar.gz" -C "$stage"
            cli=$stage/myaku/bin/myaku ;;
        Linux)
            install -m755 "$candidate/myaku-v$version-linux-x86_64.AppImage" "$stage/image"
            (cd "$stage" && ./image --appimage-extract >/dev/null)
            cli=$stage/squashfs-root/AppRun ;;
        MINGW*|MSYS*)
            unzip -q "$candidate/myaku-v$version-windows-x86_64.zip" -d "$stage"
            cli=$stage/myaku-v$version-windows-x86_64/bin/myaku.exe ;;
        *) die "unsupported desktop" ;;
    esac
    [[ $("$cli" --version) == "myaku $version" && $("$cli" --backend-version) == 3004022 ]] || die "wrong CLI or SDL"
    {
        "$cli" replay --verify-checkpoint
        "$cli" replay-3d --verify-checkpoint
        "$cli" qa soak --seed 42 --ticks 120 --check-every 30 --save-tape "$stage/tape.json"
        "$cli" qa replay "$stage/tape.json" --verify-checkpoint
    } > "$scratch/replay"
    grep -Fq '[PASS] [Observed] qa.soak.checkpoint_d3' "$scratch/replay"
    grep -Fq '[PASS] [Observed] qa.replay.checkpoint_d3' "$scratch/replay"
    "$cli" asset pack "$stage/test.mpak" scenes/sandbox2d.json
    "$cli" asset verify "$stage/test.mpak"
    if (( i == 1 )); then
        cp "$scratch/replay" "$scratch/reference"
        cp "$stage/tape.json" "$scratch/reference.json"
        cp "$stage/test.mpak" "$scratch/reference.mpak"
    fi
    cmp "$scratch/reference" "$scratch/replay"
    cmp "$scratch/reference.json" "$stage/tape.json"
    cmp "$scratch/reference.mpak" "$stage/test.mpak"
    rm -rf "$stage"
}

# Capture wall and monotonic time together. Never credit requested sleeps.
clock_sample() {
    python3 -c 'import time
wall = int(time.time())
print(wall, int(time.clock_gettime(time.CLOCK_MONOTONIC) if hasattr(time,"clock_gettime") else time.monotonic()), time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(wall)))'
}
read -r start boot started < <(clock_sample)
previous=$start
for ((i=1; i<=cycles; i++)); do
    check_bytes
    probe
    check_bytes
    read -r end mono completed < <(clock_sample)
    delta=$((end - start - (mono - boot)))
    (( end >= previous && end - previous <= 3600 && delta >= -2 && delta <= 2 )) || die "monitoring gap or clock jump (last=$previous, end=$end, drift=$delta)"
    previous=$end
    jq -cn --argjson cycle "$i" --arg utc "$completed" --arg manifest "$initial" \
        --arg replay "$(digest "$scratch/replay")" --arg package "$(digest "$scratch/reference.mpak")" \
        '{cycle:$cycle,utc:$utc,healthy:true,manifest_sha256:$manifest,replay_sha256:$replay,package_sha256:$package}' |
        tee -a "$rows"
    if (( i < cycles )); then sleep "$interval"; fi
done
jq -n --arg start "$started" --arg end "$completed" --arg digest "$initial" \
    --argjson hours "$(((end-start)/3600))" --argjson checks "$cycles" \
    '{started_utc:$start,completed_utc:$end,elapsed_hours:$hours,hourly_checks:$checks,
      failures:0,monitoring_gaps:0,candidate_manifest_sha256:$digest}' > "$scratch/record"
(set -C; cat "$scratch/record" > "$out")
