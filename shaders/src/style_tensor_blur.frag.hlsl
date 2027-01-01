#include "raster_input.hlsli"
// Separable Gaussian on the half-resolution tensor. Bilinear pairs combine
// the +/-1..4 neighbours into four samples, preserving the signed F component.
Texture2D<float4> tensor_tex : register(t0, space2);
SamplerState linear_clamp : register(s0, space2);
cbuffer TensorBlur : register(b0, space3) { float4 axis; };
float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float2 a = 1.38461538 * axis.xy, b = 3.23076923 * axis.xy;
    return 0.22702703 * tensor_tex.SampleLevel(linear_clamp,uv,0)
        + 0.31621622 * (tensor_tex.SampleLevel(linear_clamp,uv-a,0) + tensor_tex.SampleLevel(linear_clamp,uv+a,0))
        + 0.07027027 * (tensor_tex.SampleLevel(linear_clamp,uv-b,0) + tensor_tex.SampleLevel(linear_clamp,uv+b,0));
}
