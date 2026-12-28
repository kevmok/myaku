# Myaku 0.3 motion showcase

[The Gate Test](../showcase/media/features/15_the_gate_test.mp4) follows a traveler into the sky shrine. The masked warden salutes, the two cross wooden swords three times and the warden bows first. The [six-second duel](../showcase/media/features/14_shrine_duel.mp4) repeats the exchanges. The site uses the loop behind the doors and opens the full film with sound on request.

[Lantern Crossing](../showcase/media/features/16_lantern_crossing.mp4) brings the pair back for a 12-second rematch on a rain-soaked bridge. The traveler loses footing, turns the fall into a low parry and stops the final stroke just short of the mask. Choose **Bridge** on the site, then **Watch with sound** to hear the rain, sliding boots and wooden swords. The three buttons below the film pause on **Slip** (frame 261), **Low parry** (324) and **Hold** (501).

The gallery’s [slope study](../showcase/media/features/07_animate_characters.mp4) tracks the explorer’s foot contacts. The [model turntable](../showcase/media/features/08_make_3d_models.mp4) shows the explorer and four props. The [54-second reel](../showcase/media/myaku_sizzle_reel.mp4) opens at the coastal outpost. The site also has a close study of the warden’s mask and sword and a separate pair of matched uphill takes.

## Walking scenes

Each take lasts eight seconds. The camera files also set the view for the posters. To change the gait or the poster frame, edit the `walking` list in the [render script](../tools/render_showcase.sh).

| Film | Gait | Camera |
| --- | --- | --- |
| [Coastal Outpost](../showcase/media/styles/coastal_outpost.mp4) | `natural` | [Pier and hillside](../scenes/cams/outpost3d_showcase.cam.json) |
| [Desert Canyon](../showcase/media/styles/desert_canyon.mp4) | `tired` | [Canyon trail](../scenes/cams/outpost3d_arid.cam.json) |
| [Cyberpunk Neon](../showcase/media/styles/cyberpunk_neon.mp4) | `brisk` | [Neon street](../scenes/cams/cyberpunk3d.cam.json) |
| [Dark Dungeon](../showcase/media/styles/dark_dungeon.mp4) | `sneak` | [Torchlit chamber](../scenes/cams/dungeon3d.cam.json) |
| [Cozy Isometric](../showcase/media/styles/cozy_isometric.mp4) | `stroll` | [Garden](../scenes/cams/cozy_iso3d.cam.json) |
| [Stylized Shrine](../showcase/media/styles/stylized_shrine.mp4) | `proud` | [Courtyard](../scenes/cams/courtyard_stylized3d.cam.json) |

## Render a take

Run these commands from the repository root on a Mac with Metal, Blood, SDL3, FFmpeg and ffprobe. The GLBs are already in the repository.

```sh
mkdir -p .myaku/bin .myaku/takes
blood build --release apps/lab -o .myaku/bin/myaku-lab
lab=.myaku/bin/myaku-lab
"$lab" feature-clip gate-test --out .myaku/takes/gate.mp4 --poster .myaku/takes/gate.png
"$lab" feature-clip gate-test --width 1080 --height 1920 --out .myaku/takes/gate-portrait.mp4
"$lab" feature-clip lantern-crossing --out .myaku/takes/crossing.mp4 --poster .myaku/takes/crossing.png
"$lab" feature-clip lantern-crossing --width 1080 --height 1920 --out .myaku/takes/crossing-portrait.mp4
"$lab" feature-clip shrine-duel --out .myaku/takes/loop.mp4
"$lab" feature-clip shrine-duel --width 720 --height 1536 --out .myaku/takes/portrait.mp4
"$lab" feature-clip explorer-turntable --out .myaku/takes/models.mp4
"$lab" feature-clip character-slope --out .myaku/takes/slope.mp4
"$lab" feature-clip asset-turntable --out .myaku/takes/warden.mp4
"$lab" feature-clip character-baked --out .myaku/takes/baked.mp4
"$lab" feature-clip character-ik --out .myaku/takes/gait.mp4
```

The default output is 1920 × 1080 at 60 fps. Use `--width 640 --height 360` for a draft. Both hill takes follow the same route and use the same camera, including the close view of the boots. The first samples the explorer’s imported clips. The second generates the stride procedurally. Both use terrain IK.

On the site, choose **Walk to run** and **Side by side** to see both climbs on the same frame. The export keeps the center 960 pixels of each take and plays the footfalls from the procedural take. Use the arrows in the player to watch each take on its own.

