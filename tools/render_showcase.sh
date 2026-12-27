#!/bin/bash
# Native macOS release capture. Run without arguments for all 47 files.
# --only features and --only sizzle use the existing style movies.
# Set CAPTION_FFMPEG to an FFmpeg with drawtext (e.g. Homebrew ffmpeg-full).
set -euo pipefail
export PATH="$HOME/.blood/bin:/opt/homebrew/bin:$HOME/.local/bin:$PATH"
cd "$(dirname "$0")/.."

lab=.myaku/bin/myaku-lab-showcase
media=showcase/media
styles=$media/styles
features=$media/features
compare=$media/compare
reel=$media/myaku_sizzle_reel.mp4
qa=/tmp/s10_3b_qa
size=(--width 1920 --height 1080)
# Slug, scene, ticks, poster tick and optional camera override.
style_list=(
    'coastal_outpost outpost3d 480 310 outpost3d_showcase'
    'desert_canyon outpost3d_arid 480 460'
    'cyberpunk_neon cyberpunk3d 480 240'
    'dark_dungeon dungeon3d 480 240'
    'cozy_isometric cozy_iso3d 480 295'
    'stylized_shrine courtyard_stylized3d 480 240'
    'pixel_radiance_2d arcane_library2d 360 180 none'
    'pixel_platformer_2d platformer2d 480 324 none'
    'topdown_rpg_2d topdown_rpg2d 480 314 none'
    'neon_arcade_2d neon2d 420 229 neon2d_showcase'
    'physics_diorama physics_diorama3d 420 98'
)
tiles=(
    01_build_3d_worlds 02_make_2d_games 03_setup_physics 04_light_a_scene
    05_integrate_pathfinding 06_create_visual_effects 07_animate_characters
    08_make_3d_models 09_build_game_uis 10_create_cinematic_cameras
    11_build_multiplayer 12_playtest_and_debug 13_record_gameplay_clips
)

render_style() {
    local slug scene ticks poster cam
    read -r slug scene ticks poster cam <<< "$1"
    local args=("${size[@]}")
    if [[ $cam != none ]]; then args+=(--cam "scenes/cams/${cam:-$scene}.cam.json"); fi
    "$lab" capture-10 "$styles/$slug.png" --scene "scenes/$scene.json" --ticks "$poster" "${args[@]}"
    "$lab" record "scenes/$scene.json" --ticks "$ticks" --fps 60 --out "$styles/$slug.mp4" "${args[@]}"
}

native_feature() {
    local base=$features/${tiles[$1-1]} kind=$2 ticks=$3
    shift 3
    "$lab" feature-clip "$kind" --ticks "$ticks" --fps 60 "${size[@]}" \
        --out "$base.mp4" --poster "$base.png" "$@"
}

render_native_features() {
    native_feature 4 lighting-buildup 480 --export-compare-dir "$compare"
    native_feature 5 nav-pathfinding 360
    native_feature 7 character-ik 360
    native_feature 8 asset-turntable 360
    native_feature 9 game-ui 360
    native_feature 11 multiplayer 360
    native_feature 12 playtest-debug 360
}

fail() { echo "showcase: $*" >&2; exit 1; }
ff() { ffmpeg -nostdin -hide_banner -loglevel error -y "$@"; }

# Some Homebrew ffmpeg builds omit FreeType. Only the small caption overlays
# need drawtext. Use ffmpeg-full or the pinned arm64 binary if uv is available.
font=/System/Library/Fonts/Helvetica.ttc
caption_setup() {
    [[ -r $font ]] || fail "missing $font"
    caption_ff=${CAPTION_FFMPEG:-ffmpeg}
    if ! "$caption_ff" -hide_banner -filters | grep ' drawtext ' >/dev/null; then
        if [[ -x /opt/homebrew/opt/ffmpeg-full/bin/ffmpeg ]]; then
            caption_ff=/opt/homebrew/opt/ffmpeg-full/bin/ffmpeg
        elif command -v uv >/dev/null; then
            caption_ff=$(uv run --no-project --with imageio-ffmpeg==0.8.2 python -c \
                'import imageio_ffmpeg as f; print(f.get_ffmpeg_exe())')
        fi
    fi
    "$caption_ff" -hide_banner -filters | grep ' drawtext ' >/dev/null ||
        fail 'set CAPTION_FFMPEG to an FFmpeg build with drawtext'
}

