# Myaku (脈) — Slice 10 Plan: Clay-Grade Multi-Style Showcase, High-Quality Render Packs, Demo Videos & Gallery

**Status:** Approved by Kevin for automatic launch right after **Slice 9** is 100% verified on `main`.  
**Inspiration Bar:** Clay Engine (`clayengine.com`) — crisp multi-style visual variety, high-craft composition & lighting, punchy 1080p 60 FPS gameplay/feature videos, and an approachable interactive showcase gallery showing *what the engine and your coding agent can do* — **100% rendered natively on Myaku (Blood + Apple Metal via SDL3 GPU + `myaku record`)**, zero fake or pre-rendered external footage!

---

## Core Quality Mandate: Real Multi-Pass Visual Critique & Iteration (NON-NEGOTIABLE)

**Do NOT accept first-draft renders.** Every single one of the 9 art-style worlds and every feature clip MUST go through a real **render → multimodal vision critique → art/lighting/camera fix → re-render** loop before recording its final 1080p 60 FPS MP4:
1. Capture 2× supersampled beauty stills (`2560×1440` → downsampled `1280×720` or `1920×1080`) + a 6-frame motion contact sheet on real Apple Metal.
2. Send those actual PNGs to an **independent vision reviewer** (`gemini-helium` / `claude-opus-5-6` / `gpt-6.3-astra`) acting as Art Director to grade on a strict bar:
   - **Composition & framing** (strong foreground/midground/background depth, readable focal silhouette, cinematic camera angle, zero clipped edges or awkward empty voids).
   - **Lighting & value hierarchy** (clear warm-vs-cool contrast or deliberate stylized palette, crisp shadows, no blown-out flat whites or muddy crushed blacks, AgX/Neutral matched to style).
   - **Material & asset richness** (custom Baku + Bloodshot procedural hero props & architecture — never bare boxes/placeholders — convincing roughness/metallic/clearcoat/emissive/alpha-cutout variation).
   - **Motion & polish** (smooth camera splines, lively particles/wind/flicker/water, zero foot-skating, zero abrupt A-pose snaps, zero UI overlap over the focal subject).
3. **Iterate at least 2 visual polish passes** on any scene scoring below studio-grade until the Art Director explicitly approves the visual quality!

---

## Track 10A — Three Brand-New Flagship 3D Art-Style Worlds (Custom Assets + Shaders/Presets)

Build three brand-new, super-high-quality playable showcase scenes with custom **Baku** + **Bloodshot** procedural assets (offline cook only — never runtime deps!) and bespoke lighting/post presets:

### 1. Cyberpunk Neon 3D (`scenes/cyberpunk3d.json`)
- **Look & Mood:** Rain-slicked night alley / elevated transit plaza in deep midnight navy/indigo atmospheric fog, drenched in hot magenta, electric cyan, amber streetlamps, and glowing vertical holographic kanji/glyph billboards (`脈` / Myaku signage!).
- **Custom Assets (Baku + Bloodshot):** Modular brutalist/cyber storefront facades with recessed shop bays, awnings, AC units, overhead power cables/pipes, glowing vertical neon signs & holographic street bollards, wet tiled pavement with puddles, sleek street props (vending kiosk, crates, steam vents), and a moody distant skyline silhouette.
- **Rendering Polish:** Low-roughness wet clearcoat asphalt & puddle reflections catching colored neon lights + HDR sky/env, strong emissive signs driving thresholdless Karis bloom halos, flickering warm/cool local spot & point lamps with shadows, drifting soft rain streaks & rising steam vent wisps (soft depth-faded particles), subtle chromatic-clean AgX filmic punch.

