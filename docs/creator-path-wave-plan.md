Baseline: main (e04f66d, v0.3.3)

# Myaku (脈) — Creator path and three-desktop launch · Commit-pinned wave plan

**Status** — `ready_for_release` through Wave 3 · `v0.3.10` on integration branch `creator-path-waves` (`v0.3.4` verified at `63cdf70e43c6c629d391beafb7984652cde15ef3`; `v0.3.5` verified at `b56ae0c18fff8062935ba8102108eb1292a10f0a`; `v0.3.6` verified at `d51bedab111b48975db97f6f10c6311c7f70d1d9`; `v0.3.7` verified at `f566c5df23b65f1460609747e15b31e9667e4e8b`; `v0.3.8` verified at `9240b7b7fee509ffdf7d2b243e6fdaa26db98ff0`; `v0.3.9` verified at `fedf7e68c5b7cc96bf73b527b3d22046d91daef8`; `v0.3.10` verified at `8f3ed75cbaceb6603280305c2f9fba18836ef81e`; `main` untouched, unpushed, untagged). Track 0 probes `EXP-1`, `EXP-2` (MSL/SPIR-V/Metal), and `EXP-5` (Universal/Rosetta) complete; `EXP-3`/`EXP-4` and physical Intel/signing checks pending remote hardware/credentials. Wave 3 COMPLETE; proceeding to Wave 4 · `v0.3.11` (`Before 11a` gate, `11a`–`11c`, `J11`).
**Code** — `e04f66d81118b9150bbdbff5b3ff50ebe56865df`. **Approved input** — working copy of `docs/roadmap.md`, Git blob `f30b4c8fd2cfc039f65fea6c512c349b99416317`, separate from that commit. Leave the unrelated untracked `docs/cinematic-gaps.md` alone.  
**Toolchain** — Blood `0.0.25` (observed locally, store `e480e909`) → `0.0.26` in Wave 0. Use `AGENTS.md`, `docs/architecture.md` and the approved roadmap in that order for invariants and release scope.

**First stop** — Cut `v0.3.4` alone. Launch five disposable probes alongside it. **First creator proof** — by `v0.3.17`, a creator can change gameplay, aim with a mouse, see their own frames and hear their own cue from a relocated game. The same input must explain every tick across three hosts. **Launch** — promote only the signed, attested bytes that completed the soak.

---

## 1. Baseline & anti-duplication inventory

Use the left column as the source of truth for the move. File names and symbols below are from the baseline. A move transfers implementation and tests to one owner. Do not maintain a second codec, scheduler, resolver, voice pool or simulation.

| Reuse at `e04f66d` | Required use |
|---|---|
| `pkg/core/manifest.blood` — `core.ENGINE_VERSION`, `GameManifest.parse`, `has_entry_module`, `resolved_entry_module`, `resolved_assets_manifest`, `is_project_relative_path` | Engine version and project identity. `game.json` owns the entry, dimension and scene. `assets.manifest.json` owns the content graph. `workspace.blood` owns the compiler pin. `myaku.lock` already locks plugins. Keep game, plugin API, checkpoint, shader, input, wire and package versions independent. `pkg/phys3/lib.blood` and `phys3_tests.blood` use package version `0.1.0`. |
| `pkg/core/{clock,input,action_map,ids,hash}.blood` — `TickClock.advance_live`, `core.InputFrame.latch_actions`, `for_tick`, `action_pressed`, `action_released`, `ActionMap.parse`, `EventOccurrenceId`, `fnv1a_f32`, `fnv1a_f64` | One tick conversion and one authoritative clock. Keep canonical floats, seat identity and full occurrence order. `pkg/platform/{input,window}.blood` already provide `poll_input`, `poll_input_seats`, `window_metrics`, **`platform.WindowMetrics.has_drawable`**, `to_pixels` and `or_requested`. Check real drawable dimensions before any fallback or acquisition. |
| `pkg/author/project_contract.blood` — `ProjectGame`, `ProjectInput.from_input_frame`, `ProjectInputRun`, `ProjectScenarioSpec`, `ProjectEvents.emit`, `ProjectCheckpoint`, `checked_step`, `verify_project_scenario`, `ProjectRunReport`, `PresentSnapshot2D/3D` | Extract the pure contract and guard. Keep a v1 adapter for the existing wire and presentation. Reuse `pkg/author/reload.blood`’s `ReloadCheckpoint` and `validate_candidate` on the tooling side. `apps/lab/kit_starter.blood`’s `StarterGame` and `apps/player/project_host.blood`’s `KitProjectAdapter` both hash serialized save state. |
| `pkg/codemode/{project_catalog,catalog,runner,tx}.blood`, `pkg/myaku_mcp/{project_ops,engine_ops,artifacts,server,live_bridge}.blood` | Extend `push_project_ops`, `op_will_write`, `execute_tx`, `project_op_dispatch`, `require_project_exec`, `stage_project`, `ensure_project_binary`, `undo_project_commit`, `take_checkpoint` / `restore_checkpoint`, `canonicalize_within_root`, `refuse_links`, `write_anchored`, `artifact_link` and `LiveMcpBridge.drain_tick_boundary`. The actual catalog has `project.apply` and `project.run` (including `list`). The prose shorthand `project.inspect` has no built-in handler here. Keep `gameplay.verify` routed through the same compiled path. |
| `pkg/author/{scene,scene3d,prefab,prefab_variant,outdoor3d,apply3d,content_pack,vfx_recipe,vfx_mesh}.blood` | Extract `Scene2D.parse`, `TriggerRuntime2D`, `Scene3D.decode` / `finish_load`, `PrefabLibrary`, `plan_spawn_order`, `ContentPackManifest`, `VfxLibrary.decode` / `resolve`, `vfx_glb_mesh` and necessary runtime types/errors. Preserve `surface.Registry`. Keep `ProjectAssetManifest` validation, discovery and `pkg/author/asset_receipt.blood`’s `AssetReceipt.verify_output_bytes` in tools. |
| `pkg/assets/{mpak,cache}.blood`, `apps/player/{assets,project_host}.blood`, `apps/lab/commands_s5.blood` | Reuse `MpakBuilder.add_asset_by_path`, `MpakArchive.open` / `read_verified` / `verify_all`, `pak_from_bytes`, `strict_pak_read_bytes`, `open_project_pak` and `pack_assets`. IDs already reject duplicates. `DEFAULT_CACHE_MAX_BYTES` is 64 MiB of cache. Avoid treating it as an archive limit. Measure copies and peak RSS, use bounded verified reads. |
| `pkg/draw/{shaders,gpu_service,pipelines,readback,pbr_assets,pbr_renderer3d,renderer2d}.blood`, `pkg/platform/gpu.blood` | Extend `ShaderEntry.format`, `ShaderManifest`, `ShaderFormat`, `CookedShaderSet`, `SdlGpu.capabilities`, `Slice0Renderer.run_uniform_pattern_test`, `UploadMark`, `mark_uploads`, `release_to`, `Renderer2D.capture_frame_rgba` and `PbrRenderer3D.capture_frame_with`. `before_hud` is an existing callback parameter, invoked before the optional style blit and native HUD. Keep Studio strokes on their intended grid. |
| `pkg/draw/{gltf_scene,gltf_import,skinned3d,batch2d,sprite_lit2d}.blood`, `pkg/motion/{clip,skeleton}.blood`, `pkg/anim2/doc.blood` | Build on `import_glb_scene`, `ImportedGltfScene`, `topological_joint_order`, `MorphWeights`, `sample_morph_weights`, `Batch2D`, `SpriteLit2DRenderer`, `Anim2Doc.parse` / `compile_flip_sheet` and `FlipSheet2D.from_aseprite`. Keep existing rig, skin, atlas and visibility paths. |
| `pkg/gameui/{state,types,doc_loader}.blood`, `pkg/audio/{bank_runtime,mixer,reconcile,sink}.blood`, `pkg/platform/audio.blood` | Use `UiState.draw`, `UiDrawCmd`, `UiDocSpec.from_json`, `build_ui_doc_tree`, `AudioBankRuntime.from_json_with_wavs`, `trigger_cue_slot`, `AudioEngine.trigger_clip_delayed`, `OccurrenceLedger`, `mix_block` and `AudioSink`. Keep presentation signals one-way. |
| `pkg/platform/durable/sync.blood`, `pkg/save/{atomic_io,envelope,migrate}.blood`, `pkg/lab/{checkpoint_ring,qa_tape,qa_replay}.blood`, `pkg/net/wire.blood` | Preserve `Barrier`, `sync_directory`, `write_atomic`, `load`, `restore` and checked backup recovery. Reuse lab replay for diagnosis and `SeatInputWire` / `WireWriter.write_input` as the existing network baseline. Save, presentation, diagnostic and network schemas remain separate. |

### Remove or replace at the named cut

| Cut | Concrete debt and replacement |
|---|---|
| .4 | Remove all **9** `std.bytes.Writer` references in `pkg/assets/mpak.blood:156,234,272` (`push_bytes32`, TOC, output), `pkg/destruct/archive.blood:26,31,38,70` (`put_boundary`, `put_position3`, `pack_shards`, `pack_bonds`) and `pkg/net/wire.blood:150,207` (`WireWriter.bytes`, `encode`). Use `std.bytes.Bytes` / `Vec<u8>` with the existing byte order, widths, offsets and padding. Preserve readers and compare frozen bytes. |
| .4 | Replace `tools/package_dist.sh`’s version default, global `sed` substitution (295), `blood run game`, end-anchored `hash=` parsing (325–329) and both `93` checks (487/489). Fix `tools/package_release.sh`’s generated workspace pin (545) and player version assertion (677). Derive exact release fields in `install.sh`, `apps/lab/welcome.blood`, workflows, starter generation and version tests. Drop implicit PATH overrides that select the wrong compiler. Preserve historical fixtures. |
| .5–.6 | Remove the inner false default in `push_project_ops` and `project_apply`, unconditional write classification for staged verification in `op_will_write`, late-only backups and the unconditional workspace-root assumption. Replace double-parent `project_root` in `apps/lab/commands_3d.blood` and `pkg/myaku_mcp/level_ops.blood`, fallback in `active_compiled_project` / `run_play`, and the `studio_startup` starter redirect, `starter_model` copy and implicit workspace token creation in `apps/lab/examples.blood`. |
| .7–.9 | Move `project_cli_options`, `project_command` and `run_project_cli` out of the pure boundary. Replace seed-after-construction, mandatory snapshot/menu semantics for v2 and the weaker `step_project_host_tick` checks. Split `author.Error`, `EntityPatch3D`, `VfxLibrary.save_import`, repair, edits and scaffold from runtime reads. Remove direct **and transitive** production edges to `author` in `apps/player/package.blood` and `pkg/{kits,procgen}/package.blood`, including generated `KIT_PACKAGE`. |
| .10–.11 | Replace `PbrRenderer3D.upload_model`’s unsafe `errdefer r.release_to(mark)` in `pkg/draw/pbr_assets.blood:490`. Its documented precondition at 394–396 requires completed GPU use. Remove `-L/opt/homebrew/lib` as the link authority in `pkg/platform/package.blood` and stale `3.2.10`/floating SDL selection in both workflows. Stop discarding `strict_pak_controls`. Make `draw_project_snapshot_2d/3d`, `emit_project_audio` and `AudioEngine.start`’s automatic `trigger_startup` opt-in legacy behavior. |
| .12–.14 | Replace the toy2d-derived SDK in `tools/package_dist.sh:171–179` and the fixed 23-entry `KIT_SDK` / `copy_kit_sdk` as the installation source. Retain old vendored reads. Replace `apps/lab/play.blood`’s `compute_play_build_hash` and `compute_play_interactive_build_hash` (including the `engine/pkg` scan), `find_myaku_checkout_root`, `run_interactive_project`’s Bash packager call, `play_clean_env` and `clean_project_env` shell probes, unlocked fallback and duplicate `pkg/myaku_mcp/project_ops.blood` `compute_project_build_hash`. Hydrate verified SDK inputs explicitly after `stage_workspace` skips dot directories. Keep link refusal. Move native work out of `session.state.with_mutex` in project hosts and off live drain. `DEFAULT_LIVE_TIMEOUT_MS` alone covers queueing. |
| .15–.17 | Stop reconstructing creator frames in `apps/lab/play.blood` via `capture_standalone_2d/3d` or `KitCaptureMirror`. Replace positional/`.metal`-only `validate_entries`, six-stage-only `validate_shipping_manifest` / `load_cooked_shaders` / `load_shaders_for`, `shaders_3d` and PBR embedded fallback on strict paths. Remove hard-coded `.Msl` in `create_stage`, `viewport_shader` and `init_vfx_overdraw_handles`. Retire `package_custom_project`’s regex graph, checkout lock substitution, `sed` main rewrite and fixed factory in `tools/package_release.sh:449–578`. Keep automated verification. |
| .19–.35 | Replace blanket format advertisement in `SdlGpu.create_device`, POSIX-only `supported` / `Posix` and generic `publish` rename + `sync_parent` as the Windows commit protocol. Replace the split `push_ui` text tail in `apps/player/sandbox2d_view.blood`, render-dependent `AudioEngine.pump` for worker mode, and tag-triggered rebuilding in `.github/workflows/release.yml` for launch. |

## 2. Hard non-goals & isolation boundaries

1. One pure `step(mut world, inputs_for_tick) → events`. No I/O, native handles, wall clocks, device polling, audio, particles or mutable presenter feedback in simulation. Named schedules, typed `@derive(std.SoA)` pools, explicit effects and enums. Keep 2D and 3D physics and spatial data separate. Strict FP, zero warmed heap allocations on hot kernels, 16-byte `std140` push lanes, `abi.Hlsl` only for storage.
2. First-party engine, tooling, CLI and hosts in Blood. Shell/CI commands orchestrate offline checks. No product shell, alternate runtime, hand-written C shim or second renderer. Zero SDL3 bindings, imports or calls outside `pkg/platform/`. Build metadata may select and package the native library. No Bloodshot/Baku runtime dependency. Preserve MIT notices and tests for adapted code.
3. Zero authoring, lab, inspector, tracing, capture service, Studio, plugins, MCP, Code Mode, Lua, server, offline compiler/cooker, fixtures or showcase media in **both** player closures. No new leaks before .9 closes the known graph. Test actual shipped bytes, dependency graph and contents. An SDK may have a separate tool sidecar. Never link it into a game. Keep `apps/web` and `apps/web3d` isolated.
4. Freeze all seven v1 kits, scenario/save/checkpoint encodings, occurrence order and `v0.3.3` hashes. No rebaselining around a mismatch. Zero new showcase worlds, kits, official packs, marketplace or extra MCP operations beyond required Option B parity through launch. Keep the three public tools. No live process transfer, mandatory PBR, shader watcher, full Studio project execution, speculative physics overhaul, streaming or localization expansion here.

## 3. Settled decisions (2026-12-29)

- One outcome per contiguous tag, `v0.3.4–v0.3.35 → v0.4.0 → v0.4.1+`. Overlap implementation only. If an optional outcome slips, move it after launch, renumber remaining ready outcomes consecutively and publish the revised map before cutting. Do not combine unrelated deliverables or skip a number.
- Option B gives the creator the presenter, bindings, UI, styles, offline shaders and sound. The engine supplies deterministic ticks, checked events, hosts and verification. Built-in kit presentation remains available. Flat `Batch2D` stays default, lit sprites stay supported. Keep ten existing style choices optional.
- Compiler-free prebuilt installation by default. Creator builds require explicit opt-in or a detected, verified matching toolchain. No silent downloads from piped installs, MCP, play or packaging. A project lock outranks installed latest. Use the verified materialized SDK unless EXP-1 proves the Git route end to end.
- Native macOS Universal, Windows x64 and Linux x64 / Steam Deck are launch targets. If Blood `0.0.26` still lacks supported `/MT`, use the built-in Windows 10/11 UCRT, **zero** MSVC redistributable DLLs. Native hardware and loader proof remain mandatory. A missing runner or credential is pending evidence.
- Unpublished dispatch, final metadata, one SHA, ≥72 hours on the exact candidate bytes. Web follows launch, then multiplayer. No human choice blocks planning. Machine-dependent decisions below have explicit pass and pivot rules.

---

## 4. Track 0 — five disposable feasibility probes

**Dispatch after approval only.** In T3 use one isolated worktree per prototype, each at the full baseline SHA. Verify the rev before editing. Keep all evidence in a separate per-run directory, outside the checkout, and pass artifacts by digest. No shared writable packages, stores, generated files, signing state or output directories. No prototype branch merges into the release branch. The five worktrees and Wave 0 may start together. Each probe has a distinct private path prefix below. Any ports of engine code live in a throwaway **copy** rooted at its own `+probe/N/tree/`, never in a sibling’s source. A `+` denotes planned new paths throughout.

| Track | Model | Primary Owned Paths (relative to its own worktree) | Hand-off |
|---|---|---|---|
| EXP-1 | `codex:gpt-6.3-astra @high` | `+probe/1/` | Compiler report → .4. Git/offline graph decision → .12–.14, .17. |
| EXP-2 | `antigravity:gemini-helium @xhigh` | `+probe/2/` | Reflections and readback harness → .16, .19, .20, .22–.23, .25. |
| EXP-3 | `codex:gpt-6.3-astra @high` | `+probe/3/` | PE imports, replay, WARP and crash matrix → .18, .20–.21, .32. |
| EXP-4 | `codex:gpt-6.3-astra @high` | `+probe/4/` | ELF, native replay, Vulkan and sniper logs → .18–.19, .30–.31. |
| EXP-5 | `codex:gpt-6.3-astra @high` | `+probe/5/` | Intel player vs compiler host, signing capability → .18, .33–.35. |

### Common setup and evidence

Use Bash with `set -euo pipefail` except the Windows block (PowerShell 7). Start in the worktree root with `N` set to 1, 2, 3, 4 or 5. On Windows use Git Bash for this initial export only. A CI job may unpack the same archived source. No release command depends on Git Bash.

```bash
set -euo pipefail
B=e04f66d81118b9150bbdbff5b3ff50ebe56865df
test "$(git rev-parse HEAD)" = "$B"
: "${N:?set the assigned probe number}"
P="$PWD/probe/$N"
mkdir -p "$P/tree"
git archive "$B" | tar -xf - -C "$P/tree"
E=$(mktemp -d "${TMPDIR:-/tmp}/myaku-exp-$N.XXXXXX")
export P E BLOOD_PKG_CACHE="$E/pkg-cache" BLOOD_DB="$E/db"
cd "$P/tree"
git init -q
git add -f .
git -c user.name=Probe -c user.email=probe@example.invalid commit -qm "Archived baseline $B"
```

