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

constant spvUnsafeArray<float, 4> _237 = spvUnsafeArray<float, 4>({ 14.0, 7.80000019073486328125, 4.30000019073486328125, 2.5 });
constant spvUnsafeArray<float, 4> _255 = spvUnsafeArray<float, 4>({ 0.4199999868869781494140625, 0.2800000011920928955078125, 0.180000007152557373046875, 0.119999997317790985107421875 });
constant spvUnsafeArray<float, 4> _270 = spvUnsafeArray<float, 4>({ 0.2199999988079071044921875, 0.20000000298023223876953125, 0.1599999964237213134765625, 0.14000000059604644775390625 });
constant spvUnsafeArray<float2, 4> _296 = spvUnsafeArray<float2, 4>({ float2(0.865999996662139892578125, 0.5), float2(-0.55470001697540283203125, 0.832099974155426025390625), float2(0.274699985980987548828125, -0.961499989032745361328125), float2(-0.919099986553192138671875, -0.3939000070095062255859375) });

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 world_pos [[user(locn0)]];
    float2 wave_meta [[user(locn1)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant WaterFragUniform& _2005 [[buffer(0)]], constant PbrSceneUniform& _654 [[buffer(1)]], constant CascadeUniform& _666 [[buffer(2)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> ripple_tex [[texture(1)]], texturecube<float> env_tex [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], sampler scene_depth_samp [[sampler(0)]], sampler ripple_samp [[sampler(1)]], sampler env_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _2895 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _654.inv_screen), level(0.0));
    float _2896 = _2895.x;
    bool _3467 = (_2005.depth_wave.z > 0.5) ? (_2896 == 1.0) : (_2896 == 0.0);
    float3 _2787 = _2005.depth_wave.xyz;
    float _6786;
    do
    {
        if (_2787.z > 0.5)
        {
            _6786 = (_2787.y - _2896) / _2787.x;
            break;
        }
        float _3489 = _2896 + _2787.x;
        _6786 = _2787.y / ((_3489 == 0.0) ? 1.0 : _3489);
        break;
    } while(false);
    float3 _2790 = _2005.depth_wave.xyz;
    float _6787;
    do
    {
        if (_2790.z > 0.5)
        {
            _6787 = (_2790.y - gl_FragCoord.z) / _2790.x;
            break;
        }
        float _3520 = gl_FragCoord.z + _2790.x;
        _6787 = _2790.y / ((_3520 == 0.0) ? 1.0 : _3520);
        break;
    } while(false);
    if ((!_3467) && (_6786 < (_6787 - 9.9999997473787516355514526367188e-05)))
    {
        discard_fragment();
    }
    float3 _2926 = _654.camera_pos.xyz - in.world_pos;
    float3 _2937 = select(fast::normalize(_2926), -_666.forward_falloff.xyz, bool3(_2005.depth_wave.z > 0.5));
    float3 _2792 = _2937;
    float _2956 = _3467 ? 1000000.0 : ((fast::max(_6786 - _6787, 0.0) / fast::max(dot(-_2937, _666.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_2792.y));
    float2 _2985 = in.world_pos.xz * _2005.ripple.x;
    float2 _2798 = _2985;
    float3 _2799 = (ripple_tex.sample(ripple_samp, (_2985 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_2005.ripple.z * _2005.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _2801 = (ripple_tex.sample(ripple_samp, ((float2((_2798.x * 0.800000011920928955078125) - (_2798.y * 0.60000002384185791015625), (_2798.x * 0.60000002384185791015625) + (_2798.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_2005.ripple.z * _2005.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float _6794;
    float3 _6795;
    do
    {
        if (_2005.depth_wave.w <= 9.9999997473787516355514526367188e-06)
        {
            _6795 = float3(0.0, 1.0, 0.0);
            _6794 = 0.0;
            break;
        }
        float3 _6789;
        float3 _6790;
        float _6791;
        float _6792;
        float _6793;
        _6793 = 0.0;
        _6792 = 1.0;
        _6791 = 1.0;
        _6790 = float3(1.0, 0.0, 0.0);
        _6789 = float3(0.0, 0.0, 1.0);
        float3 _3674;
        float3 _3697;
        float _3706;
        float _3715;
        float _3724;
        for (int _6788 = 0; _6788 < 4; _6793 = _3724, _6792 = _3715, _6791 = _3706, _6790 = _3674, _6789 = _3697, _6788++)
        {
            float _3575 = 6.283185482025146484375 / _237[_6788];
            float _3586 = _3575 * (_2005.depth_wave.w * _255[_6788]);
            float2 _3548 = _296[_6788];
            float _3608 = (_3575 * dot(_296[_6788], in.world_pos.xz)) + ((sqrt(1.5613100528717041015625 * _237[_6788]) * _3575) * _2005.ripple.z);
            float _3648 = (fast::min(_270[_6788], 0.85000002384185791015625 / fast::max(_3586 * 4.0, 9.9999997473787516355514526367188e-05)) * _3586) * sin(_3608);
            float _3651 = _3586 * cos(_3608);
            _3674 = _6790 + float3(((-_3548.x) * _3548.x) * _3648, _3548.x * _3651, ((-_3548.x) * _3548.y) * _3648);
            _3697 = _6789 + float3(((-_3548.x) * _3548.y) * _3648, _3548.y * _3651, ((-_3548.y) * _3548.y) * _3648);
            _3706 = _6791 - ((_3548.x * _3548.x) * _3648);
            _3715 = _6792 - ((_3548.y * _3548.y) * _3648);
            _3724 = _6793 - ((_3548.x * _3548.y) * _3648);
        }
        _6795 = fast::normalize(cross(_6789, _6790));
        _6794 = fast::clamp(1.0 - ((_6791 * _6792) - (_6793 * _6793)), 0.0, 1.0);
        break;
    } while(false);
    float3 _6779 = _6795;
    float2 _2808 = (float2(_2799.x, -_2799.y) + float2((_2801.x * 0.800000011920928955078125) - (_2801.y * 0.60000002384185791015625), -((_2801.x * 0.60000002384185791015625) + (_2801.y * 0.800000011920928955078125)))) + (float2(_6779.x, _6779.z) / float2(fast::max(_6779.y, 0.25)));
    float3 _3068 = dfdx(in.world_pos);
    float3 _3070 = dfdy(in.world_pos);
    if (_654.weather.y > 0.0)
    {
        float2 _6800;
        do
        {
            float _3777 = _654.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_3068), length(_3070))));
            if (_3777 <= 0.0)
            {
                _6800 = float2(0.0);
                break;
            }
            float2 _3786 = in.world_pos.xz * 1.35000002384185791015625;
            float4 _3755 = fast::clamp(float4(_654.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
            float3 _3924 = fract(floor(_3786).xyx * 0.103100001811981201171875);
            float3 _3918 = _3924 + float3(dot(_3924, _3924.yzx + float3(33.3300018310546875)));
            float _3942 = fract((_3918.x + _3918.y) * _3918.z);
            float2 _3881 = (fract(_3786) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _3942) - float2(0.5)) * 0.180000007152557373046875);
            float _3883 = length(_3881);
            float _3887 = fract((_654.sun_color.w * 1.5499999523162841796875) + _3942);
            float _3891 = _3883 - (0.310000002384185791015625 * _3887);
            float _3896 = fast::clamp(1.0 - (abs(_3891) * 10.5263156890869140625), 0.0, 1.0);
            float2 _3917 = _3881 * (((_3755.x * (((smoothstep(0.0, 0.07999999821186065673828125, _3887) * (1.0 - _3887)) * _3896) * _3896)) * sin(_3891 * 84.0)) / fast::max(_3883, 0.001000000047497451305389404296875));
            float2 _6797;
            if (_3755.y > 0.0)
            {
                float2 _3806 = (_3786 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                float3 _4013 = fract(floor(_3806).xyx * 0.103100001811981201171875);
                float3 _4007 = _4013 + float3(dot(_4013, _4013.yzx + float3(33.3300018310546875)));
                float _4031 = fract((_4007.x + _4007.y) * _4007.z);
                float2 _3970 = (fract(_3806) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4031) - float2(0.5)) * 0.180000007152557373046875);
                float _3972 = length(_3970);
                float _3976 = fract(((_654.sun_color.w * 1.4414999485015869140625) + 0.25) + _4031);
                float _3980 = _3972 - (0.310000002384185791015625 * _3976);
                float _3985 = fast::clamp(1.0 - (abs(_3980) * 10.5263156890869140625), 0.0, 1.0);
                _6797 = _3917 + (_3970 * (((_3755.y * (((smoothstep(0.0, 0.07999999821186065673828125, _3976) * (1.0 - _3976)) * _3985) * _3985)) * sin(_3980 * 84.0)) / fast::max(_3972, 0.001000000047497451305389404296875)));
            }
            else
            {
                _6797 = _3917;
            }
            float2 _6798;
            if (_3755.z > 0.0)
            {
                float2 _3822 = (_3786 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                float3 _4102 = fract(floor(_3822).xyx * 0.103100001811981201171875);
                float3 _4096 = _4102 + float3(dot(_4102, _4102.yzx + float3(33.3300018310546875)));
                float _4120 = fract((_4096.x + _4096.y) * _4096.z);
                float2 _4059 = (fract(_3822) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4120) - float2(0.5)) * 0.180000007152557373046875);
                float _4061 = length(_4059);
                float _4065 = fract(((_654.sun_color.w * 1.65850007534027099609375) + 0.5) + _4120);
                float _4069 = _4061 - (0.310000002384185791015625 * _4065);
                float _4074 = fast::clamp(1.0 - (abs(_4069) * 10.5263156890869140625), 0.0, 1.0);
                _6798 = _6797 + (_4059 * (((_3755.z * (((smoothstep(0.0, 0.07999999821186065673828125, _4065) * (1.0 - _4065)) * _4074) * _4074)) * sin(_4069 * 84.0)) / fast::max(_4061, 0.001000000047497451305389404296875)));
            }
            else
            {
                _6798 = _6797;
            }
            float2 _6799;
            if (_3755.w > 0.0)
            {
                float2 _3838 = (_3786 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                float3 _4191 = fract(floor(_3838).xyx * 0.103100001811981201171875);
                float3 _4185 = _4191 + float3(dot(_4191, _4191.yzx + float3(33.3300018310546875)));
                float _4209 = fract((_4185.x + _4185.y) * _4185.z);
                float2 _4148 = (fract(_3838) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4209) - float2(0.5)) * 0.180000007152557373046875);
                float _4150 = length(_4148);
                float _4154 = fract(((_654.sun_color.w * 1.3329999446868896484375) + 0.75) + _4209);
                float _4158 = _4150 - (0.310000002384185791015625 * _4154);
                float _4163 = fast::clamp(1.0 - (abs(_4158) * 10.5263156890869140625), 0.0, 1.0);
                _6799 = _6798 + (_4148 * (((_3755.w * (((smoothstep(0.0, 0.07999999821186065673828125, _4154) * (1.0 - _4154)) * _4163) * _4163)) * sin(_4158 * 84.0)) / fast::max(_4150, 0.001000000047497451305389404296875)));
            }
            else
            {
                _6799 = _6798;
            }
            _6800 = _6799 * (0.3400000035762786865234375 * _3777);
            break;
        } while(false);
        _2808 += _6800;
    }
    float3 _3097 = fast::normalize(float3(_2808.x, fast::max(_2799.z * _2801.z, 0.20000000298023223876953125), _2808.y));
    float3 _6801;
    float3 _6802;
    if (_2792.y < 0.0)
    {
        _6802 = float3(-0.0, -1.0, -0.0);
        _6801 = -_3097;
    }
    else
    {
        _6802 = float3(0.0, 1.0, 0.0);
        _6801 = _3097;
    }
    float3 _3108 = dfdx(_6801);
    float3 _3110 = dfdy(_6801);
    float _3123 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_3108, _3108) + dot(_3110, _3110)), 0.180000007152557373046875), 0.0, 1.0)));
    float _4215 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _3135 = _654.sun_color.xyz * _654.sun_dir_and_intensity.w;
    float3 _6899;
    if ((_654.flags & 2u) != 0u)
    {
        float _6853;
        do
        {
            float _4259 = dot(in.world_pos - _654.camera_pos.xyz, _666.forward_falloff.xyz);
            if (_4259 >= _666.splits.w)
            {
                _6853 = 1.0;
                break;
            }
            int _4280 = (_4259 > _666.splits.z) ? 3 : ((_4259 > _666.splits.y) ? 2 : int(_4259 > _666.splits.x));
            float4x4 _4231 = transpose(_666.cascade_vp[_4280]);
            float _6821;
            do
            {
                float _4377 = (_4280 < 0) ? _654.shadow_texel_bias.z : _654.shadow_texel_bias.x;
                float _6803;
                if (_4280 < 0)
                {
                    float _4389 = fast::max(_654.lamp_dir_outer[_654.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _6803 = (((fast::max(0.0, (_666.cascade_vp[_4280] * float4(in.world_pos, 1.0)).w) * _4377) * 2.0) * sqrt(fast::clamp(1.0 - (_4389 * _4389), 0.0, 1.0))) / _4389;
                }
                else
                {
                    _6803 = _666.world_texel[max(0, _4280)];
                }
                float4 _4436 = _666.cascade_vp[_4280] * float4(in.world_pos + (_6802 * ((_6803 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6802, _654.sun_dir_and_intensity.xyz) * dot(_6802, _654.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _4339 = _4436;
                if (_4339.w <= 0.0)
                {
                    _6821 = 1.0;
                    break;
                }
                float3 _4447 = _4436.xyz / float3(_4339.w);
                float3 _4340 = _4447;
                float2 _4452 = (_4447.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_4452 < float2(0.0)) || any(_4452 > float2(1.0))) || (_4340.z < 0.0)) || (_4340.z > 1.0))
                {
                    _6821 = 1.0;
                    break;
                }
                float4 _4476 = _666.cascade_vp[_4280] * float4(_3068, 0.0);
                float4 _4342 = _4476;
                float4 _4483 = _666.cascade_vp[_4280] * float4(_3070, 0.0);
                float4 _4343 = _4483;
                float3 _4344 = (_4476.xyz - (_4447 * _4342.w)) * float3(0.5, -0.5, 1.0);
                float3 _4345 = (_4483.xyz - (_4447 * _4343.w)) * float3(0.5, -0.5, 1.0);
                float _4510 = (_4344.x * _4345.y) - (_4344.y * _4345.x);
                float2 _4542 = select(fast::clamp(float2((_4344.z * _4345.y) - (_4344.y * _4345.z), (_4344.x * _4345.z) - (_4344.z * _4345.x)) / float2(_4510), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4510) < 9.9999999600419720025001879548654e-13));
                float _4559 = (_4340.z - ((_4280 < 0) ? _654.shadow_texel_bias.w : _654.shadow_texel_bias.y)) - dot(abs(_4542), float2(_4377) * 0.550000011920928955078125);
                float _6810;
                if ((_666.up_pcss.w > 0.0) && (_4280 <= 0))
                {
                    float _6805;
                    float _6806;
                    _6806 = 0.0;
                    _6805 = 0.0;
                    float _7056;
                    float _7057;
                    for (int _6804 = 0; _6804 < 16; _6806 = _7057, _6805 = _7056, _6804++)
                    {
                        float _4688 = (float(_6804) * 2.3999631404876708984375) + _4215;
                        float2 _4577 = (float2(cos(_4688), sin(_4688)) * sqrt((float(_6804) + 0.5) * 0.0625)) * (6.0 * _4377);
                        float2 _4580 = _4452 + _4577;
                        float _6816;
                        do
                        {
                            if (_4280 < 0)
                            {
                                _6816 = spot_depth.sample(spot_samp, _4580, level(0.0)).x;
                                break;
                            }
                            float3 _4723 = float3(_4580, float(_4280));
                            _6816 = sun_depth.sample(sun_samp, _4723.xy, uint(rint(_4723.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_6816 < (_4559 + dot(_4542, _4577)))
                        {
                            _7057 = _6806 + ((_4280 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6816 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _654.lamp_pos_radius[min(5u, _654.shadow_lamp)].w)))))) : _6816);
                            _7056 = _6805 + 1.0;
                        }
                        else
                        {
                            _7057 = _6806;
                            _7056 = _6805;
                        }
                    }
                    float _6811;
                    if (_6805 > 0.0)
                    {
                        float _4622 = _6806 / _6805;
                        _6811 = fast::clamp(0.800000011920928955078125 + (((_4280 < 0) ? ((_4339.w - _4622) / fast::max(_4622, 0.1500000059604644775390625)) : ((_4340.z - _4622) / length(_4231[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _6811 = 1.7000000476837158203125;
                    }
                    _6810 = _6811;
                }
                else
                {
                    _6810 = 1.7000000476837158203125;
                }
                float _6808;
                _6808 = 0.0;
                float _4672;
                for (int _6807 = 0; _6807 < 16; _6808 = _4672, _6807++)
                {
                    float _4735 = (float(_6807) * 2.3999631404876708984375) + _4215;
                    float2 _4659 = (float2(cos(_4735), sin(_4735)) * sqrt((float(_6807) + 0.5) * 0.0625)) * (_4377 * _6810);
                    float2 _4667 = _4452 + _4659;
                    float _6813;
                    do
                    {
                        if (_4280 < 0)
                        {
                            _6813 = spot_depth.sample(spot_samp, _4667, level(0.0)).x;
                            break;
                        }
                        float3 _4770 = float3(_4667, float(_4280));
                        _6813 = sun_depth.sample(sun_samp, _4770.xy, uint(rint(_4770.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _4672 = _6808 + step(_4559 + dot(_4542, _4659), _6813);
                }
                _6821 = _6808 * 0.0625;
                break;
            } while(false);
            float _4303 = smoothstep(_666.splits[_4280] * 0.89999997615814208984375, _666.splits[_4280], _4259);
            float _6852;
            if (_4303 > 0.0)
            {
                float _6851;
                if (_4280 < 3)
                {
                    int _4311 = _4280 + 1;
                    int _4313 = _4280 + 1;
                    float4x4 _4241 = transpose(_666.cascade_vp[_4313]);
                    float _6840;
                    do
                    {
                        float _4820 = (_4311 < 0) ? _654.shadow_texel_bias.z : _654.shadow_texel_bias.x;
                        float _6822;
                        if (_4311 < 0)
                        {
                            float _4832 = fast::max(_654.lamp_dir_outer[_654.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _6822 = (((fast::max(0.0, (_666.cascade_vp[_4313] * float4(in.world_pos, 1.0)).w) * _4820) * 2.0) * sqrt(fast::clamp(1.0 - (_4832 * _4832), 0.0, 1.0))) / _4832;
                        }
                        else
                        {
                            _6822 = _666.world_texel[max(0, _4311)];
                        }
                        float4 _4879 = _666.cascade_vp[_4313] * float4(in.world_pos + (_6802 * ((_6822 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6802, _654.sun_dir_and_intensity.xyz) * dot(_6802, _654.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _4782 = _4879;
                        if (_4782.w <= 0.0)
                        {
                            _6840 = 1.0;
                            break;
                        }
                        float3 _4890 = _4879.xyz / float3(_4782.w);
                        float3 _4783 = _4890;
                        float2 _4895 = (_4890.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4895 < float2(0.0)) || any(_4895 > float2(1.0))) || (_4783.z < 0.0)) || (_4783.z > 1.0))
                        {
                            _6840 = 1.0;
                            break;
                        }
                        float4 _4919 = _666.cascade_vp[_4313] * float4(_3068, 0.0);
                        float4 _4785 = _4919;
                        float4 _4926 = _666.cascade_vp[_4313] * float4(_3070, 0.0);
                        float4 _4786 = _4926;
                        float3 _4787 = (_4919.xyz - (_4890 * _4785.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4788 = (_4926.xyz - (_4890 * _4786.w)) * float3(0.5, -0.5, 1.0);
                        float _4953 = (_4787.x * _4788.y) - (_4787.y * _4788.x);
                        float2 _4985 = select(fast::clamp(float2((_4787.z * _4788.y) - (_4787.y * _4788.z), (_4787.x * _4788.z) - (_4787.z * _4788.x)) / float2(_4953), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4953) < 9.9999999600419720025001879548654e-13));
                        float _5002 = (_4783.z - ((_4311 < 0) ? _654.shadow_texel_bias.w : _654.shadow_texel_bias.y)) - dot(abs(_4985), float2(_4820) * 0.550000011920928955078125);
                        float _6829;
                        if ((_666.up_pcss.w > 0.0) && (_4311 <= 0))
                        {
                            float _6824;
                            float _6825;
                            _6825 = 0.0;
                            _6824 = 0.0;
                            float _7061;
                            float _7062;
                            for (int _6823 = 0; _6823 < 16; _6825 = _7062, _6824 = _7061, _6823++)
                            {
                                float _5131 = (float(_6823) * 2.3999631404876708984375) + _4215;
                                float2 _5020 = (float2(cos(_5131), sin(_5131)) * sqrt((float(_6823) + 0.5) * 0.0625)) * (6.0 * _4820);
                                float2 _5023 = _4895 + _5020;
                                float _6835;
                                do
                                {
                                    if (_4311 < 0)
                                    {
                                        _6835 = spot_depth.sample(spot_samp, _5023, level(0.0)).x;
                                        break;
                                    }
                                    float3 _5166 = float3(_5023, float(_4311));
                                    _6835 = sun_depth.sample(sun_samp, _5166.xy, uint(rint(_5166.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6835 < (_5002 + dot(_4985, _5020)))
                                {
                                    _7062 = _6825 + ((_4311 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6835 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _654.lamp_pos_radius[min(5u, _654.shadow_lamp)].w)))))) : _6835);
                                    _7061 = _6824 + 1.0;
                                }
                                else
                                {
                                    _7062 = _6825;
                                    _7061 = _6824;
                                }
                            }
                            float _6830;
                            if (_6824 > 0.0)
                            {
                                float _5065 = _6825 / _6824;
                                _6830 = fast::clamp(0.800000011920928955078125 + (((_4311 < 0) ? ((_4782.w - _5065) / fast::max(_5065, 0.1500000059604644775390625)) : ((_4783.z - _5065) / length(_4241[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6830 = 1.7000000476837158203125;
                            }
                            _6829 = _6830;
                        }
                        else
                        {
                            _6829 = 1.7000000476837158203125;
                        }
                        float _6827;
                        _6827 = 0.0;
                        float _5115;
                        for (int _6826 = 0; _6826 < 16; _6827 = _5115, _6826++)
                        {
                            float _5178 = (float(_6826) * 2.3999631404876708984375) + _4215;
                            float2 _5102 = (float2(cos(_5178), sin(_5178)) * sqrt((float(_6826) + 0.5) * 0.0625)) * (_4820 * _6829);
                            float2 _5110 = _4895 + _5102;
                            float _6832;
                            do
                            {
                                if (_4311 < 0)
                                {
                                    _6832 = spot_depth.sample(spot_samp, _5110, level(0.0)).x;
                                    break;
                                }
                                float3 _5213 = float3(_5110, float(_4311));
                                _6832 = sun_depth.sample(sun_samp, _5213.xy, uint(rint(_5213.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _5115 = _6827 + step(_5002 + dot(_4985, _5102), _6832);
                        }
                        _6840 = _6827 * 0.0625;
                        break;
                    } while(false);
                    _6851 = _6840;
                }
                else
                {
                    _6851 = 1.0;
                }
                _6852 = mix(_6821, _6851, _4303);
            }
            else
            {
                _6852 = _6821;
            }
            _6853 = _6852;
            break;
        } while(false);
        _6899 = _3135 * _6853;
    }
    else
    {
        _6899 = _3135;
    }
    float _5243 = fast::clamp(dot(_6801, _654.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _5247 = fast::max(dot(_6801, _2937), 9.9999997473787516355514526367188e-05);
    float3 _5260 = (_2937 + _654.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2937 + _654.sun_dir_and_intensity.xyz, _2937 + _654.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _5264 = fast::clamp(dot(_6801, _5260), 0.0, 1.0);
    float _5267 = _3123 * _3123;
    float _5270 = _5267 * _5267;
    float _5280 = (1.0 - (_5264 * _5264)) + ((_5264 * _5264) * _5270);
    float3 _3156 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2937, _5260), 0.0, 1.0), 5.0))) * ((_5270 / ((3.1415927410125732421875 * _5280) * _5280)) * (0.5 / fast::max((_5243 * sqrt(((_5247 * _5247) * (1.0 - _5270)) + _5270)) + (_5247 * sqrt(((_5243 * _5243) * (1.0 - _5270)) + _5270)), 9.9999999747524270787835121154785e-07)))) * _5243) * _6899;
    float3 _3164 = (_6899 * fast::clamp(dot(_6802, _654.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _6934;
    float3 _6960;
    if ((_654.flags & 8u) != 0u)
    {
        float3 _6935;
        float3 _6961;
        _6961 = _3156;
        _6935 = _3164;
        float3 _3203;
        float3 _3213;
        for (uint _6923 = 0u; _6923 < min(6u, _654.lamp_count); _6961 = _3203, _6935 = _3213, _6923++)
        {
            float3 _5519 = _654.lamp_pos_radius[_6923].xyz - in.world_pos;
            float _5523 = fast::max(dot(_5519, _5519), 9.9999999747524270787835121154785e-07);
            float3 _5527 = _5519 * rsqrt(_5523);
            float _5536 = _5523 / fast::max(_654.lamp_pos_radius[_6923].w * _654.lamp_pos_radius[_6923].w, 9.9999999747524270787835121154785e-07);
            float _5541 = fast::clamp(1.0 - (_5536 * _5536), 0.0, 1.0);
            float _5547 = (_5541 * _5541) / fast::max(_5523, 0.00999999977648258209228515625);
            float _6994;
            if (_654.lamp_inner_spot[_6923].y > 0.5)
            {
                float _5573 = _5547 * smoothstep(_654.lamp_dir_outer[_6923].w, fast::max(_654.lamp_dir_outer[_6923].w + 9.9999997473787516355514526367188e-06, _654.lamp_inner_spot[_6923].x), dot(-_5527, _654.lamp_dir_outer[_6923].xyz));
                float _6995;
                if (_6923 == _654.shadow_lamp)
                {
                    float _6984;
                    do
                    {
                        float _5650 = fast::max(_654.lamp_dir_outer[_654.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _5697 = _654.spot_light_vp * float4(in.world_pos + (_6802 * ((((((fast::max(0.0, (_654.spot_light_vp * float4(in.world_pos, 1.0)).w) * _654.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_5650 * _5650), 0.0, 1.0))) / _5650) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6802, _5527) * dot(_6802, _5527)), 0.0, 1.0)))), 1.0);
                        float4 _5600 = _5697;
                        if (_5600.w <= 0.0)
                        {
                            _6984 = 1.0;
                            break;
                        }
                        float3 _5708 = _5697.xyz / float3(_5600.w);
                        float3 _5601 = _5708;
                        float2 _5713 = (_5708.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5713 < float2(0.0)) || any(_5713 > float2(1.0))) || (_5601.z < 0.0)) || (_5601.z > 1.0))
                        {
                            _6984 = 1.0;
                            break;
                        }
                        float4 _5737 = _654.spot_light_vp * float4(_3068, 0.0);
                        float4 _5603 = _5737;
                        float4 _5744 = _654.spot_light_vp * float4(_3070, 0.0);
                        float4 _5604 = _5744;
                        float3 _5605 = (_5737.xyz - (_5708 * _5603.w)) * float3(0.5, -0.5, 1.0);
                        float3 _5606 = (_5744.xyz - (_5708 * _5604.w)) * float3(0.5, -0.5, 1.0);
                        float _5771 = (_5605.x * _5606.y) - (_5605.y * _5606.x);
                        float2 _5803 = select(fast::clamp(float2((_5605.z * _5606.y) - (_5605.y * _5606.z), (_5605.x * _5606.z) - (_5605.z * _5606.x)) / float2(_5771), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5771) < 9.9999999600419720025001879548654e-13));
                        float _5820 = (_5601.z - _654.shadow_texel_bias.w) - dot(abs(_5803), float2(_654.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _6973;
                        if (_666.up_pcss.w > 0.0)
                        {
                            float _6968;
                            float _6969;
                            _6969 = 0.0;
                            _6968 = 0.0;
                            float _7079;
                            float _7080;
                            for (int _6967 = 0; _6967 < 16; _6969 = _7080, _6968 = _7079, _6967++)
                            {
                                float _5974;
                                float _5949 = (float(_6967) * 2.3999631404876708984375) + _4215;
                                float2 _5838 = (float2(cos(_5949), sin(_5949)) * sqrt((float(_6967) + 0.5) * 0.0625)) * (6.0 * _654.shadow_texel_bias.z);
                                do
                                {
                                    _5974 = spot_depth.sample(spot_samp, (_5713 + _5838), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5974 < (_5820 + dot(_5803, _5838)))
                                {
                                    _7080 = _6969 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5974 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _654.lamp_pos_radius[min(5u, _654.shadow_lamp)].w))))));
                                    _7079 = _6968 + 1.0;
                                }
                                else
                                {
                                    _7080 = _6969;
                                    _7079 = _6968;
                                }
                            }
                            float _6974;
                            if (_6968 > 0.0)
                            {
                                float _5883 = _6969 / _6968;
                                _6974 = fast::clamp(0.800000011920928955078125 + (((_5600.w - _5883) / fast::max(_5883, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6974 = 1.7000000476837158203125;
                            }
                            _6973 = _6974;
                        }
                        else
                        {
                            _6973 = 1.7000000476837158203125;
                        }
                        float _6971;
                        _6971 = 0.0;
                        float _5933;
                        for (int _6970 = 0; _6970 < 16; _6971 = _5933, _6970++)
                        {
                            float _6021;
                            float _5996 = (float(_6970) * 2.3999631404876708984375) + _4215;
                            float2 _5920 = (float2(cos(_5996), sin(_5996)) * sqrt((float(_6970) + 0.5) * 0.0625)) * (_654.shadow_texel_bias.z * _6973);
                            do
                            {
                                _6021 = spot_depth.sample(spot_samp, (_5713 + _5920), level(0.0)).x;
                                break;
                            } while(false);
                            _5933 = _6971 + step(_5820 + dot(_5803, _5920), _6021);
                        }
                        _6984 = _6971 * 0.0625;
                        break;
                    } while(false);
                    _6995 = _5573 * _6984;
                }
                else
                {
                    _6995 = _5573;
                }
                _6994 = _6995;
            }
            else
            {
                _6994 = _5547;
            }
            float3 _3194 = (_654.lamp_color_intensity[_6923].xyz * _654.lamp_color_intensity[_6923].w) * _6994;
            float _6061 = fast::clamp(dot(_6801, _5527), 0.0, 1.0);
            float _6065 = fast::max(dot(_6801, _2937), 9.9999997473787516355514526367188e-05);
            float3 _6078 = (_2937 + _5527) * rsqrt(fast::max(dot(_2937 + _5527, _2937 + _5527), 9.9999999392252902907785028219223e-09));
            float _6082 = fast::clamp(dot(_6801, _6078), 0.0, 1.0);
            float _6085 = _3123 * _3123;
            float _6088 = _6085 * _6085;
            float _6098 = (1.0 - (_6082 * _6082)) + ((_6082 * _6082) * _6088);
            _3203 = _6961 + ((((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2937, _6078), 0.0, 1.0), 5.0))) * ((_6088 / ((3.1415927410125732421875 * _6098) * _6098)) * (0.5 / fast::max((_6061 * sqrt(((_6065 * _6065) * (1.0 - _6088)) + _6088)) + (_6065 * sqrt(((_6061 * _6061) * (1.0 - _6088)) + _6088)), 9.9999999747524270787835121154785e-07)))) * _6061) * _3194);
            _3213 = _6935 + ((_3194 * fast::clamp(dot(_6802, _5527), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _6960 = _6961;
        _6934 = _6935;
    }
    else
    {
        _6960 = _3156;
        _6934 = _3164;
    }
    float3 _2855 = reflect(-_2937, _6801);
    _2855.y = abs(_2855.y);
    float3 _6953;
    float3 _6954;
    if ((_654.flags & 16u) != 0u)
    {
        float3 _3241 = env_tex.sample(env_samp, _2855, level(_3123 * _654.max_lod)).xyz;
        float3 _6936;
        do
        {
            if (_654.weather.w <= 0.0)
            {
                _6936 = _3241;
                break;
            }
            _6936 = mix(_3241, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_3241, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_654.weather.w));
            break;
        } while(false);
        float3 _2859 = _6802;
        float3 _6426 = ((((_654.sh[0].xyz * 0.2820949852466583251953125) + ((((_654.sh[1].xyz * _2859.y) + (_654.sh[2].xyz * _2859.z)) + (_654.sh[3].xyz * _2859.x)) * 0.48860299587249755859375)) + (((((_654.sh[4].xyz * _2859.x) * _2859.y) + ((_654.sh[5].xyz * _2859.y) * _2859.z)) + ((_654.sh[7].xyz * _2859.x) * _2859.z)) * 1.09254801273345947265625)) + ((_654.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2859.z) * _2859.z) - 1.0))) + ((_654.sh[8].xyz * 0.546274006366729736328125) * ((_2859.x * _2859.x) - (_2859.y * _2859.y)));
        float3 _6427 = fast::max(float3(0.0), _6426);
        float3 _6938;
        do
        {
            if (_654.weather.w <= 0.0)
            {
                _6938 = _6427;
                break;
            }
            _6938 = mix(_6427, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6427, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_654.weather.w));
            break;
        } while(false);
        _6954 = _6936 * _654.ibl_strength;
        _6953 = _6934 + ((_6938 * _654.ibl_strength) * float3(0.3183098733425140380859375));
    }
    else
    {
        float3 _2860 = _2855;
        float3 _6468 = mix(_654.hemi_ground.xyz, _654.hemi_sky.xyz, float3((_2860.y * 0.5) + 0.5));
        float3 _6927;
        do
        {
            if (_654.weather.w <= 0.0)
            {
                _6927 = _6468;
                break;
            }
            _6927 = mix(_6468, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6468, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_654.weather.w));
            break;
        } while(false);
        float3 _2861 = _6802;
        float3 _6508 = mix(_654.hemi_ground.xyz, _654.hemi_sky.xyz, float3((_2861.y * 0.5) + 0.5));
        float3 _6931;
        do
        {
            if (_654.weather.w <= 0.0)
            {
                _6931 = _6508;
                break;
            }
            _6931 = mix(_6508, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6508, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_654.weather.w));
            break;
        } while(false);
        _6954 = _6927;
        _6953 = _6934 + _6931;
    }
    float3 _3274 = exp((float3(2.400000095367431640625, 0.85000002384185791015625, 0.449999988079071044921875) / float3(fast::max(_2005.shallow_clarity.w, 0.0500000007450580596923828125))) * (-(_2956 / sqrt(1.0 - ((1.0 - (_2792.y * _2792.y)) * 0.56277787685394287109375)))));
    float _3289 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_6801, _2937), 0.0, 1.0), 5.0);
    float _3294 = 0.819999992847442626953125 * dot(_3274, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
    float _3295 = 1.0 - _3294;
    float _3405 = fast::clamp(0.5 + (1.60000002384185791015625 * (_2799.x + _2801.y)), 0.0, 1.0);
    float _3431 = fast::max((_2005.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_2005.deep_foam.w, 0.0199999995529651641845703125), fast::max(_2956 + ((_2005.depth_wave.w > 9.9999997473787516355514526367188e-06) ? ((0.07999999821186065673828125 * sin((in.world_pos.x * 2.099999904632568359375) + (_2005.ripple.z * 1.39999997615814208984375))) * cos((in.world_pos.z * 1.7999999523162841796875) - (_2005.ripple.z * 1.10000002384185791015625))) : 0.0), 0.0))) * mix(0.550000011920928955078125, 1.4500000476837158203125, _3405)) : 0.0, (_2005.depth_wave.w > 9.9999997473787516355514526367188e-06) ? (smoothstep(0.25, 0.75, fast::max(in.wave_meta.y, _6794) * mix(0.5, 1.2999999523162841796875, _3405)) * 0.85000002384185791015625) : 0.0);
    float3 _3440 = mix(((((((mix(_2005.deep_foam.xyz, _2005.shallow_clarity.xyz, _3274) * _6953) + (_2005.shallow_clarity.xyz * _2005.foam_emissive.w)) * _3295) * (0.980000019073486328125 - _3289)) + (((((_2005.shallow_clarity.xyz * _6899) * ((powr(fast::clamp(dot(_2937, -_654.sun_dir_and_intensity.xyz), 0.0, 1.0), 4.0) * 0.64999997615814208984375) + 0.20000000298023223876953125)) * ((_2005.depth_wave.w > 9.9999997473787516355514526367188e-06) ? fast::clamp(((in.wave_meta.x / _2005.depth_wave.w) * 0.5) + 0.5, 0.0, 1.0) : 0.0)) * powr(1.0 - fast::clamp(dot(_6801, _2937), 0.0, 1.0), 2.0)) * _3295)) + (_6954 * (0.0199999995529651641845703125 + _3289))) + (_6960 * _2005.ripple.w), _2005.foam_emissive.xyz * _6953, float3(_3431));
    float _3443 = mix(1.0 - (_3294 * (0.980000019073486328125 - _3289)), 1.0, _3431);
    float3 _2881 = _2926;
    float3 _6965;
    do
    {
        float _6557 = fast::clamp(_654.art_haze_amount.w, 0.0, 1.0);
        if (_6557 > 0.0)
        {
            float _6563 = fast::max(_666.forward_falloff.w, 0.0);
            float _6569 = fast::clamp((-_2881.y) * _6563, -40.0, 40.0);
            float _6634 = fast::clamp(dot(-_2937, _654.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _6637 = _6634 * _6634;
            float _6640 = _6637 * _6637;
            _6965 = mix((mix(select(_654.art_haze_amount.xyz, _654.fog_color_density.xyz, bool3((_654.flags & 1u) != 0u)), _654.art_haze_amount.xyz, float3(_6557)) + (((_654.sun_color.xyz * fast::min(fast::max(_654.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_6640 * _6640))) * _3443, _3440, float3(exp(-fast::clamp((((((((_654.flags & 1u) != 0u) ? fast::max(_654.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _6557))) + (_6557 * 0.02199999988079071044921875)) * exp(fast::clamp((_666.right_base.w - _654.camera_pos.y) * _6563, -40.0, 40.0))) * length(_2926)) * ((abs(_6569) < 0.001000000047497451305389404296875) ? (1.0 - (_6569 * 0.5)) : ((1.0 - exp(-_6569)) / _6569)), 0.0, 60.0))));
            break;
        }
        float3 _6964;
        if (((_654.flags & 1u) != 0u) && (_654.fog_color_density.w > 0.0))
        {
            float _6684 = fast::max(_666.forward_falloff.w, 0.0);
            float _6690 = fast::clamp((-_2881.y) * _6684, -40.0, 40.0);
            _6964 = mix((_654.fog_color_density.xyz + (((_654.sun_color.xyz * _654.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2937, _654.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _3443, _3440, float3(exp(((-(_654.fog_color_density.w * exp(fast::clamp((_666.right_base.w - _654.camera_pos.y) * _6684, -40.0, 40.0)))) * length(_2926)) * ((abs(_6690) < 0.001000000047497451305389404296875) ? (1.0 - (_6690 * 0.5)) : ((1.0 - exp(-_6690)) / _6690)))));
        }
        else
        {
            _6964 = _3440;
        }
        _6965 = _6964;
        break;
    } while(false);
    out._entryPointOutput = float4(_6965, _3443) * smoothstep(0.0, 0.119999997317790985107421875, _2956);
    return out;
}
