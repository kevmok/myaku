# Run multiplayer on your own server

One machine can run every Myaku multiplayer service. You need the `myaku` binary and UDP ports that
you control. You do not need a Myaku account, a platform login, a vendor key or a managed service.

> **UDP carries the tokens in plain text.** Keep the services on loopback, WireGuard or another VPN,
> or a private network that you protect. Do not open these ports to the public internet.

## Roles

| Role | Job | Files it owns |
|---|---|---|
| `identity-directory` | Guest credentials, room list, lobbies and invites | `directory.json` |
| `matchmaker` | Singles and doubles queues for one game: yours with `--contract`, or the PingPong reference game | `matchmaker.json` |
| `relay` | Forwards packets and loads no gameplay code | None. Allocations are in memory |
| `lease` | Decides which host owns a room after a migration | `lease.json` |
| `verifier` | Replays match records and publishes each result once | `queue.json`, `queue.json.state`, `ledger.json` |
| `consensus-server` | Runs one room, with an optional live referee | The record you name with `--record-out` |

- **[Structural]** `serve relay` opens one socket and no state file. It starts no other role.
- **[Structural]** The relay checks the operator token before it allocates a route, and no allocation
  outlives `relay_allocation_ttl_ticks`.
- **[Observed]** The proof below logged 260 contacts. All of them were loopback endpoints that the
  proof opened itself.

## Create the configuration

```sh
myaku net vps-config --data-dir /srv/myaku --out /srv/myaku/vps.json --base-port 47100
myaku net vps-config --validate /srv/myaku/vps.json
```

Create `/srv/myaku` first and run both commands as the service user. Each new file gets a random
256-bit operator token and a separate random 256-bit relay token. The file is readable only by its owner, and the
command never replaces an existing file. Validation exits 0 for a good file and 2 for a bad one.
It rejects blank tokens, short relay tokens and the example tokens from the library.

**[Structural]** Every file must be separate: the configuration, each state file and its lock, the
verifier queue, its `.state` file, the ledger, `--port-file`, `--ports-out` and `--record-out`. `serve`
and `consensus-server` follow links and `..`, ignore letter case, and exit 2 before they open a file
or socket if two settings name the same file.

`--base-port 47100` assigns these ports. Without it, each listener takes a free port at startup.

| Port | Role |
|---|---|
| 47100 | `identity-directory` |
| 47101 | `matchmaker` |
| 47102 | `relay` |
| 47103 | `lease` |
| 47104 | `verifier` |
| 47105, 47106 | Reserved for a coordinator and a second relay. `serve` does not open them |

Protect the tokens and ports:

- Let players reach only the directory, matchmaker, relay and room ports, and only through the VPN.
- Keep `lease` and `verifier` on loopback unless a trusted host needs them.
- Give daemons `--config`. A `--token` argument is visible in the process list.
- `relay_auth_token` is the relay's operator token. Give it only to whatever allocates routes for your
  rooms. Players get the room token, which works for one allocation. A relay started without
  `--config` or `--token` lets anybody who can reach it allocate.
- To rotate tokens, move the old file away, create a new one and restart the roles.

To listen on a VPN address, edit the `*_bind` field or pass `--bind 10.8.0.1:47102` to one role.
Validation and startup both warn about an address that is not loopback.

## Start the services

Run all five UDP roles in one process:

```sh
myaku net serve all --config /srv/myaku/vps.json --ports-out /srv/myaku/ports.json
```

`--max-requests N` is one budget for all five roles together.

Or run them separately:

```sh
myaku net serve identity-directory --config /srv/myaku/vps.json --port-file identity.port
myaku net serve matchmaker --config /srv/myaku/vps.json --port-file matchmaker.port
myaku net serve relay --config /srv/myaku/vps.json --port-file relay.port
myaku net serve lease --config /srv/myaku/vps.json --port-file lease.port
myaku net serve verifier --config /srv/myaku/vps.json --port-file verifier.port
```

