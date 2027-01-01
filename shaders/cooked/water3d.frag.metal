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

constant float3 _9526 = {};
constant float _9912 = {};

constant spvUnsafeArray<float, 4> _289 = spvUnsafeArray<float, 4>({ 14.0, 7.80000019073486328125, 4.30000019073486328125, 2.5 });
constant spvUnsafeArray<float, 4> _307 = spvUnsafeArray<float, 4>({ 0.4199999868869781494140625, 0.2800000011920928955078125, 0.180000007152557373046875, 0.119999997317790985107421875 });
constant spvUnsafeArray<float, 4> _322 = spvUnsafeArray<float, 4>({ 0.2199999988079071044921875, 0.20000000298023223876953125, 0.1599999964237213134765625, 0.14000000059604644775390625 });
constant spvUnsafeArray<float2, 4> _348 = spvUnsafeArray<float2, 4>({ float2(0.865999996662139892578125, 0.5), float2(-0.55470001697540283203125, 0.832099974155426025390625), float2(0.274699985980987548828125, -0.961499989032745361328125), float2(-0.919099986553192138671875, -0.3939000070095062255859375) });
constant spvUnsafeArray<float2, 4> _890 = spvUnsafeArray<float2, 4>({ float2(2.4500000476837158203125, 7.5799999237060546875), float2(-3.11999988555908203125, 12.3999996185302734375), float2(6.849999904632568359375, 17.8999996185302734375), float2(-9.1499996185302734375, 34.799999237060546875) });
constant spvUnsafeArray<float, 4> _919 = spvUnsafeArray<float, 4>({ 1.9700000286102294921875, -2.7400000095367431640625, 3.6400001049041748046875, -4.0100002288818359375 });
constant spvUnsafeArray<float, 4> _938 = spvUnsafeArray<float, 4>({ 0.04500000178813934326171875, 0.0320000015199184417724609375, 0.0199999995529651641845703125, 0.010999999940395355224609375 });

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 world_pos [[user(locn0)]];
    float3 wave_meta [[user(locn1)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant WaterFragUniform& _2539 [[buffer(0)]], constant PbrSceneUniform& _1151 [[buffer(1)]], constant CascadeUniform& _1163 [[buffer(2)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> ripple_tex [[texture(1)]], texturecube<float> env_tex [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texture2d<float> scene_color [[texture(5)]], sampler scene_depth_samp [[sampler(0)]], sampler ripple_samp [[sampler(1)]], sampler env_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler scene_color_samp [[sampler(5)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _3976 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _1151.inv_screen), level(0.0));
    float _3977 = _3976.x;
    bool _4658 = (_2539.depth_wave.z > 0.5) ? (_3977 == 1.0) : (_3977 == 0.0);
    float3 _3846 = _2539.depth_wave.xyz;
    float _9302;
    do
    {
        if (_3846.z > 0.5)
        {
            _9302 = (_3846.y - _3977) / _3846.x;
            break;
        }
        float _4680 = _3977 + _3846.x;
        _9302 = _3846.y / ((_4680 == 0.0) ? 1.0 : _4680);
        break;
    } while(false);
    float3 _3849 = _2539.depth_wave.xyz;
    float _9303;
    do
    {
        if (_3849.z > 0.5)
        {
            _9303 = (_3849.y - gl_FragCoord.z) / _3849.x;
            break;
        }
        float _4711 = gl_FragCoord.z + _3849.x;
        _9303 = _3849.y / ((_4711 == 0.0) ? 1.0 : _4711);
        break;
    } while(false);
    if ((!_4658) && (_9302 < (_9303 - 9.9999997473787516355514526367188e-05)))
    {
        discard_fragment();
    }
    float3 _4007 = _1151.camera_pos.xyz - in.world_pos;
    float3 _4018 = select(fast::normalize(_4007), -_1163.forward_falloff.xyz, bool3(_2539.depth_wave.z > 0.5));
    float3 _3851 = _4018;
    float _4037 = _4658 ? 1000000.0 : ((fast::max(_9302 - _9303, 0.0) / fast::max(dot(-_4018, _1163.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_3851.y));
    float2 _4066 = in.world_pos.xz * _2539.ripple.x;
    float2 _3857 = _4066;
    float3 _3858 = (ripple_tex.sample(ripple_samp, (_4066 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_2539.ripple.z * _2539.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _3860 = (ripple_tex.sample(ripple_samp, ((float2((_3857.x * 0.800000011920928955078125) - (_3857.y * 0.60000002384185791015625), (_3857.x * 0.60000002384185791015625) + (_3857.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_2539.ripple.z * _2539.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float _9310;
    float3 _9311;
    do
    {
        if (_2539.depth_wave.w <= 9.9999997473787516355514526367188e-06)
        {
            _9311 = float3(0.0, 1.0, 0.0);
            _9310 = 0.0;
            break;
        }
        float3 _9305;
        float3 _9306;
        float _9307;
        float _9308;
        float _9309;
        _9309 = 0.0;
        _9308 = 1.0;
        _9307 = 1.0;
        _9306 = float3(1.0, 0.0, 0.0);
        _9305 = float3(0.0, 0.0, 1.0);
        float3 _4865;
        float3 _4888;
        float _4897;
        float _4906;
        float _4915;
        for (int _9304 = 0; _9304 < 4; _9309 = _4915, _9308 = _4906, _9307 = _4897, _9306 = _4865, _9305 = _4888, _9304++)
        {
            float _4766 = 6.283185482025146484375 / _289[_9304];
            float _4777 = _4766 * (_2539.depth_wave.w * _307[_9304]);
            float2 _4739 = _348[_9304];
            float _4799 = (_4766 * dot(_348[_9304], in.world_pos.xz)) + ((sqrt(1.5613100528717041015625 * _289[_9304]) * _4766) * _2539.ripple.z);
            float _4839 = (fast::min(_322[_9304], 0.85000002384185791015625 / fast::max(_4777 * 4.0, 9.9999997473787516355514526367188e-05)) * _4777) * sin(_4799);
            float _4842 = _4777 * cos(_4799);
            _4865 = _9306 + float3(((-_4739.x) * _4739.x) * _4839, _4739.x * _4842, ((-_4739.x) * _4739.y) * _4839);
            _4888 = _9305 + float3(((-_4739.x) * _4739.y) * _4839, _4739.y * _4842, ((-_4739.y) * _4739.y) * _4839);
            _4897 = _9307 - ((_4739.x * _4739.x) * _4839);
            _4906 = _9308 - ((_4739.y * _4739.y) * _4839);
            _4915 = _9309 - ((_4739.x * _4739.y) * _4839);
        }
        _9311 = fast::normalize(cross(_9305, _9306));
        _9310 = fast::clamp(1.0 - ((_9307 * _9308) - (_9309 * _9309)), 0.0, 1.0);
        break;
    } while(false);
    float3 _9290 = _9311;
    float2 _3867 = (float2(_3858.x, -_3858.y) + float2((_3860.x * 0.800000011920928955078125) - (_3860.y * 0.60000002384185791015625), -((_3860.x * 0.60000002384185791015625) + (_3860.y * 0.800000011920928955078125)))) + (float2(_9290.x, _9290.z) / float2(fast::max(_9290.y, 0.25)));
    float3 _4149 = dfdx(in.world_pos);
    float3 _4151 = dfdy(in.world_pos);
    float _9585;
    if (_2539.pulse_meta.x > 0u)
    {
        uint4 _3874 = _2539.pulse_meta;
        spvUnsafeArray<float4, 8> _3875;
        _3875[0] = _2539.pulse_pos_amp[0u];
        _3875[1] = _2539.pulse_pos_amp[1u];
        _3875[2] = _2539.pulse_pos_amp[2u];
        _3875[3] = _2539.pulse_pos_amp[3u];
        _3875[4] = _2539.pulse_pos_amp[4u];
        _3875[5] = _2539.pulse_pos_amp[5u];
        _3875[6] = _2539.pulse_pos_amp[6u];
        _3875[7] = _2539.pulse_pos_amp[7u];
        spvUnsafeArray<float4, 8> _3876;
        _3876[0] = _2539.pulse_phase_decay[0u];
        _3876[1] = _2539.pulse_phase_decay[1u];
        _3876[2] = _2539.pulse_phase_decay[2u];
        _3876[3] = _2539.pulse_phase_decay[3u];
        _3876[4] = _2539.pulse_phase_decay[4u];
        _3876[5] = _2539.pulse_phase_decay[5u];
        _3876[6] = _2539.pulse_phase_decay[6u];
        _3876[7] = _2539.pulse_phase_decay[7u];
        float _9329;
        float2 _9330;
        do
        {
            if (_3874.x == 0u)
            {
                _9330 = float2(0.0);
                _9329 = 0.0;
                break;
            }
            uint _4991 = min(_3874.x, 8u);
            float _9314;
            float2 _9315;
            _9315 = float2(0.0);
            _9314 = 0.0;
            float _5043;
            float2 _9787;
            for (uint _9313 = 0u; _9313 < _4991; _9315 = _9787, _9314 = _5043, _9313++)
            {
                bool _5003 = ((_3874.y >> _9313) & 1u) != 0u;
                float4 _4947 = _3875[_9313];
                float4 _4948 = _3876[_9313];
                float2 _5013 = in.world_pos.xz - _3875[_9313].xy;
                float _5015 = length(_5013);
                float2 _9317;
                do
                {
                    float _5145 = fast::clamp(_4947.z, 0.0, 0.5);
                    float _5147 = fast::clamp(_4947.w, 0.20000000298023223876953125, 30.0);
                    float _5149 = fast::clamp(_4948.y, 0.100000001490116119384765625, 20.0);
                    float _5151 = fast::clamp(_4948.z, 0.25, 100.0);
                    if ((_5145 <= 9.9999999747524270787835121154785e-07) || (_5015 >= _5151))
                    {
                        _9317 = float2(0.0);
                        break;
                    }
                    if (!_5003)
                    {
                        float _5167 = _4948.x - (_5015 / _5149);
                        if ((_5167 <= 0.0) || (_5167 >= 2.4500000476837158203125))
                        {
                            _9317 = float2(0.0);
                            break;
                        }
                        float _5189 = (smoothstep(0.0, 0.2199999988079071044921875, _5167) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _5167))) * (1.0 - smoothstep(_5151 * 0.699999988079071044921875, _5151, _5015));
                        float _5199 = _5167 * (((6.283185482025146484375 * _5149) / _5147) + (0.64999997615814208984375 * _5167));
                        float _5220 = fast::clamp(sin(_5199 + 0.119999997317790985107421875), 0.0, 1.0);
                        float _5223 = _5220 * _5220;
                        _9317 = float2(((_5145 * _5189) * (sin(_5199) + (0.180000007152557373046875 * sin((2.0 * _5199) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _5015)), ((_5223 * _5223) * _5223) * _5189);
                        break;
                    }
                    float _5235 = 6.283185482025146484375 / _5147;
                    float _5248 = (1.0 - smoothstep(_5151 * 0.07999999821186065673828125, _5151, _5015)) / (1.0 + (0.1500000059604644775390625 * _5015));
                    float _5257 = (_5235 * _5015) - ((_5235 * _5149) * (_2539.ripple.z + _4948.x));
                    float _5267 = fast::clamp(sin(_5257 + 0.119999997317790985107421875), 0.0, 1.0);
                    float _5270 = _5267 * _5267;
                    _9317 = float2((_5145 * _5248) * sin(_5257), (_5270 * _5270) * _5248);
                    break;
                } while(false);
                float2 _4951 = _9317;
                _5043 = _9314 + (_4951.y * _4948.w);
                if (((_5015 > 9.9999997473787516355514526367188e-05) && (_4947.z > 9.9999999747524270787835121154785e-07)) && (_5015 < fast::clamp(_4948.z, 0.25, 100.0)))
                {
                    float _5060 = fast::max(_5015 - 0.014999999664723873138427734375, 0.0);
                    float _5062 = _5015 + 0.014999999664723873138427734375;
                    float2 _9320;
                    do
                    {
                        float _5303 = fast::clamp(_4947.z, 0.0, 0.5);
                        float _5305 = fast::clamp(_4947.w, 0.20000000298023223876953125, 30.0);
                        float _5307 = fast::clamp(_4948.y, 0.100000001490116119384765625, 20.0);
                        float _5309 = fast::clamp(_4948.z, 0.25, 100.0);
                        if ((_5303 <= 9.9999999747524270787835121154785e-07) || (_5062 >= _5309))
                        {
                            _9320 = float2(0.0);
                            break;
                        }
                        if (!_5003)
                        {
                            float _5325 = _4948.x - (_5062 / _5307);
                            if ((_5325 <= 0.0) || (_5325 >= 2.4500000476837158203125))
                            {
                                _9320 = float2(0.0);
                                break;
                            }
                            float _5357 = _5325 * (((6.283185482025146484375 * _5307) / _5305) + (0.64999997615814208984375 * _5325));
                            _9320 = float2(((_5303 * ((smoothstep(0.0, 0.2199999988079071044921875, _5325) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _5325))) * (1.0 - smoothstep(_5309 * 0.699999988079071044921875, _5309, _5062)))) * (sin(_5357) + (0.180000007152557373046875 * sin((2.0 * _5357) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _5062)), _9912);
                            break;
                        }
                        float _5393 = 6.283185482025146484375 / _5305;
                        _9320 = float2((_5303 * ((1.0 - smoothstep(_5309 * 0.07999999821186065673828125, _5309, _5062)) / (1.0 + (0.1500000059604644775390625 * _5062)))) * sin((_5393 * _5062) - ((_5393 * _5307) * (_2539.ripple.z + _4948.x))), _9912);
                        break;
                    } while(false);
                    float2 _9321;
                    do
                    {
                        float _5461 = fast::clamp(_4947.z, 0.0, 0.5);
                        float _5463 = fast::clamp(_4947.w, 0.20000000298023223876953125, 30.0);
                        float _5465 = fast::clamp(_4948.y, 0.100000001490116119384765625, 20.0);
                        float _5467 = fast::clamp(_4948.z, 0.25, 100.0);
                        if ((_5461 <= 9.9999999747524270787835121154785e-07) || (_5060 >= _5467))
                        {
                            _9321 = float2(0.0);
                            break;
                        }
                        if (!_5003)
                        {
                            float _5483 = _4948.x - (_5060 / _5465);
                            if ((_5483 <= 0.0) || (_5483 >= 2.4500000476837158203125))
                            {
                                _9321 = float2(0.0);
                                break;
                            }
                            float _5515 = _5483 * (((6.283185482025146484375 * _5465) / _5463) + (0.64999997615814208984375 * _5483));
                            _9321 = float2(((_5461 * ((smoothstep(0.0, 0.2199999988079071044921875, _5483) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _5483))) * (1.0 - smoothstep(_5467 * 0.699999988079071044921875, _5467, _5060)))) * (sin(_5515) + (0.180000007152557373046875 * sin((2.0 * _5515) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _5060)), _9912);
                            break;
                        }
                        float _5551 = 6.283185482025146484375 / _5463;
                        _9321 = float2((_5461 * ((1.0 - smoothstep(_5467 * 0.07999999821186065673828125, _5467, _5060)) / (1.0 + (0.1500000059604644775390625 * _5060)))) * sin((_5551 * _5060) - ((_5551 * _5465) * (_2539.ripple.z + _4948.x))), _9912);
                        break;
                    } while(false);
                    _9787 = _9315 + ((_5013 / float2(_5015)) * ((_9320.x - _9321.x) / ((_5015 + 0.014999999664723873138427734375) - _5060)));
                }
                else
                {
                    _9787 = _9315;
                }
            }
            _9330 = _9315;
            _9329 = fast::clamp(_9314, 0.0, 1.0);
            break;
        } while(false);
        _3867 -= _9330;
        _9585 = fast::max(_9329, in.wave_meta.z);
    }
    else
    {
        _9585 = 0.0;
    }
    float _4215 = fast::max(length(_4149.xz), length(_4151.xz));
    float4 _3880 = _2539.wavelet_params;
    float2 _9334;
    do
    {
        if (_3880.x <= 9.9999997473787516355514526367188e-06)
        {
            _9334 = float2(0.0);
            break;
        }
        float2 _9333;
        _9333 = float2(0.0);
        float2 _5658;
        for (int _9332 = 0; _9332 < 4; _9333 = _5658, _9332++)
        {
            float2 _5626 = _890[_9332] * fast::max(_3880.y, 0.100000001490116119384765625);
            _5658 = _9333 - ((_5626 * cos(dot(_5626, in.world_pos.xz) + ((_919[_9332] * _3880.z) * _2539.ripple.z))) * (_938[_9332] * (1.0 - smoothstep(0.180000007152557373046875, 0.62000000476837158203125, (length(_5626) * _4215) * 0.15915493667125701904296875))));
        }
        _9334 = _9333 * _3880.x;
        break;
    } while(false);
    _3867 += _9334;
    if (_1151.weather.y > 0.0)
    {
        float2 _9338;
        do
        {
            float _5696 = _1151.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_4149), length(_4151))));
            if (_5696 <= 0.0)
            {
                _9338 = float2(0.0);
                break;
            }
            float2 _5705 = in.world_pos.xz * 1.35000002384185791015625;
            float4 _5674 = fast::clamp(float4(_1151.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
            float3 _5843 = fract(floor(_5705).xyx * 0.103100001811981201171875);
            float3 _5837 = _5843 + float3(dot(_5843, _5843.yzx + float3(33.3300018310546875)));
            float _5861 = fract((_5837.x + _5837.y) * _5837.z);
            float2 _5800 = (fract(_5705) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5861) - float2(0.5)) * 0.180000007152557373046875);
            float _5802 = length(_5800);
            float _5806 = fract((_1151.sun_color.w * 1.5499999523162841796875) + _5861);
            float _5810 = _5802 - (0.310000002384185791015625 * _5806);
            float _5815 = fast::clamp(1.0 - (abs(_5810) * 10.5263156890869140625), 0.0, 1.0);
            float2 _5836 = _5800 * (((_5674.x * (((smoothstep(0.0, 0.07999999821186065673828125, _5806) * (1.0 - _5806)) * _5815) * _5815)) * sin(_5810 * 84.0)) / fast::max(_5802, 0.001000000047497451305389404296875));
            float2 _9335;
            if (_5674.y > 0.0)
            {
                float2 _5725 = (_5705 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                float3 _5932 = fract(floor(_5725).xyx * 0.103100001811981201171875);
                float3 _5926 = _5932 + float3(dot(_5932, _5932.yzx + float3(33.3300018310546875)));
                float _5950 = fract((_5926.x + _5926.y) * _5926.z);
                float2 _5889 = (fract(_5725) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5950) - float2(0.5)) * 0.180000007152557373046875);
                float _5891 = length(_5889);
                float _5895 = fract(((_1151.sun_color.w * 1.4414999485015869140625) + 0.25) + _5950);
                float _5899 = _5891 - (0.310000002384185791015625 * _5895);
                float _5904 = fast::clamp(1.0 - (abs(_5899) * 10.5263156890869140625), 0.0, 1.0);
                _9335 = _5836 + (_5889 * (((_5674.y * (((smoothstep(0.0, 0.07999999821186065673828125, _5895) * (1.0 - _5895)) * _5904) * _5904)) * sin(_5899 * 84.0)) / fast::max(_5891, 0.001000000047497451305389404296875)));
            }
            else
            {
                _9335 = _5836;
            }
            float2 _9336;
            if (_5674.z > 0.0)
            {
                float2 _5741 = (_5705 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                float3 _6021 = fract(floor(_5741).xyx * 0.103100001811981201171875);
                float3 _6015 = _6021 + float3(dot(_6021, _6021.yzx + float3(33.3300018310546875)));
                float _6039 = fract((_6015.x + _6015.y) * _6015.z);
                float2 _5978 = (fract(_5741) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6039) - float2(0.5)) * 0.180000007152557373046875);
                float _5980 = length(_5978);
                float _5984 = fract(((_1151.sun_color.w * 1.65850007534027099609375) + 0.5) + _6039);
                float _5988 = _5980 - (0.310000002384185791015625 * _5984);
                float _5993 = fast::clamp(1.0 - (abs(_5988) * 10.5263156890869140625), 0.0, 1.0);
                _9336 = _9335 + (_5978 * (((_5674.z * (((smoothstep(0.0, 0.07999999821186065673828125, _5984) * (1.0 - _5984)) * _5993) * _5993)) * sin(_5988 * 84.0)) / fast::max(_5980, 0.001000000047497451305389404296875)));
            }
            else
            {
                _9336 = _9335;
            }
            float2 _9337;
            if (_5674.w > 0.0)
            {
                float2 _5757 = (_5705 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                float3 _6110 = fract(floor(_5757).xyx * 0.103100001811981201171875);
                float3 _6104 = _6110 + float3(dot(_6110, _6110.yzx + float3(33.3300018310546875)));
                float _6128 = fract((_6104.x + _6104.y) * _6104.z);
                float2 _6067 = (fract(_5757) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6128) - float2(0.5)) * 0.180000007152557373046875);
                float _6069 = length(_6067);
                float _6073 = fract(((_1151.sun_color.w * 1.3329999446868896484375) + 0.75) + _6128);
                float _6077 = _6069 - (0.310000002384185791015625 * _6073);
                float _6082 = fast::clamp(1.0 - (abs(_6077) * 10.5263156890869140625), 0.0, 1.0);
                _9337 = _9336 + (_6067 * (((_5674.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6073) * (1.0 - _6073)) * _6082) * _6082)) * sin(_6077 * 84.0)) / fast::max(_6069, 0.001000000047497451305389404296875)));
            }
            else
            {
                _9337 = _9336;
            }
            _9338 = _9337 * (0.3400000035762786865234375 * _5696);
            break;
        } while(false);
        _3867 += _9338;
    }
    float3 _4251 = fast::normalize(float3(_3867.x, fast::max(_3858.z * _3860.z, 0.20000000298023223876953125), _3867.y));
    float3 _9339;
    float3 _9340;
    if (_3851.y < 0.0)
    {
        _9340 = float3(-0.0, -1.0, -0.0);
        _9339 = -_4251;
    }
    else
    {
        _9340 = float3(0.0, 1.0, 0.0);
        _9339 = _4251;
    }
    float3 _4262 = dfdx(_9339);
    float3 _4264 = dfdy(_9339);
    float _4277 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_4262, _4262) + dot(_4264, _4264)), 0.180000007152557373046875), 0.0, 1.0)));
    float _6134 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _4289 = _1151.sun_color.xyz * _1151.sun_dir_and_intensity.w;
    float3 _9437;
    if ((_1151.flags & 2u) != 0u)
    {
        float _9391;
        do
        {
            float _6178 = dot(in.world_pos - _1151.camera_pos.xyz, _1163.forward_falloff.xyz);
            if (_6178 >= _1163.splits.w)
            {
                _9391 = 1.0;
                break;
            }
            int _6199 = (_6178 > _1163.splits.z) ? 3 : ((_6178 > _1163.splits.y) ? 2 : int(_6178 > _1163.splits.x));
            float4x4 _6150 = transpose(_1163.cascade_vp[_6199]);
            float _9359;
            do
            {
                float _6296 = (_6199 < 0) ? _1151.shadow_texel_bias.z : _1151.shadow_texel_bias.x;
                float _9341;
                if (_6199 < 0)
                {
                    float _6308 = fast::max(_1151.lamp_dir_outer[_1151.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _9341 = (((fast::max(0.0, (_1163.cascade_vp[_6199] * float4(in.world_pos, 1.0)).w) * _6296) * 2.0) * sqrt(fast::clamp(1.0 - (_6308 * _6308), 0.0, 1.0))) / _6308;
                }
                else
                {
                    _9341 = _1163.world_texel[max(0, _6199)];
                }
                float4 _6355 = _1163.cascade_vp[_6199] * float4(in.world_pos + (_9340 * ((_9341 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9340, _1151.sun_dir_and_intensity.xyz) * dot(_9340, _1151.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _6258 = _6355;
                if (_6258.w <= 0.0)
                {
                    _9359 = 1.0;
                    break;
                }
                float3 _6366 = _6355.xyz / float3(_6258.w);
                float3 _6259 = _6366;
                float2 _6371 = (_6366.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_6371 < float2(0.0)) || any(_6371 > float2(1.0))) || (_6259.z < 0.0)) || (_6259.z > 1.0))
                {
                    _9359 = 1.0;
                    break;
                }
                float4 _6395 = _1163.cascade_vp[_6199] * float4(_4149, 0.0);
                float4 _6261 = _6395;
                float4 _6402 = _1163.cascade_vp[_6199] * float4(_4151, 0.0);
                float4 _6262 = _6402;
                float3 _6263 = (_6395.xyz - (_6366 * _6261.w)) * float3(0.5, -0.5, 1.0);
                float3 _6264 = (_6402.xyz - (_6366 * _6262.w)) * float3(0.5, -0.5, 1.0);
                float _6429 = (_6263.x * _6264.y) - (_6263.y * _6264.x);
                float2 _6461 = select(fast::clamp(float2((_6263.z * _6264.y) - (_6263.y * _6264.z), (_6263.x * _6264.z) - (_6263.z * _6264.x)) / float2(_6429), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6429) < 9.9999999600419720025001879548654e-13));
                float _6478 = (_6259.z - ((_6199 < 0) ? _1151.shadow_texel_bias.w : _1151.shadow_texel_bias.y)) - dot(abs(_6461), float2(_6296) * 0.550000011920928955078125);
                float _9348;
                if ((_1163.up_pcss.w > 0.0) && (_6199 <= 0))
                {
                    float _9343;
                    float _9344;
                    _9344 = 0.0;
                    _9343 = 0.0;
                    float _9791;
                    float _9792;
                    for (int _9342 = 0; _9342 < 16; _9344 = _9792, _9343 = _9791, _9342++)
                    {
                        float _6607 = (float(_9342) * 2.3999631404876708984375) + _6134;
                        float2 _6496 = (float2(cos(_6607), sin(_6607)) * sqrt((float(_9342) + 0.5) * 0.0625)) * (6.0 * _6296);
                        float2 _6499 = _6371 + _6496;
                        float _9354;
                        do
                        {
                            if (_6199 < 0)
                            {
                                _9354 = spot_depth.sample(spot_samp, _6499, level(0.0)).x;
                                break;
                            }
                            float3 _6642 = float3(_6499, float(_6199));
                            _9354 = sun_depth.sample(sun_samp, _6642.xy, uint(rint(_6642.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_9354 < (_6478 + dot(_6461, _6496)))
                        {
                            _9792 = _9344 + ((_6199 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9354 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _1151.lamp_pos_radius[min(5u, _1151.shadow_lamp)].w)))))) : _9354);
                            _9791 = _9343 + 1.0;
                        }
                        else
                        {
                            _9792 = _9344;
                            _9791 = _9343;
                        }
                    }
                    float _9349;
                    if (_9343 > 0.0)
                    {
                        float _6541 = _9344 / _9343;
                        _9349 = fast::clamp(0.800000011920928955078125 + (((_6199 < 0) ? ((_6258.w - _6541) / fast::max(_6541, 0.1500000059604644775390625)) : ((_6259.z - _6541) / length(_6150[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _9349 = 1.7000000476837158203125;
                    }
                    _9348 = _9349;
                }
                else
                {
                    _9348 = 1.7000000476837158203125;
                }
                float _9346;
                _9346 = 0.0;
                float _6591;
                for (int _9345 = 0; _9345 < 16; _9346 = _6591, _9345++)
                {
                    float _6654 = (float(_9345) * 2.3999631404876708984375) + _6134;
                    float2 _6578 = (float2(cos(_6654), sin(_6654)) * sqrt((float(_9345) + 0.5) * 0.0625)) * (_6296 * _9348);
                    float2 _6586 = _6371 + _6578;
                    float _9351;
                    do
                    {
                        if (_6199 < 0)
                        {
                            _9351 = spot_depth.sample(spot_samp, _6586, level(0.0)).x;
                            break;
                        }
                        float3 _6689 = float3(_6586, float(_6199));
                        _9351 = sun_depth.sample(sun_samp, _6689.xy, uint(rint(_6689.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _6591 = _9346 + step(_6478 + dot(_6461, _6578), _9351);
                }
                _9359 = _9346 * 0.0625;
                break;
            } while(false);
            float _6222 = smoothstep(_1163.splits[_6199] * 0.89999997615814208984375, _1163.splits[_6199], _6178);
            float _9390;
            if (_6222 > 0.0)
            {
                float _9389;
                if (_6199 < 3)
                {
                    int _6230 = _6199 + 1;
                    int _6232 = _6199 + 1;
                    float4x4 _6160 = transpose(_1163.cascade_vp[_6232]);
                    float _9378;
                    do
                    {
                        float _6739 = (_6230 < 0) ? _1151.shadow_texel_bias.z : _1151.shadow_texel_bias.x;
                        float _9360;
                        if (_6230 < 0)
                        {
                            float _6751 = fast::max(_1151.lamp_dir_outer[_1151.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _9360 = (((fast::max(0.0, (_1163.cascade_vp[_6232] * float4(in.world_pos, 1.0)).w) * _6739) * 2.0) * sqrt(fast::clamp(1.0 - (_6751 * _6751), 0.0, 1.0))) / _6751;
                        }
                        else
                        {
                            _9360 = _1163.world_texel[max(0, _6230)];
                        }
                        float4 _6798 = _1163.cascade_vp[_6232] * float4(in.world_pos + (_9340 * ((_9360 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9340, _1151.sun_dir_and_intensity.xyz) * dot(_9340, _1151.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _6701 = _6798;
                        if (_6701.w <= 0.0)
                        {
                            _9378 = 1.0;
                            break;
                        }
                        float3 _6809 = _6798.xyz / float3(_6701.w);
                        float3 _6702 = _6809;
                        float2 _6814 = (_6809.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_6814 < float2(0.0)) || any(_6814 > float2(1.0))) || (_6702.z < 0.0)) || (_6702.z > 1.0))
                        {
                            _9378 = 1.0;
                            break;
                        }
                        float4 _6838 = _1163.cascade_vp[_6232] * float4(_4149, 0.0);
                        float4 _6704 = _6838;
                        float4 _6845 = _1163.cascade_vp[_6232] * float4(_4151, 0.0);
                        float4 _6705 = _6845;
                        float3 _6706 = (_6838.xyz - (_6809 * _6704.w)) * float3(0.5, -0.5, 1.0);
                        float3 _6707 = (_6845.xyz - (_6809 * _6705.w)) * float3(0.5, -0.5, 1.0);
                        float _6872 = (_6706.x * _6707.y) - (_6706.y * _6707.x);
                        float2 _6904 = select(fast::clamp(float2((_6706.z * _6707.y) - (_6706.y * _6707.z), (_6706.x * _6707.z) - (_6706.z * _6707.x)) / float2(_6872), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6872) < 9.9999999600419720025001879548654e-13));
                        float _6921 = (_6702.z - ((_6230 < 0) ? _1151.shadow_texel_bias.w : _1151.shadow_texel_bias.y)) - dot(abs(_6904), float2(_6739) * 0.550000011920928955078125);
                        float _9367;
                        if ((_1163.up_pcss.w > 0.0) && (_6230 <= 0))
                        {
                            float _9362;
                            float _9363;
                            _9363 = 0.0;
                            _9362 = 0.0;
                            float _9796;
                            float _9797;
                            for (int _9361 = 0; _9361 < 16; _9363 = _9797, _9362 = _9796, _9361++)
                            {
                                float _7050 = (float(_9361) * 2.3999631404876708984375) + _6134;
                                float2 _6939 = (float2(cos(_7050), sin(_7050)) * sqrt((float(_9361) + 0.5) * 0.0625)) * (6.0 * _6739);
                                float2 _6942 = _6814 + _6939;
                                float _9373;
                                do
                                {
                                    if (_6230 < 0)
                                    {
                                        _9373 = spot_depth.sample(spot_samp, _6942, level(0.0)).x;
                                        break;
                                    }
                                    float3 _7085 = float3(_6942, float(_6230));
                                    _9373 = sun_depth.sample(sun_samp, _7085.xy, uint(rint(_7085.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_9373 < (_6921 + dot(_6904, _6939)))
                                {
                                    _9797 = _9363 + ((_6230 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9373 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _1151.lamp_pos_radius[min(5u, _1151.shadow_lamp)].w)))))) : _9373);
                                    _9796 = _9362 + 1.0;
                                }
                                else
                                {
                                    _9797 = _9363;
                                    _9796 = _9362;
                                }
                            }
                            float _9368;
                            if (_9362 > 0.0)
                            {
                                float _6984 = _9363 / _9362;
                                _9368 = fast::clamp(0.800000011920928955078125 + (((_6230 < 0) ? ((_6701.w - _6984) / fast::max(_6984, 0.1500000059604644775390625)) : ((_6702.z - _6984) / length(_6160[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _9368 = 1.7000000476837158203125;
                            }
                            _9367 = _9368;
                        }
                        else
                        {
                            _9367 = 1.7000000476837158203125;
                        }
                        float _9365;
                        _9365 = 0.0;
                        float _7034;
                        for (int _9364 = 0; _9364 < 16; _9365 = _7034, _9364++)
                        {
                            float _7097 = (float(_9364) * 2.3999631404876708984375) + _6134;
                            float2 _7021 = (float2(cos(_7097), sin(_7097)) * sqrt((float(_9364) + 0.5) * 0.0625)) * (_6739 * _9367);
                            float2 _7029 = _6814 + _7021;
                            float _9370;
                            do
                            {
                                if (_6230 < 0)
                                {
                                    _9370 = spot_depth.sample(spot_samp, _7029, level(0.0)).x;
                                    break;
                                }
                                float3 _7132 = float3(_7029, float(_6230));
                                _9370 = sun_depth.sample(sun_samp, _7132.xy, uint(rint(_7132.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _7034 = _9365 + step(_6921 + dot(_6904, _7021), _9370);
                        }
                        _9378 = _9365 * 0.0625;
                        break;
                    } while(false);
                    _9389 = _9378;
                }
                else
                {
                    _9389 = 1.0;
                }
                _9390 = mix(_9359, _9389, _6222);
            }
            else
            {
                _9390 = _9359;
            }
            _9391 = _9390;
            break;
        } while(false);
        _9437 = _4289 * _9391;
    }
    else
    {
        _9437 = _4289;
    }
    float _7162 = fast::clamp(dot(_9339, _1151.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _7166 = fast::max(dot(_9339, _4018), 9.9999997473787516355514526367188e-05);
    float3 _7179 = (_4018 + _1151.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4018 + _1151.sun_dir_and_intensity.xyz, _4018 + _1151.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _7183 = fast::clamp(dot(_9339, _7179), 0.0, 1.0);
    float _7186 = _4277 * _4277;
    float _7189 = _7186 * _7186;
    float _7199 = (1.0 - (_7183 * _7183)) + ((_7183 * _7183) * _7189);
    float3 _4310 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_4018, _7179), 0.0, 1.0), 5.0))) * ((_7189 / ((3.1415927410125732421875 * _7199) * _7199)) * (0.5 / fast::max((_7162 * sqrt(((_7166 * _7166) * (1.0 - _7189)) + _7189)) + (_7166 * sqrt(((_7162 * _7162) * (1.0 - _7189)) + _7189)), 9.9999999747524270787835121154785e-07)))) * _7162) * _9437;
    float3 _4318 = (_9437 * fast::clamp(dot(_9340, _1151.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _9472;
    float3 _9662;
    if ((_1151.flags & 8u) != 0u)
    {
        float3 _9473;
        float3 _9663;
        _9663 = _4310;
        _9473 = _4318;
        float3 _4376;
        float3 _4381;
        for (uint _9461 = 0u; _9461 < min(6u, _1151.lamp_count); _9663 = _4376, _9473 = _4381, _9461++)
        {
            float3 _7441 = _1151.lamp_pos_radius[_9461].xyz - in.world_pos;
            float _7445 = fast::max(dot(_7441, _7441), 9.9999999747524270787835121154785e-07);
            float3 _7449 = _7441 * rsqrt(_7445);
            float _7458 = _7445 / fast::max(_1151.lamp_pos_radius[_9461].w * _1151.lamp_pos_radius[_9461].w, 9.9999999747524270787835121154785e-07);
            float _7463 = fast::clamp(1.0 - (_7458 * _7458), 0.0, 1.0);
            float _7469 = (_7463 * _7463) / fast::max(_7445, 0.00999999977648258209228515625);
            float _9712;
            if (_1151.lamp_inner_spot[_9461].y > 0.5)
            {
                float _7495 = _7469 * smoothstep(_1151.lamp_dir_outer[_9461].w, fast::max(_1151.lamp_dir_outer[_9461].w + 9.9999997473787516355514526367188e-06, _1151.lamp_inner_spot[_9461].x), dot(-_7449, _1151.lamp_dir_outer[_9461].xyz));
                float _9713;
                if (_9461 == _1151.shadow_lamp)
                {
                    float _9702;
                    do
                    {
                        float _7585 = fast::max(_1151.lamp_dir_outer[_1151.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _7632 = _1151.spot_light_vp * float4(in.world_pos + (_9340 * ((((((fast::max(0.0, (_1151.spot_light_vp * float4(in.world_pos, 1.0)).w) * _1151.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_7585 * _7585), 0.0, 1.0))) / _7585) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9340, _7449) * dot(_9340, _7449)), 0.0, 1.0)))), 1.0);
                        float4 _7535 = _7632;
                        if (_7535.w <= 0.0)
                        {
                            _9702 = 1.0;
                            break;
                        }
                        float3 _7643 = _7632.xyz / float3(_7535.w);
                        float3 _7536 = _7643;
                        float2 _7648 = (_7643.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7648 < float2(0.0)) || any(_7648 > float2(1.0))) || (_7536.z < 0.0)) || (_7536.z > 1.0))
                        {
                            _9702 = 1.0;
                            break;
                        }
                        float4 _7672 = _1151.spot_light_vp * float4(_4149, 0.0);
                        float4 _7538 = _7672;
                        float4 _7679 = _1151.spot_light_vp * float4(_4151, 0.0);
                        float4 _7539 = _7679;
                        float3 _7540 = (_7672.xyz - (_7643 * _7538.w)) * float3(0.5, -0.5, 1.0);
                        float3 _7541 = (_7679.xyz - (_7643 * _7539.w)) * float3(0.5, -0.5, 1.0);
                        float _7706 = (_7540.x * _7541.y) - (_7540.y * _7541.x);
                        float2 _7738 = select(fast::clamp(float2((_7540.z * _7541.y) - (_7540.y * _7541.z), (_7540.x * _7541.z) - (_7540.z * _7541.x)) / float2(_7706), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7706) < 9.9999999600419720025001879548654e-13));
                        float _7755 = (_7536.z - _1151.shadow_texel_bias.w) - dot(abs(_7738), float2(_1151.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _9691;
                        if (_1163.up_pcss.w > 0.0)
                        {
                            float _9686;
                            float _9687;
                            _9687 = 0.0;
                            _9686 = 0.0;
                            float _9852;
                            float _9853;
                            for (int _9685 = 0; _9685 < 16; _9687 = _9853, _9686 = _9852, _9685++)
                            {
                                float _7909;
                                float _7884 = (float(_9685) * 2.3999631404876708984375) + _6134;
                                float2 _7773 = (float2(cos(_7884), sin(_7884)) * sqrt((float(_9685) + 0.5) * 0.0625)) * (6.0 * _1151.shadow_texel_bias.z);
                                do
                                {
                                    _7909 = spot_depth.sample(spot_samp, (_7648 + _7773), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_7909 < (_7755 + dot(_7738, _7773)))
                                {
                                    _9853 = _9687 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7909 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _1151.lamp_pos_radius[min(5u, _1151.shadow_lamp)].w))))));
                                    _9852 = _9686 + 1.0;
                                }
                                else
                                {
                                    _9853 = _9687;
                                    _9852 = _9686;
                                }
                            }
                            float _9692;
                            if (_9686 > 0.0)
                            {
                                float _7818 = _9687 / _9686;
                                _9692 = fast::clamp(0.800000011920928955078125 + (((_7535.w - _7818) / fast::max(_7818, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _9692 = 1.7000000476837158203125;
                            }
                            _9691 = _9692;
                        }
                        else
                        {
                            _9691 = 1.7000000476837158203125;
                        }
                        float _9689;
                        _9689 = 0.0;
                        float _7868;
                        for (int _9688 = 0; _9688 < 16; _9689 = _7868, _9688++)
                        {
                            float _7956;
                            float _7931 = (float(_9688) * 2.3999631404876708984375) + _6134;
                            float2 _7855 = (float2(cos(_7931), sin(_7931)) * sqrt((float(_9688) + 0.5) * 0.0625)) * (_1151.shadow_texel_bias.z * _9691);
                            do
                            {
                                _7956 = spot_depth.sample(spot_samp, (_7648 + _7855), level(0.0)).x;
                                break;
                            } while(false);
                            _7868 = _9689 + step(_7755 + dot(_7738, _7855), _7956);
                        }
                        _9702 = _9689 * 0.0625;
                        break;
                    } while(false);
                    _9713 = _7495 * _9702;
                }
                else
                {
                    _9713 = _7495;
                }
                _9712 = _9713;
            }
            else
            {
                _9712 = _7469;
            }
            float4 _7431 = _1151.lamp_color_intensity[_9461];
            float3 _7433 = (_1151.lamp_color_intensity[_9461].xyz * _7431.w) * _9712;
            float _9714;
            do
            {
                if (_1151.lamp_inner_spot[_9461].z <= 0.0)
                {
                    _9714 = 1.0;
                    break;
                }
                _9714 = _1151.lamp_inner_spot[_9461].z / fast::max(_1151.lamp_inner_spot[_9461].z, fast::max(_7433.x, fast::max(_7433.y, _7433.z)));
                break;
            } while(false);
            float3 _4348 = (_1151.lamp_color_intensity[_9461].xyz * _1151.lamp_color_intensity[_9461].w) * (_9712 * _9714);
            float _8023 = fast::clamp(dot(_9339, _7449), 0.0, 1.0);
            float _8027 = fast::max(dot(_9339, _4018), 9.9999997473787516355514526367188e-05);
            float3 _8040 = (_4018 + _7449) * rsqrt(fast::max(dot(_4018 + _7449, _4018 + _7449), 9.9999999392252902907785028219223e-09));
            float _8044 = fast::clamp(dot(_9339, _8040), 0.0, 1.0);
            float _8047 = _4277 * _4277;
            float _8050 = _8047 * _8047;
            float _8060 = (1.0 - (_8044 * _8044)) + ((_8044 * _8044) * _8050);
            float3 _4355 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_4018, _8040), 0.0, 1.0), 5.0))) * ((_8050 / ((3.1415927410125732421875 * _8060) * _8060)) * (0.5 / fast::max((_8023 * sqrt(((_8027 * _8027) * (1.0 - _8050)) + _8050)) + (_8027 * sqrt(((_8023 * _8023) * (1.0 - _8050)) + _8050)), 9.9999999747524270787835121154785e-07)))) * _8023) * _4348;
            float3 _4363 = (_4348 * fast::clamp(dot(_9340, _7449), 0.0, 1.0)) * float3(0.3183098733425140380859375);
            float3 _3929 = (_4355 * _2539.ripple.w) + _4363;
            float _9754;
            do
            {
                if (_1151.lamp_inner_spot[_9461].z <= 0.0)
                {
                    _9754 = 1.0;
                    break;
                }
                _9754 = _1151.lamp_inner_spot[_9461].z / fast::max(_1151.lamp_inner_spot[_9461].z, fast::max(_3929.x, fast::max(_3929.y, _3929.z)));
                break;
            } while(false);
            _4376 = _9663 + (_4355 * _9754);
            _4381 = _9473 + (_4363 * _9754);
        }
        _9662 = _9663;
        _9472 = _9473;
    }
    else
    {
        _9662 = _4310;
        _9472 = _4318;
    }
    float3 _3930 = reflect(-_4018, _9339);
    _3930.y = abs(_3930.y);
    float3 _9484;
    float3 _9646;
    if ((_1151.flags & 16u) != 0u)
    {
        float3 _4409 = env_tex.sample(env_samp, _3930, level(_4277 * _1151.max_lod)).xyz;
        float3 _9474;
        do
        {
            if (_1151.weather.w <= 0.0)
            {
                _9474 = _4409;
                break;
            }
            _9474 = mix(_4409, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4409, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1151.weather.w));
            break;
        } while(false);
        float3 _3934 = _9340;
        float3 _8415 = ((((_1151.sh[0].xyz * 0.2820949852466583251953125) + ((((_1151.sh[1].xyz * _3934.y) + (_1151.sh[2].xyz * _3934.z)) + (_1151.sh[3].xyz * _3934.x)) * 0.48860299587249755859375)) + (((((_1151.sh[4].xyz * _3934.x) * _3934.y) + ((_1151.sh[5].xyz * _3934.y) * _3934.z)) + ((_1151.sh[7].xyz * _3934.x) * _3934.z)) * 1.09254801273345947265625)) + ((_1151.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _3934.z) * _3934.z) - 1.0))) + ((_1151.sh[8].xyz * 0.546274006366729736328125) * ((_3934.x * _3934.x) - (_3934.y * _3934.y)));
        float3 _8416 = fast::max(float3(0.0), _8415);
        float3 _9476;
        do
        {
            if (_1151.weather.w <= 0.0)
            {
                _9476 = _8416;
                break;
            }
            _9476 = mix(_8416, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8416, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1151.weather.w));
            break;
        } while(false);
        _9646 = _9472 + ((_9476 * _1151.ibl_strength) * float3(0.3183098733425140380859375));
        _9484 = _9474 * _1151.ibl_strength;
    }
    else
    {
        float3 _3935 = _3930;
        float3 _8457 = mix(_1151.hemi_ground.xyz, _1151.hemi_sky.xyz, float3((_3935.y * 0.5) + 0.5));
        float3 _9465;
        do
        {
            if (_1151.weather.w <= 0.0)
            {
                _9465 = _8457;
                break;
            }
            _9465 = mix(_8457, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8457, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1151.weather.w));
            break;
        } while(false);
        float3 _3936 = _9340;
        float3 _8497 = mix(_1151.hemi_ground.xyz, _1151.hemi_sky.xyz, float3((_3936.y * 0.5) + 0.5));
        float3 _9469;
        do
        {
            if (_1151.weather.w <= 0.0)
            {
                _9469 = _8497;
                break;
            }
            _9469 = mix(_8497, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8497, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_1151.weather.w));
            break;
        } while(false);
        _9646 = _9472 + _9469;
        _9484 = _9465;
    }
    float3 _9509;
    do
    {
        if ((_2539.ssr_params.x <= 0.0) || (_2539.depth_wave.z > 0.5))
        {
            _9509 = _9484;
            break;
        }
        float3 _8524 = reflect(-_4018, _9339);
        _8524.y = fast::max(_8524.y, 0.004999999888241291046142578125);
        float3 _8577 = _8524;
        float3 _8578 = fast::normalize(_8577);
        _8524 = _8578;
        float4 _8586 = _2539.ssr_view_proj * float4(in.world_pos, 1.0);
        float4 _8525 = _8586;
        float4 _8594 = _2539.ssr_view_proj * float4(_8578, 0.0);
        float4 _8526 = _8594;
        if (_8525.w <= 0.1500000059604644775390625)
        {
            _9509 = _9484;
            break;
        }
        float _8603 = fast::max(_2539.ssr_params.y, 1.0);
        float _9487;
        if (_8526.w < 0.0)
        {
            _9487 = fast::min(_8603, (0.1500000059604644775390625 - _8525.w) / _8526.w);
        }
        else
        {
            _9487 = _8603;
        }
        float4 _8621 = _8586 + (_8594 * _9487);
        float4 _8528 = _8621;
        float _8624 = 1.0 / _8525.w;
        float _8627 = 1.0 / _8528.w;
        float2 _8634 = ((_8586.xy * _8624) * float2(0.5, -0.5)) + float2(0.5);
        float2 _8641 = ((_8621.xy * _8627) * float2(0.5, -0.5)) + float2(0.5);
        uint _8645 = clamp(uint(_2539.ssr_params.w), 4u, 32u);
        uint _9488;
        float _9495;
        _9495 = 0.0;
        _9488 = 1u;
        float _8661;
        bool _9504;
        float3 _9510;
        for (;;)
        {
            if (_9488 <= _8645)
            {
                float _8656 = float(_9488) / float(_8645);
                _8661 = _8656 * (0.449999988079071044921875 + (0.550000011920928955078125 * _8656));
                float2 _8538 = mix(_8634, _8641, float2(_8661));
                if ((((_8538.x < 0.00200000009499490261077880859375) || (_8538.x > 0.99800002574920654296875)) || (_8538.y < 0.00200000009499490261077880859375)) || (_8538.y > 0.99800002574920654296875))
                {
                    _9510 = _9526;
                    _9504 = false;
                    break;
                }
                bool _9490;
                do
                {
                    float4 _8853 = scene_depth.sample(scene_depth_samp, _8538, level(0.0));
                    float _8854 = _8853.x;
                    if (_8854 == 0.0)
                    {
                        _9490 = false;
                        break;
                    }
                    float3 _8844 = _2539.depth_wave.xyz;
                    float _9489;
                    do
                    {
                        if (_8844.z > 0.5)
                        {
                            _9489 = (_8844.y - _8854) / _8844.x;
                            break;
                        }
                        float _8917 = _8854 + _8844.x;
                        _9489 = _8844.y / ((_8917 == 0.0) ? 1.0 : _8917);
                        break;
                    } while(false);
                    float _8865 = fast::max(mix(_8624, _8627, _8661), 9.9999999747524270787835121154785e-07);
                    float _8866 = 1.0 / _8865;
                    _9490 = ((_8866 >= _9489) && ((_8866 - _9489) <= (_2539.ssr_params.z * (1.0 + (0.0500000007450580596923828125 / _8865))))) && (_9489 > (_9303 - 0.119999997317790985107421875));
                    break;
                } while(false);
                if (!_9490)
                {
                    _9495 = _8661;
                    _9488++;
                    continue;
                }
                float _9492;
                _9492 = _8661;
                float _9804;
                float _9807;
                uint _9491 = 0u;
                float _9493 = _9495;
                for (; _9491 < 5u; _9493 = _9807, _9492 = _9804, _9491++)
                {
                    float _8704 = (_9493 + _9492) * 0.5;
                    bool _9498;
                    do
                    {
                        float4 _8943 = scene_depth.sample(scene_depth_samp, mix(_8634, _8641, float2(_8704)), level(0.0));
                        float _8944 = _8943.x;
                        if (_8944 == 0.0)
                        {
                            _9498 = false;
                            break;
                        }
                        float3 _8934 = _2539.depth_wave.xyz;
                        float _9497;
                        do
                        {
                            if (_8934.z > 0.5)
                            {
                                _9497 = (_8934.y - _8944) / _8934.x;
                                break;
                            }
                            float _9007 = _8944 + _8934.x;
                            _9497 = _8934.y / ((_9007 == 0.0) ? 1.0 : _9007);
                            break;
                        } while(false);
                        float _8955 = fast::max(mix(_8624, _8627, _8704), 9.9999999747524270787835121154785e-07);
                        float _8956 = 1.0 / _8955;
                        _9498 = ((_8956 >= _9497) && ((_8956 - _9497) <= (_2539.ssr_params.z * (1.0 + (0.0500000007450580596923828125 / _8955))))) && (_9497 > (_9303 - 0.119999997317790985107421875));
                        break;
                    } while(false);
                    if (_9498)
                    {
                        _9807 = _9493;
                        _9804 = _8704;
                    }
                    else
                    {
                        _9807 = _8704;
                        _9804 = _9492;
                    }
                }
                float2 _8730 = mix(_8634, _8641, float2(_9492));
                _8538 = _8730;
                float2 _8773 = (_1151.inv_screen * (1.0 + _2539.ssr_rough_blur.w)) * (_2539.ssr_rough_blur.x * fast::max(_4277 - _2539.ssr_rough_blur.y, 0.0));
                _9510 = mix(_9484, fast::clamp(((scene_color.sample(scene_color_samp, _8730, level(0.0)).xyz * 0.5) + (scene_color.sample(scene_color_samp, fast::clamp(_8730 + _8773, float2(0.0), float2(1.0)), level(0.0)).xyz * 0.25)) + (scene_color.sample(scene_color_samp, fast::clamp(_8730 - _8773, float2(0.0), float2(1.0)), level(0.0)).xyz * 0.25), float3(0.0), float3(_2539.ssr_rough_blur.z)) * _2539.ssr_tint_edge.xyz, float3(((_2539.ssr_params.x * smoothstep(0.00200000009499490261077880859375, fast::max(0.0030000000260770320892333984375, _2539.ssr_tint_edge.w), fast::min(fast::min(_8538.x, 1.0 - _8538.x), fast::min(_8538.y, 1.0 - _8538.y)))) * (1.0 - smoothstep(0.75, 1.0, _9492))) * fast::clamp(1.0 - smoothstep(0.550000011920928955078125, 0.920000016689300537109375, dot(_8524, _4018)), 0.0, 1.0)));
                _9504 = true;
                break;
            }
            else
            {
                _9510 = _9526;
                _9504 = false;
                break;
            }
        }
        if (_9504)
        {
            _9509 = _9510;
            break;
        }
        _9509 = _9484;
        break;
    } while(false);
    float3 _4449 = exp((float3(2.400000095367431640625, 0.85000002384185791015625, 0.449999988079071044921875) / float3(fast::max(_2539.shallow_clarity.w, 0.0500000007450580596923828125))) * (-(_4037 / sqrt(1.0 - ((1.0 - (_3851.y * _3851.y)) * 0.56277787685394287109375)))));
    float _4464 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_9339, _4018), 0.0, 1.0), 5.0);
    float _4469 = 0.819999992847442626953125 * dot(_4449, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
    float _4470 = 1.0 - _4469;
    float _4482 = (_2539.depth_wave.w > 9.9999997473787516355514526367188e-06) ? fast::clamp(((in.wave_meta.x / _2539.depth_wave.w) * 0.5) + 0.5, 0.0, 1.0) : 0.0;
    float _9643;
    if (_2539.pulse_meta.x > 0u)
    {
        _9643 = fast::max(_4482, _9585);
    }
    else
    {
        _9643 = _4482;
    }
    float _4588 = fast::clamp(0.5 + (1.60000002384185791015625 * (_3858.x + _3860.y)), 0.0, 1.0);
    float _4614 = fast::max((_2539.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_2539.deep_foam.w, 0.0199999995529651641845703125), fast::max(_4037 + ((_2539.depth_wave.w > 9.9999997473787516355514526367188e-06) ? ((0.07999999821186065673828125 * sin((in.world_pos.x * 2.099999904632568359375) + (_2539.ripple.z * 1.39999997615814208984375))) * cos((in.world_pos.z * 1.7999999523162841796875) - (_2539.ripple.z * 1.10000002384185791015625))) : 0.0), 0.0))) * mix(0.550000011920928955078125, 1.4500000476837158203125, _4588)) : 0.0, (_2539.depth_wave.w > 9.9999997473787516355514526367188e-06) ? (smoothstep(0.25, 0.75, fast::max(in.wave_meta.y, _9310) * mix(0.5, 1.2999999523162841796875, _4588)) * 0.85000002384185791015625) : 0.0);
    float _9678;
    if (_2539.pulse_meta.x > 0u)
    {
        _9678 = fast::max(_4614, _9585);
    }
    else
    {
        _9678 = _4614;
    }
    float3 _4631 = mix(((((((mix(_2539.deep_foam.xyz, _2539.shallow_clarity.xyz, _4449) * _9646) + (_2539.shallow_clarity.xyz * _2539.foam_emissive.w)) * _4470) * (0.980000019073486328125 - _4464)) + (((((_2539.shallow_clarity.xyz * _9437) * ((powr(fast::clamp(dot(_4018, -_1151.sun_dir_and_intensity.xyz), 0.0, 1.0), 4.0) * 0.64999997615814208984375) + 0.20000000298023223876953125)) * _9643) * powr(1.0 - fast::clamp(dot(_9339, _4018), 0.0, 1.0), 2.0)) * _4470)) + (_9509 * (0.0199999995529651641845703125 + _4464))) + (_9662 * _2539.ripple.w), _2539.foam_emissive.xyz * _9646, float3(_9678));
    float _4634 = mix(1.0 - (_4469 * (0.980000019073486328125 - _4464)), 1.0, _9678);
    float3 _3962 = _4007;
    float3 _9681;
    do
    {
        float _9041 = fast::clamp(_1151.art_haze_amount.w, 0.0, 1.0);
        if (_9041 > 0.0)
        {
            float _9047 = fast::max(_1163.forward_falloff.w, 0.0);
            float _9053 = fast::clamp((-_3962.y) * _9047, -40.0, 40.0);
            float _9118 = fast::clamp(dot(-_4018, _1151.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _9121 = _9118 * _9118;
            float _9124 = _9121 * _9121;
            _9681 = mix((mix(select(_1151.art_haze_amount.xyz, _1151.fog_color_density.xyz, bool3((_1151.flags & 1u) != 0u)), _1151.art_haze_amount.xyz, float3(_9041)) + (((_1151.sun_color.xyz * fast::min(fast::max(_1151.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_9124 * _9124))) * _4634, _4631, float3(exp(-fast::clamp((((((((_1151.flags & 1u) != 0u) ? fast::max(_1151.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _9041))) + (_9041 * 0.02199999988079071044921875)) * exp(fast::clamp((_1163.right_base.w - _1151.camera_pos.y) * _9047, -40.0, 40.0))) * length(_4007)) * ((abs(_9053) < 0.001000000047497451305389404296875) ? (1.0 - (_9053 * 0.5)) : ((1.0 - exp(-_9053)) / _9053)), 0.0, 60.0))));
            break;
        }
        float3 _9680;
        if (((_1151.flags & 1u) != 0u) && (_1151.fog_color_density.w > 0.0))
        {
            float _9168 = fast::max(_1163.forward_falloff.w, 0.0);
            float _9174 = fast::clamp((-_3962.y) * _9168, -40.0, 40.0);
            _9680 = mix((_1151.fog_color_density.xyz + (((_1151.sun_color.xyz * _1151.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4018, _1151.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _4634, _4631, float3(exp(((-(_1151.fog_color_density.w * exp(fast::clamp((_1163.right_base.w - _1151.camera_pos.y) * _9168, -40.0, 40.0)))) * length(_4007)) * ((abs(_9174) < 0.001000000047497451305389404296875) ? (1.0 - (_9174 * 0.5)) : ((1.0 - exp(-_9174)) / _9174)))));
        }
        else
        {
            _9680 = _4631;
        }
        _9681 = _9680;
        break;
    } while(false);
    out._entryPointOutput = float4(_9681, _4634) * smoothstep(0.0, 0.119999997317790985107421875, _4037);
    return out;
}
