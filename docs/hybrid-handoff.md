# The hybrid handoff

`myaku hybrid` lets you play one fight across two animation styles. Vesper, a moth-masked fighter with two scythes, walks in as a 3D figure. The camera turns side on and its field of view narrows from 36 to 5 degrees. Hand-drawn sprites take over for the exchange. The answering blow tears the paper, and the 3D figures continue from the last drawn pose.

The characters, stage, drawings and sound effects are original and authored in Blood. The installed tools supply the caption font and device shaders. You can run the demo outside a project.

## Play it

**Flashing frames.** Use `--calm` to replace the three black and white impact frames.

```sh
myaku hybrid                  # a live fight
myaku hybrid --take hit       # a recorded take with a scrub strip; also miss and full
myaku-studio hybrid           # the same command from the Studio binary
```

| Input | Action |
| --- | --- |
| Space, pad A | Engage. During the duel, with both hands at rest, part again. |
| A / D, left stick | Walk. In the duel, step in and back, also with a blade loaded. |
| J, left mouse, pad X | Near blade. Hold to load, release to cut. |
| K, right mouse, pad B | Far blade, in the same way. |
| P, pad Start | Pause a live fight and scrub its last one to two minutes with A / D or the strip. |
| R, pad Y | Restart. |

The sentinel always catches the first blade it sees. Keep the other one loaded and release it while the shield is hooked. An answer lands from 2.0 m or closer, and the duel opens at 2.28 m, so step in once first. The caption bar says what to do next.

## Capture it

`MARK` is a tick or an event: `engage`, `enter`, `block`, `contact`, `miss`, `leave` or `last`, each with an optional `+N` or `-N`. `enter` and `leave` are the first ticks of the drawn and the solid picture.

```sh
# One exact frame
myaku hybrid --still contact --width 1920 --height 1080 --out contact.png
# The whole take with sound (needs ffmpeg)
myaku hybrid --take full --width 1920 --height 1080 --out hybrid.mp4
# Numbered PNGs around a cut
myaku hybrid --from leave-12 --to leave+12 --sequence frames --stride 2
# Measure both pictures at every cut on the GPU
myaku hybrid --take full --audit --width 1920 --height 1080 --out audit.json
# The fight alone, without a GPU
myaku hybrid --take miss --headless
# The sprite page and its five Anim2Doc flipbooks
myaku hybrid --sheets art
```

`--clean` removes the caption bars. `--calm` replaces the black and white impact frames, which flash for three ticks. `--enter N` and `--leave N` move the cuts. Captures up to 1920 x 1080 are rendered at twice the size and reduced.

## The contract

**The action state is one plain value.** `HybridFight.step(input, book)` advances it by one 60 Hz tick and returns typed events. It knows nothing about cameras, cuts or pictures. It allocates nothing.

**The view is derived.** `HybridFight.view(cuts)` says whether a tick is solid or drawn. Moving a cut changes the picture and leaves every tick of the fight and every event ID the same, including when the cut falls before, on or after the blow.

**One answer lands at most once.** A swing that has met something is resolved. The contact's ID is its tick on the sequencer's 24 kHz grid and its order within the step. In the `hit` take it is always `123600.0`, which is tick 309.

If both blades release on the same tick, the near blade leads. The other blade stays loaded until the shield catches the first swing or the swing misses. Only a blade that answers a block can ring the bell.

**The drawings hold.** Each sheet is an `Anim2Doc` flipbook compiled to a `FlipSheet2D`. The body, each hand, the bell and the shield have separate clocks. Hit windows are markers on exposures. At an impact the fighter's drawings stop.

**The rig follows the drawing.** Both cameras use the same centre and half height. The rig reaches for the sprite anchors through the long lens. It takes ten ticks to go from held poses to smooth motion after a cut back to 3D.

**Scrubbing is silent.** A reel keeps the state of every tick and a compiled `sequencer.Timeline`. Playing forward sends each event once through a `CommitLog`. Scrubbing moves the playhead with `seek` without crossing event boundaries.

