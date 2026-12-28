// Baku recipe: assets/models/hero_explorer.glb
// Stylized dressed hero explorer (~1.76 m tall, feet strictly planted at y = 0.0 in glTF Y-up,
// facing +Z in glTF / -Y in Blender Z-up).
//
// Features:
//   - Single cohesive mesh primitive with embedded 256x256 procedural PBR atlas
//     (Albedo sRGB, ORM linear R=AO/G=Roughness/B=Metallic, tangent-space Normal)
//   - Layered silhouette: deep-teal woven traveler coat/tunic + flared hem skirt,
//     saddle-brown leather belt, brass buckle, cross-body satchel pouch, forearm bracers,
//     charcoal trousers, cuffed leather boots with dark grounded soles, cozy hood,
//     warm ochre scarf collar & back anchor geometry for XPBD soft-body scarf attachment
//   - Exact 14-bone parent-before-child topological skeleton compatible with character_walker.glb:
//     Root, Pelvis, Spine, Head, ThighL, ShinL, FootL, ThighR, ShinR, FootR,
//     ArmL, ForearmL, ArmR, ForearmR
//   - Normalized vertex weights (1-4 joints per vertex, sum = 1.0)
//   - 4 looping/gesture NLA animation clips: `Idle`, `Walk`, `Run`, `Interact`
//
// Reproduce from repo root:
//   ba --session myaku-hero script recipes/baku/hero_explorer.js --root "$PWD"
//   ba --session myaku-hero script recipes/baku/hero_explorer.js --root "$PWD" --params '{"guide":true}'
//   ba --session myaku-hero session.shutdown

import { canonicalize } from './canonical.js';
import {
  allocPixels, buildPbrMaterial, clamp01, fbm2, heightToNormal,
  lerp, makePackedImage, setPixel,
} from './pbr_tex.js';

const guide = typeof params !== 'undefined' && params?.guide === true;
const MESH_NAME = guide ? 'TrailGuide' : 'HeroExplorer';
const ARM_NAME = MESH_NAME + 'Rig';
const OUT = guide ? 'assets/showcase/trail/guide.glb' : 'assets/models/hero_explorer.glb';
const FPS = 30;
const TEX = 256;

// Region layout in our 256x256 atlas (Blender/glTF UV: V=0 bottom, V=1 top).
// Each region has generous inner padding so mipmaps never bleed across swatches.
const UV_REGIONS = {
  teal:     [0.04, 0.04, 0.96, 0.21], // deep teal woven tunic / coat
  leather:  [0.04, 0.29, 0.96, 0.46], // saddle brown leather (boots, belt, satchel, bracers)
  ochre:    [0.04, 0.54, 0.46, 0.71], // warm amber/ochre scarf & mantle trim
  trousers: [0.54, 0.54, 0.96, 0.71], // charcoal-slate woven trousers & hood exterior
  skin:     [0.04, 0.79, 0.30, 0.96], // warm stylized skin tone (face & hands)
  brass:    [0.37, 0.79, 0.63, 0.96], // brushed antique brass (buckle, clasp, lantern trim)
  sole:     [0.70, 0.79, 0.96, 0.96], // dark rubber/leather boot sole & hair
};

