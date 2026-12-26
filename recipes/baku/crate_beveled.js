// Baku recipe: assets/models/crate_beveled.glb
// A 1.0 m beveled oak crate, centred at the origin: chamfered outer edges plus a recessed
// panel on every face, so a directional sun catches the bevels and the panel walls.
// Reproduce from the repository root:
//   ba --session myaku-props script recipes/baku/crate_beveled.js --root "$PWD"
//   ba --session myaku-props session.shutdown
// Blender is Z-up; export.glb writes Y-up. Flat shading keeps the low-poly facets crisp.

import { canonicalize } from './canonical.js';

const NAME = 'CrateBeveled';
const OUT = 'assets/models/crate_beveled.glb';
const EDGE_BEVEL_M = 0.04;
const FRAME_M = 0.06;
const PANEL_LIP_M = 0.018;
const PANEL_DEPTH_M = 0.035;

await ba.session.reset({});
for (const ob of Array.from(D.objects)) D.objects.remove(ob);

bpy.ops.mesh.primitive_cube_add({size: 1, location: [0, 0, 0]});
const ob = C.active_object;
ob.name = NAME;
ob.data.name = NAME;

// Chamfer all 12 outer edges, then on each of the six large faces leave a flat frame and
// sink a steep-walled panel inside it.
await ba.mesh.bmesh_ops({object: NAME, ops: [{op: 'bevel', offset: EDGE_BEVEL_M, segments: 2, profile: 0.5}]});
const panels = Array.from(ob.data.polygons)
  .map((p, i) => [i, p.area])
  .filter(([, area]) => area > 0.5)
  .map(([i]) => i);
if (panels.length !== 6) throw new Error(`expected 6 panel faces, found ${panels.length}`);
await ba.mesh.bmesh_ops({
  object: NAME,
  ops: [
    {op: 'inset', selection: {faces: panels}, individual: true, thickness: FRAME_M, depth: 0},
    {op: 'inset', selection: {faces: panels}, individual: true, thickness: PANEL_LIP_M, depth: -PANEL_DEPTH_M},
    {op: 'recalc_normals'},
  ],
});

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

const mat = D.materials.new('crate_oak');
mat.use_nodes = true;
mat.use_backface_culling = true;
const bsdf = mat.node_tree.nodes.get('Principled BSDF');
bsdf.inputs.get('Base Color').default_value = [0.42, 0.24, 0.11, 1.0];
bsdf.inputs.get('Roughness').default_value = 0.62;
bsdf.inputs.get('Metallic').default_value = 0.0;
ob.data.materials.append(mat);

const stats = await ba.export.glb({path: OUT, objects: [NAME]});
return {stats, polygons: ob.data.polygons.length, uv_layers: ob.data.uv_layers.length};
