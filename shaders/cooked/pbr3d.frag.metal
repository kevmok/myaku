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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _1291 [[buffer(0)]], constant PbrSceneUniform& _321 [[buffer(1)]], constant CascadeUniform& _336 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> dfg_tex [[texture(8)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler dfg_samp [[sampler(8)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _2475 = in.v_uv * _1291.uv_transform.zw;
    float2 _2333 = _2475;
    float2 _2493 = (_1291.uv_transform.xy + (_2475 * _1291.uv_rot.x)) + (float2(_2333.y, -_2333.x) * _1291.uv_rot.y);
    float4 _2498 = albedo_tex.sample(albedo_samp, _2493);
    float4 _2504 = (_2498 * _1291.base_color_factor) * in.v_tint;
    float4 _2335 = _2504;
    float3 _2507 = dfdx(in.v_world_pos);
    float3 _2510 = dfdy(in.v_world_pos);
    float3 _2513 = fast::normalize(in.v_world_normal);
    float3 _2515 = dfdx(_2513);
    float3 _2517 = dfdy(_2513);
    float3 _2342 = orm_tex.sample(orm_samp, _2493).xyz;
    float3 _2343 = (normal_tex.sample(normal_samp, _2493).xyz * 2.0) - float3(1.0);
    float4 _2545 = emissive_tex.sample(emissive_samp, _2493);
    float3 _2553 = (_2545.xyz * _1291.emissive_factor_strength.xyz) * _1291.emissive_factor_strength.w;
    if ((_1291.alpha_mode == 1u) && (_2335.w < _1291.alpha_cutoff))
    {
        discard_fragment();
    }
    float3 _2577 = fast::normalize(in.v_world_tangent.xyz - (_2513 * dot(_2513, in.v_world_tangent.xyz)));
    float3 _2601 = fast::normalize((((_2577 * _2343.x) + ((cross(_2513, _2577) * in.v_world_tangent.w) * _2343.y)) * _1291.normal_scale) + (_2513 * _2343.z));
    float3 _6353;
    float3 _6355;
    if (!gl_FrontFacing)
    {
        _6355 = -_2513;
        _6353 = -_2601;
    }
    else
    {
        _6355 = _2513;
        _6353 = _2601;
    }
    float3 _2615 = _321.camera_pos.xyz - in.v_world_pos;
    float3 _2617 = fast::normalize(_2615);
    float _2621 = fast::clamp(dot(_6353, _2617), 0.0, 1.0);
    bool _2624 = _1291.shading_mode == 2u;
    float _2632 = _2624 ? 0.0 : fast::clamp(_2342.z * _1291.metallic_factor, 0.0, 1.0);
    float _2640 = fast::clamp(_2342.y * _1291.roughness_factor, 0.04500000178813934326171875, _2624 ? 0.180000007152557373046875 : 1.0);
    float _2643 = _2640 * _2640;
    float _2653 = sqrt(sqrt(fast::clamp((_2643 * _2643) + fast::min((dot(_2515, _2515) + dot(_2517, _2517)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float _2656 = fast::clamp(_1291.ext_pbr.x, 0.0, 1.0);
    float _2659 = fast::clamp(_1291.ext_pbr.y, 0.04500000178813934326171875, 1.0);
    float _2666 = (_1291.ext_pbr.z - 1.0) / (_1291.ext_pbr.z + 1.0);
    float _2684 = _2624 ? 0.0 : fast::clamp(_1291.ext_pbr.w, 0.0, 1.0);
    float _2688 = _2684 * (1.0 - _2632);
    float3 _2695 = mix(float3((_1291.ext_pbr.z <= 0.0) ? 1.0 : ((abs(_1291.ext_pbr.z - 1.5) < 9.9999997473787516355514526367188e-06) ? 0.039999999105930328369140625 : (_2666 * _2666))), _2504.xyz, float3(_2632));
    float3 _2706 = select((_2504.xyz * (1.0 - _2632)) * (1.0 - _2684), float3(0.0), bool3(_2624));
    float2 _2364 = float2(dfg_tex.sample(dfg_samp, float2(_2653, _2621), level(0.0)).xy);
    float _2722 = fast::clamp(_2364.x + _2364.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _2729 = float3(1.0) + (_2695 * ((1.0 / _2722) - 1.0));
    float3 _2737 = (_2695 * _2364.x) + float3(_2364.y);
    float3 _2756 = fast::clamp(_2737 / fast::max(float3(1.0) - ((_2695 + ((float3(1.0) - _2695) * float3(0.0476190485060214996337890625))) * (1.0 - _2722)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _6433;
    float3 _6499;
    if (((!_2624) && (_1291.alpha_mode != 2u)) && (_2688 <= 0.0))
    {
        float _2773 = mix(1.0, _2342.x, fast::clamp(_1291.occlusion_strength, 0.0, 1.0));
        float _6434;
        float3 _6500;
        if ((_321.flags & 4u) != 0u)
        {
            float4 _2788 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _321.inv_screen), level(0.0));
            float4 _2372 = _2788;
            float _2796 = _2773 * mix(1.0, _2372.w, fast::clamp(_321.ao_strength, 0.0, 1.0));
            float3 _2373 = (_2788.xyz * 2.0) - float3(1.0);
            _6500 = fast::normalize(mix(_6353, ((_336.right_base.xyz * _2373.x) + (_336.up_pcss.xyz * _2373.y)) - (_336.forward_falloff.xyz * _2373.z), float3(_336.features.y * fast::min(0.85000002384185791015625, 1.0 - _2796))));
            _6434 = _2796;
        }
        else
        {
            _6500 = _6353;
            _6434 = _2773;
        }
        _6499 = _6500;
        _6433 = _6434;
    }
    else
    {
        _6499 = _6353;
        _6433 = 1.0;
    }
    float _3293 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _6456;
    if ((_321.flags & 2u) != 0u)
    {
        float _6407;
        do
        {
            float _3329 = dot(in.v_world_pos - _321.camera_pos.xyz, _336.forward_falloff.xyz);
            if (_3329 >= _336.splits.w)
            {
                _6407 = 1.0;
                break;
            }
            int _3350 = (_3329 > _336.splits.z) ? 3 : ((_3329 > _336.splits.y) ? 2 : int(_3329 > _336.splits.x));
            float4x4 _3301 = transpose(_336.cascade_vp[_3350]);
            float _6375;
            do
            {
                float _3447 = (_3350 < 0) ? _321.shadow_texel_bias.z : _321.shadow_texel_bias.x;
                float _6357;
                if (_3350 < 0)
                {
                    float _3459 = fast::max(_321.lamp_dir_outer[_321.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _6357 = (((fast::max(0.0, (_336.cascade_vp[_3350] * float4(in.v_world_pos, 1.0)).w) * _3447) * 2.0) * sqrt(fast::clamp(1.0 - (_3459 * _3459), 0.0, 1.0))) / _3459;
                }
                else
                {
                    _6357 = _336.world_texel[max(0, _3350)];
                }
                float4 _3506 = _336.cascade_vp[_3350] * float4(in.v_world_pos + (_6355 * ((_6357 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6355, _321.sun_dir_and_intensity.xyz) * dot(_6355, _321.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _3409 = _3506;
                if (_3409.w <= 0.0)
                {
                    _6375 = 1.0;
                    break;
                }
                float3 _3517 = _3506.xyz / float3(_3409.w);
                float3 _3410 = _3517;
                float2 _3522 = (_3517.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_3522 < float2(0.0)) || any(_3522 > float2(1.0))) || (_3410.z < 0.0)) || (_3410.z > 1.0))
                {
                    _6375 = 1.0;
                    break;
                }
                float4 _3546 = _336.cascade_vp[_3350] * float4(_2507, 0.0);
                float4 _3412 = _3546;
                float4 _3553 = _336.cascade_vp[_3350] * float4(_2510, 0.0);
                float4 _3413 = _3553;
                float3 _3414 = (_3546.xyz - (_3517 * _3412.w)) * float3(0.5, -0.5, 1.0);
                float3 _3415 = (_3553.xyz - (_3517 * _3413.w)) * float3(0.5, -0.5, 1.0);
                float _3580 = (_3414.x * _3415.y) - (_3414.y * _3415.x);
                float2 _3612 = select(fast::clamp(float2((_3414.z * _3415.y) - (_3414.y * _3415.z), (_3414.x * _3415.z) - (_3414.z * _3415.x)) / float2(_3580), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3580) < 9.9999999600419720025001879548654e-13));
                float _3629 = (_3410.z - ((_3350 < 0) ? _321.shadow_texel_bias.w : _321.shadow_texel_bias.y)) - dot(abs(_3612), float2(_3447) * 0.550000011920928955078125);
                float _6364;
                if ((_336.up_pcss.w > 0.0) && (_3350 <= 0))
                {
                    float _6359;
                    float _6360;
                    _6360 = 0.0;
                    _6359 = 0.0;
                    float _6663;
                    float _6664;
                    for (int _6358 = 0; _6358 < 16; _6360 = _6664, _6359 = _6663, _6358++)
                    {
                        float _3758 = (float(_6358) * 2.3999631404876708984375) + _3293;
                        float2 _3647 = (float2(cos(_3758), sin(_3758)) * sqrt((float(_6358) + 0.5) * 0.0625)) * (6.0 * _3447);
                        float2 _3650 = _3522 + _3647;
                        float _6370;
                        do
                        {
                            if (_3350 < 0)
                            {
                                _6370 = spot_depth.sample(spot_samp, _3650, level(0.0)).x;
                                break;
                            }
                            float3 _3793 = float3(_3650, float(_3350));
                            _6370 = sun_depth.sample(sun_samp, _3793.xy, uint(rint(_3793.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_6370 < (_3629 + dot(_3612, _3647)))
                        {
                            _6664 = _6360 + ((_3350 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6370 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _321.lamp_pos_radius[min(5u, _321.shadow_lamp)].w)))))) : _6370);
                            _6663 = _6359 + 1.0;
                        }
                        else
                        {
                            _6664 = _6360;
                            _6663 = _6359;
                        }
                    }
                    float _6365;
                    if (_6359 > 0.0)
                    {
                        float _3692 = _6360 / _6359;
                        _6365 = fast::clamp(0.800000011920928955078125 + (((_3350 < 0) ? ((_3409.w - _3692) / fast::max(_3692, 0.1500000059604644775390625)) : ((_3410.z - _3692) / length(_3301[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _6365 = 1.7000000476837158203125;
                    }
                    _6364 = _6365;
                }
                else
                {
                    _6364 = 1.7000000476837158203125;
                }
                float _6362;
                _6362 = 0.0;
                float _3742;
                for (int _6361 = 0; _6361 < 16; _6362 = _3742, _6361++)
                {
                    float _3805 = (float(_6361) * 2.3999631404876708984375) + _3293;
                    float2 _3729 = (float2(cos(_3805), sin(_3805)) * sqrt((float(_6361) + 0.5) * 0.0625)) * (_3447 * _6364);
                    float2 _3737 = _3522 + _3729;
                    float _6367;
                    do
                    {
                        if (_3350 < 0)
                        {
                            _6367 = spot_depth.sample(spot_samp, _3737, level(0.0)).x;
                            break;
                        }
                        float3 _3840 = float3(_3737, float(_3350));
                        _6367 = sun_depth.sample(sun_samp, _3840.xy, uint(rint(_3840.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3742 = _6362 + step(_3629 + dot(_3612, _3729), _6367);
                }
                _6375 = _6362 * 0.0625;
                break;
            } while(false);
            float _3373 = smoothstep(_336.splits[_3350] * 0.89999997615814208984375, _336.splits[_3350], _3329);
            float _6406;
            if (_3373 > 0.0)
            {
                float _6405;
                if (_3350 < 3)
                {
                    int _3381 = _3350 + 1;
                    int _3383 = _3350 + 1;
                    float4x4 _3311 = transpose(_336.cascade_vp[_3383]);
                    float _6394;
                    do
                    {
                        float _3890 = (_3381 < 0) ? _321.shadow_texel_bias.z : _321.shadow_texel_bias.x;
                        float _6376;
                        if (_3381 < 0)
                        {
                            float _3902 = fast::max(_321.lamp_dir_outer[_321.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _6376 = (((fast::max(0.0, (_336.cascade_vp[_3383] * float4(in.v_world_pos, 1.0)).w) * _3890) * 2.0) * sqrt(fast::clamp(1.0 - (_3902 * _3902), 0.0, 1.0))) / _3902;
                        }
                        else
                        {
                            _6376 = _336.world_texel[max(0, _3381)];
                        }
                        float4 _3949 = _336.cascade_vp[_3383] * float4(in.v_world_pos + (_6355 * ((_6376 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6355, _321.sun_dir_and_intensity.xyz) * dot(_6355, _321.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3852 = _3949;
                        if (_3852.w <= 0.0)
                        {
                            _6394 = 1.0;
                            break;
                        }
                        float3 _3960 = _3949.xyz / float3(_3852.w);
                        float3 _3853 = _3960;
                        float2 _3965 = (_3960.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3965 < float2(0.0)) || any(_3965 > float2(1.0))) || (_3853.z < 0.0)) || (_3853.z > 1.0))
                        {
                            _6394 = 1.0;
                            break;
                        }
                        float4 _3989 = _336.cascade_vp[_3383] * float4(_2507, 0.0);
                        float4 _3855 = _3989;
                        float4 _3996 = _336.cascade_vp[_3383] * float4(_2510, 0.0);
                        float4 _3856 = _3996;
                        float3 _3857 = (_3989.xyz - (_3960 * _3855.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3858 = (_3996.xyz - (_3960 * _3856.w)) * float3(0.5, -0.5, 1.0);
                        float _4023 = (_3857.x * _3858.y) - (_3857.y * _3858.x);
                        float2 _4055 = select(fast::clamp(float2((_3857.z * _3858.y) - (_3857.y * _3858.z), (_3857.x * _3858.z) - (_3857.z * _3858.x)) / float2(_4023), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4023) < 9.9999999600419720025001879548654e-13));
                        float _4072 = (_3853.z - ((_3381 < 0) ? _321.shadow_texel_bias.w : _321.shadow_texel_bias.y)) - dot(abs(_4055), float2(_3890) * 0.550000011920928955078125);
                        float _6383;
                        if ((_336.up_pcss.w > 0.0) && (_3381 <= 0))
                        {
                            float _6378;
                            float _6379;
                            _6379 = 0.0;
                            _6378 = 0.0;
                            float _6668;
                            float _6669;
                            for (int _6377 = 0; _6377 < 16; _6379 = _6669, _6378 = _6668, _6377++)
                            {
                                float _4201 = (float(_6377) * 2.3999631404876708984375) + _3293;
                                float2 _4090 = (float2(cos(_4201), sin(_4201)) * sqrt((float(_6377) + 0.5) * 0.0625)) * (6.0 * _3890);
                                float2 _4093 = _3965 + _4090;
                                float _6389;
                                do
                                {
                                    if (_3381 < 0)
                                    {
                                        _6389 = spot_depth.sample(spot_samp, _4093, level(0.0)).x;
                                        break;
                                    }
                                    float3 _4236 = float3(_4093, float(_3381));
                                    _6389 = sun_depth.sample(sun_samp, _4236.xy, uint(rint(_4236.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6389 < (_4072 + dot(_4055, _4090)))
                                {
                                    _6669 = _6379 + ((_3381 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6389 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _321.lamp_pos_radius[min(5u, _321.shadow_lamp)].w)))))) : _6389);
                                    _6668 = _6378 + 1.0;
                                }
                                else
                                {
                                    _6669 = _6379;
                                    _6668 = _6378;
                                }
                            }
                            float _6384;
                            if (_6378 > 0.0)
                            {
                                float _4135 = _6379 / _6378;
                                _6384 = fast::clamp(0.800000011920928955078125 + (((_3381 < 0) ? ((_3852.w - _4135) / fast::max(_4135, 0.1500000059604644775390625)) : ((_3853.z - _4135) / length(_3311[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6384 = 1.7000000476837158203125;
                            }
                            _6383 = _6384;
                        }
                        else
                        {
                            _6383 = 1.7000000476837158203125;
                        }
                        float _6381;
                        _6381 = 0.0;
                        float _4185;
                        for (int _6380 = 0; _6380 < 16; _6381 = _4185, _6380++)
                        {
                            float _4248 = (float(_6380) * 2.3999631404876708984375) + _3293;
                            float2 _4172 = (float2(cos(_4248), sin(_4248)) * sqrt((float(_6380) + 0.5) * 0.0625)) * (_3890 * _6383);
                            float2 _4180 = _3965 + _4172;
                            float _6386;
                            do
                            {
                                if (_3381 < 0)
                                {
                                    _6386 = spot_depth.sample(spot_samp, _4180, level(0.0)).x;
                                    break;
                                }
                                float3 _4283 = float3(_4180, float(_3381));
                                _6386 = sun_depth.sample(sun_samp, _4283.xy, uint(rint(_4283.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _4185 = _6381 + step(_4072 + dot(_4055, _4172), _6386);
                        }
                        _6394 = _6381 * 0.0625;
                        break;
                    } while(false);
                    _6405 = _6394;
                }
                else
                {
                    _6405 = 1.0;
                }
                _6406 = mix(_6375, _6405, _3373);
            }
            else
            {
                _6406 = _6375;
            }
            _6407 = _6406;
            break;
        } while(false);
        _6456 = _6407;
    }
    else
    {
        _6456 = 1.0;
    }
    float3 _4535;
    float _2861 = _6456 * mix(1.0, fast::clamp((fast::clamp(dot(_6353, _321.sun_dir_and_intensity.xyz), 0.0, 1.0) + ((2.0 * _6433) * _6433)) - 1.0, 0.0, 1.0), 0.75);
    float _4327 = fast::clamp(dot(_6353, _321.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _4331 = fast::max(dot(_6353, _2617), 9.9999997473787516355514526367188e-05);
    float3 _4344 = (_2617 + _321.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2617 + _321.sun_dir_and_intensity.xyz, _2617 + _321.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _4348 = fast::clamp(dot(_6353, _4344), 0.0, 1.0);
    float _4351 = _2653 * _2653;
    float _4354 = _4351 * _4351;
    float _4364 = (1.0 - (_4348 * _4348)) + ((_4348 * _4348) * _4354);
    do
    {
        float3 _4457 = fast::clamp(_2706, float3(0.0), float3(1.0));
        float _4461 = 1.0 / (1.0 + (0.2877933979034423828125 * _2653));
        float _4466 = _4461 * (1.0 + (0.072488211095333099365234375 * _2653));
        float _4542 = 1.0 - _4331;
        float _4499 = dot(_2617, _321.sun_dir_and_intensity.xyz) - (_4331 * _4327);
        float _4563 = 1.0 - _4327;
        _4535 = (((_4457 * _4461) * (1.0 + (_2653 * ((_4499 > 0.0) ? (_4499 / fast::max(fast::max(_4331, _4327), 9.9999999747524270787835121154785e-07)) : _4499)))) + ((((((_4457 * _4457) * _4466) / fast::max(float3(1.0) - (_4457 * (1.0 - _4466)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_4461 * (1.0 + ((_2653 * _4542) * (0.057108528912067413330078125 + (_4542 * (0.4918818771839141845703125 + (_4542 * ((-0.332181453704833984375) + (_4542 * 0.071442998945713043212890625))))))))))) * (1.0 - (_4461 * (1.0 + ((_2653 * _4563) * (0.057108528912067413330078125 + (_4563 * (0.4918818771839141845703125 + (_4563 * ((-0.332181453704833984375) + (_4563 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _4466, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _2881 = ((((((float3(1.0) - _2756) * _4535) + (((_2695 + ((float3(1.0) - _2695) * powr(1.0 - fast::clamp(dot(_2617, _4344), 0.0, 1.0), 5.0))) * ((_4354 / ((3.1415927410125732421875 * _4364) * _4364)) * (0.5 / fast::max((_4327 * sqrt(((_4331 * _4331) * (1.0 - _4354)) + _4354)) + (_4331 * sqrt(((_4327 * _4327) * (1.0 - _4354)) + _4354)), 9.9999999747524270787835121154785e-07)))) * _2729)) * _4327) * _321.sun_color.xyz) * _321.sun_dir_and_intensity.w) * _2861;
    float3 _6556;
    if (_2656 > 0.0)
    {
        float _4605 = fast::clamp(dot(_6355, _321.sun_dir_and_intensity.xyz), 0.0, 1.0);
        float _4609 = fast::max(dot(_6355, _2617), 9.9999997473787516355514526367188e-05);
        float3 _4622 = (_2617 + _321.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2617 + _321.sun_dir_and_intensity.xyz, _2617 + _321.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
        float _4626 = fast::clamp(dot(_6355, _4622), 0.0, 1.0);
        float _4629 = _2659 * _2659;
        float _4632 = _4629 * _4629;
        float _4642 = (1.0 - (_4626 * _4626)) + ((_4626 * _4626) * _4632);
        _6556 = (((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_2617, _4622), 0.0, 1.0), 5.0))) * ((_4632 / ((3.1415927410125732421875 * _4642) * _4642)) * (0.5 / fast::max((_4605 * sqrt(((_4609 * _4609) * (1.0 - _4632)) + _4632)) + (_4609 * sqrt(((_4605 * _4605) * (1.0 - _4632)) + _4632)), 9.9999999747524270787835121154785e-07)))) * _4605) * _321.sun_color.xyz) * _321.sun_dir_and_intensity.w) * _2861;
    }
    else
    {
        _6556 = float3(0.0);
    }
    float3 _6529;
    float3 _6555;
    if ((_321.flags & 8u) != 0u)
    {
        float3 _6532;
        float3 _6557;
        _6557 = _6556;
        _6532 = _2881;
        float3 _2945;
        float3 _6708;
        for (uint _6484 = 0u; _6484 < min(6u, _321.lamp_count); _6557 = _6708, _6532 = _2945, _6484++)
        {
            float3 _4881 = _321.lamp_pos_radius[_6484].xyz - in.v_world_pos;
            float _4885 = fast::max(dot(_4881, _4881), 9.9999999747524270787835121154785e-07);
            float3 _4889 = _4881 * rsqrt(_4885);
            float _4898 = _4885 / fast::max(_321.lamp_pos_radius[_6484].w * _321.lamp_pos_radius[_6484].w, 9.9999999747524270787835121154785e-07);
            float _4903 = fast::clamp(1.0 - (_4898 * _4898), 0.0, 1.0);
            float _4909 = (_4903 * _4903) / fast::max(_4885, 0.00999999977648258209228515625);
            float _6597;
            if (_321.lamp_inner_spot[_6484].y > 0.5)
            {
                float _4935 = _4909 * smoothstep(_321.lamp_dir_outer[_6484].w, fast::max(_321.lamp_dir_outer[_6484].w + 9.9999997473787516355514526367188e-06, _321.lamp_inner_spot[_6484].x), dot(-_4889, _321.lamp_dir_outer[_6484].xyz));
                float _6598;
                if (_6484 == _321.shadow_lamp)
                {
                    float _6587;
                    do
                    {
                        float _5012 = fast::max(_321.lamp_dir_outer[_321.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _5059 = _321.spot_light_vp * float4(in.v_world_pos + (_6355 * ((((((fast::max(0.0, (_321.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _321.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_5012 * _5012), 0.0, 1.0))) / _5012) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6355, _4889) * dot(_6355, _4889)), 0.0, 1.0)))), 1.0);
                        float4 _4962 = _5059;
                        if (_4962.w <= 0.0)
                        {
                            _6587 = 1.0;
                            break;
                        }
                        float3 _5070 = _5059.xyz / float3(_4962.w);
                        float3 _4963 = _5070;
                        float2 _5075 = (_5070.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5075 < float2(0.0)) || any(_5075 > float2(1.0))) || (_4963.z < 0.0)) || (_4963.z > 1.0))
                        {
                            _6587 = 1.0;
                            break;
                        }
                        float4 _5099 = _321.spot_light_vp * float4(_2507, 0.0);
                        float4 _4965 = _5099;
                        float4 _5106 = _321.spot_light_vp * float4(_2510, 0.0);
                        float4 _4966 = _5106;
                        float3 _4967 = (_5099.xyz - (_5070 * _4965.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4968 = (_5106.xyz - (_5070 * _4966.w)) * float3(0.5, -0.5, 1.0);
                        float _5133 = (_4967.x * _4968.y) - (_4967.y * _4968.x);
                        float2 _5165 = select(fast::clamp(float2((_4967.z * _4968.y) - (_4967.y * _4968.z), (_4967.x * _4968.z) - (_4967.z * _4968.x)) / float2(_5133), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5133) < 9.9999999600419720025001879548654e-13));
                        float _5182 = (_4963.z - _321.shadow_texel_bias.w) - dot(abs(_5165), float2(_321.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _6576;
                        if (_336.up_pcss.w > 0.0)
                        {
                            float _6571;
                            float _6572;
                            _6572 = 0.0;
                            _6571 = 0.0;
                            float _6709;
                            float _6710;
                            for (int _6570 = 0; _6570 < 16; _6572 = _6710, _6571 = _6709, _6570++)
                            {
                                float _5336;
                                float _5311 = (float(_6570) * 2.3999631404876708984375) + _3293;
                                float2 _5200 = (float2(cos(_5311), sin(_5311)) * sqrt((float(_6570) + 0.5) * 0.0625)) * (6.0 * _321.shadow_texel_bias.z);
                                do
                                {
                                    _5336 = spot_depth.sample(spot_samp, (_5075 + _5200), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5336 < (_5182 + dot(_5165, _5200)))
                                {
                                    _6710 = _6572 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5336 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _321.lamp_pos_radius[min(5u, _321.shadow_lamp)].w))))));
                                    _6709 = _6571 + 1.0;
                                }
                                else
                                {
                                    _6710 = _6572;
                                    _6709 = _6571;
                                }
                            }
                            float _6577;
                            if (_6571 > 0.0)
                            {
                                float _5245 = _6572 / _6571;
                                _6577 = fast::clamp(0.800000011920928955078125 + (((_4962.w - _5245) / fast::max(_5245, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6577 = 1.7000000476837158203125;
                            }
                            _6576 = _6577;
                        }
                        else
                        {
                            _6576 = 1.7000000476837158203125;
                        }
                        float _6574;
                        _6574 = 0.0;
                        float _5295;
                        for (int _6573 = 0; _6573 < 16; _6574 = _5295, _6573++)
                        {
                            float _5383;
                            float _5358 = (float(_6573) * 2.3999631404876708984375) + _3293;
                            float2 _5282 = (float2(cos(_5358), sin(_5358)) * sqrt((float(_6573) + 0.5) * 0.0625)) * (_321.shadow_texel_bias.z * _6576);
                            do
                            {
                                _5383 = spot_depth.sample(spot_samp, (_5075 + _5282), level(0.0)).x;
                                break;
                            } while(false);
                            _5295 = _6574 + step(_5182 + dot(_5165, _5282), _5383);
                        }
                        _6587 = _6574 * 0.0625;
                        break;
                    } while(false);
                    _6598 = _4935 * _6587;
                }
                else
                {
                    _6598 = _4935;
                }
                _6597 = _6598;
            }
            else
            {
                _6597 = _4909;
            }
            float3 _5631;
            float _5423 = fast::clamp(dot(_6353, _4889), 0.0, 1.0);
            float _5427 = fast::max(dot(_6353, _2617), 9.9999997473787516355514526367188e-05);
            float3 _5440 = (_2617 + _4889) * rsqrt(fast::max(dot(_2617 + _4889, _2617 + _4889), 9.9999999392252902907785028219223e-09));
            float _5444 = fast::clamp(dot(_6353, _5440), 0.0, 1.0);
            float _5447 = _2653 * _2653;
            float _5450 = _5447 * _5447;
            float _5460 = (1.0 - (_5444 * _5444)) + ((_5444 * _5444) * _5450);
            do
            {
                float3 _5553 = fast::clamp(_2706, float3(0.0), float3(1.0));
                float _5557 = 1.0 / (1.0 + (0.2877933979034423828125 * _2653));
                float _5562 = _5557 * (1.0 + (0.072488211095333099365234375 * _2653));
                float _5638 = 1.0 - _5427;
                float _5595 = dot(_2617, _4889) - (_5427 * _5423);
                float _5659 = 1.0 - _5423;
                _5631 = (((_5553 * _5557) * (1.0 + (_2653 * ((_5595 > 0.0) ? (_5595 / fast::max(fast::max(_5427, _5423), 9.9999999747524270787835121154785e-07)) : _5595)))) + ((((((_5553 * _5553) * _5562) / fast::max(float3(1.0) - (_5553 * (1.0 - _5562)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_5557 * (1.0 + ((_2653 * _5638) * (0.057108528912067413330078125 + (_5638 * (0.4918818771839141845703125 + (_5638 * ((-0.332181453704833984375) + (_5638 * 0.071442998945713043212890625))))))))))) * (1.0 - (_5557 * (1.0 + ((_2653 * _5659) * (0.057108528912067413330078125 + (_5659 * (0.4918818771839141845703125 + (_5659 * ((-0.332181453704833984375) + (_5659 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _5562, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _2945 = _6532 + (((((((float3(1.0) - _2756) * _5631) + (((_2695 + ((float3(1.0) - _2695) * powr(1.0 - fast::clamp(dot(_2617, _5440), 0.0, 1.0), 5.0))) * ((_5450 / ((3.1415927410125732421875 * _5460) * _5460)) * (0.5 / fast::max((_5423 * sqrt(((_5427 * _5427) * (1.0 - _5450)) + _5450)) + (_5427 * sqrt(((_5423 * _5423) * (1.0 - _5450)) + _5450)), 9.9999999747524270787835121154785e-07)))) * _2729)) * _5423) * _321.lamp_color_intensity[_6484].xyz) * _321.lamp_color_intensity[_6484].w) * _6597);
            if (_2656 > 0.0)
            {
                float _5701 = fast::clamp(dot(_6355, _4889), 0.0, 1.0);
                float _5705 = fast::max(dot(_6355, _2617), 9.9999997473787516355514526367188e-05);
                float3 _5718 = (_2617 + _4889) * rsqrt(fast::max(dot(_2617 + _4889, _2617 + _4889), 9.9999999392252902907785028219223e-09));
                float _5722 = fast::clamp(dot(_6355, _5718), 0.0, 1.0);
                float _5725 = _2659 * _2659;
                float _5728 = _5725 * _5725;
                float _5738 = (1.0 - (_5722 * _5722)) + ((_5722 * _5722) * _5728);
                _6708 = _6557 + ((((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_2617, _5718), 0.0, 1.0), 5.0))) * ((_5728 / ((3.1415927410125732421875 * _5738) * _5738)) * (0.5 / fast::max((_5701 * sqrt(((_5705 * _5705) * (1.0 - _5728)) + _5728)) + (_5705 * sqrt(((_5701 * _5701) * (1.0 - _5728)) + _5728)), 9.9999999747524270787835121154785e-07)))) * _5701) * _321.lamp_color_intensity[_6484].xyz) * _321.lamp_color_intensity[_6484].w) * _6597);
            }
            else
            {
                _6708 = _6557;
            }
        }
        _6555 = _6557;
        _6529 = _6532;
    }
    else
    {
        _6555 = _6556;
        _6529 = _2881;
    }
    float3 _2992 = select(float3(_6433), float3(_6433) / fast::max(float3(1.0) - (fast::clamp(_2706, float3(0.0), float3(1.0)) * (1.0 - _6433)), float3(9.9999997473787516355514526367188e-06)), bool3(_336.features.x > 0.0));
    float _3005 = fast::clamp((powr(fast::max(_2621 + _6433, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _2653) - 1.0)) - 1.0) + _6433, 0.0, 1.0);
    float3 _3009 = reflect(-_2617, _6353);
    float3 _5965 = _2695 + ((float3(1.0) - _2695) * powr(1.0 - fast::clamp(_2621, 0.0, 1.0), 5.0));
    float3 _2433 = _5965;
    float3 _6533;
    float3 _6534;
    float3 _6535;
    if ((_321.flags & 16u) != 0u)
    {
        float3 _6112;
        float3 _3030 = env_tex.sample(env_samp, _3009, level(_2653 * _321.max_lod)).xyz * _321.ibl_strength;
        float3 _2438 = _6499;
        float3 _6054 = ((((_321.sh[0].xyz * 0.2820949852466583251953125) + ((((_321.sh[1].xyz * _2438.y) + (_321.sh[2].xyz * _2438.z)) + (_321.sh[3].xyz * _2438.x)) * 0.48860299587249755859375)) + (((((_321.sh[4].xyz * _2438.x) * _2438.y) + ((_321.sh[5].xyz * _2438.y) * _2438.z)) + ((_321.sh[7].xyz * _2438.x) * _2438.z)) * 1.09254801273345947265625)) + ((_321.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2438.z) * _2438.z) - 1.0))) + ((_321.sh[8].xyz * 0.546274006366729736328125) * ((_2438.x * _2438.x) - (_2438.y * _2438.y)));
        float3 _3037 = (fast::max(float3(0.0), _6054) * _321.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _6076 = fast::clamp(_2706, float3(0.0), float3(1.0));
            float _6080 = 1.0 / (1.0 + (0.2877933979034423828125 * _2653));
            float _6085 = _6080 * (1.0 + (0.072488211095333099365234375 * _2653));
            float _6161 = 1.0 - _2621;
            float _6177 = _6080 * (1.0 + ((_2653 * _6161) * (0.057108528912067413330078125 + (_6161 * (0.4918818771839141845703125 + (_6161 * ((-0.332181453704833984375) + (_6161 * 0.071442998945713043212890625))))))));
            _6112 = (_6076 * _6177) + ((((_6076 * _6076) * _6085) / fast::max(float3(1.0) - (_6076 * (1.0 - _6085)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _6177));
            break;
        } while(false);
        _6535 = _3030;
        _6534 = _3037;
        _6533 = (((_3037 * _6112) * (float3(1.0) - _2756)) * _2992) + (((_3030 * _2737) + (_3037 * fast::max(float3(0.0), _2756 - _2737))) * _3005);
    }
    else
    {
        float3 _2446 = _3009;
        float3 _6212 = mix(_321.hemi_ground.xyz, _321.hemi_sky.xyz, float3((_2446.y * 0.5) + 0.5));
        float3 _2447 = _6499;
        float3 _6226 = mix(_321.hemi_ground.xyz, _321.hemi_sky.xyz, float3((_2447.y * 0.5) + 0.5));
        _6535 = _6212;
        _6534 = _6226;
        _6533 = ((_6226 * _2706) * _2992) + (((_6212 * (0.25 * _2632)) * _5965) * _3005);
    }
    float3 _6536;
    float _6537;
    if (_2624)
    {
        float _3097 = fast::clamp(_2335.w, 0.0, 1.0);
        float _3105 = _2433.x + ((1.0 - _2433.x) * _3097);
        _6537 = _3105;
        _6536 = ((_6529 + (_6535 * _5965)) + (((_6534 * _2504.xyz) * _3097) * (float3(1.0) - _5965))) / float3(_3105);
    }
    else
    {
        _6537 = (_1291.alpha_mode == 2u) ? fast::clamp(_2335.w, 0.0, 1.0) : 1.0;
        _6536 = _6529 + _6533;
    }
    float3 _6558;
    float _6559;
    float _6561;
    if (_2688 > 0.0)
    {
        float3 _3137 = ((float3(1.0) - _2756) * _2688) * _2504.xyz;
        float3 _2453 = _3137;
        float _3145 = fast::min(_2453.x, fast::min(_2453.y, _2453.z));
        float _3149 = fast::max(1.0 - _3145, 0.001000000047497451305389404296875);
        _6561 = _6537;
        _6559 = _3149;
        _6558 = ((_6536 + ((_3137 - float3(_3145)) * _6534)) + _2553) / float3(_3149);
    }
    else
    {
        _6561 = 1.0;
        _6559 = _6537;
        _6558 = _6536 + _2553;
    }
    float _6563;
    float3 _6565;
    if (_2656 > 0.0)
    {
        float _3174 = fast::clamp(dot(_6355, _2617), 0.0, 1.0);
        float2 _2456 = float2(dfg_tex.sample(dfg_samp, float2(_2659, _3174), level(0.0)).xy);
        float _3190 = (0.039999999105930328369140625 * _2456.x) + _2456.y;
        float3 _3194 = reflect(-_2617, _6355);
        float3 _2460 = _3194;
        float3 _3237 = (_6555 + ((select(mix(_321.hemi_ground.xyz, _321.hemi_sky.xyz, float3((_2460.y * 0.5) + 0.5)), env_tex.sample(env_samp, _3194, level(_2659 * _321.max_lod)).xyz * _321.ibl_strength, bool3((_321.flags & 16u) != 0u)) * _3190) * fast::clamp((powr(fast::max(_3174 + _6433, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _2659) - 1.0)) - 1.0) + _6433, 0.0, 1.0))) * _2656;
        float _3241 = 1.0 - (_2656 * _3190);
        float _6564;
        float3 _6566;
        if (_2624 || (_2688 > 0.0))
        {
            float _3251 = 1.0 - ((1.0 - _6559) * _3241);
            _6566 = (((_6558 * _6559) * _3241) + _3237) / float3(_3251);
            _6564 = _3251;
        }
        else
        {
            _6566 = (_6558 * _3241) + _3237;
            _6564 = _6559;
        }
        _6565 = _6566;
        _6563 = _6564;
    }
    else
    {
        _6565 = _6558;
        _6563 = _6559;
    }
    float3 _2465 = _2615;
    float3 _6567;
    if (((_321.flags & 1u) != 0u) && (_321.fog_color_density.w > 0.0))
    {
        float _6259 = fast::max(_336.forward_falloff.w, 0.0);
        float _6265 = fast::clamp((-_2465.y) * _6259, -40.0, 40.0);
        _6567 = mix((_321.fog_color_density.xyz + (((_321.sun_color.xyz * _321.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2617, _321.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _6565, float3(exp(((-(_321.fog_color_density.w * exp(fast::clamp((_336.right_base.w - _321.camera_pos.y) * _6259, -40.0, 40.0)))) * length(_2615)) * ((abs(_6265) < 0.001000000047497451305389404296875) ? (1.0 - (_6265 * 0.5)) : ((1.0 - exp(-_6265)) / _6265)))));
    }
    else
    {
        _6567 = _6565;
    }
    out._entryPointOutput = float4(_6567, _6563 * _6561);
    return out;
}
