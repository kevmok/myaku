// Baku recipe: assets/showcase/dungeon/dungeon_urn.glb
// Classic ARPG breakable clay relic urn (~0.48 m diameter x 0.72 m tall, resting cleanly at y = 0.0).
// Smooth-lathed ribbed dark stoneware/terracotta amphora (zero degenerate pole triangles!),
// flared pedestal foot, swelling ribbed belly, rolled rim, smooth lug handles, and aged crazed glaze.

import {
  addLatheClean, addTubePath, buildPbrMaterial, finalizeDungeonAsset,
  makeTerracottaGlazeTextures, MeshBuilder, resetEmptyScene,
} from './dungeon_tex.js';

const NAME = 'DungeonUrn';
const OUT = 'assets/showcase/dungeon/dungeon_urn.glb';

await resetEmptyScene();
const urnTex = makeTerracottaGlazeTextures(128, 'dungeon_urn_glaze');

const urnMat = buildPbrMaterial({
  name: 'dungeon_terracotta_glazed',
  albedoImg: urnTex.albedoImg,
  ormImg: urnTex.ormImg,
  normalImg: urnTex.normalImg,
  normalStrength: 1.05,
});

const mb = new MeshBuilder();
const profile = [
  [0.000, 0.000],
  [0.132, 0.000],
  [0.145, 0.025],
  [0.118, 0.062],
  [0.155, 0.125],
  [0.215, 0.220],
  [0.226, 0.245],
  [0.236, 0.305],
  [0.240, 0.355],
  [0.230, 0.395],
  [0.242, 0.415],
  [0.218, 0.440],
  [0.175, 0.505],
  [0.112, 0.568],
  [0.104, 0.625],
  [0.122, 0.662],
  [0.142, 0.702],
  [0.132, 0.720],
  [0.110, 0.715],
  [0.092, 0.670],
  [0.084, 0.590],
  [0.000, 0.585],
];
addLatheClean(mb, profile, 22, 0, 2.0, 1.0);

// Smoothly curving sculpted side lug handles
for (const side of [-1, 1]) {
  const handlePts = [
    [side * 0.188, 0, 0.460],
    [side * 0.235, 0, 0.495],
    [side * 0.252, 0, 0.545],
    [side * 0.242, 0, 0.595],
    [side * 0.195, 0, 0.635],
    [side * 0.114, 0, 0.642],
  ];
  addTubePath(mb, handlePts, [0.022, 0.020, 0.019, 0.019, 0.018, 0.020], 7, 0, 1.8, false, true);
}

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
return await finalizeDungeonAsset(NAME, mb, [urnMat], outPath, true, 55);
