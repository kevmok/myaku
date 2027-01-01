# Cross-OS replay receipts

Run from the Myaku checkout root with Blood 0.0.30 and the locked package cache available.

```sh
blood run --frozen tools/replay_matrix -- --include-external --out native.json
blood run --frozen tools/replay_matrix -- --compare native.json other-os.json
blood run --frozen tools/replay_matrix -- --include-external --flip-input combat2d_f64:42 --out changed.json
blood run --frozen tools/replay_matrix -- --compare native.json changed.json
```

Use `--include-external` on **each native certification runner**. This verifies both proof tapes against the checkout, then compiles the two pure simulations together in a private frozen workspace. It checks their checkpoint and final goldens on the baseline. No presenter, SDL, GPU or shell is needed. Without the flag the fifth workload runs both tapes through an in-process v2 input observer. Receipts distinguish `checkout` and `reference` and comparisons require the same mode. Use `--json` to send the receipt to stdout.

Each fixture runs twice. The tool checks the full ordered event stream and every state hash, including a fresh checkpoint restore and replay of the suffix. Tick 1 is the first completed step. A checkpoint at 96 starts its suffix at 97. Physics occurrence ticks are converted from input indices. The paired creator trace combines 2D then 3D state hashes and preserves each game's event sequence, adding 65536 to 3D kind IDs.

Digests use FNV-1a over canonical Blood JSON. The fixture digest blanks its own value and the two host labels. The matrix digest covers the schema domain, creator mode and ordered fixture digests. A local match establishes repeatability and checkpoint equivalence. Cross-OS evidence requires comparing receipts from distinct native runners built from the same revision.

Comparison returns 0 on equality or 1 on mismatch. Metadata differences use tick 0. Aggregate-only differences use the final tick. The negative control above should identify the 2D combat fixture at tick 42. Omitting the flip restores the original result.
