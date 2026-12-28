#pragma clang diagnostic ignored "-Wmissing-prototypes"
#pragma clang diagnostic ignored "-Wmissing-braces"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

template<typename T, uint Num>
struct spvUnsafeArray
{
    T elements[Num ? Num : 1];

    thread T& operator [] (size_t pos) thread
    {
        return elements[pos];
    }
    constexpr const thread T& operator [] (size_t pos) const thread
    {
        return elements[pos];
    }

    device T& operator [] (size_t pos) device
    {
        return elements[pos];
    }
    constexpr const device T& operator [] (size_t pos) const device
    {
        return elements[pos];
    }

    constexpr const constant T& operator [] (size_t pos) const constant
    {
        return elements[pos];
    }

    threadgroup T& operator [] (size_t pos) threadgroup
    {
        return elements[pos];
    }
    constexpr const threadgroup T& operator [] (size_t pos) const threadgroup
    {
        return elements[pos];
    }
};

struct PbrSceneUniform
{
    float4 camera_pos;
    float4 sun_dir_and_intensity;
    float4 sun_color;
    float4 hemi_sky;
    float4 hemi_ground;
    float4 fog_color_density;
    float4 shadow_texel_bias;
    float2 inv_screen;
    float ao_strength;
    float max_lod;
    uint flags;
    uint lamp_count;
    uint shadow_lamp;
    float ibl_strength;
    float4x4 spot_light_vp;
    float4 sh[9];
    float4 lamp_pos_radius[6];
    float4 lamp_color_intensity[6];
    float4 lamp_dir_outer[6];
    float4 lamp_inner_spot[6];
    float4 weather;
};

struct CascadeUniform
{
    float4x4 cascade_vp[4];
    float4 splits;
    float4 world_texel;
    float4 forward_falloff;
    float4 right_base;
    float4 up_pcss;
    float4 features;
};

