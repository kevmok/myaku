#include "display.hlsli"
#include "display_matrix.hlsli"

struct Varyings {
    float4 pos : SV_Position;
    float3 world : TEXCOORD0;
    float3 normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 shadow : TEXCOORD3;
};
Texture2D<float> shadow_map : register(t0, space2);
SamplerState shadow_samp : register(s0, space2);
cbuffer Mesh3DFragUniform : register(b0, space3) {
    float4 base_color_opacity;
    float4 emissive_shading;
    float4 pbr_params;
    float4 sun_dir_intensity;
    float4 sun_color_shadow;
    float4 hemi_sky_pad;
    float4 hemi_ground_cam;
    float4 camera_pos_pad;
    float4 red;
    float4 green;
    float4 blue;
};

float visibility(float4 clip) {
    if (clip.w <= 0.0) return 1.0;
    float3 ndc = clip.xyz / clip.w;
    float2 uv = ndc.xy * float2(0.5, -0.5) + 0.5;
    if (any(uv < 0.0) || any(uv > 1.0) || ndc.z < 0.0 || ndc.z > 1.0) return 1.0;
    float lit = 0.0;
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            float2 tap = uv + float2(x, y) * hemi_sky_pad.w;
            float depth = shadow_map.SampleLevel(shadow_samp, tap, 0).r;
            lit += step(ndc.z - pbr_params.z, depth);
        }
    }
    return lerp(1.0, lit / 9.0, saturate(sun_color_shadow.w));
}

float4 fs_main(Varyings v, bool front : SV_IsFrontFace) : SV_Target0 {
    float3 base = base_color_opacity.rgb;
    float3 rgb = base;
    if (emissive_shading.w > 0.5) {
        float3 N = normalize(front ? v.normal : -v.normal);
        float3 V = normalize(camera_pos_pad.xyz - v.world);
        float3 L = sun_dir_intensity.xyz;
        float nl = saturate(dot(N, L));
        float nv = saturate(dot(N, V));
        float3 ambient = lerp(hemi_ground_cam.rgb, hemi_sky_pad.rgb, N.y * 0.5 + 0.5);
        float3 sun = sun_color_shadow.rgb * sun_dir_intensity.w * visibility(v.shadow);
        if (emissive_shading.w > 1.5) {
            float band = 0.45 * step(0.15, nl) + 0.55 * step(0.65, nl);
            rgb = base * (ambient + sun * band) + 0.28 * step(nv, 0.19);
        } else {
            float3 H = (L + V) * rsqrt(max(dot(L + V, L + V), 1e-6));
            float rough = clamp(pbr_params.y, 0.08, 1.0);
            float metal = saturate(pbr_params.x);
            float exponent = 2.0 / (rough * rough) - 2.0;
            float3 f0 = lerp(float3(0.04, 0.04, 0.04), base, metal);
            float3 F = f0 + (1.0 - f0) * pow(1.0 - saturate(dot(V, H)), 5.0);
            float spec = (exponent + 8.0) * (1.0 / 25.132741) * pow(max(dot(N, H), 1e-5), exponent);
            float3 diffuse = (1.0 - F) * base * (1.0 - metal);
            rgb = ambient * base + sun * nl * (diffuse + spec * F);
        }
    }
    float3 world = transform_display(saturate(rgb + emissive_shading.rgb), red, green, blue);
    return float4(display_rgb(world, pbr_params.w), base_color_opacity.a);
}
