# Audio mixing and adaptive music

Use `myaku_audio.AudioEngine` in presentation. Run `step` as usual and pass its typed events to the director. A frame here means one left/right pair. For a 48 kHz game, pass 800 frames per 60 Hz tick, 400 per 120 Hz tick, or subtract successive absolute `tick * 48_000 / tick_rate` boundaries at other rates. Use `engine.pump()?` with an open sink or `engine.render_block_into(mut stereo)` with a caller-owned interleaved `[f32]`. Both use the same mixer. Do not run both on the same timeline.

Use `engine.set_accessibility(prefs)` when a player's settings change. The same mixer applies mono downmix and linked compression to live and offline output. Reduced dynamic range caps the HDR window at 18 dB, preserving any narrower authored range. Switching it off restores the authored width without restarting the release envelope or the transport. Route UI and dialogue through the master as usual.

## Outpost

Prepare banks and generator streams once. `seed_environment` resets all four generators and their levels. A later `set_environment` only retargets levels. Independent streams keep the wind identical when the weather changes.

```blood
let engine = myaku_audio.AudioEngine.new(48_000)
engine.attach_footsteps()
engine.seed_environment(seed)
engine.set_environment(myaku_audio.Environment {
    wind: 0.65, rain: 0.12, fire: 0.35, creak: 0.0
})
```

For normalized foley, use `engine.attach_cooked_footsteps()?` in place of `attach_footsteps()`. To apply HDR priorities to the modal bank, call `engine.cook_impacts([10.0, 14.0, 16.0, 0.0, 12.0])?` before playback. The five levels apply to Wood, Metal, Glass, Felt and Stone in bank order. Both calls can fail with `CookError` and preserve the prior bank on failure. The generated footsteps and environmental beds use the reference level. The original peak-normalized banks remain available for existing scenes.

Each level is in `[0, 1]` and defaults to zero. For each `OutdoorFootstepEvent`, forward its occurrence before rendering the tick. If the contact is already due, use zero lead. With lookahead use `(target_frame - engine.clock.mixed_frames) * 1000 / sample_rate` milliseconds, clamping past targets to zero.

```blood
let key = myaku_audio.OccurrenceKey {
    session_id: 1, producer: .Gameplay, id: e.occurrence_id()
}
let mat = myaku_audio.SurfaceMaterial.from_tag(e.audio_tag)
let pan: f32 = if e.foot_side == 0 { 0.13 } else { -0.13 }
let scheduled = engine.schedule_footstep_event(key, mat, 0.0, 0.8, pan)
```

`scheduled` is `Option<FootstepSchedule>`. Duplicate confirmations, zero gain and a missing bank return `.None` without consuming a shuffle draw. The 512-entry occurrence ledger keys by session, producer, tick and sequence. Reserve distinct sequences for distinct cues from one producer. Call `forget_events()` only on a new timeline. It resets the ledger and shuffle bags. Keep the ledger through rollback.

The 20 footsteps use material-major indices `footstep_clip_index(mat, variant)` for variants 0–3. Each stride has its own brush, heel, roll and toe. A new shuffle cycle cannot start on the prior cycle's last variant. The occurrence supplies ±80 cents and ±1.5 dB. In a schedule, `delay_frames`, `skip_frames` and `transient_offset_s` refer to output time after resampling. The requested transient frame relative to the call is `delay_frames + round(transient_offset_s * sample_rate) - skip_frames`. `source_start` is a fractional source frame. The existing `schedule_footstep(mat, target_in_ms, gain, pan)` uses a local sequence when the caller has no occurrence.

`engine.update_scrapes_3d(listener, cues)` accepts `[ScrapeCue3D]`. Supply the full active set, including an empty slice to release all contacts. A canonical body pair keeps its filter state. Speed shifts the band, force and speed control power. Set `rolling: true` for texture pulses and `roughness_wavelength_m` from the contact surface for spacing. A zero wavelength selects the dominant material. `live: false` selects the original pre-baked loop.

## Crypt

Cook short effects outside the audio loop and keep the returned bank indices. `SfxrParams.preset` accepts `.Coin`, `.Jump`, `.Laser`, `.Explosion`, `.Hit`, `.Powerup` and `.Blip`. `synthesize_sfxr(rate, params, seed)` returns a raw `PcmClip` for audition or WAV export.

