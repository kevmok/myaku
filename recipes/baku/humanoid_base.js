// Baku recipe: assets/models/humanoid_base.glb
// Neutral athletic mannequin, 1.8 m tall with its soles at y = 0, facing +Z in glTF. One closed
// skin on the canonical 27-bone rig, one 512 px atlas, and two clips:
//   Idle               3 s loop: breathing and a slow weight shift over planted feet
//   ArticulationCheck  5 s tour of a deep crouch, an overhead twist and both sprint strides, for
//                      judging how the skin holds up at the ends of its range
//
// Reproduce from the repository root:
//   ba --session myaku-humanoid script recipes/baku/humanoid_base.js --root "$PWD"
//   ba --session myaku-humanoid script recipes/baku/humanoid_base.js --root "$PWD" --params '{"qa":".myaku/review/humanoid_base_qa.png","handQa":".myaku/review/humanoid_base_hand_qa.png"}'
//   ba --session myaku-humanoid session.shutdown
//
// params.dims takes any humanoidDimensions fields, params.out another path for the GLB.

import { Vector } from 'mathutils';
import { TAU, add, clamp01, cross, dot, fbm2, lerp, mix3, mul, norm, smoothstep, sub } from './cozy_kit.js';
import { bodyRegion, buildHumanoidBody } from './body_kit.js';
import { bindSkin, buildArmature, exportMyakuGlb, lerp3, plantFoot, rigPoser, skinStats } from './rig_standard.js';
import { surfaceAtlas } from './wardrobe_kit.js';

const args = typeof params === 'undefined' ? {} : params ?? {};
const OUT = args.out ?? 'assets/models/humanoid_base.glb';
const FPS = 30;

await ba.session.reset({ fps: FPS });
C.scene.render.fps = FPS;
C.scene.render.fps_base = 1;
for (const ob of Array.from(D.objects)) D.objects.remove(ob);
for (const action of Array.from(D.actions)) D.actions.remove(action);

const body = await buildHumanoidBody(args.dims ?? {}, { name: 'HumanoidBase' });
const { ob, dims, mesh, uvs } = body;
const { joints: J, unit: u } = dims;
const { euler, genus, pieces, open_edges, degenerate, min } = body.report;
if (euler !== 2 || genus !== 0 || pieces !== 1 || open_edges || degenerate || min[2] !== 0) {
  throw new Error(`HumanoidBase must be one closed genus-0 skin standing on z = 0: ${JSON.stringify(body.report)}`);
}

// ---------------------------------------------------------------------------------------------
// Material: matte clay with a fitted base layer and hairline rings at the joints. Everything is
// painted in 3D, so a stretched or pinched joint shows up as a bent line.
// ---------------------------------------------------------------------------------------------

const CLAY = [0.70, 0.66, 0.61];
const CLOTH = [0.115, 0.145, 0.185];
const TRIM = [0.86, 0.47, 0.20];

const region = bodyRegion(dims);

function paint(p, n) {
  const q = [Math.abs(p[0]), p[1], p[2]];
  const along = (a, b) => dot(sub(q, a), norm(sub(b, a)));
  const edge = (d, w = 0.0016) => smoothstep(-w, w, d);
  const line = (d, w) => 1 - smoothstep(w * 0.6, w * 1.5, Math.abs(d));
  const grain = fbm2(clamp01(p[0] * 0.5 + 0.5) + p[1], p[2] * 0.5, 48, 2, 71) - 0.5;
  const part = region(p), onArm = part === 'arm' || part === 'hand';

  // Shorts: waistband down to mid thigh, trimmed at both ends.
  const hem = along(J.hip, J.knee) - 0.46 * dot(sub(J.knee, J.hip), norm(sub(J.knee, J.hip)));
  const waist = dims.up(0.25) - p[2];
  const shorts = onArm ? 0 : edge(waist) * edge(-hem);
  const piping = onArm ? 0 : Math.max(line(hem + 0.007 * u, 0.0022 * u), line(waist - 0.024 * u, 0.0016 * u)) * shorts;

  // Joint rings.
  const rings = [
    onArm ? along(J.elbow, J.wrist) : 1, onArm ? along(J.wrist, J.knuckles) + 0.004 * u : 1,
    onArm ? 1 : along(J.knee, J.ankle), p[2] - dims.ankleHeight * 1.12,
    q[0] < 0.1 * u ? along(J.neck, J.head) - 0.012 * u : 1,
  ];
  const ring = Math.max(...rings.map((d) => line(d, 0.0019 * u))) * (1 - shorts);

  const weave = Math.sin(p[2] * 1900) * Math.sin((p[0] + p[1]) * 1900) * 0.5;
  let c = mul(mix3(CLAY, CLOTH, shorts), 1 + grain * 0.05);
  c = mix3(c, TRIM, piping);
  c = mix3(c, mul(CLAY, 0.42), ring);
  return {
    c,
    rough: lerp(0.58, 0.86, shorts) + grain * 0.05 + ring * 0.2,
    ao: 1 - 0.35 * ring - 0.12 * clamp01(-n[2]) * shorts,
    h: clamp01(0.5 + grain * 0.03 + shorts * (0.16 + weave * 0.05) + piping * 0.05 - ring * 0.30),
  };
}

