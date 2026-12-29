// Shared rig building blocks for Myaku Baku recipes.
//
//   humanoidDimensions / humanoidBones  23 body bones named after pkg/motion/humanoid.blood
//                                       SLOT_NAMES (every one maps as `Exact`) plus 4 sockets
//   buildArmature                       any parent-first bone list: humanoid, creature, vehicle, prop
//   rigPoser                            FK, aim and two-bone IK authoring, keyed into NLA clips
//   capsuleSkin / smoothSkin / bindSkin smooth multi-bone weights, no Blender operators involved
//   smoothWeightsOnMesh                 the same smoother over an object's existing vertex groups
//   exportMyakuGlb                      skinned GLB with clean tangents and reproducible bytes
//
// Blender space throughout: metres, Z up, characters face -Y, their left is +X. The export turns
// that into glTF Y up, facing +Z.
//
// A bone is a plain object:
//   { name, parent, head, tail, roll?, radius?, capsules?: [{a, b, r}], deform? }
// `radius` (or `capsules`, for a bone whose flesh is not a tube around it) drives skinning. Radii
// are numbers or [at head, at tail]. Where two bones meet, give both the same radius: weights then
// halve exactly at the joint.
// Bones with `deform: false`, and any bone named *Socket*, never receive weights.

import { add, clamp01, cross, dot, lerp, mul, norm, smoothstep, sub, vlen } from './cozy_kit.js';

const DEG = Math.PI / 180;

// ---------------------------------------------------------------------------------------------
// Humanoid proportions and layout
// ---------------------------------------------------------------------------------------------

/// Body landmarks from plain numbers. Every field is optional and lengths are metres.
///   height 1.8        crown to floor
///   headRatio 7.5     body height in heads
///   headScale 1       head breadth and depth against its height
///   build 1           flesh thickness: 0.8 is lean, 1.25 is heavy
///   muscle 1          prominence of the muscle forms, 0 leaves plain tapered limbs
///   shoulderWidth     between the shoulder joints
///   hipWidth          between the hip joints
///   legRatio 0.525    hip joint height as a fraction of height
///   armLength         shoulder joint to wrist
///   waist, chest 1    torso girth multipliers
///   limbGirth 1       arm and leg girth multiplier
///   handScale, footScale 1
///   armAngle 34       degrees between the rest arm and straight down
///   toeOut 6          degrees
export function humanoidDimensions(params = {}) {
  const p = {
    height: 1.8, headRatio: 7.5, headScale: 1, build: 1, muscle: 1, legRatio: 0.525,
    waist: 1, chest: 1, limbGirth: 1, handScale: 1, footScale: 1, armAngle: 34, toeOut: 6,
    ...params,
  };
  const H = p.height;
  p.shoulderWidth = params.shoulderWidth ?? 0.21 * H;
  p.hipWidth = params.hipWidth ?? 0.1 * H;
  p.armLength = params.armLength ?? 0.33 * H;
  for (const [key, value] of Object.entries(p)) {
    if (!Number.isFinite(value) || value < 0) throw new Error(`humanoidDimensions: bad ${key}: ${value}`);
  }

  const head = H / p.headRatio;
  const hip = H * p.legRatio;
  const chin = H - head;
  const neckBase = chin - 0.035 * H;
  const torso = neckBase - hip;
  if (torso < 0.12 * H) throw new Error(`humanoidDimensions: no room for a torso (${torso.toFixed(3)} m)`);
  // Girth unit: 1 for the reference 1.8 m body, so section tables read in reference metres.
  const unit = H / 1.8;
  const foot = 0.268 * unit * p.footScale;
  const ankle = 0.082 * unit * lerp(1, p.footScale, 0.5);

  const up = (t) => hip + t * torso;
  const legX = p.hipWidth / 2;
  const J = {
    hips: [0, 0.006 * unit, up(0.02)],
    spine: [0, 0.012 * unit, up(0.21)],
    chest: [0, 0.014 * unit, up(0.43)],
    upperChest: [0, 0.018 * unit, up(0.67)],
    neck: [0, 0.022 * unit, up(0.975)],
    head: [0, 0.010 * unit, chin + 0.17 * head],
    crown: [0, 0.010 * unit, H],
  };

  const armDir = [Math.sin(p.armAngle * DEG), 0, -Math.cos(p.armAngle * DEG)];
  const shoulder = [p.shoulderWidth / 2, 0.012 * unit, up(0.895)];
  const elbow = add(shoulder, mul(armDir, 0.54 * p.armLength));
  // The forearm rests a little forward of the upper arm, which gives the elbow a hinge direction.
  const foreDir = norm(add(armDir, [0, -0.15, 0]));
  const wrist = add(elbow, mul(foreDir, 0.46 * p.armLength));
  const hand = 0.19 * unit * p.handScale;

  const ankleAt = [legX + 0.010 * unit, 0.020 * unit, ankle];
  const kneeZ = ankle + 0.485 * (hip - ankle);
  const footDir = [Math.sin(p.toeOut * DEG), -Math.cos(p.toeOut * DEG), 0];
  const heelToAnkle = 0.055 * unit * p.footScale;
  const ball = add([ankleAt[0], ankleAt[1], 0.022 * unit], mul(footDir, foot * 0.735 - heelToAnkle));
  Object.assign(J, {
    clavicle: [0.024 * unit, -0.002 * unit, up(0.90)],
    shoulder, elbow, wrist,
    knuckles: add(wrist, mul(foreDir, hand * 0.5)),
    fingertip: add(wrist, mul(foreDir, hand)),
    hip: [legX, 0.004 * unit, hip],
    knee: [legX + 0.004 * unit, -0.006 * unit, kneeZ],
    ankle: ankleAt,
    ball,
    toe: add([ankleAt[0], ankleAt[1], 0.016 * unit], mul(footDir, foot - heelToAnkle)),
  });

  return { ...p, head, chin, hip, neckBase, torso, unit, foot, hand, ankleHeight: ankle, heelToAnkle, armDir, foreDir, footDir, joints: J, up };
}

