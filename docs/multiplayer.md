# Two-player matches over UDP

`myaku net host` and `myaku net join` play one two-seat match between two processes, on one machine or two. Both commands work from an installed `myaku` with no source checkout.

This guide covers those two commands, the protocol under them, and what they do not do. For two clients in one process on your own machine, see [Local multiplayer over UDP](net-play.md).

## Play a match

Both players need the same Myaku release and the same project files. On the host:

```sh
myaku net host --project ./my-game --scenario proof --bind 0.0.0.0:7777
```

```text
myaku net host: token 5b0e…32 hex digits…
myaku net host: listening on 0.0.0.0:7777
```

Send the guest the token over a channel you trust. On the other machine:

```sh
myaku net join 192.168.1.20:7777 --token 5b0e… --project ./my-game --scenario proof
```

The host plays seat 0 and owns the state. The guest plays seat 1. Each side prints a report and exits 0 only if the match finished and every check passed. It exits 1 on a failed match and 2 on bad arguments. Add `--json` for one machine-readable report on stdout. Progress goes to stderr.

To get the hashes to expect, run the same match without a network:

```sh
myaku net host --reference --project ./my-game --scenario proof --json
```

### What runs

The match runs the engine's shared two-seat sandbox (`world: "engine_two_seat_sandbox"` in the report), driven by your project's action map, scenario tape and seed. **It does not run your game's compiled code.** Creator projects are single seat today. Seat 0 plays the scenario tape from its start. Seat 1 plays the same tape from an offset the seed picks.

So a `MATCH` shows that your project's inputs, action map and seed cross the network intact and produce the same result on both machines. It says nothing about your own `sim.blood`.

### What both players must share

The handshake compares these and names the first one that differs:

| Compared | Refusal names |
| --- | --- |
| Myaku release and match protocol | Myaku release |
| `game.json`, tick rate and the entry scene file | game.json or entry scene |
| The asset manifest file (not the assets it lists) | asset manifest |
| Scenario inputs, `--seed`, `--ticks` | scenario, seed or match length |
| `actions.json` | actions.json |

LF and CRLF checkouts of the same text files match. Gameplay source is not compared, because it does not run.

### Options

