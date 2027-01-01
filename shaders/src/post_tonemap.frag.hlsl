#include "raster_input.hlsli"
#include "display.hlsli"
#include "display_matrix.hlsli"
#include "tonemap.hlsli"

Texture2D<float4> scene : register(t0, space2);
Texture2D<float4> bloom : register(t1, space2);
SamplerState scene_samp : register(s0, space2);
SamplerState bloom_samp : register(s1, space2);
cbuffer PostTonemapUniform : register(b0, space3) {
    float exposure;
    float bloom_intensity;
    float film_enabled;
    float encode_srgb;
    float4 red;
    float4 green;
    float4 blue;
};

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float3 hdr = scene.Sample(scene_samp, uv).rgb + bloom.Sample(bloom_samp, uv).rgb * bloom_intensity;
    float3 x = max(hdr * exposure, 0.0);
    // Preserve the original off/filmic values in the packed uniform.
    if (film_enabled > 2.5) x = neutral(x);
    else if (film_enabled > 1.5) x = agx(x);
    else if (film_enabled > 0.5)
        x = (x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14);
    x = transform_display(saturate(x), red, green, blue);
    return float4(encode_srgb > 0.5 ? display_rgb(x, 1.0) : x, 1.0);
}