/// The canonical 27-bone humanoid for `dims`: 23 body bones then 4 sockets, parents first.
/// A hand socket sits in the grip with its +Y axis running out past the thumb, where a blade goes.
/// BackSocket and HeadSocket point up from the skin between the shoulder blades and the crown.
export function humanoidBones(dims) {
  const { joints: J, unit: u, build, limbGirth, headScale } = dims;
  const girth = u * lerp(1, build, 0.8);
  const limb = girth * limbGirth;
  const joint = {
    shoulder: 0.052 * limb, elbow: 0.041 * limb, wrist: 0.030 * u * lerp(1, dims.handScale, 0.5),
    hip: 0.085 * limb, knee: 0.056 * limb, ankle: 0.040 * u, ball: 0.040 * u * dims.footScale,
  };
  const bones = [
    { name: 'Root', parent: null, head: [0, 0, 0], tail: [0, 0, 0.12 * u], capsules: [] },
    {
      name: 'Hips', parent: 'Root', head: J.hips, tail: J.spine,
      capsules: [
        { a: add(J.hips, [0, 0, -0.05 * u]), b: J.spine, r: 0.135 * girth },
        { a: [-J.hip[0], 0.03 * u, J.hip[2] + 0.02 * u], b: [J.hip[0], 0.03 * u, J.hip[2] + 0.02 * u], r: 0.105 * girth },
      ],
    },
    { name: 'Spine', parent: 'Hips', head: J.spine, tail: J.chest, radius: 0.125 * girth },
    { name: 'Chest', parent: 'Spine', head: J.chest, tail: J.upperChest, radius: 0.135 * girth },
    {
      name: 'UpperChest', parent: 'Chest', head: J.upperChest, tail: J.neck,
      capsules: [
        { a: J.upperChest, b: lerp3(J.upperChest, J.neck, 0.72), r: 0.135 * girth },
        { a: [-0.075 * u, 0.02 * u, J.upperChest[2] + 0.02 * u], b: [0.075 * u, 0.02 * u, J.upperChest[2] + 0.02 * u], r: 0.115 * girth },
      ],
    },
    { name: 'Neck', parent: 'UpperChest', head: J.neck, tail: J.head, radius: 0.060 * girth },
    {
      name: 'Head', parent: 'Neck', head: J.head, tail: J.crown,
      capsules: [{ a: add(J.head, [0, -0.02 * u, 0.03 * dims.head]), b: add(J.crown, [0, 0, -0.42 * dims.head]), r: 0.40 * dims.head * headScale }],
    },
  ];
  const grip = lerp3(J.wrist, J.knuckles, 0.92);
  // Palms face the thighs, so the palm normal is the arm direction turned towards the body.
  const palm = norm(cross(dims.foreDir, [0, -1, 0]));
  for (const [side, s] of [['Left', 1], ['Right', -1]]) {
    const m = (v) => [v[0] * s, v[1], v[2]];
    bones.push(
      {
        name: `${side}Shoulder`, parent: 'UpperChest', head: m(J.clavicle), tail: m(J.shoulder),
        capsules: [
          { a: m(lerp3(J.clavicle, J.shoulder, 0.42)), b: m(lerp3(J.clavicle, J.shoulder, 0.94)), r: [0.060 * girth, joint.shoulder] },
          // The shoulder blade carries the armpit and the top of the lat, so a raised arm turns about
          // two joints there rather than swinging that flesh out from one.
          { a: m(add(J.shoulder, [-0.022 * girth, 0.018 * u, -0.030 * girth])), b: m(add(J.shoulder, [-0.022 * girth, 0.024 * u, -0.105 * girth])), r: [0.062 * girth, 0.052 * girth] },
        ],
      },
      { name: `${side}UpperArm`, parent: `${side}Shoulder`, head: m(J.shoulder), tail: m(J.elbow), radius: [joint.shoulder, joint.elbow] },
      { name: `${side}LowerArm`, parent: `${side}UpperArm`, head: m(J.elbow), tail: m(J.wrist), radius: [joint.elbow, joint.wrist] },
      {
        name: `${side}Hand`, parent: `${side}LowerArm`, head: m(J.wrist), tail: m(J.knuckles),
        capsules: [{ a: m(J.wrist), b: m(J.fingertip), r: [joint.wrist, 0.036 * u * dims.handScale] }],
      },
    );
  }
  for (const [side, s] of [['Left', 1], ['Right', -1]]) {
    const m = (v) => [v[0] * s, v[1], v[2]];
    bones.push(
      { name: `${side}UpperLeg`, parent: 'Hips', head: m(J.hip), tail: m(J.knee), radius: [joint.hip, joint.knee] },
      { name: `${side}LowerLeg`, parent: `${side}UpperLeg`, head: m(J.knee), tail: m(J.ankle), radius: [joint.knee, joint.ankle] },
      { name: `${side}Foot`, parent: `${side}LowerLeg`, head: m(J.ankle), tail: m(J.ball), radius: [joint.ankle, joint.ball] },
      { name: `${side}Toes`, parent: `${side}Foot`, head: m(J.ball), tail: m(J.toe), radius: joint.ball },
    );
  }
  for (const [name, parent, s] of [['HandSocketR', 'RightHand', -1], ['HandSocketL', 'LeftHand', 1]]) {
    const at = add(grip, mul(palm, 0.022 * u * dims.handScale));
    const head = [at[0] * s, at[1], at[2]];
    bones.push({ name, parent, head, tail: add(head, [0, -0.08 * u, 0]), deform: false });
  }
  const back = [0, J.upperChest[1] + 0.118 * girth, J.upperChest[2] + 0.02 * u];
  bones.push(
    { name: 'BackSocket', parent: 'UpperChest', head: back, tail: add(back, [0, 0, 0.08 * u]), deform: false },
    { name: 'HeadSocket', parent: 'Head', head: J.crown, tail: add(J.crown, [0, 0, 0.08 * u]), deform: false },
  );
  return bones;
}

