"use strict";

/* ============================================================================
   MYAKU (脈) — SUNLIT KAMISHIBAI V2
   - Closed 2D Kamishibai Blueprint Doors -> smooth scroll open into live 60fps Metal
   - Strict asymmetric edge-clamp: outer door borders NEVER appear onscreen
   - Smooth Kamishibai card-slide choreography in Act 2 Specimen Fan
   - Auto-cycling Before -> Wipe -> After MCP demos with zero layout shift
   - Rich 12-tile visual capabilities bento with hover-to-play live Metal video
   ============================================================================ */

const HERO_WORLDS = {
  cozy: { video: "media/demos/hero_cozy_web.mp4?v=9a94c7f", poster: "media/styles/cozy_isometric.webp?v=9a94c7f" },
  shrine2d: { video: "media/demos/hero_shrine2d_web.mp4", poster: "media/styles/pixel_platformer_2d.webp" },
  cyber: { video: "media/demos/hero_cyber_web.mp4?v=9a94c7f", poster: "media/styles/cyberpunk_neon.webp?v=9a94c7f" }
};

const WORLDS = [
  {
    id: "cozy_isometric",
    title: "Cozy Miniature Isometric",
    category: "isometric",
    kindLabel: "Orthographic 3D",
    summary: "Sunlit cottage garden, lilypad pond, wooden bridge, and drifting petals.",
    video: "media/styles/cozy_isometric.mp4?v=9a94c7f",
    still: "media/styles/cozy_isometric.webp?v=9a94c7f",
    lighting: "Afternoon HDR sun · PCSS shadows · 6 lanterns · Filmic",
    format: "1920x1080 at 60 fps, H.264 BT.709 + AAC"
  },
  {
    id: "pixel_platformer_2d",
    title: "Moonlit Shrine Platformer",
    category: "2d",
    kindLabel: "2D platformer",
    summary: "Crisp 320x180 pixel action with live 2D Radiance Cascades GI.",
    video: "media/styles/pixel_platformer_2d.mp4?v=1",
    still: "media/styles/pixel_platformer_2d.webp",
    lighting: "GPU 2D Radiance Cascades GI · swaying lanterns · 6x integer scale",
    format: "1920x1080 at 60 fps, 6x integer pixel upscale"
  },
  {
    id: "stylized_shrine",
    title: "Stylized Sky-Shrine",
    category: "stylized",
    kindLabel: "Stylized 3D",
    summary: "Depth-and-normal ink outlines layered over physically shaded stone.",
    video: "media/styles/stylized_shrine.mp4?v=9a94c7f",
    still: "media/styles/stylized_shrine.webp?v=9a94c7f",
    lighting: "Ink outline pass · PBR stone · PCSS shadows · atmospheric mist",
    format: "1920x1080 at 60 fps, H.264 BT.709 + AAC"
  },
  {
    id: "topdown_rpg_2d",
    title: "Lantern Crypt RPG",
    category: "2d",
    kindLabel: "2D top-down RPG",
    summary: "Moving torchlight casting live JFA SDF shadows around stone pillars.",
    video: "media/styles/topdown_rpg_2d.mp4",
    still: "media/styles/topdown_rpg_2d.webp",
    lighting: "JFA SDF shadows · 2.5D normal-mapped brick · arcane runes",
    format: "1920x1080 at 60 fps, 6x integer pixel upscale"
  },
  {
    id: "dark_dungeon",
    title: "Dark Dungeon",
    category: "isometric",
    kindLabel: "Isometric ARPG",
    summary: "Warm braziers cutting through dungeon fog with XeGTAO stone joints.",
    video: "media/styles/dark_dungeon.mp4?v=9a94c7f",
    still: "media/styles/dark_dungeon.webp?v=9a94c7f",
    lighting: "5 point lamps · PCSS shadows · XeGTAO · low floor fog",
    format: "1920x1080 at 60 fps, H.264 BT.709 + AAC"
  },
  {
    id: "cyberpunk_neon",
    title: "Cyberpunk Neon",
    category: "stylized",
    kindLabel: "3D nocturnal",
    summary: "Wet clearcoat asphalt reflecting layered Myaku neon in the rain.",
    video: "media/styles/cyberpunk_neon.mp4?v=9a94c7f",
    still: "media/styles/cyberpunk_neon.webp?v=9a94c7f",
    lighting: "Wet clearcoat reflections · Karis bloom · AgX · rain and steam",
    format: "1920x1080 at 60 fps, H.264 BT.709 + AAC"
  },
  {
    id: "pixel_radiance_2d",
    title: "Arcane Library 2D",
    category: "2d",
    kindLabel: "2D pixel GI",
    summary: "Swaying lanterns and sapphire crystals driving real-time 2D GI.",
    video: "media/styles/pixel_radiance_2d.mp4",
    still: "media/styles/pixel_radiance_2d.webp",
    lighting: "GPU Radiance Cascades · display-resolution bloom",
    format: "1920x1080 at 60 fps, 6x integer pixel upscale"
  },
  {
    id: "coastal_outpost",
    title: "Coastal Outpost",
    category: "3d",
    kindLabel: "3D outdoor",
    summary: "Golden-hour coastal cliffs, shoreline surf, and warm campfire light.",
    video: "media/styles/coastal_outpost.mp4?v=9a94c7f",
    still: "media/styles/coastal_outpost.webp?v=9a94c7f",
    lighting: "Golden-hour HDR sky · split-sum IBL · coastal fog",
    format: "1920x1080 at 60 fps, H.264 BT.709 + AAC"
  },
  {
    id: "desert_canyon",
    title: "Desert Canyon",
    category: "3d",
    kindLabel: "3D biome swap",
    summary: "The coastal outpost transformed into red rock via scene data alone.",
    video: "media/styles/desert_canyon.mp4?v=9a94c7f",
    still: "media/styles/desert_canyon.webp?v=9a94c7f",
    lighting: "High-desert HDR sky · warm bounce fill · Filmic tone map",
    format: "1920x1080 at 60 fps, H.264 BT.709 + AAC"
  },
  {
    id: "physics_diorama",
    title: "Physics Diorama",
    category: "stylized",
    kindLabel: "3D physics",
    summary: "CCD marble strike through stacked oak blocks beside XPBD cloth.",
    video: "media/styles/physics_diorama.mp4",
    still: "media/styles/physics_diorama.webp",
    lighting: "Studio softbox IBL · clearcoat glass · PCSS · AgX",
    format: "1920x1080 at 60 fps, H.264 BT.709 + AAC"
  },
  {
    id: "neon_arcade_2d",
    title: "Neon Arcade 2D",
    category: "2d",
    kindLabel: "2D HDR arcade",
    summary: "Crisp ricochets, deterministic hitstop, GPU sparks, and HDR bloom.",
    video: "media/styles/neon_arcade_2d.mp4",
    still: "media/styles/neon_arcade_2d.webp",
    lighting: "Emissive 2D vector primitives · high-contrast HDR bloom",
    format: "1920x1080 at 60 fps, H.264 BT.709 + AAC"
  }
];

const TWINS = {
  shrine: { left: "pixel_platformer_2d", right: "stylized_shrine" },
  dungeon: { left: "topdown_rpg_2d", right: "dark_dungeon" },
  neon: { left: "pixel_radiance_2d", right: "cyberpunk_neon" }
};

