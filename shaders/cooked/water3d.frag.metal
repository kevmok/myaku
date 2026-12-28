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

constant spvUnsafeArray<float, 4> _171 = spvUnsafeArray<float, 4>({ 14.0, 7.80000019073486328125, 4.30000019073486328125, 2.5 });
constant spvUnsafeArray<float, 4> _189 = spvUnsafeArray<float, 4>({ 0.4199999868869781494140625, 0.2800000011920928955078125, 0.180000007152557373046875, 0.119999997317790985107421875 });
constant spvUnsafeArray<float, 4> _204 = spvUnsafeArray<float, 4>({ 0.2199999988079071044921875, 0.20000000298023223876953125, 0.1599999964237213134765625, 0.14000000059604644775390625 });
constant spvUnsafeArray<float2, 4> _231 = spvUnsafeArray<float2, 4>({ float2(0.865999996662139892578125, 0.5), float2(-0.55470001697540283203125, 0.832099974155426025390625), float2(0.274699985980987548828125, -0.961499989032745361328125), float2(-0.919099986553192138671875, -0.3939000070095062255859375) });

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 world_pos [[user(locn0)]];
    float2 wave_meta [[user(locn1)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant WaterFragUniform& _1531 [[buffer(0)]], constant PbrSceneUniform& _592 [[buffer(1)]], constant CascadeUniform& _604 [[buffer(2)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> ripple_tex [[texture(1)]], texturecube<float> env_tex [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], sampler scene_depth_samp [[sampler(0)]], sampler ripple_samp [[sampler(1)]], sampler env_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _2403 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _592.inv_screen), level(0.0));
    float _2404 = _2403.x;
    bool _2406 = _2404 == 1.0;
    float _2960 = (_1531.depth_wave.z > 0.5) ? ((_1531.depth_wave.y - _2404) / _1531.depth_wave.x) : (_1531.depth_wave.y / (_2404 + _1531.depth_wave.x));
    float _2980 = (_1531.depth_wave.z > 0.5) ? ((_1531.depth_wave.y - gl_FragCoord.z) / _1531.depth_wave.x) : (_1531.depth_wave.y / (gl_FragCoord.z + _1531.depth_wave.x));
    if ((!_2406) && (_2960 < (_2980 - 9.9999997473787516355514526367188e-05)))
    {
        discard_fragment();
    }
    float3 _2425 = _592.camera_pos.xyz - in.world_pos;
    float3 _2436 = select(fast::normalize(_2425), -_604.forward_falloff.xyz, bool3(_1531.depth_wave.z > 0.5));
    float3 _2304 = _2436;
    float _2455 = _2406 ? 1000000.0 : ((fast::max(_2960 - _2980, 0.0) / fast::max(dot(-_2436, _604.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_2304.y));
    float2 _2484 = in.world_pos.xz * _1531.ripple.x;
    float2 _2310 = _2484;
    float3 _2311 = (ripple_tex.sample(ripple_samp, (_2484 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_1531.ripple.z * _1531.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _2313 = (ripple_tex.sample(ripple_samp, ((float2((_2310.x * 0.800000011920928955078125) - (_2310.y * 0.60000002384185791015625), (_2310.x * 0.60000002384185791015625) + (_2310.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_1531.ripple.z * _1531.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float _5542;
    float3 _5543;
    do
    {
        if (_1531.depth_wave.w <= 9.9999997473787516355514526367188e-06)
        {
            _5543 = float3(0.0, 1.0, 0.0);
            _5542 = 0.0;
            break;
        }
        float3 _5537;
        float3 _5538;
        float _5539;
        float _5540;
        float _5541;
        _5541 = 0.0;
        _5540 = 1.0;
        _5539 = 1.0;
        _5538 = float3(1.0, 0.0, 0.0);
        _5537 = float3(0.0, 0.0, 1.0);
        float3 _3125;
        float3 _3148;
        float _3157;
        float _3166;
        float _3175;
        for (int _5536 = 0; _5536 < 4; _5541 = _3175, _5540 = _3166, _5539 = _3157, _5538 = _3125, _5537 = _3148, _5536++)
        {
            float _3026 = 6.283185482025146484375 / _171[_5536];
            float _3037 = _3026 * (_1531.depth_wave.w * _189[_5536]);
            float2 _2999 = _231[_5536];
            float _3059 = (_3026 * dot(_231[_5536], in.world_pos.xz)) + ((sqrt(1.5613100528717041015625 * _171[_5536]) * _3026) * _1531.ripple.z);
            float _3099 = (fast::min(_204[_5536], 0.85000002384185791015625 / fast::max(_3037 * 4.0, 9.9999997473787516355514526367188e-05)) * _3037) * sin(_3059);
            float _3102 = _3037 * cos(_3059);
            _3125 = _5538 + float3(((-_2999.x) * _2999.x) * _3099, _2999.x * _3102, ((-_2999.x) * _2999.y) * _3099);
            _3148 = _5537 + float3(((-_2999.x) * _2999.y) * _3099, _2999.y * _3102, ((-_2999.y) * _2999.y) * _3099);
            _3157 = _5539 - ((_2999.x * _2999.x) * _3099);
            _3166 = _5540 - ((_2999.y * _2999.y) * _3099);
            _3175 = _5541 - ((_2999.x * _2999.y) * _3099);
        }
        _5543 = fast::normalize(cross(_5537, _5538));
        _5542 = fast::clamp(1.0 - ((_5539 * _5540) - (_5541 * _5541)), 0.0, 1.0);
        break;
    } while(false);
    float3 _5529 = _5543;
    float2 _2320 = (float2(_2311.x, -_2311.y) + float2((_2313.x * 0.800000011920928955078125) - (_2313.y * 0.60000002384185791015625), -((_2313.x * 0.60000002384185791015625) + (_2313.y * 0.800000011920928955078125)))) + (float2(_5529.x, _5529.z) / float2(fast::max(_5529.y, 0.25)));
    float3 _2577 = fast::normalize(float3(_2320.x, fast::max(_2311.z * _2313.z, 0.20000000298023223876953125), _2320.y));
    float3 _5545;
    float3 _5546;
    if (_2304.y < 0.0)
    {
        _5546 = float3(-0.0, -1.0, -0.0);
        _5545 = -_2577;
    }
    else
    {
        _5546 = float3(0.0, 1.0, 0.0);
        _5545 = _2577;
    }
    float3 _2588 = dfdx(in.world_pos);
    float3 _2590 = dfdy(in.world_pos);
    float3 _2592 = dfdx(_5545);
    float3 _2594 = dfdy(_5545);
    float _2607 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_2592, _2592) + dot(_2594, _2594)), 0.180000007152557373046875), 0.0, 1.0)));
    float _3209 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _2619 = _592.sun_color.xyz * _592.sun_dir_and_intensity.w;
    float3 _5643;
    if ((_592.flags & 2u) != 0u)
    {
        float _5597;
        do
        {
            float _3245 = dot(in.world_pos - _592.camera_pos.xyz, _604.forward_falloff.xyz);
            if (_3245 >= _604.splits.w)
            {
                _5597 = 1.0;
                break;
            }
            int _3266 = (_3245 > _604.splits.z) ? 3 : ((_3245 > _604.splits.y) ? 2 : int(_3245 > _604.splits.x));
            float4x4 _3217 = transpose(_604.cascade_vp[_3266]);
            float _5565;
            do
            {
                float _3363 = (_3266 < 0) ? _592.shadow_texel_bias.z : _592.shadow_texel_bias.x;
                float _5547;
                if (_3266 < 0)
                {
                    float _3375 = fast::max(_592.lamp_dir_outer[_592.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _5547 = (((fast::max(0.0, (_604.cascade_vp[_3266] * float4(in.world_pos, 1.0)).w) * _3363) * 2.0) * sqrt(fast::clamp(1.0 - (_3375 * _3375), 0.0, 1.0))) / _3375;
                }
                else
                {
                    _5547 = _604.world_texel[max(0, _3266)];
                }
                float4 _3422 = _604.cascade_vp[_3266] * float4(in.world_pos + (_5546 * ((_5547 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5546, _592.sun_dir_and_intensity.xyz) * dot(_5546, _592.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _3325 = _3422;
                if (_3325.w <= 0.0)
                {
                    _5565 = 1.0;
                    break;
                }
                float3 _3433 = _3422.xyz / float3(_3325.w);
                float3 _3326 = _3433;
                float2 _3438 = (_3433.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_3438 < float2(0.0)) || any(_3438 > float2(1.0))) || (_3326.z < 0.0)) || (_3326.z > 1.0))
                {
                    _5565 = 1.0;
                    break;
                }
                float4 _3462 = _604.cascade_vp[_3266] * float4(_2588, 0.0);
                float4 _3328 = _3462;
                float4 _3469 = _604.cascade_vp[_3266] * float4(_2590, 0.0);
                float4 _3329 = _3469;
                float3 _3330 = (_3462.xyz - (_3433 * _3328.w)) * float3(0.5, -0.5, 1.0);
                float3 _3331 = (_3469.xyz - (_3433 * _3329.w)) * float3(0.5, -0.5, 1.0);
                float _3496 = (_3330.x * _3331.y) - (_3330.y * _3331.x);
                float2 _3528 = select(fast::clamp(float2((_3330.z * _3331.y) - (_3330.y * _3331.z), (_3330.x * _3331.z) - (_3330.z * _3331.x)) / float2(_3496), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3496) < 9.9999999600419720025001879548654e-13));
                float _3545 = (_3326.z - ((_3266 < 0) ? _592.shadow_texel_bias.w : _592.shadow_texel_bias.y)) - dot(abs(_3528), float2(_3363) * 0.550000011920928955078125);
                float _5554;
                if ((_604.up_pcss.w > 0.0) && (_3266 <= 0))
                {
                    float _5549;
                    float _5550;
                    _5550 = 0.0;
                    _5549 = 0.0;
                    float _5775;
                    float _5776;
                    for (int _5548 = 0; _5548 < 16; _5550 = _5776, _5549 = _5775, _5548++)
                    {
                        float _3674 = (float(_5548) * 2.3999631404876708984375) + _3209;
                        float2 _3563 = (float2(cos(_3674), sin(_3674)) * sqrt((float(_5548) + 0.5) * 0.0625)) * (6.0 * _3363);
                        float2 _3566 = _3438 + _3563;
                        float _5560;
                        do
                        {
                            if (_3266 < 0)
                            {
                                _5560 = spot_depth.sample(spot_samp, _3566, level(0.0)).x;
                                break;
                            }
                            float3 _3709 = float3(_3566, float(_3266));
                            _5560 = sun_depth.sample(sun_samp, _3709.xy, uint(rint(_3709.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_5560 < (_3545 + dot(_3528, _3563)))
                        {
                            _5776 = _5550 + ((_3266 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5560 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _592.lamp_pos_radius[min(5u, _592.shadow_lamp)].w)))))) : _5560);
                            _5775 = _5549 + 1.0;
                        }
                        else
                        {
                            _5776 = _5550;
                            _5775 = _5549;
                        }
                    }
                    float _5555;
                    if (_5549 > 0.0)
                    {
                        float _3608 = _5550 / _5549;
                        _5555 = fast::clamp(0.800000011920928955078125 + (((_3266 < 0) ? ((_3325.w - _3608) / fast::max(_3608, 0.1500000059604644775390625)) : ((_3326.z - _3608) / length(_3217[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _5555 = 1.7000000476837158203125;
                    }
                    _5554 = _5555;
                }
                else
                {
                    _5554 = 1.7000000476837158203125;
                }
                float _5552;
                _5552 = 0.0;
                float _3658;
                for (int _5551 = 0; _5551 < 16; _5552 = _3658, _5551++)
                {
                    float _3721 = (float(_5551) * 2.3999631404876708984375) + _3209;
                    float2 _3645 = (float2(cos(_3721), sin(_3721)) * sqrt((float(_5551) + 0.5) * 0.0625)) * (_3363 * _5554);
                    float2 _3653 = _3438 + _3645;
                    float _5557;
                    do
                    {
                        if (_3266 < 0)
                        {
                            _5557 = spot_depth.sample(spot_samp, _3653, level(0.0)).x;
                            break;
                        }
                        float3 _3756 = float3(_3653, float(_3266));
                        _5557 = sun_depth.sample(sun_samp, _3756.xy, uint(rint(_3756.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3658 = _5552 + step(_3545 + dot(_3528, _3645), _5557);
                }
                _5565 = _5552 * 0.0625;
                break;
            } while(false);
            float _3289 = smoothstep(_604.splits[_3266] * 0.89999997615814208984375, _604.splits[_3266], _3245);
            float _5596;
            if (_3289 > 0.0)
            {
                float _5595;
                if (_3266 < 3)
                {
                    int _3297 = _3266 + 1;
                    int _3299 = _3266 + 1;
                    float4x4 _3227 = transpose(_604.cascade_vp[_3299]);
                    float _5584;
                    do
                    {
                        float _3806 = (_3297 < 0) ? _592.shadow_texel_bias.z : _592.shadow_texel_bias.x;
                        float _5566;
                        if (_3297 < 0)
                        {
                            float _3818 = fast::max(_592.lamp_dir_outer[_592.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _5566 = (((fast::max(0.0, (_604.cascade_vp[_3299] * float4(in.world_pos, 1.0)).w) * _3806) * 2.0) * sqrt(fast::clamp(1.0 - (_3818 * _3818), 0.0, 1.0))) / _3818;
                        }
                        else
                        {
                            _5566 = _604.world_texel[max(0, _3297)];
                        }
                        float4 _3865 = _604.cascade_vp[_3299] * float4(in.world_pos + (_5546 * ((_5566 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5546, _592.sun_dir_and_intensity.xyz) * dot(_5546, _592.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _3768 = _3865;
                        if (_3768.w <= 0.0)
                        {
                            _5584 = 1.0;
                            break;
                        }
                        float3 _3876 = _3865.xyz / float3(_3768.w);
                        float3 _3769 = _3876;
                        float2 _3881 = (_3876.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_3881 < float2(0.0)) || any(_3881 > float2(1.0))) || (_3769.z < 0.0)) || (_3769.z > 1.0))
                        {
                            _5584 = 1.0;
                            break;
                        }
                        float4 _3905 = _604.cascade_vp[_3299] * float4(_2588, 0.0);
                        float4 _3771 = _3905;
                        float4 _3912 = _604.cascade_vp[_3299] * float4(_2590, 0.0);
                        float4 _3772 = _3912;
                        float3 _3773 = (_3905.xyz - (_3876 * _3771.w)) * float3(0.5, -0.5, 1.0);
                        float3 _3774 = (_3912.xyz - (_3876 * _3772.w)) * float3(0.5, -0.5, 1.0);
                        float _3939 = (_3773.x * _3774.y) - (_3773.y * _3774.x);
                        float2 _3971 = select(fast::clamp(float2((_3773.z * _3774.y) - (_3773.y * _3774.z), (_3773.x * _3774.z) - (_3773.z * _3774.x)) / float2(_3939), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3939) < 9.9999999600419720025001879548654e-13));
                        float _3988 = (_3769.z - ((_3297 < 0) ? _592.shadow_texel_bias.w : _592.shadow_texel_bias.y)) - dot(abs(_3971), float2(_3806) * 0.550000011920928955078125);
                        float _5573;
                        if ((_604.up_pcss.w > 0.0) && (_3297 <= 0))
                        {
                            float _5568;
                            float _5569;
                            _5569 = 0.0;
                            _5568 = 0.0;
                            float _5780;
                            float _5781;
                            for (int _5567 = 0; _5567 < 16; _5569 = _5781, _5568 = _5780, _5567++)
                            {
                                float _4117 = (float(_5567) * 2.3999631404876708984375) + _3209;
                                float2 _4006 = (float2(cos(_4117), sin(_4117)) * sqrt((float(_5567) + 0.5) * 0.0625)) * (6.0 * _3806);
                                float2 _4009 = _3881 + _4006;
                                float _5579;
                                do
                                {
                                    if (_3297 < 0)
                                    {
                                        _5579 = spot_depth.sample(spot_samp, _4009, level(0.0)).x;
                                        break;
                                    }
                                    float3 _4152 = float3(_4009, float(_3297));
                                    _5579 = sun_depth.sample(sun_samp, _4152.xy, uint(rint(_4152.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5579 < (_3988 + dot(_3971, _4006)))
                                {
                                    _5781 = _5569 + ((_3297 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5579 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _592.lamp_pos_radius[min(5u, _592.shadow_lamp)].w)))))) : _5579);
                                    _5780 = _5568 + 1.0;
                                }
                                else
                                {
                                    _5781 = _5569;
                                    _5780 = _5568;
                                }
                            }
                            float _5574;
                            if (_5568 > 0.0)
                            {
                                float _4051 = _5569 / _5568;
                                _5574 = fast::clamp(0.800000011920928955078125 + (((_3297 < 0) ? ((_3768.w - _4051) / fast::max(_4051, 0.1500000059604644775390625)) : ((_3769.z - _4051) / length(_3227[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5574 = 1.7000000476837158203125;
                            }
                            _5573 = _5574;
                        }
                        else
                        {
                            _5573 = 1.7000000476837158203125;
                        }
                        float _5571;
                        _5571 = 0.0;
                        float _4101;
                        for (int _5570 = 0; _5570 < 16; _5571 = _4101, _5570++)
                        {
                            float _4164 = (float(_5570) * 2.3999631404876708984375) + _3209;
                            float2 _4088 = (float2(cos(_4164), sin(_4164)) * sqrt((float(_5570) + 0.5) * 0.0625)) * (_3806 * _5573);
                            float2 _4096 = _3881 + _4088;
                            float _5576;
                            do
                            {
                                if (_3297 < 0)
                                {
                                    _5576 = spot_depth.sample(spot_samp, _4096, level(0.0)).x;
                                    break;
                                }
                                float3 _4199 = float3(_4096, float(_3297));
                                _5576 = sun_depth.sample(sun_samp, _4199.xy, uint(rint(_4199.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _4101 = _5571 + step(_3988 + dot(_3971, _4088), _5576);
                        }
                        _5584 = _5571 * 0.0625;
                        break;
                    } while(false);
                    _5595 = _5584;
                }
                else
                {
                    _5595 = 1.0;
                }
                _5596 = mix(_5565, _5595, _3289);
            }
            else
            {
                _5596 = _5565;
            }
            _5597 = _5596;
            break;
        } while(false);
        _5643 = _2619 * _5597;
    }
    else
    {
        _5643 = _2619;
    }
    float _4229 = fast::clamp(dot(_5545, _592.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _4233 = fast::max(dot(_5545, _2436), 9.9999997473787516355514526367188e-05);
    float3 _4246 = (_2436 + _592.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2436 + _592.sun_dir_and_intensity.xyz, _2436 + _592.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _4250 = fast::clamp(dot(_5545, _4246), 0.0, 1.0);
    float _4253 = _2607 * _2607;
    float _4256 = _4253 * _4253;
    float _4266 = (1.0 - (_4250 * _4250)) + ((_4250 * _4250) * _4256);
    float3 _2640 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2436, _4246), 0.0, 1.0), 5.0))) * ((_4256 / ((3.1415927410125732421875 * _4266) * _4266)) * (0.5 / fast::max((_4229 * sqrt(((_4233 * _4233) * (1.0 - _4256)) + _4256)) + (_4233 * sqrt(((_4229 * _4229) * (1.0 - _4256)) + _4256)), 9.9999999747524270787835121154785e-07)))) * _4229) * _5643;
    float3 _2648 = (_5643 * fast::clamp(dot(_5546, _592.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _5673;
    float3 _5682;
    if ((_592.flags & 8u) != 0u)
    {
        float3 _5674;
        float3 _5683;
        _5683 = _2640;
        _5674 = _2648;
        float3 _2687;
        float3 _2697;
        for (uint _5667 = 0u; _5667 < min(6u, _592.lamp_count); _5683 = _2687, _5674 = _2697, _5667++)
        {
            float3 _4505 = _592.lamp_pos_radius[_5667].xyz - in.world_pos;
            float _4509 = fast::max(dot(_4505, _4505), 9.9999999747524270787835121154785e-07);
            float3 _4513 = _4505 * rsqrt(_4509);
            float _4522 = _4509 / fast::max(_592.lamp_pos_radius[_5667].w * _592.lamp_pos_radius[_5667].w, 9.9999999747524270787835121154785e-07);
            float _4527 = fast::clamp(1.0 - (_4522 * _4522), 0.0, 1.0);
            float _4533 = (_4527 * _4527) / fast::max(_4509, 0.00999999977648258209228515625);
            float _5713;
            if (_592.lamp_inner_spot[_5667].y > 0.5)
            {
                float _4559 = _4533 * smoothstep(_592.lamp_dir_outer[_5667].w, fast::max(_592.lamp_dir_outer[_5667].w + 9.9999997473787516355514526367188e-06, _592.lamp_inner_spot[_5667].x), dot(-_4513, _592.lamp_dir_outer[_5667].xyz));
                float _5714;
                if (_5667 == _592.shadow_lamp)
                {
                    float _5703;
                    do
                    {
                        float _4636 = fast::max(_592.lamp_dir_outer[_592.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _4683 = _592.spot_light_vp * float4(in.world_pos + (_5546 * ((((((fast::max(0.0, (_592.spot_light_vp * float4(in.world_pos, 1.0)).w) * _592.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_4636 * _4636), 0.0, 1.0))) / _4636) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5546, _4513) * dot(_5546, _4513)), 0.0, 1.0)))), 1.0);
                        float4 _4586 = _4683;
                        if (_4586.w <= 0.0)
                        {
                            _5703 = 1.0;
                            break;
                        }
                        float3 _4694 = _4683.xyz / float3(_4586.w);
                        float3 _4587 = _4694;
                        float2 _4699 = (_4694.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4699 < float2(0.0)) || any(_4699 > float2(1.0))) || (_4587.z < 0.0)) || (_4587.z > 1.0))
                        {
                            _5703 = 1.0;
                            break;
                        }
                        float4 _4723 = _592.spot_light_vp * float4(_2588, 0.0);
                        float4 _4589 = _4723;
                        float4 _4730 = _592.spot_light_vp * float4(_2590, 0.0);
                        float4 _4590 = _4730;
                        float3 _4591 = (_4723.xyz - (_4694 * _4589.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4592 = (_4730.xyz - (_4694 * _4590.w)) * float3(0.5, -0.5, 1.0);
                        float _4757 = (_4591.x * _4592.y) - (_4591.y * _4592.x);
                        float2 _4789 = select(fast::clamp(float2((_4591.z * _4592.y) - (_4591.y * _4592.z), (_4591.x * _4592.z) - (_4591.z * _4592.x)) / float2(_4757), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4757) < 9.9999999600419720025001879548654e-13));
                        float _4806 = (_4587.z - _592.shadow_texel_bias.w) - dot(abs(_4789), float2(_592.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _5692;
                        if (_604.up_pcss.w > 0.0)
                        {
                            float _5687;
                            float _5688;
                            _5688 = 0.0;
                            _5687 = 0.0;
                            float _5798;
                            float _5799;
                            for (int _5686 = 0; _5686 < 16; _5688 = _5799, _5687 = _5798, _5686++)
                            {
                                float _4960;
                                float _4935 = (float(_5686) * 2.3999631404876708984375) + _3209;
                                float2 _4824 = (float2(cos(_4935), sin(_4935)) * sqrt((float(_5686) + 0.5) * 0.0625)) * (6.0 * _592.shadow_texel_bias.z);
                                do
                                {
                                    _4960 = spot_depth.sample(spot_samp, (_4699 + _4824), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_4960 < (_4806 + dot(_4789, _4824)))
                                {
                                    _5799 = _5688 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_4960 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _592.lamp_pos_radius[min(5u, _592.shadow_lamp)].w))))));
                                    _5798 = _5687 + 1.0;
                                }
                                else
                                {
                                    _5799 = _5688;
                                    _5798 = _5687;
                                }
                            }
                            float _5693;
                            if (_5687 > 0.0)
                            {
                                float _4869 = _5688 / _5687;
                                _5693 = fast::clamp(0.800000011920928955078125 + (((_4586.w - _4869) / fast::max(_4869, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5693 = 1.7000000476837158203125;
                            }
                            _5692 = _5693;
                        }
                        else
                        {
                            _5692 = 1.7000000476837158203125;
                        }
                        float _5690;
                        _5690 = 0.0;
                        float _4919;
                        for (int _5689 = 0; _5689 < 16; _5690 = _4919, _5689++)
                        {
                            float _5007;
                            float _4982 = (float(_5689) * 2.3999631404876708984375) + _3209;
                            float2 _4906 = (float2(cos(_4982), sin(_4982)) * sqrt((float(_5689) + 0.5) * 0.0625)) * (_592.shadow_texel_bias.z * _5692);
                            do
                            {
                                _5007 = spot_depth.sample(spot_samp, (_4699 + _4906), level(0.0)).x;
                                break;
                            } while(false);
                            _4919 = _5690 + step(_4806 + dot(_4789, _4906), _5007);
                        }
                        _5703 = _5690 * 0.0625;
                        break;
                    } while(false);
                    _5714 = _4559 * _5703;
                }
                else
                {
                    _5714 = _4559;
                }
                _5713 = _5714;
            }
            else
            {
                _5713 = _4533;
            }
            float3 _2678 = (_592.lamp_color_intensity[_5667].xyz * _592.lamp_color_intensity[_5667].w) * _5713;
            float _5047 = fast::clamp(dot(_5545, _4513), 0.0, 1.0);
            float _5051 = fast::max(dot(_5545, _2436), 9.9999997473787516355514526367188e-05);
            float3 _5064 = (_2436 + _4513) * rsqrt(fast::max(dot(_2436 + _4513, _2436 + _4513), 9.9999999392252902907785028219223e-09));
            float _5068 = fast::clamp(dot(_5545, _5064), 0.0, 1.0);
            float _5071 = _2607 * _2607;
            float _5074 = _5071 * _5071;
            float _5084 = (1.0 - (_5068 * _5068)) + ((_5068 * _5068) * _5074);
            _2687 = _5683 + ((((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2436, _5064), 0.0, 1.0), 5.0))) * ((_5074 / ((3.1415927410125732421875 * _5084) * _5084)) * (0.5 / fast::max((_5047 * sqrt(((_5051 * _5051) * (1.0 - _5074)) + _5074)) + (_5051 * sqrt(((_5047 * _5047) * (1.0 - _5074)) + _5074)), 9.9999999747524270787835121154785e-07)))) * _5047) * _2678);
            _2697 = _5674 + ((_2678 * fast::clamp(dot(_5546, _4513), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _5682 = _5683;
        _5673 = _5674;
    }
    else
    {
        _5682 = _2640;
        _5673 = _2648;
    }
    float3 _2365 = reflect(-_2436, _5545);
    _2365.y = abs(_2365.y);
    float3 _5679;
    float3 _5680;
    if ((_592.flags & 16u) != 0u)
    {
        float3 _2367 = _5546;
        float3 _5388 = ((((_592.sh[0].xyz * 0.2820949852466583251953125) + ((((_592.sh[1].xyz * _2367.y) + (_592.sh[2].xyz * _2367.z)) + (_592.sh[3].xyz * _2367.x)) * 0.48860299587249755859375)) + (((((_592.sh[4].xyz * _2367.x) * _2367.y) + ((_592.sh[5].xyz * _2367.y) * _2367.z)) + ((_592.sh[7].xyz * _2367.x) * _2367.z)) * 1.09254801273345947265625)) + ((_592.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2367.z) * _2367.z) - 1.0))) + ((_592.sh[8].xyz * 0.546274006366729736328125) * ((_2367.x * _2367.x) - (_2367.y * _2367.y)));
        _5680 = env_tex.sample(env_samp, _2365, level(_2607 * _592.max_lod)).xyz * _592.ibl_strength;
        _5679 = _5673 + ((fast::max(float3(0.0), _5388) * _592.ibl_strength) * float3(0.3183098733425140380859375));
    }
    else
    {
        float3 _2368 = _2365;
        float3 _2369 = _5546;
        _5680 = mix(_592.hemi_ground.xyz, _592.hemi_sky.xyz, float3((_2368.y * 0.5) + 0.5));
        _5679 = _5673 + mix(_592.hemi_ground.xyz, _592.hemi_sky.xyz, float3((_2369.y * 0.5) + 0.5));
    }
    float3 _2755 = exp((float3(2.400000095367431640625, 0.85000002384185791015625, 0.449999988079071044921875) / float3(fast::max(_1531.shallow_clarity.w, 0.0500000007450580596923828125))) * (-(_2455 / sqrt(1.0 - ((1.0 - (_2304.y * _2304.y)) * 0.56277787685394287109375)))));
    float _2770 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_5545, _2436), 0.0, 1.0), 5.0);
    float _2775 = 0.819999992847442626953125 * dot(_2755, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
    float _2776 = 1.0 - _2775;
    float _2886 = fast::clamp(0.5 + (1.60000002384185791015625 * (_2311.x + _2313.y)), 0.0, 1.0);
    float _2912 = fast::max((_1531.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_1531.deep_foam.w, 0.0199999995529651641845703125), fast::max(_2455 + ((_1531.depth_wave.w > 9.9999997473787516355514526367188e-06) ? ((0.07999999821186065673828125 * sin((in.world_pos.x * 2.099999904632568359375) + (_1531.ripple.z * 1.39999997615814208984375))) * cos((in.world_pos.z * 1.7999999523162841796875) - (_1531.ripple.z * 1.10000002384185791015625))) : 0.0), 0.0))) * mix(0.550000011920928955078125, 1.4500000476837158203125, _2886)) : 0.0, (_1531.depth_wave.w > 9.9999997473787516355514526367188e-06) ? (smoothstep(0.25, 0.75, fast::max(in.wave_meta.y, _5542) * mix(0.5, 1.2999999523162841796875, _2886)) * 0.85000002384185791015625) : 0.0);
    float3 _2921 = mix(((((((mix(_1531.deep_foam.xyz, _1531.shallow_clarity.xyz, _2755) * _5679) + (_1531.shallow_clarity.xyz * _1531.foam_emissive.w)) * _2776) * (0.980000019073486328125 - _2770)) + (((((_1531.shallow_clarity.xyz * _5643) * ((powr(fast::clamp(dot(_2436, -_592.sun_dir_and_intensity.xyz), 0.0, 1.0), 4.0) * 0.64999997615814208984375) + 0.20000000298023223876953125)) * ((_1531.depth_wave.w > 9.9999997473787516355514526367188e-06) ? fast::clamp(((in.wave_meta.x / _1531.depth_wave.w) * 0.5) + 0.5, 0.0, 1.0) : 0.0)) * powr(1.0 - fast::clamp(dot(_5545, _2436), 0.0, 1.0), 2.0)) * _2776)) + (_5680 * (0.0199999995529651641845703125 + _2770))) + (_5682 * _1531.ripple.w), _1531.foam_emissive.xyz * _5679, float3(_2912));
    float _2924 = mix(1.0 - (_2775 * (0.980000019073486328125 - _2770)), 1.0, _2912);
    float3 _2389 = _2425;
    float3 _5684;
    if (((_592.flags & 1u) != 0u) && (_592.fog_color_density.w > 0.0))
    {
        float _5436 = fast::max(_604.forward_falloff.w, 0.0);
        float _5442 = fast::clamp((-_2389.y) * _5436, -40.0, 40.0);
        _5684 = mix((_592.fog_color_density.xyz + (((_592.sun_color.xyz * _592.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2436, _592.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _2924, _2921, float3(exp(((-(_592.fog_color_density.w * exp(fast::clamp((_604.right_base.w - _592.camera_pos.y) * _5436, -40.0, 40.0)))) * length(_2425)) * ((abs(_5442) < 0.001000000047497451305389404296875) ? (1.0 - (_5442 * 0.5)) : ((1.0 - exp(-_5442)) / _5442)))));
    }
    else
    {
        _5684 = _2921;
    }
    out._entryPointOutput = float4(_5684, _2924) * smoothstep(0.0, 0.119999997317790985107421875, _2455);
    return out;
}
