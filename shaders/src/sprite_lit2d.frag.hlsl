#include "display.hlsli"

struct Varyings {
    float4 pos : SV_Position;
    float2 uv : TEXCOORD0;
    float4 color : TEXCOORD1;
    float4 basis : TEXCOORD2;
    float2 pos_px : TEXCOORD3;
};
Texture2D<float4> albedo_tex : register(t0, space2);
Texture2D<float4> normal_tex : register(t1, space2);
SamplerState albedo_samp : register(s0, space2);
SamplerState normal_samp : register(s1, space2);
cbuffer SpriteLit2DUniform : register(b0, space3) {
    float4 ambient_encode;
    float4 light_count;
    float4 light_pos_radius[4];
    float4 light_color_intensity[4];
};

float4 fs_main(Varyings v) : SV_Target0 {
    // The sRGB texture view decodes albedo. Normals are stored linearly with +Y up.
    float4 albedo = albedo_tex.Sample(albedo_samp, v.uv) * v.color;
    float3 t = normal_tex.Sample(normal_samp, v.uv).xyz * 2.0 - 1.0;
    // `basis` holds the screen directions of the normal map's +X and +Y axes, in pixels with Y down.
    float3 N = normalize(float3(t.x * v.basis.xy + t.y * v.basis.zw, max(t.z, 1e-3)));
    float3 light = ambient_encode.rgb;
    int count = int(light_count.x);
    for (int i = 0; i < 4; ++i) {
        if (i >= count) break;
        float3 to_light = float3(light_pos_radius[i].xy - v.pos_px, light_pos_radius[i].z);
        // Attenuate by distance across the sprite plane. Height only shapes the light angle.
        float reach = length(to_light.xy) / light_pos_radius[i].w;
        float falloff = saturate(1.0 - reach * reach);
        float3 L = to_light * rsqrt(max(dot(to_light, to_light), 1e-6));
        light += light_color_intensity[i].rgb
            * (light_color_intensity[i].w * falloff * falloff * saturate(dot(N, L)));
    }
    return float4(display_rgb(albedo.rgb * light, ambient_encode.w), albedo.a);
}
