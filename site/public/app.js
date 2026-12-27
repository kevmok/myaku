"use strict";

/* ============================================================================
   DATA CATALOG: 11 NATIVE WORLDS + 5 AGENT WORKFLOWS + 13 CAPABILITIES
   Zero em-dashes or en-dashes anywhere in copy.
   ============================================================================ */

const WORLDS = [
  {
    id: "pixel_platformer_2d",
    title: "Moonlit Shrine Platformer",
    category: "2d",
    kindLabel: "2D platformer",
    summary: "Coyote time, wall-jumps, air-dash bursts, and 2D Radiance Cascades GI on a scrolling 320x180 pixel grid.",
    video: "media/styles/pixel_platformer_2d.mp4?v=1",
    still: "media/styles/pixel_platformer_2d.png",
    scene: "scenes/platformer2d.json",
    lighting: "Scrolling world-snapped Radiance Cascades GI, swaying vermilion lanterns, bounce springs, and cyan spirit gems",
    format: "8 seconds, 1920x1080 at 60 fps, 6x integer pixel upscale",
    cmd: "myaku-lab record scenes/platformer2d.json --ticks 480 --fps 60 --out out.mp4",
  },
  {
    id: "topdown_rpg_2d",
    title: "Lantern Crypt Action RPG",
    category: "2d",
    kindLabel: "2D top-down RPG",
    summary: "Torchlight casting live JFA SDF shadows around stone columns while spectral guardians patrol via A* pathfinding.",
    video: "media/styles/topdown_rpg_2d.mp4",
    still: "media/styles/topdown_rpg_2d.png",
    scene: "scenes/topdown_rpg2d.json",
    lighting: "Live moving torch JFA SDF shadows, 2.5D normal-mapped stonework, ignited arcane runes, and golden chest bloom",
    format: "8 seconds, 1920x1080 at 60 fps, 6x integer pixel upscale",
    cmd: "myaku-lab record scenes/topdown_rpg2d.json --ticks 480 --fps 60 --out out.mp4",
  },
  {
    id: "cyberpunk_neon",
    title: "Cyberpunk Neon",
    category: "stylized",
    kindLabel: "3D nocturnal",
    summary: "Wet clearcoat asphalt reflecting layered neon signs under rain, drifting steam, and AgX tone mapping.",
    video: "media/styles/cyberpunk_neon.mp4",
    still: "media/styles/cyberpunk_neon.png",
    scene: "scenes/cyberpunk3d.json",
    lighting: "5 point lamps and 1 spot, PCSS shadows, Karis bloom, night fog, rain, and steam",
    format: "8 seconds, 1920x1080 at 60 fps, H.264 BT.709 and AAC",
    cmd: "myaku-lab record scenes/cyberpunk3d.json --cam scenes/cams/cyberpunk3d.cam.json --ticks 480 --fps 60 --out out.mp4",
  },
  {
    id: "dark_dungeon",
    title: "Dark Dungeon",
    category: "isometric",
    kindLabel: "Isometric ARPG",
    summary: "Chiaroscuro torchlight cutting through cold dungeon floor fog with XeGTAO grounding every stone rib.",
    video: "media/styles/dark_dungeon.mp4",
    still: "media/styles/dark_dungeon.png",
    scene: "scenes/dungeon3d.json",
    lighting: "5 point lamps and 1 spot, PCSS shadows, XeGTAO contact darkening, low floor fog",
    format: "8 seconds, 1920x1080 at 60 fps, H.264 BT.709 and AAC",
    cmd: "myaku-lab record scenes/dungeon3d.json --cam scenes/cams/dungeon3d.cam.json --ticks 480 --fps 60 --out out.mp4",
  },
  {
    id: "cozy_isometric",
    title: "Cozy Miniature Isometric",
    category: "isometric",
    kindLabel: "Orthographic 3D",
    summary: "True orthographic camera over a sunlit miniature cottage garden with warm lantern windows and drifting petals.",
    video: "media/styles/cozy_isometric.mp4",
    still: "media/styles/cozy_isometric.png",
    scene: "scenes/cozy_iso3d.json",
    lighting: "Warm afternoon sun with PCSS shadows, 6 point lamps, gentle bloom, Filmic tone map",
    format: "8 seconds, 1920x1080 at 60 fps, H.264 BT.709 and AAC",
    cmd: "myaku-lab record scenes/cozy_iso3d.json --cam scenes/cams/cozy_iso3d.cam.json --ticks 480 --fps 60 --out out.mp4",
  },
  {
    id: "coastal_outpost",
    title: "Coastal Outpost",
    category: "3d",
    kindLabel: "3D outdoor",
    summary: "Golden-hour coastal terrain, animated shoreline surf, and warm hearth lamps over a deterministic world.",
    video: "media/styles/coastal_outpost.mp4",
    still: "media/styles/coastal_outpost.png",
    scene: "scenes/outpost3d.json",
    lighting: "Golden-hour HDR sky and sun, split-sum IBL, 3 point lamps, bloom, and coastal fog",
    format: "8 seconds, 1920x1080 at 60 fps, H.264 BT.709 and AAC",
    cmd: "myaku-lab record scenes/outpost3d.json --cam scenes/cams/outpost3d_showcase.cam.json --ticks 480 --fps 60 --out out.mp4",
  },
  {
    id: "stylized_shrine",
    title: "Stylized Sky-Shrine",
    category: "stylized",
    kindLabel: "Stylized 3D",
    summary: "Hybrid depth-and-normal ink outlines layered cleanly over physically shaded stone, lanterns, and mist.",
    video: "media/styles/stylized_shrine.mp4",
    still: "media/styles/stylized_shrine.png",
    scene: "scenes/courtyard_stylized3d.json",
    lighting: "Ink outline pass over PBR materials, 4 point lamps, 1 spot, PCSS shadows, blue atmospheric fog",
    format: "8 seconds, 1920x1080 at 60 fps, H.264 BT.709 and AAC",
    cmd: "myaku-lab record scenes/courtyard_stylized3d.json --cam scenes/cams/courtyard_stylized3d.cam.json --ticks 480 --fps 60 --out out.mp4",
  },
  {
    id: "pixel_radiance_2d",
    title: "Arcane Library 2D",
    category: "2d",
    kindLabel: "2D pixel GI",
    summary: "Swaying brass lanterns and pulsing sapphire crystals driving real-time 2D Radiance Cascades on a crisp pixel grid.",
    video: "media/styles/pixel_radiance_2d.mp4",
    still: "media/styles/pixel_radiance_2d.png",
    scene: "scenes/arcane_library2d.json",
    lighting: "Hanging lanterns and emissive crystals feeding GPU Radiance Cascades plus display-resolution bloom",
    format: "6 seconds, 1920x1080 at 60 fps, 6x integer pixel upscale",
    cmd: "myaku-lab record scenes/arcane_library2d.json --ticks 360 --fps 60 --out out.mp4",
  },
  {
    id: "desert_canyon",
    title: "Desert Canyon",
    category: "3d",
    kindLabel: "3D biome swap",
    summary: "The coastal outpost transformed into a sunlit red-rock canyon through data edits alone, with zero code changes.",
    video: "media/styles/desert_canyon.mp4",
    still: "media/styles/desert_canyon.png",
    scene: "scenes/outpost3d_arid.json",
    lighting: "High desert HDR sky and sun, dry atmospheric haze, warm bounce fill, Filmic tone map",
    format: "8 seconds, 1920x1080 at 60 fps, H.264 BT.709 and AAC",
    cmd: "myaku-lab record scenes/outpost3d_arid.json --cam scenes/cams/outpost3d_arid.cam.json --ticks 480 --fps 60 --out out.mp4",
  },
  {
    id: "physics_diorama",
    title: "Physics Diorama",
    category: "stylized",
    kindLabel: "3D physics",
    summary: "Continuous collision detection drives a clean strike through a timber tower alongside XPBD cloth banners.",
    video: "media/styles/physics_diorama.mp4",
    still: "media/styles/physics_diorama.png",
    scene: "scenes/physics_diorama3d.json",
    lighting: "3 point lamps and 1 spot, PCSS shadows, clearcoat glass, and AgX tone mapping",
    format: "7 seconds, 1920x1080 at 60 fps, H.264 BT.709 and AAC",
    cmd: "myaku-lab record scenes/physics_diorama3d.json --cam scenes/cams/physics_diorama3d.cam.json --ticks 420 --fps 60 --out out.mp4",
  },
  {
    id: "neon_arcade_2d",
    title: "Neon Arcade 2D",
    category: "2d",
    kindLabel: "2D HDR arcade",
    summary: "Fast geometric ricochets, deterministic hitstop frames, particle sparks, and crisp HDR bloom.",
    video: "media/styles/neon_arcade_2d.mp4",
    still: "media/styles/neon_arcade_2d.png",
    scene: "scenes/neon2d.json",
    lighting: "Pure emissive vector shapes feeding high-contrast HDR bloom above a 0.85 threshold",
    format: "7 seconds, 1920x1080 at 60 fps, H.264 BT.709 and AAC",
    cmd: "myaku-lab record scenes/neon2d.json --cam scenes/cams/neon2d_showcase.cam.json --ticks 420 --fps 60 --out out.mp4",
  },
];

