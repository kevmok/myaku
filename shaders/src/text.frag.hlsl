#include "display.hlsli"

struct Varyings { float4 pos : SV_Position; float2 uv : TEXCOORD0; float4 color : TEXCOORD1; };
Texture2D<float4> tex : register(t0, space2);
SamplerState samp : register(s0, space2);
cbuffer OutputTransfer : register(b0, space3) { float4 encode_srgb; };

float4 fs_main(Varyings v) : SV_Target0 {
    float coverage = tex.Sample(samp, v.uv).r;
    return float4(display_rgb(v.color.rgb, encode_srgb.x), coverage * v.color.a);
}
