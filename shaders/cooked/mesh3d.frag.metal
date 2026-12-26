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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant Mesh3DFragUniform& _142 [[buffer(0)]], texture2d<float> shadow_map [[texture(0)]], sampler shadow_samp [[sampler(0)]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float3 _785;
    if (_142.emissive_shading.w > 0.5)
    {
        float3 _483 = fast::normalize(select(-in.v_normal, in.v_normal, bool3(gl_FrontFacing)));
        float3 _446 = _483;
        float3 _490 = fast::normalize(_142.camera_pos_pad.xyz - in.v_world);
        float _497 = fast::clamp(dot(_483, _142.sun_dir_intensity.xyz), 0.0, 1.0);
        float3 _513 = mix(_142.hemi_ground_cam.xyz, _142.hemi_sky_pad.xyz, float3((_446.y * 0.5) + 0.5));
        float _784;
        do
        {
            if (in.v_shadow.w <= 0.0)
            {
                _784 = 1.0;
                break;
            }
            float3 _657 = in.v_shadow.xyz / float3(in.v_shadow.w);
            float3 _637 = _657;
            float2 _662 = (_657.xy * float2(0.5, -0.5)) + float2(0.5);
            if (((any(_662 < float2(0.0)) || any(_662 > float2(1.0))) || (_637.z < 0.0)) || (_637.z > 1.0))
            {
                _784 = 1.0;
                break;
            }
            float _780;
            _780 = 0.0;
            float _783;
            for (int _779 = -1; _779 <= 1; _780 = _783, _779++)
            {
                _783 = _780;
                float _714;
                for (int _781 = -1; _781 <= 1; _783 = _714, _781++)
                {
                    _714 = _783 + step(_637.z - _142.pbr_params.z, shadow_map.sample(shadow_samp, (_662 + (float2(float(_781), float(_779)) * _142.hemi_sky_pad.w)), level(0.0)).x);
                }
            }
            _784 = mix(1.0, _780 * 0.111111111938953399658203125, fast::clamp(_142.sun_color_shadow.w, 0.0, 1.0));
            break;
        } while(false);
        float3 _523 = (_142.sun_color_shadow.xyz * _142.sun_dir_intensity.w) * _784;
        float3 _786;
        if (_142.emissive_shading.w > 1.5)
        {
            _786 = (_142.base_color_opacity.xyz * (_513 + (_523 * ((0.449999988079071044921875 * step(0.1500000059604644775390625, _497)) + (0.550000011920928955078125 * step(0.64999997615814208984375, _497)))))) + float3(0.2800000011920928955078125 * step(fast::clamp(dot(_483, _490), 0.0, 1.0), 0.189999997615814208984375));
        }
        else
        {
            float3 _560 = (_142.sun_dir_intensity.xyz + _490) * rsqrt(fast::max(dot(_142.sun_dir_intensity.xyz + _490, _142.sun_dir_intensity.xyz + _490), 9.9999999747524270787835121154785e-07));
            float _563 = fast::clamp(_142.pbr_params.y, 0.07999999821186065673828125, 1.0);
            float _566 = fast::clamp(_142.pbr_params.x, 0.0, 1.0);
            float _570 = 2.0 / (_563 * _563);
            float3 _575 = mix(float3(0.039999999105930328369140625), _142.base_color_opacity.xyz, float3(_566));
            float3 _587 = _575 + ((float3(1.0) - _575) * powr(1.0 - fast::clamp(dot(_490, _560), 0.0, 1.0), 5.0));
            _786 = (_513 * _142.base_color_opacity.xyz) + ((_523 * _497) * ((((float3(1.0) - _587) * _142.base_color_opacity.xyz) * (1.0 - _566)) + (_587 * (((_570 + 6.0) * 0.03978873789310455322265625) * powr(fast::max(dot(_483, _560), 9.9999997473787516355514526367188e-06), _570 - 2.0)))));
        }
        _785 = _786;
    }
    else
    {
        _785 = _142.base_color_opacity.xyz;
    }
    float3 _625 = _785 + _142.emissive_shading.xyz;
    float3 _787;
    do
    {
        if (_142.pbr_params.w < 0.5)
        {
            _787 = _625;
            break;
        }
        float3 _746 = fast::clamp(_625, float3(0.0), float3(1.0));
        _787 = mix(_746 * 12.9200000762939453125, (powr(_746, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _746));
        break;
    } while(false);
    out._entryPointOutput = float4(_787, _142.base_color_opacity.w);
    return out;
}
