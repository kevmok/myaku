// Baku recipe: assets/models/timber_arch.glb
// Multi-material courtyard cedar timber arch / gate lintel with forged dark iron straps.
// Two distinct materials:
//   0: cedar_timber (warm vertical/horizontal cedar grain, matte oiled wood ORM, subtle grain normal)
//   1: forged_iron  (dark hammered iron, high metallic ORM, peened normal)
// Span: x in [-1.8, 1.8] (3.6 m), bottom beam clearance y = 2.95 m, top y = 3.45 m, base/anchor y = 0.0.

import {
  MeshBuilder, allocPixels, buildPbrMaterial, canonicalizeAndTriangulate,
  clamp01, exportGlbWithTextures, fbm2, heightToNormal, lerp,
  makePackedImage, resetEmptyScene, setPixel, smoothstep,
} from './pbr_tex.js';

const NAME = 'TimberArch';
const OUT = 'assets/models/timber_arch.glb';
const CEDAR_TEX = 96;
const IRON_TEX = 64;

function makeCedarTextures() {
  const TEX = CEDAR_TEX;
  const albedo = allocPixels(TEX, TEX, 0, 0, 0, 1);
  const orm = allocPixels(TEX, TEX, 1, 0.72, 0, 1);
  const height = new Float32Array(TEX * TEX);

  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;

      // Elongated warm cedar wood grain along U.
      const warp = fbm2(u, v, 4, 3, 19) * 0.14;
      const ring = Math.sin((v * 14.0 + warp * 12.0) * Math.PI * 2.0) * 0.5 + 0.5;
      const fiber = fbm2(u * 1.0, v * 4.0, 8, 3, 83);
      const fine = fbm2(u * 2.0, v * 8.0, 16, 2, 167);
      const plankEdge = smoothstep(0.015, 0.04, Math.min(v * 2.0 % 1.0, 1.0 - (v * 2.0 % 1.0)));

      const tone = ring * 0.45 + fiber * 0.35 + fine * 0.20;
      const h = clamp01(lerp(0.25, 0.45 + tone * 0.42, plankEdge));
      height[y * TEX + x] = h;

      const r = lerp(0.18, 0.36 + tone * 0.22, plankEdge);
      const g = lerp(0.09, 0.19 + tone * 0.13, plankEdge);
      const b = lerp(0.05, 0.09 + tone * 0.07, plankEdge);
      setPixel(albedo, TEX, x, y, r, g, b, 1.0);

      const ao = clamp01(lerp(0.55, 0.88 + tone * 0.10, plankEdge));
      const rough = clamp01(lerp(0.88, 0.58 + (1.0 - tone) * 0.20, plankEdge));
      setPixel(orm, TEX, x, y, ao, rough, 0.0, 1.0);
    }
  }

  return {
    albedoImg: makePackedImage('timber_cedar_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('timber_cedar_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('timber_cedar_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 3.6, true), 'Non-Color'),
  };
}

function makeForgedIronTextures() {
  const TEX = IRON_TEX;
  const albedo = allocPixels(TEX, TEX, 0, 0, 0, 1);
  const orm = allocPixels(TEX, TEX, 1, 0.45, 0.92, 1);
  const height = new Float32Array(TEX * TEX);

  for (let y = 0; y < TEX; y++) {
    for (let x = 0; x < TEX; x++) {
      const u = (x + 0.5) / TEX;
      const v = (y + 0.5) / TEX;

      const hammer = fbm2(u, v, 8, 3, 401);
      const micro = fbm2(u, v, 24, 2, 521);
      const dent = Math.sin(hammer * Math.PI * 3.0) * 0.5 + 0.5;
      height[y * TEX + x] = clamp01(0.35 + dent * 0.42 + (micro - 0.5) * 0.18);

      const base = 0.09 + dent * 0.07 + (micro - 0.5) * 0.03;
      setPixel(albedo, TEX, x, y, base * 1.04, base * 1.00, base * 0.98, 1.0);

      const ao = clamp01(0.76 + dent * 0.22);
      const rough = clamp01(0.38 + (1.0 - dent) * 0.24 + (micro - 0.5) * 0.08);
      setPixel(orm, TEX, x, y, ao, rough, 0.92, 1.0);
    }
  }

  return {
    albedoImg: makePackedImage('arch_iron_albedo', TEX, TEX, albedo, 'sRGB'),
    ormImg: makePackedImage('arch_iron_orm', TEX, TEX, orm, 'Non-Color'),
    normalImg: makePackedImage('arch_iron_normal', TEX, TEX, heightToNormal(height, TEX, TEX, 3.8, true), 'Non-Color'),
  };
}

await resetEmptyScene();
const cedarTex = makeCedarTextures();
const ironTex = makeForgedIronTextures();

const cedarMat = buildPbrMaterial({
  name: 'timber_cedar',
  albedoImg: cedarTex.albedoImg,
  ormImg: cedarTex.ormImg,
  normalImg: cedarTex.normalImg,
  normalStrength: 1.0,
});
const ironMat = buildPbrMaterial({
  name: 'forged_iron',
  albedoImg: ironTex.albedoImg,
  ormImg: ironTex.ormImg,
  normalImg: ironTex.normalImg,
  normalStrength: 1.0,
});

const mb = new MeshBuilder();
// Material 0 = cedar timber, Material 1 = forged iron.
// Span: x in [-1.8, 1.8], clearance beneath main lintel z = 2.95 m (glTF y = 2.95 m), top z = 3.45 m.
const postX = 1.48;
const postHW = 0.13;
const postHD = 0.13;
// Side anchor timber posts resting strictly at z = 0.0 (glTF y = 0.0).
for (const side of [-1, 1]) {
  const cx = side * postX;
  mb.addBox(cx - postHW, cx + postHW, -postHD, postHD, 0.0, 2.95, 0, 0.6);
  // Forged iron anchor shoe collar at base
  mb.addBox(cx - postHW - 0.015, cx + postHW + 0.015, -postHD - 0.015, postHD + 0.015, 0.0, 0.22, 1, 1.2);
  // Iron strap collar near top of post
  mb.addBox(cx - postHW - 0.014, cx + postHW + 0.014, -postHD - 0.014, postHD + 0.014, 2.52, 2.66, 1, 1.2);
  // Stepped wood bracket pad under main beam
  mb.addBox(cx - 0.22, cx + 0.22, -0.16, 0.16, 2.86, 2.95, 0, 0.6);
  // Diagonal timber corbel brace meeting beam underside at z = 2.95
  const a = [cx - side * 0.11, 0.0, 2.38];
  const b = [cx - side * 0.62, 0.0, 2.96];
  mb.addBeam(a, b, 0.095, 0.095, 0, 0.7);
}

// Primary horizontal lintel beam: x in [-1.8, 1.8], z in [2.95, 3.24]
mb.addBox(-1.80, 1.80, -0.17, 0.17, 2.95, 3.24, 0, 0.55);
// Upper stepped tie beam / fascia cornice reaching z = 3.45
mb.addBox(-1.80, 1.80, -0.22, 0.22, 3.24, 3.37, 0, 0.55);
mb.addBox(-1.72, 1.72, -0.24, 0.24, 3.37, 3.45, 0, 0.55);

// Forged iron corner straps wrapping the lintel at both post junctions & center lantern mount
for (const x of [-postX, 0.0, postX]) {
  mb.addBox(x - 0.06, x + 0.06, -0.185, 0.185, 2.94, 3.25, 1, 1.4);
}
// Iron end caps framing the overhanging beam tips at x = +/- 1.8
mb.addBox(-1.80, -1.73, -0.185, 0.185, 2.95, 3.24, 1, 1.4);
mb.addBox(1.73, 1.80, -0.185, 0.185, 2.95, 3.24, 1, 1.4);
// Center lantern hanger ring lug protruding slightly below? No — keep clearance exactly 2.95 m!
// Put subtle flat iron plate flush at bottom z = 2.95 (thickness 0.01 inside beam range [2.95, 2.98]).
mb.addBox(-0.10, 0.10, -0.10, 0.10, 2.95, 2.97, 1, 1.5);

const ob = await mb.upload(NAME, [cedarMat, ironMat]);
await canonicalizeAndTriangulate(ob, false, true);

const outPath = (typeof params !== 'undefined' && params?.out) ? params.out : OUT;
const exp = await exportGlbWithTextures(outPath, [ob]);
return {
  out: exp.filepath,
  materials: ob.data.materials.length,
  polygons: ob.data.polygons.length,
  uv_layers: ob.data.uv_layers.length,
};
