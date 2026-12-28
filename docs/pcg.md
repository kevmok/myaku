# Verifiable crypts

`myaku_pcg` generates a playable top-down dungeon from a `u64` seed. Generation, control, pathfinding and replay run headlessly. A renderer only needs the tiles, rooms, doors and current player.

## Verify or export a seed

```sh
myaku pcg verify --seed 3
myaku pcg verify --seed 0 --count 1024
myaku pcg verify --seed 3 --out crypt.json --tape inputs.json
myaku pcg verify --seed 3 --agent-size 2
```

The default is one seed starting at zero. A batch checks 1–10,000 consecutive seeds and rejects a range that would overflow. The report gives a witness for the first seed, a rolling hash for the batch, or the first failing seed and its reproduction command. A witness entry `4/3` means mission node 4 with keys 0 and 1 in hand. A stranded path ends at a reachable state from which victory is impossible.

The Blood 0.0.25 macOS arm64 release test of seeds 0 through 1,023 produced `corpus_hash=13906617714352603665` over 848,345 physical ticks. For a quick regression check, seed 3 has 37 reachable mission states, 85 route cells, 668 ticks and `tape_hash=9936656362405247477`.

`--agent-size` is the square footprint in navigation cells. The preset has one-cell doors, so the last example intentionally fails the Observed check. This option leaves the physical character unchanged. Success exits 0, a failed gate or export exits 1, and usage errors exit 2.

Exports are single-seed JSON. `--out` writes a `Dungeon` even on a failed gate if generation succeeded. `--tape` writes an `InputTape` when the physical run has steps, including a failing prefix. Export paths must differ. Use `std.json.decode<myaku_pcg.Dungeon>` and `std.json.decode<myaku_pcg.InputTape>` with the same engine revision. The map is a PCG data structure, separate from authored scene files.

## Drive Lantern Crypt

Add `Dep { name: "myaku_pcg", source: .Path { path: "../pcg" } }` to a sibling package. The lab app already has this dependency. The example shows a recording loop, with simulation and presentation separated.

```blood
let dungeon = myaku_pcg.generate(seed)?
let tape = myaku_pcg.InputTape.new(dungeon)
let run = myaku_pcg.Run.new(move dungeon)?
for input in inputs {
    let event = myaku_pcg.step(mut run, input)
    let _ = tape.record(input, run.player)
    if event.kind == .Escaped { break }
}
let fault = myaku_pcg.replay(run.dungeon, tape)
```

Run one step per 60 Hz tick. Feed `Control { x: 1, y: 0, jump: false }`, or `Control.from_frame(frame, jump_pressed)` for an input frame and a jump edge. X increases east, Y south. Pass a jump edge just before crossing a raised sill. The bot starts a vault one tile before the sill. An axial move takes eight ticks per tile, and diagonal velocity is normalized.

- Treat `run.dungeon` as immutable. Construct a fresh `Run` after changing geometry so its colliders match. `run.player` carries continuous tile coordinates `x`, `y`, height `z`, vertical velocity `vz`, `grounded`, `keys`, `tick` and `won`. `run.cell()` returns the current tile index.
- The map is 33×25 tiles. Index a tile with `cell = y * width + x`. Draw a tile's center at `(x + 0.5, y + 0.5)`. `start`, `goal`, `Room.center`, `Door.cell` and `node_cells[node]` are tile indices. `critical_path` and `Door.a`/`Door.b` are room indices. `Room.node` refers to a mission node.
- `Tile.kind` distinguishes walls, pillars, pools, ordinary floor, moss, cracks and paired slab halves. `solid()` covers walls, pillars and pools. Paint a key while `tile.key != 0 && (player.keys & tile.key) == 0`. A lock needs every bit in `tile.lock`. `tile.blocked(player.keys)` tests solid terrain and missing keys. A nonzero `tile.rise` is an additional vertical obstacle measured in quarter tiles.
- The 4×4 rooms have 7×5 interiors, shared walls, and door bits 1, 2, 4, 8 in north, east, south, west order. Two-way drops let the player revisit a key. A room can both land and drop, in which case `Room.kind` is `.Drop` and the north bit is set. `Room.biome` and `variant` supply presentation choices.
- `StepEvent` carries a deterministic occurrence ID, kind, cell, newly gained key bits and a jump flag. Trigger presentation effects from `.Collected`, `.PassedGate`, `.Escaped` or `.Blocked`. The movement kernel has a zero-allocation budget. Creating a run and growing a tape allocate outside it.

