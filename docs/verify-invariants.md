# Verify 01 invariants

Run the nonshipping `myaku_verify` package with Blood 0.0.28 from the repository root.

```sh
eval "$(tools/sdl3_pin.sh --env)"
"$HOME/.blood/toolchains/v0.0.28/blood" test --frozen --engine native pkg/verify
```

Only this workspace member declares the upstream Blood `verify` library. All dependencies of the member are `test_deps`. Its sources are test files and the lock entry for `verify` is marked `test_only`.

## What the counts mean

Blood's `verify.spec(...).try_explore` visits every operation prefix through the stated depth. Each state is a history, including the empty root. Keeping complete histories distinguishes identical public observations reached with different hidden state. Each check reconstructs the real implementation and its reference from scratch, comparing them after each operation. The tests require an exhausted graph, a proved verdict, and exact state and edge counts. An interrupted search fails.

| Domain | Choices × depth | Prefixes | Edges | Property seed | Operations per trial | Mutation the check must catch |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| World | 5 × 5 | 3,906 | 3,905 | 3901 | 64 | Delete a replacement entity through a retired slot |
| Phys2 | 6 × 5 | 9,331 | 9,330 | 3902 | 32 | Discard signed collision groups |
| Phys3 | 6 × 5 | 9,331 | 9,330 | 3903 | 32 | Flatten Z before collision filtering |
| Author | 8 × 4 | 4,681 | 4,680 | 3904 | 32 | Commit a dry run |
| Net | 6 × 5 | 9,331 | 9,330 | 3905 | 64 | Report a late gap fill as dropped |

`verify.check` separately requires 128 accepted trials per row with zero rejected or masked trials. The 640 sampled histories cover 28,672 operation choices. Only the finite prefix spaces above are exhaustive. The suite makes no claim about all engine states, numeric ranges or execution platforms.

## Reading a counterexample

A model failure prints the shortest failing operation prefix found by breadth-first search. Each mutation must produce a matching `verify.breaks` failure and a nonempty trace that fails on replay with the mutation and passes without it. The controls change test adapters only. Property failures include the operation vector and a shrunk Blood tape. To replay a tape, temporarily pass the quoted `bt1_` token as the last argument to the affected domain’s `check_samples` call and run that test with `-k`. The network test exercises strict replay against both the faulty adapter and the real implementation. These are library tokens, distinct from test runner seeds.

- **World** uses 0 for spawn, 1 and 2 for retiring the dense head and tail, 3 for retrying the most recently retired handle and 4 for checkpoint cloning. Missing targets are no-ops. A list tracks dense membership and swap results. Per-slot retirement counts predict generations. The runs do not approach generation wraparound.
- **Phys2** inserts four unit half-extent boxes and then moves them in cyclic order. Codes 0–5 select the origin, a touching static box, a Y gap, a positive group with empty mask, a negative group and a second layer. The oracle enumerates unordered pairs by center distance and filter rules.
- **Phys3** uses a separate cube model. Codes 0–5 select the origin, Z contact, a Z gap, static X contact, a Y gap and a second layer. The oracle uses maximum axis distance. Both physics checks compare exact sorted results from incremental dynamic trees and sweep-and-prune, including order and multiplicity. Sample codes above 5 pack grid coordinates and filter metadata as defined in `box2` and `box3`. Coverage stops at broadphase candidates.
- **Author** uses 0 and 1 for 60 and 120 Hz edits, 2 for preview, 3 for a conflicting revision, 4 for invalid zero Hz, 5 and 6 for undo and redo, and higher codes for edits to 30 plus the code in Hz. A timeline and cursor predict scene contents, history depths, revision and receipt changes on an empty 2D scene. History eviction and disk saves are outside this model.
- **Net** maps 0–4 to ticks 1, 2, 64, 65 and 0. Code 5 is a stale epoch and higher codes are literal ticks. An accepted-tick list predicts freshness and reconstructs every bit of the 64-tick snapshot ACK window. This checks one receiving epoch in memory.
