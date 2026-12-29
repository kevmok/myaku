// Offline authoring-time ONLY: Blender/Baku flipbook + forward RG motion-vector baker.
// NEVER imported or referenced by runtime Blood packages (`pkg/`) or `myaku-player`.
//
// Adheres strictly to the `myaku.flipbook/v1` manifest contract and matches the forward
// optical-flow decode in `shaders/src/vfx.frag.hlsl` (`cell_uv()` + `flipbook()`):
//   - Row-major grid of `columns x rows` cells, each `cell_width x cell_height` px.
//   - `cell_padding_px >= 2` transparent gutter around every cell (neutral MV in gutter).
//   - Linear `Rgba8Unorm` motion atlas: R,G in [0..255] encode signed displacement
//     `[-1, +1] * max_displacement_px` in base-atlas pixels (forward flow: frame i -> i+1).
//   - Neutral zero-velocity background encodes exact (128, 128, 0, 255).
//   - Shader decode: `mv = motion_tex.rg * 2.0 - 1.0; flow = mv * max_displacement_px * grid / size;`
//
// Usage (via Baku CLI, offline only):
//   ba script recipes/baku/vfx_flipbook.js -- --id vfx.smoke_bake --columns 4 --rows 4 \
//     --cell-size 64 --padding 4 --max-displacement-px 8.0 --out build/vfx_bakes/smoke

export const FLIPBOOK_MANIFEST_FORMAT = "myaku.flipbook/v1";
export const MIN_CELL_PADDING_PX = 2;
export const NEUTRAL_MV_BYTE = 128;

function clamp(v, lo, hi) {
  if (!Number.isFinite(v)) return lo;
  return v < lo ? lo : v > hi ? hi : v;
}

/**
 * Computes the half-texel-safe normalized UV inside one flipbook cell,
 * mirroring `cell_uv()` in `shaders/src/vfx.frag.hlsl`.
 */
export function cellUv(u, v, frameIndex, columns, rows, atlasWidth, atlasHeight) {
  const gx = Math.max(1, columns | 0);
  const gy = Math.max(1, rows | 0);
  const insetX = Math.min(0.5, 0.5 * gx / Math.max(1, atlasWidth));
  const insetY = Math.min(0.5, 0.5 * gy / Math.max(1, atlasHeight));
  const cx = frameIndex % gx;
  const cy = Math.floor(frameIndex / gx);
  return [
    (cx + clamp(u, insetX, 1.0 - insetX)) / gx,
    (cy + clamp(v, insetY, 1.0 - insetY)) / gy,
  ];
}

/**
 * Encodes one forward displacement vector (dxPx, dyPx) in base-atlas pixels
 * into linear Rgba8Unorm bytes matching `shaders/src/vfx.frag.hlsl`.
 */
export function encodeForwardFlowByte(deltaPx, maxDisplacementPx) {
  const denom = Math.max(1e-5, maxDisplacementPx);
  const norm = clamp(deltaPx / denom, -1.0, 1.0);
  return clamp(Math.floor((norm * 0.5 + 0.5) * 255.0 + 0.5), 0, 255);
}

/**
 * Validates bake options and returns a normalized `myaku.flipbook/v1` manifest object.
 */
export function buildManifest(opts) {
  const columns = opts.columns ?? 4;
  const rows = opts.rows ?? 4;
  const frameCount = opts.frame_count ?? columns * rows;
  const cellWidth = opts.cell_width ?? opts.cell_size ?? 64;
  const cellHeight = opts.cell_height ?? opts.cell_size ?? 64;
  const cellPaddingPx = opts.cell_padding_px ?? opts.padding ?? 4;
  const maxDisplacementPx = opts.max_displacement_px ?? 8.0;
  const fps = opts.fps ?? 16.0;
  const looping = Boolean(opts.looping ?? false);

  if (!opts.id || typeof opts.id !== "string" || opts.id.trim().length === 0) {
    throw new Error("myaku.flipbook/v1 requires a non-empty id");
  }
  if (columns < 1 || columns > 16 || rows < 1 || rows > 16) {
    throw new Error(`Invalid flipbook grid ${columns}x${rows}; expected 1..16 per axis`);
  }
  if (frameCount < 1 || frameCount > columns * rows) {
    throw new Error(`Invalid frame_count ${frameCount} for grid ${columns}x${rows}`);
  }
  if (cellPaddingPx < MIN_CELL_PADDING_PX) {
    throw new Error(`cell_padding_px must be >= ${MIN_CELL_PADDING_PX} (got ${cellPaddingPx})`);
  }
  if (cellPaddingPx * 2 + 4 > Math.min(cellWidth, cellHeight)) {
    throw new Error(`cell_padding_px ${cellPaddingPx} leaves insufficient interior in ${cellWidth}x${cellHeight}`);
  }
  if (!Number.isFinite(maxDisplacementPx) || maxDisplacementPx <= 0.0 || maxDisplacementPx > 64.0) {
    throw new Error(`Invalid max_displacement_px: ${maxDisplacementPx}`);
  }

  return {
    format: FLIPBOOK_MANIFEST_FORMAT,
    id: opts.id,
    columns,
    rows,
    frame_count: frameCount,
    cell_width: cellWidth,
    cell_height: cellHeight,
    cell_padding_px: cellPaddingPx,
    atlas_width: columns * cellWidth,
    atlas_height: rows * cellHeight,
    max_displacement_px: maxDisplacementPx,
    color_space: opts.color_space ?? "linear",
    mv_color_space: "linear",
    mv_format: "Rgba8Unorm",
    mv_direction: "forward",
    fps,
    looping,
  };
}

