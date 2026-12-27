#!/usr/bin/env node
/**
 * Converts a chroma-key (#00FF00 green screen) Nano Banana foreground cutout into a
 * spill-suppressed, edge-cleaned, bleed-protected 4K (3840x2160) RGBA WebP parallax plane.
 */
import fsp from "node:fs/promises";
import path from "node:path";
import process from "node:process";
import { parseArgs } from "node:util";
import { createRequire } from "node:module";

const requireFromParallax = createRequire(
  "/Users/kevin/.t3/userdata/providers/antigravity/ac0a3dfd6dddb20962cecff6ee5fe65e19d3923be20e52c5ab52ff877f7e4c32/antigravity-acp/brain/1b54a7c5-655f-468f-9660-009eba9d8926/scratch/gemini-skills/nano-banana-parallax/scripts/package.json",
);
const sharp = requireFromParallax("sharp");

const { values } = parseArgs({
  args: process.argv.slice(2),
  options: {
    src: { type: "string" },
    out: { type: "string" },
    bleed: { type: "string", default: "243,239,231" },
    "key-color": { type: "string", default: "green" },
    "png-out": { type: "string" },
    "flip-x": { type: "boolean", default: false },
    "split-left": { type: "boolean", default: false },
    "split-right": { type: "boolean", default: false },
    "key-lo": { type: "string", default: "24" },
    "key-hi": { type: "string", default: "72" },
    "erode-px": { type: "string", default: "1" },
  },
  strict: true,
});

if (!values.src || !values.out) {
  console.error("Usage: node chroma_to_rgba.mjs --src <in> --out <out.webp> [--key-color green|magenta] [--bleed R,G,B] [--split-left|--split-right]");
  process.exit(1);
}

const bleedRgb = values.bleed.split(",").map((s) => Number(s.trim()));
const keyColor = values["key-color"];
const keyLo = Number(values["key-lo"]);
const keyHi = Number(values["key-hi"]);
const erodePx = Number(values["erode-px"]);
const TARGET_W = 3840;
const TARGET_H = 2160;

function boxSum2d(mask, width, height, radius) {
  const pad = radius + 1;
  const pw = width + 2 * radius + 1;
  const csum = new Int32Array(pw * (height + 2 * radius + 1));
  for (let y = 0; y < height; y++) {
    let rowSum = 0;
    const dst = (y + pad) * pw;
    const prev = dst - pw;
    for (let x = 0; x < width; x++) {
      rowSum += mask[y * width + x];
      csum[dst + x + pad] = csum[prev + x + pad] + rowSum;
    }
    for (let x = width; x < width + radius; x++) {
      csum[dst + x + pad] = csum[prev + x + pad] + rowSum;
    }
  }
  for (let y = height; y < height + radius; y++) {
    const dst = (y + pad) * pw;
    csum.copyWithin(dst, dst - pw, dst);
  }
  const win = 2 * radius + 1;
  const out = new Int32Array(width * height);
  for (let y = 0; y < height; y++) {
    const r1 = (y + win) * pw;
    const r0 = y * pw;
    for (let x = 0; x < width; x++) {
      out[y * width + x] = csum[r1 + x + win] - csum[r0 + x + win] - csum[r1 + x] + csum[r0 + x];
    }
  }
  return out;
}