const AGENT_DEMOS = {
  resize: {
    user: "\"Make the explorer bigger on the lawn and add a red Torii by the pond.\"",
    mcp: "execute · patch_entities(scale: 1.85, add: torii)",
    agent: "Scaled explorer to 1.85x and placed the red Torii clear of the lantern path.",
    beforeVideo: "media/demos/resize_before.mp4?v=9a94c7f",
    beforePoster: "media/demos/resize_before.webp?v=9a94c7f",
    afterVideo: "media/demos/resize_after.mp4?v=9a94c7f",
    afterPoster: "media/demos/resize_after.webp?v=9a94c7f",
    beforeStatus: "Before · 1.0x explorer",
    afterStatus: "After · 1.85x explorer + Torii",
    note: "Auto-playing real native Apple Metal before and after recordings on the exact same camera path.",
    title: "Resize Hero and Place Torii Gate",
    facts: [
      ["Edit", "Declarative scene patch over MCP execute()"],
      ["Capture", "Native Apple Metal at 60 fps"]
    ]
  },
  twilight: {
    user: "\"Switch this sunny cottage to warm twilight with glowing lanterns.\"",
    mcp: "execute · set_light(sky: twilight, lamps: 2.6x)",
    agent: "Swapped to twilight sky irradiance, boosted lanterns, and enabled Karis bloom.",
    beforeVideo: "media/demos/twilight_before.mp4?v=9a94c7f",
    beforePoster: "media/demos/twilight_before.webp?v=9a94c7f",
    afterVideo: "media/demos/twilight_after.mp4?v=9a94c7f",
    afterPoster: "media/demos/twilight_after.webp?v=9a94c7f",
    beforeStatus: "Before · Afternoon sun",
    afterStatus: "After · Lantern twilight",
    note: "Exact same 3D scene transformed purely via lighting data with zero code edits.",
    title: "Afternoon to Lantern Twilight Relight",
    facts: [
      ["Edit", "Transactional HDR sky and point-lamp patch"],
      ["Code changed", "Zero lines of Blood touched"]
    ]
  },
  tower: {
    user: "\"Why did the wooden tower collapse? Brace the base so it holds.\"",
    mcp: "execute · sim.sweep(base_mass: [12..45])",
    agent: "Traced tick-72 base impact. Swept five mass candidates in one turn and braced the base.",
    beforeVideo: "media/demos/tower_before.mp4",
    beforePoster: "media/demos/tower_before.webp",
    afterVideo: "media/demos/tower_after.mp4",
    afterPoster: "media/demos/tower_after.webp",
    beforeStatus: "Before · Collapses (67 hits)",
    afterStatus: "After · Holds firm (2 hits)",
    note: "Real phys3 CCD simulation. Watch the same marble smash the tower, then bounce cleanly off the braced base.",
    title: "Causal Collapse Proof and Speculative Sweep",
    facts: [
      ["Diagnostics", "Impulse chain traced to tick 72"],
      ["Fix", "Speculative checkpoint sweep in one MCP turn"]
    ]
  },
  walk: {
    user: "\"Smooth out the traveler's walk up the slope so the boots never slide.\"",
    mcp: "execute · enable_slope_ik(blend: inertial)",
    agent: "Enabled inertial dead blending and terrain slope IK. Verified 0 foot-slip events.",
    beforeVideo: "media/features/07_animate_characters.mp4?v=9a94c7f",
    beforePoster: "media/features/07_animate_characters.webp?v=9a94c7f",
    afterVideo: "media/features/07_animate_characters.mp4?v=9a94c7f",
    afterPoster: "media/features/07_animate_characters.webp?v=9a94c7f",
    beforeStatus: "Slope IK · 0 foot-slip verified",
    afterStatus: "Slope IK · 0 foot-slip verified",
    note: "Dual-quaternion skinning, XPBD cloth scarf, and automated temporal foot-slip checks on Metal.",
    title: "Slope IK and Foot-Slip Verification",
    singleClip: true,
    facts: [
      ["Rigging", "DQS + inertial dead blending + XPBD scarf"],
      ["Audit", "0 foot-slip events across the climb"]
    ]
  }
};

/* Rich 12-item Visual Capabilities Bento (combining hero superpowers + full craft set) */
const CAPABILITIES = [
  {
    title: "128x72 AI vision and playtest",
    desc: "Agents read exact object visibility and foot-slip audits in a handful of tokens.",
    proof: "230 walker pixels · 0 temporal foot-slip",
    video: "media/features/12_playtest_and_debug.mp4?v=9a94c7f",
    still: "media/features/12_playtest_and_debug.webp?v=9a94c7f",
    wide: true
  },
  {
    title: "Causal physics and A/B sweeps",
    desc: "Pinpoint why a structure fell in milliseconds and test five fixes in one MCP turn.",
    proof: "phys2 + phys3 CCD · XPBD cloth · impulse ledger",
    video: "media/features/03_setup_physics.mp4",
    still: "media/features/03_setup_physics.webp",
    wide: true
  },
  {
    title: "Build 3D worlds",
    desc: "Swap terrain, water, sky, and scatter declaratively without touching code.",
    video: "media/features/01_build_3d_worlds.mp4?v=9a94c7f",
    still: "media/features/01_build_3d_worlds.webp?v=9a94c7f"
  },
  {
    title: "2D pixel games with GPU GI",
    desc: "Native 2D Radiance Cascades, JFA SDF shadows, and crisp 6x integer scaling.",
    video: "media/features/02_make_2d_games.mp4",
    still: "media/features/02_make_2d_games.webp"
  },
  {
    title: "Self-explaining pathfinding",
    desc: "NavMesh, JPS+, and ORCA avoidance that explain blocked corridors directly.",
    video: "media/features/05_integrate_pathfinding.mp4?v=9a94c7f",
    still: "media/features/05_integrate_pathfinding.webp?v=9a94c7f"
  },
  {
    title: "Rollback multiplayer + Tear chaos",
    desc: "Authoritative prediction stress-tested automatically under 18% packet loss.",
    proof: "16/16 chaos seeds converged · 0 desyncs",
    video: "media/features/11_build_multiplayer.mp4",
    still: "media/features/11_build_multiplayer.webp",
    wide: true
  },
  {
    title: "Character animation and slope IK",
    desc: "Dual-quaternion skinning, dead blending, and XPBD cloth verified frame by frame.",
    proof: "DQS + Dead Blending + 0 foot-slip",
    video: "media/features/07_animate_characters.mp4?v=9a94c7f",
    still: "media/features/07_animate_characters.webp?v=9a94c7f",
    wide: true
  },
  {
    title: "Light any scene",
    desc: "Toggle HDR sky, IBL, PCSS, XeGTAO, lamps, Karis bloom, and AgX live.",
    video: "media/features/04_light_a_scene.mp4?v=9a94c7f",
    still: "media/features/04_light_a_scene.webp?v=9a94c7f"
  },
  {
    title: "Visual effects and foley",
    desc: "Rain, embers, steam, and sparks locked to synced procedural audio.",
    video: "media/features/06_create_visual_effects.mp4?v=9a94c7f",
    still: "media/features/06_create_visual_effects.webp?v=9a94c7f"
  },
  {
    title: "Offline 3D models",
    desc: "Cook PBR props and rigs with Bloodshot and Baku with zero runtime bloat.",
    video: "media/features/08_make_3d_models.mp4?v=9a94c7f",
    still: "media/features/08_make_3d_models.webp?v=9a94c7f"
  },
  {
    title: "Game UIs and cameras",
    desc: "Automated layout, contrast, and hit-target audits plus multi-shot camera splines.",
    video: "media/features/09_build_game_uis.mp4?v=9a94c7f",
    still: "media/features/09_build_game_uis.webp?v=9a94c7f"
  },
  {
    title: "1080p60 proof clips",
    desc: "Deterministic BT.709 H.264 gameplay videos with synced audio in one call.",
    video: "media/features/13_record_gameplay_clips.mp4?v=9a94c7f",
    still: "media/features/13_record_gameplay_clips.webp?v=9a94c7f"
  }
];

const RELEASE_BASE = "https://github.com/kevmok/myaku/releases/latest/download";
const CURSOR_DEEPLINK = "cursor://anysphere.cursor-deeplink/mcp/install?name=myaku&config=eyJjb21tYW5kIjoiL2Jpbi9zaCIsImFyZ3MiOlsiLWMiLCJleGVjIFwiJEhPTUUvLm15YWt1L2Jpbi9teWFrdVwiIG1jcCAtLXN0ZGlvIC0tYWxsb3ctd3JpdGVzIl19";
const VSCODE_DEEPLINK = "vscode:mcp/install?%7B%22name%22%3A%22myaku%22%2C%22type%22%3A%22stdio%22%2C%22command%22%3A%22%2Fbin%2Fsh%22%2C%22args%22%3A%5B%22-c%22%2C%22exec%20%5C%22%24HOME%2F.myaku%2Fbin%2Fmyaku%5C%22%20mcp%20--stdio%20--allow-writes%22%5D%7D";