```blood
let hit = engine.register_sfxr(myaku_audio.SfxrParams.preset(.Hit), seed, 12.0)?
engine.set_environment(myaku_audio.Environment { fire: 0.65, creak: 0.28 })
let seq = engine.trigger_clip_event(key, hit, 0.8, pan, .Sfx)
let state = myaku_audio.compute_occlusion([center, left, right])
let _ = engine.set_voice_occlusion(seq, state)
```

`trigger_clip_event` returns zero when rejected. Nonzero voice sequence numbers survive slot reuse. `set_voice_occlusion(seq, state)` returns false for stale sequences and non-world buses. Initial occlusion applies before the first sample, with later changes ramped over 80 ms. A direct `ImpactCue`, `ImpactCue3D` or `ScrapeCue3D` also accepts `occlusion: state`. Local physics cues use session 0 and distinct 2D and 3D producers. Local impacts use shuffled variants. Predicted and confirmed network impacts derive variants from the canonical pair, material and tick so cancelled predictions cannot perturb later hits. Both paths derive pitch and gain variation from the full occurrence key.

For sample-accurate sub-frame delayed and multi-layer hits (such as a `0 ms` crack paired with an `8 ms` low-end thump routed through the live `RoomReverb` and HDR window), use `engine.trigger_clip_delayed(key, clip_index, delay_frames, gain, pan, bus, playback_rate, occlusion)` or `engine.trigger_layered_event(key, layers, gain, pan, bus, occlusion)` with up to `MAX_AUDIO_LAYERS` (4) `AudioLayer { clip_index, delay_ms, gain, playback_rate }` entries (`occlusion` here is an `f32` amount from `0.0` open to `1.0` blocked, distinct from `OcclusionState` above). Use `play_predicted_clip_delayed` / `play_predicted_layered_event` for client-predicted triggers: `reconcile_audio` confirms or cancels all layers of an occurrence group atomically across full 32-bit `id.seq` values, still-delayed unstarted voices do not duck the HDR window before onset, and cancelling an unemitted voice retires it silently with zero click.

### Ray queries

The host owns either 2D or 3D intersection tests, listener space and self-hit exclusion. Call `acoustic_probe_due(tick, tick_rate_hz)` once per fixed tick for a 12 Hz cadence. Pass the measured elapsed seconds into `engine.update_room(rays, dt_s)`. It accepts six opposing rays in +X, −X, +Y, −Y, +Z, −Z order or eight uniformly distributed directions. Eight planar directions use an approximate spherical room. Invalid ray counts return false and preserve the previous room. Distances use metres.

- Send `myaku_audio.AcousticRay.miss()` for sky or beyond 40 m. Use `myaku_audio.AcousticRay.hit(distance_m, pan, material)` for a nearer hit. Pan is the ray direction dotted with the listener's right vector.
- Get a copyable `surface.AcousticMaterial` from `registry.acoustics_for(id)` (an option), `s.audio.acoustics()`, or `tag.acoustics()`. Optional `AudioSurface` overrides for `absorption`, `transmission_loss_db`, `roughness_wavelength_m` and `occlusion_min_cutoff_hz` inherit the tag when omitted.
- For each important emitter, cast to the source and optionally to points 0.25 m left and right. Count only hits between listener and emitter. Pass `[center]` or `[center, left, right]` to `compute_occlusion`. A clear side path around a blocked center limits occlusion and biases the pan toward the open side.
- `engine.reverb.room` exposes volume, surface area, mean free path, mean absorption, openness, Eyring RT60 and up to six early reflections. `estimate_room(rays)` gives an unsmoothed first reading. The live probe smooths distances over 250 ms. For a separate listener estimate, create `let probe = myaku_audio.AcousticProbe.new()` and call `probe.update(rays, dt_s)`. Its shared stereo return crossfades taps and fades out at open sky. Four 4096-sample f32 lines use 64 KiB. A separate mono history stores 120 ms of early reflections.

### Levels and mix states

`cook_clip(move clip, loudness_db)`, `engine.register_cooked_clip(move clip, loudness_db)`, `register_cooked_wav(bytes, loudness_db)` and `register_sfxr(params, seed, loudness_db)` are load-time operations. Blood measures and masters stereo clips to −24 LUFS. Registration rejects a miss above ±2 LU, true peak above −1 dBTP, LRA above 20 LU, malformed or silent PCM, and a mismatched rate. WAV registration resamples first. Read `engine.clip_measurement(index)` for the measured result. The original `register_wav_clip` keeps its original gain and peak cap for compatibility.

