#include "display.hlsli"

Texture2D<float4> scene : register(t0, space2);
Texture2D<float4> bloom : register(t1, space2);
SamplerState scene_samp : register(s0, space2);
SamplerState bloom_samp : register(s1, space2);
cbuffer PostTonemapUniform : register(b0, space3) {
    float exposure;
    float bloom_intensity;
    float film_enabled;
    float encode_srgb;
};

// Rec.709 -> Rec.2020 -> AgX base contrast -> display-linear Rec.709.
float3 agx(float3 c) {
    c = mul(float3x3(0.6274,0.3293,0.0433, 0.0691,0.9195,0.0113, 0.0164,0.0880,0.8956), c);
    c = mul(float3x3(0.8566271533,0.0951212405,0.0482516061,
        0.1373189729,0.7612419906,0.1014390365, 0.1118982130,0.0767994186,0.8113023684), c);
    float3 x = saturate((log2(max(c,1e-10))+12.47393)/16.499999);
    float3 x2 = x*x, x4 = x2*x2;
    c = 15.5*x4*x2 - 40.14*x4*x + 31.96*x4 - 6.868*x2*x + 0.4298*x2 + 0.1191*x - 0.00232;
    c = mul(float3x3(1.1271005818,-0.1106066431,-0.0164939387,
        -0.1413297635,1.1578237022,-0.0164939387, -0.1413297635,-0.1106066431,1.2519364066),c);
    return mul(float3x3(1.6605,-0.5876,-0.0728, -0.1246,1.1329,-0.0083, -0.0182,-0.1006,1.1187),pow(max(c,0),2.2));
}
float3 neutral(float3 c) {
    float x = min(c.r,min(c.g,c.b));
    c -= x < 0.08 ? x-6.25*x*x : 0.04;
    float peak = max(c.r,max(c.g,c.b));
    if (peak < 0.76) return c;
    float compressed = 1-0.0576/(peak-0.52);
    return lerp(c*(compressed/peak),compressed.xxx,1-rcp(1+0.15*(peak-compressed)));
}

float4 fs_main(float2 uv : TEXCOORD0) : SV_Target0 {
    float3 hdr = scene.Sample(scene_samp, uv).rgb + bloom.Sample(bloom_samp, uv).rgb * bloom_intensity;
    float3 x = max(hdr * exposure, 0.0);
    // Preserve the original off/filmic values in the packed uniform.
    if (film_enabled > 2.5) x = neutral(x);
    else if (film_enabled > 1.5) x = agx(x);
    else if (film_enabled > 0.5)
        x = (x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14);
    x = saturate(x);
    return float4(encode_srgb > 0.5 ? display_rgb(x, 1.0) : x, 1.0);
}