const MCP_SNIPPETS = {
  desktop: {
    lead: "No terminal needed. Download the Claude Desktop extension (6.9 MB) and drop it into Settings > Extensions:",
    actions: [
      { label: "Download for Claude Desktop (.mcpb)", href: `${RELEASE_BASE}/myaku-v0.3.0-macos-arm64.mcpb`, primary: true, download: true },
      { label: "View v0.3.0 release notes", href: "https://github.com/kevmok/myaku/releases/latest", primary: false }
    ],
    sub: "Then paste this first prompt into Claude:",
    code: "Load scenes/sandbox3d.json, render a Metal screenshot, and build a taller crate tower under warm twilight lighting.",
    note: "Empty game folders (default ~/MyakuGames) are seeded automatically with 2D and 3D starter scenes and embedded Metal shaders."
  },
  prompt: {
    lead: "Paste this into Claude Code, Codex, Cursor, or OpenCode to let your AI handle setup:",
    actions: [],
    sub: "",
    code: `Install Myaku with \`curl -fsSL ${RELEASE_BASE}/install.sh | sh\`, register ~/.myaku/bin/myaku mcp --allow-writes as an MCP server, open the starter 3D scene in ~/.myaku/starter, render a Metal screenshot, and launch Myaku Studio so I can watch live edits.`,
    note: "Exposes 3 Code Mode tools (51 engine and Studio ops under 500 tokens) with bit-exact rollback transactions."
  },
  ide: {
    lead: "Run the one-line installer once, then click your editor to register Myaku:",
    actions: [
      { label: "Open in Cursor", href: CURSOR_DEEPLINK, primary: true },
      { label: "Open in VS Code", href: VSCODE_DEEPLINK, primary: false }
    ],
    sub: "Step 1: install ~/.myaku/bin/myaku and myaku-studio in Terminal:",
    code: `curl -fsSL ${RELEASE_BASE}/install.sh | sh`,
    note: "SHA-256 verified install into ~/.myaku/bin/ (myaku + myaku-studio + libSDL3.0.dylib). No Homebrew or Blood compiler required."
  },
  cli: {
    lead: "Install Myaku (CLI + Studio) and register MCP in Claude Code or Codex:",
    actions: [],
    sub: "",
    code: `curl -fsSL ${RELEASE_BASE}/install.sh | sh\n\n# Claude Code\nclaude mcp add myaku -- "$HOME/.myaku/bin/myaku" mcp --allow-writes\n\n# Codex\ncodex mcp add myaku -- "$HOME/.myaku/bin/myaku" mcp --allow-writes`,
    note: "Run `myaku-studio --help` or `myaku mcp --print-client-config cursor --allow-writes` anytime after installing."
  }
};

/* ============================================================================
   PARALLAX & DOOR-OPENING SCROLL CHOREOGRAPHY (STRICT EDGE CLAMP!)
   ============================================================================ */
const params = new URLSearchParams(window.location.search);
const isScreenshotMode = params.get("screenshot") === "1";
const forcedReduced = params.get("reducedMotion") === "1";
const forcedP = params.has("p") ? Number(params.get("p")) : null;

const prefersReduced = forcedReduced || window.matchMedia("(prefers-reduced-motion: reduce)").matches;
if (prefersReduced) document.body.classList.add("reduced-motion");

const headerEl = document.getElementById("corner-header");
const coverSection = document.getElementById("cover");
const doorStage = document.getElementById("door-stage");
const doorLeft = document.getElementById("door-left");
const doorRight = document.getElementById("door-right");
const doorOverlay = document.getElementById("door-overlay");
const heroVideo = document.getElementById("hero-video");
const heroOpenBar = document.getElementById("hero-open-bar");
const lightingSection = document.getElementById("lighting");
const finaleSection = document.getElementById("finale");
const finaleScene = document.getElementById("finale-scene");
const finaleNear = document.getElementById("finale-near");

let ptrX = 0;
let ptrY = 0;
let targetPtrX = 0;
let targetPtrY = 0;
const hasFinePointer = !prefersReduced && window.matchMedia("(pointer: fine)").matches;

if (hasFinePointer && !isScreenshotMode) {
  window.addEventListener("pointermove", (e) => {
    targetPtrX = (e.clientX / window.innerWidth - 0.5) * 2;
    targetPtrY = (e.clientY / window.innerHeight - 0.5) * 2;
  }, { passive: true });
}

function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }
function easeOutCubic(t) { const k = clamp(t, 0, 1); return 1 - Math.pow(1 - k, 3); }
function hydrateVideo(vid) {
  if (!vid) return;
  const p = vid.dataset.poster;
  if (p && vid.getAttribute("poster") !== p) {
    vid.poster = p;
  }
  if (isScreenshotMode) return;
  const next = vid.dataset.src;
  if (next && vid.getAttribute("src") !== next) {
    vid.src = next;
  }
}
function playSafe(vid) {
  if (!vid || isScreenshotMode) return;
  hydrateVideo(vid);
  const p = vid.play();
  if (p && typeof p.catch === "function") p.catch(() => {});
}

let heroVideoHydrated = false;
function hydrateHeroVideo() {
  if (heroVideoHydrated || isScreenshotMode || !heroVideo) return;
  heroVideoHydrated = true;
  playSafe(heroVideo);
}

let userDraggedLighting = false;

function applyScrollVisuals(overrideP) {
  const maxScroll = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
  const y = overrideP !== null ? overrideP * maxScroll : window.scrollY;

  const coverTravel = Math.max(1, coverSection.offsetHeight - window.innerHeight);
  const coverT = prefersReduced ? 1 : clamp(y / coverTravel, 0, 1);
  const openT = easeOutCubic(clamp((coverT - 0.04) / 0.72, 0, 1));

  // Header stays hidden throughout the closed-door & open-stage hero; glides in as Act 2 arrives
  const showHeader = prefersReduced ? y > 48 : coverT > 0.92;
  headerEl.classList.toggle("is-visible", showHeader);
  headerEl.inert = !showHeader;

  if (lightingSection) {
    const lr = lightingSection.getBoundingClientRect();
    headerEl.classList.toggle("is-on-dark", lr.top <= 56 && lr.bottom >= 56);
  }

  const px = prefersReduced ? 0 : ptrX;
  const py = prefersReduced ? 0 : ptrY;

  // STRICT ASYMMETRIC EDGE-CLAMP:
  // doorLeft ONLY ever moves <= 0% (leftward outward); doorRight ONLY ever moves >= 0% (rightward outward).
  // Outer door edges are mathematically impossible to pull onscreen!
  if (!prefersReduced) {
    const baseOpen = openT * 56;
    const leftX = Math.min(0, -baseOpen - Math.max(0, px) * 1.1);
    const rightX = Math.max(0, baseOpen + Math.max(0, -px) * 1.1);
    const dScale = 1 + openT * 0.06;

    doorLeft.style.transform = `translate3d(${leftX.toFixed(2)}%, 0, 0) scale(${dScale.toFixed(4)})`;
    doorRight.style.transform = `translate3d(${rightX.toFixed(2)}%, 0, 0) scale(${dScale.toFixed(4)})`;
    doorStage.style.visibility = openT >= 0.995 ? "hidden" : "visible";

    // Arrival title card rises gently and clears before doors reach halfway open
    const titleFade = clamp(1 - coverT / 0.28, 0, 1);
    doorOverlay.style.opacity = titleFade.toFixed(3);
    doorOverlay.style.transform = `translate3d(0, ${(-coverT * 36).toFixed(1)}px, 0)`;
    doorOverlay.style.visibility = titleFade <= 0.01 ? "hidden" : "visible";
    doorOverlay.style.pointerEvents = titleFade > 0.35 ? "auto" : "none";

    // Living 60 fps 3D Metal stage behind the doors: subtle zoom-in + parallax peering through the seam!
    const vScale = 1.10 - openT * 0.08;
    heroVideo.style.transform = `translate3d(${(-px * 14).toFixed(1)}px, ${(-py * 8).toFixed(1)}px, 0) scale(${vScale.toFixed(4)})`;
    heroOpenBar.classList.toggle("is-revealed", coverT > 0.56);
  } else {
    doorOverlay.style.opacity = "1";
    doorOverlay.style.visibility = "visible";
    heroOpenBar.classList.add("is-revealed");
  }

  // Act 5 subtle scroll-driven lighting shutter entrance
  if (!prefersReduced && !userDraggedLighting && lightingSection) {
    const lr = lightingSection.getBoundingClientRect();
    const vh = window.innerHeight;
    if (lr.top < vh && lr.bottom > 0) {
      const lt = clamp((vh - lr.top) / (vh * 0.95), 0, 1);
      setCompareSplit(Math.round(74 - easeOutCubic(lt) * 24), false);
    }
  }

  // Act 7 sunlit window finale parallax (wooden sill stays 100% edge-to-edge)
  if (finaleSection && finaleScene && finaleNear) {
    const fr = finaleSection.getBoundingClientRect();
    const vh = window.innerHeight;
    const ft = prefersReduced ? 0.5 : clamp((vh - fr.top) / (vh + fr.height), 0, 1);
    finaleScene.style.transform = `translate3d(${(-5.5 + ft * 1.4).toFixed(2)}%, ${((ft - 0.5) * -3.0).toFixed(2)}%, 0)`;
    finaleNear.style.transform = `translate3d(0%, ${(2.0 - ft * 2.4).toFixed(2)}%, 0)`;
  }
}