struct TerrainFragUniform
{
    float4 uv_scales;
    float4 tints[4];
    float4 cliff_params;
    float4 wet_params;
    float4 detail;
    float4 style_art;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 v_world_pos [[user(locn0)]];
    float3 v_world_normal [[user(locn1)]];
    float2 v_uv [[user(locn2)]];
    float4 v_splat [[user(locn3)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TerrainFragUniform& _2338 [[buffer(0)]], constant PbrSceneUniform& _287 [[buffer(1)]], constant CascadeUniform& _302 [[buffer(2)]], texture2d_array<float> albedo_array [[texture(0)]], texture2d_array<float> normal_array [[texture(1)]], texture2d_array<float> orm_array [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texturecube<float> env_tex [[texture(5)]], texture2d<float> ao_tex [[texture(6)]], texture2d<float> contact_tex [[texture(7)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler env_samp [[sampler(5)]], sampler ao_samp [[sampler(6)]], sampler contact_samp [[sampler(7)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _3604 = dfdx(in.v_world_pos);
    float3 _3510 = _3604;
    float3 _3607 = dfdy(in.v_world_pos);
    float3 _3511 = _3607;
    float3 _3610 = fast::normalize(in.v_world_normal);
    float3 _3512 = _3610;
    float2 _3613 = dfdx(in.v_uv);
    float2 _3616 = dfdy(in.v_uv);
    if (!any(in.v_splat > float4(0.0)))
    {
        discard_fragment();
    }
    int _3627 = int(_2338.cliff_params.x + 0.5);
    float _3640 = (_3627 < 4) ? smoothstep(_2338.cliff_params.y, _2338.cliff_params.z, 1.0 - fast::clamp(_3512.y, 0.0, 1.0)) : 0.0;
    float3 _9808 = float3(0.0);
    float4 _3646 = fast::max(in.v_splat, float4(0.0));
    float4 _3654 = _3646 * ((1.0 - _3640) / fast::max(dot(_3646, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float4 _3519 = _3654;
    float3 _9905;
    float3 _9906;
    _9906 = float3(0.0);
    _9905 = float3(0.0);
    float3 _3930;
    float3 _10207;
    float3 _10209;
    for (int _9904 = 0; _9904 < 4; _9906 = _10209, _9905 = _10207, _9904++)
    {
        float2 _3667 = in.v_uv * _2338.uv_scales[_9904];
        float2 _3670 = _3613 * _2338.uv_scales[_9904];
        float2 _3673 = _3616 * _2338.uv_scales[_9904];
        float3 _10208;
        do
        {
            if (_3519[_9904] < 0.00200000009499490261077880859375)
            {
                _10209 = _9906;
                _10208 = _9808;
                _10207 = _9905;
                break;
            }
            float3 _10196;
            float3 _10200;
            if (_2338.detail.z > 0.5)
            {
                float2 _4097 = (_3667 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4099 = floor(_4097);
                float2 _4072 = fract(_4097);
                float3 _10188;
                float2 _10189;
                float2 _10190;
                float2 _10191;
                if ((_4072.x + _4072.y) < 1.0)
                {
                    _10191 = _4099 + float2(0.0, 1.0);
                    _10190 = _4099 + float2(1.0, 0.0);
                    _10189 = _4099;
                    _10188 = float3((1.0 - _4072.x) - _4072.y, _4072.x, _4072.y);
                }
                else
                {
                    _10191 = _4099 + float2(1.0, 0.0);
                    _10190 = _4099 + float2(0.0, 1.0);
                    _10189 = _4099 + float2(1.0);
                    _10188 = float3((_4072.x + _4072.y) - 1.0, 1.0 - _4072.x, 1.0 - _4072.y);
                }
                float3 _4150 = powr(fast::max(_10188, float3(9.9999997473787516355514526367188e-05)), float3(_2338.detail.z));
                float3 _4077 = _4150;
                _4077 = _4150 / float3(fast::max((_4077.x + _4077.y) + _4077.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4166 = spvUnsafeArray<float2, 3>({ _10189, _10190, _10191 });
                spvUnsafeArray<float2, 3> _4078 = _4166;
                spvUnsafeArray<float, 3> _4173 = spvUnsafeArray<float, 3>({ _4077.x, _4077.y, _4077.z });
                spvUnsafeArray<float, 3> _4079 = _4173;
                float _4175 = fast::clamp(_2338.detail.w, 0.0, 1.0);
                float3 _10193;
                float3 _10194;
                float3 _10195;
                _10195 = float3(0.0);
                _10194 = float3(0.0);
                _10193 = float3(0.0);
                float3 _4232;
                float3 _4246;
                float3 _4289;
                for (int _10192 = 0; _10192 < 3; _10195 = _4289, _10194 = _4246, _10193 = _4232, _10192++)
                {
                    float2 _4305 = fract(sin(float2(dot(_4078[_10192], float2(127.09999847412109375, 311.70001220703125)), dot(_4078[_10192], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4082 = _4305;
                    float _4189 = (_4082.x * 6.283185482025146484375) * _4175;
                    float _4191 = cos(_4189);
                    float _4193 = sin(_4189);
                    float2x2 _4201 = float2x2(float2(_4191, -_4193), float2(_4193, _4191));
                    float2 _4209 = _3670 * _4201;
                    float2 _4212 = _3673 * _4201;
                    float3 _4218 = float3((_3667 * _4201) + _4305, float(_9904));
                    _4232 = _10193 + (albedo_array.sample(albedo_samp, _4218.xy, uint(rint(_4218.z)), gradient2d(_4209, _4212)).xyz * _4079[_10192]);
                    _4246 = _10194 + (orm_array.sample(orm_samp, _4218.xy, uint(rint(_4218.z)), gradient2d(_4209, _4212)).xyz * _4079[_10192]);
                    float3 _4092 = (normal_array.sample(normal_samp, _4218.xy, uint(rint(_4218.z)), gradient2d(_4209, _4212)).xyz * 2.0) - float3(1.0);
                    _4289 = _10195 + (float3((_4191 * _4092.x) + (_4193 * _4092.y), ((-_4193) * _4092.x) + (_4191 * _4092.y), _4092.z) * _4079[_10192]);
                }
                _3930 = _10195;
                _10200 = _10194;
                _10196 = _10193;
            }
            else
            {
                float3 _3969 = float3(_3667, float(_9904));
                _3930 = (normal_array.sample(normal_samp, _3969.xy, uint(rint(_3969.z)), gradient2d(_3670, _3673)).xyz * 2.0) - float3(1.0);
                _10200 = orm_array.sample(orm_samp, _3969.xy, uint(rint(_3969.z)), gradient2d(_3670, _3673)).xyz;
                _10196 = albedo_array.sample(albedo_samp, _3969.xy, uint(rint(_3969.z)), gradient2d(_3670, _3673)).xyz;
            }
            float3 _4019 = _3930;
            float2 _4021 = _4019.xy * _2338.detail.x;
            _3930.x = _4021.x;
            _3930.y = _4021.y;
            float3 _4033 = _3930;
            float2 _4035 = _4033.xy + float2(_3610.x, dot(_3610, float3(0.0, 0.0, -1.0)));
            _3930.x = _4035.x;
            _3930.y = _4035.y;
            _3930.z *= abs(_3610.y);
            _10209 = _9906 + ((_2338.tints[_9904].xyz * _3519[_9904]) * _10196);
            _10208 = _9808 + (_10200 * _3519[_9904]);
            _10207 = _9905 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _3930.x) + (float3(0.0, 0.0, -1.0) * _3930.y)) + (float3(0.0, 1.0, 0.0) * _3930.z)) * _3519[_9904]);
            break;
        } while(false);
        _9808 = _10208;
    }
    float3 _9973;
    float3 _9974;
    if (_3640 > 0.0)
    {
        float3 _3690 = powr(abs(_3610), float3(4.0));
        float3 _3532 = _3690;
        _3532 = _3690 * (_3640 / ((_3532.x + _3532.y) + _3532.z));
        float _3708 = (_3512.x < 0.0) ? (-1.0) : 1.0;
        float _3712 = (_3512.z < 0.0) ? (-1.0) : 1.0;
        float2 _3723 = float2((-_3708) * in.v_world_pos.z, -in.v_world_pos.y) * _2338.cliff_params.w;
        float2 _3734 = float2((-_3708) * _3510.z, -_3510.y) * _2338.cliff_params.w;
        float2 _3745 = float2((-_3708) * _3511.z, -_3511.y) * _2338.cliff_params.w;
        float3 _3748 = float3(0.0, 0.0, -_3708);
        float3 _3750 = float3(_3708, 0.0, 0.0);
        float3 _9926;
        float3 _9927;
        float3 _9928;
        do
        {
            if (_3532.x < 0.00200000009499490261077880859375)
            {
                _9928 = _9906;
                _9927 = _9808;
                _9926 = _9905;
                break;
            }
            float3 _4309;
            float3 _9915;
            float3 _9919;
            if (_2338.detail.z > 0.5)
            {
                float2 _4476 = (_3723 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4478 = floor(_4476);
                float2 _4451 = fract(_4476);
                float3 _9907;
                float2 _9908;
                float2 _9909;
                float2 _9910;
                if ((_4451.x + _4451.y) < 1.0)
                {
                    _9910 = _4478 + float2(0.0, 1.0);
                    _9909 = _4478 + float2(1.0, 0.0);
                    _9908 = _4478;
                    _9907 = float3((1.0 - _4451.x) - _4451.y, _4451.x, _4451.y);
                }
                else
                {
                    _9910 = _4478 + float2(1.0, 0.0);
                    _9909 = _4478 + float2(0.0, 1.0);
                    _9908 = _4478 + float2(1.0);
                    _9907 = float3((_4451.x + _4451.y) - 1.0, 1.0 - _4451.x, 1.0 - _4451.y);
                }
                float3 _4529 = powr(fast::max(_9907, float3(9.9999997473787516355514526367188e-05)), float3(_2338.detail.z));
                float3 _4456 = _4529;
                _4456 = _4529 / float3(fast::max((_4456.x + _4456.y) + _4456.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4545 = spvUnsafeArray<float2, 3>({ _9908, _9909, _9910 });
                spvUnsafeArray<float2, 3> _4457 = _4545;
                spvUnsafeArray<float, 3> _4552 = spvUnsafeArray<float, 3>({ _4456.x, _4456.y, _4456.z });
                spvUnsafeArray<float, 3> _4458 = _4552;
                float _4554 = fast::clamp(_2338.detail.w, 0.0, 1.0);
                float3 _9912;
                float3 _9913;
                float3 _9914;
                _9914 = float3(0.0);
                _9913 = float3(0.0);
                _9912 = float3(0.0);
                float3 _4611;
                float3 _4625;
                float3 _4668;
                for (int _9911 = 0; _9911 < 3; _9914 = _4668, _9913 = _4625, _9912 = _4611, _9911++)
                {
                    float2 _4684 = fract(sin(float2(dot(_4457[_9911], float2(127.09999847412109375, 311.70001220703125)), dot(_4457[_9911], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4461 = _4684;
                    float _4568 = (_4461.x * 6.283185482025146484375) * _4554;
                    float _4570 = cos(_4568);
                    float _4572 = sin(_4568);
                    float2x2 _4580 = float2x2(float2(_4570, -_4572), float2(_4572, _4570));
                    float2 _4588 = _3734 * _4580;
                    float2 _4591 = _3745 * _4580;
                    float3 _4597 = float3((_3723 * _4580) + _4684, float(_3627));
                    _4611 = _9912 + (albedo_array.sample(albedo_samp, _4597.xy, uint(rint(_4597.z)), gradient2d(_4588, _4591)).xyz * _4458[_9911]);
                    _4625 = _9913 + (orm_array.sample(orm_samp, _4597.xy, uint(rint(_4597.z)), gradient2d(_4588, _4591)).xyz * _4458[_9911]);
                    float3 _4471 = (normal_array.sample(normal_samp, _4597.xy, uint(rint(_4597.z)), gradient2d(_4588, _4591)).xyz * 2.0) - float3(1.0);
                    _4668 = _9914 + (float3((_4570 * _4471.x) + (_4572 * _4471.y), ((-_4572) * _4471.x) + (_4570 * _4471.y), _4471.z) * _4458[_9911]);
                }
                _4309 = _9914;
                _9919 = _9913;
                _9915 = _9912;
            }
            else
            {
                float3 _4348 = float3(_3723, float(_3627));
                _4309 = (normal_array.sample(normal_samp, _4348.xy, uint(rint(_4348.z)), gradient2d(_3734, _3745)).xyz * 2.0) - float3(1.0);
                _9919 = orm_array.sample(orm_samp, _4348.xy, uint(rint(_4348.z)), gradient2d(_3734, _3745)).xyz;
                _9915 = albedo_array.sample(albedo_samp, _4348.xy, uint(rint(_4348.z)), gradient2d(_3734, _3745)).xyz;
            }
            float3 _4398 = _4309;
            float2 _4400 = _4398.xy * _2338.detail.x;
            _4309.x = _4400.x;
            _4309.y = _4400.y;
            float3 _4412 = _4309;
            float2 _4414 = _4412.xy + float2(dot(_3610, _3748), _3610.y);
            _4309.x = _4414.x;
            _4309.y = _4414.y;
            _4309.z *= abs(dot(_3610, _3750));
            _9928 = _9906 + ((_2338.tints[_3627].xyz * _3532.x) * _9915);
            _9927 = _9808 + (_9919 * _3532.x);
            _9926 = _9905 + (fast::normalize(((_3748 * _4309.x) + (float3(0.0, 1.0, 0.0) * _4309.y)) + (_3750 * _4309.z)) * _3532.x);
            break;
        } while(false);
        _9808 = _9927;
        float2 _3767 = float2(_3712 * in.v_world_pos.x, -in.v_world_pos.y) * _2338.cliff_params.w;
        float2 _3777 = float2(_3712 * _3510.x, -_3510.y) * _2338.cliff_params.w;
        float2 _3787 = float2(_3712 * _3511.x, -_3511.y) * _2338.cliff_params.w;
        float3 _3789 = float3(_3712, 0.0, 0.0);
        float3 _3791 = float3(0.0, 0.0, _3712);
        float3 _9948;
        float3 _9949;
        float3 _9950;
        do
        {
            if (_3532.z < 0.00200000009499490261077880859375)
            {
                _9950 = _9928;
                _9949 = _9927;
                _9948 = _9926;
                break;
            }
            float3 _4688;
            float3 _9937;
            float3 _9941;
            if (_2338.detail.z > 0.5)
            {
                float2 _4855 = (_3767 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4857 = floor(_4855);
                float2 _4830 = fract(_4855);
                float3 _9929;
                float2 _9930;
                float2 _9931;
                float2 _9932;
                if ((_4830.x + _4830.y) < 1.0)
                {
                    _9932 = _4857 + float2(0.0, 1.0);
                    _9931 = _4857 + float2(1.0, 0.0);
                    _9930 = _4857;
                    _9929 = float3((1.0 - _4830.x) - _4830.y, _4830.x, _4830.y);
                }
                else
                {
                    _9932 = _4857 + float2(1.0, 0.0);
                    _9931 = _4857 + float2(0.0, 1.0);
                    _9930 = _4857 + float2(1.0);
                    _9929 = float3((_4830.x + _4830.y) - 1.0, 1.0 - _4830.x, 1.0 - _4830.y);
                }
                float3 _4908 = powr(fast::max(_9929, float3(9.9999997473787516355514526367188e-05)), float3(_2338.detail.z));
                float3 _4835 = _4908;
                _4835 = _4908 / float3(fast::max((_4835.x + _4835.y) + _4835.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4924 = spvUnsafeArray<float2, 3>({ _9930, _9931, _9932 });
                spvUnsafeArray<float2, 3> _4836 = _4924;
                spvUnsafeArray<float, 3> _4931 = spvUnsafeArray<float, 3>({ _4835.x, _4835.y, _4835.z });
                spvUnsafeArray<float, 3> _4837 = _4931;
                float _4933 = fast::clamp(_2338.detail.w, 0.0, 1.0);
                float3 _9934;
                float3 _9935;
                float3 _9936;
                _9936 = float3(0.0);
                _9935 = float3(0.0);
                _9934 = float3(0.0);
                float3 _4990;
                float3 _5004;
                float3 _5047;
                for (int _9933 = 0; _9933 < 3; _9936 = _5047, _9935 = _5004, _9934 = _4990, _9933++)
                {
                    float2 _5063 = fract(sin(float2(dot(_4836[_9933], float2(127.09999847412109375, 311.70001220703125)), dot(_4836[_9933], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4840 = _5063;
                    float _4947 = (_4840.x * 6.283185482025146484375) * _4933;
                    float _4949 = cos(_4947);
                    float _4951 = sin(_4947);
                    float2x2 _4959 = float2x2(float2(_4949, -_4951), float2(_4951, _4949));
                    float2 _4967 = _3777 * _4959;
                    float2 _4970 = _3787 * _4959;
                    float3 _4976 = float3((_3767 * _4959) + _5063, float(_3627));
                    _4990 = _9934 + (albedo_array.sample(albedo_samp, _4976.xy, uint(rint(_4976.z)), gradient2d(_4967, _4970)).xyz * _4837[_9933]);
                    _5004 = _9935 + (orm_array.sample(orm_samp, _4976.xy, uint(rint(_4976.z)), gradient2d(_4967, _4970)).xyz * _4837[_9933]);
                    float3 _4850 = (normal_array.sample(normal_samp, _4976.xy, uint(rint(_4976.z)), gradient2d(_4967, _4970)).xyz * 2.0) - float3(1.0);
                    _5047 = _9936 + (float3((_4949 * _4850.x) + (_4951 * _4850.y), ((-_4951) * _4850.x) + (_4949 * _4850.y), _4850.z) * _4837[_9933]);
                }
                _4688 = _9936;
                _9941 = _9935;
                _9937 = _9934;
            }
            else
            {
                float3 _4727 = float3(_3767, float(_3627));
                _4688 = (normal_array.sample(normal_samp, _4727.xy, uint(rint(_4727.z)), gradient2d(_3777, _3787)).xyz * 2.0) - float3(1.0);
                _9941 = orm_array.sample(orm_samp, _4727.xy, uint(rint(_4727.z)), gradient2d(_3777, _3787)).xyz;
                _9937 = albedo_array.sample(albedo_samp, _4727.xy, uint(rint(_4727.z)), gradient2d(_3777, _3787)).xyz;
            }
            float3 _4777 = _4688;
            float2 _4779 = _4777.xy * _2338.detail.x;
            _4688.x = _4779.x;
            _4688.y = _4779.y;
            float3 _4791 = _4688;
            float2 _4793 = _4791.xy + float2(dot(_3610, _3789), _3610.y);
            _4688.x = _4793.x;
            _4688.y = _4793.y;
            _4688.z *= abs(dot(_3610, _3791));
            _9950 = _9928 + ((_2338.tints[_3627].xyz * _3532.z) * _9937);
            _9949 = _9927 + (_9941 * _3532.z);
            _9948 = _9926 + (fast::normalize(((_3789 * _4688.x) + (float3(0.0, 1.0, 0.0) * _4688.y)) + (_3791 * _4688.z)) * _3532.z);
            break;
        } while(false);
        _9808 = _9949;
        float2 _3803 = in.v_world_pos.xz * _2338.cliff_params.w;
        float2 _3807 = _3604.xz * _2338.cliff_params.w;
        float2 _3811 = _3607.xz * _2338.cliff_params.w;
        float3 _9970;
        float3 _9971;
        float3 _9972;
        do
        {
            if (_3532.y < 0.00200000009499490261077880859375)
            {
                _9972 = _9950;
                _9971 = _9949;
                _9970 = _9948;
                break;
            }
            float3 _5067;
            float3 _9959;
            float3 _9963;
            if (_2338.detail.z > 0.5)
            {
                float2 _5234 = (_3803 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5236 = floor(_5234);
                float2 _5209 = fract(_5234);
                float3 _9951;
                float2 _9952;
                float2 _9953;
                float2 _9954;
                if ((_5209.x + _5209.y) < 1.0)
                {
                    _9954 = _5236 + float2(0.0, 1.0);
                    _9953 = _5236 + float2(1.0, 0.0);
                    _9952 = _5236;
                    _9951 = float3((1.0 - _5209.x) - _5209.y, _5209.x, _5209.y);
                }
                else
                {
                    _9954 = _5236 + float2(1.0, 0.0);
                    _9953 = _5236 + float2(0.0, 1.0);
                    _9952 = _5236 + float2(1.0);
                    _9951 = float3((_5209.x + _5209.y) - 1.0, 1.0 - _5209.x, 1.0 - _5209.y);
                }
                float3 _5287 = powr(fast::max(_9951, float3(9.9999997473787516355514526367188e-05)), float3(_2338.detail.z));
                float3 _5214 = _5287;
                _5214 = _5287 / float3(fast::max((_5214.x + _5214.y) + _5214.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5303 = spvUnsafeArray<float2, 3>({ _9952, _9953, _9954 });
                spvUnsafeArray<float2, 3> _5215 = _5303;
                spvUnsafeArray<float, 3> _5310 = spvUnsafeArray<float, 3>({ _5214.x, _5214.y, _5214.z });
                spvUnsafeArray<float, 3> _5216 = _5310;
                float _5312 = fast::clamp(_2338.detail.w, 0.0, 1.0);
                float3 _9956;
                float3 _9957;
                float3 _9958;
                _9958 = float3(0.0);
                _9957 = float3(0.0);
                _9956 = float3(0.0);
                float3 _5369;
                float3 _5383;
                float3 _5426;
                for (int _9955 = 0; _9955 < 3; _9958 = _5426, _9957 = _5383, _9956 = _5369, _9955++)
                {
                    float2 _5442 = fract(sin(float2(dot(_5215[_9955], float2(127.09999847412109375, 311.70001220703125)), dot(_5215[_9955], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5219 = _5442;
                    float _5326 = (_5219.x * 6.283185482025146484375) * _5312;
                    float _5328 = cos(_5326);
                    float _5330 = sin(_5326);
                    float2x2 _5338 = float2x2(float2(_5328, -_5330), float2(_5330, _5328));
                    float2 _5346 = _3807 * _5338;
                    float2 _5349 = _3811 * _5338;
                    float3 _5355 = float3((_3803 * _5338) + _5442, float(_3627));
                    _5369 = _9956 + (albedo_array.sample(albedo_samp, _5355.xy, uint(rint(_5355.z)), gradient2d(_5346, _5349)).xyz * _5216[_9955]);
                    _5383 = _9957 + (orm_array.sample(orm_samp, _5355.xy, uint(rint(_5355.z)), gradient2d(_5346, _5349)).xyz * _5216[_9955]);
                    float3 _5229 = (normal_array.sample(normal_samp, _5355.xy, uint(rint(_5355.z)), gradient2d(_5346, _5349)).xyz * 2.0) - float3(1.0);
                    _5426 = _9958 + (float3((_5328 * _5229.x) + (_5330 * _5229.y), ((-_5330) * _5229.x) + (_5328 * _5229.y), _5229.z) * _5216[_9955]);
                }
                _5067 = _9958;
                _9963 = _9957;
                _9959 = _9956;
            }
            else
            {
                float3 _5106 = float3(_3803, float(_3627));
                _5067 = (normal_array.sample(normal_samp, _5106.xy, uint(rint(_5106.z)), gradient2d(_3807, _3811)).xyz * 2.0) - float3(1.0);
                _9963 = orm_array.sample(orm_samp, _5106.xy, uint(rint(_5106.z)), gradient2d(_3807, _3811)).xyz;
                _9959 = albedo_array.sample(albedo_samp, _5106.xy, uint(rint(_5106.z)), gradient2d(_3807, _3811)).xyz;
            }
            float3 _5156 = _5067;
            float2 _5158 = _5156.xy * _2338.detail.x;
            _5067.x = _5158.x;
            _5067.y = _5158.y;
            float3 _5170 = _5067;
            float2 _5172 = _5170.xy + float2(_3610.x, dot(_3610, float3(0.0, 0.0, -1.0)));
            _5067.x = _5172.x;
            _5067.y = _5172.y;
            _5067.z *= abs(_3610.y);
            _9972 = _9950 + ((_2338.tints[_3627].xyz * _3532.y) * _9959);
            _9971 = _9949 + (_9963 * _3532.y);
            _9970 = _9948 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _5067.x) + (float3(0.0, 0.0, -1.0) * _5067.y)) + (float3(0.0, 1.0, 0.0) * _5067.z)) * _3532.y);
            break;
        } while(false);
        _9808 = _9971;
        _9974 = _9972;
        _9973 = _9970;
    }
    else
    {
        _9974 = _9906;
        _9973 = _9905;
    }
    float3 _3822 = fast::normalize(_9973);
    float _3829 = fast::clamp(_9808.z, 0.0, 1.0);
    float _9975;
    float _9976;
    float3 _9977;
    if (_2338.wet_params.w > 0.5)
    {
        float _3842 = smoothstep(0.0, fast::max(_2338.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _2338.wet_params.x);
        float _3843 = 1.0 - _3842;
        _9977 = _9974 * mix(1.0, 0.680000007152557373046875, _3843);
        _9976 = _3842;
        _9975 = _9808.y * mix(1.0, _2338.wet_params.z, _3843);
    }
    else
    {
        _9977 = _9974;
        _9976 = 1.0;
        _9975 = _9808.y;
    }
    float _3858 = fast::clamp(_9975, 0.04500000178813934326171875, 1.0);
    float3 _10023;
    float3 _10024;
    float _10025;
    float _10026;
    if (any(_287.weather.xyz > float3(0.0)) && (_9976 > 0.0))
    {
        float4 _3881 = float4(_2338.tints[0].w, _2338.tints[1].w, _2338.tints[2].w, _2338.tints[3].w);
        float4 _3575 = _3881;
        float3 _3578 = _3610;
        float _5471 = fast::max(_287.weather.x, 0.85000002384185791015625 * _287.weather.y) * _9976;
        float3 _9996;
        float _10003;
        float3 _10013;
        if ((_5471 > 0.0) && (_3578.y > 0.0))
        {
            float _5494 = (((_5471 * smoothstep(0.0, 0.64999997615814208984375, _3578.y)) * fast::clamp(dot(_3654, _3881) + (_3640 * _3575[min(_3627, 3)]), 0.0, 1.0)) * (1.0 - _3829)) * fast::clamp((_3858 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _5503 = mix(_3858, 0.119999997317790985107421875, 0.7799999713897705078125 * _5494);
            float _10004;
            float3 _10014;
            if (((_3578.y > 0.85000002384185791015625) && (_5471 > 0.449999988079071044921875)) && (_3829 < 1.0))
            {
                float2 _5516 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _5662 = floor(_5516);
                float2 _5664 = fract(_5516);
                float2 _5650 = (_5664 * _5664) * (float2(3.0) - (_5664 * 2.0));
                float3 _5703 = fract(_5662.xyx * 0.103100001811981201171875);
                float3 _5697 = _5703 + float3(dot(_5703, _5703.yzx + float3(33.3300018310546875)));
                float3 _5728 = fract((_5662 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _5722 = _5728 + float3(dot(_5728, _5728.yzx + float3(33.3300018310546875)));
                float3 _5753 = fract((_5662 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _5747 = _5753 + float3(dot(_5753, _5753.yzx + float3(33.3300018310546875)));
                float3 _5778 = fract((_5662 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _5772 = _5778 + float3(dot(_5778, _5778.yzx + float3(33.3300018310546875)));
                float2 _5523 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _5811 = floor(_5523);
                float2 _5813 = fract(_5523);
                float2 _5799 = (_5813 * _5813) * (float2(3.0) - (_5813 * 2.0));
                float3 _5852 = fract(_5811.xyx * 0.103100001811981201171875);
                float3 _5846 = _5852 + float3(dot(_5852, _5852.yzx + float3(33.3300018310546875)));
                float3 _5877 = fract((_5811 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _5871 = _5877 + float3(dot(_5877, _5877.yzx + float3(33.3300018310546875)));
                float3 _5902 = fract((_5811 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _5896 = _5902 + float3(dot(_5902, _5902.yzx + float3(33.3300018310546875)));
                float3 _5927 = fract((_5811 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _5921 = _5927 + float3(dot(_5927, _5927.yzx + float3(33.3300018310546875)));
                float _5526 = (0.7200000286102294921875 * mix(mix(fract((_5697.x + _5697.y) * _5697.z), fract((_5722.x + _5722.y) * _5722.z), _5650.x), mix(fract((_5747.x + _5747.y) * _5747.z), fract((_5772.x + _5772.y) * _5772.z), _5650.x), _5650.y)) + (0.2800000011920928955078125 * mix(mix(fract((_5846.x + _5846.y) * _5846.z), fract((_5871.x + _5871.y) * _5871.z), _5799.x), mix(fract((_5896.x + _5896.y) * _5896.z), fract((_5921.x + _5921.y) * _5921.z), _5799.x), _5799.y));
                float _5541 = ((1.0 - _3829) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _3578.y)) * smoothstep(_5526, _5526 + 0.12999999523162841796875, (_5471 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _10005;
                float3 _10015;
                if (_5541 > 0.0)
                {
                    float2 _9983;
                    do
                    {
                        float _5973 = _287.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_3604), length(_3607))));
                        if (_5973 <= 0.0)
                        {
                            _9983 = float2(0.0);
                            break;
                        }
                        float2 _5982 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _5951 = fast::clamp(float4(_287.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _6120 = fract(floor(_5982).xyx * 0.103100001811981201171875);
                        float3 _6114 = _6120 + float3(dot(_6120, _6120.yzx + float3(33.3300018310546875)));
                        float _6138 = fract((_6114.x + _6114.y) * _6114.z);
                        float2 _6077 = (fract(_5982) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6138) - float2(0.5)) * 0.180000007152557373046875);
                        float _6079 = length(_6077);
                        float _6083 = fract((_287.sun_color.w * 1.5499999523162841796875) + _6138);
                        float _6087 = _6079 - (0.310000002384185791015625 * _6083);
                        float _6092 = fast::clamp(1.0 - (abs(_6087) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _6113 = _6077 * (((_5951.x * (((smoothstep(0.0, 0.07999999821186065673828125, _6083) * (1.0 - _6083)) * _6092) * _6092)) * sin(_6087 * 84.0)) / fast::max(_6079, 0.001000000047497451305389404296875));
                        float2 _9980;
                        if (_5951.y > 0.0)
                        {
                            float2 _6002 = (_5982 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _6209 = fract(floor(_6002).xyx * 0.103100001811981201171875);
                            float3 _6203 = _6209 + float3(dot(_6209, _6209.yzx + float3(33.3300018310546875)));
                            float _6227 = fract((_6203.x + _6203.y) * _6203.z);
                            float2 _6166 = (fract(_6002) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6227) - float2(0.5)) * 0.180000007152557373046875);
                            float _6168 = length(_6166);
                            float _6172 = fract(((_287.sun_color.w * 1.4414999485015869140625) + 0.25) + _6227);
                            float _6176 = _6168 - (0.310000002384185791015625 * _6172);
                            float _6181 = fast::clamp(1.0 - (abs(_6176) * 10.5263156890869140625), 0.0, 1.0);
                            _9980 = _6113 + (_6166 * (((_5951.y * (((smoothstep(0.0, 0.07999999821186065673828125, _6172) * (1.0 - _6172)) * _6181) * _6181)) * sin(_6176 * 84.0)) / fast::max(_6168, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9980 = _6113;
                        }
                        float2 _9981;
                        if (_5951.z > 0.0)
                        {
                            float2 _6018 = (_5982 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _6298 = fract(floor(_6018).xyx * 0.103100001811981201171875);
                            float3 _6292 = _6298 + float3(dot(_6298, _6298.yzx + float3(33.3300018310546875)));
                            float _6316 = fract((_6292.x + _6292.y) * _6292.z);
                            float2 _6255 = (fract(_6018) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6316) - float2(0.5)) * 0.180000007152557373046875);
                            float _6257 = length(_6255);
                            float _6261 = fract(((_287.sun_color.w * 1.65850007534027099609375) + 0.5) + _6316);
                            float _6265 = _6257 - (0.310000002384185791015625 * _6261);
                            float _6270 = fast::clamp(1.0 - (abs(_6265) * 10.5263156890869140625), 0.0, 1.0);
                            _9981 = _9980 + (_6255 * (((_5951.z * (((smoothstep(0.0, 0.07999999821186065673828125, _6261) * (1.0 - _6261)) * _6270) * _6270)) * sin(_6265 * 84.0)) / fast::max(_6257, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9981 = _9980;
                        }
                        float2 _9982;
                        if (_5951.w > 0.0)
                        {
                            float2 _6034 = (_5982 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _6387 = fract(floor(_6034).xyx * 0.103100001811981201171875);
                            float3 _6381 = _6387 + float3(dot(_6387, _6387.yzx + float3(33.3300018310546875)));
                            float _6405 = fract((_6381.x + _6381.y) * _6381.z);
                            float2 _6344 = (fract(_6034) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6405) - float2(0.5)) * 0.180000007152557373046875);
                            float _6346 = length(_6344);
                            float _6350 = fract(((_287.sun_color.w * 1.3329999446868896484375) + 0.75) + _6405);
                            float _6354 = _6346 - (0.310000002384185791015625 * _6350);
                            float _6359 = fast::clamp(1.0 - (abs(_6354) * 10.5263156890869140625), 0.0, 1.0);
                            _9982 = _9981 + (_6344 * (((_5951.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6350) * (1.0 - _6350)) * _6359) * _6359)) * sin(_6354 * 84.0)) / fast::max(_6346, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9982 = _9981;
                        }
                        _9983 = _9982 * (0.3400000035762786865234375 * _5973);
                        break;
                    } while(false);
                    float2 _5451 = _9983;
                    _10015 = fast::normalize(mix(_3822, fast::normalize(float3(_5451.x, 1.0, _5451.y)), float3(_5541)));
                    _10005 = mix(_5503, 0.064999997615814208984375 + (0.07500000298023223876953125 * _287.weather.y), _5541);
                }
                else
                {
                    _10015 = _3822;
                    _10005 = _5503;
                }
                _10014 = _10015;
                _10004 = _10005;
            }
            else
            {
                _10014 = _3822;
                _10004 = _5503;
            }
            _10013 = _10014;
            _10003 = _10004;
            _9996 = _9977 * (1.0 - (0.800000011920928955078125 * _5494));
        }
        else
        {
            _10013 = _3822;
            _10003 = _3858;
            _9996 = _9977;
        }
        float3 _10019;
        float _10020;
        float _10021;
        float3 _10022;
        if ((_287.weather.z > 0.0) && (_3578.y >= 0.0))
        {
            float2 _5590 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _5592 = _5590 * 1.60000002384185791015625;
            float2 _6420 = floor(_5592);
            float2 _6422 = fract(_5592);
            float2 _6408 = (_6422 * _6422) * (float2(3.0) - (_6422 * 2.0));
            float3 _6461 = fract(_6420.xyx * 0.103100001811981201171875);
            float3 _6455 = _6461 + float3(dot(_6461, _6461.yzx + float3(33.3300018310546875)));
            float3 _6486 = fract((_6420 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6480 = _6486 + float3(dot(_6486, _6486.yzx + float3(33.3300018310546875)));
            float3 _6511 = fract((_6420 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6505 = _6511 + float3(dot(_6511, _6511.yzx + float3(33.3300018310546875)));
            float3 _6536 = fract((_6420 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _6530 = _6536 + float3(dot(_6536, _6536.yzx + float3(33.3300018310546875)));
            float2 _5596 = _5590 * 7.5;
            float2 _6569 = floor(_5596);
            float2 _6571 = fract(_5596);
            float2 _6557 = (_6571 * _6571) * (float2(3.0) - (_6571 * 2.0));
            float3 _6610 = fract(_6569.xyx * 0.103100001811981201171875);
            float3 _6604 = _6610 + float3(dot(_6610, _6610.yzx + float3(33.3300018310546875)));
            float3 _6635 = fract((_6569 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6629 = _6635 + float3(dot(_6635, _6635.yzx + float3(33.3300018310546875)));
            float3 _6660 = fract((_6569 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6654 = _6660 + float3(dot(_6660, _6660.yzx + float3(33.3300018310546875)));
            float3 _6685 = fract((_6569 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _6679 = _6685 + float3(dot(_6685, _6685.yzx + float3(33.3300018310546875)));
            float _5604 = ((0.7200000286102294921875 * mix(mix(fract((_6455.x + _6455.y) * _6455.z), fract((_6480.x + _6480.y) * _6480.z), _6408.x), mix(fract((_6505.x + _6505.y) * _6505.z), fract((_6530.x + _6530.y) * _6530.z), _6408.x), _6408.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6604.x + _6604.y) * _6604.z), fract((_6629.x + _6629.y) * _6629.z), _6557.x), mix(fract((_6654.x + _6654.y) * _6654.z), fract((_6679.x + _6679.y) * _6679.z), _6557.x), _6557.y))) - 0.5;
            float _5606 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _287.weather.z) + (_5604 * 0.2700000107288360595703125);
            float _5621 = (smoothstep(_5606 - 0.10999999940395355224609375, _5606 + 0.10999999940395355224609375, dot(_3610, fast::normalize(float3(_287.hemi_sky.w, 1.0, _287.hemi_ground.w)))) * fast::clamp(_287.weather.z * 4.0, 0.0, 1.0)) * _9976;
            _10022 = fast::normalize(mix(_10013, _3610, float3(0.699999988079071044921875 * _5621)));
            _10021 = _3829 * (1.0 - _5621);
            _10020 = mix(_10003, 0.4600000083446502685546875, _5621);
            _10019 = mix(_9996, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_5621));
        }
        else
        {
            _10022 = _10013;
            _10021 = _3829;
            _10020 = _10003;
            _10019 = _9996;
        }
        _10026 = _10020;
        _10025 = _10021;
        _10024 = _10019;
        _10023 = _10022;
    }
    else
    {
        _10026 = _3858;
        _10025 = _3829;
        _10024 = _9977;
        _10023 = _3822;
    }
    float4 _6969;
    float _3915 = mix(1.0, fast::clamp(_9808.x, 0.0, 1.0), fast::clamp(_2338.detail.y, 0.0, 1.0));
    do
    {
        int _6769 = int(_2338.style_art.x);
        float3 _10027;
        do
        {
            if (_6769 == 9)
            {
                float3 _6985 = cross(_3604, _3607);
                float3 _7015 = _6985 * rsqrt(fast::max(dot(_6985, _6985), 1.000000016862383526387164645044e-16));
                _10027 = select(_7015, -_7015, bool3(dot(_7015, _3610) < 0.0));
                break;
            }
            float3 _7003 = mix(_3610, _10023, float3((_6769 == 8) ? 0.3400000035762786865234375 : 0.12999999523162841796875));
            _10027 = _7003 * rsqrt(fast::max(dot(_7003, _7003), 1.000000016862383526387164645044e-16));
            break;
        } while(false);
        float3 _6780 = _287.camera_pos.xyz - in.v_world_pos;
        float3 _6791 = select(_6780 * rsqrt(fast::max(dot(_6780, _6780), 1.000000016862383526387164645044e-16)), -_302.forward_falloff.xyz, bool3(_2338.style_art.w > 0.5));
        float _10090;
        if ((_287.flags & 4u) != 0u)
        {
            _10090 = _3915 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _287.inv_screen), level(0.0)).w, fast::clamp(_287.ao_strength, 0.0, 1.0));
        }
        else
        {
            _10090 = _3915;
        }
        float _7125 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _10079;
        do
        {
            float _7169 = dot(in.v_world_pos - _287.camera_pos.xyz, _302.forward_falloff.xyz);
            if (_7169 >= _302.splits.w)
            {
                _10079 = 1.0;
                break;
            }
            int _7190 = (_7169 > _302.splits.z) ? 3 : ((_7169 > _302.splits.y) ? 2 : int(_7169 > _302.splits.x));
            float4x4 _7141 = transpose(_302.cascade_vp[_7190]);
            float _10047;
            do
            {
                float _7287 = (_7190 < 0) ? _287.shadow_texel_bias.z : _287.shadow_texel_bias.x;
                float _10029;
                if (_7190 < 0)
                {
                    float _7299 = fast::max(_287.lamp_dir_outer[_287.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _10029 = (((fast::max(0.0, (_302.cascade_vp[_7190] * float4(in.v_world_pos, 1.0)).w) * _7287) * 2.0) * sqrt(fast::clamp(1.0 - (_7299 * _7299), 0.0, 1.0))) / _7299;
                }
                else
                {
                    _10029 = _302.world_texel[max(0, _7190)];
                }
                float4 _7346 = _302.cascade_vp[_7190] * float4(in.v_world_pos + (_3610 * ((_10029 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3610, _287.sun_dir_and_intensity.xyz) * dot(_3610, _287.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _7249 = _7346;
                if (_7249.w <= 0.0)
                {
                    _10047 = 1.0;
                    break;
                }
                float3 _7357 = _7346.xyz / float3(_7249.w);
                float3 _7250 = _7357;
                float2 _7362 = (_7357.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_7362 < float2(0.0)) || any(_7362 > float2(1.0))) || (_7250.z < 0.0)) || (_7250.z > 1.0))
                {
                    _10047 = 1.0;
                    break;
                }
                float4 _7386 = _302.cascade_vp[_7190] * float4(_3604, 0.0);
                float4 _7252 = _7386;
                float4 _7393 = _302.cascade_vp[_7190] * float4(_3607, 0.0);
                float4 _7253 = _7393;
                float3 _7254 = (_7386.xyz - (_7357 * _7252.w)) * float3(0.5, -0.5, 1.0);
                float3 _7255 = (_7393.xyz - (_7357 * _7253.w)) * float3(0.5, -0.5, 1.0);
                float _7420 = (_7254.x * _7255.y) - (_7254.y * _7255.x);
                float2 _7452 = select(fast::clamp(float2((_7254.z * _7255.y) - (_7254.y * _7255.z), (_7254.x * _7255.z) - (_7254.z * _7255.x)) / float2(_7420), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7420) < 9.9999999600419720025001879548654e-13));
                float _7469 = (_7250.z - ((_7190 < 0) ? _287.shadow_texel_bias.w : _287.shadow_texel_bias.y)) - dot(abs(_7452), float2(_7287) * 0.550000011920928955078125);
                float _10036;
                if ((_302.up_pcss.w > 0.0) && (_7190 <= 0))
                {
                    float _10031;
                    float _10032;
                    _10032 = 0.0;
                    _10031 = 0.0;
                    float _10214;
                    float _10215;
                    for (int _10030 = 0; _10030 < 16; _10032 = _10215, _10031 = _10214, _10030++)
                    {
                        float _7598 = (float(_10030) * 2.3999631404876708984375) + _7125;
                        float2 _7487 = (float2(cos(_7598), sin(_7598)) * sqrt((float(_10030) + 0.5) * 0.0625)) * (6.0 * _7287);
                        float2 _7490 = _7362 + _7487;
                        float _10042;
                        do
                        {
                            if (_7190 < 0)
                            {
                                _10042 = spot_depth.sample(spot_samp, _7490, level(0.0)).x;
                                break;
                            }
                            float3 _7633 = float3(_7490, float(_7190));
                            _10042 = sun_depth.sample(sun_samp, _7633.xy, uint(rint(_7633.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_10042 < (_7469 + dot(_7452, _7487)))
                        {
                            _10215 = _10032 + ((_7190 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_10042 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _287.lamp_pos_radius[min(5u, _287.shadow_lamp)].w)))))) : _10042);
                            _10214 = _10031 + 1.0;
                        }
                        else
                        {
                            _10215 = _10032;
                            _10214 = _10031;
                        }
                    }
                    float _10037;
                    if (_10031 > 0.0)
                    {
                        float _7532 = _10032 / _10031;
                        _10037 = fast::clamp(0.800000011920928955078125 + (((_7190 < 0) ? ((_7249.w - _7532) / fast::max(_7532, 0.1500000059604644775390625)) : ((_7250.z - _7532) / length(_7141[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _10037 = 1.7000000476837158203125;
                    }
                    _10036 = _10037;
                }
                else
                {
                    _10036 = 1.7000000476837158203125;
                }
                float _10034;
                _10034 = 0.0;
                float _7582;
                for (int _10033 = 0; _10033 < 16; _10034 = _7582, _10033++)
                {
                    float _7645 = (float(_10033) * 2.3999631404876708984375) + _7125;
                    float2 _7569 = (float2(cos(_7645), sin(_7645)) * sqrt((float(_10033) + 0.5) * 0.0625)) * (_7287 * _10036);
                    float2 _7577 = _7362 + _7569;
                    float _10039;
                    do
                    {
                        if (_7190 < 0)
                        {
                            _10039 = spot_depth.sample(spot_samp, _7577, level(0.0)).x;
                            break;
                        }
                        float3 _7680 = float3(_7577, float(_7190));
                        _10039 = sun_depth.sample(sun_samp, _7680.xy, uint(rint(_7680.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _7582 = _10034 + step(_7469 + dot(_7452, _7569), _10039);
                }
                _10047 = _10034 * 0.0625;
                break;
            } while(false);
            float _7213 = smoothstep(_302.splits[_7190] * 0.89999997615814208984375, _302.splits[_7190], _7169);
            float _10078;
            if (_7213 > 0.0)
            {
                float _10077;
                if (_7190 < 3)
                {
                    int _7221 = _7190 + 1;
                    int _7223 = _7190 + 1;
                    float4x4 _7151 = transpose(_302.cascade_vp[_7223]);
                    float _10066;
                    do
                    {
                        float _7730 = (_7221 < 0) ? _287.shadow_texel_bias.z : _287.shadow_texel_bias.x;
                        float _10048;
                        if (_7221 < 0)
                        {
                            float _7742 = fast::max(_287.lamp_dir_outer[_287.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _10048 = (((fast::max(0.0, (_302.cascade_vp[_7223] * float4(in.v_world_pos, 1.0)).w) * _7730) * 2.0) * sqrt(fast::clamp(1.0 - (_7742 * _7742), 0.0, 1.0))) / _7742;
                        }
                        else
                        {
                            _10048 = _302.world_texel[max(0, _7221)];
                        }
                        float4 _7789 = _302.cascade_vp[_7223] * float4(in.v_world_pos + (_3610 * ((_10048 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3610, _287.sun_dir_and_intensity.xyz) * dot(_3610, _287.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _7692 = _7789;
                        if (_7692.w <= 0.0)
                        {
                            _10066 = 1.0;
                            break;
                        }
                        float3 _7800 = _7789.xyz / float3(_7692.w);
                        float3 _7693 = _7800;
                        float2 _7805 = (_7800.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7805 < float2(0.0)) || any(_7805 > float2(1.0))) || (_7693.z < 0.0)) || (_7693.z > 1.0))
                        {
                            _10066 = 1.0;
                            break;
                        }
                        float4 _7829 = _302.cascade_vp[_7223] * float4(_3604, 0.0);
                        float4 _7695 = _7829;
                        float4 _7836 = _302.cascade_vp[_7223] * float4(_3607, 0.0);
                        float4 _7696 = _7836;
                        float3 _7697 = (_7829.xyz - (_7800 * _7695.w)) * float3(0.5, -0.5, 1.0);
                        float3 _7698 = (_7836.xyz - (_7800 * _7696.w)) * float3(0.5, -0.5, 1.0);
                        float _7863 = (_7697.x * _7698.y) - (_7697.y * _7698.x);
                        float2 _7895 = select(fast::clamp(float2((_7697.z * _7698.y) - (_7697.y * _7698.z), (_7697.x * _7698.z) - (_7697.z * _7698.x)) / float2(_7863), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7863) < 9.9999999600419720025001879548654e-13));
                        float _7912 = (_7693.z - ((_7221 < 0) ? _287.shadow_texel_bias.w : _287.shadow_texel_bias.y)) - dot(abs(_7895), float2(_7730) * 0.550000011920928955078125);
                        float _10055;
                        if ((_302.up_pcss.w > 0.0) && (_7221 <= 0))
                        {
                            float _10050;
                            float _10051;
                            _10051 = 0.0;
                            _10050 = 0.0;
                            float _10219;
                            float _10220;
                            for (int _10049 = 0; _10049 < 16; _10051 = _10220, _10050 = _10219, _10049++)
                            {
                                float _8041 = (float(_10049) * 2.3999631404876708984375) + _7125;
                                float2 _7930 = (float2(cos(_8041), sin(_8041)) * sqrt((float(_10049) + 0.5) * 0.0625)) * (6.0 * _7730);
                                float2 _7933 = _7805 + _7930;
                                float _10061;
                                do
                                {
                                    if (_7221 < 0)
                                    {
                                        _10061 = spot_depth.sample(spot_samp, _7933, level(0.0)).x;
                                        break;
                                    }
                                    float3 _8076 = float3(_7933, float(_7221));
                                    _10061 = sun_depth.sample(sun_samp, _8076.xy, uint(rint(_8076.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_10061 < (_7912 + dot(_7895, _7930)))
                                {
                                    _10220 = _10051 + ((_7221 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_10061 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _287.lamp_pos_radius[min(5u, _287.shadow_lamp)].w)))))) : _10061);
                                    _10219 = _10050 + 1.0;
                                }
                                else
                                {
                                    _10220 = _10051;
                                    _10219 = _10050;
                                }
                            }
                            float _10056;
                            if (_10050 > 0.0)
                            {
                                float _7975 = _10051 / _10050;
                                _10056 = fast::clamp(0.800000011920928955078125 + (((_7221 < 0) ? ((_7692.w - _7975) / fast::max(_7975, 0.1500000059604644775390625)) : ((_7693.z - _7975) / length(_7151[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _10056 = 1.7000000476837158203125;
                            }
                            _10055 = _10056;
                        }
                        else
                        {
                            _10055 = 1.7000000476837158203125;
                        }
                        float _10053;
                        _10053 = 0.0;
                        float _8025;
                        for (int _10052 = 0; _10052 < 16; _10053 = _8025, _10052++)
                        {
                            float _8088 = (float(_10052) * 2.3999631404876708984375) + _7125;
                            float2 _8012 = (float2(cos(_8088), sin(_8088)) * sqrt((float(_10052) + 0.5) * 0.0625)) * (_7730 * _10055);
                            float2 _8020 = _7805 + _8012;
                            float _10058;
                            do
                            {
                                if (_7221 < 0)
                                {
                                    _10058 = spot_depth.sample(spot_samp, _8020, level(0.0)).x;
                                    break;
                                }
                                float3 _8123 = float3(_8020, float(_7221));
                                _10058 = sun_depth.sample(sun_samp, _8123.xy, uint(rint(_8123.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _8025 = _10053 + step(_7912 + dot(_7895, _8012), _10058);
                        }
                        _10066 = _10053 * 0.0625;
                        break;
                    } while(false);
                    _10077 = _10066;
                }
                else
                {
                    _10077 = 1.0;
                }
                _10078 = mix(_10047, _10077, _7213);
            }
            else
            {
                _10078 = _10047;
            }
            _10079 = _10078;
            break;
        } while(false);
        float _6844 = ((_287.flags & 2u) != 0u) ? _10079 : 1.0;
        float _10117;
        if ((_287.flags & 32u) != 0u)
        {
            _10117 = _6844 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _287.inv_screen), level(0.0)).x;
        }
        else
        {
            _10117 = _6844;
        }
        float3 _10126;
        if ((_287.flags & 8u) != 0u)
        {
            float3 _10127;
            _10127 = float3(0.0);
            float3 _6903;
            for (uint _10080 = 0u; _10080 < min(6u, _287.lamp_count); _10127 = _6903, _10080++)
            {
                float3 _8151 = _287.lamp_pos_radius[_10080].xyz - in.v_world_pos;
                float _8155 = fast::max(dot(_8151, _8151), 9.9999999747524270787835121154785e-07);
                float3 _8159 = _8151 * rsqrt(_8155);
                float _8168 = _8155 / fast::max(_287.lamp_pos_radius[_10080].w * _287.lamp_pos_radius[_10080].w, 9.9999999747524270787835121154785e-07);
                float _8173 = fast::clamp(1.0 - (_8168 * _8168), 0.0, 1.0);
                float _8179 = (_8173 * _8173) / fast::max(_8155, 0.00999999977648258209228515625);
                float _10162;
                if (_287.lamp_inner_spot[_10080].y > 0.5)
                {
                    float _8205 = _8179 * smoothstep(_287.lamp_dir_outer[_10080].w, fast::max(_287.lamp_dir_outer[_10080].w + 9.9999997473787516355514526367188e-06, _287.lamp_inner_spot[_10080].x), dot(-_8159, _287.lamp_dir_outer[_10080].xyz));
                    float _10163;
                    if (_10080 == _287.shadow_lamp)
                    {
                        float _10152;
                        do
                        {
                            float _8282 = fast::max(_287.lamp_dir_outer[_287.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _8329 = _287.spot_light_vp * float4(in.v_world_pos + (_3610 * ((((((fast::max(0.0, (_287.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _287.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_8282 * _8282), 0.0, 1.0))) / _8282) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3610, _8159) * dot(_3610, _8159)), 0.0, 1.0)))), 1.0);
                            float4 _8232 = _8329;
                            if (_8232.w <= 0.0)
                            {
                                _10152 = 1.0;
                                break;
                            }
                            float3 _8340 = _8329.xyz / float3(_8232.w);
                            float3 _8233 = _8340;
                            float2 _8345 = (_8340.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_8345 < float2(0.0)) || any(_8345 > float2(1.0))) || (_8233.z < 0.0)) || (_8233.z > 1.0))
                            {
                                _10152 = 1.0;
                                break;
                            }
                            float4 _8369 = _287.spot_light_vp * float4(_3604, 0.0);
                            float4 _8235 = _8369;
                            float4 _8376 = _287.spot_light_vp * float4(_3607, 0.0);
                            float4 _8236 = _8376;
                            float3 _8237 = (_8369.xyz - (_8340 * _8235.w)) * float3(0.5, -0.5, 1.0);
                            float3 _8238 = (_8376.xyz - (_8340 * _8236.w)) * float3(0.5, -0.5, 1.0);
                            float _8403 = (_8237.x * _8238.y) - (_8237.y * _8238.x);
                            float2 _8435 = select(fast::clamp(float2((_8237.z * _8238.y) - (_8237.y * _8238.z), (_8237.x * _8238.z) - (_8237.z * _8238.x)) / float2(_8403), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8403) < 9.9999999600419720025001879548654e-13));
                            float _8452 = (_8233.z - _287.shadow_texel_bias.w) - dot(abs(_8435), float2(_287.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _10141;
                            if (_302.up_pcss.w > 0.0)
                            {
                                float _10136;
                                float _10137;
                                _10137 = 0.0;
                                _10136 = 0.0;
                                float _10246;
                                float _10247;
                                for (int _10135 = 0; _10135 < 16; _10137 = _10247, _10136 = _10246, _10135++)
                                {
                                    float _8606;
                                    float _8581 = (float(_10135) * 2.3999631404876708984375) + _7125;
                                    float2 _8470 = (float2(cos(_8581), sin(_8581)) * sqrt((float(_10135) + 0.5) * 0.0625)) * (6.0 * _287.shadow_texel_bias.z);
                                    do
                                    {
                                        _8606 = spot_depth.sample(spot_samp, (_8345 + _8470), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_8606 < (_8452 + dot(_8435, _8470)))
                                    {
                                        _10247 = _10137 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_8606 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _287.lamp_pos_radius[min(5u, _287.shadow_lamp)].w))))));
                                        _10246 = _10136 + 1.0;
                                    }
                                    else
                                    {
                                        _10247 = _10137;
                                        _10246 = _10136;
                                    }
                                }
                                float _10142;
                                if (_10136 > 0.0)
                                {
                                    float _8515 = _10137 / _10136;
                                    _10142 = fast::clamp(0.800000011920928955078125 + (((_8232.w - _8515) / fast::max(_8515, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _10142 = 1.7000000476837158203125;
                                }
                                _10141 = _10142;
                            }
                            else
                            {
                                _10141 = 1.7000000476837158203125;
                            }
                            float _10139;
                            _10139 = 0.0;
                            float _8565;
                            for (int _10138 = 0; _10138 < 16; _10139 = _8565, _10138++)
                            {
                                float _8653;
                                float _8628 = (float(_10138) * 2.3999631404876708984375) + _7125;
                                float2 _8552 = (float2(cos(_8628), sin(_8628)) * sqrt((float(_10138) + 0.5) * 0.0625)) * (_287.shadow_texel_bias.z * _10141);
                                do
                                {
                                    _8653 = spot_depth.sample(spot_samp, (_8345 + _8552), level(0.0)).x;
                                    break;
                                } while(false);
                                _8565 = _10139 + step(_8452 + dot(_8435, _8552), _8653);
                            }
                            _10152 = _10139 * 0.0625;
                            break;
                        } while(false);
                        _10163 = _8205 * _10152;
                    }
                    else
                    {
                        _10163 = _8205;
                    }
                    _10162 = _10163;
                }
                else
                {
                    _10162 = _8179;
                }
                _6903 = _10127 + (((_287.lamp_color_intensity[_10080].xyz * _287.lamp_color_intensity[_10080].w) * _10162) * fast::clamp(0.1500000059604644775390625 + dot(_10027, _8159), 0.0, 1.0));
            }
            _10126 = _10127;
        }
        else
        {
            _10126 = float3(0.0);
        }
        float3 _6912 = reflect(-_6791, _10027);
        float3 _6741 = _10027;
        float3 _8683 = mix(_287.hemi_ground.xyz, _287.hemi_sky.xyz, float3((_6741.y * 0.5) + 0.5));
        float3 _10081;
        do
        {
            if (_287.weather.w <= 0.0)
            {
                _10081 = _8683;
                break;
            }
            _10081 = mix(_8683, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8683, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_287.weather.w));
            break;
        } while(false);
        float3 _6743 = _6912;
        float3 _8723 = mix(_287.hemi_ground.xyz, _287.hemi_sky.xyz, float3((_6743.y * 0.5) + 0.5));
        float3 _10082;
        do
        {
            if (_287.weather.w <= 0.0)
            {
                _10082 = _8723;
                break;
            }
            _10082 = mix(_8723, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8723, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_287.weather.w));
            break;
        } while(false);
        float3 _10120;
        float3 _10122;
        if ((_287.flags & 16u) != 0u)
        {
            float3 _6744 = _10027;
            float3 _8839 = ((((_287.sh[0].xyz * 0.2820949852466583251953125) + ((((_287.sh[1].xyz * _6744.y) + (_287.sh[2].xyz * _6744.z)) + (_287.sh[3].xyz * _6744.x)) * 0.48860299587249755859375)) + (((((_287.sh[4].xyz * _6744.x) * _6744.y) + ((_287.sh[5].xyz * _6744.y) * _6744.z)) + ((_287.sh[7].xyz * _6744.x) * _6744.z)) * 1.09254801273345947265625)) + ((_287.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _6744.z) * _6744.z) - 1.0))) + ((_287.sh[8].xyz * 0.546274006366729736328125) * ((_6744.x * _6744.x) - (_6744.y * _6744.y)));
            float3 _8840 = fast::max(float3(0.0), _8839);
            float3 _10083;
            do
            {
                if (_287.weather.w <= 0.0)
                {
                    _10083 = _8840;
                    break;
                }
                _10083 = mix(_8840, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8840, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_287.weather.w));
                break;
            } while(false);
            _10122 = env_tex.sample(env_samp, _6912, level(_10026 * _287.max_lod)).xyz * _287.ibl_strength;
            _10120 = (_10083 * _287.ibl_strength) * float3(0.3183098733425140380859375);
        }
        else
        {
            _10122 = _10082;
            _10120 = _10081;
        }
        float4 _6746 = _2338.style_art;
        float3 _6748 = _10027;
        float4 _6758 = float4(1.0, 0.5, 1.0, 0.0);
        int _8932 = int(_6746.x);
        float _8938 = fast::max(0.0, _287.sun_dir_and_intensity.w);
        float3 _8949 = mix(float3(1.0), _287.sun_color.xyz, float3(0.670000016689300537109375)) * ((1.35000002384185791015625 * _8938) / (_8938 + 1.35000002384185791015625));
        float _8952 = dot(_10027, _287.sun_dir_and_intensity.xyz);
        float _8956 = fast::clamp(dot(_10027, _6791), 0.0, 1.0);
        float3 _8960 = _287.sun_dir_and_intensity.xyz + _6791;
        float _8963 = fast::clamp(dot(_10027, _8960 * rsqrt(fast::max(dot(_8960, _8960), 1.000000016862383526387164645044e-16))), 0.0, 1.0);
        float _8968 = fast::clamp(0.5 + (0.5 * _6748.y), 0.0, 1.0);
        float3 _8972 = fast::min(_10120, float3(1.2000000476837158203125)) * _10024;
        float3 _8974 = fast::max(float3(0.0), _10024);
        float3 _8876 = _8974;
        float3 _8979 = mix(float3(0.63999998569488525390625, 0.810000002384185791015625, 1.0), float3(1.0, 0.86000001430511474609375, 0.560000002384185791015625), float3(fast::clamp(_8952 + 0.119999997317790985107421875, 0.0, 1.0)));
        float3 _10129;
        if (_8932 == 1)
        {
            float _8989 = (_6758.y - 0.5) * 1.25;
            float _8997 = smoothstep(_8989 + 0.096999995410442352294921875, _8989 + 0.16299998760223388671875, _8952) * smoothstep(0.329999983310699462890625, 0.689999997615814208984375, _10117);
            float _9028 = mix(0.986999988555908203125, 0.89999997615814208984375, _10026);
            _10129 = mix(((((mix((_8974 * float3(0.4000000059604644775390625, 0.36000001430511474609375, 0.569999992847442626953125)) + float3(0.01400000043213367462158203125, 0.01400000043213367462158203125, 0.03599999845027923583984375), _8974 * (float3(0.2800000011920928955078125, 0.2599999904632568359375, 0.310000002384185791015625) + _8949), float3(_8997)) + (_8972 * 0.119999997317790985107421875)) * mix(0.4600000083446502685546875, 1.0, _10090)) + ((float3(1.0, 0.319999992847442626953125, 0.1599999964237213134765625) * _8974) * ((0.300000011920928955078125 * _8997) * (1.0 - _8997)))) + (((((_8949 * (smoothstep(_9028 - 0.006000000052154064178466796875, _9028 + 0.006000000052154064178466796875, _8963) * (1.0 - (_10026 * 0.87999999523162841796875)))) * _6758.x) * (0.23999999463558197021484375 + (0.64999997615814208984375 * _10025))) + (((_8979 * smoothstep(0.624000012874603271484375, 0.696000039577484130859375, 1.0 - _8956)) * (0.23999999463558197021484375 + (0.1599999964237213134765625 * _8968))) * _6758.z)) * _8997)) + ((fast::min(_10122, float3(1.39999997615814208984375)) * (_10025 * 0.3400000035762786865234375)) * (float3(0.180000007152557373046875) + _8974)), float3(0.010999999940395355224609375, 0.006000000052154064178466796875, 0.02199999988079071044921875), float3(_6758.w));
        }
        else
        {
            float3 _10130;
            if (_8932 == 2)
            {
                float _9089 = ((_8952 * 0.5) + 0.5) * (0.439999997615814208984375 + (0.560000002384185791015625 * _10117));
                float _9358 = smoothstep(0.70500004291534423828125, 0.75499999523162841796875, _9089);
                _10130 = ((((_8974 * (float3(0.37000000476837158203125, 0.319999992847442626953125, 0.449999988079071044921875) + (_8949 * ((float3(0.4099999964237213134765625, 0.4799999892711639404296875, 0.4099999964237213134765625) * smoothstep(0.394999980926513671875, 0.444999992847442626953125, _9089)) + (float3(0.61000001430511474609375, 0.540000021457672119140625, 0.4000000059604644775390625) * _9358))))) + (_8972 * 0.119999997317790985107421875)) * (0.519999980926513671875 + (0.4799999892711639404296875 * _10090))) + float3(0.01600000075995922088623046875, 0.00999999977648258209228515625, 0.02300000004470348358154296875)) + (_8979 * (((_9358 * step(0.9700000286102294921875, _8963)) * (0.20999999344348907470703125 + (0.2599999904632568359375 * _10025))) * (1.0 - _10026)));
            }
            else
            {
                float3 _10131;
                if (_8932 == 3)
                {
                    _10131 = (mix((_8974 * float3(0.4900000095367431640625, 0.4900000095367431640625, 0.769999980926513671875)) + float3(0.0500000007450580596923828125, 0.0529999993741512298583984375, 0.112999998033046722412109375), (_8974 * (float3(0.4000000059604644775390625) + (_8949 * 0.980000019073486328125))) + float3(0.075999997556209564208984375, 0.067639999091625213623046875, 0.05471999943256378173828125), float3(smoothstep(0.097999997437000274658203125, 0.1419999897480010986328125, _8952) * smoothstep(0.430000007152557373046875, 0.670000016689300537109375, _10117))) * (0.839999973773956298828125 + (0.1599999964237213134765625 * _10090))) + (_8972 * 0.0500000007450580596923828125);
                }
                else
                {
                    float3 _10132;
                    if (_8932 == 8)
                    {
                        float3 _8919 = _287.sun_dir_and_intensity.xyz;
                        float3 _9398 = cross(select(float3(1.0, 0.0, 0.0), float3(0.0, 1.0, 0.0), bool3(abs(_8919.y) < 0.980000019073486328125)), _287.sun_dir_and_intensity.xyz);
                        float3 _9438 = _9398 * rsqrt(fast::max(dot(_9398, _9398), 1.000000016862383526387164645044e-16));
                        float2 _9408 = float2(dot(in.v_world_pos, _9438), dot(in.v_world_pos, cross(_287.sun_dir_and_intensity.xyz, _9438)));
                        float2 _9410 = float2(0.086000002920627593994140625, 0.032999999821186065673828125) * _6746.y;
                        float2 _9414 = (_9408 * 1.08000004291534423828125) + _9410;
                        float2 _9448 = floor(_9414);
                        float2 _9450 = fract(_9414);
                        float2 _9440 = (_9450 * _9450) * (float2(3.0) - (_9450 * 2.0));
                        float3 _9486 = fract(_9448.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9480 = _9486 + float3(dot(_9486, _9486.yzx + float3(33.3300018310546875)));
                        float3 _9511 = fract((_9448 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9505 = _9511 + float3(dot(_9511, _9511.yzx + float3(33.3300018310546875)));
                        float3 _9536 = fract((_9448 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9530 = _9536 + float3(dot(_9536, _9536.yzx + float3(33.3300018310546875)));
                        float3 _9561 = fract((_9448 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9555 = _9561 + float3(dot(_9561, _9561.yzx + float3(33.3300018310546875)));
                        float2 _9420 = (_9408 * 3.2000000476837158203125) - (_9410 * 1.39999997615814208984375);
                        float2 _9589 = floor(_9420);
                        float2 _9591 = fract(_9420);
                        float2 _9581 = (_9591 * _9591) * (float2(3.0) - (_9591 * 2.0));
                        float3 _9627 = fract(_9589.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9621 = _9627 + float3(dot(_9627, _9627.yzx + float3(33.3300018310546875)));
                        float3 _9652 = fract((_9589 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9646 = _9652 + float3(dot(_9652, _9652.yzx + float3(33.3300018310546875)));
                        float3 _9677 = fract((_9589 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9671 = _9677 + float3(dot(_9677, _9677.yzx + float3(33.3300018310546875)));
                        float3 _9702 = fract((_9589 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9696 = _9702 + float3(dot(_9702, _9702.yzx + float3(33.3300018310546875)));
                        float _9427 = smoothstep(0.2599999904632568359375, 0.62000000476837158203125, (0.680000007152557373046875 * mix(mix(fract((_9480.x + _9480.y) * _9480.z), fract((_9505.x + _9505.y) * _9505.z), _9440.x), mix(fract((_9530.x + _9530.y) * _9530.z), fract((_9555.x + _9555.y) * _9555.z), _9440.x), _9440.y)) + (0.319999992847442626953125 * mix(mix(fract((_9621.x + _9621.y) * _9621.z), fract((_9646.x + _9646.y) * _9646.z), _9581.x), mix(fract((_9671.x + _9671.y) * _9671.z), fract((_9696.x + _9696.y) * _9696.z), _9581.x), _9581.y)));
                        float3 _8922 = (powr(_8974, float3(0.86000001430511474609375)) * 0.949999988079071044921875) + float3(0.02500000037252902984619140625, 0.01600000075995922088623046875, 0.02199999988079071044921875);
                        _8922.z += (0.20999999344348907470703125 * fast::max(0.0, _8876.y - fast::max(_8876.x, _8876.z)));
                        _10132 = ((((_8922 * (mix(float3(0.3400000035762786865234375, 0.2199999988079071044921875, 0.319999992847442626953125), float3(0.37999999523162841796875, 0.550000011920928955078125, 0.61000001430511474609375), float3(_8968)) + (((_8949 * (0.14000000059604644775390625 + (1.41999995708465576171875 * fast::clamp((_8952 + 0.23000000417232513427734375) * 0.813008129596710205078125, 0.0, 1.0)))) * ((_6746.z > 0.5) ? (0.7400000095367431640625 + (0.2599999904632568359375 * _9427)) : 1.0)) * _10117))) + (_8972 * 0.1599999964237213134765625)) * mix(float3(0.3499999940395355224609375, 0.2800000011920928955078125, 0.449999988079071044921875), float3(1.0), float3(_10090 * _10090))) + (_8949 * ((powr(_8963, 26.0) * (0.054999999701976776123046875 + (0.100000001490116119384765625 * _10025))) * _10117))) + ((((_8979 * 0.0900000035762786865234375) * powr(1.0 - _8956, 3.0)) * _8968) * _10090);
                    }
                    else
                    {
                        _10132 = (((_8974 * (mix(float3(0.046999998390674591064453125, 0.05099999904632568359375, 0.092000000178813934326171875), float3(0.093000002205371856689453125, 0.20999999344348907470703125, 0.2599999904632568359375), float3(_8968)) + ((_8949 * (fast::clamp(_8952, 0.0, 1.0) * _10117)) * float3(0.949999988079071044921875, 0.730000019073486328125, 0.61000001430511474609375)))) + (_8972 * 0.119999997317790985107421875)) * _10090) + (((fast::min(_10122, float3(1.0)) * _10025) * _8974) * 0.319999992847442626953125);
                    }
                    _10131 = _10132;
                }
                _10130 = _10131;
            }
            _10129 = _10130;
        }
        float3 _9289 = fast::max(float3(0.0), _10129 + (((float3(0.0599999986588954925537109375) + _8974) * _10126) * 0.319999992847442626953125));
        float3 _6761 = _6780;
        float3 _10133;
        if (((_287.flags & 1u) != 0u) && (_287.fog_color_density.w > 0.0))
        {
            float _9739 = fast::max(_302.forward_falloff.w, 0.0);
            float _9745 = fast::clamp((-_6761.y) * _9739, -40.0, 40.0);
            _10133 = mix((_287.fog_color_density.xyz + (((_287.sun_color.xyz * _287.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_6791, _287.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _9289, float3(exp(((-(_287.fog_color_density.w * exp(fast::clamp((_302.right_base.w - _287.camera_pos.y) * _9739, -40.0, 40.0)))) * length(_6780)) * ((abs(_9745) < 0.001000000047497451305389404296875) ? (1.0 - (_9745 * 0.5)) : ((1.0 - exp(-_9745)) / _9745)))));
        }
        else
        {
            _10133 = _9289;
        }
        _6969 = float4(_10133, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _6969;
    return out;
}
