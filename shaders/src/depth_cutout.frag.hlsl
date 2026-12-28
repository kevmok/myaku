#include "coverage.hlsli"

Texture2D<float4> albedo_tex : register(t0, space2);
SamplerState albedo_samp : register(s0, space2);
#ifdef OBJECT_ID
cbuffer IdCutoutFragUniform : register(b0, space3) {
#else
cbuffer DepthCutoutFragUniform : register(b0, space3) {
#endif
    float4 uv_transform;
    float4 uv_rot;
    float alpha_cutoff;
#ifdef OBJECT_ID
    uint object_id;
#else
    uint reserved;
#endif
    float base_alpha;
    float pad;
};

#ifdef OBJECT_ID
uint fs_main(float4 sv_pos : SV_Position, float2 uv : TEXCOORD0) : SV_Target0 {
#else
void fs_main(float4 sv_pos : SV_Position, float2 uv : TEXCOORD0) {
#endif
    float alpha = base_alpha;
    if (alpha_cutoff > 0.0)
        alpha *= albedo_tex.Sample(albedo_samp, material_uv(uv, uv_transform, uv_rot.xy)).a;
    clip_coverage(sv_pos.xy, alpha, base_alpha, alpha_cutoff, uv_rot.zw);
#ifdef OBJECT_ID
    return object_id;
#endif
}
