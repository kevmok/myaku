# Game Feel & Combat Primitives — Commit-Pinned Wave Plan

**Status:** Ready for merge (`game-feel-primitives`, verified at `ae16465`)  
**Baseline:** `game-feel-primitives` (`b285b62`, branched from `main` at `b285b6260621fce3b24f20231fdbba1ce088099f` — *Merge Myaku VFX Studio (Waves 0-4)*)  
**Toolchain:** `blood 0.0.25`

This plan turns the 7 tracks (A–G) in the Game Feel & Combat Primitives blueprint into a parallel, conflict-free worktree execution with strict file ownership, non-unit-test exit gates, and mandatory cross-family review.

---

## 1. Anti-Duplication & Reuse Inventory (Pinned to `b285b62`)

Workers MUST reuse these already-merged symbols and MUST NOT reimplement them:

| Existing Module / Symbol | Reuse Rule |
|---|---|
| `pkg/phys2/combat2d.blood` (`Capsule2D`, `closest_pt_segment_segment_2d`, `HitLog16`, `sweep_blade_vs_hurtbox_2d`) | Mirror exact API, origin-shifted `f64` Ericson §5.1.9 math, and `HitLog16` hashing in `pkg/phys3/combat3d.blood`; only add `Capsule2D.inset` to `combat2d.blood`. |
| `pkg/motion/combat.blood` (`CombatAction`, `CombatPhase`, `CombatStateMachine`, `CombatEvent`, `HitstopState`) | Extend `CombatAction` with defaulted `invuln_windows` and `telegraph_window`; do not rewrite `CombatStateMachine` phase scheduling or break existing `CombatEvent` sequences when `invuln_windows` is empty. |
| `pkg/feel/jump.blood` (`JumpResponse.hash_into`) & `pkg/char/traversal.blood` (`hash_traversal`) | Copy this exact conditional-hash pattern so default/disabled configs produce byte-identical legacy digests. |
| `pkg/core/hash.blood` (`core.fnv1a_*`, `core.FNV1A_OFFSET_BASIS`) | Use existing FNV-1a helpers for deterministic `state_hash` rather than ad-hoc hashers. |
| `pkg/gameplay/damage.blood` (`StatLedger.damage`, `DamageOutcome`, `valid_damage`, `fresh`, `record`) | Leave `StatLedger.damage` unchanged; compose `StatLedger.damage_with_last_chance` alongside it in `pkg/gameplay/last_chance.blood`. |
| `pkg/cam/framing2d.blood` (`cam_fast_negexp`, reversal hysteresis) & `pkg/cam/spring_arm.blood` | Follow `framing2d.blood`'s damping and reversal hysteresis math for `pkg/cam/lead3d.blood`; do not duplicate `SpringArmState` or `LockOnState`. |
| `pkg/ai/token.blood` (`TokenCoordinator`, `TokenCandidate.eligible`) & `pkg/gameui/world_ui.blood` (`project_waypoint`) | `pkg/ai/offscreen.blood` outputs pure `OffscreenDecision` flags feeding `TokenCandidate.eligible` and HUD indicators; never import `gameui` or camera structs into `pkg/ai`. |
| `pkg/audio/footstep.blood` (`delay_frames` sub-block onset) & `pkg/audio/mixer.blood` (`ActiveVoice`, `OccurrenceLedger`, `mix_voice`) | Reuse `ActiveVoice` and `OccurrenceLedger` for delayed/layered playback; do not fork a second voice pool or duplicate soft-limiter/reverb routing. |
| `pkg/toys/magnet.blood` | Keep untouched (physics-force metal toy); `pkg/feel/pickup_magnet.blood` is an independent pure loot attractor. |

**Hacks / tech debt to delete:** None in baseline (all additions are additive primitives).

---

## 2. Hard Non-Goals & Isolation Boundaries