export function lerp3(a, b, t) {
  return [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)];
}

export const isDeforming = (bone) => bone.deform !== false && !bone.name.includes('Socket');

// ---------------------------------------------------------------------------------------------
// Armature
// ---------------------------------------------------------------------------------------------

/// Create an armature from a parent-first bone list. The object transform stays at identity and is
/// never keyed, so joint matrices need no correction at import.
export function buildArmature(name, bones) {
  const seen = new Set();
  for (const b of bones) {
    if (seen.has(b.name)) throw new Error(`buildArmature: duplicate bone ${b.name}`);
    if (b.parent !== null && b.parent !== undefined && !seen.has(b.parent)) throw new Error(`buildArmature: ${b.name} precedes its parent ${b.parent}`);
    if (vlen(sub(b.tail, b.head)) < 1e-4) throw new Error(`buildArmature: ${b.name} has no length`);
    seen.add(b.name);
  }
  const data = D.armatures.new(name);
  const ob = D.objects.new(name, data);
  C.scene.collection.objects.link(ob);
  ob.location = [0, 0, 0];
  ob.rotation_euler = [0, 0, 0];
  ob.scale = [1, 1, 1];
  C.view_layer.objects.active = ob;
  ob.select_set(true);

  bpy.ops.object.mode_set({ mode: 'EDIT' });
  const made = new Map();
  for (const b of bones) {
    const eb = data.edit_bones.new(b.name);
    eb.head = b.head;
    eb.tail = b.tail;
    eb.roll = b.roll ?? 0;
    eb.use_connect = false;
    eb.use_deform = isDeforming(b);
    if (b.parent) eb.parent = made.get(b.parent);
    made.set(b.name, eb);
  }
  bpy.ops.object.mode_set({ mode: 'OBJECT' });
  return ob;
}

// ---------------------------------------------------------------------------------------------
// Posing
// ---------------------------------------------------------------------------------------------

const IDENTITY = [[1, 0, 0], [0, 1, 0], [0, 0, 1]];

const matMul = (a, b) => a.map((r) => [0, 1, 2].map((j) => r[0] * b[0][j] + r[1] * b[1][j] + r[2] * b[2][j]));
const transpose = (a) => [0, 1, 2].map((i) => [a[0][i], a[1][i], a[2][i]]);
const matVec = (a, v) => a.map((r) => dot(r, v));
const fromColumns = (x, y, z) => transpose([x, y, z]);

/// Rotation matrix for XYZ Euler angles in radians (X applied first).
export function eulerMatrix([x, y, z]) {
  const cx = Math.cos(x), sx = Math.sin(x), cy = Math.cos(y), sy = Math.sin(y), cz = Math.cos(z), sz = Math.sin(z);
  return [
    [cz * cy, cz * sy * sx - sz * cx, cz * sy * cx + sz * sx],
    [sz * cy, sz * sy * sx + cz * cx, sz * sy * cx - cz * sx],
    [-sy, cy * sx, cy * cx],
  ];
}

/// Rotation matrix for `angle` radians about a unit `axis`.
export function axisMatrix(axis, angle) {
  const [x, y, z] = axis, c = Math.cos(angle), s = Math.sin(angle), t = 1 - c;
  return [
    [t * x * x + c, t * x * y - s * z, t * x * z + s * y],
    [t * x * y + s * z, t * y * y + c, t * y * z - s * x],
    [t * x * z - s * y, t * y * z + s * x, t * z * z + c],
  ];
}

