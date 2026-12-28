# Play and verify the v0.3.5 showcases

Use the lab built from this checkout. Run these commands from the repository root of the v0.3.5 branch on a Mac with Metal, SDL3 and Blood 0.0.25. The interactive scenes use the checked-in assets and cooked shaders. MP4 capture also needs FFmpeg and ffprobe on PATH.

```sh
mkdir -p .myaku/bin .myaku/review
blood build --release apps/lab -o .myaku/bin/myaku
M=.myaku/bin/myaku
D=.myaku/review
"$M" crypt --seed 3 --route --save "$D/journey.msav"
```

Run `"$M" --help` for the command list and `"$M" crypt --help` for controls and capture options. Version output still uses the published v0.3.0 stamp. The source build includes these new commands.

For a guided run, use `"$M" crypt --seed 3 --route --tour --lag 120ms`. It lasts 33.6 seconds. A second player joins, disconnects and returns. The tour inspects the satchel, switches to Motion Comfort, remaps Interact to the right shoulder, enters the vault and answers the Keeper. The tour supplies its own input. Omit `--tour` to play.

## Lantern Crypt

Follow the gold markers to collect keys. Jump over raised stone sills. The two knights share the keys, so either can open the route. Use `--vault` to start at the combat encounter.

| Action | Default keyboard | Default controller |
| --- | --- | --- |
| Move, navigate or select a reply | WASD or arrows | Left stick or D-pad |
| Jump on the approach, slash in the vault, confirm in a menu | Space | South |
| Take the lantern, activate a seal, open the chest, advance dialogue | E | West |
| Dash, go back in a menu or skip the final sequence | Shift | East |
| Open or close the satchel | P or R | North, or Start when roster linking is off |

The vault requires a lantern, a seal and a key. Try breaking the urn **before** lighting the seal. The quest journal retains early progress. The guardian readout shows the attack budget and owners. Open the chest, choose a reply and watch the final sequence. The lead player controls dialogue. See [quest, dialogue and save APIs](narrative-save.md) and [decision AI](decision-ai.md).

- Use the keyboard for the lead and hold Start on a gamepad for 30 ticks to join. Release Start, then hold it for 45 ticks to leave. Unplugging a joined pad pauses play and reserves the seat for 300 ticks. A returning pad needs the same stable identity to reclaim it automatically.
- Use `--solo` for one player on a controller or `--pads` for two controllers. Roster mode reserves Start for seat changes. Use North for the menu.
- `crypt --lag 120ms` delays the guest's input by eight 60 Hz ticks. This is a **one-way** delay through an in-process fault scheduler. The lead stays local. The UDP session below uses a different clock and a round-trip lag setting.
- `--save PATH.msav` enables **Save journey** and commits unsaved progress on clean exit. `--load PATH.msav` supplies the seed and start room from disk. Pass both flags to continue writing to the same slot. Without a save path, exiting makes no checkpoint.

### Inspect a generated route

```sh
"$M" crypt --atlas --seed 3
"$M" pcg verify --seed 3 --out "$D/crypt-map.json" --tape "$D/inputs.json"
"$M" pcg verify --seed 0 --count 10000
"$M" ai why --counterfactual hp=0.2
"$M" ai audit --ticks 600
```

In the browser, cycle seeds or pause a replay. **Play this map** asks for confirmation before replacing the party. **Back to satchel** keeps it. The preview runs a separate collision world. It checks each rolling hash while the campaign, score and dialogue remain paused. UI cues mark actual jumps, key pickups, gates and the exit.

[PCG verification](pcg.md) distinguishes three claims. **Structural** explores reachable mission and key states for softlocks. **Observed** checks navigation clearance and correspondence between locks and tiles. **Causal** replays a physical controller to the exit. For seed 3 the route is 85 cells and takes 668 simulation ticks. This proves a win through the approach. Combat and story choices have separate tests. The AI commands use a repeatable combat drill. Live guardian decisions are recorded in the Crypt trace.

### Check a mid-dialogue save

Use a fresh output directory. The pause and disconnection in this tour mean that presentation and simulation ticks differ.

```sh
"$M" crypt --headless --tour --route --seed 3 --lag 120ms \
  --ticks 2016 --save "$D/whole.msav" --trace "$D/whole.json"
"$M" crypt --headless --tour --route --seed 3 --lag 120ms \
  --ticks 1730 --save "$D/choice.msav" --trace "$D/choice.json"
"$M" crypt --headless --load "$D/choice.msav" --lag 120ms \
  --ticks 286 --save "$D/resumed.msav" --trace "$D/resumed.json"
cmp "$D/whole.msav" "$D/resumed.msav"
```

The first segment stops at simulation tick 1,247 with the choice pending. Both endings are playable. The scripted continuation finishes at tick 1,533 with the same bytes as the uninterrupted run. The `MCR1` payload holds a 33-byte header and two bytes of authoritative input per tick. It supports up to 216,000 ticks, one simulated hour. Longer sessions can continue playing, but a new save will fail without replacing the previous slot.

Restore silently rebuilds a fresh campaign and verifies both the simulation and story digests before use. It starts fresh device, mixer and network queues. A corrupt primary can fall back to a valid `.bak`. Check `restored_from` in the trace. The [journey test](../apps/lab/crypt_journey_tests.blood) checks the tour, normal resume and backup recovery on a temporary slot. The [disk tests](../pkg/save/atomic_io_tests.blood) inject file, flush, rename and directory failures. Run both without opening a display.

```sh
blood test --release --engine native apps/lab/crypt_journey_tests.blood pkg/save/atomic_io_tests.blood
```

## Outpost and the mix

