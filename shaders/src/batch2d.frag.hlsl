#include "display.hlsli"

struct Varyings { float4 pos : SV_Position; float2 uv : TEXCOORD0; float4 color : TEXCOORD1; };
Texture2D<float4> tex : register(t0, space2);
SamplerState samp : register(s0, space2);
cbuffer Batch2DFragUniform : register(b0, space3) { float4 encode_srgb; };

float4 fs_main(Varyings v) : SV_Target0 {
    // The sRGB texture view decodes RGB. Both alphas are straight.
    float4 tinted = tex.Sample(samp, v.uv) * v.color;
    return float4(display_rgb(tinted.rgb, encode_srgb.x), tinted.a);
}
