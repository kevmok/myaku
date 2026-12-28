# Narrative, quest history, sequencing and MSAV

[The end-to-end test](../pkg/save/story_tests/story_tests.blood) is a small consumer of the public APIs. It finds a key before a conversation, checkpoints a pending line and a delayed reply on disk, switches locale, resumes a fractional playhead, then skips to a quest unlock.

Keep the compiled assets outside mutable world state. During `step`, supply deterministic `core.EventOccurrenceId` values and return the typed events to your caller. Resolve text, dispatch presentation effects and perform disk I/O outside the simulation. Capture the game-owned event cursor alongside the checkpoint.

## Two objectives with an early pickup

`gameplay.QuestDef` owns authored content. Pair each objective with a stable numeric ID in definition order, then describe dependencies by ID. Keep the mapping with the content when reordering objectives.

```blood
let registry = tags.TagRegistry.compile(["Talk", "Find.Key"])?
let def = gameplay.QuestDef {
    id: 7, title_key: "quest.key"
    objectives: [
        gameplay.ObjectiveDef { event_tag: "Talk" }
        gameplay.ObjectiveDef { event_tag: "Find.Key" }
    ]
}
let graph = quest.Graph.from_gameplay(def, registry, [101, 102], [
    quest.Link { from_id: 101, to_id: 102 }
])?
let journal = quest.Journal.new(graph)
let key = gameplay.QuestSignal {
    id: core.EventOccurrenceId { tick: 4, seq: 0 }
    tag: registry.lookup("Find.Key") ?? tags.TAG_INVALID
}
let talk = gameplay.QuestSignal {
    id: core.EventOccurrenceId { tick: 7, seq: 0 }
    tag: registry.lookup("Talk") ?? tags.TAG_INVALID
}
assert journal.observe(graph, registry, key)? == 1
assert journal.events()[0].early_completion
assert journal.row(graph, 102)?.status == .Locked
assert journal.observe(graph, registry, talk)? == 1
assert journal.complete(graph)? && journal.changes().len() == 2
assert journal.observe(graph, registry, key)? == 0
let branch = journal.rollback(graph, 1)?
assert !branch.complete(graph)?
```

The adapter runs shared definition validation, binds hierarchical event tags, subject filters, required amounts and optional objectives, and exposes the localized title through `graph.title_key()`. Gate signals on the game's accepted quest lifecycle. Acceptance, required flags, deadlines, account and reward transactions remain in `gameplay`. The graph only projects objective progress.

- `Graph.compile` also accepts compiled numeric objectives and links directly. Links default to `.Completed` and can instead require `.Failed` or `.Skipped`. Joins default to `.All`. Pass a fifth argument to `from_gameplay` for a join per objective.
- `.Any` unlocks after a matching parent. `.Xor` takes at least two completion parents with disjoint sibling groups. The first eligible completion cancels its peers. Ties on simultaneous unlock use event order. The compiler rejects duplicate IDs, missing nodes, invalid groups and cycles.
- `journal.record(graph, occurrence, node_id, .Completed)?` accepts explicit actions. Locked objectives retain progress until their prerequisites are met. `.Reverted` appends a reset and can relock descendants. `rollback(graph, seq)` returns a separate branch through that sequence number.
- Each recorded pair of source occurrence and objective is idempotent. A conflicting action fails. Read `changes()` before the next signal for the resulting row changes in ID order. Reserve expected history capacity with `Journal.new(graph, count)` to avoid growth on the simulation thread.
- Persist `journal.events().to_vec()` and restore with `quest.Journal.replay(graph, history)?`. Replay checks graph revision, sequence, occurrence uniqueness and early flags, then clears transient changes.
- For a known compatible content change such as inserting an optional goal, a game migration can call `quest.Journal.rebase(new_graph, old_graph.revision(), history)?`. This checks the expected old revision and replays the actions by ID under the new rules. The game decides compatibility. Changed meanings or removed objectives may require a custom event transform.

## Resume an interrupted conversation