const WORKFLOWS = {
  patch: {
    prompt: "\"Turn the coastal outpost into an arid red-rock canyon and verify the camera still frames the tower cleanly.\"",
    cmd: "$ myaku-lab patch-3d scenes/outpost3d_arid.json --verify && myaku-lab capture-10 canyon.png --scene scenes/outpost3d_arid.json --ticks 460",
    output: "[Observed] canyon.png 1920x1080 tick=460 density=2x luma mean=104.22 clipped=0.14% nonfinite=0\n[Observed] transactional checkpoint restored: 0 broken entities",
    note: "Scene JSON and Blood game code reload cleanly against verified checkpoints so agents iterate rapidly without breaking live state.",
    video: "media/features/01_build_3d_worlds.mp4",
    still: "media/features/01_build_3d_worlds.png",
    caption: "Data-only biome swap from Coastal Outpost to Desert Canyon",
    copyCmd: "myaku-lab capture-10 canyon.png --scene scenes/outpost3d_arid.json --ticks 460",
  },
  physics: {
    prompt: "\"Why did the wooden watchtower collapse early on tick 74 instead of holding until the projectile impact?\"",
    cmd: "$ myaku-lab why-3d --collapse --scene scenes/physics_diorama3d.json --ticks 180",
    output: "[Observed] root_cause tick=72 entity=striker_ball -> contact_impulse=41.8 N*s on pillar_se\n[Observed] cascade chain: pillar_se (t=72) -> lintel_upper (t=75) -> roof_cap (t=79)",
    note: "Myaku records a deterministic impulse ledger inside phys2 and phys3. Agents get the exact first contact and causal chain in milliseconds.",
    video: "media/features/03_setup_physics.mp4",
    still: "media/features/03_setup_physics.png",
    caption: "CCD striker impact and deterministic collapse ledger",
    copyCmd: "myaku-lab why-3d --collapse --scene scenes/physics_diorama3d.json --ticks 180",
  },
  nav: {
    prompt: "\"Our companion NPC hesitated near the bridge entrance. Check if the NavMesh corridor is too narrow or blocked.\"",
    cmd: "$ myaku-lab nav why --3d bridge && myaku-lab nav audit --3d",
    output: "[Observed] path=valid polygons=14 length=18.42m clearance_min=0.62m\n[Observed] ORCA avoidance resolved 2 peer crossings with 0 stalls",
    note: "Agents do not need to guess why an NPC got stuck. NavMesh polygons, JPS+ corridors, and ORCA avoidance decisions explain themselves directly.",
    video: "media/features/05_integrate_pathfinding.mp4",
    still: "media/features/05_integrate_pathfinding.png",
    caption: "NavMesh routing with live ORCA crowd avoidance",
    copyCmd: "myaku-lab nav why --3d bridge && myaku-lab nav audit --3d",
  },
  vision: {
    prompt: "\"Check whether the character is visible on screen during the walk cycle and make sure feet do not slide on slopes.\"",
    cmd: "$ myaku-lab visibility --ticks 45 && myaku-lab temporal --ticks 90 --digest",
    output: "[Observed] visibility 128x72 object-ID: hero=6.8% screen coverage, occluded=0%\n[Observed] temporal digest: cumulative foot_slip=0.004m (PASS < 0.02m)",
    note: "A 128x72 semantic object-ID buffer lets any coding agent read exact screen coverage in a handful of tokens, paired with strict foot-slip checks.",
    video: "media/features/07_animate_characters.mp4",
    still: "media/features/07_animate_characters.png",
    caption: "Skinned character IK, cloth scarf, and foot-slip verification",
    copyCmd: "myaku-lab visibility --ticks 45 && myaku-lab temporal --ticks 90 --digest",
  },
  netcode: {
    prompt: "\"Stress-test our authoritative server and predicted clients under heavy packet loss and confirm zero state desync.\"",
    cmd: "$ myaku-lab tear-campaign --seed 7 --runs 16 && myaku-lab compare-peers server client.1 --fault lossy",
    output: "[Observed] Tear fault campaign: 16/16 seeds converged under 18% loss + jitter\n[Observed] compare-peers: 0 divergent ticks after rollback reconciliation",
    note: "Myaku ships with built-in rollback prediction and the Tear fault-injection runner so multiplayer regressions fail loudly in CI.",
    video: "media/features/11_build_multiplayer.mp4",
    still: "media/features/11_build_multiplayer.png",
    caption: "Authoritative rollback peers under simulated network faults",
    copyCmd: "myaku-lab tear-campaign --seed 7 --runs 16 && myaku-lab compare-peers server client.1 --fault lossy",
  },
};

