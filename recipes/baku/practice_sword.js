// Baku recipe: assets/showcase/duel/practice_sword.glb
// Original stylized artisan shrine bokken (blunt wooden practice sword) for Myaku 0.3.
//
// Exact GLB Y-up contract (meters; Blender Z-up maps (x, y, z)_b -> (x, z, -y)_g):
//   - Grip centered at origin (0, 0, 0) for direct right-hand fist attachment
//   - Pommel bottom (kashira) strictly at y = -0.145 m
//   - Guard (tsuba) centered at y = +0.120 m (width 0.1185 m X, depth 0.0844 m Z)
//   - Blunt blade tip (kissaki) strictly at y = +0.875 m (1.020 m overall)
//   - Long blade along +Y, broad sides facing +Z / -Z, width 0.060 -> 0.045 m
//   - Subtle katana/bokken curve (sori) in XY plane (spine concave -X, edge convex +X)
//
// Portability & draw call budget:
//   - Single mesh object, single material, single primitive (1 draw call)
//   - Pure core glTF 2.0 (zero required or optional extensions)
//   - Embedded 512x512 procedural PBR atlas (sRGB Albedo, linear ORM, OpenGL Normal)
//   - Double-sided: false (closed manifold solids)
//
// Reproduce from repo root:
//   ba --session myaku-blade script recipes/baku/practice_sword.js --root "$PWD"
//   ba --session myaku-blade session.shutdown

import {
  Geo, TAU, add, brushedFn, clamp01, cross, fbm2, finishMesh, lacquerFn, lerp, mix3, mul, norm,
  smoothstep, sub,
} from './cozy_kit.js';
import {
  allocPixels, buildPbrMaterial, heightToNormal, makePackedImage, resetEmptyScene, setPixel,
} from './pbr_tex.js';

const MESH_NAME = 'PracticeSword';
const OUT = typeof params !== 'undefined' && params?.out
  ? params.out
  : 'assets/showcase/duel/practice_sword.glb';
const SAVE_BLEND = typeof params !== 'undefined' && params?.blend ? params.blend : null;

// Exact Y-up (Blender Z-up) landmarks in meters.
const Y_POMMEL = -0.145;
const Y_GRIP_START = -0.112;
const Y_FUCHI_START = 0.086;
const Y_GUARD_CENTER = 0.120;
const Y_GUARD_LO = 0.111;
const Y_GUARD_HI = 0.129;
const Y_HABAKI_LO = 0.133;
const Y_HABAKI_HI = 0.194;
const Y_FORTE_HI = 0.214;
const Y_YOKOTE = 0.778;
const Y_TIP = 0.875;

const TEX_W = 512;
const TEX_H = 512;

// Atlas UV regions (padded inside [0,1]^2 with CLAMP_TO_EDGE so mipmaps never bleed).
const UV = {
  bladeU0: 0.03,
  bladeU1: 0.47,
  bladeV0: 0.03,
  bladeV1: 0.97,
  vermilion: [0.54, 0.03, 0.96, 0.22],
  charcoal:  [0.54, 0.28, 0.96, 0.47],
  brass:     [0.54, 0.53, 0.96, 0.72],
  cord:      [0.54, 0.78, 0.96, 0.97],
};

function rectUv(rect, u, v) {
  return [lerp(rect[0], rect[2], clamp01(u)), lerp(rect[1], rect[3], clamp01(v))];
}

// Convert GLB Y-up coordinates (x, y, z) to Blender Z-up coordinates (x, -z, y).
function g2b(x, y, z) {
  return [x, -z, y];
}

