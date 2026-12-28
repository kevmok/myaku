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
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 v_world_pos [[user(locn0)]];
    float3 v_world_normal [[user(locn1)]];
    float2 v_uv [[user(locn2), center_no_perspective]];
    float4 v_splat [[user(locn3)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TerrainFragUniform& _2263 [[buffer(0)]], constant PbrSceneUniform& _395 [[buffer(1)]], constant CascadeUniform& _410 [[buffer(2)]], texture2d_array<float> albedo_array [[texture(0)]], texture2d_array<float> normal_array [[texture(1)]], texture2d_array<float> orm_array [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texturecube<float> env_tex [[texture(5)]], texture2d<float> ao_tex [[texture(6)]], texture2d<float> dfg_tex [[texture(7)]], texture2d<float> contact_tex [[texture(8)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler env_samp [[sampler(5)]], sampler ao_samp [[sampler(6)]], sampler dfg_samp [[sampler(7)]], sampler contact_samp [[sampler(8)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _3563 = dfdx(in.v_world_pos);
    float3 _3395 = _3563;
    float3 _3566 = dfdy(in.v_world_pos);
    float3 _3396 = _3566;
    float3 _3569 = fast::normalize(in.v_world_normal);
    float3 _3397 = _3569;
    float2 _3572 = dfdx(in.v_uv);
    float2 _3575 = dfdy(in.v_uv);
    int _3579 = int(_2263.cliff_params.x + 0.5);
    float _3592 = (_3579 < 4) ? smoothstep(_2263.cliff_params.y, _2263.cliff_params.z, 1.0 - fast::clamp(_3397.y, 0.0, 1.0)) : 0.0;
    float3 _9756 = float3(0.0);
    float4 _3598 = fast::max(in.v_splat, float4(0.0));
    float4 _3606 = _3598 * ((1.0 - _3592) / fast::max(dot(_3598, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float4 _3404 = _3606;
    float3 _9848;
    float3 _9849;
    _9849 = float3(0.0);
    _9848 = float3(0.0);
    float3 _4303;
    float3 _10288;
    float3 _10290;
    for (int _9847 = 0; _9847 < 4; _9849 = _10290, _9848 = _10288, _9847++)
    {
        float2 _3619 = in.v_uv * _2263.uv_scales[_9847];
        float2 _3622 = _3572 * _2263.uv_scales[_9847];
        float2 _3625 = _3575 * _2263.uv_scales[_9847];
        float3 _10289;
        do
        {
            if (_3404[_9847] < 0.00200000009499490261077880859375)
            {
                _10290 = _9849;
                _10289 = _9756;
                _10288 = _9848;
                break;
            }
            float3 _10277;
            float3 _10281;
            if (_2263.detail.z > 0.5)
            {
                float2 _4470 = (_3619 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4472 = floor(_4470);
                float2 _4445 = fract(_4470);
                float3 _10269;
                float2 _10270;
                float2 _10271;
                float2 _10272;
                if ((_4445.x + _4445.y) < 1.0)
                {
                    _10272 = _4472 + float2(0.0, 1.0);
                    _10271 = _4472 + float2(1.0, 0.0);
                    _10270 = _4472;
                    _10269 = float3((1.0 - _4445.x) - _4445.y, _4445.x, _4445.y);
                }
                else
                {
                    _10272 = _4472 + float2(1.0, 0.0);
                    _10271 = _4472 + float2(0.0, 1.0);
                    _10270 = _4472 + float2(1.0);
                    _10269 = float3((_4445.x + _4445.y) - 1.0, 1.0 - _4445.x, 1.0 - _4445.y);
                }
                float3 _4523 = powr(fast::max(_10269, float3(9.9999997473787516355514526367188e-05)), float3(_2263.detail.z));
                float3 _4450 = _4523;
                _4450 = _4523 / float3(fast::max((_4450.x + _4450.y) + _4450.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4539 = spvUnsafeArray<float2, 3>({ _10270, _10271, _10272 });
                spvUnsafeArray<float2, 3> _4451 = _4539;
                spvUnsafeArray<float, 3> _4546 = spvUnsafeArray<float, 3>({ _4450.x, _4450.y, _4450.z });
                spvUnsafeArray<float, 3> _4452 = _4546;
                float _4548 = fast::clamp(_2263.detail.w, 0.0, 1.0);
                float3 _10274;
                float3 _10275;
                float3 _10276;
                _10276 = float3(0.0);
                _10275 = float3(0.0);
                _10274 = float3(0.0);
                float3 _4605;
                float3 _4619;
                float3 _4662;
                for (int _10273 = 0; _10273 < 3; _10276 = _4662, _10275 = _4619, _10274 = _4605, _10273++)
                {
                    float2 _4678 = fract(sin(float2(dot(_4451[_10273], float2(127.09999847412109375, 311.70001220703125)), dot(_4451[_10273], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4455 = _4678;
                    float _4562 = (_4455.x * 6.283185482025146484375) * _4548;
                    float _4564 = cos(_4562);
                    float _4566 = sin(_4562);
                    float2x2 _4574 = float2x2(float2(_4564, -_4566), float2(_4566, _4564));
                    float2 _4582 = _3622 * _4574;
                    float2 _4585 = _3625 * _4574;
                    float3 _4591 = float3((_3619 * _4574) + _4678, float(_9847));
                    _4605 = _10274 + (albedo_array.sample(albedo_samp, _4591.xy, uint(rint(_4591.z)), gradient2d(_4582, _4585)).xyz * _4452[_10273]);
                    _4619 = _10275 + (orm_array.sample(orm_samp, _4591.xy, uint(rint(_4591.z)), gradient2d(_4582, _4585)).xyz * _4452[_10273]);
                    float3 _4465 = (normal_array.sample(normal_samp, _4591.xy, uint(rint(_4591.z)), gradient2d(_4582, _4585)).xyz * 2.0) - float3(1.0);
                    _4662 = _10276 + (float3((_4564 * _4465.x) + (_4566 * _4465.y), ((-_4566) * _4465.x) + (_4564 * _4465.y), _4465.z) * _4452[_10273]);
                }
                _4303 = _10276;
                _10281 = _10275;
                _10277 = _10274;
            }
            else
            {
                float3 _4342 = float3(_3619, float(_9847));
                _4303 = (normal_array.sample(normal_samp, _4342.xy, uint(rint(_4342.z)), gradient2d(_3622, _3625)).xyz * 2.0) - float3(1.0);
                _10281 = orm_array.sample(orm_samp, _4342.xy, uint(rint(_4342.z)), gradient2d(_3622, _3625)).xyz;
                _10277 = albedo_array.sample(albedo_samp, _4342.xy, uint(rint(_4342.z)), gradient2d(_3622, _3625)).xyz;
            }
            float3 _4392 = _4303;
            float2 _4394 = _4392.xy * _2263.detail.x;
            _4303.x = _4394.x;
            _4303.y = _4394.y;
            float3 _4406 = _4303;
            float2 _4408 = _4406.xy + float2(_3569.x, dot(_3569, float3(0.0, 0.0, -1.0)));
            _4303.x = _4408.x;
            _4303.y = _4408.y;
            _4303.z *= abs(_3569.y);
            _10290 = _9849 + ((_2263.tints[_9847].xyz * _3404[_9847]) * _10277);
            _10289 = _9756 + (_10281 * _3404[_9847]);
            _10288 = _9848 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4303.x) + (float3(0.0, 0.0, -1.0) * _4303.y)) + (float3(0.0, 1.0, 0.0) * _4303.z)) * _3404[_9847]);
            break;
        } while(false);
        _9756 = _10289;
    }
    float3 _9916;
    float3 _9917;
    if (_3592 > 0.0)
    {
        float3 _3642 = powr(abs(_3569), float3(4.0));
        float3 _3417 = _3642;
        _3417 = _3642 * (_3592 / ((_3417.x + _3417.y) + _3417.z));
        float _3660 = (_3397.x < 0.0) ? (-1.0) : 1.0;
        float _3664 = (_3397.z < 0.0) ? (-1.0) : 1.0;
        float2 _3675 = float2((-_3660) * in.v_world_pos.z, -in.v_world_pos.y) * _2263.cliff_params.w;
        float2 _3686 = float2((-_3660) * _3395.z, -_3395.y) * _2263.cliff_params.w;
        float2 _3697 = float2((-_3660) * _3396.z, -_3396.y) * _2263.cliff_params.w;
        float3 _3700 = float3(0.0, 0.0, -_3660);
        float3 _3702 = float3(_3660, 0.0, 0.0);
        float3 _9869;
        float3 _9870;
        float3 _9871;
        do
        {
            if (_3417.x < 0.00200000009499490261077880859375)
            {
                _9871 = _9849;
                _9870 = _9756;
                _9869 = _9848;
                break;
            }
            float3 _4682;
            float3 _9858;
            float3 _9862;
            if (_2263.detail.z > 0.5)
            {
                float2 _4849 = (_3675 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4851 = floor(_4849);
                float2 _4824 = fract(_4849);
                float3 _9850;
                float2 _9851;
                float2 _9852;
                float2 _9853;
                if ((_4824.x + _4824.y) < 1.0)
                {
                    _9853 = _4851 + float2(0.0, 1.0);
                    _9852 = _4851 + float2(1.0, 0.0);
                    _9851 = _4851;
                    _9850 = float3((1.0 - _4824.x) - _4824.y, _4824.x, _4824.y);
                }
                else
                {
                    _9853 = _4851 + float2(1.0, 0.0);
                    _9852 = _4851 + float2(0.0, 1.0);
                    _9851 = _4851 + float2(1.0);
                    _9850 = float3((_4824.x + _4824.y) - 1.0, 1.0 - _4824.x, 1.0 - _4824.y);
                }
                float3 _4902 = powr(fast::max(_9850, float3(9.9999997473787516355514526367188e-05)), float3(_2263.detail.z));
                float3 _4829 = _4902;
                _4829 = _4902 / float3(fast::max((_4829.x + _4829.y) + _4829.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4918 = spvUnsafeArray<float2, 3>({ _9851, _9852, _9853 });
                spvUnsafeArray<float2, 3> _4830 = _4918;
                spvUnsafeArray<float, 3> _4925 = spvUnsafeArray<float, 3>({ _4829.x, _4829.y, _4829.z });
                spvUnsafeArray<float, 3> _4831 = _4925;
                float _4927 = fast::clamp(_2263.detail.w, 0.0, 1.0);
                float3 _9855;
                float3 _9856;
                float3 _9857;
                _9857 = float3(0.0);
                _9856 = float3(0.0);
                _9855 = float3(0.0);
                float3 _4984;
                float3 _4998;
                float3 _5041;
                for (int _9854 = 0; _9854 < 3; _9857 = _5041, _9856 = _4998, _9855 = _4984, _9854++)
                {
                    float2 _5057 = fract(sin(float2(dot(_4830[_9854], float2(127.09999847412109375, 311.70001220703125)), dot(_4830[_9854], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4834 = _5057;
                    float _4941 = (_4834.x * 6.283185482025146484375) * _4927;
                    float _4943 = cos(_4941);
                    float _4945 = sin(_4941);
                    float2x2 _4953 = float2x2(float2(_4943, -_4945), float2(_4945, _4943));
                    float2 _4961 = _3686 * _4953;
                    float2 _4964 = _3697 * _4953;
                    float3 _4970 = float3((_3675 * _4953) + _5057, float(_3579));
                    _4984 = _9855 + (albedo_array.sample(albedo_samp, _4970.xy, uint(rint(_4970.z)), gradient2d(_4961, _4964)).xyz * _4831[_9854]);
                    _4998 = _9856 + (orm_array.sample(orm_samp, _4970.xy, uint(rint(_4970.z)), gradient2d(_4961, _4964)).xyz * _4831[_9854]);
                    float3 _4844 = (normal_array.sample(normal_samp, _4970.xy, uint(rint(_4970.z)), gradient2d(_4961, _4964)).xyz * 2.0) - float3(1.0);
                    _5041 = _9857 + (float3((_4943 * _4844.x) + (_4945 * _4844.y), ((-_4945) * _4844.x) + (_4943 * _4844.y), _4844.z) * _4831[_9854]);
                }
                _4682 = _9857;
                _9862 = _9856;
                _9858 = _9855;
            }
            else
            {
                float3 _4721 = float3(_3675, float(_3579));
                _4682 = (normal_array.sample(normal_samp, _4721.xy, uint(rint(_4721.z)), gradient2d(_3686, _3697)).xyz * 2.0) - float3(1.0);
                _9862 = orm_array.sample(orm_samp, _4721.xy, uint(rint(_4721.z)), gradient2d(_3686, _3697)).xyz;
                _9858 = albedo_array.sample(albedo_samp, _4721.xy, uint(rint(_4721.z)), gradient2d(_3686, _3697)).xyz;
            }
            float3 _4771 = _4682;
            float2 _4773 = _4771.xy * _2263.detail.x;
            _4682.x = _4773.x;
            _4682.y = _4773.y;
            float3 _4785 = _4682;
            float2 _4787 = _4785.xy + float2(dot(_3569, _3700), _3569.y);
            _4682.x = _4787.x;
            _4682.y = _4787.y;
            _4682.z *= abs(dot(_3569, _3702));
            _9871 = _9849 + ((_2263.tints[_3579].xyz * _3417.x) * _9858);
            _9870 = _9756 + (_9862 * _3417.x);
            _9869 = _9848 + (fast::normalize(((_3700 * _4682.x) + (float3(0.0, 1.0, 0.0) * _4682.y)) + (_3702 * _4682.z)) * _3417.x);
            break;
        } while(false);
        _9756 = _9870;
        float2 _3719 = float2(_3664 * in.v_world_pos.x, -in.v_world_pos.y) * _2263.cliff_params.w;
        float2 _3729 = float2(_3664 * _3395.x, -_3395.y) * _2263.cliff_params.w;
        float2 _3739 = float2(_3664 * _3396.x, -_3396.y) * _2263.cliff_params.w;
        float3 _3741 = float3(_3664, 0.0, 0.0);
        float3 _3743 = float3(0.0, 0.0, _3664);
        float3 _9891;
        float3 _9892;
        float3 _9893;
        do
        {
            if (_3417.z < 0.00200000009499490261077880859375)
            {
                _9893 = _9871;
                _9892 = _9870;
                _9891 = _9869;
                break;
            }
            float3 _5061;
            float3 _9880;
            float3 _9884;
            if (_2263.detail.z > 0.5)
            {
                float2 _5228 = (_3719 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5230 = floor(_5228);
                float2 _5203 = fract(_5228);
                float3 _9872;
                float2 _9873;
                float2 _9874;
                float2 _9875;
                if ((_5203.x + _5203.y) < 1.0)
                {
                    _9875 = _5230 + float2(0.0, 1.0);
                    _9874 = _5230 + float2(1.0, 0.0);
                    _9873 = _5230;
                    _9872 = float3((1.0 - _5203.x) - _5203.y, _5203.x, _5203.y);
                }
                else
                {
                    _9875 = _5230 + float2(1.0, 0.0);
                    _9874 = _5230 + float2(0.0, 1.0);
                    _9873 = _5230 + float2(1.0);
                    _9872 = float3((_5203.x + _5203.y) - 1.0, 1.0 - _5203.x, 1.0 - _5203.y);
                }
                float3 _5281 = powr(fast::max(_9872, float3(9.9999997473787516355514526367188e-05)), float3(_2263.detail.z));
                float3 _5208 = _5281;
                _5208 = _5281 / float3(fast::max((_5208.x + _5208.y) + _5208.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5297 = spvUnsafeArray<float2, 3>({ _9873, _9874, _9875 });
                spvUnsafeArray<float2, 3> _5209 = _5297;
                spvUnsafeArray<float, 3> _5304 = spvUnsafeArray<float, 3>({ _5208.x, _5208.y, _5208.z });
                spvUnsafeArray<float, 3> _5210 = _5304;
                float _5306 = fast::clamp(_2263.detail.w, 0.0, 1.0);
                float3 _9877;
                float3 _9878;
                float3 _9879;
                _9879 = float3(0.0);
                _9878 = float3(0.0);
                _9877 = float3(0.0);
                float3 _5363;
                float3 _5377;
                float3 _5420;
                for (int _9876 = 0; _9876 < 3; _9879 = _5420, _9878 = _5377, _9877 = _5363, _9876++)
                {
                    float2 _5436 = fract(sin(float2(dot(_5209[_9876], float2(127.09999847412109375, 311.70001220703125)), dot(_5209[_9876], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5213 = _5436;
                    float _5320 = (_5213.x * 6.283185482025146484375) * _5306;
                    float _5322 = cos(_5320);
                    float _5324 = sin(_5320);
                    float2x2 _5332 = float2x2(float2(_5322, -_5324), float2(_5324, _5322));
                    float2 _5340 = _3729 * _5332;
                    float2 _5343 = _3739 * _5332;
                    float3 _5349 = float3((_3719 * _5332) + _5436, float(_3579));
                    _5363 = _9877 + (albedo_array.sample(albedo_samp, _5349.xy, uint(rint(_5349.z)), gradient2d(_5340, _5343)).xyz * _5210[_9876]);
                    _5377 = _9878 + (orm_array.sample(orm_samp, _5349.xy, uint(rint(_5349.z)), gradient2d(_5340, _5343)).xyz * _5210[_9876]);
                    float3 _5223 = (normal_array.sample(normal_samp, _5349.xy, uint(rint(_5349.z)), gradient2d(_5340, _5343)).xyz * 2.0) - float3(1.0);
                    _5420 = _9879 + (float3((_5322 * _5223.x) + (_5324 * _5223.y), ((-_5324) * _5223.x) + (_5322 * _5223.y), _5223.z) * _5210[_9876]);
                }
                _5061 = _9879;
                _9884 = _9878;
                _9880 = _9877;
            }
            else
            {
                float3 _5100 = float3(_3719, float(_3579));
                _5061 = (normal_array.sample(normal_samp, _5100.xy, uint(rint(_5100.z)), gradient2d(_3729, _3739)).xyz * 2.0) - float3(1.0);
                _9884 = orm_array.sample(orm_samp, _5100.xy, uint(rint(_5100.z)), gradient2d(_3729, _3739)).xyz;
                _9880 = albedo_array.sample(albedo_samp, _5100.xy, uint(rint(_5100.z)), gradient2d(_3729, _3739)).xyz;
            }
            float3 _5150 = _5061;
            float2 _5152 = _5150.xy * _2263.detail.x;
            _5061.x = _5152.x;
            _5061.y = _5152.y;
            float3 _5164 = _5061;
            float2 _5166 = _5164.xy + float2(dot(_3569, _3741), _3569.y);
            _5061.x = _5166.x;
            _5061.y = _5166.y;
            _5061.z *= abs(dot(_3569, _3743));
            _9893 = _9871 + ((_2263.tints[_3579].xyz * _3417.z) * _9880);
            _9892 = _9870 + (_9884 * _3417.z);
            _9891 = _9869 + (fast::normalize(((_3741 * _5061.x) + (float3(0.0, 1.0, 0.0) * _5061.y)) + (_3743 * _5061.z)) * _3417.z);
            break;
        } while(false);
        _9756 = _9892;
        float2 _3755 = in.v_world_pos.xz * _2263.cliff_params.w;
        float2 _3759 = _3563.xz * _2263.cliff_params.w;
        float2 _3763 = _3566.xz * _2263.cliff_params.w;
        float3 _9913;
        float3 _9914;
        float3 _9915;
        do
        {
            if (_3417.y < 0.00200000009499490261077880859375)
            {
                _9915 = _9893;
                _9914 = _9892;
                _9913 = _9891;
                break;
            }
            float3 _5440;
            float3 _9902;
            float3 _9906;
            if (_2263.detail.z > 0.5)
            {
                float2 _5607 = (_3755 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5609 = floor(_5607);
                float2 _5582 = fract(_5607);
                float3 _9894;
                float2 _9895;
                float2 _9896;
                float2 _9897;
                if ((_5582.x + _5582.y) < 1.0)
                {
                    _9897 = _5609 + float2(0.0, 1.0);
                    _9896 = _5609 + float2(1.0, 0.0);
                    _9895 = _5609;
                    _9894 = float3((1.0 - _5582.x) - _5582.y, _5582.x, _5582.y);
                }
                else
                {
                    _9897 = _5609 + float2(1.0, 0.0);
                    _9896 = _5609 + float2(0.0, 1.0);
                    _9895 = _5609 + float2(1.0);
                    _9894 = float3((_5582.x + _5582.y) - 1.0, 1.0 - _5582.x, 1.0 - _5582.y);
                }
                float3 _5660 = powr(fast::max(_9894, float3(9.9999997473787516355514526367188e-05)), float3(_2263.detail.z));
                float3 _5587 = _5660;
                _5587 = _5660 / float3(fast::max((_5587.x + _5587.y) + _5587.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5676 = spvUnsafeArray<float2, 3>({ _9895, _9896, _9897 });
                spvUnsafeArray<float2, 3> _5588 = _5676;
                spvUnsafeArray<float, 3> _5683 = spvUnsafeArray<float, 3>({ _5587.x, _5587.y, _5587.z });
                spvUnsafeArray<float, 3> _5589 = _5683;
                float _5685 = fast::clamp(_2263.detail.w, 0.0, 1.0);
                float3 _9899;
                float3 _9900;
                float3 _9901;
                _9901 = float3(0.0);
                _9900 = float3(0.0);
                _9899 = float3(0.0);
                float3 _5742;
                float3 _5756;
                float3 _5799;
                for (int _9898 = 0; _9898 < 3; _9901 = _5799, _9900 = _5756, _9899 = _5742, _9898++)
                {
                    float2 _5815 = fract(sin(float2(dot(_5588[_9898], float2(127.09999847412109375, 311.70001220703125)), dot(_5588[_9898], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5592 = _5815;
                    float _5699 = (_5592.x * 6.283185482025146484375) * _5685;
                    float _5701 = cos(_5699);
                    float _5703 = sin(_5699);
                    float2x2 _5711 = float2x2(float2(_5701, -_5703), float2(_5703, _5701));
                    float2 _5719 = _3759 * _5711;
                    float2 _5722 = _3763 * _5711;
                    float3 _5728 = float3((_3755 * _5711) + _5815, float(_3579));
                    _5742 = _9899 + (albedo_array.sample(albedo_samp, _5728.xy, uint(rint(_5728.z)), gradient2d(_5719, _5722)).xyz * _5589[_9898]);
                    _5756 = _9900 + (orm_array.sample(orm_samp, _5728.xy, uint(rint(_5728.z)), gradient2d(_5719, _5722)).xyz * _5589[_9898]);
                    float3 _5602 = (normal_array.sample(normal_samp, _5728.xy, uint(rint(_5728.z)), gradient2d(_5719, _5722)).xyz * 2.0) - float3(1.0);
                    _5799 = _9901 + (float3((_5701 * _5602.x) + (_5703 * _5602.y), ((-_5703) * _5602.x) + (_5701 * _5602.y), _5602.z) * _5589[_9898]);
                }
                _5440 = _9901;
                _9906 = _9900;
                _9902 = _9899;
            }
            else
            {
                float3 _5479 = float3(_3755, float(_3579));
                _5440 = (normal_array.sample(normal_samp, _5479.xy, uint(rint(_5479.z)), gradient2d(_3759, _3763)).xyz * 2.0) - float3(1.0);
                _9906 = orm_array.sample(orm_samp, _5479.xy, uint(rint(_5479.z)), gradient2d(_3759, _3763)).xyz;
                _9902 = albedo_array.sample(albedo_samp, _5479.xy, uint(rint(_5479.z)), gradient2d(_3759, _3763)).xyz;
            }
            float3 _5529 = _5440;
            float2 _5531 = _5529.xy * _2263.detail.x;
            _5440.x = _5531.x;
            _5440.y = _5531.y;
            float3 _5543 = _5440;
            float2 _5545 = _5543.xy + float2(_3569.x, dot(_3569, float3(0.0, 0.0, -1.0)));
            _5440.x = _5545.x;
            _5440.y = _5545.y;
            _5440.z *= abs(_3569.y);
            _9915 = _9893 + ((_2263.tints[_3579].xyz * _3417.y) * _9902);
            _9914 = _9892 + (_9906 * _3417.y);
            _9913 = _9891 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _5440.x) + (float3(0.0, 0.0, -1.0) * _5440.y)) + (float3(0.0, 1.0, 0.0) * _5440.z)) * _3417.y);
            break;
        } while(false);
        _9756 = _9914;
        _9917 = _9915;
        _9916 = _9913;
    }
    else
    {
        _9917 = _9849;
        _9916 = _9848;
    }
    float3 _3774 = fast::normalize(_9916);
    float _3781 = fast::clamp(_9756.z, 0.0, 1.0);
    float _9918;
    float _9919;
    float3 _9920;
    if (_2263.wet_params.w > 0.5)
    {
        float _3794 = smoothstep(0.0, fast::max(_2263.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _2263.wet_params.x);
        float _3795 = 1.0 - _3794;
        _9920 = _9917 * mix(1.0, 0.680000007152557373046875, _3795);
        _9919 = _3794;
        _9918 = _9756.y * mix(1.0, _2263.wet_params.z, _3795);
    }
    else
    {
        _9920 = _9917;
        _9919 = 1.0;
        _9918 = _9756.y;
    }
    float _3810 = fast::clamp(_9918, 0.04500000178813934326171875, 1.0);
    float _3815 = fast::max(length(_3563), length(_3566));
    float2 _3459 = float2(0.0);
    float _9968;
    float3 _9969;
    float3 _9970;
    float _9971;
    if (any(_395.weather.xyz > float3(0.0)) && (_9919 > 0.0))
    {
        float4 _3833 = float4(_2263.tints[0].w, _2263.tints[1].w, _2263.tints[2].w, _2263.tints[3].w);
        float4 _3460 = _3833;
        float3 _3463 = _3569;
        float _5844 = fast::max(_395.weather.x, 0.85000002384185791015625 * _395.weather.y) * _9919;
        float3 _9939;
        float _9946;
        float3 _9956;
        float _9959;
        if ((_5844 > 0.0) && (_3463.y > 0.0))
        {
            float _5867 = (((_5844 * smoothstep(0.0, 0.64999997615814208984375, _3463.y)) * fast::clamp(dot(_3606, _3833) + (_3592 * _3460[min(_3579, 3)]), 0.0, 1.0)) * (1.0 - _3781)) * fast::clamp((_3810 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _5876 = mix(_3810, 0.119999997317790985107421875, 0.7799999713897705078125 * _5867);
            float _9947;
            float3 _9957;
            float _9960;
            if (((_3463.y > 0.85000002384185791015625) && (_5844 > 0.449999988079071044921875)) && (_3781 < 1.0))
            {
                float2 _5889 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _6035 = floor(_5889);
                float2 _6037 = fract(_5889);
                float2 _6023 = (_6037 * _6037) * (float2(3.0) - (_6037 * 2.0));
                float3 _6076 = fract(_6035.xyx * 0.103100001811981201171875);
                float3 _6070 = _6076 + float3(dot(_6076, _6076.yzx + float3(33.3300018310546875)));
                float3 _6101 = fract((_6035 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6095 = _6101 + float3(dot(_6101, _6101.yzx + float3(33.3300018310546875)));
                float3 _6126 = fract((_6035 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6120 = _6126 + float3(dot(_6126, _6126.yzx + float3(33.3300018310546875)));
                float3 _6151 = fract((_6035 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6145 = _6151 + float3(dot(_6151, _6151.yzx + float3(33.3300018310546875)));
                float2 _5896 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _6184 = floor(_5896);
                float2 _6186 = fract(_5896);
                float2 _6172 = (_6186 * _6186) * (float2(3.0) - (_6186 * 2.0));
                float3 _6225 = fract(_6184.xyx * 0.103100001811981201171875);
                float3 _6219 = _6225 + float3(dot(_6225, _6225.yzx + float3(33.3300018310546875)));
                float3 _6250 = fract((_6184 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6244 = _6250 + float3(dot(_6250, _6250.yzx + float3(33.3300018310546875)));
                float3 _6275 = fract((_6184 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6269 = _6275 + float3(dot(_6275, _6275.yzx + float3(33.3300018310546875)));
                float3 _6300 = fract((_6184 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6294 = _6300 + float3(dot(_6300, _6300.yzx + float3(33.3300018310546875)));
                float _5899 = (0.7200000286102294921875 * mix(mix(fract((_6070.x + _6070.y) * _6070.z), fract((_6095.x + _6095.y) * _6095.z), _6023.x), mix(fract((_6120.x + _6120.y) * _6120.z), fract((_6145.x + _6145.y) * _6145.z), _6023.x), _6023.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6219.x + _6219.y) * _6219.z), fract((_6244.x + _6244.y) * _6244.z), _6172.x), mix(fract((_6269.x + _6269.y) * _6269.z), fract((_6294.x + _6294.y) * _6294.z), _6172.x), _6172.y));
                float _5914 = ((1.0 - _3781) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _3463.y)) * smoothstep(_5899, _5899 + 0.12999999523162841796875, (_5844 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _9948;
                float3 _9958;
                if (_5914 > 0.0)
                {
                    float2 _9926;
                    do
                    {
                        float _6346 = _395.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, _3815));
                        if (_6346 <= 0.0)
                        {
                            _9926 = float2(0.0);
                            break;
                        }
                        float2 _6355 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _6324 = fast::clamp(float4(_395.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _6493 = fract(floor(_6355).xyx * 0.103100001811981201171875);
                        float3 _6487 = _6493 + float3(dot(_6493, _6493.yzx + float3(33.3300018310546875)));
                        float _6511 = fract((_6487.x + _6487.y) * _6487.z);
                        float2 _6450 = (fract(_6355) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6511) - float2(0.5)) * 0.180000007152557373046875);
                        float _6452 = length(_6450);
                        float _6456 = fract((_395.sun_color.w * 1.5499999523162841796875) + _6511);
                        float _6460 = _6452 - (0.310000002384185791015625 * _6456);
                        float _6465 = fast::clamp(1.0 - (abs(_6460) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _6486 = _6450 * (((_6324.x * (((smoothstep(0.0, 0.07999999821186065673828125, _6456) * (1.0 - _6456)) * _6465) * _6465)) * sin(_6460 * 84.0)) / fast::max(_6452, 0.001000000047497451305389404296875));
                        float2 _9923;
                        if (_6324.y > 0.0)
                        {
                            float2 _6375 = (_6355 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _6582 = fract(floor(_6375).xyx * 0.103100001811981201171875);
                            float3 _6576 = _6582 + float3(dot(_6582, _6582.yzx + float3(33.3300018310546875)));
                            float _6600 = fract((_6576.x + _6576.y) * _6576.z);
                            float2 _6539 = (fract(_6375) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6600) - float2(0.5)) * 0.180000007152557373046875);
                            float _6541 = length(_6539);
                            float _6545 = fract(((_395.sun_color.w * 1.4414999485015869140625) + 0.25) + _6600);
                            float _6549 = _6541 - (0.310000002384185791015625 * _6545);
                            float _6554 = fast::clamp(1.0 - (abs(_6549) * 10.5263156890869140625), 0.0, 1.0);
                            _9923 = _6486 + (_6539 * (((_6324.y * (((smoothstep(0.0, 0.07999999821186065673828125, _6545) * (1.0 - _6545)) * _6554) * _6554)) * sin(_6549 * 84.0)) / fast::max(_6541, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9923 = _6486;
                        }
                        float2 _9924;
                        if (_6324.z > 0.0)
                        {
                            float2 _6391 = (_6355 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _6671 = fract(floor(_6391).xyx * 0.103100001811981201171875);
                            float3 _6665 = _6671 + float3(dot(_6671, _6671.yzx + float3(33.3300018310546875)));
                            float _6689 = fract((_6665.x + _6665.y) * _6665.z);
                            float2 _6628 = (fract(_6391) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6689) - float2(0.5)) * 0.180000007152557373046875);
                            float _6630 = length(_6628);
                            float _6634 = fract(((_395.sun_color.w * 1.65850007534027099609375) + 0.5) + _6689);
                            float _6638 = _6630 - (0.310000002384185791015625 * _6634);
                            float _6643 = fast::clamp(1.0 - (abs(_6638) * 10.5263156890869140625), 0.0, 1.0);
                            _9924 = _9923 + (_6628 * (((_6324.z * (((smoothstep(0.0, 0.07999999821186065673828125, _6634) * (1.0 - _6634)) * _6643) * _6643)) * sin(_6638 * 84.0)) / fast::max(_6630, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9924 = _9923;
                        }
                        float2 _9925;
                        if (_6324.w > 0.0)
                        {
                            float2 _6407 = (_6355 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _6760 = fract(floor(_6407).xyx * 0.103100001811981201171875);
                            float3 _6754 = _6760 + float3(dot(_6760, _6760.yzx + float3(33.3300018310546875)));
                            float _6778 = fract((_6754.x + _6754.y) * _6754.z);
                            float2 _6717 = (fract(_6407) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6778) - float2(0.5)) * 0.180000007152557373046875);
                            float _6719 = length(_6717);
                            float _6723 = fract(((_395.sun_color.w * 1.3329999446868896484375) + 0.75) + _6778);
                            float _6727 = _6719 - (0.310000002384185791015625 * _6723);
                            float _6732 = fast::clamp(1.0 - (abs(_6727) * 10.5263156890869140625), 0.0, 1.0);
                            _9925 = _9924 + (_6717 * (((_6324.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6723) * (1.0 - _6723)) * _6732) * _6732)) * sin(_6727 * 84.0)) / fast::max(_6719, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9925 = _9924;
                        }
                        _9926 = _9925 * (0.3400000035762786865234375 * _6346);
                        break;
                    } while(false);
                    float2 _5824 = _9926;
                    _9958 = fast::normalize(mix(_3774, fast::normalize(float3(_5824.x, 1.0, _5824.y)), float3(_5914)));
                    _9948 = mix(_5876, 0.064999997615814208984375 + (0.07500000298023223876953125 * _395.weather.y), _5914);
                }
                else
                {
                    _9958 = _3774;
                    _9948 = _5876;
                }
                _9960 = _5914;
                _9957 = _9958;
                _9947 = _9948;
            }
            else
            {
                _9960 = 0.0;
                _9957 = _3774;
                _9947 = _5876;
            }
            _9959 = _9960;
            _9956 = _9957;
            _9946 = _9947;
            _9939 = _9920 * (1.0 - (0.800000011920928955078125 * _5867));
        }
        else
        {
            _9959 = 0.0;
            _9956 = _3774;
            _9946 = _3810;
            _9939 = _9920;
        }
        float _9962;
        float _9963;
        float3 _9964;
        float _9965;
        float _9966;
        float3 _9967;
        if ((_395.weather.z > 0.0) && (_3463.y >= 0.0))
        {
            float2 _5963 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _5965 = _5963 * 1.60000002384185791015625;
            float2 _6793 = floor(_5965);
            float2 _6795 = fract(_5965);
            float2 _6781 = (_6795 * _6795) * (float2(3.0) - (_6795 * 2.0));
            float3 _6834 = fract(_6793.xyx * 0.103100001811981201171875);
            float3 _6828 = _6834 + float3(dot(_6834, _6834.yzx + float3(33.3300018310546875)));
            float3 _6859 = fract((_6793 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6853 = _6859 + float3(dot(_6859, _6859.yzx + float3(33.3300018310546875)));
            float3 _6884 = fract((_6793 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6878 = _6884 + float3(dot(_6884, _6884.yzx + float3(33.3300018310546875)));
            float3 _6909 = fract((_6793 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _6903 = _6909 + float3(dot(_6909, _6909.yzx + float3(33.3300018310546875)));
            float2 _5969 = _5963 * 7.5;
            float2 _6942 = floor(_5969);
            float2 _6944 = fract(_5969);
            float2 _6930 = (_6944 * _6944) * (float2(3.0) - (_6944 * 2.0));
            float3 _6983 = fract(_6942.xyx * 0.103100001811981201171875);
            float3 _6977 = _6983 + float3(dot(_6983, _6983.yzx + float3(33.3300018310546875)));
            float3 _7008 = fract((_6942 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7002 = _7008 + float3(dot(_7008, _7008.yzx + float3(33.3300018310546875)));
            float3 _7033 = fract((_6942 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7027 = _7033 + float3(dot(_7033, _7033.yzx + float3(33.3300018310546875)));
            float3 _7058 = fract((_6942 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7052 = _7058 + float3(dot(_7058, _7058.yzx + float3(33.3300018310546875)));
            float _5977 = ((0.7200000286102294921875 * mix(mix(fract((_6828.x + _6828.y) * _6828.z), fract((_6853.x + _6853.y) * _6853.z), _6781.x), mix(fract((_6878.x + _6878.y) * _6878.z), fract((_6903.x + _6903.y) * _6903.z), _6781.x), _6781.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6977.x + _6977.y) * _6977.z), fract((_7002.x + _7002.y) * _7002.z), _6930.x), mix(fract((_7027.x + _7027.y) * _7027.z), fract((_7052.x + _7052.y) * _7052.z), _6930.x), _6930.y))) - 0.5;
            float _5979 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _395.weather.z) + (_5977 * 0.2700000107288360595703125);
            float _5994 = (smoothstep(_5979 - 0.10999999940395355224609375, _5979 + 0.10999999940395355224609375, dot(_3569, fast::normalize(float3(_395.hemi_sky.w, 1.0, _395.hemi_ground.w)))) * fast::clamp(_395.weather.z * 4.0, 0.0, 1.0)) * _9919;
            _9967 = fast::normalize(mix(_9956, _3569, float3(0.699999988079071044921875 * _5994)));
            _9966 = _3781 * (1.0 - _5994);
            _9965 = mix(_9946, 0.4600000083446502685546875, _5994);
            _9964 = mix(_9939, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_5994));
            _9963 = _5994;
            _9962 = _9959 * (1.0 - _5994);
        }
        else
        {
            _9967 = _9956;
            _9966 = _3781;
            _9965 = _9946;
            _9964 = _9939;
            _9963 = 0.0;
            _9962 = _9959;
        }
        _3459 = float2(_9962, _9963);
        _9971 = _9966;
        _9970 = _9964;
        _9969 = _9967;
        _9968 = _9965;
    }
    else
    {
        _9971 = _3781;
        _9970 = _9920;
        _9969 = _3774;
        _9968 = _3810;
    }
    float3 _3862 = dfdx(_3569);
    float3 _3864 = dfdy(_3569);
    float _3875 = _9968 * _9968;
    float _3885 = sqrt(sqrt(fast::clamp((_3875 * _3875) + fast::min((dot(_3862, _3862) + dot(_3864, _3864)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float3 _3891 = _395.camera_pos.xyz - in.v_world_pos;
    float3 _3893 = fast::normalize(_3891);
    float _3897 = fast::clamp(dot(_9969, _3893), 0.0, 1.0);
    float3 _3901 = mix(float3(0.039999999105930328369140625), _9970, float3(_9971));
    float3 _9974;
    if (_3459.x > 0.0)
    {
        _9974 = _3901 - float3((0.0199999995529651641845703125 * (1.0 - _9971)) * _3459.x);
    }
    else
    {
        _9974 = _3901;
    }
    float3 _3919 = _9970 * (1.0 - _9971);
    float2 _3481 = float2(dfg_tex.sample(dfg_samp, float2(_3885, _3897), level(0.0)).xy);
    float _3935 = fast::clamp(_3481.x + _3481.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _3942 = float3(1.0) + (_9974 * ((1.0 / _3935) - 1.0));
    float3 _3950 = (_9974 * _3481.x) + float3(_3481.y);
    float3 _3969 = fast::clamp(_3950 / fast::max(float3(1.0) - ((_9974 + ((float3(1.0) - _9974) * float3(0.0476190485060214996337890625))) * (1.0 - _3935)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _3976 = mix(1.0, fast::clamp(_9756.x, 0.0, 1.0), fast::clamp(_2263.detail.y, 0.0, 1.0));
    float _10055;
    float3 _10117;
    if ((_395.flags & 4u) != 0u)
    {
        float4 _3992 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _395.inv_screen), level(0.0));
        float4 _3489 = _3992;
        float _4000 = _3976 * mix(1.0, _3489.w, fast::clamp(_395.ao_strength, 0.0, 1.0));
        float3 _3490 = (_3992.xyz * 2.0) - float3(1.0);
        _10117 = fast::normalize(mix(_9969, ((_410.right_base.xyz * _3490.x) + (_410.up_pcss.xyz * _3490.y)) - (_410.forward_falloff.xyz * _3490.z), float3(_410.features.y * fast::min(0.85000002384185791015625, 1.0 - _4000))));
        _10055 = _4000;
    }
    else
    {
        _10117 = _9969;
        _10055 = _3976;
    }
    float _7082 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _10027;
    if ((_395.flags & 2u) != 0u)
    {
        float _10026;
        do
        {
            float _7126 = dot(in.v_world_pos - _395.camera_pos.xyz, _410.forward_falloff.xyz);
            if (_7126 >= _410.splits.w)
            {
                _10026 = 1.0;
                break;
            }
            int _7147 = (_7126 > _410.splits.z) ? 3 : ((_7126 > _410.splits.y) ? 2 : int(_7126 > _410.splits.x));
            float4x4 _7098 = transpose(_410.cascade_vp[_7147]);
            float _9994;
            do
            {
                float _7244 = (_7147 < 0) ? _395.shadow_texel_bias.z : _395.shadow_texel_bias.x;
                float _9976;
                if (_7147 < 0)
                {
                    float _7256 = fast::max(_395.lamp_dir_outer[_395.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _9976 = (((fast::max(0.0, (_410.cascade_vp[_7147] * float4(in.v_world_pos, 1.0)).w) * _7244) * 2.0) * sqrt(fast::clamp(1.0 - (_7256 * _7256), 0.0, 1.0))) / _7256;
                }
                else
                {
                    _9976 = _410.world_texel[max(0, _7147)];
                }
                float4 _7303 = _410.cascade_vp[_7147] * float4(in.v_world_pos + (_3569 * ((_9976 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3569, _395.sun_dir_and_intensity.xyz) * dot(_3569, _395.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _7206 = _7303;
                if (_7206.w <= 0.0)
                {
                    _9994 = 1.0;
                    break;
                }
                float3 _7314 = _7303.xyz / float3(_7206.w);
                float3 _7207 = _7314;
                float2 _7319 = (_7314.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_7319 < float2(0.0)) || any(_7319 > float2(1.0))) || (_7207.z < 0.0)) || (_7207.z > 1.0))
                {
                    _9994 = 1.0;
                    break;
                }
                float4 _7343 = _410.cascade_vp[_7147] * float4(_3563, 0.0);
                float4 _7209 = _7343;
                float4 _7350 = _410.cascade_vp[_7147] * float4(_3566, 0.0);
                float4 _7210 = _7350;
                float3 _7211 = (_7343.xyz - (_7314 * _7209.w)) * float3(0.5, -0.5, 1.0);
                float3 _7212 = (_7350.xyz - (_7314 * _7210.w)) * float3(0.5, -0.5, 1.0);
                float _7377 = (_7211.x * _7212.y) - (_7211.y * _7212.x);
                float2 _7409 = select(fast::clamp(float2((_7211.z * _7212.y) - (_7211.y * _7212.z), (_7211.x * _7212.z) - (_7211.z * _7212.x)) / float2(_7377), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7377) < 9.9999999600419720025001879548654e-13));
                float _7426 = (_7207.z - ((_7147 < 0) ? _395.shadow_texel_bias.w : _395.shadow_texel_bias.y)) - dot(abs(_7409), float2(_7244) * 0.550000011920928955078125);
                float _9983;
                if ((_410.up_pcss.w > 0.0) && (_7147 <= 0))
                {
                    float _9978;
                    float _9979;
                    _9979 = 0.0;
                    _9978 = 0.0;
                    float _10295;
                    float _10296;
                    for (int _9977 = 0; _9977 < 16; _9979 = _10296, _9978 = _10295, _9977++)
                    {
                        float _7555 = (float(_9977) * 2.3999631404876708984375) + _7082;
                        float2 _7444 = (float2(cos(_7555), sin(_7555)) * sqrt((float(_9977) + 0.5) * 0.0625)) * (6.0 * _7244);
                        float2 _7447 = _7319 + _7444;
                        float _9989;
                        do
                        {
                            if (_7147 < 0)
                            {
                                _9989 = spot_depth.sample(spot_samp, _7447, level(0.0)).x;
                                break;
                            }
                            float3 _7590 = float3(_7447, float(_7147));
                            _9989 = sun_depth.sample(sun_samp, _7590.xy, uint(rint(_7590.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_9989 < (_7426 + dot(_7409, _7444)))
                        {
                            _10296 = _9979 + ((_7147 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9989 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _395.lamp_pos_radius[min(5u, _395.shadow_lamp)].w)))))) : _9989);
                            _10295 = _9978 + 1.0;
                        }
                        else
                        {
                            _10296 = _9979;
                            _10295 = _9978;
                        }
                    }
                    float _9984;
                    if (_9978 > 0.0)
                    {
                        float _7489 = _9979 / _9978;
                        _9984 = fast::clamp(0.800000011920928955078125 + (((_7147 < 0) ? ((_7206.w - _7489) / fast::max(_7489, 0.1500000059604644775390625)) : ((_7207.z - _7489) / length(_7098[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _9984 = 1.7000000476837158203125;
                    }
                    _9983 = _9984;
                }
                else
                {
                    _9983 = 1.7000000476837158203125;
                }
                float _9981;
                _9981 = 0.0;
                float _7539;
                for (int _9980 = 0; _9980 < 16; _9981 = _7539, _9980++)
                {
                    float _7602 = (float(_9980) * 2.3999631404876708984375) + _7082;
                    float2 _7526 = (float2(cos(_7602), sin(_7602)) * sqrt((float(_9980) + 0.5) * 0.0625)) * (_7244 * _9983);
                    float2 _7534 = _7319 + _7526;
                    float _9986;
                    do
                    {
                        if (_7147 < 0)
                        {
                            _9986 = spot_depth.sample(spot_samp, _7534, level(0.0)).x;
                            break;
                        }
                        float3 _7637 = float3(_7534, float(_7147));
                        _9986 = sun_depth.sample(sun_samp, _7637.xy, uint(rint(_7637.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _7539 = _9981 + step(_7426 + dot(_7409, _7526), _9986);
                }
                _9994 = _9981 * 0.0625;
                break;
            } while(false);
            float _7170 = smoothstep(_410.splits[_7147] * 0.89999997615814208984375, _410.splits[_7147], _7126);
            float _10025;
            if (_7170 > 0.0)
            {
                float _10024;
                if (_7147 < 3)
                {
                    int _7178 = _7147 + 1;
                    int _7180 = _7147 + 1;
                    float4x4 _7108 = transpose(_410.cascade_vp[_7180]);
                    float _10013;
                    do
                    {
                        float _7687 = (_7178 < 0) ? _395.shadow_texel_bias.z : _395.shadow_texel_bias.x;
                        float _9995;
                        if (_7178 < 0)
                        {
                            float _7699 = fast::max(_395.lamp_dir_outer[_395.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _9995 = (((fast::max(0.0, (_410.cascade_vp[_7180] * float4(in.v_world_pos, 1.0)).w) * _7687) * 2.0) * sqrt(fast::clamp(1.0 - (_7699 * _7699), 0.0, 1.0))) / _7699;
                        }
                        else
                        {
                            _9995 = _410.world_texel[max(0, _7178)];
                        }
                        float4 _7746 = _410.cascade_vp[_7180] * float4(in.v_world_pos + (_3569 * ((_9995 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3569, _395.sun_dir_and_intensity.xyz) * dot(_3569, _395.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _7649 = _7746;
                        if (_7649.w <= 0.0)
                        {
                            _10013 = 1.0;
                            break;
                        }
                        float3 _7757 = _7746.xyz / float3(_7649.w);
                        float3 _7650 = _7757;
                        float2 _7762 = (_7757.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7762 < float2(0.0)) || any(_7762 > float2(1.0))) || (_7650.z < 0.0)) || (_7650.z > 1.0))
                        {
                            _10013 = 1.0;
                            break;
                        }
                        float4 _7786 = _410.cascade_vp[_7180] * float4(_3563, 0.0);
                        float4 _7652 = _7786;
                        float4 _7793 = _410.cascade_vp[_7180] * float4(_3566, 0.0);
                        float4 _7653 = _7793;
                        float3 _7654 = (_7786.xyz - (_7757 * _7652.w)) * float3(0.5, -0.5, 1.0);
                        float3 _7655 = (_7793.xyz - (_7757 * _7653.w)) * float3(0.5, -0.5, 1.0);
                        float _7820 = (_7654.x * _7655.y) - (_7654.y * _7655.x);
                        float2 _7852 = select(fast::clamp(float2((_7654.z * _7655.y) - (_7654.y * _7655.z), (_7654.x * _7655.z) - (_7654.z * _7655.x)) / float2(_7820), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7820) < 9.9999999600419720025001879548654e-13));
                        float _7869 = (_7650.z - ((_7178 < 0) ? _395.shadow_texel_bias.w : _395.shadow_texel_bias.y)) - dot(abs(_7852), float2(_7687) * 0.550000011920928955078125);
                        float _10002;
                        if ((_410.up_pcss.w > 0.0) && (_7178 <= 0))
                        {
                            float _9997;
                            float _9998;
                            _9998 = 0.0;
                            _9997 = 0.0;
                            float _10300;
                            float _10301;
                            for (int _9996 = 0; _9996 < 16; _9998 = _10301, _9997 = _10300, _9996++)
                            {
                                float _7998 = (float(_9996) * 2.3999631404876708984375) + _7082;
                                float2 _7887 = (float2(cos(_7998), sin(_7998)) * sqrt((float(_9996) + 0.5) * 0.0625)) * (6.0 * _7687);
                                float2 _7890 = _7762 + _7887;
                                float _10008;
                                do
                                {
                                    if (_7178 < 0)
                                    {
                                        _10008 = spot_depth.sample(spot_samp, _7890, level(0.0)).x;
                                        break;
                                    }
                                    float3 _8033 = float3(_7890, float(_7178));
                                    _10008 = sun_depth.sample(sun_samp, _8033.xy, uint(rint(_8033.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_10008 < (_7869 + dot(_7852, _7887)))
                                {
                                    _10301 = _9998 + ((_7178 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_10008 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _395.lamp_pos_radius[min(5u, _395.shadow_lamp)].w)))))) : _10008);
                                    _10300 = _9997 + 1.0;
                                }
                                else
                                {
                                    _10301 = _9998;
                                    _10300 = _9997;
                                }
                            }
                            float _10003;
                            if (_9997 > 0.0)
                            {
                                float _7932 = _9998 / _9997;
                                _10003 = fast::clamp(0.800000011920928955078125 + (((_7178 < 0) ? ((_7649.w - _7932) / fast::max(_7932, 0.1500000059604644775390625)) : ((_7650.z - _7932) / length(_7108[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _10003 = 1.7000000476837158203125;
                            }
                            _10002 = _10003;
                        }
                        else
                        {
                            _10002 = 1.7000000476837158203125;
                        }
                        float _10000;
                        _10000 = 0.0;
                        float _7982;
                        for (int _9999 = 0; _9999 < 16; _10000 = _7982, _9999++)
                        {
                            float _8045 = (float(_9999) * 2.3999631404876708984375) + _7082;
                            float2 _7969 = (float2(cos(_8045), sin(_8045)) * sqrt((float(_9999) + 0.5) * 0.0625)) * (_7687 * _10002);
                            float2 _7977 = _7762 + _7969;
                            float _10005;
                            do
                            {
                                if (_7178 < 0)
                                {
                                    _10005 = spot_depth.sample(spot_samp, _7977, level(0.0)).x;
                                    break;
                                }
                                float3 _8080 = float3(_7977, float(_7178));
                                _10005 = sun_depth.sample(sun_samp, _8080.xy, uint(rint(_8080.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _7982 = _10000 + step(_7869 + dot(_7852, _7969), _10005);
                        }
                        _10013 = _10000 * 0.0625;
                        break;
                    } while(false);
                    _10024 = _10013;
                }
                else
                {
                    _10024 = 1.0;
                }
                _10025 = mix(_9994, _10024, _7170);
            }
            else
            {
                _10025 = _9994;
            }
            _10026 = _10025;
            break;
        } while(false);
        _10027 = _10026;
    }
    else
    {
        _10027 = 1.0;
    }
    float _10028;
    if ((_395.flags & 32u) != 0u)
    {
        _10028 = _10027 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _395.inv_screen), level(0.0)).x;
    }
    else
    {
        _10028 = _10027;
    }
    float3 _8332;
    float _8124 = fast::clamp(dot(_9969, _395.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _8128 = fast::max(dot(_9969, _3893), 9.9999997473787516355514526367188e-05);
    float3 _8141 = (_3893 + _395.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_3893 + _395.sun_dir_and_intensity.xyz, _3893 + _395.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _8145 = fast::clamp(dot(_9969, _8141), 0.0, 1.0);
    float _8148 = _3885 * _3885;
    float _8151 = _8148 * _8148;
    float _8161 = (1.0 - (_8145 * _8145)) + ((_8145 * _8145) * _8151);
    do
    {
        float3 _8254 = fast::clamp(_3919, float3(0.0), float3(1.0));
        float _8258 = 1.0 / (1.0 + (0.2877933979034423828125 * _3885));
        float _8263 = _8258 * (1.0 + (0.072488211095333099365234375 * _3885));
        float _8339 = 1.0 - _8128;
        float _8296 = dot(_3893, _395.sun_dir_and_intensity.xyz) - (_8128 * _8124);
        float _8360 = 1.0 - _8124;
        _8332 = (((_8254 * _8258) * (1.0 + (_3885 * ((_8296 > 0.0) ? (_8296 / fast::max(fast::max(_8128, _8124), 9.9999999747524270787835121154785e-07)) : _8296)))) + ((((((_8254 * _8254) * _8263) / fast::max(float3(1.0) - (_8254 * (1.0 - _8263)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_8258 * (1.0 + ((_3885 * _8339) * (0.057108528912067413330078125 + (_8339 * (0.4918818771839141845703125 + (_8339 * ((-0.332181453704833984375) + (_8339 * 0.071442998945713043212890625))))))))))) * (1.0 - (_8258 * (1.0 + ((_3885 * _8360) * (0.057108528912067413330078125 + (_8360 * (0.4918818771839141845703125 + (_8360 * ((-0.332181453704833984375) + (_8360 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _8263, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _4103 = ((((((float3(1.0) - _3969) * _8332) + (((_9974 + ((float3(1.0) - _9974) * powr(1.0 - fast::clamp(dot(_3893, _8141), 0.0, 1.0), 5.0))) * ((_8151 / ((3.1415927410125732421875 * _8161) * _8161)) * (0.5 / fast::max((_8124 * sqrt(((_8128 * _8128) * (1.0 - _8151)) + _8151)) + (_8128 * sqrt(((_8124 * _8124) * (1.0 - _8151)) + _8151)), 9.9999999747524270787835121154785e-07)))) * _3942)) * _8124) * _395.sun_color.xyz) * _395.sun_dir_and_intensity.w) * (_10028 * mix(1.0, fast::clamp((fast::clamp(dot(_9969, _395.sun_dir_and_intensity.xyz), 0.0, 1.0) + ((2.0 * _10055) * _10055)) - 1.0, 0.0, 1.0), 0.75));
    float3 _10186;
    if (_3459.y > 0.0)
    {
        float3 _8420 = floor((in.v_world_pos + (_3893 * 0.0599999986588954925537109375)) * 32.0);
        float3 _8381 = _8420;
        float3 _8458 = fract((_8420.xz + (float2(7.099999904632568359375, 5.30000019073486328125) * _8381.y)).xyx * 0.103100001811981201171875);
        float3 _8452 = _8458 + float3(dot(_8458, _8458.yzx + float3(33.3300018310546875)));
        _10186 = _4103 + ((((((float3(0.64999997615814208984375, 0.800000011920928955078125, 1.0) * ((0.0599999986588954925537109375 * fast::clamp((dot(_9969, _395.sun_dir_and_intensity.xyz) + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0)) + (0.0900000035762786865234375 * powr(1.0 - fast::clamp(dot(_9969, _3893), 0.0, 1.0), 3.0)))) + float3((powr(fract((_8452.x + _8452.y) * _8452.z), 36.0) * powr(fast::clamp(dot(_9969, (_3893 + _395.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_3893 + _395.sun_dir_and_intensity.xyz, _3893 + _395.sun_dir_and_intensity.xyz), 9.9999999747524270787835121154785e-07))), 0.0, 1.0), 10.0)) * (1.0 - smoothstep(0.014999999664723873138427734375, 0.04500000178813934326171875, _3815)))) * _3459.y) * _395.sun_color.xyz) * _395.sun_dir_and_intensity.w) * _10028);
    }
    else
    {
        _10186 = _4103;
    }
    float3 _10185;
    if ((_395.flags & 8u) != 0u)
    {
        float3 _10187;
        _10187 = _10186;
        float3 _4171;
        for (uint _10104 = 0u; _10104 < min(6u, _395.lamp_count); _10187 = _4171, _10104++)
        {
            float3 _8500 = _395.lamp_pos_radius[_10104].xyz - in.v_world_pos;
            float _8504 = fast::max(dot(_8500, _8500), 9.9999999747524270787835121154785e-07);
            float3 _8508 = _8500 * rsqrt(_8504);
            float _8517 = _8504 / fast::max(_395.lamp_pos_radius[_10104].w * _395.lamp_pos_radius[_10104].w, 9.9999999747524270787835121154785e-07);
            float _8522 = fast::clamp(1.0 - (_8517 * _8517), 0.0, 1.0);
            float _8528 = (_8522 * _8522) / fast::max(_8504, 0.00999999977648258209228515625);
            float _10220;
            if (_395.lamp_inner_spot[_10104].y > 0.5)
            {
                float _8554 = _8528 * smoothstep(_395.lamp_dir_outer[_10104].w, fast::max(_395.lamp_dir_outer[_10104].w + 9.9999997473787516355514526367188e-06, _395.lamp_inner_spot[_10104].x), dot(-_8508, _395.lamp_dir_outer[_10104].xyz));
                float _10221;
                if (_10104 == _395.shadow_lamp)
                {
                    float _10210;
                    do
                    {
                        float _8631 = fast::max(_395.lamp_dir_outer[_395.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _8678 = _395.spot_light_vp * float4(in.v_world_pos + (_3569 * ((((((fast::max(0.0, (_395.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _395.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_8631 * _8631), 0.0, 1.0))) / _8631) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3569, _8508) * dot(_3569, _8508)), 0.0, 1.0)))), 1.0);
                        float4 _8581 = _8678;
                        if (_8581.w <= 0.0)
                        {
                            _10210 = 1.0;
                            break;
                        }
                        float3 _8689 = _8678.xyz / float3(_8581.w);
                        float3 _8582 = _8689;
                        float2 _8694 = (_8689.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_8694 < float2(0.0)) || any(_8694 > float2(1.0))) || (_8582.z < 0.0)) || (_8582.z > 1.0))
                        {
                            _10210 = 1.0;
                            break;
                        }
                        float4 _8718 = _395.spot_light_vp * float4(_3563, 0.0);
                        float4 _8584 = _8718;
                        float4 _8725 = _395.spot_light_vp * float4(_3566, 0.0);
                        float4 _8585 = _8725;
                        float3 _8586 = (_8718.xyz - (_8689 * _8584.w)) * float3(0.5, -0.5, 1.0);
                        float3 _8587 = (_8725.xyz - (_8689 * _8585.w)) * float3(0.5, -0.5, 1.0);
                        float _8752 = (_8586.x * _8587.y) - (_8586.y * _8587.x);
                        float2 _8784 = select(fast::clamp(float2((_8586.z * _8587.y) - (_8586.y * _8587.z), (_8586.x * _8587.z) - (_8586.z * _8587.x)) / float2(_8752), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8752) < 9.9999999600419720025001879548654e-13));
                        float _8801 = (_8582.z - _395.shadow_texel_bias.w) - dot(abs(_8784), float2(_395.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _10199;
                        if (_410.up_pcss.w > 0.0)
                        {
                            float _10194;
                            float _10195;
                            _10195 = 0.0;
                            _10194 = 0.0;
                            float _10343;
                            float _10344;
                            for (int _10193 = 0; _10193 < 16; _10195 = _10344, _10194 = _10343, _10193++)
                            {
                                float _8955;
                                float _8930 = (float(_10193) * 2.3999631404876708984375) + _7082;
                                float2 _8819 = (float2(cos(_8930), sin(_8930)) * sqrt((float(_10193) + 0.5) * 0.0625)) * (6.0 * _395.shadow_texel_bias.z);
                                do
                                {
                                    _8955 = spot_depth.sample(spot_samp, (_8694 + _8819), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_8955 < (_8801 + dot(_8784, _8819)))
                                {
                                    _10344 = _10195 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_8955 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _395.lamp_pos_radius[min(5u, _395.shadow_lamp)].w))))));
                                    _10343 = _10194 + 1.0;
                                }
                                else
                                {
                                    _10344 = _10195;
                                    _10343 = _10194;
                                }
                            }
                            float _10200;
                            if (_10194 > 0.0)
                            {
                                float _8864 = _10195 / _10194;
                                _10200 = fast::clamp(0.800000011920928955078125 + (((_8581.w - _8864) / fast::max(_8864, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _10200 = 1.7000000476837158203125;
                            }
                            _10199 = _10200;
                        }
                        else
                        {
                            _10199 = 1.7000000476837158203125;
                        }
                        float _10197;
                        _10197 = 0.0;
                        float _8914;
                        for (int _10196 = 0; _10196 < 16; _10197 = _8914, _10196++)
                        {
                            float _9002;
                            float _8977 = (float(_10196) * 2.3999631404876708984375) + _7082;
                            float2 _8901 = (float2(cos(_8977), sin(_8977)) * sqrt((float(_10196) + 0.5) * 0.0625)) * (_395.shadow_texel_bias.z * _10199);
                            do
                            {
                                _9002 = spot_depth.sample(spot_samp, (_8694 + _8901), level(0.0)).x;
                                break;
                            } while(false);
                            _8914 = _10197 + step(_8801 + dot(_8784, _8901), _9002);
                        }
                        _10210 = _10197 * 0.0625;
                        break;
                    } while(false);
                    _10221 = _8554 * _10210;
                }
                else
                {
                    _10221 = _8554;
                }
                _10220 = _10221;
            }
            else
            {
                _10220 = _8528;
            }
            float3 _9250;
            float _9042 = fast::clamp(dot(_9969, _8508), 0.0, 1.0);
            float _9046 = fast::max(dot(_9969, _3893), 9.9999997473787516355514526367188e-05);
            float3 _9059 = (_3893 + _8508) * rsqrt(fast::max(dot(_3893 + _8508, _3893 + _8508), 9.9999999392252902907785028219223e-09));
            float _9063 = fast::clamp(dot(_9969, _9059), 0.0, 1.0);
            float _9066 = _3885 * _3885;
            float _9069 = _9066 * _9066;
            float _9079 = (1.0 - (_9063 * _9063)) + ((_9063 * _9063) * _9069);
            do
            {
                float3 _9172 = fast::clamp(_3919, float3(0.0), float3(1.0));
                float _9176 = 1.0 / (1.0 + (0.2877933979034423828125 * _3885));
                float _9181 = _9176 * (1.0 + (0.072488211095333099365234375 * _3885));
                float _9257 = 1.0 - _9046;
                float _9214 = dot(_3893, _8508) - (_9046 * _9042);
                float _9278 = 1.0 - _9042;
                _9250 = (((_9172 * _9176) * (1.0 + (_3885 * ((_9214 > 0.0) ? (_9214 / fast::max(fast::max(_9046, _9042), 9.9999999747524270787835121154785e-07)) : _9214)))) + ((((((_9172 * _9172) * _9181) / fast::max(float3(1.0) - (_9172 * (1.0 - _9181)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_9176 * (1.0 + ((_3885 * _9257) * (0.057108528912067413330078125 + (_9257 * (0.4918818771839141845703125 + (_9257 * ((-0.332181453704833984375) + (_9257 * 0.071442998945713043212890625))))))))))) * (1.0 - (_9176 * (1.0 + ((_3885 * _9278) * (0.057108528912067413330078125 + (_9278 * (0.4918818771839141845703125 + (_9278 * ((-0.332181453704833984375) + (_9278 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _9181, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _4171 = _10187 + (((((((float3(1.0) - _3969) * _9250) + (((_9974 + ((float3(1.0) - _9974) * powr(1.0 - fast::clamp(dot(_3893, _9059), 0.0, 1.0), 5.0))) * ((_9069 / ((3.1415927410125732421875 * _9079) * _9079)) * (0.5 / fast::max((_9042 * sqrt(((_9046 * _9046) * (1.0 - _9069)) + _9069)) + (_9046 * sqrt(((_9042 * _9042) * (1.0 - _9069)) + _9069)), 9.9999999747524270787835121154785e-07)))) * _3942)) * _9042) * _395.lamp_color_intensity[_10104].xyz) * _395.lamp_color_intensity[_10104].w) * _10220);
        }
        _10185 = _10187;
    }
    else
    {
        _10185 = _10186;
    }
    float3 _4196 = select(float3(_10055), float3(_10055) / fast::max(float3(1.0) - (fast::clamp(_3919, float3(0.0), float3(1.0)) * (1.0 - _10055)), float3(9.9999997473787516355514526367188e-06)), bool3(_410.features.x > 0.0));
    float _4209 = fast::clamp((powr(fast::max(_3897 + _10055, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _3885) - 1.0)) - 1.0) + _10055, 0.0, 1.0);
    float3 _4213 = reflect(-_3893, _9969);
    float3 _10190;
    if ((_395.flags & 16u) != 0u)
    {
        float3 _4228 = env_tex.sample(env_samp, _4213, level(_3885 * _395.max_lod)).xyz;
        float3 _10177;
        do
        {
            if (_395.weather.w <= 0.0)
            {
                _10177 = _4228;
                break;
            }
            _10177 = mix(_4228, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4228, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_395.weather.w));
            break;
        } while(false);
        float3 _3543 = _10117;
        float3 _9407 = ((((_395.sh[0].xyz * 0.2820949852466583251953125) + ((((_395.sh[1].xyz * _3543.y) + (_395.sh[2].xyz * _3543.z)) + (_395.sh[3].xyz * _3543.x)) * 0.48860299587249755859375)) + (((((_395.sh[4].xyz * _3543.x) * _3543.y) + ((_395.sh[5].xyz * _3543.y) * _3543.z)) + ((_395.sh[7].xyz * _3543.x) * _3543.z)) * 1.09254801273345947265625)) + ((_395.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _3543.z) * _3543.z) - 1.0))) + ((_395.sh[8].xyz * 0.546274006366729736328125) * ((_3543.x * _3543.x) - (_3543.y * _3543.y)));
        float3 _9408 = fast::max(float3(0.0), _9407);
        float3 _10179;
        do
        {
            if (_395.weather.w <= 0.0)
            {
                _10179 = _9408;
                break;
            }
            _10179 = mix(_9408, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9408, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_395.weather.w));
            break;
        } while(false);
        float3 _9490;
        float3 _4241 = (_10179 * _395.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _9454 = fast::clamp(_3919, float3(0.0), float3(1.0));
            float _9458 = 1.0 / (1.0 + (0.2877933979034423828125 * _3885));
            float _9463 = _9458 * (1.0 + (0.072488211095333099365234375 * _3885));
            float _9539 = 1.0 - _3897;
            float _9555 = _9458 * (1.0 + ((_3885 * _9539) * (0.057108528912067413330078125 + (_9539 * (0.4918818771839141845703125 + (_9539 * ((-0.332181453704833984375) + (_9539 * 0.071442998945713043212890625))))))));
            _9490 = (_9454 * _9555) + ((((_9454 * _9454) * _9463) / fast::max(float3(1.0) - (_9454 * (1.0 - _9463)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _9555));
            break;
        } while(false);
        _10190 = (((_4241 * _9490) * (float3(1.0) - _3969)) * _4196) + ((((_10177 * _395.ibl_strength) * _3950) + (_4241 * fast::max(float3(0.0), _3969 - _3950))) * _4209);
    }
    else
    {
        float3 _3551 = _10117;
        float3 _9592 = mix(_395.hemi_ground.xyz, _395.hemi_sky.xyz, float3((_3551.y * 0.5) + 0.5));
        float3 _10140;
        do
        {
            if (_395.weather.w <= 0.0)
            {
                _10140 = _9592;
                break;
            }
            _10140 = mix(_9592, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9592, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_395.weather.w));
            break;
        } while(false);
        float3 _3552 = _4213;
        float3 _9632 = mix(_395.hemi_ground.xyz, _395.hemi_sky.xyz, float3((_3552.y * 0.5) + 0.5));
        float3 _10170;
        do
        {
            if (_395.weather.w <= 0.0)
            {
                _10170 = _9632;
                break;
            }
            _10170 = mix(_9632, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9632, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_395.weather.w));
            break;
        } while(false);
        _10190 = ((_10140 * _3919) * _4196) + (((_10170 * mix(0.25 * _9971, 1.0, _3459.x)) * (_9974 + ((float3(1.0) - _9974) * powr(1.0 - fast::clamp(_3897, 0.0, 1.0), 5.0)))) * _4209);
    }
    float3 _4292 = _10185 + _10190;
    float3 _3556 = _3891;
    float3 _10191;
    if (((_395.flags & 1u) != 0u) && (_395.fog_color_density.w > 0.0))
    {
        float _9687 = fast::max(_410.forward_falloff.w, 0.0);
        float _9693 = fast::clamp((-_3556.y) * _9687, -40.0, 40.0);
        _10191 = mix((_395.fog_color_density.xyz + (((_395.sun_color.xyz * _395.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_3893, _395.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _4292, float3(exp(((-(_395.fog_color_density.w * exp(fast::clamp((_410.right_base.w - _395.camera_pos.y) * _9687, -40.0, 40.0)))) * length(_3891)) * ((abs(_9693) < 0.001000000047497451305389404296875) ? (1.0 - (_9693 * 0.5)) : ((1.0 - exp(-_9693)) / _9693)))));
    }
    else
    {
        _10191 = _4292;
    }
    out._entryPointOutput = float4(_10191, 1.0);
    return out;
}
