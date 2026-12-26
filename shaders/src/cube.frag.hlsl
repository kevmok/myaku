#include "display.hlsli"

struct Varyings { float4 pos : SV_Position; float3 normal : TEXCOORD0; float4 color : TEXCOORD1; };
cbuffer Lighting : register(b0, space3) { float4 light_dir_pad; float4 ambient_srgb; };

float4 fs_main(Varyings v) : SV_Target0 {
    float3 n = normalize(v.normal);
    float sun = max(0.0, dot(n, normalize(light_dir_pad.xyz)));
    float3 hemi = lerp(float3(0.14, 0.10, 0.13), ambient_srgb.rgb, n.y * 0.5 + 0.5);
    float3 rgb = v.color.rgb * (hemi + 0.78 * sun);
    return float4(display_rgb(rgb, ambient_srgb.w), v.color.a);
}
