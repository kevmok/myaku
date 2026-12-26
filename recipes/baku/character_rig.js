// Baku recipe: assets/models/character_walker.glb
// Stylized low-poly articulated humanoid character (~1.75 m tall, feet planted at y = 0.0 in glTF Y-up)
// with a 14-bone topological skeleton, normalized vertex weights, single PBR material, UVs,
// tangents, and two looping 30-frame (1.0 s @ 30 fps) actions: `Idle` and `Walk`.
//
// Reproduce from the repository root:
//   ba --session myaku-char script recipes/baku/character_rig.js --root "$PWD"
//   ba --session myaku-char session.shutdown
//
// Blender is Z-up (character faces -Y); glTF export writes Y-up (character faces +Z).
// We export via bpy.ops.export_scene.gltf with export_animation_mode: 'ACTIONS' (and actions
// pushed to NLA tracks) because `ba export.glb` omits animations.

import { canonicalize } from './canonical.js';

const ARM_NAME = 'CharacterRig';
const MESH_NAME = 'CharacterWalker';
const OUT = 'assets/models/character_walker.glb';
const FPS = 30;
const FRAME_START = 1;
const FRAME_END = 31; // 30 intervals = 1.0 s looping cycle

await ba.session.reset({fps: FPS});
C.scene.render.fps = FPS;
C.scene.render.fps_base = 1.0;
C.scene.frame_start = FRAME_START;
C.scene.frame_end = FRAME_END;

for (const ob of Array.from(D.objects)) D.objects.remove(ob);
for (const act of Array.from(D.actions)) D.actions.remove(act);

// 1. Skeleton definition (14 bones, strictly parent-before-child topological order).
// Blender Z-up coordinates in metres. Facing -Y.
const BONES = [
  {name: 'Root',     parent: null,       head: [0.00, 0.00, 0.00], tail: [0.00, 0.00, 0.16]},
  {name: 'Pelvis',   parent: 'Root',     head: [0.00, 0.00, 0.90], tail: [0.00, 0.00, 1.04]},
  {name: 'Spine',    parent: 'Pelvis',   head: [0.00, 0.00, 1.04], tail: [0.00, 0.00, 1.44]},
  {name: 'Head',     parent: 'Spine',    head: [0.00, 0.00, 1.46], tail: [0.00, 0.00, 1.75]},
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

// Create Armature with identity object transform (never keyframe the Armature object itself).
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
  if (def.parent !== null) {
    eb.parent = boneMap.get(def.parent);
  }
  boneMap.set(def.name, eb);
}
bpy.ops.object.mode_set({mode: 'OBJECT'});

// 2. Build stylized closed chamfered body parts (one watertight manifold shell per segment).
// Each shell is canonicalized and triangulated before merging into the combined mesh so
// vertex ordering, normals, UVs, and tangents are deterministic across runs.
const PARTS = [
  // Pelvis / hips block
  {name: 'pelvis',    bone: 'Pelvis',   center: [0.00,  0.00,  0.96], size: [0.30, 0.19, 0.16], bevel: 0.020, taperTop: [1.02, 0.96]},
  // Torso / chest (wider at shoulders for a readable silhouette)
  {name: 'spine',     bone: 'Spine',    center: [0.00,  0.00,  1.24], size: [0.34, 0.20, 0.38], bevel: 0.028, taperTop: [1.18, 1.06]},
  // Stylized faceted head / helmet
  {name: 'head',      bone: 'Head',     center: [0.00, -0.01,  1.61], size: [0.22, 0.23, 0.26], bevel: 0.042, taperTop: [0.90, 0.92]},
  // Legs
  {name: 'thigh_l',   bone: 'ThighL',   center: [0.11,  0.00,  0.67], size: [0.13, 0.14, 0.38], bevel: 0.020, taperTop: [1.08, 1.05]},
  {name: 'shin_l',    bone: 'ShinL',    center: [0.11,  0.01,  0.27], size: [0.105, 0.115, 0.36], bevel: 0.016, taperTop: [1.08, 1.06]},
  // Foot sole strictly at z = 0.0 (height 0.09 -> center z = 0.045)
  {name: 'foot_l',    bone: 'FootL',    center: [0.11, -0.055, 0.045], size: [0.12, 0.24, 0.09], bevel: 0.012, taperTop: [0.92, 0.86]},
  {name: 'thigh_r',   bone: 'ThighR',   center: [-0.11,  0.00,  0.67], size: [0.13, 0.14, 0.38], bevel: 0.020, taperTop: [1.08, 1.05]},
  {name: 'shin_r',    bone: 'ShinR',    center: [-0.11,  0.01,  0.27], size: [0.105, 0.115, 0.36], bevel: 0.016, taperTop: [1.08, 1.06]},
  {name: 'foot_r',    bone: 'FootR',    center: [-0.11, -0.055, 0.045], size: [0.12, 0.24, 0.09], bevel: 0.012, taperTop: [0.92, 0.86]},
  // Arms
  {name: 'arm_l',     bone: 'ArmL',     center: [0.26,  0.00,  1.23], size: [0.10, 0.105, 0.29], bevel: 0.018, taperTop: [1.08, 1.08]},
  {name: 'forearm_l', bone: 'ForearmL', center: [0.26, -0.01,  0.93], size: [0.088, 0.092, 0.29], bevel: 0.016, taperTop: [1.05, 1.05]},
  {name: 'arm_r',     bone: 'ArmR',     center: [-0.26,  0.00,  1.23], size: [0.10, 0.105, 0.29], bevel: 0.018, taperTop: [1.08, 1.08]},
  {name: 'forearm_r', bone: 'ForearmR', center: [-0.26, -0.01,  0.93], size: [0.088, 0.092, 0.29], bevel: 0.016, taperTop: [1.05, 1.05]},
];