// Procedural 512x512 PBR atlas combining:
//   - Left half: continuous wooden blade strip (dark walnut spine inlay -> hairline brass trim ->
//     satin pale honey shirokashi oak -> bright cream-honey blunt striking edge)
//   - Right half: vermilion shrine lacquer, charcoal-indigo lacquer, brushed antique brass,
//     woven charcoal-indigo tsuka-ito silk cord
function buildSwordAtlasMaterial() {
  const albedo = allocPixels(TEX_W, TEX_H, 0.5, 0.4, 0.3, 1.0);
  const orm = allocPixels(TEX_W, TEX_H, 1.0, 0.5, 0.0, 1.0);
  const height = new Float32Array(TEX_W * TEX_H);

  const vermFn = lacquerFn({
    base: [0.84, 0.125, 0.055],
    rough: 0.20,
    seed: 701,
    wear: 0.08,
    wearColor: [0.54, 0.075, 0.04],
  });
  const charFn = lacquerFn({
    base: [0.058, 0.056, 0.074],
    rough: 0.19,
    seed: 709,
    wear: 0.06,
    wearColor: [0.11, 0.10, 0.13],
  });
  const brassFn = (u, v) => {
    const streak = fbm2(u, (v * 6) % 1, 2, 2, 719);
    const fine = fbm2(u, (v * 14) % 1, 4, 2, 727);
    const t = streak * 0.65 + fine * 0.35;
    const c = mul([0.93, 0.68, 0.28], 0.90 + t * 0.16);
    return {
      c,
      ao: 0.95 + t * 0.05,
      rough: clamp01(0.21 + (t - 0.5) * 0.09),
      metal: 1.0,
      // Subtle satin brushing (no heavy horizontal corrugation on small collars/rims).
      h: 0.50 + (t - 0.5) * 0.045,
    };
  };

  for (let py = 0; py < TEX_H; py++) {
    const v = (py + 0.5) / TEX_H;
    for (let px = 0; px < TEX_W; px++) {
      const u = (px + 0.5) / TEX_W;
      let s;

      if (u < 0.50) {
        // Blade strip: local su in [0, 1] from spine back center to blunt edge center.
        const su = clamp01((u - UV.bladeU0) / (UV.bladeU1 - UV.bladeU0));
        const sv = clamp01((v - UV.bladeV0) / (UV.bladeV1 - UV.bladeV0));

        // Flowing cathedral wood grain elongated cleanly along sv (blade length).
        const warp = fbm2(su * 0.6 + 0.1, sv * 0.28, 4, 3, 733) * 0.42;
        const longFiber = fbm2(su, (sv * 0.5) % 1, 10, 3, 743);
        const finePore = fbm2(su, (sv * 0.8) % 1, 24, 2, 751);
        const ringCoord = su * 6.0 + Math.sin(sv * Math.PI * 2.4) * 0.42 + warp * 2.2;
        const rings = Math.pow(Math.sin(ringCoord * TAU) * 0.5 + 0.5, 1.45);
        const grain = clamp01(0.14 + rings * 0.42 + longFiber * 0.30 + finePore * 0.14);

        // Rich satin pale-honey shirokashi oak base (stays warm and legible against bright sky).
        const honeyDark = [0.50, 0.30, 0.13];
        const honeyLight = [0.79, 0.55, 0.27];
        let c = mix3(honeyDark, honeyLight, grain);
        let rough = lerp(0.46, 0.30, grain);
        let metal = 0.0;
        let ao = 0.88 + grain * 0.12;
        let h = 0.46 + (rings - 0.5) * 0.11 + (finePore - 0.5) * 0.09;

        // Subtle burnished bright honey-ivory striking edge (ha) with a soft wavy temper rhythm.
        const temperWave = Math.sin(sv * TAU * 5.5 + warp * 1.8) * 0.015
          + Math.sin(sv * TAU * 13.0) * 0.005;
        const edgeMask = smoothstep(0.66 + temperWave, 0.725 + temperWave, su);
        const edgeWood = mix3([0.78, 0.62, 0.35], [0.92, 0.80, 0.54], clamp01(grain * 0.65 + 0.35));
        const edgeBurnLine = smoothstep(0.028, 0.0, Math.abs(su - (0.695 + temperWave)));
        c = mix3(c, edgeWood, edgeMask);
        c = mix3(c, [0.96, 0.88, 0.66], edgeBurnLine * 0.36);
        rough = lerp(rough, 0.24, edgeMask);
        h += edgeMask * 0.035;

        // Crisp subtle highlight along shinogi ridge line (su ~ 0.44).
        const shinogiHi = smoothstep(0.026, 0.0, Math.abs(su - 0.44));
        const shinogiShade = smoothstep(0.045, 0.0, su - 0.44) * (su > 0.44 ? 1.0 : 0.0);
        c = mix3(c, [0.93, 0.78, 0.48], shinogiHi * 0.32);
        c = mul(c, 1.0 - shinogiShade * 0.08);
        rough = lerp(rough, 0.26, shinogiHi * 0.5);

        // Kissaki yokote boundary sheen (sv ~ 0.87).
        const yokoteLine = smoothstep(0.012, 0.0, Math.abs(sv - 0.870));
        const tipZone = smoothstep(0.862, 0.885, sv);
        c = mix3(c, [0.90, 0.77, 0.50], tipZone * 0.24);
        c = mix3(c, [0.97, 0.89, 0.68], yokoteLine * 0.26 * (su > 0.29 ? 1.0 : 0.0));
        rough = lerp(rough, 0.25, tipZone * 0.4);

        // Hairline antique-brass inlay border separating dark spine inlay from honey wood.
        const brassBand = smoothstep(0.258, 0.266, su) * smoothstep(0.296, 0.288, su);
        const seamDark = smoothstep(0.016, 0.0, Math.abs(su - 0.256))
          + smoothstep(0.015, 0.0, Math.abs(su - 0.298));

        // Dark smoked-walnut / ebony spine inlay (mune) wrapping the back (-X) side.
        // Bold silhouette read against pale sky while retaining warm artisan wood grain.
        const spineMask = smoothstep(0.264, 0.252, su);
        const walnutDark = [0.048, 0.030, 0.025];
        const walnutLight = [0.145, 0.088, 0.060];
        const walnutCol = mix3(walnutDark, walnutLight, clamp01(grain * 0.72 + 0.12));
        c = mix3(c, walnutCol, spineMask);
        rough = lerp(rough, lerp(0.40, 0.26, grain), spineMask);
        h = lerp(h, 0.52 + (rings - 0.5) * 0.08, spineMask);

        // Dark recessed inlay groove & hairline brass pin-stripe.
        c = mul(c, 1.0 - clamp01(seamDark) * 0.48);
        ao *= 1.0 - clamp01(seamDark) * 0.28;
        h -= clamp01(seamDark) * 0.12;

        if (brassBand > 0.001) {
          const bStreak = fbm2(su * 6.0, sv * 2.0, 6, 2, 761);
          c = mix3(c, mul([0.96, 0.73, 0.32], 0.92 + bStreak * 0.16), brassBand);
          rough = lerp(rough, 0.20, brassBand);
          metal = lerp(metal, 1.0, brassBand);
          h = lerp(h, 0.55, brassBand);
        }

        // Subtle base AO just above the collar (sv near 0).
        const baseAo = lerp(0.70, 1.0, smoothstep(0.0, 0.06, sv));
        // Clean warm cream-ivory blunt edge nose (readable even against pale sky).
        const tipEdge = smoothstep(0.955, 1.0, su);
        c = mix3(c, [0.94, 0.84, 0.58], tipEdge * 0.28);

        s = { c, ao: ao * baseAo, rough, metal, h };
      } else if (v < 0.25) {
        // Vermilion shrine lacquer swatch.
        const lu = clamp01((u - UV.vermilion[0]) / (UV.vermilion[2] - UV.vermilion[0]));
        const lv = clamp01((v - UV.vermilion[1]) / (UV.vermilion[3] - UV.vermilion[1]));
        s = vermFn(lu, lv);
      } else if (v < 0.50) {
        // Deep charcoal-indigo lacquer swatch.
        const lu = clamp01((u - UV.charcoal[0]) / (UV.charcoal[2] - UV.charcoal[0]));
        const lv = clamp01((v - UV.charcoal[1]) / (UV.charcoal[3] - UV.charcoal[1]));
        s = charFn(lu, lv);
      } else if (v < 0.75) {
        // Brushed antique brass swatch.
        const lu = clamp01((u - UV.brass[0]) / (UV.brass[2] - UV.brass[0]));
        const lv = clamp01((v - UV.brass[1]) / (UV.brass[3] - UV.brass[1]));
        s = brassFn(lu, lv);
      } else {
        // Woven charcoal-indigo tsuka-ito silk braid swatch.
        const lu = clamp01((u - UV.cord[0]) / (UV.cord[2] - UV.cord[0]));
        const lv = clamp01((v - UV.cord[1]) / (UV.cord[3] - UV.cord[1]));
        const diagA = Math.sin((lu * 18.0 + lv * 10.0) * TAU) * 0.5 + 0.5;
        const diagB = Math.sin((lu * 18.0 - lv * 10.0) * TAU) * 0.5 + 0.5;
        const weave = diagA * 0.55 + diagB * 0.45;
        const fuzz = fbm2(lu, lv, 16, 2, 773);
        const shade = 0.74 + weave * 0.34 + (fuzz - 0.5) * 0.14;
        const base = [0.10, 0.118, 0.175];
        s = {
          c: mul(base, shade),
          ao: 0.70 + weave * 0.30,
          rough: lerp(0.90, 0.76, weave),
          metal: 0.0,
          h: 0.34 + weave * 0.36 + (fuzz - 0.5) * 0.08,
        };
      }

      setPixel(albedo, TEX_W, px, py, s.c[0], s.c[1], s.c[2], 1.0);
      setPixel(orm, TEX_W, px, py, s.ao ?? 1.0, s.rough ?? 0.5, s.metal ?? 0.0, 1.0);
      height[py * TEX_W + px] = clamp01(s.h ?? 0.5);
    }
  }

  return buildPbrMaterial({
    name: 'practice_sword_atlas',
    albedoImg: makePackedImage('practice_sword_albedo', TEX_W, TEX_H, albedo, 'sRGB'),
    ormImg: makePackedImage('practice_sword_orm', TEX_W, TEX_H, orm, 'Non-Color'),
    normalImg: makePackedImage(
      'practice_sword_normal',
      TEX_W,
      TEX_H,
      heightToNormal(height, TEX_W, TEX_H, 2.2, false),
      'Non-Color',
    ),
    normalStrength: 1.0,
    extension: 'CLIP',
  });
}

