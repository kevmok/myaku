# 2D animation

Import `myaku_anim2` from this package. It runs headlessly and uses 2D affine transforms. The renderer depends on this package. Simulation has no dependency on the renderer or the window.

## Choose a clock

A `FlipSheet2D` contains immutable cels, tags, hold durations, optional markers and frame-local anchors. Share the sheet across actors. Each actor owns a `FlipPlayer2D`. Step it once for each animated simulation tick. A frozen participant keeps its old sample. Read `player.current()` as many times as needed for rendering.

```blood
let sheet = myaku_anim2.FlipSheet2D.from_aseprite(json, 60)?
let player = myaku_anim2.FlipPlayer2D {}
// Inside the scheduled tick, using the world's next occurrence ID.
let entered = player.step(sheet, tag_index, entity, id)
let sample = player.current()
```

A frame entry may carry a foot plant, a hit window or a cue. Consume the occurrence once. Keep tag endpoints inclusive. JSON Array and Hash exports preserve file order. The importer reads metadata, durations and trimming. It recovers the original canvas centre, and rejects rotated frames, explicit pivots and nonempty slice metadata. Use a hand-authored `Region2D` for an arbitrary pivot. Load the matching RGBA page separately.

The [shrine](../lab/shrine_animation.blood) uses this path for the run cycle, per-cel scarf anchors and fixed-tick dash smears. `Chain2D.step_with` accepts a per-point projection for collision. Store the player and chain with the actor. Rebuild presentation-only ghost and ribbon histories after a seek. Neither history affects the authoritative digest.

## Pose a cutout

1. Create a `Rig2D` from parent-before-child `Bone2D` rows. Each child points at an earlier row. `-1` denotes a root. Allocate the pose, world and any skin or FABRIK scratch once.
2. Write local transforms with `pose.set`. Rotation is a unit complex pair `(rc, rs)`. Positive rotation turns local X toward Y. Run `compute_world` with the actor placement.
3. Set a two-link goal in world space. Supply the pole as a **direction from the root**. A straight chain carries its previous bend. Use equal scale magnitudes through the IK chain. Check the solver status and residual when a target can be unreachable.
4. Attach rigid parts with `Cutout2D.transform` or a bone's `world.row`. For cloth, pass bind-space vertices with up to four joint weights into `Skin2D.new`, then call `skin_into` with a pre-sized output buffer. The output already includes actor placement. Apply the camera exactly once.

The [paper courier](../lab/cutout_review.blood) solves four limbs, skins a scarf and tracks an independent moving target. Run `myaku feature-clip cutout --out courier.mp4` to see the courier in motion. For a smaller example, see the [two-part reaching arm](../draw/anim2_examples_tests.blood).

## Batch and pick

Pack unrotated art with `Atlas2D.pack` and `blit_rgba8`. Each image has a padded gutter. Upload once with `draw.upload_sprite_atlas`. Pass that handle to `push_sprite_pivot`, `push_mesh2d` or `push_ribbon`. Set the same nonzero object ID on the parts of an actor. Invalid meshes are rejected before any vertices are appended.

For indexed color, store an unsigned index in the source red byte and coverage in alpha. Pack the palette into one row of the same sRGB page. `draw.PaletteRow2D.new(x, y, count, width, height)` validates 1–256 entries. Set `batch.ink` to a `draw.SpriteInk2D` with that row. Sampling switches to nearest. Out-of-range indices clamp to the last entry. The shadow tint uses linear RGB, flash uses 0–1 and neither changes coverage. Restore `draw.SpriteInk2D {}` for ordinary sprites. Clearing the batch also resets ink. See the [palette generator](../../apps/lab/paper_atlas.blood) and [Metal parity test](../../apps/lab/anim2_gpu_tests.blood).
