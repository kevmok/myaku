#!/bin/bash
# Native macOS release capture. Run without arguments for the full gallery.
# --only features and --only sizzle use the existing style movies.
# --only motion refreshes the walking and duel films, their edits and site copies.
# --only crossing renders Lantern Crossing and its two phone cameras.
# --only web packages the gallery masters and renders the site's extra takes.
# Full site exports need jq, cwebp and caption support. No mode deploys.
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
# Slug, scene, ticks, poster tick, optional camera and optional gait.
walking=(
    'coastal_outpost outpost3d 480 227 outpost3d_showcase natural'
    'desert_canyon outpost3d_arid 480 255 outpost3d_arid tired'
    'cyberpunk_neon cyberpunk3d 480 310 cyberpunk3d brisk'
    'dark_dungeon dungeon3d 480 377 dungeon3d sneak'
    'cozy_isometric cozy_iso3d 480 147 cozy_iso3d stroll'
    'stylized_shrine courtyard_stylized3d 480 249 courtyard_stylized3d proud'
)
style_list=(
    "${walking[@]}"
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
    11_build_multiplayer 12_playtest_and_debug 13_record_gameplay_clips 14_shrine_duel
    15_the_gate_test 16_lantern_crossing
)

render_style() {
    local slug scene ticks poster cam gait
    read -r slug scene ticks poster cam gait <<< "$1"
    local args=("${size[@]}")
    if [[ $cam != none ]]; then args+=(--cam "scenes/cams/${cam:-$scene}.cam.json"); fi
    if [[ -n $gait ]]; then args+=(--gait "$gait"); fi
    "$lab" capture-10 "$styles/$slug.png" --scene "scenes/$scene.json" --ticks "$poster" "${args[@]}"
    "$lab" record "scenes/$scene.json" --ticks "$ticks" --fps 60 --out "$styles/$slug.mp4" "${args[@]}"
}

native_feature() {
    local base=$features/${tiles[$1-1]} kind=$2 ticks=$3
    shift 3
    "$lab" feature-clip "$kind" --ticks "$ticks" --fps 60 "${size[@]}" \
        --out "$base.mp4" --poster "$base.png" "$@"
}

render_motion_features() {
    native_feature 14 shrine-duel 360
    native_feature 15 gate-test 960
    native_feature 16 lantern-crossing 720
    native_feature 7 character-slope 360
    native_feature 8 explorer-turntable 360
}

