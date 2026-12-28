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
    float4 style_art;
    float4 style_face;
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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _1748 [[buffer(0)]], constant PbrSceneUniform& _220 [[buffer(1)]], constant CascadeUniform& _235 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> illumination_tex [[texture(8)]], texture2d<float> face_sdf [[texture(9)]], texture2d<float> contact_tex [[texture(10)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler illumination_samp [[sampler(8)]], sampler face_samp [[sampler(9)]], sampler contact_samp [[sampler(10)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _2395 = in.v_uv * _1748.uv_transform.zw;
    float2 _2350 = _2395;
    float2 _2413 = (_1748.uv_transform.xy + (_2395 * _1748.uv_rot.x)) + (float2(_2350.y, -_2350.x) * _1748.uv_rot.y);
    float2 _2351 = _2413;
    float4 _2418 = albedo_tex.sample(albedo_samp, _2413);
    float4 _2424 = (_2418 * _1748.base_color_factor) * in.v_tint;
    float4 _2352 = _2424;
    float3 _2427 = dfdx(in.v_world_pos);
    float3 _2430 = dfdy(in.v_world_pos);
    float3 _2355 = orm_tex.sample(orm_samp, _2413).xyz;
    float3 _2356 = (normal_tex.sample(normal_samp, _2413).xyz * 2.0) - float3(1.0);
    float4 _2450 = emissive_tex.sample(emissive_samp, _2413);
    float3 _2458 = (_2450.xyz * _1748.emissive_factor_strength.xyz) * _1748.emissive_factor_strength.w;
    float4 _5686;
    if (_1748.style_face.w > 0.5)
    {
        _5686 = illumination_tex.sample(illumination_samp, _2413);
    }
    else
    {
        _5686 = float4(1.0, 0.5, 1.0, 0.0);
    }
    float _5688;
    if (_1748.style_face.x >= 0.0)
    {
        float4 _2489 = face_sdf.sample(face_samp, float2((_1748.style_face.y > 0.5) ? (1.0 - _2351.x) : _2351.x, _2351.y));
        float _2490 = _2489.x;
        float _2496 = fast::max(0.5 * fwidth(_2490), _1748.style_face.z);
        _5688 = smoothstep(_1748.style_face.x - _2496, _1748.style_face.x + _2496, _2490);
    }
    else
    {
        _5688 = -1.0;
    }
    if ((_1748.alpha_mode == 1u) && (_2352.w < _1748.alpha_cutoff))
    {
        discard_fragment();
    }
    float3 _2614 = in.v_world_normal * rsqrt(fast::max(dot(in.v_world_normal, in.v_world_normal), 1.000000016862383526387164645044e-16));
    float3 _2526 = in.v_world_tangent.xyz - (_2614 * dot(_2614, in.v_world_tangent.xyz));
    float3 _2623 = _2526 * rsqrt(fast::max(dot(_2526, _2526), 1.000000016862383526387164645044e-16));
    float3 _2550 = (((_2623 * _2356.x) + ((cross(_2614, _2623) * in.v_world_tangent.w) * _2356.y)) * _1748.normal_scale) + (_2614 * _2356.z);
    float3 _2632 = _2550 * rsqrt(fast::max(dot(_2550, _2550), 1.000000016862383526387164645044e-16));
    float3 _5682;
    float3 _5683;
    if (!gl_FrontFacing)
    {
        _5683 = -_2632;
        _5682 = -_2614;
    }
    else
    {
        _5683 = _2632;
        _5682 = _2614;
    }
    float _2565 = fast::clamp(_2355.z * _1748.metallic_factor, 0.0, 1.0);
    float _2571 = fast::clamp(_2355.y * _1748.roughness_factor, 0.04500000178813934326171875, 1.0);
    float _2577 = mix(1.0, _2355.x, fast::clamp(_1748.occlusion_strength, 0.0, 1.0));
    float3 _2587 = _2424.xyz;
    float4 _5836;
    do
    {
        int _2698 = int(_1748.style_art.x);
        float3 _5689;
        do
        {
            if (_2698 == 9)
            {
                float3 _2914 = cross(_2427, _2430);
                float3 _2944 = _2914 * rsqrt(fast::max(dot(_2914, _2914), 1.000000016862383526387164645044e-16));
                _5689 = select(_2944, -_2944, bool3(dot(_2944, _5682) < 0.0));
                break;
            }
            float3 _2932 = mix(_5682, _5683, float3((_2698 == 8) ? 0.3400000035762786865234375 : 0.12999999523162841796875));
            _5689 = _2932 * rsqrt(fast::max(dot(_2932, _2932), 1.000000016862383526387164645044e-16));
            break;
        } while(false);
        float3 _2709 = _220.camera_pos.xyz - in.v_world_pos;
        float3 _2720 = select(_2709 * rsqrt(fast::max(dot(_2709, _2709), 1.000000016862383526387164645044e-16)), -_235.forward_falloff.xyz, bool3(_1748.style_art.w > 0.5));
        if (_1748.shading_mode == 0u)
        {
            float3 _2725 = _2587 + _2458;
            float3 _2645 = _2709;
            float3 _5835;
            if (((_220.flags & 1u) != 0u) && (_220.fog_color_density.w > 0.0))
            {
                float _2981 = fast::max(_235.forward_falloff.w, 0.0);
                float _2987 = fast::clamp((-_2645.y) * _2981, -40.0, 40.0);
                _5835 = mix((_220.fog_color_density.xyz + (((_220.sun_color.xyz * _220.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2720, _220.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _2725, float3(exp(((-(_220.fog_color_density.w * exp(fast::clamp((_235.right_base.w - _220.camera_pos.y) * _2981, -40.0, 40.0)))) * length(_2709)) * ((abs(_2987) < 0.001000000047497451305389404296875) ? (1.0 - (_2987 * 0.5)) : ((1.0 - exp(-_2987)) / _2987)))));
            }
            else
            {
                _5835 = _2725;
            }
            _5836 = float4(_5835, 1.0);
            break;
        }
        float _5747;
        if ((_220.flags & 4u) != 0u)
        {
            _5747 = _2577 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _220.inv_screen), level(0.0)).w, fast::clamp(_220.ao_strength, 0.0, 1.0));
        }
        else
        {
            _5747 = _2577;
        }
        float _3057 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _5741;
        do
        {
            float _3093 = dot(in.v_world_pos - _220.camera_pos.xyz, _235.forward_falloff.xyz);
            if (_3093 >= _235.splits.w)
            {
                _5741 = 1.0;
                break;
            }
            int _3114 = (_3093 > _235.splits.z) ? 3 : ((_3093 > _235.splits.y) ? 2 : int(_3093 > _235.splits.x));
            float4x4 _3065 = transpose(_235.cascade_vp[_3114]);
            float _5709;
            do
            {
                float _3211 = (_3114 < 0) ? _220.shadow_texel_bias.z : _220.shadow_texel_bias.x;
                float _5691;
                if (_3114 < 0)
                {
                    float _3223 = fast::max(_220.lamp_dir_outer[_220.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _5691 = (((fast::max(0.0, (_235.cascade_vp[_3114] * float4(in.v_world_pos, 1.0)).w) * _3211) * 2.0) * sqrt(fast::clamp(1.0 - (_3223 * _3223), 0.0, 1.0))) / _3223;
                }
                else
                {
                    _5691 = _235.world_texel[max(0, _3114)];
                }
                float4 _3270 = _235.cascade_vp[_3114] * float4(in.v_world_pos + (_5682 * ((_5691 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5682, _220.sun_dir_and_intensity.xyz) * dot(_5682, _220.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _3173 = _3270;
                if (_3173.w <= 0.0)
                {
                    _5709 = 1.0;
                    break;
                }
                float3 _3281 = _3270.xyz / float3(_3173.w);
                float3 _3174 = _3281;
                float2 _3286 = (_3281.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_3286 < float2(0.0)) || any(_3286 > float2(1.0))) || (_3174.z < 0.0)) || (_3174.z > 1.0))
                {
                    _5709 = 1.0;
                    break;
                }
                float4 _3310 = _235.cascade_vp[_3114] * float4(_2427, 0.0);
                float4 _3176 = _3310;
                float4 _3317 = _235.cascade_vp[_3114] * float4(_2430, 0.0);
                float4 _3177 = _3317;
                float3 _3178 = (_3310.xyz - (_3281 * _3176.w)) * float3(0.5, -0.5, 1.0);
                float3 _3179 = (_3317.xyz - (_3281 * _3177.w)) * float3(0.5, -0.5, 1.0);
                float _3344 = (_3178.x * _3179.y) - (_3178.y * _3179.x);
                float2 _3376 = select(fast::clamp(float2((_3178.z * _3179.y) - (_3178.y * _3179.z), (_3178.x * _3179.z) - (_3178.z * _3179.x)) / float2(_3344), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3344) < 9.9999999600419720025001879548654e-13));
                float _3393 = (_3174.z - ((_3114 < 0) ? _220.shadow_texel_bias.w : _220.shadow_texel_bias.y)) - dot(abs(_3376), float2(_3211) * 0.550000011920928955078125);
                float _5698;
                if ((_235.up_pcss.w > 0.0) && (_3114 <= 0))
                {
                    float _5693;
                    float _5694;
                    _5694 = 0.0;
                    _5693 = 0.0;
                    float _5837;
                    float _5838;
                    for (int _5692 = 0; _5692 < 16; _5694 = _5838, _5693 = _5837, _5692++)
                    {
                        float _3522 = (float(_5692) * 2.3999631404876708984375) + _3057;
                        float2 _3411 = (float2(cos(_3522), sin(_3522)) * sqrt((float(_5692) + 0.5) * 0.0625)) * (6.0 * _3211);
                        float2 _3414 = _3286 + _3411;
                        float _5704;
                        do
                        {
                            if (_3114 < 0)
                            {
                                _5704 = spot_depth.sample(spot_samp, _3414, level(0.0)).x;
                                break;
                            }
                            float3 _3557 = float3(_3414, float(_3114));
                            _5704 = sun_depth.sample(sun_samp, _3557.xy, uint(rint(_3557.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_5704 < (_3393 + dot(_3376, _3411)))
                        {
                            _5838 = _5694 + ((_3114 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5704 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _220.lamp_pos_radius[min(5u, _220.shadow_lamp)].w)))))) : _5704);
                            _5837 = _5693 + 1.0;
                        }
                        else
                        {
                            _5838 = _5694;
                            _5837 = _5693;
                        }
                    }
                    float _5699;
                    if (_5693 > 0.0)
                    {
                        float _3456 = _5694 / _5693;
                        _5699 = fast::clamp(0.800000011920928955078125 + (((_3114 < 0) ? ((_3173.w - _3456) / fast::max(_3456, 0.1500000059604644775390625)) : ((_3174.z - _3456) / length(_3065[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _5699 = 1.7000000476837158203125;
                    }
                    _5698 = _5699;
                }
                else
                {
                    _5698 = 1.7000000476837158203125;
                }
                float _5696;
                _5696 = 0.0;
                float _3506;
                for (int _5695 = 0; _5695 < 16; _5696 = _3506, _5695++)
                {
                    float _3569 = (float(_5695) * 2.3999631404876708984375) + _3057;
                    float2 _3493 = (float2(cos(_3569), sin(_3569)) * sqrt((float(_5695) + 0.5) * 0.0625)) * (_3211 * _5698);
                    float2 _3501 = _3286 + _3493;
                    float _5701;
                    do
                    {
                        if (_3114 < 0)
                        {
                            _5701 = spot_depth.sample(spot_samp, _3501, level(0.0)).x;
                            break;
                        }
                        float3 _3604 = float3(_3501, float(_3114));
                        _5701 = sun_depth.sample(sun_samp, _3604.xy, uint(rint(_3604.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3506 = _5696 + step(_3393 + dot(_3376, _3493), _5701);
                }
                _5709 = _5696 * 0.0625;
                break;
            } while(false);
            float _3137 = smoothstep(_235.splits[_3114] * 0.89999997615814208984375, _235.splits[_3114], _3093);
            float _5740;
            if (_3137 > 0.0)
            {
                float _5739;
                if (_3114 < 3)
                {
                    int _3145 = _3114 + 1;
                    int _3147 = _3114 + 1;
                    float4x4 _3075 = transpose(_235.cascade_vp[_3147]);
                    float _5728;
                    do
                    {
                        float _3654 = (_3145 < 0) ? _220.shadow_texel_bias.z : _220.shadow_texel_bias.x;
                        float _5710;
                        if (_3145 < 0)
                        {
                            float _3666 = fast::max(_220.lamp_dir_outer[_220.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _5710 = (((fast::max(0.0, (_235.cascade_vp[_3147] * float4(in.v_world_pos, 1.0)).w) * _3654) * 2.0) * sqrt(fast::clamp(1.0 - (_3666 * _3666), 0.0, 1.0))) / _3666;
                        }
                        else
                        {
                            _5710 = _235.world_texel[max(0, _3145)];
                        }
                        float4 _3713 = _235.cascade_vp[_3147] * float4(in.v_world_pos + (_5682 * ((_5710 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5682, _220.sun_dir_and_intensity.xyz) * dot(_5682, _220.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3616 = _3713;
                        if (_3616.w <= 0.0)
                        {
                            _5728 = 1.0;
                            break;
                        }
                        float3 _3724 = _3713.xyz / float3(_3616.w);
                        float3 _3617 = _3724;
                        float2 _3729 = (_3724.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3729 < float2(0.0)) || any(_3729 > float2(1.0))) || (_3617.z < 0.0)) || (_3617.z > 1.0))
                        {
                            _5728 = 1.0;
                            break;
                        }
                        float4 _3753 = _235.cascade_vp[_3147] * float4(_2427, 0.0);
                        float4 _3619 = _3753;
                        float4 _3760 = _235.cascade_vp[_3147] * float4(_2430, 0.0);
                        float4 _3620 = _3760;
                        float3 _3621 = (_3753.xyz - (_3724 * _3619.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3622 = (_3760.xyz - (_3724 * _3620.w)) * float3(0.5, -0.5, 1.0);
                        float _3787 = (_3621.x * _3622.y) - (_3621.y * _3622.x);
                        float2 _3819 = select(fast::clamp(float2((_3621.z * _3622.y) - (_3621.y * _3622.z), (_3621.x * _3622.z) - (_3621.z * _3622.x)) / float2(_3787), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3787) < 9.9999999600419720025001879548654e-13));
                        float _3836 = (_3617.z - ((_3145 < 0) ? _220.shadow_texel_bias.w : _220.shadow_texel_bias.y)) - dot(abs(_3819), float2(_3654) * 0.550000011920928955078125);
                        float _5717;
                        if ((_235.up_pcss.w > 0.0) && (_3145 <= 0))
                        {
                            float _5712;
                            float _5713;
                            _5713 = 0.0;
                            _5712 = 0.0;
                            float _5842;
                            float _5843;
                            for (int _5711 = 0; _5711 < 16; _5713 = _5843, _5712 = _5842, _5711++)
                            {
                                float _3965 = (float(_5711) * 2.3999631404876708984375) + _3057;
                                float2 _3854 = (float2(cos(_3965), sin(_3965)) * sqrt((float(_5711) + 0.5) * 0.0625)) * (6.0 * _3654);
                                float2 _3857 = _3729 + _3854;
                                float _5723;
                                do
                                {
                                    if (_3145 < 0)
                                    {
                                        _5723 = spot_depth.sample(spot_samp, _3857, level(0.0)).x;
                                        break;
                                    }
                                    float3 _4000 = float3(_3857, float(_3145));
                                    _5723 = sun_depth.sample(sun_samp, _4000.xy, uint(rint(_4000.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5723 < (_3836 + dot(_3819, _3854)))
                                {
                                    _5843 = _5713 + ((_3145 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5723 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _220.lamp_pos_radius[min(5u, _220.shadow_lamp)].w)))))) : _5723);
                                    _5842 = _5712 + 1.0;
                                }
                                else
                                {
                                    _5843 = _5713;
                                    _5842 = _5712;
                                }
                            }
                            float _5718;
                            if (_5712 > 0.0)
                            {
                                float _3899 = _5713 / _5712;
                                _5718 = fast::clamp(0.800000011920928955078125 + (((_3145 < 0) ? ((_3616.w - _3899) / fast::max(_3899, 0.1500000059604644775390625)) : ((_3617.z - _3899) / length(_3075[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5718 = 1.7000000476837158203125;
                            }
                            _5717 = _5718;
                        }
                        else
                        {
                            _5717 = 1.7000000476837158203125;
                        }
                        float _5715;
                        _5715 = 0.0;
                        float _3949;
                        for (int _5714 = 0; _5714 < 16; _5715 = _3949, _5714++)
                        {
                            float _4012 = (float(_5714) * 2.3999631404876708984375) + _3057;
                            float2 _3936 = (float2(cos(_4012), sin(_4012)) * sqrt((float(_5714) + 0.5) * 0.0625)) * (_3654 * _5717);
                            float2 _3944 = _3729 + _3936;
                            float _5720;
                            do
                            {
                                if (_3145 < 0)
                                {
                                    _5720 = spot_depth.sample(spot_samp, _3944, level(0.0)).x;
                                    break;
                                }
                                float3 _4047 = float3(_3944, float(_3145));
                                _5720 = sun_depth.sample(sun_samp, _4047.xy, uint(rint(_4047.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _3949 = _5715 + step(_3836 + dot(_3819, _3936), _5720);
                        }
                        _5728 = _5715 * 0.0625;
                        break;
                    } while(false);
                    _5739 = _5728;
                }
                else
                {
                    _5739 = 1.0;
                }
                _5740 = mix(_5709, _5739, _3137);
            }
            else
            {
                _5740 = _5709;
            }
            _5741 = _5740;
            break;
        } while(false);
        float _2773 = ((_220.flags & 2u) != 0u) ? _5741 : 1.0;
        float _5771;
        if ((_220.flags & 32u) != 0u)
        {
            _5771 = _2773 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _220.inv_screen), level(0.0)).x;
        }
        else
        {
            _5771 = _2773;
        }
        float3 _5776;
        if ((_220.flags & 8u) != 0u)
        {
            float3 _5777;
            _5777 = float3(0.0);
            float3 _2832;
            for (uint _5742 = 0u; _5742 < min(6u, _220.lamp_count); _5777 = _2832, _5742++)
            {
                float3 _4075 = _220.lamp_pos_radius[_5742].xyz - in.v_world_pos;
                float _4079 = fast::max(dot(_4075, _4075), 9.9999999747524270787835121154785e-07);
                float3 _4083 = _4075 * rsqrt(_4079);
                float _4092 = _4079 / fast::max(_220.lamp_pos_radius[_5742].w * _220.lamp_pos_radius[_5742].w, 9.9999999747524270787835121154785e-07);
                float _4097 = fast::clamp(1.0 - (_4092 * _4092), 0.0, 1.0);
                float _4103 = (_4097 * _4097) / fast::max(_4079, 0.00999999977648258209228515625);
                float _5811;
                if (_220.lamp_inner_spot[_5742].y > 0.5)
                {
                    float _4129 = _4103 * smoothstep(_220.lamp_dir_outer[_5742].w, fast::max(_220.lamp_dir_outer[_5742].w + 9.9999997473787516355514526367188e-06, _220.lamp_inner_spot[_5742].x), dot(-_4083, _220.lamp_dir_outer[_5742].xyz));
                    float _5812;
                    if (_5742 == _220.shadow_lamp)
                    {
                        float _5801;
                        do
                        {
                            float _4206 = fast::max(_220.lamp_dir_outer[_220.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _4253 = _220.spot_light_vp * float4(in.v_world_pos + (_5682 * ((((((fast::max(0.0, (_220.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _220.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_4206 * _4206), 0.0, 1.0))) / _4206) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5682, _4083) * dot(_5682, _4083)), 0.0, 1.0)))), 1.0);
                            float4 _4156 = _4253;
                            if (_4156.w <= 0.0)
                            {
                                _5801 = 1.0;
                                break;
                            }
                            float3 _4264 = _4253.xyz / float3(_4156.w);
                            float3 _4157 = _4264;
                            float2 _4269 = (_4264.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_4269 < float2(0.0)) || any(_4269 > float2(1.0))) || (_4157.z < 0.0)) || (_4157.z > 1.0))
                            {
                                _5801 = 1.0;
                                break;
                            }
                            float4 _4293 = _220.spot_light_vp * float4(_2427, 0.0);
                            float4 _4159 = _4293;
                            float4 _4300 = _220.spot_light_vp * float4(_2430, 0.0);
                            float4 _4160 = _4300;
                            float3 _4161 = (_4293.xyz - (_4264 * _4159.w)) * float3(0.5, -0.5, 1.0);
                            float3 _4162 = (_4300.xyz - (_4264 * _4160.w)) * float3(0.5, -0.5, 1.0);
                            float _4327 = (_4161.x * _4162.y) - (_4161.y * _4162.x);
                            float2 _4359 = select(fast::clamp(float2((_4161.z * _4162.y) - (_4161.y * _4162.z), (_4161.x * _4162.z) - (_4161.z * _4162.x)) / float2(_4327), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4327) < 9.9999999600419720025001879548654e-13));
                            float _4376 = (_4157.z - _220.shadow_texel_bias.w) - dot(abs(_4359), float2(_220.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _5790;
                            if (_235.up_pcss.w > 0.0)
                            {
                                float _5785;
                                float _5786;
                                _5786 = 0.0;
                                _5785 = 0.0;
                                float _5869;
                                float _5870;
                                for (int _5784 = 0; _5784 < 16; _5786 = _5870, _5785 = _5869, _5784++)
                                {
                                    float _4530;
                                    float _4505 = (float(_5784) * 2.3999631404876708984375) + _3057;
                                    float2 _4394 = (float2(cos(_4505), sin(_4505)) * sqrt((float(_5784) + 0.5) * 0.0625)) * (6.0 * _220.shadow_texel_bias.z);
                                    do
                                    {
                                        _4530 = spot_depth.sample(spot_samp, (_4269 + _4394), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_4530 < (_4376 + dot(_4359, _4394)))
                                    {
                                        _5870 = _5786 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4530 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _220.lamp_pos_radius[min(5u, _220.shadow_lamp)].w))))));
                                        _5869 = _5785 + 1.0;
                                    }
                                    else
                                    {
                                        _5870 = _5786;
                                        _5869 = _5785;
                                    }
                                }
                                float _5791;
                                if (_5785 > 0.0)
                                {
                                    float _4439 = _5786 / _5785;
                                    _5791 = fast::clamp(0.800000011920928955078125 + (((_4156.w - _4439) / fast::max(_4439, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _5791 = 1.7000000476837158203125;
                                }
                                _5790 = _5791;
                            }
                            else
                            {
                                _5790 = 1.7000000476837158203125;
                            }
                            float _5788;
                            _5788 = 0.0;
                            float _4489;
                            for (int _5787 = 0; _5787 < 16; _5788 = _4489, _5787++)
                            {
                                float _4577;
                                float _4552 = (float(_5787) * 2.3999631404876708984375) + _3057;
                                float2 _4476 = (float2(cos(_4552), sin(_4552)) * sqrt((float(_5787) + 0.5) * 0.0625)) * (_220.shadow_texel_bias.z * _5790);
                                do
                                {
                                    _4577 = spot_depth.sample(spot_samp, (_4269 + _4476), level(0.0)).x;
                                    break;
                                } while(false);
                                _4489 = _5788 + step(_4376 + dot(_4359, _4476), _4577);
                            }
                            _5801 = _5788 * 0.0625;
                            break;
                        } while(false);
                        _5812 = _4129 * _5801;
                    }
                    else
                    {
                        _5812 = _4129;
                    }
                    _5811 = _5812;
                }
                else
                {
                    _5811 = _4103;
                }
                _2832 = _5777 + (((_220.lamp_color_intensity[_5742].xyz * _220.lamp_color_intensity[_5742].w) * _5811) * fast::clamp(0.1500000059604644775390625 + dot(_5689, _4083), 0.0, 1.0));
            }
            _5776 = _5777;
        }
        else
        {
            _5776 = float3(0.0);
        }
        float3 _2841 = reflect(-_2720, _5689);
        float3 _2670 = _5689;
        float3 _2672 = _2841;
        float3 _5773;
        float3 _5774;
        if ((_220.flags & 16u) != 0u)
        {
            float3 _2673 = _5689;
            float3 _4708 = ((((_220.sh[0].xyz * 0.2820949852466583251953125) + ((((_220.sh[1].xyz * _2673.y) + (_220.sh[2].xyz * _2673.z)) + (_220.sh[3].xyz * _2673.x)) * 0.48860299587249755859375)) + (((((_220.sh[4].xyz * _2673.x) * _2673.y) + ((_220.sh[5].xyz * _2673.y) * _2673.z)) + ((_220.sh[7].xyz * _2673.x) * _2673.z)) * 1.09254801273345947265625)) + ((_220.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2673.z) * _2673.z) - 1.0))) + ((_220.sh[8].xyz * 0.546274006366729736328125) * ((_2673.x * _2673.x) - (_2673.y * _2673.y)));
            _5774 = env_tex.sample(env_samp, _2841, level(_2571 * _220.max_lod)).xyz * _220.ibl_strength;
            _5773 = (fast::max(float3(0.0), _4708) * _220.ibl_strength) * float3(0.3183098733425140380859375);
        }
        else
        {
            _5774 = mix(_220.hemi_ground.xyz, _220.hemi_sky.xyz, float3((_2672.y * 0.5) + 0.5));
            _5773 = mix(_220.hemi_ground.xyz, _220.hemi_sky.xyz, float3((_2670.y * 0.5) + 0.5));
        }
        float4 _2675 = _1748.style_art;
        float3 _2677 = _5689;
        float4 _2687 = _5686;
        int _4776 = int(_2675.x);
        float _4782 = fast::max(0.0, _220.sun_dir_and_intensity.w);
        float3 _4793 = mix(float3(1.0), _220.sun_color.xyz, float3(0.670000016689300537109375)) * ((1.35000002384185791015625 * _4782) / (_4782 + 1.35000002384185791015625));
        float _4796 = dot(_5689, _220.sun_dir_and_intensity.xyz);
        float _4800 = fast::clamp(dot(_5689, _2720), 0.0, 1.0);
        float3 _4804 = _220.sun_dir_and_intensity.xyz + _2720;
        float _4807 = fast::clamp(dot(_5689, _4804 * rsqrt(fast::max(dot(_4804, _4804), 1.000000016862383526387164645044e-16))), 0.0, 1.0);
        float _4812 = fast::clamp(0.5 + (0.5 * _2677.y), 0.0, 1.0);
        float3 _4816 = fast::min(_5773, float3(1.2000000476837158203125)) * _2587;
        float3 _4818 = fast::max(float3(0.0), _2587);
        float3 _4720 = _4818;
        float3 _4823 = mix(float3(0.63999998569488525390625, 0.810000002384185791015625, 1.0), float3(1.0, 0.86000001430511474609375, 0.560000002384185791015625), float3(fast::clamp(_4796 + 0.119999997317790985107421875, 0.0, 1.0)));
        float3 _5778;
        if (_4776 == 1)
        {
            float _4833 = (_2687.y - 0.5) * 1.25;
            float _4841 = ((_5688 >= 0.0) ? _5688 : smoothstep(_4833 + 0.096999995410442352294921875, _4833 + 0.16299998760223388671875, _4796)) * smoothstep(0.329999983310699462890625, 0.689999997615814208984375, _5771);
            float _4872 = mix(0.986999988555908203125, 0.89999997615814208984375, _2571);
            _5778 = mix(((((mix((_4818 * float3(0.4000000059604644775390625, 0.36000001430511474609375, 0.569999992847442626953125)) + float3(0.01400000043213367462158203125, 0.01400000043213367462158203125, 0.03599999845027923583984375), _4818 * (float3(0.2800000011920928955078125, 0.2599999904632568359375, 0.310000002384185791015625) + _4793), float3(_4841)) + (_4816 * 0.119999997317790985107421875)) * mix(0.4600000083446502685546875, 1.0, _5747)) + ((float3(1.0, 0.319999992847442626953125, 0.1599999964237213134765625) * _4818) * ((0.300000011920928955078125 * _4841) * (1.0 - _4841)))) + (((((_4793 * (smoothstep(_4872 - 0.006000000052154064178466796875, _4872 + 0.006000000052154064178466796875, _4807) * (1.0 - (_2571 * 0.87999999523162841796875)))) * _2687.x) * (0.23999999463558197021484375 + (0.64999997615814208984375 * _2565))) + (((_4823 * smoothstep(0.624000012874603271484375, 0.696000039577484130859375, 1.0 - _4800)) * (0.23999999463558197021484375 + (0.1599999964237213134765625 * _4812))) * _2687.z)) * _4841)) + ((fast::min(_5774, float3(1.39999997615814208984375)) * (_2565 * 0.3400000035762786865234375)) * (float3(0.180000007152557373046875) + _4818)), float3(0.010999999940395355224609375, 0.006000000052154064178466796875, 0.02199999988079071044921875), float3(_2687.w));
        }
        else
        {
            float3 _5779;
            if (_4776 == 2)
            {
                float _4933 = ((_4796 * 0.5) + 0.5) * (0.439999997615814208984375 + (0.560000002384185791015625 * _5771));
                float _5202 = smoothstep(0.70500004291534423828125, 0.75499999523162841796875, _4933);
                _5779 = ((((_4818 * (float3(0.37000000476837158203125, 0.319999992847442626953125, 0.449999988079071044921875) + (_4793 * ((float3(0.4099999964237213134765625, 0.4799999892711639404296875, 0.4099999964237213134765625) * smoothstep(0.394999980926513671875, 0.444999992847442626953125, _4933)) + (float3(0.61000001430511474609375, 0.540000021457672119140625, 0.4000000059604644775390625) * _5202))))) + (_4816 * 0.119999997317790985107421875)) * (0.519999980926513671875 + (0.4799999892711639404296875 * _5747))) + float3(0.01600000075995922088623046875, 0.00999999977648258209228515625, 0.02300000004470348358154296875)) + (_4823 * (((_5202 * step(0.9700000286102294921875, _4807)) * (0.20999999344348907470703125 + (0.2599999904632568359375 * _2565))) * (1.0 - _2571)));
            }
            else
            {
                float3 _5780;
                if (_4776 == 3)
                {
                    _5780 = (mix((_4818 * float3(0.4900000095367431640625, 0.4900000095367431640625, 0.769999980926513671875)) + float3(0.0500000007450580596923828125, 0.0529999993741512298583984375, 0.112999998033046722412109375), (_4818 * (float3(0.4000000059604644775390625) + (_4793 * 0.980000019073486328125))) + float3(0.075999997556209564208984375, 0.067639999091625213623046875, 0.05471999943256378173828125), float3(smoothstep(0.097999997437000274658203125, 0.1419999897480010986328125, _4796) * smoothstep(0.430000007152557373046875, 0.670000016689300537109375, _5771))) * (0.839999973773956298828125 + (0.1599999964237213134765625 * _5747))) + (_4816 * 0.0500000007450580596923828125);
                }
                else
                {
                    float3 _5781;
                    if (_4776 == 8)
                    {
                        float3 _4763 = _220.sun_dir_and_intensity.xyz;
                        float3 _5242 = cross(select(float3(1.0, 0.0, 0.0), float3(0.0, 1.0, 0.0), bool3(abs(_4763.y) < 0.980000019073486328125)), _220.sun_dir_and_intensity.xyz);
                        float3 _5282 = _5242 * rsqrt(fast::max(dot(_5242, _5242), 1.000000016862383526387164645044e-16));
                        float2 _5252 = float2(dot(in.v_world_pos, _5282), dot(in.v_world_pos, cross(_220.sun_dir_and_intensity.xyz, _5282)));
                        float2 _5254 = float2(0.086000002920627593994140625, 0.032999999821186065673828125) * _2675.y;
                        float2 _5258 = (_5252 * 1.08000004291534423828125) + _5254;
                        float2 _5292 = floor(_5258);
                        float2 _5294 = fract(_5258);
                        float2 _5284 = (_5294 * _5294) * (float2(3.0) - (_5294 * 2.0));
                        float3 _5330 = fract(_5292.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _5324 = _5330 + float3(dot(_5330, _5330.yzx + float3(33.3300018310546875)));
                        float3 _5355 = fract((_5292 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _5349 = _5355 + float3(dot(_5355, _5355.yzx + float3(33.3300018310546875)));
                        float3 _5380 = fract((_5292 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _5374 = _5380 + float3(dot(_5380, _5380.yzx + float3(33.3300018310546875)));
                        float3 _5405 = fract((_5292 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _5399 = _5405 + float3(dot(_5405, _5405.yzx + float3(33.3300018310546875)));
                        float2 _5264 = (_5252 * 3.2000000476837158203125) - (_5254 * 1.39999997615814208984375);
                        float2 _5433 = floor(_5264);
                        float2 _5435 = fract(_5264);
                        float2 _5425 = (_5435 * _5435) * (float2(3.0) - (_5435 * 2.0));
                        float3 _5471 = fract(_5433.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _5465 = _5471 + float3(dot(_5471, _5471.yzx + float3(33.3300018310546875)));
                        float3 _5496 = fract((_5433 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _5490 = _5496 + float3(dot(_5496, _5496.yzx + float3(33.3300018310546875)));
                        float3 _5521 = fract((_5433 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _5515 = _5521 + float3(dot(_5521, _5521.yzx + float3(33.3300018310546875)));
                        float3 _5546 = fract((_5433 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _5540 = _5546 + float3(dot(_5546, _5546.yzx + float3(33.3300018310546875)));
                        float _5271 = smoothstep(0.2599999904632568359375, 0.62000000476837158203125, (0.680000007152557373046875 * mix(mix(fract((_5324.x + _5324.y) * _5324.z), fract((_5349.x + _5349.y) * _5349.z), _5284.x), mix(fract((_5374.x + _5374.y) * _5374.z), fract((_5399.x + _5399.y) * _5399.z), _5284.x), _5284.y)) + (0.319999992847442626953125 * mix(mix(fract((_5465.x + _5465.y) * _5465.z), fract((_5490.x + _5490.y) * _5490.z), _5425.x), mix(fract((_5515.x + _5515.y) * _5515.z), fract((_5540.x + _5540.y) * _5540.z), _5425.x), _5425.y)));
                        float3 _4766 = (powr(_4818, float3(0.86000001430511474609375)) * 0.949999988079071044921875) + float3(0.02500000037252902984619140625, 0.01600000075995922088623046875, 0.02199999988079071044921875);
                        _4766.z += (0.20999999344348907470703125 * fast::max(0.0, _4720.y - fast::max(_4720.x, _4720.z)));
                        _5781 = ((((_4766 * (mix(float3(0.3400000035762786865234375, 0.2199999988079071044921875, 0.319999992847442626953125), float3(0.37999999523162841796875, 0.550000011920928955078125, 0.61000001430511474609375), float3(_4812)) + (((_4793 * (0.14000000059604644775390625 + (1.41999995708465576171875 * fast::clamp((_4796 + 0.23000000417232513427734375) * 0.813008129596710205078125, 0.0, 1.0)))) * ((_2675.z > 0.5) ? (0.7400000095367431640625 + (0.2599999904632568359375 * _5271)) : 1.0)) * _5771))) + (_4816 * 0.1599999964237213134765625)) * mix(float3(0.3499999940395355224609375, 0.2800000011920928955078125, 0.449999988079071044921875), float3(1.0), float3(_5747 * _5747))) + (_4793 * ((powr(_4807, 26.0) * (0.054999999701976776123046875 + (0.100000001490116119384765625 * _2565))) * _5771))) + ((((_4823 * 0.0900000035762786865234375) * powr(1.0 - _4800, 3.0)) * _4812) * _5747);
                    }
                    else
                    {
                        _5781 = (((_4818 * (mix(float3(0.046999998390674591064453125, 0.05099999904632568359375, 0.092000000178813934326171875), float3(0.093000002205371856689453125, 0.20999999344348907470703125, 0.2599999904632568359375), float3(_4812)) + ((_4793 * (fast::clamp(_4796, 0.0, 1.0) * _5771)) * float3(0.949999988079071044921875, 0.730000019073486328125, 0.61000001430511474609375)))) + (_4816 * 0.119999997317790985107421875)) * _5747) + (((fast::min(_5774, float3(1.0)) * _2565) * _4818) * 0.319999992847442626953125);
                    }
                    _5780 = _5781;
                }
                _5779 = _5780;
            }
            _5778 = _5779;
        }
        float3 _2891 = fast::max(float3(0.0), _5778 + (((float3(0.0599999986588954925537109375) + _4818) * _5776) * 0.319999992847442626953125)) + _2458;
        float3 _2690 = _2709;
        float3 _5782;
        if (((_220.flags & 1u) != 0u) && (_220.fog_color_density.w > 0.0))
        {
            float _5583 = fast::max(_235.forward_falloff.w, 0.0);
            float _5589 = fast::clamp((-_2690.y) * _5583, -40.0, 40.0);
            _5782 = mix((_220.fog_color_density.xyz + (((_220.sun_color.xyz * _220.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2720, _220.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _2891, float3(exp(((-(_220.fog_color_density.w * exp(fast::clamp((_235.right_base.w - _220.camera_pos.y) * _5583, -40.0, 40.0)))) * length(_2709)) * ((abs(_5589) < 0.001000000047497451305389404296875) ? (1.0 - (_5589 * 0.5)) : ((1.0 - exp(-_5589)) / _5589)))));
        }
        else
        {
            _5782 = _2891;
        }
        _5836 = float4(_5782, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _5836;
    return out;
}
