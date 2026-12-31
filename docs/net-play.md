# Local multiplayer over UDP

This guide covers two clients in one process on your own machine. To play between two processes or two machines with `myaku net host` and `myaku net join`, see [Two-player matches over UDP](multiplayer.md).

From the workspace root, run the default 2D sandbox.

```sh
myaku net play --clients 2 --lag 120ms
```

For a source checkout, replace `myaku` with `blood run apps/lab --`. A headless authority and two clients share one process and a fixed simulation clock. Each peer binds a distinct nonblocking UDP socket on `127.0.0.1` with an ephemeral port. The two client windows share one graphics device. Each draws a separate world from its own predicted body and interpolated remote snapshots. The server has no window.

Click either window and use WASD or the arrows to push the outlined body. Drag a body to grab it. **P** cuts traffic to that client for three seconds. **R** reconnects it with a new epoch. Escape or closing a window ends the session. With `--pad-to-seat`, the first two gamepads go to clients 1 and 2 in connection order. Without it they share the last seat. Focus changes release held keyboard and pointer input. Background clients continue to tick.

## Repeatable checks

```sh
myaku net play --clients 2 --lag 120ms --headless --ticks 240
myaku net play scenes/sandbox2d.json --net-profile bad-wifi --seed 42 \
  --partition-at 50 --partition-ticks 28 --reconnect-at 104 --headless --ticks 161
myaku net play --transport memory --net-profile wan120 --headless --ticks 300
```

Headless mode supplies two scripted seat inputs and skips window, GPU and audio setup. After exactly the requested simulation ticks, the authority freezes. The host continues polling and retrying the final sample through the configured faults for at most 512 network ticks. A `MATCH` requires every client to have received the same final tick, revision, input acknowledgements and replicated entity state. A missing final sample reports `INCOMPLETE` and exits 1. A detected desync also exits 1. Invalid arguments exit 2.

The observed summary includes a world digest, the scheduler transcript hash, sent and received traffic, payload bytes excluding UDP envelopes, delta and keyframe counts, repair requests, matched sample count and per-seat input acknowledgements. The transcript covers the deterministic fault schedule. The loopback coordinator waits for the current batch of accepted sends to reach the destination socket before advancing the tick. If a packet is still missing after four retries and 32 one-millisecond waits, the run fails with `LoopbackTimeout`. Disconnecting a peer cancels only its pending sends and receives. Ordinary LAN sockets remain nonblocking. Use `--transport memory` for purely virtual runs. The same packet encoders, client logic and authority run in both modes.

| Option | Meaning |
| --- | --- |
| `[SCENE]` or `--scene PATH` | A 2D scene, default `scenes/sandbox2d.json`. |
| `--clients 1\|2` | One or two client seats. The default is two. |
| `--transport udp\|memory` | Defaults to real UDP loopback. |
| `--lag 120ms` | Round-trip time before jitter. Half the RTT is rounded to the nearest tick in each direction. At 60 Hz, 120 ms gives four ticks each way, about 133 ms total. |
| `--jitter 15ms` | Uniform additional one-way delay from zero to the rounded tick count, inclusive. |
| `--loss 1%` | Independent per-send loss. Fractional percentages are accepted. |
| `--net-profile NAME` | `clean` is the default. `lan` requests 2 ms RTT. `wan120` adds 15 ms jitter and 1% loss to 120 ms RTT. `bad-wifi` uses 200 ms, 40 ms jitter, 5% loss and 2% reordering. Explicit settings override presets. |
| `--seed N` | Seed for the simulation and per-direction fault streams, default 42. |
| `--partition-at T`, `--partition-ticks N` | Cut both directions of client 1 starting at tick T. The default length is three seconds. Pending packets on the severed links are discarded. |
| `--reconnect-at T` | Reconnect client 1, discard stale traffic, reset input sequences and request a new keyframe. |
| `--headless --ticks N` | Run without graphics. The default is 240 ticks. |
| `--frames N`, `--hidden` | Bound a windowed smoke run. Hidden windows use one fixed simulation tick per frame. |

## Record both clients and inspect the network trace

```sh
myaku net play --clients 2 --net-profile wan120 --seed 42 --ticks 600 \
  --partition-at 120 --partition-ticks 180 --reconnect-at 421 \
  --trace wire.json --out clients.mp4
```

This runs the headless input script through the selected transport. Each half of the film uses that client's predicted body and interpolated remote bodies in a separate presentation world. The upper strip shows the authority tick and latest received tick. Bars in the lower strip show the last 168 ticks of snapshot age, capped at 64 ticks for display. A red bar marks a cut link. A gold bar marks a pending connection. Panned cues indicate link changes. The final second holds the comparison after the authority stops. Draining ends when both clients have the final snapshot or the retry limit expires. Redundant packets may still be in flight. MATCH compares the received snapshots to the authority. Each view can still show a different prediction or interpolation offset.

Recording needs the project font, a working GPU, FFmpeg and ffprobe. Use a 60 Hz scene and an even 2–7,200 ticks. `--out` selects offscreen rendering and accepts one or two clients. Omit `--hidden`, `--frames`, `--headless` and `--pad-to-seat`. To repeat the same input sequence with no GPU, replace `--out clients.mp4` with `--headless` and change the trace filename.

