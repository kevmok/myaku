// Offline Baku authoring for the shared 14-bone character and explorer rig.
// Positions are metres in Blender's Z-up space, with forward along -Y.
import { clamp01 } from './pbr_tex.js';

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

export function bipedActions(armOb, bones, sole) {
  // Express model-axis rotations and translations in each bone's rest basis.
  const boneBasis = new Map();
  for (const def of bones) {
    const ml = armOb.data.bones.get(def.name).matrix_local;
    const B = [
      [ml[0][0], ml[0][1], ml[0][2]],
      [ml[1][0], ml[1][1], ml[1][2]],
      [ml[2][0], ml[2][1], ml[2][2]],
    ];
    boneBasis.set(def.name, {B, Bt: mat3Transpose(B)});
  }

  function setBoneRotation(name, rotation) {
    const pb = armOb.pose.bones.get(name);
    const {B, Bt} = boneBasis.get(name);
    pb.rotation_mode = 'QUATERNION';
    pb.rotation_quaternion = mat3ToQuatWXYZ(mat3Mul(Bt, mat3Mul(rotation, B)));
  }

  function setBonePoseWorld(name, rotXYZ, locXYZ) {
    setBoneRotation(name, rotMatXYZ(...rotXYZ));
    armOb.pose.bones.get(name).location = locXYZ ? mat3Vec(boneBasis.get(name).Bt, locXYZ) : [0.0, 0.0, 0.0];
  }

  function keyAll(frame) {
    for (const def of bones) {
      const pb = armOb.pose.bones.get(def.name);
      pb.keyframe_insert('rotation_quaternion', {frame, group: def.name});
      pb.keyframe_insert('location', {frame, group: def.name});
    }
  }

  function resetPose() {
    for (const def of bones) {
      const pb = armOb.pose.bones.get(def.name);
      pb.rotation_mode = 'QUATERNION';
      pb.rotation_quaternion = [1.0, 0.0, 0.0, 0.0];
      pb.location = [0.0, 0.0, 0.0];
    }
  }

  // Solve the two legs from a measured stride and the intended pelvis path.
  // The leading boot stays under its contact. The swinging boot clears the
  // ground by bending the knee, without lifting the whole character.
  const THIGH_LEN = 0.42;
  const SHIN_LEN = 0.38;
  const TAU = 2 * Math.PI;

  function ease(t) {
    const u = clamp01(t);
    return u * u * (3 - 2 * u);
  }

  function supportFoot(p, running) {
    // A cycle covers 1.36 m walking or 1.50 m running. Flat contact travels
    // backwards at exactly that speed. The toe becomes the pivot before lift.
    const stride = running ? 1.50 : 1.36;
    const release = running ? 0.27 : 0.49;
    const swing = clamp01((p - release) / (1 - release));
    const transfer = ease(swing);
    const push = running
      ? 0.56 * ease((p - 0.27) / 0.23) * (1 - ease((p - 0.51) / 0.30))
      : 0.6 * ease((p - 0.32) / 0.24) * (1 - ease((p - 0.58) / 0.2));
    const heel = (running ? 0.145 : 0.18) * ease((p - 0.78) / 0.11) * (1 - ease((p - 0.89) / 0.11));
    const pitch = push - heel;
    const pivot = pitch > 0 ? sole.toe : -sole.heel;
    const lift = running
      ? 0.145 * ease(swing / 0.40) * (1 - ease((swing - 0.40) / 0.60))
      : 0.052 * ease(swing / 0.44) * (1 - ease((swing - 0.44) / 0.56));
    const ankle = (running ? 0.213 : 0.25) + stride * (transfer - p);
    return {
      forward: ankle + pivot * (1 - Math.cos(pitch)) + 0.08 * Math.sin(pitch),
      height: 0.08 * Math.cos(pitch) + pivot * Math.sin(pitch) + lift,
      pitch,
    };
  }

  function placeLeg(side, p, running, pelvis, center) {
    const foot = supportFoot(p, running);
    const x = side === 'L' ? 0.11 : -0.11;
    // Work in the pelvis frame so the hips can shift and lead the step
    // without pulling the supporting foot sideways.
    const d = mat3Vec(mat3Transpose(pelvis),
      [x - center[0], -foot.forward, foot.height - center[2]]);
    d[0] -= x;
    d[2] += 0.02;
    const vertical = Math.hypot(d[0], d[2]);
    const length2 = vertical * vertical + d[1] * d[1];
    const cosine = (length2 - THIGH_LEN ** 2 - SHIN_LEN ** 2) / (2 * THIGH_LEN * SHIN_LEN);
    if (cosine > 1.0001) throw new Error(`Unreachable ${side} foot at ${p}, run=${running}, length=${Math.sqrt(length2)}`);
    const knee = Math.acos(Math.min(1, cosine));
    const bend = Math.atan2(d[1], vertical) - Math.atan2(SHIN_LEN * Math.sin(knee), THIGH_LEN + SHIN_LEN * Math.cos(knee));
    const thigh = rotMatXYZ(bend, Math.atan2(-d[0], -d[2]), 0);
    const shin = rotMatXYZ(knee, 0, 0);
    const lower = mat3Mul(mat3Mul(pelvis, thigh), shin);
    setBoneRotation('Thigh' + side, thigh);
    setBoneRotation('Shin' + side, shin);
    setBoneRotation('Foot' + side, mat3Mul(mat3Transpose(lower), rotMatXYZ(foot.pitch, 0, 0)));
  }

  function strideAction(name) {
    const running = name === 'Run';
    const frames = running ? 20 : 30;
    const action = D.actions.new(name);
    action.use_fake_user = true;
    armOb.animation_data.action = action;
    for (let f = 0; f <= frames; f++) {
      C.scene.frame_set(f + 1);
      resetPose();
      const phase = (f % frames) / frames;
      const turn = TAU * phase;
      const lead = Math.cos(turn + (running ? 0.48 : 0.0));
      const weight = Math.sin(turn + (running ? 0.54 : 0.24));
      // A walker rises over the supporting leg. A runner compresses under
      // load, then lifts into flight. Both curves close with matched velocity.
      const height = running
        ? 0.840 - 0.024 * Math.cos(2 * (turn - TAU * 0.15))
        : 0.847 + 0.031 * weight * weight;
      const center = [(running ? 0.010 : 0.019) * weight, 0, height];
      const yaw = -(running ? 0.105 : 0.069) * lead;
      const roll = -(running ? 0.012 : 0.021) * weight;
      const pelvis = rotMatXYZ(0, roll, yaw);
      setBonePoseWorld('Pelvis', [0, roll, yaw], [center[0], 0, height - 0.90]);
      setBonePoseWorld('Spine', [running ? 0.19 : 0.055, -0.72 * roll, -1.57 * yaw], null);
      setBonePoseWorld('Head', [running ? -0.16 : -0.043, -0.28 * roll, 0.50 * yaw], null);
      placeLeg('L', phase, running, pelvis, center);
      placeLeg('R', (phase + 0.5) % 1, running, pelvis, center);
      const swing = Math.cos(turn - 0.12);
      for (const [side, sign] of [['L', 1], ['R', -1]]) {
        const drive = sign * swing;
        const elbow = running ? -0.90 + 0.15 * drive : -0.26 + 0.10 * drive;
        setBonePoseWorld('Arm' + side, [(running ? 0.66 : 0.32) * drive, -sign * 0.035, 0], null);
        setBonePoseWorld('Forearm' + side, [elbow, 0, 0], null);
      }
      keyAll(f + 1);
    }
    return action;
  }

  return { resetPose, setBonePoseWorld, keyAll, strideAction };
}