Each port file holds `ip:port` and appears only after the bind succeeds. Use separate processes when
people are playing. `serve all` has one thread, so a long verification delays relay packets.

### Serve your own game

`serve matchmaker` and `serve all` match players of one build. Print your game's build contract and
pass it in. The matchmaker then refuses rooms from any other build:

```sh
your-game --contract-json > contract.json
myaku net serve matchmaker --config /srv/myaku/vps.json --contract contract.json
```

The queues are named `singles` (two seats) and `doubles` (four seats), and both require the
`verified` profile. The directory, relay and lease service need no contract.

### Host a room

Start a refereed room and two players with your own 32-digit tokens:

```sh
myaku net consensus-server --referee --config /srv/myaku/vps.json --record-out match.json \
  --seat-token 0=$SEAT0 --seat-token 1=$SEAT1
myaku net consensus-join 127.0.0.1:47105 --seat 0 --token $SEAT0
myaku net consensus-join 127.0.0.1:47105 --seat 1 --token $SEAT1
```

The room also opens a second UDP port that the system chooses, so allow both through the firewall.
`--config` writes `verifier_trusted_operator_id` into the record, so your verifier accepts it, and
listens on `coordinator_bind`. Without a configuration, use `--operator-id selfhost.local`. If you give
neither, the record names `myaku-consensus-server`, which your verifier refuses.

This command plays a scripted PingPong match over a direct connection. It does not register with the directory
or use the relay. Games do that through `UdpDirectoryClient`, `SelfHostedRelayProvider` and the
`Relayed*` types in `pkg/mp_services`.

## Check health

```sh
myaku net vps-health --config /srv/myaku/vps.json
myaku net vps-health --ports /srv/myaku/ports.json --json
```

The command sends a real UDP request to each role. It exits 0 only if every role answers as healthy,
and 1 otherwise. A stopped verifier worker still counts as healthy because it accepts records. Its
line shows `worker=stopped` and the pending count.

## Move the relay or replace a provider

1. Copy `vps.json` to the second host and run
   `myaku net serve relay --config vps.json --bind 10.8.0.2:47102`.
2. From the first host, run `myaku net vps-health --relay 10.8.0.2:47102`.
3. Publish new rooms with `relay_endpoint` set to `10.8.0.2:47102`.
4. Let current matches finish, then stop the old relay.

The proof plays one control match and then repeats it twice. Each repeat changes one thing and keeps
the room ID, seed, guests, inputs and policies:

| Evidence | Change | Control | After the change | Final hash |
|---|---|---|---|---|
| **[Causal]** Relay move | `relay_endpoint` only | 964 packets on relay 1, 0 on relay 2 | 0 on relay 1, 964 on relay 2 | `0x4625a5482169271c` in both |
| **[Causal]** Invite swap | Invite provider only | `self-hosted-invite` | `operator-invite`, same seat and members | `0x4625a5482169271c` in both |

Neither change affected gameplay.

Invites and matchmaking sit behind `myaku_net.InviteProvider` and `myaku_net.MatchmakingProvider`.
Implement the trait and pass your provider to the room flow. The simulation never sees it. The proof
replaces the invite provider this way. To change only how players are paired, implement
`mp_services.MatchSelectionRule`.

## Stop, upgrade and recover

SIGTERM and SIGINT save state and exit 0. For an upgrade:

1. Stop the services.
2. Copy the data directory.
3. Replace the `myaku` binary.
4. Start the services and run `vps-health`.

| Event | Result |
|---|---|
| Relay restart | Allocations are lost. Clients must allocate again |
| Relay stops during a match | Seats pause and confirm nothing more. A dedicated room waits, then ends with no result |
| Player changes network | The seat rebinds to the same allocation with its own peer secret and a higher connection epoch. The relay drops the old socket |
| Matchmaker or lease crash | Saved state loads at the next start |
| Identity crash | The role saves after it answers. A crash in that gap can lose the last request, so the player signs in again |
| Verifier crash | Every acknowledged record is still in the queue |
| Damaged state file | The role refuses to start and leaves the file as it is |
| New `guest_ttl_ticks` | Applies to credentials issued or refreshed after the restart. Earlier deadlines stay |
| Second daemon on the same files | It exits 1. A lock prevents two owners |