const CAPABILITIES = [
  {
    title: "Build 3D worlds",
    summary: "Terrain, water, sky, scatter, and cameras live in clean JSON scenes. Change the data file and a coastal outpost becomes a desert canyon.",
    video: "media/features/01_build_3d_worlds.mp4",
    still: "media/features/01_build_3d_worlds.png",
    cmd: "myaku-lab capture-10 out.png --scene scenes/outpost3d_arid.json --ticks 460",
  },
  {
    title: "Make 2D games",
    summary: "Build crisp pixel-art platformers and top-down dungeons with GPU Radiance Cascades GI, or fast HDR neon arcades.",
    video: "media/features/02_make_2d_games.mp4",
    still: "media/features/02_make_2d_games.png",
    cmd: "myaku-lab record scenes/platformer2d.json --ticks 480 --fps 60 --out out.mp4",
  },
  {
    title: "Set up physics",
    summary: "Run deterministic 2D and 3D soft-step solvers with CCD and XPBD cloth, then ask why a structure fell and read the exact first impulse.",
    video: "media/features/03_setup_physics.mp4",
    still: "media/features/03_setup_physics.png",
    cmd: "myaku-lab why-3d --collapse --scene scenes/physics_diorama3d.json --ticks 180",
  },
  {
    title: "Light a scene",
    summary: "Toggle HDR sky, IBL, PCSS shadows, XeGTAO, point lamps, Karis bloom, and AgX tone mapping independently and film the buildup.",
    video: "media/features/04_light_a_scene.mp4",
    still: "media/features/04_light_a_scene.png",
    cmd: "myaku-lab feature-clip lighting-buildup --ticks 480 --out out.mp4",
  },
  {
    title: "Integrate pathfinding",
    summary: "Route characters across 2D grids and 3D NavMeshes with JPS+, flow fields, and ORCA local avoidance, backed by causal route explanations.",
    video: "media/features/05_integrate_pathfinding.mp4",
    still: "media/features/05_integrate_pathfinding.png",
    cmd: "myaku-lab nav why --3d bridge && myaku-lab nav audit --3d",
  },
  {
    title: "Create visual effects",
    summary: "Drive rain streaks, hearth embers, drifting steam, lantern motes, and dash sparks with synchronized procedural audio.",
    video: "media/features/06_create_visual_effects.mp4",
    still: "media/features/06_create_visual_effects.png",
    cmd: "myaku-lab record scenes/cyberpunk3d.json --ticks 480 --fps 60 --out out.mp4",
  },
  {
    title: "Animate characters",
    summary: "Evaluate skeletal skinning, inertialized blending, slope IK, and cloth scarves, then check motion cleanliness with automated foot-slip digests.",
    video: "media/features/07_animate_characters.mp4",
    still: "media/features/07_animate_characters.png",
    cmd: "myaku-lab temporal --ticks 90 --digest",
  },
  {
    title: "Make 3D models",
    summary: "Author textured PBR props and rigged characters offline through Bloodshot and Baku, then validate every GLB before packing.",
    video: "media/features/08_make_3d_models.mp4",
    still: "media/features/08_make_3d_models.png",
    cmd: "myaku-lab asset validate assets/showcase/cozy_iso/cozy_cottage.glb",
  },
  {
    title: "Build game UIs",
    summary: "Build localized HUDs and pause menus with automated layout overlap, clipping, and missing-glyph audits across locales.",
    video: "media/features/09_build_game_uis.mp4",
    still: "media/features/09_build_game_uis.png",
    cmd: "myaku-lab ui audit --mode hud --locale fr --paused",
  },
  {
    title: "Create cinematic cameras",
    summary: "Author dollies, orbits, cuts, and true orthographic isometric rails in tick-locked JSON timelines with zero camera drift.",
    video: "media/features/10_create_cinematic_cameras.mp4",
    still: "media/features/10_create_cinematic_cameras.png",
    cmd: "myaku-lab record scenes/cozy_iso3d.json --cam scenes/cams/cozy_iso3d.cam.json --out out.mp4",
  },
  {
    title: "Build multiplayer",
    summary: "Simulate authoritative servers and predicted rollback clients while Tear injects packet loss, jitter, reordering, and duplication.",
    video: "media/features/11_build_multiplayer.mp4",
    still: "media/features/11_build_multiplayer.png",
    cmd: "myaku-lab tear-campaign --seed 7 --runs 16 && myaku-lab compare-peers server client.1 --fault lossy",
  },
  {
    title: "Playtest and debug",
    summary: "Read what is actually visible from a 128x72 object-ID map, step ticks deterministically, and assert invariants in CI.",
    video: "media/features/12_playtest_and_debug.mp4",
    still: "media/features/12_playtest_and_debug.png",
    cmd: "myaku-lab visibility --ticks 45 && myaku-lab why --collapse",
  },
  {
    title: "Record gameplay clips",
    summary: "One command renders 1080p60 BT.709 H.264 video with synced stereo procedural audio and verifies every stream with ffprobe.",
    video: "media/features/13_record_gameplay_clips.mp4",
    still: "media/features/13_record_gameplay_clips.png",
    cmd: "myaku-lab record scenes/outpost3d.json --ticks 480 --fps 60 --out clip.mp4",
  },
];