function quatMatrix([w, x, y, z]) {
  const n = Math.hypot(w, x, y, z) || 1;
  const angle = 2 * Math.atan2(Math.hypot(x, y, z), w);
  return angle === 0 ? IDENTITY : axisMatrix(norm([x / n, y / n, z / n]), angle);
}

function matrixQuat(m) {
  const t = m[0][0] + m[1][1] + m[2][2];
  let q;
  if (t > 0) q = [t + 1, m[2][1] - m[1][2], m[0][2] - m[2][0], m[1][0] - m[0][1]];
  else if (m[0][0] >= m[1][1] && m[0][0] >= m[2][2]) q = [m[2][1] - m[1][2], 1 + m[0][0] - m[1][1] - m[2][2], m[0][1] + m[1][0], m[0][2] + m[2][0]];
  else if (m[1][1] >= m[2][2]) q = [m[0][2] - m[2][0], m[0][1] + m[1][0], 1 + m[1][1] - m[0][0] - m[2][2], m[1][2] + m[2][1]];
  else q = [m[1][0] - m[0][1], m[0][2] + m[2][0], m[1][2] + m[2][1], 1 + m[2][2] - m[0][0] - m[1][1]];
  const n = Math.hypot(...q);
  return q.map((v) => v / n);
}

/// Shortest rotation taking unit vector a to unit vector b.
function arcMatrix(a, b) {
  const axis = cross(a, b), s = vlen(axis), c = dot(a, b);
  if (s < 1e-9) return c > 0 ? IDENTITY : axisMatrix(norm(cross(a, Math.abs(a[0]) < 0.9 ? [1, 0, 0] : [0, 1, 0])), Math.PI);
  return axisMatrix(mul(axis, 1 / s), Math.atan2(s, c));
}