Authored `loudness_db` in [−80, 80] sets relative priority independently from the measured level. The default HDR window has a 0 dB threshold, 2∶1 ratio, 30 dB range, 18 dB active range and 400 ms release. A +40 dB effect can lift the window 20 dB. Concurrent effects use the maximum. A cooked envelope prevents quiet tails from holding it open. A culled voice continues advancing. `engine.set_hdr(myaku_audio.HdrConfig { active_range_db: 0.0 })` bypasses HDR. `engine.hdr.top_db` and `bottom_db` expose the current window.

`engine.set_snapshot(.Underwater, 250.0)` takes milliseconds. The four names below also parse via `MixSnapshot.from_name(name)`. Retargeting blends from the current dB, log frequency and linear send. User faders and mutes remain independent.

| Name | Enum | Music gain and low-pass | Sfx gain and low-pass | Ambience |
| --- | --- | --- | --- | --- |
| `normal` | `.Normal` | unity, bypass | unity, bypass | unity, bypass |
| `underwater` | `.Underwater` | −3 dB, 1200 Hz | −6 dB, 700 Hz | unity, 950 Hz |
| `pause_menu` | `.PauseMenu` | −9 dB, 900 Hz, transport frozen | muted | muted |
| `low_health` | `.LowHealth` | −2 dB, 2400 Hz | −3 dB, 3000 Hz | −4 dB, 2800 Hz |

UI and dialogue bypass HDR, snapshot filters and reverb sends. Dialogue keys the existing Music and Ambience ducker once per frame. Sfx and Ambience feed the room after their faders. The stereo master passes through the existing 0.70 knee and 0.98 safety ceiling. `silence()` is a hard reset and clears pending playback and delay memory. Use the pause snapshot to resume at the same musical frame. A 64-frame ramp smooths the pause and resume edges while the room return follows the snapshot fade.

## Adaptive score

For the built-in three-section score, call `engine.attach_default_music(120.0)` at load time. Indices 0, 1 and 2 are explore, tension and combat. A director can change horizontal sections and vertical stems independently.

```blood
engine.request_music_section(1, .NextBar)
engine.music.set_intensity(0.6, 250.0)
engine.set_music_stem_gain(3, 0.3, 100.0)
```

The built-in score also accepts `engine.music.set_graph_intensity(x)` for automatic next-bar changes. The two ramp arguments use milliseconds. `.Immediate`, `.NextBeat`, `.NextBar` and `.NextPhrase { bars: 4 }` all use the first boundary at or after the next unrendered frame. At score frame zero this can mean an immediate switch. For a strictly future boundary use `engine.music.next_boundary_after(score_frame, .NextBar)`. Phrase boundaries count from the grid origin. Linear fades preserve the summed gain on correlated stems. Use equal power for uncorrelated material.

### A Crypt score

The following version 1 JSON uses path strings as keys in the host's resident clip table. No file access or string lookup occurs while mixing.

```json
{
  "version": 1,
  "sample_rate": 48000,
  "bpm": 120,
  "beats_per_bar": 4,
  "sections": [
    {
      "name": "crypt",
      "bars": 2,
      "post_exit_frames": 12000,
      "stems": [{"name": "bed", "path": "crypt-bed"}]
    },
    {
      "name": "danger",
      "bars": 2,
      "pre_entry_frames": 6000,
      "stems": [
        {"name": "bed", "path": "danger-bed"},
        {"name": "pulse", "path": "danger-pulse", "gain_db": -3}
      ]
    }
  ],
  "transitions": [
    {"from": "*", "to": "*", "exit_at": "next_phrase", "bar_multiple": 2},
    {"from": "crypt", "to": "danger", "exit_at": "next_bar", "fade_beats": 0.5, "stinger": "door"}
  ],
  "stingers": [
    {"event": "door", "clip": "door-accent", "pre_entry_frames": 1200, "sync": "next_beat", "min_repeat_ms": 900}
  ]
}
```

All `MusicAsset` clips must contain finite, nonempty interleaved stereo at the graph rate. At 120 BPM, two 4/4 bars take 192,000 frames. Supply exactly 204,000 frames for `crypt-bed`, 198,000 for each danger stem, and more than 1,200 for the accent. Use `graph.stem_frames(index)` to obtain the exact required length for other tempos. It rounds the complete loop once on the shared f64 grid. The three regions of a clip are the optional pickup, the repeating loop, and the optional exit tail. Only the loop enters `MusicSection.to_audio_buffer` for QA.