function tickMotion() {
  if (hasFinePointer && !isScreenshotMode) {
    ptrX += (targetPtrX - ptrX) * 0.09;
    ptrY += (targetPtrY - ptrY) * 0.09;
  }
  applyScrollVisuals(null);
  requestAnimationFrame(tickMotion);
}

// "Open the stage" button smoothly scrolls open the Kamishibai doors
document.getElementById("open-doors-btn").addEventListener("click", () => {
  hydrateHeroVideo();
  const coverTravel = Math.max(0, coverSection.offsetHeight - window.innerHeight);
  window.scrollTo({ top: Math.round(coverTravel * 0.88), behavior: prefersReduced ? "instant" : "smooth" });
});

// Live hero world switcher once doors open
document.querySelectorAll("#hero-world-pills button").forEach((btn) => {
  btn.addEventListener("click", () => {
    const hw = HERO_WORLDS[btn.dataset.heroWorld];
    if (!hw) return;
    document.querySelectorAll("#hero-world-pills button").forEach((b) => {
      b.setAttribute("aria-selected", String(b === btn));
    });
    heroVideo.poster = hw.poster;
    heroVideo.dataset.src = hw.video;
    heroVideoHydrated = true;
    heroVideo.src = hw.video;
    playSafe(heroVideo);
  });
});

/* ============================================================================
   ACT 2: MADE IN MYAKU — SMOOTH ANIMATED SPECIMEN FAN + 2D/3D TWINS
   ============================================================================ */
let worldFilter = "all";
let filteredWorlds = WORLDS.slice();
let activeWorldIdx = 0;
let worldsNearViewport = false;

const worldListEl = document.getElementById("world-list");
const fanFront = document.getElementById("fan-front");
const fanGhost = document.getElementById("fan-ghost");
const fanGhostImg = document.getElementById("fan-ghost-img");
const fanVideo = document.getElementById("fan-video");
const fanImg1 = document.getElementById("fan-img-1");
const fanImg2 = document.getElementById("fan-img-2");
const fanCaptionCopy = document.getElementById("fan-caption-copy");
const fanTitle = document.getElementById("fan-title");
const fanSummary = document.getElementById("fan-summary");
const fanLighting = document.getElementById("fan-lighting");
const fanCounter = document.getElementById("fan-counter");

function renderWorldList() {
  worldListEl.innerHTML = "";
  filteredWorlds.forEach((w, idx) => {
    const li = document.createElement("li");
    const btn = document.createElement("button");
    btn.type = "button";
    btn.setAttribute("aria-current", String(idx === activeWorldIdx));
    btn.innerHTML = `<span class="wl-name">${w.title}</span><span class="wl-kind">${w.kindLabel}</span>`;
    btn.addEventListener("click", () => selectWorld(idx, true));
    li.appendChild(btn);
    worldListEl.appendChild(li);
  });
}

let ghostTimer = null;

function selectWorld(idx, animate) {
  const len = filteredWorlds.length;
  const prevWorld = filteredWorlds[activeWorldIdx];
  const nextIdx = ((idx % len) + len) % len;
  if (animate && nextIdx === activeWorldIdx) return;

  activeWorldIdx = nextIdx;
  const w0 = filteredWorlds[activeWorldIdx];
  const w1 = filteredWorlds[(activeWorldIdx + 1) % len];
  const w2 = filteredWorlds[(activeWorldIdx + 2) % len];

  if (animate && !prefersReduced && !isScreenshotMode && prevWorld) {
    clearTimeout(ghostTimer);
    fanGhostImg.src = prevWorld.still;
    fanGhost.classList.remove("is-hidden", "is-leaving");
    fanFront.classList.remove("is-entering");
    fanCaptionCopy.classList.add("is-fading");
    void fanFront.offsetWidth;
    fanGhost.classList.add("is-leaving");
    fanFront.classList.add("is-entering");
    ghostTimer = setTimeout(() => {
      fanGhost.classList.add("is-hidden");
      fanGhost.classList.remove("is-leaving");
      fanFront.classList.remove("is-entering");
    }, 430);
    setTimeout(() => fanCaptionCopy.classList.remove("is-fading"), 90);
  }

  fanVideo.poster = w0.still;
  fanVideo.dataset.src = w0.video;
  if (worldsNearViewport || animate) {
    if (fanVideo.getAttribute("src") !== w0.video) fanVideo.src = w0.video;
    playSafe(fanVideo);
  }

  fanImg1.src = w1.still; fanImg1.alt = w1.title;
  fanImg2.src = w2.still; fanImg2.alt = w2.title;

  fanTitle.textContent = w0.title;
  fanSummary.textContent = w0.summary;
  fanLighting.textContent = w0.lighting;
  fanCounter.textContent = `${activeWorldIdx + 1} of ${len}`;

  worldListEl.querySelectorAll("button").forEach((b, i) => {
    b.setAttribute("aria-current", String(i === activeWorldIdx));
  });
}

document.querySelectorAll("#world-filters button").forEach((btn) => {
  btn.addEventListener("click", () => {
    worldFilter = btn.dataset.filter;
    document.querySelectorAll("#world-filters button").forEach((b) => {
      b.setAttribute("aria-selected", String(b === btn));
    });
    filteredWorlds = worldFilter === "all" ? WORLDS.slice() : WORLDS.filter((w) => w.category === worldFilter);
    activeWorldIdx = 0;
    renderWorldList();
    selectWorld(0, false);
  });
});

document.getElementById("fan-prev").addEventListener("click", () => selectWorld(activeWorldIdx - 1, true));
document.getElementById("fan-next").addEventListener("click", () => selectWorld(activeWorldIdx + 1, true));
document.getElementById("fan-back-1").addEventListener("click", () => selectWorld(activeWorldIdx + 1, true));
document.getElementById("fan-back-2").addEventListener("click", () => selectWorld(activeWorldIdx + 2, true));

document.getElementById("fan-lightbox").addEventListener("click", () => {
  const items = filteredWorlds.map((w) => ({
    title: w.title,
    desc: w.summary,
    video: w.video,
    still: w.still,
    facts: [["Style", w.kindLabel], ["Pipeline", w.lighting], ["Capture", w.format]]
  }));
  openLightbox(items, activeWorldIdx);
});

const fanView = document.getElementById("fan-view");
const twinsView = document.getElementById("twins-view");
let activeTwinKey = "shrine";

function findWorld(id) { return WORLDS.find((w) => w.id === id) || WORLDS[0]; }

function loadTwin(key) {
  activeTwinKey = key;
  document.querySelectorAll("#twin-selector button").forEach((b) => {
    b.setAttribute("aria-selected", String(b.dataset.twin === key));
  });
  const pair = TWINS[key];
  const w2 = findWorld(pair.left);
  const w3 = findWorld(pair.right);
  const v2 = document.getElementById("twin-video-2d");
  const v3 = document.getElementById("twin-video-3d");
  v2.poster = w2.still; v2.src = w2.video; playSafe(v2);
  v3.poster = w3.still; v3.src = w3.video; playSafe(v3);
  document.getElementById("twin-title-2d").textContent = w2.title;
  document.getElementById("twin-desc-2d").textContent = w2.summary;
  document.getElementById("twin-title-3d").textContent = w3.title;
  document.getElementById("twin-desc-3d").textContent = w3.summary;
}

document.querySelectorAll("#world-mode button").forEach((btn) => {
  btn.addEventListener("click", () => {
    const showTwins = btn.dataset.mode === "twins";
    document.querySelectorAll("#world-mode button").forEach((b) => b.setAttribute("aria-selected", String(b === btn)));
    fanView.classList.toggle("is-hidden", showTwins);
    twinsView.classList.toggle("is-hidden", !showTwins);
    if (showTwins) {
      fanVideo.pause();
      loadTwin(activeTwinKey);
    } else {
      document.getElementById("twin-video-2d").pause();
      document.getElementById("twin-video-3d").pause();
      playSafe(fanVideo);
    }
  });
});

