# Play and capture the Myaku worlds

Start with **Foxfire Crossing**. Lead a courier across the red bridge, turn around and fire at a timber pier. The deck carries the load for a moment before sections break away. Watch the pieces in the waves, then fire into the bank and hold Shift while clicking to fill the hole.

With the [macOS installer](../README.md#get-started), start in the bundled workspace. It contains the scene files, VFX presets and sample material used below.

```sh
cd ~/.myaku/starter
lab=../bin/myaku
"$lab" worlds crossing --style anime-cel
```

To work from source, build the lab once from the repository root on a Mac with [Blood 0.0.30 and SDL3](../README.md#prerequisites).

```sh
mkdir -p .myaku/bin
blood build apps/lab -o .myaku/bin/myaku
lab=.myaku/bin/myaku
"$lab" worlds crossing --style anime-cel
```

Use the same shell for the examples below. `"$lab" worlds --help` prints the controls. These experiments live in the lab. They add no inspector, recorder or interactive demo code to the shipping player.

## Pick a world

Run `"$lab" worlds NAME` to open a window. **P** pauses, **R** resets and **Esc** exits. In 3D, right-drag to orbit, scroll to zoom, use **Q / E** to switch styles and **F** to change weather. WASD pans the free cameras and steers in the playable courses.

| Name | What to try |
| --- | --- |
| `crossing` · Foxfire Crossing | Use WASD to move and Space to jump. Click a pier, water or land to cast. Shift-click fills terrain. Watch the scarf, flowers and grass respond to motion. |
| `bridge` · Lantern Reach | Click a pier or press Space to sever the center support. Look for the gap between the first warning and the collapse. |
| `forge` · Ember Forge | Drag through the floating crystal. Inspect the two cut faces. Aim at the wall and press Space to fire. The crystal is cut live and the masonry uses a baked fracture. |
| `glass` · Moonwing | Drag across the stained glass. Space releases the remaining panes. Rigid shards eventually feed the granular simulation. |
| `sand` · The Sun Gate | Hold the left button to break stone or the right button to pour sand. Press Space for a collapse. |
| `trails` · Storm Bell | Click for a slash, Shift-click for a cast or press Space for a combo. Orbit to inspect ribbon width, arc timing and occlusion against the bell. |
| `courtyard` · Ink Sky-Shrine | Compare the same authored walk under ten styles. Use the close camera to follow the skinned traveler and cloth. |
| `island` · Sea Arch | Click to carve, Shift-click to add ground or press Space to drill. Go through the arch with the close camera. Save the edits as shown below. |
| `workshop` · The Owlmaker | Click or press Space to advance the finish. Shift-click goes back. Compare grain and highlights on the curved shell and hinged wings. |
| `fields` · Arcarium | WASD rolls the marble. Hold the left button to grapple and release to drop. Space attracts, Control repels, Shift lifts and Option reverses the vortex. |
| `traverse` · Tideworks | Use WASD to run and Space to jump or kick away from a ladder. Shift or Control slides or dives. Hold the left button near an obstacle to vault, mantle or climb. |
| `rally` · Sunset Rally | W/S accelerate and brake or reverse. A/D steer. Shift locks the rear wheels. Hold Space while steering, then release at blue charge for a boost. |
| `lights` · The Lantern Keeper | Drag to lead the swarm or use WASD and hold Space to call nearby fireflies. Light all three shrines. |

## Capture a precise moment

The simulation advances at 60 ticks per second. Captures use scripted inputs so the action is reproducible. Use `--script off` for an idle take. The courtyard always uses its authored walk and rejects both `--script` and `--seed`.

```sh
mkdir -p .myaku/review/bell
"$lab" worlds crossing --view orbit --ticks 503 --out .myaku/review/shore.png
"$lab" worlds trails --view wide --ticks 287 --sequence .myaku/review/bell
"$lab" worlds trails --view wide --ticks 155 --out .myaku/review/impact.png
cmp .myaku/review/impact.png .myaku/review/bell/frame_00155.png
```

- `--out FILE.png` saves one frame. `--sequence DIR` starts at tick 0. With `--stride N`, frame *i* represents tick *i × N* and the last tick never exceeds `--ticks`. Skipped ticks still run. Use a fresh directory for each take to avoid old trailing frames.
- `--frames N` limits a live window. It counts presentations. Use only one of `--frames`, `--out` and `--sequence`.
- Defaults are seed 42, 1280×720, the wide camera and tick 90 for capture. Width ranges from 160 to 4096, height from 90 to 4096 and tick from 0 to 7200. The camera options are `wide`, `side`, `high`, `close`, `iso` and `orbit`. Each scene frames its own subject.
- `sand`, `glass` and `lights` draw a 2D pixel surface. They reject 3D cameras, styles, weather and lighting switches.

For a 60 fps MP4 and a looping GIF, encode the stride-one sequence with FFmpeg. With another stride, use `60/N` as the input frame rate.

```sh
ffmpeg -framerate 60 -i .myaku/review/bell/frame_%05d.png \
  -vf 'scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p' \
  -an -c:v libx264 -crf 17 -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
  -bsf:v h264_metadata=colour_primaries=1:transfer_characteristics=1:matrix_coefficients=1 \
  -movflags +faststart+write_colr .myaku/review/bell.mp4

ffmpeg -framerate 60 -i .myaku/review/bell/frame_%05d.png \
  -filter_complex 'fps=20,scale=640:-2:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=bayer' \
  -loop 0 .myaku/review/bell.gif
```

## Compare styles, lighting and weather

For a controlled comparison, keep the world, view, dimensions, contour method and tick fixed. Change one option. Here the same camera watches the traveler at tick 240.

```sh
mkdir -p .myaku/review/styles
for style in pbr-default anime-cel pixel-3d-cozy diorama-pastel ligne-claire \
             painterly-oil ink-hatch mono-1bit retro-ps1 low-poly-fog
do
  "$lab" worlds courtyard --view wide --ticks 240 --style "$style" \
    --out ".myaku/review/styles/$style.png"
done
```

`--weather` accepts `clear`, `overcast`, `rain`, `wet`, `snow` or `cycle`. The cycle takes eight seconds. Compare `rain` and `wet` to separate falling drops from the surface response.

| Question | World and flags | Switch to run with both `off` and `on` |
| --- | --- | --- |
| Do outlines stay legible with distance? | `courtyard --ticks 240 --view close`, then `wide` and `iso` | `--outlines` |
| Do feet and props meet the floor? | `courtyard --view close --ticks 155` | `--contacts` |
| Does the grass bend around the courier? | `crossing --view close --ticks 24` | `--bend` |
| Does the mask cast a directional face shadow? | `crossing --view close --style anime-cel --ticks 24` | `--face-shadows` |
| How much does ambient occlusion darken the bank? | `crossing --view close --ticks 224` | `--ao` |
| Which shadows come from the sun? | `crossing --view wide --ticks 210` | `--shadows` |
| What happens to diagonal edges? | `crossing --view close --ticks 48` | `--aa` |

Only `courtyard` accepts `--outlines`. Only `crossing` accepts `--bend` and `--face-shadows`. The other switches work across 3D worlds. Pixel styles keep their native grid. The courtyard uses an authored outline treatment even with `pbr-default`.

## Save a carved island

The checkpoint stores the field recipe and ordered edits. Mesh pages, the camera and the weather are rebuilt. Use the same tick for animated water, wind and sky. Loading suppresses the scripted drill and supplies the seed. Omit `--seed` when using `--load`.

```sh
mkdir -p .myaku/review
"$lab" worlds island --view close --seed 42 --contour dual --ticks 104 \
  --save .myaku/review/arch.json --out .myaku/review/cut.png
"$lab" worlds island --view close --contour dual --ticks 104 \
  --load .myaku/review/arch.json --out .myaku/review/again.png
cmp .myaku/review/cut.png .myaku/review/again.png
```

In a live window, `--save` writes on normal exit. Open the same checkpoint with `--contour nets` for Surface Nets or `--contour dual` for Dual Contouring. Both modes sample the same field. Fine cuts below the grid pitch can disappear in the mesh. Only `island` accepts checkpoints. Both `island` and `crossing` accept a contour method.

For procedural materials, the workshop cycles through `oak`, `fabric`, `brushed_metal`, `brick` and `rock` every 120 ticks. Its orbit repeats once per finish. Pin a material with `--material` or load a [JSON recipe](../recipes/materials/celadon.json).

```sh
"$lab" worlds workshop --view close --ticks 28 --material recipes/materials/celadon.json \
  --out .myaku/review/celadon.png
```

## Read a capture report

- The **Observed** line records the driver, tick and frame count. Where present, `hash` describes simulation state and `maps_hash` describes material data. Equal simulation hashes can produce different images under different cameras, meshes or shaders.
- `warm_mean_us` excludes the first measured frame. Offline 3D timing includes rendering and readback. Pixel worlds also include the CPU paint and upload. File writes, encoding and simulation steps are outside the measurement. A 60 fps file specifies playback cadence. Use a live window to evaluate responsiveness.
- The forge renders non-pixel offline shots up to 1920×1080 at twice the requested width and height before reduction. Its live view runs at drawable resolution.
- `peak_draws` and `peak_vertices` are submission counts. `gameplay_psos` counts unexpected graphics pipeline creations after warm-up. In an edited world, `last_pages` is the last set of uploaded pages over the total. A single still uploads the entire final mesh on first use.
- For repeatability, compare a still to the same tick of a sequence on the same build and GPU. For intentional art changes, inspect both images and a perceptual map with `"$lab" look compare BEFORE.png AFTER.png --flip-map DIFF.png`. Keep the old reference until review.

## Build on the examples

| System | Entry points |
| --- | --- |
| Fracture, stress and falling sand | [Bake and inspect a fracture pack](../pkg/destruct/README.md), [structural graph](../pkg/destruct/structgraph.blood), [budgeted debris](../pkg/destruct/debris.blood), [granular grid](../pkg/destruct/ca2.blood) and [command replication](../pkg/destruct/replication.blood) |
| Rendering and effects | [Style presets](../pkg/draw/style_preset.blood), [weather](../pkg/draw/weather3d.blood), [trail geometry and VFX recipes](vfx.md) |
| Generated environments | [Fields, brushes and mesh updates](../pkg/procgen/SCULPT.md), [trees](../pkg/procgen/tree.blood), [texture generator](../pkg/procgen/texgen.blood) and [mesh builder](../pkg/procgen/builder.blood) |
| Physics and locomotion | [Buoyancy](../pkg/toys/WATER.md), [fields, grapple and portals](../pkg/toys/FIELDS.md), [vehicle tuning](../pkg/toys/VEHICLE.md), [traversal](../pkg/char/traversal.blood) and [2D spatial queries](../pkg/phys2/spatial_hash.blood) |

To change a shader, edit the HLSL in [shaders/src](../shaders/src/), run `tools/cook_shaders.sh --spirv-cross` with glslang, spirv-val and spirv-cross installed, then rebuild the lab. Keep the cooked stages, manifest and embedded Metal source in sync. Run `MTL_DEBUG_LAYER=1 blood test --engine native pkg/draw/metal_tests apps/lab --skip-tag fuzz --timeout 120` for the rendering and lab cases.
