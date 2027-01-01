# Studio authoring implementation plan

[Release roadmap](roadmap.md) · [Research, sources and evaluation](studio-authoring-research.md)

**Scope.** The headings below preserve the provisional numbering from the design at `bcd97e16`. The [roadmap](roadmap.md) groups these outcomes into v0.3.6–v0.3.9. Studio 01–16 correspond to the original v0.4.21–v0.4.36 headings in order. See [Studio authoring](studio-authoring.md#related-studio-workflows) for the current entry points. The [launch wave plan](creator-path-wave-plan.md) retains its own gates and pins.

## Before assigning a release

1. Read the [architecture](architecture.md), [repository rules](../AGENTS.md) and current roadmap. Pin the actual integration commit, toolchain and installed build. Recheck each symbol, test, package boundary and asset path against that commit. Record replacements for moved code. A later checkout may already implement part of a row.
2. Reproduce the reported problem in an external project. Try the existing CLI and [game-authoring skill](../skills/myaku-game/SKILL.md) first. Save the smallest failing example. If guidance resolves it, improve the skill and leave engine code alone.
3. Select one ready outcome by name. Record its prerequisites, affected files, one owner per shared file, tests, compatibility obligations and rollback procedure. Reassign provisional numbers if a prerequisite slips. Keep experimental tools out of the required build matrix.
4. Deliver the failing and passing cases, actual replay or capture artifacts, measured costs, package diff and remaining limitations with the release decision. Revert the change and reload the prior accepted take as a recovery check.

## Creator trial

Use a developer-owned external game with a working dodge, floor contact, sword attachment and editable impact effect. Record its non-default seed, input tape, asset hashes, camera, action ticks, invulnerability interval and occurrence IDs. Verify a dodge and a late input. Start without generators.

> Sharpen the dodge. Keep the sword raised in the right hand, let the left arm counterbalance and preserve the invulnerability window.

Compare the same ticks at gameplay speed and in slow motion. Inspect silhouette, anticipation, heel contact, wrist orientation, recovery and motion through the camera. Then request only “move the gravel to heel contact.” Reject changes to the accepted clip, game rules or sound. Confirm one sound and one dust burst per intended contact. If a project lacks a gameplay rule, record that separately from cosmetic work.

Move the packaged result to another account with no generator, project checkout or compiler. Replay offline. Separately rebuild from the saved project with its pinned creator SDK and compiler, still without a generator. Record where the workflow first fails. After Web and multiplayer ship, repeat on supported browser profiles and a two-seat session. State unsupported profiles explicitly.

## Boundaries shared by all releases

- **Simulation** owns input, movement rules, collision, attack windows and deterministic occurrence IDs. A cosmetic edit preserves authoritative hashes and event order. Changes to gameplay root motion or hit windows require a separate gameplay edit.
- **Player** consumes only selected, approved assets and the game’s runtime dependencies. Use the [shipping closure checks](../tools/package_release.sh) on the player and a generated game. Compare a 2D control with tools present and absent. No added tool libraries, model files, credentials, prompts or worker code in shipping content.
- **Studio and Lab** share typed Blood operations with the CLI and agent. Reuse existing operations before adding a new MCP surface. An agent proposes changes. The accepting operation checks the actual diff, project revision and protected fields.
- **Project** stores accepted bytes independently of a recipe, seed, tool version, input digests, mapping, adjustments and rights records. Use [AssetReceipt](../pkg/author/asset_receipt.blood) for supported provenance fields and check output bytes. Keep machine paths, scratch output and secrets outside project artifacts.
- **External tools** return staged files and diagnostics. File exchange remains usable without any launcher. Opening a project cannot install, launch or contact a tool. A candidate moves through validation, preview, explicit acceptance and an undoable commit. Failure or cancellation leaves the last accepted state playable.

## Implementation sequence

### v0.4.21 · Rig compatibility diagnostics

Start with [HumanoidMap](../pkg/motion/humanoid.blood), [retargeting](../pkg/observe/retarget.blood) and [Lab motion commands](../apps/lab/commands_motion.blood). Resolve requested joints by side using the existing map and explicit overrides. Report action, source and target availability, joint name, mapping origin and blocking reason. Apply requirements only when declared. Preserve current unqualified retarget behavior.

Extend [humanoid tests](../pkg/motion/humanoid_tests.blood) and [retarget tests](../pkg/observe/retarget_tests.blood). Construct a small compatible chain in a test. Remove the right index and expect a precise diagnostic before baking. On the shipped humanoid base require a wrist guard to remain eligible. On the explorer expect a missing wrist. Keep a lower-body run eligible on both. A structural pass still needs a skinned visual check for pointing.

### v0.4.22 · Persistent retargeted clips

Use the existing `RetargetResult.clip` and [codec](../pkg/motion/acl_codec.blood). First test a save and load in Lab without changing the wire format. Bind the output to the target hierarchy, joint order and rest transforms. Store the accepted bytes through the verified project asset path. Resolve from the pack in a fresh process.

Extend [codec tests](../pkg/motion/acl_codec_tests.blood) with a one-shot and a travelling loop. Compare duration, markers, root displacement and sampled joint transforms including the loop boundary against declared codec tolerances. Reject truncated data, a changed bind pose and swapped joint indices. Do not silently smooth a deliberately stepped pose beyond tolerance. If the codec cannot represent the take, fail explicitly and retain the source.

### v0.4.23 · Motion Workbench comparison

Extend [Model Workbench](../pkg/studio/model.blood) and its [regression tests](../pkg/studio/model_regression_tests.blood). Bind two takes to the same character, camera and absolute time. Expose root path and planted contacts. Mark times outside a shorter take instead of looping silently. Seek forward, back and forward again and compare poses. Corrupt a reload and verify the last good selection survives. Use creator-frame captures separately for gameplay evidence. A live external-game runner is independent work.

### v0.4.24 · Motion quality diagnostics

Reuse [temporal checks](../pkg/observe/temporal.blood) and the [motion ledger](../pkg/motion/ledger.blood). Describe each required gesture by side, time window and an observable pose condition. Return the failing joint, interval, measured value and threshold. Label mappings Structural and sampled motion Observed. Reserve Causal for controlled changes.

Mutate a single known-good take three ways. Slide a planted boot relative to its support, insert an angular jump, then remove the point while keeping both feet stable. Assert distinct findings at the injected times. A deliberate camera cut is a negative control. Keep acting quality under visual review.

### v0.4.25 · Protected reimport

Reuse [project transactions](../pkg/myaku_mcp/project_ops.blood), [editing sessions](../pkg/author/session.blood) and [VFX patches](../pkg/author/vfx_patch.blood). Preserve one cue offset against a stable logical binding. Stage against the current revision, show the proposed diff and commit after validation. Test reordered nodes, a deleted binding, concurrent edits, write failure and undo. Unrelated files must retain their digests. Avoid a general scene composition system.

## Optional workflows

Each candidate below needs evidence that existing tools leave a recurring problem. Test optional adapters with synthetic responses on ordinary CI. Record a separate run on the real tool and supported hardware before claiming live integration. A skipped hardware test is unverified.

### v0.4.26 · Local tool connections

Proceed if repeated manual exchange delays acceptance. Allow the user to identify one executable outside project data. Show its version, supported operations, required inputs and output location. Invoke only on request with a bounded staging directory and explicit arguments. Keep [scene mods](local-plugins.md) data-only. Test an untrusted project requesting a launch, missing executable, incompatible version, cancellation and removal. Previously accepted assets must still load.

### v0.4.27 · Baku rig round trip

Use the [existing character recipe](../recipes/baku/character_rig.js) as a reference and the [GLB importer](../pkg/draw/gltf_import.blood) as the boundary. Export a creator-owned rig with an asymmetrical pose and a prop socket. Compare units, basis, bind pose and socket world transform before and after one edit. Reopen the export without Blender. Preserve manual GLB import if the optional connection is unavailable.

### v0.4.28 · Ajian Motion import

Use the [pinned Ajian experiment](studio-authoring-research.md#evidence-and-limits) as the reference. Keep editable instructions and required cues. Convert the standalone motion into the supported clip path, validating units, bind orientation, sample time, joint mapping and root mode. Treat a warning that removes a required cue as a failed candidate. Reproduce the overlap and corrected case below. Never bundle the separately licensed character. A full source fork is outside this outcome.

### v0.4.29 · Blood gesture scheduling

Proceed only if repeated conflicts survive simpler authoring checks. Before [layer evaluation](../pkg/motion/anim_stack.blood), check requested arm and hand occupancy over half-open intervals. Report both conflicting instructions. Offer retiming without secretly changing sides. Use [masks](../pkg/motion/mask.blood) and existing IK. Keep the base layer responsible for root travel and gameplay markers.

Test a right point at 430–2070 ms, a right-arm brace starting at 1990 ms and an independent left-arm raise. Expect an 80 ms conflict. End the point at 1810 ms and expect success. Also test touching endpoints, reversed input order and an occupied weapon hand. Check that neither rejected edits nor upper-body layers change base foot markers.

### v0.4.30 · Synchronized action preview

Combine [sequencer edge semantics](../pkg/sequencer/timeline.blood), [audition replay](../pkg/studio/audition_replay.blood) and [audio reconciliation](../pkg/audio/reconcile_tests.blood). Bind sound, effect and camera response to one contact. Deduplicate by occurrence and binding. Repeated seeks must restore sampled state without emitting gameplay events or unrequested sound. Exercise pause, hold, repeated delivery and restart. Verify actual gameplay separately from preview.

### v0.4.31 · Audio Workbench

Start with [audio banks](../pkg/audio/bank_runtime.blood) and the [mixer](audio-mix.md). Audition a single bound cue, adjust its gain and undo. Validate the intended bus output against a reference capture, preserving other bindings and event timing. Verify a missing device keeps the project editable. Defer a general multitrack editor.

### v0.4.32 · Remote authoring job

Require a measured use case for moving compute off-device. Prove a single opt-in worker with synthetic clip output first. Show destination, allowed inputs and cost limit before dispatch. Separate the reproducible input digest from a unique attempt ID. Recheck both against the active request on receipt and on acceptance. Never put credentials in the recipe or use multiplayer transport.

Reproduce the [canceled-job race](studio-authoring-research.md#5-let-one-gpu-computer-help-other-developers) with a local retry, then two remote retries for identical inputs. Deliver results out of order and twice. Change the source after preview and disconnect during a request. Only the current, validated attempt may enter review or commit. Keep local import available throughout.

### v0.4.33 · Kimodo motion generation

Check the model, encoder, input rights and hardware against the [research notes](studio-authoring-research.md#5-let-one-gpu-computer-help-other-developers). Start on one supported GPU machine using file exchange. Remote execution depends on the worker gate. Generate a five-second approach, plant and pivot with a timed wrist target. Compare wrist error, foot drift, correction time and cost against a local clip on the same rig. Return the selected bytes to a machine without inference tools and package offline.

### v0.4.34 · Secondary motion authoring

Start with one scarf using [XPBD](../pkg/phys3/XPBD.md) and [existing tests](../pkg/phys3/xpbd_tests.blood). Tune the attachment and stiffness during a sharp reversal. Set frame, stretch and penetration budgets on target hardware before comparison. Record worst intersection, settling time, warmed allocations and replay stability. Compare a creator-owned bake if appropriate. Keep restricted NeDO assets outside commercial work. Defer hair and additional solvers until the scarf exposes a concrete gap.

### v0.4.35 · Hybrid animation handoff

Use [Anim2Doc](../pkg/anim2/doc.blood) and the sequencer. Move a 3D camera into a side view of an original dual-scythe fighter. Match the planted foot, facing, screen scale and weapon tips to a hand-authored sprite exposure. Perform a playable sprite exchange with independent hands, then return to the matching 3D pose. Keep the spatial solvers separate. Specify the authoritative action state at both boundaries. Test a hit and a miss, camera continuity, held drawings and exactly one intended contact across both transitions.

### v0.4.36 · AI creator verification

Run the [paired trial](studio-authoring-research.md#trial-protocol) from installed builds with fresh sessions and a no-generator control. Include the first failing step for each unsuccessful attempt. Publish matched replay evidence, anonymized judgments, elapsed time including corrections, package contents and a second-machine playback result. The basic trial must remain runnable without optional hardware. Report each optional integration separately. A successful build alone cannot establish creative quality or productivity.

## Measured

The [v0.3.9](releases/v0.3.9.md) integration is `ready_for_release` after two review rounds and the [local release gate](proofs/v039-verification.md#local-release-gate). The verification record covers the installed creator trial, the hybrid duel, desktop viewport checks and web physics exports.

The release candidates have separate commits and build records. The two macOS gates skipped by the push policy run in the release workflow.

| Candidate | Commit | Push CI | Release workflow | Desktop evidence |
| --- | --- | --- | --- | --- |
| [v0.3.7](releases/v0.3.7.md) | `45f9fab2` | [10 passed, 2 skipped](https://github.com/kevmok/myaku/actions/runs/53057248907) | [12 passed](https://github.com/kevmok/myaku/actions/runs/53057248628) | External game playback, motion, audio, review pins and semantic comparison |
| [v0.3.8](releases/v0.3.8.md) | `b9f16848` | [10 passed, 2 skipped](https://github.com/kevmok/myaku/actions/runs/53067990890) | [12 passed](https://github.com/kevmok/myaku/actions/runs/53067989545) | Cloth, creature rigs and a [Windows CUDA to Mac handoff](proofs/v038-thor-kimodo-cuda.json) |

The [v0.3.7](https://github.com/kevmok/myaku/releases/tag/v0.3.7) and [v0.3.8](https://github.com/kevmok/myaku/releases/tag/v0.3.8) releases keep their original downloads. Linux AppImage tests exposed a Studio launch failure that the version check missed. Both releases warn of the corresponding risk on Windows. The [v0.3.9 verification record](proofs/v039-verification.md#desktop-startup) covers the startup fix.

## Departures from this plan

- The roadmap groups the original sixteen steps into v0.3.6–v0.3.9 and adds Studio 17 and 18 in v0.3.7.
- Creature mesh extraction stays in `pkg/procgen`. The automatic rigging and skinning tools live in `pkg/studio` to keep authoring code out of the player package.
- The creator exercise covers one fixed-camera project with a hand-keyed control and a deterministic local curve generator. The separate Kimodo run used a three-joint exchange rig. The proposed 12-pair study with independent creators and projects remains open. No productivity claim follows from the automated runs.
