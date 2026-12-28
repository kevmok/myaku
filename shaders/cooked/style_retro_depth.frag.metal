#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct PbrMaterialUniform
{
    float4 base_color_factor;
    float4 emissive_factor_strength;
    float4 uv_transform;
    float4 uv_rot;
    float metallic_factor;
    float roughness_factor;
    float normal_scale;
    float occlusion_strength;
    float alpha_cutoff;
    uint alpha_mode;
    uint shading_mode;
    float pad;
    float4 ext_pbr;
};

struct fs_main_in
{
    float2 uv [[user(locn0), center_no_perspective]];
};

fragment void fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _27 [[buffer(0)]], texture2d<float> albedo_tex [[texture(0)]], sampler albedo_samp [[sampler(0)]])
{
    float2 _157 = in.uv * _27.uv_transform.zw;
    float2 _150 = _157;
    uint2 _176 = uint2(albedo_tex.get_width(), albedo_tex.get_height());
    float2 _193 = float2(float(_176.x), float(_176.y));
    if ((_27.alpha_mode == 1u) && ((albedo_tex.sample(albedo_samp, ((floor(((_27.uv_transform.xy + (_157 * _27.uv_rot.x)) + (float2(_150.y, -_150.x) * _27.uv_rot.y)) * _193) + float2(0.5)) / _193), level(0.0)) * _27.base_color_factor).w < _27.alpha_cutoff))
    {
        discard_fragment();
    }
}