# Rasterize each lower third once at double density. The alpha mask only
# rounds the corners of the backing plate. The picture stays at native size.
caption() {
    local output=$1 width=$2 title=$3 detail=${4:-} height=62
    local text="drawtext=fontfile=$font:fontcolor=white:x=44:y_align=baseline"
    local lines="$text:fontsize=52:y=80:text='$title'"
    if [[ -n $detail ]]; then
        height=98
        lines="$text:fontsize=68:y=84:text='$title',$text:fontcolor=0x8de9d9:fontsize=46:y=156:text='$detail'"
    fi
    local mask="clip(26-hypot(max(abs(X-W/2)-W/2+26,0),max(abs(Y-H/2)-H/2+26,0)),0,1)"
    "$caption_ff" -v error -nostdin -y -f lavfi -i "color=0x07111b@0.82:s=$((width*2))x$((height*2)),format=rgba" \
        -vf "$lines,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='alpha(X,Y)*$mask',scale=$width:$height:flags=lanczos" \
        -frames:v 1 -update 1 "$output"
}

bt709='scale=out_color_matrix=bt709,setparams=colorspace=bt709:color_primaries=bt709:color_trc=bt709'
overlay='overlay=x=48:y=H-h-48'
encode=(-c:v libx264 -crf 20 -preset medium -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709
        -color_trc bt709 -r 60 -c:a aac -b:a 160k -movflags +faststart)