1. **Zero SDL3 / renderer / lab leakage:** `pkg/core`, `pkg/feel`, `pkg/gameplay`, `pkg/phys2`, `pkg/phys3`, `pkg/motion`, `pkg/char`, `pkg/cam`, `pkg/ai`, and `pkg/audio` stay strictly renderer-free. `myaku_feel`, `gameplay`, and `myaku_ai` MUST retain `caps: []` and `test_caps: []`.
2. **Shipping player isolation:** Zero inspector overlays, debug wireframes, or lab-only tooling added to `apps/player` or core packages. Hurtbox debug rendering in `apps/lab` is explicitly out of scope for this wave.
3. **No Rigel3D / asset-pipeline changes:** Offline character generation and GLB topological reordering are explicitly excluded (settled 2026-12-29).
4. **No `main` branch push or merge:** Stop on verified `game-feel-primitives` integration branch and hand off to the user.
5. **No breaking struct/replay/hash regressions:** Every new field on an existing struct MUST have a neutral default that keeps legacy `state_hash`, JSON deserialization of old configs, and existing event streams unchanged.

---

## 3. Settled Decisions vs. Decisions for You

### Settled Decisions (2026-12-29)
- Implement all 7 tracks (A–G) in one wave plan on dedicated integration branch `game-feel-primitives`.
- Keep Rigel3D / GLB importer hardening out of this pass.
- Keep Track A renderer-free in `phys2`/`phys3`/`motion` (no `apps/lab` wireframe overlay in this pass).
- Update `docs/animation-and-feel.md`, `docs/gameplay.md`, `docs/controls-accessibility.md`, `docs/decision-ai.md`, and `docs/audio-mix.md` in Wave 2 after integration passes.
- Pair `access.mash` and `access.invert` into a 2-column row inside `motor_controls` (`pkg/gameui/accessibility_menu.blood`) so adding the `access.aim_assist` slider keeps the Controls tab at 6 rows and passes Steam Deck 1280×800 `ui_scale: 2.0` audits without clipping.

### Decisions for You
None remaining — executing immediately per user instruction (`$wave-plan` then `$wave-execute`).

---

## 4. Wave Schedule & Disjoint File Ownership

### Wave 1 — Parallel Feature Implementation (7 Disjoint Worktrees)

All 7 tracks branch from the plan commit on `game-feel-primitives` and own **strictly disjoint files**. No worker may edit any file outside its `Primary Owned Paths`.

