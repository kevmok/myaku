// Shared Diablo III / IV gothic sanctuary PBR texture & geometry helpers for Myaku dungeon Baku recipes.
// Owned strictly by Track 10-1C. Does NOT modify recipes/baku/pbr_tex.js or canonical.js.
// Produces moody, richly detailed procedural PBR textures:
//   - Dry dusty gothic slate/basalt (roughness 0.78-0.92)
//   - Glossy damp puddle overlays (roughness 0.08-0.18 + clearcoat 0.85)
//   - Forged blackened iron with hammer peening & subtle rust soot
//   - Weathered medieval dark oak planks
//   - Blazing charred ember coal beds (emissiveStrength 6.5-7.5)
//   - Haunting cyan/violet arcane runic sigils & faceted relic crystal (emissiveStrength 6.5-8.0)
//   - Aged cracked terracotta glaze & porous crypt bone

import {
  MeshBuilder, allocPixels, buildPbrMaterial, canonicalizeAndTriangulate,
  clamp01, exportGlbWithTextures, fbm2, hash2, heightToNormal, lerp,
  makePackedImage, resetEmptyScene, setPixel, smoothstep,
} from './pbr_tex.js';

export {
  MeshBuilder, allocPixels, buildPbrMaterial, canonicalizeAndTriangulate,
  clamp01, exportGlbWithTextures, fbm2, hash2, heightToNormal, lerp,
  makePackedImage, resetEmptyScene, setPixel, smoothstep,
};

// Blender 5.3 Principled BSDF socket setter helper (safe against version-specific socket naming).
export function setBsdfSocket(mat, names, value) {
  const bsdf = mat.node_tree.nodes.get('Principled BSDF');
  if (!bsdf) return false;
  for (const name of names) {
    const sock = bsdf.inputs.get(name);
    if (sock) {
      sock.default_value = value;
      return true;
    }
  }
  return false;
}

export function applyClearcoat(mat, weight, roughness = 0.1) {
  setBsdfSocket(mat, ['Coat Weight', 'Clearcoat'], weight);
  setBsdfSocket(mat, ['Coat Roughness', 'Clearcoat Roughness'], roughness);
}

export function applyTransmission(mat, weight, ior = 1.55) {
  setBsdfSocket(mat, ['Transmission Weight', 'Transmission'], weight);
  setBsdfSocket(mat, ['IOR'], ior);
}

// Crisp cellular / Voronoi crack distance (returns [minDist, edgeDist]) periodic on [0,1)^2.
export function voronoiCrack2(u, v, cells, seed) {
  const px = u * cells;
  const py = v * cells;
  const ix = Math.floor(px);
  const iy = Math.floor(py);
  let d1 = 99.0;
  let d2 = 99.0;
  let cellId = 0;
  for (let dy = -1; dy <= 1; dy++) {
    for (let dx = -1; dx <= 1; dx++) {
      const nx = ((ix + dx) % cells + cells) % cells;
      const ny = ((iy + dy) % cells + cells) % cells;
      const jx = hash2(nx, ny, seed);
      const jy = hash2(nx, ny, seed + 53);
      const cx = ix + dx + 0.15 + jx * 0.70;
      const cy = iy + dy + 0.15 + jy * 0.70;
      const dist = Math.hypot(cx - px, cy - py);
      if (dist < d1) {
        d2 = d1;
        d1 = dist;
        cellId = hash2(nx, ny, seed + 131);
      } else if (dist < d2) {
        d2 = dist;
      }
    }
  }
  return { d1, edge: d2 - d1, cellId };
}

// ---------------------------------------------------------------------------
// Procedural PBR Texture Sets
// ---------------------------------------------------------------------------

export function makeDarkAshlarTextures(tex = 128, prefix = 'dungeon_ashlar', opts = {}) {
  const rows = opts.rows ?? 4;
  const cols = opts.cols ?? 2;
  const seed = opts.seed ?? 311;
  const mossAmount = opts.moss ?? 0.35;
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.86, 0, 1);
  const height = new Float32Array(tex * tex);

  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;

      const row = Math.floor(v * rows);
      const rowShift = (row % 2) * 0.5;
      const cu = (u + rowShift) % 1.0;
      const col = Math.floor(cu * cols);
      const lu = (cu * cols) % 1.0;
      const lv = (v * rows) % 1.0;

      const jitter = (fbm2(u, v, 8, 3, seed + 11) - 0.5) * 0.045;
      const edgeDist = Math.min(lu, 1.0 - lu, lv, 1.0 - lv) + jitter;
      const bevel = smoothstep(0.025, 0.11, edgeDist);
      const mortar = smoothstep(0.015, 0.045, edgeDist);

      const blockTint = lerp(0.76, 1.18, hash2(col, row, seed + 47));
      const coolShift = (hash2(col + 13, row + 7, seed + 89) - 0.5) * 0.05;
      const macro = fbm2(u, v, 4, 4, seed + 101);
      const grain = fbm2(u, v, 16, 3, seed + 193);
      const micro = fbm2(u, v, 32, 2, seed + 257);
      const pit = smoothstep(0.30, 0.12, micro) * 0.30;

      // Subtle natural weathered cracks inside ashlar blocks (no heavy cartoon ink lines)
      const crk = voronoiCrack2(u + macro * 0.08, v + grain * 0.05, 5, seed + 379);
      const crackMask = smoothstep(0.010, 0.050, crk.edge);

      const h = clamp01(lerp(0.14, (0.68 + (macro - 0.5) * 0.22 + (grain - 0.5) * 0.13 - pit) * lerp(0.72, 1.0, crackMask), bevel));
      height[y * tex + x] = h;

      // Deep gothic slate-basalt (cool blue-grey undertones catching warm orange light)
      let sr = (0.20 + coolShift * 0.3 + (macro - 0.5) * 0.10 + (grain - 0.5) * 0.05 - pit * 0.08) * blockTint;
      let sg = (0.21 + coolShift * 0.5 + (macro - 0.5) * 0.10 + (grain - 0.5) * 0.05 - pit * 0.08) * blockTint;
      let sb = (0.24 + coolShift * 0.9 + (macro - 0.5) * 0.11 + (grain - 0.5) * 0.06 - pit * 0.07) * blockTint;

      // Slightly paler dusty highlight on chipped beveled edges
      const edgeHighlight = smoothstep(0.05, 0.11, edgeDist) * (1.0 - smoothstep(0.11, 0.22, edgeDist));
      sr += edgeHighlight * 0.042;
      sg += edgeHighlight * 0.041;
      sb += edgeHighlight * 0.040;

      const mr = 0.08 + micro * 0.03;
      const mg = 0.085 + micro * 0.03;
      const mb = 0.092 + micro * 0.03;

      const mossNoise = smoothstep(0.48, 0.78, fbm2(u, v, 7, 3, seed + 509));
      const moss = (1.0 - mortar) * mossNoise * mossAmount;

      const cTone = lerp(0.72, 1.0, crackMask);
      const r = lerp(lerp(mr, 0.09, moss), sr * cTone, mortar);
      const g = lerp(lerp(mg, 0.15, moss), sg * cTone, mortar);
      const b = lerp(lerp(mb, 0.08, moss), sb * cTone, mortar);
      setPixel(albedo, tex, x, y, r, g, b, 1.0);

      const ao = clamp01(lerp(0.44, 0.95 - pit * 0.24 - (1.0 - crackMask) * 0.20, bevel));
      // Keep dry dusty gothic stone in 0.78-0.92 with subtle damp sheen in micro depressions
      const rough = clamp01(lerp(0.94, 0.80 + (grain - 0.5) * 0.14 + pit * 0.08 - (1.0 - moss) * 0.02, mortar));
      setPixel(orm, tex, x, y, ao, rough, 0.0, 1.0);
    }
  }

  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 5.2, true), 'Non-Color'),
  };
}

export function makeDarkCarvedStoneTextures(tex = 128, prefix = 'dungeon_carved', opts = {}) {
  const seed = opts.seed ?? 419;
  const flutes = opts.flutes ?? 6.0;
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.84, 0, 1);
  const height = new Float32Array(tex * tex);

  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;

      const band = (v * 4.0) % 1.0;
      const seam = smoothstep(0.015, 0.06, Math.min(band, 1.0 - band));
      const fluteWave = Math.sin(u * flutes * Math.PI * 2.0) * 0.5 + 0.5;
      const flute = smoothstep(0.12, 0.88, fluteWave);
      const macro = fbm2(u, v, 5, 4, seed + 17);
      const chisel = fbm2(u * 2.0, v * 0.5, 14, 2, seed + 97);
      const micro = fbm2(u, v, 28, 2, seed + 173);
      const pit = smoothstep(0.28, 0.12, micro) * 0.20;
      // Soft natural hairlines instead of harsh inky Voronoi cracks
      const crk = voronoiCrack2(u + macro * 0.06, v + macro * 0.05, 5, seed + 293);
      const crackMask = smoothstep(0.008, 0.048, crk.edge);

      const carving = lerp(0.32, 0.52 + flute * 0.36, seam);
      const h = clamp01((carving + (macro - 0.5) * 0.14 + (chisel - 0.5) * 0.08 - pit) * lerp(0.76, 1.0, crackMask));
      height[y * tex + x] = h;

      const wear = smoothstep(0.55, 0.90, flute) * seam;
      const shade = lerp(0.62, 1.0, seam) * lerp(0.78, 1.0, crackMask);
      const tone = (0.22 + (macro - 0.5) * 0.08 + (chisel - 0.5) * 0.04 - pit * 0.08 + wear * 0.065) * shade;
      setPixel(albedo, tex, x, y, tone * 0.96, tone * 0.99, tone * 1.12, 1.0);

      const ao = clamp01(lerp(0.50, 0.96 - (1.0 - flute) * 0.20 - pit * 0.20 - (1.0 - crackMask) * 0.16, seam));
      // Dry dusty carved stone 0.78-0.92, slightly burnished on flute crests
      const rough = clamp01(lerp(0.92, 0.87 - wear * 0.11 + (micro - 0.5) * 0.09, seam));
      setPixel(orm, tex, x, y, ao, rough, 0.0, 1.0);
    }
  }

  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 4.6, true), 'Non-Color'),
  };
}