`--trace PATH.json` works in all three modes. Its `samples` array stores cumulative payload and codec counters and per-seat state at the end of each simulation tick. Each seat includes its connection epoch, partition flag, latest received tick, last acknowledged input sequence at the authority, queue depth, RTT ticks and prediction corrections. The lab retains up to 72,000 samples, counts any additional ticks in `omitted_ticks`, and always writes the last observation to `after_drain`. The final `status` is `MATCH`, `INCOMPLETE`, or `DIVERGED`. The digest covers the authority's final world. The transcript hash covers the fault schedule. Treat 64-bit integers as exact values when comparing files.

## Reproduce one divergent delivery

```sh
myaku net play --headless --ticks 60 --desync-at 30
myaku net replay .myaku/desync-30.tear
```

The first command intentionally perturbs one outgoing entity value. On a mismatch the lab saves the affected client's baseline, the exact received packet, the expected authority sample, the seed, fault profile and transcript hash. Use `--repro PATH` to choose the output file. Replay runs the delta decoder and the hierarchical world diff offline. A reproduced difference prints the first entity, field and both values with `[Observed]` evidence and exits 0. This versioned JSON file captures one delivery. It does not replay the whole interactive session or use the `tear-host` JSONL protocol.

## Network APIs

- `myaku_net.FaultyTransport.new(seed, peers, profile)` schedules through the existing `MemoryNet` fault logic. Supply `myaku_net.NetTransport` to its poll, receive and connection methods via `with_memory_net` or `platform.with_udp_loopback`. The scheduler operates on each directed link before handing eligible bytes to the transport. Call `profile` to change a link while running.
- `CoopSession.new(topology)` maps up to four seats to peers for `LocalCouch`, `LanHost`, `LanJoin` and `DedicatedHeadless`. A peer may own multiple seats. The lab uses the dedicated authority topology. The CLI binds only loopback sockets.
- `BODY_SCHEMA` supplies field labels, quantization and prediction tolerances. `NetSchema.project` filters a state for one viewer and applies `Once` and owner visibility. Keep separate peer baselines for different projections. The sandbox has one shared, fully relevant projection.
- `DeltaBatch.new(capacity)` reserves SoA columns and an index list. For push-based producers use `clear`, `stage(slot, before, after)` once per changed slot in ascending network ID order, then `write`. Clearing and writing visit the active list. `encode` adapts complete sorted snapshots by merging their rows, which costs a linear scan. Reserve enough slots for updates, spawns and despawns together.
- `BaselineWindow.new()` retains 32 snapshot samples in insertion order. `encode` uses the acknowledged tick or emits a keyframe for zero, evicted, or incompatible baselines. It also retries a keyframe if a delta exceeds the packet or staging capacity. `decode` fails with `MissingBaseline` before applying a delta to the wrong tick. A client then acknowledges zero in its next input bundle.
- `LeadEstimator.observe` tracks input lead and jitter in Q8. Its `ClockNudge` travels in each snapshot. `InputClock.advance` applies the bounded ±20,000 ppm adjustment to client input sampling. Authority physics always advances one fixed tick per step.

## Wire limits and measured sizes

Legacy `WireWriter`, `WireReader`, `sandbox-net` and the original multiplayer tests use protocol v1 by default. Net play uses a distinct handshake build tag, v1 control messages and opt-in v2 input and snapshot frames. `InputBundle` carries up to twelve consecutive samples plus a snapshot acknowledgement. Changed rows use the existing input codec, including the three 32-bit action masks. With a one-byte acknowledgement, twelve held samples total 39 bytes, or 52 bytes with action masks. Changing any controls adds a full row for that tick.

V2 snapshots carry ticks, revision, clock correction, input acknowledgements and a count of changed rows. Each row uses an unsigned ID gap, two kind bits, a 16-bit dirty mask for updates or spawns, and signed zigzag varints relative to the acknowledged state. A spatial rotation uses two bits for the omitted component and ten bits per remaining component. Its sign is canonicalized. All-zero planar rotation has a reserved code. The bit cursors and warmed encode path have zero-allocation budgets. Snapshot storage, receive-side reconstruction and transport queues can allocate.

The size assertions in `pkg/net/delta_tests.blood` use 96 contiguous IDs, small one-byte deltas and an 11-byte snapshot header. Values below exclude that header. Large gaps, large deltas and spawns cost more.

| Case | Payload per entity |
| --- | ---: |
| Legacy v1 | 59 B |
| Unchanged | 0 B |
| Moving 2D, five changed scalars | 8.25 B |
| Moving 3D, six changed scalars and rotation | 13.25 B |

The 3D fixture totals 1,283 bytes with its header. Packets are capped at 1,400 payload bytes. This host does not fragment large scenes. A full keyframe must fit the limit. One-way latency plus jitter is capped at 95 ticks to leave room for input history. Loopback UDP is for local development and has no authentication or Steam relay support.
