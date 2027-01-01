# Multiplayer for creator games — v0.4.0 and v0.4.1

**[v0.4.0](roadmap.md#multiplayer-for-creator-games) · Net 09–13** delivers the playable match. **[v0.4.1](roadmap.md#multiplayer-creator-tools) · Net 14–16** makes it easier to author, verify and debug. Start with [offline singles](#net-09--offline-singles). Read [AGENTS.md](../AGENTS.md) and [the architecture](architecture.md#multiplayer-reference--purrnet-cheetah).

**Reuse Net 01–08 from [v0.3.6](releases/v0.3.6.md).** Net 01–03 cover the in-memory session, snapshots, Tear, lobby and reconnects. Net 04–06 cover development UDP and the optional GameNetworkingSockets binding. Net 07–08 prove two-process recovery and [installed host/join](multiplayer.md#what-runs) with external project inputs. Keep those tests passing. The sandbox runs engine code, so its `MATCH` result cannot prove the creator's simulation ran.

## Decisions and scope

| Decided for v0.4.0 | Consequence for implementation |
|---|---|
| One running game, one set of rules | Use the same compiled creator simulation for practice, private hosting, Consensus, dedicated refereeing and replay. Change sessions in the menu. No live authority migration. |
| Native Blood netcode | Study Cheetah as a primary reference. Keep Myaku's pure step, typed events, checkpoint format and observability. No Cheetah runtime, compiler, protocol or hosted account required. |
| Independent transport and authority | Keep packet delivery behind `NetTransport`. The session owns the clock, input deadlines, seat membership and recovery. Players choose a room. The room supplies its policy. |
| Self-hostable server | Run a neutral coordinator alone or with a live referee in the same process. Both consume one immutable input history. Player hosting remains available for private matches. |
| A real creator game proves the engine | Use 3D ping-pong singles and doubles. Keep paddles, alternating hitters and scoring in the example. Keep engine contracts reusable across 2D and 3D games. Preserve the existing snapshot path and single-seat projects. |

**Open for measurement.** Compare the two server configurations before choosing a default. Measure the effects of input lead, prediction depth and history storage on latency, corrections, CPU and memory. The initial timing and missed-input policies below are testable starting points. Record changes against the same rally and network schedule.

**Outside this milestone.** Public matchmaking, managed regional infrastructure, spectators, sharding, hidden-state replication and partial prediction can follow game demand. A local list, direct joins and a private invite are sufficient to prove the session flow. The example menu below illustrates the player experience.

## Requirement — one game, zero gameplay changes between sessions

For a compatible deterministic game, **switching between offline play, player hosting, Consensus and a dedicated referee must require zero gameplay code changes**. Ship one client build. Players can leave a match and join a differently hosted one without restarting, rebuilding or changing launch flags. Choose the policy when creating the room and keep it fixed through the match. Moving a live rally between authorities is outside this requirement.

The creator writes one Blood simulation for movement, spin, contact, scoring and events. The session supplies ordered seat inputs and handles prediction, corrections and confirmation. Keep hosting checks out of gameplay. A headless server can package that same simulation separately. Games that require secret state can omit full-world Consensus. Reject incompatible sessions before play and explain why.

## What the player chooses

The game decides which actions to offer. A ping-pong menu could be this small.

| Player action | What the game does |
|---|---|
| **Play online** | Find a suitable room for singles or doubles. The playlist sets the hosting policy. |
| **Play with friends** | Create a private room or join by code. Offer **Host on this device** for players who want to run the match themselves. Creating an invite alone gives no hosting privilege. |
| **Join a server** | Browse or enter an address for a community or dedicated server. Show region, ping and who runs it. |
| **Practice** | Start locally with a bot or another player. |

An invite or server listing identifies the room. Joining clients automatically adopt its supported policy. They never need to choose a transport, understand Consensus or agree on a protocol in chat. If a player hosts, warn friends that the room may end when that player leaves.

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

Keep these as separate design options beyond the v0.4.0 ping-pong proof. A game with private state should only offer sessions that enforce its visibility rules.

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

1. **Agree before serving.** Match the room's authority policy, game revision, simulation content, action map, input schema, rules, tick rate and seed. Assign stable seats independently of connections. Start at the fixture's 60 Hz. Use one table coordinate system for both sides and map local camera aim into it before prediction or transmission.
2. **Submit for a target tick.** Estimate the room clock, send ahead and predict locally using exactly the input representation peers will decode. Start with a common lead and the same cutoff for every seat. Test adaptive lead separately. Keep unclosed opponent inputs private in the first experiment.
3. **Close once.** On each deadline, the coordinator records the first valid submission per active seat or an explicit missing marker, in seat order. Reject stale epochs and out-of-window submissions. Repeated packets are harmless. Include membership changes at tick boundaries. Closing inputs requires no game code, even when the same server also referees.
4. **Resolve missing input identically.** Initially hold the last paddle target, clear motion deltas and never synthesize a swing. Use an explicit one-shot swing so the next held sample cannot recreate a lost press. Cheetah can [carry a late tap into a later tick](https://github.com/PurrNet/Cheetah/blob/2fa11b3c2f49d66ea737f0a3bd201f190febeb7c/docs/pages/input.md#L12-L19). Test that separately for buffered actions. A swing that crosses a point boundary must never hit the next serve.
5. **Reconcile all seats.** Advance confirmation only through consecutive decisions. Restore the checkpoint before the first disagreement and replay to the predicted present. Deduplicate effects by occurrence ID. Commit scores and point cues once. If history runs out, stop predicting and request the missing record. End the test match explicitly if recovery fails.
6. **Separate room survival from match rules.** In a neutral room, losing the creator should behave like losing any other seat. For the prototype, pause play on a confirmed departure, keep the room clock running for a bounded reconnect period, then forfeit. Losing the coordinator or a private match's player host stops finality. No silent promotion of a player.

## Where Myaku needs work

| Existing implementation | Proposed change |
|---|---|
| [Creator contract](../pkg/project/verify.blood) accepts one [ProjectTickInput](../pkg/project/input_v2.blood) per step. The [sandbox helper](../pkg/net/rollback.blood) merges controls. | Add an opt-in multi-seat step with one ordered input per seat and one world advance. Preserve single-seat games. Test opposing movement, independent aiming and simultaneous swings. |
| [SeatInputWire](../pkg/net/wire.blood) carries two aim components. The fixture uses a 3D ray. | Define a versioned gameplay input encoding. Test a quantized table target against the original hit and miss. Keep camera, zoom and feedback local. |
| [RollbackController](../pkg/net/rollback.blood) supports four seats but immediately confirms local submissions and rejects remote updates for the local seat. | Add a session path where local submissions stay provisional until the coordinator closes the tick. Preserve the existing controller's direct-session semantics. |
| [CoopSession](../pkg/net/coop.blood) maps four seats. [Host/join](../apps/lab/net_host_join.blood), the [scheduler](../pkg/net/scheduler.blood) and [Tear bridge](../pkg/net/tear.blood) assume narrower arrangements. | Exercise a coordinator plus two or four independent clients. Keep existing replay tokens valid. Add explicit deadline, retransmission and rejoin operations to the new test scenario. |
| [NetTransport](../pkg/net/transport.blood) already moves datagrams. | Keep clock, membership, decisions, acknowledgments and history in the session. Use [MemoryNet](../pkg/net/memory.blood) first, then run the same rules across processes. Keep platform APIs outside gameplay. |

## Work order and review gates

Net 09 establishes the input and replay contract. Net 10 uses it to settle a disputed return. Net 11 and Net 12 can proceed in parallel once Net 10 passes. Net 13 integrates both. Use the same recorded rallies across steps so regressions can be reproduced.

### Net 09 — Offline singles

Start in [the creator step guard](../pkg/project/verify.blood), [input validation](../pkg/project/input_v2.blood) and [typed events](../pkg/project/lib.blood). Add an opt-in multi-seat path beside `ProjectGameV2`. For each tick validate one sample per active seat, order by seat, advance the world once and produce one event batch. Reject duplicate seats, mismatched ticks and incompatible action maps before mutating the world.

**Exit evidence.** Two independent human controls drive a separate compiled creator game offline. Demonstrate opposing movement and simultaneous input without merging the paddles. Save the seed, rules, action map, per-seat tape, checkpoint and expected hashes and events. Compare a fresh replay, a fresh restore from checkpoint 96 and a pass through the input codec. Changing just the aim must turn the test hit into a miss. Keep the [pinned creator proof](../tools/creator_proof/main.blood) passing unchanged.

### Net 10 — Consensus and rollback

Use [MemoryNet](../pkg/net/memory.blood), the [existing rollback tests](../pkg/net/rollback_tests.blood) and [Tear](multiplayer.md#find-and-keep-a-netcode-race). Separate a client's proposed input from the coordinator's decision, including for its own seat. Record the room, tick, active seats, accepted inputs or missing markers and membership changes. Derive the resolved samples identically on replay. Verify the earliest disagreement, restored checkpoint, replayed range and final state.

**Exit evidence.** Pass [all three swing schedules](#the-first-experiment--one-disputed-swing) under a virtual clock. Inject reordering, duplicates, burst loss, stale epochs and history exhaustion. Delivering a decision twice must do nothing. A conflicting decision must fail explicitly. Include a reproducible fault schedule, the first divergent tick if any, and a count of confirmed cues. A corrected miss must never announce a point for the wrong player.

### Net 11 — Doubles

Extend the local proof to two teams of two. Model the eligible hitter and serve rotation in the game. Include them, player cooldowns, spin and score in checkpoints. Extend the [scheduler](../pkg/net/scheduler.blood) and [Tear scenarios](../pkg/net/tear_tests.blood) to four seats while retaining the previous replay format for existing cases.

**Exit evidence.** Swap seats independently of teams and connections. Show simultaneous contact, a creator disconnect, a timely reconnect, a stale packet after reconnect and a forfeit after grace expires. Replay membership decisions alongside inputs. All clients must agree on the eligible hitter and score.

### Net 12 — Hosting and fairness

Run the same game and scripted rallies across processes with a player host, then a self-hosted neutral server with its referee off and on. Use the existing [transport boundary](../pkg/net/transport.blood) and [directed link faults](../pkg/net/faulty_transport.blood). Hold deadlines and prediction settings constant. Compare controlled schedules first, then real machines and routes.

**Exit evidence.** Provide reproducible server and join instructions for both neutral policies. The coordinator alone must work without loading gameplay. With refereeing enabled, verify that replaying the finalized record offline yields the referee's score and state hashes. A disagreement must be visible before the client commits the point. Compare both to player hosting using the measurements below.

**Fairness test.** Try equal round-trip times, then 20 ms versus 100 ms, then a four-player room with one jittery connection. Swap the bad link independently of who created the room, which side serves and who hosts. Choose a region by the worst player's measured route, then by the spread. A neutral machine removes the host's local shortcut. Distance and jitter still matter.

**Review by seat.** Report input-to-paddle delay, late swings per 100 attempts, predicted hits reversed per 100 predicted hits, visible ball correction, time to a confirmed point and p99 replay cost. Compare bytes and CPU per room. Require zero mismatched finalized hashes, duplicate point cues or changed closed ticks. Show a replay of the worst disputed return alongside the numbers.

**Decision before release.** Is the feel acceptable on uneven links? If a referee costs little and feels as responsive, prefer it by default. Record the measurements and tradeoff behind the recommendation. Keep both policies selectable by the room operator.

### Net 13 — One installed client

In one running client, practice, host a private match, join a Consensus room by invite, then join a refereed server. Return to the menu between matches. Use the installed player outside the checkout, without a compiler, extra launch flags or lab tools.

**Exit evidence.** Verify the same gameplay revision throughout, fresh seats and prediction history on every join, and no stray packets or cues from the previous match. Given identical rules, seed and finalized inputs, require identical per-tick state hashes and gameplay events across policies. Verify [D2 and D3](architecture.md#progressive-determinism-guarantees) for supported builds. Try an incompatible room and show a clear refusal before the first serve.

## v0.4.1 creator walkthrough

After Net 13, use a fresh external project to prove that another creator can build and diagnose a multiplayer game. Net 14 supplies the starter. Net 15 and Net 16 can then use the same project and recorded rally independently. Keep the v0.4.0 session rules and replay semantics intact.

### Net 14 — Creator workflow

Extend the [installed starter workflow](cheatsheet.md) with a minimal two-seat game and a short guide. Demonstrate the boundary between shared rules, seat inputs and local presentation. Use the [creator project contract](../pkg/project_build/contract.blood) and the Net 09 step. Provide a local two-client test with simulated latency. Let the game choose a room through the Net 13 menu without exposing protocol settings to players.

**Exit evidence.** From a clean directory, generate the project with the installed SDK, play a rally and change the bounce speed in one place. Show the change in practice, player hosting and both dedicated server policies using the same gameplay revision. Verify that the starter needs no handwritten serialization, remote calls, prediction or rollback loop. Existing single-seat starters still build and play.

### Net 15 — Determinism diagnostics

Use compiler diagnostics and the [determinism audit](../tools/audit_determinism.sh) to flag forbidden effects in shared simulation code. Allow a presentation clock in the local view. Report the offending call, source location when available and a concrete fix, such as replacing a wall-clock timer with a tick counter. Offer readable output and structured results for agents.

Run the same tape twice, then restore an interior checkpoint in a fresh instance. Report same-build repeatability, checkpoint equivalence and [cross-platform evidence](../tools/replay_matrix/README.md) separately. Block a known incompatible rollback session before joining. Missing evidence stays unverified. A local pass cannot establish cross-platform parity.

**Exit evidence.** Introduce a clock read in the simulation and omit a future-affecting field from a checkpoint in separate tests. Diagnose the first at build time and the second at the first mismatched replay tick. Verify that each fix clears its finding, that a presentation-only clock passes and that an unavailable second platform never produces a false pass.

### Net 16 — Multiplayer debugging

Build on the [network trace](net-play.md#record-both-clients-and-inspect-the-network-trace), [field digests](../pkg/net/diagnostics.blood) and [CPU profiler](../pkg/observe/prof_ring.blood). Let the lab pause, rewind and step through a captured match by seat. Align proposed inputs, deadlines, finalized decisions, restored checkpoints and presentation events. Expose the same evidence through a machine-readable CLI report. Show prediction errors, rollback depth, replay time and visible correction by seat.

**Exit evidence.** Replay the [three disputed swings](#the-first-experiment--one-disputed-swing). Explain why a late swing loses the point while a lost confirmation leaves the ruling intact. Treat a corrected prediction as normal. In a separate test, change a simulation field on one client while keeping the finalized history identical. Identify the first divergent tick and field. Claim causality only after replaying the intervention. Verify that tracing leaves state hashes, event counts and cue playback unchanged and that the shipping player contains no inspector or trace capture.

## Verification for each step

Start with the relevant existing package tests from the repository root. Add coverage for the new behavior in each step.

```sh
blood test --frozen --release --engine native pkg/project pkg/net
tools/ci/test_shards.sh --verify
```

Register new targets in [the shard manifest](../tools/ci/test_shards.json). Follow [the repository's CI rules](../AGENTS.md#ci-discipline) for event-driven tests. Report the scenario, seed, build, commands, observations and remaining gaps. Separate structural checks, observed outcomes and causal interventions. Each step from Net 09 through Net 16 needs its own exit evidence.