| Option | Meaning |
| --- | --- |
| `--project DIR` | The project folder, default the current directory. |
| `--scenario NAME` | `scenarios/NAME.json`. Optional if the project has exactly one. |
| `--seed N`, `--ticks N` | Override the scenario's seed and length, up to 36,000 ticks. |
| `--bind ADDR:PORT` | Host only. Default `127.0.0.1` on a free port, which other machines cannot reach. |
| `--token HEX32` | 32 lowercase hex digits. Required to join. The host makes one if you leave it out. All zeros is refused. |
| `--grace-ticks N` | How long the host keeps seat 1 for a lost guest. Default 480, at least 420. |
| `--wait SECONDS` | How long to wait for the other player at the start. Default 60. |
| `--transport udp\|gns` | Default `udp`. See [Native GameNetworkingSockets](#native-gamenetworkingsockets). |

Use a new token for every match and every guest process. A guest that restarts with a used token is ignored, because its packet numbers start over. Other users of a machine can see a token passed on the command line.

## Connectivity model

- **Direct UDP.** The guest dials the host's address. The host must be reachable there: same machine, same LAN, a VPN, or a port you forwarded. There is no NAT traversal, relay, matchmaking or server browser.
- **Host authoritative.** The guest sends inputs and receives state. It never sends state.
- **Input gated.** The host steps a tick only when it holds the guest's input for that tick. It never guesses. Lag, loss and outages make the match take longer, and cannot change its result. That is why a match over a bad link can be compared hash for hash with a run that had no network.
- **No prediction and no rollback.** Neither side shows a tick early. An action game would feel the full round trip.

## Losing the link

Counts are ticks, given here at 60 Hz.

1. Either side treats 60 silent ticks (1 s) as a lost link. The host stops at the last tick it could step and reserves seat 1.
2. The grace window starts when the host notices, not when the link broke. A 300-tick cut uses about 240 ticks of it, plus the reconnect. The 420-tick minimum always leaves room for that. The default 480 is 8 s.
3. The guest dials until it hears back. It may come back from a different address or port, as it does when a NAT forgets its mapping. The host accepts the new address only for a packet that carries a valid tag, a new highest packet number and a current epoch.
4. The host gives back the same seat on a newer connection epoch. Anything sent under the old epoch is dropped.
5. The guest resends the inputs the host never applied and continues at the input lead it had before the cut.

If the grace window runs out, both sides report `FAILED`.

To try it, let the guest simulate the bad link:

```sh
myaku net join 127.0.0.1:7777 --token … --project ./my-game \
  --lag 120ms --jitter 15ms --loss 1% \
  --cut-at 96 --cut-ticks 300 --rebind-at 96
```

These options put a small NAT box between the guest and the host. Datagrams still cross real sockets on both sides of it, and a seeded schedule decides which are delayed or lost. `--cut-at` and `--rebind-at` count match ticks. A rebind closes the NAT's public port and opens another one. This is a simulation on your machine. It is not evidence about any particular internet path.

`--lag` is the round trip, up to 400 ms. `--jitter` is up to 100 ms of extra delay each way.

## Read the report

Each check names its evidence:

| Tier | Checks |
| --- | --- |
| `[Structural]` | Both players presented the same project contract. |
| `[Observed]` | One guest held seat 1 throughout. Every snapshot the guest received matches its own reference run. The two players sealed the same state, events and inputs. |
| `[Causal]` | Stepping the host's recorded inputs again gives the same hashes. The live match equals the run without a network. The requested link faults ran and changed no final hash. |

`state_hash` covers the final state, `event_hash` every event in order, and `input_hash` every applied input. `epochs` lists each connection the seat used. A run through one cut normally shows `[1, 3]`.

## Protocol

Every UDP datagram has a 32-byte header: magic, version, flags, sender, epoch, packet number and a 16-byte tag. The tag is a BLAKE3 MAC over the header and payload, keyed from the 128-bit join token. A packet without a valid tag is counted and dropped before anything reads it.

The tag stops outsiders from joining, forging or replaying packets. **It does not encrypt.** Anyone on the path can read the match. Blood's cryptography is unaudited. Use this between people who trust each other, not as a public server.

| Message | Direction | Notes |
| --- | --- | --- |
| Handshake request, reply, refusal | both | The reply carries the seat, epoch and current tick. |
| Input batch | guest to host | Up to 9 v2 inputs, resent until acknowledged. Each has 32 action bits and taps, pointer, resolved aim, wheel, look and triggers. |
| Snapshot chunk | host to guest | Full state, split into payloads of up to 1,200 bytes. Each chunk and each whole message has a checksum. |
| Input acknowledgement | host to guest | Separate from snapshots, so losing one does not lose the other. |
| Snapshot acknowledgement | guest to host | Sent only for a complete, checked snapshot. |
| Ping and pong | both | Measure the round trip and keep the NAT mapping open. |
| Match seal | both | Final tick with state, event and input hashes. The match ends when both agree. |

The guest measures round trip and jitter and adjusts how far ahead it sends inputs, from 2 to 12 ticks. It speeds up or slows down its input clock by at most 2%. The simulation rate never changes.

Snapshots are full, not deltas. This match sends about 1.6 kB down and up to 1.1 kB up per tick, roughly 100 kB/s and 70 kB/s at 60 Hz.

## Native GameNetworkingSockets

The released `myaku` does not link `libGameNetworkingSockets`. Asking for it fails before any socket opens, and never falls back to UDP:

```sh
myaku net host --transport gns --project ./my-game
```

```text
myaku net host: --transport gns is not available: libGameNetworkingSockets not linked in local build; use UdpNet or MemoryNet. Nothing was opened, and UDP was not used instead
```

The optional `platform.gns_native` package binds Valve's library directly from Blood. It is outside the default workspace. To check it, make a temporary workspace that includes it:

```sh
stage="$(mktemp -d)"
cp -R package.blood package.lock blood-lint.json pkg apps tests tools "$stage/"
awk '{print} /"pkg\/platform"$/ {print "        \"pkg/platform/gns_native\""}' \
    workspace.blood > "$stage/workspace.blood"
(cd "$stage" && blood check --frozen pkg/platform/gns_native)
```

The [package README](../pkg/platform/gns_native/README.md) covers linking a prebuilt library and using it from your own application. `net host` and `net join` do not use it, even in a build that links it.

## Find and keep a netcode race

Tear explores packet and connection orderings over an in-memory network, then shrinks a failure to a few steps that replay exactly.

1. Run a campaign. A clean one prints `PASS` and its coverage.

   ```sh
   myaku tear-campaign --seed 42 --runs 25
   ```

2. Check that the harness can still catch a known bug. This plants one and expects Tear to find it, shrink it and replay it twice.

   ```sh
   myaku tear-campaign --seed 42 --runs 25 --bug stale-epoch
   ```

3. In a checkout, run the campaigns for the v2 protocol that matches use. They plant a stale handshake, a premature acknowledgement and a stale snapshot.

   ```sh
   blood test --frozen --release --engine native pkg/net/v2_session_tests.blood
   ```

4. Turn a new failure into a test: keep its trial seed and shrunk trace, and assert the violation with `myaku_net.replay_v2_tear_trace`. The `v2_race` tests in that file show the pattern.

The tests for these two commands, including the match between two installed processes, are in `apps/lab/net_host_join_tests.blood`.

## Not included

These are separate pieces of work. Nothing here implies them:

- **Relay and NAT traversal.** Peers must reach each other directly.
- **General replication.** The match sends the whole sandbox state. It does not replicate a creator's own entities, or filter by relevance.
- **Prediction and rollback.** The engine has a rollback module, but these commands do not use it.
- **Browser networking.** Web exports have no multiplayer transport.
- **More than two players**, spectators, host migration and rejoining from a new process.