document.querySelectorAll("#twin-selector button").forEach((btn) => {
  btn.addEventListener("click", () => loadTwin(btn.dataset.twin));
});

document.getElementById("twin-open-2d").addEventListener("click", () => {
  const w = findWorld(TWINS[activeTwinKey].left);
  openLightbox([{ title: w.title, desc: w.summary, video: w.video, still: w.still, facts: [["Pipeline", w.lighting]] }], 0);
});

document.getElementById("twin-open-3d").addEventListener("click", () => {
  const w = findWorld(TWINS[activeTwinKey].right);
  openLightbox([{ title: w.title, desc: w.summary, video: w.video, still: w.still, facts: [["Pipeline", w.lighting]] }], 0);
});

/* ============================================================================
   ACT 3: AUTO-CYCLING BEFORE <-> AFTER MCP STAGE (ZERO BUTTON JUMP!)
   ============================================================================ */
let activeDemoKey = "resize";
let activeDemoState = "after";
let autoDemoOn = !prefersReduced && !isScreenshotMode;
let demoInView = false;
let demosNearViewport = false;
let demoElapsedMs = 0;
const BEFORE_MS = 2600;
const AFTER_MS = 3800;

const demoUserText = document.getElementById("demo-user-text");
const demoMcpCall = document.getElementById("demo-mcp-call");
const demoMcpStep = document.getElementById("mcp-step");
const demoAgentText = document.getElementById("demo-agent-text");
const demoStatus = document.getElementById("demo-status");
const demoFootnote = document.getElementById("demo-footnote");
const demoVidAfter = document.getElementById("demo-video-after");
const demoVidBefore = document.getElementById("demo-video-before");
const demoStateToggle = document.getElementById("demo-state-toggle");
const demoAutoBtn = document.getElementById("demo-auto-btn");
const demoProgress = document.getElementById("demo-progress");
const paperWipe = document.getElementById("paper-wipe");

function triggerPaperWipe() {
  if (prefersReduced || isScreenshotMode) return;
  paperWipe.classList.remove("is-sweeping");
  void paperWipe.offsetWidth;
  paperWipe.classList.add("is-sweeping");
}

function pulseMcpStep() {
  if (prefersReduced || isScreenshotMode) return;
  demoMcpStep.classList.add("is-pulsing");
  setTimeout(() => demoMcpStep.classList.remove("is-pulsing"), 420);
}

function setDemoState(state, withWipe) {
  const d = AGENT_DEMOS[activeDemoKey];
  activeDemoState = d.singleClip ? "after" : state;
  demoElapsedMs = 0;

  demoStateToggle.querySelectorAll("button").forEach((b) => {
    b.setAttribute("aria-selected", String(b.dataset.state === activeDemoState));
  });

  const showBefore = activeDemoState === "before" && !d.singleClip;
  const fromVid = showBefore ? demoVidAfter : demoVidBefore;
  const toVid = showBefore ? demoVidBefore : demoVidAfter;

  if (withWipe) {
    triggerPaperWipe();
    if (!showBefore) pulseMcpStep();
  }

  if (fromVid && toVid && Number.isFinite(fromVid.currentTime) && fromVid.currentTime > 0) {
    try { toVid.currentTime = fromVid.currentTime; } catch (_) {}
  }

  demoVidBefore.classList.toggle("is-hidden", !showBefore);
  demoVidAfter.classList.toggle("is-hidden", showBefore);
  demoStatus.textContent = showBefore ? d.beforeStatus : d.afterStatus;

  if (demosNearViewport || withWipe) {
    if (showBefore) {
      demoVidAfter.pause();
      playSafe(demoVidBefore);
    } else {
      demoVidBefore.pause();
      playSafe(demoVidAfter);
    }
  }
}

function loadDemo(key, fromUser) {
  activeDemoKey = key;
  const d = AGENT_DEMOS[key];
  document.querySelectorAll("#demo-tabs button").forEach((b) => {
    b.setAttribute("aria-selected", String(b.dataset.demo === key));
  });

  demoUserText.textContent = d.user;
  demoMcpCall.textContent = d.mcp;
  demoAgentText.textContent = d.agent;
  demoFootnote.textContent = d.note;
  demoStateToggle.classList.toggle("is-hidden", Boolean(d.singleClip));
  demoAutoBtn.classList.toggle("is-hidden", Boolean(d.singleClip));

  demoVidAfter.dataset.poster = d.afterPoster;
  demoVidAfter.dataset.src = d.afterVideo;
  demoVidBefore.dataset.poster = d.beforePoster;
  demoVidBefore.dataset.src = d.beforeVideo;

  if (demosNearViewport || fromUser || isScreenshotMode) {
    hydrateVideo(demoVidAfter);
    hydrateVideo(demoVidBefore);
  }

  // Start on Before briefly when auto-playing so visitors immediately watch it wipe to After!
  const startState = (!d.singleClip && autoDemoOn && fromUser) ? "before" : "after";
  setDemoState(startState, fromUser);
}

function updateAutoButton() {
  demoAutoBtn.setAttribute("aria-pressed", String(autoDemoOn));
  if (!autoDemoOn) demoProgress.style.width = "0%";
}

document.querySelectorAll("#demo-tabs button").forEach((btn) => {
  btn.addEventListener("click", () => loadDemo(btn.dataset.demo, true));
});

demoStateToggle.querySelectorAll("button").forEach((btn) => {
  btn.addEventListener("click", () => {
    autoDemoOn = false;
    updateAutoButton();
    setDemoState(btn.dataset.state, true);
  });
});

demoAutoBtn.addEventListener("click", () => {
  autoDemoOn = !autoDemoOn;
  demoElapsedMs = 0;
  updateAutoButton();
});

document.getElementById("demo-expand").addEventListener("click", () => {
  const d = AGENT_DEMOS[activeDemoKey];
  const isBefore = activeDemoState === "before" && !d.singleClip;
  openLightbox([{
    title: `${d.title} (${isBefore ? "Before" : "After"})`,
    desc: d.agent,
    video: isBefore ? d.beforeVideo : d.afterVideo,
    still: isBefore ? d.beforePoster : d.afterPoster,
    facts: d.facts
  }], 0);
});

// Gentle automatic Before <-> After loop whenever Act 3 is visible
if (!isScreenshotMode && !prefersReduced) {
  setInterval(() => {
    const d = AGENT_DEMOS[activeDemoKey];
    if (!autoDemoOn || !demoInView || d.singleClip || lightbox.open || mcpDialog.open) return;
    const limit = activeDemoState === "before" ? BEFORE_MS : AFTER_MS;
    demoElapsedMs += 100;
    demoProgress.style.width = `${clamp((demoElapsedMs / limit) * 100, 0, 100).toFixed(1)}%`;
    if (demoElapsedMs >= limit) {
      setDemoState(activeDemoState === "before" ? "after" : "before", true);
    }
  }, 100);
}

/* ============================================================================
   ACT 4: WHAT YOUR AGENT CAN BUILD — RICH 12-TILE VISUAL BENTO
   ============================================================================ */
const capBento = document.getElementById("cap-bento");

CAPABILITIES.forEach((c, idx) => {
  const tile = document.createElement("button");
  tile.type = "button";
  tile.className = c.wide ? "cap-tile is-wide" : "cap-tile";
  tile.innerHTML = `
    <span class="cap-media">
      <img src="${c.still}" width="960" height="540" loading="lazy" decoding="async" alt="${c.title}">
      <video muted loop playsinline preload="none" aria-hidden="true"></video>
    </span>
    <span class="cap-body">
      <h3>${c.title}</h3>
      <p>${c.desc}</p>
      ${c.proof ? `<span class="cap-proof">${c.proof}</span>` : ""}
    </span>
  `;

  const vid = tile.querySelector("video");
  const startPreview = () => {
    if (isScreenshotMode || prefersReduced) return;
    if (!vid.getAttribute("src")) vid.src = c.video;
    tile.classList.add("is-playing");
    playSafe(vid);
  };
  const stopPreview = () => {
    tile.classList.remove("is-playing");
    vid.pause();
  };

  tile.addEventListener("pointerenter", startPreview);
  tile.addEventListener("pointerleave", stopPreview);
  tile.addEventListener("focus", startPreview);
  tile.addEventListener("blur", stopPreview);

  tile.addEventListener("click", () => {
    const items = CAPABILITIES.map((x) => ({
      title: x.title,
      desc: x.desc,
      video: x.video,
      still: x.still,
      facts: x.proof
        ? [["Verified proof", x.proof], ["Capture", "1920x1080 at 60 fps on native Apple Metal"]]
        : [["Capture", "1920x1080 at 60 fps on native Apple Metal"]]
    }));
    openLightbox(items, idx);
  });

  capBento.appendChild(tile);
});

