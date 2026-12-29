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

function joinPath(...parts) {
  return parts
    .filter((p) => typeof p === "string" && p.length > 0)
    .map((p, idx) => (idx === 0 ? p.replace(/\/+$/, "") : p.replace(/^\/+|\/+$/g, "")))
    .join("/");
}

function padFrameNumber(n, width = 4) {
  const s = String(Math.max(0, n | 0));
  return s.length >= width ? s : "0".repeat(width - s.length) + s;
}

function floatToByte(v) {
  return clamp(Math.floor(clamp(v, 0.0, 1.0) * 255.0 + 0.5), 0, 255);
}

/**
 * Extracts linear RGBA8 color bytes (top-left UV origin) from a Blender image's
 * bottom-to-top flat float pixel buffer.
 */
function extractColorFrameRgba8(pixels, innerW, innerH) {
  const color = new Uint8Array(innerW * innerH * 4);
  for (let y = 0; y < innerH; y++) {
    const srcY = innerH - 1 - y;
    for (let x = 0; x < innerW; x++) {
      const si = (srcY * innerW + x) * 4;
      const di = (y * innerW + x) * 4;
      color[di] = floatToByte(pixels[si]);
      color[di + 1] = floatToByte(pixels[si + 1]);
      color[di + 2] = floatToByte(pixels[si + 2]);
      color[di + 3] = floatToByte(pixels[si + 3]);
    }
  }
  return color;
}

/**
 * Extracts forward ZW motion vectors (frame i -> i+1) in base-atlas pixels
 * from a Blender OpenEXR Vector pass (bottom-to-top, +Y up), flipping both
 * row order and vertical sign to match top-left UV origin.
 */
function extractForwardFlowPx(pixels, innerW, innerH) {
  const flowPx = new Float32Array(innerW * innerH * 2);
  for (let y = 0; y < innerH; y++) {
    const srcY = innerH - 1 - y;
    for (let x = 0; x < innerW; x++) {
      const si = (srcY * innerW + x) * 4;
      const di = (y * innerW + x) * 2;
      const dxNext = Number.isFinite(pixels[si + 2]) ? pixels[si + 2] : 0.0;
      const dyNext = Number.isFinite(pixels[si + 3]) ? pixels[si + 3] : 0.0;
      flowPx[di] = dxNext;
      flowPx[di + 1] = -dyNext;
    }
  }
  return flowPx;
}

/**
 * Writes a top-left UV RGBA8 atlas Uint8Array to a linear PNG via Blender's
 * `bpy.data.images.new` + `save()`, flipping rows back to Blender bottom-to-top order.
 */
function saveAtlasPngWithBpy(bpy, name, width, height, atlasBytes, outPath) {
  const existing = bpy.data.images.get ? bpy.data.images.get(name) : null;
  if (existing && bpy.data.images.remove) bpy.data.images.remove(existing);
  const img = bpy.data.images.new(name, width, height, true, false);
  try {
    if (img.colorspace_settings) img.colorspace_settings.name = "Non-Color";
    const floats = new Array(width * height * 4);
    for (let y = 0; y < height; y++) {
      const srcY = height - 1 - y;
      for (let x = 0; x < width; x++) {
        const si = (srcY * width + x) * 4;
        const di = (y * width + x) * 4;
        floats[di] = atlasBytes[si] / 255.0;
        floats[di + 1] = atlasBytes[si + 1] / 255.0;
        floats[di + 2] = atlasBytes[si + 2] / 255.0;
        floats[di + 3] = atlasBytes[si + 3] / 255.0;
      }
    }
    img.pixels = floats;
    img.filepath_raw = outPath;
    img.file_format = "PNG";
    img.save();
  } finally {
    if (bpy.data.images.remove) bpy.data.images.remove(img);
  }
}

function writeManifestJson(opts, manifestPath, jsonText) {
  if (typeof opts.writeFile === "function") {
    opts.writeFile(manifestPath, jsonText);
    return;
  }
  if (typeof globalThis.fs !== "undefined" && typeof globalThis.fs.writeFileSync === "function") {
    globalThis.fs.writeFileSync(manifestPath, jsonText, "utf8");
    return;
  }
  if (typeof globalThis.std !== "undefined" && typeof globalThis.std.writeFile === "function") {
    globalThis.std.writeFile(manifestPath, jsonText);
    return;
  }
  if (typeof globalThis.process !== "undefined" && typeof globalThis.process.getBuiltinModule === "function") {
    const fs = globalThis.process.getBuiltinModule("node:fs");
    if (fs && typeof fs.writeFileSync === "function") {
      fs.writeFileSync(manifestPath, jsonText, "utf8");
      return;
    }
  }
  throw new Error(`No filesystem writer available to persist ${manifestPath}`);
}

