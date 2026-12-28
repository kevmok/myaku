#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Mesh3DFragUniform
{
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

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 v_world [[user(locn0)]];
    float3 v_normal [[user(locn1)]];
    float4 v_shadow [[user(locn3)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant Mesh3DFragUniform& _167 [[buffer(0)]], texture2d<float> shadow_map [[texture(0)]], sampler shadow_samp [[sampler(0)]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float3 _863;
    if (_167.emissive_shading.w > 0.5)
    {
        float3 _532 = fast::normalize(select(-in.v_normal, in.v_normal, bool3(gl_FrontFacing)));
        float3 _490 = _532;
        float3 _539 = fast::normalize(_167.camera_pos_pad.xyz - in.v_world);
        float _546 = fast::clamp(dot(_532, _167.sun_dir_intensity.xyz), 0.0, 1.0);
        float3 _562 = mix(_167.hemi_ground_cam.xyz, _167.hemi_sky_pad.xyz, float3((_490.y * 0.5) + 0.5));
        float _862;
        do
        {
            if (in.v_shadow.w <= 0.0)
            {
                _862 = 1.0;
                break;
            }
            float3 _717 = in.v_shadow.xyz / float3(in.v_shadow.w);
            float3 _697 = _717;
            float2 _722 = (_717.xy * float2(0.5, -0.5)) + float2(0.5);
            if (((any(_722 < float2(0.0)) || any(_722 > float2(1.0))) || (_697.z < 0.0)) || (_697.z > 1.0))
            {
                _862 = 1.0;
                break;
            }
            float _858;
            _858 = 0.0;
            float _861;
            for (int _857 = -1; _857 <= 1; _858 = _861, _857++)
            {
                _861 = _858;
                float _774;
                for (int _859 = -1; _859 <= 1; _861 = _774, _859++)
                {
                    _774 = _861 + step(_697.z - _167.pbr_params.z, shadow_map.sample(shadow_samp, (_722 + (float2(float(_859), float(_857)) * _167.hemi_sky_pad.w)), level(0.0)).x);
                }
            }
            _862 = mix(1.0, _858 * 0.111111111938953399658203125, fast::clamp(_167.sun_color_shadow.w, 0.0, 1.0));
            break;
        } while(false);
        float3 _572 = (_167.sun_color_shadow.xyz * _167.sun_dir_intensity.w) * _862;
        float3 _864;
        if (_167.emissive_shading.w > 1.5)
        {
            _864 = (_167.base_color_opacity.xyz * (_562 + (_572 * ((0.449999988079071044921875 * step(0.1500000059604644775390625, _546)) + (0.550000011920928955078125 * step(0.64999997615814208984375, _546)))))) + float3(0.2800000011920928955078125 * step(fast::clamp(dot(_532, _539), 0.0, 1.0), 0.189999997615814208984375));
        }
        else
        {
            float3 _609 = (_167.sun_dir_intensity.xyz + _539) * rsqrt(fast::max(dot(_167.sun_dir_intensity.xyz + _539, _167.sun_dir_intensity.xyz + _539), 9.9999999747524270787835121154785e-07));
            float _612 = fast::clamp(_167.pbr_params.y, 0.07999999821186065673828125, 1.0);
            float _615 = fast::clamp(_167.pbr_params.x, 0.0, 1.0);
            float _619 = 2.0 / (_612 * _612);
            float3 _624 = mix(float3(0.039999999105930328369140625), _167.base_color_opacity.xyz, float3(_615));
            float3 _636 = _624 + ((float3(1.0) - _624) * powr(1.0 - fast::clamp(dot(_539, _609), 0.0, 1.0), 5.0));
            _864 = (_562 * _167.base_color_opacity.xyz) + ((_572 * _546) * ((((float3(1.0) - _636) * _167.base_color_opacity.xyz) * (1.0 - _615)) + (_636 * (((_619 + 6.0) * 0.03978873789310455322265625) * powr(fast::max(dot(_532, _609), 9.9999997473787516355514526367188e-06), _619 - 2.0)))));
        }
        _863 = _864;
    }
    else
    {
        _863 = _167.base_color_opacity.xyz;
    }
    float3 _677 = fast::clamp(_863 + _167.emissive_shading.xyz, float3(0.0), float3(1.0));
    float3 _808 = fast::clamp(float3(dot(_167.red.xyz, _677), dot(_167.green.xyz, _677), dot(_167.blue.xyz, _677)), float3(0.0), float3(1.0));
    float3 _865;
    do
    {
        if (_167.pbr_params.w < 0.5)
        {
            _865 = _808;
            break;
        }
        float3 _824 = fast::clamp(_808, float3(0.0), float3(1.0));
        _865 = mix(_824 * 12.9200000762939453125, (powr(_824, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _824));
        break;
    } while(false);
    out._entryPointOutput = float4(_865, _167.base_color_opacity.w);
    return out;
}
