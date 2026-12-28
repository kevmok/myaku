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
    float3 _3572 = dfdx(in.v_world_pos);
    float3 _3404 = _3572;
    float3 _3575 = dfdy(in.v_world_pos);
    float3 _3405 = _3575;
    float3 _3578 = fast::normalize(in.v_world_normal);
    float3 _3406 = _3578;
    float2 _3581 = dfdx(in.v_uv);
    float2 _3584 = dfdy(in.v_uv);
    float3 _3586 = dfdx(_3578);
    float3 _3588 = dfdy(_3578);
    if (!any(in.v_splat > float4(0.0)))
    {
        discard_fragment();
    }
    int _3599 = int(_2263.cliff_params.x + 0.5);
    float _3612 = (_3599 < 4) ? smoothstep(_2263.cliff_params.y, _2263.cliff_params.z, 1.0 - fast::clamp(_3406.y, 0.0, 1.0)) : 0.0;
    float3 _9773 = float3(0.0);
    float4 _3618 = fast::max(in.v_splat, float4(0.0));
    float4 _3626 = _3618 * ((1.0 - _3612) / fast::max(dot(_3618, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float4 _3415 = _3626;
    float3 _9865;
    float3 _9866;
    _9866 = float3(0.0);
    _9865 = float3(0.0);
    float3 _4320;
    float3 _10305;
    float3 _10307;
    for (int _9864 = 0; _9864 < 4; _9866 = _10307, _9865 = _10305, _9864++)
    {
        float2 _3639 = in.v_uv * _2263.uv_scales[_9864];
        float2 _3642 = _3581 * _2263.uv_scales[_9864];
        float2 _3645 = _3584 * _2263.uv_scales[_9864];
        float3 _10306;
        do
        {
            if (_3415[_9864] < 0.00200000009499490261077880859375)
            {
                _10307 = _9866;
                _10306 = _9773;
                _10305 = _9865;
                break;
            }
            float3 _10294;
            float3 _10298;
            if (_2263.detail.z > 0.5)
            {
                float2 _4487 = (_3639 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4489 = floor(_4487);
                float2 _4462 = fract(_4487);
                float3 _10286;
                float2 _10287;
                float2 _10288;
                float2 _10289;
                if ((_4462.x + _4462.y) < 1.0)
                {
                    _10289 = _4489 + float2(0.0, 1.0);
                    _10288 = _4489 + float2(1.0, 0.0);
                    _10287 = _4489;
                    _10286 = float3((1.0 - _4462.x) - _4462.y, _4462.x, _4462.y);
                }
                else
                {
                    _10289 = _4489 + float2(1.0, 0.0);
                    _10288 = _4489 + float2(0.0, 1.0);
                    _10287 = _4489 + float2(1.0);
                    _10286 = float3((_4462.x + _4462.y) - 1.0, 1.0 - _4462.x, 1.0 - _4462.y);
                }
                float3 _4540 = powr(fast::max(_10286, float3(9.9999997473787516355514526367188e-05)), float3(_2263.detail.z));
                float3 _4467 = _4540;
                _4467 = _4540 / float3(fast::max((_4467.x + _4467.y) + _4467.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4556 = spvUnsafeArray<float2, 3>({ _10287, _10288, _10289 });
                spvUnsafeArray<float2, 3> _4468 = _4556;
                spvUnsafeArray<float, 3> _4563 = spvUnsafeArray<float, 3>({ _4467.x, _4467.y, _4467.z });
                spvUnsafeArray<float, 3> _4469 = _4563;
                float _4565 = fast::clamp(_2263.detail.w, 0.0, 1.0);
                float3 _10291;
                float3 _10292;
                float3 _10293;
                _10293 = float3(0.0);
                _10292 = float3(0.0);
                _10291 = float3(0.0);
                float3 _4622;
                float3 _4636;
                float3 _4679;
                for (int _10290 = 0; _10290 < 3; _10293 = _4679, _10292 = _4636, _10291 = _4622, _10290++)
                {
                    float2 _4695 = fract(sin(float2(dot(_4468[_10290], float2(127.09999847412109375, 311.70001220703125)), dot(_4468[_10290], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4472 = _4695;
                    float _4579 = (_4472.x * 6.283185482025146484375) * _4565;
                    float _4581 = cos(_4579);
                    float _4583 = sin(_4579);
                    float2x2 _4591 = float2x2(float2(_4581, -_4583), float2(_4583, _4581));
                    float2 _4599 = _3642 * _4591;
                    float2 _4602 = _3645 * _4591;
                    float3 _4608 = float3((_3639 * _4591) + _4695, float(_9864));
                    _4622 = _10291 + (albedo_array.sample(albedo_samp, _4608.xy, uint(rint(_4608.z)), gradient2d(_4599, _4602)).xyz * _4469[_10290]);
                    _4636 = _10292 + (orm_array.sample(orm_samp, _4608.xy, uint(rint(_4608.z)), gradient2d(_4599, _4602)).xyz * _4469[_10290]);
                    float3 _4482 = (normal_array.sample(normal_samp, _4608.xy, uint(rint(_4608.z)), gradient2d(_4599, _4602)).xyz * 2.0) - float3(1.0);
                    _4679 = _10293 + (float3((_4581 * _4482.x) + (_4583 * _4482.y), ((-_4583) * _4482.x) + (_4581 * _4482.y), _4482.z) * _4469[_10290]);
                }
                _4320 = _10293;
                _10298 = _10292;
                _10294 = _10291;
            }
            else
            {
                float3 _4359 = float3(_3639, float(_9864));
                _4320 = (normal_array.sample(normal_samp, _4359.xy, uint(rint(_4359.z)), gradient2d(_3642, _3645)).xyz * 2.0) - float3(1.0);
                _10298 = orm_array.sample(orm_samp, _4359.xy, uint(rint(_4359.z)), gradient2d(_3642, _3645)).xyz;
                _10294 = albedo_array.sample(albedo_samp, _4359.xy, uint(rint(_4359.z)), gradient2d(_3642, _3645)).xyz;
            }
            float3 _4409 = _4320;
            float2 _4411 = _4409.xy * _2263.detail.x;
            _4320.x = _4411.x;
            _4320.y = _4411.y;
            float3 _4423 = _4320;
            float2 _4425 = _4423.xy + float2(_3578.x, dot(_3578, float3(0.0, 0.0, -1.0)));
            _4320.x = _4425.x;
            _4320.y = _4425.y;
            _4320.z *= abs(_3578.y);
            _10307 = _9866 + ((_2263.tints[_9864].xyz * _3415[_9864]) * _10294);
            _10306 = _9773 + (_10298 * _3415[_9864]);
            _10305 = _9865 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4320.x) + (float3(0.0, 0.0, -1.0) * _4320.y)) + (float3(0.0, 1.0, 0.0) * _4320.z)) * _3415[_9864]);
            break;
        } while(false);
        _9773 = _10306;
    }
    float3 _9933;
    float3 _9934;
    if (_3612 > 0.0)
    {
        float3 _3662 = powr(abs(_3578), float3(4.0));
        float3 _3428 = _3662;
        _3428 = _3662 * (_3612 / ((_3428.x + _3428.y) + _3428.z));
        float _3680 = (_3406.x < 0.0) ? (-1.0) : 1.0;
        float _3684 = (_3406.z < 0.0) ? (-1.0) : 1.0;
        float2 _3695 = float2((-_3680) * in.v_world_pos.z, -in.v_world_pos.y) * _2263.cliff_params.w;
        float2 _3706 = float2((-_3680) * _3404.z, -_3404.y) * _2263.cliff_params.w;
        float2 _3717 = float2((-_3680) * _3405.z, -_3405.y) * _2263.cliff_params.w;
        float3 _3720 = float3(0.0, 0.0, -_3680);
        float3 _3722 = float3(_3680, 0.0, 0.0);
        float3 _9886;
        float3 _9887;
        float3 _9888;
        do
        {
            if (_3428.x < 0.00200000009499490261077880859375)
            {
                _9888 = _9866;
                _9887 = _9773;
                _9886 = _9865;
                break;
            }
            float3 _4699;
            float3 _9875;
            float3 _9879;
            if (_2263.detail.z > 0.5)
            {
                float2 _4866 = (_3695 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4868 = floor(_4866);
                float2 _4841 = fract(_4866);
                float3 _9867;
                float2 _9868;
                float2 _9869;
                float2 _9870;
                if ((_4841.x + _4841.y) < 1.0)
                {
                    _9870 = _4868 + float2(0.0, 1.0);
                    _9869 = _4868 + float2(1.0, 0.0);
                    _9868 = _4868;
                    _9867 = float3((1.0 - _4841.x) - _4841.y, _4841.x, _4841.y);
                }
                else
                {
                    _9870 = _4868 + float2(1.0, 0.0);
                    _9869 = _4868 + float2(0.0, 1.0);
                    _9868 = _4868 + float2(1.0);
                    _9867 = float3((_4841.x + _4841.y) - 1.0, 1.0 - _4841.x, 1.0 - _4841.y);
                }
                float3 _4919 = powr(fast::max(_9867, float3(9.9999997473787516355514526367188e-05)), float3(_2263.detail.z));
                float3 _4846 = _4919;
                _4846 = _4919 / float3(fast::max((_4846.x + _4846.y) + _4846.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4935 = spvUnsafeArray<float2, 3>({ _9868, _9869, _9870 });
                spvUnsafeArray<float2, 3> _4847 = _4935;
                spvUnsafeArray<float, 3> _4942 = spvUnsafeArray<float, 3>({ _4846.x, _4846.y, _4846.z });
                spvUnsafeArray<float, 3> _4848 = _4942;
                float _4944 = fast::clamp(_2263.detail.w, 0.0, 1.0);
                float3 _9872;
                float3 _9873;
                float3 _9874;
                _9874 = float3(0.0);
                _9873 = float3(0.0);
                _9872 = float3(0.0);
                float3 _5001;
                float3 _5015;
                float3 _5058;
                for (int _9871 = 0; _9871 < 3; _9874 = _5058, _9873 = _5015, _9872 = _5001, _9871++)
                {
                    float2 _5074 = fract(sin(float2(dot(_4847[_9871], float2(127.09999847412109375, 311.70001220703125)), dot(_4847[_9871], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4851 = _5074;
                    float _4958 = (_4851.x * 6.283185482025146484375) * _4944;
                    float _4960 = cos(_4958);
                    float _4962 = sin(_4958);
                    float2x2 _4970 = float2x2(float2(_4960, -_4962), float2(_4962, _4960));
                    float2 _4978 = _3706 * _4970;
                    float2 _4981 = _3717 * _4970;
                    float3 _4987 = float3((_3695 * _4970) + _5074, float(_3599));
                    _5001 = _9872 + (albedo_array.sample(albedo_samp, _4987.xy, uint(rint(_4987.z)), gradient2d(_4978, _4981)).xyz * _4848[_9871]);
                    _5015 = _9873 + (orm_array.sample(orm_samp, _4987.xy, uint(rint(_4987.z)), gradient2d(_4978, _4981)).xyz * _4848[_9871]);
                    float3 _4861 = (normal_array.sample(normal_samp, _4987.xy, uint(rint(_4987.z)), gradient2d(_4978, _4981)).xyz * 2.0) - float3(1.0);
                    _5058 = _9874 + (float3((_4960 * _4861.x) + (_4962 * _4861.y), ((-_4962) * _4861.x) + (_4960 * _4861.y), _4861.z) * _4848[_9871]);
                }
                _4699 = _9874;
                _9879 = _9873;
                _9875 = _9872;
            }
            else
            {
                float3 _4738 = float3(_3695, float(_3599));
                _4699 = (normal_array.sample(normal_samp, _4738.xy, uint(rint(_4738.z)), gradient2d(_3706, _3717)).xyz * 2.0) - float3(1.0);
                _9879 = orm_array.sample(orm_samp, _4738.xy, uint(rint(_4738.z)), gradient2d(_3706, _3717)).xyz;
                _9875 = albedo_array.sample(albedo_samp, _4738.xy, uint(rint(_4738.z)), gradient2d(_3706, _3717)).xyz;
            }
            float3 _4788 = _4699;
            float2 _4790 = _4788.xy * _2263.detail.x;
            _4699.x = _4790.x;
            _4699.y = _4790.y;
            float3 _4802 = _4699;
            float2 _4804 = _4802.xy + float2(dot(_3578, _3720), _3578.y);
            _4699.x = _4804.x;
            _4699.y = _4804.y;
            _4699.z *= abs(dot(_3578, _3722));
            _9888 = _9866 + ((_2263.tints[_3599].xyz * _3428.x) * _9875);
            _9887 = _9773 + (_9879 * _3428.x);
            _9886 = _9865 + (fast::normalize(((_3720 * _4699.x) + (float3(0.0, 1.0, 0.0) * _4699.y)) + (_3722 * _4699.z)) * _3428.x);
            break;
        } while(false);
        _9773 = _9887;
        float2 _3739 = float2(_3684 * in.v_world_pos.x, -in.v_world_pos.y) * _2263.cliff_params.w;
        float2 _3749 = float2(_3684 * _3404.x, -_3404.y) * _2263.cliff_params.w;
        float2 _3759 = float2(_3684 * _3405.x, -_3405.y) * _2263.cliff_params.w;
        float3 _3761 = float3(_3684, 0.0, 0.0);
        float3 _3763 = float3(0.0, 0.0, _3684);
        float3 _9908;
        float3 _9909;
        float3 _9910;
        do
        {
            if (_3428.z < 0.00200000009499490261077880859375)
            {
                _9910 = _9888;
                _9909 = _9887;
                _9908 = _9886;
                break;
            }
            float3 _5078;
            float3 _9897;
            float3 _9901;
            if (_2263.detail.z > 0.5)
            {
                float2 _5245 = (_3739 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5247 = floor(_5245);
                float2 _5220 = fract(_5245);
                float3 _9889;
                float2 _9890;
                float2 _9891;
                float2 _9892;
                if ((_5220.x + _5220.y) < 1.0)
                {
                    _9892 = _5247 + float2(0.0, 1.0);
                    _9891 = _5247 + float2(1.0, 0.0);
                    _9890 = _5247;
                    _9889 = float3((1.0 - _5220.x) - _5220.y, _5220.x, _5220.y);
                }
                else
                {
                    _9892 = _5247 + float2(1.0, 0.0);
                    _9891 = _5247 + float2(0.0, 1.0);
                    _9890 = _5247 + float2(1.0);
                    _9889 = float3((_5220.x + _5220.y) - 1.0, 1.0 - _5220.x, 1.0 - _5220.y);
                }
                float3 _5298 = powr(fast::max(_9889, float3(9.9999997473787516355514526367188e-05)), float3(_2263.detail.z));
                float3 _5225 = _5298;
                _5225 = _5298 / float3(fast::max((_5225.x + _5225.y) + _5225.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5314 = spvUnsafeArray<float2, 3>({ _9890, _9891, _9892 });
                spvUnsafeArray<float2, 3> _5226 = _5314;
                spvUnsafeArray<float, 3> _5321 = spvUnsafeArray<float, 3>({ _5225.x, _5225.y, _5225.z });
                spvUnsafeArray<float, 3> _5227 = _5321;
                float _5323 = fast::clamp(_2263.detail.w, 0.0, 1.0);
                float3 _9894;
                float3 _9895;
                float3 _9896;
                _9896 = float3(0.0);
                _9895 = float3(0.0);
                _9894 = float3(0.0);
                float3 _5380;
                float3 _5394;
                float3 _5437;
                for (int _9893 = 0; _9893 < 3; _9896 = _5437, _9895 = _5394, _9894 = _5380, _9893++)
                {
                    float2 _5453 = fract(sin(float2(dot(_5226[_9893], float2(127.09999847412109375, 311.70001220703125)), dot(_5226[_9893], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5230 = _5453;
                    float _5337 = (_5230.x * 6.283185482025146484375) * _5323;
                    float _5339 = cos(_5337);
                    float _5341 = sin(_5337);
                    float2x2 _5349 = float2x2(float2(_5339, -_5341), float2(_5341, _5339));
                    float2 _5357 = _3749 * _5349;
                    float2 _5360 = _3759 * _5349;
                    float3 _5366 = float3((_3739 * _5349) + _5453, float(_3599));
                    _5380 = _9894 + (albedo_array.sample(albedo_samp, _5366.xy, uint(rint(_5366.z)), gradient2d(_5357, _5360)).xyz * _5227[_9893]);
                    _5394 = _9895 + (orm_array.sample(orm_samp, _5366.xy, uint(rint(_5366.z)), gradient2d(_5357, _5360)).xyz * _5227[_9893]);
                    float3 _5240 = (normal_array.sample(normal_samp, _5366.xy, uint(rint(_5366.z)), gradient2d(_5357, _5360)).xyz * 2.0) - float3(1.0);
                    _5437 = _9896 + (float3((_5339 * _5240.x) + (_5341 * _5240.y), ((-_5341) * _5240.x) + (_5339 * _5240.y), _5240.z) * _5227[_9893]);
                }
                _5078 = _9896;
                _9901 = _9895;
                _9897 = _9894;
            }
            else
            {
                float3 _5117 = float3(_3739, float(_3599));
                _5078 = (normal_array.sample(normal_samp, _5117.xy, uint(rint(_5117.z)), gradient2d(_3749, _3759)).xyz * 2.0) - float3(1.0);
                _9901 = orm_array.sample(orm_samp, _5117.xy, uint(rint(_5117.z)), gradient2d(_3749, _3759)).xyz;
                _9897 = albedo_array.sample(albedo_samp, _5117.xy, uint(rint(_5117.z)), gradient2d(_3749, _3759)).xyz;
            }
            float3 _5167 = _5078;
            float2 _5169 = _5167.xy * _2263.detail.x;
            _5078.x = _5169.x;
            _5078.y = _5169.y;
            float3 _5181 = _5078;
            float2 _5183 = _5181.xy + float2(dot(_3578, _3761), _3578.y);
            _5078.x = _5183.x;
            _5078.y = _5183.y;
            _5078.z *= abs(dot(_3578, _3763));
            _9910 = _9888 + ((_2263.tints[_3599].xyz * _3428.z) * _9897);
            _9909 = _9887 + (_9901 * _3428.z);
            _9908 = _9886 + (fast::normalize(((_3761 * _5078.x) + (float3(0.0, 1.0, 0.0) * _5078.y)) + (_3763 * _5078.z)) * _3428.z);
            break;
        } while(false);
        _9773 = _9909;
        float2 _3775 = in.v_world_pos.xz * _2263.cliff_params.w;
        float2 _3779 = _3572.xz * _2263.cliff_params.w;
        float2 _3783 = _3575.xz * _2263.cliff_params.w;
        float3 _9930;
        float3 _9931;
        float3 _9932;
        do
        {
            if (_3428.y < 0.00200000009499490261077880859375)
            {
                _9932 = _9910;
                _9931 = _9909;
                _9930 = _9908;
                break;
            }
            float3 _5457;
            float3 _9919;
            float3 _9923;
            if (_2263.detail.z > 0.5)
            {
                float2 _5624 = (_3775 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5626 = floor(_5624);
                float2 _5599 = fract(_5624);
                float3 _9911;
                float2 _9912;
                float2 _9913;
                float2 _9914;
                if ((_5599.x + _5599.y) < 1.0)
                {
                    _9914 = _5626 + float2(0.0, 1.0);
                    _9913 = _5626 + float2(1.0, 0.0);
                    _9912 = _5626;
                    _9911 = float3((1.0 - _5599.x) - _5599.y, _5599.x, _5599.y);
                }
                else
                {
                    _9914 = _5626 + float2(1.0, 0.0);
                    _9913 = _5626 + float2(0.0, 1.0);
                    _9912 = _5626 + float2(1.0);
                    _9911 = float3((_5599.x + _5599.y) - 1.0, 1.0 - _5599.x, 1.0 - _5599.y);
                }
                float3 _5677 = powr(fast::max(_9911, float3(9.9999997473787516355514526367188e-05)), float3(_2263.detail.z));
                float3 _5604 = _5677;
                _5604 = _5677 / float3(fast::max((_5604.x + _5604.y) + _5604.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5693 = spvUnsafeArray<float2, 3>({ _9912, _9913, _9914 });
                spvUnsafeArray<float2, 3> _5605 = _5693;
                spvUnsafeArray<float, 3> _5700 = spvUnsafeArray<float, 3>({ _5604.x, _5604.y, _5604.z });
                spvUnsafeArray<float, 3> _5606 = _5700;
                float _5702 = fast::clamp(_2263.detail.w, 0.0, 1.0);
                float3 _9916;
                float3 _9917;
                float3 _9918;
                _9918 = float3(0.0);
                _9917 = float3(0.0);
                _9916 = float3(0.0);
                float3 _5759;
                float3 _5773;
                float3 _5816;
                for (int _9915 = 0; _9915 < 3; _9918 = _5816, _9917 = _5773, _9916 = _5759, _9915++)
                {
                    float2 _5832 = fract(sin(float2(dot(_5605[_9915], float2(127.09999847412109375, 311.70001220703125)), dot(_5605[_9915], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5609 = _5832;
                    float _5716 = (_5609.x * 6.283185482025146484375) * _5702;
                    float _5718 = cos(_5716);
                    float _5720 = sin(_5716);
                    float2x2 _5728 = float2x2(float2(_5718, -_5720), float2(_5720, _5718));
                    float2 _5736 = _3779 * _5728;
                    float2 _5739 = _3783 * _5728;
                    float3 _5745 = float3((_3775 * _5728) + _5832, float(_3599));
                    _5759 = _9916 + (albedo_array.sample(albedo_samp, _5745.xy, uint(rint(_5745.z)), gradient2d(_5736, _5739)).xyz * _5606[_9915]);
                    _5773 = _9917 + (orm_array.sample(orm_samp, _5745.xy, uint(rint(_5745.z)), gradient2d(_5736, _5739)).xyz * _5606[_9915]);
                    float3 _5619 = (normal_array.sample(normal_samp, _5745.xy, uint(rint(_5745.z)), gradient2d(_5736, _5739)).xyz * 2.0) - float3(1.0);
                    _5816 = _9918 + (float3((_5718 * _5619.x) + (_5720 * _5619.y), ((-_5720) * _5619.x) + (_5718 * _5619.y), _5619.z) * _5606[_9915]);
                }
                _5457 = _9918;
                _9923 = _9917;
                _9919 = _9916;
            }
            else
            {
                float3 _5496 = float3(_3775, float(_3599));
                _5457 = (normal_array.sample(normal_samp, _5496.xy, uint(rint(_5496.z)), gradient2d(_3779, _3783)).xyz * 2.0) - float3(1.0);
                _9923 = orm_array.sample(orm_samp, _5496.xy, uint(rint(_5496.z)), gradient2d(_3779, _3783)).xyz;
                _9919 = albedo_array.sample(albedo_samp, _5496.xy, uint(rint(_5496.z)), gradient2d(_3779, _3783)).xyz;
            }
            float3 _5546 = _5457;
            float2 _5548 = _5546.xy * _2263.detail.x;
            _5457.x = _5548.x;
            _5457.y = _5548.y;
            float3 _5560 = _5457;
            float2 _5562 = _5560.xy + float2(_3578.x, dot(_3578, float3(0.0, 0.0, -1.0)));
            _5457.x = _5562.x;
            _5457.y = _5562.y;
            _5457.z *= abs(_3578.y);
            _9932 = _9910 + ((_2263.tints[_3599].xyz * _3428.y) * _9919);
            _9931 = _9909 + (_9923 * _3428.y);
            _9930 = _9908 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _5457.x) + (float3(0.0, 0.0, -1.0) * _5457.y)) + (float3(0.0, 1.0, 0.0) * _5457.z)) * _3428.y);
            break;
        } while(false);
        _9773 = _9931;
        _9934 = _9932;
        _9933 = _9930;
    }
    else
    {
        _9934 = _9866;
        _9933 = _9865;
    }
    float3 _3794 = fast::normalize(_9933);
    float _3801 = fast::clamp(_9773.z, 0.0, 1.0);
    float _9935;
    float _9936;
    float3 _9937;
    if (_2263.wet_params.w > 0.5)
    {
        float _3814 = smoothstep(0.0, fast::max(_2263.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _2263.wet_params.x);
        float _3815 = 1.0 - _3814;
        _9937 = _9934 * mix(1.0, 0.680000007152557373046875, _3815);
        _9936 = _3814;
        _9935 = _9773.y * mix(1.0, _2263.wet_params.z, _3815);
    }
    else
    {
        _9937 = _9934;
        _9936 = 1.0;
        _9935 = _9773.y;
    }
    float _3830 = fast::clamp(_9935, 0.04500000178813934326171875, 1.0);
    float _3835 = fast::max(length(_3572), length(_3575));
    float2 _3470 = float2(0.0);
    float _9985;
    float3 _9986;
    float3 _9987;
    float _9988;
    if (any(_395.weather.xyz > float3(0.0)) && (_9936 > 0.0))
    {
        float4 _3853 = float4(_2263.tints[0].w, _2263.tints[1].w, _2263.tints[2].w, _2263.tints[3].w);
        float4 _3471 = _3853;
        float3 _3474 = _3578;
        float _5861 = fast::max(_395.weather.x, 0.85000002384185791015625 * _395.weather.y) * _9936;
        float3 _9956;
        float _9963;
        float3 _9973;
        float _9976;
        if ((_5861 > 0.0) && (_3474.y > 0.0))
        {
            float _5884 = (((_5861 * smoothstep(0.0, 0.64999997615814208984375, _3474.y)) * fast::clamp(dot(_3626, _3853) + (_3612 * _3471[min(_3599, 3)]), 0.0, 1.0)) * (1.0 - _3801)) * fast::clamp((_3830 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _5893 = mix(_3830, 0.119999997317790985107421875, 0.7799999713897705078125 * _5884);
            float _9964;
            float3 _9974;
            float _9977;
            if (((_3474.y > 0.85000002384185791015625) && (_5861 > 0.449999988079071044921875)) && (_3801 < 1.0))
            {
                float2 _5906 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _6052 = floor(_5906);
                float2 _6054 = fract(_5906);
                float2 _6040 = (_6054 * _6054) * (float2(3.0) - (_6054 * 2.0));
                float3 _6093 = fract(_6052.xyx * 0.103100001811981201171875);
                float3 _6087 = _6093 + float3(dot(_6093, _6093.yzx + float3(33.3300018310546875)));
                float3 _6118 = fract((_6052 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6112 = _6118 + float3(dot(_6118, _6118.yzx + float3(33.3300018310546875)));
                float3 _6143 = fract((_6052 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6137 = _6143 + float3(dot(_6143, _6143.yzx + float3(33.3300018310546875)));
                float3 _6168 = fract((_6052 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6162 = _6168 + float3(dot(_6168, _6168.yzx + float3(33.3300018310546875)));
                float2 _5913 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _6201 = floor(_5913);
                float2 _6203 = fract(_5913);
                float2 _6189 = (_6203 * _6203) * (float2(3.0) - (_6203 * 2.0));
                float3 _6242 = fract(_6201.xyx * 0.103100001811981201171875);
                float3 _6236 = _6242 + float3(dot(_6242, _6242.yzx + float3(33.3300018310546875)));
                float3 _6267 = fract((_6201 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6261 = _6267 + float3(dot(_6267, _6267.yzx + float3(33.3300018310546875)));
                float3 _6292 = fract((_6201 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6286 = _6292 + float3(dot(_6292, _6292.yzx + float3(33.3300018310546875)));
                float3 _6317 = fract((_6201 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6311 = _6317 + float3(dot(_6317, _6317.yzx + float3(33.3300018310546875)));
                float _5916 = (0.7200000286102294921875 * mix(mix(fract((_6087.x + _6087.y) * _6087.z), fract((_6112.x + _6112.y) * _6112.z), _6040.x), mix(fract((_6137.x + _6137.y) * _6137.z), fract((_6162.x + _6162.y) * _6162.z), _6040.x), _6040.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6236.x + _6236.y) * _6236.z), fract((_6261.x + _6261.y) * _6261.z), _6189.x), mix(fract((_6286.x + _6286.y) * _6286.z), fract((_6311.x + _6311.y) * _6311.z), _6189.x), _6189.y));
                float _5931 = ((1.0 - _3801) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _3474.y)) * smoothstep(_5916, _5916 + 0.12999999523162841796875, (_5861 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _9965;
                float3 _9975;
                if (_5931 > 0.0)
                {
                    float2 _9943;
                    do
                    {
                        float _6363 = _395.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, _3835));
                        if (_6363 <= 0.0)
                        {
                            _9943 = float2(0.0);
                            break;
                        }
                        float2 _6372 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _6341 = fast::clamp(float4(_395.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _6510 = fract(floor(_6372).xyx * 0.103100001811981201171875);
                        float3 _6504 = _6510 + float3(dot(_6510, _6510.yzx + float3(33.3300018310546875)));
                        float _6528 = fract((_6504.x + _6504.y) * _6504.z);
                        float2 _6467 = (fract(_6372) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6528) - float2(0.5)) * 0.180000007152557373046875);
                        float _6469 = length(_6467);
                        float _6473 = fract((_395.sun_color.w * 1.5499999523162841796875) + _6528);
                        float _6477 = _6469 - (0.310000002384185791015625 * _6473);
                        float _6482 = fast::clamp(1.0 - (abs(_6477) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _6503 = _6467 * (((_6341.x * (((smoothstep(0.0, 0.07999999821186065673828125, _6473) * (1.0 - _6473)) * _6482) * _6482)) * sin(_6477 * 84.0)) / fast::max(_6469, 0.001000000047497451305389404296875));
                        float2 _9940;
                        if (_6341.y > 0.0)
                        {
                            float2 _6392 = (_6372 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _6599 = fract(floor(_6392).xyx * 0.103100001811981201171875);
                            float3 _6593 = _6599 + float3(dot(_6599, _6599.yzx + float3(33.3300018310546875)));
                            float _6617 = fract((_6593.x + _6593.y) * _6593.z);
                            float2 _6556 = (fract(_6392) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6617) - float2(0.5)) * 0.180000007152557373046875);
                            float _6558 = length(_6556);
                            float _6562 = fract(((_395.sun_color.w * 1.4414999485015869140625) + 0.25) + _6617);
                            float _6566 = _6558 - (0.310000002384185791015625 * _6562);
                            float _6571 = fast::clamp(1.0 - (abs(_6566) * 10.5263156890869140625), 0.0, 1.0);
                            _9940 = _6503 + (_6556 * (((_6341.y * (((smoothstep(0.0, 0.07999999821186065673828125, _6562) * (1.0 - _6562)) * _6571) * _6571)) * sin(_6566 * 84.0)) / fast::max(_6558, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9940 = _6503;
                        }
                        float2 _9941;
                        if (_6341.z > 0.0)
                        {
                            float2 _6408 = (_6372 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _6688 = fract(floor(_6408).xyx * 0.103100001811981201171875);
                            float3 _6682 = _6688 + float3(dot(_6688, _6688.yzx + float3(33.3300018310546875)));
                            float _6706 = fract((_6682.x + _6682.y) * _6682.z);
                            float2 _6645 = (fract(_6408) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6706) - float2(0.5)) * 0.180000007152557373046875);
                            float _6647 = length(_6645);
                            float _6651 = fract(((_395.sun_color.w * 1.65850007534027099609375) + 0.5) + _6706);
                            float _6655 = _6647 - (0.310000002384185791015625 * _6651);
                            float _6660 = fast::clamp(1.0 - (abs(_6655) * 10.5263156890869140625), 0.0, 1.0);
                            _9941 = _9940 + (_6645 * (((_6341.z * (((smoothstep(0.0, 0.07999999821186065673828125, _6651) * (1.0 - _6651)) * _6660) * _6660)) * sin(_6655 * 84.0)) / fast::max(_6647, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9941 = _9940;
                        }
                        float2 _9942;
                        if (_6341.w > 0.0)
                        {
                            float2 _6424 = (_6372 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _6777 = fract(floor(_6424).xyx * 0.103100001811981201171875);
                            float3 _6771 = _6777 + float3(dot(_6777, _6777.yzx + float3(33.3300018310546875)));
                            float _6795 = fract((_6771.x + _6771.y) * _6771.z);
                            float2 _6734 = (fract(_6424) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6795) - float2(0.5)) * 0.180000007152557373046875);
                            float _6736 = length(_6734);
                            float _6740 = fract(((_395.sun_color.w * 1.3329999446868896484375) + 0.75) + _6795);
                            float _6744 = _6736 - (0.310000002384185791015625 * _6740);
                            float _6749 = fast::clamp(1.0 - (abs(_6744) * 10.5263156890869140625), 0.0, 1.0);
                            _9942 = _9941 + (_6734 * (((_6341.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6740) * (1.0 - _6740)) * _6749) * _6749)) * sin(_6744 * 84.0)) / fast::max(_6736, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9942 = _9941;
                        }
                        _9943 = _9942 * (0.3400000035762786865234375 * _6363);
                        break;
                    } while(false);
                    float2 _5841 = _9943;
                    _9975 = fast::normalize(mix(_3794, fast::normalize(float3(_5841.x, 1.0, _5841.y)), float3(_5931)));
                    _9965 = mix(_5893, 0.064999997615814208984375 + (0.07500000298023223876953125 * _395.weather.y), _5931);
                }
                else
                {
                    _9975 = _3794;
                    _9965 = _5893;
                }
                _9977 = _5931;
                _9974 = _9975;
                _9964 = _9965;
            }
            else
            {
                _9977 = 0.0;
                _9974 = _3794;
                _9964 = _5893;
            }
            _9976 = _9977;
            _9973 = _9974;
            _9963 = _9964;
            _9956 = _9937 * (1.0 - (0.800000011920928955078125 * _5884));
        }
        else
        {
            _9976 = 0.0;
            _9973 = _3794;
            _9963 = _3830;
            _9956 = _9937;
        }
        float _9979;
        float _9980;
        float3 _9981;
        float _9982;
        float _9983;
        float3 _9984;
        if ((_395.weather.z > 0.0) && (_3474.y >= 0.0))
        {
            float2 _5980 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _5982 = _5980 * 1.60000002384185791015625;
            float2 _6810 = floor(_5982);
            float2 _6812 = fract(_5982);
            float2 _6798 = (_6812 * _6812) * (float2(3.0) - (_6812 * 2.0));
            float3 _6851 = fract(_6810.xyx * 0.103100001811981201171875);
            float3 _6845 = _6851 + float3(dot(_6851, _6851.yzx + float3(33.3300018310546875)));
            float3 _6876 = fract((_6810 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6870 = _6876 + float3(dot(_6876, _6876.yzx + float3(33.3300018310546875)));
            float3 _6901 = fract((_6810 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6895 = _6901 + float3(dot(_6901, _6901.yzx + float3(33.3300018310546875)));
            float3 _6926 = fract((_6810 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _6920 = _6926 + float3(dot(_6926, _6926.yzx + float3(33.3300018310546875)));
            float2 _5986 = _5980 * 7.5;
            float2 _6959 = floor(_5986);
            float2 _6961 = fract(_5986);
            float2 _6947 = (_6961 * _6961) * (float2(3.0) - (_6961 * 2.0));
            float3 _7000 = fract(_6959.xyx * 0.103100001811981201171875);
            float3 _6994 = _7000 + float3(dot(_7000, _7000.yzx + float3(33.3300018310546875)));
            float3 _7025 = fract((_6959 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7019 = _7025 + float3(dot(_7025, _7025.yzx + float3(33.3300018310546875)));
            float3 _7050 = fract((_6959 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7044 = _7050 + float3(dot(_7050, _7050.yzx + float3(33.3300018310546875)));
            float3 _7075 = fract((_6959 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7069 = _7075 + float3(dot(_7075, _7075.yzx + float3(33.3300018310546875)));
            float _5994 = ((0.7200000286102294921875 * mix(mix(fract((_6845.x + _6845.y) * _6845.z), fract((_6870.x + _6870.y) * _6870.z), _6798.x), mix(fract((_6895.x + _6895.y) * _6895.z), fract((_6920.x + _6920.y) * _6920.z), _6798.x), _6798.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6994.x + _6994.y) * _6994.z), fract((_7019.x + _7019.y) * _7019.z), _6947.x), mix(fract((_7044.x + _7044.y) * _7044.z), fract((_7069.x + _7069.y) * _7069.z), _6947.x), _6947.y))) - 0.5;
            float _5996 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _395.weather.z) + (_5994 * 0.2700000107288360595703125);
            float _6011 = (smoothstep(_5996 - 0.10999999940395355224609375, _5996 + 0.10999999940395355224609375, dot(_3578, fast::normalize(float3(_395.hemi_sky.w, 1.0, _395.hemi_ground.w)))) * fast::clamp(_395.weather.z * 4.0, 0.0, 1.0)) * _9936;
            _9984 = fast::normalize(mix(_9973, _3578, float3(0.699999988079071044921875 * _6011)));
            _9983 = _3801 * (1.0 - _6011);
            _9982 = mix(_9963, 0.4600000083446502685546875, _6011);
            _9981 = mix(_9956, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_6011));
            _9980 = _6011;
            _9979 = _9976 * (1.0 - _6011);
        }
        else
        {
            _9984 = _9973;
            _9983 = _3801;
            _9982 = _9963;
            _9981 = _9956;
            _9980 = 0.0;
            _9979 = _9976;
        }
        _3470 = float2(_9979, _9980);
        _9988 = _9983;
        _9987 = _9981;
        _9986 = _9984;
        _9985 = _9982;
    }
    else
    {
        _9988 = _3801;
        _9987 = _9937;
        _9986 = _3794;
        _9985 = _3830;
    }
    float _3891 = _9985 * _9985;
    float _3901 = sqrt(sqrt(fast::clamp((_3891 * _3891) + fast::min((dot(_3586, _3586) + dot(_3588, _3588)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float3 _3907 = _395.camera_pos.xyz - in.v_world_pos;
    float3 _3909 = fast::normalize(_3907);
    float _3913 = fast::clamp(dot(_9986, _3909), 0.0, 1.0);
    float3 _3917 = mix(float3(0.039999999105930328369140625), _9987, float3(_9988));
    float3 _9991;
    if (_3470.x > 0.0)
    {
        _9991 = _3917 - float3((0.0199999995529651641845703125 * (1.0 - _9988)) * _3470.x);
    }
    else
    {
        _9991 = _3917;
    }
    float3 _3935 = _9987 * (1.0 - _9988);
    float2 _3490 = float2(dfg_tex.sample(dfg_samp, float2(_3901, _3913), level(0.0)).xy);
    float _3951 = fast::clamp(_3490.x + _3490.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _3958 = float3(1.0) + (_9991 * ((1.0 / _3951) - 1.0));
    float3 _3966 = (_9991 * _3490.x) + float3(_3490.y);
    float3 _3985 = fast::clamp(_3966 / fast::max(float3(1.0) - ((_9991 + ((float3(1.0) - _9991) * float3(0.0476190485060214996337890625))) * (1.0 - _3951)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _3992 = mix(1.0, fast::clamp(_9773.x, 0.0, 1.0), fast::clamp(_2263.detail.y, 0.0, 1.0));
    float _10072;
    float3 _10134;
    if ((_395.flags & 4u) != 0u)
    {
        float4 _4008 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _395.inv_screen), level(0.0));
        float4 _3498 = _4008;
        float _4016 = _3992 * mix(1.0, _3498.w, fast::clamp(_395.ao_strength, 0.0, 1.0));
        float3 _3499 = (_4008.xyz * 2.0) - float3(1.0);
        _10134 = fast::normalize(mix(_9986, ((_410.right_base.xyz * _3499.x) + (_410.up_pcss.xyz * _3499.y)) - (_410.forward_falloff.xyz * _3499.z), float3(_410.features.y * fast::min(0.85000002384185791015625, 1.0 - _4016))));
        _10072 = _4016;
    }
    else
    {
        _10134 = _9986;
        _10072 = _3992;
    }
    float _7099 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _10044;
    if ((_395.flags & 2u) != 0u)
    {
        float _10043;
        do
        {
            float _7143 = dot(in.v_world_pos - _395.camera_pos.xyz, _410.forward_falloff.xyz);
            if (_7143 >= _410.splits.w)
            {
                _10043 = 1.0;
                break;
            }
            int _7164 = (_7143 > _410.splits.z) ? 3 : ((_7143 > _410.splits.y) ? 2 : int(_7143 > _410.splits.x));
            float4x4 _7115 = transpose(_410.cascade_vp[_7164]);
            float _10011;
            do
            {
                float _7261 = (_7164 < 0) ? _395.shadow_texel_bias.z : _395.shadow_texel_bias.x;
                float _9993;
                if (_7164 < 0)
                {
                    float _7273 = fast::max(_395.lamp_dir_outer[_395.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _9993 = (((fast::max(0.0, (_410.cascade_vp[_7164] * float4(in.v_world_pos, 1.0)).w) * _7261) * 2.0) * sqrt(fast::clamp(1.0 - (_7273 * _7273), 0.0, 1.0))) / _7273;
                }
                else
                {
                    _9993 = _410.world_texel[max(0, _7164)];
                }
                float4 _7320 = _410.cascade_vp[_7164] * float4(in.v_world_pos + (_3578 * ((_9993 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3578, _395.sun_dir_and_intensity.xyz) * dot(_3578, _395.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _7223 = _7320;
                if (_7223.w <= 0.0)
                {
                    _10011 = 1.0;
                    break;
                }
                float3 _7331 = _7320.xyz / float3(_7223.w);
                float3 _7224 = _7331;
                float2 _7336 = (_7331.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_7336 < float2(0.0)) || any(_7336 > float2(1.0))) || (_7224.z < 0.0)) || (_7224.z > 1.0))
                {
                    _10011 = 1.0;
                    break;
                }
                float4 _7360 = _410.cascade_vp[_7164] * float4(_3572, 0.0);
                float4 _7226 = _7360;
                float4 _7367 = _410.cascade_vp[_7164] * float4(_3575, 0.0);
                float4 _7227 = _7367;
                float3 _7228 = (_7360.xyz - (_7331 * _7226.w)) * float3(0.5, -0.5, 1.0);
                float3 _7229 = (_7367.xyz - (_7331 * _7227.w)) * float3(0.5, -0.5, 1.0);
                float _7394 = (_7228.x * _7229.y) - (_7228.y * _7229.x);
                float2 _7426 = select(fast::clamp(float2((_7228.z * _7229.y) - (_7228.y * _7229.z), (_7228.x * _7229.z) - (_7228.z * _7229.x)) / float2(_7394), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7394) < 9.9999999600419720025001879548654e-13));
                float _7443 = (_7224.z - ((_7164 < 0) ? _395.shadow_texel_bias.w : _395.shadow_texel_bias.y)) - dot(abs(_7426), float2(_7261) * 0.550000011920928955078125);
                float _10000;
                if ((_410.up_pcss.w > 0.0) && (_7164 <= 0))
                {
                    float _9995;
                    float _9996;
                    _9996 = 0.0;
                    _9995 = 0.0;
                    float _10312;
                    float _10313;
                    for (int _9994 = 0; _9994 < 16; _9996 = _10313, _9995 = _10312, _9994++)
                    {
                        float _7572 = (float(_9994) * 2.3999631404876708984375) + _7099;
                        float2 _7461 = (float2(cos(_7572), sin(_7572)) * sqrt((float(_9994) + 0.5) * 0.0625)) * (6.0 * _7261);
                        float2 _7464 = _7336 + _7461;
                        float _10006;
                        do
                        {
                            if (_7164 < 0)
                            {
                                _10006 = spot_depth.sample(spot_samp, _7464, level(0.0)).x;
                                break;
                            }
                            float3 _7607 = float3(_7464, float(_7164));
                            _10006 = sun_depth.sample(sun_samp, _7607.xy, uint(rint(_7607.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_10006 < (_7443 + dot(_7426, _7461)))
                        {
                            _10313 = _9996 + ((_7164 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_10006 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _395.lamp_pos_radius[min(5u, _395.shadow_lamp)].w)))))) : _10006);
                            _10312 = _9995 + 1.0;
                        }
                        else
                        {
                            _10313 = _9996;
                            _10312 = _9995;
                        }
                    }
                    float _10001;
                    if (_9995 > 0.0)
                    {
                        float _7506 = _9996 / _9995;
                        _10001 = fast::clamp(0.800000011920928955078125 + (((_7164 < 0) ? ((_7223.w - _7506) / fast::max(_7506, 0.1500000059604644775390625)) : ((_7224.z - _7506) / length(_7115[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _10001 = 1.7000000476837158203125;
                    }
                    _10000 = _10001;
                }
                else
                {
                    _10000 = 1.7000000476837158203125;
                }
                float _9998;
                _9998 = 0.0;
                float _7556;
                for (int _9997 = 0; _9997 < 16; _9998 = _7556, _9997++)
                {
                    float _7619 = (float(_9997) * 2.3999631404876708984375) + _7099;
                    float2 _7543 = (float2(cos(_7619), sin(_7619)) * sqrt((float(_9997) + 0.5) * 0.0625)) * (_7261 * _10000);
                    float2 _7551 = _7336 + _7543;
                    float _10003;
                    do
                    {
                        if (_7164 < 0)
                        {
                            _10003 = spot_depth.sample(spot_samp, _7551, level(0.0)).x;
                            break;
                        }
                        float3 _7654 = float3(_7551, float(_7164));
                        _10003 = sun_depth.sample(sun_samp, _7654.xy, uint(rint(_7654.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _7556 = _9998 + step(_7443 + dot(_7426, _7543), _10003);
                }
                _10011 = _9998 * 0.0625;
                break;
            } while(false);
            float _7187 = smoothstep(_410.splits[_7164] * 0.89999997615814208984375, _410.splits[_7164], _7143);
            float _10042;
            if (_7187 > 0.0)
            {
                float _10041;
                if (_7164 < 3)
                {
                    int _7195 = _7164 + 1;
                    int _7197 = _7164 + 1;
                    float4x4 _7125 = transpose(_410.cascade_vp[_7197]);
                    float _10030;
                    do
                    {
                        float _7704 = (_7195 < 0) ? _395.shadow_texel_bias.z : _395.shadow_texel_bias.x;
                        float _10012;
                        if (_7195 < 0)
                        {
                            float _7716 = fast::max(_395.lamp_dir_outer[_395.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _10012 = (((fast::max(0.0, (_410.cascade_vp[_7197] * float4(in.v_world_pos, 1.0)).w) * _7704) * 2.0) * sqrt(fast::clamp(1.0 - (_7716 * _7716), 0.0, 1.0))) / _7716;
                        }
                        else
                        {
                            _10012 = _410.world_texel[max(0, _7195)];
                        }
                        float4 _7763 = _410.cascade_vp[_7197] * float4(in.v_world_pos + (_3578 * ((_10012 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3578, _395.sun_dir_and_intensity.xyz) * dot(_3578, _395.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _7666 = _7763;
                        if (_7666.w <= 0.0)
                        {
                            _10030 = 1.0;
                            break;
                        }
                        float3 _7774 = _7763.xyz / float3(_7666.w);
                        float3 _7667 = _7774;
                        float2 _7779 = (_7774.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7779 < float2(0.0)) || any(_7779 > float2(1.0))) || (_7667.z < 0.0)) || (_7667.z > 1.0))
                        {
                            _10030 = 1.0;
                            break;
                        }
                        float4 _7803 = _410.cascade_vp[_7197] * float4(_3572, 0.0);
                        float4 _7669 = _7803;
                        float4 _7810 = _410.cascade_vp[_7197] * float4(_3575, 0.0);
                        float4 _7670 = _7810;
                        float3 _7671 = (_7803.xyz - (_7774 * _7669.w)) * float3(0.5, -0.5, 1.0);
                        float3 _7672 = (_7810.xyz - (_7774 * _7670.w)) * float3(0.5, -0.5, 1.0);
                        float _7837 = (_7671.x * _7672.y) - (_7671.y * _7672.x);
                        float2 _7869 = select(fast::clamp(float2((_7671.z * _7672.y) - (_7671.y * _7672.z), (_7671.x * _7672.z) - (_7671.z * _7672.x)) / float2(_7837), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7837) < 9.9999999600419720025001879548654e-13));
                        float _7886 = (_7667.z - ((_7195 < 0) ? _395.shadow_texel_bias.w : _395.shadow_texel_bias.y)) - dot(abs(_7869), float2(_7704) * 0.550000011920928955078125);
                        float _10019;
                        if ((_410.up_pcss.w > 0.0) && (_7195 <= 0))
                        {
                            float _10014;
                            float _10015;
                            _10015 = 0.0;
                            _10014 = 0.0;
                            float _10317;
                            float _10318;
                            for (int _10013 = 0; _10013 < 16; _10015 = _10318, _10014 = _10317, _10013++)
                            {
                                float _8015 = (float(_10013) * 2.3999631404876708984375) + _7099;
                                float2 _7904 = (float2(cos(_8015), sin(_8015)) * sqrt((float(_10013) + 0.5) * 0.0625)) * (6.0 * _7704);
                                float2 _7907 = _7779 + _7904;
                                float _10025;
                                do
                                {
                                    if (_7195 < 0)
                                    {
                                        _10025 = spot_depth.sample(spot_samp, _7907, level(0.0)).x;
                                        break;
                                    }
                                    float3 _8050 = float3(_7907, float(_7195));
                                    _10025 = sun_depth.sample(sun_samp, _8050.xy, uint(rint(_8050.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_10025 < (_7886 + dot(_7869, _7904)))
                                {
                                    _10318 = _10015 + ((_7195 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_10025 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _395.lamp_pos_radius[min(5u, _395.shadow_lamp)].w)))))) : _10025);
                                    _10317 = _10014 + 1.0;
                                }
                                else
                                {
                                    _10318 = _10015;
                                    _10317 = _10014;
                                }
                            }
                            float _10020;
                            if (_10014 > 0.0)
                            {
                                float _7949 = _10015 / _10014;
                                _10020 = fast::clamp(0.800000011920928955078125 + (((_7195 < 0) ? ((_7666.w - _7949) / fast::max(_7949, 0.1500000059604644775390625)) : ((_7667.z - _7949) / length(_7125[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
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
                        float _7999;
                        for (int _10016 = 0; _10016 < 16; _10017 = _7999, _10016++)
                        {
                            float _8062 = (float(_10016) * 2.3999631404876708984375) + _7099;
                            float2 _7986 = (float2(cos(_8062), sin(_8062)) * sqrt((float(_10016) + 0.5) * 0.0625)) * (_7704 * _10019);
                            float2 _7994 = _7779 + _7986;
                            float _10022;
                            do
                            {
                                if (_7195 < 0)
                                {
                                    _10022 = spot_depth.sample(spot_samp, _7994, level(0.0)).x;
                                    break;
                                }
                                float3 _8097 = float3(_7994, float(_7195));
                                _10022 = sun_depth.sample(sun_samp, _8097.xy, uint(rint(_8097.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _7999 = _10017 + step(_7886 + dot(_7869, _7986), _10022);
                        }
                        _10030 = _10017 * 0.0625;
                        break;
                    } while(false);
                    _10041 = _10030;
                }
                else
                {
                    _10041 = 1.0;
                }
                _10042 = mix(_10011, _10041, _7187);
            }
            else
            {
                _10042 = _10011;
            }
            _10043 = _10042;
            break;
        } while(false);
        _10044 = _10043;
    }
    else
    {
        _10044 = 1.0;
    }
    float _10045;
    if ((_395.flags & 32u) != 0u)
    {
        _10045 = _10044 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _395.inv_screen), level(0.0)).x;
    }
    else
    {
        _10045 = _10044;
    }
    float3 _8349;
    float _8141 = fast::clamp(dot(_9986, _395.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _8145 = fast::max(dot(_9986, _3909), 9.9999997473787516355514526367188e-05);
    float3 _8158 = (_3909 + _395.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_3909 + _395.sun_dir_and_intensity.xyz, _3909 + _395.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _8162 = fast::clamp(dot(_9986, _8158), 0.0, 1.0);
    float _8165 = _3901 * _3901;
    float _8168 = _8165 * _8165;
    float _8178 = (1.0 - (_8162 * _8162)) + ((_8162 * _8162) * _8168);
    do
    {
        float3 _8271 = fast::clamp(_3935, float3(0.0), float3(1.0));
        float _8275 = 1.0 / (1.0 + (0.2877933979034423828125 * _3901));
        float _8280 = _8275 * (1.0 + (0.072488211095333099365234375 * _3901));
        float _8356 = 1.0 - _8145;
        float _8313 = dot(_3909, _395.sun_dir_and_intensity.xyz) - (_8145 * _8141);
        float _8377 = 1.0 - _8141;
        _8349 = (((_8271 * _8275) * (1.0 + (_3901 * ((_8313 > 0.0) ? (_8313 / fast::max(fast::max(_8145, _8141), 9.9999999747524270787835121154785e-07)) : _8313)))) + ((((((_8271 * _8271) * _8280) / fast::max(float3(1.0) - (_8271 * (1.0 - _8280)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_8275 * (1.0 + ((_3901 * _8356) * (0.057108528912067413330078125 + (_8356 * (0.4918818771839141845703125 + (_8356 * ((-0.332181453704833984375) + (_8356 * 0.071442998945713043212890625))))))))))) * (1.0 - (_8275 * (1.0 + ((_3901 * _8377) * (0.057108528912067413330078125 + (_8377 * (0.4918818771839141845703125 + (_8377 * ((-0.332181453704833984375) + (_8377 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _8280, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _4119 = ((((((float3(1.0) - _3985) * _8349) + (((_9991 + ((float3(1.0) - _9991) * powr(1.0 - fast::clamp(dot(_3909, _8158), 0.0, 1.0), 5.0))) * ((_8168 / ((3.1415927410125732421875 * _8178) * _8178)) * (0.5 / fast::max((_8141 * sqrt(((_8145 * _8145) * (1.0 - _8168)) + _8168)) + (_8145 * sqrt(((_8141 * _8141) * (1.0 - _8168)) + _8168)), 9.9999999747524270787835121154785e-07)))) * _3958)) * _8141) * _395.sun_color.xyz) * _395.sun_dir_and_intensity.w) * (_10045 * mix(1.0, fast::clamp((fast::clamp(dot(_9986, _395.sun_dir_and_intensity.xyz), 0.0, 1.0) + ((2.0 * _10072) * _10072)) - 1.0, 0.0, 1.0), 0.75));
    float3 _10203;
    if (_3470.y > 0.0)
    {
        float3 _8437 = floor((in.v_world_pos + (_3909 * 0.0599999986588954925537109375)) * 32.0);
        float3 _8398 = _8437;
        float3 _8475 = fract((_8437.xz + (float2(7.099999904632568359375, 5.30000019073486328125) * _8398.y)).xyx * 0.103100001811981201171875);
        float3 _8469 = _8475 + float3(dot(_8475, _8475.yzx + float3(33.3300018310546875)));
        _10203 = _4119 + ((((((float3(0.64999997615814208984375, 0.800000011920928955078125, 1.0) * ((0.0599999986588954925537109375 * fast::clamp((dot(_9986, _395.sun_dir_and_intensity.xyz) + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0)) + (0.0900000035762786865234375 * powr(1.0 - fast::clamp(dot(_9986, _3909), 0.0, 1.0), 3.0)))) + float3((powr(fract((_8469.x + _8469.y) * _8469.z), 36.0) * powr(fast::clamp(dot(_9986, (_3909 + _395.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_3909 + _395.sun_dir_and_intensity.xyz, _3909 + _395.sun_dir_and_intensity.xyz), 9.9999999747524270787835121154785e-07))), 0.0, 1.0), 10.0)) * (1.0 - smoothstep(0.014999999664723873138427734375, 0.04500000178813934326171875, _3835)))) * _3470.y) * _395.sun_color.xyz) * _395.sun_dir_and_intensity.w) * _10045);
    }
    else
    {
        _10203 = _4119;
    }
    float3 _10202;
    if ((_395.flags & 8u) != 0u)
    {
        float3 _10204;
        _10204 = _10203;
        float3 _4187;
        for (uint _10121 = 0u; _10121 < min(6u, _395.lamp_count); _10204 = _4187, _10121++)
        {
            float3 _8517 = _395.lamp_pos_radius[_10121].xyz - in.v_world_pos;
            float _8521 = fast::max(dot(_8517, _8517), 9.9999999747524270787835121154785e-07);
            float3 _8525 = _8517 * rsqrt(_8521);
            float _8534 = _8521 / fast::max(_395.lamp_pos_radius[_10121].w * _395.lamp_pos_radius[_10121].w, 9.9999999747524270787835121154785e-07);
            float _8539 = fast::clamp(1.0 - (_8534 * _8534), 0.0, 1.0);
            float _8545 = (_8539 * _8539) / fast::max(_8521, 0.00999999977648258209228515625);
            float _10237;
            if (_395.lamp_inner_spot[_10121].y > 0.5)
            {
                float _8571 = _8545 * smoothstep(_395.lamp_dir_outer[_10121].w, fast::max(_395.lamp_dir_outer[_10121].w + 9.9999997473787516355514526367188e-06, _395.lamp_inner_spot[_10121].x), dot(-_8525, _395.lamp_dir_outer[_10121].xyz));
                float _10238;
                if (_10121 == _395.shadow_lamp)
                {
                    float _10227;
                    do
                    {
                        float _8648 = fast::max(_395.lamp_dir_outer[_395.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _8695 = _395.spot_light_vp * float4(in.v_world_pos + (_3578 * ((((((fast::max(0.0, (_395.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _395.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_8648 * _8648), 0.0, 1.0))) / _8648) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3578, _8525) * dot(_3578, _8525)), 0.0, 1.0)))), 1.0);
                        float4 _8598 = _8695;
                        if (_8598.w <= 0.0)
                        {
                            _10227 = 1.0;
                            break;
                        }
                        float3 _8706 = _8695.xyz / float3(_8598.w);
                        float3 _8599 = _8706;
                        float2 _8711 = (_8706.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_8711 < float2(0.0)) || any(_8711 > float2(1.0))) || (_8599.z < 0.0)) || (_8599.z > 1.0))
                        {
                            _10227 = 1.0;
                            break;
                        }
                        float4 _8735 = _395.spot_light_vp * float4(_3572, 0.0);
                        float4 _8601 = _8735;
                        float4 _8742 = _395.spot_light_vp * float4(_3575, 0.0);
                        float4 _8602 = _8742;
                        float3 _8603 = (_8735.xyz - (_8706 * _8601.w)) * float3(0.5, -0.5, 1.0);
                        float3 _8604 = (_8742.xyz - (_8706 * _8602.w)) * float3(0.5, -0.5, 1.0);
                        float _8769 = (_8603.x * _8604.y) - (_8603.y * _8604.x);
                        float2 _8801 = select(fast::clamp(float2((_8603.z * _8604.y) - (_8603.y * _8604.z), (_8603.x * _8604.z) - (_8603.z * _8604.x)) / float2(_8769), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8769) < 9.9999999600419720025001879548654e-13));
                        float _8818 = (_8599.z - _395.shadow_texel_bias.w) - dot(abs(_8801), float2(_395.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _10216;
                        if (_410.up_pcss.w > 0.0)
                        {
                            float _10211;
                            float _10212;
                            _10212 = 0.0;
                            _10211 = 0.0;
                            float _10360;
                            float _10361;
                            for (int _10210 = 0; _10210 < 16; _10212 = _10361, _10211 = _10360, _10210++)
                            {
                                float _8972;
                                float _8947 = (float(_10210) * 2.3999631404876708984375) + _7099;
                                float2 _8836 = (float2(cos(_8947), sin(_8947)) * sqrt((float(_10210) + 0.5) * 0.0625)) * (6.0 * _395.shadow_texel_bias.z);
                                do
                                {
                                    _8972 = spot_depth.sample(spot_samp, (_8711 + _8836), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_8972 < (_8818 + dot(_8801, _8836)))
                                {
                                    _10361 = _10212 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_8972 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _395.lamp_pos_radius[min(5u, _395.shadow_lamp)].w))))));
                                    _10360 = _10211 + 1.0;
                                }
                                else
                                {
                                    _10361 = _10212;
                                    _10360 = _10211;
                                }
                            }
                            float _10217;
                            if (_10211 > 0.0)
                            {
                                float _8881 = _10212 / _10211;
                                _10217 = fast::clamp(0.800000011920928955078125 + (((_8598.w - _8881) / fast::max(_8881, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _10217 = 1.7000000476837158203125;
                            }
                            _10216 = _10217;
                        }
                        else
                        {
                            _10216 = 1.7000000476837158203125;
                        }
                        float _10214;
                        _10214 = 0.0;
                        float _8931;
                        for (int _10213 = 0; _10213 < 16; _10214 = _8931, _10213++)
                        {
                            float _9019;
                            float _8994 = (float(_10213) * 2.3999631404876708984375) + _7099;
                            float2 _8918 = (float2(cos(_8994), sin(_8994)) * sqrt((float(_10213) + 0.5) * 0.0625)) * (_395.shadow_texel_bias.z * _10216);
                            do
                            {
                                _9019 = spot_depth.sample(spot_samp, (_8711 + _8918), level(0.0)).x;
                                break;
                            } while(false);
                            _8931 = _10214 + step(_8818 + dot(_8801, _8918), _9019);
                        }
                        _10227 = _10214 * 0.0625;
                        break;
                    } while(false);
                    _10238 = _8571 * _10227;
                }
                else
                {
                    _10238 = _8571;
                }
                _10237 = _10238;
            }
            else
            {
                _10237 = _8545;
            }
            float3 _9267;
            float _9059 = fast::clamp(dot(_9986, _8525), 0.0, 1.0);
            float _9063 = fast::max(dot(_9986, _3909), 9.9999997473787516355514526367188e-05);
            float3 _9076 = (_3909 + _8525) * rsqrt(fast::max(dot(_3909 + _8525, _3909 + _8525), 9.9999999392252902907785028219223e-09));
            float _9080 = fast::clamp(dot(_9986, _9076), 0.0, 1.0);
            float _9083 = _3901 * _3901;
            float _9086 = _9083 * _9083;
            float _9096 = (1.0 - (_9080 * _9080)) + ((_9080 * _9080) * _9086);
            do
            {
                float3 _9189 = fast::clamp(_3935, float3(0.0), float3(1.0));
                float _9193 = 1.0 / (1.0 + (0.2877933979034423828125 * _3901));
                float _9198 = _9193 * (1.0 + (0.072488211095333099365234375 * _3901));
                float _9274 = 1.0 - _9063;
                float _9231 = dot(_3909, _8525) - (_9063 * _9059);
                float _9295 = 1.0 - _9059;
                _9267 = (((_9189 * _9193) * (1.0 + (_3901 * ((_9231 > 0.0) ? (_9231 / fast::max(fast::max(_9063, _9059), 9.9999999747524270787835121154785e-07)) : _9231)))) + ((((((_9189 * _9189) * _9198) / fast::max(float3(1.0) - (_9189 * (1.0 - _9198)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_9193 * (1.0 + ((_3901 * _9274) * (0.057108528912067413330078125 + (_9274 * (0.4918818771839141845703125 + (_9274 * ((-0.332181453704833984375) + (_9274 * 0.071442998945713043212890625))))))))))) * (1.0 - (_9193 * (1.0 + ((_3901 * _9295) * (0.057108528912067413330078125 + (_9295 * (0.4918818771839141845703125 + (_9295 * ((-0.332181453704833984375) + (_9295 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _9198, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _4187 = _10204 + (((((((float3(1.0) - _3985) * _9267) + (((_9991 + ((float3(1.0) - _9991) * powr(1.0 - fast::clamp(dot(_3909, _9076), 0.0, 1.0), 5.0))) * ((_9086 / ((3.1415927410125732421875 * _9096) * _9096)) * (0.5 / fast::max((_9059 * sqrt(((_9063 * _9063) * (1.0 - _9086)) + _9086)) + (_9063 * sqrt(((_9059 * _9059) * (1.0 - _9086)) + _9086)), 9.9999999747524270787835121154785e-07)))) * _3958)) * _9059) * _395.lamp_color_intensity[_10121].xyz) * _395.lamp_color_intensity[_10121].w) * _10237);
        }
        _10202 = _10204;
    }
    else
    {
        _10202 = _10203;
    }
    float3 _4212 = select(float3(_10072), float3(_10072) / fast::max(float3(1.0) - (fast::clamp(_3935, float3(0.0), float3(1.0)) * (1.0 - _10072)), float3(9.9999997473787516355514526367188e-06)), bool3(_410.features.x > 0.0));
    float _4225 = fast::clamp((powr(fast::max(_3913 + _10072, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _3901) - 1.0)) - 1.0) + _10072, 0.0, 1.0);
    float3 _4229 = reflect(-_3909, _9986);
    float3 _10207;
    if ((_395.flags & 16u) != 0u)
    {
        float3 _4244 = env_tex.sample(env_samp, _4229, level(_3901 * _395.max_lod)).xyz;
        float3 _10194;
        do
        {
            if (_395.weather.w <= 0.0)
            {
                _10194 = _4244;
                break;
            }
            _10194 = mix(_4244, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4244, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_395.weather.w));
            break;
        } while(false);
        float3 _3552 = _10134;
        float3 _9424 = ((((_395.sh[0].xyz * 0.2820949852466583251953125) + ((((_395.sh[1].xyz * _3552.y) + (_395.sh[2].xyz * _3552.z)) + (_395.sh[3].xyz * _3552.x)) * 0.48860299587249755859375)) + (((((_395.sh[4].xyz * _3552.x) * _3552.y) + ((_395.sh[5].xyz * _3552.y) * _3552.z)) + ((_395.sh[7].xyz * _3552.x) * _3552.z)) * 1.09254801273345947265625)) + ((_395.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _3552.z) * _3552.z) - 1.0))) + ((_395.sh[8].xyz * 0.546274006366729736328125) * ((_3552.x * _3552.x) - (_3552.y * _3552.y)));
        float3 _9425 = fast::max(float3(0.0), _9424);
        float3 _10196;
        do
        {
            if (_395.weather.w <= 0.0)
            {
                _10196 = _9425;
                break;
            }
            _10196 = mix(_9425, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9425, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_395.weather.w));
            break;
        } while(false);
        float3 _9507;
        float3 _4257 = (_10196 * _395.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _9471 = fast::clamp(_3935, float3(0.0), float3(1.0));
            float _9475 = 1.0 / (1.0 + (0.2877933979034423828125 * _3901));
            float _9480 = _9475 * (1.0 + (0.072488211095333099365234375 * _3901));
            float _9556 = 1.0 - _3913;
            float _9572 = _9475 * (1.0 + ((_3901 * _9556) * (0.057108528912067413330078125 + (_9556 * (0.4918818771839141845703125 + (_9556 * ((-0.332181453704833984375) + (_9556 * 0.071442998945713043212890625))))))));
            _9507 = (_9471 * _9572) + ((((_9471 * _9471) * _9480) / fast::max(float3(1.0) - (_9471 * (1.0 - _9480)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _9572));
            break;
        } while(false);
        _10207 = (((_4257 * _9507) * (float3(1.0) - _3985)) * _4212) + ((((_10194 * _395.ibl_strength) * _3966) + (_4257 * fast::max(float3(0.0), _3985 - _3966))) * _4225);
    }
    else
    {
        float3 _3560 = _10134;
        float3 _9609 = mix(_395.hemi_ground.xyz, _395.hemi_sky.xyz, float3((_3560.y * 0.5) + 0.5));
        float3 _10157;
        do
        {
            if (_395.weather.w <= 0.0)
            {
                _10157 = _9609;
                break;
            }
            _10157 = mix(_9609, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9609, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_395.weather.w));
            break;
        } while(false);
        float3 _3561 = _4229;
        float3 _9649 = mix(_395.hemi_ground.xyz, _395.hemi_sky.xyz, float3((_3561.y * 0.5) + 0.5));
        float3 _10187;
        do
        {
            if (_395.weather.w <= 0.0)
            {
                _10187 = _9649;
                break;
            }
            _10187 = mix(_9649, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9649, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_395.weather.w));
            break;
        } while(false);
        _10207 = ((_10157 * _3935) * _4212) + (((_10187 * mix(0.25 * _9988, 1.0, _3470.x)) * (_9991 + ((float3(1.0) - _9991) * powr(1.0 - fast::clamp(_3913, 0.0, 1.0), 5.0)))) * _4225);
    }
    float3 _4308 = _10202 + _10207;
    float3 _3565 = _3907;
    float3 _10208;
    if (((_395.flags & 1u) != 0u) && (_395.fog_color_density.w > 0.0))
    {
        float _9704 = fast::max(_410.forward_falloff.w, 0.0);
        float _9710 = fast::clamp((-_3565.y) * _9704, -40.0, 40.0);
        _10208 = mix((_395.fog_color_density.xyz + (((_395.sun_color.xyz * _395.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_3909, _395.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _4308, float3(exp(((-(_395.fog_color_density.w * exp(fast::clamp((_410.right_base.w - _395.camera_pos.y) * _9704, -40.0, 40.0)))) * length(_3907)) * ((abs(_9710) < 0.001000000047497451305389404296875) ? (1.0 - (_9710 * 0.5)) : ((1.0 - exp(-_9710)) / _9710)))));
    }
    else
    {
        _10208 = _4308;
    }
    out._entryPointOutput = float4(_10208, 1.0);
    return out;
}