export function makeFlagstoneTextures(tex = 256, prefix = 'dungeon_flagstone') {
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.82, 0, 1);
  const height = new Float32Array(tex * tex);
  const rows = 4;
  const cols = 4;
  const seed = 701;

  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;

      const row = Math.floor(v * rows);
      const rowShift = (row % 2) * 0.5 + (hash2(0, row, seed + 19) - 0.5) * 0.14;
      const cu = (u + rowShift + 4.0) % 1.0;
      const col = Math.floor(cu * cols);
      const lu = (cu * cols) % 1.0;
      const lv = (v * rows) % 1.0;

      const jitter = (fbm2(u, v, 10, 3, seed + 31) - 0.5) * 0.055;
      const edgeDist = Math.min(lu, 1.0 - lu, lv, 1.0 - lv) + jitter;
      const bevel = smoothstep(0.025, 0.115, edgeDist);
      const mortar = smoothstep(0.015, 0.048, edgeDist);

      const tileTone = lerp(0.72, 1.24, hash2(col, row, seed + 73));
      const tiltTint = (hash2(col + 5, row + 11, seed + 113) - 0.5) * 0.05;
      const macro = fbm2(u, v, 4, 4, seed + 151);
      const fine = fbm2(u, v, 20, 3, seed + 227);
      const pit = smoothstep(0.28, 0.11, fine) * 0.28;

      // Soft natural flagstone weathering cracks
      const crk = voronoiCrack2(u + macro * 0.05, v + macro * 0.05, 6, seed + 317);
      const crack = smoothstep(0.010, 0.050, crk.edge);

      // Damp sheen patches right inside the stone (separate wet puddles sit on top in basin)
      const damp = smoothstep(0.45, 0.72, fbm2(u, v, 3, 3, seed + 443));
      const worn = smoothstep(0.55, 0.85, macro) * 0.14;

      const h = clamp01(lerp(0.10, (0.72 + (macro - 0.5) * 0.16 + (fine - 0.5) * 0.10 - pit) * lerp(0.65, 1.0, crack), bevel));
      height[y * tex + x] = h;

      let sr = (0.175 + tiltTint * 0.3 + (macro - 0.5) * 0.08 + (fine - 0.5) * 0.05 - pit * 0.07) * tileTone;
      let sg = (0.185 + tiltTint * 0.4 + (macro - 0.5) * 0.08 + (fine - 0.5) * 0.05 - pit * 0.07) * tileTone;
      let sb = (0.215 + tiltTint * 0.9 + (macro - 0.5) * 0.09 + (fine - 0.5) * 0.06 - pit * 0.06) * tileTone;

      // Damp darkens stone slightly while giving low specular roughness
      const wetDark = lerp(1.0, 0.64, damp);
      sr *= wetDark;
      sg *= wetDark;
      sb *= wetDark * lerp(1.0, 1.06, damp);

      // Pale chipped bevel edge highlights catching warm torchlight
      const chip = smoothstep(0.045, 0.105, edgeDist) * (1.0 - smoothstep(0.105, 0.19, edgeDist));
      sr += chip * 0.04;
      sg += chip * 0.04;
      sb += chip * 0.042;

      const moss = (1.0 - mortar) * smoothstep(0.50, 0.78, fbm2(u, v, 9, 3, seed + 599)) * 0.55;
      const mr = lerp(0.065, 0.075, moss);
      const mg = lerp(0.070, 0.135, moss);
      const mb = lerp(0.075, 0.065, moss);

      const cTone = lerp(0.62, 1.0, crack);
      const r = lerp(mr, sr * cTone, mortar);
      const g = lerp(mg, sg * cTone, mortar);
      const b = lerp(mb, sb * cTone, mortar);
      setPixel(albedo, tex, x, y, r, g, b, 1.0);

      const ao = clamp01(lerp(0.36, 0.96 - pit * 0.24 - (1.0 - crack) * 0.28, bevel));
      // Dry dusty flagstones 0.78-0.92; damp worn patches drop cleanly to 0.22-0.42
      const dryRough = 0.84 + (fine - 0.5) * 0.12 - worn;
      const dampRough = 0.20 + (fine - 0.5) * 0.08;
      const rough = clamp01(lerp(0.94, lerp(dryRough, dampRough, damp), mortar));
      setPixel(orm, tex, x, y, ao, rough, 0.0, 1.0);
    }
  }

  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 8.2, true), 'Non-Color'),
  };
}

export function makeWetPuddleTextures(tex = 96, prefix = 'dungeon_puddle') {
  const albedo = allocPixels(tex, tex, 0.04, 0.055, 0.07, 1);
  const orm = allocPixels(tex, tex, 1.0, 0.12, 0.0, 1);
  const height = new Float32Array(tex * tex);
  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;
      const r1 = Math.sin((u * 3.0 + fbm2(u, v, 3, 2, 919) * 0.35) * Math.PI * 2.0) * 0.5 + 0.5;
      const r2 = fbm2(u, v, 6, 3, 977);
      height[y * tex + x] = clamp01(0.48 + (r1 - 0.5) * 0.04 + (r2 - 0.5) * 0.05);
      // Mirror dark wet oil/water tint reflecting warm orange torch pools
      const murky = r2 * 0.035;
      setPixel(albedo, tex, x, y, 0.035 + murky * 0.7, 0.048 + murky * 0.9, 0.062 + murky * 1.1, 1.0);
      setPixel(orm, tex, x, y, 0.92, clamp01(0.08 + r2 * 0.09), 0.0, 1.0);
    }
  }
  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 0.65, true), 'Non-Color'),
  };
}

export function makeForgedBlackIronTextures(tex = 96, prefix = 'dungeon_iron', seed = 607) {
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.36, 0.94, 1);
  const height = new Float32Array(tex * tex);
  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;
      // Sleek forged gunmetal with subtle low-contrast hammer peening so thin spikes/chains read cleanly
      const hammer = fbm2(u, v, 6, 3, seed);
      const micro = fbm2(u, v, 14, 2, seed + 109);
      height[y * tex + x] = clamp01(0.45 + (hammer - 0.5) * 0.24 + (micro - 0.5) * 0.10);

      const rust = smoothstep(0.68, 0.92, fbm2(u, v, 4, 3, seed + 229)) * 0.28;
      const base = 0.105 + hammer * 0.05 + (micro - 0.5) * 0.015;
      const r = lerp(base * 1.00, 0.22, rust);
      const g = lerp(base * 1.03, 0.13, rust);
      const b = lerp(base * 1.12, 0.09, rust);
      setPixel(albedo, tex, x, y, r, g, b, 1.0);

      const ao = clamp01(0.84 + (hammer - 0.5) * 0.12);
      const rough = clamp01(lerp(0.32 + (1.0 - hammer) * 0.14 + (micro - 0.5) * 0.05, 0.70, rust));
      const metal = clamp01(lerp(0.95, 0.45, rust));
      setPixel(orm, tex, x, y, ao, rough, metal, 1.0);
    }
  }
  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 2.2, true), 'Non-Color'),
  };
}

export function makeDarkOakTextures(tex = 128, prefix = 'dungeon_oak', seed = 821) {
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.74, 0, 1);
  const height = new Float32Array(tex * tex);
  const planks = 4;

  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;
      const pIdx = Math.floor(v * planks);
      const lv = (v * planks) % 1.0;
      const seam = smoothstep(0.02, 0.07, Math.min(lv, 1.0 - lv));
      const toneShift = lerp(0.78, 1.18, hash2(pIdx, 3, seed + 13));

      const warp = fbm2(u, v, 4, 3, seed + 29) * 0.12;
      const grain = Math.sin((lv * 10.0 + warp * 14.0 + hash2(pIdx, 7, seed + 53) * 6.0) * Math.PI * 2.0) * 0.5 + 0.5;
      const fiber = fbm2(u * 0.7, v * 5.0, 10, 3, seed + 101);
      const crack = smoothstep(0.18, 0.08, fbm2(u * 0.5, v * 8.0, 14, 2, seed + 199)) * 0.45;
      const h = clamp01(lerp(0.14, 0.45 + grain * 0.25 + fiber * 0.22 - crack, seam));
      height[y * tex + x] = h;

      // Dark damp aged dungeon oak
      const val = (0.14 + grain * 0.08 + fiber * 0.07 - crack * 0.09) * toneShift;
      const r = lerp(0.05, val * 1.45, seam);
      const g = lerp(0.035, val * 0.94, seam);
      const b = lerp(0.025, val * 0.60, seam);
      setPixel(albedo, tex, x, y, r, g, b, 1.0);

      const ao = clamp01(lerp(0.32, 0.88 + grain * 0.08 - crack * 0.42, seam));
      const rough = clamp01(lerp(0.92, 0.62 + (1.0 - grain) * 0.22 + crack * 0.15, seam));
      setPixel(orm, tex, x, y, ao, rough, 0.0, 1.0);
    }
  }
  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 5.2, true), 'Non-Color'),
  };
}