// Loft a closed sequence of GLB Y-up rings [[x, y, z], ...] with UV coordinates [[u, v], ...]
// per vertex, automatically choosing outward winding facing away from the local ring centroid.
function loftRings(g, rings, uvs, mat = 0, capStart = null, capEnd = null) {
  const n = rings[0].length;
  for (let j = 0; j < rings.length - 1; j++) {
    const r0 = rings[j];
    const r1 = rings[j + 1];
    const uv0 = uvs[j];
    const uv1 = uvs[j + 1];
    let cx = 0, cy = 0, cz = 0;
    for (let i = 0; i < n; i++) {
      cx += r0[i][0] + r1[i][0];
      cy += r0[i][1] + r1[i][1];
      cz += r0[i][2] + r1[i][2];
    }
    const mid = [cx / (2 * n), cy / (2 * n), cz / (2 * n)];
    for (let i = 0; i < n; i++) {
      const k = (i + 1) % n;
      const p00 = g2b(...r0[i]);
      const p10 = g2b(...r0[k]);
      const p11 = g2b(...r1[k]);
      const p01 = g2b(...r1[i]);
      const fMid = [
        (p00[0] + p10[0] + p11[0] + p01[0]) * 0.25,
        (p00[1] + p10[1] + p11[1] + p01[1]) * 0.25,
        (p00[2] + p10[2] + p11[2] + p01[2]) * 0.25,
      ];
      const hint = sub(fMid, g2b(...mid));
      g.polyN([p00, p10, p11, p01], hint, mat, 1, [uv0[i], uv0[k], uv1[k], uv1[i]]);
    }
  }
  if (capStart) {
    const c = g2b(...capStart.center);
    const dir = g2b(...capStart.dir);
    const r0 = rings[0];
    const uv0 = uvs[0];
    for (let i = 0; i < n; i++) {
      const k = (i + 1) % n;
      g.polyN([c, g2b(...r0[i]), g2b(...r0[k])], dir, mat, 1, [capStart.uv, uv0[i], uv0[k]]);
    }
  }
  if (capEnd) {
    const c = g2b(...capEnd.center);
    const dir = g2b(...capEnd.dir);
    const rLast = rings[rings.length - 1];
    const uvLast = uvs[uvs.length - 1];
    for (let i = 0; i < n; i++) {
      const k = (i + 1) % n;
      g.polyN([c, g2b(...rLast[i]), g2b(...rLast[k])], dir, mat, 1, [capEnd.uv, uvLast[i], uvLast[k]]);
    }
  }
}