```blood
let graph = myaku_audio.MusicGraph.parse(json)?
let assets: Vec<myaku_audio.MusicAsset> = [
    myaku_audio.MusicAsset { path: "crypt-bed", clip: move crypt }
    myaku_audio.MusicAsset { path: "danger-bed", clip: move danger }
    myaku_audio.MusicAsset { path: "danger-pulse", clip: move pulse }
    myaku_audio.MusicAsset { path: "door-accent", clip: move door }
]
let transport = graph.compile(assets)?
assert engine.attach_music(move transport)
let danger_index = graph.section_index("danger") ?? 1
let door_index = graph.stinger_index("door") ?? 0
```

A successful compile owns its resident clips. Release the asset table if no other consumer needs it. `MusicGraph.parse` and `graph.compile` return typed `MusicGraphError` failures for invalid data. Unknown fields at every level fail. The graph accepts 40–240 BPM, 1–32 beats per bar, rates of 8–192 kHz, 1–64 sections of 1–256 bars, 1–4 named stems per section, up to 4,096 rules and 256 stinger bindings. Stem trim is in [−80, 0] dB. The first stem starts at unity, the other stems at zero. Set their gains explicitly or use intensity.

- Call `engine.music.request_graph_section(danger_index)` to schedule the authored rule. A successful request returns `.Some(boundary_frame)`. Read `engine.music.last_transition` after mixing for the source, destination, request frame, scheduled boundary and actual switch frame. Repeating a pending request retains the original timing.
- Cover each directed pair of distinct sections. An exact selector wins over a one-sided wildcard, then the global `"*"` fallback. Equal specificity uses declaration order. Duplicate selectors fail. `exit_at` and stinger `sync` accept `immediate`, `next_beat`, `next_bar` or `next_phrase`. A `bar_multiple` of 1–256 on the last two sets the phrase length. Default section fade is 0.25 beats, `fade_curve` is `linear` or `equal_power`. A zero fade switches on the boundary sample.
- `use_pre_entry` and `use_post_exit` default to true. The pickup is layered once before entry. The outgoing tail starts at the switch, with captured stem gains, in addition to the loop crossfade. Leave headroom for overlapping tails and stingers. Four concurrent tails and eight scheduled or playing stingers are available. Excess requests increment `tails_dropped` or `stingers_dropped`.
- `engine.music.trigger_stinger(door_index)` returns the accent frame, or `.None` on rejection. A rule's linked stinger targets the section boundary. An independent stinger follows its own `sync`. The longest `min_repeat_ms` on any alias of a clip applies to all its names. On short notice, `short_lead` defaults to `drop_pickup` and starts at the accent. `trim_pickup` plays only what fits, `defer` waits for a boundary with room for the full pickup, and `skip` rejects the request.
- For automatic scoring, call `engine.music.set_graph_intensity(x)` with a normalized target. Order up to four sections from calm to intense. A 256-frame control loop smooths upward over 1.5 s and downward over 4 s. Rising thresholds are 0.30, 0.55 and 0.80, falling thresholds are 0.15, 0.40 and 0.65. A two-second dwell, a pending switch, an active crossfade or a stinger inhibits section changes. `clear_graph_intensity()` returns control to the director.

## Beats and local input

Register up to eight cursors. The second argument is a period in beats, independent of the event label. A new hook starts strictly after the current playhead. The 64-event queue orders ties by slot and drops the oldest on overflow, counted in `engine.music.hooks.dropped`. A short destination retains unread events.

```blood
let beat_hook = engine.music.add_beat_hook(.Beat, 1.0)
let bar_hook = engine.music.add_beat_hook(.Bar, 4.0)
let events = [myaku_audio.BeatEvent {}; 16]
let n = engine.poll_heard_beats(mut events)
for i in 0..n {
    let beat = events[i]
    // Use beat.kind, beat.index, beat.bar and beat.beat_in_bar in presentation.
    let _ = beat.index
}
```

Use `engine.music.remove_beat_hook(slot)` to stop a cursor. Each `BeatEvent` includes score `frame` and absolute `mixed_frame`. The live drain waits for the queue and device latency reported by the existing `AudioClock`. Offline renderers can drain by score time with `engine.music.poll_beat_events(through_frame, mut events)`. Both consume the same queue.

