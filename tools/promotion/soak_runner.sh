#!/usr/bin/env bash
# Run from the candidate checkout on each desktop. Never mutate the download.
set -euo pipefail
export LC_ALL=C
die() { echo "soak_runner: $*" >&2; exit 1; }
# Native Windows tools write CRLF even when called through Git Bash.
jq() { command jq "$@" | tr -d '\r'; }
candidate="" manifest="" target="" merge="" out="" cycles=145 interval=1800
while (($#)); do
    [[ $# -ge 2 && -n $2 ]] || die "missing value for $1"
    case $1 in
        --target) target=$2 ;;
        --merge) merge=$2 ;;
        --candidate-dir) candidate=$2 ;;
        --manifest) manifest=$2 ;;
        --out) out=$2 ;;
        --cycles) cycles=$2 ;;
        --interval-secs) interval=$2 ;;
        *) die "unknown option $1" ;;
    esac
    shift 2
done
[[ -n $out && ! -e $out && ! -L $out ]] || die "choose a new output file"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
if [[ -n $merge ]]; then
    [[ -d $merge && -z $candidate$manifest$target ]] || die "expected --merge DIR --out FILE"
    jq -ces '
        select(map(.target) == ["macos_universal","linux_x86_64","windows_x86_64"]
            and (map(.candidate_manifest_sha256) | unique | length) == 1
            and all(.[]; .samples | length > 0)) | {targets:.}
    ' "$merge/macos_universal.json" "$merge/linux_x86_64.json" "$merge/windows_x86_64.json" > "$scratch/record"
    (set -C; cat "$scratch/record" > "$out")
    exit 0
fi
[[ -d $candidate && -f $manifest && -n $target ]] || die "expected --candidate-dir DIR --manifest FILE --target TARGET --out FILE"
arch=$(uname -m)
case "$(uname -s):$arch:$target" in
    Darwin:arm64:macos_universal|Darwin:x86_64:macos_universal) os=macos; suffix=macos-universal.app.zip ;;
    Linux:x86_64:linux_x86_64) os=linux; suffix=linux-x86_64.AppImage ;;
    MINGW*:x86_64:windows_x86_64|MSYS*:x86_64:windows_x86_64) os=windows; suffix=windows-x86_64.zip ;;
    *) die "wrong desktop or architecture for $target" ;;
esac
if [[ -d $candidate/artifacts ]]; then candidate=$candidate/artifacts; fi
[[ $cycles =~ ^[1-9][0-9]{0,7}$ && $interval =~ ^(0|[1-9][0-9]{0,3})$ ]] || die "invalid count or interval"
(( interval <= 3600 )) || die "must check at least hourly"
rows=$out.health.jsonl
(set -C; : > "$rows") || die "choose a new health log"
sidecar=$(dirname "$manifest")/candidate-manifest.sha256
digest() { openssl dgst -sha256 -r < "$1" | cut -d' ' -f1 | tr -d '\r'; }
initial=$(digest "$manifest")
printf '%s  candidate-manifest.json\n' "$initial" > "$scratch/pin"
version=$(jq -er '.version | select(test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))' "$manifest")
[[ $(git rev-parse HEAD) == "$(jq -er .commit_sha "$manifest")" ]] || die "checkout differs from frozen commit"

bundle="myaku-v$version-$suffix"
bundle_sha=$(digest "$candidate/$bundle")
jq -e --arg target "$target" --arg name "$bundle" --arg sha "$bundle_sha" '
    [.targets[] | select(.name == $target)] | length == 1 and
    (.[0] | .gate_receipts.bundle_artifact == $name and .gate_receipts.bundle_sha256 == $sha
        and any(.artifacts[]; .name == $name and .sha256 == $sha))
' "$manifest" >/dev/null || die "bundle differs from target receipt"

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
    case $target in
        macos_universal)
            ditto -x -k "$candidate/$bundle" "$stage"
            cli=$stage/Myaku.app/Contents/MacOS/myaku
            lipo "$cli" -verify_arch arm64 x86_64
            codesign --verify --deep --strict --all-architectures "$stage/Myaku.app" ;;
        linux_x86_64)
            install -m755 "$candidate/$bundle" "$stage/image"
            (cd "$stage" && ./image --appimage-extract >/dev/null)
            cli=$stage/squashfs-root/AppRun ;;
        windows_x86_64)
            unzip -q "$candidate/$bundle" -d "$stage"
            cli=$stage/${bundle%.zip}/bin/myaku.exe ;;
    esac
    [[ $("$cli" --version | tr -d '\r') == "myaku $version" && $("$cli" --backend-version | tr -d '\r') == 3004022 ]] || die "wrong CLI or SDL"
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
print(wall, int(time.clock_gettime(time.CLOCK_MONOTONIC) if hasattr(time,"clock_gettime") else time.monotonic()), time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(wall)))' | tr -d '\r'
}
read -r start boot _ < <(clock_sample)
previous=$start
for ((i=1; i<=cycles; i++)); do
    check_bytes
    probe
    check_bytes
    read -r end mono completed < <(clock_sample)
    delta=$((end - start - (mono - boot)))
    (( end >= previous && end - previous <= 4500 && delta >= -2 && delta <= 2 )) || die "monitoring gap or clock jump (last=$previous, end=$end, drift=$delta)"
    if (( i == 1 )); then
        first=$end
        started=$completed
    elif (( end <= previous )); then
        die "sample timestamps must increase"
    fi
    previous=$end
    replay=$(digest "$scratch/replay")
    jq -cn --argjson cycle "$i" --arg utc "$completed" --arg manifest "$initial" \
        --arg replay "$replay" --arg bundle "$bundle_sha" \
        '{cycle:$cycle,timestamp_utc:$utc,ok:true,manifest_sha256:$manifest,replay_digest:$replay,bundle_sha256:$bundle}' |
        tee -a "$rows"
    if (( i < cycles )); then sleep "$interval"; fi
done
jq -cn --arg start "$started" --arg end "$completed" --arg digest "$initial" \
    --arg target "$target" --arg os "$os" --arg arch "$arch" --arg name "$bundle" --arg sha "$bundle_sha" \
    --argjson hours "$(((end-first)/3600))" --slurpfile samples "$rows" \
    '{target:$target,host_os:$os,host_arch:$arch,bundle_artifact:$name,bundle_sha256:$sha,
      started_utc:$start,completed_utc:$end,elapsed_hours:$hours,candidate_manifest_sha256:$digest,
      samples:$samples}' > "$scratch/record"
(set -C; cat "$scratch/record" > "$out")