/* ============================================================================
   ACT 5: 7-PASS LIGHTING SHUTTER
   ============================================================================ */
const compareStage = document.getElementById("compare-stage");
const compareDivider = document.getElementById("compare-divider");
const compareLegend = document.getElementById("compare-legend");
const lightingVideoStage = document.getElementById("lighting-video-stage");
const lightingVideo = document.getElementById("lighting-video");

function setCompareSplit(pct, fromUser) {
  const v = clamp(Math.round(pct), 0, 100);
  if (fromUser) userDraggedLighting = true;
  compareStage.style.setProperty("--split", `${v}%`);
  compareDivider.setAttribute("aria-valuenow", String(v));
  compareDivider.setAttribute("aria-valuetext", `${v}% flat lighting, ${100 - v}% full PBR`);
}

let draggingSplit = false;
function updateSplitFromPointer(clientX) {
  const rect = compareStage.getBoundingClientRect();
  setCompareSplit(((clientX - rect.left) / rect.width) * 100, true);
}

compareStage.addEventListener("pointerdown", (e) => {
  draggingSplit = true;
  compareStage.setPointerCapture(e.pointerId);
  updateSplitFromPointer(e.clientX);
});
compareStage.addEventListener("pointermove", (e) => { if (draggingSplit) updateSplitFromPointer(e.clientX); });
compareStage.addEventListener("pointerup", () => { draggingSplit = false; });
compareStage.addEventListener("pointercancel", () => { draggingSplit = false; });

compareDivider.addEventListener("keydown", (e) => {
  const cur = Number(compareDivider.getAttribute("aria-valuenow")) || 50;
  if (e.key === "ArrowLeft") { e.preventDefault(); setCompareSplit(cur - 5, true); }
  if (e.key === "ArrowRight") { e.preventDefault(); setCompareSplit(cur + 5, true); }
});

document.querySelectorAll("#lighting-presets button").forEach((btn) => {
  btn.addEventListener("click", () => {
    document.querySelectorAll("#lighting-presets button").forEach((b) => b.setAttribute("aria-selected", String(b === btn)));
    const showVideo = btn.dataset.mode === "video";
    compareStage.classList.toggle("is-hidden", showVideo);
    compareLegend.classList.toggle("is-hidden", showVideo);
    lightingVideoStage.classList.toggle("is-hidden", !showVideo);
    if (showVideo) {
      hydrateVideo(lightingVideo);
      playSafe(lightingVideo);
    } else {
      lightingVideo.pause();
      setCompareSplit(Number(btn.dataset.x), true);
    }
  });
});

/* ============================================================================
   ACT 6: BLUEPRINT CUTAWAY
   ============================================================================ */
const cutawayVisual = document.getElementById("cutaway-visual");
const cutawayReadout = document.getElementById("cutaway-readout");
const CUTAWAY_COPY = {
  dev: "Development build: Pure-Blood Code Mode MCP (51 ops), 120 fps Myaku Studio, causal collapse ledgers, 128x72 AI vision, and Tear chaos testing.",
  ship: "Shipping binary (myaku-player) or zero-import WebAssembly: MCP, Studio, Lua, HTTP, and lab inspectors stripped at compile time and verified via symbol gates."
};

function setCutaway(state) {
  cutawayVisual.dataset.state = state;
  cutawayReadout.textContent = CUTAWAY_COPY[state];
  document.querySelectorAll("#cutaway-toggle button").forEach((b) => {
    b.setAttribute("aria-selected", String(b.dataset.cut === state));
  });
}

document.querySelectorAll("#cutaway-toggle button").forEach((btn) => {
  btn.addEventListener("click", () => setCutaway(btn.dataset.cut));
});

/* ============================================================================
   DIALOGS: CINEMA LIGHTBOX + FRIENDLY MCP CONNECT
   ============================================================================ */
const lightbox = document.getElementById("lightbox");
const lbStage = document.getElementById("lb-stage");
const lbTitle = document.getElementById("lb-title");
const lbDesc = document.getElementById("lb-desc");
const lbFacts = document.getElementById("lb-facts");
const lbCount = document.getElementById("lb-count");
const lbMode = document.getElementById("lb-mode");

let lbItems = [];
let lbIdx = 0;
let lbView = "video";

function renderLightbox() {
  const item = lbItems[lbIdx];
  if (!item) return;
  lbTitle.textContent = item.title;
  lbDesc.textContent = item.desc;
  lbCount.textContent = `${lbIdx + 1} of ${lbItems.length}`;
  lbFacts.innerHTML = (item.facts || []).map(([k, v]) => `<div><dt>${k}</dt><dd>${v}</dd></div>`).join("");
  lbMode.querySelectorAll("button").forEach((b) => b.setAttribute("aria-selected", String(b.dataset.mode === lbView)));
  lbMode.classList.toggle("is-hidden", !item.still);

  lbStage.innerHTML = "";
  if (lbView === "still" && item.still) {
    const img = document.createElement("img");
    img.src = item.still;
    img.alt = item.title;
    lbStage.appendChild(img);
  } else {
    const vid = document.createElement("video");
    vid.src = item.video;
    if (item.still) vid.poster = item.still;
    vid.controls = true;
    vid.autoplay = true;
    vid.playsInline = true;
    lbStage.appendChild(vid);
  }
}

function openLightbox(items, idx) {
  lbItems = items;
  lbIdx = idx;
  lbView = "video";
  document.querySelectorAll("main video").forEach((v) => v.pause());
  if (wasmPlayer) wasmPlayer.pause();
  renderLightbox();
  lightbox.showModal();
}

function closeLightbox() { lbStage.innerHTML = ""; lightbox.close(); updateWasmPlayback(); }
document.getElementById("lb-close").addEventListener("click", closeLightbox);
lightbox.addEventListener("click", (e) => { if (e.target === lightbox) closeLightbox(); });
lightbox.addEventListener("close", () => { lbStage.innerHTML = ""; updateWasmPlayback(); });
document.getElementById("lb-prev").addEventListener("click", () => { lbIdx = (lbIdx - 1 + lbItems.length) % lbItems.length; renderLightbox(); });
document.getElementById("lb-next").addEventListener("click", () => { lbIdx = (lbIdx + 1) % lbItems.length; renderLightbox(); });
lbMode.querySelectorAll("button").forEach((btn) => btn.addEventListener("click", () => { lbView = btn.dataset.mode; renderLightbox(); }));

document.querySelectorAll("[data-open-reel]").forEach((btn) => {
  btn.addEventListener("click", () => {
    openLightbox([{
      title: "Myaku 54-Second Engine Reel",
      desc: "Nine native rendering styles captured straight off Apple Metal at 1080p60 with original procedural audio.",
      video: "media/myaku_sizzle_reel.mp4?v=9a94c7f",
      still: "media/styles/cozy_isometric.webp?v=9a94c7f",
      facts: [["Format", "54 seconds, 1920x1080 at 60 fps, BT.709 H.264 + AAC"]]
    }], 0);
  });
});

const mcpDialog = document.getElementById("mcp-dialog");
const mcpLead = document.getElementById("mcp-pane-lead");
const mcpActionRow = document.getElementById("mcp-action-row");
const mcpSub = document.getElementById("mcp-pane-sub");
const mcpSnippet = document.getElementById("mcp-snippet");
const mcpNote = document.getElementById("mcp-pane-note");
const mcpCopy = document.getElementById("mcp-copy");

function selectMcpClient(key) {
  const s = MCP_SNIPPETS[key] || MCP_SNIPPETS.desktop;
  document.querySelectorAll("#mcp-client-tabs button").forEach((b) => b.setAttribute("aria-selected", String(b.dataset.client === key)));
  mcpLead.textContent = s.lead;

  mcpActionRow.innerHTML = "";
  const hasActions = Array.isArray(s.actions) && s.actions.length > 0;
  mcpActionRow.classList.toggle("is-hidden", !hasActions);
  if (hasActions) {
    s.actions.forEach((act) => {
      const a = document.createElement("a");
      a.className = act.primary ? "btn-primary" : "btn-outline";
      a.textContent = act.label;
      a.href = act.href;
      if (act.href.startsWith("https://")) {
        a.target = "_blank";
        a.rel = "noopener noreferrer";
      }
      if (act.download) a.setAttribute("download", "");
      mcpActionRow.appendChild(a);
    });
  }

  mcpSub.textContent = s.sub || "";
  mcpSub.classList.toggle("is-hidden", !s.sub);
  mcpSnippet.textContent = s.code;
  mcpNote.textContent = s.note;
  mcpCopy.textContent = "Copy";
}