For each local player initialize `let cal = myaku_audio.BeatAutocalibration.new(48_000, 120.0)` using the score tempo. Read the platform clock and speaker estimate at the same instant, then call `engine.judge_beat(mut cal, anchor_ticks_ns, event_ticks_ns, 60.0)`. Both timestamps are in nanoseconds on the same monotonic clock and the last argument is the hit window in milliseconds. The result is `Option<BeatJudgment>` with `hit`, `index`, `boundary_frame`, `heard_frame` and signed `error_frames`. Only hits update the eight-second leaky integrator. Its correction is limited to half a beat.

`engine.music_frame_at(heard_frame)` accounts for late attachment and the most recent 32 pause or resume spans. A tap before attachment, in a paused span or outside retained history yields `.None`. Convert a successful local judgment to the game's deterministic action in the next input frame. Keep timestamps, calibration, hearing latency and presentation cues out of simulation state and replay input.

## Declarative Audio Banks (`AudioBankDoc`)

Authored sound banks, adaptive music graphs, and beat markers live in canonical `AudioBankDoc` JSON (`schemas/audio-bank.schema.json`, `pkg/author/audio_bank.blood`). `myaku_audio.AudioBankRuntime` (`pkg/audio/bank_runtime.blood`) decodes the exact same JSON wire format with zero `author`/`mcp`/`studio` dependencies so `myaku-player` stays lean.

- **`buses`**: optional `{ bus, gain, muted }` entries (`master`, `music`, `dialogue`, `sfx`, `ambience`, `ui`), finite linear gain in `[0.0, 2.0]`.
- **`cues`**: up to 1,024 cues across five kinds:
  - `modal`: surface strike synthesis (`wood`, `metal`, `glass`, `felt`, `stone`) with `velocity`, `pitch_hz`, and `decay_ms`.
  - `sfxr`: preset (`coin`, `jump`, `laser`, `explosion`, `hit`, `powerup`, `blip`, `custom`) plus optional oscillator, envelope, and filter overrides.
  - `layered`: `1..=4` child cue references with `delay_ms`, `gain`, `pan`, and `pitch_scale` (cycles rejected).
  - `spatial`: inner cue reference with `ref_distance`, `max_distance`, `rolloff`, `pan`, `occlusion_db` (`0.0..=18.0` dB loss), and `reverb_send`.
  - `wav`: jailed relative `.wav` path with optional `looping`, `trim_start_ms`, and `trim_end_ms` (missing blobs fail explicitly with `BankRuntimeError.MissingWav`).
- **`music`**: optional `MusicGraphDoc` with `bpm` validated against `MIN_MUSIC_BPM..=MAX_MUSIC_BPM` (`40.0..=240.0`) for `MusicTransport`, `beats_per_bar`, `sections` (`1..=4` stems), exhaustive `transitions`, and `stingers`.
- **`beat_markers`**: `{ id, bar, beat, event_tag, cue_id, window_ms }` markers exported with integer sample frames for VFX and combat sync.

### Bus Hierarchy, Headroom & Soft Limiting

| Bus | Default Linear Gain | Role |
|---|---|---|
| `master` | `1.00` | Final bus feeding soft limiter and output stream |
| `music` | `0.75` | Adaptive `MusicTransport` (ducked by dialogue) |
| `dialogue` | `1.00` | Sidechain key driving `DialogueDucker` |
| `sfx` | `0.90` | Impacts, modal/sfxr/layered cues, footsteps, hitstop filter |
| `ambience` | `0.65` | Environment beds and spatial ambience (ducked by dialogue/combat) |
| `ui` | `0.80` | Crisp UI cues (exempt from mix snapshots) |

- Synthesized clips cap at `MAX_SAFE_PEAK` (`0.65`); decoded WAV clips cap at `QA_CLIP_CEILING` (`0.99`).
- `mix_outputs` routes master output through `soft_limit` (`SOFT_LIMIT_KNEE = 0.70`, `SOFT_LIMIT_CEILING = 0.98`) so summed polyphony never clips or emits non-finite samples.
- Bus gain updates slew over `BLOCK_FRAMES` (`256` frames) via `GainRamp`.

### Zero-Allocation Hot Trigger Contract

All clip synthesis, WAV decoding/trimming, `MusicGraph` compilation, and cue flattening run at cold load time in `AudioBankRuntime.compile_into_engine(mut rt, mut eng)`. Warmed playback triggers compiled slot indices directly:

```blood
@budget(max_heap_allocs: 0)
let fired = rt.trigger_cue_slot(mut eng, slot, key, gain_scale, pan_override, predicted)
```

