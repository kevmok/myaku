#include "raster_input.hlsli"
// Anisotropic Kuwahara with eight overlapping polynomial sectors (Kyprianidis et al.).
#include "style_color.hlsli"
Texture2D<float4> source_tex : register(t0, space2);
Texture2D<float4> tensor_tex : register(t1, space2);
SamplerState color_sampler : register(s0, space2);
SamplerState tensor_sampler : register(s1, space2);
cbuffer Brush : register(b0, space3) { float4 brush; }; // texel, manual sRGB, radius

float4 sectors(float2 p) {
    float2 h = 0.35 - 3.77 * p*p;
    float4 v = max(0, float4(h.x + p.y, h.y - p.x, h.x - p.y, h.y + p.x));
    return v * v;
}

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float3 j = tensor_tex.SampleLevel(tensor_sampler,uv,0).xyz;
    float trace = j.x + j.z;
    if (trace < 1e-6) return float4(source_tex.SampleLevel(color_sampler,uv,0).rgb,1);
    float gap = length(float2(j.x-j.z,2*j.y));
    float major = 0.5*(trace + gap);
    float2 tangent = float2(major-j.x,-j.y);
    tangent = dot(tangent,tangent) > 1e-14 ? normalize(tangent) : float2(0,1);
    float stretch = 1.0 + 1.28 * saturate(gap / (trace + 0.00012));
    float2 along = tangent * stretch, across = float2(-tangent.y,tangent.x) / stretch;
    float4 means[8];
    float3 squares[8];
    [unroll] for (int k=0; k<8; ++k) { means[k] = 0; squares[k] = 0; }

    // Map a fixed disc through the eigensystem. The footprint can elongate
    // without increasing the number of texture reads on high-contrast edges.
    for (int y=-3; y<=3; ++y) {
        for (int x=-3; x<=3; ++x) {
            if (x*x+y*y > 11) continue;
            float2 v = float2(x,y)/6.64;
            float2 offset = (v.x*along + v.y*across) * (2*brush.w) * brush.xy;
            float3 color = to_paper(source_tex.SampleLevel(color_sampler,uv+offset,0).rgb,brush.z);
            float4 even = sectors(v);
            float4 odd = sectors(float2(v.x-v.y,v.x+v.y) * 0.70710678);
            float weight = exp(-3.125*dot(v,v)) / max(dot(even+odd,1),1e-6);
            [unroll] for (int i=0; i<4; ++i) {
                float a = even[i]*weight, b = odd[i]*weight;
                means[2*i] += float4(color,1)*a;
                means[2*i+1] += float4(color,1)*b;
                squares[2*i] += color*color*a;
                squares[2*i+1] += color*color*b;
            }
        }
    }
    float4 out_color = 0;
    [unroll] for (int sector=0; sector<8; ++sector) {
        float inv = rcp(max(means[sector].w,1e-6));
        float3 m = means[sector].rgb*inv;
        float3 variance = abs(squares[sector]*inv - m*m);
        float spread = 135.0*dot(variance,1);
        float q = spread*spread;
        float weight = rcp(1.0 + q*q);
        out_color += float4(m,1)*weight;
    }
    float3 result = out_color.rgb / max(out_color.w,1e-12);
    return float4(from_paper(chroma(result,1.075),brush.z),1);
}
