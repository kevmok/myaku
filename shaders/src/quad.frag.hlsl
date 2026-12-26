#include "display.hlsli"

struct Varyings { float4 pos : SV_Position; float2 uv : TEXCOORD0; float3 tint : TEXCOORD1; };
Texture2D<float4> tex : register(t0, space2);
SamplerState samp : register(s0, space2);
cbuffer OutputTransfer : register(b0, space3) { float4 encode_srgb; };

float4 fs_main(Varyings v) : SV_Target0 {
    float4 texel = tex.Sample(samp, v.uv);
    return float4(display_rgb(texel.rgb * v.tint, encode_srgb.x), texel.a);
}