render_native_features() {
    render_motion_features
    native_feature 4 lighting-buildup 480 --export-compare-dir "$compare"
    native_feature 5 nav-pathfinding 360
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
# Optional fifth argument sets the final label size (width:height).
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
        -vf "$lines,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='alpha(X,Y)*$mask',scale=${5:-$width:$height}:flags=lanczos" \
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

render_motion_montages() {
    montage 1 3.2 4.5 676 'outpost3d -> outpost3d_arid  |  Data-Only Biome Swap' coastal_outpost 0 desert_canyon 2.8
    montage 6 1.5 2.2 0 '' coastal_outpost 5.2 cyberpunk_neon 3 dark_dungeon 5.5 neon_arcade_2d 2.5
    montage 10 2 3 0 '' cyberpunk_neon 0.5 stylized_shrine 3.5 cozy_isometric 3.75
    montage 13 2 0.8 640 'myaku-lab record --fps 60  |  H.264 + Synced Audio' coastal_outpost 3 cyberpunk_neon 3.25 cozy_isometric 4
}

render_montages() {
    render_motion_montages
    montage 2 1.5 0.9 760 '2D Platformer -> Top-Down ARPG -> Radiance GI -> Neon 2D' pixel_platformer_2d 4.5 topdown_rpg_2d 4.5 pixel_radiance_2d 0 neon_arcade_2d 3
    montage 3 7 1.65 808 'phys3 Soft-Step + CCD + XPBD Cloth  |  myaku why-3d --collapse' physics_diorama 0
}

render_sizzle() {
    local inputs=() graph='' streams='[v0]' i=3 slug start width title detail
    "$lab" sizzle-audio --duration-s 54 --bpm 120 --out "$tmp/sizzle_score.wav"
    # Match the warden's downswing in daylight to the low parry at night.
    # Bring the rain in 18 frames early. Only the bridge strike should sound.
    local cut=153 parry=322 lead=18 samples=$((48000 / 60))
    local end=$((parry + 360 - cut))
    caption "$tmp/0.png" 338 'Shrine Duel' 'From the gate to the bridge'
    inputs+=(-i "$features/14_shrine_duel.mp4" -i "$features/16_lantern_crossing.mp4" -i "$tmp/0.png")
    graph+="[0:v]trim=end_frame=$cut,setpts=PTS-STARTPTS[day];"
    graph+="[1:v]trim=start_frame=$parry:end_frame=$end,setpts=PTS-STARTPTS[night];"
    graph+="[day][night]concat=n=2:v=1:a=0[fight];[fight][2:v]${overlay}[v0];"
    graph+="[0:a]atrim=end_sample=$((cut*samples))[shrine];"
    graph+="[1:a]atrim=start_sample=$(((parry-lead)*samples)):end_sample=$((end*samples)),asetpts=N/SR/TB[bridge];"
    graph+="[shrine][bridge]acrossfade=ns=$((lead*samples)),afade=t=out:st=5.5:d=0.5[duel];"
    # Six seconds = three bars at 120 BPM. Preserve the authored camera
    # cuts inside each chapter, including the initial CCD strike in the finale.
    while IFS='|' read -r slug start width title detail; do
        caption "$tmp/$i.png" "$width" "$title" "$detail"
        inputs+=(-ss "$start" -t 6 -i "$styles/$slug.mp4" -i "$tmp/$i.png")
        graph+="[$i:v][$((i+1)):v]$overlay,trim=end_frame=360,setpts=PTS-STARTPTS[v$i];"
        streams+="[v$i]"
        i=$((i+2))
    done <<'CHAPTERS'
cyberpunk_neon|1|380|Cyberpunk Neon|Wet Clearcoat & Karis Bloom 3D
dark_dungeon|2|338|Dark Dungeon|ARPG Torch Chiaroscuro 3D
cozy_isometric|1|316|Cozy Isometric|Orthographic Miniature 3D
coastal_outpost|0.5|298|Coastal Outpost|Atmospheric Outdoor 3D
pixel_radiance_2d|0|408|Arcane Library|Pixel-Art 2D Radiance Cascades GI
neon_arcade_2d|0.5|280|Neon Arcade|High-Contrast HDR 2D
desert_canyon|2|320|Desert Canyon|Data-Only Biome Swap 3D
physics_diorama|0|384|Physics Diorama|CCD Soft-Step & XPBD Cloth 3D
CHAPTERS
    graph+="$streams concat=n=9:v=1:a=0,fade=in:s=0:n=24,fade=out:s=3192:n=48,${bt709}[out];"
    graph+="[$i:a][duel]amix=inputs=2:duration=first:normalize=0:weights='0.9 0.8',alimiter=limit=0.96:level=0:latency=1[mix]"
    ff "${inputs[@]}" -i "$tmp/sizzle_score.wav" -filter_complex "$graph" \
        -map '[out]' -map '[mix]' "${encode[@]}" "$tmp/movie.mp4"
    mv "$tmp/movie.mp4" "$reel"
}

# The site streams full-resolution gallery clips on demand. Autoplay loops
# use smaller encodes. Keep every on-demand movie under the site asset limit.
web=site/public/media
# With a bitrate cap, parallel x264 encoders can change the file length
# between runs. Keep the generated byte-range index stable on repeat exports.
web_encoder=(-c:v libx264 -threads:v 1 -pix_fmt yuv420p -movflags +faststart)

web_poster() {
    cwebp -quiet -resize 1280 720 -q 84 "$1.png" -o "$web/$2.webp"
}

web_loop() {
    local audio=(-an)
    if [[ $2 != hero_* ]]; then audio=(-c:a copy); fi
    ff -i "$1.mp4" "${@:3}" -vf 'scale=1280:720:flags=lanczos' "${web_encoder[@]}" \
        -crf 22 -maxrate 2700k -bufsize 4M \
        "${audio[@]}" "$web/demos/$2.mp4"
}

render_walk_pair() {
    local baked=$1 gait=$2 out=$3
    caption "$tmp/before.png" 176 'Baked clips' '' -2:100
    caption "$tmp/after.png" 264 '0.3 procedural gait' '' -2:100
    # The cameras track the hips on the same tick. Keep the center 960 pixels
    # from each native frame, with a single set of footfalls from the new take.
    local split='[0:v]crop=960:1080[l];[1:v]crop=960:1080[r];[l][r]hstack,drawbox=x=958:w=4:h=ih:c=0x07111b@0.85:t=fill[both];'
    split+="[both][2:v]overlay=26:24[left];[left][3:v]overlay=986:24,${bt709}[out]"
    ff -i "$baked.mp4" -i "$gait.mp4" -i "$tmp/before.png" -i "$tmp/after.png" \
        -filter_complex "$split" -map '[out]' -map 1:a "${encode[@]}" "$out.mp4"
    ff -i "$out.mp4" -vf 'select=eq(n\,249)' -frames:v 1 -update 1 "$out.png"
}

# Keep the camera, world speed and tick identical within each before/after pair.
# Scene changes live in scratch files so the playable worlds stay intact.
render_comparisons() {
    local day=$tmp/day.json bridge=scenes/cams/cozy_bridge.cam.json
    local garden=(--gait stroll --cam "$bridge" --speed-mps 1.82)
    local lanterns=(--gait stroll --cam "$tmp/lanterns.cam.json" --speed-mps 1.55)
    local take=(--ticks 240 --fps 60 "${size[@]}")
    jq '.presentation.hero_route = .presentation.hero_route[2:]' scenes/cozy_iso3d.json > "$day"
    # The bridge is raised. Leave room under the lower lintel for the larger hood.
    jq '.presentation.hero_scale *= 1.85 |
        .entities += [{id:"meadow_gate",kind:"static",shape:"box",surface_id:"surface.oak",visual_only:true,
            x:5.08,y:0.06,z:3.65,scale_y:1.145,qy:0.70710678,qw:0.70710678,
            mesh_path:"assets/showcase/stylized/shrine_torii.glb"}]' "$day" > "$tmp/gate.json"
    jq '.sky_hdr.hdr_path = "assets/outdoor/sky_twilight.hdr" |
        .sky_hdr.exposure_scale = 0.58 | .sky_hdr.sun_tint = [0.56,0.48,1] |
        .sun_intensity = 0.4 | .presentation.sun_color = [0.38,0.45,1] |
        .presentation.ibl_strength = 0.54 | .presentation.fog_color = [0.10,0.14,0.32] |
        .render_settings.fog_density = 0.017 | .render_settings.bloom_intensity = 0.32 |
        .render_settings.bloom_threshold = 1.14 | .lights[].intensity *= 2.6' "$day" > "$tmp/twilight.json"
    jq '.shots[0] |= (.kind.orbit.azimuth.keys[1].value = 46 | .kind.orbit.elevation.keys[1].value = 26 |
        .kind.around.track.keys[1] = {tick:240,x:2.15,y:1.62,z:2.34})' "$bridge" > "$tmp/lanterns.cam.json"
    "$lab" record "$day" "${garden[@]}" "${take[@]}" --out "$tmp/resize_before.mp4"
    "$lab" record "$tmp/gate.json" "${garden[@]}" "${take[@]}" --out "$tmp/resize_after.mp4"
    "$lab" record "$day" "${lanterns[@]}" "${take[@]}" --out "$tmp/twilight_before.mp4"
    "$lab" record "$tmp/twilight.json" "${lanterns[@]}" "${take[@]}" --out "$tmp/twilight_after.mp4"

    local tower=scenes/physics_diorama3d.json rail=scenes/cams/physics_diorama3d.cam.json
    jq '(.entities[] | select(.id | startswith("block_t0_"))).mass = 45' "$tower" > "$tmp/braced.json"
    "$lab" record "$tower" --cam "$rail" "${take[@]}" --out "$tmp/tower_before.mp4"
    "$lab" record "$tmp/braced.json" --cam "$rail" "${take[@]}" --out "$tmp/tower_after.mp4"
}

