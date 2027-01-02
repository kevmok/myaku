#include "raster_input.hlsli"
#include "camera_depth.hlsli"
#include "coverage.hlsli"

Texture2D<float4> hdr_scene : register(t0, space2);
Texture2D<float> main_depth : register(t1, space2);
SamplerState hdr_samp : register(s0, space2);
SamplerState depth_samp : register(s1, space2);

cbuffer MotionBlurUniform : register(b0, space3) {
    column_major float4x4 inv_view_proj;
    column_major float4x4 view_proj;
    column_major float4x4 prev_view_proj;
    float4 screen_depth; // size xy, near plane, relative depth threshold
    float4 shutter;      // camera scale, shutter seconds, pixel cap, sample count
    uint4 counts;
    float4 center_inner[4];
    float4 axis_outer[4];
    float4 velocity_width[4];
    float4 angular_speed;
};

float2 screen_uv(float4 clip) {
    return clip.xy / clip.w * float2(0.5, -0.5) + 0.5;
}

float2 motion(float2 uv, float raw, float z, out uint region, out bool gap) {
    // At reverse-Z infinity the homogeneous direction has w=0. Camera
    // rotation still moves sky pixels while translation has no effect.
    float4 h = mul(inv_view_proj, float4(camera_ndc(uv), raw, 1));
    float2 delta = 0;
    if (shutter.x > 0) {
        float4 prev = mul(prev_view_proj, h);
        if (prev.w > 1e-5) delta = (uv - screen_uv(prev)) * shutter.x;
    }
    region = counts.x;
    gap = false;
    if (counts.x > 0) {
        // Infinite reverse Z maps clip Z=0 to a world direction per unit of
        // view depth. Leave it unnormalized so t_plane and near/raw agree.
        float4 eye = mul(inv_view_proj, float4(0, 0, 1, 0));
        float3 origin = eye.xyz / eye.w;
        float3 ray = mul(inv_view_proj, float4(camera_ndc(uv), 0, 1)).xyz;
        for (uint i = 0; i < counts.x; ++i) {
            float3 axis = axis_outer[i].xyz;
            float denom = dot(ray, axis);
            if (abs(denom) < 1e-6) continue;
            float t_plane = dot(center_inner[i].xyz - origin, axis) / denom;
            float half_width = velocity_width[i].w;
            // Keep the front face strict even when the depth tolerance is large.
            if (t_plane <= 0 || z < t_plane - half_width) continue;
            float3 p = origin + ray * t_plane;
            float3 d = p - center_inner[i].xyz;
            float radius = length(d);
            if (radius < center_inner[i].w || radius > axis_outer[i].w) continue;
            float3 v = velocity_width[i].xyz + cross(axis, d) * angular_speed[i];
            float4 next = mul(view_proj, float4(p + v * shutter.y, 1));
            if (next.w <= 1e-5) continue;
            delta += screen_uv(next) - uv;
            region = i;
            gap = raw == 0 || z > t_plane + half_width + screen_depth.w * max(1.0, t_plane);
            break;
        }
    }
    return delta * min(1.0, shutter.z / max(length(delta * screen_depth.xy), 1e-5));
}

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float raw = main_depth.SampleLevel(depth_samp, uv, 0);
    float4 center = hdr_scene.SampleLevel(hdr_samp, uv, 0);
    float z = screen_depth.z / max(raw, 1e-10);
    uint region;
    bool gap;
    float2 velocity = motion(uv, raw, z, region, gap);
    float2 pixels = velocity * screen_depth.xy;
    if (dot(pixels, pixels) < 0.25) return center;

    float tolerance = max(1e-6, screen_depth.w * max(1.0, z));
    float3 sum = 0;
    float weight = 0;
    uint samples = uint(shutter.w);
    float jitter = coverage_ign(uv * screen_depth.xy) - 0.5;
    for (uint i = 0; i < samples; ++i) {
        float2 q = uv + velocity * ((float(i) + 0.5 + jitter) / samples - 0.5);
        if (any(q <= 0) || any(q >= 1)) continue;
        // Snap color and depth to the same texel so bilinear filtering cannot
        // pull a rejected foreground texel into an accepted background tap.
        q = (floor(q * screen_depth.xy) + 0.5) / screen_depth.xy;
        float tap = main_depth.SampleLevel(depth_samp, q, 0);
        float tap_z = screen_depth.z / max(tap, 1e-10);
        float diff = abs(tap_z - z);
        if (region == counts.x && ((tap == 0) != (raw == 0) || diff > tolerance)) continue;
        uint tap_region;
        bool tap_gap;
        float2 tap_velocity = motion(q, tap, tap_z, tap_region, tap_gap);
        // Both rays must reach the same annulus. A foreground occluder
        // receives no wheel motion and can never enter a wheel pixel's sum.
        if (tap_region != region) continue;
        float2 relative = (tap_velocity - velocity) * screen_depth.xy;
        float agreement = 1 - smoothstep(0.25, 0.9, length(relative) / length(pixels));
        float w = region == counts.x ? agreement * (1 - smoothstep(0, tolerance, diff)) : agreement;
        if (w <= 0.0) continue;
        // A spoke can expose background and a gap can pick up a spoke.
        // Two gaps leave the stationary background at its original pixel.
        float3 color = gap && tap_gap ? center.rgb : hdr_scene.SampleLevel(hdr_samp, q, 0).rgb;
        sum += color * w;
        weight += w;
    }
    if (weight <= 1e-5) return center;
    return float4(sum / weight, center.a);
}