const atlas = surfaceAtlas({ name: 'humanoid_base', size: 512, mesh, uvs, paint, bump: 1.6 });
ob.data.materials.append(atlas.material);

const rig = buildArmature('HumanoidBaseRig', body.bones);
await bindSkin(ob, rig, body.skin);

// ---------------------------------------------------------------------------------------------
// Clips
// ---------------------------------------------------------------------------------------------

const pose = rigPoser(rig);
const both = [['Left', 1], ['Right', -1]];

pose.clip('Idle', 90, (t) => {
  const a = t * TAU;
  const breath = 0.5 - 0.5 * Math.cos(a); // full at the middle of the loop
  const sway = Math.sin(a);
  pose.move('Hips', [0.013 * u * sway, 0.002 * u * Math.sin(2 * a), -0.008 * u - 0.002 * u * Math.cos(2 * a)]);
  pose.rotate('Hips', [0, 0.012 * sway, 0.010 * sway]);
  pose.rotate('Spine', [0.012 - 0.010 * breath, -0.012 * sway, -0.004 * sway]);
  pose.rotate('Chest', [-0.012 * breath, -0.006 * sway, -0.006 * sway]);
  pose.rotate('UpperChest', [-0.020 * breath, 0, 0]);
  pose.rotate('Neck', [0.018 * breath, 0.004 * sway, 0]);
  pose.rotate('Head', [0.020 * breath, 0.004 * sway, 0.020 * Math.sin(a - 0.6)]);
  for (const [side, s] of both) {
    // Arms hang closer to the body than the A-pose and ride the rib cage a beat behind the breath.
    const late = 0.5 - 0.5 * Math.cos(a - 0.45);
    pose.rotate(`${side}Shoulder`, [0, -s * 0.030 * breath, 0]);
    pose.rotate(`${side}UpperArm`, [-0.05, s * (0.30 - 0.018 * late), 0]);
    pose.rotate(`${side}LowerArm`, [-0.16 - 0.020 * late, s * 0.04, 0]);
    pose.rotate(`${side}Hand`, [-0.03, s * 0.05, 0]);
    plantFoot(pose, dims, side);
  }
});

// Ease in, hold and ease out: 0 outside [a, d], 1 inside [b, c].
const hold = (f, a, b, c, d) => smoothstep(a, b, f) * (1 - smoothstep(c, d, f));