Use a private host image with the official compiler archive and matching `std-store` checked against [Blood 0.0.26 release checksums and migration notes](https://github.com/anomalyco/blood/releases/tag/v0.0.26). Record compiler/store, SDK, linker, OS build, CPU/GPU/driver, FP mode, tool hashes, source and overlay SHA, seed, pack/tape hashes and exact command. Check the resolved executable inside child processes too. Do not change the default global toolchain. Preserve logs and return codes, per-tick traces, PNGs, sample counts and timing distributions. Publish the **live evidence to Kevin before authorizing the corresponding production design**. A skip, missing dependency, software-only driver, empty test selection or absent credential stays pending for that claim.

**Data flow.** EXP-1 owns the diagnostic migration rehearsal. Wave 0 owns the shipping change. Transfer the reviewed migration once as a patch with its SHA-256, reapply against the baseline in each private tree (e.g. `git apply --check "$MIGRATION" && git apply "$MIGRATION"`), then `blood pkg fetch`. Record differences. EXP-2 can cook immediately. EXP-3/4 can inspect toolchains, link and run pure tests before shader artifacts arrive. EXP-5 can inspect slices and credentials immediately. They import EXP-2’s immutable backend manifests, blobs and draw fixture when ready. A failed Git experiment or a missing non-Mac GPU does not hold the Mac compiler cut. Register and fetch the disposable runner **after** applying the migration patch. Check its lock changes in the private copy. Use `blood pkg lock && blood pkg fetch` on adding members.

**Fixture convention.** Commands using `probe_runner`, `probe_git_tests.blood`, `probe_slots_tests.blood` and `probe_draw_tests.blood` refer to **new disposable Blood fixtures** each probe must first implement under its private tree. Register `probe_runner/package.blood` as an executable workspace member. Provide three deterministic modes with nonzero exit on mismatch, no silent skips and machine-readable output. `replay` emits one fixed-length hash/occurrence row per tick and restored suffix, `draw` loads only the named cooked directory and saves real pixels and adapter identity, `slots` launches and kills child writers at each boundary, reopens and verifies envelopes. Compile only the necessary dependencies per mode so link failures cannot conceal pure replay. Do not add probe flags to production. For every EXP, **Fast** means script syntax, targeted dev checks/tests and minimal single-fixture iterations. **Final** means the full inventories, release builds, clean staged/offline trials, hardware runs and trust checks listed below, once per chosen configuration. Preserve the nonzero result from each failing command. A pivot starts a separate evidence record.

### EXP-1 · compiler, kits and Git subpaths

Fast inner-loop commands in a disposable checkout with the verified 0.0.26 binary first on PATH. Use `BLOOD_TOOLCHAIN=0.0.26` for the installed version manager or `local` for the unpacked binary. Limit dirty rewrites to the archived copy. Review the preview first.

```bash
export BLOOD_TOOLCHAIN=0.0.26
blood --version | grep -F 'blood 0.0.26'
blood pkg update
blood rewrite --to 0.0.26 --from 0.0.25 --allow-dirty > "$E/migration.diff"
# Inspect the preview, apply it, fix the nine writers and any real diagnostics.
blood rewrite --to 0.0.26 --from 0.0.25 --allow-dirty --apply
grep -F 'toolchain: "0.0.26"' workspace.blood
blood pkg fetch
blood check --frozen
blood lint --frozen
blood test --frozen --dev --engine native pkg/assets pkg/net pkg/destruct
blood build --frozen --dev apps/lab -o "$E/myaku"
for k in toy2d arcade2d topdown2d platformer2d sandbox3d cozy3d character3d; do
  "$E/myaku" new "$k" --template "$k" --engine-path "$PWD" --out "$E/$k"
  (cd "$E/$k" && blood pkg fetch && blood check --frozen &&
   blood build --frozen . -o "$E/$k.exe" && "$E/$k.exe" --scenario play --json) > "$E/$k.log"
done
```

Before building `apps/lab` above, update `starter_workspace_blood`, the scaffolded lock and toolchain fixtures. Regenerate `starters/playable.lock` by running `blood pkg update` on a scratch generated root with the intended members and checking a subsequent frozen build. Inspect changed `{ CONST }` patterns, undeclared dependencies, caps, code generation, changed hash APIs and byte output. Save timings for cold workspace and seven kits, lock diff and exact failed diagnostics.

For Git, use an immutable migration commit in a runner-local mirror, **no prerequisite release tag**. In a fresh external root `$E/git-game` use the generated toy game with the engine deps expressed as `.Git { url: "<mirror>", rev: "<full revision>", path: "pkg/core" }` and equivalent pinned siblings. Include a diamond via `kits → core` and a live `platform` call with declared `allow_ffi: true` and required caps. Add one local module. Keep the project's own workspace and lock. Use the exact same local mirror URL and revision for all entries. Seed the runner's private cache explicitly. Make the actual MCP smoke run via `MyakuProjectEngineHost` with trusted execution and no publication. Include the same graph through the shipping generator, recording its current limitations.

```bash
(cd "$E/git-game" && blood pkg lock && blood pkg fetch && blood pkg why core &&
 blood pkg why platform && blood build --frozen --release . -o "$E/git-live")
# Disable network on the worker and remove access to the source mirror before this step.
(cd "$E/git-game" && blood pkg fetch --offline && blood check --frozen &&
 blood build --frozen --release . -o "$E/git-offline")
blood test --frozen --engine native pkg/myaku_mcp/probe_git_tests.blood
bash tools/package_release.sh --project "$E/git-game" --out "$E/git-out" --verify
```

**Final** [Structural] zero stale compiler refs in active locks, exactly one revision per dependency, no undeclared effect or widened grant. [Observed] 7/7 frozen kits plus Wave 0’s release matrix, real FFI, MCP strict stage, relocation and offline rebuild. [Causal] split a sibling revision, drop an FFI grant, corrupt one cached dependency and edit a transitive file independently. Reject the first three, rebuild the last. Migration failure blocks .4. Any Git-only failure selects a digest-verified materialized closure for .12. Repeat that proof on the post-.9 graph before adopting Git. No regex rewrite as proof of Git support.

### EXP-2 · three shader targets

Fast inner-loop commands. Start with `quad`, `skinned_pbr3d.vert` + `pbr3d.frag`, `debug_draw` and the uniform pattern. Then run all stages. Use pinned glslang, SPIRV-Tools, SPIRV-Cross and DXC with its validator. Run the MSL cook on a Mac and the DXC block on a supported host if separate. Transfer the inventory unchanged.

```bash
mkdir -p "$E"/{msl,spirv,dxil}
jq -ser '([.[0].shaders,.[1].shaders] | map(length)) == [94,4] and
  ([.[].shaders[] | select((.num_storage_buffers // 0)>0)] | length)==25' \
  shaders/cooked/{manifest,studio}.json
jq -sr '.[].shaders[] | [.source,.entrypoint,.stage] | @tsv' \
  shaders/cooked/{manifest,studio}.json > "$E/stages.tsv"
test "$(cut -f1 "$E/stages.tsv" | sort -u | wc -l)" -eq 98
bash tools/cook_shaders.sh --spirv-cross
cp shaders/cooked/*.metal shaders/cooked/{manifest,studio}.json "$E/msl/"
while IFS=$'\t' read -r src entry stage; do
  stem=$(basename "$src" .hlsl)
  spv="$E/spirv/$stem.spv"
  glslang -D -V --auto-sampled-textures -e "$entry" -Ishaders/src -o "$spv" "$src"
  spirv-val --target-env vulkan1.0 "$spv"
  spirv-cross "$spv" --reflect > "$spv.json"
  case "$stage" in vertex) profile=vs_6_0 ;; fragment) profile=ps_6_0 ;; *) exit 2 ;; esac
  dx="$E/dxil/$stem.dxil"
  dxc -T "$profile" -E "$entry" -I shaders/src -Fo "$dx" -Fc "$dx.asm" "$src"
  dxc -dumpbin "$dx" > "$dx.dump"
  test -s "$spv.json" && test -s "$dx.dump"
done < "$E/stages.tsv"
MTL_DEBUG_LAYER=1 blood test --frozen --engine native pkg/platform/probe_draw_tests.blood
```

Generate a target index per set from actual reflection. Per [SDL GPU binding rules](https://wiki.libsdl.org/SDL3/SDL_CreateGPUShader), validate continuous bindings from zero, vertex resources/uniforms in sets or spaces 0/1, fragment 2/3, paired textures/samplers, storage strides, entry point, offsets, lengths and digest. Use combined samplers for Vulkan. Keep `--shift-ssbo-binding` confined to MSL translation. DXIL must validate with DXC validation enabled. Verify preprocessor includes and used slots, including PBR’s 10 samplers and 3 uniform buffers. Fail if any optimized-away resource breaks the defined interface.

**Final** [Structural] 98/98 logical stages per backend, 294 records, 24+1 storage vertex stages per backend, zero mismatches. [Observed] execute `blood build --frozen --release probe_runner -o "$E/probe"` then `MTL_DEBUG_LAYER=1 "$E/probe" draw "$E/msl"` and the EXP-3/4 native commands. Demand exact uniform/ID/flat sentinel regions, textured foreground, skinned displacement, PBR light response and Studio overlay. [Causal] change one uniform lane and one bone independently, require predicted pixel movement. Deliberately shifted storage must fail reflection before submission. If glslang’s combined sampling or DXC fails, isolate the first stage, test an offline compiler variant against the same bindings, retain Metal and hold only the failing backend. No approval from compilation alone.

### EXP-3 · Windows x64, WARP, CRT and saves

Use a clean Windows 10/11 x64 runner with matching Blood and standard store, MSVC SDK environment, LLVM tools, Graphics Tools and SHA-verified SDL 3.4.22 development tree (`SDL3_DIR` contains `lib\x64`). In the throwaway tree add `windows: Link` to `pkg/platform/package.blood` using the import library. Isolate the POSIX declarations from the Windows build. Add the experimental native replacement underneath `platform.durable`. Use an isolated WARP-only VM or a **per-executable** Graphics Tools override for `probe.exe`. Log the DXGI adapter name and software flag. Selecting D3D12 alone cannot prove WARP.

```powershell
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$E = Join-Path $env:TEMP ("myaku-exp3-" + [guid]::NewGuid())
New-Item -ItemType Directory $E | Out-Null
$env:BLOOD_DB = Join-Path $E 'db'
$env:BLOOD_PKG_CACHE = Join-Path $E 'pkg-cache'
$lib = Join-Path $env:SDL3_DIR 'lib\x64'
$env:LIB = "$lib;$env:LIB"
$env:PATH = "$lib;$env:PATH"
blood --version
blood pkg fetch
blood check --frozen pkg/platform pkg/platform/durable pkg/save
blood test --frozen --dev --engine native pkg/phys2 pkg/phys3
blood test --frozen --dev --engine native pkg/save/probe_slots_tests.blood
blood build --frozen --release probe_runner -o "$E\probe.exe"
Copy-Item "$lib\SDL3.dll" "$E\SDL3.dll"
Get-ChildItem $E -File | Where-Object Extension -in '.exe','.dll' | ForEach-Object {
  llvm-readobj --file-headers --coff-imports $_.FullName
  Get-FileHash $_.FullName
}
& "$E\probe.exe" replay
& "$E\probe.exe" slots "$E"
& "$E\probe.exe" draw $env:DXIL_DIR
```

Set `DXIL_DIR` to the verified EXP-2 set. Record compiler link line and supported CRT options, actual loaded DLL paths, `platform.backend_version()`, WARP vs hardware, debug-layer messages and first differing replay tick. Test same-volume temporary files, `FlushFileBuffers`, verified backup and write-through replacement using [MoveFileExW](https://learn.microsoft.com/en-us/windows/win32/api/winbase/nf-winbase-movefileexw) with replace-existing and write-through flags. Check first create, sharing denial, Unicode paths, file-handle closure and interrupted restore. Never claim power-loss guarantees solely from killing a process.

**Final** [Structural] all EXEs and DLLs x64, no undeclared imports or redistributables. [Observed] clean VM startup, pinned SDL beside executable, WARP draw/readback, pure D2 sample. [Causal] interrupt all 12 existing disk boundaries with and without corruption, verify 24/24 recover the last verified old or complete new generation and preserve a good backup. Any CRT violation holds Windows distribution, any unproven replacement keeps durable slots unsupported. Unavailable WARP or hardware stays open independently. No global machine setting changes.

### EXP-4 · Linux x64, Vulkan and Steam Runtime

Use the verified pinned SDL prefix in `SDL3_PREFIX`. Add `linux: Link` only to the throwaway platform package. Set `SPIRV_DIR` to EXP-2’s set. Use a graphical session with Vulkan validation layers. Build the depot variant inside the tested [Steam Runtime](https://github.com/ValveSoftware/steam-runtime) sniper SDK, record its image digest and set `SNIPER` to the installed `SteamLinuxRuntime_sniper` directory. Put the depot and shader set in a location visible inside the container. Repeat the release build there against its declared ABI floor.

```bash
export LIBRARY_PATH="$SDL3_PREFIX/lib" LD_LIBRARY_PATH="$SDL3_PREFIX/lib"
export PKG_CONFIG_PATH="$SDL3_PREFIX/lib/pkgconfig"
pkg-config --modversion sdl3
blood pkg fetch
blood check --frozen pkg/platform
blood test --frozen --dev --engine native pkg/phys2 pkg/phys3
blood build --frozen --release probe_runner -o "$E/probe"
readelf -d "$E/probe"
readelf --version-info "$E/probe" | grep GLIBC_
ldd "$E/probe"
"$E/probe" replay
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation "$E/probe" draw "$SPIRV_DIR"
# DEPOT holds the SDK-built variant. No bundled SDL or developer search path in this first run.
test -x "$SNIPER/run" && test -x "$DEPOT/probe"
env -u LD_LIBRARY_PATH -u LD_PRELOAD "$SNIPER/run" -- /bin/sh -ec \
  'ldd "$1"; exec "$1" draw "$2"' sh "$DEPOT/probe" "$DEPOT/spirv"
```

**Final** [Structural] zero missing/unapproved dependencies or host build paths. [Observed] log actual loaded SDL path/version and required symbols in each environment, Vulkan device, validation activation, readback, minimize/resume and native tick trace. [Causal] remove the private SDL copy and developer paths, then retry with the intentional packaged policy. Verify the loader changes as predicted. If runtime SDL lacks required symbols, compare a pinned private `$ORIGIN` layout in the actual runtime, document the proven policy, or hold the depot. Never inject host paths. Software Vulkan qualifies only for smoke. A verified standalone developer tarball may precede Deck proof.

### EXP-5 · Intel target, Intel host and Apple trust

Use `MYAKU_SDL3_XCFRAMEWORK` for the verified 3.4.22 input. In the private platform manifest point the linker at the actual macOS framework slice, add the matching runtime search path and bundle it beside the probe. Use the same immutable pure fixture on arm64 and x86_64. Record unsupported triples or missing runtime archives verbatim. Run the signing preflight independently even if Intel fails.

```bash
FW="$MYAKU_SDL3_XCFRAMEWORK/macos-arm64_x86_64/SDL3.framework"
lipo -verify_arch arm64 x86_64 "$FW/SDL3"
ditto "$FW" "$E/SDL3.framework"
blood pkg fetch
blood check --frozen pkg/platform
blood build --frozen --release probe_runner -o "$E/arm"
blood build --frozen --release --target x86_64-apple-darwin probe_runner -o "$E/intel"
lipo -create "$E/arm" "$E/intel" -output "$E/universal"
lipo -verify_arch arm64 x86_64 "$E/universal"
otool -arch all -L "$E/universal"
xcrun vtool -show-build "$E/universal"
codesign --force --sign - "$E/universal"
arch -arm64 "$E/universal" replay > "$E/arm.trace"
arch -x86_64 "$E/universal" replay > "$E/rosetta.trace"
cmp "$E/arm.trace" "$E/rosetta.trace"
```

On **physical Intel** run `uname -m`, `file "$(command -v blood)"`, `blood --version`, `blood pkg fetch`, `blood build --frozen --release probe_runner -o "$E/native"`, `"$E/native" replay` and `MTL_DEBUG_LAYER=1 "$E/universal" draw "$MSL_DIR"` separately. Distinguish the compiler host from executing an Intel slice. When the cross-target spelling is unsupported, consult the pinned compiler’s supported targets, try the listed equivalent or the native job and record which worked.

```bash
# Protected runner only. No submission, publication or secret output.
security find-identity -v -p codesigning | grep 'Developer ID Application' >/dev/null
codesign --dryrun --force --options runtime --timestamp --sign "$SIGN_ID" "$E/arm"
xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" --output-format json > "$E/history.json"
jq -e '.history | type == "array"' "$E/history.json"
```

**Final** [Structural] both slices, declared deployment minimum and correct load paths. [Observed] zero replay differences under Rosetta, separate native Intel GPU and creator-build records, usable identity and authenticated profile. A dry run proves readiness only. Actual [notarization](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow), stapling and assessment belong to .34. A cross-built player does not establish a native creator host. Hold the affected support claim and candidate until verified. Keep developer arm64 releases moving.

---

## 5. Execution contract for every shipping wave

**Notation** — .4 through .35 mean `v0.3.4` through `v0.3.35`. A bare .3 means `v0.3.3`. The launch is always `v0.4.0`.

**Model key from `~/.claude/pstack-models.md`** — **H** = `antigravity:gemini-helium @high` for features/refactors, **X** = `antigravity:gemini-helium @xhigh` for complex multi-file or UI work, **A** = `codex:gpt-6.3-astra @high` for systems, performance and fixes. The serial integrator **J** is **X** unless marked **JA** (systems, **A**). Cross-family reviewers are assigned separately below. The integration lead records base and resulting SHAs. Follow the configured escalation rules on repeated verification failure.

| Wave | Parallel implementation from the same green base | Cut in this order, one integration head per arrow |
|---|---|---|
| 0 | 04 and the five isolated experiments | `04 → v0.3.4` before any shipping fan-out |
| 1 | 05 policy/transactions ∥ 06 root resolver | `05 → v0.3.5` then `06 + J06 → v0.3.6` |
| 2 | 07 pure protocol, then consumers in J07 | `07 + J07 → v0.3.7` |
| 3 | 08 inputs ∥ 09 isolation tests ∥ 10 GPU retirement | `08 + J08 → v0.3.8` then `09 + J09 → v0.3.9` then `10 + JA10 → v0.3.10` |
| 4 | 11a host ∥ 11b quiet audio ∥ 11c external fixtures | `J11 → v0.3.11` |
| 5 | 12 closure producer, then installer/resolver | `12 + J12 → v0.3.12` |
| 6 | 13 native launcher, then CLI wiring | `13 + J13 → v0.3.13` |
| 7 | 14a worker scheduling ∥ 14b capability views | `JA14 → v0.3.14` |
| 8 | 15 capture ∥ 16 target metadata | `15 + J15 → v0.3.15` then `16 + J16 → v0.3.16` |
| 9 | 17 package builder, then installed end-to-end proof | `17 + JA17 → v0.3.17` |
| 10–28 | One serial outcome per row in section 8, after its probes | `v0.3.18` through `v0.3.35`, then promotion `v0.4.0` |

**Planning check [Structural]** — Expanded all 456 path entries in the 53 ownership rows against `git ls-tree -r --name-only e04f66d` and earlier declared additions. Checked the release desk separately. Zero unresolved entries or overlapping sibling grants, including directory prefixes, across the six fan-outs above. This checks the plan. Repeat against each real diff before merging.

### Worktree and join discipline

1. Verify `git rev-parse HEAD` and `git rev-parse 'v0.3.3^{commit}'` against the full pin. Verify `git hash-object docs/roadmap.md` against the blob above in the source workspace. A clean child checkout lacks that edit. Supply the approved blob separately, record the documentation-only parent if committed and check `git diff --name-status "$B" HEAD` before adopting any newer base. No dirty-tree carryover.
2. Branch isolated tracks from the **last integrated, verified** commit, pinning its 40-character SHA as `BASE`. All sibling worktrees use the same SHA. Each `Primary Owned Paths` cell is exclusive. Braces expand to individual paths, a trailing slash owns that subtree, `+` means create. Existing files include files introduced by an earlier numbered cut. For each change compare `git diff --name-only --no-renames "$BASE" HEAD` with the allowlist, including both sides of moves, and check `git ls-files --others --exclude-standard`. Before integrating siblings, sort each committed path list and run `comm -12 "$LIST_A" "$LIST_B"` for every pair. Zero output, zero paths outside ownership. No worker bumps versions, updates golden values, changes shared registries or fixes an adjacent track. Return the needed hook.
3. The earlier tag is integrated, reviewed, gated and recorded before importing a later branch from that same wave. Rebase the waiting patch onto the newly verified predecessor, record both bases and re-run fast checks. A changed prerequisite invalidates that patch until reconciled. Never merge all sibling heads and retroactively select earlier tags. Where a join contains a foundation and consumers, land the foundation commit, typecheck it, then wire consumers serially. No consumer worktree runs against a sibling’s proposed schema.
4. **Exclusive release desk J** owns `pkg/core/manifest.blood` for `ENGINE_VERSION`, `workspace.blood`, `package.lock`, `starters/playable.lock`, `.github/workflows/{ci,release}.yml`, `install.sh`, `tools/{package_dist,package_release,test_install,audit_determinism,export_web,export_web3d}.sh`, `README.md`, `docs/{roadmap,cheatsheet,playable-kits}.md`, `skills/myaku-game/SKILL.md`, `site/public/{app.js,index.html}` and `THIRD_PARTY_NOTICES.md` only when needed. JA04 executes the migration as a single serial owner. Later joins explicitly name extra wiring paths. One release commit binds the outcome, tests, relevant docs, version and migration notes. Stage only intended files. Keep public links on the last available release until publication. Before publication, revert the isolated outcome on a disposable branch and verify the preceding fixtures still run. No tagging, publishing, pushing or merging to main is authorized by this plan.
5. **One hardening pass per integrated release milestone.** For a multi-cut wave use one pass on each independently releasable head, zero extra wave-end or per-track reviews. After joining and fast smoke, review `PREV..HEAD` including new files and generated products simultaneously with **`codex:gpt-6.3-astra @high`** (systems, FP, allocations, storage, packaging/isolation) and **`claudeAgent:claude-opus-5-6 @high`** (API, creator workflow, UI, compatibility, documentation). Round 1 independent findings, J fixes proven Blockers/Majors using fast checks, optional round 2 verifies fixes only. **Two rounds maximum**, no minor churn, no unresolved Blocker/Major may ship. Prepare metadata before freezing the head. Run final gates once on that SHA. A failure blocks the release. Record it, fix on a new head and invalidate affected evidence. Never count stale proof.

### Fast inner-loop commands

From the workspace root after `blood pkg fetch` once per fresh checkout or lock change. Bash functions below are command shorthand for the tables. `fast` takes real package directories. `unit` takes one or more exact files or package directories. Use the smallest nonempty test selection. GPU-specific dev tests require a real session. A new module in an unregistered package starts after a serial J manifest commit or in a standalone disposable fixture workspace with identical deps. No unauthorized workspace edits.

```bash
set -euo pipefail
fast() { blood check --frozen "$@" && blood lint --frozen "$@"; }
unit() { blood test --frozen --dev --engine native --skip-tag fuzz "$@"; }
gpu_unit() { MTL_DEBUG_LAYER=1 blood test --frozen --dev --engine native "$@"; }
```

Run the listed commands inside the track and on review fixes. Exit 0, zero lint findings, failed, refused or unexpectedly skipped tests. No cold build, full workspace suite, determinism IR generation, packaging or long soak in this loop. Redirect long checks to a per-command log outside the checkout and surface the last 60 lines on failure, preserving nonzero status.

### Final release gates — R, D, I, V and F

**Every release includes R + applicable D + I + V once**, in addition to the named row’s final gates. F becomes mandatory at .17 and repeats on each advertised target as it becomes available. At launch run R/D/I/V/F on the unpublished candidate, then verify receipts only at promotion. Run long checks on a clean disposable integration checkout and fresh store, with prior dependency caches isolated. Set `PREV` to the exact previous release/integration SHA, `V` to the numeric engine version and `E` to a new absolute external evidence directory. A cached verdict, empty selector, missing job, diagnostic fallback or an unexercised negative control cannot satisfy a gate.

**R · clean build and distribution.** [Structural] workspace and release metadata agree, including binaries, installer, lock pins, generated manifests, MCPB and server info. [Observed] 100% of selected suites pass, zero failures, refused tests, unexpected skips, validation errors or missing presentations. Use the full native + Metal and VM suites documented in `docs/character-vfx-plan.md`. The roadmap’s 4,042 tests are historical context. Reconcile the actual inventory, do not weaken a gate to hit a number.

```bash
set -euo pipefail
: "${PREV:?previous SHA}" "${V:?numeric version}" "${E:?empty absolute evidence directory}"
mkdir -p "$E/vfx"
export BLOOD_NO_VERDICT_CACHE=1 BLOOD_DB="$E/db" BLOOD_PKG_CACHE="$E/pkg-cache"
blood --version | grep -F 'blood 0.0.26'
test "$(sed -n 's/^pub const ENGINE_VERSION: str = "\([^"]*\)".*/\1/p' pkg/core/manifest.blood)" = "$V"
git diff --check "$PREV" HEAD
blood pkg fetch
blood check --frozen
blood lint --frozen
MYAKU_VFX_CAPTURE="$E/vfx" MTL_DEBUG_LAYER=1 \
  blood test --frozen --engine native --all-reaching --release --skip-tag fuzz --timeout 120
blood test --frozen --engine vm --tag fuzz --timeout 120
blood test --frozen apps/web apps/web3d
node apps/web/runtime/player_tests.mjs
bash tools/export_web.sh --out "$E/web"
bash tools/export_web3d.sh --out "$E/web3d"
cmp apps/web3d/runtime/myaku-web3d-player.mjs site/public/wasm/myaku-web3d-player.mjs
sh tools/test_install.sh
MTL_DEBUG_LAYER=1 bash tools/package_release.sh --verify --out "$E/player"
MTL_DEBUG_LAYER=1 bash tools/package_dist.sh --version "$V" --verify --out "$E/dist"
git diff --exit-code -- package.lock starters/playable.lock workspace.blood
```

These two Mac verifiers **build** the cold release player, symbols twin, CLI, Studio and generated standalone, with separate install checks. JA04 must freeze their internal compiler calls and reuse verified outputs within a job where possible. Keep the Linux pure/native CI lane. Add native platform equivalents at .18–.21 and the corresponding distribution jobs at .30–.34. Mac scripts run on Mac only. Record compiler/store, binary and pak SHA-256, test counts, measured raw/gzip Web sizes, driver, architecture and artifact inventory. For every performance claim record pre-change and candidate on the same named device, workload and mode. Use 120 warm-up frames and 1,000 measured frames per run × 3 for steady-state comparisons, p50/p95/p99, and separate cold startup. Default proposed regression guard is ≤10% increase in median-of-three p95 over a matched nonzero baseline. For new paths without a comparable baseline, establish it in a disposable probe and record the accepted threshold before building. Require zero warmed heap allocations with `@budget(max_heap_allocs: 0)` plus `std.perf.heap_allocs()` on affected kernels.

**D · conditional strict FP.** [Structural] on the final head run the following path test against `PREV` with deletes and both sides of renames. This is the proposed CI trigger. The current script itself scans `phys2 phys3 destruct toys char feel motion anim2 cam gameplay kits world surface ai nav`, excluding `*_tests.blood` and allowing the schedule-lint exception in `pkg/world/schedule.blood`. It also builds player, lab and canary IR. The trigger below covers additional authoritative changes. This broader trigger is distinct from the script’s primitive scan. J07 extends the primitive scan to the new pure project package. J09 includes runtime logic moved out of author. Do not scan the whole lab as pure simulation.

```bash
git diff --name-only --no-renames "$PREV" HEAD > "$E/paths"
grep -vE '(_tests\.blood$|^pkg/core/manifest\.blood$)' "$E/paths" > "$E/d-inputs" || test "$?" -eq 1
if grep -Eq '^(workspace\.blood|package\.lock|starters/playable\.lock|tools/audit_determinism\.sh|pkg/(core|world|phys2|phys3|destruct|toys|char|feel|motion|anim2|cam|gameplay|kits|surface|ai|nav|combat|fsm|tags|pcg|tilemap|chem|systemic2|narrative|quest|sequencer|save|net|project|content)/.*\.blood|pkg/author/project_contract\.blood|pkg/lab/(tape|tape3d|kit_recording|qa_tape|checkpoint_ring|checkpoint_frames)\.blood|apps/player/(project_host|kit_live|sandbox2d|sandbox3d|package)\.blood|apps/lab/kit_starter\.blood|tests/creator/.*\.blood)$' "$E/d-inputs" ||
   git diff -U0 "$PREV" HEAD -- pkg/core/manifest.blood | grep -E '^[+-][^+-]' | grep -vE '^[+-]pub const ENGINE_VERSION: str =' > "$E/manifest-change"; then
  bash tools/audit_determinism.sh --binary "$E/player/myaku-player"
fi
```

Also **force D** at .4, .18, final candidate, or changes to compiler/linker/FP flags or target profiles in `.github/workflows/{ci,release}.yml`, `tools/{package_release,package_dist}.sh` and `pkg/platform/package.blood`. A pure CLI, UI, docs or version-only change outside the trigger skips D. JA04 replaces unconditional workflow duplication with this rule. No `--skip-ir` on a hit. Require nonempty real IR including phys2/3, no forbidden FP attributes, fast flags, FMA contractions, libm imports or forbidden simulation primitives. At .18 add target-native IR/import checks for PE and ELF, using the same forbidden list. The shell checker’s `--binary` still emits IR for the checkout’s player and lab. Force D at .17 too, add `blood build --frozen --release --emit ir . -o "$E/creator-ir"` inside each staged creator root and run the same IR checker on each output in a separate evidence directory.

**I · isolation.** [Structural] run `verify_shipping_binary` inside `tools/package_release.sh --verify` plus the Linux CI symbol and `blood pkg why ui.authority` positive control. Before .9 allow **only** the known baseline reader edges to `author` while forbidding new shipping links. From .9 require a sorted allowlist of the entire resolved production graph, host capabilities, FFI, linked libraries, package/source contents and shipping assets for generic and generated roots. Confirm real root and custom symbols in `--symbols` twins and inspect the shipped binary independently via `nm`, `strings`, `otool -L`, `readelf -d` or `llvm-readobj --coff-imports` as applicable. Require zero forbidden paths/symbols/strings, zero compiler, checkout or host library dependencies. Keep the audited UI leaves (`ui.authority`, `ui.tokens`, `ui.doc`) separate from hosted UI. [Causal] insert an unused transitive forbidden dependency, then a retained forbidden sentinel and an extra packed fixture independently. The graph, binary and packaging gates must each fail for the intended reason on **both** roots, then recover after removal. Repeat per target and architecture. No reliance on dead-code elimination or a vacuous grep.

**V · frozen compatibility.** [Observed] before migration, produce a read-only reference corpus from the exact .3 tag under Blood .25 on an isolated Mac. Preserve source/lock hashes, every declared scenario, canonical input runs, per-tick state and ordered event payloads, raw checkpoint and slot bytes, restored suffix, wire, MPAK and fracture bytes. Add test-only observation at codec boundaries if baseline CLI output lacks bytes, prove unchanged final digests against the untouched executable and record the observer diff. JA04 pins checksummed data under `+tests/compat/v033/`, with the comparison harness in `+tools/compat/`, outside both runtime closures. Never regenerate expected data using candidate code. Compare via `blood run --frozen tools/compat -- --reference tests/compat/v033 --all-kits` after registering the tool. Require seven of seven, zero differing ticks, event IDs/values or bytes. [Causal] change one authoritative field and demand a first mismatch at that tick, remove it and recover exact equality. D1 repeats one tape twice. D3 restores a fresh instance at an interior checkpoint and compares every remaining tick. D2 starts across supported native runners at .18.

**F · First Creator Proof.** See section 7. A matching terminal hash alone is insufficient.

---

## 6. Phases 1–3 · ownership, hooks and release tests

All fast commands use section 5. Every **Final** line adds required release-specific evidence to R/D/I/V. Paths in a serial J row become writable only after its prerequisites have merged. Where a serial consumer migration spans many callers, limit edits to usages of the moved declarations and corresponding tests. New file names and CLI switches below are implementation targets.

### Wave 0 · Phase 1 · `v0.3.4` — repeatable Mac release

| Track | Model | Primary Owned Paths | Deliverable |
|---|---|---|---|
| 04 / JA04 | A | Release desk plus `pkg/assets/{mpak,assets_tests}.blood`, `pkg/destruct/{archive,archive_tests}.blood`, `pkg/net/{wire,net_tests}.blood`, `pkg/author/{scaffold,scaffold_tests}.blood`, `pkg/plugin/{local,plugin_tests}.blood`, `pkg/myaku_mcp/{project_ops_tests,mcp_server_tests}.blood`, `apps/lab/{kit_starter,kit_starter_tests,play,welcome,lab_app_tests}.blood`, `apps/player/player_tests.blood`, `apps/studio/desk_tests.blood`, `+tools/compat/`, `+tests/compat/v033/` | Capture V first. Apply EXP-1’s verified migration sequence once, inspect mechanical diffs, update both locks and all generated workspace/fixture pins. Audit `LOCAL_TOOLCHAIN` against plugin locks. Quarantine unrelated rewrites. If the compiler identifies additional affected files, append each diagnostic and path to JA04’s serial manifest before editing. |

Replace stale version tests with assertions against `core.ENGINE_VERSION` plus an independent release-input comparison. Do not globally replace versions. Expose a machine-readable option for `myaku play --headless --json` forwarding the validated report. Compare it with `blood run --frozen . -- --scenario play --json` for identical project, scenario, ticks, state, event and checkpoint results using lossless u64s. Preserve the existing human output. Check 116 unique built-ins, 23 namespaces and exactly `search`, `describe`, `execute` without plugins.

**Fast** — `fast pkg/assets pkg/destruct pkg/net pkg/author pkg/plugin`, `unit pkg/assets/assets_tests.blood pkg/destruct/archive_tests.blood pkg/net/net_tests.blood pkg/author/scaffold_tests.blood`, `bash -n tools/package_dist.sh && bash -n tools/package_release.sh && sh -n install.sh`.

**Final** — [Structural] R + forced D, both CI workflows fetch before frozen use, 0 obsolete writers, 0 mixed lock revisions. [Observed] V plus all 7 generated roots fetched, checked, linted and rebuilt frozen from clean storage. Run prebuilt play with no compiler, checkout compiled live and installed compiled headless with the verified compiler, Studio screenshots and MCPB Metal request. Require ≥1 presented frame in each positive 3-frame smoke. Until .13 installed compiled **live** in a checkout-free directory must fail specifically with a stable `installed_host_unavailable` diagnostic and zero fallback. Explain that limit in quickstarts. [Causal] mutate only `apply_custom_rules` and obtain the altered hash and `custom_spark` in the packaged fixture. Tamper the sibling pak and require verifier exit 3. Merge 04 first.

### Wave 1 · Phase 1 · `v0.3.5` and `v0.3.6` — trustworthy writes and opens

| Track | Model | Primary Owned Paths | Deliverable |
|---|---|---|---|
| 05 | A | `pkg/codemode/{project_catalog,catalog,runner,tx,catalog_tests,runner_tests}.blood`, `pkg/myaku_mcp/{project_ops,project_ops_tests,server,mcp_server_tests,engine_ops,engine_ops_tests,artifacts}.blood`, `+pkg/myaku_mcp/project_commit.blood`, `+pkg/myaku_mcp/project_commit_tests.blood` | Unify write classification and authority. Stage verified builds with pre-build snapshots of existence, bytes, digest, path identity, generation and revision. Stage away from source, revalidate at publish, journal partial multi-file writes, reconcile failed second write and interrupted recovery. Roll back the enclosing failed script without overwriting concurrent external writes. |
| 06 | H | `+pkg/author/project_root.blood`, `+pkg/author/project_root_tests.blood` | Implement a bounded resolver over the existing manifest and relative-path rules. Return a canonical root, relative scene, manifest, entry status and typed failure. Remain independent of 05 and caller wiring. |
| J06 after .5 and 06 | X | `apps/lab/{commands_3d,merge_scene,examples,examples_tests,commands_s11,play,studio_args,studio_host,studio_host_tests,studio_2d,studio_2d_tests,studio_game3d,studio_game3d_tests,studio_models,lab_app_tests}.blood`, `apps/studio/{main,kit,desk,desk_tests}.blood`, `pkg/myaku_mcp/{level_ops,level_ops_tests,qa_ops,project_ops,project_ops_tests,engine_ops,engine_ops_tests,studio_ops,studio_scene,http_server}.blood` | Bind the resolver to play, explicit scene overrides, 3D prefabs, MCP run/apply/verify and Studio. Carry the chosen root through .5’s full transaction. Never repurpose a missing compiled entry as a kit. Disable automatic starter/model writes. Keep optional token/artifact state out of the project on ordinary open. Label kit preview in both dimensions. |

**.5 Fast** — `fast pkg/codemode pkg/myaku_mcp`, `unit pkg/codemode/runner_tests.blood pkg/myaku_mcp/project_commit_tests.blood pkg/myaku_mcp/project_ops_tests.blood`.  
**.5 Final** — [Structural] verify discovery defaults, server normalization, transaction dispatch and handler agree. [Observed] test omitted/true/false for inner dry, outer dry and outer commit × no trust, execution-only and trusted writer = **81 cases**. Preserve explicit trusted execution via `EngineOptions.allow_project_exec` and baseline trusted-writer policy. Omitted inner dry means stage only. Only a trusted writer with inner false, outer false and commit true publishes. Reject malformed booleans and unauthorized native list/run/dry attempts. [Causal] alter one file during smoke, change revision, inject write 2 failure, script abort, then interrupt before journal completion in separate runs. Preserve intervening edits, recover all prior files including prior absence, no mixed generations or stale success. Do not advertise filesystem-wide atomicity.

**.6 Fast** — `fast pkg/author`, `unit pkg/author/project_root_tests.blood`. J06 runs `unit apps/lab/examples_tests.blood apps/lab/studio_2d_tests.blood pkg/myaku_mcp/level_ops_tests.blood pkg/myaku_mcp/project_ops_tests.blood`.  
**.6 Final** — [Observed] CLI, MCP and Studio resolve the same project at 0, 1 and 3 nested levels, including spaces, Unicode, explicit projects and authorized loose-scene mode. Search up to the canonical authorized root, at most 64 ancestors. Prefer an explicit compatible root, reject conflicting declarations. Compare whole project directory inventory, bytes and mtimes before/after open. Zero creations or changes, including `.myaku/hero_explorer.glb` and implicit `.myaku/studio.token`. Keep explicit authorized initialization separate. [Causal] remove the entry, introduce a second claiming manifest, symlink escape or missing scene, and plant a valid starter outside the root. Each must fail with the correct diagnostic, 0 starter hits, 0 writes and no native execution. Restoring a valid root restores success.

### Wave 2 · Phase 2 · `v0.3.7` — pure seeded protocol

| Track | Model | Primary Owned Paths | Deliverable |
|---|---|---|---|
| 07 | X | `+pkg/project/`, `pkg/author/{package,project_contract,project_contract_tests}.blood` | Extract one pure `pkg/project` leaf with `caps: []` and `test_caps: []`, only pure core dependencies. Preserve v1 wire, error translations and trait adapter. Define v2 factory, immutable view boundary, checked clock/event progression, hash, checkpoint and restore. Leave file/CLI implementations in tools. |
| J07 after the protocol compiles | X | `+pkg/project_cli/`, `pkg/author/{content_pack,content_pack_tests,reload,scaffold,scaffold_tests}.blood`, `apps/lab/{package,kit_starter,kit_starter_tests,play,commands_s7,lab_app_tests}.blood`, `apps/player/{package,main,project_host,player_tests}.blood`, `pkg/myaku_mcp/{package,project_ops,project_ops_tests,level_ops,level_ops_tests}.blood` | Move the reusable v1 executable shell to a thin runtime adapter with only the explicit CLI effects. Keep reload orchestration and snapshot dump in dev tooling. Select a scenario before constructing v2 on **every** host. Update generated member lists and package generator together. |

Seed selection precedes all authoritative initialization, including first RNG draw. Keep menu/win/snapshot assertions optional. Require a single shared step guard checking +1 tick, occurrence tick, contiguous sequence, valid payload, fault and overflow. Bound at 64 events/tick and 36,000 scenario ticks. Use reserved typed storage for v2. Serialize names off tick. Validate report schema, project, dimension, revision, scenario, seed, duration and requested checkpoint behavior. A skipped optional checkpoint can never be recorded as verified. Retain v1 source compatibility via pinned vendor builds or a tested adapter. No regeneration of old data.

**Fast** — `fast pkg/project pkg/author`, `unit pkg/project pkg/author/project_contract_tests.blood`. J07 runs `unit apps/player/player_tests.blood pkg/myaku_mcp/project_ops_tests.blood`.  
**Final** — [Structural] graph and capability checks prove the simulation can compile and execute without filesystem, platform, draw, audio or tool dependencies. [Observed] V, 2D/3D v1 roots, a snapshot-free v2 fixture, independent D1/D3 replay including events. [Causal] seed 41 → 42 must change a seed-sensitive first state before input. Inject skipped tick, duplicate occurrence, event 65 and wrong-project report. Reject 4/4 before publication or presentation. For a real gameplay change compare two new-code runs, require exact old-state restoration when compatible, otherwise explicit migration or replay. Never substitute empty-input history.

### Wave 3 · Phase 2 · `v0.3.8–v0.3.10` — input, shipping graph and Metal

| Track | Model | Primary Owned Paths | Deliverable |
|---|---|---|---|
| 08 | X | `pkg/project/`, `pkg/core/{input,input_actions,input_actions_tests,action_map,action_map_tests}.blood`, `pkg/platform/{input,input_access_tests,action_map,action_map_tests,window,window_seats_tests}.blood` | Extend the one tick adapter with strict, versioned v2 tape fields and an explicit logical-to-view transform. Preserve neutral defaults, lost-focus releases and UI consumption. |
| 09 | A | `+tools/shipping_audit/`, `+tests/isolation/` | Implement positive controls, graph allowlist and three independent failure fixtures against baseline .7. Report the known red edges. Do not change the graph or wiring in this worktree. |
| 10 | A | `pkg/draw/pbr_assets.blood`, `pkg/platform/gpu6_pbr_tests.blood`, `pkg/draw/metal_tests/{mesh_update_tests,studio_tests}.blood` | Prove the partial-upload failure with pending transfers. Implement safe rollback/retirement preserving pre-mark resources. Keep all injection outside shipped hot paths. |
| J08 after 08 | X | `pkg/project_cli/`, `pkg/author/{project_contract,project_contract_tests,content_pack,content_pack_tests}.blood`, `pkg/lab/{tape,tape3d,kit_recording,action_tape_tests,kit_recording_tests}.blood`, `apps/lab/{play,kit_starter,kit_starter_tests}.blood`, `apps/player/{project_host,controls,controls_tests,player_tests}.blood`, `pkg/codemode/project_catalog.blood`, `pkg/myaku_mcp/{project_ops,project_ops_tests,level_ops,level_ops_tests}.blood` | Wire one v2 serializer and decoder to headless, live, scenarios, MCP and replay. Project to v1 **before** `record_run` / `project_record_run` and `world_runs` coalescing, including restore. |
| J09 after .8 and 09 | X | `+pkg/content/`, `+pkg/inspector/`, `pkg/author/`, `pkg/{kits,procgen,gameui,greybox,lab,studio,codemode,myaku_mcp}/`, `pkg/observe/{package,observe_tests}.blood`, `pkg/draw/metal_tests/{package,vfx_metal_tests,vfx_showcase_tests}.blood`, `apps/{player,lab,studio,web,web3d}/`, `pkg/project_cli/` | Serial platform-neutral type move, then all consumers, generated root and shipping verifier. Scope the directory grants to the migrated symbols and manifests. Register the audit and both new packages. Freeze a reviewed shipping graph. |
| JA10 after .9 and 10 | A | `pkg/platform/{package,lib,platform_tests,gpu}.blood`, `pkg/draw/{gpu_service,pbr_renderer3d}.blood` | Pin checked SDL 3.4.22 link inputs, loader, packaged dylib and CI images, including actual SDK paths. Wire any narrow fence hook only here. |

**.8 Fast** — `fast pkg/core pkg/project pkg/platform`, `unit pkg/core/input_actions_tests.blood pkg/project pkg/lab/action_tape_tests.blood`.  
**.8 Final** — [Structural] one canonical authority for axes, bits and aim. Serialize tick, seat, sequence, analog movement, current/previous/tap bits, pointer position/edges, wheel, look/source, triggers, resolved aim and versioned 32-slot map identity. Reject nonfinite values, conflicting aliases, bad ranges and incompatible versions. [Observed] zero-step then 3-step catch-up, held run, same-tick press/release, slot 31, per-seat focus loss, UI click, letterbox reject and HiDPI. Deliver each edge/delta exactly once. V includes incidental mouse motion around save/load. [Causal] replay the recorded aim after resize, zoom and spectator camera changes, require identical hits and state. Change aim alone, require the expected miss.

**.9 Fast** — `fast tools/shipping_audit`, `unit tools/shipping_audit`. After the reader move run `fast pkg/content pkg/kits pkg/procgen apps/player` and `unit pkg/kits pkg/procgen apps/player/controls_tests.blood`.  
**.9 Final** — [Structural] move read-only functions, never whole mixed files blindly. Keep `scene3d.blood`’s patch tail, prefab repair, `session*.blood`, `scaffold.blood`, `reload.blood`, `vfx_bundle.blood` and `save_import` in tools. Split `pkg/gameui/{inspector,inspector3d,net_inspector}.blood` from runtime UI, preserve needed shared types. Keep the runtime reader leaf independent of platform and draw where consumed by Web. Update SDK member selection before removing any source. [Observed] I and V on stock and generated 2D and 3D games, verified procedural scene, GLB and both old Web exports. [Causal] all I negative controls must now fail closed, including an indirect `kits` or `procgen` edge back to author. No author shim in a shipping closure.

**.10 Fast** — `fast pkg/draw pkg/platform`, `gpu_unit pkg/platform/gpu6_pbr_tests.blood pkg/draw/metal_tests/mesh_update_tests.blood`.  
**.10 Final** — [Structural] exact archive checksum, load commands, foreign-CWD runtime path and `platform.backend_version() == 3004022` in CLI, Studio, generic and generated player lanes. [Observed] Metal validation enabled, no lifetime diagnostic, no idle wait added on 1,000 warmed frames. [Causal] separately fail after texture, material and mesh work has begun. Fence or wait on the cold error path before rollback, verify prior resources survive, counts return to the mark and at least 3 following real frames match the control. Do not claim a reproduced use-after-free without a trace.

---

### Wave 4 · Phase 3 · `v0.3.11` — creator presenter in checkout

| Track | Model | Primary Owned Paths | Deliverable |
|---|---|---|---|
| 11a | X | `+pkg/project_host/` | A reusable shipping host over .7/.8, typed services, fixed clock, immutable views, occurrence fan-out and static selection of creator or legacy presenter. Own the presenter contract. No required engine palette, HUD, font, menu, snapshot or startup audio. |
| 11b | H | `pkg/audio/{mixer,audio_tests,mix_tests,bank_runtime_tests}.blood` | Add explicit quiet stream startup over the same mixer. Preserve existing chime callers. Test one cue per occurrence and silent restore with a controlled sink. |
| 11c | H | `+tests/creator/` | Prepare the 2D and pinned 3D simulation fixtures, input tape, external asset digests and expected interventions in section 7 against .7/.8. No presenter API guesses. |
| J11 after 11a–c | X | `apps/player/{package,main,project_host,assets,controls,player_tests}.blood`, `apps/lab/{package,play,kit_starter,kit_starter_tests}.blood`, `pkg/project_host/`, `tests/creator/`, `+tools/creator_proof/` | Connect quiet startup and creator presenters to the existing checkout build path. Feed actual strict settings and custom bindings to input. Keep capture tooling outside the host. Select existing v1 path for old projects. |

**Before 11a** — Run a disposable, nonempty seeded tape through the .7/.8 verifier and a minimal custom view with capture off/on. Show the per-tick diff and visible marker before freezing the presenter API. If state differs, fix the feedback or input source before wiring the host.

**Fast** — 11a `fast pkg/project_host && unit pkg/project_host`, 11b `unit pkg/audio/audio_tests.blood pkg/audio/bank_runtime_tests.blood`, 11c `unit pkg/project` and `(cd "$FIXTURE" && blood check --frozen . && blood test --frozen --engine native .)` for each materialized fixture.  
**Final** — [Structural] I, one host consumed by player and generated entry, zero reverse dependencies into tools. [Observed] run `myaku play "$GAME" --headless --scenario proof --json` and `myaku play "$GAME" --frames 120` with the checkout-built CLI for both fixtures. Require actual creator draw markers, custom UI, no forced engine graphics, no startup cue, exactly one intended onset per scripted event and no audio/VFX during resimulation. Also exercise visible live input. [Causal] repeat the capture-on/off readback on the integrated checkout host with the same seeded tape. Require equal per-tick authority, different style pixels, no hidden kit substitution. Do not promise installed compiled live yet.

### Wave 5 · `v0.3.12` — independent SDK and pins

| Track | Model | Primary Owned Paths | Deliverable |
|---|---|---|---|
| 12 | X | `+pkg/project_build/`, `+tools/build_sdk/`, `tools/shipping_audit/` | Build a content-addressed SDK directly from the reviewed .9/.11 runtime+host dependency graph. Include required sources, manifests, lock, target links, licenses, notices, built-in shader data, ABI/schema IDs and compiler/stdlib digests. Freeze the artifact index before installer work. |
| J12 after 12 | X | `pkg/author/{scaffold,scaffold_tests}.blood`, `apps/lab/{package,kit_starter,kit_starter_tests,commands_s7,examples,play}.blood`, `pkg/myaku_mcp/{package,engine_ops,project_ops,project_ops_tests}.blood`, `pkg/platform/{paths,paths_tests}.blood`, `+tests/sdk/` | Side-by-side immutable installation and one pin resolver for new, play, MCP, Studio and later packaging. Keep runtime effects narrow. Treat compiler, native SDK, SDL link inputs and optional shader cooker independently. |

Use one namespaced project toolchain pin with immutable SDK/version/digest and compiler identity, separate from entry metadata. Retain the project’s `package.lock` and local module layout. Read existing vendored projects as pinned inputs. Resolve and verify outside the writable tree, materialize only the allowlisted closure into a fresh private stage. Refuse links, collisions, hidden-tree copying and cache mutation. Verify explicit creator provisioning checksums before installation. Keep untrusted builds from writing into shared storage. A private temporary directory alone cannot sandbox native code.

**Fast** — `fast pkg/project_build tools/build_sdk && unit pkg/project_build tools/build_sdk`. J12 adds `unit apps/lab/kit_starter_tests.blood pkg/myaku_mcp/project_ops_tests.blood`.  
**Final** — [Structural] I on the actual exported closure, manifest and notices complete, 0 checkout paths or unrelated packages. [Observed] install two immutable SDK versions (one may be a locally attested predecessor build), select the older pin despite a newer default, relocate to a path with spaces and non-ASCII text, delete the local build cache, rebuild offline twice from separate private stages. Verify a preserved v1 vendored project. Prebuilt installation, MCP startup and missing-tool diagnostics initiate zero compiler downloads. [Causal] corrupt one dependency, remove one notice or switch the pin independently. Fail closed or select exactly the requested verified graph with no writes to prior SDKs.

### Wave 6 · `v0.3.13` — installed, shell-free play

| Track | Model | Primary Owned Paths | Deliverable |
|---|---|---|---|
| 13 | X | `pkg/project_build/`, `pkg/platform/{paths,paths_tests}.blood` | Add the typed build and launch service. Resolve absolute tool paths, argument vectors, platform suffixes, executable location, private temp, bounded stdout/stderr and timeouts. Use an explicit environment allowlist and verified cache paths. Keep executable, cooked-data and presentation identities separate. |
| J13 after 13 | X | `apps/lab/{main,commands,commands_s7,play,kit_starter,kit_starter_tests,lab_app_tests,welcome}.blood`, `pkg/author/{scaffold,scaffold_tests}.blood`, `pkg/myaku_mcp/{project_ops,project_ops_tests}.blood`, `tests/sdk/`, `tools/creator_proof/` | Route compilation through 13, including the MCP subprocess environment. Keep .14 scheduling separate. Use existing `new --template 2d` and `3d` for minimal entries. Remove checkout-dependent launcher and implicit shell paths from product builds. Keep any separately requested user dev command behind its own explicit boundary. |

**Fast** — `fast pkg/project_build apps/lab && unit pkg/project_build pkg/platform/paths_tests.blood pkg/author/scaffold_tests.blood`.  
**Final** — [Observed] new empty host account, offline with verified pins and **only** declared tools on PATH, no checkout mounted. From an empty directory run `"$CLI" new first --template 2d`, `"$CLI" play first --headless --json` and `"$CLI" play first --frames 3`, then repeat for 3D. Switch the .4 unsupported expectation to mandatory installed live success for **7/7** kits. [Structural] process log shows zero `sh`, `bash`, Python, checkout packager or untrusted PATH invocations by the build path. [Causal] change one rule, see the new result live and headless. Remove the compiler only, verify the creator diagnostic and unchanged prebuilt play. Reinstall it, rebuild and recover success. Record cold vs warm timings.

### Wave 7 · `v0.3.14` — responsive MCP

| Track | Model | Primary Owned Paths | Deliverable |
|---|---|---|---|
| 14a | A | `pkg/myaku_mcp/{live_bridge,live_bridge_tests}.blood`, `+pkg/myaku_mcp/project_worker.blood`, `+pkg/myaku_mcp/project_worker_tests.blood`, `pkg/project_build/` | Bounded worker and cancellation lifecycle, build cache and verified invalidation using .13. Snapshot inputs, release the mutex, build/run in isolation and return a versioned result for revalidation. Preserve live delivery while waiting. |
| 14b | H | `pkg/codemode/{catalog,project_catalog,catalog_tests,runner,runner_tests}.blood`, `pkg/myaku_mcp/{server,mcp_server_tests}.blood` | Derive capability-filtered search, describe and catalog resource from the same policy. Keep mandatory checks on actual dispatch, including list, cached execution and direct invocation. Preserve the full internal and plugin catalogs separately. |
| JA14 after both | A | `pkg/myaku_mcp/{package,project_ops,project_ops_tests,engine_ops,engine_ops_tests,level_ops,level_ops_tests,http_server,stdio}.blood`, `pkg/codemode/{tx,bridge}.blood`, `apps/lab/{commands_s11,commands,main,mcp_bridge,studio_host,studio_host_tests}.blood` | Wire `MyakuProjectVfxEngineHost`, `StudioFullEngineHost`, `MyakuProjectEngineHost`, `MyakuEngineHost` and `StudioEngineHost` consistently. Use .5 commit validation. Never block the tick thread waiting on a worker or hold a world transaction open across unrelated live ticks. |

Before 14a, measure live ticks and child reaping with the controlled stall below in a disposable worktree. Record cold and warm builds separately. For a mixed Code Mode script, retain single-transaction semantics with an isolated snapshot and guarded publish, or reject unsupported mixtures **before** any write. Do not replay Lua side effects to resume. Cancel queued and running work, kill/reap subprocesses, clean up stages and reject late completions. Key builds by resolved paths and bytes, local/transitive sources, lock, compiler and stdlib, SDK, host ABI, flags and target. Key cooked outputs separately by content, cooker and target. No general jobs API.

**Fast** — 14a `unit pkg/myaku_mcp/live_bridge_tests.blood pkg/myaku_mcp/project_worker_tests.blood pkg/project_build`, 14b `fast pkg/codemode pkg/myaku_mcp && unit pkg/codemode/catalog_tests.blood pkg/myaku_mcp/mcp_server_tests.blood`.  
**Final** — [Observed] 116/23 unfiltered core and 3 public tools. Exercise at least read-only, exec-only, writer and plugin views over stdio and live HTTP. A controlled 2-second blocked build at 60 Hz must allow ≥110 ticks and zero stalls over 100 ms on an otherwise healthy idle reference host. Identical repeated input produces a verified hit, all independent build-key mutations miss, a content-only edit invalidates the cook. [Causal] cancel before start, during compile, after smoke, race a save, switch project, expire a deadline and close the bridge. Seven cases, zero stale publications, leaked children, orphaned stages or unauthorized effects. Preserve heartbeat, prior working revision and replay suffix.

### Wave 8 · `v0.3.15` and `v0.3.16` — inspection and strict target loading

| Track | Model | Primary Owned Paths | Deliverable |
|---|---|---|---|
| 15 | X | `apps/lab/{play,capture,capture_output_tests,mcp_bridge}.blood`, `+apps/lab/project_capture.blood`, `+apps/lab/project_capture_tests.blood`, `pkg/myaku_mcp/{artifacts,project_ops,project_ops_tests}.blood`, `pkg/codemode/{project_catalog,runner,runner_tests}.blood` | Reuse the tested .11 presenter and .14 worker for opt-in frame capture on the lab GPU thread. Extend `project.run`, charge the render budget, return resource links with tick and event digests. No second presenter or new MCP operation. |
| 16 | X | `pkg/draw/{shaders,gpu_service,shader6_tests}.blood`, `+pkg/draw/shader_targets.blood`, `+pkg/draw/shader_targets_tests.blood` | Define a logical stage contract using EXP-2 on Metal. Retain target, stage, entry, resource counts, layout version, digest and required groups. Test permuted inventory and compact compatibility. No package consumer changes here. |
| J15 after 15 | X | `pkg/myaku_mcp/{server,mcp_server_tests,live_bridge}.blood`, `pkg/project_build/`, `tools/creator_proof/` | Bind lab-only capture target, thread handoff and resource lifecycle. Test actual installed frame and denied capability before importing 16. |
| J16 after .15 and 16 | X | `tools/cook_shaders.sh`, `shaders/cooked/`, `pkg/draw/{embedded_msl,pipelines,pipelines3d,debug_draw,vfx_overdraw,renderer2d,renderer3d,pbr_renderer3d,style_programs}.blood`, `pkg/platform/{gpu,platform_tests}.blood`, `apps/player/{assets,project_host,main,kit_live,sandbox2d_live,sandbox3d_live,player_tests}.blood`, `apps/lab/{assets,commands_s5,studio_stage}.blood`, `pkg/myaku_mcp/{procgen_ops,procgen_ops_tests}.blood`, `pkg/project_host/`, `tools/build_sdk/` | Emit indices, then wire renderers, assets, SDK and both packers serially. Intersect packaged targets with backend support before resource creation. Regenerate fallback only through the cook. Keep compact indices private to the runtime mapping. |

**.15 Fast** — `fast apps/lab pkg/myaku_mcp && unit pkg/codemode/runner_tests.blood pkg/myaku_mcp/project_ops_tests.blood`, `gpu_unit apps/lab/project_capture_tests.blood`.  
**.15 Final** — [Structural] no capture adapter in I. [Observed] proposed bounds of 1–8 frames per request, ≤1,920×1,080 each, ≤16 MiB total PNG output, ≤36,000 ticks, ≤60 seconds for capture after build, plus existing lower session budgets. PNG links are scoped to the session, evictable and validated on access. Reject traversal, over-budget dimensions/count/time and stale handles. No caller-selected host output path through MCP. Ordinary headless works with GPU unavailable. [Causal] compare capture off/on at identical ticks, exact state/events, same creator-only markers as visible playback. Remove presenter capture capability, get explicit unsupported and zero fallback frames.

**.16 Fast** — `fast pkg/draw && unit pkg/draw/shader6_tests.blood pkg/draw/shader_targets_tests.blood`. J16 runs `bash -n tools/cook_shaders.sh` and `gpu_unit pkg/draw/metal_tests/viewport_tests.blood pkg/platform/gpu6_pbr_tests.blood`.  
**.16 Final** — [Structural] all 94 main and 4 Studio stages accounted for, 25 storage entries, no Studio-only or lab-only group in shipping packs. Map by ID independent of order, reject duplicate ID, inconsistent layout/entry/format, bad digest or empty intersection. Record final binary, pak and embedded-byte sizes independently. [Observed] strict Metal frames from 2D, PBR, generated creator, packaged procedural scene and Studio’s own dev set. [Causal] remove a required blob beyond the original six, corrupt another and substitute wrong-backend bytes with a recomputed outer archive, once per shipping path. All fail before draw with zero disk/embedded fallback. Permuting valid manifest order alone must pass.

### Wave 9 · `v0.3.17` — package and relocate a creator game

| Track | Model | Primary Owned Paths | Deliverable |
|---|---|---|---|
| 17 | X | `pkg/project_build/`, `pkg/author/{content_pack,content_pack_tests,asset_receipt,asset_receipt_tests}.blood`, `pkg/assets/{mpak,assets_tests,cache}.blood`, `+apps/lab/package_game.blood`, `+apps/lab/package_game_tests.blood` | Compose the locked build, explicit host entry, bounded manifest graph, target shaders, receipts and atomic fresh-output assembly. Preserve root-local modules and relative paths. Validate normalization, case, links, duplicate IDs and required dependencies. |
| JA17 after 17 | A | `apps/lab/{main,commands,commands_s5,play,welcome,lab_app_tests}.blood`, `apps/player/{main,assets,project_host,player_tests}.blood`, `pkg/project_host/`, `tools/{creator_proof,shipping_audit}/`, `tests/creator/` | Wire the installed `myaku package DIR --out DIR --verify` command. Have the checkout script exercise that same builder. Package only the game, verified pak, native runtime and required notices. Keep existing generic player lane. |

**Fast** — `fast pkg/project_build apps/lab && unit pkg/project_build apps/lab/package_game_tests.blood pkg/author/content_pack_tests.blood pkg/assets/assets_tests.blood`.  
**Final** — [Structural] R, D including generated code, I and V, no shell packager, source swap or accidental SDK dependency. [Observed] F below, both external projects and all three execution routes, compile and run with frozen pins and offline tools, then run the moved binaries in a second account without those tools. [Causal] remove or corrupt each required PNG, GLB, WAV, shader or scenario in turn, with valid alternate files in the CWD. Require explicit failure before play and no output replacement on failed packaging.

## 7. First Creator Proof (F) — no advance past .17 without this receipt

**Reproducible inputs.** Keep a tiny external 2D game and an adapted 3D `pingpong` fixture pinned to `a34a846c2d13377dd6d1cc5567fcad16018ee090`. Capture an authorized immutable source bundle plus digest in private test storage, including the translation from its `game/` workspace member to a root contract. Pin the adapter separately. Never read a developer’s sibling directory in CI or modify the upstream game. Retain only rights-cleared minimal fixture inputs. Missing bundle = blocked proof. Cover the camera aim in `game/src/main.blood` and future-affecting fields in `game/src/sim.blood` (phase, serve, hand, spin, hitstop, cooldown and buffered swing). Include genuine creator PNG, GLB and WAV with distinctive visible/audible markers. No official assets. Flip each listed future-affecting field alone, require an immediate mismatch, then restore the original digest.

**Proposed controlled workload.** Both fixtures declare `proof` with seed **8731**, 240 ticks at 60 Hz, interior checkpoint **96**, first aimed hit at **120**, release in the same tick, custom bit 31, look/wheel/triggers and one creator cue. Capture a real mouse shot once and retain the canonical resolved tape. Store the factual event IDs, expected score delta, style region, audio onset and cue count with the fixture. Hash every future-affecting value before presentation. Compare serialized u64s losslessly, including ordered `(tick, seq, kind, subject, value)` and checkpoint bytes. Use bounded **test-fixture** per-tick assertions against an independent expected stream and a cumulative digest in the ordinary player report. The lab comparator saves the detailed rows and first mismatch. Never ship a trace writer, frame dumper or arbitrary inspection endpoint.

Run the following per fixture and variant from a fresh install outside the checkout. `CLI` is the absolute installed CLI, `GAME` the staged project, `NAME` the manifest-derived executable filename, `OUT` and `MOVED` fresh absolute paths, `EMPTY` an empty foreign CWD, `E` a unique evidence folder per trial. These are post-.17 commands. The external Blood test driver prepares the fixture inputs and validates the MCP response, including JSON-RPC errors and the `ok` field. It supplies a trusted **test** session. No edits via MCP during replay.

```bash
"$CLI" play "$GAME" --headless --scenario proof --json > "$E/cli.json"
"$CLI" mcp --stdio --workspace "$GAME" --allow-writes > "$E/mcp.jsonl" <<'RPC'
{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"creator-proof","version":"1"}}}
{"jsonrpc":"2.0","method":"notifications/initialized"}
{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"execute","arguments":{"language":"lua","commit":false,"dry_run":true,"code":"return myaku.project.run({scenario='proof'})"}}}
RPC
"$CLI" play "$GAME" --capture "$E/frames" --scenario proof --stride 60
"$CLI" package "$GAME" --out "$OUT" --verify
mv "$OUT" "$MOVED"
# Transfer only MOVED to the clean runtime account before executing the following two lines.
(cd "$EMPTY" && "$MOVED/$NAME" --strict-pak --headless --scenario proof --json) > "$E/player.json"
(cd "$EMPTY" && "$MOVED/$NAME" --strict-pak --frames 120) > "$E/live.log" 2>&1
```

[Observed] Also launch visibly without `--frames` (the current flag can hide the window). Exercise the real input route, then the fixture’s controlled replay mode using the same presenter. Save external window images, output loopback PCM and a short clip. Confirm active GLB geometry, PNG texture, custom UI and cue waveform, no substituted HUD, duplicate or startup sound. For controlled solids and IDs require exact interior pixels, for shaded interiors ≤2/255 per channel on ≥99% of a fixed mask, exclude only declared edge pixels. Require one matched cue per expected occurrence and zero extras. Account for measured device delay separately from mixer sample placement.

[Causal] Run base A, one gameplay edit B (e.g. hit reward +7) and style-only C from B. **2 projects × 3 variants × 3 hosts = 18 reports**, all 240 authoritative ticks and all 144 restored suffix ticks per report verified, 0 unexplained deltas. A/B agree through tick 119 and diverge at the asserted reward. B/C match every authoritative bit and cue while ≥10% of the designated style patch changes by ≥16/255. Vary mouse aim alone to trigger a miss, and mute only the cue to remove its waveform. Run a broken edit and verify the previous working binary and files survive. Submit a linked evidence index with exact binaries, lock and pack digests, first-difference reports, frames and PCM. No checkout, compiler, SDK, source assets, network or development environment on the final runtime machine.

---
## 8. Phase 4 execution blueprint · W10–W28

**Entry** — Freeze the .17 SHA and F receipts. Reconcile each path against that tree, refresh producer/consumer edges and split out only proven-independent work. Each row below is **one serial wave**, dependent on the previous row, with the section 5 release desk, hardening and final gates. No parallel edits to platform manifests, shader registry, package closures or workflows. Parallel test machines consume the same immutable inputs. Retain the distinction between native headless, device smoke, shipping player and full creator distribution when promoting checks.

**Prototype gate** — Require the named EXP result on the new pin. For unproved feel, image or performance work, make one throwaway worktree per question **before** expanding that row into a production plan. In particular test first-use pipelines (.22), post/HUD composition (.23), tangent-split silhouettes (.25), scaling/occlusion (.26–.27), audio under stalls (.28) and Deck pacing (.31) with the same fixed inputs as the row. Return a trace, comparison image, short clip or benchmark with baseline and controlled change. Show Kevin the evidence, settle device-specific budgets and port only proven behavior. No merging a probe. A failed row pivots or stays closed. Numeric thresholds beyond the approved roadmap are proposed acceptance criteria, never measured results.

### 3-OS core runtime

| Wave / tag | Model | Primary Owned Paths | Fast inner-loop commands | Final release gates |
|---|---|---|---|---|
| W10 · `v0.3.18` | A | `+tools/replay_matrix/`, `pkg/project/`, `pkg/phys2/{determinism,combat2d,triggers_combat_tests}.blood`, `pkg/phys3/{determinism,combat3d,combat3d_tests}.blood`, `tests/creator/` | `fast tools/replay_matrix pkg/project`, `unit pkg/phys2/triggers_combat_tests.blood pkg/phys3/combat3d_tests.blood` | EXP-1/3/4 and EXP-5’s Mac reference. [Structural] forced D, three required native jobs, identical source, scalar/FP settings, content, seed, rate and input bytes. [Observed] D2 Mac arm64 + Linux x64 + Windows x64, two runs each, phys2/3, f64 combat, both external fixtures. Zero mismatched ticks, ordered occurrences or D3 suffixes. [Causal] flip one input on one runner, identify first differing tick, undo and match. No GPU prerequisite. |
| W11 · `v0.3.19` | A | `pkg/platform/{package,gpu,window,sdl_raw,platform_tests}.blood`, `pkg/draw/{gpu_service,shaders,pipelines}.blood`, `apps/player/`, `tools/cook_shaders.sh`, `shaders/cooked/`, `+tools/linux/` | `fast pkg/platform pkg/draw`, `unit pkg/draw/shader_targets_tests.blood`, `bash -n tools/cook_shaders.sh` | EXP-2/4. [Structural] `linux: Link`, unshifted SPIR-V, 98 baseline records including 25 storage stages, separate Studio set. [Observed] unpack dev tarball in clean home, real Vulkan validation + strict 2D, PBR and creator readbacks, 0 layer errors. [Causal] minimize, resume and lose display 10 times each. No acquisition before real `has_drawable`, including before `or_requested`. Recover visible output or explicitly report unsupported device loss. |
| W12 · `v0.3.20` | A | `pkg/platform/{package,gpu,window,input,gamepad,audio,sdl_raw,platform_tests}.blood`, `pkg/platform/durable/{package,sync}.blood`, `pkg/draw/{gpu_service,shaders,pipelines}.blood`, `apps/player/`, `tools/cook_shaders.sh`, `shaders/cooked/`, `+tools/windows/` | `fast pkg/platform pkg/draw`, `unit pkg/platform/window_seats_tests.blood pkg/draw/shader_targets_tests.blood` | EXP-2/3. [Structural] `windows: Link`, actual x64 `SDL3.dll` path, CRT audit, DXIL validation 98/98. [Observed] WARP **and** physical D3D12, 0 debug errors, strict readbacks, controller, 100/150/200% DPI and resize. Publish measured OS/CPU/feature floor. [Causal] remove audio device, require successful silent startup. Wrong DLL or unsupported adapter fails explicitly. Guard POSIX-only imports and return `.Unsupported` for durable slots pending .21. |
| W13 · `v0.3.21` | A | `pkg/platform/durable/{package,sync,sync_tests}.blood`, `pkg/save/{atomic_io,atomic_io_tests}.blood` | `fast pkg/platform/durable pkg/save`, `unit pkg/platform/durable/sync_tests.blood pkg/save/atomic_io_tests.blood` | EXP-3. [Structural] one portable commit behind `platform.durable`, same-volume, checked flush/close, write-through replace, verified backup and restore. Preserve POSIX barriers. [Causal] 12 cuts × 2 corruption modes = 24/24 valid old/new recoveries per target, plus first create, sharing denial, Unicode, failed replacement and interrupted restore. [Observed] test reboot/storage semantics on named volumes, publish limits separately from process-kill results. |

### Creator rendering, assets, 2D, UI, audio and faults

Use the section 7 visual masks on Metal, Vulkan and D3D12. New stages extend the reviewed index. Preserve coverage of the 94+4 baseline, with separate group counts for any additions. Extend the SDK and pack verifier in the serial join for every new format.

| Wave / tag | Model | Primary Owned Paths | Fast inner-loop commands | Final release gates |
|---|---|---|---|---|
| W14 · `v0.3.22` | X | `+tools/material_cook/`, `tools/cook_shaders.sh`, `shaders/src/`, `pkg/draw/{shaders,pipelines,pbr_assets,pbr_renderer3d,telemetry,shader6_tests}.blood`, `pkg/project_build/` | `fast tools/material_cook pkg/draw`, `unit tools/material_cook pkg/draw/shader6_tests.blood` | EXP-2. [Structural] versioned offline HLSL ABI, reflect per permutation against existing 10 samplers/3 UBOs for PBR, audit style variants independently. Reject bad slots/offsets at cook. [Observed] one creator pack on 3/3 backends, 0 creations after prewarm, frame budget passes. [Causal] one parameter and one texture edit independently change only the intended patch. |
| W15 · `v0.3.23` | X | `pkg/draw/{pbr_renderer3d,post,style_post,pbr_present,post_tests}.blood`, `pkg/platform/gpu6_post_tests.blood`, `pkg/draw/metal_tests/viewport_tests.blood`, `pkg/project_host/` | `unit pkg/draw/post_tests.blood`, `gpu_unit pkg/platform/gpu6_post_tests.blood` | [Structural] explicit color space, format, extent, pre-HUD point and distinct read/write textures. Retain `before_hud` grid semantics. [Observed] default, styled, bypass, scaled and captured output agree. [Causal] toggle one post pass, predicted scene change, 0 native HUD pixel changes, exact identity when disabled. |
| W16 · `v0.3.24` | X | `pkg/gltf/`, `pkg/draw/{gltf_import,gltf_scene,gltf_scene_tests}.blood`, `pkg/author/{content_pack,content_pack_tests}.blood`, `pkg/project_build/` | `fast pkg/gltf pkg/project_build`, `unit pkg/gltf pkg/draw/gltf_scene_tests.blood pkg/author/content_pack_tests.blood` | [Structural] contained relative `.gltf` buffers/images, canonical case and byte caps per file and aggregate, named extension diagnostics. [Observed] strict relocated external scene and GLB reference retain vertex colors. [Causal] missing, oversized, escaping, case-colliding, linked or unsupported-required inputs fail 6/6. |
| W17 · `v0.3.25` | X | `pkg/gltf/`, `pkg/draw/{gltf_import,gltf_scene_tests,skinned3d,pbr_renderer3d}.blood`, `pkg/motion/clip.blood`, `pkg/mikktspace/`, `pkg/platform/gpu6_pbr_tests.blood`, `shaders/src/` | `unit pkg/mikktspace/tangents_tests.blood pkg/draw/gltf_scene_tests.blood`, `gpu_unit pkg/platform/gpu6_pbr_tests.blood` | [Structural] one documented skinned profile, preserve remapping across tangent splits and joint sorting. [Observed] defaults and animated deltas at 0, 0.5, 1 × lit/shadow/depth/128×72 ID, 12/12 masks per backend versus CPU reference. [Causal] change one weight, predicted silhouette in all four passes. Reject unsupported permutations. |
| W18 · `v0.3.26` | X | `pkg/{anim2,project_host}/`, `pkg/draw/{batch2d,camera2d,renderer2d,draw2d_tests}.blood`, `pkg/platform/window.blood` | `unit pkg/anim2/doc_tests.blood pkg/draw/draw2d_tests.blood` | [Observed] exact integer texel blocks at 1×, 2× and 3× with letterboxing, animated creator atlas, native UI. Preserve flat and lit paths. [Causal] resize and change DPI, 0 missed interior round trips, 0 bar clicks delivered. Define below-minimum behavior, no v1 schema change. |
| W19 · `v0.3.27` | A | `pkg/gameui/{state,types,gameui_tests}.blood`, `apps/player/sandbox2d_view.blood`, `pkg/draw/{renderer2d,pbr_renderer3d,draw2d_tests}.blood` | `unit pkg/gameui/gameui_tests.blood pkg/draw/draw2d_tests.blood` | [Structural] preserve stable Z and clip order across `push_ui`, `prepare_overlay` and `draw_overlay`. [Observed] 2D and 3D, 0 occluded glyph pixels, hit winner equals front control. [Causal] reverse two layers then dismiss two nested modals. Verify pixel, hit and focus restoration in order. |
| W20 · `v0.3.28` | A | `pkg/audio/{mixer,sink,reconcile,safety_tests}.blood`, `pkg/platform/audio.blood`, `pkg/project_host/` | `fast pkg/audio pkg/platform`, `unit pkg/audio/safety_tests.blood pkg/audio/reconcile_tests.blood` | [Structural] one Blood producer, bounded sample queue, zero warmed allocations. No foreign callback, decoding or I/O in the mixer. Fence retiring banks until consumers release them. [Causal] inject ten 100 ms render stalls during 48 kHz playback, compare against unstalled output. [Observed] 0 underruns or duplicate cues, no queue growth beyond cap, p95 added latency for already-issued events ≤1 block (256 frames). Report input-to-output separately, including delayed simulation. Unplug and shut down 10 times without deadlocks or access after close. |
| W21 · `v0.3.29` | A | `apps/player/{main,project_host,player_tests}.blood`, `+apps/player/fault_ring.blood`, `pkg/project_host/`, `pkg/lab/{qa_tape,qa_replay,qa_tests}.blood` | `unit apps/player/player_tests.blood pkg/lab/qa_tests.blood` | [Structural] disabled by default, opt-in ≤600 ticks and ≤1 MiB, resolved gameplay input, build/content IDs, seed and valid checkpoint reference only. No free text, secrets or full traces. [Causal] force wraparound and one supported fault, reproduce same tick in lab, remove injection and recover. Wrong content or stale checkpoint fails closed. [Observed] 0 writes when off, I on both roots. |

### Distribution and promotion

Both install tiers and F become required on each advertised creator host. Test with a fresh account, foreign working directory, restricted PATH, no checkout and a separate compiler-free runtime account. Signing, entitlements, submission and promotion belong to protected jobs with explicit release authority. No private keys in logs, projects or build artifacts.

| Wave / tag | Model | Primary Owned Paths | Fast inner-loop commands | Final release gates |
|---|---|---|---|---|
| W22 · `v0.3.30` | X | `tools/linux/`, `pkg/platform/{package,paths,paths_tests}.blood`, `pkg/project_build/`, `tools/build_sdk/` | `fast pkg/project_build tools/build_sdk`, `unit pkg/platform/paths_tests.blood pkg/project_build` | EXP-4. [Structural] signed/checksummed AppImage, documented loader and library allowlist, 0 host search paths. [Observed] run CLI, Studio, build, play and package on clean Linux x64. [Causal] clear developer paths, relocate, repeat offline with the same pins. |
| W23 · `v0.3.31` | A | `tools/linux/`, `pkg/platform/{paths,input,gamepad,window}.blood`, `pkg/observe/{ui_audit,ui_access_tests}.blood` | `unit pkg/observe/ui_access_tests.blood pkg/platform/window_seats_tests.blood` | EXP-4. [Observed] real sniper depot and Deck 1280×800, actual SDL path, no text below 9 px or targets below 24 px on audited screens, full controller route, per-user saves and measured frame pacing. [Causal] 10 suspend/resume cycles, no lost save or stuck control. Hardware proof is separate from Valve certification. |
| W24 · `v0.3.32` | X | `tools/windows/`, `pkg/platform/{package,paths,paths_tests}.blood`, `pkg/project_build/`, `tools/build_sdk/` | `fast pkg/project_build tools/build_sdk`, `unit pkg/platform/paths_tests.blood pkg/project_build` | EXP-3. [Structural] verify Authenticode and PE headers/imports of all applicable payloads, detached digest for archive. CLI console including MCP stdio, Studio/player GUI. Enforce section 3 CRT decision. [Observed] ZIP/installer on clean Windows 10 and 11, no compiler for prebuilt play. [Causal] altered signed executable rejected. |
| W25 · `v0.3.33` | A | `pkg/platform/package.blood`, `tools/build_sdk/`, `+tools/macos/` plus release desk | `bash -n tools/package_release.sh && bash -n tools/package_dist.sh`, `unit tools/build_sdk` | EXP-5. [Structural] `lipo -verify_arch arm64 x86_64` for every executable and bundled framework binary from pinned SDL XCFramework, verify both load paths and deployment floors. [Observed] arm64, Rosetta and native Intel per-tick parity. Separate physical Intel GPU and compiler-host results, publish support matrix. Missing evidence blocks the affected claim. |
| W26 · `v0.3.34` | X | `tools/macos/`, `pkg/platform/{paths,paths_tests}.blood` plus release desk | `sh -n install.sh && sh -n tools/test_install.sh`, `unit pkg/platform/paths_tests.blood` | EXP-5. [Structural] inside-out Developer ID signing, hardened runtime, notarize and staple Universal app and DMG, verify each signature and ticket. [Observed] `codesign --verify --strict`, `xcrun stapler validate` and `spctl --assess` on applicable objects, synthetic quarantine, offline mount, foreign-CWD launch and bundled framework resolution. [Causal] damaged bundle rejected. |
| W27 · `v0.3.35` | A | `+tools/promotion/`, `tools/{linux,windows,macos}/` plus release desk | `fast tools/promotion && unit tools/promotion`, `actionlint .github/workflows/{ci,release}.yml` | [Structural] one unpublished `workflow_dispatch` rehearsal at .35, all three build/sign/attest jobs tied to one SHA, digest manifest and run ID. [Observed] install, upgrade, rollback, .3 fixture migration and F. [Causal] wrong SHA, missing credential, denied notarization, missing target, changed byte and premature promotion independently blocked 6/6. |
| W28 · `v0.4.0` | A | `tools/promotion/` plus release desk **before freeze only** | `unit tools/promotion`, `actionlint .github/workflows/{ci,release}.yml` | [Structural] fresh candidate with final 0.4.0 identity, D forced, immutable attestations. [Observed] full R/I/V/F and D2, all supported hardware, clean installs, recovery and ≥72 continuous hours on the same exact bytes. Compare published downloads byte-for-byte. No rebuild on tag. |

Provision a pinned `actionlint` for the two workflow checks. Treat signed installer payloads and their enclosing archives as distinct bytes. The promotion verifier checks the digest of **each** artifact against the immutable run manifest, independent of its file name.

---

## 9. Launch cut and handoff

1. **Protect the creator path.** Keep the real presenter and sound path, strict packs, D2, v1 compatibility, both isolation roots, durable saves, native hardware and trust gates. If time tightens, move optional extended glTF, morphs, richer stock UI or the dedicated audio worker behind launch first. Preserve the working baseline for every deferred feature. Record the dependency impact, revised consecutive tag map and support limits. Re-pin before dispatch. Never call a skipped gate green.
2. **Freeze before dispatch.** Replace `push`-tag rebuild behavior for launch with an unpublished build keyed to a protected full commit and final version. Use a fresh `v0.4.0` run even after a green .35 rehearsal. Record checksums, source/lock/compiler/store IDs, platform and signing identities, build/symbol IDs, notices, SDK/ABI IDs, hardware and attestations. Use a separate promote-only job accepting that immutable run ID and SHA. Never resolve “latest”, rebuild, re-sign, re-staple, re-zip or amend metadata after the freeze.
3. **Soak and promote.** Start the ≥72-hour clock only after complete attestation and acceptance gates. Exercise each desktop’s real candidate in repeated launch, play, save/restore, replay, suspend and package cycles. Record at least hourly health and digest checks. Require zero unexplained divergence, crashes, isolation failures, save loss or unaccounted monitoring gaps. Any changed bytes reset all targets and the clock. A failed gate blocks promotion. Verify evidence again, tag the same commit only with authority, publish the exact files, compare downloaded SHA-256 values and retain a verified rollback set. Publish host vs player support floors, hardware p50/p95/p99, known omissions, migration chain and 0.4.x compatibility rules covering locks, saves, input, shader ABI and replay.
4. **Hand off at the verified launch SHA.** Keep `tools/export_web.sh` and `tools/export_web3d.sh` green and isolated. Re-plan each following capability on its verified predecessor. No desktop launch dependency on experimental Web or multiplayer work.

| Phase 5 order | Minimum handoff proof |
|---|---|
| `v0.4.1` → `v0.4.2` | Pure v2 Wasm project, non-default replay and declared tier, reject native-only dependencies. Then packed 2D sprites, fitted canvas, input/resize, device-loss and readback. |
| `v0.4.3` → `v0.4.4` → `v0.4.5` | Activated bounded browser audio, jitter and resume without mandatory shared memory. Then offline-translated material/PBR reflection, depth and image tests. Then async persistence, missing storage, quota failures, host-independent export and browser matrix. |
| `v0.4.6` → `v0.4.7` → `v0.4.8` | Two-seat authoritative `MemoryNet`, versioned input, bounded state and Tear replay. Then optional prebuilt flat GNS through Blood FFI only in `pkg/platform/`, explicit failure with zero silent UDP downgrade. Then narrow two-player WAN proof with link-cut recovery and replay. No implied relay, general replication, rollback or browser networking. |

Further cooking, streaming, physics scale, typography, Studio parity and ecosystem work need measured demand from external games. Do not reserve tags or create official packs here.

## Measured

### Track 0 Feasibility Probes (disposable worktrees off `e04f66d81118b9150bbdbff5b3ff50ebe56865df`)

- **EXP-1 (Blood `0.0.26` migration & Git subpath probe)** — Host: macOS 26.6.2 `arm64` (Apple M5 Pro). Evidence: `/var/folders/23/_zgn50m121v294crqv39rljm0000gn/T/myaku-exp-1.IMja4t` (`migration.patch` SHA-256 `d82ee4f858b08dc80196f6e006832086ce146c603e96fcf246aa13de2b512a45`, 26 files).
  - **[Structural]** Verified official Blood `0.0.26` (`#26b18274`, store vintage `#33f2e756`); global default remained `0.0.25`. Resolved 9 removed `std.bytes.Writer` sites, undeclared deps, audio capability changes, FFI root classification (`#8271`), scalar-view ownership, and borrow conflicts. Confirmed `LOCAL_TOOLCHAIN` hashes into `myaku.lock` (`bounce`: `e96c3273…` → `19df587b…`).
  - **[Observed]** `blood check --frozen`, `blood lint --frozen`, 185/185 targeted native tests, 37/37 additional tests, and 7/7 generated starter kits passed (total 33.27s; exact `v0.3.3` state hashes preserved across all 7 kits).
  - **[Causal]** Git subpath qualification **FAIL** on the primary migrated graph (Blood reserves `core` for fetched packages; MCP strict env rejects transitive local Git URLs; shipping generator omits Git deps). Adapted fixture passed offline/tamper/split-revision/capability checks (`10680463959027372374` → `8448148552059782965` on dep edit, restored on undo) but failed MCP strict env and shipping generator. **Decision for `.12`:** keep digest-verified materialized SDK closure.
- **EXP-2 (Shader cooking, SPIR-V reflection & Metal draw)** — Host: macOS 26.6.2 `arm64` (Apple M5 Pro; `glslang` 11:16.7.0, `spirv-val` v2026.5, `spirv-cross` 1.4.370.0; `dxc` absent). Evidence: `/private/var/folders/23/_zgn50m121v294crqv39rljm0000gn/T/myaku-exp-2.sRl46d`.
  - **[Structural]** 98/98 MSL + 98/98 SPIR-V (`spirv-val --target-env vulkan1.0`) cooked & reflected with 0 errors and 0 layout diffs; 25/25 storage-buffer vertex stages and `pbr3d.frag` (10 samplers / 3 UBOs) verified; confirmed `--shift-ssbo-binding` is MSL-only (`spirv-val` accepts shifted SSBOs, so reflection checks enforce set 0 binding 0 on SPIR-V).
  - **[Observed]** 98/98 disk-loaded `.metal` stages compiled via `SDL_CreateGPUShader` under `MTL_DEBUG_LAYER=1` (0 validation errors).
  - **[Causal]** Uniform-lane (+16/16 Q1 pixels, 0 other), single-bone (+29.72 px centroid shift), PBR lit/dim (RMSE 90.84), Studio overlay readbacks, and 4/4 pre-GPU reflection negative controls rejected. **Pending:** DXIL (`dxc`) and Vulkan/D3D12 hardware draw.
- **EXP-5 (Universal macOS cross-compile, SDL3 XCFramework & Rosetta parity)** — Host: macOS 26.6.2 `arm64` (Apple M5 Pro, Rosetta `x86_64`). Evidence: `/private/var/folders/23/_zgn50m121v294crqv39rljm0000gn/T/myaku-exp-5.Cx0KDM`.
  - **[Structural]** Verified official `SDL3-3.4.22.dmg` (`9f5e89a9…`) Universal `SDL3.xcframework` (`e044f364…`). Both Blood `0.0.25` and `0.0.26` compiled `--target x86_64-apple-darwin` → `x86_64-apple-macosx15.0` and linked `@rpath/SDL3.framework/Versions/A/SDL3` (`LC_RPATH @executable_path`) via a `BLOOD_CC` `-F` wrapper (Blood rejects absolute `-F` in `package.blood`). `lipo FILE -verify_arch arm64 x86_64` passed on all 5 Universal binaries.
  - **[Observed]** Both slices loaded SDL `3004022`; `arm64`, Rosetta `x86_64`, `0.0.25`, and `0.0.26` produced byte-identical 1,000-tick `phys2`+`phys3` + 500 restored suffix traces (`584c3fa9…`, `cmp` exit 0, 172/172 digest checks).
  - **[Causal]** Single 2D impulse change diverged at tick 641 (3D hashes unchanged); undo restored byte-identical output. **Pending:** physical Intel Mac execution, Developer ID signing dry run (0 local identities), and authenticated `notarytool` history.
- **EXP-3 (Windows x64) & EXP-4 (Linux x64 / Steam Runtime)** — **Pending** reachable Windows/Linux runners (`Thor` unreachable during Wave 0).

### Wave 0 · `v0.3.4` (`24f70b1957e1f1501aba997149c351d48391b9e5` → `63cdf70e43c6c629d391beafb7984652cde15ef3`, `ready_for_release`, unpushed/untagged)

- **Environment:** macOS 26.6.2 `arm64` (Apple M5 Pro, 18 cores, 24 GB RAM), Blood `0.0.26 (#26b18274, store vintage #33f2e756)` (global default retained at `0.0.25`), SDL3 `3.4.22`. Evidence dir: `/var/folders/23/_zgn50m121v294crqv39rljm0000gn/T/myaku-v034-gate.8CkBiJ` (`BLOOD_NO_VERDICT_CACHE=1`, isolated `BLOOD_DB` and `BLOOD_PKG_CACHE`).
- **Cross-family hardening:** 2 rounds completed (`codex:gpt-6.3-astra @high` local worktree + `claudeAgent:claude-opus-5-6 @high` on linked `MacBook Pro (2)`). Round 1 found 2 Blockers / 9 Majors (all closed in `c6ac0fa`); Round 2 caught Linux `LIBRARY_PATH`/`LD_LIBRARY_PATH`/`PKG_CONFIG_PATH` allowlist omission in `tools/compat` and `v0.3.3 -> v0.3.4` source-project upgrade recipe gap (closed in `edfb418`); final full gate caught generated-starter `silent_catch` lint warning under `0.0.26` (closed in `63cdf70`). 0 Blockers / 0 Majors remain.
- **[Structural]**
  - Frozen `v0.3.3` compatibility corpus captured under `BLOOD_TOOLCHAIN=0.0.25` from `e04f66d81118b9150bbdbff5b3ff50ebe56865df` before migration, installed read-only at `tests/compat/v033/` (88 files, `SHA256SUMS.txt` SHA-256 `4896804f0786a2c9bbf417efb136adec304155bff4260f3965d624cc10d21e81`, verified 88/88).
  - `ENGINE_VERSION == "0.3.4"`; `blood pkg fetch` (`21 verified dependencies`), `blood check --frozen` (`ok`), `blood lint --frozen` (`ok: 0 lint findings`), `git diff --check` clean, `package.lock`/`starters/playable.lock`/`workspace.blood` clean (`git diff --exit-code`).
  - Forced Gate `D` (`tools/audit_determinism.sh --binary "$E/player/myaku-player"`): `0` forbidden libm transcendental imports; strict IEEE-754 IR verified across `218` `apps/player` shards, `278` `apps/lab` shards (with `phys2`, `phys3`, `phys2.verify_fp_env`, `phys3.verify_fp_env` independently confirmed), and `31` pinned `--frozen` canary shards; `0` forbidden sim primitives.
  - Gate `I` (`tools/package_release.sh --verify`): passed for stock `myaku-player` and compiled custom game (`player -> gameui -> ui.authority` positive control; `0` lab/MCP/Lua/Studio/`compat_tool` deps, symbols, or strings).
- **[Observed]**
  - Full native release test suite (`MYAKU_VFX_CAPTURE="$E/vfx" MTL_DEBUG_LAYER=1 blood test --frozen --engine native --all-reaching --release --skip-tag fuzz --timeout 240`): **4,049 / 4,049 passed** (0 failed, 0 skipped, 0 refused; 7 VFX capture PNGs written under `$E/vfx`).
  - VM fuzz suite (`blood test --frozen --engine vm --tag fuzz --timeout 120`): **7 / 7 passed**.
  - Web suites & exports: `blood test --frozen apps/web apps/web3d` **42 / 42 passed**; `node apps/web/runtime/player_tests.mjs` passed; `export_web.sh` & `export_web3d.sh` passed; `cmp` on `myaku-web3d-player.mjs` passed; `sh tools/test_install.sh` passed.
  - Distribution verification (`MTL_DEBUG_LAYER=1 bash tools/package_dist.sh --version 0.3.4 --verify --out "$E/dist"`): passed (117.10s). Artifacts: `myaku-v0.3.4-macos-arm64.tar.gz` (40M, SHA-256 `c3fa47716cee6bdd82d6fcad35075fd0b295d4bcdf2facc1aff76cdaeeaee497`), `myaku-v0.3.4-macos-arm64.mcpb` (29M, SHA-256 `89be035ccdc543cc272b2b17bdf6a1ff39d2ae5c9d84060a618a7d01df66a4b4`). Verified all 7 generated kits (`blood pkg fetch`/`check`/`lint`/`build`/`run`), 3-way `myaku play --headless --json` parity, installed `installed_host_unavailable` with zero fallback, checkout live 2D/3D (`presented=[1-3]`), installed compiler-free prebuilt play (`PATH=/usr/bin:/bin`, `presented=[1-3]`), Studio screenshots, and live Metal `.mcpb` (`116` unique built-in ops, `23` namespaces, `3` tools).
  - Gate `V` (`blood run --frozen tools/compat -- --reference tests/compat/v033 --all-kits`): **PASS** (`kits=7 scenarios=42 codecs=21`, exercising actual generated `StarterGame` binaries + test-only `compat_obs` adapter; 0 differing ticks, events, raw checkpoints, raw save slots, CLI digests, or codec bytes).
  - Empirical `v0.3.3 -> v0.3.4` source-project upgrade recipe (`docs/cheatsheet.md`): verified on archived `e04f66d` `topdown2d` (`state_hash=10984360919428752089`, `ticks=566`) and `cozy3d` (`state_hash=804269062487478143`, `ticks=256`).
- **[Causal]**
  - Gate `V` single-field mutation negative control (`--kit toy2d --mutate-tick 10`): failed with `rc=1` and `toy2d/play (primary): first mismatch at tick 10: state_hash expected 11813284255460620755, got 13040664369626119634`.
  - `package_release.sh --verify` custom game `apply_custom_rules` mutation changed `state_hash` and emitted `custom_spark` strictly from `.mpak`; symlink escape rejected; `package_dist.sh --verify` tampered sibling `assets.mpak` rejected with exit `3`.
  - `tools/should_run_determinism.sh` verified across 6 synthetic PR scenarios (docs-only skip, forced `0.3.4`, 5,000-file huge PR with `pkg/phys2/game.blood`, version-only `manifest.blood`, 3,500-line non-version `manifest.blood`, root `package.blood`).

### Wave 1 · `v0.3.5` (`f15d1d442ef177fc37f8bce27477fe69a2a099e8` → `b56ae0c18fff8062935ba8102108eb1292a10f0a`, `ready_for_release`, unpushed/untagged)

- **Scope & tracks:** Track `05` (`codex:gpt-6.3-astra @high`, branch `wave-1-track-05-unified-write-policy` at `b5fe0d73fddff82bf30bda9938cb11ea3ef097a5`, 15 owned files in `pkg/codemode/` and `pkg/myaku_mcp/`, strict disjoint ownership verified against sibling Track `06`), integrated + version bumped to `0.3.5` at `9db4e8041e3533448354210355b6c4cb7b6be070`.
- **Environment:** macOS 26.6.2 `arm64` (Apple M5 Pro), Blood `0.0.26 (#26b18274, store vintage #33f2e756)`, SDL3 `3.4.22`. Evidence dir: `/var/folders/23/_zgn50m121v294crqv39rljm0000gn/T/myaku-v035-gate.1R4Avx` (`BLOOD_NO_VERDICT_CACHE=1`, isolated `BLOOD_DB` and `BLOOD_PKG_CACHE`).
- **Cross-family hardening (2 rounds, author was Astra so reviewed by Opus 5.6 + Gemini Helium):**
  - Round 1 (`claudeAgent:claude-opus-5-6 @high` on linked `MacBook Pro (2)` + `antigravity:gemini-helium @high` local worktree): 0 Blockers, 4 Majors (Opus M1 concurrent edit wedging `pending.json`, Opus M2 unjournaled enclosing Lua script rollback, Helium M1 `rollback_verified: true` reported while `pending.json` remained on disk, Helium M2 pending journal ignored on read-only/dry-run/verify/blood-reload paths & dangling symlink blind spot) — all 4 closed in `8aae2730a5819bcc858fd433dfc52ba2b3b01085`.
  - Round 2: Gemini Helium `APPROVE` (0 Blockers, 0 Majors); Opus 5.6 confirmed all 4 Round 1 Majors closed and caught 1 regression Major (`N1`: collapsing repeated `project.apply` writes across an intervening external edit `A->B`, external `E`, `E->D` plus strict newest-first ordering across mixed writes) — closed with causal regression tests + moved-workspace recovery test in `b56ae0c18fff8062935ba8102108eb1292a10f0a`. 0 Blockers / 0 Majors remain.
- **[Structural]**
  - Unified `WritePolicy` and `project_will_write` across `execute_schema()`, `ExecuteRequest`, `ExecuteArgs`, `project_catalog.blood`, `runner.blood`, `tx.blood`, `project_ops.blood`, and `engine_ops.blood` (`reload_module`); omitted inner `dry_run` defaults to `true` (stage-only).
  - `ENGINE_VERSION == "0.3.5"`; `blood pkg fetch` (`21 verified dependencies`), `blood check --frozen` (`ok`), `blood lint --frozen` (`ok: 0 lint findings`), `git diff --check` clean, lockfiles clean (`git diff --exit-code`).
  - Forced Gate `D` (`tools/audit_determinism.sh --binary "$E/player/myaku-player"`): PASS (`72.10s`, `0` forbidden libm imports, `218` player / `278` lab / `31` pinned canary shards, independent `phys2`/`phys3`/`verify_fp_env`).
  - Gate `I` (`tools/package_release.sh --verify`): PASS (`53.94s`).
- **[Observed]**
  - Full 81-case `execute` authorization matrix verified (`36` staged, `44` refused, `1` published — only trusted writer with inner `dry_run=false`, outer `dry_run=false`, `commit=true` publishes; malformed booleans and unauthorized native `list`/`run`/dry-run rejected).
  - Full native release test suite (`MYAKU_VFX_CAPTURE="$E/vfx" MTL_DEBUG_LAYER=1`): **4,069 / 4,069 passed** (0 failed, 0 skipped, 0 refused, `352.61s`).
  - VM fuzz suite: **7 / 7 passed** (`17.18s`). Web tests & exports: **42 / 42 passed** + Node + Wasm exports + `cmp` + `test_install.sh` (`65.01s`).
  - Distribution verification (`package_dist.sh --version 0.3.5 --verify`): PASS (`156.90s`). Artifacts: `myaku-v0.3.5-macos-arm64.tar.gz` (40M, SHA-256 `c0f6d7fc38e17c7b03f11eafcc094b52d706f3b6a5f93ab3b645bb24e3d0cc1b`), `myaku-v0.3.5-macos-arm64.mcpb` (29M, SHA-256 `b05a482ce6fb3fefc459d75c70a2cd06b7b27a8e232001f7b24d20fc29a9e53b`).
  - Gate `V` (`tools/compat --reference tests/compat/v033 --all-kits`): **PASS** (`kits=7 scenarios=42 codecs=21`, `43.39s`).
- **[Causal]**
  - All Track 05 + hardening causal suites verified: file mutation during smoke, revision conflict, injected write-2 failure (both orders), concurrent external edit on write-2 (restores write-1, preserves write-2, retires journal cleanly, follow-up publish succeeds), interrupted `publishing` & `rolling_back` journals across session loss + moved workspaces, repeated applies across an intervening external edit (`A->B`, external `E`, `E->D` restores `E` with conflict & zero leftover journal), mixed non-project write + `project.apply` newest-first rollback, dangling symlink & torn `game.json` read-only pending-journal blocking across `project.run`/`project.apply`/`gameplay.verify`/`blood` reload/`restore_checkpoint` (`rollback_verified == false`), plus Gate `V` `--mutate-tick 10` negative control (`rc=1`, tick 10 mismatch).

### Wave 1 · `v0.3.6` (`2c07ce8c477b130e77720eb7eb2e1eafaf90c884` → `d51bedab111b48975db97f6f10c6311c7f70d1d9`, `ready_for_release`, unpushed/untagged)

- **Scope & tracks:** Track `06` (`antigravity:gemini-helium @high`, branch `wave-1-track-06-bounded-read-only` at `42427b42b4247ed7da05483d3f2d9ee7fecf7a12`, `+pkg/author/project_root.blood`, `+pkg/author/project_root_tests.blood`, integrated at `8363edce7f53ee21dc63a6aa8305ce8280808cad`) + serial `J06` (`antigravity:gemini-helium @xhigh`, branch `wave-1-j06-wire-bounded-read-only` at `118eb1592f65f606202f8e63d212545d2396493b`, 27 allowlisted files across `apps/lab/`, `apps/studio/`, `pkg/myaku_mcp/`), plus release-desk commit `784c876f26aa55361e855cb118208e356378fca6` (`ENGINE_VERSION = "0.3.6"`, externalized default `.myaku/mcp-artifacts` to private temp dirs).
- **Environment:** macOS 26.6.2 `arm64` (Apple M5 Pro), Blood `0.0.26 (#26b18274, store vintage #33f2e756)`, SDL3 `3.4.22`. Evidence dir: `/var/folders/23/_zgn50m121v294crqv39rljm0000gn/T/myaku-v036-gate.Oqb62S` (`BLOOD_NO_VERDICT_CACHE=1`, isolated `BLOOD_DB` and `BLOOD_PKG_CACHE`).
- **Cross-family hardening (2 rounds, `codex:gpt-6.3-astra @high` local worktree + `claudeAgent:claude-opus-5-6 @high` on linked `MacBook Pro (2)`):**
  - Round 1: Astra reported 2 Blockers / 6 Majors (unbounded ancestor symlink validation, regular-file parent passing as leaf, directory-open outer conflict checks, torn-manifest MCP startup recovery, staged & live `project.apply` ownership validation, narrow engine-checkout vs creator `live_job` exception, strict 3D prefab boundary + symlink checks, recursive read-only Studio/MCP evidence + planted starter test); Opus reported 1 Blocker / 5 Majors (same recovery startup blocker, `scene.save` creating missing declared `entry_scene`, 3D prefab parity, loose Studio workspace parent for `/scenes` & outside-cwd relative paths, `language: "blood"` reload workspace-first path base + ambiguity refusal, `--project-root` propagation through `play --scene`/`studio_config`/`asset_root_for`) — all addressed in `a53ac7c7735eee3a291e89efd2ff063bbdf2b24c`.
  - Round 2: Opus confirmed all 12 Round 1 Blockers/Majors closed and caught 1 new Major (`N-M1`: `live_job` changing root on nested `--scene` / resumed `dev_session` without preserving workspace ceiling); Astra caught 2 Blockers / 4 Majors (B1 symlink-before-`..` lexical collapse & raw `read_file` in `load_project_3d` + `!matched` external symlink fallback, B2 `live_job` workspace root escape on cross-project `--scene`, M1 asymmetric directory conflict check toward nested `entry_scene`, M2 `has_pending_recovery_journal` accepting `ENOTDIR`, M3 staged outer-manifest conflict & deleted `game.json` revalidation, M4 `command_in` doubling nested `reload_module` `cwd`) — all closed with causal regression tests + Windows drive-root prefix hardening in `79492d4ff78e97af672e8cc494b7690106f7fb07`; final full release gate caught 1 legacy fixture in `pkg/myaku_mcp/qa_ops_tests.blood` missing `package.blood`/`src/custom.blood` for `entry_module`, updated to assert both `missing_compiled_entry` and `unsupported_qa_subject` in `d51bedab111b48975db97f6f10c6311c7f70d1d9`. 0 Blockers / 0 Majors remain.
- **[Structural]**
  - Single bounded, read-only `author.resolve_project_root` wired across CLI (`play`, 3D commands, `merge-scene`, `dev --mcp-http`), MCP (`stdio`, `http`, `engine_ops`, `level_ops`, `project_ops`, `project_commit`, `studio_ops`, `qa_ops`), and Studio (`studio_startup`, `studio_host`, `apps/studio`).
  - `ENGINE_VERSION == "0.3.6"`; `blood pkg fetch` (`21 verified dependencies`), `blood check --frozen` (`ok`), `blood lint --frozen` (`ok: 0 lint findings`), `git diff --check` clean, lockfiles clean (`git diff --exit-code`).
  - Conditional Gate `D` selector (`tools/should_run_determinism.sh --base-ref 2c07ce8c --version 0.3.6`): `rc=10` (`SKIP: no simulation/compiler/build-flag inputs changed`).
  - Gate `I` (`tools/package_release.sh --verify`): PASS (`38.59s`).
- **[Observed]**
  - Full native release test suite (`MYAKU_VFX_CAPTURE="$E/vfx" MTL_DEBUG_LAYER=1`): **4,096 / 4,096 passed** (0 failed, 0 skipped, 0 refused, `185.26s`).
  - VM fuzz suite: **7 / 7 passed** (`8.03s`). Web tests & exports: **42 / 42 passed** + Node + Wasm exports (`myaku_web.wasm` 706,738 B / 243,306 B gzip; `myaku_web3d.wasm` 1,537,747 B / 534,402 B gzip) + `cmp` + `test_install.sh` (`39.34s`).
  - Distribution verification (`package_dist.sh --version 0.3.6 --verify`): PASS (`131.07s`). Artifacts: `myaku-v0.3.6-macos-arm64.tar.gz` (40M, SHA-256 `444b4a053f986d9d236796041a1e3032eda48ad73148277fef3153792dbd3fe3`), `myaku-v0.3.6-macos-arm64.mcpb` (29M, SHA-256 `4ee66f6084e39f5fe588a8803b935150847adc1bf552b5156c27a5f50d414a81`).
  - Gate `V` (`tools/compat --reference tests/compat/v033 --all-kits`): **PASS** (`kits=7 scenarios=42 codecs=21`, `37.11s`).
  - Whole-tree recursive read-only verification (`j06_snapshot_tree` checking paths, kinds, sizes, bytes, and `modified.ns`) passed across CLI, MCP (`DiskArtifactStore` external dir), and real `run_studio` opens at 0/1/3 nested levels including spaces and Unicode (zero `.myaku/hero_explorer.glb`, zero `.myaku/studio.token`, zero `.myaku/mcp-artifacts`; Bearer token printed to stderr only unless `--token-file` is passed).
- **[Causal]**
  - Missing compiled entry (never falling back to kit), conflicting manifests (outer/inner/directory opens/staged `project.apply`), symlink escapes (ancestor dirs, symlink-before-`..`, external symlinks into authorized root, prefab dirs/files), regular-file intermediate parents (`src`/`scenes`), missing scenes, planted executable-relative starters, cross-workspace `dev --scene` escapes, `ENOTDIR` non-journal startup refusal, deleted `game.json` mid-verification conflict, and nested `language: "blood"` reload commit/ambiguity all verified with zero writes and recovery on restoration.
  - Gate `V` `--mutate-tick 10` negative control: `rc=1` (`toy2d/play (primary): first mismatch at tick 10: state_hash expected 11813284255460620755, got 13040664369626119634`, `11.47s`).

### Wave 2 · `v0.3.7` (`ed5b6b56f4201a78a24e81bbeb89df0c9e5f010d` → `f566c5df23b65f1460609747e15b31e9667e4e8b`, `ready_for_release`, unpushed/untagged)

- **Scope & tracks:** Track `07` (`antigravity:gemini-helium @xhigh`, branch `wave-2-track-07-pure-seeded-pkg-project` at `e71fc6daea9e2ad9e32b92cda4e5c485eed1a2d4`, pure `+pkg/project/` + `pkg/author/{package,project_contract,project_contract_tests}.blood`, integrated at `15ed6d81294ea6a76e19ac876ed5d628e7ae9156`) + serial `J07` (`antigravity:gemini-helium @xhigh`, branch `wave-2-j07-wire-pkg-project_cli-and` at `cdfa4f592f56c623a7cef69e92e75659f3a9eab7`, thin `+pkg/project_cli/` + 14 consumer files across `pkg/author/`, `apps/player/`, `apps/lab/`, `pkg/myaku_mcp/`), plus release-desk commit `1175f635` (`ENGINE_VERSION = "0.3.7"`, extended `tools/audit_determinism.sh` scan to `project`).
- **Environment:** macOS 26.6.2 `arm64` (Apple M5 Pro), Blood `0.0.26 (#26b18274, store vintage #33f2e756)`, SDL3 `3.4.22`. Evidence dir: `/var/folders/23/_zgn50m121v294crqv39rljm0000gn/T/myaku-v037-gate.XMZOYO` (`BLOOD_NO_VERDICT_CACHE=1`, isolated `BLOOD_DB` and `BLOOD_PKG_CACHE`).
- **Cross-family hardening (2 rounds, `codex:gpt-6.3-astra @high` local worktree + `claudeAgent:claude-opus-5-6 @high` on linked `MacBook Pro (2)`):**
  - Round 1: Astra reported 2 Blockers / 7 Majors / 3 Minors (`B1` generated starter shipping `host_pkg` missing `caps: [.Fs, .Stdio]` on injected project dep, `B2` `project.apply` passing `.None` expectation, `M1` fail-open scenario fallback in Lab/MCP, `M2` incomplete report expectations & bounds, `M3` reload bare-tick empty-input fabrication, `M4` seed provenance in `verify_seeded_project` & D1 tick-0 divergence, `M5` order-dependent `V1GameAdapter` event IDs across fresh restore, `M6` starter metadata constructing `StarterGame` & `--scene` ordering, `M7` quadratic `event_names` copy & dead interning, plus `@budget(max_heap_allocs: 0)` step guard & Unicode C1/subject control checks); Opus reported 0 Blockers / 7 Majors / Minors (`M1` failing-tick observation & raw v1 error text, `M2` quadratic event copy, `M3` `project.apply`/`run_compiled_project_verify` validation, `M4` contract version/v2 field binding, `M5` v2 factory dev CLI, `M6` non-kit v1 display-name slug matching, `M7` v2 live play decoupled from declared scenarios + `--seed`, plus unused `project_cli` deps & `--strict-pak` exit consistency) — all closed in `950aba3d558500228e5ce1f8536134e4b8b01417`.
  - Round 2: Astra caught remaining `B2` observable outcome/event validation gap (`Win`/`ExpectedLoss`/`Interruption`/`Menu`, `expect_events`, `forbid_events`, `matched_events` recomputation) + 3 Majors (reload continuity after pre-checkpoint candidate changes & `step` advancing from accepted checkpoint, typed event IDs + length-prefixed framing in reload suffix hashing, 4 MiB history read limit truncating valid 36,000-run tapes); Opus confirmed all other Round 1 items closed and independently caught the same reload continuity Major (`R2-M1`) + scene-edit reload continuity — all closed with causal regression tests in `623dc7c938b6a798e5be9402f744e621d3399b39`. Final full release gate caught `empty_catch_swallow` lint warning in generated starter `try_handle_metadata_cli` (`e6161284`) and Gate `D` caught `Map` inside `pkg/project/verify.blood` (`V1GameAdapter`), replaced with deterministic sorted `Vec` binary search in `f566c5df23b65f1460609747e15b31e9667e4e8b`. 0 Blockers / 0 Majors remain.
- **[Structural]**
  - `pkg/project/package.blood`: `caps: []`, `test_caps: []`, sole dependency `core (caps: [])`; zero `std.sys`, `platform`, `draw`, `myaku_audio`, `author`, or `gameui` imports.
  - `pkg/project_cli/package.blood`: `caps: [.Fs, .Stdio]`, `test_caps: [.Fs, .Stdio]`, dependencies `core (caps: [])` and `project (caps: [])` only; dev-only flags (`--dump-snapshots`, `--emit-reload-checkpoint`, `--verify-reload-checkpoint`) cleanly separated into `pkg/author` (`run_project_dev_cli` / `run_project_factory_dev_cli`).
  - `ENGINE_VERSION == "0.3.7"`; `blood pkg fetch` (`21 verified dependencies`), `blood check --frozen` (`ok`), `blood lint --frozen` (`ok: 0 lint findings`), `git diff --check` clean, lockfiles clean (`git diff --exit-code`).
  - Gate `D` (`tools/audit_determinism.sh --binary "$E/player/myaku-player"`, triggered via `should_run_determinism.sh --base-ref ed5b6b56`, `rc=0`): **PASS** (`131.56s`, `0` forbidden libm imports, `219` `apps/player` / `278` `apps/lab` / `31` pinned canary IEEE-754 LLVM IR shards, `0` forbidden primitives across all 16 deterministic packages including `project`).
  - Gate `I` (`tools/package_release.sh --verify`): **PASS** (`70.73s`, stock + custom game builds with `caps: [.Fs, .Stdio]` granted on injected project dep).
- **[Observed]**
  - Full native release test suite (`MYAKU_VFX_CAPTURE="$E/vfx" MTL_DEBUG_LAYER=1`): **4,121 / 4,121 passed** (0 failed, 0 skipped, 0 refused, `307.19s`).
  - VM fuzz suite: **7 / 7 passed** (`16.07s`). Web tests & exports: **42 / 42 passed** + Node + Wasm exports (`myaku_web.wasm` 706,738 B / 243,306 B gzip; `myaku_web3d.wasm` 1,537,747 B / 534,402 B gzip) + `cmp` + `test_install.sh` (`55.96s`).
  - Distribution verification (`package_dist.sh --version 0.3.7 --verify`): **PASS** (`190.81s`). Artifacts: `myaku-v0.3.7-macos-arm64.tar.gz` (41M, SHA-256 `5dd683803eeb10fb04c7668af2ae2ea171726c09d14e83b2aab12ae19f8adb79`), `myaku-v0.3.7-macos-arm64.mcpb` (29M, SHA-256 `79ab1600552fe561ad1309215ec5fb7b46527c35858cbd426a0534e2ba1d605b`).
  - Gate `V` (`tools/compat --reference tests/compat/v033 --all-kits`): **PASS** (`kits=7 scenarios=42 codecs=21`, `92.07s`).
  - Snapshot-free v2 factory CLI/host/dev/reload workflow, `--project-meta`/`--list-scenarios` without calling `create()`, `--seed` live play with empty `scenarios`, 36,000-tick linear-time v1 runs, and >4 MiB 36,000-run reload history tapes verified end-to-end.
- **[Causal]**
  - Seed 41 → 42 alters initial state before input; `SeededInstance` rejects mismatched seed provenance; D1 detects tick-0 divergence; D3 fresh-instance restore verifies typed events & deterministic FNV-1a IDs across fresh `V1GameAdapter` restores; `@budget(max_heap_allocs: 0)` `validate_typed_step_raw` & `checked_step_typed_budgeted` enforce skipped tick, duplicate occurrence, event 65 overflow, faults, and C1/subject control chars.
  - Malicious runners returning wrong project/dimension/scenario, forged checkpoints, v2->v1 downgrades, contradictory `.Win` / forbidden events / forged `matched_events` rejected before publication (`project.apply`) and presentation (`play`); genuine optional skipped checkpoints publish cleanly.
  - Reload continuity preserves live checkpoint across pre-checkpoint candidate mutations, repeat reloads, scene edits, and `step 1` (`score == 5`, not `105`); typed event drift `(1,0,"stepped","")` → `(2,3,"step","ped")` rolls back with `SmokeTickDiverged`; missing history refuses empty-input fabrication.
  - Gate `V` `--mutate-tick 10` negative control: `rc=1` (`toy2d/play (primary): first mismatch at tick 10: state_hash expected 11813284255460620755, got 13040664369626119634`, `23.60s`).

### Wave 3 · `v0.3.8` (`51b352e52bce0be10c592071f752d887d74ce000` → `9240b7b7fee509ffdf7d2b243e6fdaa26db98ff0`, `ready_for_release`, unpushed/untagged)

- **Scope & tracks:** Track `08` (`antigravity:gemini-helium @xhigh`, branch `wave-3-track-08-v2-tick-input-adapter` at `75194bde48a3161b4ddf819ed08f4b5bc0f659c4`, 12 allowlisted files across `pkg/core/`, `pkg/platform/`, `pkg/project/input_v2*.blood`) + serial `J08` (`antigravity:gemini-helium @xhigh`, branch `wave-3-j08-wire-v2-tick-input-aim-across` at `c99413949ef55d5feaa9d70b91d6d2f6643407ea`, 23 allowlisted files across `pkg/project_cli/`, `pkg/author/`, `pkg/lab/`, `apps/lab/`, `apps/player/`, `pkg/codemode/`, `pkg/myaku_mcp/`), plus release-desk commit `0a888e37e32bcca3f61477cdfd3e6697bcaef48a` (`ENGINE_VERSION = "0.3.8"`).
- **Environment:** macOS 26.6.2 `arm64` (Apple M5 Pro), Blood `0.0.26 (#26b18274, store vintage #33f2e756)`, SDL3 `3.4.22`. Evidence dir: `/var/folders/23/_zgn50m121v294crqv39rljm0000gn/T/myaku-v038-gate.9LLMkF` (`BLOOD_NO_VERDICT_CACHE=1`, isolated `BLOOD_DB` and `BLOOD_PKG_CACHE`).
- **Cross-family hardening (2 rounds, `codex:gpt-6.3-astra @high` local worktree + `claudeAgent:claude-opus-5-6 @high` on linked `MacBook Pro (2)`):**
  - Round 1: Astra reported 3 Blockers / 7 Majors (`B1` v2 tapes projected to v1 before `ProjectGameV2.step`, `B2` 2D/3D sandbox replay dropping recorded aim/wheel/UI routing, `B3` live host default cameras/missing `menu_open`/fallback metrics, `M1` unbound/mixed map-hash acceptance, `M2` missing `expected_map` propagation, `M3` unchecked run tick/sequence/`prev_action_bits`, `M4` `MouseDelta` overwritten by `RightStick`, `M5` forged kit pass on v2 tapes, `M6` missing v2 decoding in starter/CLI/MCP `sim.replay`, `M7` 64-bit `action_map_hash` precision loss); Opus reported 2 Blockers / 6 Majors (`B1` 3D replay aim loss, `B2` forged kit pass, `M1` 2D invalid aim substituting logical pixels, `M2` UI/letterbox drag leak & same-tick release+repress, `M3` `actions.json` default identity & `validate_for_map`, `M4` tape continuity & `seat != 0` rejection on v1 projection, `M5` lossless live `ProjectTickInput` delivery, `M6` 16-char lowercase hex wire digest) — all addressed in `e9a02a13330371dbd3473934cd483d0e629ad9e7` (`471/471` targeted native tests green).
  - Round 2: Astra reported 1 remaining Blocker / 5 Majors (`B1` `run_compare`/`collapse_trace_2d`/`collapse_trace_3d` still using non-aim stepping, `M1` interleaved seats bypassing `prev_action_bits` continuity, `M2` live catch-up ticks duplicating frame sequence in `InputFrame.for_tick`, `M3` v2 reload resetting `prev_action_bits` to 0 across checkpoint/delta/suffix, `M4` `resolve_cli_expected_map`/`resolve_dev_cli_expected_map` returning `.None` without `actions.json`, `M5` `compare-3d`/`compare`/`why --collapse`/`why-3d --collapse` bypassing owning scene's `actions.json`); Opus independently reported `M4` as its sole remaining Major (`Major 1`) plus non-blocking follow-ups (off-center 2D live aim check, 2D UI drag-release test, `sim.replay` string legacy tape, cheatsheet migration & sample digest) — all closed in `8da557de5303d95911af09ef094384f9508e7540`; final full release gate caught `validate_scenario_asset` in `pkg/author/content_pack.blood` rejecting valid bound v2 tapes via `expected_map = .None`, fixed to validate canonical v2 schema directly in `9240b7b7fee509ffdf7d2b243e6fdaa26db98ff0`. 0 Blockers / 0 Majors remain.
- **[Structural]**
  - Single canonical `ProjectTickInput` / `ProjectTickInputTape` wire schema (`schema_version: 2`, fixed-width 16-char lowercase hex `action_map_hash`, `@std.Json(rename: "none"|"world2d"|"ray3d")` on `ProjectAimKind`), per-seat continuous `prev_action_bits`, monotonic per-tick `InputFrame.for_tick` sequence, `@budget(max_heap_allocs: 0)` `validate_raw()` in `checked_step_typed`, and `SelectedScenario` carrying lossless v2 tapes to `ProjectGameV2.step`.
  - `ENGINE_VERSION == "0.3.8"`; `blood pkg fetch` (`21 verified dependencies`), `blood check --frozen` (`ok`), `blood lint --frozen` (`ok: 0 lint findings`), `git diff --check` clean, lockfiles clean (`git diff --exit-code`).
  - Gate `D` (`tools/audit_determinism.sh --binary "$E/player/myaku-player"`, triggered via `should_run_determinism.sh --base-ref 51b352e5`, `rc=0`): **PASS** (`73.65s`, `0` forbidden libm imports, `219` `apps/player` / `278` `apps/lab` / `31` pinned canary IEEE-754 LLVM IR shards, `0` forbidden primitives across all 16 deterministic packages including `project`).
  - Gate `I` (`tools/package_release.sh --verify`): **PASS** (`53.95s`, `42/42` MPAK checks, `2/2` shipping isolation checks).
- **[Observed]**
  - Full native release test suite (`MYAKU_VFX_CAPTURE="$E/vfx" MTL_DEBUG_LAYER=1`): **4,150 / 4,150 passed** (0 failed, 0 skipped, 0 refused, `281.37s`).
  - VM fuzz suite: **7 / 7 passed** (`11.11s`). Web tests & exports: **42 / 42 passed** + Node + Wasm exports + `cmp` + `test_install.sh` (`45.98s`).
  - Distribution verification (`package_dist.sh --version 0.3.8 --verify`): **PASS** (`175.15s`). Artifacts: `myaku-v0.3.8-macos-arm64.tar.gz` (41M, SHA-256 `2ce9f114f076dbf823dc07da8f9dd10b6f551637a1aeaa68b712ee2ee6103bfc`), `myaku-v0.3.8-macos-arm64.mcpb` (29M, SHA-256 `43305bad4a08b4a4d44cc87f00ae355339697117ee8c3780d8eb744112195b93`, live Metal stdio render verified).
  - Gate `V` (`tools/compat --reference tests/compat/v033 --all-kits`): **PASS** (`kits=7 scenarios=42 codecs=21`, `50.16s`).
  - Verified zero-step then 3-step catch-up, held runs, same-tick press/release, slot 31, per-seat focus loss, UI click & drag-release, letterbox rejection, HiDPI 2x off-center 2D/3D snapshot cameras, high-bit `> i64.MAX` 16-hex map digests across Lua MCP, and pre-coalescing v1 projection around save/load with incidental mouse motion.
- **[Causal]**
  - Recorded `World2D` and `Ray3D` aims replay identically on 2D and 3D sandboxes (including `replay_tape`, `run_compare`, `why_collapse_2d`, `replay_sandbox3d`, `why_collapse_3d`, and MCP `sim.replay`) across viewport resize, zoom, and spectator camera orbit while altered aim alone produces the expected miss and distinct `state_hash`.
  - Lossless `ProjectTickInput` delivery verified end-to-end across `pkg/project` D1/D3, `pkg/project_cli`, `pkg/author` dev CLI, `apps/player`, `apps/lab` (`myaku play --headless`), and MCP `project.run`/`gameplay.verify` (both with and without `actions.json`), with reload preserving `prev_action_bits` across checkpoint/delta/suffix boundaries without fabricating fresh presses.
  - Interleaved-seat forged `prev_action_bits` resets, owning-scene `compare`/`compare-3d`/`why --collapse` action-map mismatches, unbound zero-hash tapes on projects, duplicate aliases, nonfinite floats, bad ranges, and wrong-dimension aims all fail closed.
  - Gate `V` `--mutate-tick 10` negative control: `rc=1` (`toy2d/play (primary): first mismatch at tick 10: state_hash expected 11813284255460620755, got 13040664369626119634`, `21.93s`).

### Wave 3 · `v0.3.9` (`de582a4a072635ff6dcd6ec269d045ef30cf6c9` → `fedf7e68c5b7cc96bf73b527b3d22046d91daef8`, `ready_for_release`, unpushed/untagged)

- **Scope & tracks:** Track `09` (`codex:gpt-6.3-astra @high`, branch `wave-3-track-09-shipping-isolation-audit` at `c8210c62a9c06afa5dfde7d6721a1849b9caa2d2`, `+tools/shipping_audit/`, `+tests/isolation/`, 19-finding read-only baseline at `v0.3.7`) + serial `J09` (`antigravity:gemini-helium @xhigh`, branch `wave-3-j09-split-pkg-content-pkg` at `204586fe3f53f6179832b4366405bb5d7fd9bd53`, `+pkg/content/`, `+pkg/inspector/`, split read-only runtime schemas/UI out of `pkg/author` and `pkg/gameui`, wired `tools/shipping_audit` into `tools/package_release.sh`), plus release-desk commit `d9fdae36872dc81920d540fd4ece5b469b20cc67` (`ENGINE_VERSION = "0.3.9"`).
- **Environment:** macOS 26.6.2 `arm64` (Apple M5 Pro), Blood `0.0.26 (#26b18274, store vintage #33f2e756)`, SDL3 `3.4.22`. Evidence dir: `/var/folders/23/_zgn50m121v294crqv39rljm0000gn/T/myaku-v039-gate.rS6N6O` (`BLOOD_NO_VERDICT_CACHE=1`, isolated `BLOOD_DB` and `BLOOD_PKG_CACHE`).
- **Cross-family hardening (2 rounds, `codex:gpt-6.3-astra @high` local worktree + `claudeAgent:claude-opus-5-6 @high` on linked `MacBook Pro (2)`):**
  - Round 1: Astra reported 4 Blockers / 3 Majors (`B1` Gate V observer still referencing `author.*`, `B2` generated asset policy self-approving from `pack_paths`, `B3` MCP verifying `dev/` while publishing `.`, `B4` `TEST_PROJECT_DEPS` missing `pkg/content`, `M1` lab-only GPU capture/readback/overdraw and audio cooking code retained in shipping `pkg/draw`/`pkg/audio`, `M2` VFX/content codec duplicate-key & nonfinite validation + BLAKE3 hash parity, `M3` single-file/v1-only packaging + dev-target guidance); Opus reported 2 Blockers / 5 Majors (`B1` pre-v0.3.9 `author`-dependent starters rejected without actionable preflight/migration recipe, `B2` custom non-starter project shapes/names/caps/optional shippable packages rejected by `--verify`, `M1` noisy `f32` serialization & hash drift, `M2` broken VFX snippet `content.VfxPlay`, `M3` `author` API migration table, `M4` `dev` reload-target documentation, `M5` string/asset false positives on creator prose & `recipes/`) — addressed via sub-split of `+pkg/draw_diag/` + `+pkg/audio_cook/` (`b2d5d2dd4b8c3ed99dd178a1dce151d41408f1f0`) and Round 1 hardening commit `8ef66cca741506098bee3cd21df05dddbf14772d`.
  - Round 2: Astra reported 0 Blockers / 5 Majors (`M1` optional engine packages approving live checkout sources → added committed `tests/isolation/shippable.sources.allow`, `M2` asset path validation & `--asset-allow` bypassed without `--verify` → enforced unconditionally before packing, `M3` relative checkout deps resolved against `$stage_dir` instead of canonical `proj_origin_dir` in `stage_shipping_ws.py`, `M4` valid package names like `game_secret_lab` triggering `forbidden-symbol`, `M5` diagnostic picking draw passes `record_picking_draws`/`record_object_id_draws`/`terrain_id_draws` still in `pkg/draw/` → extracted to `pkg/draw_diag/` + added 9th causal compiled picking retention control); Opus reported 0 Blockers / 1 Major (`R2-M1` scanner false positives on creator types `Inspector`/`inspector_talk`, prose `"A letter from the author."`/`"You found the inspector."`, and packages starting with forbidden words `inspector_gadget`/`lab_escape` → doubled `blood$NAME_NAME.` matching, boundary type-arg check, concrete engine string markers, plus `test_deps`-aware preflight, `draw_diag`/`audio_cook` migration table rows, and 90s audit timeout) — all closed in `e9caa636a4038447e70e029d70525b6f54693459`; final gate caught dropped `ArtDirection` doc comments in `pkg/content/scene3d.blood` (Draft 2020-12 schema parity) and inherited `BLOOD_DB` workspace redirection inside `tools/shipping_audit`, both fixed in `fedf7e68c5b7cc96bf73b527b3d22046d91daef8`. 0 Blockers / 0 Majors remain.
- **[Structural]**
  - Pure `pkg/content` (`caps: []`, `test_caps: []`, zero `Map`/`Set`/wall-clock/`fma`/`draw`/`platform`) holds all shipping runtime scene/prefab/content-pack/VFX readers; lab-only UI, GPU diagnostics/picking/readbacks/overdraw, and PCM cooking live in `pkg/inspector`, `pkg/draw_diag`, and `pkg/audio_cook`, all explicitly forbidden from shipping graphs (`tests/isolation/forbidden.txt`).
  - `tools/shipping_audit --baseline-report` exits `0` with `0` findings (historical 19-finding `v0.3.7` baseline preserved in `tests/isolation/baseline_v037_report.md`). `tests/isolation/shippable.sources.allow` pins all 12 optional shippable engine packages; `tools/stage_shipping_ws.py` strips `test_deps`, skips nested packages/`dev/`, and resolves relative checkout deps against canonical `proj_origin_dir`.
  - `ENGINE_VERSION == "0.3.9"`; `blood pkg fetch` (`21 verified dependencies`), `blood check --frozen` (`ok`), `blood lint --frozen` (`ok: 0 lint findings`), `git diff --check` clean, lockfiles clean (`git diff --exit-code`).
  - Gate `D` (`tools/audit_determinism.sh --binary "$E/player/myaku-player"`, triggered via `should_run_determinism.sh --base-ref de582a4`, `rc=0`): **PASS** (`77.28s`, `0` forbidden libm imports, `226` `apps/player` / `278` `apps/lab` / `31` pinned canary IEEE-754 LLVM IR shards, `0` forbidden primitives across all 17 deterministic packages including `project` and `content`).
  - Gate `I` (`tools/package_release.sh --verify`): **PASS** (`75.32s`, `42/42` generic MPAK checks, `2/2` shipping isolation checks, `shipping_audit --generic` + `--generated` passed for `custom-game` and `inspector_gadget`, `0` forbidden symbols/strings/deps across `author`, `inspector`, `draw_diag`, `audio_cook`, `lab`, `studio`, `mcp`, `lua`, `plugin`, `ui`/`ui.app`).
- **[Observed]**
  - Full native release test suite (`MYAKU_VFX_CAPTURE="$E/vfx" MTL_DEBUG_LAYER=1`): **4,174 / 4,174 passed** (0 failed, 0 skipped, 0 refused, `415.59s`).
  - VM fuzz suite: **7 / 7 passed** (`19.17s`). Web tests & exports: **42 / 42 passed** + Node + Wasm exports + `cmp` + `test_install.sh` (`49.49s`).
  - Distribution verification (`package_dist.sh --version 0.3.9 --verify`): **PASS** (`168.14s`). Artifacts: `myaku-v0.3.9-macos-arm64.tar.gz` (41M, SHA-256 `00ca9be3e2ff1da67e10cca4cff69edd3c5a9c60a7b24925f50c8f4d95928b21`), `myaku-v0.3.9-macos-arm64.mcpb` (29M, SHA-256 `13f810d900c1b5beb7f48695977e6f04d9e61dc9ddbc30c0baefb146b647c0a4`, live Metal stdio render verified).
  - All 7/7 generated starter kits (`toy2d`, `topdown2d`, `arcade2d`, `platformer2d`, `sandbox3d`, `cozy3d`, `character3d`), optional `quest` shippable dep, relative non-vendored checkout dep, `secret-lab` (`game_secret_lab`), and `inspector_gadget` (multi-file `src/`, creator `Inspector`/`inspector_talk`, sentence-final prose, `recipes/sword.json`, `author` in `test_deps`, explicit `--asset-allow`) passed `tools/package_release.sh --project ... --verify` with 3-frame live Metal smoke.
  - Gate `V` (`tools/compat --reference tests/compat/v033 --all-kits`): **PASS** (`kits=7 scenarios=42 codecs=21`, `45.54s`).
- **[Causal]**
  - All **9 / 9** causal negative controls in `tools/shipping_audit --run-negative-controls` fail only for their intended reason and recover cleanly: generic & generated graph (`kits -> author`), generic & generated synthetic `nm` (`inspector`), generic & generated MPAK TOC (`extra.asset`), real compiled `--release --symbols` retention (`capture_scene_rgba` and `record_picking_draws`), and generated forbidden-asset manifest (`engine/pkg/author/reload.blood`).
  - End-to-end packaging negative controls fail closed with actionable diagnostics: pre-v0.3.9 `author`-dependent starter (migration recipe), `engine/pkg/author/reload.blood` in manifest, `assets_manifest: "dev/inputs.json"` and mismatched `--asset-allow` rejected even without `--verify`, symlink escape, and broken shipping root `.` blocked from publishing/verifying via a healthy `dev/` sidecar in MCP.
  - Gate `V` `--mutate-tick 10` negative control: `rc=1` (`toy2d/play (primary): first mismatch at tick 10: state_hash expected 11813284255460620755, got 13040664369626119634`, `15.04s`).

### Wave 3 · `v0.3.10` (`9bee84215e1be64a3d72471d3a150af6c0668ccc` → `8f3ed75cbaceb6603280305c2f9fba18836ef81e`, `ready_for_release`, unpushed/untagged)

- **Scope & tracks:** Track `10` (`codex:gpt-6.3-astra @high`, rebased onto `V039_DONE` at `2a9b804d4ba40a3b62d9c5d7e763a5ccbf2c7302`, safe Metal partial-upload retirement in `pkg/draw/pbr_assets.blood` + `pkg/platform/gpu6_pbr_tests.blood` + `pkg/draw/metal_tests/{mesh_update_tests,studio_tests}.blood`) + serial `JA10` (`codex:gpt-6.3-astra @high`, `854ad637835e976759c160b98c72ace4c14edfb3`, official SDL `3.4.22` link pin `+tools/sdl3_pin.sh`, `+tools/sdl3_macos.sh`, removed `-L/opt/homebrew/lib` from `pkg/platform/package.blood`, added `linux: Link { libs: ["SDL3"] }`, `platform.EXPECTED_SDL3_VERSION = 3_004_022`, `--backend-version` across CLI/Studio/generic/generated players, and CI/release workflow pin updates), plus release-desk commit `df3c6f4d1203de45421d78522b6968bed771222d` (`ENGINE_VERSION = "0.3.10"`).
- **Environment:** macOS 26.6.2 `arm64` (Apple M5 Pro), Blood `0.0.26 (#26b18274, store vintage #33f2e756)`, official pinned SDL `3.4.22` (`SDL3-3.4.22.dmg` SHA-256 `9f5e89a9280b25ed82fc74f647d56fc75e5aac10da3e79851db43c9725365231`, Universal slice SHA-256 `e044f364e4ad7b607fdbf8c020fbdc086ad5208e195f34b9c0c5cf6cc2795385`; Linux `SDL3-3.4.22.tar.gz` SHA-256 `60311d7eb782ba4db8dcf29c01c25e04071973a464a31dd96016dcdbe3ec9427`). Evidence dir: `/var/folders/23/_zgn50m121v294crqv39rljm0000gn/T/myaku-v0310-gate.UuUb03` (`BLOOD_NO_VERDICT_CACHE=1`, isolated `BLOOD_DB` and `BLOOD_PKG_CACHE`).
- **Cross-family hardening (2 rounds, `antigravity:gemini-helium @high` local worktree + `claudeAgent:claude-opus-5-6 @high` on linked `MacBook Pro (2)`):**
  - Round 1: Helium reported 0 Blockers / 2 Majors + 1 pre-existing Major (`M1` silent `curl` download from play/packaging paths → gated behind explicit `--fetch`, failing closed before creating directories; `M2` Linux cache-hit integrity/SONAME/symlink/TOCTOU checks → temp install prefix, regular `libSDL3.so.0`, `readelf -d` `SONAME [libSDL3.so.0]`, `sha256sum` stamp, `-DSDL_SHARED=ON -DSDL_STATIC=OFF`, private `$tmp` verification; `M3` pre-existing unsafe `errdefer release_to(mark)` in `pkg/procgen/{stage,vfx_assets}.blood` → exposed `pub fn PbrRenderer3D.retire_failed_upload`); Opus reported 0 Blockers / 1 Major (`M1` checkout/GUI builds when `LIBRARY_PATH` is unset → derived pinned cache in `play_clean_env` & `clean_project_env` without leaking `MYAKU_SDL3_CACHE`, fail-closed checkout `blood run apps/player` + SDL build hints, checkout `SDL3 link env` doctor check, and unset-env `package_dist.sh --verify` starter loop) plus Minors (per-slice `vtool`/`otool` checks, `|| die` on `--backend-version`, bash/zsh `${VAR:+:$VAR}` prepend, versioned `SDL3-3.4.22` slice + recovery hints, `mounted=true` cleanup, `myaku-studio --help`, duplicate `--backend-version`, full Linux apt prereqs in `README.md`) — all addressed in `365a15e019d6a79b7ee4b686ebbd098c3a564f02`.
  - Round 2: Helium returned **`APPROVED`** (0 Blockers, 0 Majors); Opus reported 0 Blockers / 1 Linux-only Major (`play` stripping `LD_LIBRARY_PATH` from unbundled Linux checkout binaries → added `player_runtime_env` stripping `LD_LIBRARY_PATH` only when `libSDL3.so.0` or `libSDL3.0.dylib` is bundled beside the binary) plus 3 Minors (`readelf` subshell check + linked cache path hint in `tools/sdl3_pin.sh`, real `LIBRARY_PATH` validation in `apps/lab/doctor.blood`) — all closed in `8f3ed75cbaceb6603280305c2f9fba18836ef81e` and real macOS cache regular-file check verified. 0 Blockers / 0 Majors remain.
- **[Structural]**
  - `pkg/platform/package.blood` removes `-L/opt/homebrew/lib` and adds `linux: Link { libs: ["SDL3"] }` matching `tools/shipping_audit/manifest.blood`; `tests/isolation/libraries.allow` restricts macOS to `/usr/lib/libSystem.B.dylib` and `@executable_path/libSDL3.0.dylib`. Zero Homebrew or `minos 26` linker warnings observed across the entire gate.
  - Official Universal `libSDL3.0.dylib` verified `arm64` (`minos 11.0`) + `x86_64` (`LC_VERSION_MIN_MACOSX 10.13`) per-slice via `lipo`, `xcrun vtool -show-build`, `otool -arch all -L`, and `codesign --verify --strict`. Both `$cache/link/libSDL3.dylib` and `$cache/lib/libSDL3.0.dylib` confirmed regular non-symlink files.
  - `ENGINE_VERSION == "0.3.10"`; `blood pkg fetch` (`21 verified dependencies`), `blood check --frozen` (`ok`), `blood lint --frozen` (`ok: 0 lint findings`), `git diff --check` clean, lockfiles clean (`git diff --exit-code`).
  - Forced Gate `D` (`tools/audit_determinism.sh --binary "$E/player/myaku-player"`, `--force-d`): **PASS** (`76.05s`, `0` forbidden libm imports, `226` `apps/player` / `278` `apps/lab` / `31` pinned canary IEEE-754 LLVM IR shards, `0` forbidden primitives across all 17 deterministic packages).
  - Gate `I` (`tools/package_release.sh --verify`): **PASS** (`108.59s`, `42/42` generic MPAK checks, `2/2` shipping isolation checks, `shipping_audit --baseline-report` exit `0`, `9/9` negative controls caught, `custom-game` + `inspector-gadget` verified).
- **[Observed]**
  - Full native release test suite (`MYAKU_VFX_CAPTURE="$E/vfx" MTL_DEBUG_LAYER=1`): **4,181 / 4,181 passed** (0 failed, 0 skipped, 0 refused, `433.53s`), including 1,000 warmed Metal frames with **0 idle waits**, **0 fence waits**, and **0 Metal validation diagnostics**.
  - VM fuzz suite: **7 / 7 passed** (`25.38s`). Web tests & exports: **42 / 42 passed** + Node + Wasm exports + `cmp` + `test_install.sh` (`63.73s`).
  - Foreign-CWD `--backend-version == 3004022` verified across all lanes (`myaku`, `myaku-studio`, `myaku-player`, `myaku-player-symbols`, `custom-game`, `custom-game-symbols`, `inspector-gadget`, `inspector-gadget-symbols`); `--version` output strings preserved unchanged.
  - Distribution verification (`package_dist.sh --version 0.3.10 --verify`): **PASS** (`170.14s`), with all 7/7 generated starter builds & headless runs verified under `env -u LIBRARY_PATH -u DYLD_LIBRARY_PATH -u LD_LIBRARY_PATH -u MYAKU_SDL3_CACHE`, installed `myaku doctor --json` verified OK (`0.3.10`), and `.mcpb` live Metal stdio render verified (`myaku://artifacts/shot-1.png`). Artifacts: `myaku-v0.3.10-macos-arm64.tar.gz` (42M, SHA-256 `b969e4ce1155e48a0b407eba7df484029cd763abb384bc4ae9d573641ed3d332`), `myaku-v0.3.10-macos-arm64.mcpb` (30M, SHA-256 `06e14ecc79d75091aa30dea1c6d6ed691b7af4fbfcdc489508d7d901f673610d`).
  - Gate `V` (`tools/compat --reference tests/compat/v033 --all-kits`): **PASS** (`kits=7 scenarios=42 codecs=21`, `39.85s`).
- **[Causal]**
  - Metal partial-upload rollback verified across all three failure stages (texture, material/ORM packing, and mesh/sway) under `MTL_DEBUG_LAYER=1`: each stage waited once before retirement, performed 0 early releases, restored the exact entry mark (1 mesh, 1 skinned mesh, 8 textures, 2 materials), kept ownership on `FenceWaitFailed`, and matched control on 3/3 subsequent live frames.
  - Cold-cache `tools/sdl3_pin.sh --print-dylib` without `--fetch` failed closed (`rc=1`, 0 directories created, `--fetch` hint); corrupt `SDL3-3.4.22` slice, mismatched `SDL3_SHA256`, wrong `SDL3_VERSION`, and Homebrew/repo cache paths all failed closed (`rc=1`).
  - Gate `V` `--mutate-tick 10` negative control: `rc=1` (`toy2d/play (primary): first mismatch at tick 10: state_hash expected 11813284255460620755, got 13040664369626119634`, `18.15s`).

## Departures from this plan

1. **Root `package.blood` for Blood `0.0.26` `#8271` (Wave 0):** Added root `package.blood { name: "myaku", entry: "lab_app.main" }` so `apps/lab` retains root `.Ffi` authority while `apps/studio` depends on it; added `is_compiled_project_root` in `pkg/myaku_mcp/project_ops.blood` + regression test so the engine checkout root never shadows creator projects or permits root `project.apply`.
2. **Settled `.12` SDK strategy (EXP-1):** Blood reserves package name `core` for fetched packages, and MCP/shipping generators reject transitive local Git URLs. Wave 5 (`.12`) will use a digest-verified materialized SDK closure rather than `.Git` subpaths.
3. **Generated starter lint cleanliness (Wave 0):** Updated `handle_emit_reload_checkpoint` in `apps/lab/kit_starter.blood` to report stdout write errors (resolving `0.0.26` `silent_catch` warning) and emitted `blood-lint.json` in generated starters so `blood lint --frozen` reports `0` findings.
4. **Hardware / runner / credential probes deferred pending hosts:** `EXP-3` (Windows x64), `EXP-4` (Linux x64 / Steam Runtime), EXP-2 DXIL/Vulkan/D3D12 hardware draw, and EXP-5 physical Intel / Developer ID signing / notarization remain pending reachable runners and Apple signing credentials (`Atlas’s MacBook Pro` and `Thor` unreachable during Wave 0; `MacBook Pro (2)` lacks SDL3/shader tools and is dedicated to Opus 5.6 reviews).
5. **Pre-existing `v0.3.3` release publication gap:** Round 2 review noted GitHub Release assets for tag `v0.3.3` were never published (workflow run `52628243916` cancelled); root `install.sh` and public download links were left on `v0.3.3` (not bumped to unpublished `v0.3.4`) pending explicit release/publish authorization.

