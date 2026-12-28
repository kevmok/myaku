# Face animation and dialogue

At each animation tick, pass new dialogue samples to a `myaku_audio.VisemeTracker` and send its `core.SpeechPose` to the character's `myaku_motion.FaceState`. Use voice samples before music, effects and spatialization. Each speaker owns their state. A silent speaker can use the default `SpeechPose`. The simulation never reads a device cursor.

```blood
let .Some(voice) = myaku_audio.VisemeTracker.new(48000) else { return }
let face = myaku_motion.FaceState.new(41)
// Once per tick. The samples belong to this tick, in interleaved stereo.
let _ = voice.push_stereo(samples)
let estimate = voice.finish_tick(60)
let pose = face.step(myaku_motion.FaceInput {
    speech: estimate.pose, emotion: .Concerned, gaze_x: 0.3
})
let ok = batch.push_face(atlas, panel, pose, draw.Color2D.srgba(255, 255, 255, 255), id)
```

`push_mono` and `push_stereo` accept multiple blocks. Split them at exact tick boundaries, including fractional sample counts. At 48 kHz and 60 Hz each tick contains 800 sample frames. Call `finish_tick` once even during silence. The four band energies, gate and hold time estimate visible shapes. They cannot infer a transcript or reliably differentiate lip closures from pauses. Use an authored `SpeechPose` for exact consonants. Save both states including partial windows for replay.

The face uses seeded integer blink and saccade clocks. Gaze uses screen axes with positive Y down. The glint and iris respond to head turns separately. Set blink durations in ticks for the project's own rate.

## Artwork

Use `draw.upload_sprite_atlas` with straight-alpha sRGB RGBA8 data, then release the texture after its last draw. `draw.FaceAtlas` defaults to eight columns and four rows of equal cells. Override `FaceTiles` for other layouts. The right eye and brow mirror the left.

| Cells, counted from zero | Artwork |
| --- | --- |
| 0–4 | Open, half, closed, happy, wide eyes |
| 5–6 | Iris, glint |
| 8–12 | Neutral, happy, concerned, focused, surprised brows |
| 16–22 | Rest, PP, FF, AA, EE, OO, SS mouths |
| 23–24 | Smile, frown |

A face fits in one texture run. `FacePanel.from_rect` creates a 2D portrait. For a 3D visor, project its four corners clockwise from the top left and check visibility before submitting the overlay. This is a screen-space overlay without mesh depth testing. See [the courier scene](../../apps/lab/courier_dialogue.blood) and [PCM scheduling](../lab/courier_dialogue.blood) for a six-second example.

```sh
myaku-lab feature-clip dialogue --width 960 --height 540 --out /tmp/courier.mp4
```