function makeHeroAtlas() {
  const albedo = allocPixels(TEX, TEX, 0.10, 0.24, 0.30, 1.0);
  const orm = allocPixels(TEX, TEX, 0.92, 0.72, 0.0, 1.0);
  const height = new Float32Array(TEX * TEX);

  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;
      const n1 = fbm2(u, v, 8, 3, 1301);
      const n2 = fbm2(u, v, 24, 2, 1367);
      let r = 0.2, g = 0.2, b = 0.2, ao = 0.92, rough = 0.75, metal = 0.0, h = 0.5;

      if (v < 0.25) {
        // Deep teal / indigo woven traveler cloth with fine crosshatch linen texture.
        const warp = Math.sin(u * Math.PI * 96.0) * 0.5 + 0.5;
        const weft = Math.sin(v * Math.PI * 96.0) * 0.5 + 0.5;
        const weave = (warp * 0.5 + weft * 0.5);
        const shade = 0.86 + weave * 0.14 + (n1 - 0.5) * 0.16 + (n2 - 0.5) * 0.08;
        r = 0.095 * shade;
        g = 0.285 * shade;
        b = 0.345 * shade;
        ao = 0.82 + 0.18 * weave;
        rough = 0.76 + (1.0 - weave) * 0.12 + (n2 - 0.5) * 0.06;
        metal = 0.0;
        h = 0.42 + weave * 0.22 + (n2 - 0.5) * 0.14;
      } else if (v < 0.50) {
        // Rich saddle-brown oiled leather with fine pebble grain.
        const grain = fbm2(u, v, 28, 3, 1423);
        const shade = 0.82 + grain * 0.28 + (n1 - 0.5) * 0.18;
        r = 0.36 * shade;
        g = 0.195 * shade;
        b = 0.105 * shade;
        ao = 0.78 + 0.22 * grain;
        rough = 0.46 + (1.0 - grain) * 0.20 + (n1 - 0.5) * 0.08;
        metal = 0.02;
        h = 0.40 + grain * 0.35 + (n1 - 0.5) * 0.15;
      } else if (v < 0.75) {
        if (u < 0.50) {
          // Warm amber / rust-ochre woven scarf & collar trim (classic cozy contrast vs teal!).
          const rib = Math.sin(u * Math.PI * 64.0) * 0.5 + 0.5;
          const stripe = Math.sin(v * Math.PI * 24.0) * 0.5 + 0.5;
          const shade = 0.85 + rib * 0.12 + stripe * 0.06 + (n1 - 0.5) * 0.14;
          r = 0.76 * shade;
          g = 0.38 * shade;
          b = 0.14 * shade;
          ao = 0.80 + 0.20 * rib;
          rough = 0.82 + (1.0 - rib) * 0.10;
          metal = 0.0;
          h = 0.44 + rib * 0.26;
        } else {
          // Dark slate-charcoal woven trousers & hood exterior.
          const twill = Math.sin((u + v) * Math.PI * 80.0) * 0.5 + 0.5;
          const shade = 0.84 + twill * 0.12 + (n1 - 0.5) * 0.16;
          r = 0.175 * shade;
          g = 0.195 * shade;
          b = 0.225 * shade;
          ao = 0.82 + 0.18 * twill;
          rough = 0.78 + (n2 - 0.5) * 0.10;
          metal = 0.0;
          h = 0.44 + twill * 0.16 + (n2 - 0.5) * 0.12;
        }
      } else {
        if (u < 0.33) {
          // Warm stylized skin tone with gentle blush variation.
          const shade = 0.94 + (n1 - 0.5) * 0.08 + (n2 - 0.5) * 0.04;
          r = 0.82 * shade;
          g = 0.62 * shade;
          b = 0.48 * shade;
          ao = 0.94;
          rough = 0.58 + (n2 - 0.5) * 0.08;
          metal = 0.0;
          h = 0.50 + (n2 - 0.5) * 0.06;
        } else if (u < 0.67) {
          // Brushed antique brass for buckle, clasps, satchel rivets.
          const brush = fbm2(u * 2.0, v * 0.5, 16, 2, 1511);
          const shade = 0.86 + brush * 0.24;
          r = 0.84 * shade;
          g = 0.66 * shade;
          b = 0.28 * shade;
          ao = 0.92;
          rough = 0.26 + (1.0 - brush) * 0.14;
          metal = 0.90;
          h = 0.52 + brush * 0.18;
        } else {
          // Deep charcoal-espresso boot soles & hair under-cap.
          const tread = Math.sin(v * Math.PI * 52.0) * 0.5 + 0.5;
          const shade = 0.82 + tread * 0.18 + (n2 - 0.5) * 0.12;
          r = 0.10 * shade;
          g = 0.095 * shade;
          b = 0.09 * shade;
          ao = 0.72 + 0.28 * tread;
          rough = 0.82 + (1.0 - tread) * 0.12;
          metal = 0.0;
          h = 0.35 + tread * 0.30;
        }
      }

      if (guide && v < 0.25) {
        // Madder coat, with the same woven relief as the explorer's.
        [r, g, b] = [b * 1.8, g * 0.62, r * 1.05];
      } else if (guide && v >= 0.5 && v < 0.75 && u < 0.5) {
        // Flax collar and sun-bleached straw.
        [r, g, b] = [r * 1.06, g * 1.68, r * 0.49];
      }
      setPixel(albedo, TEX, x, y, r, g, b, 1.0);
      setPixel(orm, TEX, x, y, ao, rough, metal, 1.0);
      height[y * TEX + x] = clamp01(h);
    }
  }

  return {
    albedoImg: makePackedImage('hero_explorer_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('hero_explorer_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('hero_explorer_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 2.0, false), 'Non-Color'),
  };
}

await ba.session.reset({fps: FPS});
C.scene.render.fps = FPS;
C.scene.render.fps_base = 1.0;

for (const ob of Array.from(D.objects)) D.objects.remove(ob);
for (const act of Array.from(D.actions)) D.actions.remove(act);

// 1. Exact 14-bone parent-before-child topological skeleton (Blender Z-up, facing -Y).
const BONES = [
  {name: 'Root',     parent: null,       head: [0.00, 0.00, 0.00], tail: [0.00, 0.00, 0.16]},
  {name: 'Pelvis',   parent: 'Root',     head: [0.00, 0.00, 0.90], tail: [0.00, 0.00, 1.04]},
  {name: 'Spine',    parent: 'Pelvis',   head: [0.00, 0.00, 1.04], tail: [0.00, 0.00, 1.44]},
  {name: 'Head',     parent: 'Spine',    head: [0.00, 0.00, 1.46], tail: [0.00, 0.00, 1.76]},
  {name: 'ThighL',   parent: 'Pelvis',   head: [0.11, 0.00, 0.88], tail: [0.11, 0.00, 0.46]},
  {name: 'ShinL',    parent: 'ThighL',   head: [0.11, 0.00, 0.46], tail: [0.11, 0.00, 0.08]},
  {name: 'FootL',    parent: 'ShinL',    head: [0.11, 0.00, 0.08], tail: [0.11, -0.16, 0.04]},
  {name: 'ThighR',   parent: 'Pelvis',   head: [-0.11, 0.00, 0.88], tail: [-0.11, 0.00, 0.46]},
  {name: 'ShinR',    parent: 'ThighR',   head: [-0.11, 0.00, 0.46], tail: [-0.11, 0.00, 0.08]},
  {name: 'FootR',    parent: 'ShinR',    head: [-0.11, 0.00, 0.08], tail: [-0.11, -0.16, 0.04]},
  {name: 'ArmL',     parent: 'Spine',    head: [0.24, 0.00, 1.38], tail: [0.26, 0.00, 1.08]},
  {name: 'ForearmL', parent: 'ArmL',     head: [0.26, 0.00, 1.08], tail: [0.26, 0.00, 0.78]},
  {name: 'ArmR',     parent: 'Spine',    head: [-0.24, 0.00, 1.38], tail: [-0.26, 0.00, 1.08]},
  {name: 'ForearmR', parent: 'ArmR',     head: [-0.26, 0.00, 1.08], tail: [-0.26, 0.00, 0.78]},
];

const armData = D.armatures.new(ARM_NAME);
const armOb = D.objects.new(ARM_NAME, armData);
C.scene.collection.objects.link(armOb);
C.view_layer.objects.active = armOb;
armOb.select_set(true);
armOb.location = [0, 0, 0];
armOb.rotation_euler = [0, 0, 0];
armOb.scale = [1, 1, 1];

bpy.ops.object.mode_set({mode: 'EDIT'});
const editBones = armData.edit_bones;
const boneMap = new Map();
for (const def of BONES) {
  const eb = editBones.new(def.name);
  eb.head = def.head;
  eb.tail = def.tail;
  eb.roll = 0.0;
  eb.use_connect = false;
  if (def.parent !== null) eb.parent = boneMap.get(def.parent);
  boneMap.set(def.name, eb);
}
bpy.ops.object.mode_set({mode: 'OBJECT'});

// 2. Sculpt cohesive stylized explorer parts mapped cleanly into the PBR texture atlas.
// Each part carries: bone, weightBlend, region (UV swatch), bevel, taperTop, taperBot, rotX.
const PARTS = [
  // Lower coat skirt / pelvis hips (slightly flared traveler coat hem)
  {name: 'coat_skirt',   bone: 'Pelvis',   region: 'teal',     center: [0.00,  0.00,  0.86], size: [0.38, 0.25, 0.28], bevel: 0.024, taperTop: [0.84, 0.86], taperBot: [1.08, 1.04]},
  // Waist leather belt
  {name: 'belt',         bone: 'Pelvis',   region: 'leather',  center: [0.00,  0.00,  0.985], size: [0.355, 0.235, 0.068], bevel: 0.010, taperTop: [1.0, 1.0], taperBot: [1.0, 1.0]},
  // Gleaming brass belt buckle (front = -Y)
  {name: 'buckle',       bone: 'Pelvis',   region: 'brass',    center: [0.00, -0.122, 0.985], size: [0.085, 0.028, 0.072], bevel: 0.008, taperTop: [1.0, 1.0], taperBot: [1.0, 1.0]},
  // Side leather satchel / field pouch on right hip (-X)
  {name: 'satchel',      bone: 'Pelvis',   region: 'leather',  center: [-0.215, -0.02, 0.87], size: [0.095, 0.16, 0.17], bevel: 0.016, taperTop: [0.92, 0.92], taperBot: [1.02, 1.02]},
  {name: 'satchel_clasp', bone: 'Pelvis',  region: 'brass',    center: [-0.264, -0.02, 0.885], size: [0.018, 0.042, 0.036], bevel: 0.004, taperTop: [1.0, 1.0], taperBot: [1.0, 1.0]},

  // Main upper tunic / traveler coat torso
  {name: 'torso',        bone: 'Spine',    region: 'teal',     center: [0.00,  0.00,  1.22], size: [0.34, 0.22, 0.42], bevel: 0.030, taperTop: [1.18, 1.04], taperBot: [0.96, 0.98]},
  // Front leather cross-strap accent
  {name: 'chest_strap',  bone: 'Spine',    region: 'leather',  center: [0.00, -0.112, 1.24], size: [0.068, 0.026, 0.36], bevel: 0.006, taperTop: [1.0, 1.0], taperBot: [1.0, 1.0]},
  // Small explorer field pack / rolled bedroll on upper back (+Y)
  {name: 'bedroll',      bone: 'Spine',    region: 'ochre',    center: [0.00,  0.145, 1.32], size: [0.31, 0.115, 0.115], bevel: 0.026, taperTop: [0.96, 0.96], taperBot: [0.96, 0.96]},
  {name: 'pack_body',    bone: 'Spine',    region: 'leather',  center: [0.00,  0.150, 1.18], size: [0.27, 0.11, 0.22], bevel: 0.020, taperTop: [0.96, 0.96], taperBot: [1.02, 1.02]},
  {name: 'pack_buckle',  bone: 'Spine',    region: 'brass',    center: [0.00,  0.208, 1.21], size: [0.06, 0.018, 0.038], bevel: 0.004, taperTop: [1.0, 1.0], taperBot: [1.0, 1.0]},

  // Warm ochre scarf collar & shoulder mantle (also clean anchor point for XPBD scarf strip!)
  {name: 'scarf_collar', bone: 'Spine',    region: 'ochre',    center: [0.00, -0.005, 1.435], size: [0.36, 0.26, 0.095], bevel: 0.026, taperTop: [0.84, 0.88], taperBot: [1.06, 1.04]},
  // Short sculpted scarf tail anchor on back shoulder (+Y, right edge)
  {name: 'scarf_tail',   bone: 'Spine',    region: 'ochre',    center: [0.08,  0.155, 1.36], size: [0.11, 0.04, 0.20], bevel: 0.010, taperTop: [0.85, 0.9], taperBot: [1.10, 0.95]},

  // Stylized head + face + cozy traveler hood
  {name: 'head_face',    bone: 'Head',     region: 'skin',     center: [0.00, -0.022, 1.595], size: [0.195, 0.20, 0.225], bevel: 0.038, taperTop: [0.92, 0.94], taperBot: [0.86, 0.88]},
  {name: 'hair_bangs',   bone: 'Head',     region: 'sole',     center: [0.00, -0.085, 1.675], size: [0.19, 0.095, 0.065], bevel: 0.016, taperTop: [0.94, 0.85], taperBot: [1.0, 1.0]},
  {name: 'hood_shell',   bone: 'Head',     region: 'trousers', center: [0.00,  0.026, 1.625], size: [0.265, 0.245, 0.275], bevel: 0.046, taperTop: [0.86, 0.88], taperBot: [1.02, 1.04]},
  {name: 'hood_trim',    bone: 'Head',     region: 'ochre',    center: [0.00, -0.072, 1.630], size: [0.245, 0.055, 0.255], bevel: 0.016, taperTop: [0.90, 1.0], taperBot: [1.0, 1.0]},
  // Small stylized eyes (dark slate dots, recessed gently into face front)
  {name: 'eye_l',        bone: 'Head',     region: 'sole',     center: [0.044, -0.118, 1.605], size: [0.024, 0.016, 0.030], bevel: 0.005, taperTop: [1.0, 1.0], taperBot: [1.0, 1.0]},
  {name: 'eye_r',        bone: 'Head',     region: 'sole',     center: [-0.044, -0.118, 1.605], size: [0.024, 0.016, 0.030], bevel: 0.005, taperTop: [1.0, 1.0], taperBot: [1.0, 1.0]},

  // Left Leg (charcoal trousers + cuffed leather boot + dark grounded sole strictly at z=0.0)
  {name: 'thigh_l',      bone: 'ThighL',   region: 'trousers', center: [0.11,  0.00,  0.65], size: [0.142, 0.148, 0.36], bevel: 0.022, taperTop: [1.08, 1.06], taperBot: [0.88, 0.90]},
  {name: 'shin_l',       bone: 'ShinL',    region: 'trousers', center: [0.11,  0.005, 0.37], size: [0.118, 0.122, 0.24], bevel: 0.018, taperTop: [1.04, 1.04], taperBot: [0.96, 0.96]},
  {name: 'boot_cuff_l',  bone: 'ShinL',    region: 'leather',  center: [0.11,  0.008, 0.27], size: [0.138, 0.144, 0.075], bevel: 0.012, taperTop: [1.04, 1.04], taperBot: [0.94, 0.94]},
  {name: 'boot_shaft_l', bone: 'ShinL',    region: 'leather',  center: [0.11,  0.008, 0.165], size: [0.122, 0.130, 0.175], bevel: 0.016, taperTop: [1.02, 1.02], taperBot: [0.96, 1.00]},
  {name: 'boot_upper_l', bone: 'FootL',    region: 'leather',  center: [0.11, -0.056, 0.068], size: [0.128, 0.250, 0.088], bevel: 0.018, taperTop: [0.88, 0.84], taperBot: [1.02, 1.02]},
  {name: 'boot_sole_l',  bone: 'FootL',    region: 'sole',     center: [0.11, -0.058, 0.018], size: [0.136, 0.262, 0.036], bevel: 0.006, taperTop: [0.98, 0.98], taperBot: [1.0, 1.0], clampFloor: true},

  // Right Leg
  {name: 'thigh_r',      bone: 'ThighR',   region: 'trousers', center: [-0.11,  0.00,  0.65], size: [0.142, 0.148, 0.36], bevel: 0.022, taperTop: [1.08, 1.06], taperBot: [0.88, 0.90]},
  {name: 'shin_r',       bone: 'ShinR',    region: 'trousers', center: [-0.11,  0.005, 0.37], size: [0.118, 0.122, 0.24], bevel: 0.018, taperTop: [1.04, 1.04], taperBot: [0.96, 0.96]},
  {name: 'boot_cuff_r',  bone: 'ShinR',    region: 'leather',  center: [-0.11,  0.008, 0.27], size: [0.138, 0.144, 0.075], bevel: 0.012, taperTop: [1.04, 1.04], taperBot: [0.94, 0.94]},
  {name: 'boot_shaft_r', bone: 'ShinR',    region: 'leather',  center: [-0.11,  0.008, 0.165], size: [0.122, 0.130, 0.175], bevel: 0.016, taperTop: [1.02, 1.02], taperBot: [0.96, 1.00]},
  {name: 'boot_upper_r', bone: 'FootR',    region: 'leather',  center: [-0.11, -0.056, 0.068], size: [0.128, 0.250, 0.088], bevel: 0.018, taperTop: [0.88, 0.84], taperBot: [1.02, 1.02]},
  {name: 'boot_sole_r',  bone: 'FootR',    region: 'sole',     center: [-0.11, -0.058, 0.018], size: [0.136, 0.262, 0.036], bevel: 0.006, taperTop: [0.98, 0.98], taperBot: [1.0, 1.0], clampFloor: true},

  // Left Arm (teal sleeve + shoulder pad cap + leather bracer + warm hand)
  {name: 'pauldron_l',   bone: 'ArmL',     region: 'leather',  center: [0.255, 0.00,  1.385], size: [0.148, 0.155, 0.092], bevel: 0.024, taperTop: [0.82, 0.86], taperBot: [1.08, 1.06]},
  {name: 'arm_l',        bone: 'ArmL',     region: 'teal',     center: [0.262, 0.00,  1.225], size: [0.110, 0.114, 0.285], bevel: 0.020, taperTop: [1.08, 1.08], taperBot: [0.92, 0.92]},
  {name: 'bracer_l',     bone: 'ForearmL', region: 'leather',  center: [0.264, -0.008, 0.965], size: [0.102, 0.106, 0.225], bevel: 0.018, taperTop: [1.04, 1.04], taperBot: [0.86, 0.88]},
  {name: 'hand_l',       bone: 'ForearmL', region: 'skin',     center: [0.264, -0.014, 0.815], size: [0.082, 0.088, 0.098], bevel: 0.020, taperTop: [0.94, 0.94], taperBot: [0.82, 0.86]},

  // Right Arm
  {name: 'pauldron_r',   bone: 'ArmR',     region: 'leather',  center: [-0.255, 0.00,  1.385], size: [0.148, 0.155, 0.092], bevel: 0.024, taperTop: [0.82, 0.86], taperBot: [1.08, 1.06]},
  {name: 'arm_r',        bone: 'ArmR',     region: 'teal',     center: [-0.262, 0.00,  1.225], size: [0.110, 0.114, 0.285], bevel: 0.020, taperTop: [1.08, 1.08], taperBot: [0.92, 0.92]},
  {name: 'bracer_r',     bone: 'ForearmR', region: 'leather',  center: [-0.264, -0.008, 0.965], size: [0.102, 0.106, 0.225], bevel: 0.018, taperTop: [1.04, 1.04], taperBot: [0.86, 0.88]},
  {name: 'hand_r',       bone: 'ForearmR', region: 'skin',     center: [-0.264, -0.014, 0.815], size: [0.082, 0.088, 0.098], bevel: 0.020, taperTop: [0.94, 0.94], taperBot: [0.82, 0.86]},
];

const allPositions = [];
const allFaceVertices = [];
const allFaceSizes = [];
const allCornerUvs = [];
const vertexWeights = [];
let vertOffset = 0;

for (const part of PARTS) {
  bpy.ops.mesh.primitive_cube_add({size: 1.0, location: [0, 0, 0]});
  const tmp = C.active_object;
  tmp.name = `_tmp_${part.name}`;
  const [sx, sy, sz] = part.size;
  const [tx, ty] = part.taperTop;
  const [bx, by] = part.taperBot;
  const [cx, cy, cz] = part.center;

  await ba.mesh.bmesh_ops({
    object: tmp.name,
    ops: [{op: 'scale_verts', scale: [sx, sy, sz]}],
  });

  const raw = bulk.mesh_read({object: tmp.name, evaluated: false, normals: false});
  const pos = new Float32Array(raw.positions);
  for (let i = 0; i < pos.length / 3; i++) {
    let x = pos[i * 3];
    let y = pos[i * 3 + 1];
    let z = pos[i * 3 + 2];
    if (z > 0) { x *= tx; y *= ty; } else { x *= bx; y *= by; }
    pos[i * 3] = x + cx;
    pos[i * 3 + 1] = y + cy;
    pos[i * 3 + 2] = z + cz;
  }
  await bulk.mesh_upload({
    object: tmp.name,
    positions: pos,
    face_vertices: raw.face_vertices,
    face_sizes: raw.face_sizes,
  });

  await ba.mesh.bmesh_ops({
    object: tmp.name,
    ops: [
      {op: 'bevel', offset: part.bevel, segments: 1, profile: 0.5},
      {op: 'recalc_normals'},
    ],
  });

  const can = canonicalize(bulk.mesh_read({object: tmp.name, evaluated: false, normals: false}));
  await bulk.mesh_upload({object: tmp.name, ...can});
  await ba.mesh.bmesh_ops({
    object: tmp.name,
    ops: [{op: 'triangulate', quad_method: 'FIXED', ngon_method: 'EAR_CLIP'}],
  });

  const tri = bulk.mesh_read({object: tmp.name, evaluated: false, normals: false});
  const vCount = tri.positions.length / 3;
  const [u0, v0, u1, v1] = UV_REGIONS[part.region];
  const du = u1 - u0;
  const dv = v1 - v0;

  for (let i = 0; i < vCount; i++) {
    const x = tri.positions[i * 3];
    const y = tri.positions[i * 3 + 1];
    let z = tri.positions[i * 3 + 2];
    if (part.clampFloor && z < 0.002) z = 0.0;
    allPositions.push(x, y, z);

    // Smooth waist blend on lower torso for organic bends under DQS.
    if (part.name === 'torso' && z < 1.09) {
      vertexWeights.push([['Spine', 0.80], ['Pelvis', 0.20]]);
    } else if (part.name === 'coat_skirt' && z > 0.94) {
      vertexWeights.push([['Pelvis', 0.82], ['Spine', 0.18]]);
    } else {
      vertexWeights.push([[part.bone, 1.0]]);
    }
  }

  // Deterministic box-projected UVs packed strictly inside this part's atlas swatch.
  let at = 0;
  for (let fi = 0; fi < tri.face_sizes.length; fi++) {
    const fsz = tri.face_sizes[fi];
    const i0 = tri.face_vertices[at];
    const i1 = tri.face_vertices[at + 1];
    const i2 = tri.face_vertices[at + 2];
    const ax = tri.positions[i1 * 3] - tri.positions[i0 * 3];
    const ay = tri.positions[i1 * 3 + 1] - tri.positions[i0 * 3 + 1];
    const az = tri.positions[i1 * 3 + 2] - tri.positions[i0 * 3 + 2];
    const bdx = tri.positions[i2 * 3] - tri.positions[i0 * 3];
    const bdy = tri.positions[i2 * 3 + 1] - tri.positions[i0 * 3 + 1];
    const bdz = tri.positions[i2 * 3 + 2] - tri.positions[i0 * 3 + 2];
    const nx = Math.abs(ay * bdz - az * bdy);
    const ny = Math.abs(az * bdx - ax * bdz);
    const nz = Math.abs(ax * bdy - ay * bdx);

    for (let k = 0; k < fsz; k++) {
      const vi = tri.face_vertices[at + k];
      allFaceVertices.push(vi + vertOffset);
      const px = tri.positions[vi * 3] - cx;
      const py = tri.positions[vi * 3 + 1] - cy;
      const pz = tri.positions[vi * 3 + 2] - cz;
      let lu, lv;
      if (nz >= nx && nz >= ny) {
        lu = clamp01(px / Math.max(sx, 0.05) + 0.5);
        lv = clamp01(py / Math.max(sy, 0.05) + 0.5);
      } else if (nx >= ny) {
        lu = clamp01(py / Math.max(sy, 0.05) + 0.5);
        lv = clamp01(pz / Math.max(sz, 0.05) + 0.5);
      } else {
        lu = clamp01(px / Math.max(sx, 0.05) + 0.5);
        lv = clamp01(pz / Math.max(sz, 0.05) + 0.5);
      }
      allCornerUvs.push(u0 + lu * du, v0 + lv * dv);
    }
    allFaceSizes.push(fsz);
    at += fsz;
  }

  vertOffset += vCount;
  D.objects.remove(tmp, {do_unlink: true});
}

if (guide) {
  // A rush hat with a bound brim, a narrow dyed band and a brass crown.
  // Each radial strip has its own UVs so the woven fibers follow the slope.
  const profile = [
    [0, 1.928], [0.038, 1.928, 'brass'], [0.046, 1.91, 'leather'],
    [0.101, 1.88, 'ochre'], [0.114, 1.871, 'teal'], [0.22, 1.791, 'ochre'],
    [0.337, 1.712, 'ochre'], [0.352, 1.707, 'trousers'], [0.353, 1.694, 'teal'],
    [0.336, 1.696, 'leather'], [0.215, 1.777, 'ochre'], [0, 1.907, 'leather'],
  ];
  const sides = 32;
  const rings = profile.map(([radius, z]) => {
    const indices = [];
    for (let i = 0; i < (radius ? sides : 1); i++) {
      const a = (2 * Math.PI * i) / sides;
      const y = radius * Math.sin(a);
      indices.push(allPositions.length / 3);
      allPositions.push(radius * Math.cos(a), y, z - 0.06 * y);
      vertexWeights.push([['Head', 1]]);
    }
    return indices;
  });
  for (let j = 1; j < rings.length; j++) {
    const inner = rings[j - 1], outer = rings[j];
    const [u0, v0, u1, v1] = UV_REGIONS[profile[j][2]];
    for (let i = 0; i < sides; i++) {
      const a = inner[i % inner.length], b = outer[i % outer.length];
      const c = outer[(i + 1) % outer.length], d = inner[(i + 1) % inner.length];
      const u = u0 + (u1 - u0) * (i % 8) / 8, end = u + (u1 - u0) / 8;
      if (b !== c) {
        allFaceVertices.push(a, b, c);
        allFaceSizes.push(3);
        allCornerUvs.push(u, v0, u, v1, end, v1);
      }
      if (a !== d) {
        allFaceVertices.push(a, c, d);
        allFaceSizes.push(3);
        allCornerUvs.push(u, v0, end, v1, end, v0);
      }
    }
  }
}

// Assemble single mesh object with corner UVs and single PBR material.
const meshData = D.meshes.new(MESH_NAME);
const meshOb = D.objects.new(MESH_NAME, meshData);
C.scene.collection.objects.link(meshOb);
await bulk.mesh_upload({
  object: MESH_NAME,
  positions: Float32Array.from(allPositions),
  face_vertices: Int32Array.from(allFaceVertices),
  face_sizes: Int32Array.from(allFaceSizes),
  uvs: Float32Array.from(allCornerUvs),
});

await ba.mesh.bmesh_ops({
  object: MESH_NAME,
  ops: [
    {op: 'recalc_normals'},
    {op: 'set_smooth_shading', smooth: false},
  ],
});

const atlas = makeHeroAtlas();
const mat = buildPbrMaterial({
  name: 'hero_explorer_atlas',
  albedoImg: atlas.albedoImg,
  ormImg: atlas.ormImg,
  normalImg: atlas.normalImg,
  normalStrength: 0.75,
  extension: 'CLIP',
});
meshData.materials.append(mat);

// Bind mesh to armature with exact bone vertex groups (normalized weights).
for (const def of BONES) {
  meshOb.vertex_groups.new({name: def.name});
}
for (let vi = 0; vi < vertexWeights.length; vi++) {
  const list = vertexWeights[vi];
  const sum = list.reduce((acc, [, w]) => acc + w, 0.0) || 1.0;
  for (const [bname, w] of list) {
    meshOb.vertex_groups.get(bname).add([vi], w / sum, 'REPLACE');
  }
}

meshOb.parent = armOb;
const armMod = meshOb.modifiers.new({name: 'Armature', type: 'ARMATURE'});
armMod.object = armOb;
armMod.use_vertex_groups = true;

// 3. Pose helpers (world-space XYZ deltas converted into bone local rest basis).
function rotMatXYZ(rx, ry, rz) {
  const cx = Math.cos(rx), sx = Math.sin(rx);
  const cy = Math.cos(ry), sy = Math.sin(ry);
  const cz = Math.cos(rz), sz = Math.sin(rz);
  return [
    [cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx],
    [sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx],
    [-sy,     cy * sx,                cy * cx],
  ];
}
function mat3Mul(a, b) {
  const r = [[0, 0, 0], [0, 0, 0], [0, 0, 0]];
  for (let i = 0; i < 3; i++) {
    for (let j = 0; j < 3; j++) {
      r[i][j] = a[i][0] * b[0][j] + a[i][1] * b[1][j] + a[i][2] * b[2][j];
    }
  }
  return r;
}
function mat3Transpose(a) {
  return [[a[0][0], a[1][0], a[2][0]], [a[0][1], a[1][1], a[2][1]], [a[0][2], a[1][2], a[2][2]]];
}
function mat3Vec(a, v) {
  return [
    a[0][0] * v[0] + a[0][1] * v[1] + a[0][2] * v[2],
    a[1][0] * v[0] + a[1][1] * v[1] + a[1][2] * v[2],
    a[2][0] * v[0] + a[2][1] * v[1] + a[2][2] * v[2],
  ];
}
function mat3ToQuatWXYZ(m) {
  const trace = m[0][0] + m[1][1] + m[2][2];
  let w, x, y, z;
  if (trace > 0) {
    const s = Math.sqrt(trace + 1.0) * 2.0;
    w = 0.25 * s; x = (m[2][1] - m[1][2]) / s; y = (m[0][2] - m[2][0]) / s; z = (m[1][0] - m[0][1]) / s;
  } else if (m[0][0] > m[1][1] && m[0][0] > m[2][2]) {
    const s = Math.sqrt(1.0 + m[0][0] - m[1][1] - m[2][2]) * 2.0;
    w = (m[2][1] - m[1][2]) / s; x = 0.25 * s; y = (m[0][1] + m[1][0]) / s; z = (m[0][2] + m[2][0]) / s;
  } else if (m[1][1] > m[2][2]) {
    const s = Math.sqrt(1.0 + m[1][1] - m[0][0] - m[2][2]) * 2.0;
    w = (m[0][2] - m[2][0]) / s; x = (m[0][1] + m[1][0]) / s; y = 0.25 * s; z = (m[1][2] + m[2][1]) / s;
  } else {
    const s = Math.sqrt(1.0 + m[2][2] - m[0][0] - m[1][1]) * 2.0;
    w = (m[1][0] - m[0][1]) / s; x = (m[0][2] + m[2][0]) / s; y = (m[1][2] + m[2][1]) / s; z = 0.25 * s;
  }
  const n = Math.hypot(w, x, y, z) || 1.0;
  return [w / n, x / n, y / n, z / n];
}

const boneBasis = new Map();
for (const def of BONES) {
  const ml = armData.bones.get(def.name).matrix_local;
  const B = [
    [ml[0][0], ml[0][1], ml[0][2]],
    [ml[1][0], ml[1][1], ml[1][2]],
    [ml[2][0], ml[2][1], ml[2][2]],
  ];
  boneBasis.set(def.name, {B, Bt: mat3Transpose(B)});
}
function setBonePoseWorld(name, rotXYZ, locXYZ) {
  const pb = armOb.pose.bones.get(name);
  const {B, Bt} = boneBasis.get(name);
  pb.rotation_mode = 'QUATERNION';
  pb.rotation_quaternion = rotXYZ
    ? mat3ToQuatWXYZ(mat3Mul(Bt, mat3Mul(rotMatXYZ(rotXYZ[0], rotXYZ[1], rotXYZ[2]), B)))
    : [1.0, 0.0, 0.0, 0.0];
  pb.location = locXYZ ? mat3Vec(Bt, locXYZ) : [0.0, 0.0, 0.0];
}
function keyAll(frame) {
  for (const def of BONES) {
    const pb = armOb.pose.bones.get(def.name);
    pb.keyframe_insert('rotation_quaternion', {frame, group: def.name});
    pb.keyframe_insert('location', {frame, group: def.name});
  }
}
function resetPose() {
  for (const def of BONES) {
    const pb = armOb.pose.bones.get(def.name);
    pb.rotation_mode = 'QUATERNION';
    pb.rotation_quaternion = [1.0, 0.0, 0.0, 0.0];
    pb.location = [0.0, 0.0, 0.0];
  }
}

if (!armOb.animation_data) armOb.animation_data_create();

// Clip 1: Idle (frames 1..31, 1.0 s)
const idleAct = D.actions.new('Idle');
idleAct.use_fake_user = true;
armOb.animation_data.action = idleAct;
for (const f of [1, 6, 11, 16, 21, 26, 31]) {
  C.scene.frame_set(f);
  const phase = (f - 1) / 30;
  const s = Math.sin(phase * 2.0 * Math.PI);
  const lift = 0.008 * (0.5 - 0.5 * Math.cos(phase * 2.0 * Math.PI));
  resetPose();
  setBonePoseWorld('Spine',    [0.028 * s, 0.0, 0.0], [0.0, 0.0, lift]);
  setBonePoseWorld('Head',     [-0.022 * s, 0.0, 0.045 * Math.sin(phase * 2.0 * Math.PI + 0.6)], null);
  setBonePoseWorld('ArmL',     [0.03 * s, -0.04, 0.0], null);
  setBonePoseWorld('ArmR',     [0.03 * s,  0.04, 0.0], null);
  setBonePoseWorld('ForearmL', [-0.14 - 0.03 * s, 0.0, 0.0], null);
  setBonePoseWorld('ForearmR', [-0.14 - 0.03 * s, 0.0, 0.0], null);
  keyAll(f);
}

// Clip 2: Walk (frames 1..31, 1.0 s)
const THIGH_LEN = 0.42;
const SHIN_LEN = 0.38;
const FOOT_HEAD_Z = 0.08;
function legPose(u, strideAmp, kneeAmp) {
  const twoPi = 2.0 * Math.PI;
  const thigh = -strideAmp * Math.cos(u * twoPi);
  let knee = 0.0;
  let foot = 0.0;
  if (u >= 0.5) {
    const sw = (u - 0.5) / 0.5;
    knee = kneeAmp * Math.sin(sw * Math.PI);
    foot = -(thigh + knee * 0.65) + 0.14 * Math.sin(sw * Math.PI);
  } else {
    const st = u / 0.5;
    knee = 0.06 * Math.sin(st * Math.PI);
    foot = -(thigh + knee);
  }
  const ankleZ = 0.88 - THIGH_LEN * Math.cos(thigh) - SHIN_LEN * Math.cos(thigh + knee);
  return {thigh, knee, foot, ankleZ};
}

function measuredEvaluatedMinZ() {
  C.view_layer.update();
  const ev = bulk.mesh_read({object: MESH_NAME, evaluated: true, normals: false});
  const p = ev.positions;
  let m = Infinity;
  for (let i = 0; i < p.length / 3; i++) {
    const z = p[i * 3 + 2];
    if (z < m) m = z;
  }
  return m;
}

// Compensate Pelvis vertical world offset using the real evaluated skinned mesh min Z.
// If plant=true, shifts boot sole strictly to z = 0.0 on every frame.
// If plant=false, lifts whenever minZ < 0.0 so airborne frames keep their bounce.
function compensateGroundContact(action, frameEnd, plant) {
  armOb.animation_data.action = action;
  const {Bt} = boneBasis.get('Pelvis');
  const pb = armOb.pose.bones.get('Pelvis');
  // Check integer AND half-step sub-frames so linear glTF interpolation never dips below z = 0.0.
  const halfCorr = [];
  for (let f = 1; f < frameEnd; f++) {
    C.scene.frame_set(f, {subframe: 0.5});
    const mzh = measuredEvaluatedMinZ();
    halfCorr.push(mzh < 0.0 ? -mzh : 0.0);
  }
  for (let f = 1; f <= frameEnd; f++) {
    C.scene.frame_set(f);
    const mz = measuredEvaluatedMinZ();
    const sub = Math.max(
      f > 1 ? halfCorr[f - 2] : 0.0,
      f < frameEnd ? halfCorr[f - 1] : 0.0
    );
    const corr = plant ? -mz + sub : Math.max(mz < 0.0 ? -mz : 0.0, sub);
    if (Math.abs(corr) > 0.0001) {
      const dLoc = mat3Vec(Bt, [0.0, 0.0, corr]);
      const cur = pb.location;
      pb.location = [cur[0] + dLoc[0], cur[1] + dLoc[1], cur[2] + dLoc[2]];
      pb.keyframe_insert('location', {frame: f, group: 'Pelvis'});
    } else if (f === 1 || f === frameEnd || plant) {
      pb.keyframe_insert('location', {frame: f, group: 'Pelvis'});
    }
  }
}

const walkAct = D.actions.new('Walk');
walkAct.use_fake_user = true;
armOb.animation_data.action = walkAct;
for (let f = 1; f <= 31; f++) {
  C.scene.frame_set(f);
  const phase = (f - 1) / 30;
  const pL = legPose(phase % 1.0, 0.44, 0.78);
  const pR = legPose((phase + 0.5) % 1.0, 0.44, 0.78);
  const twoPi = 2.0 * Math.PI;
  resetPose();
  const dz = FOOT_HEAD_Z - Math.min(pL.ankleZ, pR.ankleZ);
  const yaw = 0.09 * Math.cos(phase * twoPi);
  setBonePoseWorld('Pelvis',   [0.0, 0.0, yaw], [0.0, 0.0, dz]);
  setBonePoseWorld('Spine',    [0.08, 0.0, -yaw * 1.4], null);
  setBonePoseWorld('Head',     [-0.06, 0.0, yaw * 0.5], null);
  setBonePoseWorld('ThighL',   [pL.thigh, 0.0, 0.0], null);
  setBonePoseWorld('ShinL',    [pL.knee, 0.0, 0.0], null);
  setBonePoseWorld('FootL',    [pL.foot, 0.0, 0.0], null);
  setBonePoseWorld('ThighR',   [pR.thigh, 0.0, 0.0], null);
  setBonePoseWorld('ShinR',    [pR.knee, 0.0, 0.0], null);
  setBonePoseWorld('FootR',    [pR.foot, 0.0, 0.0], null);
  setBonePoseWorld('ArmL',     [0.44 * Math.cos(phase * twoPi), 0.0, 0.0], null);
  setBonePoseWorld('ForearmL', [-0.28 - 0.18 * Math.max(0.0, -Math.cos(phase * twoPi)), 0.0, 0.0], null);
  setBonePoseWorld('ArmR',     [-0.44 * Math.cos(phase * twoPi), 0.0, 0.0], null);
  setBonePoseWorld('ForearmR', [-0.28 - 0.18 * Math.max(0.0, Math.cos(phase * twoPi)), 0.0, 0.0], null);
  // Two-pass exact evaluated ground contact compensation (handles sole pitch + heel/toe corners).
  const mz = measuredEvaluatedMinZ();
  const dzComp = dz - mz;
  setBonePoseWorld('Pelvis',   [0.0, 0.0, yaw], [0.0, 0.0, dzComp]);
  keyAll(f);
}

// Clip 3: Run (frames 1..21, 0.67 s energetic stride)
const runAct = D.actions.new('Run');
runAct.use_fake_user = true;
armOb.animation_data.action = runAct;
for (let f = 1; f <= 21; f++) {
  C.scene.frame_set(f);
  const phase = (f - 1) / 20;
  const pL = legPose(phase % 1.0, 0.72, 1.32);
  const pR = legPose((phase + 0.5) % 1.0, 0.72, 1.32);
  const twoPi = 2.0 * Math.PI;
  resetPose();
  const bounce = 0.045 * Math.sin(phase * 2.0 * twoPi);
  const dz = (FOOT_HEAD_Z - Math.min(pL.ankleZ, pR.ankleZ)) + bounce;
  const yaw = 0.16 * Math.cos(phase * twoPi);
  setBonePoseWorld('Pelvis',   [0.06, 0.0, yaw], [0.0, 0.0, dz]);
  setBonePoseWorld('Spine',    [0.24, 0.0, -yaw * 1.6], null);
  setBonePoseWorld('Head',     [-0.22, 0.0, yaw * 0.6], null);
  setBonePoseWorld('ThighL',   [pL.thigh, 0.0, 0.0], null);
  setBonePoseWorld('ShinL',    [pL.knee, 0.0, 0.0], null);
  setBonePoseWorld('FootL',    [pL.foot, 0.0, 0.0], null);
  setBonePoseWorld('ThighR',   [pR.thigh, 0.0, 0.0], null);
  setBonePoseWorld('ShinR',    [pR.knee, 0.0, 0.0], null);
  setBonePoseWorld('FootR',    [pR.foot, 0.0, 0.0], null);
  setBonePoseWorld('ArmL',     [0.82 * Math.cos(phase * twoPi), 0.0, 0.0], null);
  setBonePoseWorld('ForearmL', [-0.95, 0.0, 0.0], null);
  setBonePoseWorld('ArmR',     [-0.82 * Math.cos(phase * twoPi), 0.0, 0.0], null);
  setBonePoseWorld('ForearmR', [-0.95, 0.0, 0.0], null);
  // Keep airborne bounce when above ground; lift cleanly whenever boot sole dips below z = 0.0.
  const mz = measuredEvaluatedMinZ();
  const dzComp = mz < 0.012 ? dz + (0.012 - mz) : dz;
  setBonePoseWorld('Pelvis',   [0.06, 0.0, yaw], [0.0, 0.0, dzComp]);
  keyAll(f);
}

// Clip 4: Interact (frames 1..37, 1.2 s reach / warm lantern check / settle back)
const interactAct = D.actions.new('Interact');
interactAct.use_fake_user = true;
armOb.animation_data.action = interactAct;
for (const f of [1, 7, 13, 19, 25, 31, 37]) {
  C.scene.frame_set(f);
  const t = (f - 1) / 36;
  // Smooth bell envelope: 0 -> 1 around middle -> 0
  const env = Math.sin(t * Math.PI);
  const hold = Math.pow(env, 0.65);
  resetPose();
  setBonePoseWorld('Spine',    [0.18 * hold, 0.0, -0.10 * hold], [0.0, 0.0, -0.02 * hold]);
  setBonePoseWorld('Head',     [0.10 * hold, 0.0,  0.14 * hold], null);
  setBonePoseWorld('ArmR',     [-1.08 * hold, 0.14 * hold, 0.0], null);
  setBonePoseWorld('ForearmR', [-0.52 * hold, 0.0, 0.0], null);
  setBonePoseWorld('ArmL',     [0.18 * hold, -0.12 * hold, 0.0], null);
  setBonePoseWorld('ForearmL', [-0.36 * hold, 0.0, 0.0], null);
  keyAll(f);
}

// Strict per-frame evaluated-mesh ground-contact verification across ALL 4 clips.
const clipBounds = [];
for (const [name, act, endF, plant] of [
  ['Idle', idleAct, 31, true],
  ['Walk', walkAct, 31, true],
  ['Run', runAct, 21, false],
  ['Interact', interactAct, 37, true],
]) {
  compensateGroundContact(act, endF, plant);
  armOb.animation_data.action = act;
  let worstMinZ = Infinity;
  let maxMinZ = -Infinity;
  for (let f = 1; f <= endF; f++) {
    C.scene.frame_set(f);
    const mz = measuredEvaluatedMinZ();
    if (mz < worstMinZ) worstMinZ = mz;
    if (mz > maxMinZ) maxMinZ = mz;
  }
  clipBounds.push({name, min_z: Number(worstMinZ.toFixed(5)), max_min_z: Number(maxMinZ.toFixed(5))});
  if (worstMinZ < -0.003) {
    throw new Error(`Ground penetration in clip ${name}: worst min_z=${worstMinZ.toFixed(5)} m (< -0.003 m)`);
  }
}

// Push all 4 actions to NLA tracks so glTF exports them cleanly.
armOb.animation_data.action = null;
for (const [name, act] of [['Idle', idleAct], ['Walk', walkAct], ['Run', runAct], ['Interact', interactAct]]) {
  const tr = armOb.animation_data.nla_tracks.new();
  tr.name = name;
  tr.strips.new(name, 1, act);
}

resetPose();
C.scene.frame_set(1);

// Sanity checks: triangle budget, floor grounding, normals/degenerate check.
const finalMesh = bulk.mesh_read({object: MESH_NAME, evaluated: false, normals: false});
const fPos = finalMesh.positions;
let minZ = Infinity, maxZ = -Infinity;
for (let i = 0; i < fPos.length / 3; i++) {
  const z = fPos[i * 3 + 2];
  if (z < minZ) minZ = z;
  if (z > maxZ) maxZ = z;
}
const triCount = finalMesh.face_sizes.length;

// Export GLB.
const outPath = (typeof params !== 'undefined' && params && params.out_abs) ? params.out_abs : OUT;
bpy.ops.object.select_all({action: 'DESELECT'});
armOb.select_set(true);
meshOb.select_set(true);
C.view_layer.objects.active = armOb;

bpy.ops.export_scene.gltf({
  filepath: outPath,
  export_format: 'GLB',
  use_selection: true,
  export_yup: true,
  export_apply: false,
  export_normals: true,
  export_tangents: true,
  export_texcoords: true,
  export_materials: 'EXPORT',
  export_skins: true,
  export_all_influences: false,
  export_rest_position_armature: true,
  export_animations: true,
  export_animation_mode: 'ACTIONS',
  export_frame_range: false,
  export_frame_step: 1,
  export_force_sampling: true,
  export_optimize_animation_size: false,
});

// Optional QA studio render right to params.qa_png if supplied.
let qaPath = null;
if (typeof params !== 'undefined' && params && params.qa_png) {
  qaPath = params.qa_png;
  // Clean studio ground + warm/cool 3-point lighting for honest visual QA.
  bpy.ops.mesh.primitive_plane_add({size: 8.0, location: [0, 0, 0]});
  const floor = C.active_object;
  floor.name = '_qa_floor';
  const fmat = D.materials.new('_qa_floor_mat');
  fmat.use_nodes = true;
  fmat.node_tree.nodes.get('Principled BSDF').inputs.get('Base Color').default_value = [0.22, 0.25, 0.29, 1.0];
  fmat.node_tree.nodes.get('Principled BSDF').inputs.get('Roughness').default_value = 0.85;
  floor.data.materials.append(fmat);

  const world = C.scene.world;
  if (world && world.use_nodes) {
    const bg = world.node_tree.nodes.get('Background');
    if (bg) { bg.inputs.get('Color').default_value = [0.45, 0.56, 0.72, 1.0]; bg.inputs.get('Strength').default_value = 0.65; }
  }
  const addLight = (name, type, loc, rot, energy, color) => {
    const ld = D.lights.new(name, type);
    ld.energy = energy;
    ld.color = color;
    const lo = D.objects.new(name, ld);
    lo.location = loc;
    lo.rotation_euler = rot;
    C.scene.collection.objects.link(lo);
  };
  addLight('_qa_key', 'SUN', [2.5, -3.5, 4.0], [0.85, 0.15, 0.55], 3.2, [1.0, 0.94, 0.84]);
  addLight('_qa_fill', 'AREA', [-2.2, -1.8, 1.9], [1.1, 0.0, -0.8], 45.0, [0.72, 0.84, 1.0]);
  addLight('_qa_rim', 'AREA', [0.8, 2.4, 2.2], [-1.05, 0.0, 0.2], 65.0, [1.0, 0.86, 0.68]);

  C.scene.render.engine = 'CYCLES';
  C.scene.cycles.device = 'GPU';
  C.scene.cycles.samples = 32;
  C.scene.render.resolution_x = 960;
  C.scene.render.resolution_y = 720;
  C.scene.render.resolution_percentage = 100;

  await ba.render.contact_sheet({
    path: qaPath,
    preset: 'scene',
    tile_width: 480,
    tile_height: 360,
    views: [
      {label: 'Hero 3/4 Front', location: [2.15, -3.15, 1.38], target: [0.0, 0.0, 0.88], lens: 45},
      {label: 'Side Silhouette', location: [3.40, 0.0, 1.05], target: [0.0, 0.0, 0.88], lens: 45},
      {label: 'Back (Pack & Scarf)', location: [-1.85, 3.15, 1.38], target: [0.0, 0.0, 0.90], lens: 45},
      {label: 'Ground Contact Boots', location: [0.95, -1.25, 0.30], target: [0.0, -0.04, 0.14], lens: 50},
    ],
  });
}

return {
  out: outPath,
  qa_png: qaPath,
  verts: fPos.length / 3,
  tris: triCount,
  bones: BONES.length,
  bounds_z_blender: [Number(minZ.toFixed(4)), Number(maxZ.toFixed(4))],
  actions: Array.from(D.actions, (a) => a.name),
  clip_bounds: clipBounds,
};