// Oval lathe along GLB Y-axis using swatch UVs.
function addOvalLathe(g, profile, seg, rect, opts = {}) {
  const sx = opts.sx ?? 1.0;
  const sz = opts.sz ?? 1.0;
  const xAt = opts.xAt ?? (() => 0.0);
  const rMod = opts.rMod ?? (() => 1.0);
  const rings = [];
  const uvs = [];
  const arc = [0];
  for (let j = 1; j < profile.length; j++) {
    arc.push(arc[j - 1] + Math.hypot(profile[j][0] - profile[j - 1][0], profile[j][1] - profile[j - 1][1]));
  }
  const total = arc[arc.length - 1] || 1.0;

  for (let j = 0; j < profile.length; j++) {
    const [r, y] = profile[j];
    const xc = xAt(y);
    const vv = arc[j] / total;
    const ring = [];
    const ruv = [];
    for (let i = 0; i < seg; i++) {
      const th = (i / seg) * TAU;
      const rr = r * rMod(th, j);
      ring.push([xc + Math.cos(th) * rr * sx, y, Math.sin(th) * rr * sz]);
      ruv.push(rectUv(rect, (i / seg) * 0.9 + 0.05, vv * 0.9 + 0.05));
    }
    rings.push(ring);
    uvs.push(ruv);
  }
  if (opts.closedLoop) {
    let rSum = 0;
    let ySum = 0;
    const count = profile.length - 1;
    for (let j = 0; j < count; j++) {
      rSum += profile[j][0];
      ySum += profile[j][1];
    }
    const rAvg = rSum / count;
    const yAvg = ySum / count;
    const ringCenters = (i, k) => {
      const th = ((i + 0.5) / seg) * TAU;
      const rr = rAvg * rMod(th, 0);
      return [xAt(yAvg) + Math.cos(th) * rr * sx, yAvg, Math.sin(th) * rr * sz];
    };
    for (let j = 0; j < count; j++) {
      const r0 = rings[j];
      const r1 = rings[j + 1];
      const uv0 = uvs[j];
      const uv1 = uvs[j + 1];
      for (let i = 0; i < seg; i++) {
        const k = (i + 1) % seg;
        const p00 = g2b(...r0[i]);
        const p10 = g2b(...r0[k]);
        const p11 = g2b(...r1[k]);
        const p01 = g2b(...r1[i]);
        const fMid = [
          (p00[0] + p10[0] + p11[0] + p01[0]) * 0.25,
          (p00[1] + p10[1] + p11[1] + p01[1]) * 0.25,
          (p00[2] + p10[2] + p11[2] + p01[2]) * 0.25,
        ];
        const hint = sub(fMid, g2b(...ringCenters(i, k)));
        g.polyN([p00, p10, p11, p01], hint, 0, 1, [uv0[i], uv0[k], uv1[k], uv1[i]]);
      }
    }
    return;
  }
  const first = profile[0];
  const last = profile[profile.length - 1];
  const capStart = opts.capStart === false ? null : {
    center: [xAt(first[1]), first[1], 0],
    dir: [0, -1, 0],
    uv: rectUv(rect, 0.5, 0.5),
  };
  const capEnd = opts.capEnd === false ? null : {
    center: [xAt(last[1]), last[1], 0],
    dir: [0, 1, 0],
    uv: rectUv(rect, 0.5, 0.5),
  };
  loftRings(g, rings, uvs, 0, capStart, capEnd);
}

// ---------------------------------------------------------------------------------------------
// Blade geometry & exact sori curve in GLB XY plane
// ---------------------------------------------------------------------------------------------

function bladeCurveX(y) {
  const t = clamp01((y - Y_GUARD_CENTER) / (Y_TIP - Y_GUARD_CENTER));
  return -0.044 * Math.pow(t, 1.85);
}

// Spine (-X) and edge (+X) offsets relative to centerline for a crisp katana/bokken silhouette.
// Width starts at 0.060 m above the habaki and tapers cleanly to 0.045 m at the yokote,
// then curves convexly (classic fukura!) to a rounded blunt kissaki tip at y = 0.875 m exactly.
function bladeProfileAt(y) {
  const cx = bladeCurveX(y);
  let xSpine, xEdge, thMax, thSpine, thEdge;

  if (y <= Y_YOKOTE) {
    const s = clamp01((y - Y_HABAKI_HI) / (Y_YOKOTE - Y_HABAKI_HI));
    const w = lerp(0.060, 0.045, Math.pow(s, 0.92));
    xSpine = cx - 0.5 * w;
    xEdge = cx + 0.5 * w;
    thMax = lerp(0.025, 0.0185, s);
    thSpine = lerp(0.016, 0.0118, s);
    thEdge = lerp(0.0064, 0.0048, s);
  } else {
    // Graceful CONVEX fukura tip sweep from yokote (0.778) to exact blunt apex (0.875).
    const k = clamp01((y - Y_YOKOTE) / (Y_TIP - Y_YOKOTE));
    const xSpineYokote = bladeCurveX(Y_YOKOTE) - 0.5 * 0.045;
    const xEdgeYokote = bladeCurveX(Y_YOKOTE) + 0.5 * 0.045;
    // Tip apex sits spine-ward for classic Japanese katana/bokken proportion.
    const xTipCenter = bladeCurveX(Y_TIP) - 0.008;
    const tipHalfW = 0.0060; // safe rounded blunt training nose (~12 mm wide near apex)
    const xSpineTip = xTipCenter - tipHalfW;
    const xEdgeTip = xTipCenter + tipHalfW;

    // Spine continues sweeping smoothly back; edge arcs convexly outward (quarter-ellipse fukura!).
    xSpine = lerp(xSpineYokote, xSpineTip, Math.pow(k, 1.18));
    const fukura = 1.0 - Math.sqrt(Math.max(0.0, 1.0 - k * k));
    xEdge = lerp(xEdgeYokote, xEdgeTip, fukura);

    // Gentle thickness taper with rounded safe blunt nose.
    const tk = Math.pow(k, 1.25);
    thMax = lerp(0.0185, 0.0102, tk);
    thSpine = lerp(0.0118, 0.0072, tk);
    thEdge = lerp(0.0048, 0.0038, tk);
  }

  return { xSpine, xEdge, thMax, thSpine, thEdge };
}

