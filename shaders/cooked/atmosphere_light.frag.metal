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
    float4 weather;
    float4 art_shadow_rim;
    float4 art_haze_amount;
    float4 art_rim_foliage;
    float4 art_moss_amount;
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

struct AtmosphereLightUniform
{
    float4x4 inv_view_proj;
    float4x4 orientation_inv_vp;
    uint4 depth_flags;
    uint4 light_flags;
    float4 origin_range;
    float4 right_width;
    float4 up_height;
    float4 dir_surface;
    float4 color_scatter;
    float4 mask_transform;
    float4 medium;
    float4 planet_radius;
    float4 rim_thickness;
    float4 sun_rim_gain;
    float4 disc_softness;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant AtmosphereLightUniform& _697 [[buffer(0)]], constant PbrSceneUniform& _182 [[buffer(1)]], constant CascadeUniform& _197 [[buffer(2)]], texture2d<float> main_depth [[texture(0)]], texture2d_array<float> sun_depth [[texture(1)]], texture2d<float> spot_depth [[texture(2)]], texture2d<float> mask_tex [[texture(3)]], sampler depth_samp [[sampler(0)]], sampler sun_samp [[sampler(1)]], sampler spot_samp [[sampler(2)]], sampler mask_samp [[sampler(3)]])
{
    fs_main_out out = {};
    float4 _5202;
    do
    {
        float4 _1305 = main_depth.sample(depth_samp, in.uv, level(0.0));
        float _1306 = _1305.x;
        bool _1314 = (_697.depth_flags.x != 0u) ? (_1306 <= 9.9999999747524270787835121154785e-07) : (_1306 >= 0.999998986721038818359375);
        bool _1317 = _697.depth_flags.y != 0u;
        float3 _1520 = fast::normalize((_697.orientation_inv_vp * select(float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0), float4(0.0, 0.0, 1.0, 0.0), bool4(_1317))).xyz);
        float4 _1331 = _697.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1306, 1.0);
        float4 _1270 = _1331;
        float3 _1338 = _1331.xyz / float3(fast::max(_1270.w, 9.9999999392252902907785028219223e-09));
        float2 _1342 = in.uv / _182.inv_screen;
        float _1536 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(_1342), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        if (_697.depth_flags.z == 1u)
        {
            if (_1314)
            {
                float _1560 = fast::clamp(dot(_1520, _697.planet_radius.xyz), -1.0, 1.0);
                float _1565 = acos(_1560) - _697.planet_radius.w;
                float3 _1570 = _1520 - (_697.planet_radius.xyz * _1560);
                float _1582 = fast::clamp(dot(_1570, _182.sun_dir_and_intensity.xyz) * rsqrt(fast::max(9.9999999392252902907785028219223e-09, dot(_1570, _1570))), 0.0, 1.0);
                float3 _1604 = mix(_697.rim_thickness.xyz, _697.sun_rim_gain.xyz, float3(_1582 * _1582)) * ((1.0 - smoothstep(0.0, _697.rim_thickness.w, abs(_1565))) * _697.sun_rim_gain.w);
                float3 _5201;
                if (_697.light_flags.z != 0u)
                {
                    _5201 = _1604 + (_697.disc_softness.xyz * (1.0 - smoothstep(-_697.disc_softness.w, _697.disc_softness.w, _1565)));
                }
                else
                {
                    _5201 = _1604;
                }
                _5202 = float4(_5201, 0.0);
                break;
            }
            if (_697.dir_surface.w <= 0.0)
            {
                _5202 = float4(0.0);
                break;
            }
            float3 _5200;
            do
            {
                float3 _1657 = _1338 - _697.origin_range.xyz;
                float _1662 = dot(_1657, _697.dir_surface.xyz);
                if ((_1662 <= 0.0) || (_1662 > _697.origin_range.w))
                {
                    _5200 = float3(0.0);
                    break;
                }
                float2 _1699 = float2(dot(_1657, _697.right_width.xyz), -dot(_1657, _697.up_height.xyz)) / (float2(_697.right_width.w, _697.up_height.w) * ((_697.light_flags.w != 0u) ? 1.0 : (_1662 / _697.origin_range.w)));
                float2 _1711 = ((float2(0.5) + (_1699 * 0.5)) * _697.mask_transform.xy) + _697.mask_transform.zw;
                float2 _5094;
                float _5167;
                if (_697.light_flags.x != 0u)
                {
                    _5167 = 1.0;
                    _5094 = fract(_1711);
                }
                else
                {
                    float2 _1633 = fast::max(abs(_1699), abs((_1711 * 2.0) - float2(1.0)));
                    float _1733 = 1.0 - smoothstep(0.939999997615814208984375, 1.0, fast::max(_1633.x, _1633.y));
                    if (_1733 <= 0.0)
                    {
                        _5200 = float3(0.0);
                        break;
                    }
                    _5167 = _1733;
                    _5094 = fast::clamp(_1711, float2(0.0), float2(1.0));
                }
                float3 _1751 = fast::clamp(mask_tex.sample(mask_samp, _5094, level(0.0)).xyz, float3(0.0), float3(1.0));
                if (!any(_1751 > float3(0.0)))
                {
                    _5200 = float3(0.0);
                    break;
                }
                float _5199;
                if ((_697.depth_flags.w == 1u) && ((_182.flags & 2u) != 0u))
                {
                    float _5145;
                    do
                    {
                        float _1844 = dot(_1338 - _182.camera_pos.xyz, _197.forward_falloff.xyz);
                        if (_1844 >= _197.splits.w)
                        {
                            _5145 = 1.0;
                            break;
                        }
                        int _1865 = (_1844 > _197.splits.z) ? 3 : ((_1844 > _197.splits.y) ? 2 : int(_1844 > _197.splits.x));
                        float4x4 _1816 = transpose(_197.cascade_vp[_1865]);
                        float _5113;
                        do
                        {
                            float _1962 = (_1865 < 0) ? _182.shadow_texel_bias.z : _182.shadow_texel_bias.x;
                            float _5095;
                            if (_1865 < 0)
                            {
                                float _1974 = fast::max(_182.lamp_dir_outer[_182.shadow_lamp].w, 0.001000000047497451305389404296875);
                                _5095 = (((fast::max(0.0, (_197.cascade_vp[_1865] * float4(_1338, 1.0)).w) * _1962) * 2.0) * sqrt(fast::clamp(1.0 - (_1974 * _1974), 0.0, 1.0))) / _1974;
                            }
                            else
                            {
                                _5095 = _197.world_texel[max(0, _1865)];
                            }
                            float4 _2021 = _197.cascade_vp[_1865] * float4(_1338 + (_182.sun_dir_and_intensity.xyz * ((_5095 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_182.sun_dir_and_intensity.xyz, _182.sun_dir_and_intensity.xyz) * dot(_182.sun_dir_and_intensity.xyz, _182.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                            float4 _1924 = _2021;
                            if (_1924.w <= 0.0)
                            {
                                _5113 = 1.0;
                                break;
                            }
                            float3 _2032 = _2021.xyz / float3(_1924.w);
                            float3 _1925 = _2032;
                            float2 _2037 = (_2032.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_2037 < float2(0.0)) || any(_2037 > float2(1.0))) || (_1925.z < 0.0)) || (_1925.z > 1.0))
                            {
                                _5113 = 1.0;
                                break;
                            }
                            float4 _2061 = _197.cascade_vp[_1865] * float4(0.0);
                            float4 _1927 = _2061;
                            float4 _2068 = _197.cascade_vp[_1865] * float4(0.0);
                            float4 _1928 = _2068;
                            float3 _1929 = (_2061.xyz - (_2032 * _1927.w)) * float3(0.5, -0.5, 1.0);
                            float3 _1930 = (_2068.xyz - (_2032 * _1928.w)) * float3(0.5, -0.5, 1.0);
                            float _2095 = (_1929.x * _1930.y) - (_1929.y * _1930.x);
                            float2 _2127 = select(fast::clamp(float2((_1929.z * _1930.y) - (_1929.y * _1930.z), (_1929.x * _1930.z) - (_1929.z * _1930.x)) / float2(_2095), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_2095) < 9.9999999600419720025001879548654e-13));
                            float _2144 = (_1925.z - ((_1865 < 0) ? _182.shadow_texel_bias.w : _182.shadow_texel_bias.y)) - dot(abs(_2127), float2(_1962) * 0.550000011920928955078125);
                            float _5102;
                            if ((_197.up_pcss.w > 0.0) && (_1865 <= 0))
                            {
                                float _5097;
                                float _5098;
                                _5098 = 0.0;
                                _5097 = 0.0;
                                float _5252;
                                float _5253;
                                for (int _5096 = 0; _5096 < 16; _5098 = _5253, _5097 = _5252, _5096++)
                                {
                                    float _2273 = (float(_5096) * 2.3999631404876708984375) + _1536;
                                    float2 _2162 = (float2(cos(_2273), sin(_2273)) * sqrt((float(_5096) + 0.5) * 0.0625)) * (6.0 * _1962);
                                    float2 _2165 = _2037 + _2162;
                                    float _5108;
                                    do
                                    {
                                        if (_1865 < 0)
                                        {
                                            _5108 = spot_depth.sample(spot_samp, _2165, level(0.0)).x;
                                            break;
                                        }
                                        float3 _2308 = float3(_2165, float(_1865));
                                        _5108 = sun_depth.sample(sun_samp, _2308.xy, uint(rint(_2308.z)), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_5108 < (_2144 + dot(_2127, _2162)))
                                    {
                                        _5253 = _5098 + ((_1865 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5108 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _182.lamp_pos_radius[min(5u, _182.shadow_lamp)].w)))))) : _5108);
                                        _5252 = _5097 + 1.0;
                                    }
                                    else
                                    {
                                        _5253 = _5098;
                                        _5252 = _5097;
                                    }
                                }
                                float _5103;
                                if (_5097 > 0.0)
                                {
                                    float _2207 = _5098 / _5097;
                                    _5103 = fast::clamp(0.800000011920928955078125 + (((_1865 < 0) ? ((_1924.w - _2207) / fast::max(_2207, 0.1500000059604644775390625)) : ((_1925.z - _2207) / length(_1816[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _5103 = 1.7000000476837158203125;
                                }
                                _5102 = _5103;
                            }
                            else
                            {
                                _5102 = 1.7000000476837158203125;
                            }
                            float _5100;
                            _5100 = 0.0;
                            float _2257;
                            for (int _5099 = 0; _5099 < 16; _5100 = _2257, _5099++)
                            {
                                float _2320 = (float(_5099) * 2.3999631404876708984375) + _1536;
                                float2 _2244 = (float2(cos(_2320), sin(_2320)) * sqrt((float(_5099) + 0.5) * 0.0625)) * (_1962 * _5102);
                                float2 _2252 = _2037 + _2244;
                                float _5105;
                                do
                                {
                                    if (_1865 < 0)
                                    {
                                        _5105 = spot_depth.sample(spot_samp, _2252, level(0.0)).x;
                                        break;
                                    }
                                    float3 _2355 = float3(_2252, float(_1865));
                                    _5105 = sun_depth.sample(sun_samp, _2355.xy, uint(rint(_2355.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                _2257 = _5100 + step(_2144 + dot(_2127, _2244), _5105);
                            }
                            _5113 = _5100 * 0.0625;
                            break;
                        } while(false);
                        float _1888 = smoothstep(_197.splits[_1865] * 0.89999997615814208984375, _197.splits[_1865], _1844);
                        float _5144;
                        if (_1888 > 0.0)
                        {
                            float _5143;
                            if (_1865 < 3)
                            {
                                int _1896 = _1865 + 1;
                                int _1898 = _1865 + 1;
                                float4x4 _1826 = transpose(_197.cascade_vp[_1898]);
                                float _5132;
                                do
                                {
                                    float _2405 = (_1896 < 0) ? _182.shadow_texel_bias.z : _182.shadow_texel_bias.x;
                                    float _5114;
                                    if (_1896 < 0)
                                    {
                                        float _2417 = fast::max(_182.lamp_dir_outer[_182.shadow_lamp].w, 0.001000000047497451305389404296875);
                                        _5114 = (((fast::max(0.0, (_197.cascade_vp[_1898] * float4(_1338, 1.0)).w) * _2405) * 2.0) * sqrt(fast::clamp(1.0 - (_2417 * _2417), 0.0, 1.0))) / _2417;
                                    }
                                    else
                                    {
                                        _5114 = _197.world_texel[max(0, _1896)];
                                    }
                                    float4 _2464 = _197.cascade_vp[_1898] * float4(_1338 + (_182.sun_dir_and_intensity.xyz * ((_5114 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_182.sun_dir_and_intensity.xyz, _182.sun_dir_and_intensity.xyz) * dot(_182.sun_dir_and_intensity.xyz, _182.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                                    float4 _2367 = _2464;
                                    if (_2367.w <= 0.0)
                                    {
                                        _5132 = 1.0;
                                        break;
                                    }
                                    float3 _2475 = _2464.xyz / float3(_2367.w);
                                    float3 _2368 = _2475;
                                    float2 _2480 = (_2475.xy * float2(0.5, -0.5)) + float2(0.5);
                                    if (((any(_2480 < float2(0.0)) || any(_2480 > float2(1.0))) || (_2368.z < 0.0)) || (_2368.z > 1.0))
                                    {
                                        _5132 = 1.0;
                                        break;
                                    }
                                    float4 _2504 = _197.cascade_vp[_1898] * float4(0.0);
                                    float4 _2370 = _2504;
                                    float4 _2511 = _197.cascade_vp[_1898] * float4(0.0);
                                    float4 _2371 = _2511;
                                    float3 _2372 = (_2504.xyz - (_2475 * _2370.w)) * float3(0.5, -0.5, 1.0);
                                    float3 _2373 = (_2511.xyz - (_2475 * _2371.w)) * float3(0.5, -0.5, 1.0);
                                    float _2538 = (_2372.x * _2373.y) - (_2372.y * _2373.x);
                                    float2 _2570 = select(fast::clamp(float2((_2372.z * _2373.y) - (_2372.y * _2373.z), (_2372.x * _2373.z) - (_2372.z * _2373.x)) / float2(_2538), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_2538) < 9.9999999600419720025001879548654e-13));
                                    float _2587 = (_2368.z - ((_1896 < 0) ? _182.shadow_texel_bias.w : _182.shadow_texel_bias.y)) - dot(abs(_2570), float2(_2405) * 0.550000011920928955078125);
                                    float _5121;
                                    if ((_197.up_pcss.w > 0.0) && (_1896 <= 0))
                                    {
                                        float _5116;
                                        float _5117;
                                        _5117 = 0.0;
                                        _5116 = 0.0;
                                        float _5257;
                                        float _5258;
                                        for (int _5115 = 0; _5115 < 16; _5117 = _5258, _5116 = _5257, _5115++)
                                        {
                                            float _2716 = (float(_5115) * 2.3999631404876708984375) + _1536;
                                            float2 _2605 = (float2(cos(_2716), sin(_2716)) * sqrt((float(_5115) + 0.5) * 0.0625)) * (6.0 * _2405);
                                            float2 _2608 = _2480 + _2605;
                                            float _5127;
                                            do
                                            {
                                                if (_1896 < 0)
                                                {
                                                    _5127 = spot_depth.sample(spot_samp, _2608, level(0.0)).x;
                                                    break;
                                                }
                                                float3 _2751 = float3(_2608, float(_1896));
                                                _5127 = sun_depth.sample(sun_samp, _2751.xy, uint(rint(_2751.z)), level(0.0)).x;
                                                break;
                                            } while(false);
                                            if (_5127 < (_2587 + dot(_2570, _2605)))
                                            {
                                                _5258 = _5117 + ((_1896 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5127 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _182.lamp_pos_radius[min(5u, _182.shadow_lamp)].w)))))) : _5127);
                                                _5257 = _5116 + 1.0;
                                            }
                                            else
                                            {
                                                _5258 = _5117;
                                                _5257 = _5116;
                                            }
                                        }
                                        float _5122;
                                        if (_5116 > 0.0)
                                        {
                                            float _2650 = _5117 / _5116;
                                            _5122 = fast::clamp(0.800000011920928955078125 + (((_1896 < 0) ? ((_2367.w - _2650) / fast::max(_2650, 0.1500000059604644775390625)) : ((_2368.z - _2650) / length(_1826[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                                        }
                                        else
                                        {
                                            _5122 = 1.7000000476837158203125;
                                        }
                                        _5121 = _5122;
                                    }
                                    else
                                    {
                                        _5121 = 1.7000000476837158203125;
                                    }
                                    float _5119;
                                    _5119 = 0.0;
                                    float _2700;
                                    for (int _5118 = 0; _5118 < 16; _5119 = _2700, _5118++)
                                    {
                                        float _2763 = (float(_5118) * 2.3999631404876708984375) + _1536;
                                        float2 _2687 = (float2(cos(_2763), sin(_2763)) * sqrt((float(_5118) + 0.5) * 0.0625)) * (_2405 * _5121);
                                        float2 _2695 = _2480 + _2687;
                                        float _5124;
                                        do
                                        {
                                            if (_1896 < 0)
                                            {
                                                _5124 = spot_depth.sample(spot_samp, _2695, level(0.0)).x;
                                                break;
                                            }
                                            float3 _2798 = float3(_2695, float(_1896));
                                            _5124 = sun_depth.sample(sun_samp, _2798.xy, uint(rint(_2798.z)), level(0.0)).x;
                                            break;
                                        } while(false);
                                        _2700 = _5119 + step(_2587 + dot(_2570, _2687), _5124);
                                    }
                                    _5132 = _5119 * 0.0625;
                                    break;
                                } while(false);
                                _5143 = _5132;
                            }
                            else
                            {
                                _5143 = 1.0;
                            }
                            _5144 = mix(_5113, _5143, _1888);
                        }
                        else
                        {
                            _5144 = _5113;
                        }
                        _5145 = _5144;
                        break;
                    } while(false);
                    _5199 = _5145;
                }
                else
                {
                    _5199 = 1.0;
                }
                float _5198;
                if ((_697.depth_flags.w == 2u) && (_182.shadow_lamp < _182.lamp_count))
                {
                    float3 _1789 = -_182.lamp_dir_outer[_182.shadow_lamp].xyz;
                    float _5164;
                    do
                    {
                        float _2860 = fast::max(_182.lamp_dir_outer[_182.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _2907 = _182.spot_light_vp * float4(_1338 + (_1789 * ((((((fast::max(0.0, (_182.spot_light_vp * float4(_1338, 1.0)).w) * _182.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_2860 * _2860), 0.0, 1.0))) / _2860) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_1789, _1789) * dot(_1789, _1789)), 0.0, 1.0)))), 1.0);
                        float4 _2810 = _2907;
                        if (_2810.w <= 0.0)
                        {
                            _5164 = 1.0;
                            break;
                        }
                        float3 _2918 = _2907.xyz / float3(_2810.w);
                        float3 _2811 = _2918;
                        float2 _2923 = (_2918.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_2923 < float2(0.0)) || any(_2923 > float2(1.0))) || (_2811.z < 0.0)) || (_2811.z > 1.0))
                        {
                            _5164 = 1.0;
                            break;
                        }
                        float4 _2947 = _182.spot_light_vp * float4(0.0);
                        float4 _2813 = _2947;
                        float4 _2954 = _182.spot_light_vp * float4(0.0);
                        float4 _2814 = _2954;
                        float3 _2815 = (_2947.xyz - (_2918 * _2813.w)) * float3(0.5, -0.5, 1.0);
                        float3 _2816 = (_2954.xyz - (_2918 * _2814.w)) * float3(0.5, -0.5, 1.0);
                        float _2981 = (_2815.x * _2816.y) - (_2815.y * _2816.x);
                        float2 _3013 = select(fast::clamp(float2((_2815.z * _2816.y) - (_2815.y * _2816.z), (_2815.x * _2816.z) - (_2815.z * _2816.x)) / float2(_2981), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_2981) < 9.9999999600419720025001879548654e-13));
                        float _3030 = (_2811.z - _182.shadow_texel_bias.w) - dot(abs(_3013), float2(_182.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _5153;
                        if (_197.up_pcss.w > 0.0)
                        {
                            float _5148;
                            float _5149;
                            _5149 = 0.0;
                            _5148 = 0.0;
                            float _5262;
                            float _5263;
                            for (int _5147 = 0; _5147 < 16; _5149 = _5263, _5148 = _5262, _5147++)
                            {
                                float _3184;
                                float _3159 = (float(_5147) * 2.3999631404876708984375) + _1536;
                                float2 _3048 = (float2(cos(_3159), sin(_3159)) * sqrt((float(_5147) + 0.5) * 0.0625)) * (6.0 * _182.shadow_texel_bias.z);
                                do
                                {
                                    _3184 = spot_depth.sample(spot_samp, (_2923 + _3048), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_3184 < (_3030 + dot(_3013, _3048)))
                                {
                                    _5263 = _5149 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_3184 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _182.lamp_pos_radius[min(5u, _182.shadow_lamp)].w))))));
                                    _5262 = _5148 + 1.0;
                                }
                                else
                                {
                                    _5263 = _5149;
                                    _5262 = _5148;
                                }
                            }
                            float _5154;
                            if (_5148 > 0.0)
                            {
                                float _3093 = _5149 / _5148;
                                _5154 = fast::clamp(0.800000011920928955078125 + (((_2810.w - _3093) / fast::max(_3093, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5154 = 1.7000000476837158203125;
                            }
                            _5153 = _5154;
                        }
                        else
                        {
                            _5153 = 1.7000000476837158203125;
                        }
                        float _5151;
                        _5151 = 0.0;
                        float _3143;
                        for (int _5150 = 0; _5150 < 16; _5151 = _3143, _5150++)
                        {
                            float _3231;
                            float _3206 = (float(_5150) * 2.3999631404876708984375) + _1536;
                            float2 _3130 = (float2(cos(_3206), sin(_3206)) * sqrt((float(_5150) + 0.5) * 0.0625)) * (_182.shadow_texel_bias.z * _5153);
                            do
                            {
                                _3231 = spot_depth.sample(spot_samp, (_2923 + _3130), level(0.0)).x;
                                break;
                            } while(false);
                            _3143 = _5151 + step(_3030 + dot(_3013, _3130), _3231);
                        }
                        _5164 = _5151 * 0.0625;
                        break;
                    } while(false);
                    _5198 = _5164;
                }
                else
                {
                    _5198 = _5199;
                }
                _5200 = (_697.color_scatter.xyz * _1751) * (_5167 * _5198);
                break;
            } while(false);
            _5202 = float4(_5200 * _697.dir_surface.w, 0.0);
            break;
        }
        float3 _4880;
        if (_1317)
        {
            float4 _1386 = _697.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0);
            float4 _1280 = _1386;
            _4880 = _1386.xyz / float3(_1280.w);
        }
        else
        {
            _4880 = _182.camera_pos.xyz;
        }
        float _1409 = (_1314 ? _697.origin_range.w : fast::min(length(_1338 - _4880), _697.origin_range.w)) / float(_697.light_flags.y);
        float _1412 = fast::clamp(fract(52.98291778564453125 * fract(dot(floor(_1342), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))), 0.001000000047497451305389404296875, 0.999000012874603271484375);
        float3 _4882;
        _4882 = float3(0.0);
        float3 _1484;
        float _1487;
        uint _4881 = 0u;
        float _4992 = 1.0;
        for (; _4881 < _697.light_flags.y; _4992 = _1487, _4882 = _1484, _4881++)
        {
            float3 _1455 = _4880 + (_1520 * ((float(_4881) + _1412) * _1409));
            float3 _1293 = _1455;
            float _1474 = exp((-(_697.medium.x * exp((-fast::max(0.0, _1293.y - _697.medium.z)) * _697.medium.w))) * _1409);
            float3 _4990;
            do
            {
                float3 _3291 = _1455 - _697.origin_range.xyz;
                float _3296 = dot(_3291, _697.dir_surface.xyz);
                if ((_3296 <= 0.0) || (_3296 > _697.origin_range.w))
                {
                    _4990 = float3(0.0);
                    break;
                }
                float2 _3333 = float2(dot(_3291, _697.right_width.xyz), -dot(_3291, _697.up_height.xyz)) / (float2(_697.right_width.w, _697.up_height.w) * ((_697.light_flags.w != 0u) ? 1.0 : (_3296 / _697.origin_range.w)));
                float2 _3345 = ((float2(0.5) + (_3333 * 0.5)) * _697.mask_transform.xy) + _697.mask_transform.zw;
                float2 _4884;
                float _4957;
                if (_697.light_flags.x != 0u)
                {
                    _4957 = 1.0;
                    _4884 = fract(_3345);
                }
                else
                {
                    float2 _3267 = fast::max(abs(_3333), abs((_3345 * 2.0) - float2(1.0)));
                    float _3367 = 1.0 - smoothstep(0.939999997615814208984375, 1.0, fast::max(_3267.x, _3267.y));
                    if (_3367 <= 0.0)
                    {
                        _4990 = float3(0.0);
                        break;
                    }
                    _4957 = _3367;
                    _4884 = fast::clamp(_3345, float2(0.0), float2(1.0));
                }
                float3 _3385 = fast::clamp(mask_tex.sample(mask_samp, _4884, level(0.0)).xyz, float3(0.0), float3(1.0));
                if (!any(_3385 > float3(0.0)))
                {
                    _4990 = float3(0.0);
                    break;
                }
                float _4989;
                if ((_697.depth_flags.w == 1u) && ((_182.flags & 2u) != 0u))
                {
                    float _4935;
                    do
                    {
                        float _3478 = dot(_1455 - _182.camera_pos.xyz, _197.forward_falloff.xyz);
                        if (_3478 >= _197.splits.w)
                        {
                            _4935 = 1.0;
                            break;
                        }
                        int _3499 = (_3478 > _197.splits.z) ? 3 : ((_3478 > _197.splits.y) ? 2 : int(_3478 > _197.splits.x));
                        float4x4 _3450 = transpose(_197.cascade_vp[_3499]);
                        float _4903;
                        do
                        {
                            float _3596 = (_3499 < 0) ? _182.shadow_texel_bias.z : _182.shadow_texel_bias.x;
                            float _4885;
                            if (_3499 < 0)
                            {
                                float _3608 = fast::max(_182.lamp_dir_outer[_182.shadow_lamp].w, 0.001000000047497451305389404296875);
                                _4885 = (((fast::max(0.0, (_197.cascade_vp[_3499] * float4(_1455, 1.0)).w) * _3596) * 2.0) * sqrt(fast::clamp(1.0 - (_3608 * _3608), 0.0, 1.0))) / _3608;
                            }
                            else
                            {
                                _4885 = _197.world_texel[max(0, _3499)];
                            }
                            float3 _3649 = _1455 + (_182.sun_dir_and_intensity.xyz * ((_4885 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_182.sun_dir_and_intensity.xyz, _182.sun_dir_and_intensity.xyz) * dot(_182.sun_dir_and_intensity.xyz, _182.sun_dir_and_intensity.xyz)), 0.0, 1.0))));
                            float4 _3655 = _197.cascade_vp[_3499] * float4(_3649, 1.0);
                            float4 _3558 = _3655;
                            if (_3558.w <= 0.0)
                            {
                                _4903 = 1.0;
                                break;
                            }
                            float3 _3666 = _3655.xyz / float3(_3558.w);
                            float3 _3559 = _3666;
                            float2 _3671 = (_3666.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_3671 < float2(0.0)) || any(_3671 > float2(1.0))) || (_3559.z < 0.0)) || (_3559.z > 1.0))
                            {
                                _4903 = 1.0;
                                break;
                            }
                            float4 _3695 = _197.cascade_vp[_3499] * float4(0.0);
                            float4 _3561 = _3695;
                            float4 _3702 = _197.cascade_vp[_3499] * float4(0.0);
                            float4 _3562 = _3702;
                            float3 _3563 = (_3695.xyz - (_3666 * _3561.w)) * float3(0.5, -0.5, 1.0);
                            float3 _3564 = (_3702.xyz - (_3666 * _3562.w)) * float3(0.5, -0.5, 1.0);
                            float _3729 = (_3563.x * _3564.y) - (_3563.y * _3564.x);
                            float2 _3761 = select(fast::clamp(float2((_3563.z * _3564.y) - (_3563.y * _3564.z), (_3563.x * _3564.z) - (_3563.z * _3564.x)) / float2(_3729), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3729) < 9.9999999600419720025001879548654e-13));
                            float _3778 = (_3559.z - ((_3499 < 0) ? _182.shadow_texel_bias.w : _182.shadow_texel_bias.y)) - dot(abs(_3761), float2(_3596) * 0.550000011920928955078125);
                            float _4892;
                            if ((_197.up_pcss.w > 0.0) && (_3499 <= 0))
                            {
                                float _4887;
                                float _4888;
                                _4888 = 0.0;
                                _4887 = 0.0;
                                float _5237;
                                float _5238;
                                for (int _4886 = 0; _4886 < 16; _4888 = _5238, _4887 = _5237, _4886++)
                                {
                                    float _3907 = (float(_4886) * 2.3999631404876708984375) + _1536;
                                    float2 _3796 = (float2(cos(_3907), sin(_3907)) * sqrt((float(_4886) + 0.5) * 0.0625)) * (6.0 * _3596);
                                    float2 _3799 = _3671 + _3796;
                                    float _4898;
                                    do
                                    {
                                        if (_3499 < 0)
                                        {
                                            _4898 = spot_depth.sample(spot_samp, _3799, level(0.0)).x;
                                            break;
                                        }
                                        float3 _3942 = float3(_3799, float(_3499));
                                        _4898 = sun_depth.sample(sun_samp, _3942.xy, uint(rint(_3942.z)), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_4898 < (_3778 + dot(_3761, _3796)))
                                    {
                                        _5238 = _4888 + ((_3499 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4898 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _182.lamp_pos_radius[min(5u, _182.shadow_lamp)].w)))))) : _4898);
                                        _5237 = _4887 + 1.0;
                                    }
                                    else
                                    {
                                        _5238 = _4888;
                                        _5237 = _4887;
                                    }
                                }
                                float _4893;
                                if (_4887 > 0.0)
                                {
                                    float _3841 = _4888 / _4887;
                                    _4893 = fast::clamp(0.800000011920928955078125 + (((_3499 < 0) ? ((_3558.w - _3841) / fast::max(_3841, 0.1500000059604644775390625)) : ((_3559.z - _3841) / length(_3450[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _4893 = 1.7000000476837158203125;
                                }
                                _4892 = _4893;
                            }
                            else
                            {
                                _4892 = 1.7000000476837158203125;
                            }
                            float _4890;
                            _4890 = 0.0;
                            float _3891;
                            for (int _4889 = 0; _4889 < 16; _4890 = _3891, _4889++)
                            {
                                float _3954 = (float(_4889) * 2.3999631404876708984375) + _1536;
                                float2 _3878 = (float2(cos(_3954), sin(_3954)) * sqrt((float(_4889) + 0.5) * 0.0625)) * (_3596 * _4892);
                                float2 _3886 = _3671 + _3878;
                                float _4895;
                                do
                                {
                                    if (_3499 < 0)
                                    {
                                        _4895 = spot_depth.sample(spot_samp, _3886, level(0.0)).x;
                                        break;
                                    }
                                    float3 _3989 = float3(_3886, float(_3499));
                                    _4895 = sun_depth.sample(sun_samp, _3989.xy, uint(rint(_3989.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                _3891 = _4890 + step(_3778 + dot(_3761, _3878), _4895);
                            }
                            _4903 = _4890 * 0.0625;
                            break;
                        } while(false);
                        float _3522 = smoothstep(_197.splits[_3499] * 0.89999997615814208984375, _197.splits[_3499], _3478);
                        float _4934;
                        if (_3522 > 0.0)
                        {
                            float _4933;
                            if (_3499 < 3)
                            {
                                int _3530 = _3499 + 1;
                                int _3532 = _3499 + 1;
                                float4x4 _3460 = transpose(_197.cascade_vp[_3532]);
                                float _4922;
                                do
                                {
                                    float _4039 = (_3530 < 0) ? _182.shadow_texel_bias.z : _182.shadow_texel_bias.x;
                                    float _4904;
                                    if (_3530 < 0)
                                    {
                                        float _4051 = fast::max(_182.lamp_dir_outer[_182.shadow_lamp].w, 0.001000000047497451305389404296875);
                                        _4904 = (((fast::max(0.0, (_197.cascade_vp[_3532] * float4(_1455, 1.0)).w) * _4039) * 2.0) * sqrt(fast::clamp(1.0 - (_4051 * _4051), 0.0, 1.0))) / _4051;
                                    }
                                    else
                                    {
                                        _4904 = _197.world_texel[max(0, _3530)];
                                    }
                                    float3 _4092 = _1455 + (_182.sun_dir_and_intensity.xyz * ((_4904 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_182.sun_dir_and_intensity.xyz, _182.sun_dir_and_intensity.xyz) * dot(_182.sun_dir_and_intensity.xyz, _182.sun_dir_and_intensity.xyz)), 0.0, 1.0))));
                                    float4 _4098 = _197.cascade_vp[_3532] * float4(_4092, 1.0);
                                    float4 _4001 = _4098;
                                    if (_4001.w <= 0.0)
                                    {
                                        _4922 = 1.0;
                                        break;
                                    }
                                    float3 _4109 = _4098.xyz / float3(_4001.w);
                                    float3 _4002 = _4109;
                                    float2 _4114 = (_4109.xy * float2(0.5, -0.5)) + float2(0.5);
                                    if (((any(_4114 < float2(0.0)) || any(_4114 > float2(1.0))) || (_4002.z < 0.0)) || (_4002.z > 1.0))
                                    {
                                        _4922 = 1.0;
                                        break;
                                    }
                                    float4 _4138 = _197.cascade_vp[_3532] * float4(0.0);
                                    float4 _4004 = _4138;
                                    float4 _4145 = _197.cascade_vp[_3532] * float4(0.0);
                                    float4 _4005 = _4145;
                                    float3 _4006 = (_4138.xyz - (_4109 * _4004.w)) * float3(0.5, -0.5, 1.0);
                                    float3 _4007 = (_4145.xyz - (_4109 * _4005.w)) * float3(0.5, -0.5, 1.0);
                                    float _4172 = (_4006.x * _4007.y) - (_4006.y * _4007.x);
                                    float2 _4204 = select(fast::clamp(float2((_4006.z * _4007.y) - (_4006.y * _4007.z), (_4006.x * _4007.z) - (_4006.z * _4007.x)) / float2(_4172), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4172) < 9.9999999600419720025001879548654e-13));
                                    float _4221 = (_4002.z - ((_3530 < 0) ? _182.shadow_texel_bias.w : _182.shadow_texel_bias.y)) - dot(abs(_4204), float2(_4039) * 0.550000011920928955078125);
                                    float _4911;
                                    if ((_197.up_pcss.w > 0.0) && (_3530 <= 0))
                                    {
                                        float _4906;
                                        float _4907;
                                        _4907 = 0.0;
                                        _4906 = 0.0;
                                        float _5242;
                                        float _5243;
                                        for (int _4905 = 0; _4905 < 16; _4907 = _5243, _4906 = _5242, _4905++)
                                        {
                                            float _4350 = (float(_4905) * 2.3999631404876708984375) + _1536;
                                            float2 _4239 = (float2(cos(_4350), sin(_4350)) * sqrt((float(_4905) + 0.5) * 0.0625)) * (6.0 * _4039);
                                            float2 _4242 = _4114 + _4239;
                                            float _4917;
                                            do
                                            {
                                                if (_3530 < 0)
                                                {
                                                    _4917 = spot_depth.sample(spot_samp, _4242, level(0.0)).x;
                                                    break;
                                                }
                                                float3 _4385 = float3(_4242, float(_3530));
                                                _4917 = sun_depth.sample(sun_samp, _4385.xy, uint(rint(_4385.z)), level(0.0)).x;
                                                break;
                                            } while(false);
                                            if (_4917 < (_4221 + dot(_4204, _4239)))
                                            {
                                                _5243 = _4907 + ((_3530 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4917 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _182.lamp_pos_radius[min(5u, _182.shadow_lamp)].w)))))) : _4917);
                                                _5242 = _4906 + 1.0;
                                            }
                                            else
                                            {
                                                _5243 = _4907;
                                                _5242 = _4906;
                                            }
                                        }
                                        float _4912;
                                        if (_4906 > 0.0)
                                        {
                                            float _4284 = _4907 / _4906;
                                            _4912 = fast::clamp(0.800000011920928955078125 + (((_3530 < 0) ? ((_4001.w - _4284) / fast::max(_4284, 0.1500000059604644775390625)) : ((_4002.z - _4284) / length(_3460[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                                        }
                                        else
                                        {
                                            _4912 = 1.7000000476837158203125;
                                        }
                                        _4911 = _4912;
                                    }
                                    else
                                    {
                                        _4911 = 1.7000000476837158203125;
                                    }
                                    float _4909;
                                    _4909 = 0.0;
                                    float _4334;
                                    for (int _4908 = 0; _4908 < 16; _4909 = _4334, _4908++)
                                    {
                                        float _4397 = (float(_4908) * 2.3999631404876708984375) + _1536;
                                        float2 _4321 = (float2(cos(_4397), sin(_4397)) * sqrt((float(_4908) + 0.5) * 0.0625)) * (_4039 * _4911);
                                        float2 _4329 = _4114 + _4321;
                                        float _4914;
                                        do
                                        {
                                            if (_3530 < 0)
                                            {
                                                _4914 = spot_depth.sample(spot_samp, _4329, level(0.0)).x;
                                                break;
                                            }
                                            float3 _4432 = float3(_4329, float(_3530));
                                            _4914 = sun_depth.sample(sun_samp, _4432.xy, uint(rint(_4432.z)), level(0.0)).x;
                                            break;
                                        } while(false);
                                        _4334 = _4909 + step(_4221 + dot(_4204, _4321), _4914);
                                    }
                                    _4922 = _4909 * 0.0625;
                                    break;
                                } while(false);
                                _4933 = _4922;
                            }
                            else
                            {
                                _4933 = 1.0;
                            }
                            _4934 = mix(_4903, _4933, _3522);
                        }
                        else
                        {
                            _4934 = _4903;
                        }
                        _4935 = _4934;
                        break;
                    } while(false);
                    _4989 = _4935;
                }
                else
                {
                    _4989 = 1.0;
                }
                float _4988;
                if ((_697.depth_flags.w == 2u) && (_182.shadow_lamp < _182.lamp_count))
                {
                    float3 _3423 = -_182.lamp_dir_outer[_182.shadow_lamp].xyz;
                    float _4954;
                    do
                    {
                        float _4494 = fast::max(_182.lamp_dir_outer[_182.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float3 _4535 = _1455 + (_3423 * ((((((fast::max(0.0, (_182.spot_light_vp * float4(_1455, 1.0)).w) * _182.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_4494 * _4494), 0.0, 1.0))) / _4494) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_3423, _3423) * dot(_3423, _3423)), 0.0, 1.0))));
                        float4 _4541 = _182.spot_light_vp * float4(_4535, 1.0);
                        float4 _4444 = _4541;
                        if (_4444.w <= 0.0)
                        {
                            _4954 = 1.0;
                            break;
                        }
                        float3 _4552 = _4541.xyz / float3(_4444.w);
                        float3 _4445 = _4552;
                        float2 _4557 = (_4552.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4557 < float2(0.0)) || any(_4557 > float2(1.0))) || (_4445.z < 0.0)) || (_4445.z > 1.0))
                        {
                            _4954 = 1.0;
                            break;
                        }
                        float4 _4581 = _182.spot_light_vp * float4(0.0);
                        float4 _4447 = _4581;
                        float4 _4588 = _182.spot_light_vp * float4(0.0);
                        float4 _4448 = _4588;
                        float3 _4449 = (_4581.xyz - (_4552 * _4447.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4450 = (_4588.xyz - (_4552 * _4448.w)) * float3(0.5, -0.5, 1.0);
                        float _4615 = (_4449.x * _4450.y) - (_4449.y * _4450.x);
                        float2 _4647 = select(fast::clamp(float2((_4449.z * _4450.y) - (_4449.y * _4450.z), (_4449.x * _4450.z) - (_4449.z * _4450.x)) / float2(_4615), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4615) < 9.9999999600419720025001879548654e-13));
                        float _4664 = (_4445.z - _182.shadow_texel_bias.w) - dot(abs(_4647), float2(_182.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _4943;
                        if (_197.up_pcss.w > 0.0)
                        {
                            float _4938;
                            float _4939;
                            _4939 = 0.0;
                            _4938 = 0.0;
                            float _5247;
                            float _5248;
                            for (int _4937 = 0; _4937 < 16; _4939 = _5248, _4938 = _5247, _4937++)
                            {
                                float _4818;
                                float _4793 = (float(_4937) * 2.3999631404876708984375) + _1536;
                                float2 _4682 = (float2(cos(_4793), sin(_4793)) * sqrt((float(_4937) + 0.5) * 0.0625)) * (6.0 * _182.shadow_texel_bias.z);
                                do
                                {
                                    _4818 = spot_depth.sample(spot_samp, (_4557 + _4682), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4818 < (_4664 + dot(_4647, _4682)))
                                {
                                    _5248 = _4939 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4818 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _182.lamp_pos_radius[min(5u, _182.shadow_lamp)].w))))));
                                    _5247 = _4938 + 1.0;
                                }
                                else
                                {
                                    _5248 = _4939;
                                    _5247 = _4938;
                                }
                            }
                            float _4944;
                            if (_4938 > 0.0)
                            {
                                float _4727 = _4939 / _4938;
                                _4944 = fast::clamp(0.800000011920928955078125 + (((_4444.w - _4727) / fast::max(_4727, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _4944 = 1.7000000476837158203125;
                            }
                            _4943 = _4944;
                        }
                        else
                        {
                            _4943 = 1.7000000476837158203125;
                        }
                        float _4941;
                        _4941 = 0.0;
                        float _4777;
                        for (int _4940 = 0; _4940 < 16; _4941 = _4777, _4940++)
                        {
                            float _4865;
                            float _4840 = (float(_4940) * 2.3999631404876708984375) + _1536;
                            float2 _4764 = (float2(cos(_4840), sin(_4840)) * sqrt((float(_4940) + 0.5) * 0.0625)) * (_182.shadow_texel_bias.z * _4943);
                            do
                            {
                                _4865 = spot_depth.sample(spot_samp, (_4557 + _4764), level(0.0)).x;
                                break;
                            } while(false);
                            _4777 = _4941 + step(_4664 + dot(_4647, _4764), _4865);
                        }
                        _4954 = _4941 * 0.0625;
                        break;
                    } while(false);
                    _4988 = _4954;
                }
                else
                {
                    _4988 = _4989;
                }
                _4990 = (_697.color_scatter.xyz * _3385) * (_4957 * _4988);
                break;
            } while(false);
            _1484 = _4882 + (_4990 * (_4992 * (1.0 - _1474)));
            _1487 = _4992 * _1474;
        }
        _5202 = float4(_4882 * (((1.0 - (_697.medium.y * _697.medium.y)) / (12.56637096405029296875 * powr(fast::max(9.9999997473787516355514526367188e-05, (1.0 + (_697.medium.y * _697.medium.y)) - ((2.0 * _697.medium.y) * dot(-_1520, _697.dir_surface.xyz))), 1.5))) * _697.color_scatter.w), 0.0);
        break;
    } while(false);
    out._entryPointOutput = _5202;
    return out;
}
