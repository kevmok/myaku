# Blood 0.0.30 upgrade record

**Status** · Reviewed locally on macOS. Linux and Windows verification remains open.

Myaku v0.3.10 candidate, measured on macOS arm64 with SDL 3.4.22. Compare with `33c1c74e` on Blood 0.0.28. The engine uses one current math implementation and rejects incompatible sandbox recordings before simulation. See the [migration instructions](releases/v0.3.10.md).

## Evidence

**Structural** · The compiler reports `blood 0.0.30 (#76630ce8, store vintage #0a10e4f8)`. All 26 official packages resolve to `c28f09053cb2fdabfd3bd6ee6aa8222ad3614309`. The SHA-256 of [package.lock](../package.lock) is `91aff939ae6a0d8f23463028e8da596f32a0dc14bb68e5e6e6c915871fd2cca1`.

| Observed with identical inputs | Earlier result | Candidate result | Interpretation |
|---|---|---|---|
| Native five-fixture matrix, external creators included | 1713912309513124162 | 13198612514747319256 | Only `phys3_stack_and_joints` changed, starting at tick 1. |
| 3D stack final state | 785589983337288344 | 9207130087545879069 | Both emitted 122 events. Ordered event and checkpoint digests changed. |
| 50 oblique 2D projectile shots, combined pool hashes | 16283336147287665504 | 11520748837914558364 | Both physics dimensions need revision 2. The grazing contact probe and 2D matrix fixture matched. |
| Starter `sandbox3d/play` | 13529580230399302823 | 13808719099427933660 | 53 tick hashes changed from tick 34 onward. Events and all save-slot bytes matched. |
| Tower Strike, 300 ticks | 92c6317f04e41bf5 | ecb7f06c4da35113 | Score 25 on both. |
| Shrine Marble, 300 ticks | 59f236321f2a19d6 | 343b5f5f73b0034d | Score 200 on both. The separate course run finished in 20.85 s versus 20.667 s. |
| Courtyard, 300 ticks | 16813fd410439f47 | 3c04b0f904f1d95e | Score 3 on both. |

**Causal** · In an isolated control, restoring the earlier math package reproduced the original matrix and 3D web hashes. Restoring just the previous `Vec3.dot` arithmetic removed the explorer recovery failure. The production fix in `87abf8e1` eases the leg drive at the folded-knee transition. It keeps the original displacement and allocation assertions.

**Observed** · The original [v0.3.3 corpus](../tests/compat/v033/manifest.json) is untouched. The [successor](../tests/compat/v0310/provenance.json) came from `f88803ddee0ac0aa9d03094c70f7aa934969bfd9`. The capture tool records the unmodified starter CLI results before adding its observation source. It stores that source, provenance and a complete checksum inventory. All 41 other traces, authored scenes, input scripts and codec bytes matched the original.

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

## Measured

The integration run used an Apple M5 Pro, macOS 26.6.2, the pinned toolchain and SDL environment from `eval "$(tools/sdl3_pin.sh --env)"`. Run commands at the checkout root. For uncached test verdicts set `BLOOD_NO_VERDICT_CACHE=1`.