document.querySelectorAll("#mcp-client-tabs button").forEach((btn) => btn.addEventListener("click", () => selectMcpClient(btn.dataset.client)));
document.querySelectorAll("[data-open-mcp]").forEach((btn) => btn.addEventListener("click", () => {
  selectMcpClient("desktop");
  if (wasmPlayer) wasmPlayer.pause();
  mcpDialog.showModal();
}));
document.getElementById("mcp-close").addEventListener("click", () => mcpDialog.close());
mcpDialog.addEventListener("click", (e) => { if (e.target === mcpDialog) mcpDialog.close(); });
mcpDialog.addEventListener("close", () => updateWasmPlayback());

function copyText(text, btn) {
  if (!navigator.clipboard) return;
  navigator.clipboard.writeText(text).then(() => {
    const prev = btn.textContent;
    btn.textContent = "Copied";
    setTimeout(() => { btn.textContent = prev; }, 1600);
  }).catch(() => {});
}
mcpCopy.addEventListener("click", () => copyText(mcpSnippet.textContent, mcpCopy));
document.querySelectorAll("[data-copy-text]").forEach((btn) => btn.addEventListener("click", () => copyText(btn.dataset.copyText, btn)));

/* ============================================================================
   ACT 3: PLAY MYAKU IN YOUR BROWSER — EMBEDDED PURE-BLOOD 3D WASM STAGE
   ============================================================================ */
const wasmSection = document.getElementById("play-wasm");
const wasmTheatre = document.getElementById("wasm3d-theatre");
const wasmCanvas = document.getElementById("wasm3d-canvas");
const wasmStatus = document.getElementById("wasm3d-status");
const wasmSubline = document.getElementById("wasm3d-subline");
const wasmActions = document.getElementById("wasm3d-actions");
const wasmSoundBtn = document.getElementById("wasm3d-sound");
const wasmAttractPill = document.getElementById("wasm3d-attract-pill");
const wasmStick = document.getElementById("wasm3d-stick");
const wasmFault = document.getElementById("wasm3d-fault");
const wasmTabBtns = Array.from(document.querySelectorAll("#wasm3d-tabs button"));

let wasmPlayer = null;
let wasmMod = null;
let wasmInitPromise = null;
let wasmInView = false;
let wasmActiveGame = 0;
let wasmSoundOn = false;

function formatWasmHud(hud) {
  if (!hud) return ["Pure-Blood 3D physics ready", "phys3 · 60 Hz · zero-import wasm32"];
  const shortHash = hud.state_hash ? `hash ${hud.state_hash.slice(0, 10)}` : "";
  if (hud.game_id === 0) {
    const primary = `${hud.toppled} of ${hud.total_blocks} fell · ${hud.shots} ${hud.shots === 1 ? "shot" : "shots"} · friction ${hud.friction.toFixed(2)}`;
    const secondary = hud.sweep_summary
      ? `${hud.sweep_summary} · ${shortHash}`
      : `Click tower to fire CCD marble · drag to orbit · ${shortHash}`;
    return [primary, secondary];
  }
  if (hud.game_id === 1) {
    const note = hud.status ? hud.status.charAt(0) + hud.status.slice(1).toLowerCase() : "Roll to the shrine";
    return [
      `${hud.collected}/${hud.total_orbs} lanterns · ${hud.elapsed_s.toFixed(1)} s · ${hud.speed_mps.toFixed(1)} m/s`,
      `${note} · WASD or Arrows to steer · ${shortHash}`
    ];
  }
  return [
    `${hud.dynamic_count} physics props · next: ${hud.spawn_kind} · light: ${hud.lighting}`,
    `Click courtyard to toss props · drag to orbit · ${shortHash}`
  ];
}

function renderWasmActions(gameId) {
  if (!wasmMod || !wasmActions) return;
  const A = wasmMod.ACTION;
  const specs = {
    0: [
      { label: "Fire", action: A.PRIMARY, primary: true, aimCenter: true },
      { label: "Friction", action: A.TOGGLE_FRICTION },
      { label: "Agent sweep", action: A.AGENT_SWEEP },
      { label: "Rebuild", action: A.RESET }
    ],
    1: [
      { label: "Restart", action: A.RESET }
    ],
    2: [
      { label: "Toss", action: A.PRIMARY, primary: true, aimCenter: true },
      { label: "Item", action: A.CYCLE_KIND },
      { label: "Light", action: A.CYCLE_LIGHTING },
      { label: "Reset", action: A.RESET }
    ]
  }[gameId] || [];

  wasmActions.innerHTML = "";
  specs.forEach((spec) => {
    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = spec.primary ? "oak-auto-btn wasm-primary-btn" : "oak-expand";
    btn.textContent = spec.label;
    btn.addEventListener("click", () => {
      if (!wasmPlayer) return;
      if (wasmPlayer.attract) wasmPlayer.setAttractMode(false);
      if (wasmSoundOn) wasmPlayer.enableAudio();
      wasmPlayer.triggerAction(spec.action, spec.aimCenter ? { u: 0.5, v: 0.5 } : {});
    });
    wasmActions.appendChild(btn);
  });
}

function syncWasmTabs(gameId) {
  wasmActiveGame = gameId;
  if (wasmTheatre) wasmTheatre.dataset.game = String(gameId);
  wasmTabBtns.forEach((b) => {
    b.setAttribute("aria-selected", String(Number(b.dataset.wasmGame) === gameId));
  });
  renderWasmActions(gameId);
}

function updateWasmPlayback() {
  if (!wasmPlayer) return;
  const shouldRun = wasmInView && !lightbox.open && !mcpDialog.open;
  if (shouldRun) wasmPlayer.play();
  else wasmPlayer.pause();
}

function initWasm3D(initialGameId = wasmActiveGame) {
  if (wasmInitPromise) return wasmInitPromise;
  if (!wasmCanvas) return Promise.resolve(null);

  wasmInitPromise = import("./wasm/myaku-web3d-player.mjs")
    .then((mod) => {
      wasmMod = mod;
      const startAttract = !isScreenshotMode && !prefersReduced;
      const player = mod.createMyakuWeb3DPlayer(wasmCanvas, {
        wasmUrl: "wasm/myaku_web3d.wasm",
        gameId: initialGameId,
        keyboard: "auto",
        autoAudio: false,
        attractMode: startAttract,
        wakeOnInput: true,
        maxPixelRatio: 2,
        onAttractChange: (on) => {
          if (wasmAttractPill) wasmAttractPill.classList.toggle("is-hidden", !on);
        },
        onHudUpdate: (hud) => {
          const [primary, secondary] = formatWasmHud(hud);
          if (wasmStatus) wasmStatus.textContent = primary;
          if (wasmSubline) wasmSubline.textContent = secondary;
          if (hud.game_id !== wasmActiveGame) syncWasmTabs(hud.game_id);
        },
        onFrame: ({ hud }) => {
          if (hud && hud.tick % 15 === 0) {
            const [, secondary] = formatWasmHud(hud);
            if (wasmSubline) wasmSubline.textContent = secondary;
          }
        },
        onError: (err) => {
          console.error("Myaku WASM3D error:", err);
          if (wasmFault) {
            wasmFault.textContent = `3D WebAssembly preview unavailable in this browser: ${err.message || err}`;
            wasmFault.classList.remove("is-hidden");
          }
        }
      });
      player.setMuted(true);
      wasmPlayer = player;
      if (wasmAttractPill) wasmAttractPill.classList.toggle("is-hidden", !startAttract);
      syncWasmTabs(initialGameId);
      window.__MYAKU_WASM3D__ = { player, mod };
      return player.ready.then(() => {
        if (wasmInView) player.play();
        return player;
      });
    })
    .catch((err) => {
      console.error("Failed to load Myaku WASM3D:", err);
      if (wasmFault) {
        wasmFault.textContent = `Could not load 3D WebAssembly preview (${err.message || err}).`;
        wasmFault.classList.remove("is-hidden");
      }
      return null;
    });

  return wasmInitPromise;
}

