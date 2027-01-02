# Run multiplayer on your own server

One machine can run every Myaku multiplayer service. You need the `myaku` binary and UDP ports that
you control. You do not need a Myaku account, a platform login, a vendor key or a managed service.

> **UDP carries the tokens in plain text.** Keep the services on loopback, WireGuard or another VPN,
> or a private network that you protect. Do not open these ports to the public internet.

## Roles

| Role | Job | Files it owns |
|---|---|---|
| `identity-directory` | Guest credentials, room list, lobbies and invites | `directory.json` |
| `matchmaker` | Singles and doubles queues for the PingPong reference game | `matchmaker.json` |
| `relay` | Forwards packets and loads no gameplay code | None. Allocations are in memory |
| `lease` | Decides which host owns a room after a migration | `lease.json` |
| `verifier` | Replays match records and publishes each result once | `queue.json`, `queue.json.state`, `ledger.json` |
| `consensus-server` | Runs one room, with an optional live referee | The record you name with `--record-out` |

- **[Structural]** `serve relay` opens one socket and no state file. It starts no other role.
- **[Observed]** The proof below logged 5,070 contacts. All of them were loopback endpoints that the
  proof opened itself.

## Create the configuration

```sh
myaku net vps-config --data-dir /srv/myaku --out /srv/myaku/vps.json --base-port 47100
myaku net vps-config --validate /srv/myaku/vps.json
```

Create `/srv/myaku` first and run both commands as the service user. Each new file gets a random
256-bit operator token and a random relay token. The file is readable only by its owner, and the
command never replaces an existing file. Validation exits 0 for a good file and 2 for a bad one.
It rejects blank tokens and the example tokens from the library.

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
- The relay has no operator login. Any client that can reach it can create an allocation with its
  own token, so the firewall is its access control.
- To rotate tokens, move the old file away, create a new one and restart the roles.

To listen on a VPN address, edit the `*_bind` field or pass `--bind 10.8.0.1:47102` to one role.
Validation and startup both warn about an address that is not loopback.

## Start the services

Run all five UDP roles in one process:

```sh
myaku net serve all --config /srv/myaku/vps.json --ports-out /srv/myaku/ports.json
```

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

Start a refereed room and two players with your own 32-digit tokens:

```sh
myaku net consensus-server --referee --bind 127.0.0.1:47105 --record-out match.json \
  --seat-token 0=$SEAT0 --seat-token 1=$SEAT1
myaku net consensus-join 127.0.0.1:47105 --seat 0 --token $SEAT0
myaku net consensus-join 127.0.0.1:47105 --seat 1 --token $SEAT1
```

The room also opens a second UDP port that the system chooses, so allow both through the firewall.
This command plays a scripted match over a direct connection. It does not register with the directory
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

1. On the second host, run `myaku net serve relay --bind 10.8.0.2:47102`.
2. From the first host, run `myaku net vps-health --relay 10.8.0.2:47102`.
3. Publish new rooms with `relay_endpoint` set to `10.8.0.2:47102`.
4. Let current matches finish, then stop the old relay.

- **[Observed]** The proof played the same seed on both relays. Both matches ended on hash
  `0x4625a5482169271c`. The second relay forwarded 964 packets and the first forwarded 0.
- **[Causal]** The proof changed the relay and the invite provider and kept the seed and inputs. The
  final hash did not change, so neither change affected gameplay.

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
| Matchmaker or lease crash | Saved state loads at the next start |
| Identity crash | The role saves after it answers. A crash in that gap can lose the last request, so the player signs in again |
| Verifier crash | Every acknowledged record is still in the queue |
| Second daemon on the same files | It exits 1. A lock prevents two owners |

### Pause the verifier

1. Stop the verifier, then start it with `--worker-stopped`. New records stay `Pending`.
2. Stop it again and start it without the flag. It processes the saved queue before it announces its
   address.
3. Send a record again if you are unsure that it arrived. The ledger ignores the duplicate.

At startup the verifier processes only queues of PingPong records made with its own build. It leaves
any other queue pending. A worker for that game must send its result with `SubmitPrecomputedReplay`.

Send records with `mp_services.UdpVerifierClient`. There is no CLI command for this. The record's
`operator_id` must match `verifier_trusted_operator_id`, which `--scope` also sets. To check a
saved record without a server, use `myaku net verify-record`.

**[Observed]** The multi-process test killed a verifier with SIGKILL while one record was pending. The
next process accepted it once. A second submission gave one `duplicate_suppressed`, and there were 0
external service calls.

## Run the proof

Run this from a Myaku checkout:

```sh
myaku net vps-proof --work-dir /tmp/myaku-proof --with-starter --engine-path . --json
```

It plays a player-hosted match with a host migration, a refereed match and a match on a moved relay,
all through relays on loopback UDP. Then it creates a new
multiplayer starter, builds it and runs its own `--mp-check`. A second run of that game supplies the
replay for the verifier. The command exits 0 only if every check passes.

The starter must be named `demo-rally` to match the v0.4.1 baseline, because the project name is part
of the hash. `--with-starter` uses that name. `--starter-dir DIR` checks an existing project.

**[Observed]** `starter_proof` from this build:

| Field | Value |
|---|---|
| `passed`, `gameplay_unmodified` | `true`, `true` |
| `final_hash` | `13371096270720529546` (`0xb98fad3711d8f48a`, the v0.4.1 baseline) |
| `schema_hash` | `15893559406998044761` (`0xdc914412aeafc059`) |
| `verifier_accepted`, `duplicate_suppressed` | 1, 1 |
| `external_service_calls` | 0 |
| `ticks`, `record_bytes` | 75, 73,620 |

## Costs

**[Observed]** One run of a release build on an 18-core Apple M5 Pro, seed 8731. Packet and request
counts repeat exactly. The whole deployment proof took 1,187 to 1,238 ms over four runs.

| Measurement | Value |
|---|---|
| Whole deployment proof | 1,238 ms |
| Service startup | 78 ms |
| Directory, matchmaking, doubles | 2.3 ms, 49.6 ms, 2.1 ms |
| Player-hosted, dedicated and moved match (240 ticks each) | 521 ms, 250 ms, 303 ms |
| Verifier restart and deduplication | 31 ms |
| Starter build, check and verification | 1,458 ms, 20 ms, 7 ms |
| Directory requests | 21 (22,061 bytes) |
| Matchmaker requests | 9 (5,304 bytes) |
| Lease requests | 6 (1,037 bytes) |
| Verifier requests | 168 (557,675 bytes) |
| First relay | 1,450 packets, 155,568 payload bytes |
| Moved relay | 964 packets, 104,828 payload bytes |
| State, configuration and match record | 262,580 bytes |
| `serve all` memory after 100 health requests | 12 MB |

**[Structural]** A relayed singles match at 60 Hz needs about 241 forwarded packets and 26 KB of
payload per second. The relay holds at most 256 allocations.

**[Observed]** The moved match forwarded 3,186 packets per second while the same thread also ran the
players, the referee and the replay. That equals about 13 live singles matches. Treat it as a
starting estimate for this machine. It is not a load test, and your server will differ.

## Limits

- Every measurement used loopback on one machine. No test has used a second physical host, a real
  WAN or packet loss.
- There is no TLS or DTLS. Public internet use needs an encrypted tunnel or wrapper around each port.
- The matchmaker's built-in queues accept only the PingPong reference build. Another game must create
  its own `MatchmakingQueueConfig` in code.
- Guest credentials last 24 hours by default. Change `guest_ttl_ticks` in the file, at 60 ticks per
  second.