/* ============================================================================
   QUERY HOOKS FOR DETERMINISTIC QA (?p=, ?screenshot=1, ?reducedMotion=1)
   ============================================================================ */
const params = new URLSearchParams(window.location.search);
const isScreenshotMode = params.get("screenshot") === "1";
const forcedReducedMotion = params.get("reducedMotion") === "1";
const forcedP = params.has("p") ? Math.max(0, Math.min(1, Number(params.get("p")))) : null;
const mediaReduced = window.matchMedia("(prefers-reduced-motion: reduce)");
let reducedMotion = forcedReducedMotion || mediaReduced.matches;

if (isScreenshotMode) document.body.classList.add("qa-screenshot");
if (reducedMotion) document.body.classList.add("reduced-motion");

/* ============================================================================
   RENDER DYNAMIC GALLERIES
   ============================================================================ */
const worldsGrid = document.getElementById("worlds-grid");
const capGrid = document.getElementById("cap-grid");
let previewsPaused = reducedMotion || isScreenshotMode;

function renderWorlds(filter = "all") {
  const list = filter === "all" ? WORLDS : WORLDS.filter((w) => w.category === filter);
  worldsGrid.dataset.count = String(list.length);
  worldsGrid.innerHTML = list
    .map(
      (w) => `
      <article class="world-item" data-world-id="${w.id}">
        <div class="video-well">
          <video src="${w.video}" poster="${w.still}" width="1920" height="1080" muted loop playsinline preload="metadata" tabindex="-1" aria-hidden="true"></video>
        </div>
        <div class="world-meta">
          <h3><a class="card-link" href="${w.video}" data-open-world="${w.id}" aria-haspopup="dialog">${w.title}</a></h3>
          <span class="world-kind">${w.kindLabel}</span>
          <p>${w.summary}</p>
        </div>
      </article>`,
    )
    .join("");
  observeVideos(worldsGrid);
}

