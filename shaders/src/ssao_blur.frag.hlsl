#include "camera_depth.hlsli"
Texture2D<float4> ao_tex : register(t0, space2);
Texture2D<float> depth_tex : register(t1, space2);
SamplerState ao_samp : register(s0, space2);
SamplerState depth_samp : register(s1, space2);
cbuffer SsaoBlurUniform : register(b0, space3) {
    float2 texel_dir;
    float depth_sigma;
    float near_z; // zero for orthographic
};

float4 fs_main(float4 pos : SV_Position, float2 uv : TEXCOORD0) : SV_Target0 {
    uint w, h;
    depth_tex.GetDimensions(w, h);
    float2 size = float2(w, h);
    float2 pixel = floor(pos.xy);
    float2 step = sign(texel_dir);
    bool ortho = near_z == 0.0;
    float z = depth_tex.SampleLevel(depth_samp, half_depth_uv(pixel, size), 0);
    if (camera_empty(z, ortho)) return float4(0.5, 0.5, 1, 1);
    float center = ortho ? z : near_z / z;
    float4 sum = 0.0;
    float weights = 0.0;
    for (int i = -4; i <= 4; ++i) {
        float2 tap = uv + texel_dir * i;
        float d = depth_tex.SampleLevel(depth_samp, half_depth_uv(pixel + step * i, size), 0);
        if (camera_empty(d, ortho)) continue;
        float dz = ((ortho ? d : near_z / d) - center) / max(depth_sigma, 1e-7);
        float w = exp(-0.5 * (i * i * 0.25 + dz * dz));
        sum += w * ao_tex.SampleLevel(ao_samp, tap, 0);
        weights += w;
    }
    float4 result = sum / weights;
    float3 b = result.xyz * 2 - 1;
    return float4(0.5 + 0.5*b*rsqrt(max(dot(b,b),1e-8)),result.w);
}
