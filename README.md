<p align="center">
  <img alt="Myaku" src="assets/logo.png" width="128" />
</p>

<h1 align="center">Myaku (脈)</h1>

<p align="center">
  <strong>An AI-native, Blood-first 2D + 3D game engine.</strong><br/>
  You play the game live. Your AI investigates that exact play session.
</p>

---

## What is Myaku?

**Myaku** (*myaku*, 脈 — "pulse / vein / thread of connection") is a native desktop (Steam-grade) 2D and 3D game engine written in [Blood](https://github.com/anomalyco/blood).

Most engines treat pixels as the only output of a running game, forcing coding agents to dump dozens of screenshots into context to guess why a jump felt floaty or why an attack missed. Myaku treats **a queryable execution trace** as a first-class output alongside graphics and sound:

- **100% Blood engine + thin SDL3 bridge:** Physics (`phys2`, `phys3`), animation, audio mixing, UI, multiplayer replication, authoring, and CLI tooling are all written in Blood; `SDL3` sits behind narrow typed bindings in `platform/` for cross-platform windows, input, GPU (`Metal` / `Vulkan` / `D3D12`), and audio streams.
- **Anti-context-rot observability:** Every subsystem reports across **Intent**, **Execution**, **Presentation**, and **Provenance** (`myaku why`, `myaku explain`, `myaku compare`, `myaku ui audit`, `myaku look compare`, `myaku audio explain`)—escalating to screenshots or audio clips only for pure taste calls.
- **Playable 2D + 3D physics sandboxes:** Decoupled 2D and 3D spatial/physics kits sharing one core simulation loop (`step(mut world, inputs_for_tick) -> events`), one renderer, one audio mixer, one UI system, and one transactional edit protocol.
- **Smooth high-refresh rendering:** Display rendering runs at native monitor refresh (120 / 144 / 240+ Hz via interpolation) while simulation runs on a configurable fixed tick rate (60 Hz default, 120 Hz per-game option).
- **Ecosystem leverage:** Designed to work cleanly alongside [Baku](https://github.com/anomalyco/Baku) (3D asset workshop), MIT-licensed modules/ideas from [Bloodshot](https://github.com/anomalyco/bloodshot), and [Tear](https://github.com/anomalyco/tear) (multi-peer fault injection & shrunk repros).

## Docs

- [Architecture Blueprint](docs/architecture.md) — plain-English overview, full subsystem architecture, and vertical-slice roadmap (Slices 0–5).
- [AGENTS.md](AGENTS.md) — engineering constraints and conventions for agents working in this repo.

## Status

Architecture blueprint locked. Ready to begin **Slice 0 (Platform & Window Smoke Test)**.