render_crossing_phones() {
    "$lab" feature-clip lantern-crossing --width 1080 --height 1920 \
        --out "$tmp/lantern-tall.mp4" --poster "$tmp/lantern-tall.png"
    "$lab" feature-clip lantern-crossing --width 720 --height 1536 --ticks 360 \
        --out "$tmp/bridge-opener.mp4" --poster "$tmp/bridge-opener.png"
}

render_web_takes() {
    render_comparisons
    # The gallery tracks the outpost route. Both sides of the comparison
    # need the same climb camera, pace and cut points.
    "$lab" feature-clip character-baked "${size[@]}" --out "$tmp/baked.mp4" --poster "$tmp/baked.png"
    "$lab" feature-clip character-ik "${size[@]}" --out "$tmp/gait.mp4" --poster "$tmp/gait.png"
    "$lab" feature-clip asset-turntable "${size[@]}" --out "$tmp/warden.mp4" --poster "$tmp/warden.png"
    "$lab" feature-clip shrine-duel --width 720 --height 1536 --out "$tmp/portrait.mp4" --poster "$tmp/portrait.png"
    "$lab" feature-clip gate-test --width 1080 --height 1920 --out "$tmp/gate-portrait.mp4" --poster "$tmp/gate-portrait.png"
    render_crossing_phones
}