/// Pose authoring for any armature made of rigid bones.
///
/// Rotations are given about the armature axes (X right-to-left, -Y forward, Z up) relative to the
/// parent, starting from rest. They are stored per bone, so nothing here depends on bone roll.
///   reset()                       back to rest
///   rotate(bone, [x, y, z])       Euler radians
///   quat(bone, [w, x, y, z])      the same as a quaternion
///   turnLocal(bone, [x, y, z])    Euler radians about the bone's own axes, +Y along the bone
///   move(bone, [x, y, z])         offset from rest in the parent's frame
///   aim(bone, dir, twist = 0)     point the bone along an armature-space direction, then twist
///   orient(bone, matrix)          set the total armature-space rotation from rest
///   reach(upper, lower, end, target, pole)  two-bone IK: put `end` at `target`, bending to `pole`
///   point(bone, rest?)            posed position of the bone's head, or of a rest-space point
///   apply() / key(frame)          write the pose to Blender / record it for the open clip
///   clip(name, frames, fn, start = 1)  key fn(t, frame) for t = 0..1 over `frames` intervals
///   finish()                      push every clip to its own NLA track and return to rest
export function rigPoser(armOb) {
  const bones = Array.from(armOb.data.bones, (b) => {
    const m = b.matrix_local;
    return {
      name: b.name,
      parent: b.parent ? b.parent.name : null,
      basis: [0, 1, 2].map((i) => [m[i][0], m[i][1], m[i][2]]),
      head: [m[0][3], m[1][3], m[2][3]],
      tail: [b.tail_local[0], b.tail_local[1], b.tail_local[2]],
    };
  });
  const byName = new Map(bones.map((b) => [b.name, b]));
  const pose = new Map();
  const clips = [];
  let open = null;
  let world = null;

  const get = (name) => {
    const b = byName.get(name);
    if (!b) throw new Error(`rigPoser: no bone named ${name}`);
    return b;
  };
  const set = (name, change) => {
    get(name);
    pose.set(name, { ...pose.get(name), ...change });
    world = null;
  };
  // Bones come parent first, so one pass gives each its total rotation from rest and its head.
  const solve = () => {
    if (world) return world;
    world = new Map();
    for (const b of bones) {
      const { turn, shift } = pose.get(b.name);
      const p = b.parent ? world.get(b.parent) : { turn: IDENTITY, head: [0, 0, 0], rest: [0, 0, 0] };
      world.set(b.name, {
        turn: matMul(p.turn, turn),
        head: add(p.head, matVec(p.turn, add(sub(b.head, p.rest), shift))),
        rest: b.head,
      });
    }
    return world;
  };
  const parentTurn = (b) => (b.parent ? solve().get(b.parent).turn : IDENTITY);

  const api = {
    bones: bones.map((b) => b.name),
    reset() {
      for (const b of bones) pose.set(b.name, { turn: IDENTITY, shift: [0, 0, 0] });
      world = null;
    },
    rotate: (name, euler) => set(name, { turn: eulerMatrix(euler) }),
    quat: (name, q) => set(name, { turn: quatMatrix(q) }),
    turnLocal(name, euler) {
      const { basis } = get(name);
      set(name, { turn: matMul(matMul(basis, eulerMatrix(euler)), transpose(basis)) });
    },
    move: (name, offset) => set(name, { shift: offset }),
    orient(name, total) {
      set(name, { turn: matMul(transpose(parentTurn(get(name))), total) });
    },
    aim(name, dir, twist = 0) {
      const b = get(name);
      const P = parentTurn(b);
      const along = norm(sub(b.tail, b.head));
      const local = norm(matVec(transpose(P), norm(dir)));
      set(name, { turn: matMul(arcMatrix(along, local), axisMatrix(along, twist)) });
    },
    reach(upper, lower, end, target, pole) {
      const U = get(upper), L = get(lower), E = get(end);
      const u0 = sub(L.head, U.head), l0 = sub(E.head, L.head);
      const a = vlen(u0), b = vlen(l0);
      const root = solve().get(upper).head;
      const to = sub(target, root);
      const span = Math.min(vlen(to), (a + b) * 0.9995);
      const dir = norm(to);
      const side = norm(sub(pole, mul(dir, dot(pole, dir))));
      const along = (a * a - b * b + span * span) / (2 * span);
      const knee = add(root, add(mul(dir, along), mul(side, Math.sqrt(Math.max(0, a * a - along * along)))));
      const tip = add(root, mul(dir, span));
      // Carry the rest hinge onto the solved one, so the bend never adds twist.
      const hinge = norm(cross(dir, side));
      let restHinge = cross(norm(u0), norm(l0));
      restHinge = vlen(restHinge) > 1e-3 ? mul(norm(restHinge), -1) : hinge;
      if (dot(restHinge, hinge) < 0) restHinge = mul(restHinge, -1);
      const frame = (d, h) => {
        const x = norm(d), z = norm(sub(h, mul(x, dot(h, x))));
        return fromColumns(x, cross(z, x), z);
      };
      const carry = (from, dirTo) => matMul(frame(dirTo, hinge), transpose(frame(from, restHinge)));
      api.orient(upper, carry(u0, sub(knee, root)));
      api.orient(lower, carry(l0, sub(tip, knee)));
      return vlen(to) - span;
    },
    point(name, rest) {
      const w = solve().get(get(name).name);
      return rest ? add(w.head, matVec(w.turn, sub(rest, w.rest))) : w.head;
    },
    total: (name) => solve().get(get(name).name).turn,
    apply() {
      for (const b of bones) {
        const { turn, shift } = pose.get(b.name);
        const inv = transpose(b.basis);
        const pb = armOb.pose.bones.get(b.name);
        pb.rotation_mode = 'QUATERNION';
        pb.rotation_quaternion = matrixQuat(matMul(matMul(inv, turn), b.basis));
        pb.location = matVec(inv, shift);
      }
      C.view_layer.update();
    },
    key(frame) {
      if (!open) throw new Error('rigPoser: key() outside clip()');
      for (const b of bones) {
        const { turn, shift } = pose.get(b.name);
        const inv = transpose(b.basis);
        let q = matrixQuat(matMul(matMul(inv, turn), b.basis));
        const track = open.tracks.get(b.name);
        const last = track[track.length - 1];
        if (last && q.reduce((s, v, i) => s + v * last.q[i], 0) < 0) q = q.map((v) => -v);
        track.push({ frame, q, loc: matVec(inv, shift) });
      }
    },
    clip(name, frames, fn, start = 1) {
      open = { name, start, frames, tracks: new Map(bones.map((b) => [b.name, []])) };
      for (let i = 0; i <= frames; i++) {
        api.reset();
        fn(i / frames, i);
        api.key(start + i);
      }
      const action = D.actions.new(name);
      action.use_fake_user = true;
      if (!armOb.animation_data) armOb.animation_data_create();
      armOb.animation_data.action = action;
      for (const b of bones) {
        const track = open.tracks.get(b.name);
        const path = `pose.bones["${b.name}"].`;
        const curve = (prop, index, value) => {
          const fc = action.fcurve_ensure_for_datablock(armOb, path + prop, { index });
          fc.keyframe_points.add(track.length);
          fc.keyframe_points.foreach_set('co', track.flatMap((k) => [k.frame, value(k)]));
          for (const kp of fc.keyframe_points) kp.interpolation = 'LINEAR';
          fc.update();
        };
        armOb.pose.bones.get(b.name).rotation_mode = 'QUATERNION';
        for (let i = 0; i < 4; i++) curve('rotation_quaternion', i, (k) => k.q[i]);
        if (track.some((k) => vlen(k.loc) > 1e-7)) for (let i = 0; i < 3; i++) curve('location', i, (k) => k.loc[i]);
      }
      armOb.animation_data.action = null;
      clips.push({ name, action, start, end: start + frames });
      open = null;
      api.reset();
      return action;
    },
    clips,
    finish() {
      for (const c of clips) {
        const track = armOb.animation_data.nla_tracks.new();
        track.name = c.name;
        track.strips.new(c.name, c.start, c.action);
      }
      api.reset();
      api.apply();
      return clips.map(({ name, start, end }) => ({ name, start, end }));
    },
  };
  api.reset();
  return api;
}