| Evidence | Revision and command | Result |
|---|---|---|
| Structural | `be462613` · `tools/audit_determinism.sh` and `tools/ci/verify_player_isolation.sh` | Strict player and Lab IR passed. No forbidden imports, simulation primitives or authoring symbols were found. |
| Observed | `be462613` · `tools/ci/run_gate_v.sh tests/compat/v0310` | 7 kits, 42 scenarios and 21 codecs passed, including replay from frozen checkpoints. |
| Causal | `ba7816a5` · matrix commands above, seed 8731 | The two candidate receipts matched. Flipping only the combat input at tick 42 produced the first mismatch at tick 42. |
| Observed | `cc0f3a3b` · `myaku feature-clip recovery --width 640 --height 360 --fps 60 --out recovery.mp4` | Compared with the compiler-only build at `1af40dde`. Both rendered 510 Metal frames, no blank frames and no lost tracking. Five sampled poses covered settling through standing. |
| Causal | `0ca8d387` · `node web/test_export_web_chrome.mjs` | The exported project ran 240 ticks in Chrome and restored 144 from tick 96. Tampered bundles were rejected. Depth and tint changes affected WebGPU pixels. |
| Observed | `72699d03` · `blood test --frozen apps/web apps/web3d`, `tools/export_web.sh`, `tools/export_web3d.sh` | All 44 tests and six demo replays passed. Fixed-rate, interpolation and input checks passed. |
| Observed | `be462613` · `tools/package_dist.sh --version 0.3.10 --verify` | The relocated macOS archive and SDK passed, including a cold launch outside the checkout. |
| Causal | `be462613` · `tools/macos/build_universal.sh && tools/macos/rosetta_parity.sh` | The three apps loaded SDL on both architectures. All five fixtures matched arm64 to Rosetta x86-64. The tick 42 flip failed as expected, and removing it restored the exact receipt. |
| Observed | `be462613` · `blood run --frozen tools/creator_proof -- --first-creator-proof --evidence /tmp/myaku-new-proof --json` | 18 reports passed across both creator fixtures, including the relocated player's audio checks. Use a fresh output path. |
| Structural | `03aad7c6` · `blood check --frozen && blood lint --frozen && python3 tools/ci/check_blood_pins.py && actionlint` | Workspace checks passed, zero lint findings. |
| Observed | `03aad7c6` · `tools/ci/test_shards.sh --run-shard N` for N from 0 through 3 | 1,288 + 900 + 896 + 344 passed. Shard 2 used `BLOOD_JOBS=3`. |
| Observed | `be462613` · `tools/ci/test_shards.sh --run-headless-apps` | 206 passed. |
| Observed | `be462613` · `BLOOD_JOBS=1 blood test --frozen --release --engine native --skip-tag fuzz pkg/audio` | 181 passed. |
| Observed | `be462613` · `BLOOD_JOBS=1 blood test --frozen --release --engine native apps/lab/net_host_join_tests.blood` | 27 passed. |
| Observed | `be462613` · `blood test --frozen --release --engine native --skip-tag fuzz pkg/phys3 pkg/phys2 pkg/motion/physical pkg/kits` | 444 passed, including the oblique bounce regression. This overlaps the shards. |

One release build per revision, in bytes. Compressed sizes use `gzip -n -9 -c FILE | wc -c`. These are artifact sizes, with no timing or runtime speed claim.

| WebAssembly artifact | 0.0.28 raw | 0.0.30 raw | 0.0.28 gzip | 0.0.30 gzip |
|---|---:|---:|---:|---:|
| 2D | 668,436 | 649,738 | 236,224 | 225,735 |
| 3D | 1,465,025 | 1,456,550 | 526,652 | 508,662 |

## Departures from the plan

- **Observed** · At the maintainer’s request, DeepSeek 1214 through OpenCode handled multiplayer changes and review. Review caught a stale browser runtime pin and Rosetta digest. Both were corrected and rechecked. No major findings remained in the reviewed areas. The later test-only changes in `03aad7c6` were verified locally.
- **Observed** · The oblique projectile probe triggered the conditional 2D revision bump. The original 3D kit divergence required a successor reference. Its capture includes the observer template itself because the generator already lives in the pinned commit.
- **Causal** · The opaque handles returned for two consecutive game allocations could both be even. The process latch forces the low bit on, which made the second handle invalid. Both web players rebox the same game until its handle can be stored unchanged. New tests check 64 fresh handles per dimension.
- **Observed** · For the 240-step default character tape, 3D state first diverged on step 4. The final hash changed from `9029353542000719337` to `417477530990643986`. The largest observed per-axis position change was under 0.000007 m. The 2D hash stayed identical.
- **Observed** · Seed 42 terrain first differed at chunk 2. Twelve of 72 chunk hashes changed. The aggregate moved from `7789020313509100346` to `6948665620007973484`. Both runs produced 14,086 vertices, 24,736 triangles, no seam or orientation errors and a closed mesh.
- **Observed** · Both original half-turn clips now meet the measured angle bound at 30 Hz. Two nearby key values keep explicit coverage of errors over 3.14 radians at 30 Hz and correct resampling at 60 Hz. The playback check samples each clip at 2,000 intervals.

## Honest caveats / Not proven

- This is local macOS evidence. Linux x86-64 and Windows x64 still need the native CI matrix comparison. Rosetta checks the Intel slice on macOS only.
- The automated creator proof excludes a second account, external window capture and OS audio loopback. Signed distribution, promotion and publication were outside this patch.
- The recovery comparison sampled five poses at frames 318, 346, 370, 398 and 460. It does not establish continuity for every possible fall or camera angle.
- The test corrections in `03aad7c6` changed only test sources. The controller, terrain, rotation and SDK audit cases were exercised on a clean source copy with those changes. The first Metal creator run timed out under concurrent builds and passed in isolation. On a second full run it passed while three other nested builds timed out. With three workers, all 896 tests passed together under the original deadlines. The shard runner now defaults to three workers for shard 2 only and respects an explicit `BLOOD_JOBS` setting.