# Each pair is a style and an in-point in seconds. Trim decoded sound to
# the same boundaries as video so AAC packet padding never shifts a cut.
montage() {
    local id=$1 seconds=$2 poster=$3 width=$4 title=$5
    local base=$features/${tiles[id-1]}
    shift 5
    local i=0 graph='' streams='' video audio
    local inputs=()
    while (( $# )); do
        inputs+=(-ss "$2" -t "$seconds" -i "$styles/$1.mp4")
        graph+="[$i:v]setpts=PTS-STARTPTS[v$i];"
        graph+="[$i:a]apad,atrim=duration=$seconds,asetpts=N/SR/TB[a$i];"
        streams+="[v$i][a$i]"
        i=$((i+1))
        shift 2
    done
    if [[ $id == 1 ]]; then
        # A 24-frame wipe centered on 3s. Both sources run on the same clock.
        graph+='[v0][v1]xfade=transition=wipeleft:duration=0.4:offset=2.8,format=yuv420p[picture];'
        graph+='[a0][a1]acrossfade=d=0.4[sound];'
    else
        graph+="$streams concat=n=$i:v=1:a=1[picture][sound];"
    fi
    video='[picture]'
    audio='[sound]'
    if [[ -n $title ]]; then
        caption "$tmp/label.png" "$width" "$title"
        inputs+=(-i "$tmp/label.png")
        graph+="${video}[$i]${overlay}[labelled];"
        video='[labelled]'
    fi
    ff "${inputs[@]}" -filter_complex "$graph$video${bt709}[out]" -map '[out]' -map "$audio" \
        "${encode[@]}" "$tmp/movie.mp4"
    ff -ss "$poster" -i "$tmp/movie.mp4" -frames:v 1 -update 1 "$base.png"
    mv "$tmp/movie.mp4" "$base.mp4"
}

render_montages() {
    montage 1 3.2 4.5 676 'outpost3d -> outpost3d_arid  |  Data-Only Biome Swap' coastal_outpost 0 desert_canyon 2.8
    montage 2 1.5 0.9 760 '2D Platformer -> Top-Down ARPG -> Radiance GI -> Neon 2D' pixel_platformer_2d 4.5 topdown_rpg_2d 4.5 pixel_radiance_2d 0 neon_arcade_2d 3
    montage 3 7 1.65 808 'phys3 Soft-Step + CCD + XPBD Cloth  |  myaku why-3d --collapse' physics_diorama 0
    montage 6 1.5 2.2 0 '' coastal_outpost 5.2 cyberpunk_neon 3 dark_dungeon 5.5 neon_arcade_2d 2.5
    montage 10 2 3 0 '' cyberpunk_neon 0.5 stylized_shrine 3.5 cozy_isometric 3.75
    montage 13 2 0.8 682 'myaku record --fps 60 --bt709  |  H.264 + Synced Audio' coastal_outpost 0.25 cyberpunk_neon 4 cozy_isometric 4
}

render_sizzle() {
    local inputs=() graph='' streams='' i=0 slug start width title detail
    "$lab" sizzle-audio --duration-s 54 --bpm 120 --out "$tmp/sizzle_score.wav"
    # Six seconds = three bars at 120 BPM. Preserve the authored camera
    # cuts inside each chapter, including the initial CCD strike in the finale.
    while IFS='|' read -r slug start width title detail; do
        caption "$tmp/$i.png" "$width" "$title" "$detail"
        inputs+=(-ss "$start" -t 6 -i "$styles/$slug.mp4" -i "$tmp/$i.png")
        graph+="[$i:v][$((i+1)):v]$overlay,trim=end_frame=360,setpts=PTS-STARTPTS[v$i];"
        streams+="[v$i]"
        i=$((i+2))
    done <<'CHAPTERS'
coastal_outpost|0.5|298|Coastal Outpost|Atmospheric Outdoor 3D
cyberpunk_neon|1|380|Cyberpunk Neon|Wet Clearcoat & Karis Bloom 3D
dark_dungeon|2|338|Dark Dungeon|ARPG Torch Chiaroscuro 3D
cozy_isometric|1|316|Cozy Isometric|Orthographic Miniature 3D
stylized_shrine|1.5|344|Stylized Sky-Shrine|Hybrid Ink-Outlined 3D
pixel_radiance_2d|0|408|Arcane Library|Pixel-Art 2D Radiance Cascades GI
neon_arcade_2d|0.5|280|Neon Arcade|High-Contrast HDR 2D
desert_canyon|2|320|Desert Canyon|Data-Only Biome Swap 3D
physics_diorama|0|384|Physics Diorama|CCD Soft-Step & XPBD Cloth 3D
CHAPTERS
    graph+="$streams concat=n=9:v=1:a=0,fade=in:s=0:n=24,fade=out:s=3192:n=48,${bt709}[out]"
    ff "${inputs[@]}" -i "$tmp/sizzle_score.wav" -filter_complex "$graph" \
        -map '[out]' -map "$i:a" "${encode[@]}" "$tmp/movie.mp4"
    mv "$tmp/movie.mp4" "$reel"
}

verify_movie() {
    local file=$1 frames=$2 peak
    [[ -s $file ]] || fail "missing $file"
    # Check real root atom order, ignoring four-character strings in payloads.
    ffprobe -v trace -show_entries stream=codec_name,width,height,pix_fmt,color_space,color_primaries,color_transfer,avg_frame_rate,r_frame_rate,duration,nb_frames \
        -of default "$file" >"$tmp/probe" 2>"$tmp/atoms" || fail "cannot probe $file"
    awk "/type:'moov' parent:'root'/ { movie=NR }
         /type:'mdat' parent:'root'/ && !data { data=NR }
         END { exit !(movie && movie<data) }" "$tmp/atoms" || fail "missing faststart: $file"
    awk -F= -v n="$frames" '
        /^\[STREAM\]/ { stream++ }
        stream==1 { v[$1]=$2 }
        stream==2 { a[$1]=$2 }
        END {
            exit !(stream==2 && v["codec_name"]=="h264" && a["codec_name"]=="aac" &&
                v["width"]==1920 && v["height"]==1080 && v["pix_fmt"]=="yuv420p" &&
                v["color_space"]=="bt709" && v["color_primaries"]=="bt709" && v["color_transfer"]=="bt709" &&
                v["r_frame_rate"]=="60/1" && v["avg_frame_rate"]=="60/1" && v["nb_frames"]==n &&
                v["duration"]==n/60 && a["duration"]>=n/60-0.025 && a["duration"]<=n/60+0.025)
        }' "$tmp/probe" || { cat "$tmp/probe" >&2; fail "invalid streams or duration: $file"; }
    # Decode both streams to catch damaged or short payloads as well as silence.
    ffmpeg -nostdin -hide_banner -nostats -xerror -i "$file" -vf blackdetect=d=0.1:pix_th=0.02 \
        -af volumedetect -progress "$tmp/progress" -f null - 2>"$tmp/decode" ||
        { tail "$tmp/decode" >&2; fail "decode failed: $file"; }
    [[ $(awk -F= '/^frame=/{n=$2} END{print n}' "$tmp/progress") == "$frames" ]] || fail "short decode: $file"
    if grep -q black_start "$tmp/decode"; then fail "black interval: $file"; fi
    peak=$(awk '/max_volume:/ {print $(NF-1)}' "$tmp/decode")
    awk -v p="$peak" 'BEGIN { exit !(p ~ /^-?[0-9]+[.][0-9]+$/ && p+0 > -25) }' || fail "quiet audio: $file ($peak dB)"
    printf 'PASS %s %d bytes %ds %d frames H.264 1080p60 yuv420p BT.709 faststart AAC peak=%s dB\n' \
        "$file" "$(wc -c < "$file")" "$((frames/60))" "$frames" "$peak"
}

verify_png() {
    local file=$1
    [[ $(ffprobe -v error -show_entries stream=codec_name,width,height -of csv=p=0 "$file") == png,1920,1080 ]] ||
        fail "invalid PNG format: $file"
    [[ $(tail -c 12 "$file" | od -An -tx1 | tr -d ' \n') == 0000000049454e44ae426082 ]] || fail "truncated PNG: $file"
    ff -xerror -err_detect crccheck+explode -i "$file" -vf 'format=yuv444p,signalstats,metadata=print:file=-' -f null - |
        awk -F= '/\.YLOW=/ {lo=$2} /\.YHIGH=/ {hi=$2} END {exit !(lo!="" && hi-lo>3)}' ||
        fail "blank or damaged PNG: $file"
    printf 'PASS %s %d bytes PNG 1920x1080\n' "$file" "$(wc -c < "$file")"
}

grid() {
    local name=$1 layout=$2 pixels=$3 i=0
    shift 3
    # Normalize RGB and RGBA before tiling the mixed native and montage posters.
    for file in "$@"; do
        ff -i "$file" -vf "scale=$pixels,format=rgb24" -frames:v 1 -update 1 "$tmp/$name-$i.png"
        i=$((i+1))
    done
    ff -i "$tmp/$name-%d.png" -vf "tile=$layout:nb_frames=$i:padding=2" -frames:v 1 -update 1 "$qa/${name}_grid.png"
}

verify() {
    local spec slug ticks base frames
    local posters=() previews=()
    for spec in "${style_list[@]}"; do
        read -r slug _ ticks _ <<< "$spec"
        verify_movie "$styles/$slug.mp4" "$ticks"
        verify_png "$styles/$slug.png"
        posters+=("$styles/$slug.png")
    done
    for slug in "${tiles[@]}"; do
        base=$features/$slug
        case $slug in
            03_*) frames=420 ;;
            04_*) frames=480 ;;
            *) frames=360 ;;
        esac
        verify_movie "$base.mp4" "$frames"
        verify_png "$base.png"
        previews+=("$base.png")
    done
    verify_png "$compare/courtyard_flat_0_7.png"
    verify_png "$compare/courtyard_full_7_7.png"
    verify_movie "$reel" 3240
    mkdir -p "$qa"
    grid styles 4x3 512:288 "${posters[@]}"
    grid features 4x4 384:216 "${previews[@]}"
    ff -i "$reel" -vf "select='eq(mod(n,360),180)',scale=512:288,tile=3x3:padding=2" \
        -frames:v 1 -update 1 "$qa/sizzle_grid.png"
    echo "Verified 25 movies and 26 stills. QA grids in $qa"
}

mode=all
if (( $# == 1 )) && [[ $1 == --verify ]]; then
    mode=verify
elif (( $# == 2 )) && [[ $1 == --only && $2 =~ ^(styles|features|sizzle|verify)$ ]]; then
    mode=$2
elif (( $# )); then
    fail 'usage: tools/render_showcase.sh [--only styles|features|sizzle|verify | --verify]'
fi
tmp=$(mktemp -d /tmp/myaku-showcase.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
if [[ $mode == verify ]]; then verify; exit 0; fi
if [[ $mode != styles ]]; then caption_setup; fi
mkdir -p .myaku/bin "$styles" "$features" "$compare"
blood build --release apps/lab -o "$lab"
if [[ $mode == all || $mode == styles ]]; then
    for spec in "${style_list[@]}"; do render_style "$spec"; done
fi
if [[ $mode == all || $mode == features ]]; then
    render_native_features
    render_montages
fi
if [[ $mode == all || $mode == sizzle ]]; then render_sizzle; fi
if [[ $mode == all ]]; then verify; fi
