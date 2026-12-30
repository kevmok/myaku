# Studio authoring research and creator trial

[Engineering roadmap](roadmap.md) · [Implementation plan](studio-authoring-plan.md)

This note summarizes ten research assignments and a local Ajian experiment. It records the decisions and failure cases needed for a fresh checkout. The source clips, personal character files, generated media and model weights are outside the repository. Recreate the cases below with synthetic inputs or a creator-owned character. No upstream service is required for the core regression suite.

## Evidence and limits

The original test used [Ajian Motion at ce71dc3](https://github.com/Ajian-Motion/ajian-motion/tree/ce71dc312e864e397117e7a1bdfcd99e9a70f7da) on macOS arm64. A 4.5-second point and brace and a four-second run at 60 Hz went through BVH into Blender 5.3 via Baku 0.7.5. A separate, one-off converter took the Ajian JSON directly to a motion-only GLB. It relied on this source’s identity bind orientations. Revalidate arbitrary rigs, units and rest orientations independently.

Myaku Lab at `24f70b1` with Blood 0.0.25 reported passes for both clips on each of the three target skeletons below. The two-cycle reviews sampled 541 and 481 points respectively, including the shared endpoint. These are historical headless results. No saved target clip, skinned finger transfer, in-game approval, GPU worker or portable rebuild was established by those results.

## What the six passing checks missed

The six reports cover contacts, angular changes and reach. Inspecting the GLB skin joint lists and source channels revealed a separate limitation. The requested index gesture has a separate structural prerequisite.

| Skin | Joints | What the skeleton can express |
| --- | ---: | --- |
| Ajian motion-only source | 51 | Both hands and 30 finger joints. The reaction has channels for both index chains. This fixture has no skinned character mesh. |
| [Humanoid base](../assets/models/humanoid_base.glb) | 27 | Both hands and hand sockets. Useful for a wrist guard and attachments. No finger joints. |
| [Explorer](../assets/models/hero_explorer.glb) and [Walker](../assets/models/character_walker.glb) | 14 each | Both arm chains stop at the forearms. No independent skeletal wrist or finger rotation. |

For the positive visual test, use a developer-owned skinned character with weighted fingers. A keyed hand shape or sprite can meet a different artistic brief. A socket alone cannot demonstrate independent finger animation. Check the actual deformation at the pointing pose and in motion. The [humanoid map](../pkg/motion/humanoid.blood#L16) already names individual finger bones. Reuse it for a request-specific check, so a run still works without fingers.

Two failures need different remedies. If an overlapping instruction removed the source gesture, repair the timing. If the target lacks joints, adjust the rig or agree on a different representation. Regenerating the same instruction on a more powerful GPU fixes neither.

## What to reuse for persistence

[RetargetResult](../pkg/observe/retarget.blood#L114) contains a baked clip, ledger and report. The [Lab command](../apps/lab/commands_motion.blood#L84) returns review information. The [codec](../pkg/motion/acl_codec.blood#L715) already serializes compressed tracks and markers, with a [round-trip test](../pkg/motion/acl_codec_tests.blood#L24). Track indices depend on the target. Pair the candidate with a fingerprint of joint order, hierarchy and rest transforms before sampling. Check the decoded pose against the original bake within declared tolerances. A successful byte round trip alone cannot prove correct binding. [AuditionTake](../pkg/studio/audition_take.blood#L263) describes a VFX rehearsal. Keep it distinct from the saved skeletal clip. This proposed handoff has yet to be tested end to end.

## Ten decisions

### 1. Measure what ships

[Unreal modules](https://dev.epicgames.com/documentation/en-us/unreal-engine/unreal-engine-modules) separate editor code from runtime code. [Godot exports](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html) separate templates from project content. Myaku already checks the [shipping dependency graph](../tools/package_release.sh#L449) and forbidden symbols. Extend those checks to the generated game and its packed asset list. Test an unchanged 2D game as a negative control. Compare the same project with and without an optional tool installed.

### 2. Keep accepted work independent of regeneration

[OpenUSD](https://openusd.org/release/intro.html) demonstrates layered edits and the risk of changing the underlying geometry. [Build Systems à la Carte](https://www.microsoft.com/en-us/research/publication/build-systems-la-carte/) supplies a useful distinction between dependencies and the decision to rebuild.

Store the approved clip separately from the editable source and adjustments. Reuse [AssetReceipt](../pkg/author/asset_receipt.blood) with the existing custom generator for Ajian. Record tool version, input and output digests, settings and seed where applicable. Keep rights documentation alongside the source. A recipe cannot guarantee an identical GPU result. Bind edits to an explicit clip and joint mapping. Fail on missing or ambiguous targets. If an output digest is unchanged and all other pack inputs match, skip repacking. Defer a general cache and USD importer.

### 3. Borrow a small piece of Ajian

The initial recipe exposed a conflict. A right-hand point ended at 2.07 s and the next right-arm instruction began at 1.99 s. The point disappeared with a warning and the physics check passed. Ending it at 1.81 s restored it.

Treat a dropped required cue as a failed candidate. Show both intervals and the occupied joints. Offer retiming and preserve the requested side. Never switch a sword hand implicitly. Try the existing [animation layers](../pkg/motion/anim_stack.blood) first. [Heck, Kovar and Gleicher](https://graphics.cs.wisc.edu/Papers/2006/HKG06/Splicing.pdf) explain why simply replacing upper-body joints can break coordination. Inspect shoulder, spine, hip and gait timing together. If conflicts recur across tools, prototype only the interval check in Blood. Preserve attribution for adapted code and exclude the [separately licensed character](https://github.com/Ajian-Motion/ajian-motion/blob/main/NOTICE.md).

### 4. Make the file handoff complete

[Godot’s Blender workflow](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html) shows how direct source import can force every teammate to install Blender. Use Baku and Blender on the artist’s machine. Exchange exported assets. Compare the source and target in [Model Workbench](../pkg/studio/model.blood). Test different body proportions, rest orientation, scale, missing fingers and in-place versus travelling roots. [Gleicher’s work on retargeting](https://graphics.cs.wisc.edu/Papers/1998/Gle98/) motivates evaluating motion constraints across different proportions. The current [retarget report](../pkg/observe/retarget.blood) covers only part of that review.

### 5. Let one GPU computer help other developers

The [Kimodo SOMA-RP v1.2 card](https://huggingface.co/nvidia/Kimodo-SOMA-RP-v1.2) lists Linux and Windows. [NVIDIA’s setup](https://github.com/nv-tlabs/kimodo) allows CPU text encoding to reduce GPU memory. That still leaves GPU work. Check the exact model, encoder and asset terms. Try a five-second approach, plant and turn with one wrist target on a suitable machine. Return files manually to a Mac. Measure transfer, waiting, correction and total cost before adopting a farm like [OpenCue](https://github.com/AcademySoftwareFoundation/OpenCue).

If automated later, disclose the destination, allowed inputs and spending limit before sending. Give every attempt a new ID. Check it and the relevant input revision before preview and again before commit. A bounded statechart exposed a four-step race. Start a remote job, cancel it, start a local take at the same project revision, then deliver the canceled result. Comparing only the revision allowed that result into review. The guarded model explored 97 states and 211 transitions with one outstanding canceled job and a local retry. This is a design check, with no claim of runtime verification. Test a second remote retry, disconnect and duplicate delivery in the implementation.

### 6. Let the creator decide what stays fixed

[Tanagra](https://users.soe.ucsc.edu/~ejw/dissertations/Gillian-Smith-dissertation.pdf#page=109) let designers shape levels while a system filled in details. The [human-AI interaction guidelines](https://www.microsoft.com/en-us/research/publication/guidelines-for-human-ai-interaction/) emphasize correction and control. Apply that idea to the [editing session](../pkg/author/session.blood). Give the agent a permitted change and a protected set. Check the actual proposed diff before accepting it. For a dust edit, reject any altered clip or gameplay file. Use skills for routing and critique. Enforce protection in the accepting operation, independently of the prompt.

### 7. Share a preview clock and preserve gameplay authority

[Unity Timeline](https://docs.unity3d.com/Packages/com.unity.timeline@1.8/manual/tl-overview.html) separates authored sequences and scene bindings. [Functional Reactive Animation](https://conal.net/papers/icfp97/) distinguishes continuous behavior from discrete events. Myaku’s [sequencer](../pkg/sequencer/timeline.blood) already distinguishes playhead samples from crossed edges. At 60 gameplay ticks per second, its 24,000-unit grid gives 400 units per game tick.

Scrubbing samples the pose and effect state. An explicit audition can play sound in preview. During play, use an occurrence ID plus a binding ID so sound and dust each fire once. Exercise duplicate delivery, seek, skip, pause and replay. Preserve the [audio ledger](audio-mix.md) across resimulation. For an arcade cut share authored contact timing and facing, with separate 2D and 3D spatial systems.

### 8. Judge the game and the acting separately

[GameCraft-Bench](https://arxiv.org/abs/2606.17861) evaluates complete game behavior. [MotionPercept](https://arxiv.org/abs/2407.02272) studies human preferences for motion. Borrow the evaluation methods without assuming their results transfer. A passing replay can still look stiff. A convincing close-up can hide a broken contact in gameplay. Use the trial below.

### 9. Start cloth with the existing solver

[NeDO](https://zhoujingyu.com/nedo/) is a learned iterative solver. Its [maintainer](https://github.com/zhojyu/nedo/issues/3) advises research-only use of the released weights and example data. Keep those isolated. Try an owned scarf in [Myaku XPBD](../pkg/phys3/XPBD.md) during a turn. Compare with an independently authored offline bake. Judge clipping, motion after an unexpected turn, settling, frame cost and packed bytes. Only an observed defect warrants another constraint or an additional format.

### 10. Separate tool installation from project data

[UntrustIDE](https://www.ndss-symposium.org/ndss-paper/untrustide-exploiting-weaknesses-in-vs-code-extensions/) documents the risks of executable extensions. Preserve [local scene mods](local-plugins.md) as bounded edits without process, network or file APIs. Start with manual external installs. A future Studio connection should show location, version, permissions, owner and how to disconnect. Opening an unfamiliar project must never launch a program. Test update and removal against two projects with different tool versions. Keep the last accepted files usable in both.

## Visual review references

Use Pierrick Picaut’s [animation principles](https://www.youtube.com/watch?v=QqBxR1QuemQ), [staff movement](https://www.youtube.com/watch?v=VYwJHvHt8OY&t=433s) and [impact drawing](https://www.youtube.com/watch?v=15DjGNJFpRQ&t=295s) to judge spacing and follow-through. In the [opening four seconds of the staff example](https://www.youtube.com/watch?v=JGASKaCDf-Y&t=0s), the approaching weapon briefly covers the character and ground. The following original test uses that opportunity for a switch to sprites. The published example alone does not establish a change of engine or spatial solver.

- **Stiffness.** Hold the contact time fixed. Compare uniform tip spacing with a slower preparation and a rapid final approach. Check that the planted foot holds, the pelvis leads the chest and the weapon settles after the arm.
- **Hands.** In one 24 fps test, load the second scythe while the first rises on frames 31–34. Catch the first on the shield at frame 35. Hold the drawing for two frames while the second wrist remains loaded, then start the second elbow as the first hand recoils. Compare each tip arc and grip separately. The timing is an example for review. The simulation determines whether a hit occurs.
- **Perspective.** Capture the last clear 3D pose and first sprite pose from the gameplay camera. Overlay the soles, shoulders, blade tips and target. Check both directions at normal speed with effects disabled. A true sprite performance needs its own silhouettes and exposures.
- **Effects.** The [portal breakdown](https://x.com/gsimone/status/2138254444072497260) shows successive layers from roughly 15 to 27 seconds. Borrow the review method by holding the camera and input tape fixed while isolating pose, shadow, trail and flash. A composite can hide an incorrect impact. This reference supplies no Myaku performance budget.

## Related tools outside the numbered queue

- [ActionMeshV2](https://actionmeshv2.rsabathier.com/) estimates surface deformation. Its output needs separate evaluation for anatomical controls. [CoWTracker2](https://facebookresearch.github.io/cowtracker2/) can help analyze point tracks. A 2D track alone does not establish world-space contact. Keep these experiments isolated until the [ActionMeshV2 terms](https://github.com/facebookresearch/ActionMeshV2/blob/main/LICENSE.txt) and [CoWTracker2 terms](https://github.com/facebookresearch/cowtracker2/blob/main/LICENSE) are cleared for the intended use.
- [Audio2Face](https://huggingface.co/collections/nvidia/audio2face-3d) is a possible source of facial animation for authorized dialogue. Recheck the exact model, mapping, license and target morph support if a game needs it. Cue mixing can ship independently.
- A full Ajian fork, learned cloth runtime, model marketplace and always-on service each need a separate justification. A fast demo on one workstation is insufficient evidence.

## Trial protocol

Run a small paired pilot on two independent projects. Use three briefs per project and two fresh agent sessions per brief per condition with matched starting inputs. That gives 12 pairs. Freeze the model, project snapshot, source assets, time limit and accessible tools. Randomize which condition runs first. Compare the current workflow with the proposed guided workflow. Count setup and manual cleanup.

1. **Preserve intent.** Stage the overlapping point and brace, then correct it. Require an explicit diagnosis, the requested finger and side, independent opposite arm and a readable silhouette.
2. **Integrate.** Dodge with the sword up, then adjust only gravel. Replay a successful dodge and a late input. Check protected tick windows, contact, event counts and the changed files.
3. **Recover.** Reimport with a missing mapping, reject a stale result, undo an accepted change and move the project to a clean offline account. Verify the last good take still plays and rebuilds without generation.

Record structural evidence from mappings and dependencies, observed evidence from replay and video, and causal evidence only from controlled changes. Have two reviewers compare anonymized clips at game speed and frame by frame. Record intent, weight, stiffness, spacing, hand contacts and camera readability separately. Log ties, disagreements and timeouts. Treat timeout as failure and charge the full time cap.

**Proposed decision rule.** Require zero lost protected edits, duplicate gameplay effects, stale accepts or tool dependencies in the shipped game. Require at least as many completed briefs, at least as many blind wins as losses for each quality criterion, and at least 20% lower median time to acceptance across the paired pilot. Treat this as a screening threshold, never statistical proof. If the benefit comes entirely from better instructions, keep the skills and drop the proposed engine work.

**Check size independently.** Build the same untouched project before and after, with the same target and pinned tools. Compare package entries, dependency lists, unsigned binary sizes, startup and peak memory. Require zero external provider payload in the player or default download. Investigate any unexplained growth against repeated baseline runs. For a game that adopts a take, account separately for its approved asset bytes. Reject cached alternatives, models, credentials, machine paths and prompts in shipping content.