crossing_movie() {
    local file=$1 dest=$2 width=$3 height=$4
    if (( $(wc -c < "$file") > 25*1024*1024 )); then
        ff -i "$file" "${web_encoder[@]}" -crf 19 -maxrate 14800k -bufsize 10M -c:a copy "$dest"
    else
        cp "$file" "$dest"
    fi
    verify_movie "$dest" 720 "$width" "$height"
}

export_crossing() {
    local base=$features/16_lantern_crossing
    # The rain moves across every frame. Preserve detail in the dark armor
    # without increasing the download for the default shrine opener.
    local rain=(-an "${web_encoder[@]}" -preset slow -crf 20 -maxrate 4550k -bufsize 7M
        -x264-params aq-mode=3:aq-strength=0.75)
    mkdir -p "$web"/{features,demos}
    crossing_movie "$base.mp4" "$web/features/16_lantern_crossing.mp4" 1920 1080
    crossing_movie "$tmp/lantern-tall.mp4" "$web/demos/crossing_portrait.mp4" 1080 1920
    web_poster "$base" features/16_lantern_crossing
    cwebp -quiet -resize 720 1280 -q 84 "$tmp/lantern-tall.png" -o "$web/demos/crossing_portrait.webp"
    ff -i "$base.mp4" -frames:v 360 -vf 'scale=1280:720:flags=lanczos' "${rain[@]}" \
        "$web/demos/hero_bridge_web.mp4"
    verify_movie "$tmp/bridge-opener.mp4" 360 720 1536
    ff -i "$tmp/bridge-opener.mp4" "${rain[@]}" \
        "$web/demos/hero_bridge_portrait.mp4"
    cwebp -quiet -q 84 "$tmp/bridge-opener.png" -o "$web/demos/hero_bridge_portrait.webp"
}

