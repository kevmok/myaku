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
    float porosity;
    float4 ext_pbr;
};

struct fs_main_in
{
    float2 uv [[user(locn0), center_no_perspective]];
};

fragment void fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _42 [[buffer(0)]], texture2d<float> albedo_tex [[texture(0)]], sampler albedo_samp [[sampler(0)]], float4 gl_FragCoord [[position]])
{
    float2 _297 = in.uv * _42.uv_transform.zw;
    float2 _290 = _297;
    uint2 _316 = uint2(albedo_tex.get_width(), albedo_tex.get_height());
    float2 _332 = float2(float(_316.x), float(_316.y));
    float4 _347 = albedo_tex.sample(albedo_samp, ((floor(((_42.uv_transform.xy + (_297 * _42.uv_rot.x)) + (float2(_290.y, -_290.x) * _42.uv_rot.y)) * _332) + float2(0.5)) / _332), level(0.0)) * _42.base_color_factor;
    float _274 = _347.w;
    float _280 = (_42.alpha_mode == 1u) ? _42.alpha_cutoff : 0.0;
    float2 _269 = _42.uv_rot.zw;
    uint _358 = uint(_269.y);
    if (_280 > 0.0)
    {
        bool _364 = _274 >= _280;
        bool _443;
        if ((_358 & 1u) != 0u)
        {
            float _370 = fwidth(_274);
            bool _444;
            if ((((_370 > 9.9999997473787516355514526367188e-06) && (_42.base_color_factor.w >= _280)) && (_274 > 0.0)) && (_274 < _42.base_color_factor.w))
            {
                _444 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_274 - _280) / _370) + 0.5, 0.0, 1.0);
            }
            else
            {
                _444 = _364;
            }
            _443 = _444;
        }
        else
        {
            _443 = _364;
        }
        if (!_443)
        {
            discard_fragment();
        }
    }
    if ((_269.x > 0.0) || ((_358 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _269.x) != ((_358 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
}
