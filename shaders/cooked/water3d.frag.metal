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

constant float _5139 = {};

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
    float4 _2057 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _376.inv_screen), level(0.0));
    float _2058 = _2057.x;
    bool _2060 = _2058 == 1.0;
    float _2517 = (_1328.depth_wave.z > 0.5) ? ((_1328.depth_wave.y - _2058) / _1328.depth_wave.x) : (_1328.depth_wave.y / (_2058 + _1328.depth_wave.x));
    float _2537 = (_1328.depth_wave.z > 0.5) ? ((_1328.depth_wave.y - gl_FragCoord.z) / _1328.depth_wave.x) : (_1328.depth_wave.y / (gl_FragCoord.z + _1328.depth_wave.x));
    if ((!_2060) && (_2517 < (_2537 - 9.9999997473787516355514526367188e-05)))
    {
        discard_fragment();
    }
    float3 _2079 = _376.camera_pos.xyz - in.world_pos;
    float3 _2090 = select(fast::normalize(_2079), -_391.forward_falloff.xyz, bool3(_1328.depth_wave.z > 0.5));
    float3 _1969 = _2090;
    float _2109 = _2060 ? 1000000.0 : ((fast::max(_2517 - _2537, 0.0) / fast::max(dot(-_2090, _391.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_1969.y));
    float2 _2138 = in.world_pos.xz * _1328.ripple.x;
    float2 _1975 = _2138;
    float3 _1976 = (ripple_tex.sample(ripple_samp, (_2138 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_1328.ripple.z * _1328.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _1978 = (ripple_tex.sample(ripple_samp, ((float2((_1975.x * 0.800000011920928955078125) - (_1975.y * 0.60000002384185791015625), (_1975.x * 0.60000002384185791015625) + (_1975.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_1328.ripple.z * _1328.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float2 _1980 = (float2(_1976.x, -_1976.y) + float2((_1978.x * 0.800000011920928955078125) - (_1978.y * 0.60000002384185791015625), -((_1978.x * 0.60000002384185791015625) + (_1978.y * 0.800000011920928955078125)))) - (float3(_5139, (float2(0.829999983310699462890625, 0.4199999868869781494140625) * (0.64999997615814208984375 * cos(dot(in.world_pos.xz, float2(0.829999983310699462890625, 0.4199999868869781494140625)) + (_1328.ripple.z * 1.10000002384185791015625)))) + (float2(-0.670000016689300537109375, 1.309999942779541015625) * (0.3499999940395355224609375 * cos(dot(in.world_pos.xz, float2(-0.670000016689300537109375, 1.309999942779541015625)) + (_1328.ripple.z * 1.730000019073486328125))))) * _1328.depth_wave.w).yz;
    float3 _2221 = fast::normalize(float3(_1980.x, fast::max(_1976.z * _1978.z, 0.20000000298023223876953125), _1980.y));
    float3 _4882;
    float3 _4883;
    if (_1969.y < 0.0)
    {
        _4883 = float3(-0.0, -1.0, -0.0);
        _4882 = -_2221;
    }
    else
    {
        _4883 = float3(0.0, 1.0, 0.0);
        _4882 = _2221;
    }
    float3 _2232 = dfdx(in.world_pos);
    float3 _2234 = dfdy(in.world_pos);
    float3 _2236 = dfdx(_4882);
    float3 _2238 = dfdy(_4882);
    float _2251 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_2236, _2236) + dot(_2238, _2238)), 0.180000007152557373046875), 0.0, 1.0)));
    float _2587 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _2263 = _376.sun_color.xyz * _376.sun_dir_and_intensity.w;
    float3 _4980;
    if ((_376.flags & 2u) != 0u)
    {
        float _4934;
        do
        {
            float _2623 = dot(in.world_pos - _376.camera_pos.xyz, _391.forward_falloff.xyz);
            if (_2623 >= _391.splits.w)
            {
                _4934 = 1.0;
                break;
            }
            int _2644 = (_2623 > _391.splits.z) ? 3 : ((_2623 > _391.splits.y) ? 2 : int(_2623 > _391.splits.x));
            float4x4 _2595 = transpose(_391.cascade_vp[_2644]);
            float _4902;
            do
            {
                float _2741 = (_2644 < 0) ? _376.shadow_texel_bias.z : _376.shadow_texel_bias.x;
                float _4884;
                if (_2644 < 0)
                {
                    float _2753 = fast::max(_376.lamp_dir_outer[_376.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _4884 = (((fast::max(0.0, (_391.cascade_vp[_2644] * float4(in.world_pos, 1.0)).w) * _2741) * 2.0) * sqrt(fast::clamp(1.0 - (_2753 * _2753), 0.0, 1.0))) / _2753;
                }
                else
                {
                    _4884 = _391.world_texel[max(0, _2644)];
                }
                float4 _2800 = _391.cascade_vp[_2644] * float4(in.world_pos + (_4883 * ((_4884 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4883, _376.sun_dir_and_intensity.xyz) * dot(_4883, _376.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _2703 = _2800;
                if (_2703.w <= 0.0)
                {
                    _4902 = 1.0;
                    break;
                }
                float3 _2811 = _2800.xyz / float3(_2703.w);
                float3 _2704 = _2811;
                float2 _2816 = (_2811.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_2816 < float2(0.0)) || any(_2816 > float2(1.0))) || (_2704.z < 0.0)) || (_2704.z > 1.0))
                {
                    _4902 = 1.0;
                    break;
                }
                float4 _2840 = _391.cascade_vp[_2644] * float4(_2232, 0.0);
                float4 _2706 = _2840;
                float4 _2847 = _391.cascade_vp[_2644] * float4(_2234, 0.0);
                float4 _2707 = _2847;
                float3 _2708 = (_2840.xyz - (_2811 * _2706.w)) * float3(0.5, -0.5, 1.0);
                float3 _2709 = (_2847.xyz - (_2811 * _2707.w)) * float3(0.5, -0.5, 1.0);
                float _2874 = (_2708.x * _2709.y) - (_2708.y * _2709.x);
                float2 _2906 = select(fast::clamp(float2((_2708.z * _2709.y) - (_2708.y * _2709.z), (_2708.x * _2709.z) - (_2708.z * _2709.x)) / float2(_2874), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_2874) < 9.9999999600419720025001879548654e-13));
                float _2923 = (_2704.z - ((_2644 < 0) ? _376.shadow_texel_bias.w : _376.shadow_texel_bias.y)) - dot(abs(_2906), float2(_2741) * 0.550000011920928955078125);
                float _4891;
                if ((_391.up_pcss.w > 0.0) && (_2644 <= 0))
                {
                    float _4886;
                    float _4887;
                    _4887 = 0.0;
                    _4886 = 0.0;
                    float _5109;
                    float _5110;
                    for (int _4885 = 0; _4885 < 16; _4887 = _5110, _4886 = _5109, _4885++)
                    {
                        float _3052 = (float(_4885) * 2.3999631404876708984375) + _2587;
                        float2 _2941 = (float2(cos(_3052), sin(_3052)) * sqrt((float(_4885) + 0.5) * 0.0625)) * (6.0 * _2741);
                        float2 _2944 = _2816 + _2941;
                        float _4897;
                        do
                        {
                            if (_2644 < 0)
                            {
                                _4897 = spot_depth.sample(spot_samp, _2944, level(0.0)).x;
                                break;
                            }
                            float3 _3087 = float3(_2944, float(_2644));
                            _4897 = sun_depth.sample(sun_samp, _3087.xy, uint(rint(_3087.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_4897 < (_2923 + dot(_2906, _2941)))
                        {
                            _5110 = _4887 + ((_2644 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4897 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _376.lamp_pos_radius[min(5u, _376.shadow_lamp)].w)))))) : _4897);
                            _5109 = _4886 + 1.0;
                        }
                        else
                        {
                            _5110 = _4887;
                            _5109 = _4886;
                        }
                    }
                    float _4892;
                    if (_4886 > 0.0)
                    {
                        float _2986 = _4887 / _4886;
                        _4892 = fast::clamp(0.800000011920928955078125 + (((_2644 < 0) ? ((_2703.w - _2986) / fast::max(_2986, 0.1500000059604644775390625)) : ((_2704.z - _2986) / length(_2595[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _4892 = 1.7000000476837158203125;
                    }
                    _4891 = _4892;
                }
                else
                {
                    _4891 = 1.7000000476837158203125;
                }
                float _4889;
                _4889 = 0.0;
                float _3036;
                for (int _4888 = 0; _4888 < 16; _4889 = _3036, _4888++)
                {
                    float _3099 = (float(_4888) * 2.3999631404876708984375) + _2587;
                    float2 _3023 = (float2(cos(_3099), sin(_3099)) * sqrt((float(_4888) + 0.5) * 0.0625)) * (_2741 * _4891);
                    float2 _3031 = _2816 + _3023;
                    float _4894;
                    do
                    {
                        if (_2644 < 0)
                        {
                            _4894 = spot_depth.sample(spot_samp, _3031, level(0.0)).x;
                            break;
                        }
                        float3 _3134 = float3(_3031, float(_2644));
                        _4894 = sun_depth.sample(sun_samp, _3134.xy, uint(rint(_3134.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3036 = _4889 + step(_2923 + dot(_2906, _3023), _4894);
                }
                _4902 = _4889 * 0.0625;
                break;
            } while(false);
            float _2667 = smoothstep(_391.splits[_2644] * 0.89999997615814208984375, _391.splits[_2644], _2623);
            float _4933;
            if (_2667 > 0.0)
            {
                float _4932;
                if (_2644 < 3)
                {
                    int _2675 = _2644 + 1;
                    int _2677 = _2644 + 1;
                    float4x4 _2605 = transpose(_391.cascade_vp[_2677]);
                    float _4921;
                    do
                    {
                        float _3184 = (_2675 < 0) ? _376.shadow_texel_bias.z : _376.shadow_texel_bias.x;
                        float _4903;
                        if (_2675 < 0)
                        {
                            float _3196 = fast::max(_376.lamp_dir_outer[_376.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _4903 = (((fast::max(0.0, (_391.cascade_vp[_2677] * float4(in.world_pos, 1.0)).w) * _3184) * 2.0) * sqrt(fast::clamp(1.0 - (_3196 * _3196), 0.0, 1.0))) / _3196;
                        }
                        else
                        {
                            _4903 = _391.world_texel[max(0, _2675)];
                        }
                        float4 _3243 = _391.cascade_vp[_2677] * float4(in.world_pos + (_4883 * ((_4903 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4883, _376.sun_dir_and_intensity.xyz) * dot(_4883, _376.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3146 = _3243;
                        if (_3146.w <= 0.0)
                        {
                            _4921 = 1.0;
                            break;
                        }
                        float3 _3254 = _3243.xyz / float3(_3146.w);
                        float3 _3147 = _3254;
                        float2 _3259 = (_3254.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3259 < float2(0.0)) || any(_3259 > float2(1.0))) || (_3147.z < 0.0)) || (_3147.z > 1.0))
                        {
                            _4921 = 1.0;
                            break;
                        }
                        float4 _3283 = _391.cascade_vp[_2677] * float4(_2232, 0.0);
                        float4 _3149 = _3283;
                        float4 _3290 = _391.cascade_vp[_2677] * float4(_2234, 0.0);
                        float4 _3150 = _3290;
                        float3 _3151 = (_3283.xyz - (_3254 * _3149.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3152 = (_3290.xyz - (_3254 * _3150.w)) * float3(0.5, -0.5, 1.0);
                        float _3317 = (_3151.x * _3152.y) - (_3151.y * _3152.x);
                        float2 _3349 = select(fast::clamp(float2((_3151.z * _3152.y) - (_3151.y * _3152.z), (_3151.x * _3152.z) - (_3151.z * _3152.x)) / float2(_3317), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3317) < 9.9999999600419720025001879548654e-13));
                        float _3366 = (_3147.z - ((_2675 < 0) ? _376.shadow_texel_bias.w : _376.shadow_texel_bias.y)) - dot(abs(_3349), float2(_3184) * 0.550000011920928955078125);
                        float _4910;
                        if ((_391.up_pcss.w > 0.0) && (_2675 <= 0))
                        {
                            float _4905;
                            float _4906;
                            _4906 = 0.0;
                            _4905 = 0.0;
                            float _5114;
                            float _5115;
                            for (int _4904 = 0; _4904 < 16; _4906 = _5115, _4905 = _5114, _4904++)
                            {
                                float _3495 = (float(_4904) * 2.3999631404876708984375) + _2587;
                                float2 _3384 = (float2(cos(_3495), sin(_3495)) * sqrt((float(_4904) + 0.5) * 0.0625)) * (6.0 * _3184);
                                float2 _3387 = _3259 + _3384;
                                float _4916;
                                do
                                {
                                    if (_2675 < 0)
                                    {
                                        _4916 = spot_depth.sample(spot_samp, _3387, level(0.0)).x;
                                        break;
                                    }
                                    float3 _3530 = float3(_3387, float(_2675));
                                    _4916 = sun_depth.sample(sun_samp, _3530.xy, uint(rint(_3530.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4916 < (_3366 + dot(_3349, _3384)))
                                {
                                    _5115 = _4906 + ((_2675 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4916 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _376.lamp_pos_radius[min(5u, _376.shadow_lamp)].w)))))) : _4916);
                                    _5114 = _4905 + 1.0;
                                }
                                else
                                {
                                    _5115 = _4906;
                                    _5114 = _4905;
                                }
                            }
                            float _4911;
                            if (_4905 > 0.0)
                            {
                                float _3429 = _4906 / _4905;
                                _4911 = fast::clamp(0.800000011920928955078125 + (((_2675 < 0) ? ((_3146.w - _3429) / fast::max(_3429, 0.1500000059604644775390625)) : ((_3147.z - _3429) / length(_2605[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _4911 = 1.7000000476837158203125;
                            }
                            _4910 = _4911;
                        }
                        else
                        {
                            _4910 = 1.7000000476837158203125;
                        }
                        float _4908;
                        _4908 = 0.0;
                        float _3479;
                        for (int _4907 = 0; _4907 < 16; _4908 = _3479, _4907++)
                        {
                            float _3542 = (float(_4907) * 2.3999631404876708984375) + _2587;
                            float2 _3466 = (float2(cos(_3542), sin(_3542)) * sqrt((float(_4907) + 0.5) * 0.0625)) * (_3184 * _4910);
                            float2 _3474 = _3259 + _3466;
                            float _4913;
                            do
                            {
                                if (_2675 < 0)
                                {
                                    _4913 = spot_depth.sample(spot_samp, _3474, level(0.0)).x;
                                    break;
                                }
                                float3 _3577 = float3(_3474, float(_2675));
                                _4913 = sun_depth.sample(sun_samp, _3577.xy, uint(rint(_3577.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _3479 = _4908 + step(_3366 + dot(_3349, _3466), _4913);
                        }
                        _4921 = _4908 * 0.0625;
                        break;
                    } while(false);
                    _4932 = _4921;
                }
                else
                {
                    _4932 = 1.0;
                }
                _4933 = mix(_4902, _4932, _2667);
            }
            else
            {
                _4933 = _4902;
            }
            _4934 = _4933;
            break;
        } while(false);
        _4980 = _2263 * _4934;
    }
    else
    {
        _4980 = _2263;
    }
    float _3607 = fast::clamp(dot(_4882, _376.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _3611 = fast::max(dot(_4882, _2090), 9.9999997473787516355514526367188e-05);
    float3 _3624 = (_2090 + _376.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2090 + _376.sun_dir_and_intensity.xyz, _2090 + _376.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _3628 = fast::clamp(dot(_4882, _3624), 0.0, 1.0);
    float _3631 = _2251 * _2251;
    float _3634 = _3631 * _3631;
    float _3644 = (1.0 - (_3628 * _3628)) + ((_3628 * _3628) * _3634);
    float3 _2284 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2090, _3624), 0.0, 1.0), 5.0))) * ((_3634 / ((3.1415927410125732421875 * _3644) * _3644)) * (0.5 / fast::max((_3607 * sqrt(((_3611 * _3611) * (1.0 - _3634)) + _3634)) + (_3611 * sqrt(((_3607 * _3607) * (1.0 - _3634)) + _3634)), 9.9999999747524270787835121154785e-07)))) * _3607) * _4980;
    float3 _2292 = (_4980 * fast::clamp(dot(_4883, _376.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _5010;
    float3 _5016;
    if ((_376.flags & 8u) != 0u)
    {
        float3 _5011;
        float3 _5017;
        _5017 = _2284;
        _5011 = _2292;
        float3 _2331;
        float3 _2341;
        for (uint _5004 = 0u; _5004 < min(6u, _376.lamp_count); _5017 = _2331, _5011 = _2341, _5004++)
        {
            float3 _3883 = _376.lamp_pos_radius[_5004].xyz - in.world_pos;
            float _3887 = fast::max(dot(_3883, _3883), 9.9999999747524270787835121154785e-07);
            float3 _3891 = _3883 * rsqrt(_3887);
            float _3900 = _3887 / fast::max(_376.lamp_pos_radius[_5004].w * _376.lamp_pos_radius[_5004].w, 9.9999999747524270787835121154785e-07);
            float _3905 = fast::clamp(1.0 - (_3900 * _3900), 0.0, 1.0);
            float _3911 = (_3905 * _3905) / fast::max(_3887, 0.00999999977648258209228515625);
            float _5047;
            if (_376.lamp_inner_spot[_5004].y > 0.5)
            {
                float _3937 = _3911 * smoothstep(_376.lamp_dir_outer[_5004].w, fast::max(_376.lamp_dir_outer[_5004].w + 9.9999997473787516355514526367188e-06, _376.lamp_inner_spot[_5004].x), dot(-_3891, _376.lamp_dir_outer[_5004].xyz));
                float _5048;
                if (_5004 == _376.shadow_lamp)
                {
                    float _5037;
                    do
                    {
                        float _4014 = fast::max(_376.lamp_dir_outer[_376.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _4061 = _376.spot_light_vp * float4(in.world_pos + (_4883 * ((((((fast::max(0.0, (_376.spot_light_vp * float4(in.world_pos, 1.0)).w) * _376.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_4014 * _4014), 0.0, 1.0))) / _4014) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4883, _3891) * dot(_4883, _3891)), 0.0, 1.0)))), 1.0);
                        float4 _3964 = _4061;
                        if (_3964.w <= 0.0)
                        {
                            _5037 = 1.0;
                            break;
                        }
                        float3 _4072 = _4061.xyz / float3(_3964.w);
                        float3 _3965 = _4072;
                        float2 _4077 = (_4072.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4077 < float2(0.0)) || any(_4077 > float2(1.0))) || (_3965.z < 0.0)) || (_3965.z > 1.0))
                        {
                            _5037 = 1.0;
                            break;
                        }
                        float4 _4101 = _376.spot_light_vp * float4(_2232, 0.0);
                        float4 _3967 = _4101;
                        float4 _4108 = _376.spot_light_vp * float4(_2234, 0.0);
                        float4 _3968 = _4108;
                        float3 _3969 = (_4101.xyz - (_4072 * _3967.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3970 = (_4108.xyz - (_4072 * _3968.w)) * float3(0.5, -0.5, 1.0);
                        float _4135 = (_3969.x * _3970.y) - (_3969.y * _3970.x);
                        float2 _4167 = select(fast::clamp(float2((_3969.z * _3970.y) - (_3969.y * _3970.z), (_3969.x * _3970.z) - (_3969.z * _3970.x)) / float2(_4135), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4135) < 9.9999999600419720025001879548654e-13));
                        float _4184 = (_3965.z - _376.shadow_texel_bias.w) - dot(abs(_4167), float2(_376.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _5026;
                        if (_391.up_pcss.w > 0.0)
                        {
                            float _5021;
                            float _5022;
                            _5022 = 0.0;
                            _5021 = 0.0;
                            float _5120;
                            float _5121;
                            for (int _5020 = 0; _5020 < 16; _5022 = _5121, _5021 = _5120, _5020++)
                            {
                                float _4338;
                                float _4313 = (float(_5020) * 2.3999631404876708984375) + _2587;
                                float2 _4202 = (float2(cos(_4313), sin(_4313)) * sqrt((float(_5020) + 0.5) * 0.0625)) * (6.0 * _376.shadow_texel_bias.z);
                                do
                                {
                                    _4338 = spot_depth.sample(spot_samp, (_4077 + _4202), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4338 < (_4184 + dot(_4167, _4202)))
                                {
                                    _5121 = _5022 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4338 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _376.lamp_pos_radius[min(5u, _376.shadow_lamp)].w))))));
                                    _5120 = _5021 + 1.0;
                                }
                                else
                                {
                                    _5121 = _5022;
                                    _5120 = _5021;
                                }
                            }
                            float _5027;
                            if (_5021 > 0.0)
                            {
                                float _4247 = _5022 / _5021;
                                _5027 = fast::clamp(0.800000011920928955078125 + (((_3964.w - _4247) / fast::max(_4247, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5027 = 1.7000000476837158203125;
                            }
                            _5026 = _5027;
                        }
                        else
                        {
                            _5026 = 1.7000000476837158203125;
                        }
                        float _5024;
                        _5024 = 0.0;
                        float _4297;
                        for (int _5023 = 0; _5023 < 16; _5024 = _4297, _5023++)
                        {
                            float _4385;
                            float _4360 = (float(_5023) * 2.3999631404876708984375) + _2587;
                            float2 _4284 = (float2(cos(_4360), sin(_4360)) * sqrt((float(_5023) + 0.5) * 0.0625)) * (_376.shadow_texel_bias.z * _5026);
                            do
                            {
                                _4385 = spot_depth.sample(spot_samp, (_4077 + _4284), level(0.0)).x;
                                break;
                            } while(false);
                            _4297 = _5024 + step(_4184 + dot(_4167, _4284), _4385);
                        }
                        _5037 = _5024 * 0.0625;
                        break;
                    } while(false);
                    _5048 = _3937 * _5037;
                }
                else
                {
                    _5048 = _3937;
                }
                _5047 = _5048;
            }
            else
            {
                _5047 = _3911;
            }
            float3 _2322 = (_376.lamp_color_intensity[_5004].xyz * _376.lamp_color_intensity[_5004].w) * _5047;
            float _4425 = fast::clamp(dot(_4882, _3891), 0.0, 1.0);
            float _4429 = fast::max(dot(_4882, _2090), 9.9999997473787516355514526367188e-05);
            float3 _4442 = (_2090 + _3891) * rsqrt(fast::max(dot(_2090 + _3891, _2090 + _3891), 9.9999999392252902907785028219223e-09));
            float _4446 = fast::clamp(dot(_4882, _4442), 0.0, 1.0);
            float _4449 = _2251 * _2251;
            float _4452 = _4449 * _4449;
            float _4462 = (1.0 - (_4446 * _4446)) + ((_4446 * _4446) * _4452);
            _2331 = _5017 + ((((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2090, _4442), 0.0, 1.0), 5.0))) * ((_4452 / ((3.1415927410125732421875 * _4462) * _4462)) * (0.5 / fast::max((_4425 * sqrt(((_4429 * _4429) * (1.0 - _4452)) + _4452)) + (_4429 * sqrt(((_4425 * _4425) * (1.0 - _4452)) + _4452)), 9.9999999747524270787835121154785e-07)))) * _4425) * _2322);
            _2341 = _5011 + ((_2322 * fast::clamp(dot(_4883, _3891), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _5016 = _5017;
        _5010 = _5011;
    }
    else
    {
        _5016 = _2284;
        _5010 = _2292;
    }
    float3 _2028 = reflect(-_2090, _4882);
    _2028.y = abs(_2028.y);
    float3 _5013;
    float3 _5014;
    if ((_376.flags & 16u) != 0u)
    {
        float3 _2030 = _4883;
        float3 _4766 = ((((_376.sh[0].xyz * 0.2820949852466583251953125) + ((((_376.sh[1].xyz * _2030.y) + (_376.sh[2].xyz * _2030.z)) + (_376.sh[3].xyz * _2030.x)) * 0.48860299587249755859375)) + (((((_376.sh[4].xyz * _2030.x) * _2030.y) + ((_376.sh[5].xyz * _2030.y) * _2030.z)) + ((_376.sh[7].xyz * _2030.x) * _2030.z)) * 1.09254801273345947265625)) + ((_376.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2030.z) * _2030.z) - 1.0))) + ((_376.sh[8].xyz * 0.546274006366729736328125) * ((_2030.x * _2030.x) - (_2030.y * _2030.y)));
        _5014 = env_tex.sample(env_samp, _2028, level(_2251 * _376.max_lod)).xyz * _376.ibl_strength;
        _5013 = _5010 + ((fast::max(float3(0.0), _4766) * _376.ibl_strength) * float3(0.3183098733425140380859375));
    }
    else
    {
        float3 _2031 = _2028;
        float3 _2032 = _4883;
        _5014 = mix(_376.hemi_ground.xyz, _376.hemi_sky.xyz, float3((_2031.y * 0.5) + 0.5));
        _5013 = _5010 + mix(_376.hemi_ground.xyz, _376.hemi_sky.xyz, float3((_2032.y * 0.5) + 0.5));
    }
    float _2396 = exp((-(_2109 / sqrt(1.0 - ((1.0 - (_1969.y * _1969.y)) * 0.56277787685394287109375)))) / fast::max(_1328.shallow_clarity.w, 0.0500000007450580596923828125));
    float _2412 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_4882, _2090), 0.0, 1.0), 5.0);
    float _2415 = 0.819999992847442626953125 * _2396;
    float _2469 = (_1328.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_1328.deep_foam.w, 0.0199999995529651641845703125), _2109)) * mix(0.550000011920928955078125, 1.4500000476837158203125, fast::clamp(0.5 + (1.60000002384185791015625 * (_1976.x + _1978.y)), 0.0, 1.0))) : 0.0;
    float3 _2478 = mix((((((mix(_1328.deep_foam.xyz, _1328.shallow_clarity.xyz, float3(_2396)) * _5013) + (_1328.shallow_clarity.xyz * _1328.foam_emissive.w)) * (1.0 - _2415)) * (0.980000019073486328125 - _2412)) + (_5014 * (0.0199999995529651641845703125 + _2412))) + (_5016 * _1328.ripple.w), _1328.foam_emissive.xyz * _5013, float3(_2469));
    float _2481 = mix(1.0 - (_2415 * (0.980000019073486328125 - _2412)), 1.0, _2469);
    float3 _2043 = _2079;
    float3 _5018;
    if (((_376.flags & 1u) != 0u) && (_376.fog_color_density.w > 0.0))
    {
        float _4814 = fast::max(_391.forward_falloff.w, 0.0);
        float _4820 = fast::clamp((-_2043.y) * _4814, -40.0, 40.0);
        _5018 = mix((_376.fog_color_density.xyz + (((_376.sun_color.xyz * _376.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2090, _376.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _2481, _2478, float3(exp(((-(_376.fog_color_density.w * exp(fast::clamp((_391.right_base.w - _376.camera_pos.y) * _4814, -40.0, 40.0)))) * length(_2079)) * ((abs(_4820) < 0.001000000047497451305389404296875) ? (1.0 - (_4820 * 0.5)) : ((1.0 - exp(-_4820)) / _4820)))));
    }
    else
    {
        _5018 = _2478;
    }
    out._entryPointOutput = float4(_5018, _2481) * smoothstep(0.0, 0.119999997317790985107421875, _2109);
    return out;
}