### 2. Dark Dungeon — Diablo III / IV Style (`scenes/dungeon3d.json`)
- **Look & Mood:** Classic elevated angled isometric-3/4 gothic crypt / sanctuary vault — heavy carved flagstones, vaulted ribs & broken pillars, iron portcullis/grates, glowing rune altar / relic pedestal, and dramatic pools of warm orange torchlight & brazier fire slicing through cold, misty slate-blue/teal darkness.
- **Custom Assets (Baku + Bloodshot):** Sparse-SDF weathered dungeon stone pillars, gothic arched alcoves, cracked flagstones, iron wall sconces & chained fire braziers, ornate stone altar with glowing arcane relic, scattered bones/urns/crates, wooden dungeon doors, and atmospheric iron grates.
- **Rendering Polish:** Narrower dramatic isometric-3/4 camera (`35°–45°` pitch, tighter FOV for iconic ARPG depth), deep **XeGTAO** stone crevices + multi-bounce warm stone fill, **flickering warm shadowed spot/point torches** creating stark chiaroscuro contrast against dark cool fog, wet/glossy puddle sheen on dark cobblestones, rising ember sparks & subtle floor mist, dressed hero explorer navigating the dungeon corridor (`pkg/nav` + sloped/uneven foot IK) toward the glowing altar!