### Pause the verifier

1. Stop the verifier, then start it with `--worker-stopped`. New records stay `Pending`.
2. Stop it again and start it without the flag. It processes the saved queue before it announces its
   address.
3. Send a record again if you are unsure that it arrived. The ledger ignores the duplicate.

### Submit a record

```sh
myaku net verify-submit match.json --config /srv/myaku/vps.json --process --json
myaku net verify-submit match.json --verifier 127.0.0.1:47104 --token $TOKEN \
  --operator-id selfhost.local --process --json
```

The command sends the record over UDP and prints `status`, `publication`, `accepted_count`,
`duplicate_suppressed_count` and `pending_count`. `--process` asks the verifier to replay its pending
PingPong records now. Without it, the record waits for the next `--process` or restart. The command
exits 0 when the record was accepted, or queued if you asked for nothing more.

- `--operator-id ID` says that you authenticated the record as that operator's. `--referee-id ID`
  says that it came from that operator's referee, which a `competitive` record needs. The ID must match
  the record's `operator_id` and the verifier's `verifier_trusted_operator_id`. `--config` supplies it, so
  use `--config` only for records that your own rooms wrote.
- **[Structural]** The first record that the verifier takes for a match ID owns that ID. A different
  record with the same ID is `Disputed`, is kept as evidence and never replaces the result.
- **[Structural]** A ledger belongs to one operator. The verifier refuses to open it under another
  `--scope`.

The verifier can simulate only PingPong. It leaves records from other games queued, next to PingPong
records that it does process. Replay the record with your own game, write the
`myaku_net.ReplayVerificationResult` as JSON and send it:

```sh
myaku net verify-submit match.json --config /srv/myaku/vps.json --replay-json replay.json
```

**[Structural]** The request names the digest of the record it replayed. A replay of any other record
or build is refused and the record stays queued.

To check a saved record without a server, use `myaku net verify-record` with
`--trusted-operator ID` or `--trusted-referee ID`.

**[Observed]** The multi-process test ran a directory, a matchmaker, two relays, a lease service and a
verifier as six processes. It killed the verifier with SIGKILL while one record was pending. The next
process accepted it once. `verify-submit` then sent it again and got `DuplicateIgnored`, and there were
0 external service calls. A whole match ran through the second relay process.

## Run the proof

Run this from a Myaku checkout:

```sh
myaku net vps-proof --work-dir /tmp/myaku-proof --with-starter --engine-path . --json
```

It plays these matches through relays on loopback UDP: four-player doubles, a player-hosted match with
a live rebind and a host migration, a refereed match, a match whose relay stops halfway, and the three
comparison matches above.

Then it creates a new multiplayer starter, builds it, runs its own `--mp-check` and takes that game
through the five `serve all` roles over UDP:

1. Two guests get credentials. The starter's room goes into the directory and the matchmaker, which
   runs with the starter's own contract and refuses a room with other rules.
2. The matchmaker pairs the guests into the relayed room.
3. The starter's recorded inputs play through the relay to a `NeutralConsensus` coordinator. Every
   closed tick must equal the one in the starter's record. The next host epoch comes from the lease
   service.
4. The record waits in a stopped verifier. After a restart from disk, the PingPong worker leaves it
   alone. A second run of the starter supplies the replay, which is accepted once and then ignored as a
   duplicate.

The command exits 0 only if every check passes.

The starter must be named `demo-rally` to match the v0.4.1 baseline, because the project name is part
of the hash. `--with-starter` uses that name. `--starter-dir DIR` checks an existing project.

**[Observed]** `starter_proof` from this build:

