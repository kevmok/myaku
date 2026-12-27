#include "composite2d.hlsli"

// First bloom level: a 13-tap downsample of the integer-upscaled scene at display resolution, with a
// normalized Karis weight per 4-tap group.
Texture2D<float4> scene : register(t0, space2);
SamplerState scene_samp : register(s0, space2);

// Exactly the bilinear tap an upscaled copy would give at display position `px`: neighbouring display
// pixels usually share a logical texel, so only block edges interpolate.
float3 tap(float2 px, float x, float y) {
    float2 q = px + float2(x, y) - 0.5;
    float2 f = floor(q);
    float2 lo = floor((clamp(f, 0.0, display.xy - 1.0) + 0.5) / logical.z);
    float2 hi = floor((clamp(f + 1.0, 0.0, display.xy - 1.0) + 0.5) / logical.z);
    return scene.SampleLevel(scene_samp, (lo + 0.5 + (hi - lo) * (q - f)) / logical.xy, 0).rgb;
}

float4 group(float3 a, float3 b, float3 c, float3 d, float weight) {
    float3 mean = (a + b + c + d) * 0.25;
    float w = weight / (1.0 + max(dot(mean, float3(0.2126, 0.7152, 0.0722)), 0.0));
    return float4(mean * w, w);
}

float4 fs_main(float4 pos : SV_Position) : SV_Target0 {
    float2 px = pos.xy * display.xy / max(floor(display.xy * 0.5), 1.0);
    float3 a = tap(px, -2, -2), b = tap(px, 0, -2), c = tap(px, 2, -2);
    float3 d = tap(px, -2, 0), e = tap(px, 0, 0), f = tap(px, 2, 0);
    float3 g = tap(px, -2, 2), h = tap(px, 0, 2), i = tap(px, 2, 2);
    float4 sum = group(tap(px, -1, -1), tap(px, 1, -1), tap(px, -1, 1), tap(px, 1, 1), 0.5)
        + group(a, b, d, e, 0.125) + group(b, c, e, f, 0.125)
        + group(d, e, g, h, 0.125) + group(e, f, h, i, 0.125);
    return float4(sum.rgb / sum.w, 1.0);
}