const allPositions = [];
const allFaceVertices = [];
const allFaceSizes = [];
const vertexWeights = []; // [{bone, w}, ...] parallel to vertices

let vertOffset = 0;

for (const part of PARTS) {
  bpy.ops.mesh.primitive_cube_add({size: 1.0, location: [0, 0, 0]});
  const tmp = C.active_object;
  tmp.name = `_tmp_${part.name}`;
  const [sx, sy, sz] = part.size;
  const [tx, ty] = part.taperTop;
  const [cx, cy, cz] = part.center;

  await ba.mesh.bmesh_ops({
    object: tmp.name,
    ops: [{op: 'scale_verts', scale: [sx, sy, sz]}],
  });

  // Taper top ring slightly for an expressive silhouette while keeping bottom flat (feet at z=0).
  const raw = bulk.mesh_read({object: tmp.name, evaluated: false, normals: false});
  const pos = new Float32Array(raw.positions);
  for (let i = 0; i < pos.length / 3; i++) {
    let x = pos[i * 3];
    let y = pos[i * 3 + 1];
    let z = pos[i * 3 + 2];
    if (z > 0) {
      x *= tx;
      y *= ty;
    }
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

  // Canonicalize + fixed triangulation per shell.
  const can = canonicalize(bulk.mesh_read({object: tmp.name, evaluated: false, normals: false}));
  await bulk.mesh_upload({object: tmp.name, ...can});
  await ba.mesh.bmesh_ops({
    object: tmp.name,
    ops: [{op: 'triangulate', quad_method: 'FIXED', ngon_method: 'EAR_CLIP'}],
  });

  const tri = bulk.mesh_read({object: tmp.name, evaluated: false, normals: false});
  const vCount = tri.positions.length / 3;

  // For FootL/FootR, clamp the sole strictly to z = 0.0 against floating noise.
  for (let i = 0; i < vCount; i++) {
    const x = tri.positions[i * 3];
    const y = tri.positions[i * 3 + 1];
    let z = tri.positions[i * 3 + 2];
    if ((part.name === 'foot_l' || part.name === 'foot_r') && z < 0.002) {
      z = 0.0;
    }
    allPositions.push(x, y, z);

    // Subtle smooth waist blend on lowest vertices of Spine so torso tilts organically.
    if (part.name === 'spine' && z < 1.075) {
      vertexWeights.push([[part.bone, 0.85], ['Pelvis', 0.15]]);
    } else {
      vertexWeights.push([[part.bone, 1.0]]);
    }
  }
  for (let i = 0; i < tri.face_vertices.length; i++) {
    allFaceVertices.push(tri.face_vertices[i] + vertOffset);
  }
  for (let i = 0; i < tri.face_sizes.length; i++) {
    allFaceSizes.push(tri.face_sizes[i]);
  }
  vertOffset += vCount;
  D.objects.remove(tmp, {do_unlink: true});
}

// Assemble the single character mesh object.
const meshData = D.meshes.new(MESH_NAME);
const meshOb = D.objects.new(MESH_NAME, meshData);
C.scene.collection.objects.link(meshOb);
await bulk.mesh_upload({
  object: MESH_NAME,
  positions: Float32Array.from(allPositions),
  face_vertices: Int32Array.from(allFaceVertices),
  face_sizes: Int32Array.from(allFaceSizes),
});

await ba.mesh.bmesh_ops({
  object: MESH_NAME,
  ops: [
    {op: 'recalc_normals'},
    {op: 'set_smooth_shading', smooth: false},
  ],
});

// Create clean UV layer via smart_project.
bpy.ops.object.select_all({action: 'DESELECT'});
meshOb.select_set(true);
C.view_layer.objects.active = meshOb;
bpy.ops.object.mode_set({mode: 'EDIT'});
bpy.ops.mesh.select_all({action: 'SELECT'});
bpy.ops.uv.smart_project({angle_limit: 1.15192, island_margin: 0.02, area_weight: 0.0});
bpy.ops.object.mode_set({mode: 'OBJECT'});

// Create single PBR material.
const mat = D.materials.new('character_slate');
mat.use_nodes = true;
mat.use_backface_culling = true;
const bsdf = mat.node_tree.nodes.get('Principled BSDF');
bsdf.inputs.get('Base Color').default_value = [0.24, 0.36, 0.48, 1.0];
bsdf.inputs.get('Roughness').default_value = 0.52;
bsdf.inputs.get('Metallic').default_value = 0.18;
meshData.materials.append(mat);

// Bind mesh to armature with vertex groups matching bone names 1:1.
for (const def of BONES) {
  meshOb.vertex_groups.new({name: def.name});
}
for (let vi = 0; vi < vertexWeights.length; vi++) {
  for (const [bname, w] of vertexWeights[vi]) {
    meshOb.vertex_groups.get(bname).add([vi], w, 'REPLACE');
  }
}

meshOb.parent = armOb;
const armMod = meshOb.modifiers.new({name: 'Armature', type: 'ARMATURE'});
armMod.object = armOb;
armMod.use_vertex_groups = true;

// 3. Helper to author looping actions on pose.bones ONLY (never keyframe Armature object).
// Converts intuitive Blender world-space XYZ Euler deltas (relative to rest) and world-space
// metre translations into each bone's local rest basis (`B^T * M_world * B`, `B^T * t_world`).
// That way bone roll and upward/downward/forward bone orientations never invert axes.
function rotMatXYZ(rx, ry, rz) {
  const cx = Math.cos(rx), sx = Math.sin(rx);
  const cy = Math.cos(ry), sy = Math.sin(ry);
  const cz = Math.cos(rz), sz = Math.sin(rz);
  // R = Rz * Ry * Rx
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
  return [
    [a[0][0], a[1][0], a[2][0]],
    [a[0][1], a[1][1], a[2][1]],
    [a[0][2], a[1][2], a[2][2]],
  ];
}

function mat3Vec(a, v) {
  return [
    a[0][0] * v[0] + a[0][1] * v[1] + a[0][2] * v[2],
    a[1][0] * v[0] + a[1][1] * v[1] + a[1][2] * v[2],
    a[2][0] * v[0] + a[2][1] * v[1] + a[2][2] * v[2],
  ];
}

// Returns [x, y, z, w] Blender quaternion from a 3x3 proper rotation matrix.
function mat3ToQuatWXYZ(m) {
  const trace = m[0][0] + m[1][1] + m[2][2];
  let w, x, y, z;
  if (trace > 0) {
    const s = Math.sqrt(trace + 1.0) * 2.0;
    w = 0.25 * s;
    x = (m[2][1] - m[1][2]) / s;
    y = (m[0][2] - m[2][0]) / s;
    z = (m[1][0] - m[0][1]) / s;
  } else if (m[0][0] > m[1][1] && m[0][0] > m[2][2]) {
    const s = Math.sqrt(1.0 + m[0][0] - m[1][1] - m[2][2]) * 2.0;
    w = (m[2][1] - m[1][2]) / s;
    x = 0.25 * s;
    y = (m[0][1] + m[1][0]) / s;
    z = (m[0][2] + m[2][0]) / s;
  } else if (m[1][1] > m[2][2]) {
    const s = Math.sqrt(1.0 + m[1][1] - m[0][0] - m[2][2]) * 2.0;
    w = (m[0][2] - m[2][0]) / s;
    x = (m[0][1] + m[1][0]) / s;
    y = 0.25 * s;
    z = (m[1][2] + m[2][1]) / s;
  } else {
    const s = Math.sqrt(1.0 + m[2][2] - m[0][0] - m[1][1]) * 2.0;
    w = (m[1][0] - m[0][1]) / s;
    x = (m[0][2] + m[2][0]) / s;
    y = (m[1][2] + m[2][1]) / s;
    z = 0.25 * s;
  }
  const n = Math.hypot(w, x, y, z) || 1.0;
  return [w / n, x / n, y / n, z / n];
}

// Cache each bone's rest 3x3 basis matrix (columns in armature/world space).
const boneBasis = new Map();
for (const def of BONES) {
  const b = armData.bones.get(def.name);
  const ml = b.matrix_local;
  const B = [
    [ml[0][0], ml[0][1], ml[0][2]],
    [ml[1][0], ml[1][1], ml[1][2]],
    [ml[2][0], ml[2][1], ml[2][2]],
  ];
  boneBasis.set(def.name, {B, Bt: mat3Transpose(B)});
}

function setBonePoseWorld(boneName, rotXYZ, locXYZ) {
  const pb = armOb.pose.bones.get(boneName);
  const {B, Bt} = boneBasis.get(boneName);
  pb.rotation_mode = 'QUATERNION';
  if (rotXYZ) {
    const Rw = rotMatXYZ(rotXYZ[0], rotXYZ[1], rotXYZ[2]);
    const Rl = mat3Mul(Bt, mat3Mul(Rw, B));
    pb.rotation_quaternion = mat3ToQuatWXYZ(Rl);
  } else {
    pb.rotation_quaternion = [1.0, 0.0, 0.0, 0.0];
  }
  if (locXYZ) {
    pb.location = mat3Vec(Bt, locXYZ);
  } else {
    pb.location = [0.0, 0.0, 0.0];
  }
}

function keyAllPoseBones(frame) {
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

// Create Idle action: subtle breathing on Spine/Head/Arms; Root, Pelvis, Legs, Feet stay strictly planted at z = 0.0.
const idleAction = D.actions.new('Idle');
idleAction.use_fake_user = true;
if (!armOb.animation_data) armOb.animation_data_create();
armOb.animation_data.action = idleAction;

const idleFrames = [1, 5, 9, 13, 16, 20, 24, 28, 31];
for (const f of idleFrames) {
  C.scene.frame_set(f);
  const phase = (f - FRAME_START) / (FRAME_END - FRAME_START);
  const s = Math.sin(phase * 2.0 * Math.PI);
  const lift = 0.010 * (0.5 - 0.5 * Math.cos(phase * 2.0 * Math.PI));
  resetPose();
  // Spine gentle breathing pitch & slight vertical rise; Pelvis/Legs/Feet remain locked so feet never leave z=0.0.
  setBonePoseWorld('Spine',    [0.030 * s, 0.0, 0.0], [0.0, 0.0, lift]);
  setBonePoseWorld('Head',     [-0.025 * s, 0.0, 0.025 * Math.sin(phase * 2.0 * Math.PI + 0.5)], null);
  setBonePoseWorld('ArmL',     [0.035 * s, -0.04 * (0.5 - 0.5 * Math.cos(phase * 2.0 * Math.PI)), 0.0], null);
  setBonePoseWorld('ArmR',     [0.035 * s,  0.04 * (0.5 - 0.5 * Math.cos(phase * 2.0 * Math.PI)), 0.0], null);
  setBonePoseWorld('ForearmL', [-0.16 - 0.03 * s, 0.0, 0.0], null);
  setBonePoseWorld('ForearmR', [-0.16 - 0.03 * s, 0.0, 0.0], null);
  keyAllPoseBones(f);
}

// Create Walk action: 30-frame (1.0 s @ 30 fps) opposing leg & arm swing with knee bend and ankle compensation.
// In Blender world space (Z-up, facing -Y):
//   - Thigh X rotation < 0 swings leg FORWARD (-Y); > 0 swings leg BACKWARD (+Y).
//   - Shin  X rotation > 0 bends knee BACKWARD (calf lifts toward +Y).
//   - Foot  X rotation opposes thigh+shin to keep sole flat in stance and clear ground in swing.
const walkAction = D.actions.new('Walk');
walkAction.use_fake_user = true;
armOb.animation_data.action = walkAction;

const THIGH_LEN = 0.42;
const SHIN_LEN = 0.38;
const FOOT_HEAD_Z = 0.08;

function walkLegPose(u) {
  // u in [0, 1):
  //   [0.0, 0.5]: stance (foot sweeps smoothly backward from forward contact to push-off)
  //   [0.5, 1.0]: swing  (knee bends and leg swings forward)
  const twoPi = 2.0 * Math.PI;
  const thigh = -0.44 * Math.cos(u * twoPi); // -0.44 (fwd) at u=0 -> +0.44 (back) at u=0.5 -> -0.44 at u=1
  let knee = 0.0;
  let foot = 0.0;
  if (u >= 0.5) {
    const sw = (u - 0.5) / 0.5;
    knee = 0.78 * Math.sin(sw * Math.PI);
    foot = -(thigh + knee * 0.65) + 0.14 * Math.sin(sw * Math.PI);
  } else {
    const st = u / 0.5;
    knee = 0.05 * Math.sin(st * Math.PI);
    foot = -(thigh + knee);
  }
  // Exact vertical drop of the ankle joint from hip relative to rest pose.
  const ankleZ = (0.88 - THIGH_LEN * Math.cos(thigh) - SHIN_LEN * Math.cos(thigh + knee));
  return {thigh, knee, foot, ankleZ};
}

for (let f = FRAME_START; f <= FRAME_END; f += 2) {
  C.scene.frame_set(f);
  const phase = (f - FRAME_START) / (FRAME_END - FRAME_START);
  const pL = walkLegPose(phase % 1.0);
  const pR = walkLegPose((phase + 0.5) % 1.0);
  const twoPi = 2.0 * Math.PI;

  resetPose();
  // Keep lowest ankle cleanly at rest height (~0.08 m) so the stance foot stays grounded near z = 0.0.
  const minAnkleZ = Math.min(pL.ankleZ, pR.ankleZ);
  const pelvisDz = FOOT_HEAD_Z - minAnkleZ;
  const yaw = 0.09 * Math.cos(phase * twoPi);
  setBonePoseWorld('Pelvis', [0.0, 0.0, yaw], [0.0, 0.0, pelvisDz]);
  // Counter-twist torso and add slight forward lean.
  setBonePoseWorld('Spine', [0.08, 0.0, -yaw * 1.4], null);
  setBonePoseWorld('Head', [-0.06, 0.0, yaw * 0.5], null);

  setBonePoseWorld('ThighL', [pL.thigh, 0.0, 0.0], null);
  setBonePoseWorld('ShinL',  [pL.knee,  0.0, 0.0], null);
  setBonePoseWorld('FootL',  [pL.foot,  0.0, 0.0], null);

  setBonePoseWorld('ThighR', [pR.thigh, 0.0, 0.0], null);
  setBonePoseWorld('ShinR',  [pR.knee,  0.0, 0.0], null);
  setBonePoseWorld('FootR',  [pR.foot,  0.0, 0.0], null);

  // Opposing arm swing (ArmL swings backward when ThighL swings forward).
  setBonePoseWorld('ArmL',     [0.44 * Math.cos(phase * twoPi), 0.0, 0.0], null);
  setBonePoseWorld('ForearmL', [-0.28 - 0.20 * Math.max(0.0, -Math.cos(phase * twoPi)), 0.0, 0.0], null);
  setBonePoseWorld('ArmR',     [-0.44 * Math.cos(phase * twoPi), 0.0, 0.0], null);
  setBonePoseWorld('ForearmR', [-0.28 - 0.20 * Math.max(0.0, Math.cos(phase * twoPi)), 0.0, 0.0], null);

  keyAllPoseBones(f);
}

// Push both actions to NLA tracks so export_scene.gltf cleanly emits both `Idle` and `Walk`.
armOb.animation_data.action = null;
const nlaIdle = armOb.animation_data.nla_tracks.new();
nlaIdle.name = 'Idle';
nlaIdle.strips.new('Idle', FRAME_START, idleAction);
const nlaWalk = armOb.animation_data.nla_tracks.new();
nlaWalk.name = 'Walk';
nlaWalk.strips.new('Walk', FRAME_START, walkAction);

// Verify evaluated foot positions across sample frames of Walk and Idle.
function sampleActionFeet(action, frames) {
  nlaIdle.mute = true;
  nlaWalk.mute = true;
  armOb.animation_data.action = action;
  const rows = [];
  for (const f of frames) {
    C.scene.frame_set(f);
    C.view_layer.update();
    const fl = armOb.pose.bones.get('FootL').head;
    const fr = armOb.pose.bones.get('FootR').head;
    rows.push({
      frame: f,
      footL: [Number(fl[0].toFixed(3)), Number(fl[1].toFixed(3)), Number(fl[2].toFixed(3))],
      footR: [Number(fr[0].toFixed(3)), Number(fr[1].toFixed(3)), Number(fr[2].toFixed(3))],
    });
  }
  armOb.animation_data.action = null;
  nlaIdle.mute = false;
  nlaWalk.mute = false;
  return rows;
}
const idleCheck = sampleActionFeet(idleAction, [1, 16, 31]);
const walkCheck = sampleActionFeet(walkAction, [1, 9, 16, 24, 31]);

// Reset pose to clean rest pose before exporting.
resetPose();
C.scene.frame_set(FRAME_START);

// 4. Geometry sanity check (degenerate triangles & non-manifold edges).
const finalMesh = bulk.mesh_read({object: MESH_NAME, evaluated: false, normals: false});
const fPos = finalMesh.positions;
const fIdx = finalMesh.face_vertices;
const fSz = finalMesh.face_sizes;
let degenTris = 0;
let triCount = 0;
const edgeCounts = new Map();
let at = 0;
let minZ = Infinity, maxZ = -Infinity;
for (let i = 0; i < fPos.length / 3; i++) {
  const z = fPos[i * 3 + 2];
  if (z < minZ) minZ = z;
  if (z > maxZ) maxZ = z;
}
for (let fi = 0; fi < fSz.length; fi++) {
  const sz = fSz[fi];
  if (sz !== 3) throw new Error(`expected triangles only, found face size ${sz}`);
  triCount++;
  const i0 = fIdx[at], i1 = fIdx[at + 1], i2 = fIdx[at + 2];
  at += sz;
  const ax = fPos[i1 * 3] - fPos[i0 * 3];
  const ay = fPos[i1 * 3 + 1] - fPos[i0 * 3 + 1];
  const az = fPos[i1 * 3 + 2] - fPos[i0 * 3 + 2];
  const bx = fPos[i2 * 3] - fPos[i0 * 3];
  const by = fPos[i2 * 3 + 1] - fPos[i0 * 3 + 1];
  const bz = fPos[i2 * 3 + 2] - fPos[i0 * 3 + 2];
  const cx = ay * bz - az * by;
  const cy = az * bx - ax * bz;
  const cz = ax * by - ay * bx;
  const area2 = Math.hypot(cx, cy, cz);
  if (area2 < 1e-8) degenTris++;
  const pairs = [[i0, i1], [i1, i2], [i2, i0]];
  for (const [u, v] of pairs) {
    const k = u < v ? `${u}_${v}` : `${v}_${u}`;
    edgeCounts.set(k, (edgeCounts.get(k) || 0) + 1);
  }
}
let nonManifoldEdges = 0;
for (const c of edgeCounts.values()) {
  if (c !== 2) nonManifoldEdges++;
}
if (degenTris > 0) throw new Error(`degenerate triangles found: ${degenTris}`);
if (nonManifoldEdges > 0) throw new Error(`non-manifold edges found: ${nonManifoldEdges}`);
if (triCount > 1500) throw new Error(`triangle budget exceeded: ${triCount}`);

// 5. Export GLB with skins, tangents, UVs, normals, and BOTH actions.
// Resolve OUT to absolute path via params.root if provided, else use OUT directly.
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

return {
  out: outPath,
  verts: fPos.length / 3,
  tris: triCount,
  bones: BONES.length,
  degen_tris: degenTris,
  non_manifold_edges: nonManifoldEdges,
  bounds_z_blender: [minZ, maxZ],
  actions: Array.from(D.actions, (a) => a.name),
  idle_feet: idleCheck,
  walk_feet: walkCheck,
};