// Cross-section perimeter around the wooden blade (CCW viewed down +Y in GLB XY/XZ):
// Crisp shinogi ridge, dark walnut spine shoulder facet, and blunt rounded training edge.
function bladeRing(y) {
  const { xSpine, xEdge, thMax, thSpine, thEdge } = bladeProfileAt(y);
  const w = Math.max(0.004, xEdge - xSpine);
  const px = (f) => xSpine + f * w;
  const pts = [
    [xSpine,      y,  0.0],              // 0  spine center (mune)
    [xSpine,      y,  0.46 * thSpine],   // 1  spine flat corner (+Z)
    [px(0.04),    y,  0.50 * thSpine],   // 2  spine bevel (+Z)
    [px(0.20),    y,  0.40 * thMax],     // 3  dark spine inlay flank (+Z)
    [px(0.38),    y,  0.50 * thMax],     // 4  shinogi ridge (+Z)
    [px(0.70),    y,  0.42 * thMax],     // 5  ha bevel shoulder (+Z)
    [px(0.96),    y,  0.50 * thEdge],    // 6  blunt edge shoulder (+Z)
    [xEdge,       y,  0.0],              // 7  blunt edge nose
    [px(0.96),    y, -0.50 * thEdge],    // 8  blunt edge shoulder (-Z)
    [px(0.70),    y, -0.42 * thMax],     // 9  ha bevel shoulder (-Z)
    [px(0.38),    y, -0.50 * thMax],     // 10 shinogi ridge (-Z)
    [px(0.20),    y, -0.40 * thMax],     // 11 dark spine inlay flank (-Z)
    [px(0.04),    y, -0.50 * thSpine],   // 12 spine bevel (-Z)
    [xSpine,      y, -0.46 * thSpine],   // 13 spine flat corner (-Z)
  ];
  const suVals = [
    0.00, 0.10, 0.15, 0.275, 0.44, 0.70, 0.96, 1.00,
    0.96, 0.70, 0.44, 0.275, 0.15, 0.10,
  ];
  const sv = clamp01((y - Y_HABAKI_LO) / (Y_TIP - Y_HABAKI_LO));
  const vv = lerp(UV.bladeV0, UV.bladeV1, sv);
  const uv = suVals.map((su) => [lerp(UV.bladeU0, UV.bladeU1, su), vv]);
  return { pts, uv };
}

function buildBlade(g) {
  const ys = [
    Y_HABAKI_LO,
    0.190,
    Y_FORTE_HI - 0.002,
    0.250, 0.305, 0.365, 0.425, 0.485, 0.545, 0.605, 0.665, 0.722,
    Y_YOKOTE - 0.003,
    Y_YOKOTE + 0.003,
    0.796, 0.814, 0.830, 0.844, 0.856, 0.865, 0.870, 0.8732,
    Y_TIP - 0.0008,
  ];
  const rings = [];
  const uvs = [];
  for (const y of ys) {
    const r = bladeRing(y);
    rings.push(r.pts);
    uvs.push(r.uv);
  }
  // Soft rounded blunt apex crown strictly topping out at Y_TIP (0.875 m).
  const top = bladeProfileAt(Y_TIP);
  const tipX = 0.5 * (top.xSpine + top.xEdge);
  const capEnd = {
    center: [tipX, Y_TIP, 0.0],
    dir: [0, 1, 0],
    uv: [lerp(UV.bladeU0, UV.bladeU1, 0.58), UV.bladeV1],
  };
  loftRings(g, rings, uvs, 0, null, capEnd);
}

// ---------------------------------------------------------------------------------------------
// Habaki (brass blade collar) + vermilion forte lacquer band + brass pulse pin
// ---------------------------------------------------------------------------------------------

function buildHabakiAndForte(g) {
  // Stepped oval-wedge habaki collar tightly embracing the blade base.
  const habRing = (y, padX, padZ) => {
    const { xSpine, xEdge, thMax, thSpine, thEdge } = bladeProfileAt(Math.max(y, Y_HABAKI_HI));
    const xS = xSpine - padX;
    const xE = xEdge + padX;
    const w = xE - xS;
    const px = (f) => xS + f * w;
    const tM = thMax + padZ;
    const tS = thSpine + padZ;
    const tE = thEdge + padZ * 0.65;
    return [
      [xS,        y,  0.0],
      [xS,        y,  0.48 * tS],
      [px(0.06),  y,  0.52 * tS],
      [px(0.36),  y,  0.50 * tM],
      [px(0.72),  y,  0.40 * tM],
      [px(0.95),  y,  0.50 * tE],
      [xE,        y,  0.0],
      [px(0.95),  y, -0.50 * tE],
      [px(0.72),  y, -0.40 * tM],
      [px(0.36),  y, -0.50 * tM],
      [px(0.06),  y, -0.52 * tS],
      [xS,        y, -0.48 * tS],
    ];
  };

  const uvLoop = (rect, n, v) => Array.from({ length: n }, (_, i) => rectUv(rect, (i / n) * 0.8 + 0.1, v));

  // Main brushed brass habaki body (with subtle top shoulder bevel).
  const habRings = [
    habRing(Y_HABAKI_LO, 0.0055, 0.0075),
    habRing(0.146,       0.0052, 0.0072),
    habRing(0.186,       0.0032, 0.0046),
    habRing(Y_HABAKI_HI, 0.0012, 0.0016),
  ];
  const habUvs = [
    uvLoop(UV.brass, 12, 0.12),
    uvLoop(UV.brass, 12, 0.35),
    uvLoop(UV.brass, 12, 0.78),
    uvLoop(UV.brass, 12, 0.90),
  ];
  loftRings(g, habRings, habUvs, 0,
    { center: [0, Y_HABAKI_LO, 0], dir: [0, -1, 0], uv: rectUv(UV.brass, 0.5, 0.5) },
    { center: [0, Y_HABAKI_HI, 0], dir: [0, 1, 0], uv: rectUv(UV.brass, 0.5, 0.5) },
  );

  // Sleek inlaid vermilion lacquer waist stripe flush-proud on the brass habaki.
  const vBandRings = [
    habRing(0.148, 0.0053, 0.0072),
    habRing(0.1495, 0.0058, 0.0078),
    habRing(0.1565, 0.0056, 0.0075),
    habRing(0.158, 0.0050, 0.0067),
  ];
  const vBandUvs = [
    uvLoop(UV.vermilion, 12, 0.15),
    uvLoop(UV.vermilion, 12, 0.35),
    uvLoop(UV.vermilion, 12, 0.65),
    uvLoop(UV.vermilion, 12, 0.85),
  ];
  loftRings(g, vBandRings, vBandUvs, 0, null, null);

  // Artisan vermilion binding collar wrapping the wooden forte directly above the habaki.
  const fRings = [
    habRing(Y_HABAKI_HI - 0.002, 0.0018, 0.0024),
    habRing(Y_HABAKI_HI + 0.002, 0.0024, 0.0031),
    habRing(Y_FORTE_HI - 0.003,  0.0023, 0.0030),
    habRing(Y_FORTE_HI,          0.0008, 0.0011),
  ];
  const fUvs = [
    uvLoop(UV.vermilion, 12, 0.15),
    uvLoop(UV.vermilion, 12, 0.35),
    uvLoop(UV.vermilion, 12, 0.72),
    uvLoop(UV.vermilion, 12, 0.90),
  ];
  loftRings(g, fRings, fUvs, 0, null, null);

  // Small crisp antique-brass diamond pulse pins on both broad sides of the vermilion forte band.
  for (const sz of [1, -1]) {
    const yc = (Y_HABAKI_HI + Y_FORTE_HI) * 0.5;
    const { xSpine, xEdge, thMax } = bladeProfileAt(yc);
    const xc = lerp(xSpine, xEdge, 0.42);
    const zBase = sz * (0.50 * thMax + 0.0024);
    const zTip = sz * (0.50 * thMax + 0.0050);
    const d = 0.0072;
    const pts = [
      g2b(xc, yc + d, zBase),
      g2b(xc + d * 0.75, yc, zBase),
      g2b(xc, yc - d, zBase),
      g2b(xc - d * 0.75, yc, zBase),
    ];
    const apex = g2b(xc, yc, zTip);
    const buv = rectUv(UV.brass, 0.5, 0.5);
    for (let i = 0; i < 4; i++) {
      const k = (i + 1) % 4;
      g.polyN([pts[i], pts[k], apex], g2b(0, 0, sz), 0, 1, [buv, buv, buv]);
    }
  }
}

