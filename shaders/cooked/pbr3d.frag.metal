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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _1044 [[buffer(0)]], constant PbrSceneUniform& _294 [[buffer(1)]], constant CascadeUniform& _309 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> dfg_tex [[texture(8)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler dfg_samp [[sampler(8)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _2089 = in.v_uv * _1044.uv_transform.zw;
    float2 _1977 = _2089;
    float2 _2107 = (_1044.uv_transform.xy + (_2089 * _1044.uv_rot.x)) + (float2(_1977.y, -_1977.x) * _1044.uv_rot.y);
    float4 _2112 = albedo_tex.sample(albedo_samp, _2107);
    float4 _2118 = (_2112 * _1044.base_color_factor) * in.v_tint;
    float4 _1979 = _2118;
    float3 _2121 = dfdx(in.v_world_pos);
    float3 _2124 = dfdy(in.v_world_pos);
    float3 _2127 = fast::normalize(in.v_world_normal);
    float3 _2129 = dfdx(_2127);
    float3 _2131 = dfdy(_2127);
    float3 _1986 = orm_tex.sample(orm_samp, _2107).xyz;
    float3 _1987 = (normal_tex.sample(normal_samp, _2107).xyz * 2.0) - float3(1.0);
    float4 _2159 = emissive_tex.sample(emissive_samp, _2107);
    if ((_1044.alpha_mode == 1u) && (_1979.w < _1044.alpha_cutoff))
    {
        discard_fragment();
    }
    float3 _2191 = fast::normalize(in.v_world_tangent.xyz - (_2127 * dot(_2127, in.v_world_tangent.xyz)));
    float3 _2215 = fast::normalize((((_2191 * _1987.x) + ((cross(_2127, _2191) * in.v_world_tangent.w) * _1987.y)) * _1044.normal_scale) + (_2127 * _1987.z));
    float3 _5100;
    float3 _5101;
    if (!gl_FrontFacing)
    {
        _5101 = -_2127;
        _5100 = -_2215;
    }
    else
    {
        _5101 = _2127;
        _5100 = _2215;
    }
    float3 _2229 = _294.camera_pos.xyz - in.v_world_pos;
    float3 _1992 = _2229;
    float3 _2231 = fast::normalize(_2229);
    float _2235 = fast::clamp(dot(_5100, _2231), 0.0, 1.0);
    bool _2238 = _1044.shading_mode == 2u;
    float _2246 = _2238 ? 0.0 : fast::clamp(_1986.z * _1044.metallic_factor, 0.0, 1.0);
    float _2254 = fast::clamp(_1986.y * _1044.roughness_factor, 0.04500000178813934326171875, _2238 ? 0.180000007152557373046875 : 1.0);
    float _2257 = _2254 * _2254;
    float _2267 = sqrt(sqrt(fast::clamp((_2257 * _2257) + fast::min((dot(_2129, _2129) + dot(_2131, _2131)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float3 _2272 = mix(float3(0.039999999105930328369140625), _2118.xyz, float3(_2246));
    float3 _2280 = select(_2118.xyz * (1.0 - _2246), float3(0.0), bool3(_2238));
    float2 _2002 = float2(dfg_tex.sample(dfg_samp, float2(_2267, _2235), level(0.0)).xy);
    float _2296 = fast::clamp(_2002.x + _2002.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _2303 = float3(1.0) + (_2272 * ((1.0 / _2296) - 1.0));
    float3 _2311 = (_2272 * _2002.x) + float3(_2002.y);
    float3 _2330 = fast::clamp(_2311 / fast::max(float3(1.0) - ((_2272 + ((float3(1.0) - _2272) * float3(0.0476190485060214996337890625))) * (1.0 - _2296)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _2339 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _5177;
    if ((_294.flags & 2u) != 0u)
    {
        float _5152;
        do
        {
            float _2843 = dot(in.v_world_pos - _294.camera_pos.xyz, _309.forward_falloff.xyz);
            if (_2843 >= _309.splits.w)
            {
                _5152 = 1.0;
                break;
            }
            int _2864 = (_2843 > _309.splits.z) ? 3 : ((_2843 > _309.splits.y) ? 2 : int(_2843 > _309.splits.x));
            float4x4 _2815 = transpose(_309.cascade_vp[_2864]);
            float _5120;
            do
            {
                float _2961 = (_2864 < 0) ? _294.shadow_texel_bias.z : _294.shadow_texel_bias.x;
                float _5102;
                if (_2864 < 0)
                {
                    float _2973 = fast::max(_294.lamp_dir_outer[_294.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _5102 = (((fast::max(0.0, (_309.cascade_vp[_2864] * float4(in.v_world_pos, 1.0)).w) * _2961) * 2.0) * sqrt(fast::clamp(1.0 - (_2973 * _2973), 0.0, 1.0))) / _2973;
                }
                else
                {
                    _5102 = _309.world_texel[max(0, _2864)];
                }
                float4 _3020 = _309.cascade_vp[_2864] * float4(in.v_world_pos + (_5101 * ((_5102 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5101, _294.sun_dir_and_intensity.xyz) * dot(_5101, _294.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _2923 = _3020;
                if (_2923.w <= 0.0)
                {
                    _5120 = 1.0;
                    break;
                }
                float3 _3031 = _3020.xyz / float3(_2923.w);
                float3 _2924 = _3031;
                float2 _3036 = (_3031.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_3036 < float2(0.0)) || any(_3036 > float2(1.0))) || (_2924.z < 0.0)) || (_2924.z > 1.0))
                {
                    _5120 = 1.0;
                    break;
                }
                float4 _3060 = _309.cascade_vp[_2864] * float4(_2121, 0.0);
                float4 _2926 = _3060;
                float4 _3067 = _309.cascade_vp[_2864] * float4(_2124, 0.0);
                float4 _2927 = _3067;
                float3 _2928 = (_3060.xyz - (_3031 * _2926.w)) * float3(0.5, -0.5, 1.0);
                float3 _2929 = (_3067.xyz - (_3031 * _2927.w)) * float3(0.5, -0.5, 1.0);
                float _3094 = (_2928.x * _2929.y) - (_2928.y * _2929.x);
                float2 _3126 = select(fast::clamp(float2((_2928.z * _2929.y) - (_2928.y * _2929.z), (_2928.x * _2929.z) - (_2928.z * _2929.x)) / float2(_3094), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3094) < 9.9999999600419720025001879548654e-13));
                float _3143 = (_2924.z - ((_2864 < 0) ? _294.shadow_texel_bias.w : _294.shadow_texel_bias.y)) - dot(abs(_3126), float2(_2961) * 0.550000011920928955078125);
                float _5109;
                if ((_309.up_pcss.w > 0.0) && (_2864 <= 0))
                {
                    float _5104;
                    float _5105;
                    _5105 = 0.0;
                    _5104 = 0.0;
                    float _5295;
                    float _5296;
                    for (int _5103 = 0; _5103 < 16; _5105 = _5296, _5104 = _5295, _5103++)
                    {
                        float _3272 = (float(_5103) * 2.3999631404876708984375) + _2339;
                        float2 _3161 = (float2(cos(_3272), sin(_3272)) * sqrt((float(_5103) + 0.5) * 0.0625)) * (6.0 * _2961);
                        float2 _3164 = _3036 + _3161;
                        float _5115;
                        do
                        {
                            if (_2864 < 0)
                            {
                                _5115 = spot_depth.sample(spot_samp, _3164, level(0.0)).x;
                                break;
                            }
                            float3 _3307 = float3(_3164, float(_2864));
                            _5115 = sun_depth.sample(sun_samp, _3307.xy, uint(rint(_3307.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_5115 < (_3143 + dot(_3126, _3161)))
                        {
                            _5296 = _5105 + ((_2864 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5115 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _294.lamp_pos_radius[min(5u, _294.shadow_lamp)].w)))))) : _5115);
                            _5295 = _5104 + 1.0;
                        }
                        else
                        {
                            _5296 = _5105;
                            _5295 = _5104;
                        }
                    }
                    float _5110;
                    if (_5104 > 0.0)
                    {
                        float _3206 = _5105 / _5104;
                        _5110 = fast::clamp(0.800000011920928955078125 + (((_2864 < 0) ? ((_2923.w - _3206) / fast::max(_3206, 0.1500000059604644775390625)) : ((_2924.z - _3206) / length(_2815[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _5110 = 1.7000000476837158203125;
                    }
                    _5109 = _5110;
                }
                else
                {
                    _5109 = 1.7000000476837158203125;
                }
                float _5107;
                _5107 = 0.0;
                float _3256;
                for (int _5106 = 0; _5106 < 16; _5107 = _3256, _5106++)
                {
                    float _3319 = (float(_5106) * 2.3999631404876708984375) + _2339;
                    float2 _3243 = (float2(cos(_3319), sin(_3319)) * sqrt((float(_5106) + 0.5) * 0.0625)) * (_2961 * _5109);
                    float2 _3251 = _3036 + _3243;
                    float _5112;
                    do
                    {
                        if (_2864 < 0)
                        {
                            _5112 = spot_depth.sample(spot_samp, _3251, level(0.0)).x;
                            break;
                        }
                        float3 _3354 = float3(_3251, float(_2864));
                        _5112 = sun_depth.sample(sun_samp, _3354.xy, uint(rint(_3354.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3256 = _5107 + step(_3143 + dot(_3126, _3243), _5112);
                }
                _5120 = _5107 * 0.0625;
                break;
            } while(false);
            float _2887 = smoothstep(_309.splits[_2864] * 0.89999997615814208984375, _309.splits[_2864], _2843);
            float _5151;
            if (_2887 > 0.0)
            {
                float _5150;
                if (_2864 < 3)
                {
                    int _2895 = _2864 + 1;
                    int _2897 = _2864 + 1;
                    float4x4 _2825 = transpose(_309.cascade_vp[_2897]);
                    float _5139;
                    do
                    {
                        float _3404 = (_2895 < 0) ? _294.shadow_texel_bias.z : _294.shadow_texel_bias.x;
                        float _5121;
                        if (_2895 < 0)
                        {
                            float _3416 = fast::max(_294.lamp_dir_outer[_294.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _5121 = (((fast::max(0.0, (_309.cascade_vp[_2897] * float4(in.v_world_pos, 1.0)).w) * _3404) * 2.0) * sqrt(fast::clamp(1.0 - (_3416 * _3416), 0.0, 1.0))) / _3416;
                        }
                        else
                        {
                            _5121 = _309.world_texel[max(0, _2895)];
                        }
                        float4 _3463 = _309.cascade_vp[_2897] * float4(in.v_world_pos + (_5101 * ((_5121 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5101, _294.sun_dir_and_intensity.xyz) * dot(_5101, _294.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3366 = _3463;
                        if (_3366.w <= 0.0)
                        {
                            _5139 = 1.0;
                            break;
                        }
                        float3 _3474 = _3463.xyz / float3(_3366.w);
                        float3 _3367 = _3474;
                        float2 _3479 = (_3474.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3479 < float2(0.0)) || any(_3479 > float2(1.0))) || (_3367.z < 0.0)) || (_3367.z > 1.0))
                        {
                            _5139 = 1.0;
                            break;
                        }
                        float4 _3503 = _309.cascade_vp[_2897] * float4(_2121, 0.0);
                        float4 _3369 = _3503;
                        float4 _3510 = _309.cascade_vp[_2897] * float4(_2124, 0.0);
                        float4 _3370 = _3510;
                        float3 _3371 = (_3503.xyz - (_3474 * _3369.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3372 = (_3510.xyz - (_3474 * _3370.w)) * float3(0.5, -0.5, 1.0);
                        float _3537 = (_3371.x * _3372.y) - (_3371.y * _3372.x);
                        float2 _3569 = select(fast::clamp(float2((_3371.z * _3372.y) - (_3371.y * _3372.z), (_3371.x * _3372.z) - (_3371.z * _3372.x)) / float2(_3537), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3537) < 9.9999999600419720025001879548654e-13));
                        float _3586 = (_3367.z - ((_2895 < 0) ? _294.shadow_texel_bias.w : _294.shadow_texel_bias.y)) - dot(abs(_3569), float2(_3404) * 0.550000011920928955078125);
                        float _5128;
                        if ((_309.up_pcss.w > 0.0) && (_2895 <= 0))
                        {
                            float _5123;
                            float _5124;
                            _5124 = 0.0;
                            _5123 = 0.0;
                            float _5300;
                            float _5301;
                            for (int _5122 = 0; _5122 < 16; _5124 = _5301, _5123 = _5300, _5122++)
                            {
                                float _3715 = (float(_5122) * 2.3999631404876708984375) + _2339;
                                float2 _3604 = (float2(cos(_3715), sin(_3715)) * sqrt((float(_5122) + 0.5) * 0.0625)) * (6.0 * _3404);
                                float2 _3607 = _3479 + _3604;
                                float _5134;
                                do
                                {
                                    if (_2895 < 0)
                                    {
                                        _5134 = spot_depth.sample(spot_samp, _3607, level(0.0)).x;
                                        break;
                                    }
                                    float3 _3750 = float3(_3607, float(_2895));
                                    _5134 = sun_depth.sample(sun_samp, _3750.xy, uint(rint(_3750.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5134 < (_3586 + dot(_3569, _3604)))
                                {
                                    _5301 = _5124 + ((_2895 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5134 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _294.lamp_pos_radius[min(5u, _294.shadow_lamp)].w)))))) : _5134);
                                    _5300 = _5123 + 1.0;
                                }
                                else
                                {
                                    _5301 = _5124;
                                    _5300 = _5123;
                                }
                            }
                            float _5129;
                            if (_5123 > 0.0)
                            {
                                float _3649 = _5124 / _5123;
                                _5129 = fast::clamp(0.800000011920928955078125 + (((_2895 < 0) ? ((_3366.w - _3649) / fast::max(_3649, 0.1500000059604644775390625)) : ((_3367.z - _3649) / length(_2825[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5129 = 1.7000000476837158203125;
                            }
                            _5128 = _5129;
                        }
                        else
                        {
                            _5128 = 1.7000000476837158203125;
                        }
                        float _5126;
                        _5126 = 0.0;
                        float _3699;
                        for (int _5125 = 0; _5125 < 16; _5126 = _3699, _5125++)
                        {
                            float _3762 = (float(_5125) * 2.3999631404876708984375) + _2339;
                            float2 _3686 = (float2(cos(_3762), sin(_3762)) * sqrt((float(_5125) + 0.5) * 0.0625)) * (_3404 * _5128);
                            float2 _3694 = _3479 + _3686;
                            float _5131;
                            do
                            {
                                if (_2895 < 0)
                                {
                                    _5131 = spot_depth.sample(spot_samp, _3694, level(0.0)).x;
                                    break;
                                }
                                float3 _3797 = float3(_3694, float(_2895));
                                _5131 = sun_depth.sample(sun_samp, _3797.xy, uint(rint(_3797.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _3699 = _5126 + step(_3586 + dot(_3569, _3686), _5131);
                        }
                        _5139 = _5126 * 0.0625;
                        break;
                    } while(false);
                    _5150 = _5139;
                }
                else
                {
                    _5150 = 1.0;
                }
                _5151 = mix(_5120, _5150, _2887);
            }
            else
            {
                _5151 = _5120;
            }
            _5152 = _5151;
            break;
        } while(false);
        _5177 = _5152;
    }
    else
    {
        _5177 = 1.0;
    }
    float3 _4035;
    float _3827 = fast::clamp(dot(_5100, _294.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _3831 = fast::max(dot(_5100, _2231), 9.9999997473787516355514526367188e-05);
    float3 _3844 = (_2231 + _294.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2231 + _294.sun_dir_and_intensity.xyz, _2231 + _294.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _3848 = fast::clamp(dot(_5100, _3844), 0.0, 1.0);
    float _3851 = _2267 * _2267;
    float _3854 = _3851 * _3851;
    float _3864 = (1.0 - (_3848 * _3848)) + ((_3848 * _3848) * _3854);
    do
    {
        float3 _3957 = fast::clamp(_2280, float3(0.0), float3(1.0));
        float _3961 = 1.0 / (1.0 + (0.2877933979034423828125 * _2267));
        float _3966 = _3961 * (1.0 + (0.072488211095333099365234375 * _2267));
        float _4042 = 1.0 - _3831;
        float _3999 = dot(_2231, _294.sun_dir_and_intensity.xyz) - (_3831 * _3827);
        float _4063 = 1.0 - _3827;
        _4035 = (((_3957 * _3961) * (1.0 + (_2267 * ((_3999 > 0.0) ? (_3999 / fast::max(fast::max(_3831, _3827), 9.9999999747524270787835121154785e-07)) : _3999)))) + ((((((_3957 * _3957) * _3966) / fast::max(float3(1.0) - (_3957 * (1.0 - _3966)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_3961 * (1.0 + ((_2267 * _4042) * (0.057108528912067413330078125 + (_4042 * (0.4918818771839141845703125 + (_4042 * ((-0.332181453704833984375) + (_4042 * 0.071442998945713043212890625))))))))))) * (1.0 - (_3961 * (1.0 + ((_2267 * _4063) * (0.057108528912067413330078125 + (_4063 * (0.4918818771839141845703125 + (_4063 * ((-0.332181453704833984375) + (_4063 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _3966, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _2372 = ((((((float3(1.0) - _2330) * _4035) + (((_2272 + ((float3(1.0) - _2272) * powr(1.0 - fast::clamp(dot(_2231, _3844), 0.0, 1.0), 5.0))) * ((_3854 / ((3.1415927410125732421875 * _3864) * _3864)) * (0.5 / fast::max((_3827 * sqrt(((_3831 * _3831) * (1.0 - _3854)) + _3854)) + (_3831 * sqrt(((_3827 * _3827) * (1.0 - _3854)) + _3854)), 9.9999999747524270787835121154785e-07)))) * _2303)) * _3827) * _294.sun_color.xyz) * _294.sun_dir_and_intensity.w) * _5177;
    float3 _5194;
    if ((_294.flags & 8u) != 0u)
    {
        float3 _5195;
        _5195 = _2372;
        float3 _2487;
        for (uint _5178 = 0u; _5178 < min(6u, _294.lamp_count); _5195 = _2487, _5178++)
        {
            float3 _2392 = _294.lamp_pos_radius[_5178].xyz - in.v_world_pos;
            float _2396 = fast::max(dot(_2392, _2392), 9.9999999747524270787835121154785e-07);
            float3 _2400 = _2392 * rsqrt(_2396);
            float _2409 = _2396 / fast::max(_294.lamp_pos_radius[_5178].w * _294.lamp_pos_radius[_5178].w, 9.9999999747524270787835121154785e-07);
            float _2414 = fast::clamp(1.0 - (_2409 * _2409), 0.0, 1.0);
            float _2420 = (_2414 * _2414) / fast::max(_2396, 0.00999999977648258209228515625);
            float _5281;
            if (_294.lamp_inner_spot[_5178].y > 0.5)
            {
                float _2446 = _2420 * smoothstep(_294.lamp_dir_outer[_5178].w, fast::max(_294.lamp_dir_outer[_5178].w + 9.9999997473787516355514526367188e-06, _294.lamp_inner_spot[_5178].x), dot(-_2400, _294.lamp_dir_outer[_5178].xyz));
                float _5282;
                if (_5178 == _294.shadow_lamp)
                {
                    float _5246;
                    do
                    {
                        float _4137 = fast::max(_294.lamp_dir_outer[_294.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _4184 = _294.spot_light_vp * float4(in.v_world_pos + (_5101 * ((((((fast::max(0.0, (_294.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _294.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_4137 * _4137), 0.0, 1.0))) / _4137) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5101, _2400) * dot(_5101, _2400)), 0.0, 1.0)))), 1.0);
                        float4 _4087 = _4184;
                        if (_4087.w <= 0.0)
                        {
                            _5246 = 1.0;
                            break;
                        }
                        float3 _4195 = _4184.xyz / float3(_4087.w);
                        float3 _4088 = _4195;
                        float2 _4200 = (_4195.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4200 < float2(0.0)) || any(_4200 > float2(1.0))) || (_4088.z < 0.0)) || (_4088.z > 1.0))
                        {
                            _5246 = 1.0;
                            break;
                        }
                        float4 _4224 = _294.spot_light_vp * float4(_2121, 0.0);
                        float4 _4090 = _4224;
                        float4 _4231 = _294.spot_light_vp * float4(_2124, 0.0);
                        float4 _4091 = _4231;
                        float3 _4092 = (_4224.xyz - (_4195 * _4090.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4093 = (_4231.xyz - (_4195 * _4091.w)) * float3(0.5, -0.5, 1.0);
                        float _4258 = (_4092.x * _4093.y) - (_4092.y * _4093.x);
                        float2 _4290 = select(fast::clamp(float2((_4092.z * _4093.y) - (_4092.y * _4093.z), (_4092.x * _4093.z) - (_4092.z * _4093.x)) / float2(_4258), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4258) < 9.9999999600419720025001879548654e-13));
                        float _4307 = (_4088.z - _294.shadow_texel_bias.w) - dot(abs(_4290), float2(_294.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _5235;
                        if (_309.up_pcss.w > 0.0)
                        {
                            float _5230;
                            float _5231;
                            _5231 = 0.0;
                            _5230 = 0.0;
                            float _5318;
                            float _5319;
                            for (int _5229 = 0; _5229 < 16; _5231 = _5319, _5230 = _5318, _5229++)
                            {
                                float _4461;
                                float _4436 = (float(_5229) * 2.3999631404876708984375) + _2339;
                                float2 _4325 = (float2(cos(_4436), sin(_4436)) * sqrt((float(_5229) + 0.5) * 0.0625)) * (6.0 * _294.shadow_texel_bias.z);
                                do
                                {
                                    _4461 = spot_depth.sample(spot_samp, (_4200 + _4325), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4461 < (_4307 + dot(_4290, _4325)))
                                {
                                    _5319 = _5231 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4461 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _294.lamp_pos_radius[min(5u, _294.shadow_lamp)].w))))));
                                    _5318 = _5230 + 1.0;
                                }
                                else
                                {
                                    _5319 = _5231;
                                    _5318 = _5230;
                                }
                            }
                            float _5236;
                            if (_5230 > 0.0)
                            {
                                float _4370 = _5231 / _5230;
                                _5236 = fast::clamp(0.800000011920928955078125 + (((_4087.w - _4370) / fast::max(_4370, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5236 = 1.7000000476837158203125;
                            }
                            _5235 = _5236;
                        }
                        else
                        {
                            _5235 = 1.7000000476837158203125;
                        }
                        float _5233;
                        _5233 = 0.0;
                        float _4420;
                        for (int _5232 = 0; _5232 < 16; _5233 = _4420, _5232++)
                        {
                            float _4508;
                            float _4483 = (float(_5232) * 2.3999631404876708984375) + _2339;
                            float2 _4407 = (float2(cos(_4483), sin(_4483)) * sqrt((float(_5232) + 0.5) * 0.0625)) * (_294.shadow_texel_bias.z * _5235);
                            do
                            {
                                _4508 = spot_depth.sample(spot_samp, (_4200 + _4407), level(0.0)).x;
                                break;
                            } while(false);
                            _4420 = _5233 + step(_4307 + dot(_4290, _4407), _4508);
                        }
                        _5246 = _5233 * 0.0625;
                        break;
                    } while(false);
                    _5282 = _2446 * _5246;
                }
                else
                {
                    _5282 = _2446;
                }
                _5281 = _5282;
            }
            else
            {
                _5281 = _2420;
            }
            float3 _4756;
            float _4548 = fast::clamp(dot(_5100, _2400), 0.0, 1.0);
            float _4552 = fast::max(dot(_5100, _2231), 9.9999997473787516355514526367188e-05);
            float3 _4565 = (_2231 + _2400) * rsqrt(fast::max(dot(_2231 + _2400, _2231 + _2400), 9.9999999392252902907785028219223e-09));
            float _4569 = fast::clamp(dot(_5100, _4565), 0.0, 1.0);
            float _4572 = _2267 * _2267;
            float _4575 = _4572 * _4572;
            float _4585 = (1.0 - (_4569 * _4569)) + ((_4569 * _4569) * _4575);
            do
            {
                float3 _4678 = fast::clamp(_2280, float3(0.0), float3(1.0));
                float _4682 = 1.0 / (1.0 + (0.2877933979034423828125 * _2267));
                float _4687 = _4682 * (1.0 + (0.072488211095333099365234375 * _2267));
                float _4763 = 1.0 - _4552;
                float _4720 = dot(_2231, _2400) - (_4552 * _4548);
                float _4784 = 1.0 - _4548;
                _4756 = (((_4678 * _4682) * (1.0 + (_2267 * ((_4720 > 0.0) ? (_4720 / fast::max(fast::max(_4552, _4548), 9.9999999747524270787835121154785e-07)) : _4720)))) + ((((((_4678 * _4678) * _4687) / fast::max(float3(1.0) - (_4678 * (1.0 - _4687)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_4682 * (1.0 + ((_2267 * _4763) * (0.057108528912067413330078125 + (_4763 * (0.4918818771839141845703125 + (_4763 * ((-0.332181453704833984375) + (_4763 * 0.071442998945713043212890625))))))))))) * (1.0 - (_4682 * (1.0 + ((_2267 * _4784) * (0.057108528912067413330078125 + (_4784 * (0.4918818771839141845703125 + (_4784 * ((-0.332181453704833984375) + (_4784 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _4687, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _2487 = _5195 + (((((((float3(1.0) - _2330) * _4756) + (((_2272 + ((float3(1.0) - _2272) * powr(1.0 - fast::clamp(dot(_2231, _4565), 0.0, 1.0), 5.0))) * ((_4575 / ((3.1415927410125732421875 * _4585) * _4585)) * (0.5 / fast::max((_4548 * sqrt(((_4552 * _4552) * (1.0 - _4575)) + _4575)) + (_4552 * sqrt(((_4548 * _4548) * (1.0 - _4575)) + _4575)), 9.9999999747524270787835121154785e-07)))) * _2303)) * _4548) * _294.lamp_color_intensity[_5178].xyz) * _294.lamp_color_intensity[_5178].w) * _5281);
        }
        _5194 = _5195;
    }
    else
    {
        _5194 = _2372;
    }
    float _5182;
    float3 _5186;
    if ((!_2238) && (_1044.alpha_mode != 2u))
    {
        float _2506 = mix(1.0, _1986.x, fast::clamp(_1044.occlusion_strength, 0.0, 1.0));
        float _5183;
        float3 _5187;
        if ((_294.flags & 4u) != 0u)
        {
            float4 _2521 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _294.inv_screen), level(0.0));
            float4 _2052 = _2521;
            float _2529 = _2506 * mix(1.0, _2052.w, fast::clamp(_294.ao_strength, 0.0, 1.0));
            float3 _2053 = (_2521.xyz * 2.0) - float3(1.0);
            _5187 = fast::normalize(mix(_5100, ((_309.right_base.xyz * _2053.x) + (_309.up_pcss.xyz * _2053.y)) - (_309.forward_falloff.xyz * _2053.z), float3(_309.features.y * fast::min(0.85000002384185791015625, 1.0 - _2529))));
            _5183 = _2529;
        }
        else
        {
            _5187 = _5100;
            _5183 = _2506;
        }
        _5186 = _5187;
        _5182 = _5183;
    }
    else
    {
        _5186 = _5100;
        _5182 = 1.0;
    }
    float3 _2587 = select(float3(_5182), float3(_5182) / fast::max(float3(1.0) - (fast::clamp(_2280, float3(0.0), float3(1.0)) * (1.0 - _5182)), float3(9.9999997473787516355514526367188e-06)), bool3(_309.features.x > 0.0));
    float _2600 = fast::clamp((powr(fast::max(_2235 + _5182, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _2267) - 1.0)) - 1.0) + _5182, 0.0, 1.0);
    float3 _2604 = reflect(-_2231, _5100);
    float3 _4812 = _2272 + ((float3(1.0) - _2272) * powr(1.0 - fast::clamp(_2235, 0.0, 1.0), 5.0));
    float3 _2058 = _4812;
    float3 _5197;
    float3 _5198;
    float3 _5199;
    if ((_294.flags & 16u) != 0u)
    {
        float3 _4959;
        float3 _2625 = env_tex.sample(env_samp, _2604, level(_2267 * _294.max_lod)).xyz * _294.ibl_strength;
        float3 _2063 = _5186;
        float3 _4901 = ((((_294.sh[0].xyz * 0.2820949852466583251953125) + ((((_294.sh[1].xyz * _2063.y) + (_294.sh[2].xyz * _2063.z)) + (_294.sh[3].xyz * _2063.x)) * 0.48860299587249755859375)) + (((((_294.sh[4].xyz * _2063.x) * _2063.y) + ((_294.sh[5].xyz * _2063.y) * _2063.z)) + ((_294.sh[7].xyz * _2063.x) * _2063.z)) * 1.09254801273345947265625)) + ((_294.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2063.z) * _2063.z) - 1.0))) + ((_294.sh[8].xyz * 0.546274006366729736328125) * ((_2063.x * _2063.x) - (_2063.y * _2063.y)));
        float3 _2632 = (fast::max(float3(0.0), _4901) * _294.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _4923 = fast::clamp(_2280, float3(0.0), float3(1.0));
            float _4927 = 1.0 / (1.0 + (0.2877933979034423828125 * _2267));
            float _4932 = _4927 * (1.0 + (0.072488211095333099365234375 * _2267));
            float _5008 = 1.0 - _2235;
            float _5024 = _4927 * (1.0 + ((_2267 * _5008) * (0.057108528912067413330078125 + (_5008 * (0.4918818771839141845703125 + (_5008 * ((-0.332181453704833984375) + (_5008 * 0.071442998945713043212890625))))))));
            _4959 = (_4923 * _5024) + ((((_4923 * _4923) * _4932) / fast::max(float3(1.0) - (_4923 * (1.0 - _4932)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _5024));
            break;
        } while(false);
        _5199 = _2625;
        _5198 = _2632;
        _5197 = (((_2632 * _4959) * (float3(1.0) - _2330)) * _2587) + (((_2625 * _2311) + (_2632 * fast::max(float3(0.0), _2330 - _2311))) * _2600);
    }
    else
    {
        float3 _2071 = _2604;
        float3 _5059 = mix(_294.hemi_ground.xyz, _294.hemi_sky.xyz, float3((_2071.y * 0.5) + 0.5));
        float3 _2072 = _5186;
        float3 _5073 = mix(_294.hemi_ground.xyz, _294.hemi_sky.xyz, float3((_2072.y * 0.5) + 0.5));
        _5199 = _5059;
        _5198 = _5073;
        _5197 = ((_5073 * _2280) * _2587) + (((_5059 * (0.25 * _2246)) * _4812) * _2600);
    }
    float3 _5200;
    float _5203;
    if (_2238)
    {
        float _2692 = fast::clamp(_1979.w, 0.0, 1.0);
        float _2700 = _2058.x + ((1.0 - _2058.x) * _2692);
        _5203 = _2700;
        _5200 = ((_5194 + (_5199 * _4812)) + (((_5198 * _2118.xyz) * _2692) * (float3(1.0) - _4812))) / float3(_2700);
    }
    else
    {
        _5203 = (_1044.alpha_mode == 2u) ? fast::clamp(_1979.w, 0.0, 1.0) : 1.0;
        _5200 = _5194 + _5197;
    }
    float3 _2724 = _5200 + ((_2159.xyz * _1044.emissive_factor_strength.xyz) * _1044.emissive_factor_strength.w);
    float3 _5201;
    if (((_294.flags & 1u) != 0u) && (_294.fog_color_density.w > 0.0))
    {
        float _2736 = fast::max(_309.forward_falloff.w, 0.0);
        float _2742 = fast::clamp((-_1992.y) * _2736, -40.0, 40.0);
        _5201 = mix(_294.fog_color_density.xyz + (((_294.sun_color.xyz * _294.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2231, _294.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0)), _2724, float3(exp(((-(_294.fog_color_density.w * exp(fast::clamp((_309.right_base.w - _294.camera_pos.y) * _2736, -40.0, 40.0)))) * length(_2229)) * ((abs(_2742) < 0.001000000047497451305389404296875) ? (1.0 - (_2742 * 0.5)) : ((1.0 - exp(-_2742)) / _2742)))));
    }
    else
    {
        _5201 = _2724;
    }
    out._entryPointOutput = float4(_5201, _5203);
    return out;
}