/// Stand a humanoid's foot on the ground whatever its hips do. `heel` lifts the heel in radians
/// about the ball of the foot while the toes stay flat, and `offset` moves the whole foot from its
/// rest place. Set the hips first: this solves the leg against them. Returns how far the foot fell
/// short of its mark, 0 when the leg could reach.
export function plantFoot(pose, dims, side, { heel = 0, offset = [0, 0, 0], pole = null } = {}) {
  const s = side === 'Left' ? 1 : -1;
  const m = (v) => [v[0] * s, v[1], v[2]];
  const ankle = m(dims.joints.ankle), ball = m(dims.joints.ball), forward = m(dims.footDir);
  const roll = axisMatrix(norm(cross(forward, [0, 0, -1])), heel);
  // Flesh ahead of the ball turns down with the foot a little, so ease it clear of the floor.
  const clear = [0, 0, 0.007 * dims.unit * dims.footScale * Math.sin(heel)];
  const at = add(add(add(ball, matVec(roll, sub(ankle, ball))), offset), clear);
  const short = pose.reach(`${side}UpperLeg`, `${side}LowerLeg`, `${side}Foot`, at, pole ?? add(mul(forward, 1), [s * 0.12, 0, 0]));
  pose.orient(`${side}Foot`, roll);
  pose.orient(`${side}Toes`, offset[2] > 1e-4 ? roll : IDENTITY);
  return short;
}

// ---------------------------------------------------------------------------------------------
// Skin weights
//
// A skin is { bones: [name], n, w: Float32Array(n * bones.length) }, one row per vertex.
// ---------------------------------------------------------------------------------------------

/// How far `p` is from segment ab, and where along it (0..1) the nearest point lies.
export function nearSegment(p, a, b) {
  const ab = sub(b, a);
  const l2 = dot(ab, ab);
  const t = l2 > 0 ? clamp01(dot(sub(p, a), ab) / l2) : 0;
  return { distance: vlen(sub(p, add(a, mul(ab, t)))), t };
}

/// Capsule weights for flat XYZ `positions`. Each bone pulls with (radius / distance)^falloff, which
/// halves at a joint whose bones agree on a radius and fades within about two radii of it. Three
/// masks keep flesh local:
///   hops       a bone only reaches vertices whose nearest bone is this close in the hierarchy
///   midline    a bone lying wholly on one side fades out across x = 0 over this many metres
///   masks      [{ bones: name | RegExp | [names], weight: (p) => 0..1 }] for anything else
export function capsuleSkin(positions, bones, { falloff = 4, hops = 3, midline = 0.02, masks = [], maxInfluences = 4 } = {}) {
  const used = bones.filter((b) => isDeforming(b) && (b.capsules ?? [0]).length);
  const B = used.length, n = positions.length / 3;
  const capsules = used.map((b) => (b.capsules ?? [{ a: b.head, b: b.tail, r: b.radius ?? 0.25 * vlen(sub(b.tail, b.head)) }])
    .map((c) => ({ ...c, r: Array.isArray(c.r) ? c.r : [c.r, c.r] })));
  const sides = capsules.map((list) => {
    const xs = list.flatMap((c) => [c.a[0], c.b[0]]);
    return xs.every((x) => x > 1e-3) ? 1 : xs.every((x) => x < -1e-3) ? -1 : 0;
  });
  const extra = used.map((b) => masks.filter(({ bones: m }) => (m instanceof RegExp ? m.test(b.name) : Array.isArray(m) ? m.includes(b.name) : m === b.name)));

  const chain = new Map(bones.map((b) => [b.name, b.parent ?? null]));
  const ancestors = (name) => {
    const out = [];
    for (let at = name; at; at = chain.get(at)) out.push(at);
    return out;
  };
  const lines = used.map((b) => ancestors(b.name));
  const near = lines.map((x) => lines.map((y) => {
    const i = x.findIndex((name) => y.includes(name));
    return i >= 0 && i + y.indexOf(x[i]) <= hops;
  }));

  const skin = { bones: used.map((b) => b.name), n, w: new Float32Array(n * B) };
  const row = new Float64Array(B);
  for (let v = 0; v < n; v++) {
    const p = [positions[v * 3], positions[v * 3 + 1], positions[v * 3 + 2]];
    let best = 0;
    for (let k = 0; k < B; k++) {
      let pull = 0;
      for (const c of capsules[k]) {
        const { distance, t } = nearSegment(p, c.a, c.b);
        pull = Math.max(pull, lerp(c.r[0], c.r[1], t) / Math.max(1e-4, distance));
      }
      let w = Math.pow(pull, falloff);
      if (sides[k] && midline > 0) w *= smoothstep(-midline, midline, p[0] * sides[k]);
      for (const m of extra[k]) w *= clamp01(m.weight(p));
      row[k] = w;
      if (w > row[best]) best = k;
    }
    for (let k = 0; k < B; k++) skin.w[v * B + k] = near[best][k] ? row[k] : 0;
  }
  return limitInfluences(skin, maxInfluences);
}

