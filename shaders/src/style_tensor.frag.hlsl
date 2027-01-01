#include "raster_input.hlsli"
// RGB Sobel structure tensor. Keep the signed cross term in a floating-point target.
#include "style_color.hlsli"
Texture2D<float4> source_tex : register(t0, space2);
SamplerState linear_clamp : register(s0, space2);
cbuffer TensorStep : register(b0, space3) { float4 step_size; };

float3 read_rgb(float2 uv) {
    return to_paper(source_tex.SampleLevel(linear_clamp,uv,0).rgb,step_size.z);
}

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float2 x = float2(step_size.x,0), y = float2(0,step_size.y);
    float3 a = read_rgb(uv-x-y), b = read_rgb(uv-y), c = read_rgb(uv+x-y);
    float3 d = read_rgb(uv-x), f = read_rgb(uv+x);
    float3 g = read_rgb(uv-x+y), h = read_rgb(uv+y), i = read_rgb(uv+x+y);
    float3 gx = ((c-a) + 2*(f-d) + (i-g)) * 0.125;
    float3 gy = ((g-a) + 2*(h-b) + (i-c)) * 0.125;
    return float4(dot(gx,gx),dot(gx,gy),dot(gy,gy),1);
}
