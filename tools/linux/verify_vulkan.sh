#!/usr/bin/env bash
# Run on a dedicated X11 test desktop with a window manager. Designate a
# disposable, active secondary RandR output to exercise real display removal:
# MYAKU_TEST_OUTPUT=DP-2 tools/linux/verify_vulkan.sh myaku-linux-x64-dev.tar.gz
# Exit 77 denotes unavailable infrastructure, never a Vulkan pass.
set -euo pipefail
export LC_ALL=C
skip() { echo "[Pending] $*" >&2; exit 77; }
die() { echo "verify_vulkan: $*" >&2; exit 1; }
[[ $# == 1 && -f $1 ]] || die "usage: $0 dev.tar.gz"
[[ $(uname -sm) == 'Linux x86_64' ]] || skip 'requires Linux x86_64'
archive=$(realpath "$1")
work=$(realpath "$(mktemp -d)")
pid='' disabled=false output=${MYAKU_TEST_OUTPUT:-}
restore_output() {
    xrandr --output "$output" --mode "$mode" --pos "${left}x${top}" --rate "$rate" || return 1
    xrandr --query | awk -v o="$output" -v m="$mode" '$1==o && index($3,m"+")==1 {ok=1} END {exit !ok}' || return 1
    disabled=false
}
cleanup() {
    local status=$?
    if [[ -n $pid ]]; then kill "$pid" 2>/dev/null || true; fi
    if $disabled; then restore_output || status=1; fi
    if (( status != 0 && status != 77 )); then tail -n 30 "$work"/*.log >&2 || true; fi
    rm -rf "$work"
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
mkdir -m 700 "$work/home" "$work/empty"
tar -xzf "$archive" --no-same-owner -C "$work"
dir="$work/myaku"
(cd "$dir" && sha256sum -c SHA256SUMS)
cd "$work/empty"
clean=(env -i HOME="$work/home" PATH=/usr/bin:/bin LC_ALL=C DISPLAY="${DISPLAY:-}"
    XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}" XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-$work/home}"
    SDL_VIDEO_DRIVER=x11 SDL_AUDIO_DRIVER=dummy SDL_GPU_DRIVER=vulkan)
[[ -n ${DISPLAY:-} ]] || skip 'no graphical X11 display'
for tool in vulkaninfo xdotool xwininfo xrandr wmctrl import convert timeout; do
    command -v "$tool" >/dev/null || skip "missing $tool"
done
timeout 30 "${clean[@]}" vulkaninfo --summary > "$work/icd.log" 2>&1 || skip 'no usable Vulkan ICD/display'
grep -Eq 'deviceName[[:space:]]*=' "$work/icd.log" || skip 'no Vulkan physical device'
grep -q VK_LAYER_KHRONOS_validation "$work/icd.log" || skip 'install Vulkan validation layers'
grep 'deviceName' "$work/icd.log"
clean+=(VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation VK_LOADER_DEBUG=layer)
for exe in myaku-player creator-player; do
    [[ $("${clean[@]}" "$dir/$exe" --backend-version) == 3004022 ]] || die "SDL version"
    [[ $("${clean[@]}" ldd "$dir/$exe" | awk '/libSDL3.so.0 =>/{print $3}') == "$dir/libSDL3.so.0" ]] || die "host SDL"
done
validate_log() {
    grep -Ei '(insert|load|activat).*VK_LAYER_KHRONOS_validation|libVkLayer_khronos_validation.so' "$1" >/dev/null ||
        die "no validation layer activation in $1"
    if grep -Ei 'validation error|VUID-|UNASSIGNED-.*[Ee]rror|ERROR[[:space:]]*[:|]|DeviceLost' "$1"; then
        die "validation or device loss in $1"
    fi
}
# Read the presented X11 client pixels, independently of frame counters.
# Require contrast in the scene interior and the fixture's known teal patch.
readback() {
    local label=$1 expected=${2:-}
    for _ in {1..60}; do
        kill -0 "$pid" 2>/dev/null || die "$label exited before readback"
        if timeout 3 import -silent -window "$win" "$work/frame.png" 2>/dev/null &&
            [[ -z $expected || $(convert "$work/frame.png" -format '%wx%h' info:) == "$expected" ]] &&
            convert "$work/frame.png" -gravity center -crop 70%x70%+0+0 +repage -colorspace Gray \
                -format '%[fx:standard_deviation]\n' info: | awk '$1+0 > 0.02 {ok=1} END {exit !ok}'; then
            if [[ $label != creator ]] || convert "$work/frame.png" -resize '640x360!' \
                -format '%[fx:255*p{48,48}.r] %[fx:255*p{48,48}.g] %[fx:255*p{48,48}.b]\n' info: |
                awk '$1>36 && $1<46 && $2>177 && $2<187 && $3>163 && $3<173 {ok=1} END {exit !ok}'; then
                echo "[Observed] $label visible pixel readback passed"
                return
            fi
        fi
        sleep 0.1
    done
    die "$label failed pixel readback"
}
start_player() {
    local name=$1
    shift
    log="$work/$name.log"
    "${clean[@]}" "$@" --strict-pak > "$log" 2>&1 &
    pid=$!
    win=$(timeout 30 xdotool search --sync --onlyvisible --pid "$pid" | head -1) || die "$name window unavailable"
    timeout 5 xdotool windowactivate --sync "$win"
    readback "$name"
}
stop_player() {
    wmctrl -ic "$win"
    timeout 15 tail --pid="$pid" -f /dev/null || die 'player hung during close'
    wait "$pid" || die 'player failed'
    pid=''
    validate_log "$log"
}
player="$dir/myaku-player"
for scene in 2d pbr; do
    args=()
    if [[ $scene == pbr ]]; then args+=(--sandbox3d); fi
    timeout 90 "${clean[@]}" "$player" --strict-pak --frames 6 "${args[@]}" > "$work/$scene-smoke.log" 2>&1
    grep -Eq 'presented=[1-6] \(frames=6\)' "$work/$scene-smoke.log" || die "$scene did not present"
    validate_log "$work/$scene-smoke.log"
    start_player "$scene" "$player" "${args[@]}"
    stop_player
done
start_player creator "$dir/creator-player" --pak "$dir/creator.mpak"
stop_player

# No desktop reconfiguration without an explicitly nominated test output.
[[ -n $output ]] || skip 'readbacks passed; set MYAKU_TEST_OUTPUT to an active secondary output for 10 display-loss cycles'
xrandr --query > "$work/layout"
grep -q ' connected primary [0-9]' "$work/layout" || skip 'no active primary display'
geometry=$(awk -v o="$output" '$1==o && $2=="connected" && $4=="(normal" {print $3}' "$work/layout")
[[ $geometry =~ ^([0-9]+x[0-9]+)\+([0-9]+)\+([0-9]+)$ ]] || skip 'need a separate, unrotated, non-primary test display'
mode=${BASH_REMATCH[1]} left=${BASH_REMATCH[2]} top=${BASH_REMATCH[3]}
rate=$(awk -v o="$output" '/^[^ ]/{active=($1==o)} active && /\*/ {for(i=2;i<=NF;i++) if ($i~/\*/) {sub(/\*.*/, "", $i);print $i}}' "$work/layout")
[[ -n $rate ]] || skip 'unable to save test display refresh rate'
start_player cycles "$player"
for n in {1..10}; do
    timeout 5 xdotool windowminimize --sync "$win"
    xwininfo -id "$win" | grep -Eq 'Map State: IsUn(Mapped|viewable)' || die "minimize $n failed"
    sleep 0.2
    timeout 5 xdotool windowmap --sync "$win" windowactivate --sync "$win"
    # Force new drawable dimensions to exclude a stale, cached window image.
    timeout 5 xdotool windowsize --sync "$win" 800 450
    readback "resume $n" 800x450
    xdotool windowmove "$win" "$((left + 20))" "$((top + 40))"
    sleep 0.3
    xwininfo -id "$win" | awk -v x="$left" -v y="$top" -v m="$mode" '
        BEGIN {split(m, wh, "x")}
        /Absolute upper-left X:/ {cx=$NF+400}
        /Absolute upper-left Y:/ {cy=$NF+225}
        END {exit !(cx>=x && cx<x+wh[1] && cy>=y && cy<y+wh[2])}' || die "window missed test output"
    disabled=true
    xrandr --output "$output" --off
    xrandr --query | awk -v o="$output" '$1==o && $3 !~ /[0-9]+x[0-9]+/ {off=1} END {exit !off}' || die "output still active"
    sleep 0.3
    restore_output
    timeout 5 xdotool windowactivate --sync "$win"
    timeout 5 xdotool windowsize --sync "$win" 960 540
    readback "display recovery $n" 960x540
done
stop_player
echo '[Causal] 10/10 minimize/resume and 10/10 display-loss recoveries, zero validation errors'
