#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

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

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 v_uv [[user(locn0), center_no_perspective]];
    float3 v_world_pos [[user(locn1)]];
    float3 v_world_normal [[user(locn2)]];
    float4 v_gouraud [[user(locn3), center_no_perspective]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _94 [[buffer(0)]], constant PbrSceneUniform& _234 [[buffer(1)]], constant CascadeUniform& _247 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> emissive_tex [[texture(1)]], texture2d_array<float> sun_depth [[texture(2)]], texture2d<float> spot_depth [[texture(3)]], texture2d<float> ao_tex [[texture(4)]], texture2d<float> contact_tex [[texture(5)]], sampler albedo_samp [[sampler(0)]], sampler emissive_samp [[sampler(1)]], sampler sun_samp [[sampler(2)]], sampler spot_samp [[sampler(3)]], sampler ao_samp [[sampler(4)]], sampler contact_samp [[sampler(5)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _1646 = in.v_uv * _94.uv_transform.zw;
    float2 _1639 = _1646;
    float2 _1664 = (_94.uv_transform.xy + (_1646 * _94.uv_rot.x)) + (float2(_1639.y, -_1639.x) * _94.uv_rot.y);
    uint2 _1665 = uint2(albedo_tex.get_width(), albedo_tex.get_height());
    float2 _1681 = float2(float(_1665.x), float(_1665.y));
    float4 _1696 = albedo_tex.sample(albedo_samp, ((floor(_1664 * _1681) + float2(0.5)) / _1681), level(0.0)) * _94.base_color_factor;
    float4 _1374 = _1696;
    float3 _1418 = dfdx(in.v_world_pos);
    float3 _1421 = dfdy(in.v_world_pos);
    if ((_94.alpha_mode == 1u) && (_1374.w < _94.alpha_cutoff))
    {
        discard_fragment();
    }
    float3 _1435 = fast::normalize(in.v_world_normal);
    float _1705 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _3502;
    do
    {
        float _1741 = dot(in.v_world_pos - _234.camera_pos.xyz, _247.forward_falloff.xyz);
        if (_1741 >= _247.splits.w)
        {
            _3502 = 1.0;
            break;
        }
        int _1762 = (_1741 > _247.splits.z) ? 3 : ((_1741 > _247.splits.y) ? 2 : int(_1741 > _247.splits.x));
        float4x4 _1713 = transpose(_247.cascade_vp[_1762]);
        float _3470;
        do
        {
            float _1859 = (_1762 < 0) ? _234.shadow_texel_bias.z : _234.shadow_texel_bias.x;
            float _3452;
            if (_1762 < 0)
            {
                float _1871 = fast::max(_234.lamp_dir_outer[_234.shadow_lamp].w, 0.001000000047497451305389404296875);
                _3452 = (((fast::max(0.0, (_247.cascade_vp[_1762] * float4(in.v_world_pos, 1.0)).w) * _1859) * 2.0) * sqrt(fast::clamp(1.0 - (_1871 * _1871), 0.0, 1.0))) / _1871;
            }
            else
            {
                _3452 = _247.world_texel[max(0, _1762)];
            }
            float4 _1918 = _247.cascade_vp[_1762] * float4(in.v_world_pos + (_1435 * ((_3452 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_1435, _234.sun_dir_and_intensity.xyz) * dot(_1435, _234.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
            float4 _1821 = _1918;
            if (_1821.w <= 0.0)
            {
                _3470 = 1.0;
                break;
            }
            float3 _1929 = _1918.xyz / float3(_1821.w);
            float3 _1822 = _1929;
            float2 _1934 = (_1929.xy * float2(0.5, -0.5)) + float2(0.5);
            if (((any(_1934 < float2(0.0)) || any(_1934 > float2(1.0))) || (_1822.z < 0.0)) || (_1822.z > 1.0))
            {
                _3470 = 1.0;
                break;
            }
            float4 _1958 = _247.cascade_vp[_1762] * float4(_1418, 0.0);
            float4 _1824 = _1958;
            float4 _1965 = _247.cascade_vp[_1762] * float4(_1421, 0.0);
            float4 _1825 = _1965;
            float3 _1826 = (_1958.xyz - (_1929 * _1824.w)) * float3(0.5, -0.5, 1.0);
            float3 _1827 = (_1965.xyz - (_1929 * _1825.w)) * float3(0.5, -0.5, 1.0);
            float _1992 = (_1826.x * _1827.y) - (_1826.y * _1827.x);
            float2 _2024 = select(fast::clamp(float2((_1826.z * _1827.y) - (_1826.y * _1827.z), (_1826.x * _1827.z) - (_1826.z * _1827.x)) / float2(_1992), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_1992) < 9.9999999600419720025001879548654e-13));
            float _2041 = (_1822.z - ((_1762 < 0) ? _234.shadow_texel_bias.w : _234.shadow_texel_bias.y)) - dot(abs(_2024), float2(_1859) * 0.550000011920928955078125);
            float _3459;
            if ((_247.up_pcss.w > 0.0) && (_1762 <= 0))
            {
                float _3454;
                float _3455;
                _3455 = 0.0;
                _3454 = 0.0;
                float _3562;
                float _3563;
                for (int _3453 = 0; _3453 < 16; _3455 = _3563, _3454 = _3562, _3453++)
                {
                    float _2170 = (float(_3453) * 2.3999631404876708984375) + _1705;
                    float2 _2059 = (float2(cos(_2170), sin(_2170)) * sqrt((float(_3453) + 0.5) * 0.0625)) * (6.0 * _1859);
                    float2 _2062 = _1934 + _2059;
                    float _3465;
                    do
                    {
                        if (_1762 < 0)
                        {
                            _3465 = spot_depth.sample(spot_samp, _2062, level(0.0)).x;
                            break;
                        }
                        float3 _2205 = float3(_2062, float(_1762));
                        _3465 = sun_depth.sample(sun_samp, _2205.xy, uint(rint(_2205.z)), level(0.0)).x;
                        break;
                    } while(false);
                    if (_3465 < (_2041 + dot(_2024, _2059)))
                    {
                        _3563 = _3455 + ((_1762 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_3465 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _234.lamp_pos_radius[min(5u, _234.shadow_lamp)].w)))))) : _3465);
                        _3562 = _3454 + 1.0;
                    }
                    else
                    {
                        _3563 = _3455;
                        _3562 = _3454;
                    }
                }
                float _3460;
                if (_3454 > 0.0)
                {
                    float _2104 = _3455 / _3454;
                    _3460 = fast::clamp(0.800000011920928955078125 + (((_1762 < 0) ? ((_1821.w - _2104) / fast::max(_2104, 0.1500000059604644775390625)) : ((_1822.z - _2104) / length(_1713[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                }
                else
                {
                    _3460 = 1.7000000476837158203125;
                }
                _3459 = _3460;
            }
            else
            {
                _3459 = 1.7000000476837158203125;
            }
            float _3457;
            _3457 = 0.0;
            float _2154;
            for (int _3456 = 0; _3456 < 16; _3457 = _2154, _3456++)
            {
                float _2217 = (float(_3456) * 2.3999631404876708984375) + _1705;
                float2 _2141 = (float2(cos(_2217), sin(_2217)) * sqrt((float(_3456) + 0.5) * 0.0625)) * (_1859 * _3459);
                float2 _2149 = _1934 + _2141;
                float _3462;
                do
                {
                    if (_1762 < 0)
                    {
                        _3462 = spot_depth.sample(spot_samp, _2149, level(0.0)).x;
                        break;
                    }
                    float3 _2252 = float3(_2149, float(_1762));
                    _3462 = sun_depth.sample(sun_samp, _2252.xy, uint(rint(_2252.z)), level(0.0)).x;
                    break;
                } while(false);
                _2154 = _3457 + step(_2041 + dot(_2024, _2141), _3462);
            }
            _3470 = _3457 * 0.0625;
            break;
        } while(false);
        float _1785 = smoothstep(_247.splits[_1762] * 0.89999997615814208984375, _247.splits[_1762], _1741);
        float _3501;
        if (_1785 > 0.0)
        {
            float _3500;
            if (_1762 < 3)
            {
                int _1793 = _1762 + 1;
                int _1795 = _1762 + 1;
                float4x4 _1723 = transpose(_247.cascade_vp[_1795]);
                float _3489;
                do
                {
                    float _2302 = (_1793 < 0) ? _234.shadow_texel_bias.z : _234.shadow_texel_bias.x;
                    float _3471;
                    if (_1793 < 0)
                    {
                        float _2314 = fast::max(_234.lamp_dir_outer[_234.shadow_lamp].w, 0.001000000047497451305389404296875);
                        _3471 = (((fast::max(0.0, (_247.cascade_vp[_1795] * float4(in.v_world_pos, 1.0)).w) * _2302) * 2.0) * sqrt(fast::clamp(1.0 - (_2314 * _2314), 0.0, 1.0))) / _2314;
                    }
                    else
                    {
                        _3471 = _247.world_texel[max(0, _1793)];
                    }
                    float4 _2361 = _247.cascade_vp[_1795] * float4(in.v_world_pos + (_1435 * ((_3471 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_1435, _234.sun_dir_and_intensity.xyz) * dot(_1435, _234.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                    float4 _2264 = _2361;
                    if (_2264.w <= 0.0)
                    {
                        _3489 = 1.0;
                        break;
                    }
                    float3 _2372 = _2361.xyz / float3(_2264.w);
                    float3 _2265 = _2372;
                    float2 _2377 = (_2372.xy * float2(0.5, -0.5)) + float2(0.5);
                    if (((any(_2377 < float2(0.0)) || any(_2377 > float2(1.0))) || (_2265.z < 0.0)) || (_2265.z > 1.0))
                    {
                        _3489 = 1.0;
                        break;
                    }
                    float4 _2401 = _247.cascade_vp[_1795] * float4(_1418, 0.0);
                    float4 _2267 = _2401;
                    float4 _2408 = _247.cascade_vp[_1795] * float4(_1421, 0.0);
                    float4 _2268 = _2408;
                    float3 _2269 = (_2401.xyz - (_2372 * _2267.w)) * float3(0.5, -0.5, 1.0);
                    float3 _2270 = (_2408.xyz - (_2372 * _2268.w)) * float3(0.5, -0.5, 1.0);
                    float _2435 = (_2269.x * _2270.y) - (_2269.y * _2270.x);
                    float2 _2467 = select(fast::clamp(float2((_2269.z * _2270.y) - (_2269.y * _2270.z), (_2269.x * _2270.z) - (_2269.z * _2270.x)) / float2(_2435), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_2435) < 9.9999999600419720025001879548654e-13));
                    float _2484 = (_2265.z - ((_1793 < 0) ? _234.shadow_texel_bias.w : _234.shadow_texel_bias.y)) - dot(abs(_2467), float2(_2302) * 0.550000011920928955078125);
                    float _3478;
                    if ((_247.up_pcss.w > 0.0) && (_1793 <= 0))
                    {
                        float _3473;
                        float _3474;
                        _3474 = 0.0;
                        _3473 = 0.0;
                        float _3567;
                        float _3568;
                        for (int _3472 = 0; _3472 < 16; _3474 = _3568, _3473 = _3567, _3472++)
                        {
                            float _2613 = (float(_3472) * 2.3999631404876708984375) + _1705;
                            float2 _2502 = (float2(cos(_2613), sin(_2613)) * sqrt((float(_3472) + 0.5) * 0.0625)) * (6.0 * _2302);
                            float2 _2505 = _2377 + _2502;
                            float _3484;
                            do
                            {
                                if (_1793 < 0)
                                {
                                    _3484 = spot_depth.sample(spot_samp, _2505, level(0.0)).x;
                                    break;
                                }
                                float3 _2648 = float3(_2505, float(_1793));
                                _3484 = sun_depth.sample(sun_samp, _2648.xy, uint(rint(_2648.z)), level(0.0)).x;
                                break;
                            } while(false);
                            if (_3484 < (_2484 + dot(_2467, _2502)))
                            {
                                _3568 = _3474 + ((_1793 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_3484 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _234.lamp_pos_radius[min(5u, _234.shadow_lamp)].w)))))) : _3484);
                                _3567 = _3473 + 1.0;
                            }
                            else
                            {
                                _3568 = _3474;
                                _3567 = _3473;
                            }
                        }
                        float _3479;
                        if (_3473 > 0.0)
                        {
                            float _2547 = _3474 / _3473;
                            _3479 = fast::clamp(0.800000011920928955078125 + (((_1793 < 0) ? ((_2264.w - _2547) / fast::max(_2547, 0.1500000059604644775390625)) : ((_2265.z - _2547) / length(_1723[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                        }
                        else
                        {
                            _3479 = 1.7000000476837158203125;
                        }
                        _3478 = _3479;
                    }
                    else
                    {
                        _3478 = 1.7000000476837158203125;
                    }
                    float _3476;
                    _3476 = 0.0;
                    float _2597;
                    for (int _3475 = 0; _3475 < 16; _3476 = _2597, _3475++)
                    {
                        float _2660 = (float(_3475) * 2.3999631404876708984375) + _1705;
                        float2 _2584 = (float2(cos(_2660), sin(_2660)) * sqrt((float(_3475) + 0.5) * 0.0625)) * (_2302 * _3478);
                        float2 _2592 = _2377 + _2584;
                        float _3481;
                        do
                        {
                            if (_1793 < 0)
                            {
                                _3481 = spot_depth.sample(spot_samp, _2592, level(0.0)).x;
                                break;
                            }
                            float3 _2695 = float3(_2592, float(_1793));
                            _3481 = sun_depth.sample(sun_samp, _2695.xy, uint(rint(_2695.z)), level(0.0)).x;
                            break;
                        } while(false);
                        _2597 = _3476 + step(_2484 + dot(_2467, _2584), _3481);
                    }
                    _3489 = _3476 * 0.0625;
                    break;
                } while(false);
                _3500 = _3489;
            }
            else
            {
                _3500 = 1.0;
            }
            _3501 = mix(_3470, _3500, _1785);
        }
        else
        {
            _3501 = _3470;
        }
        _3502 = _3501;
        break;
    } while(false);
    float _1451 = ((_234.flags & 2u) != 0u) ? _3502 : 1.0;
    float _3505;
    if ((_234.flags & 32u) != 0u)
    {
        _3505 = _1451 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _234.inv_screen), level(0.0)).x;
    }
    else
    {
        _3505 = _1451;
    }
    float _3503;
    if ((_234.flags & 4u) != 0u)
    {
        _3503 = mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _234.inv_screen), level(0.0)).w, fast::clamp(_234.ao_strength, 0.0, 1.0));
    }
    else
    {
        _3503 = 1.0;
    }
    float3 _1389 = _1435;
    float3 _2788 = ((((_234.sh[0].xyz * 0.2820949852466583251953125) + ((((_234.sh[1].xyz * _1389.y) + (_234.sh[2].xyz * _1389.z)) + (_234.sh[3].xyz * _1389.x)) * 0.48860299587249755859375)) + (((((_234.sh[4].xyz * _1389.x) * _1389.y) + ((_234.sh[5].xyz * _1389.y) * _1389.z)) + ((_234.sh[7].xyz * _1389.x) * _1389.z)) * 1.09254801273345947265625)) + ((_234.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _1389.z) * _1389.z) - 1.0))) + ((_234.sh[8].xyz * 0.546274006366729736328125) * ((_1389.x * _1389.x) - (_1389.y * _1389.y)));
    float3 _1390 = _1435;
    float3 _1525 = ((float3(0.100000001490116119384765625) + (select(mix(_234.hemi_ground.xyz, _234.hemi_sky.xyz, float3((_1390.y * 0.5) + 0.5)), (fast::max(float3(0.0), _2788) * _234.ibl_strength) * float3(0.3183098733425140380859375), bool3((_234.flags & 16u) != 0u)) * 0.4799999892711639404296875)) * _3503) + (_234.sun_color.xyz * (((0.36000001430511474609375 * _234.sun_dir_and_intensity.w) * _3505) * in.v_gouraud.w));
    float3 _3507;
    if ((_234.flags & 8u) != 0u)
    {
        float3 _3508;
        _3508 = _1525;
        float3 _1566;
        for (uint _3506 = 0u; _3506 < min(6u, _234.lamp_count); _3508 = _1566, _3506++)
        {
            float3 _2827 = _234.lamp_pos_radius[_3506].xyz - in.v_world_pos;
            float _2831 = fast::max(dot(_2827, _2827), 9.9999999747524270787835121154785e-07);
            float3 _2835 = _2827 * rsqrt(_2831);
            float _2844 = _2831 / fast::max(_234.lamp_pos_radius[_3506].w * _234.lamp_pos_radius[_3506].w, 9.9999999747524270787835121154785e-07);
            float _2849 = fast::clamp(1.0 - (_2844 * _2844), 0.0, 1.0);
            float _2855 = (_2849 * _2849) / fast::max(_2831, 0.00999999977648258209228515625);
            float _3538;
            if (_234.lamp_inner_spot[_3506].y > 0.5)
            {
                float _2881 = _2855 * smoothstep(_234.lamp_dir_outer[_3506].w, fast::max(_234.lamp_dir_outer[_3506].w + 9.9999997473787516355514526367188e-06, _234.lamp_inner_spot[_3506].x), dot(-_2835, _234.lamp_dir_outer[_3506].xyz));
                float _3539;
                if (_3506 == _234.shadow_lamp)
                {
                    float _3528;
                    do
                    {
                        float _2958 = fast::max(_234.lamp_dir_outer[_234.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _3005 = _234.spot_light_vp * float4(in.v_world_pos + (_1435 * ((((((fast::max(0.0, (_234.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _234.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_2958 * _2958), 0.0, 1.0))) / _2958) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_1435, _2835) * dot(_1435, _2835)), 0.0, 1.0)))), 1.0);
                        float4 _2908 = _3005;
                        if (_2908.w <= 0.0)
                        {
                            _3528 = 1.0;
                            break;
                        }
                        float3 _3016 = _3005.xyz / float3(_2908.w);
                        float3 _2909 = _3016;
                        float2 _3021 = (_3016.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3021 < float2(0.0)) || any(_3021 > float2(1.0))) || (_2909.z < 0.0)) || (_2909.z > 1.0))
                        {
                            _3528 = 1.0;
                            break;
                        }
                        float4 _3045 = _234.spot_light_vp * float4(_1418, 0.0);
                        float4 _2911 = _3045;
                        float4 _3052 = _234.spot_light_vp * float4(_1421, 0.0);
                        float4 _2912 = _3052;
                        float3 _2913 = (_3045.xyz - (_3016 * _2911.w)) * float3(0.5, -0.5, 1.0);
                        float3 _2914 = (_3052.xyz - (_3016 * _2912.w)) * float3(0.5, -0.5, 1.0);
                        float _3079 = (_2913.x * _2914.y) - (_2913.y * _2914.x);
                        float2 _3111 = select(fast::clamp(float2((_2913.z * _2914.y) - (_2913.y * _2914.z), (_2913.x * _2914.z) - (_2913.z * _2914.x)) / float2(_3079), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3079) < 9.9999999600419720025001879548654e-13));
                        float _3128 = (_2909.z - _234.shadow_texel_bias.w) - dot(abs(_3111), float2(_234.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _3517;
                        if (_247.up_pcss.w > 0.0)
                        {
                            float _3512;
                            float _3513;
                            _3513 = 0.0;
                            _3512 = 0.0;
                            float _3572;
                            float _3573;
                            for (int _3511 = 0; _3511 < 16; _3513 = _3573, _3512 = _3572, _3511++)
                            {
                                float _3282;
                                float _3257 = (float(_3511) * 2.3999631404876708984375) + _1705;
                                float2 _3146 = (float2(cos(_3257), sin(_3257)) * sqrt((float(_3511) + 0.5) * 0.0625)) * (6.0 * _234.shadow_texel_bias.z);
                                do
                                {
                                    _3282 = spot_depth.sample(spot_samp, (_3021 + _3146), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_3282 < (_3128 + dot(_3111, _3146)))
                                {
                                    _3573 = _3513 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_3282 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _234.lamp_pos_radius[min(5u, _234.shadow_lamp)].w))))));
                                    _3572 = _3512 + 1.0;
                                }
                                else
                                {
                                    _3573 = _3513;
                                    _3572 = _3512;
                                }
                            }
                            float _3518;
                            if (_3512 > 0.0)
                            {
                                float _3191 = _3513 / _3512;
                                _3518 = fast::clamp(0.800000011920928955078125 + (((_2908.w - _3191) / fast::max(_3191, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _3518 = 1.7000000476837158203125;
                            }
                            _3517 = _3518;
                        }
                        else
                        {
                            _3517 = 1.7000000476837158203125;
                        }
                        float _3515;
                        _3515 = 0.0;
                        float _3241;
                        for (int _3514 = 0; _3514 < 16; _3515 = _3241, _3514++)
                        {
                            float _3329;
                            float _3304 = (float(_3514) * 2.3999631404876708984375) + _1705;
                            float2 _3228 = (float2(cos(_3304), sin(_3304)) * sqrt((float(_3514) + 0.5) * 0.0625)) * (_234.shadow_texel_bias.z * _3517);
                            do
                            {
                                _3329 = spot_depth.sample(spot_samp, (_3021 + _3228), level(0.0)).x;
                                break;
                            } while(false);
                            _3241 = _3515 + step(_3128 + dot(_3111, _3228), _3329);
                        }
                        _3528 = _3515 * 0.0625;
                        break;
                    } while(false);
                    _3539 = _2881 * _3528;
                }
                else
                {
                    _3539 = _2881;
                }
                _3538 = _3539;
            }
            else
            {
                _3538 = _2855;
            }
            _1566 = _3508 + ((((_234.lamp_color_intensity[_3506].xyz * _234.lamp_color_intensity[_3506].w) * _3538) * fast::clamp(dot(_1435, _2835), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _3507 = _3508;
    }
    else
    {
        _3507 = _1525;
    }
    float3 _1599 = ((_1696.xyz * in.v_gouraud.xyz) * select(_3507, float3(1.0), bool3(_94.shading_mode == 0u))) + ((emissive_tex.sample(emissive_samp, _1664, level(0.0)).xyz * _94.emissive_factor_strength.xyz) * _94.emissive_factor_strength.w);
    float3 _1627 = _234.camera_pos.xyz - in.v_world_pos;
    float3 _1406 = _1627;
    float3 _3509;
    if (((_234.flags & 1u) != 0u) && (_234.fog_color_density.w > 0.0))
    {
        float _3362 = fast::max(_247.forward_falloff.w, 0.0);
        float _3368 = fast::clamp((-_1406.y) * _3362, -40.0, 40.0);
        _3509 = mix((_234.fog_color_density.xyz + (((_234.sun_color.xyz * _234.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-fast::normalize(_1627), _234.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _1599, float3(exp(((-(_234.fog_color_density.w * exp(fast::clamp((_247.right_base.w - _234.camera_pos.y) * _3362, -40.0, 40.0)))) * length(_1627)) * ((abs(_3368) < 0.001000000047497451305389404296875) ? (1.0 - (_3368 * 0.5)) : ((1.0 - exp(-_3368)) / _3368)))));
    }
    else
    {
        _3509 = _1599;
    }
    out._entryPointOutput = float4(_3509, (((_94.alpha_mode == 2u) || (_94.shading_mode == 2u)) ? fast::clamp(_1374.w, 0.0, 1.0) : 1.0) * (1.0 - (fast::clamp(_94.ext_pbr.w, 0.0, 1.0) * (1.0 - fast::clamp(_94.metallic_factor, 0.0, 1.0)))));
    return out;
}
