# Studio viewport tools

From the repository root, build Studio with Blood 0.0.25 and open the 3D sandbox.

```sh
mkdir -p .myaku/bin
blood build apps/studio -o .myaku/bin/myaku-studio
.myaku/bin/myaku-studio --scene scenes/sandbox3d.json
```

Press **Space** to pause, select **ramp** in the hierarchy and press **F** to frame it. Move the pointer into the scene. Press **B** for the blockout grid, then **R**, **Z**, **−**, **4**, **5**. The ramp turns another 45° clockwise around Z. Its top changes from grey to orange as it passes the slope limit. Press **Enter** to commit or **Esc** to discard the preview. Use **Revert** on the new feed entry to restore the original pose.

## Mouse and keyboard

| Tool | Start with the keyboard | Select handles for the mouse | Drag |
| --- | --- | --- | --- |
| Move | G | 1 | Arrow for one axis, square for two axes, center for the view plane |
| Rotate | R | 2 | Colored arc for an axis, white outer ring for the view axis |
| Scale | S | 3 | Cube for one local axis, square for two, center for uniform scale |

X is red, Y green and Z blue. A handle highlights under the pointer. Start a handle drag with an unmodified left press and release to commit. After **G**, **R** or **S**, move without holding a button and confirm with a left click or **Enter**. **Esc** or right-click cancels either gesture. The most recent tool stays selected.

| During a gesture | Effect |
| --- | --- |
| X, Y or Z | Constrain to that axis. Repeat it to switch between world and local space for moving or rotating. Scale always uses local dimensions. |
| Shift + X, Y or Z | Exclude that axis for a move or scale. Release Shift for normal speed. |
| R then R | Rotate freely around the camera's up and right axes. |
| Hold Shift | Move at one tenth speed from the current pointer position. |
| Hold Ctrl | Snap the change in 0.25 m, 15° or 0.1× steps. |
| Digits, minus, decimal point, Backspace | Enter or correct a distance in metres, an angle in degrees or a scale multiplier. Numeric input takes priority over snapping. Trackball rotation uses the pointer only. |

Try **G X 1 Enter** for a one-metre move or **S Shift+Y 2 Enter** to double local X and Z. Plane and view moves take a typed distance along the drag direction, defaulting to the first plane axis. Vertical movement controls an end-on keyboard axis. A single move is limited to 25 m and scale factors to 0.01–100×. Boxes change their half extents, spheres their radius and planes their X/Z extents. Meshes change their visual scale and keep independent collider dimensions.

The viewport accepts tool shortcuts over unclaimed scene pixels. Panels keep their clicks and scrolling. Once a gesture starts it owns the pointer across panel boundaries. Window focus loss, a resize or a change of live selection cancels it. Outside a gesture, **Space** toggles playback, **F** frames the selection, right drag or Option + left drag orbits, middle drag or Shift + left drag pans, and the wheel or Ctrl + left drag zooms.

## What changes

The simulation holds its tick during the gesture. The viewport transforms the selected object's mesh parts together and shows the proposed values in the upper left. The inspector and MCP still read the live scene. Confirmation sends one checked `myaku.scene.patch` with the changed field group. The edit verifies the displayed revision, tick and selection under the session lock. A stale, cancelled or unchanged gesture creates no undo entry. The committed edit shares the human and agent feed, comparison and revert operations. Historical views and the model workbench do not accept scene transforms.

**B** toggles a Studio-only grid, off by default. Fine lines mark 0.25 m, heavier lines 1 m and cyan lines 4 m. Orange warns where the visible surface is steeper than 45° from horizontal. The warning uses visible opaque depth. It leaves collision and navigation settings alone. Transparent objects do not supply a grid surface.

Studio prewarms a grid pipeline and two read-only depth comparisons for the same vertex-pulled triangle list. Hidden portions of bounds, wireframes and bones appear faintly through geometry. Visible strokes and the active handles stay clear. The passes run after scene post-processing and before panel and text drawing. The three extra shader stages have a separate Studio manifest and are absent from the player shader set.

## Reproduce the offscreen proof

The Metal test fixes the camera, scene, tick and 960 × 540 drawable. No interactive window, input or capture service is needed. The output directory is optional. Bypass Blood's verdict cache when requesting new files.

```sh
proof=$(mktemp -d /tmp/myaku-viewport.XXXXXXXX)
BLOOD_NO_VERDICT_CACHE=1 MYAKU_VIEWPORT_PROOF="$proof" blood test apps/lab/studio_viewport_tests.blood
ls "$proof"
```

The test writes `move.png`, `grid.png`, `rotate.png`, `scale.png` and three `*-preview.png` images. It checks the live state during a preview, the restored pixels after cancellation, the committed rotation and scale, shared undo, and a conflicting edit. The lower-level tests check occlusion, near-plane clipping, the three grid intervals, warning color and pipeline reuse.

```sh
blood test pkg/studio/gizmo_tests.blood pkg/studio/studio_tests.blood
blood test pkg/platform/platform_tests.blood -k 'tool keys'
blood test pkg/draw/debug_draw_tests.blood pkg/draw/metal_tests/viewport_tests.blood
blood test apps/studio/desk_live_tests.blood
```

After changing the HLSL, run `tools/cook_shaders.sh --studio-only` with glslang, spirv-val and spirv-cross installed. Check in the cooked Metal sources, Studio manifest and regenerated embedded shader table together.