pose.clip('ArticulationCheck', 150, (_, f) => {
  const crouch = hold(f, 3, 22, 32, 48);
  const reach = hold(f, 50, 70, 80, 96);
  const strides = [['Left', hold(f, 97, 111, 114, 126)], ['Right', hold(f, 121, 135, 138, 149)]];
  const run = clamp01(strides[0][1] + strides[1][1]);
  const lead = strides[0][1] - strides[1][1]; // +1 when the left knee drives

  const leg = J.hip[2] - J.ankle[2];
  pose.move('Hips', [0, (0.17 * crouch - 0.27 * run) * u, -0.56 * leg * crouch - 0.012 * u * reach + 0.005 * u * run]);
  pose.rotate('Hips', [0.42 * crouch + 0.16 * run, 0, 0.12 * reach - 0.16 * lead]);
  pose.rotate('Spine', [0.20 * crouch - 0.04 * reach + 0.06 * run, 0, 0.20 * reach + 0.10 * lead]);
  pose.rotate('Chest', [0.14 * crouch - 0.06 * reach + 0.04 * run, 0, 0.22 * reach + 0.12 * lead]);
  pose.rotate('UpperChest', [0.06 * crouch - 0.06 * reach, 0, 0.16 * reach + 0.10 * lead]);
  pose.rotate('Neck', [-0.24 * crouch - 0.05 * reach - 0.10 * run, 0, -0.14 * reach - 0.06 * lead]);
  pose.rotate('Head', [-0.30 * crouch - 0.10 * reach - 0.10 * run, 0, -0.16 * reach - 0.08 * lead]);

  for (const [side, s] of both) {
    // Arms: forward for balance, straight overhead, or pumping against the legs.
    const back = clamp01(s * lead), ahead = clamp01(-s * lead);
    pose.rotate(`${side}Shoulder`, [0, -s * (0.76 * reach + 0.06 * crouch), s * (0.22 * crouch + 0.20 * ahead - 0.18 * back)]);
    const upper = pose.total(`${side}Shoulder`);
    const rest = [s * dims.armDir[0], dims.armDir[1], dims.armDir[2]];
    const turned = (v) => [0, 1, 2].map((i) => dot(upper[i], v));
    let dir = turned(rest);
    dir = norm(lerp3(dir, norm([s * 0.16, -0.95, -0.12]), crouch));
    // Pass through the side on the way up, so the arm sweeps rather than cutting through the chest.
    dir = reach > 0 ? norm(add(mul(norm(lerp3(rest, [s, -0.25, 0.05], smoothstep(0, 0.5, reach))), 1 - smoothstep(0.4, 1, reach)), mul([s * 0.18, 0.02, 1], smoothstep(0.4, 1, reach)))) : dir;
    dir = norm(lerp3(dir, norm([s * 0.26, 0.86, -0.62]), back));
    dir = norm(lerp3(dir, norm([s * 0.16, -0.52, -0.80]), ahead));
    pose.aim(`${side}UpperArm`, dir, s * (0.5 * reach));
    const bend = 0.30 * crouch + 0.12 * reach + 1.45 * back + 1.55 * ahead;
    pose.rotate(`${side}LowerArm`, [-bend, 0, 0]);
    if (reach > 0) pose.turnLocal(`${side}LowerArm`, [-0.10 * reach, 0, 0]);
    pose.rotate(`${side}Hand`, [0.10 * crouch, 0, 0]);

    // Legs: planted throughout, except for the driving knee of each stride.
    const drive = side === 'Left' ? strides[0][1] : strides[1][1];
    const push = side === 'Left' ? strides[1][1] : strides[0][1];
    plantFoot(pose, dims, side, {
      heel: 0.72 * push + 0.55 * drive,
      offset: [0, -0.42 * u * drive, 0.44 * u * drive],
      pole: norm([s * lerp(0.10, 0.34, crouch), -1, 0.15 * drive]),
    });
  }
});
const clips = pose.finish();

// ---------------------------------------------------------------------------------------------
// Check the skinned soles, export, and optionally draw the review sheets
// ---------------------------------------------------------------------------------------------

const ground = [];
for (const { name, start, end } of clips) {
  for (const track of rig.animation_data.nla_tracks) track.mute = track.name !== name;
  let low = Infinity, high = -Infinity;
  for (let f = start; f <= end; f += 3) {
    C.scene.frame_set(f);
    const z = bulk.mesh_read({ object: ob.name, evaluated: true, normals: false }).positions;
    let min = Infinity;
    for (let i = 2; i < z.length; i += 3) min = Math.min(min, z[i]);
    low = Math.min(low, min);
    high = Math.max(high, min);
  }
  ground.push({ name, seconds: (end - start) / FPS, lowest: Number(low.toFixed(4)), highest: Number(high.toFixed(4)) });
  if (low < -0.006 || (name === 'Idle' && high > 0.002)) throw new Error(`${name} leaves the ground: ${low.toFixed(4)}..${high.toFixed(4)} m`);
}
for (const track of rig.animation_data.nla_tracks) track.mute = false;
pose.apply();
C.scene.frame_set(1);

const glb = exportMyakuGlb({ out: OUT, armature: rig, meshes: [ob] });