| Track | Model (`pstack-models.md`) | Primary Owned Paths | Key Deliverables |
|---|---|---|---|
| **Track A** (`combat-windows`) | `antigravity:gemini-helium @xhigh` | `pkg/phys2/combat2d.blood`, `pkg/phys2/triggers_combat_tests.blood`, `pkg/phys3/combat3d.blood`, `pkg/phys3/combat3d_tests.blood`, `pkg/motion/combat.blood`, `pkg/motion/motion_tests.blood` | `Capsule2D.inset`, full 3D `combat3d` (`Capsule3D`, `.inset`, Ericson §5.1.9 `closest_pt_segment_segment_3d`, `capsules_overlap_3d`, `swept_blade_substeps_3d`, `lerp_capsule_3d`, `sweep_blade_vs_hurtbox_3d`, `HitLog16`); `TickWindow`, `CombatAction.invuln_windows`, `CombatAction.telegraph_window`, `is_invulnerable`/`is_telegraphing`/`is_active`, `InvulnEntered`/`InvulnExited` events (emitted only when `invuln_windows` non-empty). |
| **Track B** (`magnetism-access`) | `antigravity:gemini-helium @xhigh` | `pkg/core/accessibility.blood`, `pkg/core/accessibility_tests.blood`, `pkg/feel/package.blood`, `pkg/feel/aim_assist.blood`, `pkg/feel/aim_assist_tests.blood`, `pkg/feel/pickup_magnet.blood`, `pkg/feel/pickup_magnet_tests.blood`, `pkg/gameui/accessibility_menu.blood`, `pkg/gameui/accessibility_menu_tests.blood` | `AccessibilitySettings.aim_assist_scale` + `access.aim_assist` slider (6-row layout passing Steam Deck audit at `ui_scale: 2.0`); `pkg/feel` dep on `math` (`caps: []`); `solve_bullet_magnet_2d`/`3d` (cone, range, LOS callback, equidistant tie rejection); `step_pickup_magnet_2d`/`3d` (pull/collect radius, LOS callback, sprint-past capture, D3 `state_hash`). |
| **Track C** (`last-chance`) | `antigravity:gemini-helium @high` | `pkg/gameplay/last_chance.blood`, `pkg/gameplay/last_chance_tests.blood` | `LastChanceConfig`, `LastChanceState` (`reset_encounter`, `in_grace`, `clone_checkpoint`, `restore`, `state_hash`), `LastChanceDamageOutcome`, `StatLedger.damage_with_last_chance` (1-HP rescue above threshold, grace-window burst cancel, no auto-rearm on heal). |
| **Track D** (`char-dash`) | `antigravity:gemini-helium @xhigh` | `pkg/char/dash.blood`, `pkg/char/lib.blood`, `pkg/char/dash_tests.blood` | `DashConfig` (`max_charges: u8 = 0` default disabled), `DashState`, `CharacterConfig2D/3D.dash`, `CharacterInput2D/3D.dash_pressed`, `CharacterState2D/3D.dash`, `CharacterStep2D/3D.dash_started`/`dash_refilled`, strict floor-only refill (walkable ground, never wall slide), `refill_dash()`, zero-change legacy `state_hash` when default. |
| **Track E** (`cam-lead3d`) | `antigravity:gemini-helium @high` | `pkg/cam/lead3d.blood`, `pkg/cam/lead3d_tests.blood` | `LookAhead3DConfig`, `LookAhead3DState`, critically damped `step` (using `cam_fast_negexp`, speed deadband, `flip_distance_m` reversal hysteresis, `planar` option, `lock_on_scale`), `snap`, `state_hash`, JSON round-trip. |
| **Track F** (`ai-offscreen`) | `antigravity:gemini-helium @high` | `pkg/ai/offscreen.blood`, `pkg/ai/offscreen_tests.blood` | `ScreenVisibility`, `classify_viewport_visibility`, `OffscreenPolicy`, `OffscreenAgentState`, `OffscreenTracker` (zero-alloc warmed `step`, D3 checkpoint/`state_hash`), `OffscreenDecision` (block offscreen start, preserve committed windup on camera spin, anti-wall-stare reposition & warned escalation). |
| **Track G** (`audio-layered`) | `antigravity:gemini-helium @xhigh` | `pkg/audio/mixer.blood`, `pkg/audio/layered_tests.blood` | `ActiveVoice.delay_frames: u64 = 0`, sub-block delay handling in `mix_voice`, `AudioEngine.trigger_clip_delayed`, `AudioLayer`, `AudioEngine.trigger_layered_event` (sample-accurate multi-layer onset within/across 256-frame blocks, shared/grouped rollback cancellation). |

**Wave 1 Local Worker Exit Gate (each worker runs before returning):**
- `blood check --frozen <owned packages>`
- `blood lint --frozen <owned packages>`
- `blood test --frozen --engine native <owned packages>` (including warmed 0-alloc tests for all new hot kernels; Track B also runs `blood test --frozen --engine native pkg/observe` to verify Steam Deck accessibility audit).

---

### Wave 2 — Integration, Full Verification Gates & Documentation

Run on `game-feel-primitives` after merging Wave 1 tracks A–G in balanced pairs:

1. **Structural Gate [Structural]:**
   - `blood check --frozen` (entire workspace including `apps/player`, `apps/lab`, `apps/studio`) — exit code `0`.
   - `blood lint --frozen` on all touched packages — `0` errors.
   - Verify `caps: []` and `test_caps: []` unchanged in `pkg/feel/package.blood`, `pkg/gameplay/package.blood`, `pkg/ai/package.blood`.
   - Verify zero `sdl` / `apps/lab` / `inspector` imports introduced in `pkg/*` or `apps/player`.
