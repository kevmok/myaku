# Slice 10 visual QA ledger

This ledger covers the offline cooks, the nine style worlds and the native media at `3e9cf1c`. The review columns summarize the Art Director rounds. Commit IDs identify the corresponding changes. The world reviews used Apple Metal with `MTL_DEBUG_LAYER=1`, stills and motion sheets. The automated checks below cover rendering and file integrity separately.

## Five offline production tracks

The five tracks produced **85 files** under `assets/showcase/`. The combined cottage, shrine and diorama track accounts for three directories.

| Outputs | Review | Defects resolved |
| --- | --- | --- |
| `bloodshot/` · 28 files | R1 → R2 APPROVE | Baked neutral cavity AO into `COLOR_0`, chose projections per triangle, packed connected UV charts and gave the rocks matte geological strata. The [cook manifest](../recipes/bloodshot/showcase_manifest.json) covers five skies, 18 texture maps and five SDF meshes. All 37 Slice 9 files under `assets/outdoor/` retain their hashes from `24e1c61`. See `6d499a9`. |
| `dungeon/` · 12 GLBs | R1 → R2 → R3 APPROVE | Corrected lathe floor winding, welded smooth normals and sealed the crescent of backlight behind the arch. Separate matte charcoal sits over recessed embers. The torch flame retains a crimson, orange and gold gradient under AgX. See `8e0b3ca` and `90fa913`. |
| `cyberpunk/` · 13 GLBs | R1 → R2 APPROVE | Widened tube bends to correct 34 reversed triangles (`WFLIP=0`) and brought latch LEDs forward. The scene pass integrated puddles into the asphalt ORM map and replaced repeated skyline glyphs with chevrons and bars. See `ce7355d` and `8dd6cbe`. |
| `cozy_iso/`, `stylized/`, `diorama/` · 10 + 4 + 8 GLBs | R1 → R2 APPROVE | Adjusted window and lantern emission to stay honey-amber under AgX, separated matte shrine coals from the ember bed and removed coplanar faces on the cottage and garden bed. See `01ba4f3`. |
| `outdoor_v2/` · 10 GLBs | R1 → R2 APPROVE | Added pier planks and pilings, darker mossy hearth stones, fuller pine and acacia crowns, ground tufts and varied layers on coastal boulders, red rocks and hoodoos. See `609df0d` and `68209e0`. |

**UV recheck.** At the cooked resolutions, zero texel centers fall inside multiple triangles on any of the five Bloodshot meshes. Testing the continuous UV coordinates also found three intersecting triangle pairs on `arch_redrock.glb`. All three involve triangle 1502 (zero-based) and miss every texel center in the 156×156 atlas. Recheck the intersections before increasing that texture’s resolution.

## Nine worlds

Scene paths are relative to [scenes/](../scenes/). Rails are relative to [scenes/cams/](../scenes/cams/). These are the takes selected by [render_showcase.sh](../tools/render_showcase.sh), including the two showcase camera overrides.