For a demo, run `let v = myaku_pcg.verify(dungeon)`, check `v.passed()`, and step through `v.tape.frames[i].control`. A frame contains a control and the expected rolling hash after the step. Replaying from a fresh collision world returns `.None` only for an exact, complete win. A different map, divergence, truncated tape or extra tick returns a `ReplayFault`. The map hash covers playable tile data and endpoints. It excludes diagnostic counters and presentation metadata.

## What the gates prove

1. **Structural** explores the product of node and permanent key mask. It retains a shortest win, then reverse-floods from every reachable goal inventory to find any reachable losing state. Reverse transitions at a pickup consider both prior ownership and first acquisition. A goal ends play. The sparse search supports 16 independent bits and reports budget exhaustion at 2,097,152 reached states.
2. **Observed** first checks the correspondence between objectives and tiles. For every reachable inventory, it stamps `BLOCKED` and `LOCKED` into `myaku_nav.Grid2D`, compares the actual flow-field reachability of all landmarks with the fixed-inventory graph, and catches early access as well as blocked progression. It builds a clearance-checked route through the witness. Diagonal flow steps become two legal cardinal steps. The whole-map verifier accepts up to 4,096 cells.
3. **Causal** drives that route using only controls. A radius-0.28 `phys2` circle is swept against static wall spans and key-filtered doors. A discrete vertical arc and footprint support test handle the low sill. The verifier rebuilds the collision world, replays the input tape and checks every rolling hash. This establishes one physical win with this top-down controller. Other controllers, sloped terrain, combat rules and moving obstacles need their own checks.

## Generator and solver APIs

`generate_mission(seed)` applies coordinate-free graph rewrites. `Mission.new()` starts with nodes 0 and 1 as start and goal. `linear_chain` splits a directed or two-way edge, `side_reward` attaches a branch, `shortcut_loop` adds a directed return, and `lock_and_key(edge, parents)` inserts a gate and one independent key leaf per parent. The parents must remain reachable with the old edge removed. Run `prove_mission` after editing a graph. The generated crypt uses two gates and two or three permanent keys.

`generate_layout(seed)` fits the mission to horizontal runs and descents. After 64 random walks it can check all 1,024 combinations of start column and row endpoints. The remaining rooms grow from the placed frontier. `generate(seed)` then fills interiors with probability tiles, nested 2×2 motifs and independently seeded WFC blocks. `biome_at(seed, x, y)` applies two nested fBm displacements to a Voronoi query and samples a regional elevation/moisture palette. The streams for missions, layouts, fields and WFC are separate. `STREAM_POISSON` reserves an independent domain for the shared scatter implementation.

Use `WfcRules64.new(weights, masks)` for explicit N/E/S/W adjacency masks, `from_sockets` for matching face labels or `from_corners` for binary corner signatures. Tile weights are positive `u16` values and a domain is one `u64`. A block supports 1–64 tile types and up to 65,536 cells. Use smaller independent blocks for large maps.

```blood
let rules = myaku_pcg.WfcRules64.new([3, 1], [3, 3, 3, 3, 3, 3, 3, 3])?
let solver = myaku_pcg.WfcSolver64.new(7, 5, move rules)?
solver.constrain(0, 1)?
solver.constrain(34, 1)?
let stats = solver.solve(seed, 1, 256)?
let masks = solver.masks()
```

The path mask of 1 designates tile zero as traversable. A zero mask disables connectivity. AC-3 alternates with an iterative Tarjan pass which forces cut vertices between required terminals and removes disconnected optional islands. Weighted Q20 Shannon entropy and deterministic per-cell tie breaks drive branching. An undo trail stores only strict reductions, bounded by `cells × (tiles − 1)`. The solver distinguishes a contradiction from an exhausted backtrack budget.

Each call to `solve` begins from the current pins. Use `reset()` to clear them or `pin_border(previous_masks)` to retain the perimeter while repairing a sub-block. The returned masks borrow solver storage. Copy any seam data you need before reusing the solver.