export_motion() {
    local slug spec path pair tick suffix
    mkdir -p "$web"/{styles,features,demos,compare}
    for spec in "${style_list[@]}"; do
        read -r slug _ <<< "$spec"
        cp "$styles/$slug.mp4" "$web/styles/"
        web_poster "$styles/$slug" "styles/$slug"
    done
    for slug in "${tiles[@]}"; do
        if [[ $slug == 16_lantern_crossing ]]; then continue; fi
        cp "$features/$slug.mp4" "$web/features/"
        web_poster "$features/$slug" "features/$slug"
    done
    export_crossing
    for slug in courtyard_flat_0_7 courtyard_full_7_7; do
        cwebp -quiet -q 88 "$compare/$slug.png" -o "$web/compare/$slug.webp"
    done
    for pair in 'resize 222' 'twilight 171' 'tower 119'; do
        read -r slug tick <<< "$pair"
        for suffix in before after; do
            path=${slug}_$suffix
            web_loop "$tmp/$path" "$path"
            ff -i "$tmp/$path.mp4" -vf "select=eq(n\,$tick)" -frames:v 1 -update 1 "$tmp/$path.png"
            web_poster "$tmp/$path" "demos/$path"
        done
    done
    web_loop "$features/14_shrine_duel" hero_duel_web
    web_loop "$styles/cozy_isometric" hero_cozy_web
    web_loop "$styles/cyberpunk_neon" hero_cyber_web
    web_loop "$styles/pixel_platformer_2d" hero_shrine2d_web
    ff -i "$tmp/portrait.mp4" -an "${web_encoder[@]}" -crf 22 -maxrate 2700k -bufsize 4M \
        "$web/demos/hero_duel_portrait.mp4"
    cwebp -quiet -q 84 "$tmp/portrait.png" -o "$web/demos/hero_duel_portrait.webp"
    verify_movie "$tmp/gate-portrait.mp4" 960 1080 1920
    cp "$tmp/gate-portrait.mp4" "$web/demos/gate_portrait.mp4"
    cwebp -quiet -resize 720 1280 -q 84 "$tmp/gate-portrait.png" -o "$web/demos/gate_portrait.webp"
    web_loop "$tmp/baked" walk_before
    web_loop "$tmp/gait" walk_after
    web_poster "$tmp/baked" demos/walk_before
    web_poster "$tmp/gait" demos/walk_after
    cp "$tmp/warden.mp4" "$web/demos/"
    web_poster "$tmp/warden" demos/warden
    render_walk_pair "$tmp/baked" "$tmp/gait" "$tmp/walk_pair"
    verify_movie "$tmp/walk_pair.mp4" 360
    cp "$tmp/walk_pair.mp4" "$web/demos/"
    web_poster "$tmp/walk_pair" demos/walk_pair
    export_sizzle
}

export_sizzle() {
    ff -i "$reel" "${web_encoder[@]}" -crf 20 -maxrate 3150k -bufsize 5M \
        -c:a copy "$web/myaku_sizzle_reel.mp4"
}

index_media() {
    local path bytes
    # Don't replace the full byte-range index with a partial checkout.
    if [[ $mode == crossing ]]; then
        while read -r path; do
            if [[ ! -s site/public$path ]]; then
                echo "Bridge media exported. Run --only web to populate the rest of the site and rebuild the byte-range index."
                return
            fi
        done < <(awk -F '"' '/\.mp4"/ {print $2}' site/src/media-sizes.ts)
    fi
    # The Workers assets binding can omit Content-Length on a range request.
    {
        echo '// Generated from site/public/media/**/*.mp4'
        echo 'export const MP4_SIZES: Record<string, number> = {'
        find "$web" -type f -name '*.mp4' | LC_ALL=C sort | while read -r path; do
            bytes=$(wc -c < "$path" | tr -d ' ')
            (( bytes > 0 && bytes <= 25*1024*1024 )) || fail "invalid site asset size: $path ($bytes)"
            printf '  "%s": %s,\n' "${path#site/public}" "$bytes"
        done
        echo '};'
    } > "$tmp/media-sizes.ts"
    mv "$tmp/media-sizes.ts" site/src/media-sizes.ts
}