| Field | Value |
|---|---|
| `passed`, `gameplay_unmodified` | `true`, `true` |
| `final_hash` | `13371096270720529546` (`0xb98fad3711d8f48a`, the v0.4.1 baseline) |
| `schema_hash` | `15893559406998044761` (`0xdc914412aeafc059`) |
| `matchmade`, `other_build_refused` | `true`, `true` |
| `relayed_ticks`, `decisions_matched` | 75, 75 |
| `relay_packets`, `relay_released` | 304, `true` |
| `lease_epoch`, `lease_rival_refused` | 2, `true` |
| `pending_while_stopped`, `pending_after_restart`, `pingpong_worker_skipped` | `true`, `true`, `true` |
| `verifier_accepted`, `duplicate_suppressed` | 1, 1 |
| `external_service_calls` | 0 |
| `ticks`, `record_bytes` | 75, 73,620 |

## Costs

**[Observed]** One run of a release build on an 18-core Apple M5 Pro, seed 8731. Packet and request
counts repeat exactly. The whole deployment proof took 313 to 439 ms across runs.

| Measurement | Value |
|---|---|
| Whole deployment proof | 439 ms |
| Service startup | 12.0 ms |
| Directory, matchmaking | 8.2 ms, 41.6 ms |
| Doubles (360 ticks, four seats) | 85.7 ms |
| Player-hosted and refereed match (240 ticks each) | 44.9 ms, 44.2 ms |
| Control, relay move and invite swap (240 ticks each) | 42.7 ms, 50.1 ms, 58.6 ms |
| Relay outage (30 ticks, then the policies) | 10.9 ms |
| Verifier restart and deduplication | 32.7 ms |
| Starter build and check | 1,245 ms, 17 ms |
| Starter through the live services, then the verifier restart | 212 ms, 22.5 ms |
| Directory requests | 32 (34,514 bytes) |
| Matchmaker requests | 9 (5,304 bytes) |
| Lease requests | 6 (1,037 bytes) |
| Verifier requests | 168 (562,731 bytes) |
| First relay | 5,542 packets, 706,692 payload bytes |
| Moved relay | 964 packets, 104,828 payload bytes |
| State, configuration and match record | 264,294 bytes |
| `serve all` memory after 100 health requests | 12 MB |

**[Observed]** A relayed singles match at 60 Hz needs about 241 forwarded packets and 26 KB of
payload per second.

**[Structural]** The relay holds at most 256 allocations.

**[Observed]** The relay-move match forwarded 19,258 packets per second while the same process also ran
the players, the referee and the replay. That equals about 79 live singles matches. Treat it as a
starting estimate for this machine. It is not a load test, and your server will differ.

## Remaining limits

- Every measurement used loopback on one machine. The services ran as separate processes or separate
  tasks, and "the second host" was a second process. No test has used a second physical VPS, a real WAN
  or packet loss.
- No service can simulate a creator's game. The starter's own compiled binary supplies its build
  contract and the replay that the verifier checks. The coordinator, relay, matchmaker and verifier
  handle its inputs, digests and evidence without loading it.
- The starter's inputs in the proof come from its recorded match. They are replayed through the relay,
  not played live by its window.
- The first bind of a peer ID sets its peer secret, and the relay refuses any later bind without it. A
  player who holds only the room token cannot take over a live seat or the coordinator. Until that first
  bind, anybody with the room token can claim the ID. Preventing that needs a key for each seat, issued
  out of band at allocation, which the relay does not have yet.
- Draw each peer secret with `relay_random_peer_secret()` and pass it when you connect. If you pass none,
  the socket derives one from its port and IDs, and a hostile player in the room could search for it.
  Save the secret: a peer that loses it cannot rebind until the allocation ends.
- There is no TLS or DTLS. Public internet use needs an encrypted tunnel or wrapper around each port.
- One matchmaker process serves one build. Different queue sizes or latency rules need a
  `MatchmakingQueueConfig` in code.
- Guest credentials last 24 hours by default. Change `guest_ttl_ticks` in the file, at 60 ticks per
  second.