export function makeEmberBedTextures(tex = 128, prefix = 'dungeon_ember', opts = {}) {
  const isFlame = Boolean(opts.isFlame);
  const seed = opts.seed ?? 937;
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.85, 0, 1);
  const emissive = allocPixels(tex, tex, 0, 0, 0, 1);
  const height = new Float32Array(tex * tex);

  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;
      const noise = fbm2(u, v, 5, 4, seed);
      const crk = voronoiCrack2(u + noise * 0.06, v + noise * 0.06, isFlame ? 4 : 6, seed + 59);
      const fissure = 1.0 - smoothstep(0.01, isFlame ? 0.45 : 0.22, crk.edge);

      if (isFlame) {
        // Sconce torch flame gradient mapped strictly from base (v=0) to tip (v=1):
        //   base: warm amber-gold -> mid: saturated fiery orange -> tip: deep crimson-red
        // Very low G/B at mid/tip keeps AgX rich & fiery instead of desaturating to salmon/peach!
        const t = clamp01(v + (noise - 0.5) * 0.16);
        const core = 1.0 - smoothstep(0.0, 0.36, t);
        const mid = 1.0 - smoothstep(0.28, 0.72, t);
        const tipFade = 1.0 - smoothstep(0.75, 1.0, t) * 0.32;
        height[y * tex + x] = clamp01(0.46 + noise * 0.24);
        const cr = lerp(0.62, 1.0, mid) * tipFade;
        const cg = lerp(0.015, lerp(0.22, 0.56, core), mid);
        const cb = lerp(0.0, 0.055, core * core);
        setPixel(albedo, tex, x, y, cr, cg, cb, 1.0);
        setPixel(orm, tex, x, y, 1.0, 0.65, 0.0, 1.0);
        setPixel(emissive, tex, x, y, cr, cg, cb, 1.0);
      } else {
        // Charred dark matte coal crust with sharp incandescent orange-red heat glowing between crevices
        const fine = fbm2(u, v, 14, 2, seed + 137);
        const seamHeat = 1.0 - smoothstep(0.0, 0.16, crk.edge);
        const heat = clamp01(seamHeat * (0.78 + noise * 0.35) * 1.15);
        height[y * tex + x] = clamp01(lerp(0.88, 0.18, seamHeat) + (fine - 0.5) * 0.14);

        const coal = 0.032 + fine * 0.042;
        setPixel(albedo, tex, x, y, lerp(coal, 0.96, heat), lerp(coal * 0.92, 0.26, heat), lerp(coal * 0.95, 0.02, heat), 1.0);
        setPixel(orm, tex, x, y, clamp01(lerp(0.85, 1.0, heat)), clamp01(lerp(0.94, 0.52, heat)), 0.0, 1.0);

        // Glowing hot orange-red ONLY in recessed crevices; black charcoal crusts stay non-emissive!
        const gMask = smoothstep(0.18, 0.95, heat);
        setPixel(emissive, tex, x, y, gMask * 1.0, gMask * gMask * 0.42, gMask * gMask * gMask * 0.05, 1.0);
      }
    }
  }
  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, isFlame ? 1.5 : 5.5, true), 'Non-Color'),
    emissiveImg: makePackedImage(`${prefix}_emissive`, tex, tex, emissive, 'sRGB'),
  };
}

// Separate dark matte charcoal texture for sculpted solid coal chunks sitting ABOVE the glowing ember bed.
export function makeCharcoalTextures(tex = 64, prefix = 'dungeon_charcoal', seed = 971) {
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.90, 0, 1);
  const height = new Float32Array(tex * tex);
  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;
      const n = fbm2(u, v, 6, 3, seed);
      const fine = fbm2(u, v, 16, 2, seed + 47);
      const ash = smoothstep(0.68, 0.94, n) * 0.035;
      height[y * tex + x] = clamp01(0.35 + n * 0.45 + (fine - 0.5) * 0.20);
      const c = 0.032 + n * 0.040 + (fine - 0.5) * 0.012;
      setPixel(albedo, tex, x, y, c * 1.04 + ash, c * 0.98 + ash * 0.9, c * 0.96 + ash * 0.85, 1.0);
      setPixel(orm, tex, x, y, clamp01(0.62 + n * 0.30), clamp01(0.85 + fine * 0.07), 0.0, 1.0);
    }
  }
  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 4.4, true), 'Non-Color'),
  };
}

export function makeArcaneRuneTextures(tex = 192, prefix = 'dungeon_rune') {
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.72, 0, 1);
  const emissive = allocPixels(tex, tex, 0, 0, 0, 1);
  const height = new Float32Array(tex * tex);

  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;
      const cx = u - 0.5;
      const cy = v - 0.5;
      const r = Math.hypot(cx, cy);
      const a = Math.atan2(cy, cx);

      // Crisp gothic sacred seal rings + radial spoke runes + outer rune border
      const ring1 = 1.0 - smoothstep(0.008, 0.022, Math.abs(r - 0.39));
      const ring2 = 1.0 - smoothstep(0.007, 0.018, Math.abs(r - 0.30));
      const ring3 = 1.0 - smoothstep(0.008, 0.022, Math.abs(r - 0.14));

      // Inscribed rotated diamond sigil
      const diamond = Math.abs(cx) + Math.abs(cy);
      const dLine = 1.0 - smoothstep(0.008, 0.022, Math.abs(diamond - 0.30));
      const d2 = Math.max(Math.abs(cx), Math.abs(cy));
      const sqLine = 1.0 - smoothstep(0.008, 0.020, Math.abs(d2 - 0.43));

      // Gothic elder glyph notches between outer rings (r in [0.305, 0.385])
      const bandMask = smoothstep(0.302, 0.312, r) * (1.0 - smoothstep(0.376, 0.386, r));
      const segAngle = ((a + Math.PI) / (Math.PI * 2.0)) * 12.0;
      const segId = Math.floor(segAngle);
      const sa = segAngle % 1.0;
      const spoke = (1.0 - smoothstep(0.06, 0.14, Math.abs(sa - 0.5))) * bandMask;
      const crossTick = (1.0 - smoothstep(0.008, 0.020, Math.abs(r - 0.345))) * smoothstep(0.20, 0.32, sa) * (1.0 - smoothstep(0.68, 0.80, sa)) * (hash2(segId, 7, 177) > 0.3 ? 1.0 : 0.0);

      // Vertical central spear glyph
      const spear = (1.0 - smoothstep(0.007, 0.020, Math.abs(cx))) * smoothstep(0.08, 0.12, Math.abs(cy)) * (1.0 - smoothstep(0.24, 0.28, Math.abs(cy)));
      const hBar = (1.0 - smoothstep(0.007, 0.018, Math.abs(cy))) * smoothstep(0.08, 0.11, Math.abs(cx)) * (1.0 - smoothstep(0.24, 0.28, Math.abs(cx)));

      const sigil = clamp01(Math.max(ring1, ring2, ring3, dLine, sqLine * 0.65, spoke * 0.9, crossTick * 0.9, spear, hBar));
      const stoneNoise = fbm2(u, v, 8, 3, 541);
      const micro = fbm2(u, v, 24, 2, 619);

      // Carved sunken groove where the glowing arcane rune lives
      height[y * tex + x] = clamp01(0.75 - sigil * 0.55 + (stoneNoise - 0.5) * 0.16);

      // Mix haunting electric cyan center with mystical violet outer aura
      const grad = clamp01(r * 2.1);
      const emR = lerp(0.18, 0.56, grad);
      const emG = lerp(0.92, 0.34, grad);
      const emB = lerp(1.00, 1.00, grad);

      const base = 0.09 + stoneNoise * 0.06 + (micro - 0.5) * 0.03;
      setPixel(albedo, tex, x, y, lerp(base * 0.95, emR, sigil), lerp(base * 1.02, emG, sigil), lerp(base * 1.18, emB, sigil), 1.0);
      setPixel(orm, tex, x, y, clamp01(lerp(0.82, 1.0, sigil)), clamp01(lerp(0.76, 0.28, sigil)), 0.0, 1.0);

      // Soft bleeding arcane halo around carved grooves
      const halo = Math.pow(sigil, 0.85);
      setPixel(emissive, tex, x, y, emR * halo, emG * halo, emB * halo, 1.0);
    }
  }
  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 6.0, false), 'Non-Color'),
    emissiveImg: makePackedImage(`${prefix}_emissive`, tex, tex, emissive, 'sRGB'),
  };
}

export function makeArcaneCrystalTextures(tex = 96, prefix = 'dungeon_crystal') {
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.10, 0.22, 1);
  const emissive = allocPixels(tex, tex, 0, 0, 0, 1);
  const height = new Float32Array(tex * tex);

  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;
      const n = fbm2(u, v, 6, 3, 1201);
      const cell = voronoiCrack2(u, v, 5, 1277);
      const vein = 1.0 - smoothstep(0.015, 0.16, cell.edge);
      // Rich root-to-tip & mid-belt luminous gradient so facets stay saturated & readable!
      const tip = smoothstep(0.0, 0.5, Math.abs(v - 0.5));
      const core = clamp01(0.35 + 0.65 * (1.0 - tip) + vein * 0.30 + (n - 0.5) * 0.16);

      height[y * tex + x] = clamp01(0.45 + vein * 0.28 + (n - 0.5) * 0.16);
      const r = lerp(0.04, 0.48, tip * 0.75 + vein * 0.35);
      const g = lerp(0.18, 0.88, core * (1.0 - tip * 0.45));
      const b = lerp(0.68, 1.00, core * 0.7 + 0.3);
      setPixel(albedo, tex, x, y, r, g, b, 1.0);
      setPixel(orm, tex, x, y, 1.0, clamp01(0.06 + n * 0.08), 0.22, 1.0);
      // Modulate emissive strength across height & veins so facets pop instead of blowing white
      const em = lerp(0.38, 0.96, core);
      setPixel(emissive, tex, x, y, r * em, g * em, b * em, 1.0);
    }
  }
  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 2.8, true), 'Non-Color'),
    emissiveImg: makePackedImage(`${prefix}_emissive`, tex, tex, emissive, 'sRGB'),
  };
}