Deduplication runs through `eng.reconcile_ledger` (`OccurrenceLedger`) per `(session_id, producer, tick, seq, layer_index)`, preserving per-layer delay, pan, playback rate, occlusion, and priority across up to `4` flattened layers with zero heap allocations.

### Procedural `synth:` Stems & Beat Sync

`MusicStemDoc.path` and `StingerDoc.clip` accept relative `.wav` paths or `"synth:<preset>"`. Built-in exact-integer-cycle stereo presets include `synth:arcane_pad`, `synth:arcane_harp`, `synth:arcane_pulse`, `synth:sentinel_pulse`, `synth:shrine_taiko`, `synth:shamisen_lead`, `synth:crystal_chime`, `synth:bass_pulse`, and `synth:ward_stinger` (unknown names synthesize deterministically from their FNV-1a hash).

`AudioBankRuntime.export_beat_markers(duration_s, tick_rate_hz)` expands authored markers and repeating beat grid pulses sorted by integer frame `round(beat_abs * frames_per_beat)`, guaranteeing `<= 0.5` sample alignment error (well below the 1-frame 60 Hz budget of `16.667 ms`).

### Code Mode Ops, CLI & `observe.audio_qa`

| Surface | Entry Point | Evidence |
|---|---|---|
| `myaku.audio.cues` | Inspect cues, buses, music sections, and beat timestamps | `Structural` |
| `myaku.audio.emit` | Validate canonical `AudioBankDoc`, store JSON artifact, optionally save if `allow_writes` | `Structural` |
| `myaku.audio.render_wav` | Bounce via `AudioBankPort`, store 16-bit RIFF/WAVE artifact, run `observe.analyze_audio_qa` + beat sync check | `Observed` |
| `myaku.audio.audit` | Audit stored WAV artifact, workspace `.wav`/`.json`, or inline bank | `Observed` |
| `myaku audio cues` | `lab_app.handle_audio_command(["cues", ...])` | `Structural` |
| `myaku audio render-wav` | Write deterministic 16-bit PCM `.wav` (+ optional `--beats-out` JSON) | `Observed` |
| `myaku audio audit` | Audit `.wav` or bank JSON (`--target-lufs`, `--lufs-tol`, `--json`) | `Observed` |

`pkg/myaku_mcp/audio_ops.blood` defines `service AudioBankPort` plus standalone `PureAudioBankPort` (zero `myaku_audio` dependency). `apps/lab/commands_audio.blood` provides `EngineAudioBankPort` backed by the real `myaku_audio.AudioEngine`, plus `render_bank_to_wav_file` for offline showcase bounces.

`observe.analyze_audio_qa` (`pkg/observe/audio_qa.blood`) checks `loudness` (`target_lufs ± lufs_tol`, default `-16.0 ± 1.0 LUFS` in `audio.audit`; `± 12.0 LU` in `render_wav`), `true_peak` (`<= -1.0 dBTP`), `clicks == 0`, `clipping == 0`, `|dc_offset| <= 0.005`, and optional `loop_seam`. Beat timing splits cleanly into `.Structural` beat-grid arithmetic (`audio.beat_grid`) and `.Observed` PCM onset detection (`audio.beat_onset_sync`, verifying actual waveform energy within `+/- window_ms`, default `16.667 ms`, around each fired cue marker).

## Verification

Run `blood test pkg/audio/*tests.blood pkg/surface/*tests.blood` to exercise the two packages. The tests use generated tones, impulses, synthetic ray hits and a Blood sink. The active six-bus test compares every sample from a contiguous render with partitions of 1, 128, 256, 257, 59 and 777 frames. Both it and the 64-block stream refill test check the difference in `std.perf.heap_allocs()` inside warmed operation windows, in addition to the runtime heap budget. Asset decoding, cooking, graph compilation and bank construction happen before those windows.

For declarative audio banks, MCP ops, and lab CLI integration, run:

```sh
MTL_DEBUG_LAYER=1 blood test --frozen --engine native pkg/audio/bank_runtime_tests.blood pkg/myaku_mcp/audio_ops_tests.blood
blood check --frozen pkg/audio pkg/myaku_mcp apps/lab
blood lint --frozen pkg/audio pkg/myaku_mcp apps/lab
```

The room model shares one diffuse field per listener. It approximates a box or sphere from the supplied rays and has no knowledge of doors, geometry between samples or propagation paths through adjacent rooms. The graph plays resident PCM and stores one pending section change. Queue and tail capacities are fixed. Verify listener orientation, metre scale and hardware latency in the host when integrating a scene.
