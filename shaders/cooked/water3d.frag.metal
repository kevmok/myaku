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

constant float _5140 = {};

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
    float4 _2058 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _376.inv_screen), level(0.0));
    float _2059 = _2058.x;
    bool _2061 = _2059 >= 0.999998986721038818359375;
    float _2518 = (_1328.depth_wave.z > 0.5) ? ((_1328.depth_wave.y - _2059) / _1328.depth_wave.x) : (_1328.depth_wave.y / (_2059 + _1328.depth_wave.x));
    float _2538 = (_1328.depth_wave.z > 0.5) ? ((_1328.depth_wave.y - gl_FragCoord.z) / _1328.depth_wave.x) : (_1328.depth_wave.y / (gl_FragCoord.z + _1328.depth_wave.x));
    if ((!_2061) && (_2518 < (_2538 - 9.9999997473787516355514526367188e-05)))
    {
        discard_fragment();
    }
    float3 _2080 = _376.camera_pos.xyz - in.world_pos;
    float3 _2091 = select(fast::normalize(_2080), -_391.forward_falloff.xyz, bool3(_1328.depth_wave.z > 0.5));
    float3 _1970 = _2091;
    float _2110 = _2061 ? 1000000.0 : ((fast::max(_2518 - _2538, 0.0) / fast::max(dot(-_2091, _391.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_1970.y));
    float2 _2139 = in.world_pos.xz * _1328.ripple.x;
    float2 _1976 = _2139;
    float3 _1977 = (ripple_tex.sample(ripple_samp, (_2139 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_1328.ripple.z * _1328.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _1979 = (ripple_tex.sample(ripple_samp, ((float2((_1976.x * 0.800000011920928955078125) - (_1976.y * 0.60000002384185791015625), (_1976.x * 0.60000002384185791015625) + (_1976.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_1328.ripple.z * _1328.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float2 _1981 = (float2(_1977.x, -_1977.y) + float2((_1979.x * 0.800000011920928955078125) - (_1979.y * 0.60000002384185791015625), -((_1979.x * 0.60000002384185791015625) + (_1979.y * 0.800000011920928955078125)))) - (float3(_5140, (float2(0.829999983310699462890625, 0.4199999868869781494140625) * (0.64999997615814208984375 * cos(dot(in.world_pos.xz, float2(0.829999983310699462890625, 0.4199999868869781494140625)) + (_1328.ripple.z * 1.10000002384185791015625)))) + (float2(-0.670000016689300537109375, 1.309999942779541015625) * (0.3499999940395355224609375 * cos(dot(in.world_pos.xz, float2(-0.670000016689300537109375, 1.309999942779541015625)) + (_1328.ripple.z * 1.730000019073486328125))))) * _1328.depth_wave.w).yz;
    float3 _2222 = fast::normalize(float3(_1981.x, fast::max(_1977.z * _1979.z, 0.20000000298023223876953125), _1981.y));
    float3 _4883;
    float3 _4884;
    if (_1970.y < 0.0)
    {
        _4884 = float3(-0.0, -1.0, -0.0);
        _4883 = -_2222;
    }
    else
    {
        _4884 = float3(0.0, 1.0, 0.0);
        _4883 = _2222;
    }
    float3 _2233 = dfdx(in.world_pos);
    float3 _2235 = dfdy(in.world_pos);
    float3 _2237 = dfdx(_4883);
    float3 _2239 = dfdy(_4883);
    float _2252 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_2237, _2237) + dot(_2239, _2239)), 0.180000007152557373046875), 0.0, 1.0)));
    float _2588 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _2264 = _376.sun_color.xyz * _376.sun_dir_and_intensity.w;
    float3 _4981;
    if ((_376.flags & 2u) != 0u)
    {
        float _4935;
        do
        {
            float _2624 = dot(in.world_pos - _376.camera_pos.xyz, _391.forward_falloff.xyz);
            if (_2624 >= _391.splits.w)
            {
                _4935 = 1.0;
                break;
            }
            int _2645 = (_2624 > _391.splits.z) ? 3 : ((_2624 > _391.splits.y) ? 2 : int(_2624 > _391.splits.x));
            float4x4 _2596 = transpose(_391.cascade_vp[_2645]);
            float _4903;
            do
            {
                float _2742 = (_2645 < 0) ? _376.shadow_texel_bias.z : _376.shadow_texel_bias.x;
                float _4885;
                if (_2645 < 0)
                {
                    float _2754 = fast::max(_376.lamp_dir_outer[_376.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _4885 = (((fast::max(0.0, (_391.cascade_vp[_2645] * float4(in.world_pos, 1.0)).w) * _2742) * 2.0) * sqrt(fast::clamp(1.0 - (_2754 * _2754), 0.0, 1.0))) / _2754;
                }
                else
                {
                    _4885 = _391.world_texel[max(0, _2645)];
                }
                float4 _2801 = _391.cascade_vp[_2645] * float4(in.world_pos + (_4884 * ((_4885 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4884, _376.sun_dir_and_intensity.xyz) * dot(_4884, _376.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _2704 = _2801;
                if (_2704.w <= 0.0)
                {
                    _4903 = 1.0;
                    break;
                }
                float3 _2812 = _2801.xyz / float3(_2704.w);
                float3 _2705 = _2812;
                float2 _2817 = (_2812.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_2817 < float2(0.0)) || any(_2817 > float2(1.0))) || (_2705.z < 0.0)) || (_2705.z > 1.0))
                {
                    _4903 = 1.0;
                    break;
                }
                float4 _2841 = _391.cascade_vp[_2645] * float4(_2233, 0.0);
                float4 _2707 = _2841;
                float4 _2848 = _391.cascade_vp[_2645] * float4(_2235, 0.0);
                float4 _2708 = _2848;
                float3 _2709 = (_2841.xyz - (_2812 * _2707.w)) * float3(0.5, -0.5, 1.0);
                float3 _2710 = (_2848.xyz - (_2812 * _2708.w)) * float3(0.5, -0.5, 1.0);
                float _2875 = (_2709.x * _2710.y) - (_2709.y * _2710.x);
                float2 _2907 = select(fast::clamp(float2((_2709.z * _2710.y) - (_2709.y * _2710.z), (_2709.x * _2710.z) - (_2709.z * _2710.x)) / float2(_2875), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_2875) < 9.9999999600419720025001879548654e-13));
                float _2924 = (_2705.z - ((_2645 < 0) ? _376.shadow_texel_bias.w : _376.shadow_texel_bias.y)) - dot(abs(_2907), float2(_2742) * 0.550000011920928955078125);
                float _4892;
                if ((_391.up_pcss.w > 0.0) && (_2645 <= 0))
                {
                    float _4887;
                    float _4888;
                    _4888 = 0.0;
                    _4887 = 0.0;
                    float _5110;
                    float _5111;
                    for (int _4886 = 0; _4886 < 16; _4888 = _5111, _4887 = _5110, _4886++)
                    {
                        float _3053 = (float(_4886) * 2.3999631404876708984375) + _2588;
                        float2 _2942 = (float2(cos(_3053), sin(_3053)) * sqrt((float(_4886) + 0.5) * 0.0625)) * (6.0 * _2742);
                        float2 _2945 = _2817 + _2942;
                        float _4898;
                        do
                        {
                            if (_2645 < 0)
                            {
                                _4898 = spot_depth.sample(spot_samp, _2945, level(0.0)).x;
                                break;
                            }
                            float3 _3088 = float3(_2945, float(_2645));
                            _4898 = sun_depth.sample(sun_samp, _3088.xy, uint(rint(_3088.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_4898 < (_2924 + dot(_2907, _2942)))
                        {
                            _5111 = _4888 + ((_2645 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4898 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _376.lamp_pos_radius[min(5u, _376.shadow_lamp)].w)))))) : _4898);
                            _5110 = _4887 + 1.0;
                        }
                        else
                        {
                            _5111 = _4888;
                            _5110 = _4887;
                        }
                    }
                    float _4893;
                    if (_4887 > 0.0)
                    {
                        float _2987 = _4888 / _4887;
                        _4893 = fast::clamp(0.800000011920928955078125 + (((_2645 < 0) ? ((_2704.w - _2987) / fast::max(_2987, 0.1500000059604644775390625)) : ((_2705.z - _2987) / length(_2596[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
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
                float _3037;
                for (int _4889 = 0; _4889 < 16; _4890 = _3037, _4889++)
                {
                    float _3100 = (float(_4889) * 2.3999631404876708984375) + _2588;
                    float2 _3024 = (float2(cos(_3100), sin(_3100)) * sqrt((float(_4889) + 0.5) * 0.0625)) * (_2742 * _4892);
                    float2 _3032 = _2817 + _3024;
                    float _4895;
                    do
                    {
                        if (_2645 < 0)
                        {
                            _4895 = spot_depth.sample(spot_samp, _3032, level(0.0)).x;
                            break;
                        }
                        float3 _3135 = float3(_3032, float(_2645));
                        _4895 = sun_depth.sample(sun_samp, _3135.xy, uint(rint(_3135.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3037 = _4890 + step(_2924 + dot(_2907, _3024), _4895);
                }
                _4903 = _4890 * 0.0625;
                break;
            } while(false);
            float _2668 = smoothstep(_391.splits[_2645] * 0.89999997615814208984375, _391.splits[_2645], _2624);
            float _4934;
            if (_2668 > 0.0)
            {
                float _4933;
                if (_2645 < 3)
                {
                    int _2676 = _2645 + 1;
                    int _2678 = _2645 + 1;
                    float4x4 _2606 = transpose(_391.cascade_vp[_2678]);
                    float _4922;
                    do
                    {
                        float _3185 = (_2676 < 0) ? _376.shadow_texel_bias.z : _376.shadow_texel_bias.x;
                        float _4904;
                        if (_2676 < 0)
                        {
                            float _3197 = fast::max(_376.lamp_dir_outer[_376.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _4904 = (((fast::max(0.0, (_391.cascade_vp[_2678] * float4(in.world_pos, 1.0)).w) * _3185) * 2.0) * sqrt(fast::clamp(1.0 - (_3197 * _3197), 0.0, 1.0))) / _3197;
                        }
                        else
                        {
                            _4904 = _391.world_texel[max(0, _2676)];
                        }
                        float4 _3244 = _391.cascade_vp[_2678] * float4(in.world_pos + (_4884 * ((_4904 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4884, _376.sun_dir_and_intensity.xyz) * dot(_4884, _376.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3147 = _3244;
                        if (_3147.w <= 0.0)
                        {
                            _4922 = 1.0;
                            break;
                        }
                        float3 _3255 = _3244.xyz / float3(_3147.w);
                        float3 _3148 = _3255;
                        float2 _3260 = (_3255.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3260 < float2(0.0)) || any(_3260 > float2(1.0))) || (_3148.z < 0.0)) || (_3148.z > 1.0))
                        {
                            _4922 = 1.0;
                            break;
                        }
                        float4 _3284 = _391.cascade_vp[_2678] * float4(_2233, 0.0);
                        float4 _3150 = _3284;
                        float4 _3291 = _391.cascade_vp[_2678] * float4(_2235, 0.0);
                        float4 _3151 = _3291;
                        float3 _3152 = (_3284.xyz - (_3255 * _3150.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3153 = (_3291.xyz - (_3255 * _3151.w)) * float3(0.5, -0.5, 1.0);
                        float _3318 = (_3152.x * _3153.y) - (_3152.y * _3153.x);
                        float2 _3350 = select(fast::clamp(float2((_3152.z * _3153.y) - (_3152.y * _3153.z), (_3152.x * _3153.z) - (_3152.z * _3153.x)) / float2(_3318), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3318) < 9.9999999600419720025001879548654e-13));
                        float _3367 = (_3148.z - ((_2676 < 0) ? _376.shadow_texel_bias.w : _376.shadow_texel_bias.y)) - dot(abs(_3350), float2(_3185) * 0.550000011920928955078125);
                        float _4911;
                        if ((_391.up_pcss.w > 0.0) && (_2676 <= 0))
                        {
                            float _4906;
                            float _4907;
                            _4907 = 0.0;
                            _4906 = 0.0;
                            float _5115;
                            float _5116;
                            for (int _4905 = 0; _4905 < 16; _4907 = _5116, _4906 = _5115, _4905++)
                            {
                                float _3496 = (float(_4905) * 2.3999631404876708984375) + _2588;
                                float2 _3385 = (float2(cos(_3496), sin(_3496)) * sqrt((float(_4905) + 0.5) * 0.0625)) * (6.0 * _3185);
                                float2 _3388 = _3260 + _3385;
                                float _4917;
                                do
                                {
                                    if (_2676 < 0)
                                    {
                                        _4917 = spot_depth.sample(spot_samp, _3388, level(0.0)).x;
                                        break;
                                    }
                                    float3 _3531 = float3(_3388, float(_2676));
                                    _4917 = sun_depth.sample(sun_samp, _3531.xy, uint(rint(_3531.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4917 < (_3367 + dot(_3350, _3385)))
                                {
                                    _5116 = _4907 + ((_2676 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4917 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _376.lamp_pos_radius[min(5u, _376.shadow_lamp)].w)))))) : _4917);
                                    _5115 = _4906 + 1.0;
                                }
                                else
                                {
                                    _5116 = _4907;
                                    _5115 = _4906;
                                }
                            }
                            float _4912;
                            if (_4906 > 0.0)
                            {
                                float _3430 = _4907 / _4906;
                                _4912 = fast::clamp(0.800000011920928955078125 + (((_2676 < 0) ? ((_3147.w - _3430) / fast::max(_3430, 0.1500000059604644775390625)) : ((_3148.z - _3430) / length(_2606[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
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
                        float _3480;
                        for (int _4908 = 0; _4908 < 16; _4909 = _3480, _4908++)
                        {
                            float _3543 = (float(_4908) * 2.3999631404876708984375) + _2588;
                            float2 _3467 = (float2(cos(_3543), sin(_3543)) * sqrt((float(_4908) + 0.5) * 0.0625)) * (_3185 * _4911);
                            float2 _3475 = _3260 + _3467;
                            float _4914;
                            do
                            {
                                if (_2676 < 0)
                                {
                                    _4914 = spot_depth.sample(spot_samp, _3475, level(0.0)).x;
                                    break;
                                }
                                float3 _3578 = float3(_3475, float(_2676));
                                _4914 = sun_depth.sample(sun_samp, _3578.xy, uint(rint(_3578.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _3480 = _4909 + step(_3367 + dot(_3350, _3467), _4914);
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
                _4934 = mix(_4903, _4933, _2668);
            }
            else
            {
                _4934 = _4903;
            }
            _4935 = _4934;
            break;
        } while(false);
        _4981 = _2264 * _4935;
    }
    else
    {
        _4981 = _2264;
    }
    float _3608 = fast::clamp(dot(_4883, _376.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _3612 = fast::max(dot(_4883, _2091), 9.9999997473787516355514526367188e-05);
    float3 _3625 = (_2091 + _376.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2091 + _376.sun_dir_and_intensity.xyz, _2091 + _376.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _3629 = fast::clamp(dot(_4883, _3625), 0.0, 1.0);
    float _3632 = _2252 * _2252;
    float _3635 = _3632 * _3632;
    float _3645 = (1.0 - (_3629 * _3629)) + ((_3629 * _3629) * _3635);
    float3 _2285 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2091, _3625), 0.0, 1.0), 5.0))) * ((_3635 / ((3.1415927410125732421875 * _3645) * _3645)) * (0.5 / fast::max((_3608 * sqrt(((_3612 * _3612) * (1.0 - _3635)) + _3635)) + (_3612 * sqrt(((_3608 * _3608) * (1.0 - _3635)) + _3635)), 9.9999999747524270787835121154785e-07)))) * _3608) * _4981;
    float3 _2293 = (_4981 * fast::clamp(dot(_4884, _376.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _5011;
    float3 _5017;
    if ((_376.flags & 8u) != 0u)
    {
        float3 _5012;
        float3 _5018;
        _5018 = _2285;
        _5012 = _2293;
        float3 _2332;
        float3 _2342;
        for (uint _5005 = 0u; _5005 < min(6u, _376.lamp_count); _5018 = _2332, _5012 = _2342, _5005++)
        {
            float3 _3884 = _376.lamp_pos_radius[_5005].xyz - in.world_pos;
            float _3888 = fast::max(dot(_3884, _3884), 9.9999999747524270787835121154785e-07);
            float3 _3892 = _3884 * rsqrt(_3888);
            float _3901 = _3888 / fast::max(_376.lamp_pos_radius[_5005].w * _376.lamp_pos_radius[_5005].w, 9.9999999747524270787835121154785e-07);
            float _3906 = fast::clamp(1.0 - (_3901 * _3901), 0.0, 1.0);
            float _3912 = (_3906 * _3906) / fast::max(_3888, 0.00999999977648258209228515625);
            float _5048;
            if (_376.lamp_inner_spot[_5005].y > 0.5)
            {
                float _3938 = _3912 * smoothstep(_376.lamp_dir_outer[_5005].w, fast::max(_376.lamp_dir_outer[_5005].w + 9.9999997473787516355514526367188e-06, _376.lamp_inner_spot[_5005].x), dot(-_3892, _376.lamp_dir_outer[_5005].xyz));
                float _5049;
                if (_5005 == _376.shadow_lamp)
                {
                    float _5038;
                    do
                    {
                        float _4015 = fast::max(_376.lamp_dir_outer[_376.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _4062 = _376.spot_light_vp * float4(in.world_pos + (_4884 * ((((((fast::max(0.0, (_376.spot_light_vp * float4(in.world_pos, 1.0)).w) * _376.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_4015 * _4015), 0.0, 1.0))) / _4015) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4884, _3892) * dot(_4884, _3892)), 0.0, 1.0)))), 1.0);
                        float4 _3965 = _4062;
                        if (_3965.w <= 0.0)
                        {
                            _5038 = 1.0;
                            break;
                        }
                        float3 _4073 = _4062.xyz / float3(_3965.w);
                        float3 _3966 = _4073;
                        float2 _4078 = (_4073.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4078 < float2(0.0)) || any(_4078 > float2(1.0))) || (_3966.z < 0.0)) || (_3966.z > 1.0))
                        {
                            _5038 = 1.0;
                            break;
                        }
                        float4 _4102 = _376.spot_light_vp * float4(_2233, 0.0);
                        float4 _3968 = _4102;
                        float4 _4109 = _376.spot_light_vp * float4(_2235, 0.0);
                        float4 _3969 = _4109;
                        float3 _3970 = (_4102.xyz - (_4073 * _3968.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3971 = (_4109.xyz - (_4073 * _3969.w)) * float3(0.5, -0.5, 1.0);
                        float _4136 = (_3970.x * _3971.y) - (_3970.y * _3971.x);
                        float2 _4168 = select(fast::clamp(float2((_3970.z * _3971.y) - (_3970.y * _3971.z), (_3970.x * _3971.z) - (_3970.z * _3971.x)) / float2(_4136), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4136) < 9.9999999600419720025001879548654e-13));
                        float _4185 = (_3966.z - _376.shadow_texel_bias.w) - dot(abs(_4168), float2(_376.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _5027;
                        if (_391.up_pcss.w > 0.0)
                        {
                            float _5022;
                            float _5023;
                            _5023 = 0.0;
                            _5022 = 0.0;
                            float _5121;
                            float _5122;
                            for (int _5021 = 0; _5021 < 16; _5023 = _5122, _5022 = _5121, _5021++)
                            {
                                float _4339;
                                float _4314 = (float(_5021) * 2.3999631404876708984375) + _2588;
                                float2 _4203 = (float2(cos(_4314), sin(_4314)) * sqrt((float(_5021) + 0.5) * 0.0625)) * (6.0 * _376.shadow_texel_bias.z);
                                do
                                {
                                    _4339 = spot_depth.sample(spot_samp, (_4078 + _4203), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4339 < (_4185 + dot(_4168, _4203)))
                                {
                                    _5122 = _5023 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4339 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _376.lamp_pos_radius[min(5u, _376.shadow_lamp)].w))))));
                                    _5121 = _5022 + 1.0;
                                }
                                else
                                {
                                    _5122 = _5023;
                                    _5121 = _5022;
                                }
                            }
                            float _5028;
                            if (_5022 > 0.0)
                            {
                                float _4248 = _5023 / _5022;
                                _5028 = fast::clamp(0.800000011920928955078125 + (((_3965.w - _4248) / fast::max(_4248, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5028 = 1.7000000476837158203125;
                            }
                            _5027 = _5028;
                        }
                        else
                        {
                            _5027 = 1.7000000476837158203125;
                        }
                        float _5025;
                        _5025 = 0.0;
                        float _4298;
                        for (int _5024 = 0; _5024 < 16; _5025 = _4298, _5024++)
                        {
                            float _4386;
                            float _4361 = (float(_5024) * 2.3999631404876708984375) + _2588;
                            float2 _4285 = (float2(cos(_4361), sin(_4361)) * sqrt((float(_5024) + 0.5) * 0.0625)) * (_376.shadow_texel_bias.z * _5027);
                            do
                            {
                                _4386 = spot_depth.sample(spot_samp, (_4078 + _4285), level(0.0)).x;
                                break;
                            } while(false);
                            _4298 = _5025 + step(_4185 + dot(_4168, _4285), _4386);
                        }
                        _5038 = _5025 * 0.0625;
                        break;
                    } while(false);
                    _5049 = _3938 * _5038;
                }
                else
                {
                    _5049 = _3938;
                }
                _5048 = _5049;
            }
            else
            {
                _5048 = _3912;
            }
            float3 _2323 = (_376.lamp_color_intensity[_5005].xyz * _376.lamp_color_intensity[_5005].w) * _5048;
            float _4426 = fast::clamp(dot(_4883, _3892), 0.0, 1.0);
            float _4430 = fast::max(dot(_4883, _2091), 9.9999997473787516355514526367188e-05);
            float3 _4443 = (_2091 + _3892) * rsqrt(fast::max(dot(_2091 + _3892, _2091 + _3892), 9.9999999392252902907785028219223e-09));
            float _4447 = fast::clamp(dot(_4883, _4443), 0.0, 1.0);
            float _4450 = _2252 * _2252;
            float _4453 = _4450 * _4450;
            float _4463 = (1.0 - (_4447 * _4447)) + ((_4447 * _4447) * _4453);
            _2332 = _5018 + ((((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2091, _4443), 0.0, 1.0), 5.0))) * ((_4453 / ((3.1415927410125732421875 * _4463) * _4463)) * (0.5 / fast::max((_4426 * sqrt(((_4430 * _4430) * (1.0 - _4453)) + _4453)) + (_4430 * sqrt(((_4426 * _4426) * (1.0 - _4453)) + _4453)), 9.9999999747524270787835121154785e-07)))) * _4426) * _2323);
            _2342 = _5012 + ((_2323 * fast::clamp(dot(_4884, _3892), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _5017 = _5018;
        _5011 = _5012;
    }
    else
    {
        _5017 = _2285;
        _5011 = _2293;
    }
    float3 _2029 = reflect(-_2091, _4883);
    _2029.y = abs(_2029.y);
    float3 _5014;
    float3 _5015;
    if ((_376.flags & 16u) != 0u)
    {
        float3 _2031 = _4884;
        float3 _4767 = ((((_376.sh[0].xyz * 0.2820949852466583251953125) + ((((_376.sh[1].xyz * _2031.y) + (_376.sh[2].xyz * _2031.z)) + (_376.sh[3].xyz * _2031.x)) * 0.48860299587249755859375)) + (((((_376.sh[4].xyz * _2031.x) * _2031.y) + ((_376.sh[5].xyz * _2031.y) * _2031.z)) + ((_376.sh[7].xyz * _2031.x) * _2031.z)) * 1.09254801273345947265625)) + ((_376.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2031.z) * _2031.z) - 1.0))) + ((_376.sh[8].xyz * 0.546274006366729736328125) * ((_2031.x * _2031.x) - (_2031.y * _2031.y)));
        _5015 = env_tex.sample(env_samp, _2029, level(_2252 * _376.max_lod)).xyz * _376.ibl_strength;
        _5014 = _5011 + ((fast::max(float3(0.0), _4767) * _376.ibl_strength) * float3(0.3183098733425140380859375));
    }
    else
    {
        float3 _2032 = _2029;
        float3 _2033 = _4884;
        _5015 = mix(_376.hemi_ground.xyz, _376.hemi_sky.xyz, float3((_2032.y * 0.5) + 0.5));
        _5014 = _5011 + mix(_376.hemi_ground.xyz, _376.hemi_sky.xyz, float3((_2033.y * 0.5) + 0.5));
    }
    float _2397 = exp((-(_2110 / sqrt(1.0 - ((1.0 - (_1970.y * _1970.y)) * 0.56277787685394287109375)))) / fast::max(_1328.shallow_clarity.w, 0.0500000007450580596923828125));
    float _2413 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_4883, _2091), 0.0, 1.0), 5.0);
    float _2416 = 0.819999992847442626953125 * _2397;
    float _2470 = (_1328.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_1328.deep_foam.w, 0.0199999995529651641845703125), _2110)) * mix(0.550000011920928955078125, 1.4500000476837158203125, fast::clamp(0.5 + (1.60000002384185791015625 * (_1977.x + _1979.y)), 0.0, 1.0))) : 0.0;
    float3 _2479 = mix((((((mix(_1328.deep_foam.xyz, _1328.shallow_clarity.xyz, float3(_2397)) * _5014) + (_1328.shallow_clarity.xyz * _1328.foam_emissive.w)) * (1.0 - _2416)) * (0.980000019073486328125 - _2413)) + (_5015 * (0.0199999995529651641845703125 + _2413))) + (_5017 * _1328.ripple.w), _1328.foam_emissive.xyz * _5014, float3(_2470));
    float _2482 = mix(1.0 - (_2416 * (0.980000019073486328125 - _2413)), 1.0, _2470);
    float3 _2044 = _2080;
    float3 _5019;
    if (((_376.flags & 1u) != 0u) && (_376.fog_color_density.w > 0.0))
    {
        float _4815 = fast::max(_391.forward_falloff.w, 0.0);
        float _4821 = fast::clamp((-_2044.y) * _4815, -40.0, 40.0);
        _5019 = mix((_376.fog_color_density.xyz + (((_376.sun_color.xyz * _376.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2091, _376.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _2482, _2479, float3(exp(((-(_376.fog_color_density.w * exp(fast::clamp((_391.right_base.w - _376.camera_pos.y) * _4815, -40.0, 40.0)))) * length(_2080)) * ((abs(_4821) < 0.001000000047497451305389404296875) ? (1.0 - (_4821 * 0.5)) : ((1.0 - exp(-_4821)) / _4821)))));
    }
    else
    {
        _5019 = _2479;
    }
    out._entryPointOutput = float4(_5019, _2482) * smoothstep(0.0, 0.119999997317790985107421875, _2110);
    return out;
}