/// Keep the strongest `max` influences per vertex, drop traces and normalize each row to 1.
export function limitInfluences(skin, max = 4, trace = 0.002) {
  const B = skin.bones.length;
  for (let v = 0; v < skin.n; v++) {
    const at = v * B;
    let sum = 0;
    for (let k = 0; k < B; k++) sum += skin.w[at + k];
    if (!(sum > 0)) throw new Error(`limitInfluences: vertex ${v} has no influence`);
    const order = [];
    for (let k = 0; k < B; k++) if (skin.w[at + k] / sum >= trace) order.push(k);
    order.sort((a, b) => skin.w[at + b] - skin.w[at + a] || a - b);
    const kept = order.slice(0, max);
    const total = kept.reduce((s, k) => s + skin.w[at + k], 0);
    const values = kept.map((k) => skin.w[at + k] / total);
    for (let k = 0; k < B; k++) skin.w[at + k] = 0;
    kept.forEach((k, i) => { skin.w[at + k] = values[i]; });
  }
  return skin;
}

/// Vertex neighbours over mesh edges as { start, next } (compressed rows, sorted).
/// Vertices sharing a position count as one, so UV or material splits do not stop the smoothing.
export function vertexNeighbours(positions, faceVertices, faceSizes) {
  const n = positions.length / 3;
  const same = new Map(), id = new Int32Array(n);
  for (let v = 0; v < n; v++) {
    const key = [0, 1, 2].map((k) => Math.round(positions[v * 3 + k] * 1e6)).join();
    if (!same.has(key)) same.set(key, v);
    id[v] = same.get(key);
  }
  const sets = Array.from({ length: n }, () => new Set());
  let at = 0;
  for (const size of faceSizes) {
    for (let i = 0; i < size; i++) {
      const a = id[faceVertices[at + i]], b = id[faceVertices[at + ((i + 1) % size)]];
      if (a !== b) {
        sets[a].add(b);
        sets[b].add(a);
      }
    }
    at += size;
  }
  const start = new Int32Array(n + 1);
  const next = [];
  for (let v = 0; v < n; v++) {
    for (const u of Array.from(sets[id[v]]).sort((a, b) => a - b)) next.push(u);
    start[v + 1] = next.length;
  }
  return { start, next: Int32Array.from(next) };
}

/// Laplacian weight smoothing over mesh edges. `strength(v)` (0..1) can hold vertices still.
export function smoothSkin(skin, neighbours, { iterations = 3, factor = 0.5, strength = null, maxInfluences = 4 } = {}) {
  const B = skin.bones.length;
  let from = skin.w, to = new Float32Array(from.length);
  for (let pass = 0; pass < iterations; pass++) {
    for (let v = 0; v < skin.n; v++) {
      const s = neighbours.start[v], e = neighbours.start[v + 1];
      const f = e > s ? factor * (strength ? strength(v) : 1) : 0;
      for (let k = 0; k < B; k++) {
        let sum = 0;
        for (let i = s; i < e; i++) sum += from[neighbours.next[i] * B + k];
        to[v * B + k] = from[v * B + k] * (1 - f) + (f ? (f * sum) / (e - s) : 0);
      }
    }
    [from, to] = [to, from];
  }
  skin.w = from;
  return limitInfluences(skin, maxInfluences);
}

/// Average weights across x = 0, swapping Left and Right bone names. `mirror[v]` is the twin of v.
export function symmetrizeSkin(skin, mirror) {
  const B = skin.bones.length;
  const twin = skin.bones.map((b) => {
    const other = b.startsWith('Left') ? `Right${b.slice(4)}` : b.startsWith('Right') ? `Left${b.slice(5)}` : b;
    return skin.bones.indexOf(other);
  });
  const out = new Float32Array(skin.w.length);
  for (let v = 0; v < skin.n; v++) {
    for (let k = 0; k < B; k++) out[v * B + k] = 0.5 * (skin.w[v * B + k] + skin.w[mirror[v] * B + twin[k]]);
  }
  skin.w = out;
  return limitInfluences(skin);
}

/// Smooth an object's own vertex groups. Works headless, where vertex_group_smooth cannot run.
export async function smoothWeightsOnMesh(meshOb, options = {}) {
  const mesh = bulk.mesh_read({ object: meshOb.name, evaluated: false, normals: false });
  const bones = Array.from(meshOb.vertex_groups, (g) => g.name);
  const n = mesh.positions.length / 3;
  const skin = { bones, n, w: new Float32Array(n * bones.length) };
  const read = bulk.vertex_group_weights({ object: meshOb.name, groups: bones });
  bones.forEach((name, k) => {
    const list = read.groups.find((g) => g.name === name).weights;
    for (let v = 0; v < n; v++) skin.w[v * bones.length + k] = list[v];
  });
  smoothSkin(skin, vertexNeighbours(mesh.positions, mesh.face_vertices, mesh.face_sizes), options);
  await writeSkin(meshOb, skin);
  return skin;
}

async function writeSkin(meshOb, skin) {
  const B = skin.bones.length;
  await bulk.vertex_groups({
    object: meshOb.name,
    clear: true,
    groups: skin.bones.map((name, k) => {
      const weights = new Float32Array(skin.n);
      for (let v = 0; v < skin.n; v++) weights[v] = skin.w[v * B + k];
      return { name, weights };
    }),
  });
}

