#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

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

struct WaterFragUniform
{
    float4 shallow_clarity;
    float4 deep_foam;
    float4 foam_emissive;
    float4 ripple;
    float4 depth_wave;
};

constant float _5118 = {};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 world_pos [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant WaterFragUniform& _1328 [[buffer(0)]], constant PbrSceneUniform& _376 [[buffer(1)]], constant CascadeUniform& _391 [[buffer(2)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> ripple_tex [[texture(1)]], texturecube<float> env_tex [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], sampler scene_depth_samp [[sampler(0)]], sampler ripple_samp [[sampler(1)]], sampler env_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _2044 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _376.inv_screen), level(0.0));
    float _2045 = _2044.x;
    float _2496 = (_1328.depth_wave.z > 0.5) ? ((_1328.depth_wave.y - _2045) / _1328.depth_wave.x) : (_1328.depth_wave.y / (_2045 + _1328.depth_wave.x));
    float _2516 = (_1328.depth_wave.z > 0.5) ? ((_1328.depth_wave.y - gl_FragCoord.z) / _1328.depth_wave.x) : (_1328.depth_wave.y / (gl_FragCoord.z + _1328.depth_wave.x));
    if (_2496 < (_2516 - 9.9999997473787516355514526367188e-05))
    {
        discard_fragment();
    }
    float3 _2060 = _376.camera_pos.xyz - in.world_pos;
    float3 _2071 = select(fast::normalize(_2060), -_391.forward_falloff.xyz, bool3(_1328.depth_wave.z > 0.5));
    float3 _1956 = _2071;
    float _2088 = (fast::max(_2496 - _2516, 0.0) / fast::max(dot(-_2071, _391.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_1956.y);
    float2 _2117 = in.world_pos.xz * _1328.ripple.x;
    float2 _1962 = _2117;
    float3 _1963 = (ripple_tex.sample(ripple_samp, (_2117 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_1328.ripple.z * _1328.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _1965 = (ripple_tex.sample(ripple_samp, ((float2((_1962.x * 0.800000011920928955078125) - (_1962.y * 0.60000002384185791015625), (_1962.x * 0.60000002384185791015625) + (_1962.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_1328.ripple.z * _1328.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float2 _1967 = (float2(_1963.x, -_1963.y) + float2((_1965.x * 0.800000011920928955078125) - (_1965.y * 0.60000002384185791015625), -((_1965.x * 0.60000002384185791015625) + (_1965.y * 0.800000011920928955078125)))) - (float3(_5118, (float2(0.829999983310699462890625, 0.4199999868869781494140625) * (0.64999997615814208984375 * cos(dot(in.world_pos.xz, float2(0.829999983310699462890625, 0.4199999868869781494140625)) + (_1328.ripple.z * 1.10000002384185791015625)))) + (float2(-0.670000016689300537109375, 1.309999942779541015625) * (0.3499999940395355224609375 * cos(dot(in.world_pos.xz, float2(-0.670000016689300537109375, 1.309999942779541015625)) + (_1328.ripple.z * 1.730000019073486328125))))) * _1328.depth_wave.w).yz;
    float3 _2200 = fast::normalize(float3(_1967.x, fast::max(_1963.z * _1965.z, 0.20000000298023223876953125), _1967.y));
    float3 _4861;
    float3 _4862;
    if (_1956.y < 0.0)
    {
        _4862 = float3(-0.0, -1.0, -0.0);
        _4861 = -_2200;
    }
    else
    {
        _4862 = float3(0.0, 1.0, 0.0);
        _4861 = _2200;
    }
    float3 _2211 = dfdx(in.world_pos);
    float3 _2213 = dfdy(in.world_pos);
    float3 _2215 = dfdx(_4861);
    float3 _2217 = dfdy(_4861);
    float _2230 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_2215, _2215) + dot(_2217, _2217)), 0.180000007152557373046875), 0.0, 1.0)));
    float _2566 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _2242 = _376.sun_color.xyz * _376.sun_dir_and_intensity.w;
    float3 _4959;
    if ((_376.flags & 2u) != 0u)
    {
        float _4913;
        do
        {
            float _2602 = dot(in.world_pos - _376.camera_pos.xyz, _391.forward_falloff.xyz);
            if (_2602 >= _391.splits.w)
            {
                _4913 = 1.0;
                break;
            }
            int _2623 = (_2602 > _391.splits.z) ? 3 : ((_2602 > _391.splits.y) ? 2 : int(_2602 > _391.splits.x));
            float4x4 _2574 = transpose(_391.cascade_vp[_2623]);
            float _4881;
            do
            {
                float _2720 = (_2623 < 0) ? _376.shadow_texel_bias.z : _376.shadow_texel_bias.x;
                float _4863;
                if (_2623 < 0)
                {
                    float _2732 = fast::max(_376.lamp_dir_outer[_376.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _4863 = (((fast::max(0.0, (_391.cascade_vp[_2623] * float4(in.world_pos, 1.0)).w) * _2720) * 2.0) * sqrt(fast::clamp(1.0 - (_2732 * _2732), 0.0, 1.0))) / _2732;
                }
                else
                {
                    _4863 = _391.world_texel[max(0, _2623)];
                }
                float4 _2779 = _391.cascade_vp[_2623] * float4(in.world_pos + (_4862 * ((_4863 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4862, _376.sun_dir_and_intensity.xyz) * dot(_4862, _376.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _2682 = _2779;
                if (_2682.w <= 0.0)
                {
                    _4881 = 1.0;
                    break;
                }
                float3 _2790 = _2779.xyz / float3(_2682.w);
                float3 _2683 = _2790;
                float2 _2795 = (_2790.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_2795 < float2(0.0)) || any(_2795 > float2(1.0))) || (_2683.z < 0.0)) || (_2683.z > 1.0))
                {
                    _4881 = 1.0;
                    break;
                }
                float4 _2819 = _391.cascade_vp[_2623] * float4(_2211, 0.0);
                float4 _2685 = _2819;
                float4 _2826 = _391.cascade_vp[_2623] * float4(_2213, 0.0);
                float4 _2686 = _2826;
                float3 _2687 = (_2819.xyz - (_2790 * _2685.w)) * float3(0.5, -0.5, 1.0);
                float3 _2688 = (_2826.xyz - (_2790 * _2686.w)) * float3(0.5, -0.5, 1.0);
                float _2853 = (_2687.x * _2688.y) - (_2687.y * _2688.x);
                float2 _2885 = select(fast::clamp(float2((_2687.z * _2688.y) - (_2687.y * _2688.z), (_2687.x * _2688.z) - (_2687.z * _2688.x)) / float2(_2853), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_2853) < 9.9999999600419720025001879548654e-13));
                float _2902 = (_2683.z - ((_2623 < 0) ? _376.shadow_texel_bias.w : _376.shadow_texel_bias.y)) - dot(abs(_2885), float2(_2720) * 0.550000011920928955078125);
                float _4870;
                if ((_391.up_pcss.w > 0.0) && (_2623 <= 0))
                {
                    float _4865;
                    float _4866;
                    _4866 = 0.0;
                    _4865 = 0.0;
                    float _5088;
                    float _5089;
                    for (int _4864 = 0; _4864 < 16; _4866 = _5089, _4865 = _5088, _4864++)
                    {
                        float _3031 = (float(_4864) * 2.3999631404876708984375) + _2566;
                        float2 _2920 = (float2(cos(_3031), sin(_3031)) * sqrt((float(_4864) + 0.5) * 0.0625)) * (6.0 * _2720);
                        float2 _2923 = _2795 + _2920;
                        float _4876;
                        do
                        {
                            if (_2623 < 0)
                            {
                                _4876 = spot_depth.sample(spot_samp, _2923, level(0.0)).x;
                                break;
                            }
                            float3 _3066 = float3(_2923, float(_2623));
                            _4876 = sun_depth.sample(sun_samp, _3066.xy, uint(rint(_3066.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_4876 < (_2902 + dot(_2885, _2920)))
                        {
                            _5089 = _4866 + ((_2623 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4876 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _376.lamp_pos_radius[min(5u, _376.shadow_lamp)].w)))))) : _4876);
                            _5088 = _4865 + 1.0;
                        }
                        else
                        {
                            _5089 = _4866;
                            _5088 = _4865;
                        }
                    }
                    float _4871;
                    if (_4865 > 0.0)
                    {
                        float _2965 = _4866 / _4865;
                        _4871 = fast::clamp(0.800000011920928955078125 + (((_2623 < 0) ? ((_2682.w - _2965) / fast::max(_2965, 0.1500000059604644775390625)) : ((_2683.z - _2965) / length(_2574[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _4871 = 1.7000000476837158203125;
                    }
                    _4870 = _4871;
                }
                else
                {
                    _4870 = 1.7000000476837158203125;
                }
                float _4868;
                _4868 = 0.0;
                float _3015;
                for (int _4867 = 0; _4867 < 16; _4868 = _3015, _4867++)
                {
                    float _3078 = (float(_4867) * 2.3999631404876708984375) + _2566;
                    float2 _3002 = (float2(cos(_3078), sin(_3078)) * sqrt((float(_4867) + 0.5) * 0.0625)) * (_2720 * _4870);
                    float2 _3010 = _2795 + _3002;
                    float _4873;
                    do
                    {
                        if (_2623 < 0)
                        {
                            _4873 = spot_depth.sample(spot_samp, _3010, level(0.0)).x;
                            break;
                        }
                        float3 _3113 = float3(_3010, float(_2623));
                        _4873 = sun_depth.sample(sun_samp, _3113.xy, uint(rint(_3113.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3015 = _4868 + step(_2902 + dot(_2885, _3002), _4873);
                }
                _4881 = _4868 * 0.0625;
                break;
            } while(false);
            float _2646 = smoothstep(_391.splits[_2623] * 0.89999997615814208984375, _391.splits[_2623], _2602);
            float _4912;
            if (_2646 > 0.0)
            {
                float _4911;
                if (_2623 < 3)
                {
                    int _2654 = _2623 + 1;
                    int _2656 = _2623 + 1;
                    float4x4 _2584 = transpose(_391.cascade_vp[_2656]);
                    float _4900;
                    do
                    {
                        float _3163 = (_2654 < 0) ? _376.shadow_texel_bias.z : _376.shadow_texel_bias.x;
                        float _4882;
                        if (_2654 < 0)
                        {
                            float _3175 = fast::max(_376.lamp_dir_outer[_376.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _4882 = (((fast::max(0.0, (_391.cascade_vp[_2656] * float4(in.world_pos, 1.0)).w) * _3163) * 2.0) * sqrt(fast::clamp(1.0 - (_3175 * _3175), 0.0, 1.0))) / _3175;
                        }
                        else
                        {
                            _4882 = _391.world_texel[max(0, _2654)];
                        }
                        float4 _3222 = _391.cascade_vp[_2656] * float4(in.world_pos + (_4862 * ((_4882 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4862, _376.sun_dir_and_intensity.xyz) * dot(_4862, _376.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3125 = _3222;
                        if (_3125.w <= 0.0)
                        {
                            _4900 = 1.0;
                            break;
                        }
                        float3 _3233 = _3222.xyz / float3(_3125.w);
                        float3 _3126 = _3233;
                        float2 _3238 = (_3233.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3238 < float2(0.0)) || any(_3238 > float2(1.0))) || (_3126.z < 0.0)) || (_3126.z > 1.0))
                        {
                            _4900 = 1.0;
                            break;
                        }
                        float4 _3262 = _391.cascade_vp[_2656] * float4(_2211, 0.0);
                        float4 _3128 = _3262;
                        float4 _3269 = _391.cascade_vp[_2656] * float4(_2213, 0.0);
                        float4 _3129 = _3269;
                        float3 _3130 = (_3262.xyz - (_3233 * _3128.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3131 = (_3269.xyz - (_3233 * _3129.w)) * float3(0.5, -0.5, 1.0);
                        float _3296 = (_3130.x * _3131.y) - (_3130.y * _3131.x);
                        float2 _3328 = select(fast::clamp(float2((_3130.z * _3131.y) - (_3130.y * _3131.z), (_3130.x * _3131.z) - (_3130.z * _3131.x)) / float2(_3296), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3296) < 9.9999999600419720025001879548654e-13));
                        float _3345 = (_3126.z - ((_2654 < 0) ? _376.shadow_texel_bias.w : _376.shadow_texel_bias.y)) - dot(abs(_3328), float2(_3163) * 0.550000011920928955078125);
                        float _4889;
                        if ((_391.up_pcss.w > 0.0) && (_2654 <= 0))
                        {
                            float _4884;
                            float _4885;
                            _4885 = 0.0;
                            _4884 = 0.0;
                            float _5093;
                            float _5094;
                            for (int _4883 = 0; _4883 < 16; _4885 = _5094, _4884 = _5093, _4883++)
                            {
                                float _3474 = (float(_4883) * 2.3999631404876708984375) + _2566;
                                float2 _3363 = (float2(cos(_3474), sin(_3474)) * sqrt((float(_4883) + 0.5) * 0.0625)) * (6.0 * _3163);
                                float2 _3366 = _3238 + _3363;
                                float _4895;
                                do
                                {
                                    if (_2654 < 0)
                                    {
                                        _4895 = spot_depth.sample(spot_samp, _3366, level(0.0)).x;
                                        break;
                                    }
                                    float3 _3509 = float3(_3366, float(_2654));
                                    _4895 = sun_depth.sample(sun_samp, _3509.xy, uint(rint(_3509.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4895 < (_3345 + dot(_3328, _3363)))
                                {
                                    _5094 = _4885 + ((_2654 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4895 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _376.lamp_pos_radius[min(5u, _376.shadow_lamp)].w)))))) : _4895);
                                    _5093 = _4884 + 1.0;
                                }
                                else
                                {
                                    _5094 = _4885;
                                    _5093 = _4884;
                                }
                            }
                            float _4890;
                            if (_4884 > 0.0)
                            {
                                float _3408 = _4885 / _4884;
                                _4890 = fast::clamp(0.800000011920928955078125 + (((_2654 < 0) ? ((_3125.w - _3408) / fast::max(_3408, 0.1500000059604644775390625)) : ((_3126.z - _3408) / length(_2584[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _4890 = 1.7000000476837158203125;
                            }
                            _4889 = _4890;
                        }
                        else
                        {
                            _4889 = 1.7000000476837158203125;
                        }
                        float _4887;
                        _4887 = 0.0;
                        float _3458;
                        for (int _4886 = 0; _4886 < 16; _4887 = _3458, _4886++)
                        {
                            float _3521 = (float(_4886) * 2.3999631404876708984375) + _2566;
                            float2 _3445 = (float2(cos(_3521), sin(_3521)) * sqrt((float(_4886) + 0.5) * 0.0625)) * (_3163 * _4889);
                            float2 _3453 = _3238 + _3445;
                            float _4892;
                            do
                            {
                                if (_2654 < 0)
                                {
                                    _4892 = spot_depth.sample(spot_samp, _3453, level(0.0)).x;
                                    break;
                                }
                                float3 _3556 = float3(_3453, float(_2654));
                                _4892 = sun_depth.sample(sun_samp, _3556.xy, uint(rint(_3556.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _3458 = _4887 + step(_3345 + dot(_3328, _3445), _4892);
                        }
                        _4900 = _4887 * 0.0625;
                        break;
                    } while(false);
                    _4911 = _4900;
                }
                else
                {
                    _4911 = 1.0;
                }
                _4912 = mix(_4881, _4911, _2646);
            }
            else
            {
                _4912 = _4881;
            }
            _4913 = _4912;
            break;
        } while(false);
        _4959 = _2242 * _4913;
    }
    else
    {
        _4959 = _2242;
    }
    float _3586 = fast::clamp(dot(_4861, _376.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _3590 = fast::max(dot(_4861, _2071), 9.9999997473787516355514526367188e-05);
    float3 _3603 = (_2071 + _376.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2071 + _376.sun_dir_and_intensity.xyz, _2071 + _376.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _3607 = fast::clamp(dot(_4861, _3603), 0.0, 1.0);
    float _3610 = _2230 * _2230;
    float _3613 = _3610 * _3610;
    float _3623 = (1.0 - (_3607 * _3607)) + ((_3607 * _3607) * _3613);
    float3 _2263 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2071, _3603), 0.0, 1.0), 5.0))) * ((_3613 / ((3.1415927410125732421875 * _3623) * _3623)) * (0.5 / fast::max((_3586 * sqrt(((_3590 * _3590) * (1.0 - _3613)) + _3613)) + (_3590 * sqrt(((_3586 * _3586) * (1.0 - _3613)) + _3613)), 9.9999999747524270787835121154785e-07)))) * _3586) * _4959;
    float3 _2271 = (_4959 * fast::clamp(dot(_4862, _376.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _4989;
    float3 _4995;
    if ((_376.flags & 8u) != 0u)
    {
        float3 _4990;
        float3 _4996;
        _4996 = _2263;
        _4990 = _2271;
        float3 _2310;
        float3 _2320;
        for (uint _4983 = 0u; _4983 < min(6u, _376.lamp_count); _4996 = _2310, _4990 = _2320, _4983++)
        {
            float3 _3862 = _376.lamp_pos_radius[_4983].xyz - in.world_pos;
            float _3866 = fast::max(dot(_3862, _3862), 9.9999999747524270787835121154785e-07);
            float3 _3870 = _3862 * rsqrt(_3866);
            float _3879 = _3866 / fast::max(_376.lamp_pos_radius[_4983].w * _376.lamp_pos_radius[_4983].w, 9.9999999747524270787835121154785e-07);
            float _3884 = fast::clamp(1.0 - (_3879 * _3879), 0.0, 1.0);
            float _3890 = (_3884 * _3884) / fast::max(_3866, 0.00999999977648258209228515625);
            float _5026;
            if (_376.lamp_inner_spot[_4983].y > 0.5)
            {
                float _3916 = _3890 * smoothstep(_376.lamp_dir_outer[_4983].w, fast::max(_376.lamp_dir_outer[_4983].w + 9.9999997473787516355514526367188e-06, _376.lamp_inner_spot[_4983].x), dot(-_3870, _376.lamp_dir_outer[_4983].xyz));
                float _5027;
                if (_4983 == _376.shadow_lamp)
                {
                    float _5016;
                    do
                    {
                        float _3993 = fast::max(_376.lamp_dir_outer[_376.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _4040 = _376.spot_light_vp * float4(in.world_pos + (_4862 * ((((((fast::max(0.0, (_376.spot_light_vp * float4(in.world_pos, 1.0)).w) * _376.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_3993 * _3993), 0.0, 1.0))) / _3993) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4862, _3870) * dot(_4862, _3870)), 0.0, 1.0)))), 1.0);
                        float4 _3943 = _4040;
                        if (_3943.w <= 0.0)
                        {
                            _5016 = 1.0;
                            break;
                        }
                        float3 _4051 = _4040.xyz / float3(_3943.w);
                        float3 _3944 = _4051;
                        float2 _4056 = (_4051.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4056 < float2(0.0)) || any(_4056 > float2(1.0))) || (_3944.z < 0.0)) || (_3944.z > 1.0))
                        {
                            _5016 = 1.0;
                            break;
                        }
                        float4 _4080 = _376.spot_light_vp * float4(_2211, 0.0);
                        float4 _3946 = _4080;
                        float4 _4087 = _376.spot_light_vp * float4(_2213, 0.0);
                        float4 _3947 = _4087;
                        float3 _3948 = (_4080.xyz - (_4051 * _3946.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3949 = (_4087.xyz - (_4051 * _3947.w)) * float3(0.5, -0.5, 1.0);
                        float _4114 = (_3948.x * _3949.y) - (_3948.y * _3949.x);
                        float2 _4146 = select(fast::clamp(float2((_3948.z * _3949.y) - (_3948.y * _3949.z), (_3948.x * _3949.z) - (_3948.z * _3949.x)) / float2(_4114), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4114) < 9.9999999600419720025001879548654e-13));
                        float _4163 = (_3944.z - _376.shadow_texel_bias.w) - dot(abs(_4146), float2(_376.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _5005;
                        if (_391.up_pcss.w > 0.0)
                        {
                            float _5000;
                            float _5001;
                            _5001 = 0.0;
                            _5000 = 0.0;
                            float _5099;
                            float _5100;
                            for (int _4999 = 0; _4999 < 16; _5001 = _5100, _5000 = _5099, _4999++)
                            {
                                float _4317;
                                float _4292 = (float(_4999) * 2.3999631404876708984375) + _2566;
                                float2 _4181 = (float2(cos(_4292), sin(_4292)) * sqrt((float(_4999) + 0.5) * 0.0625)) * (6.0 * _376.shadow_texel_bias.z);
                                do
                                {
                                    _4317 = spot_depth.sample(spot_samp, (_4056 + _4181), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4317 < (_4163 + dot(_4146, _4181)))
                                {
                                    _5100 = _5001 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4317 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _376.lamp_pos_radius[min(5u, _376.shadow_lamp)].w))))));
                                    _5099 = _5000 + 1.0;
                                }
                                else
                                {
                                    _5100 = _5001;
                                    _5099 = _5000;
                                }
                            }
                            float _5006;
                            if (_5000 > 0.0)
                            {
                                float _4226 = _5001 / _5000;
                                _5006 = fast::clamp(0.800000011920928955078125 + (((_3943.w - _4226) / fast::max(_4226, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5006 = 1.7000000476837158203125;
                            }
                            _5005 = _5006;
                        }
                        else
                        {
                            _5005 = 1.7000000476837158203125;
                        }
                        float _5003;
                        _5003 = 0.0;
                        float _4276;
                        for (int _5002 = 0; _5002 < 16; _5003 = _4276, _5002++)
                        {
                            float _4364;
                            float _4339 = (float(_5002) * 2.3999631404876708984375) + _2566;
                            float2 _4263 = (float2(cos(_4339), sin(_4339)) * sqrt((float(_5002) + 0.5) * 0.0625)) * (_376.shadow_texel_bias.z * _5005);
                            do
                            {
                                _4364 = spot_depth.sample(spot_samp, (_4056 + _4263), level(0.0)).x;
                                break;
                            } while(false);
                            _4276 = _5003 + step(_4163 + dot(_4146, _4263), _4364);
                        }
                        _5016 = _5003 * 0.0625;
                        break;
                    } while(false);
                    _5027 = _3916 * _5016;
                }
                else
                {
                    _5027 = _3916;
                }
                _5026 = _5027;
            }
            else
            {
                _5026 = _3890;
            }
            float3 _2301 = (_376.lamp_color_intensity[_4983].xyz * _376.lamp_color_intensity[_4983].w) * _5026;
            float _4404 = fast::clamp(dot(_4861, _3870), 0.0, 1.0);
            float _4408 = fast::max(dot(_4861, _2071), 9.9999997473787516355514526367188e-05);
            float3 _4421 = (_2071 + _3870) * rsqrt(fast::max(dot(_2071 + _3870, _2071 + _3870), 9.9999999392252902907785028219223e-09));
            float _4425 = fast::clamp(dot(_4861, _4421), 0.0, 1.0);
            float _4428 = _2230 * _2230;
            float _4431 = _4428 * _4428;
            float _4441 = (1.0 - (_4425 * _4425)) + ((_4425 * _4425) * _4431);
            _2310 = _4996 + ((((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2071, _4421), 0.0, 1.0), 5.0))) * ((_4431 / ((3.1415927410125732421875 * _4441) * _4441)) * (0.5 / fast::max((_4404 * sqrt(((_4408 * _4408) * (1.0 - _4431)) + _4431)) + (_4408 * sqrt(((_4404 * _4404) * (1.0 - _4431)) + _4431)), 9.9999999747524270787835121154785e-07)))) * _4404) * _2301);
            _2320 = _4990 + ((_2301 * fast::clamp(dot(_4862, _3870), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _4995 = _4996;
        _4989 = _4990;
    }
    else
    {
        _4995 = _2263;
        _4989 = _2271;
    }
    float3 _2015 = reflect(-_2071, _4861);
    _2015.y = abs(_2015.y);
    float3 _4992;
    float3 _4993;
    if ((_376.flags & 16u) != 0u)
    {
        float3 _2017 = _4862;
        float3 _4745 = ((((_376.sh[0].xyz * 0.2820949852466583251953125) + ((((_376.sh[1].xyz * _2017.y) + (_376.sh[2].xyz * _2017.z)) + (_376.sh[3].xyz * _2017.x)) * 0.48860299587249755859375)) + (((((_376.sh[4].xyz * _2017.x) * _2017.y) + ((_376.sh[5].xyz * _2017.y) * _2017.z)) + ((_376.sh[7].xyz * _2017.x) * _2017.z)) * 1.09254801273345947265625)) + ((_376.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2017.z) * _2017.z) - 1.0))) + ((_376.sh[8].xyz * 0.546274006366729736328125) * ((_2017.x * _2017.x) - (_2017.y * _2017.y)));
        _4993 = env_tex.sample(env_samp, _2015, level(_2230 * _376.max_lod)).xyz * _376.ibl_strength;
        _4992 = _4989 + ((fast::max(float3(0.0), _4745) * _376.ibl_strength) * float3(0.3183098733425140380859375));
    }
    else
    {
        float3 _2018 = _2015;
        float3 _2019 = _4862;
        _4993 = mix(_376.hemi_ground.xyz, _376.hemi_sky.xyz, float3((_2018.y * 0.5) + 0.5));
        _4992 = _4989 + mix(_376.hemi_ground.xyz, _376.hemi_sky.xyz, float3((_2019.y * 0.5) + 0.5));
    }
    float _2375 = exp((-(_2088 / sqrt(1.0 - ((1.0 - (_1956.y * _1956.y)) * 0.56277787685394287109375)))) / fast::max(_1328.shallow_clarity.w, 0.0500000007450580596923828125));
    float _2391 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_4861, _2071), 0.0, 1.0), 5.0);
    float _2394 = 0.819999992847442626953125 * _2375;
    float _2448 = (_1328.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_1328.deep_foam.w, 0.0199999995529651641845703125), _2088)) * mix(0.550000011920928955078125, 1.4500000476837158203125, fast::clamp(0.5 + (1.60000002384185791015625 * (_1963.x + _1965.y)), 0.0, 1.0))) : 0.0;
    float3 _2457 = mix((((((mix(_1328.deep_foam.xyz, _1328.shallow_clarity.xyz, float3(_2375)) * _4992) + (_1328.shallow_clarity.xyz * _1328.foam_emissive.w)) * (1.0 - _2394)) * (0.980000019073486328125 - _2391)) + (_4993 * (0.0199999995529651641845703125 + _2391))) + (_4995 * _1328.ripple.w), _1328.foam_emissive.xyz * _4992, float3(_2448));
    float _2460 = mix(1.0 - (_2394 * (0.980000019073486328125 - _2391)), 1.0, _2448);
    float3 _2030 = _2060;
    float3 _4997;
    if (((_376.flags & 1u) != 0u) && (_376.fog_color_density.w > 0.0))
    {
        float _4793 = fast::max(_391.forward_falloff.w, 0.0);
        float _4799 = fast::clamp((-_2030.y) * _4793, -40.0, 40.0);
        _4997 = mix((_376.fog_color_density.xyz + (((_376.sun_color.xyz * _376.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2071, _376.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _2460, _2457, float3(exp(((-(_376.fog_color_density.w * exp(fast::clamp((_391.right_base.w - _376.camera_pos.y) * _4793, -40.0, 40.0)))) * length(_2060)) * ((abs(_4799) < 0.001000000047497451305389404296875) ? (1.0 - (_4799 * 0.5)) : ((1.0 - exp(-_4799)) / _4799)))));
    }
    else
    {
        _4997 = _2457;
    }
    out._entryPointOutput = float4(_4997, _2460) * smoothstep(0.0, 0.119999997317790985107421875, _2088);
    return out;
}