// ---------------------------------------------------------------------------------------------
// Tsuba (mokko-gata 4-lobed brass-rimmed charcoal & vermilion lacquer guard) at y = +0.120 m
// ---------------------------------------------------------------------------------------------

function mokkoMod(th) {
  // Subtle rounded 4-lobed quatrefoil silhouette — distinct and instantly readable at distance.
  return 1.0 - 0.095 * Math.pow(Math.cos(th * 2.0), 2) * 0.65 - 0.045 * Math.cos(th * 4.0);
}

function buildGuard(g) {
  // Lower and upper brushed brass seppa washers flanking the tsuba plate.
  addOvalLathe(g, [
    [0.024, 0.107],
    [0.0285, 0.1075],
    [0.0295, 0.1095],
    [0.0285, 0.1112],
    [0.024, 0.1115],
  ], 24, UV.brass, { sx: 1.08, sz: 0.78 });
  addOvalLathe(g, [
    [0.024, 0.1288],
    [0.0285, 0.1292],
    [0.0295, 0.1310],
    [0.0285, 0.1328],
    [0.024, 0.1332],
  ], 24, UV.brass, { sx: 1.08, sz: 0.78 });

  // Outer gleaming brushed brass mokko rim (chunky chamfered ring framing the lacquer core).
  const seg = 32;
  const rx = 0.066; // total width 0.132 m (X)
  const rz = 0.047; // total depth 0.094 m (Z)
  addOvalLathe(g, [
    [0.80, Y_GUARD_LO + 0.0012],
    [0.95, Y_GUARD_LO],
    [1.00, Y_GUARD_LO + 0.0038],
    [1.00, Y_GUARD_HI - 0.0038],
    [0.95, Y_GUARD_HI],
    [0.80, Y_GUARD_HI - 0.0012],
    [0.77, Y_GUARD_CENTER],
    [0.80, Y_GUARD_LO + 0.0012],
  ], seg, UV.brass, { sx: rx, sz: rz, rMod: mokkoMod, closedLoop: true });

  // Recessed deep charcoal-indigo lacquer core plate filling the guard center.
  addOvalLathe(g, [
    [0.00, Y_GUARD_LO + 0.0022],
    [0.83, Y_GUARD_LO + 0.0022],
    [0.83, Y_GUARD_HI - 0.0022],
    [0.00, Y_GUARD_HI - 0.0022],
  ], seg, UV.charcoal, { sx: rx, sz: rz, rMod: mokkoMod });

  // Tiny extra vermilion pinstripe inside tsuba face border is drawn by the raised ring;
  // check normal orientation on the 4 brass corner studs so they gleam crisply.
  for (const [ya, yb, dirY] of [[Y_GUARD_LO + 0.0008, Y_GUARD_LO + 0.0028, -1], [Y_GUARD_HI - 0.0028, Y_GUARD_HI - 0.0008, 1]]) {
    addOvalLathe(g, [
      [0.64, ya],
      [0.75, ya],
      [0.75, yb],
      [0.64, yb],
      [0.64, ya],
    ], seg, UV.vermilion, { sx: rx, sz: rz, rMod: mokkoMod, closedLoop: true });

    // Four small gleaming brass shrine rivet bosses placed cleanly on the cardinal/diagonal lobes.
    for (let k = 0; k < 4; k++) {
      const ang = (k / 4) * TAU + Math.PI * 0.25;
      const rr = 0.695 * mokkoMod(ang);
      const bx = Math.cos(ang) * rx * rr;
      const bz = Math.sin(ang) * rz * rr;
      const baseP = g2b(bx, dirY < 0 ? ya + 0.0005 : yb - 0.0005, bz);
      const topP = g2b(bx, dirY < 0 ? ya - 0.0022 : yb + 0.0022, bz);
      const rStud = 0.0052;
      const ring = Array.from({ length: 6 }, (_, i) => {
        const a = (i / 6) * TAU;
        return g2b(bx + Math.cos(a) * rStud, dirY < 0 ? ya + 0.0005 : yb - 0.0005, bz + Math.sin(a) * rStud);
      });
      const buv = rectUv(UV.brass, 0.5, 0.5);
      for (let i = 0; i < 6; i++) {
        const j = (i + 1) % 6;
        g.polyN([ring[i], ring[j], topP], g2b(0, dirY, 0), 0, 1, [buv, buv, buv]);
        g.polyN([baseP, ring[j], ring[i]], g2b(0, -dirY, 0), 0, 1, [buv, buv, buv]);
      }
    }
  }
}

