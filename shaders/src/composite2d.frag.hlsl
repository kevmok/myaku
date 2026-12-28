#include "display.hlsli"
#include "display_matrix.hlsli"
#include "tonemap.hlsli"
#include "composite2d.hlsli"

// The bloom pyramid stays at the authored resolution when the window resizes.
// Sample the scene at texel centers even on a display too small for a 1:1 fit.
Texture2D<float4> scene : register(t0, space2);
Texture2D<float4> bloom : register(t1, space2);
SamplerState scene_samp : register(s0, space2);
SamplerState bloom_samp : register(s1, space2);
cbuffer Composite2DOutput : register(b1, space3) {
    float4 output_params; // centered origin.xy, fitted scale, software sRGB flag
    float4 red;
    float4 green;
    float4 blue;
};

float4 fs_main(float4 pos : SV_Position) : SV_Target0 {
    float2 local = (pos.xy - output_params.xy) / output_params.z;
    if (any(local < 0.0) || any(local >= logical.xy))
        return float4(0.0, 0.0, 0.0, 1.0);
    float2 texel = floor(local);
    float3 hdr = scene.SampleLevel(scene_samp, (texel + 0.5) / logical.xy, 0).rgb;
    if (post.x > 0.0 && post.y > 0.0) {
        float2 inv_size = 1.0 / max(floor(display.xy * 0.5), 1.0);
        float2 uv = local / logical.xy;
        float3 glow = 0;
        for (int y = -1; y <= 1; ++y)
            for (int x = -1; x <= 1; ++x)
                glow += (2.0 - abs(float(x))) * (2.0 - abs(float(y))) / 16.0
                    * bloom.SampleLevel(bloom_samp, uv + float2(x, y) * inv_size, 0).rgb;
        float k = min(post.x, 1.0);
        hdr = hdr * (1.0 - k) + glow * (k / post.y);
    }
    float3 x = max(hdr * post.z, 0.0);
    if (logical.w < 0.5) x = agx(x);
    else if (logical.w < 1.5) x = neutral(x);
    x = transform_display(saturate(x), red, green, blue);
    return float4(display_rgb(x, output_params.w), 1.0);
}