Restarting clears the previous performance's voices, queued audio and occurrence history. The next performance can play the same events again.

**2D and 3D stay apart.** The fight tests its blades against circles in the 2D plane. The 3D side has a skeleton and no solver. Neither uses `phys2` or `phys3`.

## Measurements

Measured on 31 December 2026 on an Apple M1 Max with macOS 26.7.3, Blood 0.0.28, Metal and `MTL_DEBUG_LAYER=1`, from release builds.

The table compares the solid and drawn pictures at the same tick across the `hit`, `miss` and `full` takes at 1920 × 1080. The [verification record](proofs/v039-verification.md#hybrid-duel) includes a separate run with the integrated Studio renderer.

| Evidence | What | Worst case |
| --- | --- | --- |
| Structural | Planted foot, head, both grips, shield | under 0.01 px |
| Structural | Near tip, far tip | 1.81 px, 1.70 px |
| Structural | Scale ratio, facing | 1.0000, equal |
| Observed | Near tip, far tip: Metal object IDs against painted cels | 2.06 px, 2.30 px |
| Observed | Backdrop pixels that change by more than 8 of 255 | 2.2% |
| Observed | Overlap of the two silhouettes | 82.6% at the lowest |

The foot, head, grips and shield agree almost exactly because the rig aims at the same authored points. This checks the camera and lens correction. The object-ID pass independently compares the meshes that Metal drew with the pixels of the sprites. The drawings have a looser cloak, rounder limbs and an ink outline, so their silhouettes differ from the meshes.

| Run | Result |
| --- | --- |
| Window, 1920 x 1080, hidden, 486 frames | 7.9 ms mean per frame |
| Window, 1280 x 720, visible, 486 frames | 7.9 ms mean per frame on a 120 Hz display |
| Offscreen 1920 x 1080 at double size, with readback | about 26 ms per frame |
| Peak | 256 draws, 318,930 vertices, no pipelines created during play |

Window times include the wait for the display.

## Tests

```sh
blood test --engine native --release pkg/studio/hybrid_tests.blood
blood test --engine native --release apps/lab/commands_hybrid_tests.blood
MTL_DEBUG_LAYER=1 blood test --engine native --release apps/lab/hybrid_gpu_tests.blood
```

The first file tries the second cut on each of 44 ticks for a hit and a miss, seven places for the first cut, and ten minutes of arbitrary buttons with the same limit of 2 px at every cut. It also covers one contact or none, separate hand clocks, held impacts, planted feet, reach, scrubbing, replay and the skins. The third test file needs a GPU. On Vulkan and D3D12, use the installed `hybrid --audit` command so the executable can locate the matching shaders.

## Limits

- The sentinel blocks but never attacks.
- The fight faces right only.
- A player who never answers the shield returns to 3D when they part, without a blow.
- The live history keeps between one and two minutes. Older ticks cannot be scrubbed.
- Window capture was checked on Metal only. MP4 export needs `ffmpeg`.
- The drawings are authored as shapes in `pkg/studio/hybrid_cels.blood`. `--sheets` writes them out for other tools, but there is no import for an edited page.

## Where it lives

| Files | Role |
| --- | --- |
| `pkg/studio/hybrid.blood` | The fight: state, step, events and hash |
| `pkg/studio/hybrid_cels.blood`, `hybrid_ink.blood`, `hybrid_book.blood` | Authored exposures, the cel painter, and the flipbook documents |
| `pkg/studio/hybrid_shot.blood` | Cuts, both cameras, landmark measurement, takes, reel and deck |
| `pkg/studio/hybrid_rig.blood`, `hybrid_mesh.blood`, `hybrid_scene.blood` | The solid figures and the stage both pictures share |
| `apps/lab/commands_hybrid.blood`, `hybrid_*.blood` | Command, window, captions, effects, sound, capture and audit |