function ensureDir(opts, dirPath) {
  if (typeof opts.mkdir === "function") {
    opts.mkdir(dirPath);
    return;
  }
  if (typeof globalThis.fs !== "undefined" && typeof globalThis.fs.mkdirSync === "function") {
    globalThis.fs.mkdirSync(dirPath, { recursive: true });
    return;
  }
  if (typeof globalThis.process !== "undefined" && typeof globalThis.process.getBuiltinModule === "function") {
    const fs = globalThis.process.getBuiltinModule("node:fs");
    if (fs && typeof fs.mkdirSync === "function") {
      fs.mkdirSync(dirPath, { recursive: true });
    }
  }
}

function readImagePixelsAndRemove(bpy, imgPath) {
  const img = bpy.data.images.load(imgPath, { check_existing: false });
  try {
    return Array.from(img.pixels);
  } finally {
    if (bpy.data.images.remove) bpy.data.images.remove(img);
  }
}

/**
 * Blender/Baku headless render entrypoint.
 * Steps every frame, renders Image (linear RGBA PNG) and Vector (OpenEXR float32) passes via
 * the compositor, extracts forward ZW motion vectors (Y-flipped to top-left UV origin), packs
 * padded `color.png` + `motion.png` atlases plus `manifest.json`, and returns baked paths.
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
  const bpy = globalThis.bpy;
  const scene = bpy.context.scene;
  const viewLayer = bpy.context.view_layer;
  const innerW = manifest.cell_width - manifest.cell_padding_px * 2;
  const innerH = manifest.cell_height - manifest.cell_padding_px * 2;
  const outDir = opts.out || `build/vfx_bakes/${manifest.id}`;
  const tmpDir = joinPath(outDir, "_tmp_frames");
  const colorPath = joinPath(outDir, "color.png");
  const motionPath = joinPath(outDir, "motion.png");
  const manifestPath = joinPath(outDir, "manifest.json");
  const startFrame = opts.frame_start ?? scene.frame_start ?? 1;

  ensureDir(opts, outDir);
  ensureDir(opts, tmpDir);

  const prevState = {
    usePassVector: viewLayer.use_pass_vector,
    filmTransparent: scene.render.film_transparent,
    resX: scene.render.resolution_x,
    resY: scene.render.resolution_y,
    resPct: scene.render.resolution_percentage,
    fileFormat: scene.render.image_settings.file_format,
    colorMode: scene.render.image_settings.color_mode,
    filepath: scene.render.filepath,
    viewTransform: scene.view_settings.view_transform,
    look: scene.view_settings.look,
    useNodes: scene.use_nodes,
    compositingNodeGroup: scene.compositing_node_group,
    frameCurrent: scene.frame_current,
  };

  let tempCompGroup = null;
  const frames = [];
  try {
    viewLayer.use_pass_vector = true;
    scene.render.film_transparent = true;
    scene.render.resolution_x = innerW;
    scene.render.resolution_y = innerH;
    scene.render.resolution_percentage = 100;
    scene.render.image_settings.file_format = "PNG";
    scene.render.image_settings.color_mode = "RGBA";
    scene.view_settings.view_transform = "Raw";
    scene.view_settings.look = "None";

    // Build compositor graph outputting Image (to render filepath PNG) and Vector (to OpenEXR).
    // Supports both Blender 5.x (`compositing_node_group` + `NodeGroupOutput` + `file_output_items`)
    // and Blender 4.x (`node_tree` + `CompositorNodeComposite` + `file_slots`).
    let tree = null;
    const isBlender5Tree = "compositing_node_group" in scene;
    if (isBlender5Tree) {
      tempCompGroup = bpy.data.node_groups.new("MyakuFlipbookComp", "CompositorNodeTree");
      scene.compositing_node_group = tempCompGroup;
      tree = tempCompGroup;
    } else {
      scene.use_nodes = true;
      tree = scene.node_tree;
    }
    tree.nodes.clear();
    const rl = tree.nodes.new("CompositorNodeRLayers");
    const comp = isBlender5Tree
      ? tree.nodes.new("NodeGroupOutput")
      : tree.nodes.new("CompositorNodeComposite");
    const fileOut = tree.nodes.new("CompositorNodeOutputFile");
    if ("directory" in fileOut) {
      fileOut.directory = tmpDir;
    } else {
      fileOut.base_path = tmpDir;
    }
    fileOut.format.file_format = "OPEN_EXR";
    fileOut.format.color_mode = "RGBA";
    fileOut.format.color_depth = "32";

    let vecPrefix = "vec_";
    let vecInput = null;
    if (fileOut.file_output_items && typeof fileOut.file_output_items.new === "function") {
      // Blender 5.x compositor file output API.
      fileOut.file_output_items.clear();
      fileOut.file_output_items.new("RGBA", "vector");
      vecInput = fileOut.inputs[0];
      vecPrefix = "vector";
    } else if (fileOut.file_slots && typeof fileOut.file_slots.new === "function") {
      // Blender 4.x compositor file output API.
      fileOut.file_slots.clear();
      fileOut.file_slots.new("vec_");
      vecInput = fileOut.inputs[0];
      vecPrefix = "vec_";
    } else {
      vecInput = fileOut.inputs[0];
    }

    if (isBlender5Tree && tree.interface && typeof tree.interface.new_socket === "function") {
      tree.interface.new_socket({ name: "Image", in_out: "OUTPUT", socket_type: "NodeSocketColor" });
    }
    tree.links.new(rl.outputs["Image"], comp.inputs["Image"] ?? comp.inputs[0]);
    tree.links.new(rl.outputs["Vector"], vecInput);

    for (let i = 0; i < manifest.frame_count; i++) {
      const frameNum = startFrame + i;
      const frameTag = padFrameNumber(frameNum, 4);
      const colorFramePath = joinPath(tmpDir, `color_${frameTag}.png`);
      const vecFramePath = joinPath(tmpDir, `${vecPrefix}${frameTag}.exr`);

      scene.frame_set(frameNum);
      scene.render.filepath = colorFramePath;
      bpy.ops.render.render({ write_still: true });

      const colorPixels = readImagePixelsAndRemove(bpy, colorFramePath);
      const vecPixels = readImagePixelsAndRemove(bpy, vecFramePath);
      frames.push({
        color: extractColorFrameRgba8(colorPixels, innerW, innerH),
        flowPx: extractForwardFlowPx(vecPixels, innerW, innerH),
      });
    }

    const { colorAtlas, motionAtlas } = packFlipbookAtlases(manifest, frames);
    saveAtlasPngWithBpy(bpy, `${manifest.id}.color`, manifest.atlas_width, manifest.atlas_height, colorAtlas, colorPath);
    saveAtlasPngWithBpy(bpy, `${manifest.id}.motion`, manifest.atlas_width, manifest.atlas_height, motionAtlas, motionPath);
    writeManifestJson(opts, manifestPath, `${JSON.stringify(manifest, null, 2)}\n`);

    return {
      status: "baked",
      manifest,
      color_path: colorPath,
      motion_path: motionPath,
      manifest_path: manifestPath,
    };
  } finally {
    viewLayer.use_pass_vector = prevState.usePassVector;
    scene.render.film_transparent = prevState.filmTransparent;
    scene.render.resolution_x = prevState.resX;
    scene.render.resolution_y = prevState.resY;
    scene.render.resolution_percentage = prevState.resPct;
    scene.render.image_settings.file_format = prevState.fileFormat;
    scene.render.image_settings.color_mode = prevState.colorMode;
    scene.render.filepath = prevState.filepath;
    scene.view_settings.view_transform = prevState.viewTransform;
    scene.view_settings.look = prevState.look;
    scene.use_nodes = prevState.useNodes;
    if ("compositing_node_group" in scene) {
      scene.compositing_node_group = prevState.compositingNodeGroup ?? null;
    }
    if (tempCompGroup && bpy.data.node_groups && typeof bpy.data.node_groups.remove === "function") {
      bpy.data.node_groups.remove(tempCompGroup);
    }
    if (typeof prevState.frameCurrent === "number") scene.frame_set(prevState.frameCurrent);
  }
}