### 3. Cozy Miniature Isometric 3D (`scenes/cozy_iso3d.json`)
- **Look & Mood:** Pure Clay-Engine charm — crisp orthographic or tight-telephoto miniature diorama on a beveled floating garden terrace / storybook island: a warm timber-and-plaster cottage with terracotta roof tiles, stone chimney puffing gentle soft smoke, glowing warm window panes, miniature vegetable garden & picket fence, winding cobblestone path, tiny stone footbridge over a crystal-clear turquoise brook/pond with lily pads & soft shoreline foam, stylized round-canopy trees swaying gently in the breeze, and warm golden afternoon sunlight!
- **Custom Assets (Baku + Bloodshot):** Hand-composed cozy cottage (timber beams, pitched roof tiles, stone foundation, shuttered glowing windows, chimney, doorway), miniature wooden footbridge, garden beds, barrels, lanterns, stepping stones, stylized tufted trees & bushes, miniature water pond.
- **Rendering Polish:** Crisp orthographic / miniature telephoto camera (showcasing Myaku's `ortho_half_height` / narrow FOV!), clean warm golden-hour key light + soft cool sky fill, gentle bloom on cozy cottage windows, tactile satin/clearcoat ceramic & wood materials, swaying leaves, soft chimney smoke curls, hero character strolling across the garden path!

---

## Track 10B — Elevate Existing 6 Art Styles to Cohesive Showcase Caliber

Polish and visually iterate all 6 existing Myaku art styles so all **9 styles** sit at the same jaw-dropping Clay-Engine bar:
4. **Atmospheric Outdoor Coastline 3D (`scenes/outpost3d.json`)** — golden-hour waves with shoreline foam, pine cliffs, twilight hearth, dressed hero + AI companion along trail, cinematic spline flythrough.
5. **Sunlit Desert Canyon 3D (`scenes/outpost3d_arid.json`)** — data-only biome swap with sculpted red-rock arches, warm dunes, turquoise oasis pool, bright high-sun atmosphere.
6. **Ink-Outlined Stylized / Cel-Shaded 3D (`scenes/courtyard_stylized3d.json`)** — elevate the Slice 8 inked courtyard into a full sunlit sky-shrine plaza with crisp hybrid ink outlines, swaying banners, brass/ceramic props, lush ferns, distant painted-feel misty peaks, and warm brazier sparks.
7. **Pixel-Art 2D with Radiance Cascades GI (`scenes/arcane_library2d.json`)** — polish the gorgeous Slice 8 pixel-art library into an animated living scene: gently swaying warm lanterns, pulsing arcane blue crystals casting live colored bounce light & crisp shadows, drifting golden dust motes, animated sprites/flames, razor-sharp integer scaling + display-res bloom.
8. **High-Contrast Neon Arcade 2D (`scenes/neon2d.json`)** — crisp kinetic showcase clip capturing rapid ricochets, bumper flashes, hitstop freeze-frames, additive bloom trails, and synced arcade synth SFX.
9. **Tactile Clearcoat & Physics Diorama 3D (`scenes/physics_diorama3d.json`)** — studio-lit wooden & marble tabletop toybox with glossy clearcoat spheres, refractive glass orbs, stacked Jenga/domino tower toppling cleanly under Soft Step physics, XPBD soft-body cloth banner/rope swaying, high-speed CCD marble strike, and a quick visual callout of `myaku why --collapse`!

---

## Track 10C — Complete Video & Beauty Render Suite (`showcase/media/`)

Every single video is recorded natively via **`myaku record`** on real Apple Metal (`1920×1080` @ `60 FPS`, H.264 `yuv420p`, `BT.709`, `+faststart`, synced procedural WAV audio where appropriate, phone-friendly file sizes via CRF 18–20):

### 1. Nine Art-Style Showcase Videos + 2× Beauty Stills
- `showcase/media/styles/<slug>.mp4` (6–10 seconds @ 1080p 60 FPS with smooth `pkg/cam` cinematic rails/orbits + synced ambient audio)
- `showcase/media/styles/<slug>.png` (crisp 2× supersampled beauty poster render)
- Covering all 9 styles:
  1. `coastal_outpost` (Atmospheric Outdoor 3D)
  2. `desert_canyon` (Sunlit Desert Biome Swap 3D)
  3. `cyberpunk_neon` (Cyberpunk Neon 3D)
  4. `dark_dungeon` (Dark Dungeon Diablo III/IV Style 3D)
  5. `cozy_isometric` (Cozy Miniature Isometric 3D)
  6. `stylized_shrine` (Ink-Outlined Cel-Shaded 3D)
  7. `pixel_radiance_2d` (Pixel-Art 2D Radiance Cascades GI)
  8. `neon_arcade_2d` (High-Contrast Neon Arcade 2D)
  9. `physics_diorama` (Tactile Clearcoat & Physics Toybox 3D)

### 2. All 13 "What Myaku + Your Agent Can Do" Feature Clips (`showcase/media/features/`)
Mirroring and exceeding `clayengine.com`'s 13 showcase tiles — each a focused 5–8s 1080p 60 FPS MP4 + poster PNG demonstrating real live engine output:
1. `01_build_3d_worlds.mp4` — Continuous terrain + coastal biome swap (`outpost3d` → `outpost3d_arid`)
2. `02_make_2d_games.mp4` — Split/cut between Pixel-Art Radiance Cascades 2D & Neon Arcade 2D
3. `03_setup_physics.mp4` — 3D tower collapse, clearcoat marbles, CCD strike, XPBD soft banner + `myaku why --collapse` overlay/card
4. `04_light_a_scene.mp4` — Live A/B lighting build-up (`Flat 0/7` → `Sky+IBL` → `Shadows+XeGTAO` → `Lamps+Bloom+AgX 7/7` across Courtyard & Dungeon!)
5. `05_integrate_pathfinding.mp4` — Live `pkg/nav` + ORCA crowd/companion weaving cleanly around dungeon pillars & coastal obstacles + `myaku nav why`
6. `06_create_visual_effects.mp4` — Campfire embers, soft depth-faded smoke, rain/steam in Cyberpunk alley, neon impact bursts & hitstop
7. `07_animate_characters.mp4` — Dressed hero explorer with DQS skinning, Dead Blending transitions, XPBD scarf, and sloped two-bone foot IK (zero foot-slip verified!)
8. `08_make_3d_models.mp4` — Procedural Bloodshot SDF rocks/arches/trees + Baku rigged character turnaround showcase
9. `09_build_game_uis.mp4` — Crisp `gameui` HUD, live Effects Switchboard, localized (`en`/`fr`) pause menu & `myaku ui audit`
10. `10_create_cinematic_cameras.mp4` — `pkg/cam` spline dolly, smooth orbit, isometric pan & tick-keyed cuts
11. `11_build_multiplayer.mp4` — Split-view client/server prediction + `Tear` packet-loss/rollback recovery
12. `12_playtest_and_debug.mp4` — Myaku's AI-native superpower: `128×72` semantic visibility mask, temporal foot-slip & causal `why()` diagnostics in action
13. `13_record_gameplay_clips.mp4` — One-command `myaku record` deterministic BT.709 MP4 + synced procedural audio capture

### 3. Hero Sizzle Reel (`showcase/media/myaku_sizzle_reel.mp4`)
- A tight, punchy **45–60 second 1080p 60 FPS trailer** edited via `ffmpeg` cutting briskly on a steady beat across all 9 art styles (Coastal Outpost → Cyberpunk Neon → Dark Dungeon → Cozy Miniature Isometric → Ink-Outlined Shrine → Pixel-Art Radiance Cascades 2D → Neon Arcade 2D → Desert Canyon → Physics Diorama) with crisp subtle bottom-left style captions and a synthesized Blood procedural music/SFX track!

---

## Track 10D — Clay-Style Self-Contained Showcase Gallery (`showcase/index.html`) & Verification (`smoke-10`)

### 1. Showcase Gallery Webpage (`showcase/index.html`)
- A clean, fast, zero-build-step self-contained static showcase page inspired by `clayengine.com` (clean craft, high contrast, zero generic AI-slop purple gradients or emoji grids!):
  - **Hero Section:** Myaku (脈) logo (`assets/logo.png`), crisp positioning ("A native 2D & 3D game engine written 100% in Blood — built for humans and coding agents"), and autoplay/playable **Hero Sizzle Reel** (`myaku_sizzle_reel.mp4`).
  - **"9 Art Styles, One Engine" Interactive Gallery:** Looping muted preview video cards (click to expand with audio / view 2× beauty still) with filter pills (`All`, `3D Realistic`, `3D Stylized`, `Isometric`, `2D`) showing every art style side by side.
  - **"Before / After Lighting" Interactive Comparison:** Interactive drag-slider comparing `Flat 0/7` vs `Full PBR + AgX + XeGTAO + Bloom` renders.
  - **"What Your Agent Can Do" 13-Tile Showcase Grid:** Every one of the 13 capabilities with its looping video clip, concise caption, and the exact real `myaku` CLI command that powers it.
  - **Architecture & Proof Strip:** Real verified test count, 100% Blood + thin SDL3 GPU, native macOS/Linux/Windows Steam target, and determinism/observability highlights.
- **No runtime bloat:** `showcase/` stays strictly outside `myaku-player` shipping binaries (verified by `tools/package_release.sh --verify`).

### 2. Verification Gates (`smoke-10` + Visual QA Ledger)
1. **Zero-fake / native capture guarantee:** Every MP4 & PNG in `showcase/media/` is generated reproducibly by a checked-in script (`tools/render_showcase.sh`) invoking `myaku-lab` (`myaku record` + `capture-6` / `capture-9` / `capture-10`) + `ffmpeg` muxing.
2. **FFprobe technical gate:** Every single MP4 passes `ffprobe` verification: `codec=h264`, `pix_fmt=yuv420p`, `color_space=bt709`, `60 fps`, exact resolution, non-empty duration, `+faststart` moov atom, and non-silent audio track where expected.
3. **Multimodal Art-Director Sign-Off:** Every one of the 9 art-style stills + video contact sheets has an explicit recorded Art-Director visual pass (zero black frames, zero NaN blooms, zero floating props, zero clipped hero silhouettes, strong lighting & composition).
4. **Full Regression & Release Gate:** All existing workspace tests (`blood check`, `0` lint findings, `MTL_DEBUG_LAYER=1 blood test --engine native`, all smokes `--headless` through `smoke-10`, and `tools/package_release.sh --verify`) stay 100% green on `main`.
