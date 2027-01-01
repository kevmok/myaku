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

constant float3 _9527 = {};
constant float _9913 = {};

constant spvUnsafeArray<float, 4> _289 = spvUnsafeArray<float, 4>({ 14.0, 7.80000019073486328125, 4.30000019073486328125, 2.5 });
constant spvUnsafeArray<float, 4> _307 = spvUnsafeArray<float, 4>({ 0.4199999868869781494140625, 0.2800000011920928955078125, 0.180000007152557373046875, 0.119999997317790985107421875 });
constant spvUnsafeArray<float, 4> _322 = spvUnsafeArray<float, 4>({ 0.2199999988079071044921875, 0.20000000298023223876953125, 0.1599999964237213134765625, 0.14000000059604644775390625 });
constant spvUnsafeArray<float2, 4> _348 = spvUnsafeArray<float2, 4>({ float2(0.865999996662139892578125, 0.5), float2(-0.55470001697540283203125, 0.832099974155426025390625), float2(0.274699985980987548828125, -0.961499989032745361328125), float2(-0.919099986553192138671875, -0.3939000070095062255859375) });
constant spvUnsafeArray<float2, 4> _890 = spvUnsafeArray<float2, 4>({ float2(2.4500000476837158203125, 7.5799999237060546875), float2(-3.11999988555908203125, 12.3999996185302734375), float2(6.849999904632568359375, 17.8999996185302734375), float2(-9.1499996185302734375, 34.799999237060546875) });
constant spvUnsafeArray<float, 4> _919 = spvUnsafeArray<float, 4>({ 1.9700000286102294921875, -2.7400000095367431640625, 3.6400001049041748046875, -4.0100002288818359375 });
constant spvUnsafeArray<float, 4> _938 = spvUnsafeArray<float, 4>({ 0.0035000001080334186553955078125, 0.00200000009499490261077880859375, 0.001000000047497451305389404296875, 0.0004499999922700226306915283203125 });

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 world_pos [[user(locn0)]];
    float3 wave_meta [[user(locn1)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant WaterFragUniform& _2538 [[buffer(0)]], constant PbrSceneUniform& _1151 [[buffer(1)]], constant CascadeUniform& _1163 [[buffer(2)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> ripple_tex [[texture(1)]], texturecube<float> env_tex [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texture2d<float> scene_color [[texture(5)]], sampler scene_depth_samp [[sampler(0)]], sampler ripple_samp [[sampler(1)]], sampler env_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler scene_color_samp [[sampler(5)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _3977 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _1151.inv_screen), level(0.0));
    float _3978 = _3977.x;
    bool _4659 = (_2538.depth_wave.z > 0.5) ? (_3978 == 1.0) : (_3978 == 0.0);
    float3 _3847 = _2538.depth_wave.xyz;
    float _9303;
    do
    {
        if (_3847.z > 0.5)
        {
            _9303 = (_3847.y - _3978) / _3847.x;
            break;
        }
        float _4681 = _3978 + _3847.x;
        _9303 = _3847.y / ((_4681 == 0.0) ? 1.0 : _4681);
        break;
    } while(false);
    float3 _3850 = _2538.depth_wave.xyz;
    float _9304;
    do
    {
        if (_3850.z > 0.5)
        {
            _9304 = (_3850.y - gl_FragCoord.z) / _3850.x;
            break;
        }
        float _4712 = gl_FragCoord.z + _3850.x;
        _9304 = _3850.y / ((_4712 == 0.0) ? 1.0 : _4712);
        break;
    } while(false);
    if ((!_4659) && (_9303 < (_9304 - 9.9999997473787516355514526367188e-05)))
    {
        discard_fragment();
    }
    float3 _4008 = _1151.camera_pos.xyz - in.world_pos;
    float3 _4019 = select(fast::normalize(_4008), -_1163.forward_falloff.xyz, bool3(_2538.depth_wave.z > 0.5));
    float3 _3852 = _4019;
    float _4038 = _4659 ? 1000000.0 : ((fast::max(_9303 - _9304, 0.0) / fast::max(dot(-_4019, _1163.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_3852.y));
    float2 _4067 = in.world_pos.xz * _2538.ripple.x;
    float2 _3858 = _4067;
    float3 _3859 = (ripple_tex.sample(ripple_samp, (_4067 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_2538.ripple.z * _2538.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _3861 = (ripple_tex.sample(ripple_samp, ((float2((_3858.x * 0.800000011920928955078125) - (_3858.y * 0.60000002384185791015625), (_3858.x * 0.60000002384185791015625) + (_3858.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_2538.ripple.z * _2538.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float _9311;
    float3 _9312;
    do
    {
        if (_2538.depth_wave.w <= 9.9999997473787516355514526367188e-06)
        {
            _9312 = float3(0.0, 1.0, 0.0);
            _9311 = 0.0;
            break;
        }
        float3 _9306;
        float3 _9307;
        float _9308;
        float _9309;
        float _9310;
        _9310 = 0.0;
        _9309 = 1.0;
        _9308 = 1.0;
        _9307 = float3(1.0, 0.0, 0.0);
        _9306 = float3(0.0, 0.0, 1.0);
        float3 _4866;
        float3 _4889;
        float _4898;
        float _4907;
        float _4916;
        for (int _9305 = 0; _9305 < 4; _9310 = _4916, _9309 = _4907, _9308 = _4898, _9307 = _4866, _9306 = _4889, _9305++)
        {
            float _4767 = 6.283185482025146484375 / _289[_9305];
            float _4778 = _4767 * (_2538.depth_wave.w * _307[_9305]);
            float2 _4740 = _348[_9305];
            float _4800 = (_4767 * dot(_348[_9305], in.world_pos.xz)) + ((sqrt(1.5613100528717041015625 * _289[_9305]) * _4767) * _2538.ripple.z);
            float _4840 = (fast::min(_322[_9305], 0.85000002384185791015625 / fast::max(_4778 * 4.0, 9.9999997473787516355514526367188e-05)) * _4778) * sin(_4800);
            float _4843 = _4778 * cos(_4800);
            _4866 = _9307 + float3(((-_4740.x) * _4740.x) * _4840, _4740.x * _4843, ((-_4740.x) * _4740.y) * _4840);
            _4889 = _9306 + float3(((-_4740.x) * _4740.y) * _4840, _4740.y * _4843, ((-_4740.y) * _4740.y) * _4840);
            _4898 = _9308 - ((_4740.x * _4740.x) * _4840);
            _4907 = _9309 - ((_4740.y * _4740.y) * _4840);
            _4916 = _9310 - ((_4740.x * _4740.y) * _4840);
        }
        _9312 = fast::normalize(cross(_9306, _9307));
        _9311 = fast::clamp(1.0 - ((_9308 * _9309) - (_9310 * _9310)), 0.0, 1.0);
        break;
    } while(false);
    float3 _9291 = _9312;
    float2 _3868 = (float2(_3859.x, -_3859.y) + float2((_3861.x * 0.800000011920928955078125) - (_3861.y * 0.60000002384185791015625), -((_3861.x * 0.60000002384185791015625) + (_3861.y * 0.800000011920928955078125)))) + (float2(_9291.x, _9291.z) / float2(fast::max(_9291.y, 0.25)));
    float3 _4150 = dfdx(in.world_pos);
    float3 _4152 = dfdy(in.world_pos);
    float _9586;
    if (_2538.pulse_meta.x > 0u)
    {
        uint4 _3875 = _2538.pulse_meta;
        spvUnsafeArray<float4, 8> _3876;
        _3876[0] = _2538.pulse_pos_amp[0u];
        _3876[1] = _2538.pulse_pos_amp[1u];
        _3876[2] = _2538.pulse_pos_amp[2u];
        _3876[3] = _2538.pulse_pos_amp[3u];
        _3876[4] = _2538.pulse_pos_amp[4u];
        _3876[5] = _2538.pulse_pos_amp[5u];
        _3876[6] = _2538.pulse_pos_amp[6u];
        _3876[7] = _2538.pulse_pos_amp[7u];
        spvUnsafeArray<float4, 8> _3877;
        _3877[0] = _2538.pulse_phase_decay[0u];
        _3877[1] = _2538.pulse_phase_decay[1u];
        _3877[2] = _2538.pulse_phase_decay[2u];
        _3877[3] = _2538.pulse_phase_decay[3u];
        _3877[4] = _2538.pulse_phase_decay[4u];
        _3877[5] = _2538.pulse_phase_decay[5u];
        _3877[6] = _2538.pulse_phase_decay[6u];
        _3877[7] = _2538.pulse_phase_decay[7u];
        float _9330;
        float2 _9331;
        do
        {
            if (_3875.x == 0u)
            {
                _9331 = float2(0.0);
                _9330 = 0.0;
                break;
            }
            uint _4992 = min(_3875.x, 8u);
            float _9315;
            float2 _9316;
            _9316 = float2(0.0);
            _9315 = 0.0;
            float _5044;
            float2 _9788;
            for (uint _9314 = 0u; _9314 < _4992; _9316 = _9788, _9315 = _5044, _9314++)
            {
                bool _5004 = ((_3875.y >> _9314) & 1u) != 0u;
                float4 _4948 = _3876[_9314];
                float4 _4949 = _3877[_9314];
                float2 _5014 = in.world_pos.xz - _3876[_9314].xy;
                float _5016 = length(_5014);
                float2 _9318;
                do
                {
                    float _5146 = fast::clamp(_4948.z, 0.0, 0.5);
                    float _5148 = fast::clamp(_4948.w, 0.20000000298023223876953125, 30.0);
                    float _5150 = fast::clamp(_4949.y, 0.100000001490116119384765625, 20.0);
                    float _5152 = fast::clamp(_4949.z, 0.25, 100.0);
                    if ((_5146 <= 9.9999999747524270787835121154785e-07) || (_5016 >= _5152))
                    {
                        _9318 = float2(0.0);
                        break;
                    }
                    if (!_5004)
                    {
                        float _5168 = _4949.x - (_5016 / _5150);
                        if ((_5168 <= 0.0) || (_5168 >= 2.4500000476837158203125))
                        {
                            _9318 = float2(0.0);
                            break;
                        }
                        float _5190 = (smoothstep(0.0, 0.2199999988079071044921875, _5168) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _5168))) * (1.0 - smoothstep(_5152 * 0.699999988079071044921875, _5152, _5016));
                        float _5200 = _5168 * (((6.283185482025146484375 * _5150) / _5148) + (0.64999997615814208984375 * _5168));
                        float _5221 = fast::clamp(sin(_5200 + 0.119999997317790985107421875), 0.0, 1.0);
                        float _5224 = _5221 * _5221;
                        _9318 = float2(((_5146 * _5190) * (sin(_5200) + (0.180000007152557373046875 * sin((2.0 * _5200) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _5016)), ((_5224 * _5224) * _5224) * _5190);
                        break;
                    }
                    float _5236 = 6.283185482025146484375 / _5148;
                    float _5249 = (1.0 - smoothstep(_5152 * 0.07999999821186065673828125, _5152, _5016)) / (1.0 + (0.1500000059604644775390625 * _5016));
                    float _5258 = (_5236 * _5016) - ((_5236 * _5150) * (_2538.ripple.z + _4949.x));
                    float _5268 = fast::clamp(sin(_5258 + 0.119999997317790985107421875), 0.0, 1.0);
                    float _5271 = _5268 * _5268;
                    _9318 = float2((_5146 * _5249) * sin(_5258), (_5271 * _5271) * _5249);
                    break;
                } while(false);
                float2 _4952 = _9318;
                _5044 = _9315 + (_4952.y * _4949.w);
                if (((_5016 > 9.9999997473787516355514526367188e-05) && (_4948.z > 9.9999999747524270787835121154785e-07)) && (_5016 < fast::clamp(_4949.z, 0.25, 100.0)))
                {
                    float _5061 = fast::max(_5016 - 0.014999999664723873138427734375, 0.0);
                    float _5063 = _5016 + 0.014999999664723873138427734375;
                    float2 _9321;
                    do
                    {
                        float _5304 = fast::clamp(_4948.z, 0.0, 0.5);
                        float _5306 = fast::clamp(_4948.w, 0.20000000298023223876953125, 30.0);
                        float _5308 = fast::clamp(_4949.y, 0.100000001490116119384765625, 20.0);
                        float _5310 = fast::clamp(_4949.z, 0.25, 100.0);
                        if ((_5304 <= 9.9999999747524270787835121154785e-07) || (_5063 >= _5310))
                        {
                            _9321 = float2(0.0);
                            break;
                        }
                        if (!_5004)
                        {
                            float _5326 = _4949.x - (_5063 / _5308);
                            if ((_5326 <= 0.0) || (_5326 >= 2.4500000476837158203125))
                            {
                                _9321 = float2(0.0);
                                break;
                            }
                            float _5358 = _5326 * (((6.283185482025146484375 * _5308) / _5306) + (0.64999997615814208984375 * _5326));
                            _9321 = float2(((_5304 * ((smoothstep(0.0, 0.2199999988079071044921875, _5326) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _5326))) * (1.0 - smoothstep(_5310 * 0.699999988079071044921875, _5310, _5063)))) * (sin(_5358) + (0.180000007152557373046875 * sin((2.0 * _5358) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _5063)), _9913);
                            break;
                        }
                        float _5394 = 6.283185482025146484375 / _5306;
                        _9321 = float2((_5304 * ((1.0 - smoothstep(_5310 * 0.07999999821186065673828125, _5310, _5063)) / (1.0 + (0.1500000059604644775390625 * _5063)))) * sin((_5394 * _5063) - ((_5394 * _5308) * (_2538.ripple.z + _4949.x))), _9913);
                        break;
                    } while(false);
                    float2 _9322;
                    do
                    {
                        float _5462 = fast::clamp(_4948.z, 0.0, 0.5);
                        float _5464 = fast::clamp(_4948.w, 0.20000000298023223876953125, 30.0);
                        float _5466 = fast::clamp(_4949.y, 0.100000001490116119384765625, 20.0);
                        float _5468 = fast::clamp(_4949.z, 0.25, 100.0);
                        if ((_5462 <= 9.9999999747524270787835121154785e-07) || (_5061 >= _5468))
                        {
                            _9322 = float2(0.0);
                            break;
                        }
                        if (!_5004)
                        {
                            float _5484 = _4949.x - (_5061 / _5466);
                            if ((_5484 <= 0.0) || (_5484 >= 2.4500000476837158203125))
                            {
                                _9322 = float2(0.0);
                                break;
                            }
                            float _5516 = _5484 * (((6.283185482025146484375 * _5466) / _5464) + (0.64999997615814208984375 * _5484));
                            _9322 = float2(((_5462 * ((smoothstep(0.0, 0.2199999988079071044921875, _5484) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _5484))) * (1.0 - smoothstep(_5468 * 0.699999988079071044921875, _5468, _5061)))) * (sin(_5516) + (0.180000007152557373046875 * sin((2.0 * _5516) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _5061)), _9913);
                            break;
                        }
                        float _5552 = 6.283185482025146484375 / _5464;
                        _9322 = float2((_5462 * ((1.0 - smoothstep(_5468 * 0.07999999821186065673828125, _5468, _5061)) / (1.0 + (0.1500000059604644775390625 * _5061)))) * sin((_5552 * _5061) - ((_5552 * _5466) * (_2538.ripple.z + _4949.x))), _9913);
                        break;
                    } while(false);
                    _9788 = _9316 + ((_5014 / float2(_5016)) * ((_9321.x - _9322.x) / ((_5016 + 0.014999999664723873138427734375) - _5061)));
                }
                else
                {
                    _9788 = _9316;
                }
            }
            _9331 = _9316;
            _9330 = fast::clamp(_9315, 0.0, 1.0);
            break;
        } while(false);
        _3868 -= _9331;
        _9586 = fast::max(_9330, in.wave_meta.z);
    }
    else
    {
        _9586 = 0.0;
    }
    float _4216 = fast::max(length(_4150.xz), length(_4152.xz));
    float4 _3881 = _2538.wavelet_params;
    float2 _9335;
    do
    {
        if (_3881.x <= 9.9999997473787516355514526367188e-06)
        {
            _9335 = float2(0.0);
            break;
        }
        float2 _9334;
        _9334 = float2(0.0);
        float2 _5659;
        for (int _9333 = 0; _9333 < 4; _9334 = _5659, _9333++)
        {
            float2 _5627 = _890[_9333] * fast::max(_3881.y, 0.100000001490116119384765625);
            _5659 = _9334 - ((_5627 * cos(dot(_5627, in.world_pos.xz) + ((_919[_9333] * _3881.z) * _2538.ripple.z))) * (_938[_9333] * (1.0 - smoothstep(0.180000007152557373046875, 0.62000000476837158203125, (length(_5627) * _4216) * 0.15915493667125701904296875))));
        }
        _9335 = _9334 * _3881.x;
        break;
    } while(false);
    _3868 += _9335;
    if (_1151.weather.y > 0.0)
    {
        float2 _9339;
        do
        {
            float _5697 = _1151.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_4150), length(_4152))));
            if (_5697 <= 0.0)
            {
                _9339 = float2(0.0);
                break;
            }
            float2 _5706 = in.world_pos.xz * 1.35000002384185791015625;
            float4 _5675 = fast::clamp(float4(_1151.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
            float3 _5844 = fract(floor(_5706).xyx * 0.103100001811981201171875);
            float3 _5838 = _5844 + float3(dot(_5844, _5844.yzx + float3(33.3300018310546875)));
            float _5862 = fract((_5838.x + _5838.y) * _5838.z);
            float2 _5801 = (fract(_5706) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5862) - float2(0.5)) * 0.180000007152557373046875);
            float _5803 = length(_5801);
            float _5807 = fract((_1151.sun_color.w * 1.5499999523162841796875) + _5862);
            float _5811 = _5803 - (0.310000002384185791015625 * _5807);
            float _5816 = fast::clamp(1.0 - (abs(_5811) * 10.5263156890869140625), 0.0, 1.0);
            float2 _5837 = _5801 * (((_5675.x * (((smoothstep(0.0, 0.07999999821186065673828125, _5807) * (1.0 - _5807)) * _5816) * _5816)) * sin(_5811 * 84.0)) / fast::max(_5803, 0.001000000047497451305389404296875));
            float2 _9336;
            if (_5675.y > 0.0)
            {
                float2 _5726 = (_5706 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                float3 _5933 = fract(floor(_5726).xyx * 0.103100001811981201171875);
                float3 _5927 = _5933 + float3(dot(_5933, _5933.yzx + float3(33.3300018310546875)));
                float _5951 = fract((_5927.x + _5927.y) * _5927.z);
                float2 _5890 = (fract(_5726) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5951) - float2(0.5)) * 0.180000007152557373046875);
                float _5892 = length(_5890);
                float _5896 = fract(((_1151.sun_color.w * 1.4414999485015869140625) + 0.25) + _5951);
                float _5900 = _5892 - (0.310000002384185791015625 * _5896);
                float _5905 = fast::clamp(1.0 - (abs(_5900) * 10.5263156890869140625), 0.0, 1.0);
                _9336 = _5837 + (_5890 * (((_5675.y * (((smoothstep(0.0, 0.07999999821186065673828125, _5896) * (1.0 - _5896)) * _5905) * _5905)) * sin(_5900 * 84.0)) / fast::max(_5892, 0.001000000047497451305389404296875)));
            }
            else
            {
                _9336 = _5837;
            }
            float2 _9337;
            if (_5675.z > 0.0)
            {
                float2 _5742 = (_5706 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                float3 _6022 = fract(floor(_5742).xyx * 0.103100001811981201171875);
                float3 _6016 = _6022 + float3(dot(_6022, _6022.yzx + float3(33.3300018310546875)));
                float _6040 = fract((_6016.x + _6016.y) * _6016.z);
                float2 _5979 = (fract(_5742) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6040) - float2(0.5)) * 0.180000007152557373046875);
                float _5981 = length(_5979);
                float _5985 = fract(((_1151.sun_color.w * 1.65850007534027099609375) + 0.5) + _6040);
                float _5989 = _5981 - (0.310000002384185791015625 * _5985);
                float _5994 = fast::clamp(1.0 - (abs(_5989) * 10.5263156890869140625), 0.0, 1.0);
                _9337 = _9336 + (_5979 * (((_5675.z * (((smoothstep(0.0, 0.07999999821186065673828125, _5985) * (1.0 - _5985)) * _5994) * _5994)) * sin(_5989 * 84.0)) / fast::max(_5981, 0.001000000047497451305389404296875)));
            }
            else
            {
                _9337 = _9336;
            }
            float2 _9338;
            if (_5675.w > 0.0)
            {
                float2 _5758 = (_5706 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                float3 _6111 = fract(floor(_5758).xyx * 0.103100001811981201171875);
                float3 _6105 = _6111 + float3(dot(_6111, _6111.yzx + float3(33.3300018310546875)));
                float _6129 = fract((_6105.x + _6105.y) * _6105.z);
                float2 _6068 = (fract(_5758) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6129) - float2(0.5)) * 0.180000007152557373046875);
                float _6070 = length(_6068);
                float _6074 = fract(((_1151.sun_color.w * 1.3329999446868896484375) + 0.75) + _6129);
                float _6078 = _6070 - (0.310000002384185791015625 * _6074);
                float _6083 = fast::clamp(1.0 - (abs(_6078) * 10.5263156890869140625), 0.0, 1.0);
                _9338 = _9337 + (_6068 * (((_5675.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6074) * (1.0 - _6074)) * _6083) * _6083)) * sin(_6078 * 84.0)) / fast::max(_6070, 0.001000000047497451305389404296875)));
            }
            else
            {
                _9338 = _9337;
            }
            _9339 = _9338 * (0.3400000035762786865234375 * _5697);
            break;
        } while(false);
        _3868 += _9339;
    }
    float3 _4252 = fast::normalize(float3(_3868.x, fast::max(_3859.z * _3861.z, 0.20000000298023223876953125), _3868.y));
    float3 _9340;
    float3 _9341;
    if (_3852.y < 0.0)
    {
        _9341 = float3(-0.0, -1.0, -0.0);
        _9340 = -_4252;
    }
    else
    {
        _9341 = float3(0.0, 1.0, 0.0);
        _9340 = _4252;
    }
    float3 _4263 = dfdx(_9340);
    float3 _4265 = dfdy(_9340);
    float _4278 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_4263, _4263) + dot(_4265, _4265)), 0.180000007152557373046875), 0.0, 1.0)));
    float _6135 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _4290 = _1151.sun_color.xyz * _1151.sun_dir_and_intensity.w;
    float3 _9438;
    if ((_1151.flags & 2u) != 0u)
    {
        float _9392;
        do
        {
            float _6179 = dot(in.world_pos - _1151.camera_pos.xyz, _1163.forward_falloff.xyz);
            if (_6179 >= _1163.splits.w)
            {
                _9392 = 1.0;
                break;
            }
            int _6200 = (_6179 > _1163.splits.z) ? 3 : ((_6179 > _1163.splits.y) ? 2 : int(_6179 > _1163.splits.x));
            float4x4 _6151 = transpose(_1163.cascade_vp[_6200]);
            float _9360;
            do
            {
                float _6297 = (_6200 < 0) ? _1151.shadow_texel_bias.z : _1151.shadow_texel_bias.x;
                float _9342;
                if (_6200 < 0)
                {
                    float _6309 = fast::max(_1151.lamp_dir_outer[_1151.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _9342 = (((fast::max(0.0, (_1163.cascade_vp[_6200] * float4(in.world_pos, 1.0)).w) * _6297) * 2.0) * sqrt(fast::clamp(1.0 - (_6309 * _6309), 0.0, 1.0))) / _6309;
                }
                else
                {
                    _9342 = _1163.world_texel[max(0, _6200)];
                }
                float4 _6356 = _1163.cascade_vp[_6200] * float4(in.world_pos + (_9341 * ((_9342 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9341, _1151.sun_dir_and_intensity.xyz) * dot(_9341, _1151.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _6259 = _6356;
                if (_6259.w <= 0.0)
                {
                    _9360 = 1.0;
                    break;
                }
                float3 _6367 = _6356.xyz / float3(_6259.w);
                float3 _6260 = _6367;
                float2 _6372 = (_6367.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_6372 < float2(0.0)) || any(_6372 > float2(1.0))) || (_6260.z < 0.0)) || (_6260.z > 1.0))
                {
                    _9360 = 1.0;
                    break;
                }
                float4 _6396 = _1163.cascade_vp[_6200] * float4(_4150, 0.0);
                float4 _6262 = _6396;
                float4 _6403 = _1163.cascade_vp[_6200] * float4(_4152, 0.0);
                float4 _6263 = _6403;
                float3 _6264 = (_6396.xyz - (_6367 * _6262.w)) * float3(0.5, -0.5, 1.0);
                float3 _6265 = (_6403.xyz - (_6367 * _6263.w)) * float3(0.5, -0.5, 1.0);
                float _6430 = (_6264.x * _6265.y) - (_6264.y * _6265.x);
                float2 _6462 = select(fast::clamp(float2((_6264.z * _6265.y) - (_6264.y * _6265.z), (_6264.x * _6265.z) - (_6264.z * _6265.x)) / float2(_6430), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6430) < 9.9999999600419720025001879548654e-13));
                float _6479 = (_6260.z - ((_6200 < 0) ? _1151.shadow_texel_bias.w : _1151.shadow_texel_bias.y)) - dot(abs(_6462), float2(_6297) * 0.550000011920928955078125);
                float _9349;
                if ((_1163.up_pcss.w > 0.0) && (_6200 <= 0))
                {
                    float _9344;
                    float _9345;
                    _9345 = 0.0;
                    _9344 = 0.0;
                    float _9792;
                    float _9793;
                    for (int _9343 = 0; _9343 < 16; _9345 = _9793, _9344 = _9792, _9343++)
                    {
                        float _6608 = (float(_9343) * 2.3999631404876708984375) + _6135;
                        float2 _6497 = (float2(cos(_6608), sin(_6608)) * sqrt((float(_9343) + 0.5) * 0.0625)) * (6.0 * _6297);
                        float2 _6500 = _6372 + _6497;
                        float _9355;
                        do
                        {
                            if (_6200 < 0)
                            {
                                _9355 = spot_depth.sample(spot_samp, _6500, level(0.0)).x;
                                break;
                            }
                            float3 _6643 = float3(_6500, float(_6200));
                            _9355 = sun_depth.sample(sun_samp, _6643.xy, uint(rint(_6643.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_9355 < (_6479 + dot(_6462, _6497)))
                        {
                            _9793 = _9345 + ((_6200 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9355 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _1151.lamp_pos_radius[min(5u, _1151.shadow_lamp)].w)))))) : _9355);
                            _9792 = _9344 + 1.0;
                        }
                        else
                        {
                            _9793 = _9345;
                            _9792 = _9344;
                        }
                    }
                    float _9350;
                    if (_9344 > 0.0)
                    {
                        float _6542 = _9345 / _9344;
                        _9350 = fast::clamp(0.800000011920928955078125 + (((_6200 < 0) ? ((_6259.w - _6542) / fast::max(_6542, 0.1500000059604644775390625)) : ((_6260.z - _6542) / length(_6151[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _9350 = 1.7000000476837158203125;
                    }
                    _9349 = _9350;
                }
                else
                {
                    _9349 = 1.7000000476837158203125;
                }
                float _9347;
                _9347 = 0.0;
                float _6592;
                for (int _9346 = 0; _9346 < 16; _9347 = _6592, _9346++)
                {
                    float _6655 = (float(_9346) * 2.3999631404876708984375) + _6135;
                    float2 _6579 = (float2(cos(_6655), sin(_6655)) * sqrt((float(_9346) + 0.5) * 0.0625)) * (_6297 * _9349);
                    float2 _6587 = _6372 + _6579;
                    float _9352;
                    do
                    {
                        if (_6200 < 0)
                        {
                            _9352 = spot_depth.sample(spot_samp, _6587, level(0.0)).x;
                            break;
                        }
                        float3 _6690 = float3(_6587, float(_6200));
                        _9352 = sun_depth.sample(sun_samp, _6690.xy, uint(rint(_6690.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _6592 = _9347 + step(_6479 + dot(_6462, _6579), _9352);
                }
                _9360 = _9347 * 0.0625;
                break;
            } while(false);
            float _6223 = smoothstep(_1163.splits[_6200] * 0.89999997615814208984375, _1163.splits[_6200], _6179);
            float _9391;
            if (_6223 > 0.0)
            {
                float _9390;
                if (_6200 < 3)
                {
                    int _6231 = _6200 + 1;
                    int _6233 = _6200 + 1;
                    float4x4 _6161 = transpose(_1163.cascade_vp[_6233]);
                    float _9379;
                    do
                    {
                        float _6740 = (_6231 < 0) ? _1151.shadow_texel_bias.z : _1151.shadow_texel_bias.x;
                        float _9361;
                        if (_6231 < 0)
                        {
                            float _6752 = fast::max(_1151.lamp_dir_outer[_1151.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _9361 = (((fast::max(0.0, (_1163.cascade_vp[_6233] * float4(in.world_pos, 1.0)).w) * _6740) * 2.0) * sqrt(fast::clamp(1.0 - (_6752 * _6752), 0.0, 1.0))) / _6752;
                        }
                        else
                        {
                            _9361 = _1163.world_texel[max(0, _6231)];
                        }
                        float4 _6799 = _1163.cascade_vp[_6233] * float4(in.world_pos + (_9341 * ((_9361 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9341, _1151.sun_dir_and_intensity.xyz) * dot(_9341, _1151.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _6702 = _6799;
                        if (_6702.w <= 0.0)
                        {
                            _9379 = 1.0;
                            break;
                        }
                        float3 _6810 = _6799.xyz / float3(_6702.w);
                        float3 _6703 = _6810;
                        float2 _6815 = (_6810.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_6815 < float2(0.0)) || any(_6815 > float2(1.0))) || (_6703.z < 0.0)) || (_6703.z > 1.0))
                        {
                            _9379 = 1.0;
                            break;
                        }
                        float4 _6839 = _1163.cascade_vp[_6233] * float4(_4150, 0.0);
                        float4 _6705 = _6839;
                        float4 _6846 = _1163.cascade_vp[_6233] * float4(_4152, 0.0);
                        float4 _6706 = _6846;
                        float3 _6707 = (_6839.xyz - (_6810 * _6705.w)) * float3(0.5, -0.5, 1.0);
                        float3 _6708 = (_6846.xyz - (_6810 * _6706.w)) * float3(0.5, -0.5, 1.0);
                        float _6873 = (_6707.x * _6708.y) - (_6707.y * _6708.x);
                        float2 _6905 = select(fast::clamp(float2((_6707.z * _6708.y) - (_6707.y * _6708.z), (_6707.x * _6708.z) - (_6707.z * _6708.x)) / float2(_6873), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6873) < 9.9999999600419720025001879548654e-13));
                        float _6922 = (_6703.z - ((_6231 < 0) ? _1151.shadow_texel_bias.w : _1151.shadow_texel_bias.y)) - dot(abs(_6905), float2(_6740) * 0.550000011920928955078125);
                        float _9368;
                        if ((_1163.up_pcss.w > 0.0) && (_6231 <= 0))
                        {
                            float _9363;
                            float _9364;
                            _9364 = 0.0;
                            _9363 = 0.0;
                            float _9797;
                            float _9798;
                            for (int _9362 = 0; _9362 < 16; _9364 = _9798, _9363 = _9797, _9362++)
                            {
                                float _7051 = (float(_9362) * 2.3999631404876708984375) + _6135;
                                float2 _6940 = (float2(cos(_7051), sin(_7051)) * sqrt((float(_9362) + 0.5) * 0.0625)) * (6.0 * _6740);
                                float2 _6943 = _6815 + _6940;
                                float _9374;
                                do
                                {
                                    if (_6231 < 0)
                                    {
                                        _9374 = spot_depth.sample(spot_samp, _6943, level(0.0)).x;
                                        break;
                                    }
                                    float3 _7086 = float3(_6943, float(_6231));
                                    _9374 = sun_depth.sample(sun_samp, _7086.xy, uint(rint(_7086.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_9374 < (_6922 + dot(_6905, _6940)))
                                {
                                    _9798 = _9364 + ((_6231 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9374 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _1151.lamp_pos_radius[min(5u, _1151.shadow_lamp)].w)))))) : _9374);
                                    _9797 = _9363 + 1.0;
                                }
                                else
                                {
                                    _9798 = _9364;
                                    _9797 = _9363;
                                }
                            }
                            float _9369;
                            if (_9363 > 0.0)
                            {
                                float _6985 = _9364 / _9363;
                                _9369 = fast::clamp(0.800000011920928955078125 + (((_6231 < 0) ? ((_6702.w - _6985) / fast::max(_6985, 0.1500000059604644775390625)) : ((_6703.z - _6985) / length(_6161[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _9369 = 1.7000000476837158203125;
                            }
                            _9368 = _9369;
                        }
                        else
                        {
                            _9368 = 1.7000000476837158203125;
                        }
                        float _9366;
                        _9366 = 0.0;
                        float _7035;
                        for (int _9365 = 0; _9365 < 16; _9366 = _7035, _9365++)
                        {
                            float _7098 = (float(_9365) * 2.3999631404876708984375) + _6135;
                            float2 _7022 = (float2(cos(_7098), sin(_7098)) * sqrt((float(_9365) + 0.5) * 0.0625)) * (_6740 * _9368);
                            float2 _7030 = _6815 + _7022;
                            float _9371;
                            do
                            {
                                if (_6231 < 0)
                                {
                                    _9371 = spot_depth.sample(spot_samp, _7030, level(0.0)).x;
                                    break;
                                }
                                float3 _7133 = float3(_7030, float(_6231));
                                _9371 = sun_depth.sample(sun_samp, _7133.xy, uint(rint(_7133.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _7035 = _9366 + step(_6922 + dot(_6905, _7022), _9371);
                        }
                        _9379 = _9366 * 0.0625;
                        break;
                    } while(false);
                    _9390 = _9379;
                }
                else
                {
                    _9390 = 1.0;
                }
                _9391 = mix(_9360, _9390, _6223);
            }
            else
            {
                _9391 = _9360;
            }
            _9392 = _9391;
            break;
        } while(false);
        _9438 = _4290 * _9392;
    }
    else
    {
        _9438 = _4290;
    }
    float _7163 = fast::clamp(dot(_9340, _1151.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _7167 = fast::max(dot(_9340, _4019), 9.9999997473787516355514526367188e-05);
    float3 _7180 = (_4019 + _1151.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4019 + _1151.sun_dir_and_intensity.xyz, _4019 + _1151.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _7184 = fast::clamp(dot(_9340, _7180), 0.0, 1.0);
    float _7187 = _4278 * _4278;
    float _7190 = _7187 * _7187;
    float _7200 = (1.0 - (_7184 * _7184)) + ((_7184 * _7184) * _7190);
    float3 _4311 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_4019, _7180), 0.0, 1.0), 5.0))) * ((_7190 / ((3.1415927410125732421875 * _7200) * _7200)) * (0.5 / fast::max((_7163 * sqrt(((_7167 * _7167) * (1.0 - _7190)) + _7190)) + (_7167 * sqrt(((_7163 * _7163) * (1.0 - _7190)) + _7190)), 9.9999999747524270787835121154785e-07)))) * _7163) * _9438;
    float3 _4319 = (_9438 * fast::clamp(dot(_9341, _1151.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _9473;
    float3 _9663;
    if ((_1151.flags & 8u) != 0u)
    {
        float3 _9474;
        float3 _9664;
        _9664 = _4311;
        _9474 = _4319;
        float3 _4377;
        float3 _4382;
        for (uint _9462 = 0u; _9462 < min(6u, _1151.lamp_count); _9664 = _4377, _9474 = _4382, _9462++)
        {
            float3 _7442 = _1151.lamp_pos_radius[_9462].xyz - in.world_pos;
            float _7446 = fast::max(dot(_7442, _7442), 9.9999999747524270787835121154785e-07);
            float3 _7450 = _7442 * rsqrt(_7446);
            float _7459 = _7446 / fast::max(_1151.lamp_pos_radius[_9462].w * _1151.lamp_pos_radius[_9462].w, 9.9999999747524270787835121154785e-07);
            float _7464 = fast::clamp(1.0 - (_7459 * _7459), 0.0, 1.0);
            float _7470 = (_7464 * _7464) / fast::max(_7446, 0.00999999977648258209228515625);
            float _9713;
            if (_1151.lamp_inner_spot[_9462].y > 0.5)
            {
                float _7496 = _7470 * smoothstep(_1151.lamp_dir_outer[_9462].w, fast::max(_1151.lamp_dir_outer[_9462].w + 9.9999997473787516355514526367188e-06, _1151.lamp_inner_spot[_9462].x), dot(-_7450, _1151.lamp_dir_outer[_9462].xyz));
                float _9714;
                if (_9462 == _1151.shadow_lamp)
                {
                    float _9703;
                    do
                    {
                        float _7586 = fast::max(_1151.lamp_dir_outer[_1151.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _7633 = _1151.spot_light_vp * float4(in.world_pos + (_9341 * ((((((fast::max(0.0, (_1151.spot_light_vp * float4(in.world_pos, 1.0)).w) * _1151.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_7586 * _7586), 0.0, 1.0))) / _7586) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9341, _7450) * dot(_9341, _7450)), 0.0, 1.0)))), 1.0);
                        float4 _7536 = _7633;
                        if (_7536.w <= 0.0)
                        {
                            _9703 = 1.0;
                            break;
                        }
                        float3 _7644 = _7633.xyz / float3(_7536.w);
                        float3 _7537 = _7644;
                        float2 _7649 = (_7644.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7649 < float2(0.0)) || any(_7649 > float2(1.0))) || (_7537.z < 0.0)) || (_7537.z > 1.0))
                        {
                            _9703 = 1.0;
                            break;
                        }
                        float4 _7673 = _1151.spot_light_vp * float4(_4150, 0.0);
                        float4 _7539 = _7673;
                        float4 _7680 = _1151.spot_light_vp * float4(_4152, 0.0);
                        float4 _7540 = _7680;
                        float3 _7541 = (_7673.xyz - (_7644 * _7539.w)) * float3(0.5, -0.5, 1.0);
                        float3 _7542 = (_7680.xyz - (_7644 * _7540.w)) * float3(0.5, -0.5, 1.0);
                        float _7707 = (_7541.x * _7542.y) - (_7541.y * _7542.x);
                        float2 _7739 = select(fast::clamp(float2((_7541.z * _7542.y) - (_7541.y * _7542.z), (_7541.x * _7542.z) - (_7541.z * _7542.x)) / float2(_7707), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7707) < 9.9999999600419720025001879548654e-13));
                        float _7756 = (_7537.z - _1151.shadow_texel_bias.w) - dot(abs(_7739), float2(_1151.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _9692;
                        if (_1163.up_pcss.w > 0.0)
                        {
                            float _9687;
                            float _9688;
                            _9688 = 0.0;
                            _9687 = 0.0;
                            float _9853;
                            float _9854;
                            for (int _9686 = 0; _9686 < 16; _9688 = _9854, _9687 = _9853, _9686++)
                            {
                                float _7910;
                                float _7885 = (float(_9686) * 2.3999631404876708984375) + _6135;
                                float2 _7774 = (float2(cos(_7885), sin(_7885)) * sqrt((float(_9686) + 0.5) * 0.0625)) * (6.0 * _1151.shadow_texel_bias.z);
                                do
                                {
                                    _7910 = spot_depth.sample(spot_samp, (_7649 + _7774), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_7910 < (_7756 + dot(_7739, _7774)))
                                {
                                    _9854 = _9688 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7910 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _1151.lamp_pos_radius[min(5u, _1151.shadow_lamp)].w))))));
                                    _9853 = _9687 + 1.0;
                                }
                                else
                                {
                                    _9854 = _9688;
                                    _9853 = _9687;
                                }
                            }
                            float _9693;
                            if (_9687 > 0.0)
                            {
                                float _7819 = _9688 / _9687;
                                _9693 = fast::clamp(0.800000011920928955078125 + (((_7536.w - _7819) / fast::max(_7819, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _9693 = 1.7000000476837158203125;
                            }
                            _9692 = _9693;
                        }
                        else
                        {
                            _9692 = 1.7000000476837158203125;
                        }
                        float _9690;
                        _9690 = 0.0;
                        float _7869;
                        for (int _9689 = 0; _9689 < 16; _9690 = _7869, _9689++)
                        {
                            float _7957;
                            float _7932 = (float(_9689) * 2.3999631404876708984375) + _6135;
                            float2 _7856 = (float2(cos(_7932), sin(_7932)) * sqrt((float(_9689) + 0.5) * 0.0625)) * (_1151.shadow_texel_bias.z * _9692);
                            do
                            {
                                _7957 = spot_depth.sample(spot_samp, (_7649 + _7856), level(0.0)).x;
                                break;
                            } while(false);
                            _7869 = _9690 + step(_7756 + dot(_7739, _7856), _7957);
                        }
                        _9703 = _9690 * 0.0625;
                        break;
                    } while(false);
                    _9714 = _7496 * _9703;
                }
                else
                {
                    _9714 = _7496;
                }
                _9713 = _9714;
            }
            else
            {
                _9713 = _7470;
            }
            float4 _7432 = _1151.lamp_color_intensity[_9462];
            float3 _7434 = (_1151.lamp_color_intensity[_9462].xyz * _7432.w) * _9713;
            float _9715;
            do
            {
                if (_1151.lamp_inner_spot[_9462].z <= 0.0)
                {
                    _9715 = 1.0;
                    break;
                }
                _9715 = _1151.lamp_inner_spot[_9462].z / fast::max(_1151.lamp_inner_spot[_9462].z, fast::max(_7434.x, fast::max(_7434.y, _7434.z)));
                break;
            } while(false);
            float3 _4349 = (_1151.lamp_color_intensity[_9462].xyz * _1151.lamp_color_intensity[_9462].w) * (_9713 * _9715);
            float _8024 = fast::clamp(dot(_9340, _7450), 0.0, 1.0);
            float _8028 = fast::max(dot(_9340, _4019), 9.9999997473787516355514526367188e-05);
            float3 _8041 = (_4019 + _7450) * rsqrt(fast::max(dot(_4019 + _7450, _4019 + _7450), 9.9999999392252902907785028219223e-09));
            float _8045 = fast::clamp(dot(_9340, _8041), 0.0, 1.0);
            float _8048 = _4278 * _4278;
            float _8051 = _8048 * _8048;
            float _8061 = (1.0 - (_8045 * _8045)) + ((_8045 * _8045) * _8051);
            float3 _4356 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_4019, _8041), 0.0, 1.0), 5.0))) * ((_8051 / ((3.1415927410125732421875 * _8061) * _8061)) * (0.5 / fast::max((_8024 * sqrt(((_8028 * _8028) * (1.0 - _8051)) + _8051)) + (_8028 * sqrt(((_8024 * _8024) * (1.0 - _8051)) + _8051)), 9.9999999747524270787835121154785e-07)))) * _8024) * _4349;
            float3 _4364 = (_4349 * fast::clamp(dot(_9341, _7450), 0.0, 1.0)) * float3(0.3183098733425140380859375);
            float3 _3930 = (_4356 * _2538.ripple.w) + _4364;
            float _9755;
            do
            {
                if (_1151.lamp_inner_spot[_9462].z <= 0.0)
                {
                    _9755 = 1.0;
                    break;
                }
                _9755 = _1151.lamp_inner_spot[_9462].z / fast::max(_1151.lamp_inner_spot[_9462].z, fast::max(_3930.x, fast::max(_3930.y, _3930.z)));
                break;
            } while(false);
            _4377 = _9664 + (_4356 * _9755);
            _4382 = _9474 + (_4364 * _9755);
        }
        _9663 = _9664;
        _9473 = _9474;
    }
    else
    {
        _9663 = _4311;
        _9473 = _4319;
    }
    float3 _3931 = reflect(-_4019, _9340);
    _3931.y = abs(_3931.y);
    float3 _9485;
    float3 _9647;
    if ((_1151.flags & 16u) != 0u)
    {
        float3 _4410 = env_tex.sample(env_samp, _3931, level(_4278 * _1151.max_lod)).xyz;
        float3 _9475;
        do
        {
            if (_1151.weather.w <= 0.0)
            {
                _9475 = _4410;
                break;
            }
            _9475 = mix(_4410, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4410, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1151.weather.w));
            break;
        } while(false);
        float3 _3935 = _9341;
        float3 _8416 = ((((_1151.sh[0].xyz * 0.2820949852466583251953125) + ((((_1151.sh[1].xyz * _3935.y) + (_1151.sh[2].xyz * _3935.z)) + (_1151.sh[3].xyz * _3935.x)) * 0.48860299587249755859375)) + (((((_1151.sh[4].xyz * _3935.x) * _3935.y) + ((_1151.sh[5].xyz * _3935.y) * _3935.z)) + ((_1151.sh[7].xyz * _3935.x) * _3935.z)) * 1.09254801273345947265625)) + ((_1151.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _3935.z) * _3935.z) - 1.0))) + ((_1151.sh[8].xyz * 0.546274006366729736328125) * ((_3935.x * _3935.x) - (_3935.y * _3935.y)));
        float3 _8417 = fast::max(float3(0.0), _8416);
        float3 _9477;
        do
        {
            if (_1151.weather.w <= 0.0)
            {
                _9477 = _8417;
                break;
            }
            _9477 = mix(_8417, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8417, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1151.weather.w));
            break;
        } while(false);
        _9647 = _9473 + ((_9477 * _1151.ibl_strength) * float3(0.3183098733425140380859375));
        _9485 = _9475 * _1151.ibl_strength;
    }
    else
    {
        float3 _3936 = _3931;
        float3 _8458 = mix(_1151.hemi_ground.xyz, _1151.hemi_sky.xyz, float3((_3936.y * 0.5) + 0.5));
        float3 _9466;
        do
        {
            if (_1151.weather.w <= 0.0)
            {
                _9466 = _8458;
                break;
            }
            _9466 = mix(_8458, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8458, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1151.weather.w));
            break;
        } while(false);
        float3 _3937 = _9341;
        float3 _8498 = mix(_1151.hemi_ground.xyz, _1151.hemi_sky.xyz, float3((_3937.y * 0.5) + 0.5));
        float3 _9470;
        do
        {
            if (_1151.weather.w <= 0.0)
            {
                _9470 = _8498;
                break;
            }
            _9470 = mix(_8498, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8498, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1151.weather.w));
            break;
        } while(false);
        _9647 = _9473 + _9470;
        _9485 = _9466;
    }
    float3 _9510;
    do
    {
        if ((_2538.ssr_params.x <= 0.0) || (_2538.depth_wave.z > 0.5))
        {
            _9510 = _9485;
            break;
        }
        float3 _8525 = reflect(-_4019, _9340);
        _8525.y = fast::max(_8525.y, 0.004999999888241291046142578125);
        float3 _8580 = _8525;
        float3 _8581 = fast::normalize(_8580);
        _8525 = _8581;
        float4 _8589 = _2538.ssr_view_proj * float4(in.world_pos, 1.0);
        float4 _8526 = _8589;
        float4 _8597 = _2538.ssr_view_proj * float4(_8581, 0.0);
        float4 _8527 = _8597;
        if (_8526.w <= 0.1500000059604644775390625)
        {
            _9510 = _9485;
            break;
        }
        float _8606 = fast::max(_2538.ssr_params.y, 1.0);
        float _9488;
        if (_8527.w < 0.0)
        {
            _9488 = fast::min(_8606, (0.1500000059604644775390625 - _8526.w) / _8527.w);
        }
        else
        {
            _9488 = _8606;
        }
        float4 _8624 = _8589 + (_8597 * _9488);
        float4 _8529 = _8624;
        float _8627 = 1.0 / _8526.w;
        float _8630 = 1.0 / _8529.w;
        float2 _8637 = ((_8589.xy * _8627) * float2(0.5, -0.5)) + float2(0.5);
        float2 _8644 = ((_8624.xy * _8630) * float2(0.5, -0.5)) + float2(0.5);
        uint _8648 = clamp(uint(_2538.ssr_params.w), 4u, 32u);
        uint _9489;
        float _9496;
        _9496 = 0.0;
        _9489 = 1u;
        float _8664;
        bool _9505;
        float3 _9511;
        for (;;)
        {
            if (_9489 <= _8648)
            {
                float _8659 = float(_9489) / float(_8648);
                _8664 = _8659 * (0.449999988079071044921875 + (0.550000011920928955078125 * _8659));
                float2 _8539 = mix(_8637, _8644, float2(_8664));
                if ((((_8539.x < 0.00200000009499490261077880859375) || (_8539.x > 0.99800002574920654296875)) || (_8539.y < 0.00200000009499490261077880859375)) || (_8539.y > 0.99800002574920654296875))
                {
                    _9511 = _9527;
                    _9505 = false;
                    break;
                }
                bool _9491;
                do
                {
                    float4 _8854 = scene_depth.sample(scene_depth_samp, _8539, level(0.0));
                    float _8855 = _8854.x;
                    if (_8855 == 0.0)
                    {
                        _9491 = false;
                        break;
                    }
                    float3 _8845 = _2538.depth_wave.xyz;
                    float _9490;
                    do
                    {
                        if (_8845.z > 0.5)
                        {
                            _9490 = (_8845.y - _8855) / _8845.x;
                            break;
                        }
                        float _8918 = _8855 + _8845.x;
                        _9490 = _8845.y / ((_8918 == 0.0) ? 1.0 : _8918);
                        break;
                    } while(false);
                    float _8866 = fast::max(mix(_8627, _8630, _8664), 9.9999999747524270787835121154785e-07);
                    float _8867 = 1.0 / _8866;
                    _9491 = ((_8867 >= _9490) && ((_8867 - _9490) <= (_2538.ssr_params.z * (1.0 + (0.0500000007450580596923828125 / _8866))))) && (_9490 > (_9304 - 0.119999997317790985107421875));
                    break;
                } while(false);
                if (!_9491)
                {
                    _9496 = _8664;
                    _9489++;
                    continue;
                }
                float _9493;
                _9493 = _8664;
                float _9805;
                float _9808;
                uint _9492 = 0u;
                float _9494 = _9496;
                for (; _9492 < 5u; _9494 = _9808, _9493 = _9805, _9492++)
                {
                    float _8707 = (_9494 + _9493) * 0.5;
                    bool _9499;
                    do
                    {
                        float4 _8944 = scene_depth.sample(scene_depth_samp, mix(_8637, _8644, float2(_8707)), level(0.0));
                        float _8945 = _8944.x;
                        if (_8945 == 0.0)
                        {
                            _9499 = false;
                            break;
                        }
                        float3 _8935 = _2538.depth_wave.xyz;
                        float _9498;
                        do
                        {
                            if (_8935.z > 0.5)
                            {
                                _9498 = (_8935.y - _8945) / _8935.x;
                                break;
                            }
                            float _9008 = _8945 + _8935.x;
                            _9498 = _8935.y / ((_9008 == 0.0) ? 1.0 : _9008);
                            break;
                        } while(false);
                        float _8956 = fast::max(mix(_8627, _8630, _8707), 9.9999999747524270787835121154785e-07);
                        float _8957 = 1.0 / _8956;
                        _9499 = ((_8957 >= _9498) && ((_8957 - _9498) <= (_2538.ssr_params.z * (1.0 + (0.0500000007450580596923828125 / _8956))))) && (_9498 > (_9304 - 0.119999997317790985107421875));
                        break;
                    } while(false);
                    if (_9499)
                    {
                        _9808 = _9494;
                        _9805 = _8707;
                    }
                    else
                    {
                        _9808 = _8707;
                        _9805 = _9493;
                    }
                }
                float2 _8733 = mix(_8637, _8644, float2(_9493));
                _8539 = _8733;
                float2 _8776 = (_1151.inv_screen * (1.0 + _2538.ssr_rough_blur.w)) * (_2538.ssr_rough_blur.x * fast::max(_4278 - _2538.ssr_rough_blur.y, 0.0));
                _9511 = mix(_9485, fast::clamp(((scene_color.sample(scene_color_samp, _8733, level(0.0)).xyz * 0.5) + (scene_color.sample(scene_color_samp, fast::clamp(_8733 + _8776, float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.25)) + (scene_color.sample(scene_color_samp, fast::clamp(_8733 - _8776, float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.25), float3(0.0), float3(_2538.ssr_rough_blur.z)) * _2538.ssr_tint_edge.xyz, float3(((_2538.ssr_params.x * smoothstep(0.00200000009499490261077880859375, fast::max(0.0030000000260770320892333984375, _2538.ssr_tint_edge.w), fast::min(fast::min(_8539.x, 1.0 - _8539.x), fast::min(_8539.y, 1.0 - _8539.y)))) * (1.0 - smoothstep(0.75, 1.0, _9493))) * fast::clamp(1.0 - smoothstep(0.550000011920928955078125, 0.920000016689300537109375, dot(_8525, _4019)), 0.0, 1.0)));
                _9505 = true;
                break;
            }
            else
            {
                _9511 = _9527;
                _9505 = false;
                break;
            }
        }
        if (_9505)
        {
            _9510 = _9511;
            break;
        }
        _9510 = _9485;
        break;
    } while(false);
    float3 _4450 = exp((float3(2.400000095367431640625, 0.85000002384185791015625, 0.449999988079071044921875) / float3(fast::max(_2538.shallow_clarity.w, 0.0500000007450580596923828125))) * (-(_4038 / sqrt(1.0 - ((1.0 - (_3852.y * _3852.y)) * 0.56277787685394287109375)))));
    float _4465 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_9340, _4019), 0.0, 1.0), 5.0);
    float _4470 = 0.819999992847442626953125 * dot(_4450, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
    float _4471 = 1.0 - _4470;
    float _4483 = (_2538.depth_wave.w > 9.9999997473787516355514526367188e-06) ? fast::clamp(((in.wave_meta.x / _2538.depth_wave.w) * 0.5) + 0.5, 0.0, 1.0) : 0.0;
    float _9644;
    if (_2538.pulse_meta.x > 0u)
    {
        _9644 = fast::max(_4483, _9586);
    }
    else
    {
        _9644 = _4483;
    }
    float _4589 = fast::clamp(0.5 + (1.60000002384185791015625 * (_3859.x + _3861.y)), 0.0, 1.0);
    float _4615 = fast::max((_2538.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_2538.deep_foam.w, 0.0199999995529651641845703125), fast::max(_4038 + ((_2538.depth_wave.w > 9.9999997473787516355514526367188e-06) ? ((0.07999999821186065673828125 * sin((in.world_pos.x * 2.099999904632568359375) + (_2538.ripple.z * 1.39999997615814208984375))) * cos((in.world_pos.z * 1.7999999523162841796875) - (_2538.ripple.z * 1.10000002384185791015625))) : 0.0), 0.0))) * mix(0.550000011920928955078125, 1.4500000476837158203125, _4589)) : 0.0, (_2538.depth_wave.w > 9.9999997473787516355514526367188e-06) ? (smoothstep(0.25, 0.75, fast::max(in.wave_meta.y, _9311) * mix(0.5, 1.2999999523162841796875, _4589)) * 0.85000002384185791015625) : 0.0);
    float _9679;
    if (_2538.pulse_meta.x > 0u)
    {
        _9679 = fast::max(_4615, _9586);
    }
    else
    {
        _9679 = _4615;
    }
    float3 _4632 = mix(((((((mix(_2538.deep_foam.xyz, _2538.shallow_clarity.xyz, _4450) * _9647) + (_2538.shallow_clarity.xyz * _2538.foam_emissive.w)) * _4471) * (0.980000019073486328125 - _4465)) + (((((_2538.shallow_clarity.xyz * _9438) * ((powr(fast::clamp(dot(_4019, -_1151.sun_dir_and_intensity.xyz), 0.0, 1.0), 4.0) * 0.64999997615814208984375) + 0.20000000298023223876953125)) * _9644) * powr(1.0 - fast::clamp(dot(_9340, _4019), 0.0, 1.0), 2.0)) * _4471)) + (_9510 * (0.0199999995529651641845703125 + _4465))) + (_9663 * _2538.ripple.w), _2538.foam_emissive.xyz * _9647, float3(_9679));
    float _4635 = mix(1.0 - (_4470 * (0.980000019073486328125 - _4465)), 1.0, _9679);
    float3 _3963 = _4008;
    float3 _9682;
    do
    {
        float _9042 = fast::clamp(_1151.art_haze_amount.w, 0.0, 1.0);
        if (_9042 > 0.0)
        {
            float _9048 = fast::max(_1163.forward_falloff.w, 0.0);
            float _9054 = fast::clamp((-_3963.y) * _9048, -40.0, 40.0);
            float _9119 = fast::clamp(dot(-_4019, _1151.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _9122 = _9119 * _9119;
            float _9125 = _9122 * _9122;
            _9682 = mix((mix(select(_1151.art_haze_amount.xyz, _1151.fog_color_density.xyz, bool3((_1151.flags & 1u) != 0u)), _1151.art_haze_amount.xyz, float3(_9042)) + (((_1151.sun_color.xyz * fast::min(fast::max(_1151.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_9125 * _9125))) * _4635, _4632, float3(exp(-fast::clamp((((((((_1151.flags & 1u) != 0u) ? fast::max(_1151.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _9042))) + (_9042 * 0.02199999988079071044921875)) * exp(fast::clamp((_1163.right_base.w - _1151.camera_pos.y) * _9048, -40.0, 40.0))) * length(_4008)) * ((abs(_9054) < 0.001000000047497451305389404296875) ? (1.0 - (_9054 * 0.5)) : ((1.0 - exp(-_9054)) / _9054)), 0.0, 60.0))));
            break;
        }
        float3 _9681;
        if (((_1151.flags & 1u) != 0u) && (_1151.fog_color_density.w > 0.0))
        {
            float _9169 = fast::max(_1163.forward_falloff.w, 0.0);
            float _9175 = fast::clamp((-_3963.y) * _9169, -40.0, 40.0);
            _9681 = mix((_1151.fog_color_density.xyz + (((_1151.sun_color.xyz * _1151.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4019, _1151.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _4635, _4632, float3(exp(((-(_1151.fog_color_density.w * exp(fast::clamp((_1163.right_base.w - _1151.camera_pos.y) * _9169, -40.0, 40.0)))) * length(_4008)) * ((abs(_9175) < 0.001000000047497451305389404296875) ? (1.0 - (_9175 * 0.5)) : ((1.0 - exp(-_9175)) / _9175)))));
        }
        else
        {
            _9681 = _4632;
        }
        _9682 = _9681;
        break;
    } while(false);
    out._entryPointOutput = float4(_9682, _4635) * smoothstep(0.0, 0.119999997317790985107421875, _4038);
    return out;
}
