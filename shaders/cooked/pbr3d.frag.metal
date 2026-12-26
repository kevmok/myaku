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

struct PbrMaterialUniform
{
    float4 base_color_factor;
    float4 emissive_factor_strength;
    float4 uv_transform;
    float4 uv_rot;
    float metallic_factor;
    float roughness_factor;
    float normal_scale;
    float occlusion_strength;
    float alpha_cutoff;
    uint alpha_mode;
    uint shading_mode;
    float pad;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 v_world_pos [[user(locn0)]];
    float3 v_world_normal [[user(locn1)]];
    float4 v_world_tangent [[user(locn2)]];
    float2 v_uv [[user(locn3)]];
    float4 v_tint [[user(locn4)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _1045 [[buffer(0)]], constant PbrSceneUniform& _294 [[buffer(1)]], constant CascadeUniform& _309 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> dfg_tex [[texture(8)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler dfg_samp [[sampler(8)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _2090 = in.v_uv * _1045.uv_transform.zw;
    float2 _1978 = _2090;
    float2 _2108 = (_1045.uv_transform.xy + (_2090 * _1045.uv_rot.x)) + (float2(_1978.y, -_1978.x) * _1045.uv_rot.y);
    float4 _2113 = albedo_tex.sample(albedo_samp, _2108);
    float4 _2119 = (_2113 * _1045.base_color_factor) * in.v_tint;
    float4 _1980 = _2119;
    float3 _2122 = dfdx(in.v_world_pos);
    float3 _2125 = dfdy(in.v_world_pos);
    float3 _2128 = fast::normalize(in.v_world_normal);
    float3 _2130 = dfdx(_2128);
    float3 _2132 = dfdy(_2128);
    float3 _1987 = orm_tex.sample(orm_samp, _2108).xyz;
    float3 _1988 = (normal_tex.sample(normal_samp, _2108).xyz * 2.0) - float3(1.0);
    float4 _2160 = emissive_tex.sample(emissive_samp, _2108);
    if ((_1045.alpha_mode == 1u) && (_1980.w < _1045.alpha_cutoff))
    {
        discard_fragment();
    }
    float3 _2192 = fast::normalize(in.v_world_tangent.xyz - (_2128 * dot(_2128, in.v_world_tangent.xyz)));
    float3 _2216 = fast::normalize((((_2192 * _1988.x) + ((cross(_2128, _2192) * in.v_world_tangent.w) * _1988.y)) * _1045.normal_scale) + (_2128 * _1988.z));
    float3 _5101;
    float3 _5102;
    if (!gl_FrontFacing)
    {
        _5102 = -_2128;
        _5101 = -_2216;
    }
    else
    {
        _5102 = _2128;
        _5101 = _2216;
    }
    float3 _2230 = _294.camera_pos.xyz - in.v_world_pos;
    float3 _1993 = _2230;
    float3 _2232 = fast::normalize(_2230);
    float _2236 = fast::clamp(dot(_5101, _2232), 0.0, 1.0);
    bool _2239 = _1045.shading_mode == 2u;
    float _2247 = _2239 ? 0.0 : fast::clamp(_1987.z * _1045.metallic_factor, 0.0, 1.0);
    float _2255 = fast::clamp(_1987.y * _1045.roughness_factor, 0.04500000178813934326171875, _2239 ? 0.180000007152557373046875 : 1.0);
    float _2258 = _2255 * _2255;
    float _2268 = sqrt(sqrt(fast::clamp((_2258 * _2258) + fast::min((dot(_2130, _2130) + dot(_2132, _2132)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float3 _2273 = mix(float3(0.039999999105930328369140625), _2119.xyz, float3(_2247));
    float3 _2281 = select(_2119.xyz * (1.0 - _2247), float3(0.0), bool3(_2239));
    float2 _2003 = float2(dfg_tex.sample(dfg_samp, float2(_2268, _2236), level(0.0)).xy);
    float _2297 = fast::clamp(_2003.x + _2003.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _2304 = float3(1.0) + (_2273 * ((1.0 / _2297) - 1.0));
    float3 _2312 = (_2273 * _2003.x) + float3(_2003.y);
    float3 _2331 = fast::clamp(_2312 / fast::max(float3(1.0) - ((_2273 + ((float3(1.0) - _2273) * float3(0.0476190485060214996337890625))) * (1.0 - _2297)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _2340 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _5180;
    if ((_294.flags & 2u) != 0u)
    {
        float _5155;
        do
        {
            float _2844 = dot(in.v_world_pos - _294.camera_pos.xyz, _309.forward_falloff.xyz);
            if (_2844 >= _309.splits.w)
            {
                _5155 = 1.0;
                break;
            }
            int _2865 = (_2844 > _309.splits.z) ? 3 : ((_2844 > _309.splits.y) ? 2 : int(_2844 > _309.splits.x));
            float _5122;
            do
            {
                float _2962 = (_2865 < 0) ? _294.shadow_texel_bias.z : _294.shadow_texel_bias.x;
                float _5103;
                if (_2865 < 0)
                {
                    float _2974 = fast::max(_294.lamp_dir_outer[_294.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _5103 = (((fast::max(0.0, (_309.cascade_vp[_2865] * float4(in.v_world_pos, 1.0)).w) * _2962) * 2.0) * sqrt(fast::clamp(1.0 - (_2974 * _2974), 0.0, 1.0))) / _2974;
                }
                else
                {
                    _5103 = _309.world_texel[max(0, _2865)];
                }
                float4 _3021 = _309.cascade_vp[_2865] * float4(in.v_world_pos + (_5102 * ((_5103 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5102, _294.sun_dir_and_intensity.xyz) * dot(_5102, _294.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _2924 = _3021;
                if (_2924.w <= 0.0)
                {
                    _5122 = 1.0;
                    break;
                }
                float3 _3032 = _3021.xyz / float3(_2924.w);
                float3 _2925 = _3032;
                float2 _3037 = (_3032.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_3037 < float2(0.0)) || any(_3037 > float2(1.0))) || (_2925.z < 0.0)) || (_2925.z > 1.0))
                {
                    _5122 = 1.0;
                    break;
                }
                float4 _3061 = _309.cascade_vp[_2865] * float4(_2122, 0.0);
                float4 _2927 = _3061;
                float4 _3068 = _309.cascade_vp[_2865] * float4(_2125, 0.0);
                float4 _2928 = _3068;
                float3 _2929 = (_3061.xyz - (_3032 * _2927.w)) * float3(0.5, -0.5, 1.0);
                float3 _2930 = (_3068.xyz - (_3032 * _2928.w)) * float3(0.5, -0.5, 1.0);
                float _3095 = (_2929.x * _2930.y) - (_2929.y * _2930.x);
                float2 _3127 = select(fast::clamp(float2((_2929.z * _2930.y) - (_2929.y * _2930.z), (_2929.x * _2930.z) - (_2929.z * _2930.x)) / float2(_3095), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3095) < 9.9999999600419720025001879548654e-13));
                float _3144 = (_2925.z - ((_2865 < 0) ? _294.shadow_texel_bias.w : _294.shadow_texel_bias.y)) - dot(abs(_3127), float2(_2962) * 0.550000011920928955078125);
                float _5111;
                if ((_309.up_pcss.w > 0.0) && (_2865 <= 0))
                {
                    float _5105;
                    float _5106;
                    _5106 = 0.0;
                    _5105 = 0.0;
                    float _5299;
                    float _5300;
                    for (int _5104 = 0; _5104 < 16; _5106 = _5300, _5105 = _5299, _5104++)
                    {
                        float _3273 = (float(_5104) * 2.3999631404876708984375) + _2340;
                        float2 _3162 = (float2(cos(_3273), sin(_3273)) * sqrt((float(_5104) + 0.5) * 0.0625)) * (6.0 * _2962);
                        float2 _3165 = _3037 + _3162;
                        float _5117;
                        do
                        {
                            if (_2865 < 0)
                            {
                                _5117 = spot_depth.sample(spot_samp, _3165, level(0.0)).x;
                                break;
                            }
                            float3 _3308 = float3(_3165, float(_2865));
                            _5117 = sun_depth.sample(sun_samp, _3308.xy, uint(rint(_3308.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_5117 < (_3144 + dot(_3127, _3162)))
                        {
                            _5300 = _5106 + ((_2865 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5117 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _294.lamp_pos_radius[min(5u, _294.shadow_lamp)].w)))))) : _5117);
                            _5299 = _5105 + 1.0;
                        }
                        else
                        {
                            _5300 = _5106;
                            _5299 = _5105;
                        }
                    }
                    float _5112;
                    if (_5105 > 0.0)
                    {
                        float _3207 = _5106 / _5105;
                        _5112 = fast::clamp(0.800000011920928955078125 + (((_2865 < 0) ? ((_2924.w - _3207) / fast::max(_3207, 0.1500000059604644775390625)) : ((_2925.z - _3207) * (48.0 + (_5103 / _2962)))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _5112 = 1.7000000476837158203125;
                    }
                    _5111 = _5112;
                }
                else
                {
                    _5111 = 1.7000000476837158203125;
                }
                float _5109;
                _5109 = 0.0;
                float _3257;
                for (int _5108 = 0; _5108 < 16; _5109 = _3257, _5108++)
                {
                    float _3320 = (float(_5108) * 2.3999631404876708984375) + _2340;
                    float2 _3244 = (float2(cos(_3320), sin(_3320)) * sqrt((float(_5108) + 0.5) * 0.0625)) * (_2962 * _5111);
                    float2 _3252 = _3037 + _3244;
                    float _5114;
                    do
                    {
                        if (_2865 < 0)
                        {
                            _5114 = spot_depth.sample(spot_samp, _3252, level(0.0)).x;
                            break;
                        }
                        float3 _3355 = float3(_3252, float(_2865));
                        _5114 = sun_depth.sample(sun_samp, _3355.xy, uint(rint(_3355.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3257 = _5109 + step(_3144 + dot(_3127, _3244), _5114);
                }
                _5122 = _5109 * 0.0625;
                break;
            } while(false);
            float _2888 = smoothstep(_309.splits[_2865] * 0.89999997615814208984375, _309.splits[_2865], _2844);
            float _5154;
            if (_2888 > 0.0)
            {
                float _5153;
                if (_2865 < 3)
                {
                    int _2896 = _2865 + 1;
                    int _2898 = _2865 + 1;
                    float _5142;
                    do
                    {
                        float _3405 = (_2896 < 0) ? _294.shadow_texel_bias.z : _294.shadow_texel_bias.x;
                        float _5123;
                        if (_2896 < 0)
                        {
                            float _3417 = fast::max(_294.lamp_dir_outer[_294.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _5123 = (((fast::max(0.0, (_309.cascade_vp[_2898] * float4(in.v_world_pos, 1.0)).w) * _3405) * 2.0) * sqrt(fast::clamp(1.0 - (_3417 * _3417), 0.0, 1.0))) / _3417;
                        }
                        else
                        {
                            _5123 = _309.world_texel[max(0, _2896)];
                        }
                        float4 _3464 = _309.cascade_vp[_2898] * float4(in.v_world_pos + (_5102 * ((_5123 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5102, _294.sun_dir_and_intensity.xyz) * dot(_5102, _294.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3367 = _3464;
                        if (_3367.w <= 0.0)
                        {
                            _5142 = 1.0;
                            break;
                        }
                        float3 _3475 = _3464.xyz / float3(_3367.w);
                        float3 _3368 = _3475;
                        float2 _3480 = (_3475.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3480 < float2(0.0)) || any(_3480 > float2(1.0))) || (_3368.z < 0.0)) || (_3368.z > 1.0))
                        {
                            _5142 = 1.0;
                            break;
                        }
                        float4 _3504 = _309.cascade_vp[_2898] * float4(_2122, 0.0);
                        float4 _3370 = _3504;
                        float4 _3511 = _309.cascade_vp[_2898] * float4(_2125, 0.0);
                        float4 _3371 = _3511;
                        float3 _3372 = (_3504.xyz - (_3475 * _3370.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3373 = (_3511.xyz - (_3475 * _3371.w)) * float3(0.5, -0.5, 1.0);
                        float _3538 = (_3372.x * _3373.y) - (_3372.y * _3373.x);
                        float2 _3570 = select(fast::clamp(float2((_3372.z * _3373.y) - (_3372.y * _3373.z), (_3372.x * _3373.z) - (_3372.z * _3373.x)) / float2(_3538), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3538) < 9.9999999600419720025001879548654e-13));
                        float _3587 = (_3368.z - ((_2896 < 0) ? _294.shadow_texel_bias.w : _294.shadow_texel_bias.y)) - dot(abs(_3570), float2(_3405) * 0.550000011920928955078125);
                        float _5131;
                        if ((_309.up_pcss.w > 0.0) && (_2896 <= 0))
                        {
                            float _5125;
                            float _5126;
                            _5126 = 0.0;
                            _5125 = 0.0;
                            float _5306;
                            float _5307;
                            for (int _5124 = 0; _5124 < 16; _5126 = _5307, _5125 = _5306, _5124++)
                            {
                                float _3716 = (float(_5124) * 2.3999631404876708984375) + _2340;
                                float2 _3605 = (float2(cos(_3716), sin(_3716)) * sqrt((float(_5124) + 0.5) * 0.0625)) * (6.0 * _3405);
                                float2 _3608 = _3480 + _3605;
                                float _5137;
                                do
                                {
                                    if (_2896 < 0)
                                    {
                                        _5137 = spot_depth.sample(spot_samp, _3608, level(0.0)).x;
                                        break;
                                    }
                                    float3 _3751 = float3(_3608, float(_2896));
                                    _5137 = sun_depth.sample(sun_samp, _3751.xy, uint(rint(_3751.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5137 < (_3587 + dot(_3570, _3605)))
                                {
                                    _5307 = _5126 + ((_2896 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5137 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _294.lamp_pos_radius[min(5u, _294.shadow_lamp)].w)))))) : _5137);
                                    _5306 = _5125 + 1.0;
                                }
                                else
                                {
                                    _5307 = _5126;
                                    _5306 = _5125;
                                }
                            }
                            float _5132;
                            if (_5125 > 0.0)
                            {
                                float _3650 = _5126 / _5125;
                                _5132 = fast::clamp(0.800000011920928955078125 + (((_2896 < 0) ? ((_3367.w - _3650) / fast::max(_3650, 0.1500000059604644775390625)) : ((_3368.z - _3650) * (48.0 + (_5123 / _3405)))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5132 = 1.7000000476837158203125;
                            }
                            _5131 = _5132;
                        }
                        else
                        {
                            _5131 = 1.7000000476837158203125;
                        }
                        float _5129;
                        _5129 = 0.0;
                        float _3700;
                        for (int _5128 = 0; _5128 < 16; _5129 = _3700, _5128++)
                        {
                            float _3763 = (float(_5128) * 2.3999631404876708984375) + _2340;
                            float2 _3687 = (float2(cos(_3763), sin(_3763)) * sqrt((float(_5128) + 0.5) * 0.0625)) * (_3405 * _5131);
                            float2 _3695 = _3480 + _3687;
                            float _5134;
                            do
                            {
                                if (_2896 < 0)
                                {
                                    _5134 = spot_depth.sample(spot_samp, _3695, level(0.0)).x;
                                    break;
                                }
                                float3 _3798 = float3(_3695, float(_2896));
                                _5134 = sun_depth.sample(sun_samp, _3798.xy, uint(rint(_3798.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _3700 = _5129 + step(_3587 + dot(_3570, _3687), _5134);
                        }
                        _5142 = _5129 * 0.0625;
                        break;
                    } while(false);
                    _5153 = _5142;
                }
                else
                {
                    _5153 = 1.0;
                }
                _5154 = mix(_5122, _5153, _2888);
            }
            else
            {
                _5154 = _5122;
            }
            _5155 = _5154;
            break;
        } while(false);
        _5180 = _5155;
    }
    else
    {
        _5180 = 1.0;
    }
    float3 _4036;
    float _3828 = fast::clamp(dot(_5101, _294.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _3832 = fast::max(dot(_5101, _2232), 9.9999997473787516355514526367188e-05);
    float3 _3845 = (_2232 + _294.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2232 + _294.sun_dir_and_intensity.xyz, _2232 + _294.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _3849 = fast::clamp(dot(_5101, _3845), 0.0, 1.0);
    float _3852 = _2268 * _2268;
    float _3855 = _3852 * _3852;
    float _3865 = (1.0 - (_3849 * _3849)) + ((_3849 * _3849) * _3855);
    do
    {
        float3 _3958 = fast::clamp(_2281, float3(0.0), float3(1.0));
        float _3962 = 1.0 / (1.0 + (0.2877933979034423828125 * _2268));
        float _3967 = _3962 * (1.0 + (0.072488211095333099365234375 * _2268));
        float _4043 = 1.0 - _3832;
        float _4000 = dot(_2232, _294.sun_dir_and_intensity.xyz) - (_3832 * _3828);
        float _4064 = 1.0 - _3828;
        _4036 = (((_3958 * _3962) * (1.0 + (_2268 * ((_4000 > 0.0) ? (_4000 / fast::max(fast::max(_3832, _3828), 9.9999999747524270787835121154785e-07)) : _4000)))) + ((((((_3958 * _3958) * _3967) / fast::max(float3(1.0) - (_3958 * (1.0 - _3967)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_3962 * (1.0 + ((_2268 * _4043) * (0.057108528912067413330078125 + (_4043 * (0.4918818771839141845703125 + (_4043 * ((-0.332181453704833984375) + (_4043 * 0.071442998945713043212890625))))))))))) * (1.0 - (_3962 * (1.0 + ((_2268 * _4064) * (0.057108528912067413330078125 + (_4064 * (0.4918818771839141845703125 + (_4064 * ((-0.332181453704833984375) + (_4064 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _3967, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _2373 = ((((((float3(1.0) - _2331) * _4036) + (((_2273 + ((float3(1.0) - _2273) * powr(1.0 - fast::clamp(dot(_2232, _3845), 0.0, 1.0), 5.0))) * ((_3855 / ((3.1415927410125732421875 * _3865) * _3865)) * (0.5 / fast::max((_3828 * sqrt(((_3832 * _3832) * (1.0 - _3855)) + _3855)) + (_3832 * sqrt(((_3828 * _3828) * (1.0 - _3855)) + _3855)), 9.9999999747524270787835121154785e-07)))) * _2304)) * _3828) * _294.sun_color.xyz) * _294.sun_dir_and_intensity.w) * _5180;
    float3 _5197;
    if ((_294.flags & 8u) != 0u)
    {
        float3 _5198;
        _5198 = _2373;
        float3 _2488;
        for (uint _5181 = 0u; _5181 < min(6u, _294.lamp_count); _5198 = _2488, _5181++)
        {
            float3 _2393 = _294.lamp_pos_radius[_5181].xyz - in.v_world_pos;
            float _2397 = fast::max(dot(_2393, _2393), 9.9999999747524270787835121154785e-07);
            float3 _2401 = _2393 * rsqrt(_2397);
            float _2410 = _2397 / fast::max(_294.lamp_pos_radius[_5181].w * _294.lamp_pos_radius[_5181].w, 9.9999999747524270787835121154785e-07);
            float _2415 = fast::clamp(1.0 - (_2410 * _2410), 0.0, 1.0);
            float _2421 = (_2415 * _2415) / fast::max(_2397, 0.00999999977648258209228515625);
            float _5285;
            if (_294.lamp_inner_spot[_5181].y > 0.5)
            {
                float _2447 = _2421 * smoothstep(_294.lamp_dir_outer[_5181].w, fast::max(_294.lamp_dir_outer[_5181].w + 9.9999997473787516355514526367188e-06, _294.lamp_inner_spot[_5181].x), dot(-_2401, _294.lamp_dir_outer[_5181].xyz));
                float _5286;
                if (_5181 == _294.shadow_lamp)
                {
                    float _5250;
                    do
                    {
                        float _4138 = fast::max(_294.lamp_dir_outer[_294.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _4185 = _294.spot_light_vp * float4(in.v_world_pos + (_5102 * ((((((fast::max(0.0, (_294.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _294.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_4138 * _4138), 0.0, 1.0))) / _4138) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5102, _2401) * dot(_5102, _2401)), 0.0, 1.0)))), 1.0);
                        float4 _4088 = _4185;
                        if (_4088.w <= 0.0)
                        {
                            _5250 = 1.0;
                            break;
                        }
                        float3 _4196 = _4185.xyz / float3(_4088.w);
                        float3 _4089 = _4196;
                        float2 _4201 = (_4196.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4201 < float2(0.0)) || any(_4201 > float2(1.0))) || (_4089.z < 0.0)) || (_4089.z > 1.0))
                        {
                            _5250 = 1.0;
                            break;
                        }
                        float4 _4225 = _294.spot_light_vp * float4(_2122, 0.0);
                        float4 _4091 = _4225;
                        float4 _4232 = _294.spot_light_vp * float4(_2125, 0.0);
                        float4 _4092 = _4232;
                        float3 _4093 = (_4225.xyz - (_4196 * _4091.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4094 = (_4232.xyz - (_4196 * _4092.w)) * float3(0.5, -0.5, 1.0);
                        float _4259 = (_4093.x * _4094.y) - (_4093.y * _4094.x);
                        float2 _4291 = select(fast::clamp(float2((_4093.z * _4094.y) - (_4093.y * _4094.z), (_4093.x * _4094.z) - (_4093.z * _4094.x)) / float2(_4259), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4259) < 9.9999999600419720025001879548654e-13));
                        float _4308 = (_4089.z - _294.shadow_texel_bias.w) - dot(abs(_4291), float2(_294.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _5239;
                        if (_309.up_pcss.w > 0.0)
                        {
                            float _5233;
                            float _5234;
                            _5234 = 0.0;
                            _5233 = 0.0;
                            float _5326;
                            float _5327;
                            for (int _5232 = 0; _5232 < 16; _5234 = _5327, _5233 = _5326, _5232++)
                            {
                                float _4462;
                                float _4437 = (float(_5232) * 2.3999631404876708984375) + _2340;
                                float2 _4326 = (float2(cos(_4437), sin(_4437)) * sqrt((float(_5232) + 0.5) * 0.0625)) * (6.0 * _294.shadow_texel_bias.z);
                                do
                                {
                                    _4462 = spot_depth.sample(spot_samp, (_4201 + _4326), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4462 < (_4308 + dot(_4291, _4326)))
                                {
                                    _5327 = _5234 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4462 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _294.lamp_pos_radius[min(5u, _294.shadow_lamp)].w))))));
                                    _5326 = _5233 + 1.0;
                                }
                                else
                                {
                                    _5327 = _5234;
                                    _5326 = _5233;
                                }
                            }
                            float _5240;
                            if (_5233 > 0.0)
                            {
                                float _4371 = _5234 / _5233;
                                _5240 = fast::clamp(0.800000011920928955078125 + (((_4088.w - _4371) / fast::max(_4371, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5240 = 1.7000000476837158203125;
                            }
                            _5239 = _5240;
                        }
                        else
                        {
                            _5239 = 1.7000000476837158203125;
                        }
                        float _5237;
                        _5237 = 0.0;
                        float _4421;
                        for (int _5236 = 0; _5236 < 16; _5237 = _4421, _5236++)
                        {
                            float _4509;
                            float _4484 = (float(_5236) * 2.3999631404876708984375) + _2340;
                            float2 _4408 = (float2(cos(_4484), sin(_4484)) * sqrt((float(_5236) + 0.5) * 0.0625)) * (_294.shadow_texel_bias.z * _5239);
                            do
                            {
                                _4509 = spot_depth.sample(spot_samp, (_4201 + _4408), level(0.0)).x;
                                break;
                            } while(false);
                            _4421 = _5237 + step(_4308 + dot(_4291, _4408), _4509);
                        }
                        _5250 = _5237 * 0.0625;
                        break;
                    } while(false);
                    _5286 = _2447 * _5250;
                }
                else
                {
                    _5286 = _2447;
                }
                _5285 = _5286;
            }
            else
            {
                _5285 = _2421;
            }
            float3 _4757;
            float _4549 = fast::clamp(dot(_5101, _2401), 0.0, 1.0);
            float _4553 = fast::max(dot(_5101, _2232), 9.9999997473787516355514526367188e-05);
            float3 _4566 = (_2232 + _2401) * rsqrt(fast::max(dot(_2232 + _2401, _2232 + _2401), 9.9999999392252902907785028219223e-09));
            float _4570 = fast::clamp(dot(_5101, _4566), 0.0, 1.0);
            float _4573 = _2268 * _2268;
            float _4576 = _4573 * _4573;
            float _4586 = (1.0 - (_4570 * _4570)) + ((_4570 * _4570) * _4576);
            do
            {
                float3 _4679 = fast::clamp(_2281, float3(0.0), float3(1.0));
                float _4683 = 1.0 / (1.0 + (0.2877933979034423828125 * _2268));
                float _4688 = _4683 * (1.0 + (0.072488211095333099365234375 * _2268));
                float _4764 = 1.0 - _4553;
                float _4721 = dot(_2232, _2401) - (_4553 * _4549);
                float _4785 = 1.0 - _4549;
                _4757 = (((_4679 * _4683) * (1.0 + (_2268 * ((_4721 > 0.0) ? (_4721 / fast::max(fast::max(_4553, _4549), 9.9999999747524270787835121154785e-07)) : _4721)))) + ((((((_4679 * _4679) * _4688) / fast::max(float3(1.0) - (_4679 * (1.0 - _4688)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_4683 * (1.0 + ((_2268 * _4764) * (0.057108528912067413330078125 + (_4764 * (0.4918818771839141845703125 + (_4764 * ((-0.332181453704833984375) + (_4764 * 0.071442998945713043212890625))))))))))) * (1.0 - (_4683 * (1.0 + ((_2268 * _4785) * (0.057108528912067413330078125 + (_4785 * (0.4918818771839141845703125 + (_4785 * ((-0.332181453704833984375) + (_4785 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _4688, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _2488 = _5198 + (((((((float3(1.0) - _2331) * _4757) + (((_2273 + ((float3(1.0) - _2273) * powr(1.0 - fast::clamp(dot(_2232, _4566), 0.0, 1.0), 5.0))) * ((_4576 / ((3.1415927410125732421875 * _4586) * _4586)) * (0.5 / fast::max((_4549 * sqrt(((_4553 * _4553) * (1.0 - _4576)) + _4576)) + (_4553 * sqrt(((_4549 * _4549) * (1.0 - _4576)) + _4576)), 9.9999999747524270787835121154785e-07)))) * _2304)) * _4549) * _294.lamp_color_intensity[_5181].xyz) * _294.lamp_color_intensity[_5181].w) * _5285);
        }
        _5197 = _5198;
    }
    else
    {
        _5197 = _2373;
    }
    float _5185;
    float3 _5189;
    if ((!_2239) && (_1045.alpha_mode != 2u))
    {
        float _2507 = mix(1.0, _1987.x, fast::clamp(_1045.occlusion_strength, 0.0, 1.0));
        float _5186;
        float3 _5190;
        if ((_294.flags & 4u) != 0u)
        {
            float4 _2522 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _294.inv_screen), level(0.0));
            float4 _2053 = _2522;
            float _2530 = _2507 * mix(1.0, _2053.w, fast::clamp(_294.ao_strength, 0.0, 1.0));
            float3 _2054 = (_2522.xyz * 2.0) - float3(1.0);
            _5190 = fast::normalize(mix(_5101, ((_309.right_base.xyz * _2054.x) + (_309.up_pcss.xyz * _2054.y)) - (_309.forward_falloff.xyz * _2054.z), float3(_309.features.y * fast::min(0.85000002384185791015625, 1.0 - _2530))));
            _5186 = _2530;
        }
        else
        {
            _5190 = _5101;
            _5186 = _2507;
        }
        _5189 = _5190;
        _5185 = _5186;
    }
    else
    {
        _5189 = _5101;
        _5185 = 1.0;
    }
    float3 _2588 = select(float3(_5185), float3(_5185) / fast::max(float3(1.0) - (fast::clamp(_2281, float3(0.0), float3(1.0)) * (1.0 - _5185)), float3(9.9999997473787516355514526367188e-06)), bool3(_309.features.x > 0.0));
    float _2601 = fast::clamp((powr(fast::max(_2236 + _5185, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _2268) - 1.0)) - 1.0) + _5185, 0.0, 1.0);
    float3 _2605 = reflect(-_2232, _5101);
    float3 _4813 = _2273 + ((float3(1.0) - _2273) * powr(1.0 - fast::clamp(_2236, 0.0, 1.0), 5.0));
    float3 _2059 = _4813;
    float3 _5200;
    float3 _5201;
    float3 _5202;
    if ((_294.flags & 16u) != 0u)
    {
        float3 _4960;
        float3 _2626 = env_tex.sample(env_samp, _2605, level(_2268 * _294.max_lod)).xyz * _294.ibl_strength;
        float3 _2064 = _5189;
        float3 _4902 = ((((_294.sh[0].xyz * 0.2820949852466583251953125) + ((((_294.sh[1].xyz * _2064.y) + (_294.sh[2].xyz * _2064.z)) + (_294.sh[3].xyz * _2064.x)) * 0.48860299587249755859375)) + (((((_294.sh[4].xyz * _2064.x) * _2064.y) + ((_294.sh[5].xyz * _2064.y) * _2064.z)) + ((_294.sh[7].xyz * _2064.x) * _2064.z)) * 1.09254801273345947265625)) + ((_294.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2064.z) * _2064.z) - 1.0))) + ((_294.sh[8].xyz * 0.546274006366729736328125) * ((_2064.x * _2064.x) - (_2064.y * _2064.y)));
        float3 _2633 = (fast::max(float3(0.0), _4902) * _294.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _4924 = fast::clamp(_2281, float3(0.0), float3(1.0));
            float _4928 = 1.0 / (1.0 + (0.2877933979034423828125 * _2268));
            float _4933 = _4928 * (1.0 + (0.072488211095333099365234375 * _2268));
            float _5009 = 1.0 - _2236;
            float _5025 = _4928 * (1.0 + ((_2268 * _5009) * (0.057108528912067413330078125 + (_5009 * (0.4918818771839141845703125 + (_5009 * ((-0.332181453704833984375) + (_5009 * 0.071442998945713043212890625))))))));
            _4960 = (_4924 * _5025) + ((((_4924 * _4924) * _4933) / fast::max(float3(1.0) - (_4924 * (1.0 - _4933)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _5025));
            break;
        } while(false);
        _5202 = _2626;
        _5201 = _2633;
        _5200 = (((_2633 * _4960) * (float3(1.0) - _2331)) * _2588) + (((_2626 * _2312) + (_2633 * fast::max(float3(0.0), _2331 - _2312))) * _2601);
    }
    else
    {
        float3 _2072 = _2605;
        float3 _5060 = mix(_294.hemi_ground.xyz, _294.hemi_sky.xyz, float3((_2072.y * 0.5) + 0.5));
        float3 _2073 = _5189;
        float3 _5074 = mix(_294.hemi_ground.xyz, _294.hemi_sky.xyz, float3((_2073.y * 0.5) + 0.5));
        _5202 = _5060;
        _5201 = _5074;
        _5200 = ((_5074 * _2281) * _2588) + (((_5060 * (0.25 * _2247)) * _4813) * _2601);
    }
    float3 _5203;
    float _5206;
    if (_2239)
    {
        float _2693 = fast::clamp(_1980.w, 0.0, 1.0);
        float _2701 = _2059.x + ((1.0 - _2059.x) * _2693);
        _5206 = _2701;
        _5203 = ((_5197 + (_5202 * _4813)) + (((_5201 * _2119.xyz) * _2693) * (float3(1.0) - _4813))) / float3(_2701);
    }
    else
    {
        _5206 = (_1045.alpha_mode == 2u) ? fast::clamp(_1980.w, 0.0, 1.0) : 1.0;
        _5203 = _5197 + _5200;
    }
    float3 _2725 = _5203 + ((_2160.xyz * _1045.emissive_factor_strength.xyz) * _1045.emissive_factor_strength.w);
    float3 _5204;
    if (((_294.flags & 1u) != 0u) && (_294.fog_color_density.w > 0.0))
    {
        float _2737 = fast::max(_309.forward_falloff.w, 0.0);
        float _2743 = fast::clamp((-_1993.y) * _2737, -40.0, 40.0);
        _5204 = mix(_294.fog_color_density.xyz + (((_294.sun_color.xyz * _294.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2232, _294.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0)), _2725, float3(exp(((-(_294.fog_color_density.w * exp(fast::clamp((_309.right_base.w - _294.camera_pos.y) * _2737, -40.0, 40.0)))) * length(_2230)) * ((abs(_2743) < 0.001000000047497451305389404296875) ? (1.0 - (_2743 * 0.5)) : ((1.0 - exp(-_2743)) / _2743)))));
    }
    else
    {
        _5204 = _2725;
    }
    out._entryPointOutput = float4(_5204, _5206);
    return out;
}