```sh
"$M" outpost --preset captions
"$M" outpost --print-score > "$D/score.json"
"$M" outpost --tour --preset captions --score "$D/score.json" \
  --out "$D/outpost.mp4" --wav "$D/wet.wav" --trace "$D/wet.json"
"$M" outpost --tour --preset captions --headless --dry \
  --wav "$D/dry.wav" --trace "$D/dry.json"
```

Walk toward the waypoint. Ring the bell with Space or South, change rain with E or West and toggle the underwater snapshot with Shift or East. Listen to the material changes on the pier and the bell through shelter walls. P opens the pause menu. The guided route lasts 21.2 seconds, including 72 paused ticks. `--dry` bypasses room reflections and occlusion. The two traces should agree on `simulation_hash` and differ on `pcm_hash`.

The [audio mixer](audio-mix.md) consumes 800 stereo frames per presentation tick at 48 kHz. The 3D scene probes six directions and the 2D scene probes eight, both at 12 Hz. Each footstep records requested and scheduled transient frames. Each score switch records its request and actual musical boundary. The default graph uses 24,000 score frames per beat and a two-second bar. In the trace, `beats` uses the continuous output clock, including time in menus. The `score_frame` clock and transition boundaries exclude paused time.

A live trace reports each beat when it reaches the playback device. A device update can release several beats at once. A short windowed test can finish while beats are still queued. Use `--headless` or `--out` for an offline comparison that includes all mixed beats. Use `--score` with an edited copy of the exported graph to change sections and transitions. The host validates rates and stem names before play.

## Capture, accessibility and the shipping player

```sh
"$M" crypt --seed 3 --route --tour --lag 120ms \
  --out "$D/crypt.mp4" --wav "$D/crypt.wav" --trace "$D/crypt.json" \
  --settings-out "$D/settings.json" --bindings-out "$D/bindings.json"
"$M" crypt --atlas --seed 3 --out "$D/route.mp4" --trace "$D/route.json"
"$M" ui audit --steam-deck
"$M" crypt --vault --preset captions --still 94 --out "$D/full.png"
"$M" crypt --vault --preset captions --preview deutan --still 94 --out "$D/preview.png"
"$M" look compare "$D/full.png" "$D/preview.png" --flip --heatmap "$D/change.png"
```

The final comparison intentionally reports a perceptual difference and exits 1. Repeating the first capture without a preview should pass. Preview options are `protan`, `deutan` and `tritan`. Display correction operates on the scene before sRGB encoding. The HUD uses its own theme. The 1280×800 audit covers focus, text bounds, contrast, targets, prompts and scroll reveals. This is a preflight. A physical Deck, hardware rumble, on-screen keyboard and Steam overlay still need device testing.

Capture uses a scripted 60 Hz simulation, 30 fps video and 48 kHz stereo. `--still T` selects a zero-based presentation step. `--headless` skips GPU and speaker setup. `--hidden --ticks 120` exercises the live window and audio path. `--trace` writes observed JSON including decisions, UI transitions, score changes and probe samples. Use an integer-preserving JSON reader for 64-bit digests.

The [controls and accessibility guide](controls-accessibility.md) covers input triggers, haptic feedback and captions. Presets are `standard`, `comfort`, `vision`, `captions` and `motor`. Use `--settings` instead of a preset to read a saved JSON profile. Only `--settings-out` and `--bindings-out` write the changed preferences, separately from MSAV. Choose separate destinations for inputs and outputs.

```sh
blood build --release apps/player -o .myaku/bin/myaku-player
.myaku/bin/myaku-player --settings "$D/settings.json" --bindings "$D/bindings.json"
.myaku/bin/myaku-player --sandbox3d --settings "$D/settings.json" --bindings "$D/bindings.json"
```

The shipping app contains the 2D and 3D sandboxes. It reads the same files, including display correction, UI scale, contrast, stick preferences, simulation speed, 3D field of view and hearing options. The right stick moves the 2D cursor or turns the 3D camera. Hold Interact to grab. Move the camera while holding the grab to drag a 3D body. The triggers zoom. Primary chimes in 2D or toggles fly mode in 3D. North resets and Start opens the pause menu. Follow the active prompts after rebinding. The showcases, recording tools and diagnostic services are lab features.

## Compare two network clients

```sh
"$M" net play --clients 2 --lag 120ms
"$M" net play --clients 2 --net-profile wan120 --seed 42 --ticks 600 \
  --partition-at 120 --partition-ticks 180 --reconnect-at 421 \
  --trace "$D/udp.json" --out "$D/clients.mp4"
```

The first command opens two clients with an authority on three separate loopback UDP sockets. P cuts the focused link for three seconds and R reconnects it. The second records the predicted views, snapshot ages, link cues and final comparison. Replace `--out` with `--headless --transport memory` and choose another trace path for a reference. The per-tick samples and the final drain should match for this script. [Network play](net-play.md) explains the RTT convention, wire limits, recovery and `.tear` packet replay. Steam relays and native GameNetworkingSockets are deferred.

## Discover and shrink a failure

```sh
"$M" qa soak --ticks 216000 --seed 42 --out-dir "$D/soak"
"$M" qa fuzz --seed 42 --runs 16 --ticks 480 --fault oob --minimize --out-dir "$D/fault"
"$M" qa replay "$D/fault/shrunk_tape.json" --verify-checkpoint
"$M" qa replay "$D/fault/shrunk_tape.json" --verify-checkpoint --fault none
```

These checks exercise the platformer kit. The soak compares a restored twin every tick after the midpoint. The injected search and first replay exit 1 on purpose. The control with injection disabled exits 0. The [automated QA guide](automated-qa.md) describes novelty scoring, the minimization budget and how to read a failure signature.
