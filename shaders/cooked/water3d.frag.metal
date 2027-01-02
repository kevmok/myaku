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

struct WaterFragUniform
{
    float4 shallow_clarity;
    float4 deep_foam;
    float4 foam_emissive;
    float4 ripple;
    float4 depth_wave;
    float4x4 ssr_view_proj;
    float4 ssr_params;
    float4 ssr_tint_edge;
    float4 ssr_rough_blur;
    float4 wavelet_params;
    uint4 pulse_meta;
    float4 pulse_pos_amp[8];
    float4 pulse_phase_decay[8];
};

constant float3 _9849 = {};
constant float _10248 = {};

constant spvUnsafeArray<float, 4> _285 = spvUnsafeArray<float, 4>({ 14.0, 7.80000019073486328125, 4.30000019073486328125, 2.5 });
constant spvUnsafeArray<float, 4> _303 = spvUnsafeArray<float, 4>({ 0.4199999868869781494140625, 0.2800000011920928955078125, 0.180000007152557373046875, 0.119999997317790985107421875 });
constant spvUnsafeArray<float, 4> _318 = spvUnsafeArray<float, 4>({ 0.2199999988079071044921875, 0.20000000298023223876953125, 0.1599999964237213134765625, 0.14000000059604644775390625 });
constant spvUnsafeArray<float2, 4> _344 = spvUnsafeArray<float2, 4>({ float2(0.865999996662139892578125, 0.5), float2(-0.55470001697540283203125, 0.832099974155426025390625), float2(0.274699985980987548828125, -0.961499989032745361328125), float2(-0.919099986553192138671875, -0.3939000070095062255859375) });
constant spvUnsafeArray<float2, 4> _925 = spvUnsafeArray<float2, 4>({ float2(2.4500000476837158203125, 7.5799999237060546875), float2(-3.11999988555908203125, 12.3999996185302734375), float2(6.849999904632568359375, 17.8999996185302734375), float2(-9.1499996185302734375, 34.799999237060546875) });
constant spvUnsafeArray<float, 4> _954 = spvUnsafeArray<float, 4>({ 1.9700000286102294921875, -2.7400000095367431640625, 3.6400001049041748046875, -4.0100002288818359375 });
constant spvUnsafeArray<float, 4> _973 = spvUnsafeArray<float, 4>({ 0.0035000001080334186553955078125, 0.00200000009499490261077880859375, 0.001000000047497451305389404296875, 0.0004499999922700226306915283203125 });

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 world_pos [[user(locn0)]];
    float2 wave_meta [[user(locn1)]];
    float2 base_xz [[user(locn2)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant WaterFragUniform& _2556 [[buffer(0)]], constant PbrSceneUniform& _1186 [[buffer(1)]], constant CascadeUniform& _1198 [[buffer(2)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> ripple_tex [[texture(1)]], texturecube<float> env_tex [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texture2d<float> scene_color [[texture(5)]], sampler scene_depth_samp [[sampler(0)]], sampler ripple_samp [[sampler(1)]], sampler env_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler scene_color_samp [[sampler(5)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _4104 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _1186.inv_screen), level(0.0));
    float _4105 = _4104.x;
    bool _4784 = (_2556.depth_wave.z > 0.5) ? (_4105 == 1.0) : (_4105 == 0.0);
    float3 _3973 = _2556.depth_wave.xyz;
    float _9617;
    do
    {
        if (_3973.z > 0.5)
        {
            _9617 = (_3973.y - _4105) / _3973.x;
            break;
        }
        float _4806 = _4105 + _3973.x;
        _9617 = _3973.y / ((_4806 == 0.0) ? 1.0 : _4806);
        break;
    } while(false);
    float3 _3976 = _2556.depth_wave.xyz;
    float _9618;
    do
    {
        if (_3976.z > 0.5)
        {
            _9618 = (_3976.y - gl_FragCoord.z) / _3976.x;
            break;
        }
        float _4837 = gl_FragCoord.z + _3976.x;
        _9618 = _3976.y / ((_4837 == 0.0) ? 1.0 : _4837);
        break;
    } while(false);
    if ((!_4784) && (_9617 < (_9618 - 9.9999997473787516355514526367188e-05)))
    {
        discard_fragment();
    }
    float3 _4135 = _1186.camera_pos.xyz - in.world_pos;
    float3 _4146 = select(fast::normalize(_4135), -_1198.forward_falloff.xyz, bool3(_2556.depth_wave.z > 0.5));
    float3 _3978 = _4146;
    float _4165 = _4784 ? 1000000.0 : ((fast::max(_9617 - _9618, 0.0) / fast::max(dot(-_4146, _1198.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_3978.y));
    float2 _4194 = in.world_pos.xz * _2556.ripple.x;
    float2 _3984 = _4194;
    float3 _3985 = (ripple_tex.sample(ripple_samp, (_4194 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_2556.ripple.z * _2556.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _3987 = (ripple_tex.sample(ripple_samp, ((float2((_3984.x * 0.800000011920928955078125) - (_3984.y * 0.60000002384185791015625), (_3984.x * 0.60000002384185791015625) + (_3984.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_2556.ripple.z * _2556.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float _9625;
    float3 _9626;
    do
    {
        if (_2556.depth_wave.w <= 9.9999997473787516355514526367188e-06)
        {
            _9626 = float3(0.0, 1.0, 0.0);
            _9625 = 0.0;
            break;
        }
        float3 _9620;
        float3 _9621;
        float _9622;
        float _9623;
        float _9624;
        _9624 = 0.0;
        _9623 = 1.0;
        _9622 = 1.0;
        _9621 = float3(1.0, 0.0, 0.0);
        _9620 = float3(0.0, 0.0, 1.0);
        float3 _4991;
        float3 _5014;
        float _5023;
        float _5032;
        float _5041;
        for (int _9619 = 0; _9619 < 4; _9624 = _5041, _9623 = _5032, _9622 = _5023, _9621 = _4991, _9620 = _5014, _9619++)
        {
            float _4892 = 6.283185482025146484375 / _285[_9619];
            float _4903 = _4892 * (_2556.depth_wave.w * _303[_9619]);
            float2 _4865 = _344[_9619];
            float _4925 = (_4892 * dot(_344[_9619], in.base_xz)) + ((sqrt(1.5613100528717041015625 * _285[_9619]) * _4892) * _2556.ripple.z);
            float _4965 = (fast::min(_318[_9619], 0.85000002384185791015625 / fast::max(_4903 * 4.0, 9.9999997473787516355514526367188e-05)) * _4903) * sin(_4925);
            float _4968 = _4903 * cos(_4925);
            _4991 = _9621 + float3(((-_4865.x) * _4865.x) * _4965, _4865.x * _4968, ((-_4865.x) * _4865.y) * _4965);
            _5014 = _9620 + float3(((-_4865.x) * _4865.y) * _4965, _4865.y * _4968, ((-_4865.y) * _4865.y) * _4965);
            _5023 = _9622 - ((_4865.x * _4865.x) * _4965);
            _5032 = _9623 - ((_4865.y * _4865.y) * _4965);
            _5041 = _9624 - ((_4865.x * _4865.y) * _4965);
        }
        _9626 = fast::normalize(cross(_9620, _9621));
        _9625 = fast::clamp(1.0 - ((_9622 * _9623) - (_9624 * _9624)), 0.0, 1.0);
        break;
    } while(false);
    float3 _9605 = _9626;
    float2 _3994 = (float2(_3985.x, -_3985.y) + float2((_3987.x * 0.800000011920928955078125) - (_3987.y * 0.60000002384185791015625), -((_3987.x * 0.60000002384185791015625) + (_3987.y * 0.800000011920928955078125)))) + (float2(_9605.x, _9605.z) / float2(fast::max(_9605.y, 0.25)));
    float3 _4276 = dfdx(in.world_pos);
    float3 _4278 = dfdy(in.world_pos);
    float _9912;
    if (_2556.pulse_meta.x > 0u)
    {
        uint4 _4001 = _2556.pulse_meta;
        spvUnsafeArray<float4, 8> _4002;
        _4002[0] = _2556.pulse_pos_amp[0u];
        _4002[1] = _2556.pulse_pos_amp[1u];
        _4002[2] = _2556.pulse_pos_amp[2u];
        _4002[3] = _2556.pulse_pos_amp[3u];
        _4002[4] = _2556.pulse_pos_amp[4u];
        _4002[5] = _2556.pulse_pos_amp[5u];
        _4002[6] = _2556.pulse_pos_amp[6u];
        _4002[7] = _2556.pulse_pos_amp[7u];
        spvUnsafeArray<float4, 8> _4003;
        _4003[0] = _2556.pulse_phase_decay[0u];
        _4003[1] = _2556.pulse_phase_decay[1u];
        _4003[2] = _2556.pulse_phase_decay[2u];
        _4003[3] = _2556.pulse_phase_decay[3u];
        _4003[4] = _2556.pulse_phase_decay[4u];
        _4003[5] = _2556.pulse_phase_decay[5u];
        _4003[6] = _2556.pulse_phase_decay[6u];
        _4003[7] = _2556.pulse_phase_decay[7u];
        float _9644;
        float2 _9645;
        do
        {
            if (_4001.x == 0u)
            {
                _9645 = float2(0.0);
                _9644 = 0.0;
                break;
            }
            uint _5117 = min(_4001.x, 8u);
            float _9629;
            float2 _9630;
            _9630 = float2(0.0);
            _9629 = 0.0;
            float _5169;
            float2 _10114;
            for (uint _9628 = 0u; _9628 < _5117; _9630 = _10114, _9629 = _5169, _9628++)
            {
                bool _5129 = ((_4001.y >> _9628) & 1u) != 0u;
                float4 _5073 = _4002[_9628];
                float4 _5074 = _4003[_9628];
                float2 _5139 = in.world_pos.xz - _4002[_9628].xy;
                float _5141 = length(_5139);
                float2 _9632;
                do
                {
                    float _5276 = fast::clamp(_5073.z, 0.0, 0.5);
                    float _5278 = fast::clamp(_5073.w, 0.20000000298023223876953125, 30.0);
                    float _5280 = fast::clamp(_5074.y, 0.100000001490116119384765625, 20.0);
                    float _5282 = fast::clamp(_5074.z, 0.25, 100.0);
                    if ((_5276 <= 9.9999999747524270787835121154785e-07) || (_5141 >= _5282))
                    {
                        _9632 = float2(0.0);
                        break;
                    }
                    float _5293 = fast::clamp(_5276 * 25.0, 0.0, 1.0);
                    if (!_5129)
                    {
                        float _5301 = _5074.x - (_5141 / _5280);
                        if ((_5301 <= 0.0) || (_5301 >= 2.4500000476837158203125))
                        {
                            _9632 = float2(0.0);
                            break;
                        }
                        float _5323 = (smoothstep(0.0, 0.2199999988079071044921875, _5301) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _5301))) * (1.0 - smoothstep(_5282 * 0.699999988079071044921875, _5282, _5141));
                        float _5333 = _5301 * (((6.283185482025146484375 * _5280) / _5278) + (0.64999997615814208984375 * _5301));
                        float _5354 = fast::clamp(sin(_5333 + 0.119999997317790985107421875), 0.0, 1.0);
                        float _5357 = _5354 * _5354;
                        _9632 = float2(((_5276 * _5323) * (sin(_5333) + (0.180000007152557373046875 * sin((2.0 * _5333) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _5141)), (((_5357 * _5357) * _5357) * _5323) * _5293);
                        break;
                    }
                    float _5371 = 6.283185482025146484375 / _5278;
                    float _5384 = (1.0 - smoothstep(_5282 * 0.07999999821186065673828125, _5282, _5141)) / (1.0 + (0.1500000059604644775390625 * _5141));
                    float _5388 = fast::max(_5278 / _5280, 9.9999997473787516355514526367188e-05);
                    float _5390 = 16777216.0 * _5388;
                    float _5403 = ((abs(_2556.ripple.z) < _5390) ? _2556.ripple.z : 0.0) + ((abs(_5074.x) < _5390) ? _5074.x : 0.0);
                    float _5418 = (_5371 * _5141) - ((_5371 * _5280) * (_5403 - (floor(_5403 / _5388) * _5388)));
                    float _5428 = fast::clamp(sin(_5418 + 0.119999997317790985107421875), 0.0, 1.0);
                    float _5431 = _5428 * _5428;
                    _9632 = float2((_5276 * _5384) * sin(_5418), ((_5431 * _5431) * _5384) * _5293);
                    break;
                } while(false);
                float2 _5077 = _9632;
                _5169 = _9629 + (_5077.y * _5074.w);
                if (((_5141 > 9.9999997473787516355514526367188e-05) && (_5073.z > 9.9999999747524270787835121154785e-07)) && (_5141 < fast::clamp(_5074.z, 0.25, 100.0)))
                {
                    float _5186 = fast::max(_5141 - 0.014999999664723873138427734375, 0.0);
                    float _5188 = _5141 + 0.014999999664723873138427734375;
                    float2 _9635;
                    do
                    {
                        float _5471 = fast::clamp(_5073.z, 0.0, 0.5);
                        float _5473 = fast::clamp(_5073.w, 0.20000000298023223876953125, 30.0);
                        float _5475 = fast::clamp(_5074.y, 0.100000001490116119384765625, 20.0);
                        float _5477 = fast::clamp(_5074.z, 0.25, 100.0);
                        if ((_5471 <= 9.9999999747524270787835121154785e-07) || (_5188 >= _5477))
                        {
                            _9635 = float2(0.0);
                            break;
                        }
                        if (!_5129)
                        {
                            float _5496 = _5074.x - (_5188 / _5475);
                            if ((_5496 <= 0.0) || (_5496 >= 2.4500000476837158203125))
                            {
                                _9635 = float2(0.0);
                                break;
                            }
                            float _5528 = _5496 * (((6.283185482025146484375 * _5475) / _5473) + (0.64999997615814208984375 * _5496));
                            _9635 = float2(((_5471 * ((smoothstep(0.0, 0.2199999988079071044921875, _5496) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _5496))) * (1.0 - smoothstep(_5477 * 0.699999988079071044921875, _5477, _5188)))) * (sin(_5528) + (0.180000007152557373046875 * sin((2.0 * _5528) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _5188)), _10248);
                            break;
                        }
                        float _5566 = 6.283185482025146484375 / _5473;
                        float _5583 = fast::max(_5473 / _5475, 9.9999997473787516355514526367188e-05);
                        float _5585 = 16777216.0 * _5583;
                        float _5598 = ((abs(_2556.ripple.z) < _5585) ? _2556.ripple.z : 0.0) + ((abs(_5074.x) < _5585) ? _5074.x : 0.0);
                        _9635 = float2((_5471 * ((1.0 - smoothstep(_5477 * 0.07999999821186065673828125, _5477, _5188)) / (1.0 + (0.1500000059604644775390625 * _5188)))) * sin((_5566 * _5188) - ((_5566 * _5475) * (_5598 - (floor(_5598 / _5583) * _5583)))), _10248);
                        break;
                    } while(false);
                    float2 _9636;
                    do
                    {
                        float _5666 = fast::clamp(_5073.z, 0.0, 0.5);
                        float _5668 = fast::clamp(_5073.w, 0.20000000298023223876953125, 30.0);
                        float _5670 = fast::clamp(_5074.y, 0.100000001490116119384765625, 20.0);
                        float _5672 = fast::clamp(_5074.z, 0.25, 100.0);
                        if ((_5666 <= 9.9999999747524270787835121154785e-07) || (_5186 >= _5672))
                        {
                            _9636 = float2(0.0);
                            break;
                        }
                        if (!_5129)
                        {
                            float _5691 = _5074.x - (_5186 / _5670);
                            if ((_5691 <= 0.0) || (_5691 >= 2.4500000476837158203125))
                            {
                                _9636 = float2(0.0);
                                break;
                            }
                            float _5723 = _5691 * (((6.283185482025146484375 * _5670) / _5668) + (0.64999997615814208984375 * _5691));
                            _9636 = float2(((_5666 * ((smoothstep(0.0, 0.2199999988079071044921875, _5691) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _5691))) * (1.0 - smoothstep(_5672 * 0.699999988079071044921875, _5672, _5186)))) * (sin(_5723) + (0.180000007152557373046875 * sin((2.0 * _5723) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _5186)), _10248);
                            break;
                        }
                        float _5761 = 6.283185482025146484375 / _5668;
                        float _5778 = fast::max(_5668 / _5670, 9.9999997473787516355514526367188e-05);
                        float _5780 = 16777216.0 * _5778;
                        float _5793 = ((abs(_2556.ripple.z) < _5780) ? _2556.ripple.z : 0.0) + ((abs(_5074.x) < _5780) ? _5074.x : 0.0);
                        _9636 = float2((_5666 * ((1.0 - smoothstep(_5672 * 0.07999999821186065673828125, _5672, _5186)) / (1.0 + (0.1500000059604644775390625 * _5186)))) * sin((_5761 * _5186) - ((_5761 * _5670) * (_5793 - (floor(_5793 / _5778) * _5778)))), _10248);
                        break;
                    } while(false);
                    _10114 = _9630 + ((_5139 / float2(_5141)) * ((_9635.x - _9636.x) / ((_5141 + 0.014999999664723873138427734375) - _5186)));
                }
                else
                {
                    _10114 = _9630;
                }
            }
            _9645 = _9630;
            _9644 = fast::clamp(_9629, 0.0, 1.0);
            break;
        } while(false);
        _3994 -= _9645;
        _9912 = _9644;
    }
    else
    {
        _9912 = 0.0;
    }
    float _4339 = fast::max(length(_4276.xz), length(_4278.xz));
    float4 _4007 = _2556.wavelet_params;
    float2 _9649;
    do
    {
        if (_4007.x <= 9.9999997473787516355514526367188e-06)
        {
            _9649 = float2(0.0);
            break;
        }
        float2 _9648;
        _9648 = float2(0.0);
        float2 _5895;
        for (int _9647 = 0; _9647 < 4; _9648 = _5895, _9647++)
        {
            float2 _5863 = _925[_9647] * fast::max(_4007.y, 0.100000001490116119384765625);
            _5895 = _9648 - ((_5863 * cos(dot(_5863, in.world_pos.xz) + ((_954[_9647] * _4007.z) * _2556.ripple.z))) * (_973[_9647] * (1.0 - smoothstep(0.180000007152557373046875, 0.62000000476837158203125, (length(_5863) * _4339) * 0.15915493667125701904296875))));
        }
        _9649 = _9648 * _4007.x;
        break;
    } while(false);
    _3994 += _9649;
    if (_1186.weather.y > 0.0)
    {
        float2 _9653;
        do
        {
            float _5933 = _1186.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_4276), length(_4278))));
            if (_5933 <= 0.0)
            {
                _9653 = float2(0.0);
                break;
            }
            float2 _5942 = in.world_pos.xz * 1.35000002384185791015625;
            float4 _5911 = fast::clamp(float4(_1186.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
            float3 _6080 = fract(floor(_5942).xyx * 0.103100001811981201171875);
            float3 _6074 = _6080 + float3(dot(_6080, _6080.yzx + float3(33.3300018310546875)));
            float _6098 = fract((_6074.x + _6074.y) * _6074.z);
            float2 _6037 = (fract(_5942) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6098) - float2(0.5)) * 0.180000007152557373046875);
            float _6039 = length(_6037);
            float _6043 = fract((_1186.sun_color.w * 1.5499999523162841796875) + _6098);
            float _6047 = _6039 - (0.310000002384185791015625 * _6043);
            float _6052 = fast::clamp(1.0 - (abs(_6047) * 10.5263156890869140625), 0.0, 1.0);
            float2 _6073 = _6037 * (((_5911.x * (((smoothstep(0.0, 0.07999999821186065673828125, _6043) * (1.0 - _6043)) * _6052) * _6052)) * sin(_6047 * 84.0)) / fast::max(_6039, 0.001000000047497451305389404296875));
            float2 _9650;
            if (_5911.y > 0.0)
            {
                float2 _5962 = (_5942 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                float3 _6169 = fract(floor(_5962).xyx * 0.103100001811981201171875);
                float3 _6163 = _6169 + float3(dot(_6169, _6169.yzx + float3(33.3300018310546875)));
                float _6187 = fract((_6163.x + _6163.y) * _6163.z);
                float2 _6126 = (fract(_5962) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6187) - float2(0.5)) * 0.180000007152557373046875);
                float _6128 = length(_6126);
                float _6132 = fract(((_1186.sun_color.w * 1.4414999485015869140625) + 0.25) + _6187);
                float _6136 = _6128 - (0.310000002384185791015625 * _6132);
                float _6141 = fast::clamp(1.0 - (abs(_6136) * 10.5263156890869140625), 0.0, 1.0);
                _9650 = _6073 + (_6126 * (((_5911.y * (((smoothstep(0.0, 0.07999999821186065673828125, _6132) * (1.0 - _6132)) * _6141) * _6141)) * sin(_6136 * 84.0)) / fast::max(_6128, 0.001000000047497451305389404296875)));
            }
            else
            {
                _9650 = _6073;
            }
            float2 _9651;
            if (_5911.z > 0.0)
            {
                float2 _5978 = (_5942 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                float3 _6258 = fract(floor(_5978).xyx * 0.103100001811981201171875);
                float3 _6252 = _6258 + float3(dot(_6258, _6258.yzx + float3(33.3300018310546875)));
                float _6276 = fract((_6252.x + _6252.y) * _6252.z);
                float2 _6215 = (fract(_5978) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6276) - float2(0.5)) * 0.180000007152557373046875);
                float _6217 = length(_6215);
                float _6221 = fract(((_1186.sun_color.w * 1.65850007534027099609375) + 0.5) + _6276);
                float _6225 = _6217 - (0.310000002384185791015625 * _6221);
                float _6230 = fast::clamp(1.0 - (abs(_6225) * 10.5263156890869140625), 0.0, 1.0);
                _9651 = _9650 + (_6215 * (((_5911.z * (((smoothstep(0.0, 0.07999999821186065673828125, _6221) * (1.0 - _6221)) * _6230) * _6230)) * sin(_6225 * 84.0)) / fast::max(_6217, 0.001000000047497451305389404296875)));
            }
            else
            {
                _9651 = _9650;
            }
            float2 _9652;
            if (_5911.w > 0.0)
            {
                float2 _5994 = (_5942 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                float3 _6347 = fract(floor(_5994).xyx * 0.103100001811981201171875);
                float3 _6341 = _6347 + float3(dot(_6347, _6347.yzx + float3(33.3300018310546875)));
                float _6365 = fract((_6341.x + _6341.y) * _6341.z);
                float2 _6304 = (fract(_5994) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6365) - float2(0.5)) * 0.180000007152557373046875);
                float _6306 = length(_6304);
                float _6310 = fract(((_1186.sun_color.w * 1.3329999446868896484375) + 0.75) + _6365);
                float _6314 = _6306 - (0.310000002384185791015625 * _6310);
                float _6319 = fast::clamp(1.0 - (abs(_6314) * 10.5263156890869140625), 0.0, 1.0);
                _9652 = _9651 + (_6304 * (((_5911.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6310) * (1.0 - _6310)) * _6319) * _6319)) * sin(_6314 * 84.0)) / fast::max(_6306, 0.001000000047497451305389404296875)));
            }
            else
            {
                _9652 = _9651;
            }
            _9653 = _9652 * (0.3400000035762786865234375 * _5933);
            break;
        } while(false);
        _3994 += _9653;
    }
    float3 _4375 = fast::normalize(float3(_3994.x, fast::max(_3985.z * _3987.z, 0.20000000298023223876953125), _3994.y));
    float3 _9654;
    float3 _9655;
    if (_3978.y < 0.0)
    {
        _9655 = float3(-0.0, -1.0, -0.0);
        _9654 = -_4375;
    }
    else
    {
        _9655 = float3(0.0, 1.0, 0.0);
        _9654 = _4375;
    }
    float3 _4386 = dfdx(_9654);
    float3 _4388 = dfdy(_9654);
    float _4401 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_4386, _4386) + dot(_4388, _4388)), 0.180000007152557373046875), 0.0, 1.0)));
    float _6371 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _4413 = _1186.sun_color.xyz * _1186.sun_dir_and_intensity.w;
    float3 _9752;
    if ((_1186.flags & 2u) != 0u)
    {
        float _9706;
        do
        {
            float _6415 = dot(in.world_pos - _1186.camera_pos.xyz, _1198.forward_falloff.xyz);
            if (_6415 >= _1198.splits.w)
            {
                _9706 = 1.0;
                break;
            }
            int _6436 = (_6415 > _1198.splits.z) ? 3 : ((_6415 > _1198.splits.y) ? 2 : int(_6415 > _1198.splits.x));
            float4x4 _6387 = transpose(_1198.cascade_vp[_6436]);
            float _9674;
            do
            {
                float _6533 = (_6436 < 0) ? _1186.shadow_texel_bias.z : _1186.shadow_texel_bias.x;
                float _9656;
                if (_6436 < 0)
                {
                    float _6545 = fast::max(_1186.lamp_dir_outer[_1186.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _9656 = (((fast::max(0.0, (_1198.cascade_vp[_6436] * float4(in.world_pos, 1.0)).w) * _6533) * 2.0) * sqrt(fast::clamp(1.0 - (_6545 * _6545), 0.0, 1.0))) / _6545;
                }
                else
                {
                    _9656 = _1198.world_texel[max(0, _6436)];
                }
                float4 _6592 = _1198.cascade_vp[_6436] * float4(in.world_pos + (_9655 * ((_9656 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9655, _1186.sun_dir_and_intensity.xyz) * dot(_9655, _1186.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _6495 = _6592;
                if (_6495.w <= 0.0)
                {
                    _9674 = 1.0;
                    break;
                }
                float3 _6603 = _6592.xyz / float3(_6495.w);
                float3 _6496 = _6603;
                float2 _6608 = (_6603.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_6608 < float2(0.0)) || any(_6608 > float2(1.0))) || (_6496.z < 0.0)) || (_6496.z > 1.0))
                {
                    _9674 = 1.0;
                    break;
                }
                float4 _6632 = _1198.cascade_vp[_6436] * float4(_4276, 0.0);
                float4 _6498 = _6632;
                float4 _6639 = _1198.cascade_vp[_6436] * float4(_4278, 0.0);
                float4 _6499 = _6639;
                float3 _6500 = (_6632.xyz - (_6603 * _6498.w)) * float3(0.5, -0.5, 1.0);
                float3 _6501 = (_6639.xyz - (_6603 * _6499.w)) * float3(0.5, -0.5, 1.0);
                float _6666 = (_6500.x * _6501.y) - (_6500.y * _6501.x);
                float2 _6698 = select(fast::clamp(float2((_6500.z * _6501.y) - (_6500.y * _6501.z), (_6500.x * _6501.z) - (_6500.z * _6501.x)) / float2(_6666), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6666) < 9.9999999600419720025001879548654e-13));
                float _6715 = (_6496.z - ((_6436 < 0) ? _1186.shadow_texel_bias.w : _1186.shadow_texel_bias.y)) - dot(abs(_6698), float2(_6533) * 0.550000011920928955078125);
                float _9663;
                if ((_1198.up_pcss.w > 0.0) && (_6436 <= 0))
                {
                    float _9658;
                    float _9659;
                    _9659 = 0.0;
                    _9658 = 0.0;
                    float _10118;
                    float _10119;
                    for (int _9657 = 0; _9657 < 16; _9659 = _10119, _9658 = _10118, _9657++)
                    {
                        float _6844 = (float(_9657) * 2.3999631404876708984375) + _6371;
                        float2 _6733 = (float2(cos(_6844), sin(_6844)) * sqrt((float(_9657) + 0.5) * 0.0625)) * (6.0 * _6533);
                        float2 _6736 = _6608 + _6733;
                        float _9669;
                        do
                        {
                            if (_6436 < 0)
                            {
                                _9669 = spot_depth.sample(spot_samp, _6736, level(0.0)).x;
                                break;
                            }
                            float3 _6879 = float3(_6736, float(_6436));
                            _9669 = sun_depth.sample(sun_samp, _6879.xy, uint(rint(_6879.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_9669 < (_6715 + dot(_6698, _6733)))
                        {
                            _10119 = _9659 + ((_6436 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9669 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _1186.lamp_pos_radius[min(5u, _1186.shadow_lamp)].w)))))) : _9669);
                            _10118 = _9658 + 1.0;
                        }
                        else
                        {
                            _10119 = _9659;
                            _10118 = _9658;
                        }
                    }
                    float _9664;
                    if (_9658 > 0.0)
                    {
                        float _6778 = _9659 / _9658;
                        _9664 = fast::clamp(0.800000011920928955078125 + (((_6436 < 0) ? ((_6495.w - _6778) / fast::max(_6778, 0.1500000059604644775390625)) : ((_6496.z - _6778) / length(_6387[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _9664 = 1.7000000476837158203125;
                    }
                    _9663 = _9664;
                }
                else
                {
                    _9663 = 1.7000000476837158203125;
                }
                float _9661;
                _9661 = 0.0;
                float _6828;
                for (int _9660 = 0; _9660 < 16; _9661 = _6828, _9660++)
                {
                    float _6891 = (float(_9660) * 2.3999631404876708984375) + _6371;
                    float2 _6815 = (float2(cos(_6891), sin(_6891)) * sqrt((float(_9660) + 0.5) * 0.0625)) * (_6533 * _9663);
                    float2 _6823 = _6608 + _6815;
                    float _9666;
                    do
                    {
                        if (_6436 < 0)
                        {
                            _9666 = spot_depth.sample(spot_samp, _6823, level(0.0)).x;
                            break;
                        }
                        float3 _6926 = float3(_6823, float(_6436));
                        _9666 = sun_depth.sample(sun_samp, _6926.xy, uint(rint(_6926.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _6828 = _9661 + step(_6715 + dot(_6698, _6815), _9666);
                }
                _9674 = _9661 * 0.0625;
                break;
            } while(false);
            float _6459 = smoothstep(_1198.splits[_6436] * 0.89999997615814208984375, _1198.splits[_6436], _6415);
            float _9705;
            if (_6459 > 0.0)
            {
                float _9704;
                if (_6436 < 3)
                {
                    int _6467 = _6436 + 1;
                    int _6469 = _6436 + 1;
                    float4x4 _6397 = transpose(_1198.cascade_vp[_6469]);
                    float _9693;
                    do
                    {
                        float _6976 = (_6467 < 0) ? _1186.shadow_texel_bias.z : _1186.shadow_texel_bias.x;
                        float _9675;
                        if (_6467 < 0)
                        {
                            float _6988 = fast::max(_1186.lamp_dir_outer[_1186.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _9675 = (((fast::max(0.0, (_1198.cascade_vp[_6469] * float4(in.world_pos, 1.0)).w) * _6976) * 2.0) * sqrt(fast::clamp(1.0 - (_6988 * _6988), 0.0, 1.0))) / _6988;
                        }
                        else
                        {
                            _9675 = _1198.world_texel[max(0, _6467)];
                        }
                        float4 _7035 = _1198.cascade_vp[_6469] * float4(in.world_pos + (_9655 * ((_9675 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9655, _1186.sun_dir_and_intensity.xyz) * dot(_9655, _1186.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _6938 = _7035;
                        if (_6938.w <= 0.0)
                        {
                            _9693 = 1.0;
                            break;
                        }
                        float3 _7046 = _7035.xyz / float3(_6938.w);
                        float3 _6939 = _7046;
                        float2 _7051 = (_7046.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7051 < float2(0.0)) || any(_7051 > float2(1.0))) || (_6939.z < 0.0)) || (_6939.z > 1.0))
                        {
                            _9693 = 1.0;
                            break;
                        }
                        float4 _7075 = _1198.cascade_vp[_6469] * float4(_4276, 0.0);
                        float4 _6941 = _7075;
                        float4 _7082 = _1198.cascade_vp[_6469] * float4(_4278, 0.0);
                        float4 _6942 = _7082;
                        float3 _6943 = (_7075.xyz - (_7046 * _6941.w)) * float3(0.5, -0.5, 1.0);
                        float3 _6944 = (_7082.xyz - (_7046 * _6942.w)) * float3(0.5, -0.5, 1.0);
                        float _7109 = (_6943.x * _6944.y) - (_6943.y * _6944.x);
                        float2 _7141 = select(fast::clamp(float2((_6943.z * _6944.y) - (_6943.y * _6944.z), (_6943.x * _6944.z) - (_6943.z * _6944.x)) / float2(_7109), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7109) < 9.9999999600419720025001879548654e-13));
                        float _7158 = (_6939.z - ((_6467 < 0) ? _1186.shadow_texel_bias.w : _1186.shadow_texel_bias.y)) - dot(abs(_7141), float2(_6976) * 0.550000011920928955078125);
                        float _9682;
                        if ((_1198.up_pcss.w > 0.0) && (_6467 <= 0))
                        {
                            float _9677;
                            float _9678;
                            _9678 = 0.0;
                            _9677 = 0.0;
                            float _10123;
                            float _10124;
                            for (int _9676 = 0; _9676 < 16; _9678 = _10124, _9677 = _10123, _9676++)
                            {
                                float _7287 = (float(_9676) * 2.3999631404876708984375) + _6371;
                                float2 _7176 = (float2(cos(_7287), sin(_7287)) * sqrt((float(_9676) + 0.5) * 0.0625)) * (6.0 * _6976);
                                float2 _7179 = _7051 + _7176;
                                float _9688;
                                do
                                {
                                    if (_6467 < 0)
                                    {
                                        _9688 = spot_depth.sample(spot_samp, _7179, level(0.0)).x;
                                        break;
                                    }
                                    float3 _7322 = float3(_7179, float(_6467));
                                    _9688 = sun_depth.sample(sun_samp, _7322.xy, uint(rint(_7322.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_9688 < (_7158 + dot(_7141, _7176)))
                                {
                                    _10124 = _9678 + ((_6467 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9688 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _1186.lamp_pos_radius[min(5u, _1186.shadow_lamp)].w)))))) : _9688);
                                    _10123 = _9677 + 1.0;
                                }
                                else
                                {
                                    _10124 = _9678;
                                    _10123 = _9677;
                                }
                            }
                            float _9683;
                            if (_9677 > 0.0)
                            {
                                float _7221 = _9678 / _9677;
                                _9683 = fast::clamp(0.800000011920928955078125 + (((_6467 < 0) ? ((_6938.w - _7221) / fast::max(_7221, 0.1500000059604644775390625)) : ((_6939.z - _7221) / length(_6397[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _9683 = 1.7000000476837158203125;
                            }
                            _9682 = _9683;
                        }
                        else
                        {
                            _9682 = 1.7000000476837158203125;
                        }
                        float _9680;
                        _9680 = 0.0;
                        float _7271;
                        for (int _9679 = 0; _9679 < 16; _9680 = _7271, _9679++)
                        {
                            float _7334 = (float(_9679) * 2.3999631404876708984375) + _6371;
                            float2 _7258 = (float2(cos(_7334), sin(_7334)) * sqrt((float(_9679) + 0.5) * 0.0625)) * (_6976 * _9682);
                            float2 _7266 = _7051 + _7258;
                            float _9685;
                            do
                            {
                                if (_6467 < 0)
                                {
                                    _9685 = spot_depth.sample(spot_samp, _7266, level(0.0)).x;
                                    break;
                                }
                                float3 _7369 = float3(_7266, float(_6467));
                                _9685 = sun_depth.sample(sun_samp, _7369.xy, uint(rint(_7369.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _7271 = _9680 + step(_7158 + dot(_7141, _7258), _9685);
                        }
                        _9693 = _9680 * 0.0625;
                        break;
                    } while(false);
                    _9704 = _9693;
                }
                else
                {
                    _9704 = 1.0;
                }
                _9705 = mix(_9674, _9704, _6459);
            }
            else
            {
                _9705 = _9674;
            }
            _9706 = _9705;
            break;
        } while(false);
        _9752 = _4413 * _9706;
    }
    else
    {
        _9752 = _4413;
    }
    float _7399 = fast::clamp(dot(_9654, _1186.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _7403 = fast::max(dot(_9654, _4146), 9.9999997473787516355514526367188e-05);
    float3 _7416 = (_4146 + _1186.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4146 + _1186.sun_dir_and_intensity.xyz, _4146 + _1186.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _7420 = fast::clamp(dot(_9654, _7416), 0.0, 1.0);
    float _7423 = _4401 * _4401;
    float _7426 = _7423 * _7423;
    float _7436 = (1.0 - (_7420 * _7420)) + ((_7420 * _7420) * _7426);
    float3 _4434 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_4146, _7416), 0.0, 1.0), 5.0))) * ((_7426 / ((3.1415927410125732421875 * _7436) * _7436)) * (0.5 / fast::max((_7399 * sqrt(((_7403 * _7403) * (1.0 - _7426)) + _7426)) + (_7403 * sqrt(((_7399 * _7399) * (1.0 - _7426)) + _7426)), 9.9999999747524270787835121154785e-07)))) * _7399) * _9752;
    float3 _4442 = (_9752 * fast::clamp(dot(_9655, _1186.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _9787;
    float3 _9989;
    if ((_1186.flags & 8u) != 0u)
    {
        float3 _9788;
        float3 _9990;
        _9990 = _4434;
        _9788 = _4442;
        float3 _4500;
        float3 _4505;
        for (uint _9776 = 0u; _9776 < min(6u, _1186.lamp_count); _9990 = _4500, _9788 = _4505, _9776++)
        {
            float3 _7678 = _1186.lamp_pos_radius[_9776].xyz - in.world_pos;
            float _7682 = fast::max(dot(_7678, _7678), 9.9999999747524270787835121154785e-07);
            float3 _7686 = _7678 * rsqrt(_7682);
            float _7695 = _7682 / fast::max(_1186.lamp_pos_radius[_9776].w * _1186.lamp_pos_radius[_9776].w, 9.9999999747524270787835121154785e-07);
            float _7700 = fast::clamp(1.0 - (_7695 * _7695), 0.0, 1.0);
            float _7706 = (_7700 * _7700) / fast::max(_7682, 0.00999999977648258209228515625);
            float _10039;
            if (_1186.lamp_inner_spot[_9776].y > 0.5)
            {
                float _7732 = _7706 * smoothstep(_1186.lamp_dir_outer[_9776].w, fast::max(_1186.lamp_dir_outer[_9776].w + 9.9999997473787516355514526367188e-06, _1186.lamp_inner_spot[_9776].x), dot(-_7686, _1186.lamp_dir_outer[_9776].xyz));
                float _10040;
                if (_9776 == _1186.shadow_lamp)
                {
                    float _10029;
                    do
                    {
                        float _7822 = fast::max(_1186.lamp_dir_outer[_1186.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _7869 = _1186.spot_light_vp * float4(in.world_pos + (_9655 * ((((((fast::max(0.0, (_1186.spot_light_vp * float4(in.world_pos, 1.0)).w) * _1186.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_7822 * _7822), 0.0, 1.0))) / _7822) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9655, _7686) * dot(_9655, _7686)), 0.0, 1.0)))), 1.0);
                        float4 _7772 = _7869;
                        if (_7772.w <= 0.0)
                        {
                            _10029 = 1.0;
                            break;
                        }
                        float3 _7880 = _7869.xyz / float3(_7772.w);
                        float3 _7773 = _7880;
                        float2 _7885 = (_7880.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7885 < float2(0.0)) || any(_7885 > float2(1.0))) || (_7773.z < 0.0)) || (_7773.z > 1.0))
                        {
                            _10029 = 1.0;
                            break;
                        }
                        float4 _7909 = _1186.spot_light_vp * float4(_4276, 0.0);
                        float4 _7775 = _7909;
                        float4 _7916 = _1186.spot_light_vp * float4(_4278, 0.0);
                        float4 _7776 = _7916;
                        float3 _7777 = (_7909.xyz - (_7880 * _7775.w)) * float3(0.5, -0.5, 1.0);
                        float3 _7778 = (_7916.xyz - (_7880 * _7776.w)) * float3(0.5, -0.5, 1.0);
                        float _7943 = (_7777.x * _7778.y) - (_7777.y * _7778.x);
                        float2 _7975 = select(fast::clamp(float2((_7777.z * _7778.y) - (_7777.y * _7778.z), (_7777.x * _7778.z) - (_7777.z * _7778.x)) / float2(_7943), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7943) < 9.9999999600419720025001879548654e-13));
                        float _7992 = (_7773.z - _1186.shadow_texel_bias.w) - dot(abs(_7975), float2(_1186.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _10018;
                        if (_1198.up_pcss.w > 0.0)
                        {
                            float _10013;
                            float _10014;
                            _10014 = 0.0;
                            _10013 = 0.0;
                            float _10187;
                            float _10188;
                            for (int _10012 = 0; _10012 < 16; _10014 = _10188, _10013 = _10187, _10012++)
                            {
                                float _8146;
                                float _8121 = (float(_10012) * 2.3999631404876708984375) + _6371;
                                float2 _8010 = (float2(cos(_8121), sin(_8121)) * sqrt((float(_10012) + 0.5) * 0.0625)) * (6.0 * _1186.shadow_texel_bias.z);
                                do
                                {
                                    _8146 = spot_depth.sample(spot_samp, (_7885 + _8010), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_8146 < (_7992 + dot(_7975, _8010)))
                                {
                                    _10188 = _10014 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_8146 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _1186.lamp_pos_radius[min(5u, _1186.shadow_lamp)].w))))));
                                    _10187 = _10013 + 1.0;
                                }
                                else
                                {
                                    _10188 = _10014;
                                    _10187 = _10013;
                                }
                            }
                            float _10019;
                            if (_10013 > 0.0)
                            {
                                float _8055 = _10014 / _10013;
                                _10019 = fast::clamp(0.800000011920928955078125 + (((_7772.w - _8055) / fast::max(_8055, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _10019 = 1.7000000476837158203125;
                            }
                            _10018 = _10019;
                        }
                        else
                        {
                            _10018 = 1.7000000476837158203125;
                        }
                        float _10016;
                        _10016 = 0.0;
                        float _8105;
                        for (int _10015 = 0; _10015 < 16; _10016 = _8105, _10015++)
                        {
                            float _8193;
                            float _8168 = (float(_10015) * 2.3999631404876708984375) + _6371;
                            float2 _8092 = (float2(cos(_8168), sin(_8168)) * sqrt((float(_10015) + 0.5) * 0.0625)) * (_1186.shadow_texel_bias.z * _10018);
                            do
                            {
                                _8193 = spot_depth.sample(spot_samp, (_7885 + _8092), level(0.0)).x;
                                break;
                            } while(false);
                            _8105 = _10016 + step(_7992 + dot(_7975, _8092), _8193);
                        }
                        _10029 = _10016 * 0.0625;
                        break;
                    } while(false);
                    _10040 = _7732 * _10029;
                }
                else
                {
                    _10040 = _7732;
                }
                _10039 = _10040;
            }
            else
            {
                _10039 = _7706;
            }
            float4 _7668 = _1186.lamp_color_intensity[_9776];
            float3 _7670 = (_1186.lamp_color_intensity[_9776].xyz * _7668.w) * _10039;
            float _10041;
            do
            {
                if (_1186.lamp_inner_spot[_9776].z <= 0.0)
                {
                    _10041 = 1.0;
                    break;
                }
                _10041 = _1186.lamp_inner_spot[_9776].z / fast::max(_1186.lamp_inner_spot[_9776].z, fast::max(_7670.x, fast::max(_7670.y, _7670.z)));
                break;
            } while(false);
            float3 _4472 = (_1186.lamp_color_intensity[_9776].xyz * _1186.lamp_color_intensity[_9776].w) * (_10039 * _10041);
            float _8260 = fast::clamp(dot(_9654, _7686), 0.0, 1.0);
            float _8264 = fast::max(dot(_9654, _4146), 9.9999997473787516355514526367188e-05);
            float3 _8277 = (_4146 + _7686) * rsqrt(fast::max(dot(_4146 + _7686, _4146 + _7686), 9.9999999392252902907785028219223e-09));
            float _8281 = fast::clamp(dot(_9654, _8277), 0.0, 1.0);
            float _8284 = _4401 * _4401;
            float _8287 = _8284 * _8284;
            float _8297 = (1.0 - (_8281 * _8281)) + ((_8281 * _8281) * _8287);
            float3 _4479 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_4146, _8277), 0.0, 1.0), 5.0))) * ((_8287 / ((3.1415927410125732421875 * _8297) * _8297)) * (0.5 / fast::max((_8260 * sqrt(((_8264 * _8264) * (1.0 - _8287)) + _8287)) + (_8264 * sqrt(((_8260 * _8260) * (1.0 - _8287)) + _8287)), 9.9999999747524270787835121154785e-07)))) * _8260) * _4472;
            float3 _4487 = (_4472 * fast::clamp(dot(_9655, _7686), 0.0, 1.0)) * float3(0.3183098733425140380859375);
            float3 _4056 = (_4479 * _2556.ripple.w) + _4487;
            float _10081;
            do
            {
                if (_1186.lamp_inner_spot[_9776].z <= 0.0)
                {
                    _10081 = 1.0;
                    break;
                }
                _10081 = _1186.lamp_inner_spot[_9776].z / fast::max(_1186.lamp_inner_spot[_9776].z, fast::max(_4056.x, fast::max(_4056.y, _4056.z)));
                break;
            } while(false);
            _4500 = _9990 + (_4479 * _10081);
            _4505 = _9788 + (_4487 * _10081);
        }
        _9989 = _9990;
        _9787 = _9788;
    }
    else
    {
        _9989 = _4434;
        _9787 = _4442;
    }
    float3 _4057 = reflect(-_4146, _9654);
    _4057.y = abs(_4057.y);
    float3 _9799;
    float3 _9973;
    if ((_1186.flags & 16u) != 0u)
    {
        float3 _4533 = env_tex.sample(env_samp, _4057, level(_4401 * _1186.max_lod)).xyz;
        float3 _9789;
        do
        {
            if (_1186.weather.w <= 0.0)
            {
                _9789 = _4533;
                break;
            }
            _9789 = mix(_4533, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4533, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1186.weather.w));
            break;
        } while(false);
        float3 _4061 = _9655;
        float3 _8652 = ((((_1186.sh[0].xyz * 0.2820949852466583251953125) + ((((_1186.sh[1].xyz * _4061.y) + (_1186.sh[2].xyz * _4061.z)) + (_1186.sh[3].xyz * _4061.x)) * 0.48860299587249755859375)) + (((((_1186.sh[4].xyz * _4061.x) * _4061.y) + ((_1186.sh[5].xyz * _4061.y) * _4061.z)) + ((_1186.sh[7].xyz * _4061.x) * _4061.z)) * 1.09254801273345947265625)) + ((_1186.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _4061.z) * _4061.z) - 1.0))) + ((_1186.sh[8].xyz * 0.546274006366729736328125) * ((_4061.x * _4061.x) - (_4061.y * _4061.y)));
        float3 _8653 = fast::max(float3(0.0), _8652);
        float3 _9791;
        do
        {
            if (_1186.weather.w <= 0.0)
            {
                _9791 = _8653;
                break;
            }
            _9791 = mix(_8653, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8653, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1186.weather.w));
            break;
        } while(false);
        _9973 = _9787 + ((_9791 * _1186.ibl_strength) * float3(0.3183098733425140380859375));
        _9799 = _9789 * _1186.ibl_strength;
    }
    else
    {
        float3 _4062 = _4057;
        float3 _8694 = mix(_1186.hemi_ground.xyz, _1186.hemi_sky.xyz, float3((_4062.y * 0.5) + 0.5));
        float3 _9780;
        do
        {
            if (_1186.weather.w <= 0.0)
            {
                _9780 = _8694;
                break;
            }
            _9780 = mix(_8694, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8694, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1186.weather.w));
            break;
        } while(false);
        float3 _4063 = _9655;
        float3 _8734 = mix(_1186.hemi_ground.xyz, _1186.hemi_sky.xyz, float3((_4063.y * 0.5) + 0.5));
        float3 _9784;
        do
        {
            if (_1186.weather.w <= 0.0)
            {
                _9784 = _8734;
                break;
            }
            _9784 = mix(_8734, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8734, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1186.weather.w));
            break;
        } while(false);
        _9973 = _9787 + _9784;
        _9799 = _9780;
    }
    float3 _4066 = _4146;
    float3 _9832;
    do
    {
        if (((_2556.ssr_params.x <= 0.0) || (_2556.depth_wave.z > 0.5)) || (_4066.y <= 0.0))
        {
            _9832 = _9799;
            break;
        }
        float3 _8761 = reflect(-_4146, _9654);
        _8761.y = fast::max(_8761.y, 0.004999999888241291046142578125);
        float3 _8842 = _8761;
        float3 _8843 = fast::normalize(_8842);
        _8761 = _8843;
        float4 _8851 = _2556.ssr_view_proj * float4(in.world_pos, 1.0);
        float4 _8762 = _8851;
        float4 _8859 = _2556.ssr_view_proj * float4(_8843, 0.0);
        float4 _8763 = _8859;
        if (_8762.w <= 0.1500000059604644775390625)
        {
            _9832 = _9799;
            break;
        }
        float _8868 = fast::max(_2556.ssr_params.y, 1.0);
        float _9802;
        if (_8763.w < 0.0)
        {
            _9802 = fast::min(_8868, (0.1500000059604644775390625 - _8762.w) / _8763.w);
        }
        else
        {
            _9802 = _8868;
        }
        float4 _8886 = _8851 + (_8859 * _9802);
        float4 _8765 = _8886;
        float _8889 = 1.0 / _8762.w;
        float _8892 = 1.0 / _8765.w;
        float2 _8899 = ((_8851.xy * _8889) * float2(0.5, -0.5)) + float2(0.5);
        float2 _8906 = ((_8886.xy * _8892) * float2(0.5, -0.5)) + float2(0.5);
        uint _8910 = clamp(uint(_2556.ssr_params.w), 4u, 32u);
        float _9214 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        uint _9803;
        bool _9806;
        float _9808;
        _9808 = 0.0;
        _9806 = true;
        _9803 = 1u;
        float _8933;
        bool _9823;
        float3 _9833;
        bool _10131;
        for (;;)
        {
            if (_9803 <= _8910)
            {
                float _8928 = fast::clamp(((float(_9803) - 0.5) + (0.5 * _9214)) / float(_8910), 0.0, 1.0);
                _8933 = _8928 * (0.449999988079071044921875 + (0.550000011920928955078125 * _8928));
                float2 _8938 = mix(_8899, _8906, float2(_8933));
                float2 _8778 = _8938;
                if ((((_8778.x < 0.00200000009499490261077880859375) || (_8778.x > 0.99800002574920654296875)) || (_8778.y < 0.00200000009499490261077880859375)) || (_8778.y > 0.99800002574920654296875))
                {
                    _9833 = _9849;
                    _9823 = false;
                    break;
                }
                float4 _8960 = scene_depth.sample(scene_depth_samp, _8938, level(0.0));
                float _8961 = _8960.x;
                if (_8961 == 0.0)
                {
                    _10131 = true;
                    uint _9200 = _9803 + uint(1);
                    _9808 = _8933;
                    _9806 = _10131;
                    _9803 = _9200;
                    continue;
                }
                float3 _8784 = _2556.depth_wave.xyz;
                float _9804;
                do
                {
                    if (_8784.z > 0.5)
                    {
                        _9804 = (_8784.y - _8961) / _8784.x;
                        break;
                    }
                    float _9244 = _8961 + _8784.x;
                    _9804 = _8784.y / ((_9244 == 0.0) ? 1.0 : _9244);
                    break;
                } while(false);
                bool _8985 = ((1.0 / fast::max(mix(_8889, _8892, _8933), 9.9999999747524270787835121154785e-07)) >= _9804) && (_9804 > (_9618 - 0.119999997317790985107421875));
                bool _8992 = !_8985;
                if (!(_8985 && _9806))
                {
                    _10131 = _8992;
                    uint _9200 = _9803 + uint(1);
                    _9808 = _8933;
                    _9806 = _10131;
                    _9803 = _9200;
                    continue;
                }
                float _9810;
                _9810 = _8933;
                float _10141;
                float _10143;
                uint _9809 = 0u;
                float _9813 = _9808;
                for (; _9809 < 6u; _9813 = _10143, _9810 = _10141, _9809++)
                {
                    float _9006 = (_9813 + _9810) * 0.5;
                    float4 _9015 = scene_depth.sample(scene_depth_samp, mix(_8899, _8906, float2(_9006)), level(0.0));
                    float _9016 = _9015.x;
                    float3 _8795 = _2556.depth_wave.xyz;
                    float _9814;
                    do
                    {
                        if (_8795.z > 0.5)
                        {
                            _9814 = (_8795.y - _9016) / _8795.x;
                            break;
                        }
                        float _9275 = _9016 + _8795.x;
                        _9814 = _8795.y / ((_9275 == 0.0) ? 1.0 : _9275);
                        break;
                    } while(false);
                    if (((!(_9016 == 0.0)) && (_9814 > (_9618 - 0.119999997317790985107421875))) && ((1.0 / fast::max(mix(_8889, _8892, _9006), 9.9999999747524270787835121154785e-07)) >= _9814))
                    {
                        _10143 = _9813;
                        _10141 = _9006;
                    }
                    else
                    {
                        _10143 = _9006;
                        _10141 = _9810;
                    }
                }
                float2 _9053 = mix(_8899, _8906, float2(_9810));
                if (any(_9053 < float2(0.00200000009499490261077880859375)) || any(_9053 > float2(0.99800002574920654296875)))
                {
                    _10131 = _8992;
                    uint _9200 = _9803 + uint(1);
                    _9808 = _8933;
                    _9806 = _10131;
                    _9803 = _9200;
                    continue;
                }
                float4 _9067 = scene_depth.sample(scene_depth_samp, _9053, level(0.0));
                float _9068 = _9067.x;
                if (_9068 == 0.0)
                {
                    _10131 = _8992;
                    uint _9200 = _9803 + uint(1);
                    _9808 = _8933;
                    _9806 = _10131;
                    _9803 = _9200;
                    continue;
                }
                float3 _8805 = _2556.depth_wave.xyz;
                float _9811;
                do
                {
                    if (_8805.z > 0.5)
                    {
                        _9811 = (_8805.y - _9068) / _8805.x;
                        break;
                    }
                    float _9322 = _9068 + _8805.x;
                    _9811 = _8805.y / ((_9322 == 0.0) ? 1.0 : _9322);
                    break;
                } while(false);
                float _9082 = fast::max(mix(_8889, _8892, _9810), 9.9999999747524270787835121154785e-07);
                float _9083 = 1.0 / _9082;
                if (((_9811 <= (_9618 - 0.119999997317790985107421875)) || (_9083 < (_9811 - 0.07999999821186065673828125))) || ((_9083 - _9811) > (_2556.ssr_params.z * (1.0 + (0.0599999986588954925537109375 / _9082)))))
                {
                    _10131 = _8992;
                    uint _9200 = _9803 + uint(1);
                    _9808 = _8933;
                    _9806 = _10131;
                    _9803 = _9200;
                    continue;
                }
                float2 _8807 = fast::min(_9053, float2(1.0) - _9053);
                float2 _9145 = (_1186.inv_screen * (1.0 + _2556.ssr_rough_blur.w)) * (_2556.ssr_rough_blur.x * fast::max(_4401 - _2556.ssr_rough_blur.y, 0.0));
                _9833 = mix(_9799, fast::clamp(((scene_color.sample(scene_color_samp, _9053, level(0.0)).xyz * 0.5) + (scene_color.sample(scene_color_samp, fast::clamp(_9053 + _9145, float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.25)) + (scene_color.sample(scene_color_samp, fast::clamp(_9053 - _9145, float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.25), float3(0.0), float3(_2556.ssr_rough_blur.z)) * _2556.ssr_tint_edge.xyz, float3(((_2556.ssr_params.x * smoothstep(0.00200000009499490261077880859375, fast::max(0.0030000000260770320892333984375, _2556.ssr_tint_edge.w), fast::min(_8807.x, _8807.y))) * (1.0 - smoothstep(0.75, 1.0, _9810))) * fast::clamp(1.0 - smoothstep(0.550000011920928955078125, 0.920000016689300537109375, dot(_8761, _4146)), 0.0, 1.0)));
                _9823 = true;
                break;
            }
            else
            {
                _9833 = _9849;
                _9823 = false;
                break;
            }
        }
        if (_9823)
        {
            _9832 = _9833;
            break;
        }
        _9832 = _9799;
        break;
    } while(false);
    float3 _4575 = exp((float3(2.400000095367431640625, 0.85000002384185791015625, 0.449999988079071044921875) / float3(fast::max(_2556.shallow_clarity.w, 0.0500000007450580596923828125))) * (-(_4165 / sqrt(1.0 - ((1.0 - (_3978.y * _3978.y)) * 0.56277787685394287109375)))));
    float _4590 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_9654, _4146), 0.0, 1.0), 5.0);
    float _4595 = 0.819999992847442626953125 * dot(_4575, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
    float _4596 = 1.0 - _4595;
    float _4608 = (_2556.depth_wave.w > 9.9999997473787516355514526367188e-06) ? fast::clamp(((in.wave_meta.x / _2556.depth_wave.w) * 0.5) + 0.5, 0.0, 1.0) : 0.0;
    float _9970;
    if (_2556.pulse_meta.x > 0u)
    {
        _9970 = fast::max(_4608, _9912);
    }
    else
    {
        _9970 = _4608;
    }
    float _4714 = fast::clamp(0.5 + (1.60000002384185791015625 * (_3985.x + _3987.y)), 0.0, 1.0);
    float _4740 = fast::max((_2556.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_2556.deep_foam.w, 0.0199999995529651641845703125), fast::max(_4165 + ((_2556.depth_wave.w > 9.9999997473787516355514526367188e-06) ? ((0.07999999821186065673828125 * sin((in.world_pos.x * 2.099999904632568359375) + (_2556.ripple.z * 1.39999997615814208984375))) * cos((in.world_pos.z * 1.7999999523162841796875) - (_2556.ripple.z * 1.10000002384185791015625))) : 0.0), 0.0))) * mix(0.550000011920928955078125, 1.4500000476837158203125, _4714)) : 0.0, (_2556.depth_wave.w > 9.9999997473787516355514526367188e-06) ? (smoothstep(0.25, 0.75, fast::max(in.wave_meta.y, _9625) * mix(0.5, 1.2999999523162841796875, _4714)) * 0.85000002384185791015625) : 0.0);
    float _10005;
    if (_2556.pulse_meta.x > 0u)
    {
        _10005 = fast::max(_4740, _9912);
    }
    else
    {
        _10005 = _4740;
    }
    float3 _4757 = mix(((((((mix(_2556.deep_foam.xyz, _2556.shallow_clarity.xyz, _4575) * _9973) + (_2556.shallow_clarity.xyz * _2556.foam_emissive.w)) * _4596) * (0.980000019073486328125 - _4590)) + (((((_2556.shallow_clarity.xyz * _9752) * ((powr(fast::clamp(dot(_4146, -_1186.sun_dir_and_intensity.xyz), 0.0, 1.0), 4.0) * 0.64999997615814208984375) + 0.20000000298023223876953125)) * _9970) * powr(1.0 - fast::clamp(dot(_9654, _4146), 0.0, 1.0), 2.0)) * _4596)) + (_9832 * (0.0199999995529651641845703125 + _4590))) + (_9989 * _2556.ripple.w), _2556.foam_emissive.xyz * _9973, float3(_10005));
    float _4760 = mix(1.0 - (_4595 * (0.980000019073486328125 - _4590)), 1.0, _10005);
    float3 _4090 = _4135;
    float3 _10008;
    do
    {
        float _9356 = fast::clamp(_1186.art_haze_amount.w, 0.0, 1.0);
        if (_9356 > 0.0)
        {
            float _9362 = fast::max(_1198.forward_falloff.w, 0.0);
            float _9368 = fast::clamp((-_4090.y) * _9362, -40.0, 40.0);
            float _9433 = fast::clamp(dot(-_4146, _1186.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _9436 = _9433 * _9433;
            float _9439 = _9436 * _9436;
            _10008 = mix((mix(select(_1186.art_haze_amount.xyz, _1186.fog_color_density.xyz, bool3((_1186.flags & 1u) != 0u)), _1186.art_haze_amount.xyz, float3(_9356)) + (((_1186.sun_color.xyz * fast::min(fast::max(_1186.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_9439 * _9439))) * _4760, _4757, float3(exp(-fast::clamp((((((((_1186.flags & 1u) != 0u) ? fast::max(_1186.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _9356))) + (_9356 * 0.02199999988079071044921875)) * exp(fast::clamp((_1198.right_base.w - _1186.camera_pos.y) * _9362, -40.0, 40.0))) * length(_4135)) * ((abs(_9368) < 0.001000000047497451305389404296875) ? (1.0 - (_9368 * 0.5)) : ((1.0 - exp(-_9368)) / _9368)), 0.0, 60.0))));
            break;
        }
        float3 _10007;
        if (((_1186.flags & 1u) != 0u) && (_1186.fog_color_density.w > 0.0))
        {
            float _9483 = fast::max(_1198.forward_falloff.w, 0.0);
            float _9489 = fast::clamp((-_4090.y) * _9483, -40.0, 40.0);
            _10007 = mix((_1186.fog_color_density.xyz + (((_1186.sun_color.xyz * _1186.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4146, _1186.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _4760, _4757, float3(exp(((-(_1186.fog_color_density.w * exp(fast::clamp((_1198.right_base.w - _1186.camera_pos.y) * _9483, -40.0, 40.0)))) * length(_4135)) * ((abs(_9489) < 0.001000000047497451305389404296875) ? (1.0 - (_9489 * 0.5)) : ((1.0 - exp(-_9489)) / _9489)))));
        }
        else
        {
            _10007 = _4757;
        }
        _10008 = _10007;
        break;
    } while(false);
    out._entryPointOutput = float4(_10008, _4760) * smoothstep(0.0, 0.119999997317790985107421875, _4165);
    return out;
}