/**
 * Packs per-frame RGBA8 color and float32 forward-velocity buffers into
 * padded row-major color + linear Rgba8Unorm motion-vector atlases.
 *
 * `frames[i]` shape:
 *   - color: Uint8Array of length (innerW * innerH * 4)
 *   - flowPx: Float32Array of length (innerW * innerH * 2) holding forward (dx, dy) in px from frame i -> i+1
 */
export function packFlipbookAtlases(manifest, frames) {
  const { columns, rows, cell_width: cw, cell_height: ch, cell_padding_px: pad, max_displacement_px: maxDisp } = manifest;
  const aw = columns * cw;
  const ah = rows * ch;
  const innerW = cw - pad * 2;
  const innerH = ch - pad * 2;

  const colorAtlas = new Uint8Array(aw * ah * 4);
  const motionAtlas = new Uint8Array(aw * ah * 4);
  // Pre-fill entire motion atlas with exact neutral zero-velocity (128, 128, 0, 255).
  for (let p = 0; p < aw * ah; p++) {
    motionAtlas[p * 4] = NEUTRAL_MV_BYTE;
    motionAtlas[p * 4 + 1] = NEUTRAL_MV_BYTE;
    motionAtlas[p * 4 + 2] = 0;
    motionAtlas[p * 4 + 3] = 255;
  }

  for (let i = 0; i < Math.min(manifest.frame_count, frames.length); i++) {
    const cx = (i % columns) * cw;
    const cy = Math.floor(i / columns) * ch;
    const src = frames[i];
    const isTerminal = !manifest.looping && i === manifest.frame_count - 1;

    for (let y = 0; y < innerH; y++) {
      for (let x = 0; x < innerW; x++) {
        const si = y * innerW + x;
        const di = (cy + pad + y) * aw + (cx + pad + x);
        const r = src.color[si * 4];
        const g = src.color[si * 4 + 1];
        const b = src.color[si * 4 + 2];
        const a = src.color[si * 4 + 3];
        colorAtlas[di * 4] = r;
        colorAtlas[di * 4 + 1] = g;
        colorAtlas[di * 4 + 2] = b;
        colorAtlas[di * 4 + 3] = a;

        if (a === 0 || isTerminal) {
          motionAtlas[di * 4] = NEUTRAL_MV_BYTE;
          motionAtlas[di * 4 + 1] = NEUTRAL_MV_BYTE;
        } else {
          const dx = src.flowPx[si * 2];
          const dy = src.flowPx[si * 2 + 1];
          motionAtlas[di * 4] = encodeForwardFlowByte(dx, maxDisp);
          motionAtlas[di * 4 + 1] = encodeForwardFlowByte(dy, maxDisp);
        }
        motionAtlas[di * 4 + 2] = 0;
        motionAtlas[di * 4 + 3] = 255;
      }
    }
  }

  return { colorAtlas, motionAtlas };
}

/**
 * Blender/Baku headless render entrypoint.
 * Uses Blender's Cycles/EEVEE Vector pass (converted from screen-space backward/forward motion
 * to normalized cell-pixel forward displacement `i -> i+1`) when `bpy` is available in Baku.
 * Otherwise validates and emits the `myaku.flipbook/v1` manifest specification.
 */
export function runBakuFlipbookBake(opts) {
  const manifest = buildManifest(opts);
  if (typeof globalThis.bpy === "undefined") {
    return {
      status: "manifest_only",
      note: "Run inside headless Blender/Baku to rasterize 3D volume/smoke simulations; pure-Blood fallback lives in pkg/procgen/vfx_flipbook_gen.blood.",
      manifest,
    };
  }
  const scene = globalThis.bpy.context.scene;
  const viewLayer = globalThis.bpy.context.view_layer;
  viewLayer.use_pass_vector = true;
  scene.render.film_transparent = true;
  scene.render.resolution_x = manifest.cell_width - manifest.cell_padding_px * 2;
  scene.render.resolution_y = manifest.cell_height - manifest.cell_padding_px * 2;
  scene.render.resolution_percentage = 100;
  scene.render.image_settings.file_format = "PNG";
  scene.render.image_settings.color_mode = "RGBA";
  scene.view_settings.view_transform = "Raw";
  // Blender's Vector pass stores (dx_prev, dy_prev, dx_next, dy_next) in pixels.
  // Forward flow for frame i -> i+1 reads channels Z,W (indices 2,3) and flips Y to match
  // top-left UV origin before passing into `packFlipbookAtlases(manifest, frames)`.
  return {
    status: "configured_blender_scene",
    manifest,
    vector_channels: "ZW (forward i -> i+1, Y-flipped to top-left UV)",
  };
}
