// Shared helper for the Myaku Baku prop recipes.
// Some bmesh operations (extrude, selective bevel) choose face loop start vertices in an order
// that varies between runs even when every position is identical. Canonicalizing the topology
// before triangulation and UV unwrapping makes each exported .glb byte-for-byte reproducible.

// Quantize to 1 micrometre so float noise below export precision cannot reorder vertices.
function q(v) {
  return Math.round(v * 1e6);
}

// Returns {positions, face_vertices, face_sizes} with vertices sorted by (x, y, z), each face's
// loop rotated to start at its lowest vertex (winding kept), and faces sorted by their loops.
export function canonicalize(mesh) {
  const pos = mesh.positions;
  const n = pos.length / 3;
  const order = Array.from({length: n}, (_, i) => i);
  order.sort((a, b) => {
    for (let k = 0; k < 3; k++) {
      const d = q(pos[a * 3 + k]) - q(pos[b * 3 + k]);
      if (d !== 0) return d;
    }
    return 0;
  });
  const remap = new Int32Array(n);
  const positions = new Float32Array(n * 3);
  order.forEach((old, i) => {
    remap[old] = i;
    positions.set([pos[old * 3], pos[old * 3 + 1], pos[old * 3 + 2]], i * 3);
  });

  const faces = [];
  let at = 0;
  for (const size of mesh.face_sizes) {
    const loop = Array.from(mesh.face_vertices.slice(at, at + size), (v) => remap[v]);
    at += size;
    let start = 0;
    for (let i = 1; i < loop.length; i++) if (loop[i] < loop[start]) start = i;
    faces.push(loop.slice(start).concat(loop.slice(0, start)));
  }
  faces.sort((a, b) => {
    const len = Math.min(a.length, b.length);
    for (let i = 0; i < len; i++) if (a[i] !== b[i]) return a[i] - b[i];
    return a.length - b.length;
  });

  return {
    positions,
    face_vertices: Int32Array.from(faces.flat()),
    face_sizes: Int32Array.from(faces.map((f) => f.length)),
  };
}