wasmTabBtns.forEach((btn) => {
  btn.addEventListener("click", () => {
    const id = Number(btn.dataset.wasmGame) || 0;
    syncWasmTabs(id);
    initWasm3D(id).then((player) => {
      if (!player) return;
      player.loadGame(id);
      if (wasmInView) player.play();
    });
  });
});

if (wasmSoundBtn) {
  wasmSoundBtn.addEventListener("click", () => {
    wasmSoundOn = !wasmSoundOn;
    wasmSoundBtn.setAttribute("aria-pressed", String(wasmSoundOn));
    wasmSoundBtn.textContent = wasmSoundOn ? "Sound on" : "Sound off";
    initWasm3D(wasmActiveGame).then((player) => {
      if (!player) return;
      player.setMuted(!wasmSoundOn);
      if (wasmSoundOn) player.enableAudio();
    });
  });
}

if (wasmStick) {
  const knob = wasmStick.firstElementChild;
  const steer = (e) => {
    const box = wasmStick.getBoundingClientRect();
    const x = ((e.clientX - box.left) / box.width) * 2 - 1;
    const y = ((e.clientY - box.top) / box.height) * 2 - 1;
    const k = 1 / Math.max(1, Math.hypot(x, y));
    knob.style.transform = `translate(${x * k * 34}px, ${y * k * 34}px)`;
    if (wasmPlayer) {
      if (wasmPlayer.attract) wasmPlayer.setAttractMode(false);
      wasmPlayer.setVirtualInput({ moveX: x * k, moveY: -y * k });
    }
  };
  const release = () => {
    knob.style.transform = "";
    if (wasmPlayer) wasmPlayer.setVirtualInput({});
  };
  wasmStick.addEventListener("pointerdown", (e) => {
    wasmStick.setPointerCapture(e.pointerId);
    steer(e);
  });
  wasmStick.addEventListener("pointermove", (e) => { if (wasmStick.hasPointerCapture(e.pointerId)) steer(e); });
  wasmStick.addEventListener("pointerup", release);
  wasmStick.addEventListener("pointercancel", release);
}

/* ============================================================================
   VIEWPORT PLAYBACK HYGIENE, LAZY HYDRATION & BOOT
   ============================================================================ */
if (!isScreenshotMode && "IntersectionObserver" in window) {
  const preloadIo = new IntersectionObserver((entries) => {
    entries.forEach((entry) => {
      if (!entry.isIntersecting) return;
      if (entry.target.id === "worlds") {
        worldsNearViewport = true;
        hydrateVideo(fanVideo);
        preloadIo.unobserve(entry.target);
      } else if (entry.target.id === "play-wasm") {
        initWasm3D(wasmActiveGame);
        preloadIo.unobserve(entry.target);
      } else if (entry.target.id === "agent-stage") {
        demosNearViewport = true;
        hydrateVideo(demoVidAfter);
        hydrateVideo(demoVidBefore);
        preloadIo.unobserve(entry.target);
      }
    });
  }, { rootMargin: "500px 0px" });

  preloadIo.observe(document.getElementById("worlds"));
  if (wasmSection) preloadIo.observe(wasmSection);
  preloadIo.observe(document.getElementById("agent-stage"));

  const io = new IntersectionObserver((entries) => {
    entries.forEach((entry) => {
      if (entry.target.id === "play-wasm") {
        wasmInView = entry.isIntersecting;
        if (wasmInView) initWasm3D(wasmActiveGame);
        updateWasmPlayback();
        return;
      }
      if (entry.target.id === "agent-stage") {
        demoInView = entry.isIntersecting;
        if (demoInView) {
          demosNearViewport = true;
          const activeVid = activeDemoState === "before" && !AGENT_DEMOS[activeDemoKey].singleClip ? demoVidBefore : demoVidAfter;
          if (!lightbox.open) playSafe(activeVid);
        } else {
          demoVidBefore.pause();
          demoVidAfter.pause();
        }
        return;
      }
      const vid = entry.target;
      if (entry.isIntersecting && !vid.classList.contains("is-hidden") && !lightbox.open) {
        if (vid === heroVideo && !heroVideoHydrated) return;
        playSafe(vid);
      } else {
        vid.pause();
      }
    });
  }, { threshold: 0.2 });

  if (wasmSection) io.observe(wasmSection);
  io.observe(document.getElementById("agent-stage"));
  document.querySelectorAll("main video").forEach((v) => {
    if (v.id !== "lighting-video" && v.id !== "demo-video-after" && v.id !== "demo-video-before" && !v.closest(".cap-tile")) {
      io.observe(v);
    }
  });

  window.addEventListener("scroll", () => {
    if (window.scrollY > 4) hydrateHeroVideo();
  }, { passive: true, once: true });
}

renderWorldList();
selectWorld(0, false);
loadDemo("resize", false);
updateAutoButton();
setCutaway("dev");
setCompareSplit(50, false);

const bootImgs = [doorLeft, doorRight];

function waitForImg(img) {
  return new Promise((resolve) => {
    if (!img || (img.complete && img.naturalWidth > 0)) return resolve();
    const done = () => resolve();
    img.addEventListener("load", done, { once: true });
    img.addEventListener("error", done, { once: true });
    setTimeout(done, 4000);
  });
}

function collectQaTextBoxes() {
  const boxes = [];
  const vw = window.innerWidth;
  const vh = window.innerHeight;
  const headerVisible = headerEl && headerEl.classList.contains("is-visible");
  const headerBottom = headerVisible ? headerEl.getBoundingClientRect().bottom : 0;

  document.querySelectorAll("h1, h2, h3, p, a, button, dt, dd, summary").forEach((el) => {
    if (el.classList.contains("cap-tile") || el.classList.contains("footer-brand")) return;
    const style = getComputedStyle(el);
    if (style.display === "none" || style.visibility === "hidden" || parseFloat(style.opacity) < 0.25) return;
    if (el.closest("dialog:not([open])")) return;
    if (el.closest("details:not([open])") && el.tagName !== "SUMMARY") return;
    const text = (el.textContent || "").trim();
    if (!text) return;
    const r = el.getBoundingClientRect();
    const inHeader = Boolean(el.closest("header"));
    const minTop = inHeader ? 0 : headerBottom + 4;
    if (r.top < minTop || r.bottom > vh - 2 || r.width < 12 || r.height < 12 || r.left < 0 || r.right > vw) return;
    boxes.push({
      label: el.dataset.qaLabel || text.slice(0, 40),
      color: style.color,
      fontSize: parseFloat(style.fontSize),
      fontWeight: parseInt(style.fontWeight, 10) || 400,
      x0: Math.round(r.left),
      y0: Math.round(r.top),
      x1: Math.round(r.right),
      y1: Math.round(r.bottom)
    });
  });
  window.__QA_TEXT_BOXES__ = boxes;
}

if (forcedP !== null && Number.isFinite(forcedP)) {
  const maxScroll = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
  window.scrollTo({ top: Math.round(clamp(forcedP, 0, 1) * maxScroll), behavior: "instant" });
  applyScrollVisuals(clamp(forcedP, 0, 1));
} else {
  applyScrollVisuals(null);
}

Promise.all([
  ...bootImgs.map(waitForImg),
  document.fonts ? document.fonts.ready : Promise.resolve()
]).then(() => {
  if (isScreenshotMode) {
    const vw = window.innerWidth;
    const vh = window.innerHeight;
    const visibleImgs = Array.from(document.querySelectorAll("img")).filter((img) => {
      const r = img.getBoundingClientRect();
      return r.width > 0 && r.height > 0 && r.bottom > -100 && r.top < vh + 100 && r.right > -100 && r.left < vw + 100;
    });
    Promise.all(visibleImgs.map(waitForImg)).then(() => {
      requestAnimationFrame(() => {
        requestAnimationFrame(() => {
          if (forcedP !== null && Number.isFinite(forcedP)) applyScrollVisuals(clamp(forcedP, 0, 1));
          else applyScrollVisuals(null);
          collectQaTextBoxes();
          document.body.id = "screenshot-ready";
        });
      });
    });
  } else {
    // Hydrate the lightweight 1.4 MB hero video right after doors & first paint settle
    const startHero = () => hydrateHeroVideo();
    if (document.readyState === "complete") {
      setTimeout(startHero, 60);
    } else {
      window.addEventListener("load", () => setTimeout(startHero, 60), { once: true });
    }
    requestAnimationFrame(tickMotion);
  }
});
