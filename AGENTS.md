# Working on Myaku (脈)

Read [docs/architecture.md](docs/architecture.md) before making architectural decisions.

## Core Invariants

1. **One pure simulation step:** Everything orbits `step(mut world, inputs_for_tick) -> events`. Gameplay systems never poll SDL directly and never trigger direct audio/particle side effects—emit typed events with deterministic occurrence IDs instead.
2. **100% Blood first-party code:** Write engine, physics (`phys2`/`phys3`), animation, rendering, audio mixing, UI (`gameui`), netcode, authoring, and CLI code in Blood (track latest Blood).
3. **Isolate `SDL3` inside `platform/`:** Only `platform/` knows `SDL3` exists. Everything above consumes narrow, typed Blood services (`Window`, `Input`, `Draw`, `Audio`, `NetTransport`).
4. **Do not force 2D and 3D spatial systems together:** Share core IDs, fixed ticks, events, animation semantics, observation, patching, netcode, and rendering—keep `space2`/`phys2` and `space3`/`phys3` cleanly separate.
5. **Respect Blood semantics:** Use typed `@derive(std.SoA)` pools (not a dynamic reflection ECS), explicit named schedules, enums/`match` (closures are second-class), `needs`/`provide` at boundaries, `@budget(max_heap_allocs: 0)` on warmed hot kernels, and explicit 16-byte `std140` layouts for SDL GPU pushed uniforms (`abi.Hlsl` is for storage buffers).
6. **Separate `game-player` from `game-lab`:** Keep inspector overlays, trace capture, and authoring services out of shipping player builds.
7. **Keep `Bloodshot` and `Baku` decoupled:** Extract/adapt specific MIT-licensed Bloodshot modules with attribution and tests—never add Bloodshot or Baku as runtime dependencies.
8. **Distinguish evidence levels:** In `observe` / CLI outputs, keep *Structural*, *Observed*, and *Causal* evidence clearly labeled.

## Roadmap Discipline

Build iteratively slice-by-slice (see Section 13 of [docs/architecture.md](docs/architecture.md)):
- **Slice 0:** Platform smoke test (Blood + SDL3 window, input, textured quad, rotating 3D cube, stereo PCM audio, headless runner).
- **Slice 1:** Playable 2D physics sandbox + live CLI (`why`, `patch`, `replay`, `compare`).
- **Slice 2:** Playable 3D physics sandbox + unified `Surface` + Baku static `.glb` import.
- **Slice 3:** Authoritative multiplayer sandbox (`MemoryNet`) + initial `Tear` fault-injection suite.
- **Slice 4:** Characters, animation motion ledger, `128×72` visibility pass, adaptive music, `myaku ui audit` & `myaku look compare`.
- **Slice 5:** Steam production polish (`GameNetworkingSockets`, streaming, localization, optional rollback & Bloodshot replay export).

## CI Discipline

- **Register new test targets in `tools/ci/test_shards.json`** (single source of truth verified by `tools/ci/test_shards.sh --verify`) instead of duplicating lists in workflow YAML.
- **No arbitrary sleeps in tests:** wait for explicit events/conditions rather than fixed wall-clock sleeps.
- **Keep CI timeouts strict:** do not raise `timeout-minutes` in `.github/workflows/*.yml` without explicit human approval; fix the regression instead.
