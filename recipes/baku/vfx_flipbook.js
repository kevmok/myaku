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
//   - Cycles Vector pass ZW stores `(current - next)` in bottom-left Y-up pixels; forward
//     displacement `(next - current)` in top-left Y-down UV pixels is `(-rawZ, +rawW)`.
//   - Shader decode: `mv = motion_tex.rg * 2.0 - 1.0; flow = mv * max_displacement_px * grid / size;`
//
// Usage:
//   Baku CLI (offline only):
//     ba script recipes/baku/vfx_flipbook.js --root . --params \
//       '{"id":"vfx.smoke_bake","columns":4,"rows":4,"cell_size":64,"padding":4,"max_displacement_px":8.0,"out":"build/vfx_bakes/smoke"}'
//   Node CLI (offline self-test / manifest-only):
//     node recipes/baku/vfx_flipbook.js --self-test
//     node recipes/baku/vfx_flipbook.js --params '{"id":"vfx.smoke_bake"}'
//   CommonJS import (does not auto-run):
//     const baker = require("./recipes/baku/vfx_flipbook.js");

const FLIPBOOK_MANIFEST_FORMAT = "myaku.flipbook/v1";
const MIN_CELL_PADDING_PX = 2;
const NEUTRAL_MV_BYTE = 128;

function clamp(v, lo, hi) {
  if (!Number.isFinite(v)) return lo;
  return v < lo ? lo : v > hi ? hi : v;
}

/**
 * Computes the half-texel-safe normalized UV inside one flipbook cell,
 * mirroring `cell_uv()` in `shaders/src/vfx.frag.hlsl`.
 */