2. **Observed Gate [Observed]:**
   - `blood test --frozen --engine native pkg/core pkg/feel pkg/gameplay pkg/phys2 pkg/phys3 pkg/motion pkg/char pkg/cam pkg/ai pkg/audio pkg/gameui pkg/observe pkg/kits` — `100%` pass, `0` failures.
   - Warmed zero-allocation proof (`@budget(max_heap_allocs: 0)` checked by compiler + native tests) on all 7 hot-loop kernels.
   - Steam Deck 1280×800 `audit_accessibility_menu` passes at all 5 presets and `ui_scale: 2.0` (`0` `HitTarget` / `TextTooSmall` / clipping findings).
3. **Causal Gate [Causal]:**
   - All pre-existing deterministic replay / digest tests (`pkg/kits/platformer2d_tests.blood`, `pkg/kits/game3d_tests.blood`, `pkg/char/char_tests.blood`, `pkg/char/traversal_tests.blood`, `pkg/motion/motion_tests.blood`, `pkg/audio/reconcile_tests.blood`) pass with byte-identical hashes and zero edits to golden digests.
4. **Docs Update:**
   - Update `docs/animation-and-feel.md`, `docs/gameplay.md`, `docs/controls-accessibility.md`, `docs/decision-ai.md`, and `docs/audio-mix.md` with concise, verified API references matching the merged code.

---

### Wave 3 — Mandatory Cross-Family Review & Hardening

After Wave 2 is green:
1. Dispatch **two independent cross-family reviewers** against the full integrated diff (`b285b62..HEAD`):
   - **Systems / Math / Determinism / Alloc Reviewer:** `codex:gpt-6.3-astra @high`
   - **API / UI / Edge-Case / Docs Reviewer:** `claudeAgent:claude-opus-5-6 @high`
2. Fix all proven findings on `game-feel-primitives` (targeted review-fix commits).
3. Re-run all Wave 2 Structural, Observed, and Causal gates.
4. Close this plan with **Measured** results and **Departures from this plan**.

---

## 5. Measured Results

Verified on integration branch `game-feel-primitives` at `ae16465` (base `b285b62`, 0 merge conflicts across all 11 parallel worktrees):

### Wave 1 Feature Commits (Merged Cleanly)
- **Track A (`5dc5d40`):** `pkg/phys2/combat2d.blood`, `pkg/phys3/combat3d.blood`, `pkg/motion/combat.blood` + tests.
- **Track B (`a132ea2`):** `pkg/core/accessibility.blood`, `pkg/feel/{package,aim_assist,pickup_magnet}.blood`, `pkg/gameui/accessibility_menu.blood` + tests.
- **Track C (`69cf5b9`):** `pkg/gameplay/last_chance.blood` + tests.
- **Track D (`971cc61`):** `pkg/char/{dash,lib}.blood` + tests.
- **Track E (`a6ce70c`):** `pkg/cam/lead3d.blood` + tests.
- **Track F (`50180d9`):** `pkg/ai/offscreen.blood` + tests.
- **Track G (`2964a3f`):** `pkg/audio/mixer.blood` + tests.

