#include "contact_shadow.hlsli"

// Projected depth is affine over a triangle. Use the smaller one-sided
// derivative on each axis to avoid fitting across a silhouette.
float slope(float2 uv, float2 step_uv, float z) {
    float a = z - depth_tex.SampleLevel(depth_samp, uv - step_uv, 0);
    float b = depth_tex.SampleLevel(depth_samp, uv + step_uv, 0) - z;
    return abs(a) < abs(b) ? a : b;
}

// March toward the sun in view space. A nearby foreground depth can block the
// ray. A large gap is a disconnected foreground layer, not a solid column.
float4 fs_main(float4 pos : SV_Position, float2 uv : TEXCOORD0) : SV_Target0 {
    bool ortho = contact_ortho();
    float2 size = contact_depth_size();
    uv = contact_uv(uv, size);
    float z = depth_tex.SampleLevel(depth_samp, uv, 0);
    if (camera_empty(z, ortho)) return 1.0;
    float2 texel = 1.0 / size;
    float2 gradient = float2(slope(uv, float2(texel.x, 0), z), slope(uv, float2(0, texel.y), z));
    float distance = contact_depth(z);
    float3 origin = float3(camera_ndc(uv) * (ortho ? 1.0 : distance) / projection.xy, -distance);
    // Static interleaved gradient noise. Identical frames yield the same taps.
    float jitter = frac(52.9829189 * frac(dot(floor(pos.xy), float2(0.06711056, 0.00583715))));
    const int steps = 12;
    float3 delta = light_ray.xyz * (light_ray.w / steps);
    float3 ray = origin + delta * (0.5 + jitter);
    float near_z = ortho ? projection.w / projection.z : projection.w;
    for (int i = 0; i < steps; ++i, ray += delta) {
        if (-ray.z <= near_z) break;
        float2 tap = 0.5 + float2(0.5, -0.5) * ray.xy * projection.xy / (ortho ? 1.0 : -ray.z);
        if (any(tap <= 0) || any(tap >= 1)) break;
        float sample_z = depth_tex.SampleLevel(depth_samp, tap, 0);
        if (camera_empty(sample_z, ortho)) continue;
        // Evaluate the sampled plane at the ray's subpixel position. Using
        // the texel centre unchanged creates false blockers on grazing slopes.
        sample_z += dot(gradient, frac(tap * size) - 0.5);
        if (sample_z <= 0.0 || sample_z >= 1.0) continue;
        float gap = -ray.z - contact_depth(sample_z);
        if (gap > 0.002 && gap < contact_params.z) {
            float weight = 1.0 - smoothstep(0.65, 1.0, (i + jitter) / steps);
            return 1.0 - weight * contact_params.w;
        }
    }
    return 1.0;
}