```blood
let intro = i18n.LineKeyId.of("gate.intro")
let program = narrative.Program.compile([.RunLine { speaker: 8, line: intro }, .Stop])?
let vm = narrative.Vm.new(program)
let first = vm.step(program, .Poll, core.EventOccurrenceId { tick: 8, seq: 0 })?
let bytes = vm.checkpoint().to_bytes()
let resumed = narrative.Vm.from_bytes(program, bytes)?
assert resumed.step(program, .Poll, core.EventOccurrenceId { tick: 9, seq: 0 })? == first
let end = resumed.step(program, .Continue, core.EventOccurrenceId { tick: 10, seq: 0 })?
assert end.kind == .Finished
```

Build `let keys = catalog.line_keys()?` after installing string tables. Resolve a yielded ID with `keys.translate(catalog, line)?` or `keys.format(catalog, line, params)?`. Keys survive translation edits and locale changes. The index rejects distinct keys with a colliding ID. Renaming a source key changes its ID.

`.Poll` starts the VM or returns the pending event with its original occurrence. Deduplicate commands and voice playback using that occurrence. Supply a newer occurrence to acknowledge a line or command with `.Continue`, or a menu with `.Choose { index: 0 }`. Read the menu and command arguments with `vm.option(program, index)` and `vm.argument(program, index)`. The VM makes no engine calls.

The inline `Checkpoint` supports rollback with `Vm.resume`. Its little-endian `MVM1` form stores the program revision, pending yield, live stacks, variables, visits, choice turns and option addresses. Resume rejects a different program or malformed state. A step has a 1,024-instruction limit, 8 calls, 16 operands, 16 variables, 8 options and 64 visit counters. Faults leave the preceding checkpoint intact.

## Reactive barks

Compile `narrative.BarkRule` values once with `Rulebook.compile`. A `BarkRequest` names a concept and speaker. Provide one typed `Fact` per key and a monotonically increasing occurrence to `memory.select(book, request, facts, id)?`. Create the memory with `BarkMemory.new(book, seed)` and choose its scope per speaker or shared cast.

Rules are indexed by concept and ranked by tier, then the sum of criterion weights. Every criterion must match. Seeded reservoir sampling chooses among all eligible rules at the winning rank. Cooldowns, play-once counts and the random cursor live in `BarkMemory`. Reordered rules retain their identity. Save `memory.checkpoint()` and resume with `BarkMemory.resume(book, checkpoint)?`.

A result may include a delayed `followup`. Enqueue it explicitly with `queue.enqueue(reply, now)?` on a bounded `BarkQueue.new(limit)`. Drain `pop_due(now)` in priority then FIFO order. Expiry is inclusive through `ready_tick + max_age_ticks`. Save `queue.pending_view().to_vec()` and re-enqueue in order on load. For diagnostics, capture memory before selection and call `narrative.explain(book, before, request, facts, hit)?`. It verifies the observed selection and reports causal evidence only when changing one fact changes the winner.

## Sequencer

```blood
let timeline = sequencer.Timeline.compile(24000, [], [
    sequencer.Edge { tick: 12000, seq: 1, cue: .Audio { cue: 4 } }
    sequencer.Edge { tick: 12000, seq: 2, cue: .QuestAdvance { node: 101 }, skip: .FireOnSkip }
])?
let player = sequencer.Player.new()?
let edges = timeline.crossed(player.skip_to_end(timeline)?)
assert edges.next() is .Some(edge) && edge.target_sample == 24000 && edge.id.seq == 2
assert edges.next().is_none()
```

- One second is 24,000 ticks. `frame_tick(frame, fps_num, fps_den)?` floors the absolute rational time once. At 60 Hz, advance 400 ticks per simulation step. `sample_48k(tick)?` gives exactly two samples per tick.
- Sample camera cuts, scalar transform channels and animation clips with `timeline.sample(track, tick)`. Sections are half-open `[start, end)`. A gap returns `.None`. Each binding owns its spatial interpretation.
- Iterate `timeline.crossed(player.advance(timeline, elapsed_ticks)?)` for forward edges in `(previous, current]`, ordered by tick then sequence. The first unpaused step includes tick zero. A seek is silent. A skip only returns `.FireOnSkip` edges and preserves their IDs.
- `Player.new(num, den)?` carries fractional ticks across steps. Save the full JSON-serializable player including its start latch and remainder. Edge IDs and target samples are local to the timeline. Scope them by playback instance when combining timelines and map samples onto the mixer clock at dispatch.

