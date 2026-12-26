// Baku recipe: assets/models/pedestal.glb
// A 1.2 x 0.8 x 1.2 m (X x height x depth) stepped stone pedestal, centred at the origin:
// a plinth slab, a recessed column, a flared lip and a cap. Every hard edge gets a small chamfer
// so a directional sun draws a highlight line along each step.
// Reproduce from the repository root:
//   ba --session myaku-props script recipes/baku/pedestal.js --root "$PWD"
//   ba --session myaku-props session.shutdown
// Blender is Z-up (height on Z); export.glb writes Y-up.

import { canonicalize } from './canonical.js';

const NAME = 'Pedestal';
const OUT = 'assets/models/pedestal.glb';
const WIDTH_M = 1.2;
const HEIGHT_M = 0.8;
const PLINTH_M = 0.16;
const COLUMN_INSET_M = 0.11;
const COLUMN_M = 0.46;
const LIP_M = 0.06;
const LIP_FLARE = 1.12;
const CAP_M = HEIGHT_M - PLINTH_M - COLUMN_M - LIP_M;
const CHAMFER_M = 0.012;
const HARD_EDGE_DEG = 20;

await ba.session.reset({});
for (const ob of Array.from(D.objects)) D.objects.remove(ob);

bpy.ops.mesh.primitive_cube_add({size: 1, location: [0, 0, 0]});
const ob = C.active_object;
ob.name = NAME;
ob.data.name = NAME;

// The highest upward-facing face: the one the next step grows from.
function topFace() {
  let best = -1;
  let bestZ = -Infinity;
  Array.from(ob.data.polygons).forEach((p, i) => {
    if (p.normal[2] > 0.99 && p.center[2] > bestZ + 1e-6) {
      best = i;
      bestZ = p.center[2];
    }
  });
  if (best < 0) throw new Error('no upward face');
  return best;
}

await ba.mesh.bmesh_ops({object: NAME, ops: [
  {op: 'scale_verts', scale: [WIDTH_M, WIDTH_M, PLINTH_M]},
  {op: 'transform', translate: [0, 0, -HEIGHT_M / 2 + PLINTH_M / 2]},
]});
await ba.mesh.bmesh_ops({object: NAME, ops: [
  {op: 'inset', selection: {faces: [topFace()]}, thickness: COLUMN_INSET_M, depth: 0},
]});
await ba.mesh.bmesh_ops({object: NAME, ops: [
  {op: 'extrude', selection: {faces: [topFace()]}, offset: [0, 0, COLUMN_M]},
]});
await ba.mesh.bmesh_ops({object: NAME, ops: [
  {op: 'extrude', selection: {faces: [topFace()]}, offset: [0, 0, LIP_M]},
]});
// Flare the lip outward by widening the new top ring about the column axis.
const lipTop = topFace();
await ba.mesh.bmesh_ops({object: NAME, ops: [
  {op: 'scale_verts', selection: {faces: [lipTop]}, axis_mask: 'xy', scale: LIP_FLARE,
   center: [0, 0, ob.data.polygons[lipTop].center[2]]},
]});
await ba.mesh.bmesh_ops({object: NAME, ops: [
  {op: 'extrude', selection: {faces: [topFace()]}, offset: [0, 0, CAP_M]},
  {op: 'recalc_normals'},
]});

// Chamfer only the hard edges; the flat diagonal seams of the inset ring stay untouched.
const me = ob.data;
const edgeFaces = new Map();
for (const p of Array.from(me.polygons)) {
  for (const [a, b] of p.edge_keys) {
    const key = `${Math.min(a, b)}_${Math.max(a, b)}`;
    if (!edgeFaces.has(key)) edgeFaces.set(key, []);
    edgeFaces.get(key).push(p.normal);
  }
}
const cosHard = Math.cos((HARD_EDGE_DEG * Math.PI) / 180);
const hard = [];
Array.from(me.edges).forEach((e, i) => {
  const [a, b] = e.vertices;
  const ns = edgeFaces.get(`${Math.min(a, b)}_${Math.max(a, b)}`) || [];
  if (ns.length === 2) {
    const d = ns[0][0] * ns[1][0] + ns[0][1] * ns[1][1] + ns[0][2] * ns[1][2];
    if (d < cosHard) hard.push(i);
  }
});
await ba.mesh.bmesh_ops({object: NAME, ops: [
  {op: 'bevel', selection: {edges: hard}, offset: CHAMFER_M, segments: 1},
  {op: 'recalc_normals'},
]});

// Canonical topology, then fixed triangle splits: the exported .glb is byte-for-byte stable.
await bulk.mesh_upload({object: NAME, ...canonicalize(bulk.mesh_read({object: NAME, evaluated: false, normals: false}))});
await ba.mesh.bmesh_ops({object: NAME, ops: [
  {op: 'triangulate', quad_method: 'FIXED', ngon_method: 'EAR_CLIP'},
  {op: 'set_smooth_shading', smooth: false},
]});

bpy.ops.object.mode_set({mode: 'EDIT'});
bpy.ops.mesh.select_all({action: 'SELECT'});
bpy.ops.uv.smart_project({angle_limit: 1.15192, island_margin: 0.02, area_weight: 0.0});
bpy.ops.object.mode_set({mode: 'OBJECT'});

const mat = D.materials.new('pedestal_stone');
mat.use_nodes = true;
mat.use_backface_culling = true;
const bsdf = mat.node_tree.nodes.get('Principled BSDF');
bsdf.inputs.get('Base Color').default_value = [0.58, 0.56, 0.52, 1.0];
bsdf.inputs.get('Roughness').default_value = 0.7;
bsdf.inputs.get('Metallic').default_value = 0.0;
me.materials.append(mat);

const stats = await ba.export.glb({path: OUT, objects: [NAME]});
return {stats, hard_edges: hard.length, polygons: me.polygons.length, uv_layers: me.uv_layers.length};