// ---------------------------------------------------------------------------------------------
// Handle (fuchi collar, diamond-wrapped tsuka grip, brass menuki, kashira pommel at y = -0.145)
// ---------------------------------------------------------------------------------------------

function gripRadii(y) {
  // Subtle ergonomic waisting near the pommel, gently fuller below the fuchi collar.
  const t = clamp01((y - Y_GRIP_START) / (Y_FUCHI_START - Y_GRIP_START));
  const rx = lerp(0.0178, 0.0196, t) - 0.0010 * Math.sin(t * Math.PI);
  const rz = lerp(0.0138, 0.0152, t) - 0.0007 * Math.sin(t * Math.PI);
  return { rx, rz };
}

function buildCordWrapBands(g) {
  // 7 pairs of criss-crossing chamfered charcoal-silk tsuka-ito cord bands wrapping tightly
  // over the vermilion inner core, creating crisp real 3D diamond openings on both broad faces.
  const wraps = 7;
  const y0 = Y_GRIP_START + 0.004;
  const y1 = Y_FUCHI_START - 0.004;
  const pitch = (y1 - y0) / wraps;
  const seg = 20;
  const bandHalfW = pitch * 0.255;

  for (let w = 0; w < wraps; w++) {
    const yc = y0 + (w + 0.5) * pitch;
    for (const dir of [-1, 1]) {
      const rings = [];
      const uvs = [];
      const ringBot = [];
      const ringMid = [];
      const ringTop = [];
      const uvBot = [];
      const uvMid = [];
      const uvTop = [];
      // Add slight overlap radial lift per dir so crossing ribbons layer crisply without z-fighting.
      const lift = dir > 0 ? 0.0019 : 0.0027;
      for (let i = 0; i < seg; i++) {
        const th = (i / seg) * TAU;
        const wave = Math.cos(th * 2.0) * (pitch * 0.32) * dir;
        const ym = clamp01((yc + wave - Y_GRIP_START) / (Y_FUCHI_START - Y_GRIP_START));
        const yCenter = lerp(Y_GRIP_START + 0.003, Y_FUCHI_START - 0.003, ym);
        const { rx, rz } = gripRadii(yCenter);
        const yb = Math.max(Y_GRIP_START + 0.001, yCenter - bandHalfW);
        const yt = Math.min(Y_FUCHI_START - 0.001, yCenter + bandHalfW);
        const c = Math.cos(th);
        const s = Math.sin(th);
        // Slightly thinner over the broad diamond intersection edges for clean wrapped silhouette.
        const ridge = 0.72 + 0.28 * Math.abs(s);
        const rIn = 0.0002;
        const rOut = lift * ridge;

        ringBot.push([c * (rx + rIn), yb, s * (rz + rIn)]);
        ringMid.push([c * (rx + rOut), yCenter, s * (rz + rOut)]);
        ringTop.push([c * (rx + rIn), yt, s * (rz + rIn)]);

        const uu = (i / seg) * 0.86 + 0.07;
        uvBot.push(rectUv(UV.cord, uu, 0.12));
        uvMid.push(rectUv(UV.cord, uu, 0.50));
        uvTop.push(rectUv(UV.cord, uu, 0.88));
      }
      rings.push(ringBot, ringMid, ringTop);
      uvs.push(uvBot, uvMid, uvTop);
      loftRings(g, rings, uvs, 0, null, null);
    }
  }
}

