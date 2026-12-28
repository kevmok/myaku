// The same projected vertices feed depth, cutout and lit passes, including skinning
// and wind. Snapping affects XY only. Preserve W for clipping and the device depth.
cbuffer RetroGrid : register(b1, space1) {
    float4 grid; // width, height, 1/width, 1/height
    float4 key_light;
};
float4 snap_to_grid(float4 clip) {
    if (clip.w > 1e-5) {
        float2 px = (clip.xy / clip.w * 0.5 + 0.5) * grid.xy;
        clip.xy = (floor(px + 0.5) * grid.zw * 2.0 - 1.0) * clip.w;
    }
    return clip;
}
