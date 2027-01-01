# Blood 0.0.30 upgrade record

Myaku v0.3.10 candidate, measured on macOS arm64 with SDL 3.4.22. Compare with `33c1c74e` on Blood 0.0.28. The engine uses one current math implementation and rejects incompatible sandbox recordings before simulation. See the [migration instructions](releases/v0.3.10.md).

## Evidence

The compiler reports `blood 0.0.30 (#76630ce8, store vintage #0a10e4f8)`. All 26 official packages resolve to `c28f09053cb2fdabfd3bd6ee6aa8222ad3614309`. The SHA-256 of [package.lock](../package.lock) is `91aff939ae6a0d8f23463028e8da596f32a0dc14bb68e5e6e6c915871fd2cca1`.

| Identical inputs | Earlier result | Candidate result | Interpretation |
|---|---|---|---|
| Native five-fixture matrix, external creators included | 1713912309513124162 | 13198612514747319256 | Only `phys3_stack_and_joints` changed, starting at tick 1. |
| 3D stack final state | 785589983337288344 | 9207130087545879069 | Both emitted 122 events. Ordered event and checkpoint digests changed. |
| 50 oblique 2D projectile shots, combined pool hashes | 16283336147287665504 | 11520748837914558364 | Both physics dimensions need revision 2. The grazing contact probe and 2D matrix fixture matched. |
| Starter `sandbox3d/play` | 13529580230399302823 | 13808719099427933660 | 53 tick hashes changed from tick 34 onward. Events and all save-slot bytes matched. |
| Tower Strike, 300 ticks | 92c6317f04e41bf5 | ecb7f06c4da35113 | Score 25 on both. |
| Shrine Marble, 300 ticks | 59f236321f2a19d6 | 343b5f5f73b0034d | Score 200 on both. The separate course run finished in 20.85 s versus 20.667 s. |
| Courtyard, 300 ticks | 16813fd410439f47 | 3c04b0f904f1d95e | Score 3 on both. |

In an isolated control, restoring the earlier math package reproduced the original matrix and 3D web hashes. Restoring just the previous `Vec3.dot` arithmetic removed the explorer recovery failure. The production fix in `87abf8e1` eases the leg drive at the folded-knee transition. It keeps the original displacement and allocation assertions.

The original [v0.3.3 corpus](../tests/compat/v033/manifest.json) is untouched. The [successor](../tests/compat/v0310/provenance.json) came from `f88803ddee0ac0aa9d03094c70f7aa934969bfd9`. The capture tool records the unmodified starter CLI results before adding its observation source. It stores that source, provenance and a complete checksum inventory. All 41 other traces, authored scenes, input scripts and codec bytes matched the original.

## Checklist for the next compiler update

1. Save the compiler identity, package lock digest, replay receipt and both web smoke logs on the same checkout with the old compiler. Install the new compiler side by side. Update the official locks, shipping hashes, distribution checks, plugin locks and generator defaults together. Run `python3 tools/ci/check_blood_pins.py`.
2. Run the native matrix twice with `blood run --frozen tools/replay_matrix -- --include-external --out FILE`. Compare with `python3 tools/ci/compare_replay_receipts.py OLD NEW`. Compare matching revisions across macOS, Linux and Windows. The negative control `--flip-input combat2d_f64:42` must first diverge at tick 42.
3. Check glancing shots, contacts, character recovery, saves, event order and checkpoint suffixes. Advance each affected physics revision, then verify stale recordings and peers fail before stepping. Run both web exporters with verification enabled and measure compressed sizes with `gzip -n -9`.
4. Run `tools/ci/run_gate_v.sh` against the current reference first. If an intentional change reaches a kit, capture into a new directory on a clean pinned commit. Review every changed trace and compare the original codecs before updating the verifier, workflows and packaging reference.

```sh
blood run --frozen tools/compat -- --capture NEW_DIR \
  --baseline-commit "$(git rev-parse HEAD)" --baseline-compiler "$(blood --version)" \
  --baseline-tag CANDIDATE_LABEL
```

5. Run the native shards, isolated audio and host/join tests, determinism audit, player isolation, distribution verification and installed creator proof on the candidate. Keep publication separate.
