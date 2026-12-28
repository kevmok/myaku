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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _1291 [[buffer(0)]], constant PbrSceneUniform& _321 [[buffer(1)]], constant CascadeUniform& _336 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> dfg_tex [[texture(8)]], texture2d<float> contact_tex [[texture(9)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler dfg_samp [[sampler(8)]], sampler contact_samp [[sampler(9)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _2497 = in.v_uv * _1291.uv_transform.zw;
    float2 _2355 = _2497;
    float2 _2515 = (_1291.uv_transform.xy + (_2497 * _1291.uv_rot.x)) + (float2(_2355.y, -_2355.x) * _1291.uv_rot.y);
    float4 _2520 = albedo_tex.sample(albedo_samp, _2515);
    float4 _2526 = (_2520 * _1291.base_color_factor) * in.v_tint;
    float4 _2357 = _2526;
    float3 _2529 = dfdx(in.v_world_pos);
    float3 _2532 = dfdy(in.v_world_pos);
    float3 _2535 = fast::normalize(in.v_world_normal);
    float3 _2537 = dfdx(_2535);
    float3 _2539 = dfdy(_2535);
    float3 _2364 = orm_tex.sample(orm_samp, _2515).xyz;
    float3 _2365 = (normal_tex.sample(normal_samp, _2515).xyz * 2.0) - float3(1.0);
    float4 _2567 = emissive_tex.sample(emissive_samp, _2515);
    float3 _2575 = (_2567.xyz * _1291.emissive_factor_strength.xyz) * _1291.emissive_factor_strength.w;
    if ((_1291.alpha_mode == 1u) && (_2357.w < _1291.alpha_cutoff))
    {
        discard_fragment();
    }
    float3 _2599 = fast::normalize(in.v_world_tangent.xyz - (_2535 * dot(_2535, in.v_world_tangent.xyz)));
    float3 _2623 = fast::normalize((((_2599 * _2365.x) + ((cross(_2535, _2599) * in.v_world_tangent.w) * _2365.y)) * _1291.normal_scale) + (_2535 * _2365.z));
    float3 _6394;
    float3 _6396;
    if (!gl_FrontFacing)
    {
        _6396 = -_2535;
        _6394 = -_2623;
    }
    else
    {
        _6396 = _2535;
        _6394 = _2623;
    }
    float3 _2637 = _321.camera_pos.xyz - in.v_world_pos;
    float3 _2639 = fast::normalize(_2637);
    float _2643 = fast::clamp(dot(_6394, _2639), 0.0, 1.0);
    bool _2646 = _1291.shading_mode == 2u;
    float _2654 = _2646 ? 0.0 : fast::clamp(_2364.z * _1291.metallic_factor, 0.0, 1.0);
    float _2662 = fast::clamp(_2364.y * _1291.roughness_factor, 0.04500000178813934326171875, _2646 ? 0.180000007152557373046875 : 1.0);
    float _2665 = _2662 * _2662;
    float _2675 = sqrt(sqrt(fast::clamp((_2665 * _2665) + fast::min((dot(_2537, _2537) + dot(_2539, _2539)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float _2678 = fast::clamp(_1291.ext_pbr.x, 0.0, 1.0);
    float _2681 = fast::clamp(_1291.ext_pbr.y, 0.04500000178813934326171875, 1.0);
    float _2688 = (_1291.ext_pbr.z - 1.0) / (_1291.ext_pbr.z + 1.0);
    float _2706 = _2646 ? 0.0 : fast::clamp(_1291.ext_pbr.w, 0.0, 1.0);
    float _2710 = _2706 * (1.0 - _2654);
    float3 _2717 = mix(float3((_1291.ext_pbr.z <= 0.0) ? 1.0 : ((abs(_1291.ext_pbr.z - 1.5) < 9.9999997473787516355514526367188e-06) ? 0.039999999105930328369140625 : (_2688 * _2688))), _2526.xyz, float3(_2654));
    float3 _2728 = select((_2526.xyz * (1.0 - _2654)) * (1.0 - _2706), float3(0.0), bool3(_2646));
    float2 _2386 = float2(dfg_tex.sample(dfg_samp, float2(_2675, _2643), level(0.0)).xy);
    float _2744 = fast::clamp(_2386.x + _2386.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _2751 = float3(1.0) + (_2717 * ((1.0 / _2744) - 1.0));
    float3 _2759 = (_2717 * _2386.x) + float3(_2386.y);
    float3 _2778 = fast::clamp(_2759 / fast::max(float3(1.0) - ((_2717 + ((float3(1.0) - _2717) * float3(0.0476190485060214996337890625))) * (1.0 - _2744)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _6477;
    float3 _6545;
    if (((!_2646) && (_1291.alpha_mode != 2u)) && (_2710 <= 0.0))
    {
        float _2795 = mix(1.0, _2364.x, fast::clamp(_1291.occlusion_strength, 0.0, 1.0));
        float _6478;
        float3 _6546;
        if ((_321.flags & 4u) != 0u)
        {
            float4 _2810 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _321.inv_screen), level(0.0));
            float4 _2394 = _2810;
            float _2818 = _2795 * mix(1.0, _2394.w, fast::clamp(_321.ao_strength, 0.0, 1.0));
            float3 _2395 = (_2810.xyz * 2.0) - float3(1.0);
            _6546 = fast::normalize(mix(_6394, ((_336.right_base.xyz * _2395.x) + (_336.up_pcss.xyz * _2395.y)) - (_336.forward_falloff.xyz * _2395.z), float3(_336.features.y * fast::min(0.85000002384185791015625, 1.0 - _2818))));
            _6478 = _2818;
        }
        else
        {
            _6546 = _6394;
            _6478 = _2795;
        }
        _6545 = _6546;
        _6477 = _6478;
    }
    else
    {
        _6545 = _6394;
        _6477 = 1.0;
    }
    float _3334 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _6449;
    if ((_321.flags & 2u) != 0u)
    {
        float _6448;
        do
        {
            float _3370 = dot(in.v_world_pos - _321.camera_pos.xyz, _336.forward_falloff.xyz);
            if (_3370 >= _336.splits.w)
            {
                _6448 = 1.0;
                break;
            }
            int _3391 = (_3370 > _336.splits.z) ? 3 : ((_3370 > _336.splits.y) ? 2 : int(_3370 > _336.splits.x));
            float4x4 _3342 = transpose(_336.cascade_vp[_3391]);
            float _6416;
            do
            {
                float _3488 = (_3391 < 0) ? _321.shadow_texel_bias.z : _321.shadow_texel_bias.x;
                float _6398;
                if (_3391 < 0)
                {
                    float _3500 = fast::max(_321.lamp_dir_outer[_321.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _6398 = (((fast::max(0.0, (_336.cascade_vp[_3391] * float4(in.v_world_pos, 1.0)).w) * _3488) * 2.0) * sqrt(fast::clamp(1.0 - (_3500 * _3500), 0.0, 1.0))) / _3500;
                }
                else
                {
                    _6398 = _336.world_texel[max(0, _3391)];
                }
                float4 _3547 = _336.cascade_vp[_3391] * float4(in.v_world_pos + (_6396 * ((_6398 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6396, _321.sun_dir_and_intensity.xyz) * dot(_6396, _321.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _3450 = _3547;
                if (_3450.w <= 0.0)
                {
                    _6416 = 1.0;
                    break;
                }
                float3 _3558 = _3547.xyz / float3(_3450.w);
                float3 _3451 = _3558;
                float2 _3563 = (_3558.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_3563 < float2(0.0)) || any(_3563 > float2(1.0))) || (_3451.z < 0.0)) || (_3451.z > 1.0))
                {
                    _6416 = 1.0;
                    break;
                }
                float4 _3587 = _336.cascade_vp[_3391] * float4(_2529, 0.0);
                float4 _3453 = _3587;
                float4 _3594 = _336.cascade_vp[_3391] * float4(_2532, 0.0);
                float4 _3454 = _3594;
                float3 _3455 = (_3587.xyz - (_3558 * _3453.w)) * float3(0.5, -0.5, 1.0);
                float3 _3456 = (_3594.xyz - (_3558 * _3454.w)) * float3(0.5, -0.5, 1.0);
                float _3621 = (_3455.x * _3456.y) - (_3455.y * _3456.x);
                float2 _3653 = select(fast::clamp(float2((_3455.z * _3456.y) - (_3455.y * _3456.z), (_3455.x * _3456.z) - (_3455.z * _3456.x)) / float2(_3621), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3621) < 9.9999999600419720025001879548654e-13));
                float _3670 = (_3451.z - ((_3391 < 0) ? _321.shadow_texel_bias.w : _321.shadow_texel_bias.y)) - dot(abs(_3653), float2(_3488) * 0.550000011920928955078125);
                float _6405;
                if ((_336.up_pcss.w > 0.0) && (_3391 <= 0))
                {
                    float _6400;
                    float _6401;
                    _6401 = 0.0;
                    _6400 = 0.0;
                    float _6709;
                    float _6710;
                    for (int _6399 = 0; _6399 < 16; _6401 = _6710, _6400 = _6709, _6399++)
                    {
                        float _3799 = (float(_6399) * 2.3999631404876708984375) + _3334;
                        float2 _3688 = (float2(cos(_3799), sin(_3799)) * sqrt((float(_6399) + 0.5) * 0.0625)) * (6.0 * _3488);
                        float2 _3691 = _3563 + _3688;
                        float _6411;
                        do
                        {
                            if (_3391 < 0)
                            {
                                _6411 = spot_depth.sample(spot_samp, _3691, level(0.0)).x;
                                break;
                            }
                            float3 _3834 = float3(_3691, float(_3391));
                            _6411 = sun_depth.sample(sun_samp, _3834.xy, uint(rint(_3834.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_6411 < (_3670 + dot(_3653, _3688)))
                        {
                            _6710 = _6401 + ((_3391 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6411 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _321.lamp_pos_radius[min(5u, _321.shadow_lamp)].w)))))) : _6411);
                            _6709 = _6400 + 1.0;
                        }
                        else
                        {
                            _6710 = _6401;
                            _6709 = _6400;
                        }
                    }
                    float _6406;
                    if (_6400 > 0.0)
                    {
                        float _3733 = _6401 / _6400;
                        _6406 = fast::clamp(0.800000011920928955078125 + (((_3391 < 0) ? ((_3450.w - _3733) / fast::max(_3733, 0.1500000059604644775390625)) : ((_3451.z - _3733) / length(_3342[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _6406 = 1.7000000476837158203125;
                    }
                    _6405 = _6406;
                }
                else
                {
                    _6405 = 1.7000000476837158203125;
                }
                float _6403;
                _6403 = 0.0;
                float _3783;
                for (int _6402 = 0; _6402 < 16; _6403 = _3783, _6402++)
                {
                    float _3846 = (float(_6402) * 2.3999631404876708984375) + _3334;
                    float2 _3770 = (float2(cos(_3846), sin(_3846)) * sqrt((float(_6402) + 0.5) * 0.0625)) * (_3488 * _6405);
                    float2 _3778 = _3563 + _3770;
                    float _6408;
                    do
                    {
                        if (_3391 < 0)
                        {
                            _6408 = spot_depth.sample(spot_samp, _3778, level(0.0)).x;
                            break;
                        }
                        float3 _3881 = float3(_3778, float(_3391));
                        _6408 = sun_depth.sample(sun_samp, _3881.xy, uint(rint(_3881.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3783 = _6403 + step(_3670 + dot(_3653, _3770), _6408);
                }
                _6416 = _6403 * 0.0625;
                break;
            } while(false);
            float _3414 = smoothstep(_336.splits[_3391] * 0.89999997615814208984375, _336.splits[_3391], _3370);
            float _6447;
            if (_3414 > 0.0)
            {
                float _6446;
                if (_3391 < 3)
                {
                    int _3422 = _3391 + 1;
                    int _3424 = _3391 + 1;
                    float4x4 _3352 = transpose(_336.cascade_vp[_3424]);
                    float _6435;
                    do
                    {
                        float _3931 = (_3422 < 0) ? _321.shadow_texel_bias.z : _321.shadow_texel_bias.x;
                        float _6417;
                        if (_3422 < 0)
                        {
                            float _3943 = fast::max(_321.lamp_dir_outer[_321.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _6417 = (((fast::max(0.0, (_336.cascade_vp[_3424] * float4(in.v_world_pos, 1.0)).w) * _3931) * 2.0) * sqrt(fast::clamp(1.0 - (_3943 * _3943), 0.0, 1.0))) / _3943;
                        }
                        else
                        {
                            _6417 = _336.world_texel[max(0, _3422)];
                        }
                        float4 _3990 = _336.cascade_vp[_3424] * float4(in.v_world_pos + (_6396 * ((_6417 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6396, _321.sun_dir_and_intensity.xyz) * dot(_6396, _321.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3893 = _3990;
                        if (_3893.w <= 0.0)
                        {
                            _6435 = 1.0;
                            break;
                        }
                        float3 _4001 = _3990.xyz / float3(_3893.w);
                        float3 _3894 = _4001;
                        float2 _4006 = (_4001.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4006 < float2(0.0)) || any(_4006 > float2(1.0))) || (_3894.z < 0.0)) || (_3894.z > 1.0))
                        {
                            _6435 = 1.0;
                            break;
                        }
                        float4 _4030 = _336.cascade_vp[_3424] * float4(_2529, 0.0);
                        float4 _3896 = _4030;
                        float4 _4037 = _336.cascade_vp[_3424] * float4(_2532, 0.0);
                        float4 _3897 = _4037;
                        float3 _3898 = (_4030.xyz - (_4001 * _3896.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3899 = (_4037.xyz - (_4001 * _3897.w)) * float3(0.5, -0.5, 1.0);
                        float _4064 = (_3898.x * _3899.y) - (_3898.y * _3899.x);
                        float2 _4096 = select(fast::clamp(float2((_3898.z * _3899.y) - (_3898.y * _3899.z), (_3898.x * _3899.z) - (_3898.z * _3899.x)) / float2(_4064), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4064) < 9.9999999600419720025001879548654e-13));
                        float _4113 = (_3894.z - ((_3422 < 0) ? _321.shadow_texel_bias.w : _321.shadow_texel_bias.y)) - dot(abs(_4096), float2(_3931) * 0.550000011920928955078125);
                        float _6424;
                        if ((_336.up_pcss.w > 0.0) && (_3422 <= 0))
                        {
                            float _6419;
                            float _6420;
                            _6420 = 0.0;
                            _6419 = 0.0;
                            float _6714;
                            float _6715;
                            for (int _6418 = 0; _6418 < 16; _6420 = _6715, _6419 = _6714, _6418++)
                            {
                                float _4242 = (float(_6418) * 2.3999631404876708984375) + _3334;
                                float2 _4131 = (float2(cos(_4242), sin(_4242)) * sqrt((float(_6418) + 0.5) * 0.0625)) * (6.0 * _3931);
                                float2 _4134 = _4006 + _4131;
                                float _6430;
                                do
                                {
                                    if (_3422 < 0)
                                    {
                                        _6430 = spot_depth.sample(spot_samp, _4134, level(0.0)).x;
                                        break;
                                    }
                                    float3 _4277 = float3(_4134, float(_3422));
                                    _6430 = sun_depth.sample(sun_samp, _4277.xy, uint(rint(_4277.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6430 < (_4113 + dot(_4096, _4131)))
                                {
                                    _6715 = _6420 + ((_3422 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6430 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _321.lamp_pos_radius[min(5u, _321.shadow_lamp)].w)))))) : _6430);
                                    _6714 = _6419 + 1.0;
                                }
                                else
                                {
                                    _6715 = _6420;
                                    _6714 = _6419;
                                }
                            }
                            float _6425;
                            if (_6419 > 0.0)
                            {
                                float _4176 = _6420 / _6419;
                                _6425 = fast::clamp(0.800000011920928955078125 + (((_3422 < 0) ? ((_3893.w - _4176) / fast::max(_4176, 0.1500000059604644775390625)) : ((_3894.z - _4176) / length(_3352[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6425 = 1.7000000476837158203125;
                            }
                            _6424 = _6425;
                        }
                        else
                        {
                            _6424 = 1.7000000476837158203125;
                        }
                        float _6422;
                        _6422 = 0.0;
                        float _4226;
                        for (int _6421 = 0; _6421 < 16; _6422 = _4226, _6421++)
                        {
                            float _4289 = (float(_6421) * 2.3999631404876708984375) + _3334;
                            float2 _4213 = (float2(cos(_4289), sin(_4289)) * sqrt((float(_6421) + 0.5) * 0.0625)) * (_3931 * _6424);
                            float2 _4221 = _4006 + _4213;
                            float _6427;
                            do
                            {
                                if (_3422 < 0)
                                {
                                    _6427 = spot_depth.sample(spot_samp, _4221, level(0.0)).x;
                                    break;
                                }
                                float3 _4324 = float3(_4221, float(_3422));
                                _6427 = sun_depth.sample(sun_samp, _4324.xy, uint(rint(_4324.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _4226 = _6422 + step(_4113 + dot(_4096, _4213), _6427);
                        }
                        _6435 = _6422 * 0.0625;
                        break;
                    } while(false);
                    _6446 = _6435;
                }
                else
                {
                    _6446 = 1.0;
                }
                _6447 = mix(_6416, _6446, _3414);
            }
            else
            {
                _6447 = _6416;
            }
            _6448 = _6447;
            break;
        } while(false);
        _6449 = _6448;
    }
    else
    {
        _6449 = 1.0;
    }
    float _6500;
    if ((_321.flags & 32u) != 0u)
    {
        _6500 = _6449 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _321.inv_screen), level(0.0)).x;
    }
    else
    {
        _6500 = _6449;
    }
    float3 _4576;
    float _2902 = _6500 * mix(1.0, fast::clamp((fast::clamp(dot(_6394, _321.sun_dir_and_intensity.xyz), 0.0, 1.0) + ((2.0 * _6477) * _6477)) - 1.0, 0.0, 1.0), 0.75);
    float _4368 = fast::clamp(dot(_6394, _321.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _4372 = fast::max(dot(_6394, _2639), 9.9999997473787516355514526367188e-05);
    float3 _4385 = (_2639 + _321.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2639 + _321.sun_dir_and_intensity.xyz, _2639 + _321.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _4389 = fast::clamp(dot(_6394, _4385), 0.0, 1.0);
    float _4392 = _2675 * _2675;
    float _4395 = _4392 * _4392;
    float _4405 = (1.0 - (_4389 * _4389)) + ((_4389 * _4389) * _4395);
    do
    {
        float3 _4498 = fast::clamp(_2728, float3(0.0), float3(1.0));
        float _4502 = 1.0 / (1.0 + (0.2877933979034423828125 * _2675));
        float _4507 = _4502 * (1.0 + (0.072488211095333099365234375 * _2675));
        float _4583 = 1.0 - _4372;
        float _4540 = dot(_2639, _321.sun_dir_and_intensity.xyz) - (_4372 * _4368);
        float _4604 = 1.0 - _4368;
        _4576 = (((_4498 * _4502) * (1.0 + (_2675 * ((_4540 > 0.0) ? (_4540 / fast::max(fast::max(_4372, _4368), 9.9999999747524270787835121154785e-07)) : _4540)))) + ((((((_4498 * _4498) * _4507) / fast::max(float3(1.0) - (_4498 * (1.0 - _4507)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_4502 * (1.0 + ((_2675 * _4583) * (0.057108528912067413330078125 + (_4583 * (0.4918818771839141845703125 + (_4583 * ((-0.332181453704833984375) + (_4583 * 0.071442998945713043212890625))))))))))) * (1.0 - (_4502 * (1.0 + ((_2675 * _4604) * (0.057108528912067413330078125 + (_4604 * (0.4918818771839141845703125 + (_4604 * ((-0.332181453704833984375) + (_4604 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _4507, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _2922 = ((((((float3(1.0) - _2778) * _4576) + (((_2717 + ((float3(1.0) - _2717) * powr(1.0 - fast::clamp(dot(_2639, _4385), 0.0, 1.0), 5.0))) * ((_4395 / ((3.1415927410125732421875 * _4405) * _4405)) * (0.5 / fast::max((_4368 * sqrt(((_4372 * _4372) * (1.0 - _4395)) + _4395)) + (_4372 * sqrt(((_4368 * _4368) * (1.0 - _4395)) + _4395)), 9.9999999747524270787835121154785e-07)))) * _2751)) * _4368) * _321.sun_color.xyz) * _321.sun_dir_and_intensity.w) * _2902;
    float3 _6602;
    if (_2678 > 0.0)
    {
        float _4646 = fast::clamp(dot(_6396, _321.sun_dir_and_intensity.xyz), 0.0, 1.0);
        float _4650 = fast::max(dot(_6396, _2639), 9.9999997473787516355514526367188e-05);
        float3 _4663 = (_2639 + _321.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2639 + _321.sun_dir_and_intensity.xyz, _2639 + _321.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
        float _4667 = fast::clamp(dot(_6396, _4663), 0.0, 1.0);
        float _4670 = _2681 * _2681;
        float _4673 = _4670 * _4670;
        float _4683 = (1.0 - (_4667 * _4667)) + ((_4667 * _4667) * _4673);
        _6602 = (((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_2639, _4663), 0.0, 1.0), 5.0))) * ((_4673 / ((3.1415927410125732421875 * _4683) * _4683)) * (0.5 / fast::max((_4646 * sqrt(((_4650 * _4650) * (1.0 - _4673)) + _4673)) + (_4650 * sqrt(((_4646 * _4646) * (1.0 - _4673)) + _4673)), 9.9999999747524270787835121154785e-07)))) * _4646) * _321.sun_color.xyz) * _321.sun_dir_and_intensity.w) * _2902;
    }
    else
    {
        _6602 = float3(0.0);
    }
    float3 _6575;
    float3 _6601;
    if ((_321.flags & 8u) != 0u)
    {
        float3 _6578;
        float3 _6603;
        _6603 = _6602;
        _6578 = _2922;
        float3 _2986;
        float3 _6754;
        for (uint _6529 = 0u; _6529 < min(6u, _321.lamp_count); _6603 = _6754, _6578 = _2986, _6529++)
        {
            float3 _4922 = _321.lamp_pos_radius[_6529].xyz - in.v_world_pos;
            float _4926 = fast::max(dot(_4922, _4922), 9.9999999747524270787835121154785e-07);
            float3 _4930 = _4922 * rsqrt(_4926);
            float _4939 = _4926 / fast::max(_321.lamp_pos_radius[_6529].w * _321.lamp_pos_radius[_6529].w, 9.9999999747524270787835121154785e-07);
            float _4944 = fast::clamp(1.0 - (_4939 * _4939), 0.0, 1.0);
            float _4950 = (_4944 * _4944) / fast::max(_4926, 0.00999999977648258209228515625);
            float _6643;
            if (_321.lamp_inner_spot[_6529].y > 0.5)
            {
                float _4976 = _4950 * smoothstep(_321.lamp_dir_outer[_6529].w, fast::max(_321.lamp_dir_outer[_6529].w + 9.9999997473787516355514526367188e-06, _321.lamp_inner_spot[_6529].x), dot(-_4930, _321.lamp_dir_outer[_6529].xyz));
                float _6644;
                if (_6529 == _321.shadow_lamp)
                {
                    float _6633;
                    do
                    {
                        float _5053 = fast::max(_321.lamp_dir_outer[_321.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _5100 = _321.spot_light_vp * float4(in.v_world_pos + (_6396 * ((((((fast::max(0.0, (_321.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _321.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_5053 * _5053), 0.0, 1.0))) / _5053) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6396, _4930) * dot(_6396, _4930)), 0.0, 1.0)))), 1.0);
                        float4 _5003 = _5100;
                        if (_5003.w <= 0.0)
                        {
                            _6633 = 1.0;
                            break;
                        }
                        float3 _5111 = _5100.xyz / float3(_5003.w);
                        float3 _5004 = _5111;
                        float2 _5116 = (_5111.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5116 < float2(0.0)) || any(_5116 > float2(1.0))) || (_5004.z < 0.0)) || (_5004.z > 1.0))
                        {
                            _6633 = 1.0;
                            break;
                        }
                        float4 _5140 = _321.spot_light_vp * float4(_2529, 0.0);
                        float4 _5006 = _5140;
                        float4 _5147 = _321.spot_light_vp * float4(_2532, 0.0);
                        float4 _5007 = _5147;
                        float3 _5008 = (_5140.xyz - (_5111 * _5006.w)) * float3(0.5, -0.5, 1.0);
                        float3 _5009 = (_5147.xyz - (_5111 * _5007.w)) * float3(0.5, -0.5, 1.0);
                        float _5174 = (_5008.x * _5009.y) - (_5008.y * _5009.x);
                        float2 _5206 = select(fast::clamp(float2((_5008.z * _5009.y) - (_5008.y * _5009.z), (_5008.x * _5009.z) - (_5008.z * _5009.x)) / float2(_5174), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5174) < 9.9999999600419720025001879548654e-13));
                        float _5223 = (_5004.z - _321.shadow_texel_bias.w) - dot(abs(_5206), float2(_321.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _6622;
                        if (_336.up_pcss.w > 0.0)
                        {
                            float _6617;
                            float _6618;
                            _6618 = 0.0;
                            _6617 = 0.0;
                            float _6755;
                            float _6756;
                            for (int _6616 = 0; _6616 < 16; _6618 = _6756, _6617 = _6755, _6616++)
                            {
                                float _5377;
                                float _5352 = (float(_6616) * 2.3999631404876708984375) + _3334;
                                float2 _5241 = (float2(cos(_5352), sin(_5352)) * sqrt((float(_6616) + 0.5) * 0.0625)) * (6.0 * _321.shadow_texel_bias.z);
                                do
                                {
                                    _5377 = spot_depth.sample(spot_samp, (_5116 + _5241), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5377 < (_5223 + dot(_5206, _5241)))
                                {
                                    _6756 = _6618 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5377 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _321.lamp_pos_radius[min(5u, _321.shadow_lamp)].w))))));
                                    _6755 = _6617 + 1.0;
                                }
                                else
                                {
                                    _6756 = _6618;
                                    _6755 = _6617;
                                }
                            }
                            float _6623;
                            if (_6617 > 0.0)
                            {
                                float _5286 = _6618 / _6617;
                                _6623 = fast::clamp(0.800000011920928955078125 + (((_5003.w - _5286) / fast::max(_5286, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6623 = 1.7000000476837158203125;
                            }
                            _6622 = _6623;
                        }
                        else
                        {
                            _6622 = 1.7000000476837158203125;
                        }
                        float _6620;
                        _6620 = 0.0;
                        float _5336;
                        for (int _6619 = 0; _6619 < 16; _6620 = _5336, _6619++)
                        {
                            float _5424;
                            float _5399 = (float(_6619) * 2.3999631404876708984375) + _3334;
                            float2 _5323 = (float2(cos(_5399), sin(_5399)) * sqrt((float(_6619) + 0.5) * 0.0625)) * (_321.shadow_texel_bias.z * _6622);
                            do
                            {
                                _5424 = spot_depth.sample(spot_samp, (_5116 + _5323), level(0.0)).x;
                                break;
                            } while(false);
                            _5336 = _6620 + step(_5223 + dot(_5206, _5323), _5424);
                        }
                        _6633 = _6620 * 0.0625;
                        break;
                    } while(false);
                    _6644 = _4976 * _6633;
                }
                else
                {
                    _6644 = _4976;
                }
                _6643 = _6644;
            }
            else
            {
                _6643 = _4950;
            }
            float3 _5672;
            float _5464 = fast::clamp(dot(_6394, _4930), 0.0, 1.0);
            float _5468 = fast::max(dot(_6394, _2639), 9.9999997473787516355514526367188e-05);
            float3 _5481 = (_2639 + _4930) * rsqrt(fast::max(dot(_2639 + _4930, _2639 + _4930), 9.9999999392252902907785028219223e-09));
            float _5485 = fast::clamp(dot(_6394, _5481), 0.0, 1.0);
            float _5488 = _2675 * _2675;
            float _5491 = _5488 * _5488;
            float _5501 = (1.0 - (_5485 * _5485)) + ((_5485 * _5485) * _5491);
            do
            {
                float3 _5594 = fast::clamp(_2728, float3(0.0), float3(1.0));
                float _5598 = 1.0 / (1.0 + (0.2877933979034423828125 * _2675));
                float _5603 = _5598 * (1.0 + (0.072488211095333099365234375 * _2675));
                float _5679 = 1.0 - _5468;
                float _5636 = dot(_2639, _4930) - (_5468 * _5464);
                float _5700 = 1.0 - _5464;
                _5672 = (((_5594 * _5598) * (1.0 + (_2675 * ((_5636 > 0.0) ? (_5636 / fast::max(fast::max(_5468, _5464), 9.9999999747524270787835121154785e-07)) : _5636)))) + ((((((_5594 * _5594) * _5603) / fast::max(float3(1.0) - (_5594 * (1.0 - _5603)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_5598 * (1.0 + ((_2675 * _5679) * (0.057108528912067413330078125 + (_5679 * (0.4918818771839141845703125 + (_5679 * ((-0.332181453704833984375) + (_5679 * 0.071442998945713043212890625))))))))))) * (1.0 - (_5598 * (1.0 + ((_2675 * _5700) * (0.057108528912067413330078125 + (_5700 * (0.4918818771839141845703125 + (_5700 * ((-0.332181453704833984375) + (_5700 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _5603, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _2986 = _6578 + (((((((float3(1.0) - _2778) * _5672) + (((_2717 + ((float3(1.0) - _2717) * powr(1.0 - fast::clamp(dot(_2639, _5481), 0.0, 1.0), 5.0))) * ((_5491 / ((3.1415927410125732421875 * _5501) * _5501)) * (0.5 / fast::max((_5464 * sqrt(((_5468 * _5468) * (1.0 - _5491)) + _5491)) + (_5468 * sqrt(((_5464 * _5464) * (1.0 - _5491)) + _5491)), 9.9999999747524270787835121154785e-07)))) * _2751)) * _5464) * _321.lamp_color_intensity[_6529].xyz) * _321.lamp_color_intensity[_6529].w) * _6643);
            if (_2678 > 0.0)
            {
                float _5742 = fast::clamp(dot(_6396, _4930), 0.0, 1.0);
                float _5746 = fast::max(dot(_6396, _2639), 9.9999997473787516355514526367188e-05);
                float3 _5759 = (_2639 + _4930) * rsqrt(fast::max(dot(_2639 + _4930, _2639 + _4930), 9.9999999392252902907785028219223e-09));
                float _5763 = fast::clamp(dot(_6396, _5759), 0.0, 1.0);
                float _5766 = _2681 * _2681;
                float _5769 = _5766 * _5766;
                float _5779 = (1.0 - (_5763 * _5763)) + ((_5763 * _5763) * _5769);
                _6754 = _6603 + ((((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_2639, _5759), 0.0, 1.0), 5.0))) * ((_5769 / ((3.1415927410125732421875 * _5779) * _5779)) * (0.5 / fast::max((_5742 * sqrt(((_5746 * _5746) * (1.0 - _5769)) + _5769)) + (_5746 * sqrt(((_5742 * _5742) * (1.0 - _5769)) + _5769)), 9.9999999747524270787835121154785e-07)))) * _5742) * _321.lamp_color_intensity[_6529].xyz) * _321.lamp_color_intensity[_6529].w) * _6643);
            }
            else
            {
                _6754 = _6603;
            }
        }
        _6601 = _6603;
        _6575 = _6578;
    }
    else
    {
        _6601 = _6602;
        _6575 = _2922;
    }
    float3 _3033 = select(float3(_6477), float3(_6477) / fast::max(float3(1.0) - (fast::clamp(_2728, float3(0.0), float3(1.0)) * (1.0 - _6477)), float3(9.9999997473787516355514526367188e-06)), bool3(_336.features.x > 0.0));
    float _3046 = fast::clamp((powr(fast::max(_2643 + _6477, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _2675) - 1.0)) - 1.0) + _6477, 0.0, 1.0);
    float3 _3050 = reflect(-_2639, _6394);
    float3 _6006 = _2717 + ((float3(1.0) - _2717) * powr(1.0 - fast::clamp(_2643, 0.0, 1.0), 5.0));
    float3 _2455 = _6006;
    float3 _6579;
    float3 _6580;
    float3 _6581;
    if ((_321.flags & 16u) != 0u)
    {
        float3 _6153;
        float3 _3071 = env_tex.sample(env_samp, _3050, level(_2675 * _321.max_lod)).xyz * _321.ibl_strength;
        float3 _2460 = _6545;
        float3 _6095 = ((((_321.sh[0].xyz * 0.2820949852466583251953125) + ((((_321.sh[1].xyz * _2460.y) + (_321.sh[2].xyz * _2460.z)) + (_321.sh[3].xyz * _2460.x)) * 0.48860299587249755859375)) + (((((_321.sh[4].xyz * _2460.x) * _2460.y) + ((_321.sh[5].xyz * _2460.y) * _2460.z)) + ((_321.sh[7].xyz * _2460.x) * _2460.z)) * 1.09254801273345947265625)) + ((_321.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2460.z) * _2460.z) - 1.0))) + ((_321.sh[8].xyz * 0.546274006366729736328125) * ((_2460.x * _2460.x) - (_2460.y * _2460.y)));
        float3 _3078 = (fast::max(float3(0.0), _6095) * _321.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _6117 = fast::clamp(_2728, float3(0.0), float3(1.0));
            float _6121 = 1.0 / (1.0 + (0.2877933979034423828125 * _2675));
            float _6126 = _6121 * (1.0 + (0.072488211095333099365234375 * _2675));
            float _6202 = 1.0 - _2643;
            float _6218 = _6121 * (1.0 + ((_2675 * _6202) * (0.057108528912067413330078125 + (_6202 * (0.4918818771839141845703125 + (_6202 * ((-0.332181453704833984375) + (_6202 * 0.071442998945713043212890625))))))));
            _6153 = (_6117 * _6218) + ((((_6117 * _6117) * _6126) / fast::max(float3(1.0) - (_6117 * (1.0 - _6126)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _6218));
            break;
        } while(false);
        _6581 = _3071;
        _6580 = _3078;
        _6579 = (((_3078 * _6153) * (float3(1.0) - _2778)) * _3033) + (((_3071 * _2759) + (_3078 * fast::max(float3(0.0), _2778 - _2759))) * _3046);
    }
    else
    {
        float3 _2468 = _3050;
        float3 _6253 = mix(_321.hemi_ground.xyz, _321.hemi_sky.xyz, float3((_2468.y * 0.5) + 0.5));
        float3 _2469 = _6545;
        float3 _6267 = mix(_321.hemi_ground.xyz, _321.hemi_sky.xyz, float3((_2469.y * 0.5) + 0.5));
        _6581 = _6253;
        _6580 = _6267;
        _6579 = ((_6267 * _2728) * _3033) + (((_6253 * (0.25 * _2654)) * _6006) * _3046);
    }
    float3 _6582;
    float _6583;
    if (_2646)
    {
        float _3138 = fast::clamp(_2357.w, 0.0, 1.0);
        float _3146 = _2455.x + ((1.0 - _2455.x) * _3138);
        _6583 = _3146;
        _6582 = ((_6575 + (_6581 * _6006)) + (((_6580 * _2526.xyz) * _3138) * (float3(1.0) - _6006))) / float3(_3146);
    }
    else
    {
        _6583 = (_1291.alpha_mode == 2u) ? fast::clamp(_2357.w, 0.0, 1.0) : 1.0;
        _6582 = _6575 + _6579;
    }
    float3 _6604;
    float _6605;
    float _6607;
    if (_2710 > 0.0)
    {
        float3 _3178 = ((float3(1.0) - _2778) * _2710) * _2526.xyz;
        float3 _2475 = _3178;
        float _3186 = fast::min(_2475.x, fast::min(_2475.y, _2475.z));
        float _3190 = fast::max(1.0 - _3186, 0.001000000047497451305389404296875);
        _6607 = _6583;
        _6605 = _3190;
        _6604 = ((_6582 + ((_3178 - float3(_3186)) * _6580)) + _2575) / float3(_3190);
    }
    else
    {
        _6607 = 1.0;
        _6605 = _6583;
        _6604 = _6582 + _2575;
    }
    float _6609;
    float3 _6611;
    if (_2678 > 0.0)
    {
        float _3215 = fast::clamp(dot(_6396, _2639), 0.0, 1.0);
        float2 _2478 = float2(dfg_tex.sample(dfg_samp, float2(_2681, _3215), level(0.0)).xy);
        float _3231 = (0.039999999105930328369140625 * _2478.x) + _2478.y;
        float3 _3235 = reflect(-_2639, _6396);
        float3 _2482 = _3235;
        float3 _3278 = (_6601 + ((select(mix(_321.hemi_ground.xyz, _321.hemi_sky.xyz, float3((_2482.y * 0.5) + 0.5)), env_tex.sample(env_samp, _3235, level(_2681 * _321.max_lod)).xyz * _321.ibl_strength, bool3((_321.flags & 16u) != 0u)) * _3231) * fast::clamp((powr(fast::max(_3215 + _6477, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _2681) - 1.0)) - 1.0) + _6477, 0.0, 1.0))) * _2678;
        float _3282 = 1.0 - (_2678 * _3231);
        float _6610;
        float3 _6612;
        if (_2646 || (_2710 > 0.0))
        {
            float _3292 = 1.0 - ((1.0 - _6605) * _3282);
            _6612 = (((_6604 * _6605) * _3282) + _3278) / float3(_3292);
            _6610 = _3292;
        }
        else
        {
            _6612 = (_6604 * _3282) + _3278;
            _6610 = _6605;
        }
        _6611 = _6612;
        _6609 = _6610;
    }
    else
    {
        _6611 = _6604;
        _6609 = _6605;
    }
    float3 _2487 = _2637;
    float3 _6613;
    if (((_321.flags & 1u) != 0u) && (_321.fog_color_density.w > 0.0))
    {
        float _6300 = fast::max(_336.forward_falloff.w, 0.0);
        float _6306 = fast::clamp((-_2487.y) * _6300, -40.0, 40.0);
        _6613 = mix((_321.fog_color_density.xyz + (((_321.sun_color.xyz * _321.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2639, _321.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _6611, float3(exp(((-(_321.fog_color_density.w * exp(fast::clamp((_336.right_base.w - _321.camera_pos.y) * _6300, -40.0, 40.0)))) * length(_2637)) * ((abs(_6306) < 0.001000000047497451305389404296875) ? (1.0 - (_6306 * 0.5)) : ((1.0 - exp(-_6306)) / _6306)))));
    }
    else
    {
        _6613 = _6611;
    }
    out._entryPointOutput = float4(_6613, _6609 * _6607);
    return out;
}
