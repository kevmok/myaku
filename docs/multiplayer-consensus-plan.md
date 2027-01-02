# Multiplayer for creator games

**[v0.4.0](roadmap.md#multiplayer-for-creator-games) · Net 09–13** introduced the playable match. **[v0.4.1](roadmap.md#multiplayer-creator-tools) · Net 14–16** added creator tools. **[v0.4.2](roadmap.md#self-hosted-multiplayer-services) · Net 17–20** added self-hosted services. See the [release order for Net 21–36](#multiplayer-follow-up). Read [AGENTS.md](../AGENTS.md) and [the architecture](architecture.md#multiplayer-reference--purrnet-cheetah).

**Reuse Net 01–08 from [v0.3.6](releases/v0.3.6.md).** Net 01–03 cover the in-memory session, snapshots, Tear, lobby and reconnects. Net 04–06 cover development UDP and the optional GameNetworkingSockets binding. Net 07–08 prove two-process recovery and [installed host/join](multiplayer.md#what-runs) with external project inputs. Keep those tests passing. The sandbox runs engine code, so its `MATCH` result cannot prove the creator's simulation ran.

## Decisions and scope

| Architecture decision | Consequence for implementation |
|---|---|
| One running game, one set of rules | Use the same compiled creator simulation for practice, private hosting, Consensus, dedicated refereeing and replay. Change session models in the menu. A private room can transfer the host role during a match. |
| [Developer-controlled recovery and host migration](#recovery-and-host-migration) | The game chooses what happens to a disconnected seat and who can take over hosting. Myaku handles reconnection, catch-up and safe transfer of the match. |
| [Automatic multiplayer with optional controls](#automatic-multiplayer-with-optional-controls) | Creators write deterministic rules and supply inputs by seat. Myaku handles synchronization and rollback. Keep advanced settings outside the gameplay step. |
| [Automatic state management](#automatic-state-management) | Creators declare the authoritative state once. Myaku derives checkpoints, restoration, tick hashes and field diagnostics for supported types. Allow custom codecs for specialized storage. |
| Native Blood netcode | Study Cheetah as a primary reference. Keep Myaku's pure step, typed events, checkpoint format and observability. No Cheetah runtime, compiler, protocol or hosted account required. |
| [Modular multiplayer](#modular-multiplayer) | Ship a complete first-party stack. Developers can configure, extend or replace individual systems through documented Blood interfaces. Report which guarantees the selected combination preserves. |
| Independent transport and authority | Keep packet delivery behind `NetTransport`. The session owns the clock, input deadlines, seat membership and recovery. Players choose a room. The room supplies its policy. |
| [Secure multiplayer by default](#net-21--secure-multiplayer-by-default) | Require authenticated, encrypted public connections with individual seat authorization. Developers can supply trusted providers while keeping the game fully self-hostable. |
| Developer-controlled matchmaking | Myaku measures connection quality and enforces the room's [latency policy](#latency-and-matchmaking). The game or its backend chooses opponents, teams and server. |
| [Dynamic joining and lobby queues](#net-22--dynamic-joining-and-lobby-queues) | Games can change admission rules during play. A spectator can watch and queue for the next turn while every gameplay seat is occupied. |
| [Spectator modes and permissions](#net-23--spectator-modes-and-permissions) | Games choose who can watch, what they can see, how far behind play they are and which cameras they can control. |
| [Bandwidth management](#net-24--bandwidth-management) | Hybrid is the default. Creators can pin individual settings, leave all supported optimizations to Myaku or manage them manually. |
| [Version and content compatibility](#net-25--version-and-content-compatibility) | The developer decides which builds, mods and maps can play together and whether a room can offer missing content. |
| [Server lifecycle and autoscaling](#net-26--server-lifecycle-and-autoscaling) | Developers choose how rooms start, persist and stop. Operators can run a fixed pool or opt into automatic scaling on their own machines or through a provider. |
| [Network testing and load testing](#net-27--network-testing-and-load-testing) | Creators commit reusable multiplayer scenarios alongside their game. Developers, CI and agents run them headlessly through the CLI or MCP. |
| [Automatic connectivity](#net-28--automatic-connectivity) | Developers choose routing, privacy and relay budgets. Players follow an invite. Myaku finds an allowed route and recovers the session if the path changes. |
| [Match verification per playlist](#match-verification-and-anti-cheat) | Developers choose Casual, Consensus, Verified, Competitive or Custom for each playlist. The game decides which evidence it requires before accepting a result. |
| [Self-hosting for every service](#self-hosted-multiplayer-services) | Define independent provider interfaces as the room and join flows take shape. Every required role must have a first-party, self-hostable implementation. Keep third-party accounts and hosted services optional. |
| [Who can host](#who-can-host) | Developers can allow player hosting, community servers or both per playlist. A dedicated server can run a neutral coordinator alone or with a live referee. |
| [Game-defined inputs and commands](#net-29--game-defined-inputs-and-commands) | Developers declare controls and commands in Blood. Myaku supplies defaults for every stage. Creators can override each stage independently while retaining replay and field diagnostics. |
| [Larger multiplayer sessions](#net-30--larger-multiplayer-sessions) | Developers set player counts per playlist. Myaku benchmarks the actual game and offers advice without changing the configured limit. |
| [Visual corrections](#net-31--visual-correction-smoothing) | Myaku adapts smoothing to connection quality and correction size. Developers can override it at runtime and measure the added visual delay. |
| [Verified late joining](#net-32--verified-late-joining) | A playlist sets the minimum evidence required before a joining player can take control. |
| [Selective prediction](#net-33--selective-prediction) | Choose which permitted objects to simulate ahead. Measure the cost and accuracy of each choice. |
| [Hidden state](#net-34--hidden-state-and-visibility) | The authority filters data by audience, including during recovery and replay. |
| [Multiplayer live editing](#net-35--multiplayer-live-editing) | Creators control who can edit a development session. Shared gameplay changes take effect at the same tick. Structural edits require a validated migration. |
| [World streaming and sharding](#net-36--world-streaming-and-sharding) | Stream nearby regions first. Split authority only after measuring a bottleneck in one world. |

**Preferred default.** Recommend Authoritative Consensus for eligible games. One self-hosted process closes inputs and runs the live referee. Keep coordinator-only rooms and player hosting available. [Net 15](#net-15--determinism-diagnostics) explains when another supported model fits better. A recommendation never changes an existing project's settings or a running room.

**Open for measurement.** Measure the effects of input lead, prediction depth and history storage on latency, corrections, CPU and memory. The initial timing and missed-input policies below are testable starting points. Record changes against the same rally and network schedule.

**Scope.** Ping pong is the first test game. Paddles, swings, alternating hitters and scoring belong to that project. Use an independent racing game to prove that a creator can define different controls and room sizes with the installed SDK. Keep single-seat projects and the existing snapshot path working. Myaku-operated hosting and managed regional infrastructure remain separate decisions.

## Requirement — one game, zero gameplay changes between sessions

For a compatible deterministic game, **switching between offline play, player hosting, Consensus and a dedicated referee must require zero gameplay code changes**. Ship one client build. Players can leave a match and join a differently hosted one without restarting, rebuilding or changing launch flags. Choose the room's authority model and recovery rules before play. Host migration changes who runs a player-hosted room while preserving those rules and the match history.

The creator writes one Blood simulation for movement, spin, contact, scoring and events. The session supplies ordered seat inputs and handles prediction, corrections and confirmation. Keep hosting checks out of gameplay. A headless server can package that same simulation separately. Games that require secret state can omit full-world Consensus. Reject incompatible sessions before play and explain why.

### Automatic multiplayer with optional controls

**Default workflow.** Start with a local game that takes one input per seat. To play online, connect those seats to a session. For a deterministic match with public, restorable state, Myaku encodes and exchanges inputs, predicts pending ticks, schedules checkpoints, rolls back and deduplicates confirmed effects. The creator can add spin to a ball without registering a networked object, marking fields for replication or sending a remote call.

**Optional controls.** Expose typed settings for room authority, input prediction and performance limits. Keep replication and per-player visibility controls on session models that support them. Full-world Consensus still requires public state. Validate shared rules and encoding choices before play. A local prediction override can change what a player sees while waiting, but it cannot change a finalized input or the rule for a missing submission.

### Automatic state management

**The creator defines what affects the next tick.** Declare one typed Blood state for the match, including nested gameplay data, random generator state, timers and any solver history that affects future contacts. Follow the [state categories](architecture.md#three-explicit-state-categories). Keep camera shake, HUD animations and audio handles local. Reconcile sounds and effects through event occurrence IDs.

**Myaku derives what it needs from that declaration.** Use the same stable field order and identities for exact checkpoint capture and restore, authoritative hashes and field comparisons. Every supported field participates automatically, including new fields. Report an unsupported type at build time with its field path and a remedy. A creator can supply a custom codec for that type or optimize storage for a supported type. Require the same fresh-instance restore and replay checks for both paths.

**Keep synchronization specific to the session.** Consensus peers reproduce the state from finalized inputs. Adding a field does not send it over the network every tick. Keep [exact checkpoints, network snapshots and presentation snapshots](architecture.md#day-one-invariants-preventing-a-later-rewrite) separate. Record the state schema version with checkpoints and replays. Reject incompatible data before mutating a running match.

## Modular multiplayer

**Decision 30.** Developers can use Myaku's complete first-party stack, customize one policy or replace individual systems through documented, versioned Blood interfaces. Keep each built-in implementation usable without a third-party dependency or managed account. For example, a studio can use its own matchmaker and transport while keeping Myaku's lobbies, Consensus, rollback and replay tools.

| Replaceable systems | Contract to preserve or explicitly declare unsupported |
|---|---|
| Transports and relays | Delivery properties, payload limits, connection events and route changes. Forwarding traffic grants no authority. |
| Serialization and compression | Schema identity, size bounds, canonical values and round trips for recorded inputs. |
| Prediction and reconciliation | Provisional inputs, correction boundaries, checkpoint restoration and event deduplication. |
| Consensus and other authority models | Who finalizes each tick, how decisions are ordered and how authority transfers. |
| Replication and visibility | Permitted state per audience, baseline changes and recovery without disclosing hidden data. |
| Authentication, identity, lobbies and matchmaking | Stable participant identity, admission, seat ownership, room discovery and queue outcomes. |
| Server orchestration | Allocation, readiness, recovery and graceful shutdown of rooms. |
| Anti-cheat and verification | Evidence source, trust requirements, result status and reasons for rejection. |
| Spectating, replay and diagnostics | Authorized views, available history, revision metadata, trace fields and evidence quality. |

**Integration.** Bind implementations at session setup. Document inputs, outputs, ordering, lifecycle, errors, resource bounds and a working replacement example for each interface. Keep provider handles and platform calls outside the pure step. An adapter may implement several interfaces together. For an optional integration such as [Cheetah's custom engine API](https://purrnet.dev/docs/cheetah/custom-engine), identify which runtime owns simulation, timing and history. Do not run competing authorities or assume replay formats are interchangeable.

**Compatibility.** Each implementation declares its capabilities and requirements. Check the selected combination against the playlist at [admission](#net-25--version-and-content-compatibility). Compare shared protocol and gameplay semantics while allowing compatible local implementations to differ. Explain which optional features become unavailable. Refuse a missing required capability with the responsible component and a remedy. Never silently weaken security, visibility or verification. Record the versions and dependencies needed to reproduce the match.

**Conformance.** Publish the same contract tests for built-in and custom implementations with the SDK. Run them individually and in mixed configurations. Extend [Net 15](#net-15--determinism-diagnostics) and [Net 27](#net-27--network-testing-and-load-testing) to report each guarantee as passed, failed, unsupported or unverified through CLI, JSON and MCP. Distinguish a declared capability from observed test results. Include the build, configuration, scenario and first failure.

**Exit evidence.** From an external game, replace only the transport, then only the predictor, then both. Keep gameplay code unchanged. For identical finalized inputs, compare state hashes and event IDs with the built-in run. Force a correction and replay from a checkpoint. Try an adapter without rollback in a playlist where it is optional and one where it is required. Verify the reported limitation in the first and refusal before play in the second. Restore all defaults and run without external services.

## Who can host

The developer can enable player hosting and community servers independently for each playlist. For example, friends can host a private match while ranked play requires an approved dedicated server. Enforce the same policy at room creation and on every join through an invite, direct address, listing or matchmaker.

| Option | What a player can do when enabled |
|---|---|
| Host on this device | Play and host the match on the same machine. Friends can connect directly or through an approved relay. The player remains the host on either route. |
| Run a community server | Run the server package supplied by the game on a home machine or VPS. The operator can join as a player or leave the server running without occupying a seat. |
| Join a developer-approved server | Play on a trusted server with the playlist's required referee and result checks. |

Self-hosting needs no Myaku account or managed backend. A relay forwards traffic and leaves any local timing advantage with the player host. Choose a separate coordinator when both sides should connect as remote players.

Private matches over the internet must meet the same [connection requirements](#net-21--secure-multiplayer-by-default) as public matches. Keep v0.4.2 deployments on loopback or a protected network as described in the [release notes](https://github.com/kevmok/myaku/releases/tag/v0.4.2).

## What the player chooses

The game decides which actions to offer. A ping-pong menu could be this small.

| Player action | What the game does |
|---|---|
| **Play online** | Find a suitable room for singles or doubles. The playlist sets the hosting policy. |
| **Play with friends** | Create a private room or join by code. Offer **Host on this device** for players who want to run the match themselves. Creating an invite alone gives no hosting privilege. |
| **Watch and play next** | Watch the current match, join or leave the room's queue and accept or pass when a turn opens. Stay in the room between matches. |
| **Join a server** | Browse or enter an address for a community or dedicated server. Show region, ping and who runs it. |
| **Practice** | Start locally with a bot or another player. |

An invite or server listing identifies the room. Joining clients automatically adopt its supported policy. They never need to choose a transport, understand Consensus or agree on a protocol in chat. Tell players whether the match can survive the host leaving. During recovery, show who is reconnecting, whether play continues, any remaining time and the outcome.

## Recovery and host migration

**Treat the player seat and the host role independently.** In doubles, a bot could cover the departing host's paddle while a teammate takes over the room. On a dedicated server, the player who created the room can leave without triggering any transfer.

Expose typed presets and a game-defined policy for each scenario. Agree on the policy before play. Myaku detects connection changes, reserves seats, restores a checkpoint and catches players up. The game chooses the response, timing and fallback for each event.

| Event | What the developer can choose |
|---|---|
| A player drops or leaves deliberately | Set separate rules for each case. Pause, continue with defined inputs, use a game-supplied bot, open the seat to a replacement or end the match. Choose whether to reserve the seat and for how long. |
| The player reconnects | Return control immediately after catch-up or at a safe point such as the next serve. Define what happens if a replacement already owns the seat. |
| The grace period expires | Forfeit, keep the bot, admit a replacement, continue short-handed or end without a result. |
| The player host leaves or becomes unreachable | Configure planned handoff and unexpected loss separately. Allow automatic migration, wait for the host or end the match. Choose eligible successors, how to rank them, a timeout and the fallback if transfer fails. |
| A dedicated coordinator or referee disappears | Choose how long to wait for the service to recover and how to end an unrecoverable match. Preserve the room's trust requirements. A player cannot silently become the server. |

**Seat recovery.** Use a room clock for grace periods even when gameplay pauses. Resume a returning player from an exact checkpoint plus the missing finalized inputs and membership decisions. Verify the caught-up state before accepting control. Change the seat's controller at a tick boundary and reject old connections. Record bot inputs, replacements and policy outcomes so replay never has to rerun a timer, a bot or a matchmaking request. Only one controller can submit for a seat at a time.

**Host migration.** For a planned handoff, the outgoing host closes its last tick and relinquishes authority. For a sudden loss, stop confirming new ticks until the room can establish one successor with the complete finalized history. Restore a verified checkpoint, replay through the last confirmed tick and resume at the next tick under a new host epoch. Preserve the room, seat reservations, grace deadlines, score and confirmed cue IDs. Reject decisions from the old epoch, including when the former host reconnects.

**A timeout alone cannot establish who owns the room.** A migration-enabled room must have a way to prevent two disconnected groups from confirming competing results and to recover every confirmed tick. For example, a self-hosted service could record the active host and finalized decisions. Direct two-player rooms can hand off deliberately. If the link drops and neither player can establish exclusive authority, use the agreed wait or end policy. Explain unsupported configurations before play.

## Latency and matchmaking

**Before a match, the game chooses who plays where.** Give creators a typed way to probe candidate hosts or regions and read per-player round-trip time (RTT), jitter, packet loss, sample count and age. Mark stale or missing data as unknown. The game can pass those measurements to its own backend and combine them with skill, party size, region or time in queue. Keep matching and live network measurements outside the pure simulation step.

For example, two friends measure 20 and 100 ms RTT to one server and 55 and 60 ms to another. A game minimizing the worst connection picks the second server. A ranked queue could also limit the gap between players, widen its skill range as the wait grows or keep searching. The game chooses that tradeoff.

**At join, the host or coordinator checks the actual route.** Use fresh measurements for admission, including for direct joins and invites. Return an actionable reason when a limit is exceeded. Let developers configure the measurement window and thresholds per playlist. Tune the defaults with Net 12 data.

| Preset | Before the first serve | During play |
|---|---|---|
| Casual / private | Warn about poor or uncertain quality and let friends continue if the connection works. | Allow more scheduling slack within the room's limits. |
| Competitive | Apply the game's configured latency, jitter, loss and player-to-player RTT spread limits. Warn or decline as configured. | Bound lead adjustments more tightly and report sustained degradation. |
| Strict | Require fresh measurements within all configured limits. Retry incomplete probes or refuse the match with a reason. | Keep the agreed timing bounds. Never silently downgrade a ranked match. |

**During play, Myaku owns timing.** Predict local actions immediately. Use one shared input buffer and one deadline per tick. Adjust how far ahead each client submits inputs within the agreed bounds. A slow link never extends a closed tick. Monitor quality continuously and handle an actual disconnect through the room's reconnect policy. Record timing changes for diagnostics. Replay uses the finalized decisions without rerunning probes or matchmaking.

## What players would experience

You swing and see your paddle move immediately. Your machine predicts contact. If the other player put different spin on the ball, replay can turn your predicted hit into a miss. Announce the point once the room confirms the outcome. The question for the prototype is **how often does a player see a good return taken away?**

## One server can do both jobs

In the proposed Myaku design, **Consensus decides which inputs count. A referee decides what those inputs mean for the score.** The two roles can share a process and one clock. The server closes each tick once, sends the same record to everyone and, when refereeing, feeds that very record to its own copy of the simulation. The referee has the final say on outcomes and cannot reopen a tick.

| Room | Who makes the decision? | Implication for ping pong |
|---|---|---|
| Player host, direct or through a forwarding relay | One player's machine runs the match and decides the score. | Simple for friends. The host has a shorter path to the decision. Forwarding packets preserves that advantage. |
| Neutral input coordinator (Cheetah calls this Consensus) | A service with no player seat closes each tick. Every machine computes the result from that record. | No player owns the clock. The creator can leave without moving authority. The coordinator alone cannot certify a legal return. |
| Dedicated server with Consensus and a live referee | The same server closes inputs and runs the game, including contact and scoring. Clients still predict. | Both players get immediate feedback. Only the server awards the official point. This is the first option to test for competitive ping pong. |

The operator can enable the referee per room without a second server or a second connection. A community server can run either policy. Ranked play should use an operator the game trusts. Running either policy beside one participant can reintroduce a network advantage.

**One way to compare them cheaply.** Have the coordinator write the finalized inputs. Feed that record to a headless copy of the game after the match, then try feeding it live. Measure the extra work per room. In the live referee variant, the server publishes the official score and a state hash at each point. A mismatch stops the prototype for inspection. A production server would also need a way to repair the client's state.

## Match verification and anti-cheat

Choose a game-wide default and allow each playlist to override it. A ping-pong game could use Casual with friends, Verified for a ladder and Competitive for live tournaments, all with the same simulation. Keep verification separate from connection quality and hosting. A room using Consensus to finalize inputs can still require a live referee or an independent replay.

| Profile | Required checks | What the game can report |
|---|---|---|
| Casual | Validate seat, tick, input format and allowed values. Apply basic consistency checks. | The room accepted the result under its local rules. |
| Consensus | Compare participant state hashes for the same finalized ticks and history. Report missing comparisons and disagreements. | Which participants agreed, and through which tick. |
| Verified | An independent headless server replays the operator's match record using the matching game build. Hold the result pending until it reproduces the score and required state hashes. | The verifier reproduced the recorded outcome. |
| Competitive | A trusted live referee validates play as the match runs and issues the official result. | The referee ruled on the match in real time. |
| Custom | The developer names the required checks and adds versioned, game-specific validation rules. Preserve core input checks and any required referee or replay. | Which rules ran, who evaluated them and why each passed or failed. |

**Result handling.** Record the agreed profile and rule versions before play. The developer chooses how to handle missing evidence, disagreement or an unavailable verifier, including retry, review or ending without a result. Keep the result pending or disputed until its requirements are met. Never silently lower the required checks. Publish an accepted outcome once per match. A disagreement can indicate a simulation bug. Matching hashes or a successful replay cannot establish whether a human supplied the inputs.

**Portable match record.** Export a versioned record with match ID and source, gameplay and content revisions, schemas, rules, initial state, seed, tick rate, finalized inputs and missing markers, seat and authority changes, comparison hashes and claimed result. Exclude credentials and lab traces. Run the verifier against a separately installed matching build. Report the first divergent tick when available. A player-supplied recording can reproduce a rally for inspection. Official verification requires a record from a source the game trusts.

## What to borrow from Cheetah

Start with the [original video](https://www.youtube.com/watch?v=K68FaBjMdlc), [introduction](https://purrnet.dev/docs/cheetah?intro=1), [documentation index](https://purrnet.dev/docs/cheetah) and [source at the reviewed revision](https://github.com/PurrNet/Cheetah/tree/2fa11b3c2f49d66ea737f0a3bd201f190febeb7c). The combined coordinator and live referee is a Myaku design choice. Cheetah documents Consensus and dedicated hosting separately.

- **One gameplay implementation.** Keep simulation, player commands and local presentation separate. Give creators diagnostics for nondeterministic inputs and replay divergence. Use the same compiled game for a local match, a live match and its replay. See [how Cheetah works](https://purrnet.dev/docs/cheetah/how-it-works) and [the throwing example](https://www.youtube.com/watch?v=K68FaBjMdlc&t=748s).
- **One clock for the room.** The [video at 3:12](https://www.youtube.com/watch?v=K68FaBjMdlc&t=192s) and [Consensus guide](https://purrnet.dev/docs/cheetah/multiplayer/consensus) explain who closes ticks. The clients can disagree about the future while sharing one immutable past. No vote among players is required.
- **Keep corrections cheap and visible.** Measure checkpoint size, replay time and correction distance. Study [Cheetah's input timing](https://github.com/PurrNet/Cheetah/blob/2fa11b3c2f49d66ea737f0a3bd201f190febeb7c/engine/src/session_consensus.h#L325-L337), adaptive prediction and copy-on-write history if those measurements show a bottleneck. Start with ordinary snapshots of the small match state.
- **Separate the layers.** Compare [datagram delivery](https://github.com/PurrNet/Cheetah/blob/2fa11b3c2f49d66ea737f0a3bd201f190febeb7c/engine/include/purr/net.h), [session and prediction](https://github.com/PurrNet/Cheetah/blob/2fa11b3c2f49d66ea737f0a3bd201f190febeb7c/engine/include/purr/session.h) and [the Consensus replay check](https://github.com/PurrNet/Cheetah/blob/2fa11b3c2f49d66ea737f0a3bd201f190febeb7c/platform/tests/consensus/oracle.c). The [custom engine API](https://purrnet.dev/docs/cheetah/custom-engine) delegates the match to Cheetah. Myaku keeps the match in Blood so the same gameplay remains available to replay and inspection.

**Self-hosting evidence.** PurrNet publishes [PurrRelay](https://github.com/PurrNet/PurrRelay) for self-hosting and documents [dedicated game servers](https://purrnet.dev/docs/cheetah/multiplayer/where-a-match-is-played/dedicated-servers). Cheetah also includes a [loopback Consensus test implementation](https://github.com/PurrNet/Cheetah/blob/2fa11b3c2f49d66ea737f0a3bd201f190febeb7c/platform/tests/consensus_local.mjs#L1-L9). These sources leave self-hosting of the production Consensus service unverified. Plan for a small native Blood coordinator with its own protocol. No PurrNet account, Cheetah compiler or PurrNet wire compatibility is assumed.

### Where full-world simulation stops being useful

Every player can know the ball and paddle positions in ping pong. Adding a referee to this public input stream gives the match an official result, but it cannot keep information secret. Other games may need different answers to three independent questions.

- **What can this player know?** In [the video at 4:28](https://www.youtube.com/watch?v=K68FaBjMdlc&t=268s), the presenter describes switching to a host or dedicated server. Cheetah's [visibility rules](https://purrnet.dev/docs/cheetah/multiplayer/hiding-state) let the server withhold private state. Its standard Consensus rooms give everyone the full match. A private hand of cards requires filtering any inputs and events that would reveal it, too.
- **What does this client predict?** [Prediction range](https://purrnet.dev/docs/cheetah/multiplayer/settings/prediction) limits how much a client simulates ahead. A distant object can still be visible without being predicted.
- **Which server runs this area?** [Sharding](https://purrnet.dev/docs/cheetah/multiplayer/settings) divides a large world across servers by position. That choice alone determines neither what a client receives nor what it predicts.

Evaluate [prediction](#net-33--selective-prediction), [disclosure](#net-34--hidden-state-and-visibility) and [server placement](#net-36--world-streaming-and-sharding) independently. A game with private state should only offer sessions that enforce its visibility rules.

## The first experiment — one disputed swing

Use the [pinned 3D creator game](../tests/creator/pingpong3d/src/sim.blood) as a reference. Its [tests](../tests/creator/pingpong3d/src/sim_tests.blood) already exercise an aimed hit at tick 120, a miss and replay from checkpoint 96. It has one human input and an AI rival. Preserve the pinned fixture and its hashes. Build a separate multiplayer example with human-controlled paddles.

Replay the same serve under three delivery schedules. The table labels the **resulting game tick**. In the [pinned tape](../tests/creator/pingpong3d/scenarios/proof.json), input row `tick=119` advances the game from 119 to 120. The hit event is stamped 120. Restore the state before that input when correcting it. Keep this mapping explicit in the trace.

| What happens at tick 120 | Expected result |
|---|---|
| The coordinator receives the swing before close. One opponent learns of it after predicting a miss. | The return counts. The opponent rewinds and sees the corrected trajectory. |
| The hitter predicts a return but the swing reaches the coordinator after close. | The hitter rewinds too. The late packet cannot rewrite tick 120 or swing again on tick 121. |
| The swing was accepted but a client loses the decision packet. | Recover the original decision. A gap in delivery must never become a different ruling. |

The distinction between the last two cases is essential. Compare each run to an offline replay of **that run's finalized inputs**. Comparing all three to the same uninterrupted input tape would reject a legitimate late miss.

## Proposed session rules

1. **Agree before serving.** Apply the [compatibility policy](#net-25--version-and-content-compatibility) to the client build and content. Agree on the room's authority, recovery and verification policies, gameplay revision, simulation content, action map, input and state schemas, rules, tick rate and seed. Assign stable seats independently of connections. Start at the fixture's 60 Hz. Use one table coordinate system for both sides and map local camera aim into it before prediction or transmission.
2. **Submit for a target tick.** Estimate the room clock, send ahead and predict locally using exactly the input representation peers will decode. Adapt each seat's lead within the room's bounds while preserving one cutoff for everyone. Keep unclosed opponent inputs private in the first experiment.
3. **Close once.** On each deadline, the coordinator records the first valid submission per active seat or an explicit missing marker, in seat order. Reject stale epochs and out-of-window submissions. Repeated packets are harmless. Include membership changes at tick boundaries. Closing inputs requires no game code, even when the same server also referees.
4. **Resolve missing input identically.** Initially hold the last paddle target, clear motion deltas and never synthesize a swing. Use an explicit one-shot swing so the next held sample cannot recreate a lost press. Cheetah can [carry a late tap into a later tick](https://github.com/PurrNet/Cheetah/blob/2fa11b3c2f49d66ea737f0a3bd201f190febeb7c/docs/pages/input.md#L12-L19). Test that separately for buffered actions. A swing that crosses a point boundary must never hit the next serve.
5. **Reconcile all seats.** Advance confirmation only through consecutive decisions. Restore the checkpoint before the first disagreement and replay to the predicted present. Deduplicate effects by occurrence ID. Commit scores and point cues once. If history runs out, stop predicting and request the missing record. End the test match explicitly if recovery fails.
6. **Apply the [room's recovery policy](#recovery-and-host-migration).** For the first ping-pong fixture, pause on disconnect and forfeit after the grace period. Exercise a second policy that continues with a bot. Record each decision with its effective tick. A host change must preserve every closed tick.

## Where Myaku needs work

| Existing implementation | Proposed change |
|---|---|
| [Creator contract](../pkg/project/verify.blood) accepts one [ProjectTickInput](../pkg/project/input_v2.blood) per step. The [sandbox helper](../pkg/net/rollback.blood) merges controls. | Add an opt-in multi-seat step with one ordered input per seat and one world advance. Preserve single-seat games. Test opposing movement, independent aiming and simultaneous swings. |
| [SeatInputWire](../pkg/net/wire.blood) carries two aim components. The fixture uses a 3D ray. | Define a versioned gameplay input encoding. Test a quantized table target against the original hit and miss. Keep camera, zoom and feedback local. |
| [RollbackController](../pkg/net/rollback.blood) supports four seats but immediately confirms local submissions and rejects remote updates for the local seat. | Add a session path where local submissions stay provisional until the coordinator closes the tick. Preserve the existing controller's direct-session semantics. |
| [CoopSession](../pkg/net/coop.blood) maps four seats. [Host/join](../apps/lab/net_host_join.blood), the [scheduler](../pkg/net/scheduler.blood) and [Tear bridge](../pkg/net/tear.blood) assume narrower arrangements. | Exercise a coordinator plus two or four independent clients. Keep existing replay tokens valid. Add explicit deadline, retransmission and rejoin operations to the new test scenario. |
| [NetTransport](../pkg/net/transport.blood) already moves datagrams. | Keep clock, membership, decisions, acknowledgments and history in the session. Use [MemoryNet](../pkg/net/memory.blood) first, then run the same rules across processes. Keep platform APIs outside gameplay. |

## Work order and review gates

Net 09 establishes the input and replay contract. Net 10 uses it to settle a disputed return. Net 11 and the hosting comparisons in Net 12 can start in parallel after Net 10. Prove Net 11 reconnection before tackling Net 12 host migration. Net 13 integrates both. Use the same recorded rallies across steps so regressions can be reproduced.

### Net 09 — Offline singles

Start in [the creator step guard](../pkg/project/verify.blood), [input validation](../pkg/project/input_v2.blood) and [typed events](../pkg/project/lib.blood). Add an opt-in multi-seat path beside `ProjectGameV2`. For each tick validate one sample per active seat, order by seat, advance the world once and produce one event batch. Reject duplicate seats, mismatched ticks and incompatible action maps before mutating the world.

Keep the source of each input outside the step. Replace the second local controller with a recording of its inputs and verify identical per-tick hashes and events without changing the game rules.

Implement [automatic state management](#automatic-state-management) alongside the existing manual `ProjectGameV2` methods. Checkpoint a spinning ball before a bounce. Restore into a fresh match and compare every subsequent tick with uninterrupted play. Changing only `ball.spin` must change the authoritative hash. Changing only camera shake must leave it unchanged.

**Exit evidence.** Two independent human controls drive a separate compiled creator game offline. Demonstrate opposing movement and simultaneous input without merging the paddles. Save the seed, rules, action map, per-seat tape, checkpoint and expected hashes and events. Compare a fresh replay, a fresh restore from checkpoint 96 and a pass through the input codec. Changing just the aim must turn the test hit into a miss. Keep the [pinned creator proof](../tools/creator_proof/main.blood) passing unchanged.

### Net 10 — Consensus and rollback

Use [MemoryNet](../pkg/net/memory.blood), the [existing rollback tests](../pkg/net/rollback_tests.blood) and [Tear](multiplayer.md#find-and-keep-a-netcode-race). Separate a client's proposed input from the coordinator's decision, including for its own seat. Record the room, tick, active seats, accepted inputs or missing markers and membership changes. Derive the resolved samples identically on replay. Verify the earliest disagreement, restored checkpoint, replayed range and final state.

Compare fixed lead against the existing [per-seat lead controller](../pkg/net/clock_nudge.blood) under identical link schedules. Verify that lead stays bounded as jitter rises and falls, that adjustments never duplicate a swing and that a lagging seat cannot stall tick closure. Keep rollback bounded independently of lead.

Force a correction across the spinning ball's bounce. After rollback, compare spin, trajectory and score with an uninterrupted replay of the finalized inputs.

**Exit evidence.** Pass [all three swing schedules](#the-first-experiment--one-disputed-swing) under a virtual clock. Inject reordering, duplicates, burst loss, stale epochs and history exhaustion. Delivering a decision twice must do nothing. A conflicting decision must fail explicitly. Include a reproducible fault schedule, the first divergent tick if any, and a count of confirmed cues. A corrected miss must never announce a point for the wrong player.

### Net 11 — Doubles

Extend the local proof to two teams of two. Model the eligible hitter and serve rotation in the game. Include them, player cooldowns, spin and score in checkpoints. Extend the [scheduler](../pkg/net/scheduler.blood) and [Tear scenarios](../pkg/net/tear_tests.blood) to four seats while retaining the previous replay format for existing cases.

Extend the [lobby's seat reservations and events](../pkg/net/coop.blood) with the [developer's recovery choices](#recovery-and-host-migration). Keep detection and catch-up in the session. Feed only resolved seat inputs and gameplay decisions into the simulation.

**Exit evidence.** Swap seats independently of teams and connections. Show simultaneous contact and a creator disconnect in a neutral room. Test pause and forfeit, uninterrupted play with a bot, a timely reconnect at the next serve and a replacement followed by a late return. Exercise the exact grace deadline and stale packets. Verify one controller per seat, unchanged server authority and identical hitters, scores and events on replay.

### Net 12 — Hosting and fairness

Run the same game and scripted rallies across processes with a player host, then a self-hosted neutral server with its referee off and on. Use the existing [transport boundary](../pkg/net/transport.blood) and [directed link faults](../pkg/net/faulty_transport.blood). Hold deadlines and prediction settings constant. Compare controlled schedules first, then real machines and routes.

Keep the route, matchmaking provider and room authority independent. Any service needed for [host migration](#recovery-and-host-migration) must be runnable by the game operator from the first migration test.

**Exit evidence.** Provide reproducible server and join instructions for both neutral policies. The coordinator alone must work without loading gameplay. With refereeing enabled, verify that replaying the finalized record offline yields the referee's score and state hashes. A disagreement must be visible before the client commits the point. Compare both to player hosting using the measurements below.

**Fairness test.** Try equal round-trip times, then 20 ms versus 100 ms, then a four-player room with one jittery connection. Swap the bad link independently of who created the room, which side serves and who hosts. A neutral machine removes the host's local shortcut. Distance and jitter still matter.

**Custom matchmaking test.** Give a game-owned selector the [two candidate routes](#latency-and-matchmaking) and verify it can choose the more balanced server without changing engine code. Use the same impaired link to demonstrate a private warning with successful play and a strict refusal before the first serve. Test a stale probe, a direct join and a mid-rally spike. Verify the admission reason, unchanged room policy and identical replay for the same finalized inputs.

**Verification test.** Run the same rally under [all five profiles](#match-verification-and-anti-cheat). Reject an invalid seat input, detect a peer hash mismatch, replay a completed match on a separate headless process, compare the live referee's ruling and exercise a custom tournament rule. Change only the claimed score and verify that replay disputes it. A repeated verifier response must leave a single recorded outcome.

**Host migration test after Net 11.** Hand off a two-player room deliberately. Then drop the host mid-rally in a four-player room with migration enabled. Demonstrate one eligible successor, catch-up from a checkpoint and the former host returning as a player. Inject a partition, delayed decisions from the old host, a missing history segment and no eligible successor. Verify the configured fallback whenever safe transfer is impossible. Test migration disabled and a dedicated server outage separately. Require one history, no repeated point cues and the same score and state hashes as offline replay.

**Review by seat.** Report input-to-paddle delay, late swings per 100 attempts, predicted hits reversed per 100 predicted hits, visible ball correction, time to a confirmed point and p99 replay cost. Compare bytes and CPU per room. Require zero mismatched finalized hashes, duplicate point cues or changed closed ticks. Show a replay of the worst disputed return alongside the numbers.

**Evidence for Net 15.** Compare both configurations on the same machines and routes. Report where the live referee exceeds the project's cost or latency budget. Keep both policies selectable by the room operator.

### Net 13 — One installed client

In one running client, practice, host a private match, join a Consensus room by invite, then join a refereed server. During the private match, show a reconnect and a host transfer without restarting or returning to the menu. Show the configured outcome if transfer fails. Return to the menu between matches. Use the installed player outside the checkout, without a compiler, extra launch flags or lab tools.

Use the [provider interfaces](#self-hosted-multiplayer-services) for local listings and private invites. Resolve each entry to the same room description used by direct joins. Keep direct connections usable with discovery, queues and relay disabled.

Change playlists without relaunching. Refuse a Competitive playlist on a room without a trusted live referee. Verify that reconnecting or transferring the host preserves the chosen verification policy and that players can see when a score is awaiting review.

**Exit evidence.** Preserve the match and seat assignments across host transfer. Start each new match with fresh seats and prediction history, the same gameplay revision and no stray packets or cues from the previous match. Given identical rules, seed, finalized inputs and seat decisions, require identical per-tick state hashes and gameplay events across hosting models. Verify [D2 and D3](architecture.md#progressive-determinism-guarantees) for supported builds. Try an incompatible room and show a clear refusal before the first serve.

## v0.4.1 creator walkthrough

After Net 13, use a fresh external project to prove that another creator can build and diagnose a multiplayer game. Net 14 supplies the starter. Net 15 and Net 16 can then use the same project and recorded rally independently. Keep the v0.4.0 session rules and replay semantics intact.

### Net 14 — Creator workflow

Extend the [installed starter workflow](cheatsheet.md) with a minimal two-seat game and a short guide. Demonstrate the boundary between shared rules, seat inputs and local presentation. Use the [creator project contract](../pkg/project_build/contract.blood) and the Net 09 step. Provide a local two-client test with simulated latency. Let the game choose a room through the Net 13 menu without exposing protocol settings to players.

Show how to choose a [recovery preset](#recovery-and-host-migration), override the reconnect deadline and pick a successor for a planned handoff. Change those settings without editing the rally simulation.

Set Casual as the starter's default and override it with Verified for a ladder. Demonstrate how a game can add a Custom rule for tournament eligibility without changing the rally simulation.

Demonstrate [one optional prediction override](#automatic-multiplayer-with-optional-controls). During a delayed return, compare holding the opponent's last paddle target with extrapolating it for one tick. Use a moving paddle so the two predictions visibly differ. Replay the same finalized inputs and verify identical hashes, scores and confirmed events with one cue per point. Removing the override must restore the default without a gameplay edit.

**Exit evidence.** From a clean directory, generate the project with the installed SDK, play a rally and change the bounce speed in one place. Add `ball.spin` to the starter's state and use it in the bounce rule. Repeat the Net 09 restore and Net 10 rollback checks without editing any field list, serializer, hash or debugger. Show the change in practice, player hosting and both dedicated server policies using the same gameplay revision. Verify that the starter needs no handwritten serialization, remote calls, prediction or rollback loop. Existing single-seat starters still build and play.

### Net 15 — Determinism diagnostics

Build a native Blood compatibility analyzer that runs offline without an AI model, account or network service. Expose one versioned report through the proposed `myaku net analyze` command, its `--json` output and MCP. An agent can explain findings and propose edits. The engine computes the recommendation from explicit rules. Identical requirements, evidence and rule versions must yield the same ranking and reasons.

**Start with creator intent.** Read the seat count, target platforms, tick rate, hosting constraints, performance budgets and whether private state or a trusted referee is required. Surface unknown requirements. A scan cannot establish whether everyone should see another player's hand.

| Evidence | What the analyzer checks |
|---|---|
| Structural | Use Blood effects, compiler diagnostics and the [determinism audit](../tools/audit_determinism.sh) to flag wall clocks, unseeded randomness and external I/O in shared simulation. Allow clocks in presentation. Give the offending call, location when available and a fix such as a tick counter. |
| Observed | Replay a representative tape twice and restore from an interior checkpoint in a fresh instance. Report repeatability, checkpoint equivalence and [cross-platform evidence](../tools/replay_matrix/README.md) separately. Measure p99 simulation and resimulation time, checkpoint memory, bandwidth and corrections per seat against declared budgets. Include the build, hardware, scenario and seed. |
| Causal | Use MemoryNet and Tear to vary one delivery or disconnect at a time. Compare with the control run and each run's own finalized replay. Identify which change caused a correction, persistent divergence or duplicate cue. Save the reproducing schedule. |

**Recommend, then let the creator choose.** List each model's availability, compatibility, supporting evidence, tradeoffs and fixes. Separate hard blockers from budget warnings and mark missing or stale results unverified. A local pass cannot establish cross-platform parity.

Recommend a [verification profile](#match-verification-and-anti-cheat) separately for each playlist. Ask whether the result must be official immediately, whether delayed review is acceptable and which record sources and validators the game trusts. Explain missing requirements and measured replay or referee costs. Test a ranked queue that can wait for replay and a tournament requiring a live ruling. Preserve an explicit compatible Custom policy.

1. Prefer Authoritative Consensus when the game can share the full match and replay it within budget. Suggest coordinator-only Consensus when server cost matters and the game can forgo an independent referee.
2. For secret state or expensive full-world replay, consider authoritative snapshots only if the game supports the required replication and visibility rules. Report unmet requirements if no available model qualifies. Adding a referee alone cannot hide shared inputs.
3. Preserve explicit compatible overrides. Explain and block a known incompatible choice before joining. Never silently fall back. Even automatic analysis leaves the saved model and room policy untouched until explicitly set.

**Exit evidence.** Run the Net 14 starter offline and compare CLI, JSON and MCP findings. Verify the preferred default, a compatible override, an unknown platform and a private-state case with no eligible model. Reuse fixed measurements to test a budget overrun. Flag a simulation clock read and an unsupported state field at build time. Separately, make a custom codec omit `ball.spin` and locate the first mismatch after restore. Each fix must clear its finding. A presentation-only clock must pass. Verify that analysis leaves project files and the room policy unchanged.

### Net 16 — Multiplayer debugging

Load the [portable match record](#match-verification-and-anti-cheat) and its verification report without a lab trace. Show the selected profile, checks, result status and reasons. Check an incomplete recording, an incompatible build and a client-only recording. None can satisfy a requirement for independent verification from a trusted source.

Build on the [network trace](net-play.md#record-both-clients-and-inspect-the-network-trace), [field digests](../pkg/net/diagnostics.blood) and [CPU profiler](../pkg/observe/prof_ring.blood). Let the lab pause, rewind and step through a captured match by seat. Align proposed inputs, deadlines, finalized decisions, restored checkpoints and presentation events. Expose the same evidence through a machine-readable CLI report. Show prediction errors, rollback depth, replay time and visible correction by seat.

**Exit evidence.** Replay the [three disputed swings](#the-first-experiment--one-disputed-swing). Explain why a late swing loses the point while a lost confirmation leaves the ruling intact. Treat a corrected prediction as normal. In a separate test, change only `ball.spin` on one client while keeping the finalized history identical. Identify the first divergent tick and name `ball.spin` without adding a manual trace probe. Claim causality only after replaying the intervention. Verify that tracing leaves state hashes, event counts and cue playback unchanged and that the shipping player contains no inspector or trace capture.

## Self-hosted multiplayer services

For [v0.4.2](roadmap.md#self-hosted-multiplayer-services), use the Net 14 starter to prove the full deployment in Net 20. Keep the same gameplay code as the v0.4.1 walkthrough.

**The developer can run the entire game on infrastructure they control.** Ship first-party Blood implementations for every service below. A small operator can run them together on one VPS. A studio can move, disable or replace each service independently. The built-in path must work without a Myaku account, platform login, vendor API key or call to a managed service.

Define narrow, typed providers for identity, discovery, lobbies, invitations, matchmaking and relay. Bind them at the session boundary. Keep provider IDs out of gameplay and use stable seats for simulation. A game can combine platform invitations with a self-hosted directory and a custom matchmaker. Report missing capabilities before joining. Never silently route traffic to another provider.

### Net 17 — Guest identity, discovery and rooms

Give players a guest identity scoped to the operator. Let servers register and refresh listings in a self-hosted directory. Support public browsing, private lobbies, ready state, join codes and invitations. Keep unlisted rooms out of public results. Resolve a code or platform invite to a room and apply the same admission checks as a direct join.

**Exit evidence.** Browse and join a public server, fill a private doubles lobby by code, reconnect a guest to the reserved seat and expire stale listings and invites. Replace only the invitation provider with a test adapter. Verify identical room, seat and admission behavior without changing the game.

### Net 18 — Matchmaking

Provide configurable queues for singles and doubles. Accept parties, use the [connection measurements](#latency-and-matchmaking) and let games choose opponents, teams, servers and when to widen the search. Support a custom selection rule inside the built-in queue or replacement of the entire matchmaker. Private invitations bypass the queue and still follow room policy.

**Exit evidence.** Match two players and two pairs, cancel a pending search and handle a full server. Reuse the Net 12 route comparison. Replace the matchmaker with a game-owned provider, keep the other services running and verify the chosen room still enforces its latency and authority rules.

### Net 19 — Standalone relay

Ship a forwarding relay that an operator can run alone. Allow direct, relayed or game-selected routing with both player hosts and dedicated rooms. Keep transport separate from the process that finalizes inputs or referees a match. A relay may share a machine with either role. Start this work from Net 12 independently of discovery and queues.

**Exit evidence.** With direct connectivity unavailable, join by an explicit relay route with the directory and matchmaker stopped. Run a player-hosted game and a dedicated game. Compare each with direct replay of its finalized inputs. Verify the relay never awards points or takes authority, and a relay outage triggers the configured recovery policy.

### Net 20 — Complete self-hosted deployment

Ship a documented single-machine configuration and instructions for starting each role separately. Include required endpoints, persistent data, health checks, upgrades and recovery. Cover the coordinator, optional referee and any service required for host migration alongside Net 17–19.

Deploy the [headless verifier](#match-verification-and-anti-cheat) independently. Stop it after a Verified match is queued, confirm the result stays pending, then restart and process the same record twice. Require one accepted result and no dependency on a managed service.

**Exit evidence.** On a clean VPS, restrict clients and services to operator-controlled endpoints. From installed clients, use guest identities, find a server, queue for singles, invite friends to doubles, play through the relay, reconnect and migrate a player host. Complete a dedicated match with the referee enabled. Record contacted endpoints and verify the entire flow with external providers unavailable. Move the relay to a second machine and replace one provider without changing gameplay. Publish the reproducible configuration and measured operating costs for the test load.

## Multiplayer follow-up

The step numbers identify work items. Use this release order to plan implementation. Apply [Decision 30](#modular-multiplayer) as each system ships. Start with transport and relay contracts in Net 21 and 28. Add capability checks in Net 25 and reusable conformance scenarios in Net 27.

| Planned release | Steps | What must work together |
|---|---|---|
| [v0.4.3](roadmap.md#secure-connections-and-player-hosting) | Net 21, 28 | Prove secure player and community hosting across two networks. Enforce the developer's hosting choices on every join path. |
| [v0.4.4](roadmap.md#lobbies-spectators-and-compatibility) | Net 22, 23, 25 | Check compatibility before admission and seat changes. Run King of the Court across multiple matches in one lobby. |
| [v0.4.5](roadmap.md#bandwidth-server-capacity-and-testing) | Net 24, 26, 27 | Measure traffic and capacity, scale independent rooms and reproduce failures from a saved scenario. |
| [v0.4.6](roadmap.md#game-defined-inputs-and-larger-matches) | Net 29–30 | Run an external 12-player race. Target 64 active seats in one room and let creators benchmark their own player counts. |
| [v0.4.7](roadmap.md#corrections-late-joins-and-live-editing) | Net 31, 32, 35 | Correct the rendered view, verify late joins and let a development team edit the running game together. |
| [v0.4.8](roadmap.md#selective-prediction-and-private-state) | Net 33–34 | Predict selected objects and support private state through filtered authoritative snapshots. |
| [On measured demand](roadmap.md#demand-driven-engine-scaling-v040) | Net 36 | Stream a real world on one server and measure when to split it. |

For v0.4.3, use a configured relay spending limit and a focused two-client test. Save the inputs, route changes and results so v0.4.5 can reuse the scenario in the general test runner. The full bandwidth manager and load-testing tools ship in v0.4.5.

**While building Net 21–28**, isolate the current input format behind its version. Carry the game's schema identity, payload bounds and room capacity through admission, delivery, testing and recording. Keep new services independent of the table, the number of controllers on a device and the current four-seat arrays. Net 29–30 migrate those existing formats and limits.

### Net 21 — Secure multiplayer by default

**Decision 9.** New projects default to Secure. The developer chooses the provider outside the simulation. The same public connection requirements apply to every playlist, including Casual, and to private invites over the internet. Match verification separately determines who can certify the result.

| Mode | Contract |
|---|---|
| Secure | Provide authenticated, encrypted transport and operator-issued guest identities on infrastructure the developer controls. Require no Myaku account or external identity service. |
| Development | Explicitly opt in for in-memory simulation and local loopback testing. Refuse public listeners and remote joins in this mode. |
| Custom | Accept an established transport or identity provider through a typed adapter. Enforce the same public requirements as Secure. Keep platform bindings behind the platform boundary. |

**Admission.** Protect gameplay and service traffic on direct and relayed routes. Authorize each seat individually before its first input. A room code can locate a match but cannot grant control of a seat. Recheck ownership on reconnect and host migration. If the provider cannot meet the requirements, explain why and refuse the connection. Never fall back to plaintext or Development.

**Deployment.** Keep the [v0.4.2 services](https://github.com/kevmok/myaku/releases/tag/v0.4.2) on loopback or a protected network until this work ships. Use an established implementation following the [IETF UDP security guidance](https://www.rfc-editor.org/rfc/rfc8085.html#section-6). Keep credentials out of logs, traces and portable match records.

**Exit evidence.** Run two live installed clients on separate networks against a self-hosted room, first directly and then through the relay. Repeat with a custom provider. Verify the negotiated protections, correct seat ownership through reconnect and host transfer, and identical replay for the same finalized inputs. Verify that a missing provider, a failed admission check and a remote Development request each stop before gameplay with a clear reason.

### Net 22 — Dynamic joining and lobby queues

**Decision 10.** Developers choose a default for each playlist and can change it while a room is running. Joining the room, watching, entering the queue and getting a seat are independent permissions. A game can close the court during a rally, keep the line open and allow spectators to watch the whole time.

| Policy | When a new player can take control |
|---|---|
| Closed | Block new seat assignments. Preserve existing players and apply the separate [reconnect policy](#recovery-and-host-migration) to reserved seats. |
| Immediate | Take an available seat on the first eligible tick after synchronization. |
| Safe point | Wait for a game-defined event such as the next serve, round or checkpoint. |
| Replacement | Take over an eligible bot or vacated seat. The game can require a safe point for the handoff. |
| Custom | Let the game or its backend choose eligibility, order, teams, timing and spawn rules. Support deferring or rejecting a request with a reason. |

**Give the game control.** Expose typed operations to change admission, accept or cancel queue entries, offer a turn and transfer a seat. Expose queue position, readiness, offer expiry and outcomes so games can build their own menus. Let developers use a built-in queue or supply their own selection rules, including rotating teams or prioritizing a challenger. Keep this room queue independent of the [matchmaker](#net-18--matchmaking) that found the room.

**Keep the room alive.** Extend the Net 17 lobby so a member can have no seat. Track room and spectator limits separately from playable seats. A full court can still accept viewers. Count only active players for match readiness, tick deadlines and inputs. Start each new match with its own score, input history and result while preserving room membership and the waiting order.

**Watch while waiting.** For the public ping-pong match, give viewers a read-only view of confirmed play. A spectator can join or leave the queue without interrupting that view. Key entries by participant so reconnecting restores one place in line. Preserve the order and pending offers across a successful host transfer. The game decides how long to hold a disconnected challenger's place.

**Apply changes once.** The room authority confirms policy changes and seat transfers at explicit ticks. Recheck outstanding offers when rules change. Before granting control, verify compatibility, [seat authorization](#net-21--secure-multiplayer-by-default) and readiness. For a match in progress, restore a checkpoint and replay finalized decisions through the handoff. Retire the previous controller and activate the new one at the same boundary. Replay recorded decisions without querying a live queue or backend. Keep the agreed authority and verification requirements intact.

#### King of the Court

Use this as a configurable ping-pong example. Two players compete while two others watch and join the line. Show **You're next** to the first challenger. After the winning point is confirmed, the winner stays and the other player can watch or rejoin the line. Offer the free paddle to the first waiting challenger. If they pass or time out, offer it to the next eligible player. Keep everyone connected. Let the creator change the rotation rule without editing paddle physics or networking code.

**Exit evidence.** Exercise all five policies. Close admission with an offer pending, reopen at the next serve and replace a bot. Run three matches in the same room with four installed clients. Test a declined offer, a queued reconnect and a host transfer during rotation. Verify one queue entry per participant, one controller per active seat, no spectator input and no duplicate promotions or results. Replay the recorded transitions and compare each match's score, events and state hashes.

### Net 23 — Spectator modes and permissions

**Decision 11.** Let creators set spectator defaults per game and override them per playlist and room. Combine modes where useful. A tournament can give viewers a delayed broadcast, let a director switch cameras and restrict coaches to their own team's perspective.

| Mode | What it allows |
|---|---|
| Live | Join a match in progress and follow the latest confirmed play. |
| Delayed | Watch confirmed play after a configurable delay. Apply the same delay to scores, cues and match events. |
| Restricted | Follow only an authorized player, team or subset of the world. |
| Free camera | Move independently within the game's permitted area and visible state. |
| Director | Select shots, cut between cameras and control transitions for an audience. |
| Custom | Build game-specific views, controls and overlays using the same permitted data. |

**Joining and playback.** Expose typed controls for spectator capacity, admission during play, permitted cameras, delay and rewind duration. Let creators build their own interface. Start late viewers from an allowed snapshot and catch up to their permitted tick. Bound retained history. Returning to live after a rewind takes a delayed viewer to the newest tick they may see. Seeking affects only that viewer.

**Visibility.** Enforce timing and visibility before sending data, including on reconnect, camera switches and rewind. A director's permissions never expand the audience's view. If a room cannot produce a filtered feed, decline restricted viewing with a reason. Full-world Consensus exposes the whole simulation to its participants, so a camera lock alone cannot hide a team's private state.

**From viewer to player.** Keep [queue offers](#king-of-the-court) separate from playback. A spectator can receive a turn offer while rewound. Announce availability without disclosing a delayed result. On acceptance, verify eligibility and seat ownership before switching to the player feed. If the viewer saw information that would compromise the current match, defer entry to the next eligible round. Passing keeps the viewer in the room.

**Larger audiences.** Keep the read-only feed independent of the game host so a dedicated, self-hosted spectator server can distribute it later. Net 23 can prove the experience with viewers connected directly to the room.

**Exit evidence.** Exercise all six modes with installed clients. Join mid-rally, enforce a spectator limit independently of seat count and record a director switching cameras. In a delayed, team-restricted feed, verify that private events and newer scores never reach the viewer through live delivery, rewind or reconnect. Run King of the Court with a challenger watching a replay when their offer arrives. Verify one handoff, no duplicated point cues and identical finalized inputs, scores and hashes with and without spectators for the same seat decisions.

### Net 24 — Bandwidth management

**Decision 12.** Extend the room budget in `myaku net analyze` with separate budgets for each player and spectator. Measure traffic in both directions over a stated interval. Apply the room limit across all recipients even when every individual connection is within budget.

| Mode | Who controls delivery |
|---|---|
| Hybrid (default) | The creator pins settings that matter to the game. Myaku adapts the remaining settings within the declared limits. |
| Automatic | Myaku chooses supported compression and delivery settings from measured traffic and connection quality. |
| Manual | The creator sets compression, update rates, precision and priorities. Myaku reports overruns and leaves those settings unchanged. |

**Protect gameplay.** Prioritize inputs, finalized decisions and recovery traffic. In Consensus, players derive the ball's movement from the same inputs. Never omit a decision or change gameplay precision to fit a budget. For snapshot replication, let the game set per-object update frequency, precision, priority and relevance where supported. Keep [spectator visibility and delay](#net-23--spectator-modes-and-permissions) in force at every quality level.

**Adapt and recover.** During a crowded ping-pong match, reduce optional spectator snapshot frequency before affecting players. Restore quality gradually when capacity returns. If required traffic or pinned settings exceed the budget, report the shortfall and follow the room's configured admission or recovery policy. Show which settings changed, when and why.

**Explain the cost.** Add `myaku net bandwidth` with text and `--json` reports. Break down bytes and rates by room, recipient, direction, route and traffic type. Show payload, protocol overhead and retransmissions separately. Identify the largest contributors and recommend specific changes. Estimate hosting costs from measured outbound traffic, expected usage and operator-supplied rates. Show relay traffic separately, count each billable transmission once and report usage alone when prices are unknown.

**Exit evidence.** Replay the same rally under all three modes with a slow spectator, a saturated room and a recovered link. Show that Hybrid preserves a pinned rate, Automatic adapts and Manual only reports. Test an impossible budget. Compare each run with its own finalized replay for identical scores, hashes and events. Check direct and relayed reports against transport counters and verify the cost calculation with a fixed sample rate card.

### Net 25 — Version and content compatibility

**Decision 13.** Give developers a game-wide default, playlist overrides and control over which settings community hosts can change. Keep download preferences independent of compatibility. A tournament can require a specific build while a friends' room accepts a new paddle skin.

| Policy | What the room accepts |
|---|---|
| Gameplay compatible (default) | Allow different release builds and developer-approved cosmetic changes when the protocol and simulation requirements match. |
| Strict | Require the same build identifier and complete content manifest, including cosmetics. |
| Custom | Let the game or its backend define supported build combinations, allowed mods and additional admission rules. Return a reason for each refusal. |

**Compare what affects play.** Extend `ClientBuildContract` to distinguish the release build from the gameplay revision. Separate presentation assets from the required gameplay manifest. Check protocol compatibility, input and state schemas, action map, tick rate, physics, rules and gameplay content under every policy. Include gameplay mods, dependencies and load order. A paddle texture can be cosmetic. A paddle that changes the collision shape must match. Treat unclassified content as required until the developer establishes otherwise.

**Community downloads.** The developer can disable downloads, offer them on request or allow automatic downloads from approved sources, including a self-hosted service. Respect the player's download preference. Show the source, size and required version. Verify each content pack against the approved manifest before activation and rerun admission. Keep executable updates outside this flow. If a player declines, skip optional content or explain which required pack prevents joining. Leave the existing installation usable after a failed download.

**Consistent decisions.** Apply the same checks to direct joins, invites, matchmaking, reconnects and [queued seat offers](#net-22--dynamic-joining-and-lobby-queues). Show the expected and installed values, the reason and the smallest corrective action. Save the original gameplay revision, protocol, policy version and required manifest with the [match record](#match-verification-and-anti-cheat). Identify missing replay dependencies before playback.

**Exit evidence.** Run the same rally across a cosmetic update. Verify that Gameplay compatible accepts it with identical finalized hashes and Strict refuses it. Demonstrate a Custom tournament rule. Refuse a protocol mismatch and a physics-changing mod mismatch. Test an approved automatic map download, a declined required map, a declined optional skin and a failed content check. Reproduce the original match after an update using its recorded requirements.

### Net 26 — Server lifecycle and autoscaling

**Decision 14.** Let the developer choose a lifecycle per game, playlist or room. A single server process can run several rooms with independent clocks, seats, state, replay histories and saves. Ending a match, closing a room and stopping a server are separate operations.

| Model | When the room runs |
|---|---|
| On-demand (default) | Start on the first request. Once the room is empty and reconnect reservations have expired, save as configured and close after the idle timeout. |
| Persistent | Keep the room available between matches and while empty. Restore its saved state after a restart. |
| Match-based | Allocate one room for a match. Store its result and hand off any pending verification before releasing the room. |
| Custom | Let game-defined rules or an external scheduler control creation, admission, saving, recovery and shutdown through typed commands and lifecycle events. |

**Room controls.** Configure room capacity, player and spectator limits, what counts as idle, checkpoint frequency, retention and cleanup. Expose start, ready, save, restore, drain, stop and failure events with room IDs and reasons. A [King of the Court](#king-of-the-court) lobby can keep its waiting order across matches while a private practice room on the same process closes independently.

**Optional autoscaling.** Use available capacity on a single VPS or a self-hosted pool without a cloud account. Let operators plug in an infrastructure provider to start or retire additional machines. Set minimum and maximum capacity, spare room targets, queue thresholds and cooldowns. Allow custom placement rules. Keep provisioning opt-in and report the demand, limits and reason for each decision.

**Adding capacity.** Count both ready and starting servers when deciding how many to request. Route players only to healthy servers that satisfy the room's [compatibility requirements](#net-25--version-and-content-compatibility). If capacity is exhausted or a provider fails, follow the configured queue or refusal policy. A retried request must allocate at most one room.

**Retiring capacity.** Stop assigning new rooms to a draining server. Keep existing sessions and reconnects working. Release the server only after its matches finish and required saves and results are durable. A persistent room keeps the server in use unless the operator completes a supported handoff. On unexpected loss, apply the room's [recovery policy](#recovery-and-host-migration).

**Exit evidence.** Run all four models in one process with no external provider. Close an idle practice room, finish a ranked match and save and restore a persistent lobby without disturbing the other rooms. Repeat a demand spike and decline on a self-hosted pool and with a test provider. Exercise delayed startup, duplicate requests, the capacity ceiling and provider failure. Verify that only ready servers accept rooms, no active match is interrupted by scale-down and each result is recorded once.

### Net 27 — Network testing and load testing

**Decision 15.** Run a creator's compiled simulation, action map and room rules without opening game windows. Build on the [sandbox network tests](net-play.md), MemoryNet, Tear and the [multiplayer debugger](#net-16--multiplayer-debugging). Use one versioned scenario format across three environments.

| Environment | What the run establishes |
|---|---|
| In-memory | Drive MemoryNet with a seeded virtual clock. Repeat a fault schedule exactly and use Tear to reduce a failure to a short reproducer. |
| Local processes | Run separate clients and servers on one machine. Exercise the actual transport, startup, reconnects and shutdown over local sockets. |
| Distributed | Run clients and services on explicitly configured test machines or regions. Record the actual routes, machines and link conditions separately from injected faults. |

**One scenario, three ways to run it.** Save player and spectator counts, room layout, seed, scripted actions, link profiles, fault triggers, assertions and performance budgets in the game project. Trigger changes on ticks or events. In a doubles example, disconnect the host after the first confirmed point, promote a queued spectator at the next serve and verify one controller per seat and one cue per point.

**Proposed CLI and MCP.** A quick run could use `myaku net test --players 4 --spectators 8 --profile bad-wifi`. Let `myaku net test` and `myaku.net.test` also run a saved scenario, inspect a failure and replay it from saved evidence. Return the same versioned report through `--json` and MCP. Include the build, scenario, seed, environment, requested and observed faults, first failed assertion, relevant tick and seat, trace and replay command. Fail CI on a failed assertion or required budget. Mark unavailable environments explicitly.

**Coverage.** Exercise latency, jitter, loss, reordering, bandwidth limits, disconnects, [host migration](#recovery-and-host-migration), late joining, [spectator queues](#king-of-the-court), relay fallback, service outages and [autoscaling](#net-26--server-lifecycle-and-autoscaling). Measure corrections, rollback depth, resimulation time and the first divergent field. Compare each run against its own finalized input and membership history. A seed alone cannot reproduce real network timing.

**Headless load tests.** Let developers set concurrency, rooms, ramp-up, duration and resource limits. Count players and spectators separately. Report requested, joined and sustained concurrent players, failed joins, disconnects, tick overruns, p95 and p99 latency, CPU, memory and bandwidth. Separate client load from server load. Keep small deterministic checks suitable for routine CI. Make large and distributed runs opt-in and clean up their clients and rooms on cancellation.

**Exit evidence.** Run the same doubles scenario in all three environments. Reproduce a known mismatch through the CLI and MCP, identify the same tick and field, then show that the corrected game passes. Demonstrate hundreds of concurrent headless players, for example 256 players across 64 doubles rooms. Publish the measured concurrency, hardware, duration and limits. Report single-room capacity separately.

### Net 28 — Automatic connectivity

**Decision 16.** Default new projects to Auto. Preserve existing projects' explicit routing choices. Let developers set policies per game, playlist or room. A player choosing **Play with friends** should only need to share or accept an invite when a permitted path is available.

**Starting point.** The v0.4.2 resolver takes a caller-supplied `direct_reachable` flag and supports `Direct`, `Relayed` and `AutoPreferredDirect`. The [deployment proof](#net-20--complete-self-hosted-deployment) uses a preset relay route on loopback. Net 28 connects route selection to live reachability checks, automatic NAT traversal and recovery in the installed client.

| Policy | Connection and recovery behavior |
|---|---|
| Auto (default) | Try a direct connection within a bounded window. If the path is unavailable or fails the room's quality requirements, try an approved relay. |
| Direct only | Use a direct route or explain why the connection failed. Never allocate a relay. |
| Relay only | Use approved relays from the start. Skip direct peer probes and keep player addresses out of peer-facing listings, invites and diagnostics. If all approved relays fail, stay within this policy. |
| Custom | Give a game-defined selector the eligible routes, measurements, provider and cost information. Validate its choice against the room's requirements before connecting. |

**Find a route.** Support a self-hosted relay and optional platform networking providers. Respect the developer's provider list, address privacy settings and [relay budget](#net-24--bandwidth-management) before probing or allocating a route. Measure round-trip time, jitter and loss on permitted paths. Recheck [admission](#latency-and-matchmaking) on the selected path. A route change cannot weaken [connection security](#net-21--secure-multiplayer-by-default) or override a room refusal.

**Keep the match.** When a path fails, establish and verify an allowed replacement to the same authority within the recovery window. Resume from the last confirmed tick, recover missing decisions and ignore stale or duplicate deliveries. Preserve the room, seat, score and input history. A route change alone never elects a new host. If no path works, apply the [room's recovery policy](#recovery-and-host-migration).

**Explain the outcome.** Show players a short reason and a useful next step. Give developers a structured record of paths considered, measurements, selection reasons, switching time and relay usage. Distinguish unreachable peers, missing relay configuration, policy refusals and exhausted budgets.

**Exit evidence.** Test all four policies in v0.4.3 with two live installed ping-pong clients on separate networks. Join by invite without manual port forwarding. Demonstrate a direct connection, an initial relay fallback and a lost direct path mid-rally. Verify the same authority and seats, one cue per point and replay parity with finalized inputs. Confirm zero relay allocations under Direct only and zero direct peer probes or address disclosure under Relay only. Test a custom selector, a relay outage and a denied budget. Record actual routes separately from injected faults. Repeat through [Net 27](#net-27--network-testing-and-load-testing) in v0.4.5.

### Net 29 — Game-defined inputs and commands

**Decision 17.** The developer declares the controls and commands in the game's Blood project. Myaku derives the bounded encoding, validation, schema identity, replay reader and field diagnostics. The same declarations drive local controls, bots, recorded inputs, network play and agent tests. Keep the standard action map as a convenient starting point. See Cheetah's [custom inputs](https://github.com/PurrNet/Cheetah/blob/bc4c913dbfa635a3225472b556ea63f657f38a0c/docs/pages/input.md#L1071-L1091) and [command ownership](https://purrnet.dev/docs/cheetah/simulated-code/commands).

| What the game declares | Racing example | What Myaku guarantees |
|---|---|---|
| Continuous input, range and precision | Steering, throttle and brake | Canonicalize before prediction. Use the same quantized value for the simulation, transmission and replay. |
| One-shot input and its expiry | Shift up once or tap boost | Distinguish a press from a held control. A repeated packet cannot create another press. |
| Command, payload and permitted sender | Request a tire change on the next pit stop | Identify the sender, order requests at a tick and record each request once. The game decides if the driver is eligible. |

**Decision 25.** Myaku handles inputs automatically. A developer can replace any of the following behaviors in Blood and keep the other defaults. For example, a racing game can change steering precision without implementing a packet reader.

- **Encoding.** Override serialization, compression, precision and quantization. A custom codec declares its version and size bound. Decoding must reproduce the canonical input and expose its fields to the debugger.
- **Prediction.** Override prediction and extrapolation per field. A client can ease predicted steering toward center. Its guesses never decide which input the room accepts.
- **Missing or late input.** Choose what to hold, clear, drop or buffer. Define buffer duration and expiry events. A late press may apply once on an eligible future tick. It cannot rewrite a closed tick or carry a swing into a new serve.
- **Validation and commands.** Supply field checks, command types and execution permissions. Always enforce session bounds and seat ownership. Apply game-specific eligibility rules, such as permission to change tires, in the deterministic step.

Include codec versions and rules that affect finalized inputs in admission and replay metadata. Keep local prediction settings out of compatibility checks. Record them in diagnostic traces so a creator can reproduce a visual correction.

**Contract.** Keep seat, tick, sequence, connection epoch and schema identity in the session. Check sender authority, payload limits and command counts before accepting a submission. Order same-tick commands by seat and sequence. A neutral coordinator can close the ordered inputs without running game rules. Validate gameplay conditions inside the pure step. Give developers a field path and remedy for unsupported or unbounded types. Compare schemas and shared policies at [admission](#net-25--version-and-content-compatibility).

**Migration.** The v0.4.2 `GameplayInputWire` and `RecordedSeatInput` encode `swing_oneshot` and table aim. Move their meaning into the sample and isolate the old format in a versioned reader. Extend the project step, checkpoints, match records, verifier and debugger together. Preserve old tapes and single-seat projects. Reject incompatible live peers before play. Keep the existing action-map workflow for games that need no custom type.

**Exit evidence.** With the installed SDK, implement an external race and the ping-pong example through the same API. Add a handbrake and a pit request by editing only the racing project. In practice, player-hosted, neutral and refereed play, compare each run to its own finalized replay. Test duplicate, late, out-of-order, unauthorized and oversized requests. Restore across a command, verify a single effect and identify a changed field by its game-defined name. Replay the original v0.4.2 rally unchanged.

Start the race with all defaults, then change one override at a time. Verify codec round trips, refuse an incompatible shared rule before play and accept peers with different local predictors. For identical finalized inputs, require identical state hashes and event IDs. Show a buffered press firing once and an expired press firing zero times.

### Net 30 — Larger multiplayer sessions

**Decision 18.** Developers set the active player count per playlist. Use 64 active players in one Consensus match as the initial engineering target. Support larger configurations without a fixed 64-seat ceiling in the protocol. Retain smaller games and local practice. [Cheetah's room limits](https://purrnet.dev/docs/cheetah/multiplayer/consensus) are a reference.

**Decision 26.** Capacity recommendations are advisory. Let creators request an automatic assessment through [Net 15](#net-15--determinism-diagnostics). Use [Net 27](#net-27--network-testing-and-load-testing) to run their compiled game at the requested size and comparison sizes, including counts above 64. Use the playlist's tick rate, hosting model, representative gameplay, network conditions and performance budgets.

Report the configured count, highest tested count meeting all budgets, first limiting resource and suggested changes through CLI, JSON and MCP. Include the build, hardware and test conditions. Mark untested sizes as unverified. If all tests pass, leave the upper limit unknown. If none pass, explain what failed. Preserve the developer's choice even when it exceeds the recommendation. A performance warning alone cannot block hosting or joining, resize a room or switch session models.

**Separate the counts.** Distinguish local controls, network peers, active seats, spectators, queued participants and total rooms. One peer can control several authorized seats. Keep seat IDs stable across gaps, reconnects and transfers. Advertise the room's capacity and check it against the game, client, coordinator, referee and service limits before joining. Report a clear reason if a participant cannot support the selected size.

**Remove the four-seat assumptions end to end.** Start with `PROJECT_MAX_SEATS`, `MAX_LOBBY_SEATS` and `CONSENSUS_MAX_SEATS`. Audit seat IDs, fixed arrays, bit masks, input ordering, membership changes, acknowledgments, relay routing, migration, match records, replay, verification and diagnostics. Size storage at setup from negotiated capacity and keep warmed kernels allocation-free. Bound packet sizes and reassembly. Deliver a complete finalized tick even when it spans packets. A missing seat must have an explicit decision. Keep local device and individual game limits independent.

**Exit evidence.** Run a 12-player race in one room with independent clients. Disconnect a driver, hold the seat, reconnect and transfer the host in a player-hosted run. Verify the last seat, simultaneous inputs, a full-room refusal and a queued spectator. Use [Net 27](#net-27--network-testing-and-load-testing) to test 8, 12, 16, 32 and 64 active drivers in a single room, including loss and reordering. Compare final hashes, event counts, missed deadlines, p99 tick and rollback times, memory and traffic per client and server. Report the highest passing size separately from aggregate fleet capacity. Retain two- and four-player regression tests.

Also exercise the 65th player (seat ID 64) in a 65-player room through admission, input, recovery and replay. Tighten a performance budget to trigger a warning and verify that the requested capacity and session model remain unchanged. Repeat with a peer that cannot represent the agreed seat range and report that specific incompatibility. Keep this functional check separate from sustained performance claims.

### Net 31 — Visual correction smoothing

**Decision 19.** Correct the simulation immediately and let presentation decide how to display the difference. Interpolation fills time between ordinary ticks. [Correction smoothing](https://github.com/PurrNet/Cheetah/blob/bc4c913dbfa635a3225472b556ea63f657f38a0c/docs/pages/views.md#L472-L481) starts from the pose the player actually saw before rollback.

**Decision 27.** By default, adapt smoothing to measured latency, jitter and correction distance. Developers can override it at runtime per object, component, player or gameplay situation. Support immediate snapping with smoothing disabled, bounded blending, adaptive smoothing and custom Blood algorithms. Let the game set maximum visual distance and duration. Reset offsets on teleports, respawns and ownership changes.

For example, blend the ball's position during flight and snap to the corrected pose at paddle contact. The opponent's paddle can stay adaptive while the local player's aim responds immediately. A spectator camera can use a longer blend. Keep visual offsets out of collision, aiming, authoritative state, checkpoints and scoring. Keep audio and effects tied to occurrence IDs.

**Diagnostics.** In the [multiplayer debugger](#net-16--multiplayer-debugging), show which override applied, the corrected and displayed poses, the largest visible jump and time to converge. Measure added visual delay against the same input and delivery trace with smoothing disabled. Report that difference separately from total input-to-display delay.

**Exit evidence.** Replay the same disputed hit and racing correction at two display rates under steady and jittery connections. Compare disabled, bounded, adaptive and custom smoothing. Switch from blending to snapping at contact while the opponent's paddle stays adaptive. Force a second correction during a blend and a teleport. Verify the reported delay, configured bounds and offset resets. Require identical finalized hashes, contact ticks, scores and cue counts.

### Net 32 — Verified late joining

**Decision 20.** [Net 22](#net-22--dynamic-joining-and-lobby-queues) decides when a seat may change hands. This step decides how the incoming player establishes the current state. The playlist sets the minimum evidence. A client may require stronger evidence. See [Cheetah's late-join choices](https://purrnet.dev/docs/cheetah/multiplayer/consensus/late-joiners).

| Policy | How to catch up |
|---|---|
| Full replay | Start from the agreed initial state and execute the complete finalized history. Use only where the client may see that history. |
| Verified checkpoint | Check the checkpoint against an independent trusted record for that room, tick and revision. Replay the finalized suffix and verify convergence. |
| Trusted fast join | Accept a snapshot from a source the game explicitly trusts for the session. Surface that trust choice and catch up from the snapshot tick. |

Show progress, remaining history and a clear reason if history is unavailable or the client cannot catch up. Enforce compatibility, authority epoch, visibility and revision changes on all three paths. A checkpoint and a matching hash supplied by the same untrusted peer are insufficient for independent verification. Fall back only within the agreed policy. Keep the joining player read-only until ready and assign control at a confirmed boundary.

**Exit evidence.** Promote a queued spectator in King of the Court and reconnect a late driver. Compare the joined state with an uninterrupted run at the same tick. Exercise a bad checkpoint, missing history, an expired offer and a slow client. Verify progress reporting, no silent reduction in trust and exactly one active controller after handoff.

### Net 33 — Selective prediction

**Decision 21.** Let a game spend rollback time on the objects that matter to a player. Support full prediction, owned objects, nearby objects, delayed confirmed state and a game-defined selection. Offer session defaults and per-object overrides. See [Cheetah's prediction modes and range](https://github.com/PurrNet/Cheetah/blob/bc4c913dbfa635a3225472b556ea63f657f38a0c/docs/pages/settings.md#L73-L75).

**Keep confirmation exact.** In full-world Consensus, every client still executes the full finalized simulation. Restrict only speculative work. In an authoritative snapshot session, predict from the permitted state and reconcile with server updates. Keep distant or excluded objects on confirmed samples. Prediction never grants visibility or authority.

**Handle interactions.** Include permitted dependencies such as a trailer attached to a car. When an object enters the predicted set, start from a confirmed baseline and replay the needed inputs. When a dependency is unavailable, wait for confirmation or use a declared supported fallback. Surface unsupported combinations in [Net 15](#net-15--determinism-diagnostics). A proximity rule must account for fast objects crossing the boundary.

**Exit evidence.** Run the same race under all five policies. Cross the range boundary at speed, collide with an approaching car and transfer control. Report objects predicted, CPU time, history bytes, correction distance and response delay. For the same finalized history, verify identical official results and no duplicate events. A private object must stay hidden even if selected by a custom rule.

### Net 34 — Hidden state and visibility

**Decision 22.** Let the game declare public, owner, team, explicit audience and authority-only data, with a custom policy for changing audiences. Enforce the decision on the trusted authority before serialization. Build on [per-viewer snapshot projection](net-play.md#network-apis) and [spectator permissions](#net-23--spectator-modes-and-permissions). Study [Cheetah's visibility model](https://purrnet.dev/docs/cheetah/multiplayer/hiding-state).

**Choose a compatible session.** A full-world Consensus peer can reproduce the match. Adding a referee cannot hide cards from that peer. Require a filtered authoritative session for secret state. A player host can inspect the authority's state. Require a trusted dedicated authority if no player may know it. Apply the same rule to migration candidates and recovery.

**Protect every path.** Filter objects, fields, inputs, commands, random seeds, events and derived data that would reveal a secret. Keep exact server checkpoints and private verification records separate from player snapshots, spectator feeds, client diagnostics and shareable replays. Use different baselines per audience. On a permission change, retire stale deltas and start newly visible data from a fresh permitted baseline. Revocation prevents future disclosures. Previously delivered information cannot be made secret again.

**Exit evidence.** Deal a private hand and change a player's team in a second scenario. Compare what the authority, owner, opponent, former teammate and delayed spectator actually receive, including after reconnect, rewind, camera changes and replay export. Reveal one card at a confirmed tick. Verify that changing an unrevealed card leaves unauthorized views unchanged until the rules disclose a consequence. Refuse a full-world join and any migration that would expose the hand.

### Net 35 — Multiplayer live editing

**Decision 23.** In an opt-in development room, a developer or an authorized agent can tune shared data and change compatible Blood gameplay code while the group stays connected. Start with a two-player ping-pong lab and a referee. Use [Cheetah's Shared Play](https://github.com/PurrNet/Cheetah/blob/bc4c913dbfa635a3225472b556ea63f657f38a0c/docs/pages/shared-play.md) as a workflow reference. Keep Myaku's [transactional editing and rebuild model](architecture.md#round-trip-editing--discovery).

**Decision 28.** Give each human and AI agent an individual identity in the development session. Developers can grant each permission independently, restrict it to named systems or properties, require review for selected changes and set an expiry. Joining a match or becoming its host grants no editing rights.

| Permission | What it allows within the assigned scope |
|---|---|
| Observe | Inspect session state, diagnostics and revision history. |
| Propose | Submit a change for review without changing the running game. |
| Apply | Request a commit of an authorized change, subject to the review policy. |
| Edit code | Prepare Blood code changes and state migrations. Committing code also requires Apply. |
| Undo | Request a new revision reversing an earlier change. Check the affected scope and review rules again. |
| Administer | Manage participants, grants, expiration and approval rules for the development session. |

**Presets.** Solo gives the creator all six permissions. Trusted team lets named collaborators apply changes directly in their assigned areas. Supervised AI lets agents observe and propose while a designated developer reviews and applies changes. Customize any preset. For example, grant a trusted agent temporary Apply access to vehicle suspension and friction while scoring and inventory remain outside its scope.

**Enforcement.** Use the same room authority for the lab, CLI and MCP. Check every affected field and reject a mixed-scope change as a whole. Bind required approval to the exact proposed change and base revision. The designated reviewer must have authority over the change. A revised proposal needs fresh approval. Recheck grants and approvals before committing. If a required grant expires or is revoked while an edit is pending, cancel that edit and keep the current revision. Preserve committed history. Record who proposed, approved, applied or denied each change and why.

**Decision 29.** Build live editing in stages. Start with tuning and compatible Blood logic. Extend it to assets, animations, materials, UI, maps, entities and physics. Then support structural changes through validated state migration. Classify each proposal by what it affects. A visual model swap can stay local, but a model that changes collision geometry affects gameplay.

**Before applying an edit**, show the required action, affected clients and reason through the lab, CLI and MCP. Check the whole proposal, including dependent assets and code.

- **Apply live.** Refresh local presentation immediately. Schedule shared edits such as a scoring rule at an agreed tick once every required participant is ready.
- **Pause together.** If a map or collider rebuild needs a stable world, pause at a confirmed boundary, stage the replacement and resume together. Keep the room and seats intact.
- **Migrate state.** For a new field such as stamina, define how existing players initialize it. Run a deterministic, versioned conversion on a copy of the confirmed checkpoint immediately before the activation tick. Pause there if needed. Check references, pending inputs and commands, then test restore and replay. Require matching hashes from peers simulating the same state before commit. Preserve the original checkpoint and revision on failure.
- **Restart required.** When the session cannot migrate safely, identify the incompatible field, input or dependency and explain what must change. Leave the running match intact until the developer chooses to restart.

**What a developer can do.** Ask an agent to increase spin by 15%, inspect the proposed change, apply it for the next serve and compare the rally against the original. Expose propose, inspect, apply, status, undo and replay through the lab, CLI and MCP. Show the author, base revision, affected fields, participant readiness and effective tick. A playtest change stays in the session until the creator explicitly saves it to the project.

1. **Propose.** Check the editor's permission and base revision. Validate a shared data patch against its typed schema. For a code change, build a candidate from trusted development sources on each required machine. Include any migration in the proposal and its approval.
2. **Prepare.** Stage the same gameplay revision on every required simulation client and referee. The room authority records readiness against one proposal and membership epoch. Keep the old revision active while building. Reject a conflicting edit, failed build or missing acknowledgment before committing. Recheck membership when a peer leaves or the host changes.
3. **Commit.** Record one accepted revision and effective tick in the ordered session history before that tick closes. Apply the change before stepping that tick. A client missing the committed revision must pause and catch up before advancing through it. Never allow two revisions to finalize the same tick. An undo creates a new revision at a later tick.
4. **Replay and undo.** Preserve revisions, schema versions, migration steps, patches, required builds and assets, transition ticks and checkpoints. Rollback, late join and replay must select the correct revision for each tick and apply each transition once per traversal. Validate an inverse migration before undoing a structural edit in place. If no safe inverse exists, offer a separate replay from the saved checkpoint and explain why live undo is unavailable. Use the [debugger](#net-16--multiplayer-debugging) to compare the same inputs with and without the edit.

**Isolation.** Keep editing services and source changes in the lab. Shipping players, ranked matches and ordinary room invitations cannot activate them. Keep the executable build workflow separate from community content downloads. A playtest cannot submit an official ranked result.

**Exit evidence.** Change spin, then edit a compatible bounce rule in Blood. Observe both clients and the referee agree on the activation ticks. Force rollback across an edit, join a third client, undo and replay from before the first change. Compare hashes and cue counts. Test concurrent proposals, a stale revision, a failed build, lost acknowledgment and a disconnect after commit. Verify a shipping player contains no editing entry point.

Exercise all three presets. Let a supervised agent propose a spin change, refuse its direct commit and have the reviewer apply the exact proposal. Reject a mixed suspension and scoring patch without changing either field. Repeat with an authorized suspension edit, then expire or revoke access between preparation and commit. Verify consistent decisions across the lab, CLI and MCP, including an out-of-scope undo.

Swap an animation without changing gameplay hashes. Rebuild a collider during a synchronized pause. Add stamina to existing players, reconnect across the migration, undo it and replay the transitions. Force a migration mismatch on one client and verify everyone retains the previous revision. Submit an incompatible input change with no migration and verify the restart explanation without interrupting play.

### Net 36 — World streaming and sharding

**Decision 24.** Keep this work demand-driven. [Net 26](#net-26--server-lifecycle-and-autoscaling) adds capacity for independent rooms. Net 36 addresses a single world that exceeds its budget. Record the game, density, hardware, tick budget and limiting resource before splitting authority. See Cheetah's [world chunks](https://github.com/PurrNet/Cheetah/blob/bc4c913dbfa635a3225472b556ea63f657f38a0c/docs/pages/chunks.md) and [shard settings](https://github.com/PurrNet/Cheetah/blob/bc4c913dbfa635a3225472b556ea63f657f38a0c/docs/pages/settings.md#L79-L80).

**First, stream on one server.** Let the game define region loading, retention and persistence. Use separate 2D and 3D spatial queries. Combine each viewer's area with their visibility permissions. Restore persistent changes when a region returns. Measure simulation, memory, traffic and loading stalls against the same world without streaming.

**Then, if needed, split authority.** Support self-hosted region servers. Define which interactions can cross a boundary and how far they reach. Give every entity one authority per tick, a stable ID and a recorded handoff. Order cross-region effects once. Preserve pending commands, private state and ownership during recovery. If transfer fails, retain the previous authority or pause the affected region until ownership is settled.

**Exit evidence.** Compare one server with two region servers on the same recorded journey. Cross a boundary during an interaction, unload and revisit the region, then interrupt a transfer and reconnect. Verify no missing or duplicate entities, effects or ownership, no expanded visibility and the same finalized outcome as the reference. Publish the measured capacity gain and handoff cost before recommending sharding.

## Verification for each step

Start with the relevant existing package tests from the repository root. Add coverage for the new behavior in each step.

```sh
blood test --frozen --release --engine native pkg/project pkg/net
tools/ci/test_shards.sh --verify
```

Register new targets in [the shard manifest](../tools/ci/test_shards.json). Follow [the repository's CI rules](../AGENTS.md#ci-discipline) for event-driven tests. Report the scenario, seed, build, commands, observations and remaining gaps. Separate structural checks, observed outcomes and causal interventions. Each step from Net 09 through Net 36 needs its own exit evidence.