function renderCapabilities() {
  capGrid.innerHTML = CAPABILITIES.map(
    (c, idx) => `
    <article class="cap-item">
      <div class="video-well">
        <video src="${c.video}" poster="${c.still}" width="1920" height="1080" muted loop playsinline preload="metadata" tabindex="-1" aria-hidden="true"></video>
      </div>
      <h3><a class="card-link" href="${c.video}" data-open-cap="${idx}" aria-haspopup="dialog">${c.title}</a></h3>
      <p>${c.summary}</p>
      <div class="cap-cmd">
        <code>${c.cmd}</code>
        <button class="copy-light" type="button" data-copy-text="${c.cmd.replace(/"/g, "&quot;")}" aria-label="Copy command for ${c.title}">Copy</button>
      </div>
    </article>`,
  ).join("");
  observeVideos(capGrid);
}

/* ============================================================================
   LAZY VIEWPORT VIDEO PLAYBACK
   ============================================================================ */
const activeVideos = new Set();
const videoObserver = new IntersectionObserver(
  (entries) => {
    for (const entry of entries) {
      const vid = entry.target;
      if (entry.isIntersecting && !previewsPaused) {
        activeVideos.add(vid);
        vid.play().catch(() => {});
      } else {
        activeVideos.delete(vid);
        vid.pause();
      }
    }
  },
  { rootMargin: "120px 0px", threshold: 0.15 },
);

function observeVideos(root) {
  root.querySelectorAll("video").forEach((v) => {
    videoObserver.observe(v);
  });
}

/* ============================================================================
   3-PLANE NANO BANANA PARALLAX ENGINE + HEADER REVEAL
   ============================================================================ */
const headerEl = document.getElementById("corner-header");
const coverSection = document.getElementById("cover");
const coverScene = document.getElementById("cover-scene");
const coverTitleLayer = document.getElementById("cover-title-layer");
const coverCopyLayer = document.getElementById("cover-copy-layer");
const coverMid = document.getElementById("cover-mid");
const coverNearLeft = document.getElementById("cover-near-left");
const coverNearRight = document.getElementById("cover-near-right");

const agentSection = document.getElementById("agent-workflow");
const agentScene = document.getElementById("agent-scene");
const agentNear = document.getElementById("agent-near");

const finaleSection = document.getElementById("finale");
const finaleScene = document.getElementById("finale-scene");
const finaleMid = document.getElementById("finale-mid");

let ptrX = 0;
let ptrY = 0;
let curPtrX = 0;
let curPtrY = 0;
const finePointer = window.matchMedia("(pointer: fine)").matches;

if (finePointer && !reducedMotion && !isScreenshotMode) {
  window.addEventListener(
    "pointermove",
    (e) => {
      ptrX = (e.clientX / window.innerWidth - 0.5) * 2;
      ptrY = (e.clientY / window.innerHeight - 0.5) * 2;
    },
    { passive: true },
  );
}

function clamp01(v) {
  return Math.max(0, Math.min(1, v));
}