verify_movie() {
    local file=$1 frames=$2 width=${3:-1920} height=${4:-1080} peak
    [[ -s $file ]] || fail "missing $file"
    # Check real root atom order, ignoring four-character strings in payloads.
    ffprobe -v trace -show_entries stream=codec_name,width,height,pix_fmt,color_space,color_primaries,color_transfer,avg_frame_rate,r_frame_rate,duration,nb_frames \
        -of default "$file" >"$tmp/probe" 2>"$tmp/atoms" || fail "cannot probe $file"
    awk "/type:'moov' parent:'root'/ { movie=NR }
         /type:'mdat' parent:'root'/ && !data { data=NR }
         END { exit !(movie && movie<data) }" "$tmp/atoms" || fail "missing faststart: $file"
    awk -F= -v n="$frames" -v width="$width" -v height="$height" '
        /^\[STREAM\]/ { stream++ }
        stream==1 { v[$1]=$2 }
        stream==2 { a[$1]=$2 }
        END {
            exit !(stream==2 && v["codec_name"]=="h264" && a["codec_name"]=="aac" &&
                v["width"]==width && v["height"]==height && v["pix_fmt"]=="yuv420p" &&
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
    printf 'PASS %s %d bytes %ds %d frames H.264 %dx%d 60 fps yuv420p BT.709 faststart AAC peak=%s dB\n' \
        "$file" "$(wc -c < "$file")" "$((frames/60))" "$frames" "$width" "$height" "$peak"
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
            15_*) frames=960 ;;
            16_*) frames=720 ;;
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
    echo "Verified 28 movies and 29 stills. QA grids in $qa"
}

mode=all
if (( $# == 1 )) && [[ $1 == --verify ]]; then
    mode=verify
elif (( $# == 2 )) && [[ $1 == --only && $2 =~ ^(styles|features|sizzle|motion|crossing|web|verify)$ ]]; then
    mode=$2
elif (( $# )); then
    fail 'usage: tools/render_showcase.sh [--only styles|features|sizzle|motion|crossing|web|verify | --verify]'
fi
tmp=$(mktemp -d /tmp/myaku-showcase.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
if [[ $mode == verify ]]; then verify; exit 0; fi
if [[ $mode != styles && $mode != crossing ]]; then caption_setup; fi
if [[ $mode == motion || $mode == web ]]; then
    for tool in cwebp jq; do command -v "$tool" >/dev/null || fail "install $tool for website exports"; done
fi
if [[ $mode == crossing ]]; then command -v cwebp >/dev/null || fail "install cwebp for website exports"; fi
mkdir -p .myaku/bin "$styles" "$features" "$compare"
blood build --release apps/lab -o "$lab"
if [[ $mode == all || $mode == styles ]]; then
    for spec in "${style_list[@]}"; do render_style "$spec"; done
fi
if [[ $mode == all || $mode == features ]]; then
    render_native_features
    render_montages
fi
if [[ $mode == motion ]]; then
    render_motion_features
    for spec in "${walking[@]}"; do render_style "$spec"; done
    render_motion_montages
fi
if [[ $mode == all || $mode == sizzle || $mode == motion ]]; then render_sizzle; fi
if [[ $mode == all || $mode == motion ]]; then verify; fi
if [[ $mode == motion || $mode == web ]]; then
    render_web_takes
    export_motion
    index_media
fi
if [[ $mode == crossing ]]; then
    native_feature 16 lantern-crossing 720
    verify_movie "$features/16_lantern_crossing.mp4" 720
    verify_png "$features/16_lantern_crossing.png"
    render_crossing_phones
    export_crossing
    index_media
fi
