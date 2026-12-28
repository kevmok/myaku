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
    float2 v_uv [[user(locn2)]];
    float4 v_splat [[user(locn3)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TerrainFragUniform& _1587 [[buffer(0)]], constant PbrSceneUniform& _351 [[buffer(1)]], constant CascadeUniform& _366 [[buffer(2)]], texture2d_array<float> albedo_array [[texture(0)]], texture2d_array<float> normal_array [[texture(1)]], texture2d_array<float> orm_array [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texturecube<float> env_tex [[texture(5)]], texture2d<float> ao_tex [[texture(6)]], texture2d<float> dfg_tex [[texture(7)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler env_samp [[sampler(5)]], sampler ao_samp [[sampler(6)]], sampler dfg_samp [[sampler(7)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _2720 = dfdx(in.v_world_pos);
    float3 _2574 = _2720;
    float3 _2723 = dfdy(in.v_world_pos);
    float3 _2575 = _2723;
    float3 _2726 = fast::normalize(in.v_world_normal);
    float3 _2576 = _2726;
    float2 _2729 = dfdx(in.v_uv);
    float2 _2732 = dfdy(in.v_uv);
    int _2736 = int(_1587.cliff_params.x + 0.5);
    float _2749 = (_2736 < 4) ? smoothstep(_1587.cliff_params.y, _1587.cliff_params.z, 1.0 - fast::clamp(_2576.y, 0.0, 1.0)) : 0.0;
    float3 _7331 = float3(0.0);
    float4 _2755 = fast::max(in.v_splat, float4(0.0));
    float4 _2583 = _2755 * ((1.0 - _2749) / fast::max(dot(_2755, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float3 _7423;
    float3 _7424;
    _7424 = float3(0.0);
    _7423 = float3(0.0);
    float3 _3345;
    float3 _7683;
    float3 _7685;
    for (int _7422 = 0; _7422 < 4; _7424 = _7685, _7423 = _7683, _7422++)
    {
        float2 _2776 = in.v_uv * _1587.uv_scales[_7422];
        float2 _2779 = _2729 * _1587.uv_scales[_7422];
        float2 _2782 = _2732 * _1587.uv_scales[_7422];
        float3 _7684;
        do
        {
            if (_2583[_7422] < 0.00200000009499490261077880859375)
            {
                _7685 = _7424;
                _7684 = _7331;
                _7683 = _7423;
                break;
            }
            float3 _7672;
            float3 _7676;
            if (_1587.detail.z > 0.5)
            {
                float2 _3512 = (_2776 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _3514 = floor(_3512);
                float2 _3487 = fract(_3512);
                float3 _7664;
                float2 _7665;
                float2 _7666;
                float2 _7667;
                if ((_3487.x + _3487.y) < 1.0)
                {
                    _7667 = _3514 + float2(0.0, 1.0);
                    _7666 = _3514 + float2(1.0, 0.0);
                    _7665 = _3514;
                    _7664 = float3((1.0 - _3487.x) - _3487.y, _3487.x, _3487.y);
                }
                else
                {
                    _7667 = _3514 + float2(1.0, 0.0);
                    _7666 = _3514 + float2(0.0, 1.0);
                    _7665 = _3514 + float2(1.0);
                    _7664 = float3((_3487.x + _3487.y) - 1.0, 1.0 - _3487.x, 1.0 - _3487.y);
                }
                float3 _3565 = powr(fast::max(_7664, float3(9.9999997473787516355514526367188e-05)), float3(_1587.detail.z));
                float3 _3492 = _3565;
                _3492 = _3565 / float3(fast::max((_3492.x + _3492.y) + _3492.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _3581 = spvUnsafeArray<float2, 3>({ _7665, _7666, _7667 });
                spvUnsafeArray<float2, 3> _3493 = _3581;
                spvUnsafeArray<float, 3> _3588 = spvUnsafeArray<float, 3>({ _3492.x, _3492.y, _3492.z });
                spvUnsafeArray<float, 3> _3494 = _3588;
                float _3590 = fast::clamp(_1587.detail.w, 0.0, 1.0);
                float3 _7669;
                float3 _7670;
                float3 _7671;
                _7671 = float3(0.0);
                _7670 = float3(0.0);
                _7669 = float3(0.0);
                float3 _3647;
                float3 _3661;
                float3 _3704;
                for (int _7668 = 0; _7668 < 3; _7671 = _3704, _7670 = _3661, _7669 = _3647, _7668++)
                {
                    float2 _3720 = fract(sin(float2(dot(_3493[_7668], float2(127.09999847412109375, 311.70001220703125)), dot(_3493[_7668], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _3497 = _3720;
                    float _3604 = (_3497.x * 6.283185482025146484375) * _3590;
                    float _3606 = cos(_3604);
                    float _3608 = sin(_3604);
                    float2x2 _3616 = float2x2(float2(_3606, -_3608), float2(_3608, _3606));
                    float2 _3624 = _2779 * _3616;
                    float2 _3627 = _2782 * _3616;
                    float3 _3633 = float3((_2776 * _3616) + _3720, float(_7422));
                    _3647 = _7669 + (albedo_array.sample(albedo_samp, _3633.xy, uint(rint(_3633.z)), gradient2d(_3624, _3627)).xyz * _3494[_7668]);
                    _3661 = _7670 + (orm_array.sample(orm_samp, _3633.xy, uint(rint(_3633.z)), gradient2d(_3624, _3627)).xyz * _3494[_7668]);
                    float3 _3507 = (normal_array.sample(normal_samp, _3633.xy, uint(rint(_3633.z)), gradient2d(_3624, _3627)).xyz * 2.0) - float3(1.0);
                    _3704 = _7671 + (float3((_3606 * _3507.x) + (_3608 * _3507.y), ((-_3608) * _3507.x) + (_3606 * _3507.y), _3507.z) * _3494[_7668]);
                }
                _3345 = _7671;
                _7676 = _7670;
                _7672 = _7669;
            }
            else
            {
                float3 _3384 = float3(_2776, float(_7422));
                _3345 = (normal_array.sample(normal_samp, _3384.xy, uint(rint(_3384.z)), gradient2d(_2779, _2782)).xyz * 2.0) - float3(1.0);
                _7676 = orm_array.sample(orm_samp, _3384.xy, uint(rint(_3384.z)), gradient2d(_2779, _2782)).xyz;
                _7672 = albedo_array.sample(albedo_samp, _3384.xy, uint(rint(_3384.z)), gradient2d(_2779, _2782)).xyz;
            }
            float3 _3434 = _3345;
            float2 _3436 = _3434.xy * _1587.detail.x;
            _3345.x = _3436.x;
            _3345.y = _3436.y;
            float3 _3448 = _3345;
            float2 _3450 = _3448.xy + float2(_2726.x, dot(_2726, float3(0.0, 0.0, -1.0)));
            _3345.x = _3450.x;
            _3345.y = _3450.y;
            _3345.z *= abs(_2726.y);
            _7685 = _7424 + ((_1587.tints[_7422].xyz * _2583[_7422]) * _7672);
            _7684 = _7331 + (_7676 * _2583[_7422]);
            _7683 = _7423 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _3345.x) + (float3(0.0, 0.0, -1.0) * _3345.y)) + (float3(0.0, 1.0, 0.0) * _3345.z)) * _2583[_7422]);
            break;
        } while(false);
        _7331 = _7684;
    }
    float3 _7491;
    float3 _7492;
    if (_2749 > 0.0)
    {
        float3 _2799 = powr(abs(_2726), float3(4.0));
        float3 _2596 = _2799;
        _2596 = _2799 * (_2749 / ((_2596.x + _2596.y) + _2596.z));
        float _2817 = (_2576.x < 0.0) ? (-1.0) : 1.0;
        float _2821 = (_2576.z < 0.0) ? (-1.0) : 1.0;
        float2 _2832 = float2((-_2817) * in.v_world_pos.z, -in.v_world_pos.y) * _1587.cliff_params.w;
        float2 _2843 = float2((-_2817) * _2574.z, -_2574.y) * _1587.cliff_params.w;
        float2 _2854 = float2((-_2817) * _2575.z, -_2575.y) * _1587.cliff_params.w;
        float3 _2857 = float3(0.0, 0.0, -_2817);
        float3 _2859 = float3(_2817, 0.0, 0.0);
        float3 _7444;
        float3 _7445;
        float3 _7446;
        do
        {
            if (_2596.x < 0.00200000009499490261077880859375)
            {
                _7446 = _7424;
                _7445 = _7331;
                _7444 = _7423;
                break;
            }
            float3 _3724;
            float3 _7433;
            float3 _7437;
            if (_1587.detail.z > 0.5)
            {
                float2 _3891 = (_2832 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _3893 = floor(_3891);
                float2 _3866 = fract(_3891);
                float3 _7425;
                float2 _7426;
                float2 _7427;
                float2 _7428;
                if ((_3866.x + _3866.y) < 1.0)
                {
                    _7428 = _3893 + float2(0.0, 1.0);
                    _7427 = _3893 + float2(1.0, 0.0);
                    _7426 = _3893;
                    _7425 = float3((1.0 - _3866.x) - _3866.y, _3866.x, _3866.y);
                }
                else
                {
                    _7428 = _3893 + float2(1.0, 0.0);
                    _7427 = _3893 + float2(0.0, 1.0);
                    _7426 = _3893 + float2(1.0);
                    _7425 = float3((_3866.x + _3866.y) - 1.0, 1.0 - _3866.x, 1.0 - _3866.y);
                }
                float3 _3944 = powr(fast::max(_7425, float3(9.9999997473787516355514526367188e-05)), float3(_1587.detail.z));
                float3 _3871 = _3944;
                _3871 = _3944 / float3(fast::max((_3871.x + _3871.y) + _3871.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _3960 = spvUnsafeArray<float2, 3>({ _7426, _7427, _7428 });
                spvUnsafeArray<float2, 3> _3872 = _3960;
                spvUnsafeArray<float, 3> _3967 = spvUnsafeArray<float, 3>({ _3871.x, _3871.y, _3871.z });
                spvUnsafeArray<float, 3> _3873 = _3967;
                float _3969 = fast::clamp(_1587.detail.w, 0.0, 1.0);
                float3 _7430;
                float3 _7431;
                float3 _7432;
                _7432 = float3(0.0);
                _7431 = float3(0.0);
                _7430 = float3(0.0);
                float3 _4026;
                float3 _4040;
                float3 _4083;
                for (int _7429 = 0; _7429 < 3; _7432 = _4083, _7431 = _4040, _7430 = _4026, _7429++)
                {
                    float2 _4099 = fract(sin(float2(dot(_3872[_7429], float2(127.09999847412109375, 311.70001220703125)), dot(_3872[_7429], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _3876 = _4099;
                    float _3983 = (_3876.x * 6.283185482025146484375) * _3969;
                    float _3985 = cos(_3983);
                    float _3987 = sin(_3983);
                    float2x2 _3995 = float2x2(float2(_3985, -_3987), float2(_3987, _3985));
                    float2 _4003 = _2843 * _3995;
                    float2 _4006 = _2854 * _3995;
                    float3 _4012 = float3((_2832 * _3995) + _4099, float(_2736));
                    _4026 = _7430 + (albedo_array.sample(albedo_samp, _4012.xy, uint(rint(_4012.z)), gradient2d(_4003, _4006)).xyz * _3873[_7429]);
                    _4040 = _7431 + (orm_array.sample(orm_samp, _4012.xy, uint(rint(_4012.z)), gradient2d(_4003, _4006)).xyz * _3873[_7429]);
                    float3 _3886 = (normal_array.sample(normal_samp, _4012.xy, uint(rint(_4012.z)), gradient2d(_4003, _4006)).xyz * 2.0) - float3(1.0);
                    _4083 = _7432 + (float3((_3985 * _3886.x) + (_3987 * _3886.y), ((-_3987) * _3886.x) + (_3985 * _3886.y), _3886.z) * _3873[_7429]);
                }
                _3724 = _7432;
                _7437 = _7431;
                _7433 = _7430;
            }
            else
            {
                float3 _3763 = float3(_2832, float(_2736));
                _3724 = (normal_array.sample(normal_samp, _3763.xy, uint(rint(_3763.z)), gradient2d(_2843, _2854)).xyz * 2.0) - float3(1.0);
                _7437 = orm_array.sample(orm_samp, _3763.xy, uint(rint(_3763.z)), gradient2d(_2843, _2854)).xyz;
                _7433 = albedo_array.sample(albedo_samp, _3763.xy, uint(rint(_3763.z)), gradient2d(_2843, _2854)).xyz;
            }
            float3 _3813 = _3724;
            float2 _3815 = _3813.xy * _1587.detail.x;
            _3724.x = _3815.x;
            _3724.y = _3815.y;
            float3 _3827 = _3724;
            float2 _3829 = _3827.xy + float2(dot(_2726, _2857), _2726.y);
            _3724.x = _3829.x;
            _3724.y = _3829.y;
            _3724.z *= abs(dot(_2726, _2859));
            _7446 = _7424 + ((_1587.tints[_2736].xyz * _2596.x) * _7433);
            _7445 = _7331 + (_7437 * _2596.x);
            _7444 = _7423 + (fast::normalize(((_2857 * _3724.x) + (float3(0.0, 1.0, 0.0) * _3724.y)) + (_2859 * _3724.z)) * _2596.x);
            break;
        } while(false);
        _7331 = _7445;
        float2 _2876 = float2(_2821 * in.v_world_pos.x, -in.v_world_pos.y) * _1587.cliff_params.w;
        float2 _2886 = float2(_2821 * _2574.x, -_2574.y) * _1587.cliff_params.w;
        float2 _2896 = float2(_2821 * _2575.x, -_2575.y) * _1587.cliff_params.w;
        float3 _2898 = float3(_2821, 0.0, 0.0);
        float3 _2900 = float3(0.0, 0.0, _2821);
        float3 _7466;
        float3 _7467;
        float3 _7468;
        do
        {
            if (_2596.z < 0.00200000009499490261077880859375)
            {
                _7468 = _7446;
                _7467 = _7445;
                _7466 = _7444;
                break;
            }
            float3 _4103;
            float3 _7455;
            float3 _7459;
            if (_1587.detail.z > 0.5)
            {
                float2 _4270 = (_2876 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4272 = floor(_4270);
                float2 _4245 = fract(_4270);
                float3 _7447;
                float2 _7448;
                float2 _7449;
                float2 _7450;
                if ((_4245.x + _4245.y) < 1.0)
                {
                    _7450 = _4272 + float2(0.0, 1.0);
                    _7449 = _4272 + float2(1.0, 0.0);
                    _7448 = _4272;
                    _7447 = float3((1.0 - _4245.x) - _4245.y, _4245.x, _4245.y);
                }
                else
                {
                    _7450 = _4272 + float2(1.0, 0.0);
                    _7449 = _4272 + float2(0.0, 1.0);
                    _7448 = _4272 + float2(1.0);
                    _7447 = float3((_4245.x + _4245.y) - 1.0, 1.0 - _4245.x, 1.0 - _4245.y);
                }
                float3 _4323 = powr(fast::max(_7447, float3(9.9999997473787516355514526367188e-05)), float3(_1587.detail.z));
                float3 _4250 = _4323;
                _4250 = _4323 / float3(fast::max((_4250.x + _4250.y) + _4250.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4339 = spvUnsafeArray<float2, 3>({ _7448, _7449, _7450 });
                spvUnsafeArray<float2, 3> _4251 = _4339;
                spvUnsafeArray<float, 3> _4346 = spvUnsafeArray<float, 3>({ _4250.x, _4250.y, _4250.z });
                spvUnsafeArray<float, 3> _4252 = _4346;
                float _4348 = fast::clamp(_1587.detail.w, 0.0, 1.0);
                float3 _7452;
                float3 _7453;
                float3 _7454;
                _7454 = float3(0.0);
                _7453 = float3(0.0);
                _7452 = float3(0.0);
                float3 _4405;
                float3 _4419;
                float3 _4462;
                for (int _7451 = 0; _7451 < 3; _7454 = _4462, _7453 = _4419, _7452 = _4405, _7451++)
                {
                    float2 _4478 = fract(sin(float2(dot(_4251[_7451], float2(127.09999847412109375, 311.70001220703125)), dot(_4251[_7451], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4255 = _4478;
                    float _4362 = (_4255.x * 6.283185482025146484375) * _4348;
                    float _4364 = cos(_4362);
                    float _4366 = sin(_4362);
                    float2x2 _4374 = float2x2(float2(_4364, -_4366), float2(_4366, _4364));
                    float2 _4382 = _2886 * _4374;
                    float2 _4385 = _2896 * _4374;
                    float3 _4391 = float3((_2876 * _4374) + _4478, float(_2736));
                    _4405 = _7452 + (albedo_array.sample(albedo_samp, _4391.xy, uint(rint(_4391.z)), gradient2d(_4382, _4385)).xyz * _4252[_7451]);
                    _4419 = _7453 + (orm_array.sample(orm_samp, _4391.xy, uint(rint(_4391.z)), gradient2d(_4382, _4385)).xyz * _4252[_7451]);
                    float3 _4265 = (normal_array.sample(normal_samp, _4391.xy, uint(rint(_4391.z)), gradient2d(_4382, _4385)).xyz * 2.0) - float3(1.0);
                    _4462 = _7454 + (float3((_4364 * _4265.x) + (_4366 * _4265.y), ((-_4366) * _4265.x) + (_4364 * _4265.y), _4265.z) * _4252[_7451]);
                }
                _4103 = _7454;
                _7459 = _7453;
                _7455 = _7452;
            }
            else
            {
                float3 _4142 = float3(_2876, float(_2736));
                _4103 = (normal_array.sample(normal_samp, _4142.xy, uint(rint(_4142.z)), gradient2d(_2886, _2896)).xyz * 2.0) - float3(1.0);
                _7459 = orm_array.sample(orm_samp, _4142.xy, uint(rint(_4142.z)), gradient2d(_2886, _2896)).xyz;
                _7455 = albedo_array.sample(albedo_samp, _4142.xy, uint(rint(_4142.z)), gradient2d(_2886, _2896)).xyz;
            }
            float3 _4192 = _4103;
            float2 _4194 = _4192.xy * _1587.detail.x;
            _4103.x = _4194.x;
            _4103.y = _4194.y;
            float3 _4206 = _4103;
            float2 _4208 = _4206.xy + float2(dot(_2726, _2898), _2726.y);
            _4103.x = _4208.x;
            _4103.y = _4208.y;
            _4103.z *= abs(dot(_2726, _2900));
            _7468 = _7446 + ((_1587.tints[_2736].xyz * _2596.z) * _7455);
            _7467 = _7445 + (_7459 * _2596.z);
            _7466 = _7444 + (fast::normalize(((_2898 * _4103.x) + (float3(0.0, 1.0, 0.0) * _4103.y)) + (_2900 * _4103.z)) * _2596.z);
            break;
        } while(false);
        _7331 = _7467;
        float2 _2912 = in.v_world_pos.xz * _1587.cliff_params.w;
        float2 _2916 = _2720.xz * _1587.cliff_params.w;
        float2 _2920 = _2723.xz * _1587.cliff_params.w;
        float3 _7488;
        float3 _7489;
        float3 _7490;
        do
        {
            if (_2596.y < 0.00200000009499490261077880859375)
            {
                _7490 = _7468;
                _7489 = _7467;
                _7488 = _7466;
                break;
            }
            float3 _4482;
            float3 _7477;
            float3 _7481;
            if (_1587.detail.z > 0.5)
            {
                float2 _4649 = (_2912 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4651 = floor(_4649);
                float2 _4624 = fract(_4649);
                float3 _7469;
                float2 _7470;
                float2 _7471;
                float2 _7472;
                if ((_4624.x + _4624.y) < 1.0)
                {
                    _7472 = _4651 + float2(0.0, 1.0);
                    _7471 = _4651 + float2(1.0, 0.0);
                    _7470 = _4651;
                    _7469 = float3((1.0 - _4624.x) - _4624.y, _4624.x, _4624.y);
                }
                else
                {
                    _7472 = _4651 + float2(1.0, 0.0);
                    _7471 = _4651 + float2(0.0, 1.0);
                    _7470 = _4651 + float2(1.0);
                    _7469 = float3((_4624.x + _4624.y) - 1.0, 1.0 - _4624.x, 1.0 - _4624.y);
                }
                float3 _4702 = powr(fast::max(_7469, float3(9.9999997473787516355514526367188e-05)), float3(_1587.detail.z));
                float3 _4629 = _4702;
                _4629 = _4702 / float3(fast::max((_4629.x + _4629.y) + _4629.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4718 = spvUnsafeArray<float2, 3>({ _7470, _7471, _7472 });
                spvUnsafeArray<float2, 3> _4630 = _4718;
                spvUnsafeArray<float, 3> _4725 = spvUnsafeArray<float, 3>({ _4629.x, _4629.y, _4629.z });
                spvUnsafeArray<float, 3> _4631 = _4725;
                float _4727 = fast::clamp(_1587.detail.w, 0.0, 1.0);
                float3 _7474;
                float3 _7475;
                float3 _7476;
                _7476 = float3(0.0);
                _7475 = float3(0.0);
                _7474 = float3(0.0);
                float3 _4784;
                float3 _4798;
                float3 _4841;
                for (int _7473 = 0; _7473 < 3; _7476 = _4841, _7475 = _4798, _7474 = _4784, _7473++)
                {
                    float2 _4857 = fract(sin(float2(dot(_4630[_7473], float2(127.09999847412109375, 311.70001220703125)), dot(_4630[_7473], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4634 = _4857;
                    float _4741 = (_4634.x * 6.283185482025146484375) * _4727;
                    float _4743 = cos(_4741);
                    float _4745 = sin(_4741);
                    float2x2 _4753 = float2x2(float2(_4743, -_4745), float2(_4745, _4743));
                    float2 _4761 = _2916 * _4753;
                    float2 _4764 = _2920 * _4753;
                    float3 _4770 = float3((_2912 * _4753) + _4857, float(_2736));
                    _4784 = _7474 + (albedo_array.sample(albedo_samp, _4770.xy, uint(rint(_4770.z)), gradient2d(_4761, _4764)).xyz * _4631[_7473]);
                    _4798 = _7475 + (orm_array.sample(orm_samp, _4770.xy, uint(rint(_4770.z)), gradient2d(_4761, _4764)).xyz * _4631[_7473]);
                    float3 _4644 = (normal_array.sample(normal_samp, _4770.xy, uint(rint(_4770.z)), gradient2d(_4761, _4764)).xyz * 2.0) - float3(1.0);
                    _4841 = _7476 + (float3((_4743 * _4644.x) + (_4745 * _4644.y), ((-_4745) * _4644.x) + (_4743 * _4644.y), _4644.z) * _4631[_7473]);
                }
                _4482 = _7476;
                _7481 = _7475;
                _7477 = _7474;
            }
            else
            {
                float3 _4521 = float3(_2912, float(_2736));
                _4482 = (normal_array.sample(normal_samp, _4521.xy, uint(rint(_4521.z)), gradient2d(_2916, _2920)).xyz * 2.0) - float3(1.0);
                _7481 = orm_array.sample(orm_samp, _4521.xy, uint(rint(_4521.z)), gradient2d(_2916, _2920)).xyz;
                _7477 = albedo_array.sample(albedo_samp, _4521.xy, uint(rint(_4521.z)), gradient2d(_2916, _2920)).xyz;
            }
            float3 _4571 = _4482;
            float2 _4573 = _4571.xy * _1587.detail.x;
            _4482.x = _4573.x;
            _4482.y = _4573.y;
            float3 _4585 = _4482;
            float2 _4587 = _4585.xy + float2(_2726.x, dot(_2726, float3(0.0, 0.0, -1.0)));
            _4482.x = _4587.x;
            _4482.y = _4587.y;
            _4482.z *= abs(_2726.y);
            _7490 = _7468 + ((_1587.tints[_2736].xyz * _2596.y) * _7477);
            _7489 = _7467 + (_7481 * _2596.y);
            _7488 = _7466 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4482.x) + (float3(0.0, 0.0, -1.0) * _4482.y)) + (float3(0.0, 1.0, 0.0) * _4482.z)) * _2596.y);
            break;
        } while(false);
        _7331 = _7489;
        _7492 = _7490;
        _7491 = _7488;
    }
    else
    {
        _7492 = _7424;
        _7491 = _7423;
    }
    float3 _2931 = fast::normalize(_7491);
    float _2938 = fast::clamp(_7331.z, 0.0, 1.0);
    float _7493;
    float3 _7494;
    if (_1587.wet_params.w > 0.5)
    {
        float _2952 = 1.0 - smoothstep(0.0, fast::max(_1587.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _1587.wet_params.x);
        _7494 = _7492 * mix(1.0, 0.680000007152557373046875, _2952);
        _7493 = _7331.y * mix(1.0, _1587.wet_params.z, _2952);
    }
    else
    {
        _7494 = _7492;
        _7493 = _7331.y;
    }
    float3 _2965 = dfdx(_2726);
    float3 _2967 = dfdy(_2726);
    float _2977 = fast::clamp(_7493, 0.04500000178813934326171875, 1.0);
    float _2980 = _2977 * _2977;
    float _2990 = sqrt(sqrt(fast::clamp((_2980 * _2980) + fast::min((dot(_2965, _2965) + dot(_2967, _2967)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float3 _2996 = _351.camera_pos.xyz - in.v_world_pos;
    float3 _2998 = fast::normalize(_2996);
    float _3002 = fast::clamp(dot(_2931, _2998), 0.0, 1.0);
    float3 _3006 = mix(float3(0.039999999105930328369140625), _7494, float3(_2938));
    float3 _3010 = _7494 * (1.0 - _2938);
    float2 _2646 = float2(dfg_tex.sample(dfg_samp, float2(_2990, _3002), level(0.0)).xy);
    float _3026 = fast::clamp(_2646.x + _2646.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _3033 = float3(1.0) + (_3006 * ((1.0 / _3026) - 1.0));
    float3 _3041 = (_3006 * _2646.x) + float3(_2646.y);
    float3 _3060 = fast::clamp(_3041 / fast::max(float3(1.0) - ((_3006 + ((float3(1.0) - _3006) * float3(0.0476190485060214996337890625))) * (1.0 - _3026)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _3067 = mix(1.0, fast::clamp(_7331.x, 0.0, 1.0), fast::clamp(_1587.detail.y, 0.0, 1.0));
    float _7547;
    float3 _7579;
    if ((_351.flags & 4u) != 0u)
    {
        float4 _3083 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _351.inv_screen), level(0.0));
        float4 _2654 = _3083;
        float _3091 = _3067 * mix(1.0, _2654.w, fast::clamp(_351.ao_strength, 0.0, 1.0));
        float3 _2655 = (_3083.xyz * 2.0) - float3(1.0);
        _7579 = fast::normalize(mix(_2931, ((_366.right_base.xyz * _2655.x) + (_366.up_pcss.xyz * _2655.y)) - (_366.forward_falloff.xyz * _2655.z), float3(_366.features.y * fast::min(0.85000002384185791015625, 1.0 - _3091))));
        _7547 = _3091;
    }
    else
    {
        _7579 = _2931;
        _7547 = _3067;
    }
    float _4866 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _7569;
    if ((_351.flags & 2u) != 0u)
    {
        float _7545;
        do
        {
            float _4902 = dot(in.v_world_pos - _351.camera_pos.xyz, _366.forward_falloff.xyz);
            if (_4902 >= _366.splits.w)
            {
                _7545 = 1.0;
                break;
            }
            int _4923 = (_4902 > _366.splits.z) ? 3 : ((_4902 > _366.splits.y) ? 2 : int(_4902 > _366.splits.x));
            float4x4 _4874 = transpose(_366.cascade_vp[_4923]);
            float _7513;
            do
            {
                float _5020 = (_4923 < 0) ? _351.shadow_texel_bias.z : _351.shadow_texel_bias.x;
                float _7495;
                if (_4923 < 0)
                {
                    float _5032 = fast::max(_351.lamp_dir_outer[_351.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _7495 = (((fast::max(0.0, (_366.cascade_vp[_4923] * float4(in.v_world_pos, 1.0)).w) * _5020) * 2.0) * sqrt(fast::clamp(1.0 - (_5032 * _5032), 0.0, 1.0))) / _5032;
                }
                else
                {
                    _7495 = _366.world_texel[max(0, _4923)];
                }
                float4 _5079 = _366.cascade_vp[_4923] * float4(in.v_world_pos + (_2726 * ((_7495 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2726, _351.sun_dir_and_intensity.xyz) * dot(_2726, _351.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _4982 = _5079;
                if (_4982.w <= 0.0)
                {
                    _7513 = 1.0;
                    break;
                }
                float3 _5090 = _5079.xyz / float3(_4982.w);
                float3 _4983 = _5090;
                float2 _5095 = (_5090.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_5095 < float2(0.0)) || any(_5095 > float2(1.0))) || (_4983.z < 0.0)) || (_4983.z > 1.0))
                {
                    _7513 = 1.0;
                    break;
                }
                float4 _5119 = _366.cascade_vp[_4923] * float4(_2720, 0.0);
                float4 _4985 = _5119;
                float4 _5126 = _366.cascade_vp[_4923] * float4(_2723, 0.0);
                float4 _4986 = _5126;
                float3 _4987 = (_5119.xyz - (_5090 * _4985.w)) * float3(0.5, -0.5, 1.0);
                float3 _4988 = (_5126.xyz - (_5090 * _4986.w)) * float3(0.5, -0.5, 1.0);
                float _5153 = (_4987.x * _4988.y) - (_4987.y * _4988.x);
                float2 _5185 = select(fast::clamp(float2((_4987.z * _4988.y) - (_4987.y * _4988.z), (_4987.x * _4988.z) - (_4987.z * _4988.x)) / float2(_5153), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5153) < 9.9999999600419720025001879548654e-13));
                float _5202 = (_4983.z - ((_4923 < 0) ? _351.shadow_texel_bias.w : _351.shadow_texel_bias.y)) - dot(abs(_5185), float2(_5020) * 0.550000011920928955078125);
                float _7502;
                if ((_366.up_pcss.w > 0.0) && (_4923 <= 0))
                {
                    float _7497;
                    float _7498;
                    _7498 = 0.0;
                    _7497 = 0.0;
                    float _7690;
                    float _7691;
                    for (int _7496 = 0; _7496 < 16; _7498 = _7691, _7497 = _7690, _7496++)
                    {
                        float _5331 = (float(_7496) * 2.3999631404876708984375) + _4866;
                        float2 _5220 = (float2(cos(_5331), sin(_5331)) * sqrt((float(_7496) + 0.5) * 0.0625)) * (6.0 * _5020);
                        float2 _5223 = _5095 + _5220;
                        float _7508;
                        do
                        {
                            if (_4923 < 0)
                            {
                                _7508 = spot_depth.sample(spot_samp, _5223, level(0.0)).x;
                                break;
                            }
                            float3 _5366 = float3(_5223, float(_4923));
                            _7508 = sun_depth.sample(sun_samp, _5366.xy, uint(rint(_5366.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_7508 < (_5202 + dot(_5185, _5220)))
                        {
                            _7691 = _7498 + ((_4923 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7508 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _351.lamp_pos_radius[min(5u, _351.shadow_lamp)].w)))))) : _7508);
                            _7690 = _7497 + 1.0;
                        }
                        else
                        {
                            _7691 = _7498;
                            _7690 = _7497;
                        }
                    }
                    float _7503;
                    if (_7497 > 0.0)
                    {
                        float _5265 = _7498 / _7497;
                        _7503 = fast::clamp(0.800000011920928955078125 + (((_4923 < 0) ? ((_4982.w - _5265) / fast::max(_5265, 0.1500000059604644775390625)) : ((_4983.z - _5265) / length(_4874[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _7503 = 1.7000000476837158203125;
                    }
                    _7502 = _7503;
                }
                else
                {
                    _7502 = 1.7000000476837158203125;
                }
                float _7500;
                _7500 = 0.0;
                float _5315;
                for (int _7499 = 0; _7499 < 16; _7500 = _5315, _7499++)
                {
                    float _5378 = (float(_7499) * 2.3999631404876708984375) + _4866;
                    float2 _5302 = (float2(cos(_5378), sin(_5378)) * sqrt((float(_7499) + 0.5) * 0.0625)) * (_5020 * _7502);
                    float2 _5310 = _5095 + _5302;
                    float _7505;
                    do
                    {
                        if (_4923 < 0)
                        {
                            _7505 = spot_depth.sample(spot_samp, _5310, level(0.0)).x;
                            break;
                        }
                        float3 _5413 = float3(_5310, float(_4923));
                        _7505 = sun_depth.sample(sun_samp, _5413.xy, uint(rint(_5413.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _5315 = _7500 + step(_5202 + dot(_5185, _5302), _7505);
                }
                _7513 = _7500 * 0.0625;
                break;
            } while(false);
            float _4946 = smoothstep(_366.splits[_4923] * 0.89999997615814208984375, _366.splits[_4923], _4902);
            float _7544;
            if (_4946 > 0.0)
            {
                float _7543;
                if (_4923 < 3)
                {
                    int _4954 = _4923 + 1;
                    int _4956 = _4923 + 1;
                    float4x4 _4884 = transpose(_366.cascade_vp[_4956]);
                    float _7532;
                    do
                    {
                        float _5463 = (_4954 < 0) ? _351.shadow_texel_bias.z : _351.shadow_texel_bias.x;
                        float _7514;
                        if (_4954 < 0)
                        {
                            float _5475 = fast::max(_351.lamp_dir_outer[_351.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _7514 = (((fast::max(0.0, (_366.cascade_vp[_4956] * float4(in.v_world_pos, 1.0)).w) * _5463) * 2.0) * sqrt(fast::clamp(1.0 - (_5475 * _5475), 0.0, 1.0))) / _5475;
                        }
                        else
                        {
                            _7514 = _366.world_texel[max(0, _4954)];
                        }
                        float4 _5522 = _366.cascade_vp[_4956] * float4(in.v_world_pos + (_2726 * ((_7514 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2726, _351.sun_dir_and_intensity.xyz) * dot(_2726, _351.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _5425 = _5522;
                        if (_5425.w <= 0.0)
                        {
                            _7532 = 1.0;
                            break;
                        }
                        float3 _5533 = _5522.xyz / float3(_5425.w);
                        float3 _5426 = _5533;
                        float2 _5538 = (_5533.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5538 < float2(0.0)) || any(_5538 > float2(1.0))) || (_5426.z < 0.0)) || (_5426.z > 1.0))
                        {
                            _7532 = 1.0;
                            break;
                        }
                        float4 _5562 = _366.cascade_vp[_4956] * float4(_2720, 0.0);
                        float4 _5428 = _5562;
                        float4 _5569 = _366.cascade_vp[_4956] * float4(_2723, 0.0);
                        float4 _5429 = _5569;
                        float3 _5430 = (_5562.xyz - (_5533 * _5428.w)) * float3(0.5, -0.5, 1.0);
                        float3 _5431 = (_5569.xyz - (_5533 * _5429.w)) * float3(0.5, -0.5, 1.0);
                        float _5596 = (_5430.x * _5431.y) - (_5430.y * _5431.x);
                        float2 _5628 = select(fast::clamp(float2((_5430.z * _5431.y) - (_5430.y * _5431.z), (_5430.x * _5431.z) - (_5430.z * _5431.x)) / float2(_5596), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5596) < 9.9999999600419720025001879548654e-13));
                        float _5645 = (_5426.z - ((_4954 < 0) ? _351.shadow_texel_bias.w : _351.shadow_texel_bias.y)) - dot(abs(_5628), float2(_5463) * 0.550000011920928955078125);
                        float _7521;
                        if ((_366.up_pcss.w > 0.0) && (_4954 <= 0))
                        {
                            float _7516;
                            float _7517;
                            _7517 = 0.0;
                            _7516 = 0.0;
                            float _7695;
                            float _7696;
                            for (int _7515 = 0; _7515 < 16; _7517 = _7696, _7516 = _7695, _7515++)
                            {
                                float _5774 = (float(_7515) * 2.3999631404876708984375) + _4866;
                                float2 _5663 = (float2(cos(_5774), sin(_5774)) * sqrt((float(_7515) + 0.5) * 0.0625)) * (6.0 * _5463);
                                float2 _5666 = _5538 + _5663;
                                float _7527;
                                do
                                {
                                    if (_4954 < 0)
                                    {
                                        _7527 = spot_depth.sample(spot_samp, _5666, level(0.0)).x;
                                        break;
                                    }
                                    float3 _5809 = float3(_5666, float(_4954));
                                    _7527 = sun_depth.sample(sun_samp, _5809.xy, uint(rint(_5809.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_7527 < (_5645 + dot(_5628, _5663)))
                                {
                                    _7696 = _7517 + ((_4954 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7527 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _351.lamp_pos_radius[min(5u, _351.shadow_lamp)].w)))))) : _7527);
                                    _7695 = _7516 + 1.0;
                                }
                                else
                                {
                                    _7696 = _7517;
                                    _7695 = _7516;
                                }
                            }
                            float _7522;
                            if (_7516 > 0.0)
                            {
                                float _5708 = _7517 / _7516;
                                _7522 = fast::clamp(0.800000011920928955078125 + (((_4954 < 0) ? ((_5425.w - _5708) / fast::max(_5708, 0.1500000059604644775390625)) : ((_5426.z - _5708) / length(_4884[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _7522 = 1.7000000476837158203125;
                            }
                            _7521 = _7522;
                        }
                        else
                        {
                            _7521 = 1.7000000476837158203125;
                        }
                        float _7519;
                        _7519 = 0.0;
                        float _5758;
                        for (int _7518 = 0; _7518 < 16; _7519 = _5758, _7518++)
                        {
                            float _5821 = (float(_7518) * 2.3999631404876708984375) + _4866;
                            float2 _5745 = (float2(cos(_5821), sin(_5821)) * sqrt((float(_7518) + 0.5) * 0.0625)) * (_5463 * _7521);
                            float2 _5753 = _5538 + _5745;
                            float _7524;
                            do
                            {
                                if (_4954 < 0)
                                {
                                    _7524 = spot_depth.sample(spot_samp, _5753, level(0.0)).x;
                                    break;
                                }
                                float3 _5856 = float3(_5753, float(_4954));
                                _7524 = sun_depth.sample(sun_samp, _5856.xy, uint(rint(_5856.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _5758 = _7519 + step(_5645 + dot(_5628, _5745), _7524);
                        }
                        _7532 = _7519 * 0.0625;
                        break;
                    } while(false);
                    _7543 = _7532;
                }
                else
                {
                    _7543 = 1.0;
                }
                _7544 = mix(_7513, _7543, _4946);
            }
            else
            {
                _7544 = _7513;
            }
            _7545 = _7544;
            break;
        } while(false);
        _7569 = _7545;
    }
    else
    {
        _7569 = 1.0;
    }
    float3 _6108;
    float _5900 = fast::clamp(dot(_2931, _351.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _5904 = fast::max(dot(_2931, _2998), 9.9999997473787516355514526367188e-05);
    float3 _5917 = (_2998 + _351.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2998 + _351.sun_dir_and_intensity.xyz, _2998 + _351.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _5921 = fast::clamp(dot(_2931, _5917), 0.0, 1.0);
    float _5924 = _2990 * _2990;
    float _5927 = _5924 * _5924;
    float _5937 = (1.0 - (_5921 * _5921)) + ((_5921 * _5921) * _5927);
    do
    {
        float3 _6030 = fast::clamp(_3010, float3(0.0), float3(1.0));
        float _6034 = 1.0 / (1.0 + (0.2877933979034423828125 * _2990));
        float _6039 = _6034 * (1.0 + (0.072488211095333099365234375 * _2990));
        float _6115 = 1.0 - _5904;
        float _6072 = dot(_2998, _351.sun_dir_and_intensity.xyz) - (_5904 * _5900);
        float _6136 = 1.0 - _5900;
        _6108 = (((_6030 * _6034) * (1.0 + (_2990 * ((_6072 > 0.0) ? (_6072 / fast::max(fast::max(_5904, _5900), 9.9999999747524270787835121154785e-07)) : _6072)))) + ((((((_6030 * _6030) * _6039) / fast::max(float3(1.0) - (_6030 * (1.0 - _6039)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_6034 * (1.0 + ((_2990 * _6115) * (0.057108528912067413330078125 + (_6115 * (0.4918818771839141845703125 + (_6115 * ((-0.332181453704833984375) + (_6115 * 0.071442998945713043212890625))))))))))) * (1.0 - (_6034 * (1.0 + ((_2990 * _6136) * (0.057108528912067413330078125 + (_6136 * (0.4918818771839141845703125 + (_6136 * ((-0.332181453704833984375) + (_6136 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _6039, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _3175 = ((((((float3(1.0) - _3060) * _6108) + (((_3006 + ((float3(1.0) - _3006) * powr(1.0 - fast::clamp(dot(_2998, _5917), 0.0, 1.0), 5.0))) * ((_5927 / ((3.1415927410125732421875 * _5937) * _5937)) * (0.5 / fast::max((_5900 * sqrt(((_5904 * _5904) * (1.0 - _5927)) + _5927)) + (_5904 * sqrt(((_5900 * _5900) * (1.0 - _5927)) + _5927)), 9.9999999747524270787835121154785e-07)))) * _3033)) * _5900) * _351.sun_color.xyz) * _351.sun_dir_and_intensity.w) * (_7569 * mix(1.0, fast::clamp((fast::clamp(dot(_2931, _351.sun_dir_and_intensity.xyz), 0.0, 1.0) + ((2.0 * _7547) * _7547)) - 1.0, 0.0, 1.0), 0.75));
    float3 _7605;
    if ((_351.flags & 8u) != 0u)
    {
        float3 _7606;
        _7606 = _3175;
        float3 _3219;
        for (uint _7572 = 0u; _7572 < min(6u, _351.lamp_count); _7606 = _3219, _7572++)
        {
            float3 _6176 = _351.lamp_pos_radius[_7572].xyz - in.v_world_pos;
            float _6180 = fast::max(dot(_6176, _6176), 9.9999999747524270787835121154785e-07);
            float3 _6184 = _6176 * rsqrt(_6180);
            float _6193 = _6180 / fast::max(_351.lamp_pos_radius[_7572].w * _351.lamp_pos_radius[_7572].w, 9.9999999747524270787835121154785e-07);
            float _6198 = fast::clamp(1.0 - (_6193 * _6193), 0.0, 1.0);
            float _6204 = (_6198 * _6198) / fast::max(_6180, 0.00999999977648258209228515625);
            float _7637;
            if (_351.lamp_inner_spot[_7572].y > 0.5)
            {
                float _6230 = _6204 * smoothstep(_351.lamp_dir_outer[_7572].w, fast::max(_351.lamp_dir_outer[_7572].w + 9.9999997473787516355514526367188e-06, _351.lamp_inner_spot[_7572].x), dot(-_6184, _351.lamp_dir_outer[_7572].xyz));
                float _7638;
                if (_7572 == _351.shadow_lamp)
                {
                    float _7627;
                    do
                    {
                        float _6307 = fast::max(_351.lamp_dir_outer[_351.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _6354 = _351.spot_light_vp * float4(in.v_world_pos + (_2726 * ((((((fast::max(0.0, (_351.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _351.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_6307 * _6307), 0.0, 1.0))) / _6307) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2726, _6184) * dot(_2726, _6184)), 0.0, 1.0)))), 1.0);
                        float4 _6257 = _6354;
                        if (_6257.w <= 0.0)
                        {
                            _7627 = 1.0;
                            break;
                        }
                        float3 _6365 = _6354.xyz / float3(_6257.w);
                        float3 _6258 = _6365;
                        float2 _6370 = (_6365.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_6370 < float2(0.0)) || any(_6370 > float2(1.0))) || (_6258.z < 0.0)) || (_6258.z > 1.0))
                        {
                            _7627 = 1.0;
                            break;
                        }
                        float4 _6394 = _351.spot_light_vp * float4(_2720, 0.0);
                        float4 _6260 = _6394;
                        float4 _6401 = _351.spot_light_vp * float4(_2723, 0.0);
                        float4 _6261 = _6401;
                        float3 _6262 = (_6394.xyz - (_6365 * _6260.w)) * float3(0.5, -0.5, 1.0);
                        float3 _6263 = (_6401.xyz - (_6365 * _6261.w)) * float3(0.5, -0.5, 1.0);
                        float _6428 = (_6262.x * _6263.y) - (_6262.y * _6263.x);
                        float2 _6460 = select(fast::clamp(float2((_6262.z * _6263.y) - (_6262.y * _6263.z), (_6262.x * _6263.z) - (_6262.z * _6263.x)) / float2(_6428), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6428) < 9.9999999600419720025001879548654e-13));
                        float _6477 = (_6258.z - _351.shadow_texel_bias.w) - dot(abs(_6460), float2(_351.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _7616;
                        if (_366.up_pcss.w > 0.0)
                        {
                            float _7611;
                            float _7612;
                            _7612 = 0.0;
                            _7611 = 0.0;
                            float _7724;
                            float _7725;
                            for (int _7610 = 0; _7610 < 16; _7612 = _7725, _7611 = _7724, _7610++)
                            {
                                float _6631;
                                float _6606 = (float(_7610) * 2.3999631404876708984375) + _4866;
                                float2 _6495 = (float2(cos(_6606), sin(_6606)) * sqrt((float(_7610) + 0.5) * 0.0625)) * (6.0 * _351.shadow_texel_bias.z);
                                do
                                {
                                    _6631 = spot_depth.sample(spot_samp, (_6370 + _6495), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6631 < (_6477 + dot(_6460, _6495)))
                                {
                                    _7725 = _7612 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6631 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _351.lamp_pos_radius[min(5u, _351.shadow_lamp)].w))))));
                                    _7724 = _7611 + 1.0;
                                }
                                else
                                {
                                    _7725 = _7612;
                                    _7724 = _7611;
                                }
                            }
                            float _7617;
                            if (_7611 > 0.0)
                            {
                                float _6540 = _7612 / _7611;
                                _7617 = fast::clamp(0.800000011920928955078125 + (((_6257.w - _6540) / fast::max(_6540, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _7617 = 1.7000000476837158203125;
                            }
                            _7616 = _7617;
                        }
                        else
                        {
                            _7616 = 1.7000000476837158203125;
                        }
                        float _7614;
                        _7614 = 0.0;
                        float _6590;
                        for (int _7613 = 0; _7613 < 16; _7614 = _6590, _7613++)
                        {
                            float _6678;
                            float _6653 = (float(_7613) * 2.3999631404876708984375) + _4866;
                            float2 _6577 = (float2(cos(_6653), sin(_6653)) * sqrt((float(_7613) + 0.5) * 0.0625)) * (_351.shadow_texel_bias.z * _7616);
                            do
                            {
                                _6678 = spot_depth.sample(spot_samp, (_6370 + _6577), level(0.0)).x;
                                break;
                            } while(false);
                            _6590 = _7614 + step(_6477 + dot(_6460, _6577), _6678);
                        }
                        _7627 = _7614 * 0.0625;
                        break;
                    } while(false);
                    _7638 = _6230 * _7627;
                }
                else
                {
                    _7638 = _6230;
                }
                _7637 = _7638;
            }
            else
            {
                _7637 = _6204;
            }
            float3 _6926;
            float _6718 = fast::clamp(dot(_2931, _6184), 0.0, 1.0);
            float _6722 = fast::max(dot(_2931, _2998), 9.9999997473787516355514526367188e-05);
            float3 _6735 = (_2998 + _6184) * rsqrt(fast::max(dot(_2998 + _6184, _2998 + _6184), 9.9999999392252902907785028219223e-09));
            float _6739 = fast::clamp(dot(_2931, _6735), 0.0, 1.0);
            float _6742 = _2990 * _2990;
            float _6745 = _6742 * _6742;
            float _6755 = (1.0 - (_6739 * _6739)) + ((_6739 * _6739) * _6745);
            do
            {
                float3 _6848 = fast::clamp(_3010, float3(0.0), float3(1.0));
                float _6852 = 1.0 / (1.0 + (0.2877933979034423828125 * _2990));
                float _6857 = _6852 * (1.0 + (0.072488211095333099365234375 * _2990));
                float _6933 = 1.0 - _6722;
                float _6890 = dot(_2998, _6184) - (_6722 * _6718);
                float _6954 = 1.0 - _6718;
                _6926 = (((_6848 * _6852) * (1.0 + (_2990 * ((_6890 > 0.0) ? (_6890 / fast::max(fast::max(_6722, _6718), 9.9999999747524270787835121154785e-07)) : _6890)))) + ((((((_6848 * _6848) * _6857) / fast::max(float3(1.0) - (_6848 * (1.0 - _6857)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_6852 * (1.0 + ((_2990 * _6933) * (0.057108528912067413330078125 + (_6933 * (0.4918818771839141845703125 + (_6933 * ((-0.332181453704833984375) + (_6933 * 0.071442998945713043212890625))))))))))) * (1.0 - (_6852 * (1.0 + ((_2990 * _6954) * (0.057108528912067413330078125 + (_6954 * (0.4918818771839141845703125 + (_6954 * ((-0.332181453704833984375) + (_6954 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _6857, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _3219 = _7606 + (((((((float3(1.0) - _3060) * _6926) + (((_3006 + ((float3(1.0) - _3006) * powr(1.0 - fast::clamp(dot(_2998, _6735), 0.0, 1.0), 5.0))) * ((_6745 / ((3.1415927410125732421875 * _6755) * _6755)) * (0.5 / fast::max((_6718 * sqrt(((_6722 * _6722) * (1.0 - _6745)) + _6745)) + (_6722 * sqrt(((_6718 * _6718) * (1.0 - _6745)) + _6745)), 9.9999999747524270787835121154785e-07)))) * _3033)) * _6718) * _351.lamp_color_intensity[_7572].xyz) * _351.lamp_color_intensity[_7572].w) * _7637);
        }
        _7605 = _7606;
    }
    else
    {
        _7605 = _3175;
    }
    float3 _3244 = select(float3(_7547), float3(_7547) / fast::max(float3(1.0) - (fast::clamp(_3010, float3(0.0), float3(1.0)) * (1.0 - _7547)), float3(9.9999997473787516355514526367188e-06)), bool3(_366.features.x > 0.0));
    float _3257 = fast::clamp((powr(fast::max(_3002 + _7547, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _2990) - 1.0)) - 1.0) + _7547, 0.0, 1.0);
    float3 _3261 = reflect(-_2998, _2931);
    float3 _7607;
    if ((_351.flags & 16u) != 0u)
    {
        float3 _7117;
        float3 _2700 = _7579;
        float3 _7059 = ((((_351.sh[0].xyz * 0.2820949852466583251953125) + ((((_351.sh[1].xyz * _2700.y) + (_351.sh[2].xyz * _2700.z)) + (_351.sh[3].xyz * _2700.x)) * 0.48860299587249755859375)) + (((((_351.sh[4].xyz * _2700.x) * _2700.y) + ((_351.sh[5].xyz * _2700.y) * _2700.z)) + ((_351.sh[7].xyz * _2700.x) * _2700.z)) * 1.09254801273345947265625)) + ((_351.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2700.z) * _2700.z) - 1.0))) + ((_351.sh[8].xyz * 0.546274006366729736328125) * ((_2700.x * _2700.x) - (_2700.y * _2700.y)));
        float3 _3286 = (fast::max(float3(0.0), _7059) * _351.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _7081 = fast::clamp(_3010, float3(0.0), float3(1.0));
            float _7085 = 1.0 / (1.0 + (0.2877933979034423828125 * _2990));
            float _7090 = _7085 * (1.0 + (0.072488211095333099365234375 * _2990));
            float _7166 = 1.0 - _3002;
            float _7182 = _7085 * (1.0 + ((_2990 * _7166) * (0.057108528912067413330078125 + (_7166 * (0.4918818771839141845703125 + (_7166 * ((-0.332181453704833984375) + (_7166 * 0.071442998945713043212890625))))))));
            _7117 = (_7081 * _7182) + ((((_7081 * _7081) * _7090) / fast::max(float3(1.0) - (_7081 * (1.0 - _7090)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _7182));
            break;
        } while(false);
        _7607 = (((_3286 * _7117) * (float3(1.0) - _3060)) * _3244) + ((((env_tex.sample(env_samp, _3261, level(_2990 * _351.max_lod)).xyz * _351.ibl_strength) * _3041) + (_3286 * fast::max(float3(0.0), _3060 - _3041))) * _3257);
    }
    else
    {
        float3 _2708 = _7579;
        float3 _2709 = _3261;
        _7607 = ((mix(_351.hemi_ground.xyz, _351.hemi_sky.xyz, float3((_2708.y * 0.5) + 0.5)) * _3010) * _3244) + (((mix(_351.hemi_ground.xyz, _351.hemi_sky.xyz, float3((_2709.y * 0.5) + 0.5)) * (0.25 * _2938)) * (_3006 + ((float3(1.0) - _3006) * powr(1.0 - fast::clamp(_3002, 0.0, 1.0), 5.0)))) * _3257);
    }
    float3 _3334 = _7605 + _7607;
    float3 _2713 = _2996;
    float3 _7608;
    if (((_351.flags & 1u) != 0u) && (_351.fog_color_density.w > 0.0))
    {
        float _7262 = fast::max(_366.forward_falloff.w, 0.0);
        float _7268 = fast::clamp((-_2713.y) * _7262, -40.0, 40.0);
        _7608 = mix((_351.fog_color_density.xyz + (((_351.sun_color.xyz * _351.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2998, _351.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _3334, float3(exp(((-(_351.fog_color_density.w * exp(fast::clamp((_366.right_base.w - _351.camera_pos.y) * _7262, -40.0, 40.0)))) * length(_2996)) * ((abs(_7268) < 0.001000000047497451305389404296875) ? (1.0 - (_7268 * 0.5)) : ((1.0 - exp(-_7268)) / _7268)))));
    }
    else
    {
        _7608 = _3334;
    }
    out._entryPointOutput = float4(_7608, 1.0);
    return out;
}
