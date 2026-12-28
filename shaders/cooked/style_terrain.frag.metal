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
    float3 _3595 = dfdx(in.v_world_pos);
    float3 _3501 = _3595;
    float3 _3598 = dfdy(in.v_world_pos);
    float3 _3502 = _3598;
    float3 _3601 = fast::normalize(in.v_world_normal);
    float3 _3503 = _3601;
    float2 _3604 = dfdx(in.v_uv);
    float2 _3607 = dfdy(in.v_uv);
    int _3611 = int(_2338.cliff_params.x + 0.5);
    float _3624 = (_3611 < 4) ? smoothstep(_2338.cliff_params.y, _2338.cliff_params.z, 1.0 - fast::clamp(_3503.y, 0.0, 1.0)) : 0.0;
    float3 _9791 = float3(0.0);
    float4 _3630 = fast::max(in.v_splat, float4(0.0));
    float4 _3638 = _3630 * ((1.0 - _3624) / fast::max(dot(_3630, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float4 _3510 = _3638;
    float3 _9888;
    float3 _9889;
    _9889 = float3(0.0);
    _9888 = float3(0.0);
    float3 _3913;
    float3 _10190;
    float3 _10192;
    for (int _9887 = 0; _9887 < 4; _9889 = _10192, _9888 = _10190, _9887++)
    {
        float2 _3651 = in.v_uv * _2338.uv_scales[_9887];
        float2 _3654 = _3604 * _2338.uv_scales[_9887];
        float2 _3657 = _3607 * _2338.uv_scales[_9887];
        float3 _10191;
        do
        {
            if (_3510[_9887] < 0.00200000009499490261077880859375)
            {
                _10192 = _9889;
                _10191 = _9791;
                _10190 = _9888;
                break;
            }
            float3 _10179;
            float3 _10183;
            if (_2338.detail.z > 0.5)
            {
                float2 _4080 = (_3651 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4082 = floor(_4080);
                float2 _4055 = fract(_4080);
                float3 _10171;
                float2 _10172;
                float2 _10173;
                float2 _10174;
                if ((_4055.x + _4055.y) < 1.0)
                {
                    _10174 = _4082 + float2(0.0, 1.0);
                    _10173 = _4082 + float2(1.0, 0.0);
                    _10172 = _4082;
                    _10171 = float3((1.0 - _4055.x) - _4055.y, _4055.x, _4055.y);
                }
                else
                {
                    _10174 = _4082 + float2(1.0, 0.0);
                    _10173 = _4082 + float2(0.0, 1.0);
                    _10172 = _4082 + float2(1.0);
                    _10171 = float3((_4055.x + _4055.y) - 1.0, 1.0 - _4055.x, 1.0 - _4055.y);
                }
                float3 _4133 = powr(fast::max(_10171, float3(9.9999997473787516355514526367188e-05)), float3(_2338.detail.z));
                float3 _4060 = _4133;
                _4060 = _4133 / float3(fast::max((_4060.x + _4060.y) + _4060.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4149 = spvUnsafeArray<float2, 3>({ _10172, _10173, _10174 });
                spvUnsafeArray<float2, 3> _4061 = _4149;
                spvUnsafeArray<float, 3> _4156 = spvUnsafeArray<float, 3>({ _4060.x, _4060.y, _4060.z });
                spvUnsafeArray<float, 3> _4062 = _4156;
                float _4158 = fast::clamp(_2338.detail.w, 0.0, 1.0);
                float3 _10176;
                float3 _10177;
                float3 _10178;
                _10178 = float3(0.0);
                _10177 = float3(0.0);
                _10176 = float3(0.0);
                float3 _4215;
                float3 _4229;
                float3 _4272;
                for (int _10175 = 0; _10175 < 3; _10178 = _4272, _10177 = _4229, _10176 = _4215, _10175++)
                {
                    float2 _4288 = fract(sin(float2(dot(_4061[_10175], float2(127.09999847412109375, 311.70001220703125)), dot(_4061[_10175], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4065 = _4288;
                    float _4172 = (_4065.x * 6.283185482025146484375) * _4158;
                    float _4174 = cos(_4172);
                    float _4176 = sin(_4172);
                    float2x2 _4184 = float2x2(float2(_4174, -_4176), float2(_4176, _4174));
                    float2 _4192 = _3654 * _4184;
                    float2 _4195 = _3657 * _4184;
                    float3 _4201 = float3((_3651 * _4184) + _4288, float(_9887));
                    _4215 = _10176 + (albedo_array.sample(albedo_samp, _4201.xy, uint(rint(_4201.z)), gradient2d(_4192, _4195)).xyz * _4062[_10175]);
                    _4229 = _10177 + (orm_array.sample(orm_samp, _4201.xy, uint(rint(_4201.z)), gradient2d(_4192, _4195)).xyz * _4062[_10175]);
                    float3 _4075 = (normal_array.sample(normal_samp, _4201.xy, uint(rint(_4201.z)), gradient2d(_4192, _4195)).xyz * 2.0) - float3(1.0);
                    _4272 = _10178 + (float3((_4174 * _4075.x) + (_4176 * _4075.y), ((-_4176) * _4075.x) + (_4174 * _4075.y), _4075.z) * _4062[_10175]);
                }
                _3913 = _10178;
                _10183 = _10177;
                _10179 = _10176;
            }
            else
            {
                float3 _3952 = float3(_3651, float(_9887));
                _3913 = (normal_array.sample(normal_samp, _3952.xy, uint(rint(_3952.z)), gradient2d(_3654, _3657)).xyz * 2.0) - float3(1.0);
                _10183 = orm_array.sample(orm_samp, _3952.xy, uint(rint(_3952.z)), gradient2d(_3654, _3657)).xyz;
                _10179 = albedo_array.sample(albedo_samp, _3952.xy, uint(rint(_3952.z)), gradient2d(_3654, _3657)).xyz;
            }
            float3 _4002 = _3913;
            float2 _4004 = _4002.xy * _2338.detail.x;
            _3913.x = _4004.x;
            _3913.y = _4004.y;
            float3 _4016 = _3913;
            float2 _4018 = _4016.xy + float2(_3601.x, dot(_3601, float3(0.0, 0.0, -1.0)));
            _3913.x = _4018.x;
            _3913.y = _4018.y;
            _3913.z *= abs(_3601.y);
            _10192 = _9889 + ((_2338.tints[_9887].xyz * _3510[_9887]) * _10179);
            _10191 = _9791 + (_10183 * _3510[_9887]);
            _10190 = _9888 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _3913.x) + (float3(0.0, 0.0, -1.0) * _3913.y)) + (float3(0.0, 1.0, 0.0) * _3913.z)) * _3510[_9887]);
            break;
        } while(false);
        _9791 = _10191;
    }
    float3 _9956;
    float3 _9957;
    if (_3624 > 0.0)
    {
        float3 _3674 = powr(abs(_3601), float3(4.0));
        float3 _3523 = _3674;
        _3523 = _3674 * (_3624 / ((_3523.x + _3523.y) + _3523.z));
        float _3692 = (_3503.x < 0.0) ? (-1.0) : 1.0;
        float _3696 = (_3503.z < 0.0) ? (-1.0) : 1.0;
        float2 _3707 = float2((-_3692) * in.v_world_pos.z, -in.v_world_pos.y) * _2338.cliff_params.w;
        float2 _3718 = float2((-_3692) * _3501.z, -_3501.y) * _2338.cliff_params.w;
        float2 _3729 = float2((-_3692) * _3502.z, -_3502.y) * _2338.cliff_params.w;
        float3 _3732 = float3(0.0, 0.0, -_3692);
        float3 _3734 = float3(_3692, 0.0, 0.0);
        float3 _9909;
        float3 _9910;
        float3 _9911;
        do
        {
            if (_3523.x < 0.00200000009499490261077880859375)
            {
                _9911 = _9889;
                _9910 = _9791;
                _9909 = _9888;
                break;
            }
            float3 _4292;
            float3 _9898;
            float3 _9902;
            if (_2338.detail.z > 0.5)
            {
                float2 _4459 = (_3707 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4461 = floor(_4459);
                float2 _4434 = fract(_4459);
                float3 _9890;
                float2 _9891;
                float2 _9892;
                float2 _9893;
                if ((_4434.x + _4434.y) < 1.0)
                {
                    _9893 = _4461 + float2(0.0, 1.0);
                    _9892 = _4461 + float2(1.0, 0.0);
                    _9891 = _4461;
                    _9890 = float3((1.0 - _4434.x) - _4434.y, _4434.x, _4434.y);
                }
                else
                {
                    _9893 = _4461 + float2(1.0, 0.0);
                    _9892 = _4461 + float2(0.0, 1.0);
                    _9891 = _4461 + float2(1.0);
                    _9890 = float3((_4434.x + _4434.y) - 1.0, 1.0 - _4434.x, 1.0 - _4434.y);
                }
                float3 _4512 = powr(fast::max(_9890, float3(9.9999997473787516355514526367188e-05)), float3(_2338.detail.z));
                float3 _4439 = _4512;
                _4439 = _4512 / float3(fast::max((_4439.x + _4439.y) + _4439.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4528 = spvUnsafeArray<float2, 3>({ _9891, _9892, _9893 });
                spvUnsafeArray<float2, 3> _4440 = _4528;
                spvUnsafeArray<float, 3> _4535 = spvUnsafeArray<float, 3>({ _4439.x, _4439.y, _4439.z });
                spvUnsafeArray<float, 3> _4441 = _4535;
                float _4537 = fast::clamp(_2338.detail.w, 0.0, 1.0);
                float3 _9895;
                float3 _9896;
                float3 _9897;
                _9897 = float3(0.0);
                _9896 = float3(0.0);
                _9895 = float3(0.0);
                float3 _4594;
                float3 _4608;
                float3 _4651;
                for (int _9894 = 0; _9894 < 3; _9897 = _4651, _9896 = _4608, _9895 = _4594, _9894++)
                {
                    float2 _4667 = fract(sin(float2(dot(_4440[_9894], float2(127.09999847412109375, 311.70001220703125)), dot(_4440[_9894], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4444 = _4667;
                    float _4551 = (_4444.x * 6.283185482025146484375) * _4537;
                    float _4553 = cos(_4551);
                    float _4555 = sin(_4551);
                    float2x2 _4563 = float2x2(float2(_4553, -_4555), float2(_4555, _4553));
                    float2 _4571 = _3718 * _4563;
                    float2 _4574 = _3729 * _4563;
                    float3 _4580 = float3((_3707 * _4563) + _4667, float(_3611));
                    _4594 = _9895 + (albedo_array.sample(albedo_samp, _4580.xy, uint(rint(_4580.z)), gradient2d(_4571, _4574)).xyz * _4441[_9894]);
                    _4608 = _9896 + (orm_array.sample(orm_samp, _4580.xy, uint(rint(_4580.z)), gradient2d(_4571, _4574)).xyz * _4441[_9894]);
                    float3 _4454 = (normal_array.sample(normal_samp, _4580.xy, uint(rint(_4580.z)), gradient2d(_4571, _4574)).xyz * 2.0) - float3(1.0);
                    _4651 = _9897 + (float3((_4553 * _4454.x) + (_4555 * _4454.y), ((-_4555) * _4454.x) + (_4553 * _4454.y), _4454.z) * _4441[_9894]);
                }
                _4292 = _9897;
                _9902 = _9896;
                _9898 = _9895;
            }
            else
            {
                float3 _4331 = float3(_3707, float(_3611));
                _4292 = (normal_array.sample(normal_samp, _4331.xy, uint(rint(_4331.z)), gradient2d(_3718, _3729)).xyz * 2.0) - float3(1.0);
                _9902 = orm_array.sample(orm_samp, _4331.xy, uint(rint(_4331.z)), gradient2d(_3718, _3729)).xyz;
                _9898 = albedo_array.sample(albedo_samp, _4331.xy, uint(rint(_4331.z)), gradient2d(_3718, _3729)).xyz;
            }
            float3 _4381 = _4292;
            float2 _4383 = _4381.xy * _2338.detail.x;
            _4292.x = _4383.x;
            _4292.y = _4383.y;
            float3 _4395 = _4292;
            float2 _4397 = _4395.xy + float2(dot(_3601, _3732), _3601.y);
            _4292.x = _4397.x;
            _4292.y = _4397.y;
            _4292.z *= abs(dot(_3601, _3734));
            _9911 = _9889 + ((_2338.tints[_3611].xyz * _3523.x) * _9898);
            _9910 = _9791 + (_9902 * _3523.x);
            _9909 = _9888 + (fast::normalize(((_3732 * _4292.x) + (float3(0.0, 1.0, 0.0) * _4292.y)) + (_3734 * _4292.z)) * _3523.x);
            break;
        } while(false);
        _9791 = _9910;
        float2 _3751 = float2(_3696 * in.v_world_pos.x, -in.v_world_pos.y) * _2338.cliff_params.w;
        float2 _3761 = float2(_3696 * _3501.x, -_3501.y) * _2338.cliff_params.w;
        float2 _3771 = float2(_3696 * _3502.x, -_3502.y) * _2338.cliff_params.w;
        float3 _3773 = float3(_3696, 0.0, 0.0);
        float3 _3775 = float3(0.0, 0.0, _3696);
        float3 _9931;
        float3 _9932;
        float3 _9933;
        do
        {
            if (_3523.z < 0.00200000009499490261077880859375)
            {
                _9933 = _9911;
                _9932 = _9910;
                _9931 = _9909;
                break;
            }
            float3 _4671;
            float3 _9920;
            float3 _9924;
            if (_2338.detail.z > 0.5)
            {
                float2 _4838 = (_3751 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4840 = floor(_4838);
                float2 _4813 = fract(_4838);
                float3 _9912;
                float2 _9913;
                float2 _9914;
                float2 _9915;
                if ((_4813.x + _4813.y) < 1.0)
                {
                    _9915 = _4840 + float2(0.0, 1.0);
                    _9914 = _4840 + float2(1.0, 0.0);
                    _9913 = _4840;
                    _9912 = float3((1.0 - _4813.x) - _4813.y, _4813.x, _4813.y);
                }
                else
                {
                    _9915 = _4840 + float2(1.0, 0.0);
                    _9914 = _4840 + float2(0.0, 1.0);
                    _9913 = _4840 + float2(1.0);
                    _9912 = float3((_4813.x + _4813.y) - 1.0, 1.0 - _4813.x, 1.0 - _4813.y);
                }
                float3 _4891 = powr(fast::max(_9912, float3(9.9999997473787516355514526367188e-05)), float3(_2338.detail.z));
                float3 _4818 = _4891;
                _4818 = _4891 / float3(fast::max((_4818.x + _4818.y) + _4818.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4907 = spvUnsafeArray<float2, 3>({ _9913, _9914, _9915 });
                spvUnsafeArray<float2, 3> _4819 = _4907;
                spvUnsafeArray<float, 3> _4914 = spvUnsafeArray<float, 3>({ _4818.x, _4818.y, _4818.z });
                spvUnsafeArray<float, 3> _4820 = _4914;
                float _4916 = fast::clamp(_2338.detail.w, 0.0, 1.0);
                float3 _9917;
                float3 _9918;
                float3 _9919;
                _9919 = float3(0.0);
                _9918 = float3(0.0);
                _9917 = float3(0.0);
                float3 _4973;
                float3 _4987;
                float3 _5030;
                for (int _9916 = 0; _9916 < 3; _9919 = _5030, _9918 = _4987, _9917 = _4973, _9916++)
                {
                    float2 _5046 = fract(sin(float2(dot(_4819[_9916], float2(127.09999847412109375, 311.70001220703125)), dot(_4819[_9916], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4823 = _5046;
                    float _4930 = (_4823.x * 6.283185482025146484375) * _4916;
                    float _4932 = cos(_4930);
                    float _4934 = sin(_4930);
                    float2x2 _4942 = float2x2(float2(_4932, -_4934), float2(_4934, _4932));
                    float2 _4950 = _3761 * _4942;
                    float2 _4953 = _3771 * _4942;
                    float3 _4959 = float3((_3751 * _4942) + _5046, float(_3611));
                    _4973 = _9917 + (albedo_array.sample(albedo_samp, _4959.xy, uint(rint(_4959.z)), gradient2d(_4950, _4953)).xyz * _4820[_9916]);
                    _4987 = _9918 + (orm_array.sample(orm_samp, _4959.xy, uint(rint(_4959.z)), gradient2d(_4950, _4953)).xyz * _4820[_9916]);
                    float3 _4833 = (normal_array.sample(normal_samp, _4959.xy, uint(rint(_4959.z)), gradient2d(_4950, _4953)).xyz * 2.0) - float3(1.0);
                    _5030 = _9919 + (float3((_4932 * _4833.x) + (_4934 * _4833.y), ((-_4934) * _4833.x) + (_4932 * _4833.y), _4833.z) * _4820[_9916]);
                }
                _4671 = _9919;
                _9924 = _9918;
                _9920 = _9917;
            }
            else
            {
                float3 _4710 = float3(_3751, float(_3611));
                _4671 = (normal_array.sample(normal_samp, _4710.xy, uint(rint(_4710.z)), gradient2d(_3761, _3771)).xyz * 2.0) - float3(1.0);
                _9924 = orm_array.sample(orm_samp, _4710.xy, uint(rint(_4710.z)), gradient2d(_3761, _3771)).xyz;
                _9920 = albedo_array.sample(albedo_samp, _4710.xy, uint(rint(_4710.z)), gradient2d(_3761, _3771)).xyz;
            }
            float3 _4760 = _4671;
            float2 _4762 = _4760.xy * _2338.detail.x;
            _4671.x = _4762.x;
            _4671.y = _4762.y;
            float3 _4774 = _4671;
            float2 _4776 = _4774.xy + float2(dot(_3601, _3773), _3601.y);
            _4671.x = _4776.x;
            _4671.y = _4776.y;
            _4671.z *= abs(dot(_3601, _3775));
            _9933 = _9911 + ((_2338.tints[_3611].xyz * _3523.z) * _9920);
            _9932 = _9910 + (_9924 * _3523.z);
            _9931 = _9909 + (fast::normalize(((_3773 * _4671.x) + (float3(0.0, 1.0, 0.0) * _4671.y)) + (_3775 * _4671.z)) * _3523.z);
            break;
        } while(false);
        _9791 = _9932;
        float2 _3787 = in.v_world_pos.xz * _2338.cliff_params.w;
        float2 _3791 = _3595.xz * _2338.cliff_params.w;
        float2 _3795 = _3598.xz * _2338.cliff_params.w;
        float3 _9953;
        float3 _9954;
        float3 _9955;
        do
        {
            if (_3523.y < 0.00200000009499490261077880859375)
            {
                _9955 = _9933;
                _9954 = _9932;
                _9953 = _9931;
                break;
            }
            float3 _5050;
            float3 _9942;
            float3 _9946;
            if (_2338.detail.z > 0.5)
            {
                float2 _5217 = (_3787 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5219 = floor(_5217);
                float2 _5192 = fract(_5217);
                float3 _9934;
                float2 _9935;
                float2 _9936;
                float2 _9937;
                if ((_5192.x + _5192.y) < 1.0)
                {
                    _9937 = _5219 + float2(0.0, 1.0);
                    _9936 = _5219 + float2(1.0, 0.0);
                    _9935 = _5219;
                    _9934 = float3((1.0 - _5192.x) - _5192.y, _5192.x, _5192.y);
                }
                else
                {
                    _9937 = _5219 + float2(1.0, 0.0);
                    _9936 = _5219 + float2(0.0, 1.0);
                    _9935 = _5219 + float2(1.0);
                    _9934 = float3((_5192.x + _5192.y) - 1.0, 1.0 - _5192.x, 1.0 - _5192.y);
                }
                float3 _5270 = powr(fast::max(_9934, float3(9.9999997473787516355514526367188e-05)), float3(_2338.detail.z));
                float3 _5197 = _5270;
                _5197 = _5270 / float3(fast::max((_5197.x + _5197.y) + _5197.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5286 = spvUnsafeArray<float2, 3>({ _9935, _9936, _9937 });
                spvUnsafeArray<float2, 3> _5198 = _5286;
                spvUnsafeArray<float, 3> _5293 = spvUnsafeArray<float, 3>({ _5197.x, _5197.y, _5197.z });
                spvUnsafeArray<float, 3> _5199 = _5293;
                float _5295 = fast::clamp(_2338.detail.w, 0.0, 1.0);
                float3 _9939;
                float3 _9940;
                float3 _9941;
                _9941 = float3(0.0);
                _9940 = float3(0.0);
                _9939 = float3(0.0);
                float3 _5352;
                float3 _5366;
                float3 _5409;
                for (int _9938 = 0; _9938 < 3; _9941 = _5409, _9940 = _5366, _9939 = _5352, _9938++)
                {
                    float2 _5425 = fract(sin(float2(dot(_5198[_9938], float2(127.09999847412109375, 311.70001220703125)), dot(_5198[_9938], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5202 = _5425;
                    float _5309 = (_5202.x * 6.283185482025146484375) * _5295;
                    float _5311 = cos(_5309);
                    float _5313 = sin(_5309);
                    float2x2 _5321 = float2x2(float2(_5311, -_5313), float2(_5313, _5311));
                    float2 _5329 = _3791 * _5321;
                    float2 _5332 = _3795 * _5321;
                    float3 _5338 = float3((_3787 * _5321) + _5425, float(_3611));
                    _5352 = _9939 + (albedo_array.sample(albedo_samp, _5338.xy, uint(rint(_5338.z)), gradient2d(_5329, _5332)).xyz * _5199[_9938]);
                    _5366 = _9940 + (orm_array.sample(orm_samp, _5338.xy, uint(rint(_5338.z)), gradient2d(_5329, _5332)).xyz * _5199[_9938]);
                    float3 _5212 = (normal_array.sample(normal_samp, _5338.xy, uint(rint(_5338.z)), gradient2d(_5329, _5332)).xyz * 2.0) - float3(1.0);
                    _5409 = _9941 + (float3((_5311 * _5212.x) + (_5313 * _5212.y), ((-_5313) * _5212.x) + (_5311 * _5212.y), _5212.z) * _5199[_9938]);
                }
                _5050 = _9941;
                _9946 = _9940;
                _9942 = _9939;
            }
            else
            {
                float3 _5089 = float3(_3787, float(_3611));
                _5050 = (normal_array.sample(normal_samp, _5089.xy, uint(rint(_5089.z)), gradient2d(_3791, _3795)).xyz * 2.0) - float3(1.0);
                _9946 = orm_array.sample(orm_samp, _5089.xy, uint(rint(_5089.z)), gradient2d(_3791, _3795)).xyz;
                _9942 = albedo_array.sample(albedo_samp, _5089.xy, uint(rint(_5089.z)), gradient2d(_3791, _3795)).xyz;
            }
            float3 _5139 = _5050;
            float2 _5141 = _5139.xy * _2338.detail.x;
            _5050.x = _5141.x;
            _5050.y = _5141.y;
            float3 _5153 = _5050;
            float2 _5155 = _5153.xy + float2(_3601.x, dot(_3601, float3(0.0, 0.0, -1.0)));
            _5050.x = _5155.x;
            _5050.y = _5155.y;
            _5050.z *= abs(_3601.y);
            _9955 = _9933 + ((_2338.tints[_3611].xyz * _3523.y) * _9942);
            _9954 = _9932 + (_9946 * _3523.y);
            _9953 = _9931 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _5050.x) + (float3(0.0, 0.0, -1.0) * _5050.y)) + (float3(0.0, 1.0, 0.0) * _5050.z)) * _3523.y);
            break;
        } while(false);
        _9791 = _9954;
        _9957 = _9955;
        _9956 = _9953;
    }
    else
    {
        _9957 = _9889;
        _9956 = _9888;
    }
    float3 _3806 = fast::normalize(_9956);
    float _3813 = fast::clamp(_9791.z, 0.0, 1.0);
    float _9958;
    float _9959;
    float3 _9960;
    if (_2338.wet_params.w > 0.5)
    {
        float _3826 = smoothstep(0.0, fast::max(_2338.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _2338.wet_params.x);
        float _3827 = 1.0 - _3826;
        _9960 = _9957 * mix(1.0, 0.680000007152557373046875, _3827);
        _9959 = _3826;
        _9958 = _9791.y * mix(1.0, _2338.wet_params.z, _3827);
    }
    else
    {
        _9960 = _9957;
        _9959 = 1.0;
        _9958 = _9791.y;
    }
    float _3842 = fast::clamp(_9958, 0.04500000178813934326171875, 1.0);
    float3 _10006;
    float3 _10007;
    float _10008;
    float _10009;
    if (any(_287.weather.xyz > float3(0.0)) && (_9959 > 0.0))
    {
        float4 _3865 = float4(_2338.tints[0].w, _2338.tints[1].w, _2338.tints[2].w, _2338.tints[3].w);
        float4 _3566 = _3865;
        float3 _3569 = _3601;
        float _5454 = fast::max(_287.weather.x, 0.85000002384185791015625 * _287.weather.y) * _9959;
        float3 _9979;
        float _9986;
        float3 _9996;
        if ((_5454 > 0.0) && (_3569.y > 0.0))
        {
            float _5477 = (((_5454 * smoothstep(0.0, 0.64999997615814208984375, _3569.y)) * fast::clamp(dot(_3638, _3865) + (_3624 * _3566[min(_3611, 3)]), 0.0, 1.0)) * (1.0 - _3813)) * fast::clamp((_3842 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _5486 = mix(_3842, 0.119999997317790985107421875, 0.7799999713897705078125 * _5477);
            float _9987;
            float3 _9997;
            if (((_3569.y > 0.85000002384185791015625) && (_5454 > 0.449999988079071044921875)) && (_3813 < 1.0))
            {
                float2 _5499 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _5645 = floor(_5499);
                float2 _5647 = fract(_5499);
                float2 _5633 = (_5647 * _5647) * (float2(3.0) - (_5647 * 2.0));
                float3 _5686 = fract(_5645.xyx * 0.103100001811981201171875);
                float3 _5680 = _5686 + float3(dot(_5686, _5686.yzx + float3(33.3300018310546875)));
                float3 _5711 = fract((_5645 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _5705 = _5711 + float3(dot(_5711, _5711.yzx + float3(33.3300018310546875)));
                float3 _5736 = fract((_5645 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _5730 = _5736 + float3(dot(_5736, _5736.yzx + float3(33.3300018310546875)));
                float3 _5761 = fract((_5645 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _5755 = _5761 + float3(dot(_5761, _5761.yzx + float3(33.3300018310546875)));
                float2 _5506 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _5794 = floor(_5506);
                float2 _5796 = fract(_5506);
                float2 _5782 = (_5796 * _5796) * (float2(3.0) - (_5796 * 2.0));
                float3 _5835 = fract(_5794.xyx * 0.103100001811981201171875);
                float3 _5829 = _5835 + float3(dot(_5835, _5835.yzx + float3(33.3300018310546875)));
                float3 _5860 = fract((_5794 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _5854 = _5860 + float3(dot(_5860, _5860.yzx + float3(33.3300018310546875)));
                float3 _5885 = fract((_5794 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _5879 = _5885 + float3(dot(_5885, _5885.yzx + float3(33.3300018310546875)));
                float3 _5910 = fract((_5794 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _5904 = _5910 + float3(dot(_5910, _5910.yzx + float3(33.3300018310546875)));
                float _5509 = (0.7200000286102294921875 * mix(mix(fract((_5680.x + _5680.y) * _5680.z), fract((_5705.x + _5705.y) * _5705.z), _5633.x), mix(fract((_5730.x + _5730.y) * _5730.z), fract((_5755.x + _5755.y) * _5755.z), _5633.x), _5633.y)) + (0.2800000011920928955078125 * mix(mix(fract((_5829.x + _5829.y) * _5829.z), fract((_5854.x + _5854.y) * _5854.z), _5782.x), mix(fract((_5879.x + _5879.y) * _5879.z), fract((_5904.x + _5904.y) * _5904.z), _5782.x), _5782.y));
                float _5524 = ((1.0 - _3813) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _3569.y)) * smoothstep(_5509, _5509 + 0.12999999523162841796875, (_5454 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _9988;
                float3 _9998;
                if (_5524 > 0.0)
                {
                    float2 _9966;
                    do
                    {
                        float _5956 = _287.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_3595), length(_3598))));
                        if (_5956 <= 0.0)
                        {
                            _9966 = float2(0.0);
                            break;
                        }
                        float2 _5965 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _5934 = fast::clamp(float4(_287.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _6103 = fract(floor(_5965).xyx * 0.103100001811981201171875);
                        float3 _6097 = _6103 + float3(dot(_6103, _6103.yzx + float3(33.3300018310546875)));
                        float _6121 = fract((_6097.x + _6097.y) * _6097.z);
                        float2 _6060 = (fract(_5965) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6121) - float2(0.5)) * 0.180000007152557373046875);
                        float _6062 = length(_6060);
                        float _6066 = fract((_287.sun_color.w * 1.5499999523162841796875) + _6121);
                        float _6070 = _6062 - (0.310000002384185791015625 * _6066);
                        float _6075 = fast::clamp(1.0 - (abs(_6070) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _6096 = _6060 * (((_5934.x * (((smoothstep(0.0, 0.07999999821186065673828125, _6066) * (1.0 - _6066)) * _6075) * _6075)) * sin(_6070 * 84.0)) / fast::max(_6062, 0.001000000047497451305389404296875));
                        float2 _9963;
                        if (_5934.y > 0.0)
                        {
                            float2 _5985 = (_5965 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _6192 = fract(floor(_5985).xyx * 0.103100001811981201171875);
                            float3 _6186 = _6192 + float3(dot(_6192, _6192.yzx + float3(33.3300018310546875)));
                            float _6210 = fract((_6186.x + _6186.y) * _6186.z);
                            float2 _6149 = (fract(_5985) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6210) - float2(0.5)) * 0.180000007152557373046875);
                            float _6151 = length(_6149);
                            float _6155 = fract(((_287.sun_color.w * 1.4414999485015869140625) + 0.25) + _6210);
                            float _6159 = _6151 - (0.310000002384185791015625 * _6155);
                            float _6164 = fast::clamp(1.0 - (abs(_6159) * 10.5263156890869140625), 0.0, 1.0);
                            _9963 = _6096 + (_6149 * (((_5934.y * (((smoothstep(0.0, 0.07999999821186065673828125, _6155) * (1.0 - _6155)) * _6164) * _6164)) * sin(_6159 * 84.0)) / fast::max(_6151, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9963 = _6096;
                        }
                        float2 _9964;
                        if (_5934.z > 0.0)
                        {
                            float2 _6001 = (_5965 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _6281 = fract(floor(_6001).xyx * 0.103100001811981201171875);
                            float3 _6275 = _6281 + float3(dot(_6281, _6281.yzx + float3(33.3300018310546875)));
                            float _6299 = fract((_6275.x + _6275.y) * _6275.z);
                            float2 _6238 = (fract(_6001) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6299) - float2(0.5)) * 0.180000007152557373046875);
                            float _6240 = length(_6238);
                            float _6244 = fract(((_287.sun_color.w * 1.65850007534027099609375) + 0.5) + _6299);
                            float _6248 = _6240 - (0.310000002384185791015625 * _6244);
                            float _6253 = fast::clamp(1.0 - (abs(_6248) * 10.5263156890869140625), 0.0, 1.0);
                            _9964 = _9963 + (_6238 * (((_5934.z * (((smoothstep(0.0, 0.07999999821186065673828125, _6244) * (1.0 - _6244)) * _6253) * _6253)) * sin(_6248 * 84.0)) / fast::max(_6240, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9964 = _9963;
                        }
                        float2 _9965;
                        if (_5934.w > 0.0)
                        {
                            float2 _6017 = (_5965 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _6370 = fract(floor(_6017).xyx * 0.103100001811981201171875);
                            float3 _6364 = _6370 + float3(dot(_6370, _6370.yzx + float3(33.3300018310546875)));
                            float _6388 = fract((_6364.x + _6364.y) * _6364.z);
                            float2 _6327 = (fract(_6017) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6388) - float2(0.5)) * 0.180000007152557373046875);
                            float _6329 = length(_6327);
                            float _6333 = fract(((_287.sun_color.w * 1.3329999446868896484375) + 0.75) + _6388);
                            float _6337 = _6329 - (0.310000002384185791015625 * _6333);
                            float _6342 = fast::clamp(1.0 - (abs(_6337) * 10.5263156890869140625), 0.0, 1.0);
                            _9965 = _9964 + (_6327 * (((_5934.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6333) * (1.0 - _6333)) * _6342) * _6342)) * sin(_6337 * 84.0)) / fast::max(_6329, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9965 = _9964;
                        }
                        _9966 = _9965 * (0.3400000035762786865234375 * _5956);
                        break;
                    } while(false);
                    float2 _5434 = _9966;
                    _9998 = fast::normalize(mix(_3806, fast::normalize(float3(_5434.x, 1.0, _5434.y)), float3(_5524)));
                    _9988 = mix(_5486, 0.064999997615814208984375 + (0.07500000298023223876953125 * _287.weather.y), _5524);
                }
                else
                {
                    _9998 = _3806;
                    _9988 = _5486;
                }
                _9997 = _9998;
                _9987 = _9988;
            }
            else
            {
                _9997 = _3806;
                _9987 = _5486;
            }
            _9996 = _9997;
            _9986 = _9987;
            _9979 = _9960 * (1.0 - (0.800000011920928955078125 * _5477));
        }
        else
        {
            _9996 = _3806;
            _9986 = _3842;
            _9979 = _9960;
        }
        float3 _10002;
        float _10003;
        float _10004;
        float3 _10005;
        if ((_287.weather.z > 0.0) && (_3569.y >= 0.0))
        {
            float2 _5573 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _5575 = _5573 * 1.60000002384185791015625;
            float2 _6403 = floor(_5575);
            float2 _6405 = fract(_5575);
            float2 _6391 = (_6405 * _6405) * (float2(3.0) - (_6405 * 2.0));
            float3 _6444 = fract(_6403.xyx * 0.103100001811981201171875);
            float3 _6438 = _6444 + float3(dot(_6444, _6444.yzx + float3(33.3300018310546875)));
            float3 _6469 = fract((_6403 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6463 = _6469 + float3(dot(_6469, _6469.yzx + float3(33.3300018310546875)));
            float3 _6494 = fract((_6403 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6488 = _6494 + float3(dot(_6494, _6494.yzx + float3(33.3300018310546875)));
            float3 _6519 = fract((_6403 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _6513 = _6519 + float3(dot(_6519, _6519.yzx + float3(33.3300018310546875)));
            float2 _5579 = _5573 * 7.5;
            float2 _6552 = floor(_5579);
            float2 _6554 = fract(_5579);
            float2 _6540 = (_6554 * _6554) * (float2(3.0) - (_6554 * 2.0));
            float3 _6593 = fract(_6552.xyx * 0.103100001811981201171875);
            float3 _6587 = _6593 + float3(dot(_6593, _6593.yzx + float3(33.3300018310546875)));
            float3 _6618 = fract((_6552 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6612 = _6618 + float3(dot(_6618, _6618.yzx + float3(33.3300018310546875)));
            float3 _6643 = fract((_6552 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6637 = _6643 + float3(dot(_6643, _6643.yzx + float3(33.3300018310546875)));
            float3 _6668 = fract((_6552 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _6662 = _6668 + float3(dot(_6668, _6668.yzx + float3(33.3300018310546875)));
            float _5587 = ((0.7200000286102294921875 * mix(mix(fract((_6438.x + _6438.y) * _6438.z), fract((_6463.x + _6463.y) * _6463.z), _6391.x), mix(fract((_6488.x + _6488.y) * _6488.z), fract((_6513.x + _6513.y) * _6513.z), _6391.x), _6391.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6587.x + _6587.y) * _6587.z), fract((_6612.x + _6612.y) * _6612.z), _6540.x), mix(fract((_6637.x + _6637.y) * _6637.z), fract((_6662.x + _6662.y) * _6662.z), _6540.x), _6540.y))) - 0.5;
            float _5589 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _287.weather.z) + (_5587 * 0.2700000107288360595703125);
            float _5604 = (smoothstep(_5589 - 0.10999999940395355224609375, _5589 + 0.10999999940395355224609375, dot(_3601, fast::normalize(float3(_287.hemi_sky.w, 1.0, _287.hemi_ground.w)))) * fast::clamp(_287.weather.z * 4.0, 0.0, 1.0)) * _9959;
            _10005 = fast::normalize(mix(_9996, _3601, float3(0.699999988079071044921875 * _5604)));
            _10004 = _3813 * (1.0 - _5604);
            _10003 = mix(_9986, 0.4600000083446502685546875, _5604);
            _10002 = mix(_9979, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_5604));
        }
        else
        {
            _10005 = _9996;
            _10004 = _3813;
            _10003 = _9986;
            _10002 = _9979;
        }
        _10009 = _10003;
        _10008 = _10004;
        _10007 = _10002;
        _10006 = _10005;
    }
    else
    {
        _10009 = _3842;
        _10008 = _3813;
        _10007 = _9960;
        _10006 = _3806;
    }
    float4 _6952;
    float _3899 = mix(1.0, fast::clamp(_9791.x, 0.0, 1.0), fast::clamp(_2338.detail.y, 0.0, 1.0));
    do
    {
        int _6752 = int(_2338.style_art.x);
        float3 _10010;
        do
        {
            if (_6752 == 9)
            {
                float3 _6968 = cross(_3595, _3598);
                float3 _6998 = _6968 * rsqrt(fast::max(dot(_6968, _6968), 1.000000016862383526387164645044e-16));
                _10010 = select(_6998, -_6998, bool3(dot(_6998, _3601) < 0.0));
                break;
            }
            float3 _6986 = mix(_3601, _10006, float3((_6752 == 8) ? 0.3400000035762786865234375 : 0.12999999523162841796875));
            _10010 = _6986 * rsqrt(fast::max(dot(_6986, _6986), 1.000000016862383526387164645044e-16));
            break;
        } while(false);
        float3 _6763 = _287.camera_pos.xyz - in.v_world_pos;
        float3 _6774 = select(_6763 * rsqrt(fast::max(dot(_6763, _6763), 1.000000016862383526387164645044e-16)), -_302.forward_falloff.xyz, bool3(_2338.style_art.w > 0.5));
        float _10073;
        if ((_287.flags & 4u) != 0u)
        {
            _10073 = _3899 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _287.inv_screen), level(0.0)).w, fast::clamp(_287.ao_strength, 0.0, 1.0));
        }
        else
        {
            _10073 = _3899;
        }
        float _7108 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _10062;
        do
        {
            float _7152 = dot(in.v_world_pos - _287.camera_pos.xyz, _302.forward_falloff.xyz);
            if (_7152 >= _302.splits.w)
            {
                _10062 = 1.0;
                break;
            }
            int _7173 = (_7152 > _302.splits.z) ? 3 : ((_7152 > _302.splits.y) ? 2 : int(_7152 > _302.splits.x));
            float4x4 _7124 = transpose(_302.cascade_vp[_7173]);
            float _10030;
            do
            {
                float _7270 = (_7173 < 0) ? _287.shadow_texel_bias.z : _287.shadow_texel_bias.x;
                float _10012;
                if (_7173 < 0)
                {
                    float _7282 = fast::max(_287.lamp_dir_outer[_287.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _10012 = (((fast::max(0.0, (_302.cascade_vp[_7173] * float4(in.v_world_pos, 1.0)).w) * _7270) * 2.0) * sqrt(fast::clamp(1.0 - (_7282 * _7282), 0.0, 1.0))) / _7282;
                }
                else
                {
                    _10012 = _302.world_texel[max(0, _7173)];
                }
                float4 _7329 = _302.cascade_vp[_7173] * float4(in.v_world_pos + (_3601 * ((_10012 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3601, _287.sun_dir_and_intensity.xyz) * dot(_3601, _287.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _7232 = _7329;
                if (_7232.w <= 0.0)
                {
                    _10030 = 1.0;
                    break;
                }
                float3 _7340 = _7329.xyz / float3(_7232.w);
                float3 _7233 = _7340;
                float2 _7345 = (_7340.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_7345 < float2(0.0)) || any(_7345 > float2(1.0))) || (_7233.z < 0.0)) || (_7233.z > 1.0))
                {
                    _10030 = 1.0;
                    break;
                }
                float4 _7369 = _302.cascade_vp[_7173] * float4(_3595, 0.0);
                float4 _7235 = _7369;
                float4 _7376 = _302.cascade_vp[_7173] * float4(_3598, 0.0);
                float4 _7236 = _7376;
                float3 _7237 = (_7369.xyz - (_7340 * _7235.w)) * float3(0.5, -0.5, 1.0);
                float3 _7238 = (_7376.xyz - (_7340 * _7236.w)) * float3(0.5, -0.5, 1.0);
                float _7403 = (_7237.x * _7238.y) - (_7237.y * _7238.x);
                float2 _7435 = select(fast::clamp(float2((_7237.z * _7238.y) - (_7237.y * _7238.z), (_7237.x * _7238.z) - (_7237.z * _7238.x)) / float2(_7403), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7403) < 9.9999999600419720025001879548654e-13));
                float _7452 = (_7233.z - ((_7173 < 0) ? _287.shadow_texel_bias.w : _287.shadow_texel_bias.y)) - dot(abs(_7435), float2(_7270) * 0.550000011920928955078125);
                float _10019;
                if ((_302.up_pcss.w > 0.0) && (_7173 <= 0))
                {
                    float _10014;
                    float _10015;
                    _10015 = 0.0;
                    _10014 = 0.0;
                    float _10197;
                    float _10198;
                    for (int _10013 = 0; _10013 < 16; _10015 = _10198, _10014 = _10197, _10013++)
                    {
                        float _7581 = (float(_10013) * 2.3999631404876708984375) + _7108;
                        float2 _7470 = (float2(cos(_7581), sin(_7581)) * sqrt((float(_10013) + 0.5) * 0.0625)) * (6.0 * _7270);
                        float2 _7473 = _7345 + _7470;
                        float _10025;
                        do
                        {
                            if (_7173 < 0)
                            {
                                _10025 = spot_depth.sample(spot_samp, _7473, level(0.0)).x;
                                break;
                            }
                            float3 _7616 = float3(_7473, float(_7173));
                            _10025 = sun_depth.sample(sun_samp, _7616.xy, uint(rint(_7616.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_10025 < (_7452 + dot(_7435, _7470)))
                        {
                            _10198 = _10015 + ((_7173 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_10025 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _287.lamp_pos_radius[min(5u, _287.shadow_lamp)].w)))))) : _10025);
                            _10197 = _10014 + 1.0;
                        }
                        else
                        {
                            _10198 = _10015;
                            _10197 = _10014;
                        }
                    }
                    float _10020;
                    if (_10014 > 0.0)
                    {
                        float _7515 = _10015 / _10014;
                        _10020 = fast::clamp(0.800000011920928955078125 + (((_7173 < 0) ? ((_7232.w - _7515) / fast::max(_7515, 0.1500000059604644775390625)) : ((_7233.z - _7515) / length(_7124[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _10020 = 1.7000000476837158203125;
                    }
                    _10019 = _10020;
                }
                else
                {
                    _10019 = 1.7000000476837158203125;
                }
                float _10017;
                _10017 = 0.0;
                float _7565;
                for (int _10016 = 0; _10016 < 16; _10017 = _7565, _10016++)
                {
                    float _7628 = (float(_10016) * 2.3999631404876708984375) + _7108;
                    float2 _7552 = (float2(cos(_7628), sin(_7628)) * sqrt((float(_10016) + 0.5) * 0.0625)) * (_7270 * _10019);
                    float2 _7560 = _7345 + _7552;
                    float _10022;
                    do
                    {
                        if (_7173 < 0)
                        {
                            _10022 = spot_depth.sample(spot_samp, _7560, level(0.0)).x;
                            break;
                        }
                        float3 _7663 = float3(_7560, float(_7173));
                        _10022 = sun_depth.sample(sun_samp, _7663.xy, uint(rint(_7663.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _7565 = _10017 + step(_7452 + dot(_7435, _7552), _10022);
                }
                _10030 = _10017 * 0.0625;
                break;
            } while(false);
            float _7196 = smoothstep(_302.splits[_7173] * 0.89999997615814208984375, _302.splits[_7173], _7152);
            float _10061;
            if (_7196 > 0.0)
            {
                float _10060;
                if (_7173 < 3)
                {
                    int _7204 = _7173 + 1;
                    int _7206 = _7173 + 1;
                    float4x4 _7134 = transpose(_302.cascade_vp[_7206]);
                    float _10049;
                    do
                    {
                        float _7713 = (_7204 < 0) ? _287.shadow_texel_bias.z : _287.shadow_texel_bias.x;
                        float _10031;
                        if (_7204 < 0)
                        {
                            float _7725 = fast::max(_287.lamp_dir_outer[_287.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _10031 = (((fast::max(0.0, (_302.cascade_vp[_7206] * float4(in.v_world_pos, 1.0)).w) * _7713) * 2.0) * sqrt(fast::clamp(1.0 - (_7725 * _7725), 0.0, 1.0))) / _7725;
                        }
                        else
                        {
                            _10031 = _302.world_texel[max(0, _7204)];
                        }
                        float4 _7772 = _302.cascade_vp[_7206] * float4(in.v_world_pos + (_3601 * ((_10031 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3601, _287.sun_dir_and_intensity.xyz) * dot(_3601, _287.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _7675 = _7772;
                        if (_7675.w <= 0.0)
                        {
                            _10049 = 1.0;
                            break;
                        }
                        float3 _7783 = _7772.xyz / float3(_7675.w);
                        float3 _7676 = _7783;
                        float2 _7788 = (_7783.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7788 < float2(0.0)) || any(_7788 > float2(1.0))) || (_7676.z < 0.0)) || (_7676.z > 1.0))
                        {
                            _10049 = 1.0;
                            break;
                        }
                        float4 _7812 = _302.cascade_vp[_7206] * float4(_3595, 0.0);
                        float4 _7678 = _7812;
                        float4 _7819 = _302.cascade_vp[_7206] * float4(_3598, 0.0);
                        float4 _7679 = _7819;
                        float3 _7680 = (_7812.xyz - (_7783 * _7678.w)) * float3(0.5, -0.5, 1.0);
                        float3 _7681 = (_7819.xyz - (_7783 * _7679.w)) * float3(0.5, -0.5, 1.0);
                        float _7846 = (_7680.x * _7681.y) - (_7680.y * _7681.x);
                        float2 _7878 = select(fast::clamp(float2((_7680.z * _7681.y) - (_7680.y * _7681.z), (_7680.x * _7681.z) - (_7680.z * _7681.x)) / float2(_7846), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7846) < 9.9999999600419720025001879548654e-13));
                        float _7895 = (_7676.z - ((_7204 < 0) ? _287.shadow_texel_bias.w : _287.shadow_texel_bias.y)) - dot(abs(_7878), float2(_7713) * 0.550000011920928955078125);
                        float _10038;
                        if ((_302.up_pcss.w > 0.0) && (_7204 <= 0))
                        {
                            float _10033;
                            float _10034;
                            _10034 = 0.0;
                            _10033 = 0.0;
                            float _10202;
                            float _10203;
                            for (int _10032 = 0; _10032 < 16; _10034 = _10203, _10033 = _10202, _10032++)
                            {
                                float _8024 = (float(_10032) * 2.3999631404876708984375) + _7108;
                                float2 _7913 = (float2(cos(_8024), sin(_8024)) * sqrt((float(_10032) + 0.5) * 0.0625)) * (6.0 * _7713);
                                float2 _7916 = _7788 + _7913;
                                float _10044;
                                do
                                {
                                    if (_7204 < 0)
                                    {
                                        _10044 = spot_depth.sample(spot_samp, _7916, level(0.0)).x;
                                        break;
                                    }
                                    float3 _8059 = float3(_7916, float(_7204));
                                    _10044 = sun_depth.sample(sun_samp, _8059.xy, uint(rint(_8059.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_10044 < (_7895 + dot(_7878, _7913)))
                                {
                                    _10203 = _10034 + ((_7204 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_10044 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _287.lamp_pos_radius[min(5u, _287.shadow_lamp)].w)))))) : _10044);
                                    _10202 = _10033 + 1.0;
                                }
                                else
                                {
                                    _10203 = _10034;
                                    _10202 = _10033;
                                }
                            }
                            float _10039;
                            if (_10033 > 0.0)
                            {
                                float _7958 = _10034 / _10033;
                                _10039 = fast::clamp(0.800000011920928955078125 + (((_7204 < 0) ? ((_7675.w - _7958) / fast::max(_7958, 0.1500000059604644775390625)) : ((_7676.z - _7958) / length(_7134[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _10039 = 1.7000000476837158203125;
                            }
                            _10038 = _10039;
                        }
                        else
                        {
                            _10038 = 1.7000000476837158203125;
                        }
                        float _10036;
                        _10036 = 0.0;
                        float _8008;
                        for (int _10035 = 0; _10035 < 16; _10036 = _8008, _10035++)
                        {
                            float _8071 = (float(_10035) * 2.3999631404876708984375) + _7108;
                            float2 _7995 = (float2(cos(_8071), sin(_8071)) * sqrt((float(_10035) + 0.5) * 0.0625)) * (_7713 * _10038);
                            float2 _8003 = _7788 + _7995;
                            float _10041;
                            do
                            {
                                if (_7204 < 0)
                                {
                                    _10041 = spot_depth.sample(spot_samp, _8003, level(0.0)).x;
                                    break;
                                }
                                float3 _8106 = float3(_8003, float(_7204));
                                _10041 = sun_depth.sample(sun_samp, _8106.xy, uint(rint(_8106.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _8008 = _10036 + step(_7895 + dot(_7878, _7995), _10041);
                        }
                        _10049 = _10036 * 0.0625;
                        break;
                    } while(false);
                    _10060 = _10049;
                }
                else
                {
                    _10060 = 1.0;
                }
                _10061 = mix(_10030, _10060, _7196);
            }
            else
            {
                _10061 = _10030;
            }
            _10062 = _10061;
            break;
        } while(false);
        float _6827 = ((_287.flags & 2u) != 0u) ? _10062 : 1.0;
        float _10100;
        if ((_287.flags & 32u) != 0u)
        {
            _10100 = _6827 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _287.inv_screen), level(0.0)).x;
        }
        else
        {
            _10100 = _6827;
        }
        float3 _10109;
        if ((_287.flags & 8u) != 0u)
        {
            float3 _10110;
            _10110 = float3(0.0);
            float3 _6886;
            for (uint _10063 = 0u; _10063 < min(6u, _287.lamp_count); _10110 = _6886, _10063++)
            {
                float3 _8134 = _287.lamp_pos_radius[_10063].xyz - in.v_world_pos;
                float _8138 = fast::max(dot(_8134, _8134), 9.9999999747524270787835121154785e-07);
                float3 _8142 = _8134 * rsqrt(_8138);
                float _8151 = _8138 / fast::max(_287.lamp_pos_radius[_10063].w * _287.lamp_pos_radius[_10063].w, 9.9999999747524270787835121154785e-07);
                float _8156 = fast::clamp(1.0 - (_8151 * _8151), 0.0, 1.0);
                float _8162 = (_8156 * _8156) / fast::max(_8138, 0.00999999977648258209228515625);
                float _10145;
                if (_287.lamp_inner_spot[_10063].y > 0.5)
                {
                    float _8188 = _8162 * smoothstep(_287.lamp_dir_outer[_10063].w, fast::max(_287.lamp_dir_outer[_10063].w + 9.9999997473787516355514526367188e-06, _287.lamp_inner_spot[_10063].x), dot(-_8142, _287.lamp_dir_outer[_10063].xyz));
                    float _10146;
                    if (_10063 == _287.shadow_lamp)
                    {
                        float _10135;
                        do
                        {
                            float _8265 = fast::max(_287.lamp_dir_outer[_287.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _8312 = _287.spot_light_vp * float4(in.v_world_pos + (_3601 * ((((((fast::max(0.0, (_287.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _287.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_8265 * _8265), 0.0, 1.0))) / _8265) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3601, _8142) * dot(_3601, _8142)), 0.0, 1.0)))), 1.0);
                            float4 _8215 = _8312;
                            if (_8215.w <= 0.0)
                            {
                                _10135 = 1.0;
                                break;
                            }
                            float3 _8323 = _8312.xyz / float3(_8215.w);
                            float3 _8216 = _8323;
                            float2 _8328 = (_8323.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_8328 < float2(0.0)) || any(_8328 > float2(1.0))) || (_8216.z < 0.0)) || (_8216.z > 1.0))
                            {
                                _10135 = 1.0;
                                break;
                            }
                            float4 _8352 = _287.spot_light_vp * float4(_3595, 0.0);
                            float4 _8218 = _8352;
                            float4 _8359 = _287.spot_light_vp * float4(_3598, 0.0);
                            float4 _8219 = _8359;
                            float3 _8220 = (_8352.xyz - (_8323 * _8218.w)) * float3(0.5, -0.5, 1.0);
                            float3 _8221 = (_8359.xyz - (_8323 * _8219.w)) * float3(0.5, -0.5, 1.0);
                            float _8386 = (_8220.x * _8221.y) - (_8220.y * _8221.x);
                            float2 _8418 = select(fast::clamp(float2((_8220.z * _8221.y) - (_8220.y * _8221.z), (_8220.x * _8221.z) - (_8220.z * _8221.x)) / float2(_8386), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8386) < 9.9999999600419720025001879548654e-13));
                            float _8435 = (_8216.z - _287.shadow_texel_bias.w) - dot(abs(_8418), float2(_287.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _10124;
                            if (_302.up_pcss.w > 0.0)
                            {
                                float _10119;
                                float _10120;
                                _10120 = 0.0;
                                _10119 = 0.0;
                                float _10229;
                                float _10230;
                                for (int _10118 = 0; _10118 < 16; _10120 = _10230, _10119 = _10229, _10118++)
                                {
                                    float _8589;
                                    float _8564 = (float(_10118) * 2.3999631404876708984375) + _7108;
                                    float2 _8453 = (float2(cos(_8564), sin(_8564)) * sqrt((float(_10118) + 0.5) * 0.0625)) * (6.0 * _287.shadow_texel_bias.z);
                                    do
                                    {
                                        _8589 = spot_depth.sample(spot_samp, (_8328 + _8453), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_8589 < (_8435 + dot(_8418, _8453)))
                                    {
                                        _10230 = _10120 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_8589 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _287.lamp_pos_radius[min(5u, _287.shadow_lamp)].w))))));
                                        _10229 = _10119 + 1.0;
                                    }
                                    else
                                    {
                                        _10230 = _10120;
                                        _10229 = _10119;
                                    }
                                }
                                float _10125;
                                if (_10119 > 0.0)
                                {
                                    float _8498 = _10120 / _10119;
                                    _10125 = fast::clamp(0.800000011920928955078125 + (((_8215.w - _8498) / fast::max(_8498, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _10125 = 1.7000000476837158203125;
                                }
                                _10124 = _10125;
                            }
                            else
                            {
                                _10124 = 1.7000000476837158203125;
                            }
                            float _10122;
                            _10122 = 0.0;
                            float _8548;
                            for (int _10121 = 0; _10121 < 16; _10122 = _8548, _10121++)
                            {
                                float _8636;
                                float _8611 = (float(_10121) * 2.3999631404876708984375) + _7108;
                                float2 _8535 = (float2(cos(_8611), sin(_8611)) * sqrt((float(_10121) + 0.5) * 0.0625)) * (_287.shadow_texel_bias.z * _10124);
                                do
                                {
                                    _8636 = spot_depth.sample(spot_samp, (_8328 + _8535), level(0.0)).x;
                                    break;
                                } while(false);
                                _8548 = _10122 + step(_8435 + dot(_8418, _8535), _8636);
                            }
                            _10135 = _10122 * 0.0625;
                            break;
                        } while(false);
                        _10146 = _8188 * _10135;
                    }
                    else
                    {
                        _10146 = _8188;
                    }
                    _10145 = _10146;
                }
                else
                {
                    _10145 = _8162;
                }
                _6886 = _10110 + (((_287.lamp_color_intensity[_10063].xyz * _287.lamp_color_intensity[_10063].w) * _10145) * fast::clamp(0.1500000059604644775390625 + dot(_10010, _8142), 0.0, 1.0));
            }
            _10109 = _10110;
        }
        else
        {
            _10109 = float3(0.0);
        }
        float3 _6895 = reflect(-_6774, _10010);
        float3 _6724 = _10010;
        float3 _8666 = mix(_287.hemi_ground.xyz, _287.hemi_sky.xyz, float3((_6724.y * 0.5) + 0.5));
        float3 _10064;
        do
        {
            if (_287.weather.w <= 0.0)
            {
                _10064 = _8666;
                break;
            }
            _10064 = mix(_8666, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8666, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_287.weather.w));
            break;
        } while(false);
        float3 _6726 = _6895;
        float3 _8706 = mix(_287.hemi_ground.xyz, _287.hemi_sky.xyz, float3((_6726.y * 0.5) + 0.5));
        float3 _10065;
        do
        {
            if (_287.weather.w <= 0.0)
            {
                _10065 = _8706;
                break;
            }
            _10065 = mix(_8706, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8706, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_287.weather.w));
            break;
        } while(false);
        float3 _10103;
        float3 _10105;
        if ((_287.flags & 16u) != 0u)
        {
            float3 _6727 = _10010;
            float3 _8822 = ((((_287.sh[0].xyz * 0.2820949852466583251953125) + ((((_287.sh[1].xyz * _6727.y) + (_287.sh[2].xyz * _6727.z)) + (_287.sh[3].xyz * _6727.x)) * 0.48860299587249755859375)) + (((((_287.sh[4].xyz * _6727.x) * _6727.y) + ((_287.sh[5].xyz * _6727.y) * _6727.z)) + ((_287.sh[7].xyz * _6727.x) * _6727.z)) * 1.09254801273345947265625)) + ((_287.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _6727.z) * _6727.z) - 1.0))) + ((_287.sh[8].xyz * 0.546274006366729736328125) * ((_6727.x * _6727.x) - (_6727.y * _6727.y)));
            float3 _8823 = fast::max(float3(0.0), _8822);
            float3 _10066;
            do
            {
                if (_287.weather.w <= 0.0)
                {
                    _10066 = _8823;
                    break;
                }
                _10066 = mix(_8823, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8823, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_287.weather.w));
                break;
            } while(false);
            _10105 = env_tex.sample(env_samp, _6895, level(_10009 * _287.max_lod)).xyz * _287.ibl_strength;
            _10103 = (_10066 * _287.ibl_strength) * float3(0.3183098733425140380859375);
        }
        else
        {
            _10105 = _10065;
            _10103 = _10064;
        }
        float4 _6729 = _2338.style_art;
        float3 _6731 = _10010;
        float4 _6741 = float4(1.0, 0.5, 1.0, 0.0);
        int _8915 = int(_6729.x);
        float _8921 = fast::max(0.0, _287.sun_dir_and_intensity.w);
        float3 _8932 = mix(float3(1.0), _287.sun_color.xyz, float3(0.670000016689300537109375)) * ((1.35000002384185791015625 * _8921) / (_8921 + 1.35000002384185791015625));
        float _8935 = dot(_10010, _287.sun_dir_and_intensity.xyz);
        float _8939 = fast::clamp(dot(_10010, _6774), 0.0, 1.0);
        float3 _8943 = _287.sun_dir_and_intensity.xyz + _6774;
        float _8946 = fast::clamp(dot(_10010, _8943 * rsqrt(fast::max(dot(_8943, _8943), 1.000000016862383526387164645044e-16))), 0.0, 1.0);
        float _8951 = fast::clamp(0.5 + (0.5 * _6731.y), 0.0, 1.0);
        float3 _8955 = fast::min(_10103, float3(1.2000000476837158203125)) * _10007;
        float3 _8957 = fast::max(float3(0.0), _10007);
        float3 _8859 = _8957;
        float3 _8962 = mix(float3(0.63999998569488525390625, 0.810000002384185791015625, 1.0), float3(1.0, 0.86000001430511474609375, 0.560000002384185791015625), float3(fast::clamp(_8935 + 0.119999997317790985107421875, 0.0, 1.0)));
        float3 _10112;
        if (_8915 == 1)
        {
            float _8972 = (_6741.y - 0.5) * 1.25;
            float _8980 = smoothstep(_8972 + 0.096999995410442352294921875, _8972 + 0.16299998760223388671875, _8935) * smoothstep(0.329999983310699462890625, 0.689999997615814208984375, _10100);
            float _9011 = mix(0.986999988555908203125, 0.89999997615814208984375, _10009);
            _10112 = mix(((((mix((_8957 * float3(0.4000000059604644775390625, 0.36000001430511474609375, 0.569999992847442626953125)) + float3(0.01400000043213367462158203125, 0.01400000043213367462158203125, 0.03599999845027923583984375), _8957 * (float3(0.2800000011920928955078125, 0.2599999904632568359375, 0.310000002384185791015625) + _8932), float3(_8980)) + (_8955 * 0.119999997317790985107421875)) * mix(0.4600000083446502685546875, 1.0, _10073)) + ((float3(1.0, 0.319999992847442626953125, 0.1599999964237213134765625) * _8957) * ((0.300000011920928955078125 * _8980) * (1.0 - _8980)))) + (((((_8932 * (smoothstep(_9011 - 0.006000000052154064178466796875, _9011 + 0.006000000052154064178466796875, _8946) * (1.0 - (_10009 * 0.87999999523162841796875)))) * _6741.x) * (0.23999999463558197021484375 + (0.64999997615814208984375 * _10008))) + (((_8962 * smoothstep(0.624000012874603271484375, 0.696000039577484130859375, 1.0 - _8939)) * (0.23999999463558197021484375 + (0.1599999964237213134765625 * _8951))) * _6741.z)) * _8980)) + ((fast::min(_10105, float3(1.39999997615814208984375)) * (_10008 * 0.3400000035762786865234375)) * (float3(0.180000007152557373046875) + _8957)), float3(0.010999999940395355224609375, 0.006000000052154064178466796875, 0.02199999988079071044921875), float3(_6741.w));
        }
        else
        {
            float3 _10113;
            if (_8915 == 2)
            {
                float _9072 = ((_8935 * 0.5) + 0.5) * (0.439999997615814208984375 + (0.560000002384185791015625 * _10100));
                float _9341 = smoothstep(0.70500004291534423828125, 0.75499999523162841796875, _9072);
                _10113 = ((((_8957 * (float3(0.37000000476837158203125, 0.319999992847442626953125, 0.449999988079071044921875) + (_8932 * ((float3(0.4099999964237213134765625, 0.4799999892711639404296875, 0.4099999964237213134765625) * smoothstep(0.394999980926513671875, 0.444999992847442626953125, _9072)) + (float3(0.61000001430511474609375, 0.540000021457672119140625, 0.4000000059604644775390625) * _9341))))) + (_8955 * 0.119999997317790985107421875)) * (0.519999980926513671875 + (0.4799999892711639404296875 * _10073))) + float3(0.01600000075995922088623046875, 0.00999999977648258209228515625, 0.02300000004470348358154296875)) + (_8962 * (((_9341 * step(0.9700000286102294921875, _8946)) * (0.20999999344348907470703125 + (0.2599999904632568359375 * _10008))) * (1.0 - _10009)));
            }
            else
            {
                float3 _10114;
                if (_8915 == 3)
                {
                    _10114 = (mix((_8957 * float3(0.4900000095367431640625, 0.4900000095367431640625, 0.769999980926513671875)) + float3(0.0500000007450580596923828125, 0.0529999993741512298583984375, 0.112999998033046722412109375), (_8957 * (float3(0.4000000059604644775390625) + (_8932 * 0.980000019073486328125))) + float3(0.075999997556209564208984375, 0.067639999091625213623046875, 0.05471999943256378173828125), float3(smoothstep(0.097999997437000274658203125, 0.1419999897480010986328125, _8935) * smoothstep(0.430000007152557373046875, 0.670000016689300537109375, _10100))) * (0.839999973773956298828125 + (0.1599999964237213134765625 * _10073))) + (_8955 * 0.0500000007450580596923828125);
                }
                else
                {
                    float3 _10115;
                    if (_8915 == 8)
                    {
                        float3 _8902 = _287.sun_dir_and_intensity.xyz;
                        float3 _9381 = cross(select(float3(1.0, 0.0, 0.0), float3(0.0, 1.0, 0.0), bool3(abs(_8902.y) < 0.980000019073486328125)), _287.sun_dir_and_intensity.xyz);
                        float3 _9421 = _9381 * rsqrt(fast::max(dot(_9381, _9381), 1.000000016862383526387164645044e-16));
                        float2 _9391 = float2(dot(in.v_world_pos, _9421), dot(in.v_world_pos, cross(_287.sun_dir_and_intensity.xyz, _9421)));
                        float2 _9393 = float2(0.086000002920627593994140625, 0.032999999821186065673828125) * _6729.y;
                        float2 _9397 = (_9391 * 1.08000004291534423828125) + _9393;
                        float2 _9431 = floor(_9397);
                        float2 _9433 = fract(_9397);
                        float2 _9423 = (_9433 * _9433) * (float2(3.0) - (_9433 * 2.0));
                        float3 _9469 = fract(_9431.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9463 = _9469 + float3(dot(_9469, _9469.yzx + float3(33.3300018310546875)));
                        float3 _9494 = fract((_9431 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9488 = _9494 + float3(dot(_9494, _9494.yzx + float3(33.3300018310546875)));
                        float3 _9519 = fract((_9431 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9513 = _9519 + float3(dot(_9519, _9519.yzx + float3(33.3300018310546875)));
                        float3 _9544 = fract((_9431 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9538 = _9544 + float3(dot(_9544, _9544.yzx + float3(33.3300018310546875)));
                        float2 _9403 = (_9391 * 3.2000000476837158203125) - (_9393 * 1.39999997615814208984375);
                        float2 _9572 = floor(_9403);
                        float2 _9574 = fract(_9403);
                        float2 _9564 = (_9574 * _9574) * (float2(3.0) - (_9574 * 2.0));
                        float3 _9610 = fract(_9572.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9604 = _9610 + float3(dot(_9610, _9610.yzx + float3(33.3300018310546875)));
                        float3 _9635 = fract((_9572 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9629 = _9635 + float3(dot(_9635, _9635.yzx + float3(33.3300018310546875)));
                        float3 _9660 = fract((_9572 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9654 = _9660 + float3(dot(_9660, _9660.yzx + float3(33.3300018310546875)));
                        float3 _9685 = fract((_9572 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _9679 = _9685 + float3(dot(_9685, _9685.yzx + float3(33.3300018310546875)));
                        float _9410 = smoothstep(0.2599999904632568359375, 0.62000000476837158203125, (0.680000007152557373046875 * mix(mix(fract((_9463.x + _9463.y) * _9463.z), fract((_9488.x + _9488.y) * _9488.z), _9423.x), mix(fract((_9513.x + _9513.y) * _9513.z), fract((_9538.x + _9538.y) * _9538.z), _9423.x), _9423.y)) + (0.319999992847442626953125 * mix(mix(fract((_9604.x + _9604.y) * _9604.z), fract((_9629.x + _9629.y) * _9629.z), _9564.x), mix(fract((_9654.x + _9654.y) * _9654.z), fract((_9679.x + _9679.y) * _9679.z), _9564.x), _9564.y)));
                        float3 _8905 = (powr(_8957, float3(0.86000001430511474609375)) * 0.949999988079071044921875) + float3(0.02500000037252902984619140625, 0.01600000075995922088623046875, 0.02199999988079071044921875);
                        _8905.z += (0.20999999344348907470703125 * fast::max(0.0, _8859.y - fast::max(_8859.x, _8859.z)));
                        _10115 = ((((_8905 * (mix(float3(0.3400000035762786865234375, 0.2199999988079071044921875, 0.319999992847442626953125), float3(0.37999999523162841796875, 0.550000011920928955078125, 0.61000001430511474609375), float3(_8951)) + (((_8932 * (0.14000000059604644775390625 + (1.41999995708465576171875 * fast::clamp((_8935 + 0.23000000417232513427734375) * 0.813008129596710205078125, 0.0, 1.0)))) * ((_6729.z > 0.5) ? (0.7400000095367431640625 + (0.2599999904632568359375 * _9410)) : 1.0)) * _10100))) + (_8955 * 0.1599999964237213134765625)) * mix(float3(0.3499999940395355224609375, 0.2800000011920928955078125, 0.449999988079071044921875), float3(1.0), float3(_10073 * _10073))) + (_8932 * ((powr(_8946, 26.0) * (0.054999999701976776123046875 + (0.100000001490116119384765625 * _10008))) * _10100))) + ((((_8962 * 0.0900000035762786865234375) * powr(1.0 - _8939, 3.0)) * _8951) * _10073);
                    }
                    else
                    {
                        _10115 = (((_8957 * (mix(float3(0.046999998390674591064453125, 0.05099999904632568359375, 0.092000000178813934326171875), float3(0.093000002205371856689453125, 0.20999999344348907470703125, 0.2599999904632568359375), float3(_8951)) + ((_8932 * (fast::clamp(_8935, 0.0, 1.0) * _10100)) * float3(0.949999988079071044921875, 0.730000019073486328125, 0.61000001430511474609375)))) + (_8955 * 0.119999997317790985107421875)) * _10073) + (((fast::min(_10105, float3(1.0)) * _10008) * _8957) * 0.319999992847442626953125);
                    }
                    _10114 = _10115;
                }
                _10113 = _10114;
            }
            _10112 = _10113;
        }
        float3 _9272 = fast::max(float3(0.0), _10112 + (((float3(0.0599999986588954925537109375) + _8957) * _10109) * 0.319999992847442626953125));
        float3 _6744 = _6763;
        float3 _10116;
        if (((_287.flags & 1u) != 0u) && (_287.fog_color_density.w > 0.0))
        {
            float _9722 = fast::max(_302.forward_falloff.w, 0.0);
            float _9728 = fast::clamp((-_6744.y) * _9722, -40.0, 40.0);
            _10116 = mix((_287.fog_color_density.xyz + (((_287.sun_color.xyz * _287.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_6774, _287.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _9272, float3(exp(((-(_287.fog_color_density.w * exp(fast::clamp((_302.right_base.w - _287.camera_pos.y) * _9722, -40.0, 40.0)))) * length(_6763)) * ((abs(_9728) < 0.001000000047497451305389404296875) ? (1.0 - (_9728 * 0.5)) : ((1.0 - exp(-_9728)) / _9728)))));
        }
        else
        {
            _10116 = _9272;
        }
        _6952 = float4(_10116, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _6952;
    return out;
}
