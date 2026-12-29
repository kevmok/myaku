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
};

constant spvUnsafeArray<float, 4> _242 = spvUnsafeArray<float, 4>({ 14.0, 7.80000019073486328125, 4.30000019073486328125, 2.5 });
constant spvUnsafeArray<float, 4> _260 = spvUnsafeArray<float, 4>({ 0.4199999868869781494140625, 0.2800000011920928955078125, 0.180000007152557373046875, 0.119999997317790985107421875 });
constant spvUnsafeArray<float, 4> _275 = spvUnsafeArray<float, 4>({ 0.2199999988079071044921875, 0.20000000298023223876953125, 0.1599999964237213134765625, 0.14000000059604644775390625 });
constant spvUnsafeArray<float2, 4> _301 = spvUnsafeArray<float2, 4>({ float2(0.865999996662139892578125, 0.5), float2(-0.55470001697540283203125, 0.832099974155426025390625), float2(0.274699985980987548828125, -0.961499989032745361328125), float2(-0.919099986553192138671875, -0.3939000070095062255859375) });

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 world_pos [[user(locn0)]];
    float2 wave_meta [[user(locn1)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant WaterFragUniform& _2050 [[buffer(0)]], constant PbrSceneUniform& _659 [[buffer(1)]], constant CascadeUniform& _671 [[buffer(2)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> ripple_tex [[texture(1)]], texturecube<float> env_tex [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], sampler scene_depth_samp [[sampler(0)]], sampler ripple_samp [[sampler(1)]], sampler env_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _2968 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _659.inv_screen), level(0.0));
    float _2969 = _2968.x;
    bool _3554 = (_2050.depth_wave.z > 0.5) ? (_2969 == 1.0) : (_2969 == 0.0);
    float3 _2855 = _2050.depth_wave.xyz;
    float _6943;
    do
    {
        if (_2855.z > 0.5)
        {
            _6943 = (_2855.y - _2969) / _2855.x;
            break;
        }
        float _3576 = _2969 + _2855.x;
        _6943 = _2855.y / ((_3576 == 0.0) ? 1.0 : _3576);
        break;
    } while(false);
    float3 _2858 = _2050.depth_wave.xyz;
    float _6944;
    do
    {
        if (_2858.z > 0.5)
        {
            _6944 = (_2858.y - gl_FragCoord.z) / _2858.x;
            break;
        }
        float _3607 = gl_FragCoord.z + _2858.x;
        _6944 = _2858.y / ((_3607 == 0.0) ? 1.0 : _3607);
        break;
    } while(false);
    if ((!_3554) && (_6943 < (_6944 - 9.9999997473787516355514526367188e-05)))
    {
        discard_fragment();
    }
    float3 _2999 = _659.camera_pos.xyz - in.world_pos;
    float3 _3010 = select(fast::normalize(_2999), -_671.forward_falloff.xyz, bool3(_2050.depth_wave.z > 0.5));
    float3 _2860 = _3010;
    float _3029 = _3554 ? 1000000.0 : ((fast::max(_6943 - _6944, 0.0) / fast::max(dot(-_3010, _671.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_2860.y));
    float2 _3058 = in.world_pos.xz * _2050.ripple.x;
    float2 _2866 = _3058;
    float3 _2867 = (ripple_tex.sample(ripple_samp, (_3058 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_2050.ripple.z * _2050.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _2869 = (ripple_tex.sample(ripple_samp, ((float2((_2866.x * 0.800000011920928955078125) - (_2866.y * 0.60000002384185791015625), (_2866.x * 0.60000002384185791015625) + (_2866.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_2050.ripple.z * _2050.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float _6951;
    float3 _6952;
    do
    {
        if (_2050.depth_wave.w <= 9.9999997473787516355514526367188e-06)
        {
            _6952 = float3(0.0, 1.0, 0.0);
            _6951 = 0.0;
            break;
        }
        float3 _6946;
        float3 _6947;
        float _6948;
        float _6949;
        float _6950;
        _6950 = 0.0;
        _6949 = 1.0;
        _6948 = 1.0;
        _6947 = float3(1.0, 0.0, 0.0);
        _6946 = float3(0.0, 0.0, 1.0);
        float3 _3761;
        float3 _3784;
        float _3793;
        float _3802;
        float _3811;
        for (int _6945 = 0; _6945 < 4; _6950 = _3811, _6949 = _3802, _6948 = _3793, _6947 = _3761, _6946 = _3784, _6945++)
        {
            float _3662 = 6.283185482025146484375 / _242[_6945];
            float _3673 = _3662 * (_2050.depth_wave.w * _260[_6945]);
            float2 _3635 = _301[_6945];
            float _3695 = (_3662 * dot(_301[_6945], in.world_pos.xz)) + ((sqrt(1.5613100528717041015625 * _242[_6945]) * _3662) * _2050.ripple.z);
            float _3735 = (fast::min(_275[_6945], 0.85000002384185791015625 / fast::max(_3673 * 4.0, 9.9999997473787516355514526367188e-05)) * _3673) * sin(_3695);
            float _3738 = _3673 * cos(_3695);
            _3761 = _6947 + float3(((-_3635.x) * _3635.x) * _3735, _3635.x * _3738, ((-_3635.x) * _3635.y) * _3735);
            _3784 = _6946 + float3(((-_3635.x) * _3635.y) * _3735, _3635.y * _3738, ((-_3635.y) * _3635.y) * _3735);
            _3793 = _6948 - ((_3635.x * _3635.x) * _3735);
            _3802 = _6949 - ((_3635.y * _3635.y) * _3735);
            _3811 = _6950 - ((_3635.x * _3635.y) * _3735);
        }
        _6952 = fast::normalize(cross(_6946, _6947));
        _6951 = fast::clamp(1.0 - ((_6948 * _6949) - (_6950 * _6950)), 0.0, 1.0);
        break;
    } while(false);
    float3 _6936 = _6952;
    float2 _2876 = (float2(_2867.x, -_2867.y) + float2((_2869.x * 0.800000011920928955078125) - (_2869.y * 0.60000002384185791015625), -((_2869.x * 0.60000002384185791015625) + (_2869.y * 0.800000011920928955078125)))) + (float2(_6936.x, _6936.z) / float2(fast::max(_6936.y, 0.25)));
    float3 _3141 = dfdx(in.world_pos);
    float3 _3143 = dfdy(in.world_pos);
    if (_659.weather.y > 0.0)
    {
        float2 _6957;
        do
        {
            float _3864 = _659.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_3141), length(_3143))));
            if (_3864 <= 0.0)
            {
                _6957 = float2(0.0);
                break;
            }
            float2 _3873 = in.world_pos.xz * 1.35000002384185791015625;
            float4 _3842 = fast::clamp(float4(_659.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
            float3 _4011 = fract(floor(_3873).xyx * 0.103100001811981201171875);
            float3 _4005 = _4011 + float3(dot(_4011, _4011.yzx + float3(33.3300018310546875)));
            float _4029 = fract((_4005.x + _4005.y) * _4005.z);
            float2 _3968 = (fract(_3873) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4029) - float2(0.5)) * 0.180000007152557373046875);
            float _3970 = length(_3968);
            float _3974 = fract((_659.sun_color.w * 1.5499999523162841796875) + _4029);
            float _3978 = _3970 - (0.310000002384185791015625 * _3974);
            float _3983 = fast::clamp(1.0 - (abs(_3978) * 10.5263156890869140625), 0.0, 1.0);
            float2 _4004 = _3968 * (((_3842.x * (((smoothstep(0.0, 0.07999999821186065673828125, _3974) * (1.0 - _3974)) * _3983) * _3983)) * sin(_3978 * 84.0)) / fast::max(_3970, 0.001000000047497451305389404296875));
            float2 _6954;
            if (_3842.y > 0.0)
            {
                float2 _3893 = (_3873 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                float3 _4100 = fract(floor(_3893).xyx * 0.103100001811981201171875);
                float3 _4094 = _4100 + float3(dot(_4100, _4100.yzx + float3(33.3300018310546875)));
                float _4118 = fract((_4094.x + _4094.y) * _4094.z);
                float2 _4057 = (fract(_3893) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4118) - float2(0.5)) * 0.180000007152557373046875);
                float _4059 = length(_4057);
                float _4063 = fract(((_659.sun_color.w * 1.4414999485015869140625) + 0.25) + _4118);
                float _4067 = _4059 - (0.310000002384185791015625 * _4063);
                float _4072 = fast::clamp(1.0 - (abs(_4067) * 10.5263156890869140625), 0.0, 1.0);
                _6954 = _4004 + (_4057 * (((_3842.y * (((smoothstep(0.0, 0.07999999821186065673828125, _4063) * (1.0 - _4063)) * _4072) * _4072)) * sin(_4067 * 84.0)) / fast::max(_4059, 0.001000000047497451305389404296875)));
            }
            else
            {
                _6954 = _4004;
            }
            float2 _6955;
            if (_3842.z > 0.0)
            {
                float2 _3909 = (_3873 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                float3 _4189 = fract(floor(_3909).xyx * 0.103100001811981201171875);
                float3 _4183 = _4189 + float3(dot(_4189, _4189.yzx + float3(33.3300018310546875)));
                float _4207 = fract((_4183.x + _4183.y) * _4183.z);
                float2 _4146 = (fract(_3909) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4207) - float2(0.5)) * 0.180000007152557373046875);
                float _4148 = length(_4146);
                float _4152 = fract(((_659.sun_color.w * 1.65850007534027099609375) + 0.5) + _4207);
                float _4156 = _4148 - (0.310000002384185791015625 * _4152);
                float _4161 = fast::clamp(1.0 - (abs(_4156) * 10.5263156890869140625), 0.0, 1.0);
                _6955 = _6954 + (_4146 * (((_3842.z * (((smoothstep(0.0, 0.07999999821186065673828125, _4152) * (1.0 - _4152)) * _4161) * _4161)) * sin(_4156 * 84.0)) / fast::max(_4148, 0.001000000047497451305389404296875)));
            }
            else
            {
                _6955 = _6954;
            }
            float2 _6956;
            if (_3842.w > 0.0)
            {
                float2 _3925 = (_3873 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                float3 _4278 = fract(floor(_3925).xyx * 0.103100001811981201171875);
                float3 _4272 = _4278 + float3(dot(_4278, _4278.yzx + float3(33.3300018310546875)));
                float _4296 = fract((_4272.x + _4272.y) * _4272.z);
                float2 _4235 = (fract(_3925) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4296) - float2(0.5)) * 0.180000007152557373046875);
                float _4237 = length(_4235);
                float _4241 = fract(((_659.sun_color.w * 1.3329999446868896484375) + 0.75) + _4296);
                float _4245 = _4237 - (0.310000002384185791015625 * _4241);
                float _4250 = fast::clamp(1.0 - (abs(_4245) * 10.5263156890869140625), 0.0, 1.0);
                _6956 = _6955 + (_4235 * (((_3842.w * (((smoothstep(0.0, 0.07999999821186065673828125, _4241) * (1.0 - _4241)) * _4250) * _4250)) * sin(_4245 * 84.0)) / fast::max(_4237, 0.001000000047497451305389404296875)));
            }
            else
            {
                _6956 = _6955;
            }
            _6957 = _6956 * (0.3400000035762786865234375 * _3864);
            break;
        } while(false);
        _2876 += _6957;
    }
    float3 _3170 = fast::normalize(float3(_2876.x, fast::max(_2867.z * _2869.z, 0.20000000298023223876953125), _2876.y));
    float3 _6958;
    float3 _6959;
    if (_2860.y < 0.0)
    {
        _6959 = float3(-0.0, -1.0, -0.0);
        _6958 = -_3170;
    }
    else
    {
        _6959 = float3(0.0, 1.0, 0.0);
        _6958 = _3170;
    }
    float3 _3181 = dfdx(_6958);
    float3 _3183 = dfdy(_6958);
    float _3196 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_3181, _3181) + dot(_3183, _3183)), 0.180000007152557373046875), 0.0, 1.0)));
    float _4302 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _3208 = _659.sun_color.xyz * _659.sun_dir_and_intensity.w;
    float3 _7056;
    if ((_659.flags & 2u) != 0u)
    {
        float _7010;
        do
        {
            float _4346 = dot(in.world_pos - _659.camera_pos.xyz, _671.forward_falloff.xyz);
            if (_4346 >= _671.splits.w)
            {
                _7010 = 1.0;
                break;
            }
            int _4367 = (_4346 > _671.splits.z) ? 3 : ((_4346 > _671.splits.y) ? 2 : int(_4346 > _671.splits.x));
            float4x4 _4318 = transpose(_671.cascade_vp[_4367]);
            float _6978;
            do
            {
                float _4464 = (_4367 < 0) ? _659.shadow_texel_bias.z : _659.shadow_texel_bias.x;
                float _6960;
                if (_4367 < 0)
                {
                    float _4476 = fast::max(_659.lamp_dir_outer[_659.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _6960 = (((fast::max(0.0, (_671.cascade_vp[_4367] * float4(in.world_pos, 1.0)).w) * _4464) * 2.0) * sqrt(fast::clamp(1.0 - (_4476 * _4476), 0.0, 1.0))) / _4476;
                }
                else
                {
                    _6960 = _671.world_texel[max(0, _4367)];
                }
                float4 _4523 = _671.cascade_vp[_4367] * float4(in.world_pos + (_6959 * ((_6960 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6959, _659.sun_dir_and_intensity.xyz) * dot(_6959, _659.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _4426 = _4523;
                if (_4426.w <= 0.0)
                {
                    _6978 = 1.0;
                    break;
                }
                float3 _4534 = _4523.xyz / float3(_4426.w);
                float3 _4427 = _4534;
                float2 _4539 = (_4534.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_4539 < float2(0.0)) || any(_4539 > float2(1.0))) || (_4427.z < 0.0)) || (_4427.z > 1.0))
                {
                    _6978 = 1.0;
                    break;
                }
                float4 _4563 = _671.cascade_vp[_4367] * float4(_3141, 0.0);
                float4 _4429 = _4563;
                float4 _4570 = _671.cascade_vp[_4367] * float4(_3143, 0.0);
                float4 _4430 = _4570;
                float3 _4431 = (_4563.xyz - (_4534 * _4429.w)) * float3(0.5, -0.5, 1.0);
                float3 _4432 = (_4570.xyz - (_4534 * _4430.w)) * float3(0.5, -0.5, 1.0);
                float _4597 = (_4431.x * _4432.y) - (_4431.y * _4432.x);
                float2 _4629 = select(fast::clamp(float2((_4431.z * _4432.y) - (_4431.y * _4432.z), (_4431.x * _4432.z) - (_4431.z * _4432.x)) / float2(_4597), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4597) < 9.9999999600419720025001879548654e-13));
                float _4646 = (_4427.z - ((_4367 < 0) ? _659.shadow_texel_bias.w : _659.shadow_texel_bias.y)) - dot(abs(_4629), float2(_4464) * 0.550000011920928955078125);
                float _6967;
                if ((_671.up_pcss.w > 0.0) && (_4367 <= 0))
                {
                    float _6962;
                    float _6963;
                    _6963 = 0.0;
                    _6962 = 0.0;
                    float _7223;
                    float _7224;
                    for (int _6961 = 0; _6961 < 16; _6963 = _7224, _6962 = _7223, _6961++)
                    {
                        float _4775 = (float(_6961) * 2.3999631404876708984375) + _4302;
                        float2 _4664 = (float2(cos(_4775), sin(_4775)) * sqrt((float(_6961) + 0.5) * 0.0625)) * (6.0 * _4464);
                        float2 _4667 = _4539 + _4664;
                        float _6973;
                        do
                        {
                            if (_4367 < 0)
                            {
                                _6973 = spot_depth.sample(spot_samp, _4667, level(0.0)).x;
                                break;
                            }
                            float3 _4810 = float3(_4667, float(_4367));
                            _6973 = sun_depth.sample(sun_samp, _4810.xy, uint(rint(_4810.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_6973 < (_4646 + dot(_4629, _4664)))
                        {
                            _7224 = _6963 + ((_4367 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6973 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _659.lamp_pos_radius[min(5u, _659.shadow_lamp)].w)))))) : _6973);
                            _7223 = _6962 + 1.0;
                        }
                        else
                        {
                            _7224 = _6963;
                            _7223 = _6962;
                        }
                    }
                    float _6968;
                    if (_6962 > 0.0)
                    {
                        float _4709 = _6963 / _6962;
                        _6968 = fast::clamp(0.800000011920928955078125 + (((_4367 < 0) ? ((_4426.w - _4709) / fast::max(_4709, 0.1500000059604644775390625)) : ((_4427.z - _4709) / length(_4318[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _6968 = 1.7000000476837158203125;
                    }
                    _6967 = _6968;
                }
                else
                {
                    _6967 = 1.7000000476837158203125;
                }
                float _6965;
                _6965 = 0.0;
                float _4759;
                for (int _6964 = 0; _6964 < 16; _6965 = _4759, _6964++)
                {
                    float _4822 = (float(_6964) * 2.3999631404876708984375) + _4302;
                    float2 _4746 = (float2(cos(_4822), sin(_4822)) * sqrt((float(_6964) + 0.5) * 0.0625)) * (_4464 * _6967);
                    float2 _4754 = _4539 + _4746;
                    float _6970;
                    do
                    {
                        if (_4367 < 0)
                        {
                            _6970 = spot_depth.sample(spot_samp, _4754, level(0.0)).x;
                            break;
                        }
                        float3 _4857 = float3(_4754, float(_4367));
                        _6970 = sun_depth.sample(sun_samp, _4857.xy, uint(rint(_4857.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _4759 = _6965 + step(_4646 + dot(_4629, _4746), _6970);
                }
                _6978 = _6965 * 0.0625;
                break;
            } while(false);
            float _4390 = smoothstep(_671.splits[_4367] * 0.89999997615814208984375, _671.splits[_4367], _4346);
            float _7009;
            if (_4390 > 0.0)
            {
                float _7008;
                if (_4367 < 3)
                {
                    int _4398 = _4367 + 1;
                    int _4400 = _4367 + 1;
                    float4x4 _4328 = transpose(_671.cascade_vp[_4400]);
                    float _6997;
                    do
                    {
                        float _4907 = (_4398 < 0) ? _659.shadow_texel_bias.z : _659.shadow_texel_bias.x;
                        float _6979;
                        if (_4398 < 0)
                        {
                            float _4919 = fast::max(_659.lamp_dir_outer[_659.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _6979 = (((fast::max(0.0, (_671.cascade_vp[_4400] * float4(in.world_pos, 1.0)).w) * _4907) * 2.0) * sqrt(fast::clamp(1.0 - (_4919 * _4919), 0.0, 1.0))) / _4919;
                        }
                        else
                        {
                            _6979 = _671.world_texel[max(0, _4398)];
                        }
                        float4 _4966 = _671.cascade_vp[_4400] * float4(in.world_pos + (_6959 * ((_6979 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6959, _659.sun_dir_and_intensity.xyz) * dot(_6959, _659.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _4869 = _4966;
                        if (_4869.w <= 0.0)
                        {
                            _6997 = 1.0;
                            break;
                        }
                        float3 _4977 = _4966.xyz / float3(_4869.w);
                        float3 _4870 = _4977;
                        float2 _4982 = (_4977.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4982 < float2(0.0)) || any(_4982 > float2(1.0))) || (_4870.z < 0.0)) || (_4870.z > 1.0))
                        {
                            _6997 = 1.0;
                            break;
                        }
                        float4 _5006 = _671.cascade_vp[_4400] * float4(_3141, 0.0);
                        float4 _4872 = _5006;
                        float4 _5013 = _671.cascade_vp[_4400] * float4(_3143, 0.0);
                        float4 _4873 = _5013;
                        float3 _4874 = (_5006.xyz - (_4977 * _4872.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4875 = (_5013.xyz - (_4977 * _4873.w)) * float3(0.5, -0.5, 1.0);
                        float _5040 = (_4874.x * _4875.y) - (_4874.y * _4875.x);
                        float2 _5072 = select(fast::clamp(float2((_4874.z * _4875.y) - (_4874.y * _4875.z), (_4874.x * _4875.z) - (_4874.z * _4875.x)) / float2(_5040), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5040) < 9.9999999600419720025001879548654e-13));
                        float _5089 = (_4870.z - ((_4398 < 0) ? _659.shadow_texel_bias.w : _659.shadow_texel_bias.y)) - dot(abs(_5072), float2(_4907) * 0.550000011920928955078125);
                        float _6986;
                        if ((_671.up_pcss.w > 0.0) && (_4398 <= 0))
                        {
                            float _6981;
                            float _6982;
                            _6982 = 0.0;
                            _6981 = 0.0;
                            float _7228;
                            float _7229;
                            for (int _6980 = 0; _6980 < 16; _6982 = _7229, _6981 = _7228, _6980++)
                            {
                                float _5218 = (float(_6980) * 2.3999631404876708984375) + _4302;
                                float2 _5107 = (float2(cos(_5218), sin(_5218)) * sqrt((float(_6980) + 0.5) * 0.0625)) * (6.0 * _4907);
                                float2 _5110 = _4982 + _5107;
                                float _6992;
                                do
                                {
                                    if (_4398 < 0)
                                    {
                                        _6992 = spot_depth.sample(spot_samp, _5110, level(0.0)).x;
                                        break;
                                    }
                                    float3 _5253 = float3(_5110, float(_4398));
                                    _6992 = sun_depth.sample(sun_samp, _5253.xy, uint(rint(_5253.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6992 < (_5089 + dot(_5072, _5107)))
                                {
                                    _7229 = _6982 + ((_4398 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6992 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _659.lamp_pos_radius[min(5u, _659.shadow_lamp)].w)))))) : _6992);
                                    _7228 = _6981 + 1.0;
                                }
                                else
                                {
                                    _7229 = _6982;
                                    _7228 = _6981;
                                }
                            }
                            float _6987;
                            if (_6981 > 0.0)
                            {
                                float _5152 = _6982 / _6981;
                                _6987 = fast::clamp(0.800000011920928955078125 + (((_4398 < 0) ? ((_4869.w - _5152) / fast::max(_5152, 0.1500000059604644775390625)) : ((_4870.z - _5152) / length(_4328[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6987 = 1.7000000476837158203125;
                            }
                            _6986 = _6987;
                        }
                        else
                        {
                            _6986 = 1.7000000476837158203125;
                        }
                        float _6984;
                        _6984 = 0.0;
                        float _5202;
                        for (int _6983 = 0; _6983 < 16; _6984 = _5202, _6983++)
                        {
                            float _5265 = (float(_6983) * 2.3999631404876708984375) + _4302;
                            float2 _5189 = (float2(cos(_5265), sin(_5265)) * sqrt((float(_6983) + 0.5) * 0.0625)) * (_4907 * _6986);
                            float2 _5197 = _4982 + _5189;
                            float _6989;
                            do
                            {
                                if (_4398 < 0)
                                {
                                    _6989 = spot_depth.sample(spot_samp, _5197, level(0.0)).x;
                                    break;
                                }
                                float3 _5300 = float3(_5197, float(_4398));
                                _6989 = sun_depth.sample(sun_samp, _5300.xy, uint(rint(_5300.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _5202 = _6984 + step(_5089 + dot(_5072, _5189), _6989);
                        }
                        _6997 = _6984 * 0.0625;
                        break;
                    } while(false);
                    _7008 = _6997;
                }
                else
                {
                    _7008 = 1.0;
                }
                _7009 = mix(_6978, _7008, _4390);
            }
            else
            {
                _7009 = _6978;
            }
            _7010 = _7009;
            break;
        } while(false);
        _7056 = _3208 * _7010;
    }
    else
    {
        _7056 = _3208;
    }
    float _5330 = fast::clamp(dot(_6958, _659.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _5334 = fast::max(dot(_6958, _3010), 9.9999997473787516355514526367188e-05);
    float3 _5347 = (_3010 + _659.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_3010 + _659.sun_dir_and_intensity.xyz, _3010 + _659.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _5351 = fast::clamp(dot(_6958, _5347), 0.0, 1.0);
    float _5354 = _3196 * _3196;
    float _5357 = _5354 * _5354;
    float _5367 = (1.0 - (_5351 * _5351)) + ((_5351 * _5351) * _5357);
    float3 _3229 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_3010, _5347), 0.0, 1.0), 5.0))) * ((_5357 / ((3.1415927410125732421875 * _5367) * _5367)) * (0.5 / fast::max((_5330 * sqrt(((_5334 * _5334) * (1.0 - _5357)) + _5357)) + (_5334 * sqrt(((_5330 * _5330) * (1.0 - _5357)) + _5357)), 9.9999999747524270787835121154785e-07)))) * _5330) * _7056;
    float3 _3237 = (_7056 * fast::clamp(dot(_6959, _659.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _7091;
    float3 _7117;
    if ((_659.flags & 8u) != 0u)
    {
        float3 _7092;
        float3 _7118;
        _7118 = _3229;
        _7092 = _3237;
        float3 _3295;
        float3 _3300;
        for (uint _7080 = 0u; _7080 < min(6u, _659.lamp_count); _7118 = _3295, _7092 = _3300, _7080++)
        {
            float3 _5609 = _659.lamp_pos_radius[_7080].xyz - in.world_pos;
            float _5613 = fast::max(dot(_5609, _5609), 9.9999999747524270787835121154785e-07);
            float3 _5617 = _5609 * rsqrt(_5613);
            float _5626 = _5613 / fast::max(_659.lamp_pos_radius[_7080].w * _659.lamp_pos_radius[_7080].w, 9.9999999747524270787835121154785e-07);
            float _5631 = fast::clamp(1.0 - (_5626 * _5626), 0.0, 1.0);
            float _5637 = (_5631 * _5631) / fast::max(_5613, 0.00999999977648258209228515625);
            float _7151;
            if (_659.lamp_inner_spot[_7080].y > 0.5)
            {
                float _5663 = _5637 * smoothstep(_659.lamp_dir_outer[_7080].w, fast::max(_659.lamp_dir_outer[_7080].w + 9.9999997473787516355514526367188e-06, _659.lamp_inner_spot[_7080].x), dot(-_5617, _659.lamp_dir_outer[_7080].xyz));
                float _7152;
                if (_7080 == _659.shadow_lamp)
                {
                    float _7141;
                    do
                    {
                        float _5753 = fast::max(_659.lamp_dir_outer[_659.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _5800 = _659.spot_light_vp * float4(in.world_pos + (_6959 * ((((((fast::max(0.0, (_659.spot_light_vp * float4(in.world_pos, 1.0)).w) * _659.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_5753 * _5753), 0.0, 1.0))) / _5753) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6959, _5617) * dot(_6959, _5617)), 0.0, 1.0)))), 1.0);
                        float4 _5703 = _5800;
                        if (_5703.w <= 0.0)
                        {
                            _7141 = 1.0;
                            break;
                        }
                        float3 _5811 = _5800.xyz / float3(_5703.w);
                        float3 _5704 = _5811;
                        float2 _5816 = (_5811.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5816 < float2(0.0)) || any(_5816 > float2(1.0))) || (_5704.z < 0.0)) || (_5704.z > 1.0))
                        {
                            _7141 = 1.0;
                            break;
                        }
                        float4 _5840 = _659.spot_light_vp * float4(_3141, 0.0);
                        float4 _5706 = _5840;
                        float4 _5847 = _659.spot_light_vp * float4(_3143, 0.0);
                        float4 _5707 = _5847;
                        float3 _5708 = (_5840.xyz - (_5811 * _5706.w)) * float3(0.5, -0.5, 1.0);
                        float3 _5709 = (_5847.xyz - (_5811 * _5707.w)) * float3(0.5, -0.5, 1.0);
                        float _5874 = (_5708.x * _5709.y) - (_5708.y * _5709.x);
                        float2 _5906 = select(fast::clamp(float2((_5708.z * _5709.y) - (_5708.y * _5709.z), (_5708.x * _5709.z) - (_5708.z * _5709.x)) / float2(_5874), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5874) < 9.9999999600419720025001879548654e-13));
                        float _5923 = (_5704.z - _659.shadow_texel_bias.w) - dot(abs(_5906), float2(_659.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _7130;
                        if (_671.up_pcss.w > 0.0)
                        {
                            float _7125;
                            float _7126;
                            _7126 = 0.0;
                            _7125 = 0.0;
                            float _7250;
                            float _7251;
                            for (int _7124 = 0; _7124 < 16; _7126 = _7251, _7125 = _7250, _7124++)
                            {
                                float _6077;
                                float _6052 = (float(_7124) * 2.3999631404876708984375) + _4302;
                                float2 _5941 = (float2(cos(_6052), sin(_6052)) * sqrt((float(_7124) + 0.5) * 0.0625)) * (6.0 * _659.shadow_texel_bias.z);
                                do
                                {
                                    _6077 = spot_depth.sample(spot_samp, (_5816 + _5941), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6077 < (_5923 + dot(_5906, _5941)))
                                {
                                    _7251 = _7126 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6077 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _659.lamp_pos_radius[min(5u, _659.shadow_lamp)].w))))));
                                    _7250 = _7125 + 1.0;
                                }
                                else
                                {
                                    _7251 = _7126;
                                    _7250 = _7125;
                                }
                            }
                            float _7131;
                            if (_7125 > 0.0)
                            {
                                float _5986 = _7126 / _7125;
                                _7131 = fast::clamp(0.800000011920928955078125 + (((_5703.w - _5986) / fast::max(_5986, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _7131 = 1.7000000476837158203125;
                            }
                            _7130 = _7131;
                        }
                        else
                        {
                            _7130 = 1.7000000476837158203125;
                        }
                        float _7128;
                        _7128 = 0.0;
                        float _6036;
                        for (int _7127 = 0; _7127 < 16; _7128 = _6036, _7127++)
                        {
                            float _6124;
                            float _6099 = (float(_7127) * 2.3999631404876708984375) + _4302;
                            float2 _6023 = (float2(cos(_6099), sin(_6099)) * sqrt((float(_7127) + 0.5) * 0.0625)) * (_659.shadow_texel_bias.z * _7130);
                            do
                            {
                                _6124 = spot_depth.sample(spot_samp, (_5816 + _6023), level(0.0)).x;
                                break;
                            } while(false);
                            _6036 = _7128 + step(_5923 + dot(_5906, _6023), _6124);
                        }
                        _7141 = _7128 * 0.0625;
                        break;
                    } while(false);
                    _7152 = _5663 * _7141;
                }
                else
                {
                    _7152 = _5663;
                }
                _7151 = _7152;
            }
            else
            {
                _7151 = _5637;
            }
            float4 _5599 = _659.lamp_color_intensity[_7080];
            float3 _5601 = (_659.lamp_color_intensity[_7080].xyz * _5599.w) * _7151;
            float _7153;
            do
            {
                if (_659.lamp_inner_spot[_7080].z <= 0.0)
                {
                    _7153 = 1.0;
                    break;
                }
                _7153 = _659.lamp_inner_spot[_7080].z / fast::max(_659.lamp_inner_spot[_7080].z, fast::max(_5601.x, fast::max(_5601.y, _5601.z)));
                break;
            } while(false);
            float3 _3267 = (_659.lamp_color_intensity[_7080].xyz * _659.lamp_color_intensity[_7080].w) * (_7151 * _7153);
            float _6191 = fast::clamp(dot(_6958, _5617), 0.0, 1.0);
            float _6195 = fast::max(dot(_6958, _3010), 9.9999997473787516355514526367188e-05);
            float3 _6208 = (_3010 + _5617) * rsqrt(fast::max(dot(_3010 + _5617, _3010 + _5617), 9.9999999392252902907785028219223e-09));
            float _6212 = fast::clamp(dot(_6958, _6208), 0.0, 1.0);
            float _6215 = _3196 * _3196;
            float _6218 = _6215 * _6215;
            float _6228 = (1.0 - (_6212 * _6212)) + ((_6212 * _6212) * _6218);
            float3 _3274 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_3010, _6208), 0.0, 1.0), 5.0))) * ((_6218 / ((3.1415927410125732421875 * _6228) * _6228)) * (0.5 / fast::max((_6191 * sqrt(((_6195 * _6195) * (1.0 - _6218)) + _6218)) + (_6195 * sqrt(((_6191 * _6191) * (1.0 - _6218)) + _6218)), 9.9999999747524270787835121154785e-07)))) * _6191) * _3267;
            float3 _3282 = (_3267 * fast::clamp(dot(_6959, _5617), 0.0, 1.0)) * float3(0.3183098733425140380859375);
            float3 _2927 = (_3274 * _2050.ripple.w) + _3282;
            float _7193;
            do
            {
                if (_659.lamp_inner_spot[_7080].z <= 0.0)
                {
                    _7193 = 1.0;
                    break;
                }
                _7193 = _659.lamp_inner_spot[_7080].z / fast::max(_659.lamp_inner_spot[_7080].z, fast::max(_2927.x, fast::max(_2927.y, _2927.z)));
                break;
            } while(false);
            _3295 = _7118 + (_3274 * _7193);
            _3300 = _7092 + (_3282 * _7193);
        }
        _7117 = _7118;
        _7091 = _7092;
    }
    else
    {
        _7117 = _3229;
        _7091 = _3237;
    }
    float3 _2928 = reflect(-_3010, _6958);
    _2928.y = abs(_2928.y);
    float3 _7110;
    float3 _7111;
    if ((_659.flags & 16u) != 0u)
    {
        float3 _3328 = env_tex.sample(env_samp, _2928, level(_3196 * _659.max_lod)).xyz;
        float3 _7093;
        do
        {
            if (_659.weather.w <= 0.0)
            {
                _7093 = _3328;
                break;
            }
            _7093 = mix(_3328, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_3328, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_659.weather.w));
            break;
        } while(false);
        float3 _2932 = _6959;
        float3 _6583 = ((((_659.sh[0].xyz * 0.2820949852466583251953125) + ((((_659.sh[1].xyz * _2932.y) + (_659.sh[2].xyz * _2932.z)) + (_659.sh[3].xyz * _2932.x)) * 0.48860299587249755859375)) + (((((_659.sh[4].xyz * _2932.x) * _2932.y) + ((_659.sh[5].xyz * _2932.y) * _2932.z)) + ((_659.sh[7].xyz * _2932.x) * _2932.z)) * 1.09254801273345947265625)) + ((_659.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2932.z) * _2932.z) - 1.0))) + ((_659.sh[8].xyz * 0.546274006366729736328125) * ((_2932.x * _2932.x) - (_2932.y * _2932.y)));
        float3 _6584 = fast::max(float3(0.0), _6583);
        float3 _7095;
        do
        {
            if (_659.weather.w <= 0.0)
            {
                _7095 = _6584;
                break;
            }
            _7095 = mix(_6584, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6584, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_659.weather.w));
            break;
        } while(false);
        _7111 = _7093 * _659.ibl_strength;
        _7110 = _7091 + ((_7095 * _659.ibl_strength) * float3(0.3183098733425140380859375));
    }
    else
    {
        float3 _2933 = _2928;
        float3 _6625 = mix(_659.hemi_ground.xyz, _659.hemi_sky.xyz, float3((_2933.y * 0.5) + 0.5));
        float3 _7084;
        do
        {
            if (_659.weather.w <= 0.0)
            {
                _7084 = _6625;
                break;
            }
            _7084 = mix(_6625, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6625, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_659.weather.w));
            break;
        } while(false);
        float3 _2934 = _6959;
        float3 _6665 = mix(_659.hemi_ground.xyz, _659.hemi_sky.xyz, float3((_2934.y * 0.5) + 0.5));
        float3 _7088;
        do
        {
            if (_659.weather.w <= 0.0)
            {
                _7088 = _6665;
                break;
            }
            _7088 = mix(_6665, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6665, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_659.weather.w));
            break;
        } while(false);
        _7111 = _7084;
        _7110 = _7091 + _7088;
    }
    float3 _3361 = exp((float3(2.400000095367431640625, 0.85000002384185791015625, 0.449999988079071044921875) / float3(fast::max(_2050.shallow_clarity.w, 0.0500000007450580596923828125))) * (-(_3029 / sqrt(1.0 - ((1.0 - (_2860.y * _2860.y)) * 0.56277787685394287109375)))));
    float _3376 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_6958, _3010), 0.0, 1.0), 5.0);
    float _3381 = 0.819999992847442626953125 * dot(_3361, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
    float _3382 = 1.0 - _3381;
    float _3492 = fast::clamp(0.5 + (1.60000002384185791015625 * (_2867.x + _2869.y)), 0.0, 1.0);
    float _3518 = fast::max((_2050.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_2050.deep_foam.w, 0.0199999995529651641845703125), fast::max(_3029 + ((_2050.depth_wave.w > 9.9999997473787516355514526367188e-06) ? ((0.07999999821186065673828125 * sin((in.world_pos.x * 2.099999904632568359375) + (_2050.ripple.z * 1.39999997615814208984375))) * cos((in.world_pos.z * 1.7999999523162841796875) - (_2050.ripple.z * 1.10000002384185791015625))) : 0.0), 0.0))) * mix(0.550000011920928955078125, 1.4500000476837158203125, _3492)) : 0.0, (_2050.depth_wave.w > 9.9999997473787516355514526367188e-06) ? (smoothstep(0.25, 0.75, fast::max(in.wave_meta.y, _6951) * mix(0.5, 1.2999999523162841796875, _3492)) * 0.85000002384185791015625) : 0.0);
    float3 _3527 = mix(((((((mix(_2050.deep_foam.xyz, _2050.shallow_clarity.xyz, _3361) * _7110) + (_2050.shallow_clarity.xyz * _2050.foam_emissive.w)) * _3382) * (0.980000019073486328125 - _3376)) + (((((_2050.shallow_clarity.xyz * _7056) * ((powr(fast::clamp(dot(_3010, -_659.sun_dir_and_intensity.xyz), 0.0, 1.0), 4.0) * 0.64999997615814208984375) + 0.20000000298023223876953125)) * ((_2050.depth_wave.w > 9.9999997473787516355514526367188e-06) ? fast::clamp(((in.wave_meta.x / _2050.depth_wave.w) * 0.5) + 0.5, 0.0, 1.0) : 0.0)) * powr(1.0 - fast::clamp(dot(_6958, _3010), 0.0, 1.0), 2.0)) * _3382)) + (_7111 * (0.0199999995529651641845703125 + _3376))) + (_7117 * _2050.ripple.w), _2050.foam_emissive.xyz * _7110, float3(_3518));
    float _3530 = mix(1.0 - (_3381 * (0.980000019073486328125 - _3376)), 1.0, _3518);
    float3 _2954 = _2999;
    float3 _7122;
    do
    {
        float _6714 = fast::clamp(_659.art_haze_amount.w, 0.0, 1.0);
        if (_6714 > 0.0)
        {
            float _6720 = fast::max(_671.forward_falloff.w, 0.0);
            float _6726 = fast::clamp((-_2954.y) * _6720, -40.0, 40.0);
            float _6791 = fast::clamp(dot(-_3010, _659.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _6794 = _6791 * _6791;
            float _6797 = _6794 * _6794;
            _7122 = mix((mix(select(_659.art_haze_amount.xyz, _659.fog_color_density.xyz, bool3((_659.flags & 1u) != 0u)), _659.art_haze_amount.xyz, float3(_6714)) + (((_659.sun_color.xyz * fast::min(fast::max(_659.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_6797 * _6797))) * _3530, _3527, float3(exp(-fast::clamp((((((((_659.flags & 1u) != 0u) ? fast::max(_659.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _6714))) + (_6714 * 0.02199999988079071044921875)) * exp(fast::clamp((_671.right_base.w - _659.camera_pos.y) * _6720, -40.0, 40.0))) * length(_2999)) * ((abs(_6726) < 0.001000000047497451305389404296875) ? (1.0 - (_6726 * 0.5)) : ((1.0 - exp(-_6726)) / _6726)), 0.0, 60.0))));
            break;
        }
        float3 _7121;
        if (((_659.flags & 1u) != 0u) && (_659.fog_color_density.w > 0.0))
        {
            float _6841 = fast::max(_671.forward_falloff.w, 0.0);
            float _6847 = fast::clamp((-_2954.y) * _6841, -40.0, 40.0);
            _7121 = mix((_659.fog_color_density.xyz + (((_659.sun_color.xyz * _659.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_3010, _659.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _3530, _3527, float3(exp(((-(_659.fog_color_density.w * exp(fast::clamp((_671.right_base.w - _659.camera_pos.y) * _6841, -40.0, 40.0)))) * length(_2999)) * ((abs(_6847) < 0.001000000047497451305389404296875) ? (1.0 - (_6847 * 0.5)) : ((1.0 - exp(-_6847)) / _6847)))));
        }
        else
        {
            _7121 = _3527;
        }
        _7122 = _7121;
        break;
    } while(false);
    out._entryPointOutput = float4(_7122, _3530) * smoothstep(0.0, 0.119999997317790985107421875, _3029);
    return out;
}
