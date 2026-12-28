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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TerrainFragUniform& _1587 [[buffer(0)]], constant PbrSceneUniform& _351 [[buffer(1)]], constant CascadeUniform& _366 [[buffer(2)]], texture2d_array<float> albedo_array [[texture(0)]], texture2d_array<float> normal_array [[texture(1)]], texture2d_array<float> orm_array [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texturecube<float> env_tex [[texture(5)]], texture2d<float> ao_tex [[texture(6)]], texture2d<float> dfg_tex [[texture(7)]], texture2d<float> contact_tex [[texture(8)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler env_samp [[sampler(5)]], sampler ao_samp [[sampler(6)]], sampler dfg_samp [[sampler(7)]], sampler contact_samp [[sampler(8)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _2742 = dfdx(in.v_world_pos);
    float3 _2596 = _2742;
    float3 _2745 = dfdy(in.v_world_pos);
    float3 _2597 = _2745;
    float3 _2748 = fast::normalize(in.v_world_normal);
    float3 _2598 = _2748;
    float2 _2751 = dfdx(in.v_uv);
    float2 _2754 = dfdy(in.v_uv);
    int _2758 = int(_1587.cliff_params.x + 0.5);
    float _2771 = (_2758 < 4) ? smoothstep(_1587.cliff_params.y, _1587.cliff_params.z, 1.0 - fast::clamp(_2598.y, 0.0, 1.0)) : 0.0;
    float3 _7372 = float3(0.0);
    float4 _2777 = fast::max(in.v_splat, float4(0.0));
    float4 _2605 = _2777 * ((1.0 - _2771) / fast::max(dot(_2777, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float3 _7464;
    float3 _7465;
    _7465 = float3(0.0);
    _7464 = float3(0.0);
    float3 _3386;
    float3 _7727;
    float3 _7729;
    for (int _7463 = 0; _7463 < 4; _7465 = _7729, _7464 = _7727, _7463++)
    {
        float2 _2798 = in.v_uv * _1587.uv_scales[_7463];
        float2 _2801 = _2751 * _1587.uv_scales[_7463];
        float2 _2804 = _2754 * _1587.uv_scales[_7463];
        float3 _7728;
        do
        {
            if (_2605[_7463] < 0.00200000009499490261077880859375)
            {
                _7729 = _7465;
                _7728 = _7372;
                _7727 = _7464;
                break;
            }
            float3 _7716;
            float3 _7720;
            if (_1587.detail.z > 0.5)
            {
                float2 _3553 = (_2798 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _3555 = floor(_3553);
                float2 _3528 = fract(_3553);
                float3 _7708;
                float2 _7709;
                float2 _7710;
                float2 _7711;
                if ((_3528.x + _3528.y) < 1.0)
                {
                    _7711 = _3555 + float2(0.0, 1.0);
                    _7710 = _3555 + float2(1.0, 0.0);
                    _7709 = _3555;
                    _7708 = float3((1.0 - _3528.x) - _3528.y, _3528.x, _3528.y);
                }
                else
                {
                    _7711 = _3555 + float2(1.0, 0.0);
                    _7710 = _3555 + float2(0.0, 1.0);
                    _7709 = _3555 + float2(1.0);
                    _7708 = float3((_3528.x + _3528.y) - 1.0, 1.0 - _3528.x, 1.0 - _3528.y);
                }
                float3 _3606 = powr(fast::max(_7708, float3(9.9999997473787516355514526367188e-05)), float3(_1587.detail.z));
                float3 _3533 = _3606;
                _3533 = _3606 / float3(fast::max((_3533.x + _3533.y) + _3533.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _3622 = spvUnsafeArray<float2, 3>({ _7709, _7710, _7711 });
                spvUnsafeArray<float2, 3> _3534 = _3622;
                spvUnsafeArray<float, 3> _3629 = spvUnsafeArray<float, 3>({ _3533.x, _3533.y, _3533.z });
                spvUnsafeArray<float, 3> _3535 = _3629;
                float _3631 = fast::clamp(_1587.detail.w, 0.0, 1.0);
                float3 _7713;
                float3 _7714;
                float3 _7715;
                _7715 = float3(0.0);
                _7714 = float3(0.0);
                _7713 = float3(0.0);
                float3 _3688;
                float3 _3702;
                float3 _3745;
                for (int _7712 = 0; _7712 < 3; _7715 = _3745, _7714 = _3702, _7713 = _3688, _7712++)
                {
                    float2 _3761 = fract(sin(float2(dot(_3534[_7712], float2(127.09999847412109375, 311.70001220703125)), dot(_3534[_7712], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _3538 = _3761;
                    float _3645 = (_3538.x * 6.283185482025146484375) * _3631;
                    float _3647 = cos(_3645);
                    float _3649 = sin(_3645);
                    float2x2 _3657 = float2x2(float2(_3647, -_3649), float2(_3649, _3647));
                    float2 _3665 = _2801 * _3657;
                    float2 _3668 = _2804 * _3657;
                    float3 _3674 = float3((_2798 * _3657) + _3761, float(_7463));
                    _3688 = _7713 + (albedo_array.sample(albedo_samp, _3674.xy, uint(rint(_3674.z)), gradient2d(_3665, _3668)).xyz * _3535[_7712]);
                    _3702 = _7714 + (orm_array.sample(orm_samp, _3674.xy, uint(rint(_3674.z)), gradient2d(_3665, _3668)).xyz * _3535[_7712]);
                    float3 _3548 = (normal_array.sample(normal_samp, _3674.xy, uint(rint(_3674.z)), gradient2d(_3665, _3668)).xyz * 2.0) - float3(1.0);
                    _3745 = _7715 + (float3((_3647 * _3548.x) + (_3649 * _3548.y), ((-_3649) * _3548.x) + (_3647 * _3548.y), _3548.z) * _3535[_7712]);
                }
                _3386 = _7715;
                _7720 = _7714;
                _7716 = _7713;
            }
            else
            {
                float3 _3425 = float3(_2798, float(_7463));
                _3386 = (normal_array.sample(normal_samp, _3425.xy, uint(rint(_3425.z)), gradient2d(_2801, _2804)).xyz * 2.0) - float3(1.0);
                _7720 = orm_array.sample(orm_samp, _3425.xy, uint(rint(_3425.z)), gradient2d(_2801, _2804)).xyz;
                _7716 = albedo_array.sample(albedo_samp, _3425.xy, uint(rint(_3425.z)), gradient2d(_2801, _2804)).xyz;
            }
            float3 _3475 = _3386;
            float2 _3477 = _3475.xy * _1587.detail.x;
            _3386.x = _3477.x;
            _3386.y = _3477.y;
            float3 _3489 = _3386;
            float2 _3491 = _3489.xy + float2(_2748.x, dot(_2748, float3(0.0, 0.0, -1.0)));
            _3386.x = _3491.x;
            _3386.y = _3491.y;
            _3386.z *= abs(_2748.y);
            _7729 = _7465 + ((_1587.tints[_7463].xyz * _2605[_7463]) * _7716);
            _7728 = _7372 + (_7720 * _2605[_7463]);
            _7727 = _7464 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _3386.x) + (float3(0.0, 0.0, -1.0) * _3386.y)) + (float3(0.0, 1.0, 0.0) * _3386.z)) * _2605[_7463]);
            break;
        } while(false);
        _7372 = _7728;
    }
    float3 _7532;
    float3 _7533;
    if (_2771 > 0.0)
    {
        float3 _2821 = powr(abs(_2748), float3(4.0));
        float3 _2618 = _2821;
        _2618 = _2821 * (_2771 / ((_2618.x + _2618.y) + _2618.z));
        float _2839 = (_2598.x < 0.0) ? (-1.0) : 1.0;
        float _2843 = (_2598.z < 0.0) ? (-1.0) : 1.0;
        float2 _2854 = float2((-_2839) * in.v_world_pos.z, -in.v_world_pos.y) * _1587.cliff_params.w;
        float2 _2865 = float2((-_2839) * _2596.z, -_2596.y) * _1587.cliff_params.w;
        float2 _2876 = float2((-_2839) * _2597.z, -_2597.y) * _1587.cliff_params.w;
        float3 _2879 = float3(0.0, 0.0, -_2839);
        float3 _2881 = float3(_2839, 0.0, 0.0);
        float3 _7485;
        float3 _7486;
        float3 _7487;
        do
        {
            if (_2618.x < 0.00200000009499490261077880859375)
            {
                _7487 = _7465;
                _7486 = _7372;
                _7485 = _7464;
                break;
            }
            float3 _3765;
            float3 _7474;
            float3 _7478;
            if (_1587.detail.z > 0.5)
            {
                float2 _3932 = (_2854 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _3934 = floor(_3932);
                float2 _3907 = fract(_3932);
                float3 _7466;
                float2 _7467;
                float2 _7468;
                float2 _7469;
                if ((_3907.x + _3907.y) < 1.0)
                {
                    _7469 = _3934 + float2(0.0, 1.0);
                    _7468 = _3934 + float2(1.0, 0.0);
                    _7467 = _3934;
                    _7466 = float3((1.0 - _3907.x) - _3907.y, _3907.x, _3907.y);
                }
                else
                {
                    _7469 = _3934 + float2(1.0, 0.0);
                    _7468 = _3934 + float2(0.0, 1.0);
                    _7467 = _3934 + float2(1.0);
                    _7466 = float3((_3907.x + _3907.y) - 1.0, 1.0 - _3907.x, 1.0 - _3907.y);
                }
                float3 _3985 = powr(fast::max(_7466, float3(9.9999997473787516355514526367188e-05)), float3(_1587.detail.z));
                float3 _3912 = _3985;
                _3912 = _3985 / float3(fast::max((_3912.x + _3912.y) + _3912.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4001 = spvUnsafeArray<float2, 3>({ _7467, _7468, _7469 });
                spvUnsafeArray<float2, 3> _3913 = _4001;
                spvUnsafeArray<float, 3> _4008 = spvUnsafeArray<float, 3>({ _3912.x, _3912.y, _3912.z });
                spvUnsafeArray<float, 3> _3914 = _4008;
                float _4010 = fast::clamp(_1587.detail.w, 0.0, 1.0);
                float3 _7471;
                float3 _7472;
                float3 _7473;
                _7473 = float3(0.0);
                _7472 = float3(0.0);
                _7471 = float3(0.0);
                float3 _4067;
                float3 _4081;
                float3 _4124;
                for (int _7470 = 0; _7470 < 3; _7473 = _4124, _7472 = _4081, _7471 = _4067, _7470++)
                {
                    float2 _4140 = fract(sin(float2(dot(_3913[_7470], float2(127.09999847412109375, 311.70001220703125)), dot(_3913[_7470], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _3917 = _4140;
                    float _4024 = (_3917.x * 6.283185482025146484375) * _4010;
                    float _4026 = cos(_4024);
                    float _4028 = sin(_4024);
                    float2x2 _4036 = float2x2(float2(_4026, -_4028), float2(_4028, _4026));
                    float2 _4044 = _2865 * _4036;
                    float2 _4047 = _2876 * _4036;
                    float3 _4053 = float3((_2854 * _4036) + _4140, float(_2758));
                    _4067 = _7471 + (albedo_array.sample(albedo_samp, _4053.xy, uint(rint(_4053.z)), gradient2d(_4044, _4047)).xyz * _3914[_7470]);
                    _4081 = _7472 + (orm_array.sample(orm_samp, _4053.xy, uint(rint(_4053.z)), gradient2d(_4044, _4047)).xyz * _3914[_7470]);
                    float3 _3927 = (normal_array.sample(normal_samp, _4053.xy, uint(rint(_4053.z)), gradient2d(_4044, _4047)).xyz * 2.0) - float3(1.0);
                    _4124 = _7473 + (float3((_4026 * _3927.x) + (_4028 * _3927.y), ((-_4028) * _3927.x) + (_4026 * _3927.y), _3927.z) * _3914[_7470]);
                }
                _3765 = _7473;
                _7478 = _7472;
                _7474 = _7471;
            }
            else
            {
                float3 _3804 = float3(_2854, float(_2758));
                _3765 = (normal_array.sample(normal_samp, _3804.xy, uint(rint(_3804.z)), gradient2d(_2865, _2876)).xyz * 2.0) - float3(1.0);
                _7478 = orm_array.sample(orm_samp, _3804.xy, uint(rint(_3804.z)), gradient2d(_2865, _2876)).xyz;
                _7474 = albedo_array.sample(albedo_samp, _3804.xy, uint(rint(_3804.z)), gradient2d(_2865, _2876)).xyz;
            }
            float3 _3854 = _3765;
            float2 _3856 = _3854.xy * _1587.detail.x;
            _3765.x = _3856.x;
            _3765.y = _3856.y;
            float3 _3868 = _3765;
            float2 _3870 = _3868.xy + float2(dot(_2748, _2879), _2748.y);
            _3765.x = _3870.x;
            _3765.y = _3870.y;
            _3765.z *= abs(dot(_2748, _2881));
            _7487 = _7465 + ((_1587.tints[_2758].xyz * _2618.x) * _7474);
            _7486 = _7372 + (_7478 * _2618.x);
            _7485 = _7464 + (fast::normalize(((_2879 * _3765.x) + (float3(0.0, 1.0, 0.0) * _3765.y)) + (_2881 * _3765.z)) * _2618.x);
            break;
        } while(false);
        _7372 = _7486;
        float2 _2898 = float2(_2843 * in.v_world_pos.x, -in.v_world_pos.y) * _1587.cliff_params.w;
        float2 _2908 = float2(_2843 * _2596.x, -_2596.y) * _1587.cliff_params.w;
        float2 _2918 = float2(_2843 * _2597.x, -_2597.y) * _1587.cliff_params.w;
        float3 _2920 = float3(_2843, 0.0, 0.0);
        float3 _2922 = float3(0.0, 0.0, _2843);
        float3 _7507;
        float3 _7508;
        float3 _7509;
        do
        {
            if (_2618.z < 0.00200000009499490261077880859375)
            {
                _7509 = _7487;
                _7508 = _7486;
                _7507 = _7485;
                break;
            }
            float3 _4144;
            float3 _7496;
            float3 _7500;
            if (_1587.detail.z > 0.5)
            {
                float2 _4311 = (_2898 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4313 = floor(_4311);
                float2 _4286 = fract(_4311);
                float3 _7488;
                float2 _7489;
                float2 _7490;
                float2 _7491;
                if ((_4286.x + _4286.y) < 1.0)
                {
                    _7491 = _4313 + float2(0.0, 1.0);
                    _7490 = _4313 + float2(1.0, 0.0);
                    _7489 = _4313;
                    _7488 = float3((1.0 - _4286.x) - _4286.y, _4286.x, _4286.y);
                }
                else
                {
                    _7491 = _4313 + float2(1.0, 0.0);
                    _7490 = _4313 + float2(0.0, 1.0);
                    _7489 = _4313 + float2(1.0);
                    _7488 = float3((_4286.x + _4286.y) - 1.0, 1.0 - _4286.x, 1.0 - _4286.y);
                }
                float3 _4364 = powr(fast::max(_7488, float3(9.9999997473787516355514526367188e-05)), float3(_1587.detail.z));
                float3 _4291 = _4364;
                _4291 = _4364 / float3(fast::max((_4291.x + _4291.y) + _4291.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4380 = spvUnsafeArray<float2, 3>({ _7489, _7490, _7491 });
                spvUnsafeArray<float2, 3> _4292 = _4380;
                spvUnsafeArray<float, 3> _4387 = spvUnsafeArray<float, 3>({ _4291.x, _4291.y, _4291.z });
                spvUnsafeArray<float, 3> _4293 = _4387;
                float _4389 = fast::clamp(_1587.detail.w, 0.0, 1.0);
                float3 _7493;
                float3 _7494;
                float3 _7495;
                _7495 = float3(0.0);
                _7494 = float3(0.0);
                _7493 = float3(0.0);
                float3 _4446;
                float3 _4460;
                float3 _4503;
                for (int _7492 = 0; _7492 < 3; _7495 = _4503, _7494 = _4460, _7493 = _4446, _7492++)
                {
                    float2 _4519 = fract(sin(float2(dot(_4292[_7492], float2(127.09999847412109375, 311.70001220703125)), dot(_4292[_7492], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4296 = _4519;
                    float _4403 = (_4296.x * 6.283185482025146484375) * _4389;
                    float _4405 = cos(_4403);
                    float _4407 = sin(_4403);
                    float2x2 _4415 = float2x2(float2(_4405, -_4407), float2(_4407, _4405));
                    float2 _4423 = _2908 * _4415;
                    float2 _4426 = _2918 * _4415;
                    float3 _4432 = float3((_2898 * _4415) + _4519, float(_2758));
                    _4446 = _7493 + (albedo_array.sample(albedo_samp, _4432.xy, uint(rint(_4432.z)), gradient2d(_4423, _4426)).xyz * _4293[_7492]);
                    _4460 = _7494 + (orm_array.sample(orm_samp, _4432.xy, uint(rint(_4432.z)), gradient2d(_4423, _4426)).xyz * _4293[_7492]);
                    float3 _4306 = (normal_array.sample(normal_samp, _4432.xy, uint(rint(_4432.z)), gradient2d(_4423, _4426)).xyz * 2.0) - float3(1.0);
                    _4503 = _7495 + (float3((_4405 * _4306.x) + (_4407 * _4306.y), ((-_4407) * _4306.x) + (_4405 * _4306.y), _4306.z) * _4293[_7492]);
                }
                _4144 = _7495;
                _7500 = _7494;
                _7496 = _7493;
            }
            else
            {
                float3 _4183 = float3(_2898, float(_2758));
                _4144 = (normal_array.sample(normal_samp, _4183.xy, uint(rint(_4183.z)), gradient2d(_2908, _2918)).xyz * 2.0) - float3(1.0);
                _7500 = orm_array.sample(orm_samp, _4183.xy, uint(rint(_4183.z)), gradient2d(_2908, _2918)).xyz;
                _7496 = albedo_array.sample(albedo_samp, _4183.xy, uint(rint(_4183.z)), gradient2d(_2908, _2918)).xyz;
            }
            float3 _4233 = _4144;
            float2 _4235 = _4233.xy * _1587.detail.x;
            _4144.x = _4235.x;
            _4144.y = _4235.y;
            float3 _4247 = _4144;
            float2 _4249 = _4247.xy + float2(dot(_2748, _2920), _2748.y);
            _4144.x = _4249.x;
            _4144.y = _4249.y;
            _4144.z *= abs(dot(_2748, _2922));
            _7509 = _7487 + ((_1587.tints[_2758].xyz * _2618.z) * _7496);
            _7508 = _7486 + (_7500 * _2618.z);
            _7507 = _7485 + (fast::normalize(((_2920 * _4144.x) + (float3(0.0, 1.0, 0.0) * _4144.y)) + (_2922 * _4144.z)) * _2618.z);
            break;
        } while(false);
        _7372 = _7508;
        float2 _2934 = in.v_world_pos.xz * _1587.cliff_params.w;
        float2 _2938 = _2742.xz * _1587.cliff_params.w;
        float2 _2942 = _2745.xz * _1587.cliff_params.w;
        float3 _7529;
        float3 _7530;
        float3 _7531;
        do
        {
            if (_2618.y < 0.00200000009499490261077880859375)
            {
                _7531 = _7509;
                _7530 = _7508;
                _7529 = _7507;
                break;
            }
            float3 _4523;
            float3 _7518;
            float3 _7522;
            if (_1587.detail.z > 0.5)
            {
                float2 _4690 = (_2934 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4692 = floor(_4690);
                float2 _4665 = fract(_4690);
                float3 _7510;
                float2 _7511;
                float2 _7512;
                float2 _7513;
                if ((_4665.x + _4665.y) < 1.0)
                {
                    _7513 = _4692 + float2(0.0, 1.0);
                    _7512 = _4692 + float2(1.0, 0.0);
                    _7511 = _4692;
                    _7510 = float3((1.0 - _4665.x) - _4665.y, _4665.x, _4665.y);
                }
                else
                {
                    _7513 = _4692 + float2(1.0, 0.0);
                    _7512 = _4692 + float2(0.0, 1.0);
                    _7511 = _4692 + float2(1.0);
                    _7510 = float3((_4665.x + _4665.y) - 1.0, 1.0 - _4665.x, 1.0 - _4665.y);
                }
                float3 _4743 = powr(fast::max(_7510, float3(9.9999997473787516355514526367188e-05)), float3(_1587.detail.z));
                float3 _4670 = _4743;
                _4670 = _4743 / float3(fast::max((_4670.x + _4670.y) + _4670.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4759 = spvUnsafeArray<float2, 3>({ _7511, _7512, _7513 });
                spvUnsafeArray<float2, 3> _4671 = _4759;
                spvUnsafeArray<float, 3> _4766 = spvUnsafeArray<float, 3>({ _4670.x, _4670.y, _4670.z });
                spvUnsafeArray<float, 3> _4672 = _4766;
                float _4768 = fast::clamp(_1587.detail.w, 0.0, 1.0);
                float3 _7515;
                float3 _7516;
                float3 _7517;
                _7517 = float3(0.0);
                _7516 = float3(0.0);
                _7515 = float3(0.0);
                float3 _4825;
                float3 _4839;
                float3 _4882;
                for (int _7514 = 0; _7514 < 3; _7517 = _4882, _7516 = _4839, _7515 = _4825, _7514++)
                {
                    float2 _4898 = fract(sin(float2(dot(_4671[_7514], float2(127.09999847412109375, 311.70001220703125)), dot(_4671[_7514], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4675 = _4898;
                    float _4782 = (_4675.x * 6.283185482025146484375) * _4768;
                    float _4784 = cos(_4782);
                    float _4786 = sin(_4782);
                    float2x2 _4794 = float2x2(float2(_4784, -_4786), float2(_4786, _4784));
                    float2 _4802 = _2938 * _4794;
                    float2 _4805 = _2942 * _4794;
                    float3 _4811 = float3((_2934 * _4794) + _4898, float(_2758));
                    _4825 = _7515 + (albedo_array.sample(albedo_samp, _4811.xy, uint(rint(_4811.z)), gradient2d(_4802, _4805)).xyz * _4672[_7514]);
                    _4839 = _7516 + (orm_array.sample(orm_samp, _4811.xy, uint(rint(_4811.z)), gradient2d(_4802, _4805)).xyz * _4672[_7514]);
                    float3 _4685 = (normal_array.sample(normal_samp, _4811.xy, uint(rint(_4811.z)), gradient2d(_4802, _4805)).xyz * 2.0) - float3(1.0);
                    _4882 = _7517 + (float3((_4784 * _4685.x) + (_4786 * _4685.y), ((-_4786) * _4685.x) + (_4784 * _4685.y), _4685.z) * _4672[_7514]);
                }
                _4523 = _7517;
                _7522 = _7516;
                _7518 = _7515;
            }
            else
            {
                float3 _4562 = float3(_2934, float(_2758));
                _4523 = (normal_array.sample(normal_samp, _4562.xy, uint(rint(_4562.z)), gradient2d(_2938, _2942)).xyz * 2.0) - float3(1.0);
                _7522 = orm_array.sample(orm_samp, _4562.xy, uint(rint(_4562.z)), gradient2d(_2938, _2942)).xyz;
                _7518 = albedo_array.sample(albedo_samp, _4562.xy, uint(rint(_4562.z)), gradient2d(_2938, _2942)).xyz;
            }
            float3 _4612 = _4523;
            float2 _4614 = _4612.xy * _1587.detail.x;
            _4523.x = _4614.x;
            _4523.y = _4614.y;
            float3 _4626 = _4523;
            float2 _4628 = _4626.xy + float2(_2748.x, dot(_2748, float3(0.0, 0.0, -1.0)));
            _4523.x = _4628.x;
            _4523.y = _4628.y;
            _4523.z *= abs(_2748.y);
            _7531 = _7509 + ((_1587.tints[_2758].xyz * _2618.y) * _7518);
            _7530 = _7508 + (_7522 * _2618.y);
            _7529 = _7507 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4523.x) + (float3(0.0, 0.0, -1.0) * _4523.y)) + (float3(0.0, 1.0, 0.0) * _4523.z)) * _2618.y);
            break;
        } while(false);
        _7372 = _7530;
        _7533 = _7531;
        _7532 = _7529;
    }
    else
    {
        _7533 = _7465;
        _7532 = _7464;
    }
    float3 _2953 = fast::normalize(_7532);
    float _2960 = fast::clamp(_7372.z, 0.0, 1.0);
    float _7534;
    float3 _7535;
    if (_1587.wet_params.w > 0.5)
    {
        float _2974 = 1.0 - smoothstep(0.0, fast::max(_1587.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _1587.wet_params.x);
        _7535 = _7533 * mix(1.0, 0.680000007152557373046875, _2974);
        _7534 = _7372.y * mix(1.0, _1587.wet_params.z, _2974);
    }
    else
    {
        _7535 = _7533;
        _7534 = _7372.y;
    }
    float3 _2987 = dfdx(_2748);
    float3 _2989 = dfdy(_2748);
    float _2999 = fast::clamp(_7534, 0.04500000178813934326171875, 1.0);
    float _3002 = _2999 * _2999;
    float _3012 = sqrt(sqrt(fast::clamp((_3002 * _3002) + fast::min((dot(_2987, _2987) + dot(_2989, _2989)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float3 _3018 = _351.camera_pos.xyz - in.v_world_pos;
    float3 _3020 = fast::normalize(_3018);
    float _3024 = fast::clamp(dot(_2953, _3020), 0.0, 1.0);
    float3 _3028 = mix(float3(0.039999999105930328369140625), _7535, float3(_2960));
    float3 _3032 = _7535 * (1.0 - _2960);
    float2 _2668 = float2(dfg_tex.sample(dfg_samp, float2(_3012, _3024), level(0.0)).xy);
    float _3048 = fast::clamp(_2668.x + _2668.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _3055 = float3(1.0) + (_3028 * ((1.0 / _3048) - 1.0));
    float3 _3063 = (_3028 * _2668.x) + float3(_2668.y);
    float3 _3082 = fast::clamp(_3063 / fast::max(float3(1.0) - ((_3028 + ((float3(1.0) - _3028) * float3(0.0476190485060214996337890625))) * (1.0 - _3048)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _3089 = mix(1.0, fast::clamp(_7372.x, 0.0, 1.0), fast::clamp(_1587.detail.y, 0.0, 1.0));
    float _7590;
    float3 _7623;
    if ((_351.flags & 4u) != 0u)
    {
        float4 _3105 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _351.inv_screen), level(0.0));
        float4 _2676 = _3105;
        float _3113 = _3089 * mix(1.0, _2676.w, fast::clamp(_351.ao_strength, 0.0, 1.0));
        float3 _2677 = (_3105.xyz * 2.0) - float3(1.0);
        _7623 = fast::normalize(mix(_2953, ((_366.right_base.xyz * _2677.x) + (_366.up_pcss.xyz * _2677.y)) - (_366.forward_falloff.xyz * _2677.z), float3(_366.features.y * fast::min(0.85000002384185791015625, 1.0 - _3113))));
        _7590 = _3113;
    }
    else
    {
        _7623 = _2953;
        _7590 = _3089;
    }
    float _4907 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _7587;
    if ((_351.flags & 2u) != 0u)
    {
        float _7586;
        do
        {
            float _4943 = dot(in.v_world_pos - _351.camera_pos.xyz, _366.forward_falloff.xyz);
            if (_4943 >= _366.splits.w)
            {
                _7586 = 1.0;
                break;
            }
            int _4964 = (_4943 > _366.splits.z) ? 3 : ((_4943 > _366.splits.y) ? 2 : int(_4943 > _366.splits.x));
            float4x4 _4915 = transpose(_366.cascade_vp[_4964]);
            float _7554;
            do
            {
                float _5061 = (_4964 < 0) ? _351.shadow_texel_bias.z : _351.shadow_texel_bias.x;
                float _7536;
                if (_4964 < 0)
                {
                    float _5073 = fast::max(_351.lamp_dir_outer[_351.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _7536 = (((fast::max(0.0, (_366.cascade_vp[_4964] * float4(in.v_world_pos, 1.0)).w) * _5061) * 2.0) * sqrt(fast::clamp(1.0 - (_5073 * _5073), 0.0, 1.0))) / _5073;
                }
                else
                {
                    _7536 = _366.world_texel[max(0, _4964)];
                }
                float4 _5120 = _366.cascade_vp[_4964] * float4(in.v_world_pos + (_2748 * ((_7536 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2748, _351.sun_dir_and_intensity.xyz) * dot(_2748, _351.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _5023 = _5120;
                if (_5023.w <= 0.0)
                {
                    _7554 = 1.0;
                    break;
                }
                float3 _5131 = _5120.xyz / float3(_5023.w);
                float3 _5024 = _5131;
                float2 _5136 = (_5131.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_5136 < float2(0.0)) || any(_5136 > float2(1.0))) || (_5024.z < 0.0)) || (_5024.z > 1.0))
                {
                    _7554 = 1.0;
                    break;
                }
                float4 _5160 = _366.cascade_vp[_4964] * float4(_2742, 0.0);
                float4 _5026 = _5160;
                float4 _5167 = _366.cascade_vp[_4964] * float4(_2745, 0.0);
                float4 _5027 = _5167;
                float3 _5028 = (_5160.xyz - (_5131 * _5026.w)) * float3(0.5, -0.5, 1.0);
                float3 _5029 = (_5167.xyz - (_5131 * _5027.w)) * float3(0.5, -0.5, 1.0);
                float _5194 = (_5028.x * _5029.y) - (_5028.y * _5029.x);
                float2 _5226 = select(fast::clamp(float2((_5028.z * _5029.y) - (_5028.y * _5029.z), (_5028.x * _5029.z) - (_5028.z * _5029.x)) / float2(_5194), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5194) < 9.9999999600419720025001879548654e-13));
                float _5243 = (_5024.z - ((_4964 < 0) ? _351.shadow_texel_bias.w : _351.shadow_texel_bias.y)) - dot(abs(_5226), float2(_5061) * 0.550000011920928955078125);
                float _7543;
                if ((_366.up_pcss.w > 0.0) && (_4964 <= 0))
                {
                    float _7538;
                    float _7539;
                    _7539 = 0.0;
                    _7538 = 0.0;
                    float _7734;
                    float _7735;
                    for (int _7537 = 0; _7537 < 16; _7539 = _7735, _7538 = _7734, _7537++)
                    {
                        float _5372 = (float(_7537) * 2.3999631404876708984375) + _4907;
                        float2 _5261 = (float2(cos(_5372), sin(_5372)) * sqrt((float(_7537) + 0.5) * 0.0625)) * (6.0 * _5061);
                        float2 _5264 = _5136 + _5261;
                        float _7549;
                        do
                        {
                            if (_4964 < 0)
                            {
                                _7549 = spot_depth.sample(spot_samp, _5264, level(0.0)).x;
                                break;
                            }
                            float3 _5407 = float3(_5264, float(_4964));
                            _7549 = sun_depth.sample(sun_samp, _5407.xy, uint(rint(_5407.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_7549 < (_5243 + dot(_5226, _5261)))
                        {
                            _7735 = _7539 + ((_4964 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7549 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _351.lamp_pos_radius[min(5u, _351.shadow_lamp)].w)))))) : _7549);
                            _7734 = _7538 + 1.0;
                        }
                        else
                        {
                            _7735 = _7539;
                            _7734 = _7538;
                        }
                    }
                    float _7544;
                    if (_7538 > 0.0)
                    {
                        float _5306 = _7539 / _7538;
                        _7544 = fast::clamp(0.800000011920928955078125 + (((_4964 < 0) ? ((_5023.w - _5306) / fast::max(_5306, 0.1500000059604644775390625)) : ((_5024.z - _5306) / length(_4915[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _7544 = 1.7000000476837158203125;
                    }
                    _7543 = _7544;
                }
                else
                {
                    _7543 = 1.7000000476837158203125;
                }
                float _7541;
                _7541 = 0.0;
                float _5356;
                for (int _7540 = 0; _7540 < 16; _7541 = _5356, _7540++)
                {
                    float _5419 = (float(_7540) * 2.3999631404876708984375) + _4907;
                    float2 _5343 = (float2(cos(_5419), sin(_5419)) * sqrt((float(_7540) + 0.5) * 0.0625)) * (_5061 * _7543);
                    float2 _5351 = _5136 + _5343;
                    float _7546;
                    do
                    {
                        if (_4964 < 0)
                        {
                            _7546 = spot_depth.sample(spot_samp, _5351, level(0.0)).x;
                            break;
                        }
                        float3 _5454 = float3(_5351, float(_4964));
                        _7546 = sun_depth.sample(sun_samp, _5454.xy, uint(rint(_5454.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _5356 = _7541 + step(_5243 + dot(_5226, _5343), _7546);
                }
                _7554 = _7541 * 0.0625;
                break;
            } while(false);
            float _4987 = smoothstep(_366.splits[_4964] * 0.89999997615814208984375, _366.splits[_4964], _4943);
            float _7585;
            if (_4987 > 0.0)
            {
                float _7584;
                if (_4964 < 3)
                {
                    int _4995 = _4964 + 1;
                    int _4997 = _4964 + 1;
                    float4x4 _4925 = transpose(_366.cascade_vp[_4997]);
                    float _7573;
                    do
                    {
                        float _5504 = (_4995 < 0) ? _351.shadow_texel_bias.z : _351.shadow_texel_bias.x;
                        float _7555;
                        if (_4995 < 0)
                        {
                            float _5516 = fast::max(_351.lamp_dir_outer[_351.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _7555 = (((fast::max(0.0, (_366.cascade_vp[_4997] * float4(in.v_world_pos, 1.0)).w) * _5504) * 2.0) * sqrt(fast::clamp(1.0 - (_5516 * _5516), 0.0, 1.0))) / _5516;
                        }
                        else
                        {
                            _7555 = _366.world_texel[max(0, _4995)];
                        }
                        float4 _5563 = _366.cascade_vp[_4997] * float4(in.v_world_pos + (_2748 * ((_7555 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2748, _351.sun_dir_and_intensity.xyz) * dot(_2748, _351.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _5466 = _5563;
                        if (_5466.w <= 0.0)
                        {
                            _7573 = 1.0;
                            break;
                        }
                        float3 _5574 = _5563.xyz / float3(_5466.w);
                        float3 _5467 = _5574;
                        float2 _5579 = (_5574.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5579 < float2(0.0)) || any(_5579 > float2(1.0))) || (_5467.z < 0.0)) || (_5467.z > 1.0))
                        {
                            _7573 = 1.0;
                            break;
                        }
                        float4 _5603 = _366.cascade_vp[_4997] * float4(_2742, 0.0);
                        float4 _5469 = _5603;
                        float4 _5610 = _366.cascade_vp[_4997] * float4(_2745, 0.0);
                        float4 _5470 = _5610;
                        float3 _5471 = (_5603.xyz - (_5574 * _5469.w)) * float3(0.5, -0.5, 1.0);
                        float3 _5472 = (_5610.xyz - (_5574 * _5470.w)) * float3(0.5, -0.5, 1.0);
                        float _5637 = (_5471.x * _5472.y) - (_5471.y * _5472.x);
                        float2 _5669 = select(fast::clamp(float2((_5471.z * _5472.y) - (_5471.y * _5472.z), (_5471.x * _5472.z) - (_5471.z * _5472.x)) / float2(_5637), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5637) < 9.9999999600419720025001879548654e-13));
                        float _5686 = (_5467.z - ((_4995 < 0) ? _351.shadow_texel_bias.w : _351.shadow_texel_bias.y)) - dot(abs(_5669), float2(_5504) * 0.550000011920928955078125);
                        float _7562;
                        if ((_366.up_pcss.w > 0.0) && (_4995 <= 0))
                        {
                            float _7557;
                            float _7558;
                            _7558 = 0.0;
                            _7557 = 0.0;
                            float _7739;
                            float _7740;
                            for (int _7556 = 0; _7556 < 16; _7558 = _7740, _7557 = _7739, _7556++)
                            {
                                float _5815 = (float(_7556) * 2.3999631404876708984375) + _4907;
                                float2 _5704 = (float2(cos(_5815), sin(_5815)) * sqrt((float(_7556) + 0.5) * 0.0625)) * (6.0 * _5504);
                                float2 _5707 = _5579 + _5704;
                                float _7568;
                                do
                                {
                                    if (_4995 < 0)
                                    {
                                        _7568 = spot_depth.sample(spot_samp, _5707, level(0.0)).x;
                                        break;
                                    }
                                    float3 _5850 = float3(_5707, float(_4995));
                                    _7568 = sun_depth.sample(sun_samp, _5850.xy, uint(rint(_5850.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_7568 < (_5686 + dot(_5669, _5704)))
                                {
                                    _7740 = _7558 + ((_4995 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7568 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _351.lamp_pos_radius[min(5u, _351.shadow_lamp)].w)))))) : _7568);
                                    _7739 = _7557 + 1.0;
                                }
                                else
                                {
                                    _7740 = _7558;
                                    _7739 = _7557;
                                }
                            }
                            float _7563;
                            if (_7557 > 0.0)
                            {
                                float _5749 = _7558 / _7557;
                                _7563 = fast::clamp(0.800000011920928955078125 + (((_4995 < 0) ? ((_5466.w - _5749) / fast::max(_5749, 0.1500000059604644775390625)) : ((_5467.z - _5749) / length(_4925[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _7563 = 1.7000000476837158203125;
                            }
                            _7562 = _7563;
                        }
                        else
                        {
                            _7562 = 1.7000000476837158203125;
                        }
                        float _7560;
                        _7560 = 0.0;
                        float _5799;
                        for (int _7559 = 0; _7559 < 16; _7560 = _5799, _7559++)
                        {
                            float _5862 = (float(_7559) * 2.3999631404876708984375) + _4907;
                            float2 _5786 = (float2(cos(_5862), sin(_5862)) * sqrt((float(_7559) + 0.5) * 0.0625)) * (_5504 * _7562);
                            float2 _5794 = _5579 + _5786;
                            float _7565;
                            do
                            {
                                if (_4995 < 0)
                                {
                                    _7565 = spot_depth.sample(spot_samp, _5794, level(0.0)).x;
                                    break;
                                }
                                float3 _5897 = float3(_5794, float(_4995));
                                _7565 = sun_depth.sample(sun_samp, _5897.xy, uint(rint(_5897.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _5799 = _7560 + step(_5686 + dot(_5669, _5786), _7565);
                        }
                        _7573 = _7560 * 0.0625;
                        break;
                    } while(false);
                    _7584 = _7573;
                }
                else
                {
                    _7584 = 1.0;
                }
                _7585 = mix(_7554, _7584, _4987);
            }
            else
            {
                _7585 = _7554;
            }
            _7586 = _7585;
            break;
        } while(false);
        _7587 = _7586;
    }
    else
    {
        _7587 = 1.0;
    }
    float _7612;
    if ((_351.flags & 32u) != 0u)
    {
        _7612 = _7587 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _351.inv_screen), level(0.0)).x;
    }
    else
    {
        _7612 = _7587;
    }
    float3 _6149;
    float _5941 = fast::clamp(dot(_2953, _351.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _5945 = fast::max(dot(_2953, _3020), 9.9999997473787516355514526367188e-05);
    float3 _5958 = (_3020 + _351.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_3020 + _351.sun_dir_and_intensity.xyz, _3020 + _351.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _5962 = fast::clamp(dot(_2953, _5958), 0.0, 1.0);
    float _5965 = _3012 * _3012;
    float _5968 = _5965 * _5965;
    float _5978 = (1.0 - (_5962 * _5962)) + ((_5962 * _5962) * _5968);
    do
    {
        float3 _6071 = fast::clamp(_3032, float3(0.0), float3(1.0));
        float _6075 = 1.0 / (1.0 + (0.2877933979034423828125 * _3012));
        float _6080 = _6075 * (1.0 + (0.072488211095333099365234375 * _3012));
        float _6156 = 1.0 - _5945;
        float _6113 = dot(_3020, _351.sun_dir_and_intensity.xyz) - (_5945 * _5941);
        float _6177 = 1.0 - _5941;
        _6149 = (((_6071 * _6075) * (1.0 + (_3012 * ((_6113 > 0.0) ? (_6113 / fast::max(fast::max(_5945, _5941), 9.9999999747524270787835121154785e-07)) : _6113)))) + ((((((_6071 * _6071) * _6080) / fast::max(float3(1.0) - (_6071 * (1.0 - _6080)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_6075 * (1.0 + ((_3012 * _6156) * (0.057108528912067413330078125 + (_6156 * (0.4918818771839141845703125 + (_6156 * ((-0.332181453704833984375) + (_6156 * 0.071442998945713043212890625))))))))))) * (1.0 - (_6075 * (1.0 + ((_3012 * _6177) * (0.057108528912067413330078125 + (_6177 * (0.4918818771839141845703125 + (_6177 * ((-0.332181453704833984375) + (_6177 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _6080, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _3216 = ((((((float3(1.0) - _3082) * _6149) + (((_3028 + ((float3(1.0) - _3028) * powr(1.0 - fast::clamp(dot(_3020, _5958), 0.0, 1.0), 5.0))) * ((_5968 / ((3.1415927410125732421875 * _5978) * _5978)) * (0.5 / fast::max((_5941 * sqrt(((_5945 * _5945) * (1.0 - _5968)) + _5968)) + (_5945 * sqrt(((_5941 * _5941) * (1.0 - _5968)) + _5968)), 9.9999999747524270787835121154785e-07)))) * _3055)) * _5941) * _351.sun_color.xyz) * _351.sun_dir_and_intensity.w) * (_7612 * mix(1.0, fast::clamp((fast::clamp(dot(_2953, _351.sun_dir_and_intensity.xyz), 0.0, 1.0) + ((2.0 * _7590) * _7590)) - 1.0, 0.0, 1.0), 0.75));
    float3 _7649;
    if ((_351.flags & 8u) != 0u)
    {
        float3 _7650;
        _7650 = _3216;
        float3 _3260;
        for (uint _7615 = 0u; _7615 < min(6u, _351.lamp_count); _7650 = _3260, _7615++)
        {
            float3 _6217 = _351.lamp_pos_radius[_7615].xyz - in.v_world_pos;
            float _6221 = fast::max(dot(_6217, _6217), 9.9999999747524270787835121154785e-07);
            float3 _6225 = _6217 * rsqrt(_6221);
            float _6234 = _6221 / fast::max(_351.lamp_pos_radius[_7615].w * _351.lamp_pos_radius[_7615].w, 9.9999999747524270787835121154785e-07);
            float _6239 = fast::clamp(1.0 - (_6234 * _6234), 0.0, 1.0);
            float _6245 = (_6239 * _6239) / fast::max(_6221, 0.00999999977648258209228515625);
            float _7681;
            if (_351.lamp_inner_spot[_7615].y > 0.5)
            {
                float _6271 = _6245 * smoothstep(_351.lamp_dir_outer[_7615].w, fast::max(_351.lamp_dir_outer[_7615].w + 9.9999997473787516355514526367188e-06, _351.lamp_inner_spot[_7615].x), dot(-_6225, _351.lamp_dir_outer[_7615].xyz));
                float _7682;
                if (_7615 == _351.shadow_lamp)
                {
                    float _7671;
                    do
                    {
                        float _6348 = fast::max(_351.lamp_dir_outer[_351.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _6395 = _351.spot_light_vp * float4(in.v_world_pos + (_2748 * ((((((fast::max(0.0, (_351.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _351.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_6348 * _6348), 0.0, 1.0))) / _6348) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2748, _6225) * dot(_2748, _6225)), 0.0, 1.0)))), 1.0);
                        float4 _6298 = _6395;
                        if (_6298.w <= 0.0)
                        {
                            _7671 = 1.0;
                            break;
                        }
                        float3 _6406 = _6395.xyz / float3(_6298.w);
                        float3 _6299 = _6406;
                        float2 _6411 = (_6406.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_6411 < float2(0.0)) || any(_6411 > float2(1.0))) || (_6299.z < 0.0)) || (_6299.z > 1.0))
                        {
                            _7671 = 1.0;
                            break;
                        }
                        float4 _6435 = _351.spot_light_vp * float4(_2742, 0.0);
                        float4 _6301 = _6435;
                        float4 _6442 = _351.spot_light_vp * float4(_2745, 0.0);
                        float4 _6302 = _6442;
                        float3 _6303 = (_6435.xyz - (_6406 * _6301.w)) * float3(0.5, -0.5, 1.0);
                        float3 _6304 = (_6442.xyz - (_6406 * _6302.w)) * float3(0.5, -0.5, 1.0);
                        float _6469 = (_6303.x * _6304.y) - (_6303.y * _6304.x);
                        float2 _6501 = select(fast::clamp(float2((_6303.z * _6304.y) - (_6303.y * _6304.z), (_6303.x * _6304.z) - (_6303.z * _6304.x)) / float2(_6469), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6469) < 9.9999999600419720025001879548654e-13));
                        float _6518 = (_6299.z - _351.shadow_texel_bias.w) - dot(abs(_6501), float2(_351.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _7660;
                        if (_366.up_pcss.w > 0.0)
                        {
                            float _7655;
                            float _7656;
                            _7656 = 0.0;
                            _7655 = 0.0;
                            float _7768;
                            float _7769;
                            for (int _7654 = 0; _7654 < 16; _7656 = _7769, _7655 = _7768, _7654++)
                            {
                                float _6672;
                                float _6647 = (float(_7654) * 2.3999631404876708984375) + _4907;
                                float2 _6536 = (float2(cos(_6647), sin(_6647)) * sqrt((float(_7654) + 0.5) * 0.0625)) * (6.0 * _351.shadow_texel_bias.z);
                                do
                                {
                                    _6672 = spot_depth.sample(spot_samp, (_6411 + _6536), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6672 < (_6518 + dot(_6501, _6536)))
                                {
                                    _7769 = _7656 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6672 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _351.lamp_pos_radius[min(5u, _351.shadow_lamp)].w))))));
                                    _7768 = _7655 + 1.0;
                                }
                                else
                                {
                                    _7769 = _7656;
                                    _7768 = _7655;
                                }
                            }
                            float _7661;
                            if (_7655 > 0.0)
                            {
                                float _6581 = _7656 / _7655;
                                _7661 = fast::clamp(0.800000011920928955078125 + (((_6298.w - _6581) / fast::max(_6581, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _7661 = 1.7000000476837158203125;
                            }
                            _7660 = _7661;
                        }
                        else
                        {
                            _7660 = 1.7000000476837158203125;
                        }
                        float _7658;
                        _7658 = 0.0;
                        float _6631;
                        for (int _7657 = 0; _7657 < 16; _7658 = _6631, _7657++)
                        {
                            float _6719;
                            float _6694 = (float(_7657) * 2.3999631404876708984375) + _4907;
                            float2 _6618 = (float2(cos(_6694), sin(_6694)) * sqrt((float(_7657) + 0.5) * 0.0625)) * (_351.shadow_texel_bias.z * _7660);
                            do
                            {
                                _6719 = spot_depth.sample(spot_samp, (_6411 + _6618), level(0.0)).x;
                                break;
                            } while(false);
                            _6631 = _7658 + step(_6518 + dot(_6501, _6618), _6719);
                        }
                        _7671 = _7658 * 0.0625;
                        break;
                    } while(false);
                    _7682 = _6271 * _7671;
                }
                else
                {
                    _7682 = _6271;
                }
                _7681 = _7682;
            }
            else
            {
                _7681 = _6245;
            }
            float3 _6967;
            float _6759 = fast::clamp(dot(_2953, _6225), 0.0, 1.0);
            float _6763 = fast::max(dot(_2953, _3020), 9.9999997473787516355514526367188e-05);
            float3 _6776 = (_3020 + _6225) * rsqrt(fast::max(dot(_3020 + _6225, _3020 + _6225), 9.9999999392252902907785028219223e-09));
            float _6780 = fast::clamp(dot(_2953, _6776), 0.0, 1.0);
            float _6783 = _3012 * _3012;
            float _6786 = _6783 * _6783;
            float _6796 = (1.0 - (_6780 * _6780)) + ((_6780 * _6780) * _6786);
            do
            {
                float3 _6889 = fast::clamp(_3032, float3(0.0), float3(1.0));
                float _6893 = 1.0 / (1.0 + (0.2877933979034423828125 * _3012));
                float _6898 = _6893 * (1.0 + (0.072488211095333099365234375 * _3012));
                float _6974 = 1.0 - _6763;
                float _6931 = dot(_3020, _6225) - (_6763 * _6759);
                float _6995 = 1.0 - _6759;
                _6967 = (((_6889 * _6893) * (1.0 + (_3012 * ((_6931 > 0.0) ? (_6931 / fast::max(fast::max(_6763, _6759), 9.9999999747524270787835121154785e-07)) : _6931)))) + ((((((_6889 * _6889) * _6898) / fast::max(float3(1.0) - (_6889 * (1.0 - _6898)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_6893 * (1.0 + ((_3012 * _6974) * (0.057108528912067413330078125 + (_6974 * (0.4918818771839141845703125 + (_6974 * ((-0.332181453704833984375) + (_6974 * 0.071442998945713043212890625))))))))))) * (1.0 - (_6893 * (1.0 + ((_3012 * _6995) * (0.057108528912067413330078125 + (_6995 * (0.4918818771839141845703125 + (_6995 * ((-0.332181453704833984375) + (_6995 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _6898, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _3260 = _7650 + (((((((float3(1.0) - _3082) * _6967) + (((_3028 + ((float3(1.0) - _3028) * powr(1.0 - fast::clamp(dot(_3020, _6776), 0.0, 1.0), 5.0))) * ((_6786 / ((3.1415927410125732421875 * _6796) * _6796)) * (0.5 / fast::max((_6759 * sqrt(((_6763 * _6763) * (1.0 - _6786)) + _6786)) + (_6763 * sqrt(((_6759 * _6759) * (1.0 - _6786)) + _6786)), 9.9999999747524270787835121154785e-07)))) * _3055)) * _6759) * _351.lamp_color_intensity[_7615].xyz) * _351.lamp_color_intensity[_7615].w) * _7681);
        }
        _7649 = _7650;
    }
    else
    {
        _7649 = _3216;
    }
    float3 _3285 = select(float3(_7590), float3(_7590) / fast::max(float3(1.0) - (fast::clamp(_3032, float3(0.0), float3(1.0)) * (1.0 - _7590)), float3(9.9999997473787516355514526367188e-06)), bool3(_366.features.x > 0.0));
    float _3298 = fast::clamp((powr(fast::max(_3024 + _7590, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _3012) - 1.0)) - 1.0) + _7590, 0.0, 1.0);
    float3 _3302 = reflect(-_3020, _2953);
    float3 _7651;
    if ((_351.flags & 16u) != 0u)
    {
        float3 _7158;
        float3 _2722 = _7623;
        float3 _7100 = ((((_351.sh[0].xyz * 0.2820949852466583251953125) + ((((_351.sh[1].xyz * _2722.y) + (_351.sh[2].xyz * _2722.z)) + (_351.sh[3].xyz * _2722.x)) * 0.48860299587249755859375)) + (((((_351.sh[4].xyz * _2722.x) * _2722.y) + ((_351.sh[5].xyz * _2722.y) * _2722.z)) + ((_351.sh[7].xyz * _2722.x) * _2722.z)) * 1.09254801273345947265625)) + ((_351.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2722.z) * _2722.z) - 1.0))) + ((_351.sh[8].xyz * 0.546274006366729736328125) * ((_2722.x * _2722.x) - (_2722.y * _2722.y)));
        float3 _3327 = (fast::max(float3(0.0), _7100) * _351.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _7122 = fast::clamp(_3032, float3(0.0), float3(1.0));
            float _7126 = 1.0 / (1.0 + (0.2877933979034423828125 * _3012));
            float _7131 = _7126 * (1.0 + (0.072488211095333099365234375 * _3012));
            float _7207 = 1.0 - _3024;
            float _7223 = _7126 * (1.0 + ((_3012 * _7207) * (0.057108528912067413330078125 + (_7207 * (0.4918818771839141845703125 + (_7207 * ((-0.332181453704833984375) + (_7207 * 0.071442998945713043212890625))))))));
            _7158 = (_7122 * _7223) + ((((_7122 * _7122) * _7131) / fast::max(float3(1.0) - (_7122 * (1.0 - _7131)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _7223));
            break;
        } while(false);
        _7651 = (((_3327 * _7158) * (float3(1.0) - _3082)) * _3285) + ((((env_tex.sample(env_samp, _3302, level(_3012 * _351.max_lod)).xyz * _351.ibl_strength) * _3063) + (_3327 * fast::max(float3(0.0), _3082 - _3063))) * _3298);
    }
    else
    {
        float3 _2730 = _7623;
        float3 _2731 = _3302;
        _7651 = ((mix(_351.hemi_ground.xyz, _351.hemi_sky.xyz, float3((_2730.y * 0.5) + 0.5)) * _3032) * _3285) + (((mix(_351.hemi_ground.xyz, _351.hemi_sky.xyz, float3((_2731.y * 0.5) + 0.5)) * (0.25 * _2960)) * (_3028 + ((float3(1.0) - _3028) * powr(1.0 - fast::clamp(_3024, 0.0, 1.0), 5.0)))) * _3298);
    }
    float3 _3375 = _7649 + _7651;
    float3 _2735 = _3018;
    float3 _7652;
    if (((_351.flags & 1u) != 0u) && (_351.fog_color_density.w > 0.0))
    {
        float _7303 = fast::max(_366.forward_falloff.w, 0.0);
        float _7309 = fast::clamp((-_2735.y) * _7303, -40.0, 40.0);
        _7652 = mix((_351.fog_color_density.xyz + (((_351.sun_color.xyz * _351.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_3020, _351.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _3375, float3(exp(((-(_351.fog_color_density.w * exp(fast::clamp((_366.right_base.w - _351.camera_pos.y) * _7303, -40.0, 40.0)))) * length(_3018)) * ((abs(_7309) < 0.001000000047497451305389404296875) ? (1.0 - (_7309 * 0.5)) : ((1.0 - exp(-_7309)) / _7309)))));
    }
    else
    {
        _7652 = _3375;
    }
    out._entryPointOutput = float4(_7652, 1.0);
    return out;
}