### Wave 3 Cross-Family Review & Hardening Commits
- Independent read-only reviews by `gpt-6.3-astra @high` (Tracks A, D, E, G: 0 P0, 7 P1, 5 P2) and `claude-opus-5-6 @high` (Tracks B, C, F, Docs: 0 P0, 3 P1, 8 P2).
- **Fix 1 (`fa84e4a`):** Audio explicit `layer_index` reconciliation (zero sequence bit-aliasing), unemitted voice silent cancel & fractional-rate occlusion smoothing, and onset-split HDR exclusion for silent delayed voices (`pkg/audio`: 115/115).
- **Fix 2 (`8a5b4db`):** Ground/rising-platform dash support preservation, buffered-jump arbitration, mantle cooldown/landing refill, and disabled-config hash invariance (`pkg/char` + `pkg/kits`: 83/83).
- **Fix 3 (`6d8aedd`):** Relative parallelism epsilon & exact endpoint `lerp_capsule_3d` in `phys3`, and non-compounding `unscaled_target` / `last_anchor` / zero-`max_lead_m` fixes in `cam` (`pkg/phys3` + `pkg/cam`: 317/317).
- **Fix 4 (`c452ffb`):** Cone-bounded bullet magnetism + same-entity dedup, `cancel_on_los_lost` latch gating, `StatSpec.min` lethality check, `OffscreenObservation` + `OffscreenDecision.eligible(attack_committed)` + `offscreen_permitted` windup survival (`pkg/feel` + `pkg/gameplay` + `pkg/ai`: 93/93).
- **Docs (`a0584e7`, `ae16465`):** Updated `docs/animation-and-feel.md`, `docs/gameplay.md`, `docs/controls-accessibility.md`, `docs/decision-ai.md`, and `docs/audio-mix.md`.

### Final Evidence-Tiered Gate Results (`ae16465`)
| Evidence | Gate | Result |
|---|---|---|
| **Structural** | `blood check --frozen` (entire workspace incl. `apps/player`, `apps/lab`, `apps/studio`) | `ok: check` (exit 0) |
| **Structural** | `blood lint --frozen` across all 11 touched packages | `ok: 0 lint findings` |
| **Structural** | `caps: []` / `test_caps: []` preserved on `myaku_feel`, `gameplay`, `myaku_ai`; zero SDL3/lab/inspector imports in `pkg/` diff | Pass (0 violations) |
| **Observed** | `blood test --frozen --engine native pkg/core pkg/feel pkg/gameplay pkg/phys2 pkg/phys3 pkg/motion pkg/char pkg/cam pkg/ai pkg/audio pkg/gameui pkg/observe pkg/kits` | `1254 / 1254 passed` (`0 failed`, `0 skipped`, `0 refused`) |
| **Observed** | Warmed `@budget(max_heap_allocs: 0)` kernel & `std.perf.heap_allocs()` checks across all 7 tracks | Pass (`0` heap allocs in warmed hot paths) |
| **Observed** | Steam Deck 1280×800 `audit_accessibility_menu` at all 5 presets + `ui_scale: 2.0` (`pkg/observe`) | Pass (`0` `HitTarget` / `TextTooSmall` / clipping findings) |
| **Causal** | Legacy replay & golden digest preservation (`pkg/kits`, `pkg/char`, `pkg/motion`, `pkg/audio`) | Pass (zero golden digest edits) |

---

## 6. Departures from This Plan

1. **Extended `pkg/audio/reconcile.blood` in Wave 3 Fix 1 (`fa84e4a`):** Wave 1 Track G initially kept `reconcile.blood` untouched by XORing bits 30–31 of `id.seq`, which Astra's review proved aliases unrelated full-width hashed sequences (`multiplayer2d.blood:210`). Adding a defaulted `layer_index: u8 = 0` to `OccurrenceEntry` eliminated all aliasing while keeping existing callers unchanged.
2. **Grouped offscreen booleans into `OffscreenObservation` (`c452ffb`):** Replacing adjacent `(wants_attack, attack_committed)` parameters with `OffscreenObservation` and adding `OffscreenDecision.eligible(attack_committed)` resolved Opus's `EncounterSim` windup-cancellation bug and eliminated the 2 `lint[bool_param_flag]` advisories so the entire touched workspace passes with `0 lint findings`.
3. **Cone-bounded grazing bullet magnetism (`c452ffb`):** Rather than snapping grazing targets all the way to `target.point` (which allowed >4° or backwards snaps on large melee-range targets), grazing corrections rotate toward `target.point` by `min(center_deg, effective_cone_deg)` and reject targets behind the aim ray (`dot <= 0.0`).
4. **Public config parameter naming (`config` vs `cfg`):** New public functions use `config:` instead of `cfg:` to satisfy `lint[banned_knob_name]` and match existing Myaku conventions.