// Dedicated horizontal repeating elder-rune glyph strip for altar cornice bands & side borders.
export function makeArcaneGlyphStripTextures(w = 192, h = 48, prefix = 'dungeon_rune_strip') {
  const albedo = allocPixels(w, h, 0, 0, 0, 1);
  const orm = allocPixels(w, h, 1, 0.72, 0, 1);
  const emissive = allocPixels(w, h, 0, 0, 0, 1);
  const height = new Float32Array(w * h);

  const numGlyphs = 12;
  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const u = (x + 0.5) / w;
      const v = (y + 0.5) / h;

      // Top & bottom thin glowing framing lines
      const border = Math.max(
        1.0 - smoothstep(0.025, 0.065, Math.abs(v - 0.14)),
        1.0 - smoothstep(0.025, 0.065, Math.abs(v - 0.86)),
      );

      // Discrete carved rune strokes in each horizontal glyph cell
      const cellX = u * numGlyphs;
      const id = Math.floor(cellX);
      const lx = (cellX % 1.0) - 0.5;
      const ly = v - 0.5;
      const inBand = smoothstep(0.20, 0.24, v) * (1.0 - smoothstep(0.76, 0.80, v));

      const stem = (1.0 - smoothstep(0.06, 0.14, Math.abs(lx))) * inBand;
      const diag1 = hash2(id, 3, 211) > 0.35
        ? (1.0 - smoothstep(0.06, 0.14, Math.abs((lx - ly * 0.55) - 0.08))) * inBand : 0.0;
      const diag2 = hash2(id, 7, 307) > 0.40
        ? (1.0 - smoothstep(0.06, 0.14, Math.abs((lx + ly * 0.55) + 0.08))) * inBand : 0.0;
      const cross = hash2(id, 11, 419) > 0.45
        ? (1.0 - smoothstep(0.05, 0.11, Math.abs(ly))) * (1.0 - smoothstep(0.18, 0.28, Math.abs(lx))) : 0.0;

      const sigil = clamp01(Math.max(border * 0.72, stem * 0.92, diag1 * 0.88, diag2 * 0.88, cross * 0.85));
      const stoneNoise = fbm2(u * 2.0, v, 8, 3, 601);
      height[y * w + x] = clamp01(0.72 - sigil * 0.52 + (stoneNoise - 0.5) * 0.14);

      const wave = Math.sin(u * Math.PI * 2.0) * 0.5 + 0.5;
      const emR = lerp(0.16, 0.54, wave);
      const emG = lerp(0.86, 0.32, wave);
      const emB = 1.0;

      const base = 0.09 + stoneNoise * 0.05;
      setPixel(albedo, w, x, y, lerp(base * 0.95, emR, sigil), lerp(base * 1.02, emG, sigil), lerp(base * 1.15, emB, sigil), 1.0);
      setPixel(orm, w, x, y, clamp01(lerp(0.82, 1.0, sigil)), clamp01(lerp(0.76, 0.30, sigil)), 0.0, 1.0);
      setPixel(emissive, w, x, y, emR * sigil, emG * sigil, emB * sigil, 1.0);
    }
  }
  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, w, h, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, w, h, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, w, h, heightToNormal(height, w, h, 4.5, true), 'Non-Color'),
    emissiveImg: makePackedImage(`${prefix}_emissive`, w, h, emissive, 'sRGB'),
  };
}

export function makeTerracottaGlazeTextures(tex = 128, prefix = 'dungeon_urn') {
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.56, 0, 1);
  const height = new Float32Array(tex * tex);

  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;

      // Subtle hairline crazing glaze cracks over warm soot-stained terracotta
      const crk = voronoiCrack2(u, v, 11, 1307);
      const crack = smoothstep(0.008, 0.028, crk.edge);
      const ribs = Math.sin(v * 14.0 * Math.PI * 2.0) * 0.5 + 0.5;
      const band = smoothstep(0.30, 0.42, v) * (1.0 - smoothstep(0.72, 0.84, v));
      const grime = fbm2(u, v, 6, 3, 1361);
      const glaze = smoothstep(0.30, 0.68, v + (grime - 0.5) * 0.24);

      const h = clamp01((0.46 + ribs * band * 0.20 + (grime - 0.5) * 0.14) * lerp(0.72, 1.0, crack));
      height[y * tex + x] = h;

      // Warm dark aged clay beneath cool charcoal-bronze glaze band
      const clayR = 0.34 + grime * 0.09;
      const clayG = 0.17 + grime * 0.05;
      const clayB = 0.11 + grime * 0.04;
      const glR = 0.16 + grime * 0.06;
      const glG = 0.14 + grime * 0.05;
      const glB = 0.13 + grime * 0.05;

      const cFade = lerp(0.68, 1.0, crack);
      const r = lerp(clayR, glR, glaze) * cFade;
      const g = lerp(clayG, glG, glaze) * cFade;
      const b = lerp(clayB, glB, glaze) * cFade;
      setPixel(albedo, tex, x, y, r, g, b, 1.0);

      const ao = clamp01((0.88 - (1.0 - ribs) * band * 0.16) * lerp(0.68, 1.0, crack));
      const rough = clamp01(lerp(0.84, 0.30 + grime * 0.20, glaze));
      setPixel(orm, tex, x, y, ao, rough, lerp(0.0, 0.14, glaze), 1.0);
    }
  }
  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 4.4, true), 'Non-Color'),
  };
}

export function makeAgedBoneTextures(tex = 96, prefix = 'dungeon_bone') {
  const albedo = allocPixels(tex, tex, 0, 0, 0, 1);
  const orm = allocPixels(tex, tex, 1, 0.78, 0, 1);
  const height = new Float32Array(tex * tex);
  for (let y = 0; y < tex; y++) {
    for (let x = 0; x < tex; x++) {
      const u = (x + 0.5) / tex;
      const v = (y + 0.5) / tex;
      const m = fbm2(u, v, 5, 4, 1511);
      const pores = fbm2(u, v, 24, 2, 1579);
      const stain = smoothstep(0.48, 0.82, m);
      height[y * tex + x] = clamp01(0.55 + (m - 0.5) * 0.22 + (pores - 0.5) * 0.18);

      const r = lerp(0.68, 0.42, stain) + (pores - 0.5) * 0.06;
      const g = lerp(0.62, 0.35, stain) + (pores - 0.5) * 0.05;
      const b = lerp(0.48, 0.24, stain) + (pores - 0.5) * 0.04;
      setPixel(albedo, tex, x, y, r, g, b, 1.0);
      setPixel(orm, tex, x, y, clamp01(0.92 - stain * 0.26), clamp01(0.72 + stain * 0.18), 0.0, 1.0);
    }
  }
  return {
    albedoImg: makePackedImage(`${prefix}_albedo`, tex, tex, albedo, 'sRGB'),
    ormImg: makePackedImage(`${prefix}_orm`, tex, tex, orm, 'Non-Color'),
    normalImg: makePackedImage(`${prefix}_normal`, tex, tex, heightToNormal(height, tex, tex, 3.2, true), 'Non-Color'),
  };
}

// ---------------------------------------------------------------------------
// Gothic Geometry Helpers (Blender Z-up; export.glb converts to Y-up)
// ---------------------------------------------------------------------------

// Cross/dot/normalize helpers
function vSub(a, b) { return [a[0] - b[0], a[1] - b[1], a[2] - b[2]]; }
function vAdd(a, b) { return [a[0] + b[0], a[1] + b[1], a[2] + b[2]]; }
function vScale(a, s) { return [a[0] * s, a[1] * s, a[2] * s]; }
function vCross(a, b) {
  return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
}
function vNorm(a) {
  const l = Math.hypot(a[0], a[1], a[2]) || 1.0;
  return [a[0] / l, a[1] / l, a[2] / l];
}

// Octagon ring of half-width hw and chamfer ch (at height z).
export function chamferRing(hw, ch, z) {
  const c = Math.max(0.0, hw - ch);
  return [
    [c, -hw, z], [hw, -c, z],
    [hw, c, z], [c, hw, z],
    [-c, hw, z], [-hw, c, z],
    [-hw, -c, z], [-c, -hw, z],
  ];
}

export function addChamferedPrism(mb, hw, ch, z0, z1, mat = 0, uvScale = 0.65, cx = 0, cy = 0) {
  const r0 = chamferRing(hw, ch, z0).map((p) => [p[0] + cx, p[1] + cy, p[2]]);
  const r1 = chamferRing(hw, ch, z1).map((p) => [p[0] + cx, p[1] + cy, p[2]]);
  let uAcc = 0;
  for (let i = 0; i < 8; i++) {
    const a0 = r0[i], b0 = r0[(i + 1) % 8];
    const a1 = r1[i], b1 = r1[(i + 1) % 8];
    const segLen = Math.hypot(b0[0] - a0[0], b0[1] - a0[1]) * uvScale;
    mb.addQuad(a0, b0, b1, a1,
      [uAcc, z0 * uvScale], [uAcc + segLen, z0 * uvScale],
      [uAcc + segLen, z1 * uvScale], [uAcc, z1 * uvScale], mat);
    uAcc += segLen;
  }
  for (let i = 0; i < 8; i++) {
    const a1 = r1[i], b1 = r1[(i + 1) % 8];
    const a0 = r0[i], b0 = r0[(i + 1) % 8];
    mb.addTri([cx, cy, z1], a1, b1,
      [0.5, 0.5], [0.5 + (a1[0] - cx) * uvScale, 0.5 + (a1[1] - cy) * uvScale],
      [0.5 + (b1[0] - cx) * uvScale, 0.5 + (b1[1] - cy) * uvScale], mat);
    mb.addTri([cx, cy, z0], b0, a0,
      [0.5, 0.5], [0.5 + (b0[0] - cx) * uvScale, 0.5 + (b0[1] - cy) * uvScale],
      [0.5 + (a0[0] - cx) * uvScale, 0.5 + (a0[1] - cy) * uvScale], mat);
  }
}