function updateParallax() {
  const scrollY = window.scrollY || 0;
  const vh = window.innerHeight || 900;

  // Reveal minimal corner header strictly after scrolling off p = 0
  const showHeader = scrollY > Math.min(120, vh * 0.14);
  headerEl.classList.toggle("is-visible", showHeader);
  headerEl.inert = !showHeader;

  if (reducedMotion) return;

  // Smooth fine pointer easing
  curPtrX += (ptrX - curPtrX) * 0.08;
  curPtrY += (ptrY - curPtrY) * 0.08;

  // 1. Opening 3-Plane Cover Parallax
  const coverRect = coverSection.getBoundingClientRect();
  const coverScrollSpan = Math.max(1, coverSection.offsetHeight - vh);
  const cp = clamp01(-coverRect.top / coverScrollSpan);

  if (coverRect.bottom > -80) {
    const px = curPtrX;
    const py = curPtrY;

    // Distant twilight mountains: gentle push-in + subtle opposing pointer drift
    const sceneScale = 1.06 + cp * 0.08;
    const sceneY = cp * -3.2 + py * 0.6;
    const sceneX = px * 0.65;
    coverScene.style.transform = `translate3d(${sceneX.toFixed(2)}%, ${sceneY.toFixed(2)}%, 0) scale(${sceneScale.toFixed(4)})`;

    // Sandwiched monumental MYAKU title: rises softly and fades cleanly as you pass through the torii
    const titleY = cp * -14 + py * -0.5;
    const titleX = px * -0.4;
    const titleOp = clamp01(1 - cp * 1.45);
    coverTitleLayer.style.transform = `translate3d(${titleX.toFixed(2)}%, ${titleY.toFixed(2)}%, 0)`;
    coverTitleLayer.style.opacity = titleOp.toFixed(3);

    // Upper-sky supporting copy & CTA: clears smoothly
    const copyY = cp * -22;
    const copyOp = clamp01(1 - cp * 1.7);
    coverCopyLayer.style.transform = `translate3d(0, ${copyY.toFixed(2)}%, 0)`;
    coverCopyLayer.style.opacity = copyOp.toFixed(3);

    // Mid-plane torii beam & stone lantern: grounded low at p=0 (showing glowing pavilions & overlapping title base), pushes down/forward on scroll
    const midY = 5.5 + cp * 24 + py * -1.1;
    const midX = px * -1.4;
    const midScale = 1.02 + cp * 0.14;
    coverMid.style.transform = `translate3d(${midX.toFixed(2)}%, ${midY.toFixed(2)}%, 0) scale(${midScale.toFixed(4)})`;

    // Near-lens temple eaves & vermilion lanterns: part cleanly outward to left/right on scroll (one-way threshold reveal!)
    const nearOut = cp * 36;
    const nearY = cp * -10 + py * -1.8;
    const nearScale = 1.02 + cp * 0.16;
    const nearBlur = cp > 0.25 ? Math.min(5, (cp - 0.25) * 8) : 0;
    coverNearLeft.style.transform = `translate3d(${(-2.5 - nearOut + px * -2.2).toFixed(2)}%, ${nearY.toFixed(2)}%, 0) scale(${nearScale.toFixed(4)})`;
    coverNearRight.style.transform = `translate3d(${(2.5 + nearOut + px * -2.2).toFixed(2)}%, ${nearY.toFixed(2)}%, 0) scale(${nearScale.toFixed(4)})`;
    coverNearLeft.style.filter = nearBlur > 0.15 ? `blur(${nearBlur.toFixed(1)}px)` : "none";
    coverNearRight.style.filter = nearBlur > 0.15 ? `blur(${nearBlur.toFixed(1)}px)` : "none";
  }

  // 2. Mid-Page Agent Interlude Parallax (z-scene + kumiko lattice z-near)
  const agRect = agentSection.getBoundingClientRect();
  if (agRect.top < vh && agRect.bottom > 0) {
    const ap = clamp01((vh - agRect.top) / (vh + agRect.height));
    const centered = (ap - 0.5) * 2;
    agentScene.style.transform = `translate3d(0, ${(centered * 4.5).toFixed(2)}%, 0) scale(1.06)`;
    agentNear.style.transform = `translate3d(${(centered * 4.2).toFixed(2)}%, ${(centered * -9.5).toFixed(2)}%, 0)`;
  }

  // 3. Closing Parallax Finale
  const finRect = finaleSection.getBoundingClientRect();
  if (finRect.top < vh && finRect.bottom > 0) {
    const fp = clamp01((vh - finRect.top) / (vh + finRect.height));
    const centered = (fp - 0.5) * 2;
    finaleScene.style.transform = `translate3d(0, ${(centered * 3.5).toFixed(2)}%, 0) scale(1.05)`;
    finaleMid.style.transform = `translate3d(0, ${(centered * -7.5).toFixed(2)}%, 0)`;
  }
}

let rafId = 0;
function scheduleParallax() {
  if (rafId) return;
  rafId = requestAnimationFrame(() => {
    rafId = 0;
    updateParallax();
  });
}

window.addEventListener("scroll", scheduleParallax, { passive: true });
window.addEventListener("resize", scheduleParallax, { passive: true });
if (finePointer && !reducedMotion && !isScreenshotMode) {
  const tickPointer = () => {
    if (window.scrollY < window.innerHeight * 1.6) updateParallax();
    requestAnimationFrame(tickPointer);
  };
  requestAnimationFrame(tickPointer);
}

/* ============================================================================
   HERO REEL CHAPTER SCRUBBER
   ============================================================================ */
const reelVideo = document.getElementById("reel");
const pulseBar = document.getElementById("pulse-bar");
const chapterBtns = Array.from(document.querySelectorAll("#reel-chapters button"));

function syncReelProgress() {
  const dur = reelVideo.duration || 54;
  const cur = reelVideo.currentTime || 0;
  pulseBar.style.setProperty("--p", String(clamp01(cur / dur)));
  const activeIdx = Math.min(chapterBtns.length - 1, Math.floor(cur / 6));
  chapterBtns.forEach((btn, i) => {
    if (i === activeIdx) btn.setAttribute("aria-current", "true");
    else btn.removeAttribute("aria-current");
  });
}

reelVideo.addEventListener("timeupdate", syncReelProgress);
chapterBtns.forEach((btn) => {
  btn.addEventListener("click", () => {
    const t = Number(btn.dataset.t || "0");
    reelVideo.currentTime = t;
    reelVideo.play().catch(() => {});
    syncReelProgress();
  });
});

/* ============================================================================
   WORLD FILTERS + PREVIEW MOTION TOGGLE
   ============================================================================ */
const filterTabs = Array.from(document.querySelectorAll("#world-filters [role='tab']"));
filterTabs.forEach((tab) => {
  tab.addEventListener("click", () => {
    filterTabs.forEach((t) => t.setAttribute("aria-selected", String(t === tab)));
    renderWorlds(tab.dataset.filter || "all");
  });
});

