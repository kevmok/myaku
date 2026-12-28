#pragma clang diagnostic ignored "-Wmissing-prototypes"
#pragma clang diagnostic ignored "-Wmissing-braces"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

template<typename T, uint Num>
struct spvUnsafeArray
{
    T elements[Num ? Num : 1];

    thread T& operator [] (size_t pos) thread
    {
        return elements[pos];
    }
    constexpr const thread T& operator [] (size_t pos) const thread
    {
        return elements[pos];
    }

    device T& operator [] (size_t pos) device
    {
        return elements[pos];
    }
    constexpr const device T& operator [] (size_t pos) const device
    {
        return elements[pos];
    }

    constexpr const constant T& operator [] (size_t pos) const constant
    {
        return elements[pos];
    }

    threadgroup T& operator [] (size_t pos) threadgroup
    {
        return elements[pos];
    }
    constexpr const threadgroup T& operator [] (size_t pos) const threadgroup
    {
        return elements[pos];
    }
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

struct WaterFragUniform
{
    float4 shallow_clarity;
    float4 deep_foam;
    float4 foam_emissive;
    float4 ripple;
    float4 depth_wave;
};

constant spvUnsafeArray<float, 4> _216 = spvUnsafeArray<float, 4>({ 14.0, 7.80000019073486328125, 4.30000019073486328125, 2.5 });
constant spvUnsafeArray<float, 4> _234 = spvUnsafeArray<float, 4>({ 0.4199999868869781494140625, 0.2800000011920928955078125, 0.180000007152557373046875, 0.119999997317790985107421875 });
constant spvUnsafeArray<float, 4> _249 = spvUnsafeArray<float, 4>({ 0.2199999988079071044921875, 0.20000000298023223876953125, 0.1599999964237213134765625, 0.14000000059604644775390625 });
constant spvUnsafeArray<float2, 4> _275 = spvUnsafeArray<float2, 4>({ float2(0.865999996662139892578125, 0.5), float2(-0.55470001697540283203125, 0.832099974155426025390625), float2(0.274699985980987548828125, -0.961499989032745361328125), float2(-0.919099986553192138671875, -0.3939000070095062255859375) });

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 world_pos [[user(locn0)]];
    float2 wave_meta [[user(locn1)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant WaterFragUniform& _1587 [[buffer(0)]], constant PbrSceneUniform& _633 [[buffer(1)]], constant CascadeUniform& _645 [[buffer(2)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> ripple_tex [[texture(1)]], texturecube<float> env_tex [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], sampler scene_depth_samp [[sampler(0)]], sampler ripple_samp [[sampler(1)]], sampler env_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _2446 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _633.inv_screen), level(0.0));
    float _2447 = _2446.x;
    bool _3000 = (_1587.depth_wave.z > 0.5) ? (_2447 == 1.0) : (_2447 == 0.0);
    float3 _2342 = _1587.depth_wave.xyz;
    float _5618;
    do
    {
        if (_2342.z > 0.5)
        {
            _5618 = (_2342.y - _2447) / _2342.x;
            break;
        }
        float _3022 = _2447 + _2342.x;
        _5618 = _2342.y / ((_3022 == 0.0) ? 1.0 : _3022);
        break;
    } while(false);
    float3 _2345 = _1587.depth_wave.xyz;
    float _5619;
    do
    {
        if (_2345.z > 0.5)
        {
            _5619 = (_2345.y - gl_FragCoord.z) / _2345.x;
            break;
        }
        float _3053 = gl_FragCoord.z + _2345.x;
        _5619 = _2345.y / ((_3053 == 0.0) ? 1.0 : _3053);
        break;
    } while(false);
    if ((!_3000) && (_5618 < (_5619 - 9.9999997473787516355514526367188e-05)))
    {
        discard_fragment();
    }
    float3 _2477 = _633.camera_pos.xyz - in.world_pos;
    float3 _2488 = select(fast::normalize(_2477), -_645.forward_falloff.xyz, bool3(_1587.depth_wave.z > 0.5));
    float3 _2347 = _2488;
    float _2507 = _3000 ? 1000000.0 : ((fast::max(_5618 - _5619, 0.0) / fast::max(dot(-_2488, _645.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_2347.y));
    float2 _2536 = in.world_pos.xz * _1587.ripple.x;
    float2 _2353 = _2536;
    float3 _2354 = (ripple_tex.sample(ripple_samp, (_2536 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_1587.ripple.z * _1587.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _2356 = (ripple_tex.sample(ripple_samp, ((float2((_2353.x * 0.800000011920928955078125) - (_2353.y * 0.60000002384185791015625), (_2353.x * 0.60000002384185791015625) + (_2353.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_1587.ripple.z * _1587.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float _5626;
    float3 _5627;
    do
    {
        if (_1587.depth_wave.w <= 9.9999997473787516355514526367188e-06)
        {
            _5627 = float3(0.0, 1.0, 0.0);
            _5626 = 0.0;
            break;
        }
        float3 _5621;
        float3 _5622;
        float _5623;
        float _5624;
        float _5625;
        _5625 = 0.0;
        _5624 = 1.0;
        _5623 = 1.0;
        _5622 = float3(1.0, 0.0, 0.0);
        _5621 = float3(0.0, 0.0, 1.0);
        float3 _3207;
        float3 _3230;
        float _3239;
        float _3248;
        float _3257;
        for (int _5620 = 0; _5620 < 4; _5625 = _3257, _5624 = _3248, _5623 = _3239, _5622 = _3207, _5621 = _3230, _5620++)
        {
            float _3108 = 6.283185482025146484375 / _216[_5620];
            float _3119 = _3108 * (_1587.depth_wave.w * _234[_5620]);
            float2 _3081 = _275[_5620];
            float _3141 = (_3108 * dot(_275[_5620], in.world_pos.xz)) + ((sqrt(1.5613100528717041015625 * _216[_5620]) * _3108) * _1587.ripple.z);
            float _3181 = (fast::min(_249[_5620], 0.85000002384185791015625 / fast::max(_3119 * 4.0, 9.9999997473787516355514526367188e-05)) * _3119) * sin(_3141);
            float _3184 = _3119 * cos(_3141);
            _3207 = _5622 + float3(((-_3081.x) * _3081.x) * _3181, _3081.x * _3184, ((-_3081.x) * _3081.y) * _3181);
            _3230 = _5621 + float3(((-_3081.x) * _3081.y) * _3181, _3081.y * _3184, ((-_3081.y) * _3081.y) * _3181);
            _3239 = _5623 - ((_3081.x * _3081.x) * _3181);
            _3248 = _5624 - ((_3081.y * _3081.y) * _3181);
            _3257 = _5625 - ((_3081.x * _3081.y) * _3181);
        }
        _5627 = fast::normalize(cross(_5621, _5622));
        _5626 = fast::clamp(1.0 - ((_5623 * _5624) - (_5625 * _5625)), 0.0, 1.0);
        break;
    } while(false);
    float3 _5611 = _5627;
    float2 _2363 = (float2(_2354.x, -_2354.y) + float2((_2356.x * 0.800000011920928955078125) - (_2356.y * 0.60000002384185791015625), -((_2356.x * 0.60000002384185791015625) + (_2356.y * 0.800000011920928955078125)))) + (float2(_5611.x, _5611.z) / float2(fast::max(_5611.y, 0.25)));
    float3 _2629 = fast::normalize(float3(_2363.x, fast::max(_2354.z * _2356.z, 0.20000000298023223876953125), _2363.y));
    float3 _5629;
    float3 _5630;
    if (_2347.y < 0.0)
    {
        _5630 = float3(-0.0, -1.0, -0.0);
        _5629 = -_2629;
    }
    else
    {
        _5630 = float3(0.0, 1.0, 0.0);
        _5629 = _2629;
    }
    float3 _2640 = dfdx(in.world_pos);
    float3 _2642 = dfdy(in.world_pos);
    float3 _2644 = dfdx(_5629);
    float3 _2646 = dfdy(_5629);
    float _2659 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_2644, _2644) + dot(_2646, _2646)), 0.180000007152557373046875), 0.0, 1.0)));
    float _3291 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _2671 = _633.sun_color.xyz * _633.sun_dir_and_intensity.w;
    float3 _5727;
    if ((_633.flags & 2u) != 0u)
    {
        float _5681;
        do
        {
            float _3327 = dot(in.world_pos - _633.camera_pos.xyz, _645.forward_falloff.xyz);
            if (_3327 >= _645.splits.w)
            {
                _5681 = 1.0;
                break;
            }
            int _3348 = (_3327 > _645.splits.z) ? 3 : ((_3327 > _645.splits.y) ? 2 : int(_3327 > _645.splits.x));
            float4x4 _3299 = transpose(_645.cascade_vp[_3348]);
            float _5649;
            do
            {
                float _3445 = (_3348 < 0) ? _633.shadow_texel_bias.z : _633.shadow_texel_bias.x;
                float _5631;
                if (_3348 < 0)
                {
                    float _3457 = fast::max(_633.lamp_dir_outer[_633.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _5631 = (((fast::max(0.0, (_645.cascade_vp[_3348] * float4(in.world_pos, 1.0)).w) * _3445) * 2.0) * sqrt(fast::clamp(1.0 - (_3457 * _3457), 0.0, 1.0))) / _3457;
                }
                else
                {
                    _5631 = _645.world_texel[max(0, _3348)];
                }
                float4 _3504 = _645.cascade_vp[_3348] * float4(in.world_pos + (_5630 * ((_5631 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5630, _633.sun_dir_and_intensity.xyz) * dot(_5630, _633.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _3407 = _3504;
                if (_3407.w <= 0.0)
                {
                    _5649 = 1.0;
                    break;
                }
                float3 _3515 = _3504.xyz / float3(_3407.w);
                float3 _3408 = _3515;
                float2 _3520 = (_3515.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_3520 < float2(0.0)) || any(_3520 > float2(1.0))) || (_3408.z < 0.0)) || (_3408.z > 1.0))
                {
                    _5649 = 1.0;
                    break;
                }
                float4 _3544 = _645.cascade_vp[_3348] * float4(_2640, 0.0);
                float4 _3410 = _3544;
                float4 _3551 = _645.cascade_vp[_3348] * float4(_2642, 0.0);
                float4 _3411 = _3551;
                float3 _3412 = (_3544.xyz - (_3515 * _3410.w)) * float3(0.5, -0.5, 1.0);
                float3 _3413 = (_3551.xyz - (_3515 * _3411.w)) * float3(0.5, -0.5, 1.0);
                float _3578 = (_3412.x * _3413.y) - (_3412.y * _3413.x);
                float2 _3610 = select(fast::clamp(float2((_3412.z * _3413.y) - (_3412.y * _3413.z), (_3412.x * _3413.z) - (_3412.z * _3413.x)) / float2(_3578), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3578) < 9.9999999600419720025001879548654e-13));
                float _3627 = (_3408.z - ((_3348 < 0) ? _633.shadow_texel_bias.w : _633.shadow_texel_bias.y)) - dot(abs(_3610), float2(_3445) * 0.550000011920928955078125);
                float _5638;
                if ((_645.up_pcss.w > 0.0) && (_3348 <= 0))
                {
                    float _5633;
                    float _5634;
                    _5634 = 0.0;
                    _5633 = 0.0;
                    float _5859;
                    float _5860;
                    for (int _5632 = 0; _5632 < 16; _5634 = _5860, _5633 = _5859, _5632++)
                    {
                        float _3756 = (float(_5632) * 2.3999631404876708984375) + _3291;
                        float2 _3645 = (float2(cos(_3756), sin(_3756)) * sqrt((float(_5632) + 0.5) * 0.0625)) * (6.0 * _3445);
                        float2 _3648 = _3520 + _3645;
                        float _5644;
                        do
                        {
                            if (_3348 < 0)
                            {
                                _5644 = spot_depth.sample(spot_samp, _3648, level(0.0)).x;
                                break;
                            }
                            float3 _3791 = float3(_3648, float(_3348));
                            _5644 = sun_depth.sample(sun_samp, _3791.xy, uint(rint(_3791.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_5644 < (_3627 + dot(_3610, _3645)))
                        {
                            _5860 = _5634 + ((_3348 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5644 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _633.lamp_pos_radius[min(5u, _633.shadow_lamp)].w)))))) : _5644);
                            _5859 = _5633 + 1.0;
                        }
                        else
                        {
                            _5860 = _5634;
                            _5859 = _5633;
                        }
                    }
                    float _5639;
                    if (_5633 > 0.0)
                    {
                        float _3690 = _5634 / _5633;
                        _5639 = fast::clamp(0.800000011920928955078125 + (((_3348 < 0) ? ((_3407.w - _3690) / fast::max(_3690, 0.1500000059604644775390625)) : ((_3408.z - _3690) / length(_3299[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _5639 = 1.7000000476837158203125;
                    }
                    _5638 = _5639;
                }
                else
                {
                    _5638 = 1.7000000476837158203125;
                }
                float _5636;
                _5636 = 0.0;
                float _3740;
                for (int _5635 = 0; _5635 < 16; _5636 = _3740, _5635++)
                {
                    float _3803 = (float(_5635) * 2.3999631404876708984375) + _3291;
                    float2 _3727 = (float2(cos(_3803), sin(_3803)) * sqrt((float(_5635) + 0.5) * 0.0625)) * (_3445 * _5638);
                    float2 _3735 = _3520 + _3727;
                    float _5641;
                    do
                    {
                        if (_3348 < 0)
                        {
                            _5641 = spot_depth.sample(spot_samp, _3735, level(0.0)).x;
                            break;
                        }
                        float3 _3838 = float3(_3735, float(_3348));
                        _5641 = sun_depth.sample(sun_samp, _3838.xy, uint(rint(_3838.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3740 = _5636 + step(_3627 + dot(_3610, _3727), _5641);
                }
                _5649 = _5636 * 0.0625;
                break;
            } while(false);
            float _3371 = smoothstep(_645.splits[_3348] * 0.89999997615814208984375, _645.splits[_3348], _3327);
            float _5680;
            if (_3371 > 0.0)
            {
                float _5679;
                if (_3348 < 3)
                {
                    int _3379 = _3348 + 1;
                    int _3381 = _3348 + 1;
                    float4x4 _3309 = transpose(_645.cascade_vp[_3381]);
                    float _5668;
                    do
                    {
                        float _3888 = (_3379 < 0) ? _633.shadow_texel_bias.z : _633.shadow_texel_bias.x;
                        float _5650;
                        if (_3379 < 0)
                        {
                            float _3900 = fast::max(_633.lamp_dir_outer[_633.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _5650 = (((fast::max(0.0, (_645.cascade_vp[_3381] * float4(in.world_pos, 1.0)).w) * _3888) * 2.0) * sqrt(fast::clamp(1.0 - (_3900 * _3900), 0.0, 1.0))) / _3900;
                        }
                        else
                        {
                            _5650 = _645.world_texel[max(0, _3379)];
                        }
                        float4 _3947 = _645.cascade_vp[_3381] * float4(in.world_pos + (_5630 * ((_5650 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5630, _633.sun_dir_and_intensity.xyz) * dot(_5630, _633.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3850 = _3947;
                        if (_3850.w <= 0.0)
                        {
                            _5668 = 1.0;
                            break;
                        }
                        float3 _3958 = _3947.xyz / float3(_3850.w);
                        float3 _3851 = _3958;
                        float2 _3963 = (_3958.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3963 < float2(0.0)) || any(_3963 > float2(1.0))) || (_3851.z < 0.0)) || (_3851.z > 1.0))
                        {
                            _5668 = 1.0;
                            break;
                        }
                        float4 _3987 = _645.cascade_vp[_3381] * float4(_2640, 0.0);
                        float4 _3853 = _3987;
                        float4 _3994 = _645.cascade_vp[_3381] * float4(_2642, 0.0);
                        float4 _3854 = _3994;
                        float3 _3855 = (_3987.xyz - (_3958 * _3853.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3856 = (_3994.xyz - (_3958 * _3854.w)) * float3(0.5, -0.5, 1.0);
                        float _4021 = (_3855.x * _3856.y) - (_3855.y * _3856.x);
                        float2 _4053 = select(fast::clamp(float2((_3855.z * _3856.y) - (_3855.y * _3856.z), (_3855.x * _3856.z) - (_3855.z * _3856.x)) / float2(_4021), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4021) < 9.9999999600419720025001879548654e-13));
                        float _4070 = (_3851.z - ((_3379 < 0) ? _633.shadow_texel_bias.w : _633.shadow_texel_bias.y)) - dot(abs(_4053), float2(_3888) * 0.550000011920928955078125);
                        float _5657;
                        if ((_645.up_pcss.w > 0.0) && (_3379 <= 0))
                        {
                            float _5652;
                            float _5653;
                            _5653 = 0.0;
                            _5652 = 0.0;
                            float _5864;
                            float _5865;
                            for (int _5651 = 0; _5651 < 16; _5653 = _5865, _5652 = _5864, _5651++)
                            {
                                float _4199 = (float(_5651) * 2.3999631404876708984375) + _3291;
                                float2 _4088 = (float2(cos(_4199), sin(_4199)) * sqrt((float(_5651) + 0.5) * 0.0625)) * (6.0 * _3888);
                                float2 _4091 = _3963 + _4088;
                                float _5663;
                                do
                                {
                                    if (_3379 < 0)
                                    {
                                        _5663 = spot_depth.sample(spot_samp, _4091, level(0.0)).x;
                                        break;
                                    }
                                    float3 _4234 = float3(_4091, float(_3379));
                                    _5663 = sun_depth.sample(sun_samp, _4234.xy, uint(rint(_4234.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5663 < (_4070 + dot(_4053, _4088)))
                                {
                                    _5865 = _5653 + ((_3379 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5663 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _633.lamp_pos_radius[min(5u, _633.shadow_lamp)].w)))))) : _5663);
                                    _5864 = _5652 + 1.0;
                                }
                                else
                                {
                                    _5865 = _5653;
                                    _5864 = _5652;
                                }
                            }
                            float _5658;
                            if (_5652 > 0.0)
                            {
                                float _4133 = _5653 / _5652;
                                _5658 = fast::clamp(0.800000011920928955078125 + (((_3379 < 0) ? ((_3850.w - _4133) / fast::max(_4133, 0.1500000059604644775390625)) : ((_3851.z - _4133) / length(_3309[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5658 = 1.7000000476837158203125;
                            }
                            _5657 = _5658;
                        }
                        else
                        {
                            _5657 = 1.7000000476837158203125;
                        }
                        float _5655;
                        _5655 = 0.0;
                        float _4183;
                        for (int _5654 = 0; _5654 < 16; _5655 = _4183, _5654++)
                        {
                            float _4246 = (float(_5654) * 2.3999631404876708984375) + _3291;
                            float2 _4170 = (float2(cos(_4246), sin(_4246)) * sqrt((float(_5654) + 0.5) * 0.0625)) * (_3888 * _5657);
                            float2 _4178 = _3963 + _4170;
                            float _5660;
                            do
                            {
                                if (_3379 < 0)
                                {
                                    _5660 = spot_depth.sample(spot_samp, _4178, level(0.0)).x;
                                    break;
                                }
                                float3 _4281 = float3(_4178, float(_3379));
                                _5660 = sun_depth.sample(sun_samp, _4281.xy, uint(rint(_4281.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _4183 = _5655 + step(_4070 + dot(_4053, _4170), _5660);
                        }
                        _5668 = _5655 * 0.0625;
                        break;
                    } while(false);
                    _5679 = _5668;
                }
                else
                {
                    _5679 = 1.0;
                }
                _5680 = mix(_5649, _5679, _3371);
            }
            else
            {
                _5680 = _5649;
            }
            _5681 = _5680;
            break;
        } while(false);
        _5727 = _2671 * _5681;
    }
    else
    {
        _5727 = _2671;
    }
    float _4311 = fast::clamp(dot(_5629, _633.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _4315 = fast::max(dot(_5629, _2488), 9.9999997473787516355514526367188e-05);
    float3 _4328 = (_2488 + _633.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2488 + _633.sun_dir_and_intensity.xyz, _2488 + _633.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _4332 = fast::clamp(dot(_5629, _4328), 0.0, 1.0);
    float _4335 = _2659 * _2659;
    float _4338 = _4335 * _4335;
    float _4348 = (1.0 - (_4332 * _4332)) + ((_4332 * _4332) * _4338);
    float3 _2692 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2488, _4328), 0.0, 1.0), 5.0))) * ((_4338 / ((3.1415927410125732421875 * _4348) * _4348)) * (0.5 / fast::max((_4311 * sqrt(((_4315 * _4315) * (1.0 - _4338)) + _4338)) + (_4315 * sqrt(((_4311 * _4311) * (1.0 - _4338)) + _4338)), 9.9999999747524270787835121154785e-07)))) * _4311) * _5727;
    float3 _2700 = (_5727 * fast::clamp(dot(_5630, _633.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _5757;
    float3 _5766;
    if ((_633.flags & 8u) != 0u)
    {
        float3 _5758;
        float3 _5767;
        _5767 = _2692;
        _5758 = _2700;
        float3 _2739;
        float3 _2749;
        for (uint _5751 = 0u; _5751 < min(6u, _633.lamp_count); _5767 = _2739, _5758 = _2749, _5751++)
        {
            float3 _4587 = _633.lamp_pos_radius[_5751].xyz - in.world_pos;
            float _4591 = fast::max(dot(_4587, _4587), 9.9999999747524270787835121154785e-07);
            float3 _4595 = _4587 * rsqrt(_4591);
            float _4604 = _4591 / fast::max(_633.lamp_pos_radius[_5751].w * _633.lamp_pos_radius[_5751].w, 9.9999999747524270787835121154785e-07);
            float _4609 = fast::clamp(1.0 - (_4604 * _4604), 0.0, 1.0);
            float _4615 = (_4609 * _4609) / fast::max(_4591, 0.00999999977648258209228515625);
            float _5797;
            if (_633.lamp_inner_spot[_5751].y > 0.5)
            {
                float _4641 = _4615 * smoothstep(_633.lamp_dir_outer[_5751].w, fast::max(_633.lamp_dir_outer[_5751].w + 9.9999997473787516355514526367188e-06, _633.lamp_inner_spot[_5751].x), dot(-_4595, _633.lamp_dir_outer[_5751].xyz));
                float _5798;
                if (_5751 == _633.shadow_lamp)
                {
                    float _5787;
                    do
                    {
                        float _4718 = fast::max(_633.lamp_dir_outer[_633.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _4765 = _633.spot_light_vp * float4(in.world_pos + (_5630 * ((((((fast::max(0.0, (_633.spot_light_vp * float4(in.world_pos, 1.0)).w) * _633.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_4718 * _4718), 0.0, 1.0))) / _4718) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5630, _4595) * dot(_5630, _4595)), 0.0, 1.0)))), 1.0);
                        float4 _4668 = _4765;
                        if (_4668.w <= 0.0)
                        {
                            _5787 = 1.0;
                            break;
                        }
                        float3 _4776 = _4765.xyz / float3(_4668.w);
                        float3 _4669 = _4776;
                        float2 _4781 = (_4776.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4781 < float2(0.0)) || any(_4781 > float2(1.0))) || (_4669.z < 0.0)) || (_4669.z > 1.0))
                        {
                            _5787 = 1.0;
                            break;
                        }
                        float4 _4805 = _633.spot_light_vp * float4(_2640, 0.0);
                        float4 _4671 = _4805;
                        float4 _4812 = _633.spot_light_vp * float4(_2642, 0.0);
                        float4 _4672 = _4812;
                        float3 _4673 = (_4805.xyz - (_4776 * _4671.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4674 = (_4812.xyz - (_4776 * _4672.w)) * float3(0.5, -0.5, 1.0);
                        float _4839 = (_4673.x * _4674.y) - (_4673.y * _4674.x);
                        float2 _4871 = select(fast::clamp(float2((_4673.z * _4674.y) - (_4673.y * _4674.z), (_4673.x * _4674.z) - (_4673.z * _4674.x)) / float2(_4839), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4839) < 9.9999999600419720025001879548654e-13));
                        float _4888 = (_4669.z - _633.shadow_texel_bias.w) - dot(abs(_4871), float2(_633.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _5776;
                        if (_645.up_pcss.w > 0.0)
                        {
                            float _5771;
                            float _5772;
                            _5772 = 0.0;
                            _5771 = 0.0;
                            float _5882;
                            float _5883;
                            for (int _5770 = 0; _5770 < 16; _5772 = _5883, _5771 = _5882, _5770++)
                            {
                                float _5042;
                                float _5017 = (float(_5770) * 2.3999631404876708984375) + _3291;
                                float2 _4906 = (float2(cos(_5017), sin(_5017)) * sqrt((float(_5770) + 0.5) * 0.0625)) * (6.0 * _633.shadow_texel_bias.z);
                                do
                                {
                                    _5042 = spot_depth.sample(spot_samp, (_4781 + _4906), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5042 < (_4888 + dot(_4871, _4906)))
                                {
                                    _5883 = _5772 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5042 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _633.lamp_pos_radius[min(5u, _633.shadow_lamp)].w))))));
                                    _5882 = _5771 + 1.0;
                                }
                                else
                                {
                                    _5883 = _5772;
                                    _5882 = _5771;
                                }
                            }
                            float _5777;
                            if (_5771 > 0.0)
                            {
                                float _4951 = _5772 / _5771;
                                _5777 = fast::clamp(0.800000011920928955078125 + (((_4668.w - _4951) / fast::max(_4951, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5777 = 1.7000000476837158203125;
                            }
                            _5776 = _5777;
                        }
                        else
                        {
                            _5776 = 1.7000000476837158203125;
                        }
                        float _5774;
                        _5774 = 0.0;
                        float _5001;
                        for (int _5773 = 0; _5773 < 16; _5774 = _5001, _5773++)
                        {
                            float _5089;
                            float _5064 = (float(_5773) * 2.3999631404876708984375) + _3291;
                            float2 _4988 = (float2(cos(_5064), sin(_5064)) * sqrt((float(_5773) + 0.5) * 0.0625)) * (_633.shadow_texel_bias.z * _5776);
                            do
                            {
                                _5089 = spot_depth.sample(spot_samp, (_4781 + _4988), level(0.0)).x;
                                break;
                            } while(false);
                            _5001 = _5774 + step(_4888 + dot(_4871, _4988), _5089);
                        }
                        _5787 = _5774 * 0.0625;
                        break;
                    } while(false);
                    _5798 = _4641 * _5787;
                }
                else
                {
                    _5798 = _4641;
                }
                _5797 = _5798;
            }
            else
            {
                _5797 = _4615;
            }
            float3 _2730 = (_633.lamp_color_intensity[_5751].xyz * _633.lamp_color_intensity[_5751].w) * _5797;
            float _5129 = fast::clamp(dot(_5629, _4595), 0.0, 1.0);
            float _5133 = fast::max(dot(_5629, _2488), 9.9999997473787516355514526367188e-05);
            float3 _5146 = (_2488 + _4595) * rsqrt(fast::max(dot(_2488 + _4595, _2488 + _4595), 9.9999999392252902907785028219223e-09));
            float _5150 = fast::clamp(dot(_5629, _5146), 0.0, 1.0);
            float _5153 = _2659 * _2659;
            float _5156 = _5153 * _5153;
            float _5166 = (1.0 - (_5150 * _5150)) + ((_5150 * _5150) * _5156);
            _2739 = _5767 + ((((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2488, _5146), 0.0, 1.0), 5.0))) * ((_5156 / ((3.1415927410125732421875 * _5166) * _5166)) * (0.5 / fast::max((_5129 * sqrt(((_5133 * _5133) * (1.0 - _5156)) + _5156)) + (_5133 * sqrt(((_5129 * _5129) * (1.0 - _5156)) + _5156)), 9.9999999747524270787835121154785e-07)))) * _5129) * _2730);
            _2749 = _5758 + ((_2730 * fast::clamp(dot(_5630, _4595), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _5766 = _5767;
        _5757 = _5758;
    }
    else
    {
        _5766 = _2692;
        _5757 = _2700;
    }
    float3 _2408 = reflect(-_2488, _5629);
    _2408.y = abs(_2408.y);
    float3 _5763;
    float3 _5764;
    if ((_633.flags & 16u) != 0u)
    {
        float3 _2410 = _5630;
        float3 _5470 = ((((_633.sh[0].xyz * 0.2820949852466583251953125) + ((((_633.sh[1].xyz * _2410.y) + (_633.sh[2].xyz * _2410.z)) + (_633.sh[3].xyz * _2410.x)) * 0.48860299587249755859375)) + (((((_633.sh[4].xyz * _2410.x) * _2410.y) + ((_633.sh[5].xyz * _2410.y) * _2410.z)) + ((_633.sh[7].xyz * _2410.x) * _2410.z)) * 1.09254801273345947265625)) + ((_633.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2410.z) * _2410.z) - 1.0))) + ((_633.sh[8].xyz * 0.546274006366729736328125) * ((_2410.x * _2410.x) - (_2410.y * _2410.y)));
        _5764 = env_tex.sample(env_samp, _2408, level(_2659 * _633.max_lod)).xyz * _633.ibl_strength;
        _5763 = _5757 + ((fast::max(float3(0.0), _5470) * _633.ibl_strength) * float3(0.3183098733425140380859375));
    }
    else
    {
        float3 _2411 = _2408;
        float3 _2412 = _5630;
        _5764 = mix(_633.hemi_ground.xyz, _633.hemi_sky.xyz, float3((_2411.y * 0.5) + 0.5));
        _5763 = _5757 + mix(_633.hemi_ground.xyz, _633.hemi_sky.xyz, float3((_2412.y * 0.5) + 0.5));
    }
    float3 _2807 = exp((float3(2.400000095367431640625, 0.85000002384185791015625, 0.449999988079071044921875) / float3(fast::max(_1587.shallow_clarity.w, 0.0500000007450580596923828125))) * (-(_2507 / sqrt(1.0 - ((1.0 - (_2347.y * _2347.y)) * 0.56277787685394287109375)))));
    float _2822 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_5629, _2488), 0.0, 1.0), 5.0);
    float _2827 = 0.819999992847442626953125 * dot(_2807, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
    float _2828 = 1.0 - _2827;
    float _2938 = fast::clamp(0.5 + (1.60000002384185791015625 * (_2354.x + _2356.y)), 0.0, 1.0);
    float _2964 = fast::max((_1587.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_1587.deep_foam.w, 0.0199999995529651641845703125), fast::max(_2507 + ((_1587.depth_wave.w > 9.9999997473787516355514526367188e-06) ? ((0.07999999821186065673828125 * sin((in.world_pos.x * 2.099999904632568359375) + (_1587.ripple.z * 1.39999997615814208984375))) * cos((in.world_pos.z * 1.7999999523162841796875) - (_1587.ripple.z * 1.10000002384185791015625))) : 0.0), 0.0))) * mix(0.550000011920928955078125, 1.4500000476837158203125, _2938)) : 0.0, (_1587.depth_wave.w > 9.9999997473787516355514526367188e-06) ? (smoothstep(0.25, 0.75, fast::max(in.wave_meta.y, _5626) * mix(0.5, 1.2999999523162841796875, _2938)) * 0.85000002384185791015625) : 0.0);
    float3 _2973 = mix(((((((mix(_1587.deep_foam.xyz, _1587.shallow_clarity.xyz, _2807) * _5763) + (_1587.shallow_clarity.xyz * _1587.foam_emissive.w)) * _2828) * (0.980000019073486328125 - _2822)) + (((((_1587.shallow_clarity.xyz * _5727) * ((powr(fast::clamp(dot(_2488, -_633.sun_dir_and_intensity.xyz), 0.0, 1.0), 4.0) * 0.64999997615814208984375) + 0.20000000298023223876953125)) * ((_1587.depth_wave.w > 9.9999997473787516355514526367188e-06) ? fast::clamp(((in.wave_meta.x / _1587.depth_wave.w) * 0.5) + 0.5, 0.0, 1.0) : 0.0)) * powr(1.0 - fast::clamp(dot(_5629, _2488), 0.0, 1.0), 2.0)) * _2828)) + (_5764 * (0.0199999995529651641845703125 + _2822))) + (_5766 * _1587.ripple.w), _1587.foam_emissive.xyz * _5763, float3(_2964));
    float _2976 = mix(1.0 - (_2827 * (0.980000019073486328125 - _2822)), 1.0, _2964);
    float3 _2432 = _2477;
    float3 _5768;
    if (((_633.flags & 1u) != 0u) && (_633.fog_color_density.w > 0.0))
    {
        float _5518 = fast::max(_645.forward_falloff.w, 0.0);
        float _5524 = fast::clamp((-_2432.y) * _5518, -40.0, 40.0);
        _5768 = mix((_633.fog_color_density.xyz + (((_633.sun_color.xyz * _633.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2488, _633.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _2976, _2973, float3(exp(((-(_633.fog_color_density.w * exp(fast::clamp((_645.right_base.w - _633.camera_pos.y) * _5518, -40.0, 40.0)))) * length(_2477)) * ((abs(_5524) < 0.001000000047497451305389404296875) ? (1.0 - (_5524 * 0.5)) : ((1.0 - exp(-_5524)) / _5524)))));
    }
    else
    {
        _5768 = _2973;
    }
    out._entryPointOutput = float4(_5768, _2976) * smoothstep(0.0, 0.119999997317790985107421875, _2507);
    return out;
}
