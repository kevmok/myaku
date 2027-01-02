#!/usr/bin/env bash
# Fast inline shipping player isolation gate for macOS and Linux CI.
# Preserves all symbol, strings, and `blood pkg why` predicates from
# tools/package_release.sh and the Linux CI symbol gate without running
# full end-to-end packaging (which remains in release.yml).
set -euo pipefail
export LC_ALL=C

root=$(cd "$(dirname "$0")/../.." && pwd -P)
cd "$root"

scratch="$(mktemp -d "${TMPDIR:-/tmp}/myaku-isolation.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT

player="$scratch/myaku-player-symbols"
blood build --frozen --release --symbols apps/player -o "$player"
actual_backend="$(cd "$scratch" && ./myaku-player-symbols --backend-version)"
[[ "$actual_backend" == 3004022 ]] || {
  echo "isolation: expected --backend-version 3004022, got '$actual_backend'" >&2
  exit 1
}

strings "$player" > "$scratch/strings"
if grep -E 'ProfRing|myaku\.cpu|myaku\.frame|--trace-out|myaku_verify_myaku_verify\.|verify_verify\.' "$scratch/strings"; then
  echo "isolation: Studio CPU trace or invariant test code leaked into myaku-player" >&2
  exit 1
fi
if grep -E 'ObjectIdFragUniform|ObjectId3DFragUniform|capture_scene_rgba|capture_object_id_rgba|capture_frame_rgba|capture_visibility_|capture_vfx_overdraw|read_object_ids|run_object_id_readback|init_with_diagnostics|record_picking_draws|record_object_id_draws|terrain_id_draws|cook_clip|register_cooked_|cook_impacts|attach_cooked_footsteps|bloodshot_export|TearHost|SandboxInspector|Showcase10|feature_clips_10|sizzle_audio|smoke_10|ArcaneLibrary|showcase/media' "$scratch/strings"; then
  echo "isolation: lab diagnostics strings leaked into myaku-player" >&2
  exit 1
fi
if grep -E 'recipes/bloodshot|cook_bloodshot_glb|Bloodshot|Baku' "$scratch/strings"; then
  echo "isolation: asset cooking tool strings leaked into myaku-player" >&2
  exit 1
fi
if grep -E 'myaku://artifacts|Mcp-Session-Id|server/discover|io\.modelcontextprotocol|codemode|myaku_mcp|forbidden_origin|forbidden_host|why_collapse|DiskArtifactStore|LiveMcpBridge|JailedPath|MyakuEngineHost|__myaku_dispatch|lua\.Vm|HttpMcpState|LoopbackHttp|jsonrpc|mcp_stdio' "$scratch/strings"; then
  echo "isolation: MCP/CodeMode/Lua/HTTP strings leaked into myaku-player" >&2
  exit 1
fi
if grep -E 'myaku-studio-contract/|NeutralStudio|ModelWorkbench|VfxFloor|VfxAudition|AuditionTake|VfxOverdrawUniform|vfx_overdraw|vfx_sheet|vfx_bundle|studio_vfx|ui metal:|blood_ui_|ui_app|studio_app|studio_bloodui|studio_sdl_gameui' "$scratch/strings"; then
  echo "isolation: Studio or Blood UI strings leaked into myaku-player" >&2
  exit 1
fi
if grep -E 'myaku\.plugin\.abi@|myaku\.ext\.|__myaku_extensions' "$scratch/strings"; then
  echo "isolation: local plugin host strings leaked into myaku-player" >&2
  exit 1
fi
if grep -E 'mp_services|StandaloneRelayServer|HeadlessVerifierService' "$scratch/strings"; then
  echo "isolation: self-hosted service strings leaked into myaku-player" >&2
  exit 1
fi

nm "$player" > "$scratch/symbols"
grep -Eq 'blood[$]player_player\.main[$]' "$scratch/symbols" || {
  echo "isolation: missing expected entry symbol blood\$player_player.main\$ (nm gate would be vacuous)" >&2
  exit 1
}

if grep -E 'blood[$](audio_cook_audio_cook|author_author|draw_diag_draw_diag|inspector_inspector|lab_lab|lab_app_lab_app|observe_observe|plugin_plugin|codemode_codemode|myaku_mcp_myaku_mcp|mcp_mcp|mcp\.stdio_mcp\.stdio|lua_lua|jsonrpc_jsonrpc|http_http|baku_baku)[.$]|capture_scene_rgba|capture_object_id_rgba|capture_frame_rgba|capture_visibility_|capture_vfx_overdraw|read_object_ids|run_object_id_readback|init_with_diagnostics|record_picking_draws|record_object_id_draws|terrain_id_draws|cook_clip|register_cooked_|cook_impacts|attach_cooked_footsteps' "$scratch/symbols"; then
  echo "isolation: Author/inspector/draw_diag/audio_cook/lab/observe/plugin/MCP/CodeMode/Lua/HTTP/Baku symbols leaked into myaku-player" >&2
  exit 1
fi
if grep -E 'mp_services|StandaloneRelayServer|HeadlessVerifierService' "$scratch/symbols"; then
  echo "isolation: self-hosted service symbols leaked into myaku-player" >&2
  exit 1
fi
if grep -E '_blood_(ui|mac)_' "$scratch/symbols"; then
  echo "isolation: Blood UI native host symbols leaked into myaku-player" >&2
  exit 1
fi
# ui.authority, ui.tokens and ui.doc are allowed: gameui depends on them.
if grep -E 'blood[$](studio_studio|studio_app_studio_app|studio_bloodui_studio_bloodui|studio_sdl_gameui_studio_sdl_gameui|ui_ui|ui\.(app|engine|desktop|handoff|inbox|render_plan|terminal|web|smoke|kit|motion|canvas)_ui\.(app|engine|desktop|handoff|inbox|render_plan|terminal|web|smoke|kit|motion|canvas))[.$]|VfxFloor|VfxAudition|AuditionTake|VfxOverdrawUniform|vfx_overdraw|vfx_sheet|vfx_bundle|studio_vfx' "$scratch/symbols"; then
  echo "isolation: Studio or Blood UI symbols leaked into myaku-player" >&2
  exit 1
fi

blood pkg why ui.authority > "$scratch/why" 2>&1 || {
  echo "isolation: blood pkg why ui.authority failed" >&2
  cat "$scratch/why" >&2
  exit 1
}
grep -Eq '^ *player -> gameui -> ui\.authority$' "$scratch/why" || {
  echo "isolation: dependency gate would be vacuous" >&2
  exit 1
}

for dep in audio_cook author draw_diag inspector lab lab_app observe plugin project_build studio studio_app studio_bloodui studio_sdl_gameui ui ui.app codemode myaku_mcp mcp lua jsonrpc http baku compat_tool myaku_verify verify mp_services; do
  blood pkg why "$dep" > "$scratch/why" 2>&1 || true
  if grep -E '^ *player -> ' "$scratch/why" | grep -Fv -- '-[test]->'; then
    echo "isolation: apps/player unexpectedly depends on $dep" >&2
    exit 1
  fi
done

echo "[ok] Player strings, symbol & dependency isolation verified ($(uname -s))."