In the player, **Push-off** pauses at frame 168 of the climb. **Counter** pauses on the same strike at frame 153 in the duel loop and frame 393 in the full story. These buttons use the 60 fps frame numbers in `site/public/app.js`. Update them if you retime a shot.

For a scene with a walker, `record` and `capture-10` accept `--gait` and `--speed-mps`. The nine moods are `natural`, `brisk`, `stroll`, `tired`, `proud`, `happy`, `sneak`, `heavy` and `cartoon`. By default, route speed scales with the actor. Set a speed from 0 to 6 metres per second to compare different sizes at a common pace.

```sh
"$lab" record scenes/cozy_iso3d.json --gait stroll --speed-mps 1.82 \
  --cam scenes/cams/cozy_bridge.cam.json --ticks 240 --width 1920 --height 1080 \
  --out .myaku/takes/bridge.mp4
```

## Change the performance

- [Duel](../pkg/lab/shrine_duel.blood) holds the guards, foot placements and hand targets. A contact requires the blade spans to meet in space on a choreographed beat. The loop contacts fall on ticks 68, 153 and 242. The sound and flash use the same events.
- [Passage](../pkg/lab/shrine_passage.blood) adds the walk, salute, bows and exit. The exchange starts at tick 240 of 960. [Camera and staging](../apps/lab/shrine_duel.blood) set the cuts, scarf, petals, light and portrait framing. These are scripted lab performances. They do not add a combat system to the shipping player.
- [Crossing](../pkg/lab/lantern_crossing.blood) advances both rigs through 720 ticks. The swords meet on ticks 132, 184, 322 and 406. The traveler slides 43 cm starting on tick 249. The warden slips 47 cm starting on tick 420. [Sound](../pkg/lab/lantern_crossing_audio.blood) follows the contacts, while the [camera](../apps/lab/lantern_crossing.blood) moves in for the first skid and the final stop. The [bridge](../apps/lab/lantern_bridge.blood) mirrors the posed characters and lanterns under the wet boards.
- The [traveler](../recipes/baku/shrine_traveler.js) and [warden](../recipes/baku/shrine_warden.js) share [Baku export helpers](../recipes/baku/shrine_kit.js). Both keep the explorer’s joint order and bind pose. The lab adds temporary grip joints and blends the glove at the cuff during mesh upload.
- The [practice sword](../recipes/baku/practice_sword.js) has its grip at the origin and its tip 0.875 m along +Y. The [trail guide](../recipes/baku/hero_explorer.js) uses the `guide` parameter. Each recipe includes its offline build command.

## Refresh the gallery and local site

```sh
bash tools/render_showcase.sh --only motion
bash tools/render_showcase.sh --verify
(cd site && bun run check:media)
```

The motion pass records the six walking worlds, the hill, the model study, the shrine duel, The Gate Test and Lantern Crossing. It rebuilds the related montages and the 54-second reel, verifies the gallery and exports the site. It uses the existing gallery for unchanged clips. The caption pass needs an FFmpeg build with drawtext. Set `CAPTION_FFMPEG` to select one.

Use `bash tools/render_showcase.sh --only crossing` to rebuild just the bridge film, its posters and the website cuts. The `--only sizzle` edit replaces the opening chapter with a match cut from the shrine to the bridge and moves the outpost to 0:24. At frame 153 the warden’s downswing cuts to frame 322 of Lantern Crossing. Update the gallery chapters if publishing this cut. If you edit the [bridge models](../recipes/baku/lantern_bridge.js), regenerate the six GLBs with Baku before rendering.

```sh
for prop in frame post bollard lantern tower float; do
  ba script recipes/baku/lantern_bridge.js --root . --params "{\"asset\":\"$prop\"}"
done
```

The shrine and bridge phone openers use 720 × 1536 loops. “Watch with sound” opens a separate 1080 × 1920 film on tall phones. Each film follows the same ticks as its widescreen counterpart with its own camera positions and lenses. Turning the phone switches angles at the current playback time and preserves the pause and mute settings.

Use `bash tools/render_showcase.sh --only web` to reuse the gallery masters and render just the site’s alternate takes. The site export uses `jq` and `cwebp`. The generated files under `site/public/media` are ignored by Git. Export updates `site/src/media-sizes.ts` from the actual bytes used for video seeking. If this is a fresh checkout, run the full site export before checking media. These commands leave the site local.