| World and scene | Camera rail | Tone map and lens | Review | Changes verified |
| --- | --- | --- | --- | --- |
| Coastal Outpost · `outpost3d.json` | `outpost3d_showcase.cam.json` | Filmic, perspective dolly | R1 → R2 APPROVE | Removed the Voronoi cobbles, layered the rocks, softened shoreline glare and added the planked pier and mossy hearth. Smoke 9 found 1,135 grounded scatter props, zero floating or buried. See `68209e0`. |
| Desert Canyon · `outpost3d_arid.json` | `outpost3d_arid.cam.json` | Filmic, perspective dolly | R1 → R2 APPROVE | Framed the arch above a turquoise oasis with stratified red hoodoos and warm acacias. The data-only biome swap measured RGB RMSE 0.3105 at the same camera in smoke 9. See `68209e0` and `1f7a53c`. |
| Cyberpunk Neon · `cyberpunk3d.json` | `cyberpunk3d.cam.json` | AgX, perspective dolly and crane | R1 → R2 APPROVE | Kept one hero 脈 sign, blended wet patches into asphalt and balanced amber and magenta rims. Moved the lamp and bollard clear of the final crane shot. See `8dd6cbe`. |
| Dark Dungeon · `dungeon3d.json` | `dungeon3d.cam.json` | AgX, elevated perspective orbit | R1 → R2 APPROVE | Made damp basalt ORM continuous at 1:1 scale, framed the altar from tick 0, balanced `transept_key` and tightened the flames. Prewarming supplies embers on the first frame. See `4f1a276` and `6291dc6`. |
| Cozy Miniature · `cozy_iso3d.json` | `cozy_iso3d.cam.json` | Filmic, orthographic orbit | R1 → R2 → R3 APPROVE | The 81×81 terrain covers the corners of the golden-afternoon view. Seated the bank boulders and tilted ten bridge segments to follow the deck. The largest vertical root step over ticks 185–400 fell from 0.1904 m to 0.0068 m, eliminating the snap and cape flip. See `2a32f70` and `0b6f512`. |
| Stylized Sky-Shrine · `courtyard_stylized3d.json` | `courtyard_stylized3d.cam.json` | Filmic, perspective orbit and telephoto finish | R1 → R2 APPROVE | Moved the silk off the torii axis, deepened the vermilion and azure palette and kept the inked kasagi in frame through the tick-480 rail endpoint. See `8ba9c6a`. |
| Arcane Library · `arcane_library2d.json` | No external rail | AgX, fixed 2D grid | R1 → R2 APPROVE | Preserved crisp 6× integer scaling from 320×180, contained lantern bloom and animated crystal bounce light through Radiance Cascades. See `609df0d`. |
| Neon Arcade · `neon2d.json` | `neon2d_showcase.cam.json` | Filmic, 2D pan and zoom | R1 → R2 APPROVE | Reframed ricochets and bumper flashes to keep additive trails readable. Impact ticks drive the arcade sound effects. See `609df0d` and `68209e0`. |
| Physics Diorama · `physics_diorama3d.json` | `physics_diorama3d.cam.json` | AgX, perspective push and orbit | R1 → R2 → R3 → R4 APPROVE | A flush brass chute launches the CCD striker at tick 18. The tick-98 collapse, eight-domino cascade and downwind silk read against a continuous warm-charcoal backdrop. Disabling grazing-angle SSAO reduced the reviewed floor ripple from 3.31/255 to 0.22/255. See `8ba9c6a`, `669adb5` and `83b2c0d`. |

## Native media verification

The [media directory](../showcase/media/) contains **47 files** from `e1457fd`. Nine styles and 13 features each have an MP4 and a PNG. Two comparison PNGs and one hero reel complete the set.

- All 23 movies decoded at 1920×1080, 60 fps, H.264 `yuv420p` with BT.709 primaries, transfer and matrix. Each has a root `moov` before `mdat` and stereo 48 kHz AAC within 0.03 seconds of video duration. No black interval met the 0.1-second threshold at `pix_th=0.02`. The quietest peak was −17.8 dB.
- All 24 PNGs decoded at 1920×1080 with valid chunk CRCs, final IEND and luma standard deviation above 5. The courtyard pair shares a tick-240 camera. Edge correlation peaked at `dx=0, dy=0`. The review reported +56.43 luma lift. The full-frame Blood check uses BT.709 weights and measured **+56.75** (65.42 to 122.17), with normalized RGB RMSE **0.2753**.
- [The hero reel](../showcase/media/myaku_sizzle_reel.mp4) runs 54.000 seconds, 3,240 frames. Nine six-second chapters follow a 120 BPM procedural score synthesized in Blood. Decoded peak was −1.4 dB.

## Gallery and release certification

Track 10-4A owns [the gallery](../showcase/index.html) and its browser QA. Run these checks from the repository root with the gallery present.

```sh
MTL_DEBUG_LAYER=1 myaku-lab smoke-10 --hidden
bash tools/package_release.sh --out /tmp/s10_4b_release --verify
```

The smoke checks literal references and local files, verifies all 28 cook digests and renders six distinct 640×360 Metal frames. The five 3D captures and the library had zero nonfinite HDR samples and zero unexpected gameplay pipeline creations. Cyberpunk and diorama replays matched at ticks 120 and 98. Disabling only shrine outlines changed 55,191 pixels. The release check compares the archive’s hashed IDs with the shipping list, scans the player for lab symbols and launches both packaged sandboxes from empty directories.