function buildHandleAndPommel(g) {
  // Inner warm vermilion lacquer core peeking cleanly through the diamond cord wrap openings.
  const coreProfile = [];
  const coreSteps = 10;
  for (let j = 0; j <= coreSteps; j++) {
    const t = j / coreSteps;
    const y = lerp(Y_GRIP_START - 0.002, Y_FUCHI_START + 0.002, t);
    const { rx } = gripRadii(y);
    coreProfile.push([rx, y]);
  }
  addOvalLathe(g, coreProfile, 24, UV.vermilion, {
    sx: 1.0,
    sz: 0.775,
    capStart: false,
    capEnd: false,
  });

  // Sculpted charcoal-indigo silk diamond wraps.
  buildCordWrapBands(g);

  // Subtle antique brass menuki diamond emblems nestled dead-center inside broad-face
  // vermilion diamond openings (w=4 -> +0.0141 on +Z, w=2 -> -0.0401 on -Z).
  const wraps = 7;
  const wrapY0 = Y_GRIP_START + 0.004;
  const wrapPitch = (Y_FUCHI_START - 0.004 - wrapY0) / wraps;
  for (const [sz, wIdx] of [[1, 4], [-1, 2]]) {
    const yc = wrapY0 + (wIdx + 0.5) * wrapPitch;
    const { rz } = gripRadii(yc);
    const zBase = sz * (rz - 0.0003);
    const zTop = sz * (rz + 0.0026);
    const hx = 0.0046;
    const hy = 0.0068;
    const ring = [
      g2b(0, yc + hy, zBase),
      g2b(hx, yc + hy * 0.32, zBase),
      g2b(hx, yc - hy * 0.32, zBase),
      g2b(0, yc - hy, zBase),
      g2b(-hx, yc - hy * 0.32, zBase),
      g2b(-hx, yc + hy * 0.32, zBase),
    ];
    const topRing = [
      g2b(0, yc + hy * 0.56, zTop),
      g2b(hx * 0.56, yc + hy * 0.18, zTop),
      g2b(hx * 0.56, yc - hy * 0.18, zTop),
      g2b(0, yc - hy * 0.56, zTop),
      g2b(-hx * 0.56, yc - hy * 0.18, zTop),
      g2b(-hx * 0.56, yc + hy * 0.18, zTop),
    ];
    const buv = rectUv(UV.brass, 0.5, 0.5);
    for (let i = 0; i < 6; i++) {
      const k = (i + 1) % 6;
      g.polyN([ring[i], ring[k], topRing[k], topRing[i]], g2b(0, 0, sz), 0, 1, [buv, buv, buv, buv]);
    }
    g.polyN(topRing, g2b(0, 0, sz), 0, 1, topRing.map(() => buv));
  }

  // Fuchi (brushed brass collar with inset vermilion ring band just below the guard).
  addOvalLathe(g, [
    [0.0190, Y_FUCHI_START - 0.001],
    [0.0222, Y_FUCHI_START + 0.002],
    [0.0230, 0.092],
    [0.0230, 0.104],
    [0.0222, 0.1072],
    [0.0190, 0.1080],
  ], 24, UV.brass, { sx: 1.0, sz: 0.79 });

  addOvalLathe(g, [
    [0.0226, 0.0935],
    [0.0236, 0.0948],
    [0.0236, 0.1002],
    [0.0226, 0.1015],
  ], 24, UV.vermilion, { sx: 1.0, sz: 0.79, capStart: false, capEnd: false });

  // Vermilion collar ring framing the kashira pommel transition.
  addOvalLathe(g, [
    [0.0176, -0.1175],
    [0.0205, -0.1160],
    [0.0205, -0.1110],
    [0.0185, -0.1095],
  ], 24, UV.vermilion, { sx: 1.0, sz: 0.785, capStart: false, capEnd: false });

  // Kashira pommel cap: brushed brass body with recessed rim lip resting strictly at -0.145 m.
  addOvalLathe(g, [
    [0.0000, Y_POMMEL + 0.0014],
    [0.0130, Y_POMMEL + 0.0014],
    [0.0145, Y_POMMEL],
    [0.0168, Y_POMMEL],
    [0.0200, -0.1400],
    [0.0218, -0.1320],
    [0.0214, -0.1200],
    [0.0196, -0.1165],
    [0.0172, -0.1155],
  ], 24, UV.brass, { sx: 1.02, sz: 0.80 });

  // Recessed charcoal-indigo lacquer end medallion seated cleanly inside the brass pommel rim.
  addOvalLathe(g, [
    [0.0000, Y_POMMEL + 0.0005],
    [0.0124, Y_POMMEL + 0.0005],
    [0.0134, Y_POMMEL + 0.0016],
  ], 20, UV.charcoal, { sx: 1.02, sz: 0.80, capEnd: false });

  // Small brass lanyard boss on the spine side (-X) of the pommel for handcrafted detail.
  const bx = -0.0228;
  const by = -0.130;
  g.cboxA(
    g2b(bx, by, 0),
    [[1, 0, 0], [0, 1, 0], [0, 0, 1]],
    [0.0035, 0.0042, 0.0052],
    0.0014,
    0,
    1,
    { uvFor: (pts) => pts.map(() => rectUv(UV.brass, 0.5, 0.5)) },
  );
}

// ---------------------------------------------------------------------------------------------
// Build, finish, validate & export
// ---------------------------------------------------------------------------------------------

async function main() {
  await resetEmptyScene();

  const mat = buildSwordAtlasMaterial();
  const g = new Geo();

  buildBlade(g);
  buildHabakiAndForte(g);
  buildGuard(g);
  buildHandleAndPommel(g);

  const ob = await g.upload(MESH_NAME, [mat]);
  // Angle split at 19 deg: keeps 24-32 seg cylindrical parts & blade curve butter-smooth
  // while sharpening the shinogi ridge, dark inlay shoulder, chamfers and cord wrap edges.
  await finishMesh(ob, 19);

  // Measure Blender Z-up bounds (maps directly to GLB Y-up: x_g=x_b, y_g=z_b, z_g=-y_b).
  const read = bulk.mesh_read({ object: MESH_NAME, evaluated: false, normals: false });
  const pos = read.positions;
  let minX = 1e9, maxX = -1e9, minY = 1e9, maxY = -1e9, minZ = 1e9, maxZ = -1e9;
  for (let i = 0; i < pos.length; i += 3) {
    const x = pos[i];
    const y = pos[i + 1];
    const z = pos[i + 2];
    if (x < minX) minX = x; if (x > maxX) maxX = x;
    if (y < minY) minY = y; if (y > maxY) maxY = y;
    if (z < minZ) minZ = z; if (z > maxZ) maxZ = z;
  }

  // Export clean portable core glTF 2.0 GLB (no required extensions, embedded PNG textures).
  bpy.ops.object.select_all({ action: 'DESELECT' });
  ob.select_set(true);
  C.view_layer.objects.active = ob;
  bpy.ops.export_scene.gltf({
    filepath: OUT,
    export_format: 'GLB',
    use_selection: true,
    export_apply: true,
    export_yup: true,
    export_texcoords: true,
    export_normals: true,
    export_tangents: false,
    export_materials: 'EXPORT',
    export_image_format: 'AUTO',
    export_keep_originals: false,
  });

  if (SAVE_BLEND) {
    await ba.session.save({ path: SAVE_BLEND });
  }

  const tris = ob.data.polygons.length;
  const verts = pos.length / 3;
  return {
    out: OUT,
    blend: SAVE_BLEND,
    materials: ob.data.materials.length,
    vertices: verts,
    triangles: tris,
    bounds_blender_zup: {
      x: [+minX.toFixed(4), +maxX.toFixed(4)],
      y: [+minY.toFixed(4), +maxY.toFixed(4)],
      z: [+minZ.toFixed(4), +maxZ.toFixed(4)],
    },
    bounds_glb_yup: {
      x: [+minX.toFixed(4), +maxX.toFixed(4)],
      y: [+minZ.toFixed(4), +maxZ.toFixed(4)],
      z: [+(-maxY).toFixed(4), +(-minY).toFixed(4)],
    },
    overall_length_m: +(maxZ - minZ).toFixed(4),
  };
}

return await main();