const togglePreviewsBtn = document.querySelector("[data-toggle-previews]");
if (togglePreviewsBtn) {
  if (previewsPaused) togglePreviewsBtn.textContent = "Play motion previews";
  togglePreviewsBtn.addEventListener("click", () => {
    previewsPaused = !previewsPaused;
    togglePreviewsBtn.textContent = previewsPaused ? "Play motion previews" : "Pause motion previews";
    document.querySelectorAll("#worlds-grid video, #cap-grid video, #wf-video").forEach((v) => {
      if (previewsPaused) v.pause();
      else v.play().catch(() => {});
    });
  });
}

/* ============================================================================
   AGENT WORKFLOW TABS
   ============================================================================ */
const wfTabs = Array.from(document.querySelectorAll("#workflow-tabs [role='tab']"));
const wfPrompt = document.getElementById("wf-prompt");
const wfCmd = document.getElementById("wf-cmd");
const wfOutput = document.getElementById("wf-output");
const wfNote = document.getElementById("wf-note");
const wfVideo = document.getElementById("wf-video");
const wfCaption = document.getElementById("wf-caption");
const wfCopy = document.getElementById("wf-copy");

function selectWorkflow(key) {
  const wf = WORKFLOWS[key] || WORKFLOWS.patch;
  wfPrompt.textContent = wf.prompt;
  wfCmd.textContent = wf.cmd;
  wfOutput.textContent = wf.output;
  wfNote.textContent = wf.note;
  wfCaption.textContent = wf.caption;
  wfCopy.dataset.copyText = wf.copyCmd;
  wfVideo.poster = wf.still;
  if (wfVideo.getAttribute("src") !== wf.video) {
    wfVideo.src = wf.video;
    if (!previewsPaused) wfVideo.play().catch(() => {});
  }
}

wfTabs.forEach((tab) => {
  tab.addEventListener("click", () => {
    wfTabs.forEach((t) => t.setAttribute("aria-selected", String(t === tab)));
    selectWorkflow(tab.dataset.workflow);
  });
});

/* ============================================================================
   BEFORE / AFTER LIGHTING SLIDER
   ============================================================================ */
const compareStage = document.getElementById("compare-stage");
const compareDivider = document.getElementById("compare-divider");
const lightingPresets = Array.from(document.querySelectorAll("#lighting-presets [role='tab']"));
let splitPct = 50;

function setSplit(pct, glide = false) {
  splitPct = Math.max(0, Math.min(100, Math.round(pct)));
  compareStage.classList.toggle("glide", glide);
  compareStage.style.setProperty("--x", `${splitPct}%`);
  compareDivider.setAttribute("aria-valuenow", String(splitPct));
  compareDivider.setAttribute("aria-valuetext", `${splitPct}% flat lighting, ${100 - splitPct}% full PBR`);
  lightingPresets.forEach((btn) => {
    btn.setAttribute("aria-selected", String(Number(btn.dataset.x) === splitPct));
  });
}

lightingPresets.forEach((btn) => {
  btn.addEventListener("click", () => setSplit(Number(btn.dataset.x), true));
});

let dragging = false;
function updateFromPointer(clientX) {
  const rect = compareStage.getBoundingClientRect();
  if (!rect.width) return;
  const pct = ((clientX - rect.left) / rect.width) * 100;
  setSplit(pct, false);
}

compareStage.addEventListener("pointerdown", (e) => {
  dragging = true;
  compareStage.setPointerCapture(e.pointerId);
  updateFromPointer(e.clientX);
});
compareStage.addEventListener("pointermove", (e) => {
  if (dragging) updateFromPointer(e.clientX);
});
compareStage.addEventListener("pointerup", () => {
  dragging = false;
});
compareStage.addEventListener("pointercancel", () => {
  dragging = false;
});

compareDivider.addEventListener("keydown", (e) => {
  const step = e.shiftKey ? 10 : 5;
  if (e.key === "ArrowLeft") {
    e.preventDefault();
    setSplit(splitPct - step, false);
  } else if (e.key === "ArrowRight") {
    e.preventDefault();
    setSplit(splitPct + step, false);
  } else if (e.key === "Home") {
    e.preventDefault();
    setSplit(0, true);
  } else if (e.key === "End") {
    e.preventDefault();
    setSplit(100, true);
  }
});

/* ============================================================================
   CINEMA LIGHTBOX & QUICKSTART DIALOGS
   ============================================================================ */
const lightbox = document.getElementById("lightbox");
const lbStage = document.getElementById("lb-stage");
const lbTitle = document.getElementById("lb-title");
const lbDesc = document.getElementById("lb-desc");
const lbFacts = document.getElementById("lb-facts");
const lbCmd = document.getElementById("lb-cmd");
const lbCopy = document.getElementById("lb-copy");
const lbCount = document.getElementById("lb-count");
const lbModeBtns = Array.from(document.querySelectorAll("#lb-mode [role='tab']"));

let lbList = [];
let lbIndex = 0;
let lbMode = "video";