if (args.qa || args.handQa) {
  const views = [
    ['Front A-pose', null, [0, -4.6, 1.05], [0, 0, 0.90], 78],
    ['Side silhouette', null, [4.6, 0, 1.05], [0, 0, 0.90], 78],
    ['Back 3/4', null, [-2.7, 3.7, 1.35], [0, 0, 0.90], 78],
    ['Deep crouch', ['ArticulationCheck', 27], [2.9, -3.0, 1.10], [0, -0.16, 0.66], 86],
    ['Overhead twist', ['ArticulationCheck', 75], [1.6, -4.4, 1.35], [0, 0, 1.10], 62],
    ['Sprint stride', ['ArticulationCheck', 112], [4.3, -1.6, 1.05], [0, -0.20, 0.90], 72],
  ].map(([label, at, location, target, lens]) => ({ label, at, view: { location: mul(location, u), target: mul(target, u), lens } }));
  // Each hand square on to its palm and its back, and from below the fingertips. A bridge between
  // two fingers hides the background in at least one of them.
  const palm = norm(cross(dims.foreDir, [0, -1, 0])), middle = lerp3(J.wrist, J.fingertip, 0.58);
  const handViews = both.flatMap(([side, s]) => [
    ['back', mul(palm, -1), dims.foreDir], ['palm', palm, dims.foreDir], ['fingertips', norm(add(dims.foreDir, mul(palm, -0.35))), palm],
  ].map(([face, from, down]) => {
    const m = (v) => [v[0] * s, v[1], v[2]];
    return { label: `${side} ${face}`, at: null, view: { location: m(add(middle, mul(from, 0.32 * dims.hand / 0.19))), target: m(middle), lens: 46, up: m(mul(down, -1)) } };
  }));
  C.scene.render.engine = 'BLENDER_EEVEE';
  C.scene.eevee.taa_render_samples = 48;
  const world = D.worlds.new('qa');
  C.scene.world = world;
  world.use_nodes = true;
  world.node_tree.nodes.get('Background').inputs.get('Color').default_value = [0.33, 0.37, 0.42, 1];
  world.node_tree.nodes.get('Background').inputs.get('Strength').default_value = 0.7;
  const light = (name, at, energy, color, size) => {
    const data = D.lights.new(name, 'AREA');
    data.energy = energy;
    data.color = color;
    data.size = size;
    const lamp = D.objects.new(name, data);
    lamp.location = at;
    lamp.rotation_euler = Vector([-at[0], -at[1], 1 - at[2]]).to_track_quat('-Z', 'Y').to_euler();
    C.scene.collection.objects.link(lamp);
  };
  light('key', [2.4, -3.0, 3.4], 230, [1, 0.95, 0.88], 1.2);
  light('rim', [-2.6, 2.6, 2.8], 260, [0.82, 0.9, 1], 1.2);
  light('fill', [-3.0, -2.0, 1.4], 45, [0.8, 0.88, 1], 2.4);
  bpy.ops.mesh.primitive_plane_add({ size: 14, location: [0, 0, -0.0005] });
  const floor = D.materials.new('qa_floor');
  floor.use_nodes = true;
  floor.node_tree.nodes.get('Principled BSDF').inputs.get('Base Color').default_value = [0.20, 0.22, 0.25, 1];
  floor.node_tree.nodes.get('Principled BSDF').inputs.get('Roughness').default_value = 0.9;
  C.active_object.data.materials.append(floor);
  // Each clip starts on frame 1, so views of different clips are separate renders joined at the end.
  for (const [file, shots] of [[args.qa, views], [args.handQa, handViews]]) {
    if (!file) continue;
    const sheet = `${fs.stat('.').path}/${file}`, tiles = [];
    for (const { label, at, view } of shots) {
      for (const track of rig.animation_data.nla_tracks) track.mute = !at || track.name !== at[0];
      if (at) C.scene.frame_set(at[1]);
      else pose.apply();
      const path = sheet.replace(/\.png$/, `_${tiles.length + 1}.png`);
      await ba.render.frame({ path, width: 640, height: 800, view, attach: 'none' });
      tiles.push({ path, label });
    }
    await ba.render.contact_sheet({ path: sheet, images: tiles.map((t) => t.path), labels: tiles.map((t) => t.label), cols: 3, tile_width: 640, tile_height: 800 });
  }
}

return { ...glb, report: body.report, skin: skinStats(body.skin), texture_coverage: Number(atlas.coverage.toFixed(3)), bones: body.bones.length, ground };
