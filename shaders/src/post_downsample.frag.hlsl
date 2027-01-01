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

// Jimenez 13-tap filter. Half the weight goes to the inner box, half to
// four overlapping 2x2 boxes on the outer grid.
float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float3 inner = tap(uv,-1,-1) + tap(uv,1,-1) + tap(uv,-1,1) + tap(uv,1,1);
    float3 corners = tap(uv,-2,-2) + tap(uv,2,-2) + tap(uv,-2,2) + tap(uv,2,2);
    float3 edges = tap(uv,-2,0) + tap(uv,2,0) + tap(uv,0,-2) + tap(uv,0,2);
    return float4((inner + tap(uv,0,0)) * 0.125 + corners * 0.03125 + edges * 0.0625, 1.0);
}
