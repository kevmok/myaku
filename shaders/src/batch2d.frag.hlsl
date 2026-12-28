#include "display.hlsli"

struct Varyings { float4 pos : SV_Position; float2 uv : TEXCOORD0; float4 color : TEXCOORD1; };
Texture2D<float4> tex : register(t0, space2);
SamplerState samp : register(s0, space2);
cbuffer Batch2DFragUniform : register(b0, space3) {
    float4 encode_srgb;
    float4 dark_flash;
    float4 palette_row;
};

float4 fs_main(Varyings v) : SV_Target0 {
    // The sRGB view decodes the atlas, including indices in its red byte.
    float4 source = tex.Sample(samp, v.uv);
    if (palette_row.w > 0.0) {
        float index = min(round(255.0 * display_rgb(source.rrr, 1.0).r), palette_row.w - 1.0);
        float2 uv = palette_row.xy + float2(index * palette_row.z, 0.0);
        source.rgb = tex.SampleLevel(samp, uv, 0.0).rgb;
    }
    // Straight alpha stays identical to the picking pass, even at full flash.
    float3 lit = source.rgb * v.color.rgb + (1.0 - saturate(source.rgb)) * dark_flash.rgb;
    lit = lerp(lit, float3(1.0, 1.0, 1.0), dark_flash.a);
    return float4(display_rgb(lit, encode_srgb.x), source.a * v.color.a);
}
