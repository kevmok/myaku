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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant AtmosphereLightUniform& _788 [[buffer(0)]], constant PbrSceneUniform& _218 [[buffer(1)]], constant CascadeUniform& _233 [[buffer(2)]], texture2d<float> main_depth [[texture(0)]], texture2d_array<float> sun_depth [[texture(1)]], texture2d<float> spot_depth [[texture(2)]], texture2d<float> mask_tex [[texture(3)]], sampler depth_samp [[sampler(0)]], sampler sun_samp [[sampler(1)]], sampler spot_samp [[sampler(2)]], sampler mask_samp [[sampler(3)]])
{
    fs_main_out out = {};
    float4 _6318;
    do
    {
        float4 _1709 = main_depth.sample(depth_samp, in.uv, level(0.0));
        float _1710 = _1709.x;
        bool _1995 = (_788.depth_flags.x == 0u) ? (_1710 == 1.0) : (_1710 == 0.0);
        bool _1718 = _788.depth_flags.y != 0u;
        float3 _2012 = fast::normalize((_788.orientation_inv_vp * select(float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0), float4(0.0, 0.0, 1.0, 0.0), bool4(_1718))).xyz);
        float2 _1727 = in.uv / _218.inv_screen;
        float _2023 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(_1727), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        if (_788.depth_flags.z == 1u)
        {
            if (_1995)
            {
                float _2047 = fast::clamp(dot(_2012, _788.planet_radius.xyz), -1.0, 1.0);
                float _2052 = acos(_2047) - _788.planet_radius.w;
                float3 _2057 = _2012 - (_788.planet_radius.xyz * _2047);
                float _2069 = fast::clamp(dot(_2057, _218.sun_dir_and_intensity.xyz) * rsqrt(fast::max(9.9999999392252902907785028219223e-09, dot(_2057, _2057))), 0.0, 1.0);
                float3 _2091 = mix(_788.rim_thickness.xyz, _788.sun_rim_gain.xyz, float3(_2069 * _2069)) * ((1.0 - smoothstep(0.0, _788.rim_thickness.w, abs(_2052))) * _788.sun_rim_gain.w);
                float3 _6317;
                if (_788.light_flags.z != 0u)
                {
                    _6317 = _2091 + (_788.disc_softness.xyz * (1.0 - smoothstep(-_788.disc_softness.w, _788.disc_softness.w, _2052)));
                }
                else
                {
                    _6317 = _2091;
                }
                _6318 = float4(_6317, 0.0);
                break;
            }
            if (_788.dir_surface.w <= 0.0)
            {
                _6318 = float4(0.0);
                break;
            }
            float4 _2124 = _788.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1710, 1.0);
            float4 _2112 = _2124;
            float3 _2130 = _2124.xyz / float3(_2112.w);
            float2 _1753 = float2(_218.inv_screen.x, 0.0);
            float3 _6207;
            do
            {
                float4 _2162 = main_depth.sample(depth_samp, (in.uv - _1753), level(0.0));
                float _2163 = _2162.x;
                float4 _2170 = main_depth.sample(depth_samp, (in.uv + _1753), level(0.0));
                float _2171 = _2170.x;
                bool _2174 = _788.depth_flags.x == 0u;
                bool _2184 = all((in.uv - _1753) >= float2(0.0)) && (!(_2174 ? (_2163 == 1.0) : (_2163 == 0.0)));
                bool _2194 = all((in.uv + _1753) <= float2(1.0)) && (!(_2174 ? (_2171 == 1.0) : (_2171 == 0.0)));
                if ((!_2184) && (!_2194))
                {
                    _6207 = float3(0.0);
                    break;
                }
                float _2205 = abs(_2163 - _1710);
                float _2209 = abs(_2171 - _1710);
                if ((!_2194) || (_2184 && (_2174 ? (_2205 < _2209) : ((_2205 * _2171) < (_2209 * _2163)))))
                {
                    float4 _2273 = _788.inv_view_proj * float4(((in.uv - _1753) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _2163, 1.0);
                    float4 _2261 = _2273;
                    _6207 = _2130 - (_2273.xyz / float3(_2261.w));
                    break;
                }
                float4 _2297 = _788.inv_view_proj * float4(((in.uv + _1753) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _2171, 1.0);
                float4 _2285 = _2297;
                _6207 = (_2297.xyz / float3(_2285.w)) - _2130;
                break;
            } while(false);
            float2 _1760 = float2(0.0, _218.inv_screen.y);
            float3 _6208;
            do
            {
                float4 _2335 = main_depth.sample(depth_samp, (in.uv - _1760), level(0.0));
                float _2336 = _2335.x;
                float4 _2343 = main_depth.sample(depth_samp, (in.uv + _1760), level(0.0));
                float _2344 = _2343.x;
                bool _2347 = _788.depth_flags.x == 0u;
                bool _2357 = all((in.uv - _1760) >= float2(0.0)) && (!(_2347 ? (_2336 == 1.0) : (_2336 == 0.0)));
                bool _2367 = all((in.uv + _1760) <= float2(1.0)) && (!(_2347 ? (_2344 == 1.0) : (_2344 == 0.0)));
                if ((!_2357) && (!_2367))
                {
                    _6208 = float3(0.0);
                    break;
                }
                float _2378 = abs(_2336 - _1710);
                float _2382 = abs(_2344 - _1710);
                if ((!_2367) || (_2357 && (_2347 ? (_2378 < _2382) : ((_2378 * _2344) < (_2382 * _2336)))))
                {
                    float4 _2446 = _788.inv_view_proj * float4(((in.uv - _1760) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _2336, 1.0);
                    float4 _2434 = _2446;
                    _6208 = _2130 - (_2446.xyz / float3(_2434.w));
                    break;
                }
                float4 _2470 = _788.inv_view_proj * float4(((in.uv + _1760) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _2344, 1.0);
                float4 _2458 = _2470;
                _6208 = (_2470.xyz / float3(_2458.w)) - _2130;
                break;
            } while(false);
            float3 _1767 = cross(_6208, _6207);
            if (dot(_1767, _1767) < 1.0000000195414813782625560981111e-24)
            {
                _6318 = float4(0.0);
                break;
            }
            float3 _1775 = fast::normalize(_1767);
            float3 _6209;
            if (dot(_1775, _2012) > 0.0)
            {
                _6209 = -_1775;
            }
            else
            {
                _6209 = _1775;
            }
            float3 _6316;
            do
            {
                float3 _2516 = _2130 - _788.origin_range.xyz;
                float _2521 = dot(_2516, _788.dir_surface.xyz);
                if ((_2521 <= 0.0) || (_2521 > _788.origin_range.w))
                {
                    _6316 = float3(0.0);
                    break;
                }
                float2 _2558 = float2(dot(_2516, _788.right_width.xyz), -dot(_2516, _788.up_height.xyz)) / (float2(_788.right_width.w, _788.up_height.w) * ((_788.light_flags.w != 0u) ? 1.0 : (_2521 / _788.origin_range.w)));
                float2 _2570 = ((float2(0.5) + (_2558 * 0.5)) * _788.mask_transform.xy) + _788.mask_transform.zw;
                float2 _6210;
                float _6283;
                if (_788.light_flags.x != 0u)
                {
                    _6283 = 1.0;
                    _6210 = fract(_2570);
                }
                else
                {
                    float2 _2490 = fast::max(abs(_2558), abs((_2570 * 2.0) - float2(1.0)));
                    float _2592 = 1.0 - smoothstep(0.939999997615814208984375, 1.0, fast::max(_2490.x, _2490.y));
                    if (_2592 <= 0.0)
                    {
                        _6316 = float3(0.0);
                        break;
                    }
                    _6283 = _2592;
                    _6210 = fast::clamp(_2570, float2(0.0), float2(1.0));
                }
                float3 _2610 = fast::clamp(mask_tex.sample(mask_samp, _6210, level(0.0)).xyz, float3(0.0), float3(1.0));
                if (!any(_2610 > float3(0.0)))
                {
                    _6316 = float3(0.0);
                    break;
                }
                bool _2619 = _788.depth_flags.z != 1u;
                float _6315;
                if ((_788.depth_flags.w == 1u) && ((_218.flags & 2u) != 0u))
                {
                    float3 _2635 = select(_6209, _218.sun_dir_and_intensity.xyz, bool3(_2619));
                    float _6261;
                    do
                    {
                        float _2726 = dot(_2130 - _218.camera_pos.xyz, _233.forward_falloff.xyz);
                        if (_2726 >= _233.splits.w)
                        {
                            _6261 = 1.0;
                            break;
                        }
                        int _2747 = (_2726 > _233.splits.z) ? 3 : ((_2726 > _233.splits.y) ? 2 : int(_2726 > _233.splits.x));
                        float4x4 _2698 = transpose(_233.cascade_vp[_2747]);
                        float _6229;
                        do
                        {
                            float _2844 = (_2747 < 0) ? _218.shadow_texel_bias.z : _218.shadow_texel_bias.x;
                            float _6211;
                            if (_2747 < 0)
                            {
                                float _2856 = fast::max(_218.lamp_dir_outer[_218.shadow_lamp].w, 0.001000000047497451305389404296875);
                                _6211 = (((fast::max(0.0, (_233.cascade_vp[_2747] * float4(_2130, 1.0)).w) * _2844) * 2.0) * sqrt(fast::clamp(1.0 - (_2856 * _2856), 0.0, 1.0))) / _2856;
                            }
                            else
                            {
                                _6211 = _233.world_texel[max(0, _2747)];
                            }
                            float4 _2903 = _233.cascade_vp[_2747] * float4(_2130 + (_2635 * ((_6211 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2635, _218.sun_dir_and_intensity.xyz) * dot(_2635, _218.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                            float4 _2806 = _2903;
                            if (_2806.w <= 0.0)
                            {
                                _6229 = 1.0;
                                break;
                            }
                            float3 _2914 = _2903.xyz / float3(_2806.w);
                            float3 _2807 = _2914;
                            float2 _2919 = (_2914.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_2919 < float2(0.0)) || any(_2919 > float2(1.0))) || (_2807.z < 0.0)) || (_2807.z > 1.0))
                            {
                                _6229 = 1.0;
                                break;
                            }
                            float4 _2943 = _233.cascade_vp[_2747] * float4(_6207, 0.0);
                            float4 _2809 = _2943;
                            float4 _2950 = _233.cascade_vp[_2747] * float4(_6208, 0.0);
                            float4 _2810 = _2950;
                            float3 _2811 = (_2943.xyz - (_2914 * _2809.w)) * float3(0.5, -0.5, 1.0);
                            float3 _2812 = (_2950.xyz - (_2914 * _2810.w)) * float3(0.5, -0.5, 1.0);
                            float _2977 = (_2811.x * _2812.y) - (_2811.y * _2812.x);
                            float2 _3009 = select(fast::clamp(float2((_2811.z * _2812.y) - (_2811.y * _2812.z), (_2811.x * _2812.z) - (_2811.z * _2812.x)) / float2(_2977), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_2977) < 9.9999999600419720025001879548654e-13));
                            float _3026 = (_2807.z - ((_2747 < 0) ? _218.shadow_texel_bias.w : _218.shadow_texel_bias.y)) - dot(abs(_3009), float2(_2844) * 0.550000011920928955078125);
                            float _6218;
                            if ((_233.up_pcss.w > 0.0) && (_2747 <= 0))
                            {
                                float _6213;
                                float _6214;
                                _6214 = 0.0;
                                _6213 = 0.0;
                                float _6368;
                                float _6369;
                                for (int _6212 = 0; _6212 < 16; _6214 = _6369, _6213 = _6368, _6212++)
                                {
                                    float _3155 = (float(_6212) * 2.3999631404876708984375) + _2023;
                                    float2 _3044 = (float2(cos(_3155), sin(_3155)) * sqrt((float(_6212) + 0.5) * 0.0625)) * (6.0 * _2844);
                                    float2 _3047 = _2919 + _3044;
                                    float _6224;
                                    do
                                    {
                                        if (_2747 < 0)
                                        {
                                            _6224 = spot_depth.sample(spot_samp, _3047, level(0.0)).x;
                                            break;
                                        }
                                        float3 _3190 = float3(_3047, float(_2747));
                                        _6224 = sun_depth.sample(sun_samp, _3190.xy, uint(rint(_3190.z)), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_6224 < (_3026 + dot(_3009, _3044)))
                                    {
                                        _6369 = _6214 + ((_2747 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6224 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _218.lamp_pos_radius[min(5u, _218.shadow_lamp)].w)))))) : _6224);
                                        _6368 = _6213 + 1.0;
                                    }
                                    else
                                    {
                                        _6369 = _6214;
                                        _6368 = _6213;
                                    }
                                }
                                float _6219;
                                if (_6213 > 0.0)
                                {
                                    float _3089 = _6214 / _6213;
                                    _6219 = fast::clamp(0.800000011920928955078125 + (((_2747 < 0) ? ((_2806.w - _3089) / fast::max(_3089, 0.1500000059604644775390625)) : ((_2807.z - _3089) / length(_2698[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _6219 = 1.7000000476837158203125;
                                }
                                _6218 = _6219;
                            }
                            else
                            {
                                _6218 = 1.7000000476837158203125;
                            }
                            float _6216;
                            _6216 = 0.0;
                            float _3139;
                            for (int _6215 = 0; _6215 < 16; _6216 = _3139, _6215++)
                            {
                                float _3202 = (float(_6215) * 2.3999631404876708984375) + _2023;
                                float2 _3126 = (float2(cos(_3202), sin(_3202)) * sqrt((float(_6215) + 0.5) * 0.0625)) * (_2844 * _6218);
                                float2 _3134 = _2919 + _3126;
                                float _6221;
                                do
                                {
                                    if (_2747 < 0)
                                    {
                                        _6221 = spot_depth.sample(spot_samp, _3134, level(0.0)).x;
                                        break;
                                    }
                                    float3 _3237 = float3(_3134, float(_2747));
                                    _6221 = sun_depth.sample(sun_samp, _3237.xy, uint(rint(_3237.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                _3139 = _6216 + step(_3026 + dot(_3009, _3126), _6221);
                            }
                            _6229 = _6216 * 0.0625;
                            break;
                        } while(false);
                        float _2770 = smoothstep(_233.splits[_2747] * 0.89999997615814208984375, _233.splits[_2747], _2726);
                        float _6260;
                        if (_2770 > 0.0)
                        {
                            float _6259;
                            if (_2747 < 3)
                            {
                                int _2778 = _2747 + 1;
                                int _2780 = _2747 + 1;
                                float4x4 _2708 = transpose(_233.cascade_vp[_2780]);
                                float _6248;
                                do
                                {
                                    float _3287 = (_2778 < 0) ? _218.shadow_texel_bias.z : _218.shadow_texel_bias.x;
                                    float _6230;
                                    if (_2778 < 0)
                                    {
                                        float _3299 = fast::max(_218.lamp_dir_outer[_218.shadow_lamp].w, 0.001000000047497451305389404296875);
                                        _6230 = (((fast::max(0.0, (_233.cascade_vp[_2780] * float4(_2130, 1.0)).w) * _3287) * 2.0) * sqrt(fast::clamp(1.0 - (_3299 * _3299), 0.0, 1.0))) / _3299;
                                    }
                                    else
                                    {
                                        _6230 = _233.world_texel[max(0, _2778)];
                                    }
                                    float4 _3346 = _233.cascade_vp[_2780] * float4(_2130 + (_2635 * ((_6230 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2635, _218.sun_dir_and_intensity.xyz) * dot(_2635, _218.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                                    float4 _3249 = _3346;
                                    if (_3249.w <= 0.0)
                                    {
                                        _6248 = 1.0;
                                        break;
                                    }
                                    float3 _3357 = _3346.xyz / float3(_3249.w);
                                    float3 _3250 = _3357;
                                    float2 _3362 = (_3357.xy * float2(0.5, -0.5)) + float2(0.5);
                                    if (((any(_3362 < float2(0.0)) || any(_3362 > float2(1.0))) || (_3250.z < 0.0)) || (_3250.z > 1.0))
                                    {
                                        _6248 = 1.0;
                                        break;
                                    }
                                    float4 _3386 = _233.cascade_vp[_2780] * float4(_6207, 0.0);
                                    float4 _3252 = _3386;
                                    float4 _3393 = _233.cascade_vp[_2780] * float4(_6208, 0.0);
                                    float4 _3253 = _3393;
                                    float3 _3254 = (_3386.xyz - (_3357 * _3252.w)) * float3(0.5, -0.5, 1.0);
                                    float3 _3255 = (_3393.xyz - (_3357 * _3253.w)) * float3(0.5, -0.5, 1.0);
                                    float _3420 = (_3254.x * _3255.y) - (_3254.y * _3255.x);
                                    float2 _3452 = select(fast::clamp(float2((_3254.z * _3255.y) - (_3254.y * _3255.z), (_3254.x * _3255.z) - (_3254.z * _3255.x)) / float2(_3420), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3420) < 9.9999999600419720025001879548654e-13));
                                    float _3469 = (_3250.z - ((_2778 < 0) ? _218.shadow_texel_bias.w : _218.shadow_texel_bias.y)) - dot(abs(_3452), float2(_3287) * 0.550000011920928955078125);
                                    float _6237;
                                    if ((_233.up_pcss.w > 0.0) && (_2778 <= 0))
                                    {
                                        float _6232;
                                        float _6233;
                                        _6233 = 0.0;
                                        _6232 = 0.0;
                                        float _6373;
                                        float _6374;
                                        for (int _6231 = 0; _6231 < 16; _6233 = _6374, _6232 = _6373, _6231++)
                                        {
                                            float _3598 = (float(_6231) * 2.3999631404876708984375) + _2023;
                                            float2 _3487 = (float2(cos(_3598), sin(_3598)) * sqrt((float(_6231) + 0.5) * 0.0625)) * (6.0 * _3287);
                                            float2 _3490 = _3362 + _3487;
                                            float _6243;
                                            do
                                            {
                                                if (_2778 < 0)
                                                {
                                                    _6243 = spot_depth.sample(spot_samp, _3490, level(0.0)).x;
                                                    break;
                                                }
                                                float3 _3633 = float3(_3490, float(_2778));
                                                _6243 = sun_depth.sample(sun_samp, _3633.xy, uint(rint(_3633.z)), level(0.0)).x;
                                                break;
                                            } while(false);
                                            if (_6243 < (_3469 + dot(_3452, _3487)))
                                            {
                                                _6374 = _6233 + ((_2778 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6243 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _218.lamp_pos_radius[min(5u, _218.shadow_lamp)].w)))))) : _6243);
                                                _6373 = _6232 + 1.0;
                                            }
                                            else
                                            {
                                                _6374 = _6233;
                                                _6373 = _6232;
                                            }
                                        }
                                        float _6238;
                                        if (_6232 > 0.0)
                                        {
                                            float _3532 = _6233 / _6232;
                                            _6238 = fast::clamp(0.800000011920928955078125 + (((_2778 < 0) ? ((_3249.w - _3532) / fast::max(_3532, 0.1500000059604644775390625)) : ((_3250.z - _3532) / length(_2708[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                                        }
                                        else
                                        {
                                            _6238 = 1.7000000476837158203125;
                                        }
                                        _6237 = _6238;
                                    }
                                    else
                                    {
                                        _6237 = 1.7000000476837158203125;
                                    }
                                    float _6235;
                                    _6235 = 0.0;
                                    float _3582;
                                    for (int _6234 = 0; _6234 < 16; _6235 = _3582, _6234++)
                                    {
                                        float _3645 = (float(_6234) * 2.3999631404876708984375) + _2023;
                                        float2 _3569 = (float2(cos(_3645), sin(_3645)) * sqrt((float(_6234) + 0.5) * 0.0625)) * (_3287 * _6237);
                                        float2 _3577 = _3362 + _3569;
                                        float _6240;
                                        do
                                        {
                                            if (_2778 < 0)
                                            {
                                                _6240 = spot_depth.sample(spot_samp, _3577, level(0.0)).x;
                                                break;
                                            }
                                            float3 _3680 = float3(_3577, float(_2778));
                                            _6240 = sun_depth.sample(sun_samp, _3680.xy, uint(rint(_3680.z)), level(0.0)).x;
                                            break;
                                        } while(false);
                                        _3582 = _6235 + step(_3469 + dot(_3452, _3569), _6240);
                                    }
                                    _6248 = _6235 * 0.0625;
                                    break;
                                } while(false);
                                _6259 = _6248;
                            }
                            else
                            {
                                _6259 = 1.0;
                            }
                            _6260 = mix(_6229, _6259, _2770);
                        }
                        else
                        {
                            _6260 = _6229;
                        }
                        _6261 = _6260;
                        break;
                    } while(false);
                    _6315 = _6261;
                }
                else
                {
                    _6315 = 1.0;
                }
                float _6314;
                if ((_788.depth_flags.w == 2u) && (_218.shadow_lamp < _218.lamp_count))
                {
                    float3 _2658 = _218.lamp_pos_radius[_218.shadow_lamp].xyz - _2130;
                    float3 _2665 = _2658 * rsqrt(fast::max(dot(_2658, _2658), 9.9999999747524270787835121154785e-07));
                    float3 _2670 = select(_6209, _2665, bool3(_2619));
                    float _6280;
                    do
                    {
                        float _3742 = fast::max(_218.lamp_dir_outer[_218.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float3 _3783 = _2130 + (_2670 * ((((((fast::max(0.0, (_218.spot_light_vp * float4(_2130, 1.0)).w) * _218.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_3742 * _3742), 0.0, 1.0))) / _3742) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2670, _2665) * dot(_2670, _2665)), 0.0, 1.0))));
                        float4 _3789 = _218.spot_light_vp * float4(_3783, 1.0);
                        float4 _3692 = _3789;
                        if (_3692.w <= 0.0)
                        {
                            _6280 = 1.0;
                            break;
                        }
                        float3 _3800 = _3789.xyz / float3(_3692.w);
                        float3 _3693 = _3800;
                        float2 _3805 = (_3800.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3805 < float2(0.0)) || any(_3805 > float2(1.0))) || (_3693.z < 0.0)) || (_3693.z > 1.0))
                        {
                            _6280 = 1.0;
                            break;
                        }
                        float4 _3829 = _218.spot_light_vp * float4(_6207, 0.0);
                        float4 _3695 = _3829;
                        float4 _3836 = _218.spot_light_vp * float4(_6208, 0.0);
                        float4 _3696 = _3836;
                        float3 _3697 = (_3829.xyz - (_3800 * _3695.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3698 = (_3836.xyz - (_3800 * _3696.w)) * float3(0.5, -0.5, 1.0);
                        float _3863 = (_3697.x * _3698.y) - (_3697.y * _3698.x);
                        float2 _3895 = select(fast::clamp(float2((_3697.z * _3698.y) - (_3697.y * _3698.z), (_3697.x * _3698.z) - (_3697.z * _3698.x)) / float2(_3863), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3863) < 9.9999999600419720025001879548654e-13));
                        float _3912 = (_3693.z - _218.shadow_texel_bias.w) - dot(abs(_3895), float2(_218.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _6269;
                        if (_233.up_pcss.w > 0.0)
                        {
                            float _6264;
                            float _6265;
                            _6265 = 0.0;
                            _6264 = 0.0;
                            float _6378;
                            float _6379;
                            for (int _6263 = 0; _6263 < 16; _6265 = _6379, _6264 = _6378, _6263++)
                            {
                                float _4066;
                                float _4041 = (float(_6263) * 2.3999631404876708984375) + _2023;
                                float2 _3930 = (float2(cos(_4041), sin(_4041)) * sqrt((float(_6263) + 0.5) * 0.0625)) * (6.0 * _218.shadow_texel_bias.z);
                                do
                                {
                                    _4066 = spot_depth.sample(spot_samp, (_3805 + _3930), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4066 < (_3912 + dot(_3895, _3930)))
                                {
                                    _6379 = _6265 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4066 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _218.lamp_pos_radius[min(5u, _218.shadow_lamp)].w))))));
                                    _6378 = _6264 + 1.0;
                                }
                                else
                                {
                                    _6379 = _6265;
                                    _6378 = _6264;
                                }
                            }
                            float _6270;
                            if (_6264 > 0.0)
                            {
                                float _3975 = _6265 / _6264;
                                _6270 = fast::clamp(0.800000011920928955078125 + (((_3692.w - _3975) / fast::max(_3975, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6270 = 1.7000000476837158203125;
                            }
                            _6269 = _6270;
                        }
                        else
                        {
                            _6269 = 1.7000000476837158203125;
                        }
                        float _6267;
                        _6267 = 0.0;
                        float _4025;
                        for (int _6266 = 0; _6266 < 16; _6267 = _4025, _6266++)
                        {
                            float _4113;
                            float _4088 = (float(_6266) * 2.3999631404876708984375) + _2023;
                            float2 _4012 = (float2(cos(_4088), sin(_4088)) * sqrt((float(_6266) + 0.5) * 0.0625)) * (_218.shadow_texel_bias.z * _6269);
                            do
                            {
                                _4113 = spot_depth.sample(spot_samp, (_3805 + _4012), level(0.0)).x;
                                break;
                            } while(false);
                            _4025 = _6267 + step(_3912 + dot(_3895, _4012), _4113);
                        }
                        _6280 = _6267 * 0.0625;
                        break;
                    } while(false);
                    _6314 = _6280;
                }
                else
                {
                    _6314 = _6315;
                }
                _6316 = (_788.color_scatter.xyz * _2610) * (_6283 * _6314);
                break;
            } while(false);
            _6318 = float4(_6316 * _788.dir_surface.w, 0.0);
            break;
        }
        float3 _5986;
        if (_1718)
        {
            float4 _4140 = _788.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0);
            float4 _4128 = _4140;
            _5986 = _4140.xyz / float3(_4128.w);
        }
        else
        {
            _5986 = _218.camera_pos.xyz;
        }
        float3 _1810 = _5986 - _788.origin_range.xyz;
        float2 _1666 = float2(0.0, 1000000015047466219876688855040.0);
        if (!_1995)
        {
            float4 _4164 = _788.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1710, 1.0);
            float4 _4152 = _4164;
            _1666.y = length((_4164.xyz / float3(_4152.w)) - _5986);
        }
        float _1826 = dot(_1810, _788.right_width.xyz);
        float _1831 = dot(_2012, _788.right_width.xyz);
        float _1834 = -_788.right_width.w;
        float2 _1673 = _1666;
        bool _5987;
        do
        {
            if (abs(_1831) < 9.9999999392252902907785028219223e-09)
            {
                _5987 = (_1826 >= _1834) && (_1826 <= _788.right_width.w);
                break;
            }
            float2 _4178 = (float2(_1834, _788.right_width.w) - float2(_1826)) / float2(_1831);
            _1673.x = fast::max(_1673.x, fast::min(_4178.x, _4178.y));
            _1673.y = fast::min(_1673.y, fast::max(_4178.x, _4178.y));
            _5987 = _1673.y > _1673.x;
            break;
        } while(false);
        _1666 = _1673;
        if (!_5987)
        {
            _6318 = float4(0.0);
            break;
        }
        float _1847 = dot(_1810, _788.up_height.xyz);
        float _1852 = dot(_2012, _788.up_height.xyz);
        float _1855 = -_788.up_height.w;
        float2 _1678 = _1666;
        bool _5988;
        do
        {
            if (abs(_1852) < 9.9999999392252902907785028219223e-09)
            {
                _5988 = (_1847 >= _1855) && (_1847 <= _788.up_height.w);
                break;
            }
            float2 _4230 = (float2(_1855, _788.up_height.w) - float2(_1847)) / float2(_1852);
            _1678.x = fast::max(_1678.x, fast::min(_4230.x, _4230.y));
            _1678.y = fast::min(_1678.y, fast::max(_4230.x, _4230.y));
            _5988 = _1678.y > _1678.x;
            break;
        } while(false);
        _1666 = _1678;
        if (!_5988)
        {
            _6318 = float4(0.0);
            break;
        }
        float _1868 = dot(_1810, _788.dir_surface.xyz);
        float _1873 = dot(_2012, _788.dir_surface.xyz);
        float2 _1683 = _1666;
        bool _5989;
        do
        {
            if (abs(_1873) < 9.9999999392252902907785028219223e-09)
            {
                _5989 = (_1868 >= 0.0) && (_1868 <= _788.origin_range.w);
                break;
            }
            float2 _4282 = (float2(0.0, _788.origin_range.w) - float2(_1868)) / float2(_1873);
            _1683.x = fast::max(_1683.x, fast::min(_4282.x, _4282.y));
            _1683.y = fast::min(_1683.y, fast::max(_4282.x, _4282.y));
            _5989 = _1683.y > _1683.x;
            break;
        } while(false);
        _1666 = _1683;
        if (!_5989)
        {
            _6318 = float4(0.0);
            break;
        }
        float _1890 = (_1666.y - _1666.x) / float(_788.light_flags.y);
        float _1893 = fast::clamp(fract(52.98291778564453125 * fract(dot(floor(_1727), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))), 0.001000000047497451305389404296875, 0.999000012874603271484375);
        float3 _5991;
        _5991 = float3(0.0);
        float3 _1968;
        float _1971;
        uint _5990 = 0u;
        float _6105 = 1.0;
        for (; _5990 < _788.light_flags.y; _6105 = _1971, _5991 = _1968, _5990++)
        {
            float3 _1939 = _5986 + (_2012 * (_1666.x + ((float(_5990) + _1893) * _1890)));
            float3 _1694 = _1939;
            float _1958 = exp((-(_788.medium.x * exp((-fast::max(0.0, _1694.y - _788.medium.z)) * _788.medium.w))) * _1890);
            float3 _6103;
            do
            {
                float3 _4374 = _1939 - _788.origin_range.xyz;
                float _4379 = dot(_4374, _788.dir_surface.xyz);
                if ((_4379 <= 0.0) || (_4379 > _788.origin_range.w))
                {
                    _6103 = float3(0.0);
                    break;
                }
                float2 _4416 = float2(dot(_4374, _788.right_width.xyz), -dot(_4374, _788.up_height.xyz)) / (float2(_788.right_width.w, _788.up_height.w) * ((_788.light_flags.w != 0u) ? 1.0 : (_4379 / _788.origin_range.w)));
                float2 _4428 = ((float2(0.5) + (_4416 * 0.5)) * _788.mask_transform.xy) + _788.mask_transform.zw;
                float2 _5997;
                float _6070;
                if (_788.light_flags.x != 0u)
                {
                    _6070 = 1.0;
                    _5997 = fract(_4428);
                }
                else
                {
                    float2 _4348 = fast::max(abs(_4416), abs((_4428 * 2.0) - float2(1.0)));
                    float _4450 = 1.0 - smoothstep(0.939999997615814208984375, 1.0, fast::max(_4348.x, _4348.y));
                    if (_4450 <= 0.0)
                    {
                        _6103 = float3(0.0);
                        break;
                    }
                    _6070 = _4450;
                    _5997 = fast::clamp(_4428, float2(0.0), float2(1.0));
                }
                float3 _4468 = fast::clamp(mask_tex.sample(mask_samp, _5997, level(0.0)).xyz, float3(0.0), float3(1.0));
                if (!any(_4468 > float3(0.0)))
                {
                    _6103 = float3(0.0);
                    break;
                }
                bool _4477 = _788.depth_flags.z != 1u;
                float _6102;
                if ((_788.depth_flags.w == 1u) && ((_218.flags & 2u) != 0u))
                {
                    float3 _4493 = select(float3(0.0), _218.sun_dir_and_intensity.xyz, bool3(_4477));
                    float _6048;
                    do
                    {
                        float _4584 = dot(_1939 - _218.camera_pos.xyz, _233.forward_falloff.xyz);
                        if (_4584 >= _233.splits.w)
                        {
                            _6048 = 1.0;
                            break;
                        }
                        int _4605 = (_4584 > _233.splits.z) ? 3 : ((_4584 > _233.splits.y) ? 2 : int(_4584 > _233.splits.x));
                        float4x4 _4556 = transpose(_233.cascade_vp[_4605]);
                        float _6016;
                        do
                        {
                            float _4702 = (_4605 < 0) ? _218.shadow_texel_bias.z : _218.shadow_texel_bias.x;
                            float _5998;
                            if (_4605 < 0)
                            {
                                float _4714 = fast::max(_218.lamp_dir_outer[_218.shadow_lamp].w, 0.001000000047497451305389404296875);
                                _5998 = (((fast::max(0.0, (_233.cascade_vp[_4605] * float4(_1939, 1.0)).w) * _4702) * 2.0) * sqrt(fast::clamp(1.0 - (_4714 * _4714), 0.0, 1.0))) / _4714;
                            }
                            else
                            {
                                _5998 = _233.world_texel[max(0, _4605)];
                            }
                            float4 _4761 = _233.cascade_vp[_4605] * float4(_1939 + (_4493 * ((_5998 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4493, _218.sun_dir_and_intensity.xyz) * dot(_4493, _218.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                            float4 _4664 = _4761;
                            if (_4664.w <= 0.0)
                            {
                                _6016 = 1.0;
                                break;
                            }
                            float3 _4772 = _4761.xyz / float3(_4664.w);
                            float3 _4665 = _4772;
                            float2 _4777 = (_4772.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_4777 < float2(0.0)) || any(_4777 > float2(1.0))) || (_4665.z < 0.0)) || (_4665.z > 1.0))
                            {
                                _6016 = 1.0;
                                break;
                            }
                            float4 _4801 = _233.cascade_vp[_4605] * float4(0.0);
                            float4 _4667 = _4801;
                            float4 _4808 = _233.cascade_vp[_4605] * float4(0.0);
                            float4 _4668 = _4808;
                            float3 _4669 = (_4801.xyz - (_4772 * _4667.w)) * float3(0.5, -0.5, 1.0);
                            float3 _4670 = (_4808.xyz - (_4772 * _4668.w)) * float3(0.5, -0.5, 1.0);
                            float _4835 = (_4669.x * _4670.y) - (_4669.y * _4670.x);
                            float2 _4867 = select(fast::clamp(float2((_4669.z * _4670.y) - (_4669.y * _4670.z), (_4669.x * _4670.z) - (_4669.z * _4670.x)) / float2(_4835), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4835) < 9.9999999600419720025001879548654e-13));
                            float _4884 = (_4665.z - ((_4605 < 0) ? _218.shadow_texel_bias.w : _218.shadow_texel_bias.y)) - dot(abs(_4867), float2(_4702) * 0.550000011920928955078125);
                            float _6005;
                            if ((_233.up_pcss.w > 0.0) && (_4605 <= 0))
                            {
                                float _6000;
                                float _6001;
                                _6001 = 0.0;
                                _6000 = 0.0;
                                float _6353;
                                float _6354;
                                for (int _5999 = 0; _5999 < 16; _6001 = _6354, _6000 = _6353, _5999++)
                                {
                                    float _5013 = (float(_5999) * 2.3999631404876708984375) + _2023;
                                    float2 _4902 = (float2(cos(_5013), sin(_5013)) * sqrt((float(_5999) + 0.5) * 0.0625)) * (6.0 * _4702);
                                    float2 _4905 = _4777 + _4902;
                                    float _6011;
                                    do
                                    {
                                        if (_4605 < 0)
                                        {
                                            _6011 = spot_depth.sample(spot_samp, _4905, level(0.0)).x;
                                            break;
                                        }
                                        float3 _5048 = float3(_4905, float(_4605));
                                        _6011 = sun_depth.sample(sun_samp, _5048.xy, uint(rint(_5048.z)), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_6011 < (_4884 + dot(_4867, _4902)))
                                    {
                                        _6354 = _6001 + ((_4605 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6011 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _218.lamp_pos_radius[min(5u, _218.shadow_lamp)].w)))))) : _6011);
                                        _6353 = _6000 + 1.0;
                                    }
                                    else
                                    {
                                        _6354 = _6001;
                                        _6353 = _6000;
                                    }
                                }
                                float _6006;
                                if (_6000 > 0.0)
                                {
                                    float _4947 = _6001 / _6000;
                                    _6006 = fast::clamp(0.800000011920928955078125 + (((_4605 < 0) ? ((_4664.w - _4947) / fast::max(_4947, 0.1500000059604644775390625)) : ((_4665.z - _4947) / length(_4556[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _6006 = 1.7000000476837158203125;
                                }
                                _6005 = _6006;
                            }
                            else
                            {
                                _6005 = 1.7000000476837158203125;
                            }
                            float _6003;
                            _6003 = 0.0;
                            float _4997;
                            for (int _6002 = 0; _6002 < 16; _6003 = _4997, _6002++)
                            {
                                float _5060 = (float(_6002) * 2.3999631404876708984375) + _2023;
                                float2 _4984 = (float2(cos(_5060), sin(_5060)) * sqrt((float(_6002) + 0.5) * 0.0625)) * (_4702 * _6005);
                                float2 _4992 = _4777 + _4984;
                                float _6008;
                                do
                                {
                                    if (_4605 < 0)
                                    {
                                        _6008 = spot_depth.sample(spot_samp, _4992, level(0.0)).x;
                                        break;
                                    }
                                    float3 _5095 = float3(_4992, float(_4605));
                                    _6008 = sun_depth.sample(sun_samp, _5095.xy, uint(rint(_5095.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                _4997 = _6003 + step(_4884 + dot(_4867, _4984), _6008);
                            }
                            _6016 = _6003 * 0.0625;
                            break;
                        } while(false);
                        float _4628 = smoothstep(_233.splits[_4605] * 0.89999997615814208984375, _233.splits[_4605], _4584);
                        float _6047;
                        if (_4628 > 0.0)
                        {
                            float _6046;
                            if (_4605 < 3)
                            {
                                int _4636 = _4605 + 1;
                                int _4638 = _4605 + 1;
                                float4x4 _4566 = transpose(_233.cascade_vp[_4638]);
                                float _6035;
                                do
                                {
                                    float _5145 = (_4636 < 0) ? _218.shadow_texel_bias.z : _218.shadow_texel_bias.x;
                                    float _6017;
                                    if (_4636 < 0)
                                    {
                                        float _5157 = fast::max(_218.lamp_dir_outer[_218.shadow_lamp].w, 0.001000000047497451305389404296875);
                                        _6017 = (((fast::max(0.0, (_233.cascade_vp[_4638] * float4(_1939, 1.0)).w) * _5145) * 2.0) * sqrt(fast::clamp(1.0 - (_5157 * _5157), 0.0, 1.0))) / _5157;
                                    }
                                    else
                                    {
                                        _6017 = _233.world_texel[max(0, _4636)];
                                    }
                                    float4 _5204 = _233.cascade_vp[_4638] * float4(_1939 + (_4493 * ((_6017 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4493, _218.sun_dir_and_intensity.xyz) * dot(_4493, _218.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                                    float4 _5107 = _5204;
                                    if (_5107.w <= 0.0)
                                    {
                                        _6035 = 1.0;
                                        break;
                                    }
                                    float3 _5215 = _5204.xyz / float3(_5107.w);
                                    float3 _5108 = _5215;
                                    float2 _5220 = (_5215.xy * float2(0.5, -0.5)) + float2(0.5);
                                    if (((any(_5220 < float2(0.0)) || any(_5220 > float2(1.0))) || (_5108.z < 0.0)) || (_5108.z > 1.0))
                                    {
                                        _6035 = 1.0;
                                        break;
                                    }
                                    float4 _5244 = _233.cascade_vp[_4638] * float4(0.0);
                                    float4 _5110 = _5244;
                                    float4 _5251 = _233.cascade_vp[_4638] * float4(0.0);
                                    float4 _5111 = _5251;
                                    float3 _5112 = (_5244.xyz - (_5215 * _5110.w)) * float3(0.5, -0.5, 1.0);
                                    float3 _5113 = (_5251.xyz - (_5215 * _5111.w)) * float3(0.5, -0.5, 1.0);
                                    float _5278 = (_5112.x * _5113.y) - (_5112.y * _5113.x);
                                    float2 _5310 = select(fast::clamp(float2((_5112.z * _5113.y) - (_5112.y * _5113.z), (_5112.x * _5113.z) - (_5112.z * _5113.x)) / float2(_5278), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5278) < 9.9999999600419720025001879548654e-13));
                                    float _5327 = (_5108.z - ((_4636 < 0) ? _218.shadow_texel_bias.w : _218.shadow_texel_bias.y)) - dot(abs(_5310), float2(_5145) * 0.550000011920928955078125);
                                    float _6024;
                                    if ((_233.up_pcss.w > 0.0) && (_4636 <= 0))
                                    {
                                        float _6019;
                                        float _6020;
                                        _6020 = 0.0;
                                        _6019 = 0.0;
                                        float _6358;
                                        float _6359;
                                        for (int _6018 = 0; _6018 < 16; _6020 = _6359, _6019 = _6358, _6018++)
                                        {
                                            float _5456 = (float(_6018) * 2.3999631404876708984375) + _2023;
                                            float2 _5345 = (float2(cos(_5456), sin(_5456)) * sqrt((float(_6018) + 0.5) * 0.0625)) * (6.0 * _5145);
                                            float2 _5348 = _5220 + _5345;
                                            float _6030;
                                            do
                                            {
                                                if (_4636 < 0)
                                                {
                                                    _6030 = spot_depth.sample(spot_samp, _5348, level(0.0)).x;
                                                    break;
                                                }
                                                float3 _5491 = float3(_5348, float(_4636));
                                                _6030 = sun_depth.sample(sun_samp, _5491.xy, uint(rint(_5491.z)), level(0.0)).x;
                                                break;
                                            } while(false);
                                            if (_6030 < (_5327 + dot(_5310, _5345)))
                                            {
                                                _6359 = _6020 + ((_4636 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6030 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _218.lamp_pos_radius[min(5u, _218.shadow_lamp)].w)))))) : _6030);
                                                _6358 = _6019 + 1.0;
                                            }
                                            else
                                            {
                                                _6359 = _6020;
                                                _6358 = _6019;
                                            }
                                        }
                                        float _6025;
                                        if (_6019 > 0.0)
                                        {
                                            float _5390 = _6020 / _6019;
                                            _6025 = fast::clamp(0.800000011920928955078125 + (((_4636 < 0) ? ((_5107.w - _5390) / fast::max(_5390, 0.1500000059604644775390625)) : ((_5108.z - _5390) / length(_4566[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                                        }
                                        else
                                        {
                                            _6025 = 1.7000000476837158203125;
                                        }
                                        _6024 = _6025;
                                    }
                                    else
                                    {
                                        _6024 = 1.7000000476837158203125;
                                    }
                                    float _6022;
                                    _6022 = 0.0;
                                    float _5440;
                                    for (int _6021 = 0; _6021 < 16; _6022 = _5440, _6021++)
                                    {
                                        float _5503 = (float(_6021) * 2.3999631404876708984375) + _2023;
                                        float2 _5427 = (float2(cos(_5503), sin(_5503)) * sqrt((float(_6021) + 0.5) * 0.0625)) * (_5145 * _6024);
                                        float2 _5435 = _5220 + _5427;
                                        float _6027;
                                        do
                                        {
                                            if (_4636 < 0)
                                            {
                                                _6027 = spot_depth.sample(spot_samp, _5435, level(0.0)).x;
                                                break;
                                            }
                                            float3 _5538 = float3(_5435, float(_4636));
                                            _6027 = sun_depth.sample(sun_samp, _5538.xy, uint(rint(_5538.z)), level(0.0)).x;
                                            break;
                                        } while(false);
                                        _5440 = _6022 + step(_5327 + dot(_5310, _5427), _6027);
                                    }
                                    _6035 = _6022 * 0.0625;
                                    break;
                                } while(false);
                                _6046 = _6035;
                            }
                            else
                            {
                                _6046 = 1.0;
                            }
                            _6047 = mix(_6016, _6046, _4628);
                        }
                        else
                        {
                            _6047 = _6016;
                        }
                        _6048 = _6047;
                        break;
                    } while(false);
                    _6102 = _6048;
                }
                else
                {
                    _6102 = 1.0;
                }
                float _6101;
                if ((_788.depth_flags.w == 2u) && (_218.shadow_lamp < _218.lamp_count))
                {
                    float3 _4516 = _218.lamp_pos_radius[_218.shadow_lamp].xyz - _1939;
                    float3 _4523 = _4516 * rsqrt(fast::max(dot(_4516, _4516), 9.9999999747524270787835121154785e-07));
                    float3 _4528 = select(float3(0.0), _4523, bool3(_4477));
                    float _6067;
                    do
                    {
                        float _5600 = fast::max(_218.lamp_dir_outer[_218.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _5647 = _218.spot_light_vp * float4(_1939 + (_4528 * ((((((fast::max(0.0, (_218.spot_light_vp * float4(_1939, 1.0)).w) * _218.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_5600 * _5600), 0.0, 1.0))) / _5600) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4528, _4523) * dot(_4528, _4523)), 0.0, 1.0)))), 1.0);
                        float4 _5550 = _5647;
                        if (_5550.w <= 0.0)
                        {
                            _6067 = 1.0;
                            break;
                        }
                        float3 _5658 = _5647.xyz / float3(_5550.w);
                        float3 _5551 = _5658;
                        float2 _5663 = (_5658.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5663 < float2(0.0)) || any(_5663 > float2(1.0))) || (_5551.z < 0.0)) || (_5551.z > 1.0))
                        {
                            _6067 = 1.0;
                            break;
                        }
                        float4 _5687 = _218.spot_light_vp * float4(0.0);
                        float4 _5553 = _5687;
                        float4 _5694 = _218.spot_light_vp * float4(0.0);
                        float4 _5554 = _5694;
                        float3 _5555 = (_5687.xyz - (_5658 * _5553.w)) * float3(0.5, -0.5, 1.0);
                        float3 _5556 = (_5694.xyz - (_5658 * _5554.w)) * float3(0.5, -0.5, 1.0);
                        float _5721 = (_5555.x * _5556.y) - (_5555.y * _5556.x);
                        float2 _5753 = select(fast::clamp(float2((_5555.z * _5556.y) - (_5555.y * _5556.z), (_5555.x * _5556.z) - (_5555.z * _5556.x)) / float2(_5721), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5721) < 9.9999999600419720025001879548654e-13));
                        float _5770 = (_5551.z - _218.shadow_texel_bias.w) - dot(abs(_5753), float2(_218.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _6056;
                        if (_233.up_pcss.w > 0.0)
                        {
                            float _6051;
                            float _6052;
                            _6052 = 0.0;
                            _6051 = 0.0;
                            float _6363;
                            float _6364;
                            for (int _6050 = 0; _6050 < 16; _6052 = _6364, _6051 = _6363, _6050++)
                            {
                                float _5924;
                                float _5899 = (float(_6050) * 2.3999631404876708984375) + _2023;
                                float2 _5788 = (float2(cos(_5899), sin(_5899)) * sqrt((float(_6050) + 0.5) * 0.0625)) * (6.0 * _218.shadow_texel_bias.z);
                                do
                                {
                                    _5924 = spot_depth.sample(spot_samp, (_5663 + _5788), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5924 < (_5770 + dot(_5753, _5788)))
                                {
                                    _6364 = _6052 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5924 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _218.lamp_pos_radius[min(5u, _218.shadow_lamp)].w))))));
                                    _6363 = _6051 + 1.0;
                                }
                                else
                                {
                                    _6364 = _6052;
                                    _6363 = _6051;
                                }
                            }
                            float _6057;
                            if (_6051 > 0.0)
                            {
                                float _5833 = _6052 / _6051;
                                _6057 = fast::clamp(0.800000011920928955078125 + (((_5550.w - _5833) / fast::max(_5833, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6057 = 1.7000000476837158203125;
                            }
                            _6056 = _6057;
                        }
                        else
                        {
                            _6056 = 1.7000000476837158203125;
                        }
                        float _6054;
                        _6054 = 0.0;
                        float _5883;
                        for (int _6053 = 0; _6053 < 16; _6054 = _5883, _6053++)
                        {
                            float _5971;
                            float _5946 = (float(_6053) * 2.3999631404876708984375) + _2023;
                            float2 _5870 = (float2(cos(_5946), sin(_5946)) * sqrt((float(_6053) + 0.5) * 0.0625)) * (_218.shadow_texel_bias.z * _6056);
                            do
                            {
                                _5971 = spot_depth.sample(spot_samp, (_5663 + _5870), level(0.0)).x;
                                break;
                            } while(false);
                            _5883 = _6054 + step(_5770 + dot(_5753, _5870), _5971);
                        }
                        _6067 = _6054 * 0.0625;
                        break;
                    } while(false);
                    _6101 = _6067;
                }
                else
                {
                    _6101 = _6102;
                }
                _6103 = (_788.color_scatter.xyz * _4468) * (_6070 * _6101);
                break;
            } while(false);
            _1968 = _5991 + (_6103 * (_6105 * (1.0 - _1958)));
            _1971 = _6105 * _1958;
        }
        _6318 = float4(_5991 * (((1.0 - (_788.medium.y * _788.medium.y)) / (12.56637096405029296875 * powr(fast::max(9.9999997473787516355514526367188e-05, (1.0 + (_788.medium.y * _788.medium.y)) - ((2.0 * _788.medium.y) * dot(-_2012, _788.dir_surface.xyz))), 1.5))) * _788.color_scatter.w), 0.0);
        break;
    } while(false);
    out._entryPointOutput = _6318;
    return out;
}