/// Write `skin` to the mesh and parent it to the armature. The preview deforms with dual
/// quaternions, which is how Myaku skins a rigid rig.
export async function bindSkin(meshOb, armOb, skin) {
  await writeSkin(meshOb, skin);
  meshOb.parent = armOb;
  const mod = meshOb.modifiers.new({ name: 'Armature', type: 'ARMATURE' });
  mod.object = armOb;
  mod.use_vertex_groups = true;
  mod.use_deform_preserve_volume = true;
  return mod;
}

/// Influence counts and the worst row sum, for recipe-side checks.
export function skinStats(skin) {
  const B = skin.bones.length;
  const counts = [0, 0, 0, 0, 0];
  let error = 0;
  for (let v = 0; v < skin.n; v++) {
    let sum = 0, used = 0;
    for (let k = 0; k < B; k++) {
      const w = skin.w[v * B + k];
      sum += w;
      if (w > 0) used++;
    }
    counts[used]++;
    error = Math.max(error, Math.abs(sum - 1));
  }
  return { influences: counts, multi: 1 - counts[1] / skin.n, sum_error: error };
}

// ---------------------------------------------------------------------------------------------
// Export
// ---------------------------------------------------------------------------------------------

/// Export armature, meshes and every NLA clip to `out` (relative to the script root) and clean it:
/// tangents become unit length and perpendicular to their normals, which Myaku's importer needs,
/// and -0 becomes 0, the one difference between otherwise identical exports.
export function exportMyakuGlb({ out, armature = null, meshes, animations = true }) {
  const path = `${fs.stat('.').path.replace(/\/$/, '')}/${out}`;
  const objects = armature ? [armature, ...meshes] : meshes;
  bpy.ops.object.select_all({ action: 'DESELECT' });
  for (const ob of objects) ob.select_set(true);
  C.view_layer.objects.active = objects[0];
  // Baku's exporter has no export_def_bones, which is just as well: sockets must reach the GLB.
  bpy.ops.export_scene.gltf({
    filepath: path,
    export_format: 'GLB',
    use_selection: true,
    export_yup: true,
    export_apply: false,
    export_normals: true,
    export_tangents: true,
    export_texcoords: true,
    export_materials: 'EXPORT',
    export_skins: Boolean(armature),
    export_all_influences: false,
    export_rest_position_armature: true,
    export_animations: Boolean(armature) && animations,
    export_animation_mode: 'ACTIONS',
    export_frame_range: false,
    export_frame_step: 1,
    export_force_sampling: true,
    // A track that never moves keeps only its first and last key. Those two hold the same pose and
    // the clip's full length.
    export_optimize_animation_size: true,
  });

  const file = fs.read_bytes(out);
  const bytes = new Uint8Array(file);
  const view = new DataView(bytes.buffer);
  const jsonLength = view.getUint32(12, true);
  const json = JSON.parse(new TextDecoder().decode(bytes.subarray(20, 20 + jsonLength)));
  const bin = 28 + jsonLength;
  const floats = (id) => {
    const a = json.accessors[id], bv = json.bufferViews[a.bufferView];
    const width = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4, MAT4: 16 }[a.type];
    if (a.componentType !== 5126) throw new Error(`exportMyakuGlb: accessor ${id} is not float`);
    if (bv.byteStride && bv.byteStride !== width * 4) throw new Error(`exportMyakuGlb: accessor ${id} is interleaved`);
    return { data: new Float32Array(bytes.buffer, bin + (bv.byteOffset ?? 0) + (a.byteOffset ?? 0), a.count * width), width };
  };

  let repaired = 0, triangles = 0, vertices = 0;
  for (const mesh of json.meshes) {
    for (const prim of mesh.primitives) {
      triangles += json.accessors[prim.indices].count / 3;
      vertices += json.accessors[prim.attributes.POSITION].count;
      const N = floats(prim.attributes.NORMAL).data;
      if (prim.attributes.TANGENT === undefined) throw new Error(`exportMyakuGlb: ${mesh.name} has no tangents, check its UVs`);
      const T = floats(prim.attributes.TANGENT).data;
      for (let i = 0; i * 4 < T.length; i++) {
        const normal = norm([N[i * 3], N[i * 3 + 1], N[i * 3 + 2]]);
        let t = [T[i * 4], T[i * 4 + 1], T[i * 4 + 2]];
        t = sub(t, mul(normal, dot(t, normal)));
        if (!(vlen(t) > 0.05)) {
          t = cross(Math.abs(normal[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0], normal);
          repaired++;
        }
        N.set(normal, i * 3);
        T.set([...norm(t), T[i * 4 + 3] < 0 ? -1 : 1], i * 4);
      }
    }
  }
  json.accessors.forEach((a, id) => {
    if (a.componentType !== 5126) return;
    const { data } = floats(id);
    for (let i = 0; i < data.length; i++) {
      if (!Number.isFinite(data[i])) throw new Error(`exportMyakuGlb: accessor ${id} holds ${data[i]}`);
      data[i] += 0;
    }
  });
  fs.write_bytes(out, bytes);
  return {
    out, path, bytes: bytes.length, triangles, vertices, repaired_tangents: repaired,
    joints: json.skins?.[0]?.joints.length ?? 0,
    clips: (json.animations ?? []).map((a) => a.name),
  };
}