async function run() {
  let pipe = sharp(values.src).ensureAlpha().resize(TARGET_W, TARGET_H, {
    fit: "fill",
    kernel: sharp.kernel.lanczos3,
  });
  if (values["flip-x"]) pipe = pipe.flop();

  const { data, info } = await pipe.raw().toBuffer({ resolveWithObject: true });
  const { width, height } = info;
  const total = width * height;
  const buf = Buffer.from(data);
  const alpha = new Uint8Array(total);

  // Step 1: Chroma-key excess matte + despill (supports green #00FF00 and magenta #FF00FF)
  for (let i = 0; i < total; i++) {
    const idx = i * 4;
    const r = buf[idx];
    const g = buf[idx + 1];
    const b = buf[idx + 2];

    if (keyColor === "magenta") {
      const minRB = Math.min(r, b);
      const excess = minRB - g;
      let a;
      if (excess >= keyHi && minRB > 90) {
        a = 0;
      } else if (excess <= keyLo || minRB <= 65) {
        a = 255;
      } else {
        const t = (excess - keyLo) / (keyHi - keyLo);
        a = Math.round(255 * (1 - t * t * (3 - 2 * t)));
      }
      alpha[i] = a;

      if (minRB > g && excess > 6) {
        const target = Math.min(255, g + Math.round(excess * 0.14));
        if (r > target) buf[idx] = target;
        if (b > target) buf[idx + 2] = target;
        if (a < 245 && a > 0) {
          const edgeMix = a / 255;
          buf[idx] = Math.round(buf[idx] * edgeMix + bleedRgb[0] * (1 - edgeMix));
          buf[idx + 1] = Math.round(buf[idx + 1] * edgeMix + bleedRgb[1] * (1 - edgeMix));
          buf[idx + 2] = Math.round(buf[idx + 2] * edgeMix + bleedRgb[2] * (1 - edgeMix));
        }
      }
    } else {
      const maxRB = Math.max(r, b);
      const excess = g - maxRB;

      let a;
      if (excess >= keyHi && g > 70) {
        a = 0;
      } else if (excess <= keyLo || g <= 55) {
        a = 255;
      } else {
        const t = (excess - keyLo) / (keyHi - keyLo);
        a = Math.round(255 * (1 - t * t * (3 - 2 * t)));
      }
      alpha[i] = a;

      if (g > maxRB) {
        const spill = g - maxRB;
        buf[idx + 1] = Math.max(0, Math.round(maxRB + spill * 0.12));
        if (a < 245 && a > 0) {
          const edgeMix = a / 255;
          buf[idx] = Math.round(buf[idx] * edgeMix + bleedRgb[0] * (1 - edgeMix));
          buf[idx + 1] = Math.round(buf[idx + 1] * edgeMix + bleedRgb[1] * (1 - edgeMix));
          buf[idx + 2] = Math.round(buf[idx + 2] * edgeMix + bleedRgb[2] * (1 - edgeMix));
        }
      }
    }
  }

  // Step 2: Optional 1px alpha edge shrink to remove 1-pixel green compression halo
  if (erodePx > 0) {
    const eroded = new Uint8Array(alpha);
    for (let y = erodePx; y < height - erodePx; y++) {
      for (let x = erodePx; x < width - erodePx; x++) {
        const i = y * width + x;
        if (alpha[i] === 0) continue;
        let minA = alpha[i];
        for (let dy = -erodePx; dy <= erodePx; dy++) {
          for (let dx = -erodePx; dx <= erodePx; dx++) {
            const na = alpha[(y + dy) * width + (x + dx)];
            if (na < minA) minA = na;
          }
        }
        eroded[i] = Math.min(alpha[i], Math.round(alpha[i] * 0.35 + minA * 0.65));
      }
    }
    alpha.set(eroded);
  }

  // Step 3: Despeckle isolated tiny dots + optional half-split + bleed-protect transparent pixels
  const solidMask = new Uint8Array(total);
  for (let i = 0; i < total; i++) solidMask[i] = alpha[i] > 16 ? 1 : 0;
  const neighbors = boxSum2d(solidMask, width, height, 10);

  let transparentCount = 0;
  const midX = Math.floor(width / 2);
  for (let i = 0; i < total; i++) {
    const idx = i * 4;
    const x = i % width;
    let a = alpha[i];
    if (values["split-left"] && x >= midX) a = 0;
    if (values["split-right"] && x < midX) a = 0;
    if (a > 0 && neighbors[i] < 60) a = 0;
    if (a < 8) a = 0;
    buf[idx + 3] = a;
    if (a === 0) {
      buf[idx] = bleedRgb[0];
      buf[idx + 1] = bleedRgb[1];
      buf[idx + 2] = bleedRgb[2];
      transparentCount++;
    }
  }

  await fsp.mkdir(path.dirname(path.resolve(values.out)), { recursive: true });
  await sharp(buf, { raw: { width, height, channels: 4 } })
    .webp({ quality: 88, effort: 4, alphaQuality: 100, exact: true })
    .toFile(values.out);

  if (values["png-out"]) {
    await fsp.mkdir(path.dirname(path.resolve(values["png-out"])), { recursive: true });
    await sharp(buf, { raw: { width, height, channels: 4 } }).png().toFile(values["png-out"]);
  }

  console.log(
    `Chroma-keyed RGBA WebP -> ${values.out} (${width}x${height}, transparent=${((100 * transparentCount) / total).toFixed(1)}%)`,
  );
}

run().catch((err) => {
  console.error(err);
  process.exit(1);
});