function renderLightbox() {
  const item = lbList[lbIndex];
  if (!item) return;

  lbTitle.textContent = item.title;
  lbDesc.textContent = item.summary;
  lbCount.textContent = `${lbIndex + 1} / ${lbList.length}`;
  lbCmd.textContent = item.cmd;
  lbCopy.dataset.copyText = item.cmd;

  const facts = [];
  if (item.scene) facts.push(["Scene", item.scene]);
  if (item.lighting) facts.push(["Lighting", item.lighting]);
  if (item.format) facts.push(["Capture", item.format]);
  lbFacts.innerHTML = facts.map(([k, v]) => `<div><dt>${k}</dt><dd>${v}</dd></div>`).join("");

  lbModeBtns.forEach((b) => b.setAttribute("aria-selected", String(b.dataset.mode === lbMode)));
  if (lbMode === "still") {
    lbStage.innerHTML = `<img src="${item.still}" width="1920" height="1080" alt="${item.title} beauty still">`;
  } else {
    lbStage.innerHTML = `<video src="${item.video}" poster="${item.still}" width="1920" height="1080" controls autoplay playsinline></video>`;
  }
}

function openLightbox(list, index) {
  lbList = list;
  lbIndex = index;
  lbMode = "video";
  renderLightbox();
  if (!lightbox.open) lightbox.showModal();
}

document.addEventListener("click", (e) => {
  const worldLink = e.target.closest("[data-open-world]");
  if (worldLink) {
    e.preventDefault();
    const id = worldLink.dataset.openWorld;
    const idx = WORLDS.findIndex((w) => w.id === id);
    openLightbox(WORLDS, Math.max(0, idx));
    return;
  }

  const capLink = e.target.closest("[data-open-cap]");
  if (capLink) {
    e.preventDefault();
    const idx = Number(capLink.dataset.openCap || "0");
    openLightbox(
      CAPABILITIES.map((c) => ({ ...c, format: "1920x1080 at 60 fps, H.264 BT.709 and AAC" })),
      idx,
    );
    return;
  }

  const copyBtn = e.target.closest("[data-copy-text]");
  if (copyBtn) {
    const text = copyBtn.dataset.copyText || "";
    navigator.clipboard
      ?.writeText(text)
      .then(() => {
        const orig = copyBtn.textContent;
        copyBtn.textContent = "Copied";
        copyBtn.classList.add("is-copied");
        setTimeout(() => {
          copyBtn.textContent = orig;
          copyBtn.classList.remove("is-copied");
        }, 1400);
      })
      .catch(() => {});
  }
});

lbModeBtns.forEach((btn) => {
  btn.addEventListener("click", () => {
    lbMode = btn.dataset.mode || "video";
    renderLightbox();
  });
});

document.getElementById("lb-prev").addEventListener("click", () => {
  if (!lbList.length) return;
  lbIndex = (lbIndex - 1 + lbList.length) % lbList.length;
  renderLightbox();
});
document.getElementById("lb-next").addEventListener("click", () => {
  if (!lbList.length) return;
  lbIndex = (lbIndex + 1) % lbList.length;
  renderLightbox();
});
document.getElementById("lb-close").addEventListener("click", () => lightbox.close());
lightbox.addEventListener("close", () => {
  lbStage.innerHTML = "";
});
lightbox.addEventListener("click", (e) => {
  if (e.target === lightbox) lightbox.close();
});

const qsDialog = document.getElementById("quickstart-dialog");
document.querySelectorAll("[data-open-quickstart]").forEach((btn) => {
  btn.addEventListener("click", () => qsDialog.showModal());
});
document.getElementById("qs-close").addEventListener("click", () => qsDialog.close());
qsDialog.addEventListener("click", (e) => {
  if (e.target === qsDialog) qsDialog.close();
});

/* ============================================================================
   BOOT & DETERMINISTIC SCREENSHOT READINESS
   ============================================================================ */
renderWorlds("all");
renderCapabilities();
selectWorkflow("patch");
setSplit(50, false);

const loader = document.getElementById("stage-loader");
const coverImages = [coverScene, coverMid, coverNearLeft, coverNearRight];

function waitImage(img) {
  return new Promise((resolve) => {
    if (img.complete && img.naturalWidth > 0) return resolve();
    const done = () => resolve();
    img.addEventListener("load", done, { once: true });
    img.addEventListener("error", done, { once: true });
    setTimeout(done, 4500);
  });
}

async function boot() {
  if (isScreenshotMode) {
    loader.style.display = "none";
  }

  const bootImages = isScreenshotMode
    ? Array.from(document.querySelectorAll("img"))
    : coverImages;

  await Promise.all([
    ...bootImages.map(waitImage),
    document.fonts ? document.fonts.ready : Promise.resolve(),
  ]);

  if (forcedP !== null) {
    const maxScroll = Math.max(0, document.documentElement.scrollHeight - window.innerHeight);
    window.scrollTo({ top: Math.round(maxScroll * forcedP), behavior: "instant" });
  }

  updateParallax();
  loader.classList.add("is-ready");

  // Warm-decode below-the-fold parallax layers once Beat 0 is live
  [agentScene, agentNear, finaleScene, finaleMid].forEach((img) => {
    if (img && img.decode) img.decode().catch(() => {});
  });

  if (isScreenshotMode) {
    requestAnimationFrame(() => {
      requestAnimationFrame(() => {
        document.body.id = "screenshot-ready";
      });
    });
  }
}

boot();
