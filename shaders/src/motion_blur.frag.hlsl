#include "raster_input.hlsli"
#include "camera_depth.hlsli"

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

float2 motion(float2 uv, float raw) {
    // At reverse-Z infinity the homogeneous direction has w=0. Camera
    // rotation still moves sky pixels while translation has no effect.
    float4 h = mul(inv_view_proj, float4(camera_ndc(uv), raw, 1));
    float2 delta = 0;
    if (shutter.x > 0) {
        float4 prev = mul(prev_view_proj, h);
        if (prev.w > 1e-5) delta = (uv - screen_uv(prev)) * shutter.x;
    }
    if (counts.x > 0 && raw > 0) {
        float3 p = h.xyz / h.w;
        for (uint i = 0; i < counts.x; ++i) {
            float3 axis = axis_outer[i].xyz;
            float3 d = p - center_inner[i].xyz;
            float axial = dot(d, axis);
            float radius = length(d - axial * axis);
            if (abs(axial) > velocity_width[i].w || radius < center_inner[i].w || radius > axis_outer[i].w) continue;
            float3 v = velocity_width[i].xyz + cross(axis, d) * angular_speed[i];
            float4 next = mul(view_proj, float4(p + v * shutter.y, 1));
            if (next.w > 1e-5) delta += screen_uv(next) - uv;
            break;
        }
    }
    return delta * min(1.0, shutter.z / max(length(delta * screen_depth.xy), 1e-5));
}

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float raw = main_depth.SampleLevel(depth_samp, uv, 0);
    float4 center = hdr_scene.SampleLevel(hdr_samp, uv, 0);
    float2 velocity = motion(uv, raw);
    float2 pixels = velocity * screen_depth.xy;
    if (dot(pixels, pixels) < 0.25) return center;

    float z = screen_depth.z / max(raw, 1e-10);
    float tolerance = max(1e-6, screen_depth.w * max(1.0, z));
    float3 sum = 0;
    float weight = 0;
    uint samples = uint(shutter.w);
    for (uint i = 0; i < samples; ++i) {
        float2 q = uv + velocity * (float(i) / (samples - 1) - 0.5);
        if (any(q <= 0) || any(q >= 1)) continue;
        // Snap color and depth to the same texel so bilinear filtering cannot
        // pull a rejected foreground texel into an accepted background tap.
        q = (floor(q * screen_depth.xy) + 0.5) / screen_depth.xy;
        float tap = main_depth.SampleLevel(depth_samp, q, 0);
        if ((tap == 0) != (raw == 0)) continue;
        float diff = abs(screen_depth.z / max(tap, 1e-10) - z);
        if (diff > tolerance) continue;
        float2 relative = (motion(q, tap) - velocity) * screen_depth.xy;
        float agreement = 1 - smoothstep(0.25, 0.9, length(relative) / length(pixels));
        float w = agreement * (1 - smoothstep(0, tolerance, diff));
        sum += hdr_scene.SampleLevel(hdr_samp, q, 0).rgb * w;
        weight += w;
    }
    return float4(weight > 1e-5 ? sum / weight : center.rgb, center.a);
}