export function addTaperedChamferRing(mb, hw0, ch0, z0, hw1, ch1, z1, mat = 0, uvScale = 0.65, cx = 0, cy = 0) {
  const r0 = chamferRing(hw0, ch0, z0).map((p) => [p[0] + cx, p[1] + cy, p[2]]);
  const r1 = chamferRing(hw1, ch1, z1).map((p) => [p[0] + cx, p[1] + cy, p[2]]);
  let uAcc = 0;
  for (let i = 0; i < 8; i++) {
    const a0 = r0[i], b0 = r0[(i + 1) % 8];
    const a1 = r1[i], b1 = r1[(i + 1) % 8];
    const segLen = Math.hypot(b0[0] - a0[0], b0[1] - a0[1]) * uvScale;
    mb.addQuad(a0, b0, b1, a1,
      [uAcc, z0 * uvScale], [uAcc + segLen, z0 * uvScale],
      [uAcc + segLen, z1 * uvScale], [uAcc, z1 * uvScale], mat);
    uAcc += segLen;
  }
}

// Guaranteed outward-facing quad & tri emitters (checks cross product vs refCenter -> faceCenter).
export function addOutwardQuad(mb, p0, p1, p2, p3, uv0, uv1, uv2, uv3, mat, refCenter) {
  const n = vCross(vSub(p1, p0), vSub(p2, p0));
  const fc = [
    (p0[0] + p1[0] + p2[0] + p3[0]) * 0.25,
    (p0[1] + p1[1] + p2[1] + p3[1]) * 0.25,
    (p0[2] + p1[2] + p2[2] + p3[2]) * 0.25,
  ];
  const out = vSub(fc, refCenter);
  if (n[0] * out[0] + n[1] * out[1] + n[2] * out[2] >= 0) {
    mb.addQuad(p0, p1, p2, p3, uv0, uv1, uv2, uv3, mat);
  } else {
    mb.addQuad(p0, p3, p2, p1, uv0, uv3, uv2, uv1, mat);
  }
}

export function addOutwardTri(mb, p0, p1, p2, uv0, uv1, uv2, mat, refCenter) {
  const n = vCross(vSub(p1, p0), vSub(p2, p0));
  const fc = [
    (p0[0] + p1[0] + p2[0]) / 3,
    (p0[1] + p1[1] + p2[1]) / 3,
    (p0[2] + p1[2] + p2[2]) / 3,
  ];
  const out = vSub(fc, refCenter);
  if (n[0] * out[0] + n[1] * out[1] + n[2] * out[2] >= 0) {
    mb.addTri(p0, p1, p2, uv0, uv1, uv2, mat);
  } else {
    mb.addTri(p0, p2, p1, uv0, uv2, uv1, mat);
  }
}

// Guaranteed outward-facing watertight hollow annular ring/cup (outer wall, inner wall, top & bottom lips).
export function addHollowRimCup(mb, cx, cy, z0, z1, rOut0, rOut1, rIn0, rIn1, segs, mat = 0, uvU = 2.0, uvV = 0.5) {
  for (let i = 0; i < segs; i++) {
    const a0 = (i / segs) * Math.PI * 2;
    const a1 = ((i + 1) / segs) * Math.PI * 2;
    const c0 = Math.cos(a0), s0 = Math.sin(a0);
    const c1 = Math.cos(a1), s1 = Math.sin(a1);
    const u0 = (i / segs) * uvU, u1 = ((i + 1) / segs) * uvU;

    const ob0 = [cx + rOut0 * c0, cy + rOut0 * s0, z0];
    const ob1 = [cx + rOut0 * c1, cy + rOut0 * s1, z0];
    const ot1 = [cx + rOut1 * c1, cy + rOut1 * s1, z1];
    const ot0 = [cx + rOut1 * c0, cy + rOut1 * s0, z1];

    const ib0 = [cx + rIn0 * c0, cy + rIn0 * s0, z0];
    const ib1 = [cx + rIn0 * c1, cy + rIn0 * s1, z0];
    const it1 = [cx + rIn1 * c1, cy + rIn1 * s1, z1];
    const it0 = [cx + rIn1 * c0, cy + rIn1 * s0, z1];

    const midC = [cx, cy, (z0 + z1) * 0.5];
    const midA = a0 + (a1 - a0) * 0.5;
    const innerRef = [cx + Math.cos(midA) * (rOut1 + 1.0), cy + Math.sin(midA) * (rOut1 + 1.0), (z0 + z1) * 0.5];

    // Outer wall faces outward (+R)
    addOutwardQuad(mb, ob0, ob1, ot1, ot0, [u0, 0], [u1, 0], [u1, uvV], [u0, uvV], mat, midC);
    // Inner wall faces inward toward cup center (-R)
    addOutwardQuad(mb, ib1, ib0, it0, it1, [u1, 0], [u0, 0], [u0, uvV], [u1, uvV], mat, innerRef);
    // Top flat rim lip faces strictly +Z
    addOutwardQuad(mb, ot0, ot1, it1, it0, [u0, 0], [u1, 0], [u1, 0.2], [u0, 0.2], mat, [cx, cy, z1 - 1.0]);
    // Bottom flat rim lip faces strictly -Z
    addOutwardQuad(mb, ob1, ob0, ib0, ib1, [u1, 0], [u0, 0], [u0, 0.2], [u1, 0.2], mat, [cx, cy, z0 + 1.0]);
  }
}