## Safe disk save

The [consumer manifest](../pkg/save/story_tests/package.blood) shows the grants. A host application needs `.Fs` and direct dependencies on `save` and `platform.durable`, with `allow_ffi: true` on both dependencies and any intermediate dependency leading to `save`. Supply `provide { std.sys.Host, save.Native }` in the body of `main` or a test. Helpers can request `needs { save.Disk }`. A game chooses an existing writable directory and reserves the slot's `.tmp`, `.bak`, `.bak.tmp` and lock names.

```blood
provide { std.sys.Host, save.Native } {
    let path = std.path.join(save_dir, "slot.msav")
    save.write_atomic(path, save.Envelope {
        schema_version: 1
        metadata: save.Metadata { quest_title: graph.title_key() }
        payload: vm.checkpoint().to_bytes()
    })?
    let loaded = save.load(path, 1)?
    let restored = narrative.Vm.from_bytes(program, loaded.file.payload)?
    if loaded.source == .Backup { save.restore(path, 1)? }
}
```

Use a game-owned payload to checkpoint multiple systems together. The example saves just the dialogue. `save.load` verifies the header, payload and file checksums and returns the stored schema. For older versions, call [`save.migrate`](../pkg/save/migrate.blood) with a pure function from the old version and bytes to `.Some(next_payload)` for one version step. `.None` reports the missing step. Validate the resulting game state before committing it. Migration and load never write to disk.

### MSAV format 1

All header and footer fields are little-endian unsigned 32-bit words. CRCs use `std.hash.crc32`.

| Offset | Contents |
| --- | --- |
| 0 | Four ASCII bytes `MSAV` |
| 4, 8, 12 | Format version 1, game schema version ≥ 1, flags 0 |
| 16, 20, 24 | Metadata, thumbnail and payload lengths in bytes |
| 28 | CRC of bytes `[0, 28)` |
| 32 | JSON metadata up to 64 KiB, optional 320×180 PNG/JPEG/QOI up to 1 MiB, then payload up to 256 MiB |
| Last 8 bytes | Payload CRC, then CRC of all bytes before the footer |

`save.thumbnail(move rgba)?` encodes a 320×180 RGBA8 buffer as QOI. `save.preview(path, current)?` reads only the header, metadata and thumbnail, checks file size and inspects image headers. Use a full load before trusting the payload. Unsupported versions and flags return explicit errors. A future schema in either copy prevents overwriting it.

### Commit and recovery

1. Lock the slot, verify any previous primary, inspect the backup version and reclaim stale regular staging files. Reject symlinks and non-regular slot files.
2. Create a fresh sibling `.tmp`, write all bytes, flush the file and close it. On macOS the file barrier requires `F_FULLFSYNC`. On Linux it requires `fsync`.
3. When the primary is valid, stage its bytes in `.bak.tmp` with the same barrier. Compare the staged bytes in bounded reads, rename to `.bak` and `fsync` the parent directory.
4. Compare the staged primary, rename it over the slot and `fsync` the parent directory again. Until this rename the old primary remains visible.

The [platform barrier](../pkg/platform/durable/sync.blood) uses two isolated native symbols because Blood 0.0.25 permits fallback on an unsupported stable file or directory flush. A rejected barrier fails the write. After a rename a failure may leave the new copy visible, so reload before retrying. `save.supported()` checks the target OS. Actual volume support is determined by the flush operation.

A missing or damaged primary falls back to a verified backup. `save.restore` explicitly republishes the verified backup without rotating the primary over it. Temporary files never count as commits. The [disk tests](../pkg/save/atomic_io_tests.blood) interrupt and corrupt real temporary-directory writes at create, write, flush, close, rename and directory flush for primary, backup and restore. They simulate interrupted phases and injected I/O failures. Actual power loss and hardware write-cache behavior require host-specific testing.
