#include "raster_input.hlsli"
Texture2D<float4> source_tex : register(t0, space2);
SamplerState source_samp : register(s0, space2);
cbuffer PostTexelUniform : register(b0, space3) {
    float2 texel;
    float radius;
    float pad;
};

float3 tap(float2 uv, float x, float y) {
    return source_tex.SampleLevel(source_samp, uv + float2(x, y) * texel * radius, 0).rgb;
}

// Separable [1 2 1] tent for additive accumulation into the next larger mip.
float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float3 corners = tap(uv,-1,-1) + tap(uv,1,-1) + tap(uv,-1,1) + tap(uv,1,1);
    float3 edges = tap(uv,-1,0) + tap(uv,1,0) + tap(uv,0,-1) + tap(uv,0,1);
    return float4((corners + 2.0 * edges + 4.0 * tap(uv,0,0)) / 16.0, 1.0);
}