function cellUv(u, v, frameIndex, columns, rows, atlasWidth, atlasHeight) {
  const gx = Math.max(1, columns | 0);
  const gy = Math.max(1, rows | 0);
  const insetX = Math.min(0.5, (0.5 * gx) / Math.max(1, atlasWidth));
  const insetY = Math.min(0.5, (0.5 * gy) / Math.max(1, atlasHeight));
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
function encodeForwardFlowByte(deltaPx, maxDisplacementPx) {
  const denom = Math.max(1e-5, maxDisplacementPx);
  const norm = clamp(deltaPx / denom, -1.0, 1.0);
  return clamp(Math.floor((norm * 0.5 + 0.5) * 255.0 + 0.5), 0, 255);
}

/**
 * Validates bake options and returns a normalized `myaku.flipbook/v1` manifest object.
 */
function buildManifest(opts) {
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
function packFlipbookAtlases(manifest, frames) {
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
 * from a Blender Cycles OpenEXR Vector pass (bottom-to-top, +Y up).
 *
 * Cycles stores ZW = (current - next) in bottom-left Y-up pixels:
 *   rawZ = current_x - next_x           => forward dx (top-left +X right) = -rawZ
 *   rawW = current_y_up - next_y_up     => forward dy (top-left +Y down)  = +rawW
 *
 * This matches `shaders/src/vfx.frag.hlsl` (`a = uv - phase * flow`, `b = uv + (1 - phase) * flow`).
 */
function extractForwardFlowPx(pixels, innerW, innerH) {
  const flowPx = new Float32Array(innerW * innerH * 2);
  for (let y = 0; y < innerH; y++) {
    const srcY = innerH - 1 - y;
    for (let x = 0; x < innerW; x++) {
      const si = (srcY * innerW + x) * 4;
      const di = (y * innerW + x) * 2;
      const rawZ = Number.isFinite(pixels[si + 2]) ? pixels[si + 2] : 0.0;
      const rawW = Number.isFinite(pixels[si + 3]) ? pixels[si + 3] : 0.0;
      flowPx[di] = rawZ === 0 ? 0.0 : -rawZ;
      flowPx[di + 1] = rawW === 0 ? 0.0 : rawW;
    }
  }
  return flowPx;
}

/**
 * Writes a top-left UV RGBA8 atlas Uint8Array to a linear PNG via Blender's
 * `bpy.data.images.new` + `save()`, flipping rows back to Blender bottom-to-top order.
 * Never removes any pre-existing user image.
 */
async function saveAtlasPngWithBpy(bpy, name, width, height, atlasBytes, outPath) {
  let tempName = `__myaku_tmp_${name}`;
  if (bpy.data.images.get && bpy.data.images.get(tempName)) {
    let suffix = 1;
    while (bpy.data.images.get(`${tempName}_${suffix}`)) suffix++;
    tempName = `${tempName}_${suffix}`;
  }
  const img = bpy.data.images.new(tempName, width, height, true, false);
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
    if (typeof globalThis.ba !== "undefined" && globalThis.ba && globalThis.ba.image && typeof globalThis.ba.image.save === "function") {
      await globalThis.ba.image.save({ image: img.name, path: outPath, raw: true, bit_depth: 8 });
    } else {
      img.filepath_raw = outPath;
      img.file_format = "PNG";
      img.save();
    }
  } finally {
    if (bpy.data.images.remove) bpy.data.images.remove(img);
  }
}

function writeManifestJson(opts, manifestPath, jsonText) {
  if (typeof opts.writeFile === "function") {
    opts.writeFile(manifestPath, jsonText);
    return;
  }
  if (typeof globalThis.fs !== "undefined" && typeof globalThis.fs.write === "function") {
    globalThis.fs.write(manifestPath, jsonText);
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
    const nodeFs = globalThis.process.getBuiltinModule("node:fs");
    if (nodeFs && typeof nodeFs.writeFileSync === "function") {
      nodeFs.writeFileSync(manifestPath, jsonText, "utf8");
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
  if (typeof globalThis.fs !== "undefined" && globalThis.fs !== null) {
    try {
      if ("mkdirSync" in globalThis.fs && typeof globalThis.fs.mkdirSync === "function") {
        globalThis.fs.mkdirSync(dirPath, { recursive: true });
        return;
      }
    } catch (_) {
      // Baku's Psychoscript `fs` exposes read/write/read_bytes/write_bytes/list/exists/stat (no mkdirSync)
      // and auto-creates parent directories on `fs.write` / Blender file outputs.
    }
  }
  if (typeof globalThis.process !== "undefined" && typeof globalThis.process.getBuiltinModule === "function") {
    const nodeFs = globalThis.process.getBuiltinModule("node:fs");
    if (nodeFs && typeof nodeFs.mkdirSync === "function") {
      nodeFs.mkdirSync(dirPath, { recursive: true });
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

function getBpy() {
  if (typeof bpy !== "undefined") return bpy;
  if (typeof globalThis.bpy !== "undefined") return globalThis.bpy;
  return undefined;
}

function createDisposableBakeScene(bpyApi, origScene) {
  let bakeScene = null;
  if (typeof origScene.copy === "function") {
    bakeScene = origScene.copy();
  } else if (bpyApi.data && bpyApi.data.scenes && typeof bpyApi.data.scenes.new === "function") {
    bakeScene = bpyApi.data.scenes.new("__myaku_flipbook_bake__");
    if (bakeScene.collection && bakeScene.collection.children && typeof bakeScene.collection.children.link === "function" && origScene.collection) {
      bakeScene.collection.children.link(origScene.collection);
    }
    if ("world" in origScene) bakeScene.world = origScene.world;
    if ("camera" in origScene) bakeScene.camera = origScene.camera;
    if ("frame_start" in origScene) bakeScene.frame_start = origScene.frame_start;
    if ("frame_end" in origScene) bakeScene.frame_end = origScene.frame_end;
    if (origScene.render && bakeScene.render && "engine" in origScene.render) {
      bakeScene.render.engine = origScene.render.engine;
    }
  } else {
    throw new Error("Blender scene API cannot create a disposable bake scene (missing scene.copy and bpy.data.scenes.new)");
  }
  if (!bakeScene || bakeScene === origScene) {
    throw new Error("Disposable bake scene must be distinct from the active scene");
  }
  return bakeScene;
}

/**
 * Blender/Baku headless render entrypoint.
 * Creates a disposable scene copy, builds the compositor strictly inside that disposable scene
 * (supporting both Blender 5.x `compositing_node_group` + `file_output_items` and Blender 4.x
 * `node_tree` + `file_slots`), extracts forward ZW motion vectors `(-rawZ, +rawW)`, packs padded
 * `color.png` + `motion.png` atlases plus `manifest.json`, and ALWAYS restores the original
 * active scene and deletes temporary scenes/node groups in `finally`.
 */
async function runBakuFlipbookBake(opts) {
  const manifest = buildManifest(opts);
  const bpyApi = getBpy();
  if (typeof bpyApi === "undefined") {
    return {
      status: "manifest_only",
      note: "Run inside headless Blender/Baku to rasterize 3D volume/smoke simulations; pure-Blood fallback lives in pkg/procgen/vfx_flipbook_gen.blood.",
      manifest,
    };
  }

  const origScene = bpyApi.context.scene;
  const origViewLayer = bpyApi.context.view_layer;
  const win = bpyApi.context.window;
  const origWindowScene = win ? win.scene : undefined;
  const innerW = manifest.cell_width - manifest.cell_padding_px * 2;
  const innerH = manifest.cell_height - manifest.cell_padding_px * 2;
  const outDir = opts.out || `build/vfx_bakes/${manifest.id}`;
  const tmpDir = joinPath(outDir, "_tmp_frames");
  const colorPath = joinPath(outDir, "color.png");
  const motionPath = joinPath(outDir, "motion.png");
  const manifestPath = joinPath(outDir, "manifest.json");
  const startFrame = opts.frame_start ?? origScene.frame_start ?? 1;

  ensureDir(opts, outDir);
  ensureDir(opts, tmpDir);

  let bakeScene = null;
  let bakeViewLayer = null;
  let prevSharedPassVector = undefined;
  let tempCompGroup = null;
  const frames = [];

  try {
    bakeScene = createDisposableBakeScene(bpyApi, origScene);
    if (win) win.scene = bakeScene;
    bakeViewLayer = (bakeScene.view_layers && bakeScene.view_layers[0]) || origViewLayer;
    if (bakeViewLayer === origViewLayer && origViewLayer) {
      prevSharedPassVector = origViewLayer.use_pass_vector;
    }

    if (bakeViewLayer) bakeViewLayer.use_pass_vector = true;
    bakeScene.render.film_transparent = true;
    bakeScene.render.resolution_x = innerW;
    bakeScene.render.resolution_y = innerH;
    bakeScene.render.resolution_percentage = 100;
    bakeScene.render.image_settings.file_format = "PNG";
    bakeScene.render.image_settings.color_mode = "RGBA";
    bakeScene.view_settings.view_transform = "Raw";
    bakeScene.view_settings.look = "None";

    // Build compositor graph strictly inside `bakeScene` so `origScene`'s node graph is never touched.
    // Supports both Blender 5.x (`compositing_node_group` + `NodeGroupOutput` + `file_output_items`)
    // and Blender 4.x (`node_tree` + `CompositorNodeComposite` + `file_slots`).
    let tree = null;
    const isBlender5Tree = "compositing_node_group" in bakeScene;
    if (isBlender5Tree) {
      tempCompGroup = bpyApi.data.node_groups.new("MyakuFlipbookComp", "CompositorNodeTree");
      bakeScene.compositing_node_group = tempCompGroup;
      tree = tempCompGroup;
    } else {
      bakeScene.use_nodes = true;
      tree = bakeScene.node_tree;
      if (!tree || tree === origScene.node_tree) {
        if (bpyApi.data && bpyApi.data.node_groups && typeof bpyApi.data.node_groups.new === "function") {
          tempCompGroup = bpyApi.data.node_groups.new("MyakuFlipbookComp", "CompositorNodeTree");
          bakeScene.node_tree = tempCompGroup;
          tree = tempCompGroup;
        }
        if (!tree || tree === origScene.node_tree) {
          throw new Error("Disposable Blender 4.x bake scene shares node_tree with active scene; aborting to preserve user compositor graph");
        }
      }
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
    if ("media_type" in fileOut.format) {
      fileOut.format.media_type = "IMAGE";
    }
    fileOut.format.file_format = "OPEN_EXR";
    fileOut.format.color_mode = "RGBA";
    fileOut.format.color_depth = "32";

    let vecPrefix = "vec_";
    let vecInput = null;
    const hasFileNameProp = "file_name" in fileOut;
    if (fileOut.file_output_items && typeof fileOut.file_output_items.new === "function") {
      // Blender 5.x compositor file output API: output path is `<directory>/<file_name><item.name>.exr`.
      fileOut.file_output_items.clear();
      fileOut.file_output_items.new("RGBA", "vector");
      if (hasFileNameProp) fileOut.file_name = "";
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
      let vecFramePath;
      if (hasFileNameProp) {
        const prefix = `frame_${frameTag}_`;
        fileOut.file_name = prefix;
        vecFramePath = joinPath(tmpDir, `${prefix}${vecPrefix}.exr`);
      } else {
        vecFramePath = joinPath(tmpDir, `${vecPrefix}${frameTag}.exr`);
      }

      bakeScene.frame_set(frameNum);
      bakeScene.render.filepath = colorFramePath;
      if (typeof globalThis.ba !== "undefined" && globalThis.ba && globalThis.ba.render && typeof globalThis.ba.render.frame === "function") {
        await globalThis.ba.render.frame({ path: colorFramePath });
      } else {
        const renderArgs = bakeScene.name
          ? { write_still: true, scene: bakeScene.name }
          : { write_still: true };
        bpyApi.ops.render.render(renderArgs);
      }

      const colorPixels = readImagePixelsAndRemove(bpyApi, colorFramePath);
      const vecPixels = readImagePixelsAndRemove(bpyApi, vecFramePath);
      frames.push({
        color: extractColorFrameRgba8(colorPixels, innerW, innerH),
        flowPx: extractForwardFlowPx(vecPixels, innerW, innerH),
      });
    }

    const { colorAtlas, motionAtlas } = packFlipbookAtlases(manifest, frames);
    await saveAtlasPngWithBpy(bpyApi, `${manifest.id}.color`, manifest.atlas_width, manifest.atlas_height, colorAtlas, colorPath);
    await saveAtlasPngWithBpy(bpyApi, `${manifest.id}.motion`, manifest.atlas_width, manifest.atlas_height, motionAtlas, motionPath);
    writeManifestJson(opts, manifestPath, `${JSON.stringify(manifest, null, 2)}\n`);

    return {
      status: "baked",
      manifest,
      color_path: colorPath,
      motion_path: motionPath,
      manifest_path: manifestPath,
    };
  } finally {
    if (prevSharedPassVector !== undefined && origViewLayer) {
      origViewLayer.use_pass_vector = prevSharedPassVector;
    }
    if (win) {
      win.scene = origWindowScene !== undefined ? origWindowScene : origScene;
    }
    if (bakeScene && "compositing_node_group" in bakeScene && tempCompGroup && bakeScene.compositing_node_group === tempCompGroup) {
      bakeScene.compositing_node_group = null;
    }
    if (bakeScene && bpyApi.data && bpyApi.data.scenes && typeof bpyApi.data.scenes.remove === "function") {
      bpyApi.data.scenes.remove(bakeScene);
    }
    if (tempCompGroup && bpyApi.data && bpyApi.data.node_groups && typeof bpyApi.data.node_groups.remove === "function") {
      bpyApi.data.node_groups.remove(tempCompGroup);
    }
  }
}

function parseCliArgs(argv) {
  const opts = {};
  let selfTest = false;
  let help = false;
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === "--self-test") {
      selfTest = true;
    } else if (arg === "--help" || arg === "-h") {
      help = true;
    } else if (arg === "--params") {
      if (i + 1 >= argv.length) throw new Error("--params requires a JSON argument");
      Object.assign(opts, JSON.parse(argv[++i]));
    } else if (arg === "--id") {
      opts.id = argv[++i];
    } else if (arg === "--out") {
      opts.out = argv[++i];
    } else if (arg === "--columns") {
      opts.columns = Number(argv[++i]);
    } else if (arg === "--rows") {
      opts.rows = Number(argv[++i]);
    } else if (arg === "--cell-size") {
      opts.cell_size = Number(argv[++i]);
    } else if (arg === "--padding") {
      opts.padding = Number(argv[++i]);
    } else if (arg === "--max-displacement-px") {
      opts.max_displacement_px = Number(argv[++i]);
    } else if (arg === "--fps") {
      opts.fps = Number(argv[++i]);
    } else if (arg === "--frame-start") {
      opts.frame_start = Number(argv[++i]);
    } else if (arg === "--looping") {
      opts.looping = true;
    } else {
      throw new Error(`Unknown CLI argument: ${arg}`);
    }
  }
  return { opts, selfTest, help };
}

function assertEq(actual, expected, msg) {
  if (actual !== expected) {
    throw new Error(`ASSERT FAIL: ${msg} (expected ${expected}, got ${actual})`);
  }
}

async function runSelfTest() {
  function makeMockTree(name) {
    const tree = {
      name,
      nodes: {
        items: [],
        clear() { this.items = []; },
        new(type) {
          const n = {
            type,
            outputs: { Image: { name: "Image" }, Vector: { name: "Vector" } },
            inputs: { 0: { name: "0" }, Image: { name: "Image" } },
            format: {},
            file_slots: {
              items: [],
              clear() { this.items = []; },
              new(slotName) { this.items.push(slotName); },
            },
          };
          this.items.push(n);
          return n;
        },
      },
      links: {
        items: [],
        new(from, to) { this.items.push([from, to]); },
      },
      interface: {
        sockets: [],
        new_socket(spec) { this.sockets.push(spec); },
      },
    };
    return tree;
  }

  function makeMockBpy({ blender5, failAtFrame, innerW, innerH }) {
    const userNodes = [{ type: "UserGlareNode" }, { type: "UserColorBalanceNode" }];
    const origNodeTree = makeMockTree("orig_tree");
    origNodeTree.nodes.items = userNodes.slice();
    const removedScenes = [];
    const removedGroups = [];
    const savedImages = {};
    const manifestWrites = {};
    const makeScene = (name, isCopy, origTree) => {
      const s = {
        name,
        frame_start: 1,
        frame_current: 7,
        use_nodes: true,
        render: {
          film_transparent: false,
          resolution_x: 1920,
          resolution_y: 1080,
          resolution_percentage: 50,
          filepath: "/user/orig.png",
          image_settings: { file_format: "EXR", color_mode: "RGB" },
        },
        view_settings: { view_transform: "AgX", look: "High Contrast" },
        view_layers: [{ use_pass_vector: false }],
        frame_set(n) { this.frame_current = n; },
        copy() {
          const copyTree = makeMockTree(`${name}_copy_tree`);
          copyTree.nodes.items = origTree.nodes.items.slice();
          const c = makeScene(`${name}.001`, true, copyTree);
          scenes.push(c);
          return c;
        },
      };
      if (blender5) {
        s.compositing_node_group = origTree;
      } else {
        s.node_tree = origTree;
      }
      return s;
    };
    const origScene = makeScene("UserScene", false, origNodeTree);
    const scenes = [origScene];
    const groups = [];
    const win = { scene: origScene };
    let renderCount = 0;

    // Spot translates (+4 px right, +2 px down) from frame 1 -> frame 2.
    // Cycles ZW = current - next = (-4, +2) in bottom-left Y-up pixels.
    const fillFrame = (isVec) => {
      const px = new Float32Array(innerW * innerH * 4);
      for (let i = 0; i < innerW * innerH; i++) {
        if (isVec) {
          px[i * 4 + 2] = -4.0;
          px[i * 4 + 3] = 2.0;
        } else {
          px[i * 4 + 0] = 1.0;
          px[i * 4 + 1] = 1.0;
          px[i * 4 + 2] = 1.0;
          px[i * 4 + 3] = 1.0;
        }
      }
      return px;
    };

    const mockBpy = {
      context: { scene: origScene, view_layer: origScene.view_layers[0], window: win },
      data: {
        scenes: {
          remove(s) { removedScenes.push(s.name); const idx = scenes.indexOf(s); if (idx >= 0) scenes.splice(idx, 1); },
        },
        node_groups: {
          new(name) { const g = makeMockTree(name); groups.push(g); return g; },
          remove(g) { removedGroups.push(g.name); const idx = groups.indexOf(g); if (idx >= 0) groups.splice(idx, 1); },
        },
        images: {
          get() { return null; },
          load(p) { return { pixels: fillFrame(p.endsWith(".exr")) }; },
          new(name, w, h) {
            return {
              name, w, h, pixels: null, filepath_raw: "", file_format: "",
              colorspace_settings: { name: "" },
              save() { savedImages[this.filepath_raw] = { w: this.w, h: this.h, pixels: this.pixels.slice() }; },
            };
          },
          remove() {},
        },
      },
      ops: {
        render: {
          render() {
            renderCount++;
            if (failAtFrame !== undefined && renderCount === failAtFrame) {
              throw new Error("simulated mid-bake failure");
            }
          },
        },
      },
    };
    if (blender5) {
      const origNew = makeMockTree;
      mockBpy.data.node_groups.new = (name) => {
        const g = origNew(name);
        const origNodeNew = g.nodes.new.bind(g.nodes);
        g.nodes.new = (type) => {
          const n = origNodeNew(type);
          if (type === "CompositorNodeOutputFile") {
            n.directory = "";
            n.file_output_items = {
              items: [],
              clear() { this.items = []; },
              new(socketType, itemName) { this.items.push([socketType, itemName]); },
            };
            delete n.file_slots;
          }
          return n;
        };
        groups.push(g);
        return g;
      };
    }
    return {
      mockBpy, origScene, origNodeTree, win, scenes, groups, removedScenes, removedGroups, savedImages,
      manifestWrites,
      writeFile: (p, txt) => { manifestWrites[p] = txt; },
      mkdir: () => {},
    };
  }

  const prevBpy = globalThis.bpy;
  try {
    // 1. Translating spot sign proof: (+4 px right, +2 px down) => Cycles ZW (-4, +2) => encoded dx=+4, dy=+2.
    const innerW = 8;
    const innerH = 8;
    const vecBuf = new Float32Array(innerW * innerH * 4);
    // Top-left (2, 1) corresponds to bottom-left srcY = 8 - 1 - 1 = 6.
    const srcIdx = (6 * innerW + 2) * 4;
    vecBuf[srcIdx + 2] = -4.0;
    vecBuf[srcIdx + 3] = 2.0;
    const flow = extractForwardFlowPx(vecBuf, innerW, innerH);
    const dstIdx = (1 * innerW + 2) * 2;
    assertEq(flow[dstIdx], 4.0, "forward dx from Cycles rawZ=-4");
    assertEq(flow[dstIdx + 1], 2.0, "forward dy from Cycles rawW=+2");
    const encX = encodeForwardFlowByte(flow[dstIdx], 8.0);
    const encY = encodeForwardFlowByte(flow[dstIdx + 1], 8.0);
    assertEq(encX, encodeForwardFlowByte(4.0, 8.0), "encoded R matches +4 px");
    assertEq(encY, encodeForwardFlowByte(2.0, 8.0), "encoded G matches +2 px");
    // Shader decode check: (enc / 255) * 2 - 1 * 8 == (+4, +2) within 8-bit quantization.
    const decX = ((encX / 255.0) * 2.0 - 1.0) * 8.0;
    const decY = ((encY / 255.0) * 2.0 - 1.0) * 8.0;
    if (Math.abs(decX - 4.0) > 0.1 || Math.abs(decY - 2.0) > 0.1) {
      throw new Error(`Decoded flow (${decX}, ${decY}) drifted from (+4, +2)`);
    }

    // 2. Blender 4.x normal completion preserves user compositor graph & cleans up bake scene.
    const b4 = makeMockBpy({ blender5: false, innerW: 8, innerH: 8 });
    globalThis.bpy = b4.mockBpy;
    const res4 = await runBakuFlipbookBake({
      id: "selftest.b4", columns: 2, rows: 1, frame_count: 2, cell_size: 16, padding: 4,
      max_displacement_px: 8.0, out: "mem/b4", writeFile: b4.writeFile, mkdir: b4.mkdir,
    });
    assertEq(res4.status, "baked", "b4 status");
    assertEq(b4.origNodeTree.nodes.items.length, 2, "b4 user compositor node count untouched");
    assertEq(b4.origNodeTree.nodes.items[0].type, "UserGlareNode", "b4 user node 0 untouched");
    assertEq(b4.origNodeTree.nodes.items[1].type, "UserColorBalanceNode", "b4 user node 1 untouched");
    assertEq(b4.win.scene, b4.origScene, "b4 restored original scene");
    assertEq(b4.removedScenes.length, 1, "b4 removed disposable scene");
    assertEq(b4.scenes.length, 1, "b4 no leaked scenes");
    assertEq(b4.origScene.render.resolution_x, 1920, "b4 original resolution preserved");
    assertEq(b4.origScene.frame_current, 7, "b4 original frame preserved");

    // 3. Blender 4.x mid-bake exception STILL preserves user compositor graph & cleans up bake scene.
    const b4Err = makeMockBpy({ blender5: false, failAtFrame: 1, innerW: 8, innerH: 8 });
    globalThis.bpy = b4Err.mockBpy;
    let threw = false;
    try {
      await runBakuFlipbookBake({
        id: "selftest.b4_err", columns: 2, rows: 1, frame_count: 2, cell_size: 16, padding: 4,
        max_displacement_px: 8.0, out: "mem/b4_err", writeFile: b4Err.writeFile, mkdir: b4Err.mkdir,
      });
    } catch (_) {
      threw = true;
    }
    assertEq(threw, true, "b4 exception propagates");
    assertEq(b4Err.origNodeTree.nodes.items.length, 2, "b4 err user compositor node count untouched");
    assertEq(b4Err.win.scene, b4Err.origScene, "b4 err restored original scene");
    assertEq(b4Err.removedScenes.length, 1, "b4 err removed disposable scene");
    assertEq(b4Err.scenes.length, 1, "b4 err no leaked scenes");

    // 4. Blender 5.x compositing_node_group + file_output_items + directory path.
    const b5 = makeMockBpy({ blender5: true, innerW: 8, innerH: 8 });
    globalThis.bpy = b5.mockBpy;
    const res5 = await runBakuFlipbookBake({
      id: "selftest.b5", columns: 2, rows: 1, frame_count: 2, cell_size: 16, padding: 4,
      max_displacement_px: 8.0, out: "mem/b5", writeFile: b5.writeFile, mkdir: b5.mkdir,
    });
    assertEq(res5.status, "baked", "b5 status");
    assertEq(b5.origScene.compositing_node_group, b5.origNodeTree, "b5 user compositing_node_group untouched");
    assertEq(b5.win.scene, b5.origScene, "b5 restored original scene");
    assertEq(b5.removedScenes.length, 1, "b5 removed disposable scene");
    assertEq(b5.removedGroups.length, 1, "b5 removed temp node group");
    assertEq(b5.groups.length, 0, "b5 no leaked node groups");
    const motionImg = b5.savedImages["mem/b5/motion.png"];
    if (!motionImg) throw new Error("b5 motion.png not saved");
    // Top-left cell 0 pixel (pad=4, y=4) in Blender bottom-to-top buffer is row (16 - 1 - 4) = 11.
    const mi = (11 * 32 + 4) * 4;
    assertEq(Math.round(motionImg.pixels[mi] * 255), encX, "b5 packed R matches +4 px forward");
    assertEq(Math.round(motionImg.pixels[mi + 1] * 255), encY, "b5 packed G matches +2 px forward");
  } finally {
    if (prevBpy === undefined) delete globalThis.bpy;
    else globalThis.bpy = prevBpy;
  }

  return {
    status: "self_test_passed",
    checks: ["cycles_zw_sign_proof", "blender4_preserve_ok", "blender4_preserve_on_throw", "blender5_comp_group"],
  };
}

const api = {
  FLIPBOOK_MANIFEST_FORMAT,
  MIN_CELL_PADDING_PX,
  NEUTRAL_MV_BYTE,
  cellUv,
  encodeForwardFlowByte,
  buildManifest,
  packFlipbookAtlases,
  extractForwardFlowPx,
  runBakuFlipbookBake,
  parseCliArgs,
  runSelfTest,
};

if (typeof module !== "undefined" && module.exports) {
  module.exports = api;
}

const isNodeMain =
  typeof require !== "undefined" &&
  typeof module !== "undefined" &&
  require.main === module &&
  typeof process !== "undefined" &&
  Array.isArray(process.argv);

if (isNodeMain) {
  (async () => {
    try {
      const { opts, selfTest, help } = parseCliArgs(process.argv.slice(2));
      if (help) {
        process.stdout.write(
          "Usage: node recipes/baku/vfx_flipbook.js (--self-test | --params '<json>' | --id ID [options])\n"
        );
        process.exit(0);
      }
      const result = selfTest ? await runSelfTest() : await runBakuFlipbookBake(opts);
      process.stdout.write(`${JSON.stringify(result, null, 2)}\n`);
    } catch (err) {
      process.stderr.write(`${err && err.message ? err.message : String(err)}\n`);
      process.exit(1);
    }
  })();
} else if (typeof getBpy() !== "undefined" && typeof module === "undefined") {
  const rawParams = typeof params !== "undefined" ? params : globalThis.params;
  if (rawParams !== undefined && rawParams !== null) {
    const parsedParams = typeof rawParams === "string" ? JSON.parse(rawParams) : rawParams;
    if (parsedParams && typeof parsedParams === "object") {
      return runBakuFlipbookBake(parsedParams);
    }
  }
}
