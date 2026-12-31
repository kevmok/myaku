# Creator fragments, ABI 1

Run from the checkout with Blood 0.0.28, glslang, spirv-val and spirv-cross on PATH.

```sh
unset BLOOD_TOOLCHAIN_ACTIVE && eval "$(tools/sdl3_pin.sh --env)"
blood run --frozen tools/material_cook -- tools/material_cook/tint.frag.hlsl tools/material_cook/tint.json /tmp/tint.pack.json
blood run --frozen tools/material_cook -- --verify /tmp/tint.pack.json
```

The cooker validates and reflects two modules. The Vulkan module uses combined samplers without binding shifts. The intermediate Metal module preserves separate texture and sampler bindings. When available, `xcrun metal` also compiles the translation. If both DXC and DXV are on PATH, the cook includes validated DXIL. Pass `--dxc PATH --dxv PATH` after the output path to require specific executables. Tool failures abort the cook. The CLI writes diagnostics as JSON to stderr.

Use the adjacent tint files as a minimal descriptor and standalone HLSL example. ABI 1 supports an opaque rigid mesh color pass. The fragment replaces the material bindings for that draw. Depth, shadow and skinning behavior stays with the engine. Shader code must be trusted. The hashes detect corruption and do not authenticate the author.

| Profile | Total sampler pairs | Creator pairs in space2 | Reserved pairs | Total UBOs | Creator b0 max |
| --- | ---: | --- | --- | ---: | ---: |
| Pbr3D | 10 | 0–3 | 4–9 | 3 | 112 B |
| StyleLit3D | 11 | 0–3 | 4–10 | 3 | 144 B |
| StyleRetro3D | 6 | 0–1 | 2–5 | 3 | 112 B |

- Declare only active creator resources. Texture2D and SamplerState pairs are dense from zero and sampled together. List textures in slot order. The asset path is project-relative and the host supplies a live texture and sampler. Texture files stay in the asset system.
- Use exactly one `CreatorParams` cbuffer at `register(b0, space3)`. The engine reserves b1 for scene data and b2 for cascades. List parameters in increasing offset order. A float4 uses size 16 and four defaults. A float uses size 4 and one default. Each begins at a multiple of 16 and occupies a full lane. Use explicit `packoffset(cN)` for scalar lanes. Set `parameter_bytes` to the last lane's end.
- Keep the matching vertex stage's TEXCOORD order, including unused fields before active ones. Use `float4 fs_main(...): SV_Target0`. ABI 1 accepts a single translation unit without directives, backslashes or double underscores.
- Each pack contains an ABI version and entries with a descriptor, SHA-256 of its canonical Blood JSON, and target records with format, SHA-256 of the raw bytes and base64 code. Target slugs are `msl`, `spirv` and `dxil`. Every entry must support the selected vertex palette's target.

## Renderer integration

Load with `draw.load_material_pack(json)?`, then `draw.prewarm_material_pack(dev, pack, palette)?`. The palette must include pbr3d.vertex for PBR and illustrated materials and style_retro.vertex for retro materials. Call `cache.instance(id, slots)?` with borrowed GPU slots in descriptor order. Use `instance.set_parameter(name, values)` and `instance.set_texture(name, slot)` to change a single instance. Keep the handles alive through draw completion.

In `lit_draws`, after the rigid vertex uniform push and before the built-in material bindings, handle only an opaque, single rigid draw with an assigned instance. Map the surface pass to its matching profile. Leave depth, alpha, batched, wind and skinned draws on the built-in path.

```blood
if cache.draw_indexed(instance, profile, cmd, pass, m.double_sided, r.camera_depth,
    d.mesh.buffers.vertices, d.mesh.buffers.indices, d.mesh.count) {
    count_draw(mut count, d.mesh.count)
    continue
}
```

The call binds and submits once. A miss returns false before changing GPU state. Read cumulative counters with `cache.telemetry()` and release all four depth and cull variants per entry with `cache.destroy()` after GPU work drains. The standalone Metal test uses the actual rigid PBR vertex shader and compares every pixel of three HDR readbacks.
