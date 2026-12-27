#include "light2d.hlsli"
#include "cascade2d.hlsli"

// Integrates cascade 0 into per-texel irradiance: pi times the normal-weighted mean radiance,
// bilinear over the four nearest probes.
Texture2D<float4> cascade : register(t0, space2);
Texture2D<float4> normals : register(t1, space2);
SamplerState cascade_samp : register(s0, space2);
SamplerState normals_samp : register(s1, space2);

float4 fs_main(float4 pos : SV_Position) : SV_Target0 {
    int2 p = int2(pos.xy);
    int spacing = int(probe.x);
    int2 tile = tile_size(probe.y, 0);
    float2 atlas_inv;
    cascade.GetDimensions(atlas_inv.x, atlas_inv.y);
    atlas_inv = 1.0 / atlas_inv;
    int2 twice = 2 * (p + int2(window_origin.xy - window_origin.zw)) + 1 - spacing;
    int2 base = int2(floor_div(twice.x, 2 * spacing), floor_div(twice.y, 2 * spacing));
    float2 f = float2(twice - 2 * spacing * base) / float(2 * spacing);
    float3 n = FETCH(normals, p, 1.0 / window.xy).xyz;
    bool camera_facing = n.x == 0.0 && n.y == 0.0;
    float3 total = 0;
    for (int corner = 0; corner < 4; ++corner) {
        int2 c = int2(corner % 2, corner / 2);
        float2 w = lerp(1.0 - f, f, float2(c));
        int2 cell = clamp(base + c - int2(grid_origin.xy), 0, int2(probe.zw) - 1);
        float4 facing = 0, flat = 0;
        for (int j = 0; j < int(probe.y); ++j) {
            float3 radiance = FETCH(cascade, ray_texel(cell, j, tile), atlas_inv).rgb;
            float k = max(n.z, 0.0) + max(dot(n.xy, direction(j, probe.y)), 0.0);
            facing += float4(k * radiance, k);
            flat += float4(radiance, 1.0);
        }
        // A normal that faces no ray falls back to the plain mean.
        float4 sum = camera_facing || !(facing.w > 0.0) ? flat : facing;
        total += w.x * w.y * sum.rgb / sum.w;
    }
    return float4(PI * total, 1.0);
}
