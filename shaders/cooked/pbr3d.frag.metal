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
    float4 ext_pbr;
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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _1272 [[buffer(0)]], constant PbrSceneUniform& _316 [[buffer(1)]], constant CascadeUniform& _331 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> dfg_tex [[texture(8)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler dfg_samp [[sampler(8)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _2439 = in.v_uv * _1272.uv_transform.zw;
    float2 _2300 = _2439;
    float2 _2457 = (_1272.uv_transform.xy + (_2439 * _1272.uv_rot.x)) + (float2(_2300.y, -_2300.x) * _1272.uv_rot.y);
    float4 _2462 = albedo_tex.sample(albedo_samp, _2457);
    float4 _2468 = (_2462 * _1272.base_color_factor) * in.v_tint;
    float4 _2302 = _2468;
    float3 _2471 = dfdx(in.v_world_pos);
    float3 _2474 = dfdy(in.v_world_pos);
    float3 _2477 = fast::normalize(in.v_world_normal);
    float3 _2479 = dfdx(_2477);
    float3 _2481 = dfdy(_2477);
    float3 _2309 = orm_tex.sample(orm_samp, _2457).xyz;
    float3 _2310 = (normal_tex.sample(normal_samp, _2457).xyz * 2.0) - float3(1.0);
    float4 _2509 = emissive_tex.sample(emissive_samp, _2457);
    float3 _2517 = (_2509.xyz * _1272.emissive_factor_strength.xyz) * _1272.emissive_factor_strength.w;
    if ((_1272.alpha_mode == 1u) && (_2302.w < _1272.alpha_cutoff))
    {
        discard_fragment();
    }
    float3 _2541 = fast::normalize(in.v_world_tangent.xyz - (_2477 * dot(_2477, in.v_world_tangent.xyz)));
    float3 _2565 = fast::normalize((((_2541 * _2310.x) + ((cross(_2477, _2541) * in.v_world_tangent.w) * _2310.y)) * _1272.normal_scale) + (_2477 * _2310.z));
    float3 _6293;
    float3 _6294;
    if (!gl_FrontFacing)
    {
        _6294 = -_2477;
        _6293 = -_2565;
    }
    else
    {
        _6294 = _2477;
        _6293 = _2565;
    }
    float3 _2579 = _316.camera_pos.xyz - in.v_world_pos;
    float3 _2581 = fast::normalize(_2579);
    float _2585 = fast::clamp(dot(_6293, _2581), 0.0, 1.0);
    bool _2588 = _1272.shading_mode == 2u;
    float _2596 = _2588 ? 0.0 : fast::clamp(_2309.z * _1272.metallic_factor, 0.0, 1.0);
    float _2604 = fast::clamp(_2309.y * _1272.roughness_factor, 0.04500000178813934326171875, _2588 ? 0.180000007152557373046875 : 1.0);
    float _2607 = _2604 * _2604;
    float _2617 = sqrt(sqrt(fast::clamp((_2607 * _2607) + fast::min((dot(_2479, _2479) + dot(_2481, _2481)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float _2620 = fast::clamp(_1272.ext_pbr.x, 0.0, 1.0);
    float _2623 = fast::clamp(_1272.ext_pbr.y, 0.04500000178813934326171875, 1.0);
    float _2630 = (_1272.ext_pbr.z - 1.0) / (_1272.ext_pbr.z + 1.0);
    float _2648 = _2588 ? 0.0 : fast::clamp(_1272.ext_pbr.w, 0.0, 1.0);
    float _2652 = _2648 * (1.0 - _2596);
    float3 _2659 = mix(float3((_1272.ext_pbr.z <= 0.0) ? 0.0 : ((abs(_1272.ext_pbr.z - 1.5) < 9.9999997473787516355514526367188e-06) ? 0.039999999105930328369140625 : (_2630 * _2630))), _2468.xyz, float3(_2596));
    float3 _2670 = select((_2468.xyz * (1.0 - _2596)) * (1.0 - _2648), float3(0.0), bool3(_2588));
    float2 _2331 = float2(dfg_tex.sample(dfg_samp, float2(_2617, _2585), level(0.0)).xy);
    float _2686 = fast::clamp(_2331.x + _2331.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _2693 = float3(1.0) + (_2659 * ((1.0 / _2686) - 1.0));
    float3 _2701 = (_2659 * _2331.x) + float3(_2331.y);
    float3 _2720 = fast::clamp(_2701 / fast::max(float3(1.0) - ((_2659 + ((float3(1.0) - _2659) * float3(0.0476190485060214996337890625))) * (1.0 - _2686)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _3247 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _6370;
    if ((_316.flags & 2u) != 0u)
    {
        float _6345;
        do
        {
            float _3283 = dot(in.v_world_pos - _316.camera_pos.xyz, _331.forward_falloff.xyz);
            if (_3283 >= _331.splits.w)
            {
                _6345 = 1.0;
                break;
            }
            int _3304 = (_3283 > _331.splits.z) ? 3 : ((_3283 > _331.splits.y) ? 2 : int(_3283 > _331.splits.x));
            float4x4 _3255 = transpose(_331.cascade_vp[_3304]);
            float _6313;
            do
            {
                float _3401 = (_3304 < 0) ? _316.shadow_texel_bias.z : _316.shadow_texel_bias.x;
                float _6295;
                if (_3304 < 0)
                {
                    float _3413 = fast::max(_316.lamp_dir_outer[_316.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _6295 = (((fast::max(0.0, (_331.cascade_vp[_3304] * float4(in.v_world_pos, 1.0)).w) * _3401) * 2.0) * sqrt(fast::clamp(1.0 - (_3413 * _3413), 0.0, 1.0))) / _3413;
                }
                else
                {
                    _6295 = _331.world_texel[max(0, _3304)];
                }
                float4 _3460 = _331.cascade_vp[_3304] * float4(in.v_world_pos + (_6294 * ((_6295 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6294, _316.sun_dir_and_intensity.xyz) * dot(_6294, _316.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _3363 = _3460;
                if (_3363.w <= 0.0)
                {
                    _6313 = 1.0;
                    break;
                }
                float3 _3471 = _3460.xyz / float3(_3363.w);
                float3 _3364 = _3471;
                float2 _3476 = (_3471.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_3476 < float2(0.0)) || any(_3476 > float2(1.0))) || (_3364.z < 0.0)) || (_3364.z > 1.0))
                {
                    _6313 = 1.0;
                    break;
                }
                float4 _3500 = _331.cascade_vp[_3304] * float4(_2471, 0.0);
                float4 _3366 = _3500;
                float4 _3507 = _331.cascade_vp[_3304] * float4(_2474, 0.0);
                float4 _3367 = _3507;
                float3 _3368 = (_3500.xyz - (_3471 * _3366.w)) * float3(0.5, -0.5, 1.0);
                float3 _3369 = (_3507.xyz - (_3471 * _3367.w)) * float3(0.5, -0.5, 1.0);
                float _3534 = (_3368.x * _3369.y) - (_3368.y * _3369.x);
                float2 _3566 = select(fast::clamp(float2((_3368.z * _3369.y) - (_3368.y * _3369.z), (_3368.x * _3369.z) - (_3368.z * _3369.x)) / float2(_3534), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3534) < 9.9999999600419720025001879548654e-13));
                float _3583 = (_3364.z - ((_3304 < 0) ? _316.shadow_texel_bias.w : _316.shadow_texel_bias.y)) - dot(abs(_3566), float2(_3401) * 0.550000011920928955078125);
                float _6302;
                if ((_331.up_pcss.w > 0.0) && (_3304 <= 0))
                {
                    float _6297;
                    float _6298;
                    _6298 = 0.0;
                    _6297 = 0.0;
                    float _6553;
                    float _6554;
                    for (int _6296 = 0; _6296 < 16; _6298 = _6554, _6297 = _6553, _6296++)
                    {
                        float _3712 = (float(_6296) * 2.3999631404876708984375) + _3247;
                        float2 _3601 = (float2(cos(_3712), sin(_3712)) * sqrt((float(_6296) + 0.5) * 0.0625)) * (6.0 * _3401);
                        float2 _3604 = _3476 + _3601;
                        float _6308;
                        do
                        {
                            if (_3304 < 0)
                            {
                                _6308 = spot_depth.sample(spot_samp, _3604, level(0.0)).x;
                                break;
                            }
                            float3 _3747 = float3(_3604, float(_3304));
                            _6308 = sun_depth.sample(sun_samp, _3747.xy, uint(rint(_3747.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_6308 < (_3583 + dot(_3566, _3601)))
                        {
                            _6554 = _6298 + ((_3304 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6308 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _316.lamp_pos_radius[min(5u, _316.shadow_lamp)].w)))))) : _6308);
                            _6553 = _6297 + 1.0;
                        }
                        else
                        {
                            _6554 = _6298;
                            _6553 = _6297;
                        }
                    }
                    float _6303;
                    if (_6297 > 0.0)
                    {
                        float _3646 = _6298 / _6297;
                        _6303 = fast::clamp(0.800000011920928955078125 + (((_3304 < 0) ? ((_3363.w - _3646) / fast::max(_3646, 0.1500000059604644775390625)) : ((_3364.z - _3646) / length(_3255[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _6303 = 1.7000000476837158203125;
                    }
                    _6302 = _6303;
                }
                else
                {
                    _6302 = 1.7000000476837158203125;
                }
                float _6300;
                _6300 = 0.0;
                float _3696;
                for (int _6299 = 0; _6299 < 16; _6300 = _3696, _6299++)
                {
                    float _3759 = (float(_6299) * 2.3999631404876708984375) + _3247;
                    float2 _3683 = (float2(cos(_3759), sin(_3759)) * sqrt((float(_6299) + 0.5) * 0.0625)) * (_3401 * _6302);
                    float2 _3691 = _3476 + _3683;
                    float _6305;
                    do
                    {
                        if (_3304 < 0)
                        {
                            _6305 = spot_depth.sample(spot_samp, _3691, level(0.0)).x;
                            break;
                        }
                        float3 _3794 = float3(_3691, float(_3304));
                        _6305 = sun_depth.sample(sun_samp, _3794.xy, uint(rint(_3794.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3696 = _6300 + step(_3583 + dot(_3566, _3683), _6305);
                }
                _6313 = _6300 * 0.0625;
                break;
            } while(false);
            float _3327 = smoothstep(_331.splits[_3304] * 0.89999997615814208984375, _331.splits[_3304], _3283);
            float _6344;
            if (_3327 > 0.0)
            {
                float _6343;
                if (_3304 < 3)
                {
                    int _3335 = _3304 + 1;
                    int _3337 = _3304 + 1;
                    float4x4 _3265 = transpose(_331.cascade_vp[_3337]);
                    float _6332;
                    do
                    {
                        float _3844 = (_3335 < 0) ? _316.shadow_texel_bias.z : _316.shadow_texel_bias.x;
                        float _6314;
                        if (_3335 < 0)
                        {
                            float _3856 = fast::max(_316.lamp_dir_outer[_316.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _6314 = (((fast::max(0.0, (_331.cascade_vp[_3337] * float4(in.v_world_pos, 1.0)).w) * _3844) * 2.0) * sqrt(fast::clamp(1.0 - (_3856 * _3856), 0.0, 1.0))) / _3856;
                        }
                        else
                        {
                            _6314 = _331.world_texel[max(0, _3335)];
                        }
                        float4 _3903 = _331.cascade_vp[_3337] * float4(in.v_world_pos + (_6294 * ((_6314 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6294, _316.sun_dir_and_intensity.xyz) * dot(_6294, _316.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3806 = _3903;
                        if (_3806.w <= 0.0)
                        {
                            _6332 = 1.0;
                            break;
                        }
                        float3 _3914 = _3903.xyz / float3(_3806.w);
                        float3 _3807 = _3914;
                        float2 _3919 = (_3914.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3919 < float2(0.0)) || any(_3919 > float2(1.0))) || (_3807.z < 0.0)) || (_3807.z > 1.0))
                        {
                            _6332 = 1.0;
                            break;
                        }
                        float4 _3943 = _331.cascade_vp[_3337] * float4(_2471, 0.0);
                        float4 _3809 = _3943;
                        float4 _3950 = _331.cascade_vp[_3337] * float4(_2474, 0.0);
                        float4 _3810 = _3950;
                        float3 _3811 = (_3943.xyz - (_3914 * _3809.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3812 = (_3950.xyz - (_3914 * _3810.w)) * float3(0.5, -0.5, 1.0);
                        float _3977 = (_3811.x * _3812.y) - (_3811.y * _3812.x);
                        float2 _4009 = select(fast::clamp(float2((_3811.z * _3812.y) - (_3811.y * _3812.z), (_3811.x * _3812.z) - (_3811.z * _3812.x)) / float2(_3977), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3977) < 9.9999999600419720025001879548654e-13));
                        float _4026 = (_3807.z - ((_3335 < 0) ? _316.shadow_texel_bias.w : _316.shadow_texel_bias.y)) - dot(abs(_4009), float2(_3844) * 0.550000011920928955078125);
                        float _6321;
                        if ((_331.up_pcss.w > 0.0) && (_3335 <= 0))
                        {
                            float _6316;
                            float _6317;
                            _6317 = 0.0;
                            _6316 = 0.0;
                            float _6558;
                            float _6559;
                            for (int _6315 = 0; _6315 < 16; _6317 = _6559, _6316 = _6558, _6315++)
                            {
                                float _4155 = (float(_6315) * 2.3999631404876708984375) + _3247;
                                float2 _4044 = (float2(cos(_4155), sin(_4155)) * sqrt((float(_6315) + 0.5) * 0.0625)) * (6.0 * _3844);
                                float2 _4047 = _3919 + _4044;
                                float _6327;
                                do
                                {
                                    if (_3335 < 0)
                                    {
                                        _6327 = spot_depth.sample(spot_samp, _4047, level(0.0)).x;
                                        break;
                                    }
                                    float3 _4190 = float3(_4047, float(_3335));
                                    _6327 = sun_depth.sample(sun_samp, _4190.xy, uint(rint(_4190.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6327 < (_4026 + dot(_4009, _4044)))
                                {
                                    _6559 = _6317 + ((_3335 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6327 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _316.lamp_pos_radius[min(5u, _316.shadow_lamp)].w)))))) : _6327);
                                    _6558 = _6316 + 1.0;
                                }
                                else
                                {
                                    _6559 = _6317;
                                    _6558 = _6316;
                                }
                            }
                            float _6322;
                            if (_6316 > 0.0)
                            {
                                float _4089 = _6317 / _6316;
                                _6322 = fast::clamp(0.800000011920928955078125 + (((_3335 < 0) ? ((_3806.w - _4089) / fast::max(_4089, 0.1500000059604644775390625)) : ((_3807.z - _4089) / length(_3265[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6322 = 1.7000000476837158203125;
                            }
                            _6321 = _6322;
                        }
                        else
                        {
                            _6321 = 1.7000000476837158203125;
                        }
                        float _6319;
                        _6319 = 0.0;
                        float _4139;
                        for (int _6318 = 0; _6318 < 16; _6319 = _4139, _6318++)
                        {
                            float _4202 = (float(_6318) * 2.3999631404876708984375) + _3247;
                            float2 _4126 = (float2(cos(_4202), sin(_4202)) * sqrt((float(_6318) + 0.5) * 0.0625)) * (_3844 * _6321);
                            float2 _4134 = _3919 + _4126;
                            float _6324;
                            do
                            {
                                if (_3335 < 0)
                                {
                                    _6324 = spot_depth.sample(spot_samp, _4134, level(0.0)).x;
                                    break;
                                }
                                float3 _4237 = float3(_4134, float(_3335));
                                _6324 = sun_depth.sample(sun_samp, _4237.xy, uint(rint(_4237.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _4139 = _6319 + step(_4026 + dot(_4009, _4126), _6324);
                        }
                        _6332 = _6319 * 0.0625;
                        break;
                    } while(false);
                    _6343 = _6332;
                }
                else
                {
                    _6343 = 1.0;
                }
                _6344 = mix(_6313, _6343, _3327);
            }
            else
            {
                _6344 = _6313;
            }
            _6345 = _6344;
            break;
        } while(false);
        _6370 = _6345;
    }
    else
    {
        _6370 = 1.0;
    }
    float3 _4475;
    float _4267 = fast::clamp(dot(_6293, _316.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _4271 = fast::max(dot(_6293, _2581), 9.9999997473787516355514526367188e-05);
    float3 _4284 = (_2581 + _316.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2581 + _316.sun_dir_and_intensity.xyz, _2581 + _316.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _4288 = fast::clamp(dot(_6293, _4284), 0.0, 1.0);
    float _4291 = _2617 * _2617;
    float _4294 = _4291 * _4291;
    float _4304 = (1.0 - (_4288 * _4288)) + ((_4288 * _4288) * _4294);
    do
    {
        float3 _4397 = fast::clamp(_2670, float3(0.0), float3(1.0));
        float _4401 = 1.0 / (1.0 + (0.2877933979034423828125 * _2617));
        float _4406 = _4401 * (1.0 + (0.072488211095333099365234375 * _2617));
        float _4482 = 1.0 - _4271;
        float _4439 = dot(_2581, _316.sun_dir_and_intensity.xyz) - (_4271 * _4267);
        float _4503 = 1.0 - _4267;
        _4475 = (((_4397 * _4401) * (1.0 + (_2617 * ((_4439 > 0.0) ? (_4439 / fast::max(fast::max(_4271, _4267), 9.9999999747524270787835121154785e-07)) : _4439)))) + ((((((_4397 * _4397) * _4406) / fast::max(float3(1.0) - (_4397 * (1.0 - _4406)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_4401 * (1.0 + ((_2617 * _4482) * (0.057108528912067413330078125 + (_4482 * (0.4918818771839141845703125 + (_4482 * ((-0.332181453704833984375) + (_4482 * 0.071442998945713043212890625))))))))))) * (1.0 - (_4401 * (1.0 + ((_2617 * _4503) * (0.057108528912067413330078125 + (_4503 * (0.4918818771839141845703125 + (_4503 * ((-0.332181453704833984375) + (_4503 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _4406, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _2757 = ((((((float3(1.0) - _2720) * _4475) + (((_2659 + ((float3(1.0) - _2659) * powr(1.0 - fast::clamp(dot(_2581, _4284), 0.0, 1.0), 5.0))) * ((_4294 / ((3.1415927410125732421875 * _4304) * _4304)) * (0.5 / fast::max((_4267 * sqrt(((_4271 * _4271) * (1.0 - _4294)) + _4294)) + (_4271 * sqrt(((_4267 * _4267) * (1.0 - _4294)) + _4294)), 9.9999999747524270787835121154785e-07)))) * _2693)) * _4267) * _316.sun_color.xyz) * _316.sun_dir_and_intensity.w) * _6370;
    float3 _6445;
    if (_2620 > 0.0)
    {
        float _4545 = fast::clamp(dot(_6294, _316.sun_dir_and_intensity.xyz), 0.0, 1.0);
        float _4549 = fast::max(dot(_6294, _2581), 9.9999997473787516355514526367188e-05);
        float3 _4562 = (_2581 + _316.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2581 + _316.sun_dir_and_intensity.xyz, _2581 + _316.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
        float _4566 = fast::clamp(dot(_6294, _4562), 0.0, 1.0);
        float _4569 = _2623 * _2623;
        float _4572 = _4569 * _4569;
        float _4582 = (1.0 - (_4566 * _4566)) + ((_4566 * _4566) * _4572);
        _6445 = (((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_2581, _4562), 0.0, 1.0), 5.0))) * ((_4572 / ((3.1415927410125732421875 * _4582) * _4582)) * (0.5 / fast::max((_4545 * sqrt(((_4549 * _4549) * (1.0 - _4572)) + _4572)) + (_4549 * sqrt(((_4545 * _4545) * (1.0 - _4572)) + _4572)), 9.9999999747524270787835121154785e-07)))) * _4545) * _316.sun_color.xyz) * _316.sun_dir_and_intensity.w) * _6370;
    }
    else
    {
        _6445 = float3(0.0);
    }
    float3 _6414;
    float3 _6444;
    if ((_316.flags & 8u) != 0u)
    {
        float3 _6417;
        float3 _6446;
        _6446 = _6445;
        _6417 = _2757;
        float3 _2821;
        float3 _6570;
        for (uint _6396 = 0u; _6396 < min(6u, _316.lamp_count); _6446 = _6570, _6417 = _2821, _6396++)
        {
            float3 _4821 = _316.lamp_pos_radius[_6396].xyz - in.v_world_pos;
            float _4825 = fast::max(dot(_4821, _4821), 9.9999999747524270787835121154785e-07);
            float3 _4829 = _4821 * rsqrt(_4825);
            float _4838 = _4825 / fast::max(_316.lamp_pos_radius[_6396].w * _316.lamp_pos_radius[_6396].w, 9.9999999747524270787835121154785e-07);
            float _4843 = fast::clamp(1.0 - (_4838 * _4838), 0.0, 1.0);
            float _4849 = (_4843 * _4843) / fast::max(_4825, 0.00999999977648258209228515625);
            float _6487;
            if (_316.lamp_inner_spot[_6396].y > 0.5)
            {
                float _4875 = _4849 * smoothstep(_316.lamp_dir_outer[_6396].w, fast::max(_316.lamp_dir_outer[_6396].w + 9.9999997473787516355514526367188e-06, _316.lamp_inner_spot[_6396].x), dot(-_4829, _316.lamp_dir_outer[_6396].xyz));
                float _6488;
                if (_6396 == _316.shadow_lamp)
                {
                    float _6477;
                    do
                    {
                        float _4952 = fast::max(_316.lamp_dir_outer[_316.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _4999 = _316.spot_light_vp * float4(in.v_world_pos + (_6294 * ((((((fast::max(0.0, (_316.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _316.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_4952 * _4952), 0.0, 1.0))) / _4952) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6294, _4829) * dot(_6294, _4829)), 0.0, 1.0)))), 1.0);
                        float4 _4902 = _4999;
                        if (_4902.w <= 0.0)
                        {
                            _6477 = 1.0;
                            break;
                        }
                        float3 _5010 = _4999.xyz / float3(_4902.w);
                        float3 _4903 = _5010;
                        float2 _5015 = (_5010.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5015 < float2(0.0)) || any(_5015 > float2(1.0))) || (_4903.z < 0.0)) || (_4903.z > 1.0))
                        {
                            _6477 = 1.0;
                            break;
                        }
                        float4 _5039 = _316.spot_light_vp * float4(_2471, 0.0);
                        float4 _4905 = _5039;
                        float4 _5046 = _316.spot_light_vp * float4(_2474, 0.0);
                        float4 _4906 = _5046;
                        float3 _4907 = (_5039.xyz - (_5010 * _4905.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4908 = (_5046.xyz - (_5010 * _4906.w)) * float3(0.5, -0.5, 1.0);
                        float _5073 = (_4907.x * _4908.y) - (_4907.y * _4908.x);
                        float2 _5105 = select(fast::clamp(float2((_4907.z * _4908.y) - (_4907.y * _4908.z), (_4907.x * _4908.z) - (_4907.z * _4908.x)) / float2(_5073), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5073) < 9.9999999600419720025001879548654e-13));
                        float _5122 = (_4903.z - _316.shadow_texel_bias.w) - dot(abs(_5105), float2(_316.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _6466;
                        if (_331.up_pcss.w > 0.0)
                        {
                            float _6461;
                            float _6462;
                            _6462 = 0.0;
                            _6461 = 0.0;
                            float _6571;
                            float _6572;
                            for (int _6460 = 0; _6460 < 16; _6462 = _6572, _6461 = _6571, _6460++)
                            {
                                float _5276;
                                float _5251 = (float(_6460) * 2.3999631404876708984375) + _3247;
                                float2 _5140 = (float2(cos(_5251), sin(_5251)) * sqrt((float(_6460) + 0.5) * 0.0625)) * (6.0 * _316.shadow_texel_bias.z);
                                do
                                {
                                    _5276 = spot_depth.sample(spot_samp, (_5015 + _5140), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5276 < (_5122 + dot(_5105, _5140)))
                                {
                                    _6572 = _6462 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5276 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _316.lamp_pos_radius[min(5u, _316.shadow_lamp)].w))))));
                                    _6571 = _6461 + 1.0;
                                }
                                else
                                {
                                    _6572 = _6462;
                                    _6571 = _6461;
                                }
                            }
                            float _6467;
                            if (_6461 > 0.0)
                            {
                                float _5185 = _6462 / _6461;
                                _6467 = fast::clamp(0.800000011920928955078125 + (((_4902.w - _5185) / fast::max(_5185, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6467 = 1.7000000476837158203125;
                            }
                            _6466 = _6467;
                        }
                        else
                        {
                            _6466 = 1.7000000476837158203125;
                        }
                        float _6464;
                        _6464 = 0.0;
                        float _5235;
                        for (int _6463 = 0; _6463 < 16; _6464 = _5235, _6463++)
                        {
                            float _5323;
                            float _5298 = (float(_6463) * 2.3999631404876708984375) + _3247;
                            float2 _5222 = (float2(cos(_5298), sin(_5298)) * sqrt((float(_6463) + 0.5) * 0.0625)) * (_316.shadow_texel_bias.z * _6466);
                            do
                            {
                                _5323 = spot_depth.sample(spot_samp, (_5015 + _5222), level(0.0)).x;
                                break;
                            } while(false);
                            _5235 = _6464 + step(_5122 + dot(_5105, _5222), _5323);
                        }
                        _6477 = _6464 * 0.0625;
                        break;
                    } while(false);
                    _6488 = _4875 * _6477;
                }
                else
                {
                    _6488 = _4875;
                }
                _6487 = _6488;
            }
            else
            {
                _6487 = _4849;
            }
            float3 _5571;
            float _5363 = fast::clamp(dot(_6293, _4829), 0.0, 1.0);
            float _5367 = fast::max(dot(_6293, _2581), 9.9999997473787516355514526367188e-05);
            float3 _5380 = (_2581 + _4829) * rsqrt(fast::max(dot(_2581 + _4829, _2581 + _4829), 9.9999999392252902907785028219223e-09));
            float _5384 = fast::clamp(dot(_6293, _5380), 0.0, 1.0);
            float _5387 = _2617 * _2617;
            float _5390 = _5387 * _5387;
            float _5400 = (1.0 - (_5384 * _5384)) + ((_5384 * _5384) * _5390);
            do
            {
                float3 _5493 = fast::clamp(_2670, float3(0.0), float3(1.0));
                float _5497 = 1.0 / (1.0 + (0.2877933979034423828125 * _2617));
                float _5502 = _5497 * (1.0 + (0.072488211095333099365234375 * _2617));
                float _5578 = 1.0 - _5367;
                float _5535 = dot(_2581, _4829) - (_5367 * _5363);
                float _5599 = 1.0 - _5363;
                _5571 = (((_5493 * _5497) * (1.0 + (_2617 * ((_5535 > 0.0) ? (_5535 / fast::max(fast::max(_5367, _5363), 9.9999999747524270787835121154785e-07)) : _5535)))) + ((((((_5493 * _5493) * _5502) / fast::max(float3(1.0) - (_5493 * (1.0 - _5502)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_5497 * (1.0 + ((_2617 * _5578) * (0.057108528912067413330078125 + (_5578 * (0.4918818771839141845703125 + (_5578 * ((-0.332181453704833984375) + (_5578 * 0.071442998945713043212890625))))))))))) * (1.0 - (_5497 * (1.0 + ((_2617 * _5599) * (0.057108528912067413330078125 + (_5599 * (0.4918818771839141845703125 + (_5599 * ((-0.332181453704833984375) + (_5599 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _5502, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _2821 = _6417 + (((((((float3(1.0) - _2720) * _5571) + (((_2659 + ((float3(1.0) - _2659) * powr(1.0 - fast::clamp(dot(_2581, _5380), 0.0, 1.0), 5.0))) * ((_5390 / ((3.1415927410125732421875 * _5400) * _5400)) * (0.5 / fast::max((_5363 * sqrt(((_5367 * _5367) * (1.0 - _5390)) + _5390)) + (_5367 * sqrt(((_5363 * _5363) * (1.0 - _5390)) + _5390)), 9.9999999747524270787835121154785e-07)))) * _2693)) * _5363) * _316.lamp_color_intensity[_6396].xyz) * _316.lamp_color_intensity[_6396].w) * _6487);
            if (_2620 > 0.0)
            {
                float _5641 = fast::clamp(dot(_6294, _4829), 0.0, 1.0);
                float _5645 = fast::max(dot(_6294, _2581), 9.9999997473787516355514526367188e-05);
                float3 _5658 = (_2581 + _4829) * rsqrt(fast::max(dot(_2581 + _4829, _2581 + _4829), 9.9999999392252902907785028219223e-09));
                float _5662 = fast::clamp(dot(_6294, _5658), 0.0, 1.0);
                float _5665 = _2623 * _2623;
                float _5668 = _5665 * _5665;
                float _5678 = (1.0 - (_5662 * _5662)) + ((_5662 * _5662) * _5668);
                _6570 = _6446 + ((((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_2581, _5658), 0.0, 1.0), 5.0))) * ((_5668 / ((3.1415927410125732421875 * _5678) * _5678)) * (0.5 / fast::max((_5641 * sqrt(((_5645 * _5645) * (1.0 - _5668)) + _5668)) + (_5645 * sqrt(((_5641 * _5641) * (1.0 - _5668)) + _5668)), 9.9999999747524270787835121154785e-07)))) * _5641) * _316.lamp_color_intensity[_6396].xyz) * _316.lamp_color_intensity[_6396].w) * _6487);
            }
            else
            {
                _6570 = _6446;
            }
        }
        _6444 = _6446;
        _6414 = _6417;
    }
    else
    {
        _6444 = _6445;
        _6414 = _2757;
    }
    float _6402;
    float3 _6406;
    if (((!_2588) && (_1272.alpha_mode != 2u)) && (_2648 <= 0.0))
    {
        float _2865 = mix(1.0, _2309.x, fast::clamp(_1272.occlusion_strength, 0.0, 1.0));
        float _6403;
        float3 _6407;
        if ((_316.flags & 4u) != 0u)
        {
            float4 _2880 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _316.inv_screen), level(0.0));
            float4 _2391 = _2880;
            float _2888 = _2865 * mix(1.0, _2391.w, fast::clamp(_316.ao_strength, 0.0, 1.0));
            float3 _2392 = (_2880.xyz * 2.0) - float3(1.0);
            _6407 = fast::normalize(mix(_6293, ((_331.right_base.xyz * _2392.x) + (_331.up_pcss.xyz * _2392.y)) - (_331.forward_falloff.xyz * _2392.z), float3(_331.features.y * fast::min(0.85000002384185791015625, 1.0 - _2888))));
            _6403 = _2888;
        }
        else
        {
            _6407 = _6293;
            _6403 = _2865;
        }
        _6406 = _6407;
        _6402 = _6403;
    }
    else
    {
        _6406 = _6293;
        _6402 = 1.0;
    }
    float3 _2946 = select(float3(_6402), float3(_6402) / fast::max(float3(1.0) - (fast::clamp(_2670, float3(0.0), float3(1.0)) * (1.0 - _6402)), float3(9.9999997473787516355514526367188e-06)), bool3(_331.features.x > 0.0));
    float _2959 = fast::clamp((powr(fast::max(_2585 + _6402, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _2617) - 1.0)) - 1.0) + _6402, 0.0, 1.0);
    float3 _2963 = reflect(-_2581, _6293);
    float3 _5905 = _2659 + ((float3(1.0) - _2659) * powr(1.0 - fast::clamp(_2585, 0.0, 1.0), 5.0));
    float3 _2397 = _5905;
    float3 _6419;
    float3 _6420;
    float3 _6421;
    if ((_316.flags & 16u) != 0u)
    {
        float3 _6052;
        float3 _2984 = env_tex.sample(env_samp, _2963, level(_2617 * _316.max_lod)).xyz * _316.ibl_strength;
        float3 _2402 = _6406;
        float3 _5994 = ((((_316.sh[0].xyz * 0.2820949852466583251953125) + ((((_316.sh[1].xyz * _2402.y) + (_316.sh[2].xyz * _2402.z)) + (_316.sh[3].xyz * _2402.x)) * 0.48860299587249755859375)) + (((((_316.sh[4].xyz * _2402.x) * _2402.y) + ((_316.sh[5].xyz * _2402.y) * _2402.z)) + ((_316.sh[7].xyz * _2402.x) * _2402.z)) * 1.09254801273345947265625)) + ((_316.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2402.z) * _2402.z) - 1.0))) + ((_316.sh[8].xyz * 0.546274006366729736328125) * ((_2402.x * _2402.x) - (_2402.y * _2402.y)));
        float3 _2991 = (fast::max(float3(0.0), _5994) * _316.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _6016 = fast::clamp(_2670, float3(0.0), float3(1.0));
            float _6020 = 1.0 / (1.0 + (0.2877933979034423828125 * _2617));
            float _6025 = _6020 * (1.0 + (0.072488211095333099365234375 * _2617));
            float _6101 = 1.0 - _2585;
            float _6117 = _6020 * (1.0 + ((_2617 * _6101) * (0.057108528912067413330078125 + (_6101 * (0.4918818771839141845703125 + (_6101 * ((-0.332181453704833984375) + (_6101 * 0.071442998945713043212890625))))))));
            _6052 = (_6016 * _6117) + ((((_6016 * _6016) * _6025) / fast::max(float3(1.0) - (_6016 * (1.0 - _6025)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _6117));
            break;
        } while(false);
        _6421 = _2984;
        _6420 = _2991;
        _6419 = (((_2991 * _6052) * (float3(1.0) - _2720)) * _2946) + (((_2984 * _2701) + (_2991 * fast::max(float3(0.0), _2720 - _2701))) * _2959);
    }
    else
    {
        float3 _2410 = _2963;
        float3 _6152 = mix(_316.hemi_ground.xyz, _316.hemi_sky.xyz, float3((_2410.y * 0.5) + 0.5));
        float3 _2411 = _6406;
        float3 _6166 = mix(_316.hemi_ground.xyz, _316.hemi_sky.xyz, float3((_2411.y * 0.5) + 0.5));
        _6421 = _6152;
        _6420 = _6166;
        _6419 = ((_6166 * _2670) * _2946) + (((_6152 * (0.25 * _2596)) * _5905) * _2959);
    }
    float3 _6422;
    float _6423;
    if (_2588)
    {
        float _3051 = fast::clamp(_2302.w, 0.0, 1.0);
        float _3059 = _2397.x + ((1.0 - _2397.x) * _3051);
        _6423 = _3059;
        _6422 = ((_6414 + (_6421 * _5905)) + (((_6420 * _2468.xyz) * _3051) * (float3(1.0) - _5905))) / float3(_3059);
    }
    else
    {
        _6423 = (_1272.alpha_mode == 2u) ? fast::clamp(_2302.w, 0.0, 1.0) : 1.0;
        _6422 = _6414 + _6419;
    }
    float3 _6448;
    float _6449;
    float _6451;
    if (_2652 > 0.0)
    {
        float3 _3091 = ((float3(1.0) - _2720) * _2652) * _2468.xyz;
        float3 _2417 = _3091;
        float _3099 = fast::min(_2417.x, fast::min(_2417.y, _2417.z));
        float _3103 = fast::max(1.0 - _3099, 0.001000000047497451305389404296875);
        _6451 = _6423;
        _6449 = _3103;
        _6448 = ((_6422 + ((_3091 - float3(_3099)) * _6420)) + _2517) / float3(_3103);
    }
    else
    {
        _6451 = 1.0;
        _6449 = _6423;
        _6448 = _6422 + _2517;
    }
    float _6453;
    float3 _6455;
    if (_2620 > 0.0)
    {
        float _3128 = fast::clamp(dot(_6294, _2581), 0.0, 1.0);
        float2 _2420 = float2(dfg_tex.sample(dfg_samp, float2(_2623, _3128), level(0.0)).xy);
        float _3144 = (0.039999999105930328369140625 * _2420.x) + _2420.y;
        float3 _3148 = reflect(-_2581, _6294);
        float3 _2424 = _3148;
        float3 _3191 = (_6444 + ((select(mix(_316.hemi_ground.xyz, _316.hemi_sky.xyz, float3((_2424.y * 0.5) + 0.5)), env_tex.sample(env_samp, _3148, level(_2623 * _316.max_lod)).xyz * _316.ibl_strength, bool3((_316.flags & 16u) != 0u)) * _3144) * fast::clamp((powr(fast::max(_3128 + _6402, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _2623) - 1.0)) - 1.0) + _6402, 0.0, 1.0))) * _2620;
        float _3195 = 1.0 - (_2620 * _3144);
        float _6454;
        float3 _6456;
        if (_2588 || (_2652 > 0.0))
        {
            float _3205 = 1.0 - ((1.0 - _6449) * _3195);
            _6456 = (((_6448 * _6449) * _3195) + _3191) / float3(_3205);
            _6454 = _3205;
        }
        else
        {
            _6456 = (_6448 * _3195) + _3191;
            _6454 = _6449;
        }
        _6455 = _6456;
        _6453 = _6454;
    }
    else
    {
        _6455 = _6448;
        _6453 = _6449;
    }
    float3 _2429 = _2579;
    float3 _6457;
    if (((_316.flags & 1u) != 0u) && (_316.fog_color_density.w > 0.0))
    {
        float _6199 = fast::max(_331.forward_falloff.w, 0.0);
        float _6205 = fast::clamp((-_2429.y) * _6199, -40.0, 40.0);
        _6457 = mix((_316.fog_color_density.xyz + (((_316.sun_color.xyz * _316.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2581, _316.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _6455, float3(exp(((-(_316.fog_color_density.w * exp(fast::clamp((_331.right_base.w - _316.camera_pos.y) * _6199, -40.0, 40.0)))) * length(_2579)) * ((abs(_6205) < 0.001000000047497451305389404296875) ? (1.0 - (_6205 * 0.5)) : ((1.0 - exp(-_6205)) / _6205)))));
    }
    else
    {
        _6457 = _6455;
    }
    out._entryPointOutput = float4(_6457, _6453 * _6451);
    return out;
}