// Guaranteed outward-facing box with UV axes rotated 90° on front/back/side walls so plank grain runs vertically!
export function addVerticalGrainBox(mb, x0, x1, y0, y1, z0, z1, mat = 0, uvScale = 1.0) {
  const c = [(x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5];
  const sx = (x1 - x0) * uvScale, sy = (y1 - y0) * uvScale, sz = (z1 - z0) * uvScale;
  addOutwardQuad(mb, [x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1], [0, 0], [0, sx], [sy, sx], [sy, 0], mat, c);
  addOutwardQuad(mb, [x0, y1, z0], [x1, y1, z0], [x1, y0, z0], [x0, y0, z0], [0, 0], [0, sx], [sy, sx], [sy, 0], mat, c);
  addOutwardQuad(mb, [x1, y0, z0], [x1, y1, z0], [x1, y1, z1], [x1, y0, z1], [0, 0], [0, sy], [sz, sy], [sz, 0], mat, c);
  addOutwardQuad(mb, [x0, y1, z0], [x0, y0, z0], [x0, y0, z1], [x0, y1, z1], [0, 0], [0, sy], [sz, sy], [sz, 0], mat, c);
  // Front (-Y) and Back (+Y) faces: swap U/V so wood grain runs strictly vertically along Z!
  addOutwardQuad(mb, [x1, y1, z0], [x0, y1, z0], [x0, y1, z1], [x1, y1, z1], [0, 0], [0, sx], [sz, sx], [sz, 0], mat, c);
  addOutwardQuad(mb, [x0, y0, z0], [x1, y0, z0], [x1, y0, z1], [x0, y0, z1], [0, 0], [0, sx], [sz, sx], [sz, 0], mat, c);
}

// Guaranteed outward-facing axis-aligned box (no reliance on bmesh recalc_normals).
export function addSolidBox(mb, x0, x1, y0, y1, z0, z1, mat = 0, uvScale = 1.0) {
  const c = [(x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5];
  const sx = (x1 - x0) * uvScale, sy = (y1 - y0) * uvScale, sz = (z1 - z0) * uvScale;
  addOutwardQuad(mb, [x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1], [0, 0], [sx, 0], [sx, sy], [0, sy], mat, c);
  addOutwardQuad(mb, [x0, y1, z0], [x1, y1, z0], [x1, y0, z0], [x0, y0, z0], [0, 0], [sx, 0], [sx, sy], [0, sy], mat, c);
  addOutwardQuad(mb, [x1, y0, z0], [x1, y1, z0], [x1, y1, z1], [x1, y0, z1], [0, 0], [sy, 0], [sy, sz], [0, sz], mat, c);
  addOutwardQuad(mb, [x0, y1, z0], [x0, y0, z0], [x0, y0, z1], [x0, y1, z1], [0, 0], [sy, 0], [sy, sz], [0, sz], mat, c);
  addOutwardQuad(mb, [x1, y1, z0], [x0, y1, z0], [x0, y1, z1], [x1, y1, z1], [0, 0], [sx, 0], [sx, sz], [0, sz], mat, c);
  addOutwardQuad(mb, [x0, y0, z0], [x1, y0, z0], [x1, y0, z1], [x0, y0, z1], [0, 0], [sx, 0], [sx, sz], [0, sz], mat, c);
}

// Smooth welded lathe with zero degenerate pole triangles (caps use center fan triangles!).
export function addLatheClean(mb, profile, segments, mat = 0, uvU = 1.0, uvV = 1.0) {
  const arc = [0];
  for (let j = 1; j < profile.length; j++) {
    const dr = profile[j][0] - profile[j - 1][0];
    const dz = profile[j][1] - profile[j - 1][1];
    arc.push(arc[j - 1] + Math.hypot(dr, dz));
  }
  const total = arc[arc.length - 1] || 1;
  const vs = arc.map((a) => (a / total) * uvV);

  for (let j = 0; j < profile.length - 1; j++) {
    const [r0, z0] = profile[j];
    const [r1, z1] = profile[j + 1];
    if (r0 < 1e-4 && r1 < 1e-4) continue;
    const v0 = vs[j], v1 = vs[j + 1];
    const cz = (z0 + z1) * 0.5;
    for (let i = 0; i < segments; i++) {
      const a0 = (i / segments) * Math.PI * 2;
      const a1 = ((i + 1) / segments) * Math.PI * 2;
      const u0 = (i / segments) * uvU;
      const u1 = ((i + 1) / segments) * uvU;
      const c0 = Math.cos(a0), s0 = Math.sin(a0);
      const c1 = Math.cos(a1), s1 = Math.sin(a1);
      if (r0 < 1e-4) {
        // First cap fan (exterior base floor of vessel): strictly faces -Z (downward)
        const p0 = [0, 0, z0], p1 = [r1 * c0, r1 * s0, z1], p2 = [r1 * c1, r1 * s1, z1];
        addOutwardTri(mb, p0, p1, p2, [(u0 + u1) * 0.5, v0], [u0, v1], [u1, v1], mat, [0, 0, z0 + 1.0]);
      } else if (r1 < 1e-4) {
        // Final cap fan (interior bottom floor of hollow urn/brazier bowl): strictly faces +Z (upward!)
        const p0 = [r0 * c0, r0 * s0, z0], p1 = [r0 * c1, r0 * s1, z0], p2 = [0, 0, z1];
        addOutwardTri(mb, p0, p1, p2, [u0, v0], [u1, v0], [(u0 + u1) * 0.5, v1], mat, [0, 0, z1 - 1.0]);
      } else {
        const p00 = [r0 * c0, r0 * s0, z0];
        const p10 = [r0 * c1, r0 * s1, z0];
        const p11 = [r1 * c1, r1 * s1, z1];
        const p01 = [r1 * c0, r1 * s0, z1];
        mb.addQuad(p00, p10, p11, p01, [u0, v0], [u1, v0], [u1, v1], [u0, v1], mat);
        void cz;
      }
    }
  }
}

// Rectangular box with bevelled top/bottom/side edges — 100% mathematically guaranteed outward winding!
export function addBeveledBox(mb, x0, x1, y0, y1, z0, z1, bev = 0.02, mat = 0, uvScale = 0.8) {
  const b = Math.min(bev, (x1 - x0) * 0.3, (y1 - y0) * 0.3, (z1 - z0) * 0.3);
  if (b <= 1e-4) {
    addSolidBox(mb, x0, x1, y0, y1, z0, z1, mat, uvScale);
    return;
  }
  const xi0 = x0 + b, xi1 = x1 - b;
  const yi0 = y0 + b, yi1 = y1 - b;
  const zi0 = z0 + b, zi1 = z1 - b;
  const c = [(x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5];
  const sx = (x1 - x0) * uvScale, sy = (y1 - y0) * uvScale, sz = (z1 - z0) * uvScale;
  const bs = b * uvScale;

  // Inner 6 main flat faces
  addOutwardQuad(mb, [xi0, yi0, z1], [xi1, yi0, z1], [xi1, yi1, z1], [xi0, yi1, z1], [0, 0], [sx, 0], [sx, sy], [0, sy], mat, c);
  addOutwardQuad(mb, [xi0, yi1, z0], [xi1, yi1, z0], [xi1, yi0, z0], [xi0, yi0, z0], [0, 0], [sx, 0], [sx, sy], [0, sy], mat, c);
  addOutwardQuad(mb, [x1, yi0, zi0], [x1, yi1, zi0], [x1, yi1, zi1], [x1, yi0, zi1], [0, 0], [sy, 0], [sy, sz], [0, sz], mat, c);
  addOutwardQuad(mb, [x0, yi1, zi0], [x0, yi0, zi0], [x0, yi0, zi1], [x0, yi1, zi1], [0, 0], [sy, 0], [sy, sz], [0, sz], mat, c);
  addOutwardQuad(mb, [xi1, y1, zi0], [xi0, y1, zi0], [xi0, y1, zi1], [xi1, y1, zi1], [0, 0], [sx, 0], [sx, sz], [0, sz], mat, c);
  addOutwardQuad(mb, [xi0, y0, zi0], [xi1, y0, zi0], [xi1, y0, zi1], [xi0, y0, zi1], [0, 0], [sx, 0], [sx, sz], [0, sz], mat, c);

  // 4 vertical corner chamfers
  addOutwardQuad(mb, [xi1, y0, zi0], [x1, yi0, zi0], [x1, yi0, zi1], [xi1, y0, zi1], [0, 0], [bs, 0], [bs, sz], [0, sz], mat, c);
  addOutwardQuad(mb, [x1, yi1, zi0], [xi1, y1, zi0], [xi1, y1, zi1], [x1, yi1, zi1], [0, 0], [bs, 0], [bs, sz], [0, sz], mat, c);
  addOutwardQuad(mb, [xi0, y1, zi0], [x0, yi1, zi0], [x0, yi1, zi1], [xi0, y1, zi1], [0, 0], [bs, 0], [bs, sz], [0, sz], mat, c);
  addOutwardQuad(mb, [x0, yi0, zi0], [xi0, y0, zi0], [xi0, y0, zi1], [x0, yi0, zi1], [0, 0], [bs, 0], [bs, sz], [0, sz], mat, c);

  // Top 4 bevel edges
  addOutwardQuad(mb, [xi0, y0, zi1], [xi1, y0, zi1], [xi1, yi0, z1], [xi0, yi0, z1], [0, 0], [sx, 0], [sx, bs], [0, bs], mat, c);
  addOutwardQuad(mb, [xi1, y1, zi1], [xi0, y1, zi1], [xi0, yi1, z1], [xi1, yi1, z1], [0, 0], [sx, 0], [sx, bs], [0, bs], mat, c);
  addOutwardQuad(mb, [x1, yi0, zi1], [x1, yi1, zi1], [xi1, yi1, z1], [xi1, yi0, z1], [0, 0], [sy, 0], [sy, bs], [0, bs], mat, c);
  addOutwardQuad(mb, [x0, yi1, zi1], [x0, yi0, zi1], [xi0, yi0, z1], [xi0, yi1, z1], [0, 0], [sy, 0], [sy, bs], [0, bs], mat, c);

  // Bottom 4 bevel edges
  addOutwardQuad(mb, [xi1, y0, zi0], [xi0, y0, zi0], [xi0, yi0, z0], [xi1, yi0, z0], [0, 0], [sx, 0], [sx, bs], [0, bs], mat, c);
  addOutwardQuad(mb, [xi0, y1, zi0], [xi1, y1, zi0], [xi1, yi1, z0], [xi0, yi1, z0], [0, 0], [sx, 0], [sx, bs], [0, bs], mat, c);
  addOutwardQuad(mb, [x1, yi1, zi0], [x1, yi0, zi0], [xi1, yi0, z0], [xi1, yi1, z0], [0, 0], [sy, 0], [sy, bs], [0, bs], mat, c);
  addOutwardQuad(mb, [x0, yi0, zi0], [x0, yi1, zi0], [xi0, yi1, z0], [xi0, yi0, z0], [0, 0], [sy, 0], [sy, bs], [0, bs], mat, c);

  // 8 corner triangles
  addOutwardTri(mb, [xi1, y0, zi1], [x1, yi0, zi1], [xi1, yi0, z1], [0, 0], [bs, 0], [bs * 0.5, bs], mat, c);
  addOutwardTri(mb, [x1, yi1, zi1], [xi1, y1, zi1], [xi1, yi1, z1], [0, 0], [bs, 0], [bs * 0.5, bs], mat, c);
  addOutwardTri(mb, [xi0, y1, zi1], [x0, yi1, zi1], [xi0, yi1, z1], [0, 0], [bs, 0], [bs * 0.5, bs], mat, c);
  addOutwardTri(mb, [x0, yi0, zi1], [xi0, y0, zi1], [xi0, yi0, z1], [0, 0], [bs, 0], [bs * 0.5, bs], mat, c);

  addOutwardTri(mb, [x1, yi0, zi0], [xi1, y0, zi0], [xi1, yi0, z0], [0, 0], [bs, 0], [bs * 0.5, bs], mat, c);
  addOutwardTri(mb, [xi1, y1, zi0], [x1, yi1, zi0], [xi1, yi1, z0], [0, 0], [bs, 0], [bs * 0.5, bs], mat, c);
  addOutwardTri(mb, [x0, yi1, zi0], [xi0, y1, zi0], [xi0, yi1, z0], [0, 0], [bs, 0], [bs * 0.5, bs], mat, c);
  addOutwardTri(mb, [xi0, y0, zi0], [x0, yi0, zi0], [xi0, yi0, z0], [0, 0], [bs, 0], [bs * 0.5, bs], mat, c);
}

// Vertical cylinder (or tapered cone/frustum) centered at (cx, cy), Z from z0 to z1.
export function addCylinder(mb, cx, cy, z0, z1, r0, r1, segs, mat = 0, uvU = 1.0, uvV = 1.0, caps = true) {
  for (let i = 0; i < segs; i++) {
    const a0 = (i / segs) * Math.PI * 2;
    const a1 = ((i + 1) / segs) * Math.PI * 2;
    const c0 = Math.cos(a0), s0 = Math.sin(a0);
    const c1 = Math.cos(a1), s1 = Math.sin(a1);
    const p00 = [cx + r0 * c0, cy + r0 * s0, z0];
    const p10 = [cx + r0 * c1, cy + r0 * s1, z0];
    const p11 = [cx + r1 * c1, cy + r1 * s1, z1];
    const p01 = [cx + r1 * c0, cy + r1 * s0, z1];
    const u0 = (i / segs) * uvU;
    const u1 = ((i + 1) / segs) * uvU;
    if (r1 < 1e-4 && r0 > 1e-4) {
      mb.addTri(p00, p10, [cx, cy, z1], [u0, 0], [u1, 0], [(u0 + u1) * 0.5, uvV], mat);
    } else if (r0 < 1e-4 && r1 > 1e-4) {
      mb.addTri([cx, cy, z0], p11, p01, [(u0 + u1) * 0.5, 0], [u1, uvV], [u0, uvV], mat);
    } else {
      mb.addQuad(p00, p10, p11, p01, [u0, 0], [u1, 0], [u1, uvV], [u0, uvV], mat);
    }
    if (caps) {
      if (r1 > 1e-4) {
        mb.addTri([cx, cy, z1], p01, p11, [0.5, 0.5], [0.5 + 0.5 * c0, 0.5 + 0.5 * s0], [0.5 + 0.5 * c1, 0.5 + 0.5 * s1], mat);
      }
      if (r0 > 1e-4) {
        mb.addTri([cx, cy, z0], p10, p00, [0.5, 0.5], [0.5 + 0.5 * c1, 0.5 + 0.5 * s1], [0.5 + 0.5 * c0, 0.5 + 0.5 * s0], mat);
      }
    }
  }
}

// Swept polygonal tube along an array of 3D points with optional per-point radii.
export function addTubePath(mb, points, radii, segs, mat = 0, uvScale = 1.5, closed = false, capEnds = true) {
  const n = points.length;
  if (n < 2) return;
  const rs = Array.isArray(radii) ? radii : points.map(() => radii);
  const rings = [];
  let prevN = null;

  for (let i = 0; i < n; i++) {
    const prev = points[i === 0 ? (closed ? n - 1 : 0) : i - 1];
    const next = points[i === n - 1 ? (closed ? 0 : n - 1) : i + 1];
    const tangent = vNorm(vSub(next, prev));
    if (!prevN) {
      const ref = Math.abs(tangent[2]) < 0.85 ? [0, 0, 1] : [1, 0, 0];
      prevN = vNorm(vCross(tangent, ref));
    } else {
      // Parallel transport normal projection
      const dot = prevN[0] * tangent[0] + prevN[1] * tangent[1] + prevN[2] * tangent[2];
      prevN = vNorm(vSub(prevN, vScale(tangent, dot)));
    }
    const binorm = vNorm(vCross(tangent, prevN));
    const ring = [];
    for (let s = 0; s < segs; s++) {
      const a = (s / segs) * Math.PI * 2;
      const ca = Math.cos(a), sa = Math.sin(a);
      ring.push(vAdd(points[i], vAdd(vScale(prevN, ca * rs[i]), vScale(binorm, sa * rs[i]))));
    }
    rings.push(ring);
  }

  let vAcc = 0;
  const count = closed ? n : n - 1;
  for (let i = 0; i < count; i++) {
    const j = (i + 1) % n;
    const segLen = Math.hypot(
      points[j][0] - points[i][0],
      points[j][1] - points[i][1],
      points[j][2] - points[i][2],
    ) * uvScale;
    for (let s = 0; s < segs; s++) {
      const sn = (s + 1) % segs;
      const u0 = (s / segs) * uvScale * 0.5;
      const u1 = ((s + 1) / segs) * uvScale * 0.5;
      mb.addQuad(rings[i][s], rings[i][sn], rings[j][sn], rings[j][s],
        [u0, vAcc], [u1, vAcc], [u1, vAcc + segLen], [u0, vAcc + segLen], mat);
    }
    vAcc += segLen;
  }
  if (!closed && capEnds) {
    const p0 = points[0], pn = points[n - 1];
    for (let s = 0; s < segs; s++) {
      const sn = (s + 1) % segs;
      mb.addTri(p0, rings[0][sn], rings[0][s], [0.5, 0.5], [0, 1], [1, 1], mat);
      mb.addTri(pn, rings[n - 1][s], rings[n - 1][sn], [0.5, 0.5], [0, 1], [1, 1], mat);
    }
  }
}

// Raised domed/pyramidal iron rivet pointing along normal dir.
export function addRivet(mb, center, normal, radius = 0.018, height = 0.014, mat = 1) {
  const n = vNorm(normal);
  const ref = Math.abs(n[2]) < 0.85 ? [0, 0, 1] : [1, 0, 0];
  const tx = vNorm(vCross(n, ref));
  const ty = vNorm(vCross(n, tx));
  const apex = vAdd(center, vScale(n, height));
  const corners = [];
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2;
    corners.push(vAdd(center, vAdd(vScale(tx, Math.cos(a) * radius), vScale(ty, Math.sin(a) * radius))));
  }
  for (let i = 0; i < 6; i++) {
    const j = (i + 1) % 6;
    mb.addTri(corners[i], corners[j], apex, [0, 0], [1, 0], [0.5, 1], mat);
  }
}

// Forged 4-sided pyramid spike pointing along dir from base center.
export function addSpike(mb, baseCenter, dir, baseRadius, length, mat = 1) {
  const n = vNorm(dir);
  const ref = Math.abs(n[2]) < 0.85 ? [0, 0, 1] : [1, 0, 0];
  const tx = vNorm(vCross(n, ref));
  const ty = vNorm(vCross(n, tx));
  const tip = vAdd(baseCenter, vScale(n, length));
  const pts = [
    vAdd(baseCenter, vAdd(vScale(tx, baseRadius), vScale(ty, baseRadius))),
    vAdd(baseCenter, vAdd(vScale(tx, -baseRadius), vScale(ty, baseRadius))),
    vAdd(baseCenter, vAdd(vScale(tx, -baseRadius), vScale(ty, -baseRadius))),
    vAdd(baseCenter, vAdd(vScale(tx, baseRadius), vScale(ty, -baseRadius))),
  ];
  for (let i = 0; i < 4; i++) {
    const j = (i + 1) % 4;
    mb.addTri(pts[i], pts[j], tip, [0, 0], [0.5, 0], [0.25, 0.8], mat);
  }
  mb.addQuad(pts[3], pts[2], pts[1], pts[0], [0, 0], [0.5, 0], [0.5, 0.5], [0, 0.5], mat);
}

// Draping interlocking iron chain along a catenary between pA and pB.
export function addCatenaryChain(mb, pA, pB, sag, numLinks, linkRadius, tubeR, mat = 1) {
  for (let i = 0; i < numLinks; i++) {
    const t = (i + 0.5) / numLinks;
    const x = lerp(pA[0], pB[0], t);
    const y = lerp(pA[1], pB[1], t);
    const droop = 4.0 * sag * t * (1.0 - t);
    const z = lerp(pA[2], pB[2], t) - droop;

    const dt = 0.02;
    const t0 = Math.max(0, t - dt), t1 = Math.min(1, t + dt);
    const tx = lerp(pA[0], pB[0], t1) - lerp(pA[0], pB[0], t0);
    const ty = lerp(pA[1], pB[1], t1) - lerp(pA[1], pB[1], t0);
    const tz = (lerp(pA[2], pB[2], t1) - 4 * sag * t1 * (1 - t1)) - (lerp(pA[2], pB[2], t0) - 4 * sag * t0 * (1 - t0));
    const tang = vNorm([tx, ty, tz]);
    const ref = Math.abs(tang[2]) < 0.85 ? [0, 0, 1] : [1, 0, 0];
    let n1 = vNorm(vCross(tang, ref));
    let n2 = vNorm(vCross(tang, n1));
    if (i % 2 === 1) {
      const tmp = n1;
      n1 = n2;
      n2 = vScale(tmp, -1);
    }
    const pts = [];
    for (let k = 0; k < 6; k++) {
      const a = (k / 6) * Math.PI * 2;
      const u = Math.cos(a) * linkRadius * 1.45;
      const w = Math.sin(a) * linkRadius * 0.72;
      pts.push([
        x + tang[0] * u + n1[0] * w,
        y + tang[1] * u + n1[1] * w,
        z + tang[2] * u + n1[2] * w,
      ]);
    }
    addTubePath(mb, pts, tubeR, 4, mat, 1.0, true, false);
  }
}

// Sculpted UV sphere/ellipsoid with optional deterministic lumpy displacement (embers, rubble, skull parts).
export function addSculptedBlob(mb, cx, cy, cz, rx, ry, rz, rings, segs, mat = 0, dispFn = null, uvScale = 1.0) {
  const grid = [];
  for (let j = 0; j <= rings; j++) {
    const v = j / rings;
    const phi = v * Math.PI;
    const sp = Math.sin(phi), cp = Math.cos(phi);
    const row = [];
    for (let i = 0; i < segs; i++) {
      const u = i / segs;
      const th = u * Math.PI * 2;
      const dx = sp * Math.cos(th);
      const dy = sp * Math.sin(th);
      const dz = cp;
      const s = dispFn ? dispFn(dx, dy, dz, u, v) : 1.0;
      row.push([cx + dx * rx * s, cy + dy * ry * s, cz + dz * rz * s, u * uvScale, v * uvScale]);
    }
    grid.push(row);
  }
  const c = [cx, cy, cz];
  for (let j = 0; j < rings; j++) {
    for (let i = 0; i < segs; i++) {
      const inx = (i + 1) % segs;
      const p00 = grid[j][i], p10 = grid[j][inx];
      const p11 = grid[j + 1][inx], p01 = grid[j + 1][i];
      if (j === 0) {
        addOutwardTri(mb, [p00[0], p00[1], p00[2]], [p01[0], p01[1], p01[2]], [p11[0], p11[1], p11[2]],
          [p00[3], p00[4]], [p01[3], p01[4]], [p11[3], p11[4]], mat, c);
      } else if (j === rings - 1) {
        addOutwardTri(mb, [p00[0], p00[1], p00[2]], [p01[0], p01[1], p01[2]], [p10[0], p10[1], p10[2]],
          [p00[3], p00[4]], [p01[3], p01[4]], [p10[3], p10[4]], mat, c);
      } else {
        addOutwardQuad(mb, [p00[0], p00[1], p00[2]], [p01[0], p01[1], p01[2]], [p11[0], p11[1], p11[2]], [p10[0], p10[1], p10[2]],
          [p00[3], p00[4]], [p01[3], p01[4]], [p11[3], p11[4]], [p10[3], p10[4]], mat, c);
      }
    }
  }
}

// Pointed gothic lancet arch built from individual wedge voussoirs in the X-Z plane (centered at x=0, springing at z=zSpring).
// y0..y1 is depth along Blender Y axis. Returns exact apex Z for keystone capping.
export function addPointedArchVoussoirs(mb, halfSpan, rise, y0, y1, blockThick, numPerSide, mat = 0, uvScale = 0.65) {
  // True two-center gothic arch: each side arc has center shifted horizontally toward opposite side
  const shift = halfSpan * 0.42;
  const rInner = Math.hypot(halfSpan + shift, 0);
  // Solve apex height from two-center intersection at x=0
  const maxAng = Math.acos(shift / rInner);
  const scaleZ = rise / (rInner * Math.sin(maxAng));

  const sampleSide = (side, t, radialOffset) => {
    // side = -1 (left arc rising to apex) or +1 (right arc)
    const ang = t * maxAng;
    const r = rInner + radialOffset;
    const cx = -side * shift;
    const x = cx + side * Math.cos(ang) * r;
    const z = zBase + Math.sin(ang) * r * scaleZ;
    return [x, z];
  };
  let zBase = 0;

  return (zSpring) => {
    zBase = zSpring;
    for (const side of [-1, 1]) {
      for (let i = 0; i < numPerSide; i++) {
        const t0 = i / numPerSide + 0.004;
        const t1 = (i + 1) / numPerSide - 0.004;
        // Subtle proud alternate voussoir relief for carved gothic masonry feel
        const proud = (i % 2 === 0 ? 0.032 : 0.006);
        const thick = blockThick + (i % 2 === 0 ? 0.025 : 0.0);
        const i0 = sampleSide(side, t0, 0.0);
        const i1 = sampleSide(side, t1, 0.0);
        const o0 = sampleSide(side, t0, thick);
        const o1 = sampleSide(side, t1, thick);

        const yf = y0 - proud;
        const yb = y1 + proud;
        // Center of this individual voussoir wedge guarantees 100% outward CCW winding on all 6 faces!
        const vc = [
          (i0[0] + i1[0] + o0[0] + o1[0]) * 0.25,
          (yf + yb) * 0.5,
          (i0[1] + i1[1] + o0[1] + o1[1]) * 0.25,
        ];
        const uvY = uvScale * (yb - yf);
        addOutwardQuad(mb, [i0[0], yf, i0[1]], [o0[0], yf, o0[1]], [o1[0], yf, o1[1]], [i1[0], yf, i1[1]], [0, 0], [0.5, 0], [0.5, 0.5], [0, 0.5], mat, vc);
        addOutwardQuad(mb, [i0[0], yb, i0[1]], [o0[0], yb, o0[1]], [o1[0], yb, o1[1]], [i1[0], yb, i1[1]], [0, 0], [0.5, 0], [0.5, 0.5], [0, 0.5], mat, vc);
        addOutwardQuad(mb, [i0[0], yb, i0[1]], [i0[0], yf, i0[1]], [i1[0], yf, i1[1]], [i1[0], yb, i1[1]], [0, 0], [uvY, 0], [uvY, 0.5], [0, 0.5], mat, vc);
        addOutwardQuad(mb, [o1[0], yb, o1[1]], [o1[0], yf, o1[1]], [o0[0], yf, o0[1]], [o0[0], yb, o0[1]], [0, 0], [uvY, 0], [uvY, 0.5], [0, 0.5], mat, vc);
        addOutwardQuad(mb, [o0[0], yf, o0[1]], [i0[0], yf, i0[1]], [i0[0], yb, i0[1]], [o0[0], yb, o0[1]], [0, 0], [0.4, 0], [0.4, 0.5], [0, 0.5], mat, vc);
        addOutwardQuad(mb, [i1[0], yf, i1[1]], [o1[0], yf, o1[1]], [o1[0], yb, o1[1]], [i1[0], yb, i1[1]], [0, 0], [0.4, 0], [0.4, 0.5], [0, 0.5], mat, vc);
      }
    }
    // Fix keystone trapezoid crowning the apex
    const apexZ = zSpring + rise;
    const kwBot = 0.14;
    const kwTop = 0.24;
    const kh = blockThick + 0.04;
    const ky0 = y0 - 0.025;
    const ky1 = y1 + 0.025;
    const kc = [0, (ky0 + ky1) * 0.5, apexZ + kh * 0.4];
    addOutwardQuad(mb, [-kwBot, ky0, apexZ - 0.05], [kwBot, ky0, apexZ - 0.05], [kwTop, ky0, apexZ + kh], [-kwTop, ky0, apexZ + kh], [0, 0], [0.6, 0], [0.7, 0.6], [0, 0.6], mat, kc);
    addOutwardQuad(mb, [kwBot, ky1, apexZ - 0.05], [-kwBot, ky1, apexZ - 0.05], [-kwTop, ky1, apexZ + kh], [kwTop, ky1, apexZ + kh], [0, 0], [0.6, 0], [0.7, 0.6], [0, 0.6], mat, kc);
    addOutwardQuad(mb, [-kwTop, ky0, apexZ + kh], [kwTop, ky0, apexZ + kh], [kwTop, ky1, apexZ + kh], [-kwTop, ky1, apexZ + kh], [0, 0], [0.6, 0], [0.6, 0.8], [0, 0.8], mat, kc);
    addOutwardQuad(mb, [kwBot, ky0, apexZ - 0.05], [-kwBot, ky0, apexZ - 0.05], [-kwBot, ky1, apexZ - 0.05], [kwBot, ky1, apexZ - 0.05], [0, 0], [0.6, 0], [0.6, 0.8], [0, 0.8], mat, kc);
    addOutwardQuad(mb, [kwBot, ky0, apexZ - 0.05], [kwBot, ky1, apexZ - 0.05], [kwTop, ky1, apexZ + kh], [kwTop, ky0, apexZ + kh], [0, 0], [0.8, 0], [0.8, 0.6], [0, 0.6], mat, kc);
    addOutwardQuad(mb, [-kwBot, ky1, apexZ - 0.05], [-kwBot, ky0, apexZ - 0.05], [-kwTop, ky0, apexZ + kh], [-kwTop, ky1, apexZ + kh], [0, 0], [0.8, 0], [0.8, 0.6], [0, 0.6], mat, kc);
    return apexZ;
  };
}

// Evaluate gothic pointed arch height z(x) above zSpring for a given x within [-halfSpan, halfSpan].
export function pointedArchZ(x, halfSpan, rise, zSpring) {
  const ax = Math.min(Math.abs(x), halfSpan);
  const shift = halfSpan * 0.42;
  const rInner = Math.hypot(halfSpan + shift, 0);
  const maxAng = Math.acos(shift / rInner);
  const scaleZ = rise / (rInner * Math.sin(maxAng));
  const cosAng = Math.min(1.0, (ax + shift) / rInner);
  const ang = Math.acos(cosAng);
  return zSpring + Math.sin(ang) * rInner * scaleZ;
}

// Do NOT run bmesh recalc_normals on multi-shell intersecting geometry (it flips open/overlapping shells);
// all dungeon geometry helpers emit mathematically guaranteed outward CCW winding directly.
// When smooth=true, weld coincident seam vertices (threshold 50 um) preserving per-loop UVs,
// enable smooth shading, and apply an angle-based Edge Split modifier so curved surfaces
// (urn, skull, bones, brazier bowl, chains) shade genuinely smooth while hard bevels stay crisp!
export async function finalizeDungeonAsset(name, mb, materials, outPath, smooth = false, splitAngleDeg = 52) {
  const ob = await mb.upload(name, materials);
  if (smooth) {
    bpy.ops.object.select_all({ action: 'DESELECT' });
    ob.select_set(true);
    C.view_layer.objects.active = ob;
    bpy.ops.object.mode_set({ mode: 'EDIT' });
    bpy.ops.mesh.select_all({ action: 'SELECT' });
    bpy.ops.mesh.remove_doubles({ threshold: 0.00005 });
    bpy.ops.object.mode_set({ mode: 'OBJECT' });
  }
  await ba.mesh.bmesh_ops({
    object: name,
    ops: [
      { op: 'triangulate', quad_method: 'FIXED', ngon_method: 'EAR_CLIP' },
      { op: 'set_smooth_shading', smooth },
    ],
  });
  if (smooth) {
    const es = ob.modifiers.new('EdgeSplit', 'EDGE_SPLIT');
    es.use_edge_angle = true;
    es.use_edge_sharp = false;
    es.split_angle = (splitAngleDeg * Math.PI) / 180.0;
  }
  const exp = await exportGlbWithTextures(outPath, [ob]);
  return {
    out: exp.filepath,
    materials: ob.data.materials.length,
    polygons: ob.data.polygons.length,
    uv_layers: ob.data.uv_layers.length,
  };
}
