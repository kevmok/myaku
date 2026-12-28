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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant WaterFragUniform& _1870 [[buffer(0)]], constant PbrSceneUniform& _654 [[buffer(1)]], constant CascadeUniform& _666 [[buffer(2)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> ripple_tex [[texture(1)]], texturecube<float> env_tex [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], sampler scene_depth_samp [[sampler(0)]], sampler ripple_samp [[sampler(1)]], sampler env_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _2756 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _654.inv_screen), level(0.0));
    float _2757 = _2756.x;
    bool _3328 = (_1870.depth_wave.z > 0.5) ? (_2757 == 1.0) : (_2757 == 0.0);
    float3 _2648 = _1870.depth_wave.xyz;
    float _6512;
    do
    {
        if (_2648.z > 0.5)
        {
            _6512 = (_2648.y - _2757) / _2648.x;
            break;
        }
        float _3350 = _2757 + _2648.x;
        _6512 = _2648.y / ((_3350 == 0.0) ? 1.0 : _3350);
        break;
    } while(false);
    float3 _2651 = _1870.depth_wave.xyz;
    float _6513;
    do
    {
        if (_2651.z > 0.5)
        {
            _6513 = (_2651.y - gl_FragCoord.z) / _2651.x;
            break;
        }
        float _3381 = gl_FragCoord.z + _2651.x;
        _6513 = _2651.y / ((_3381 == 0.0) ? 1.0 : _3381);
        break;
    } while(false);
    if ((!_3328) && (_6512 < (_6513 - 9.9999997473787516355514526367188e-05)))
    {
        discard_fragment();
    }
    float3 _2787 = _654.camera_pos.xyz - in.world_pos;
    float3 _2798 = select(fast::normalize(_2787), -_666.forward_falloff.xyz, bool3(_1870.depth_wave.z > 0.5));
    float3 _2653 = _2798;
    float _2817 = _3328 ? 1000000.0 : ((fast::max(_6512 - _6513, 0.0) / fast::max(dot(-_2798, _666.forward_falloff.xyz), 0.001000000047497451305389404296875)) * abs(_2653.y));
    float2 _2846 = in.world_pos.xz * _1870.ripple.x;
    float2 _2659 = _2846;
    float3 _2660 = (ripple_tex.sample(ripple_samp, (_2846 + (float2(0.819999992847442626953125, 0.569999992847442626953125) * (_1870.ripple.z * _1870.ripple.y)))).xyz * 2.0) - float3(1.0);
    float3 _2662 = (ripple_tex.sample(ripple_samp, ((float2((_2659.x * 0.800000011920928955078125) - (_2659.y * 0.60000002384185791015625), (_2659.x * 0.60000002384185791015625) + (_2659.y * 0.800000011920928955078125)) * 0.61000001430511474609375) + (float2(-0.61000001430511474609375, 0.790000021457672119140625) * ((_1870.ripple.z * _1870.ripple.y) * 0.730000019073486328125)))).xyz * 2.0) - float3(1.0);
    float _6520;
    float3 _6521;
    do
    {
        if (_1870.depth_wave.w <= 9.9999997473787516355514526367188e-06)
        {
            _6521 = float3(0.0, 1.0, 0.0);
            _6520 = 0.0;
            break;
        }
        float3 _6515;
        float3 _6516;
        float _6517;
        float _6518;
        float _6519;
        _6519 = 0.0;
        _6518 = 1.0;
        _6517 = 1.0;
        _6516 = float3(1.0, 0.0, 0.0);
        _6515 = float3(0.0, 0.0, 1.0);
        float3 _3535;
        float3 _3558;
        float _3567;
        float _3576;
        float _3585;
        for (int _6514 = 0; _6514 < 4; _6519 = _3585, _6518 = _3576, _6517 = _3567, _6516 = _3535, _6515 = _3558, _6514++)
        {
            float _3436 = 6.283185482025146484375 / _237[_6514];
            float _3447 = _3436 * (_1870.depth_wave.w * _255[_6514]);
            float2 _3409 = _296[_6514];
            float _3469 = (_3436 * dot(_296[_6514], in.world_pos.xz)) + ((sqrt(1.5613100528717041015625 * _237[_6514]) * _3436) * _1870.ripple.z);
            float _3509 = (fast::min(_270[_6514], 0.85000002384185791015625 / fast::max(_3447 * 4.0, 9.9999997473787516355514526367188e-05)) * _3447) * sin(_3469);
            float _3512 = _3447 * cos(_3469);
            _3535 = _6516 + float3(((-_3409.x) * _3409.x) * _3509, _3409.x * _3512, ((-_3409.x) * _3409.y) * _3509);
            _3558 = _6515 + float3(((-_3409.x) * _3409.y) * _3509, _3409.y * _3512, ((-_3409.y) * _3409.y) * _3509);
            _3567 = _6517 - ((_3409.x * _3409.x) * _3509);
            _3576 = _6518 - ((_3409.y * _3409.y) * _3509);
            _3585 = _6519 - ((_3409.x * _3409.y) * _3509);
        }
        _6521 = fast::normalize(cross(_6515, _6516));
        _6520 = fast::clamp(1.0 - ((_6517 * _6518) - (_6519 * _6519)), 0.0, 1.0);
        break;
    } while(false);
    float3 _6505 = _6521;
    float2 _2669 = (float2(_2660.x, -_2660.y) + float2((_2662.x * 0.800000011920928955078125) - (_2662.y * 0.60000002384185791015625), -((_2662.x * 0.60000002384185791015625) + (_2662.y * 0.800000011920928955078125)))) + (float2(_6505.x, _6505.z) / float2(fast::max(_6505.y, 0.25)));
    float3 _2929 = dfdx(in.world_pos);
    float3 _2931 = dfdy(in.world_pos);
    if (_654.weather.y > 0.0)
    {
        float2 _6526;
        do
        {
            float _3638 = _654.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_2929), length(_2931))));
            if (_3638 <= 0.0)
            {
                _6526 = float2(0.0);
                break;
            }
            float2 _3647 = in.world_pos.xz * 1.35000002384185791015625;
            float4 _3616 = fast::clamp(float4(_654.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
            float3 _3785 = fract(floor(_3647).xyx * 0.103100001811981201171875);
            float3 _3779 = _3785 + float3(dot(_3785, _3785.yzx + float3(33.3300018310546875)));
            float _3803 = fract((_3779.x + _3779.y) * _3779.z);
            float2 _3742 = (fract(_3647) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _3803) - float2(0.5)) * 0.180000007152557373046875);
            float _3744 = length(_3742);
            float _3748 = fract((_654.sun_color.w * 1.5499999523162841796875) + _3803);
            float _3752 = _3744 - (0.310000002384185791015625 * _3748);
            float _3757 = fast::clamp(1.0 - (abs(_3752) * 10.5263156890869140625), 0.0, 1.0);
            float2 _3778 = _3742 * (((_3616.x * (((smoothstep(0.0, 0.07999999821186065673828125, _3748) * (1.0 - _3748)) * _3757) * _3757)) * sin(_3752 * 84.0)) / fast::max(_3744, 0.001000000047497451305389404296875));
            float2 _6523;
            if (_3616.y > 0.0)
            {
                float2 _3667 = (_3647 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                float3 _3874 = fract(floor(_3667).xyx * 0.103100001811981201171875);
                float3 _3868 = _3874 + float3(dot(_3874, _3874.yzx + float3(33.3300018310546875)));
                float _3892 = fract((_3868.x + _3868.y) * _3868.z);
                float2 _3831 = (fract(_3667) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _3892) - float2(0.5)) * 0.180000007152557373046875);
                float _3833 = length(_3831);
                float _3837 = fract(((_654.sun_color.w * 1.4414999485015869140625) + 0.25) + _3892);
                float _3841 = _3833 - (0.310000002384185791015625 * _3837);
                float _3846 = fast::clamp(1.0 - (abs(_3841) * 10.5263156890869140625), 0.0, 1.0);
                _6523 = _3778 + (_3831 * (((_3616.y * (((smoothstep(0.0, 0.07999999821186065673828125, _3837) * (1.0 - _3837)) * _3846) * _3846)) * sin(_3841 * 84.0)) / fast::max(_3833, 0.001000000047497451305389404296875)));
            }
            else
            {
                _6523 = _3778;
            }
            float2 _6524;
            if (_3616.z > 0.0)
            {
                float2 _3683 = (_3647 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                float3 _3963 = fract(floor(_3683).xyx * 0.103100001811981201171875);
                float3 _3957 = _3963 + float3(dot(_3963, _3963.yzx + float3(33.3300018310546875)));
                float _3981 = fract((_3957.x + _3957.y) * _3957.z);
                float2 _3920 = (fract(_3683) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _3981) - float2(0.5)) * 0.180000007152557373046875);
                float _3922 = length(_3920);
                float _3926 = fract(((_654.sun_color.w * 1.65850007534027099609375) + 0.5) + _3981);
                float _3930 = _3922 - (0.310000002384185791015625 * _3926);
                float _3935 = fast::clamp(1.0 - (abs(_3930) * 10.5263156890869140625), 0.0, 1.0);
                _6524 = _6523 + (_3920 * (((_3616.z * (((smoothstep(0.0, 0.07999999821186065673828125, _3926) * (1.0 - _3926)) * _3935) * _3935)) * sin(_3930 * 84.0)) / fast::max(_3922, 0.001000000047497451305389404296875)));
            }
            else
            {
                _6524 = _6523;
            }
            float2 _6525;
            if (_3616.w > 0.0)
            {
                float2 _3699 = (_3647 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                float3 _4052 = fract(floor(_3699).xyx * 0.103100001811981201171875);
                float3 _4046 = _4052 + float3(dot(_4052, _4052.yzx + float3(33.3300018310546875)));
                float _4070 = fract((_4046.x + _4046.y) * _4046.z);
                float2 _4009 = (fract(_3699) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4070) - float2(0.5)) * 0.180000007152557373046875);
                float _4011 = length(_4009);
                float _4015 = fract(((_654.sun_color.w * 1.3329999446868896484375) + 0.75) + _4070);
                float _4019 = _4011 - (0.310000002384185791015625 * _4015);
                float _4024 = fast::clamp(1.0 - (abs(_4019) * 10.5263156890869140625), 0.0, 1.0);
                _6525 = _6524 + (_4009 * (((_3616.w * (((smoothstep(0.0, 0.07999999821186065673828125, _4015) * (1.0 - _4015)) * _4024) * _4024)) * sin(_4019 * 84.0)) / fast::max(_4011, 0.001000000047497451305389404296875)));
            }
            else
            {
                _6525 = _6524;
            }
            _6526 = _6525 * (0.3400000035762786865234375 * _3638);
            break;
        } while(false);
        _2669 += _6526;
    }
    float3 _2958 = fast::normalize(float3(_2669.x, fast::max(_2660.z * _2662.z, 0.20000000298023223876953125), _2669.y));
    float3 _6527;
    float3 _6528;
    if (_2653.y < 0.0)
    {
        _6528 = float3(-0.0, -1.0, -0.0);
        _6527 = -_2958;
    }
    else
    {
        _6528 = float3(0.0, 1.0, 0.0);
        _6527 = _2958;
    }
    float3 _2969 = dfdx(_6527);
    float3 _2971 = dfdy(_6527);
    float _2984 = sqrt(sqrt(fast::clamp(0.00019999999494757503271102905273438 + fast::min(0.300000011920928955078125 * (dot(_2969, _2969) + dot(_2971, _2971)), 0.180000007152557373046875), 0.0, 1.0)));
    float _4076 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float3 _2996 = _654.sun_color.xyz * _654.sun_dir_and_intensity.w;
    float3 _6625;
    if ((_654.flags & 2u) != 0u)
    {
        float _6579;
        do
        {
            float _4120 = dot(in.world_pos - _654.camera_pos.xyz, _666.forward_falloff.xyz);
            if (_4120 >= _666.splits.w)
            {
                _6579 = 1.0;
                break;
            }
            int _4141 = (_4120 > _666.splits.z) ? 3 : ((_4120 > _666.splits.y) ? 2 : int(_4120 > _666.splits.x));
            float4x4 _4092 = transpose(_666.cascade_vp[_4141]);
            float _6547;
            do
            {
                float _4238 = (_4141 < 0) ? _654.shadow_texel_bias.z : _654.shadow_texel_bias.x;
                float _6529;
                if (_4141 < 0)
                {
                    float _4250 = fast::max(_654.lamp_dir_outer[_654.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _6529 = (((fast::max(0.0, (_666.cascade_vp[_4141] * float4(in.world_pos, 1.0)).w) * _4238) * 2.0) * sqrt(fast::clamp(1.0 - (_4250 * _4250), 0.0, 1.0))) / _4250;
                }
                else
                {
                    _6529 = _666.world_texel[max(0, _4141)];
                }
                float4 _4297 = _666.cascade_vp[_4141] * float4(in.world_pos + (_6528 * ((_6529 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6528, _654.sun_dir_and_intensity.xyz) * dot(_6528, _654.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _4200 = _4297;
                if (_4200.w <= 0.0)
                {
                    _6547 = 1.0;
                    break;
                }
                float3 _4308 = _4297.xyz / float3(_4200.w);
                float3 _4201 = _4308;
                float2 _4313 = (_4308.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_4313 < float2(0.0)) || any(_4313 > float2(1.0))) || (_4201.z < 0.0)) || (_4201.z > 1.0))
                {
                    _6547 = 1.0;
                    break;
                }
                float4 _4337 = _666.cascade_vp[_4141] * float4(_2929, 0.0);
                float4 _4203 = _4337;
                float4 _4344 = _666.cascade_vp[_4141] * float4(_2931, 0.0);
                float4 _4204 = _4344;
                float3 _4205 = (_4337.xyz - (_4308 * _4203.w)) * float3(0.5, -0.5, 1.0);
                float3 _4206 = (_4344.xyz - (_4308 * _4204.w)) * float3(0.5, -0.5, 1.0);
                float _4371 = (_4205.x * _4206.y) - (_4205.y * _4206.x);
                float2 _4403 = select(fast::clamp(float2((_4205.z * _4206.y) - (_4205.y * _4206.z), (_4205.x * _4206.z) - (_4205.z * _4206.x)) / float2(_4371), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4371) < 9.9999999600419720025001879548654e-13));
                float _4420 = (_4201.z - ((_4141 < 0) ? _654.shadow_texel_bias.w : _654.shadow_texel_bias.y)) - dot(abs(_4403), float2(_4238) * 0.550000011920928955078125);
                float _6536;
                if ((_666.up_pcss.w > 0.0) && (_4141 <= 0))
                {
                    float _6531;
                    float _6532;
                    _6532 = 0.0;
                    _6531 = 0.0;
                    float _6781;
                    float _6782;
                    for (int _6530 = 0; _6530 < 16; _6532 = _6782, _6531 = _6781, _6530++)
                    {
                        float _4549 = (float(_6530) * 2.3999631404876708984375) + _4076;
                        float2 _4438 = (float2(cos(_4549), sin(_4549)) * sqrt((float(_6530) + 0.5) * 0.0625)) * (6.0 * _4238);
                        float2 _4441 = _4313 + _4438;
                        float _6542;
                        do
                        {
                            if (_4141 < 0)
                            {
                                _6542 = spot_depth.sample(spot_samp, _4441, level(0.0)).x;
                                break;
                            }
                            float3 _4584 = float3(_4441, float(_4141));
                            _6542 = sun_depth.sample(sun_samp, _4584.xy, uint(rint(_4584.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_6542 < (_4420 + dot(_4403, _4438)))
                        {
                            _6782 = _6532 + ((_4141 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6542 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _654.lamp_pos_radius[min(5u, _654.shadow_lamp)].w)))))) : _6542);
                            _6781 = _6531 + 1.0;
                        }
                        else
                        {
                            _6782 = _6532;
                            _6781 = _6531;
                        }
                    }
                    float _6537;
                    if (_6531 > 0.0)
                    {
                        float _4483 = _6532 / _6531;
                        _6537 = fast::clamp(0.800000011920928955078125 + (((_4141 < 0) ? ((_4200.w - _4483) / fast::max(_4483, 0.1500000059604644775390625)) : ((_4201.z - _4483) / length(_4092[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _6537 = 1.7000000476837158203125;
                    }
                    _6536 = _6537;
                }
                else
                {
                    _6536 = 1.7000000476837158203125;
                }
                float _6534;
                _6534 = 0.0;
                float _4533;
                for (int _6533 = 0; _6533 < 16; _6534 = _4533, _6533++)
                {
                    float _4596 = (float(_6533) * 2.3999631404876708984375) + _4076;
                    float2 _4520 = (float2(cos(_4596), sin(_4596)) * sqrt((float(_6533) + 0.5) * 0.0625)) * (_4238 * _6536);
                    float2 _4528 = _4313 + _4520;
                    float _6539;
                    do
                    {
                        if (_4141 < 0)
                        {
                            _6539 = spot_depth.sample(spot_samp, _4528, level(0.0)).x;
                            break;
                        }
                        float3 _4631 = float3(_4528, float(_4141));
                        _6539 = sun_depth.sample(sun_samp, _4631.xy, uint(rint(_4631.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _4533 = _6534 + step(_4420 + dot(_4403, _4520), _6539);
                }
                _6547 = _6534 * 0.0625;
                break;
            } while(false);
            float _4164 = smoothstep(_666.splits[_4141] * 0.89999997615814208984375, _666.splits[_4141], _4120);
            float _6578;
            if (_4164 > 0.0)
            {
                float _6577;
                if (_4141 < 3)
                {
                    int _4172 = _4141 + 1;
                    int _4174 = _4141 + 1;
                    float4x4 _4102 = transpose(_666.cascade_vp[_4174]);
                    float _6566;
                    do
                    {
                        float _4681 = (_4172 < 0) ? _654.shadow_texel_bias.z : _654.shadow_texel_bias.x;
                        float _6548;
                        if (_4172 < 0)
                        {
                            float _4693 = fast::max(_654.lamp_dir_outer[_654.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _6548 = (((fast::max(0.0, (_666.cascade_vp[_4174] * float4(in.world_pos, 1.0)).w) * _4681) * 2.0) * sqrt(fast::clamp(1.0 - (_4693 * _4693), 0.0, 1.0))) / _4693;
                        }
                        else
                        {
                            _6548 = _666.world_texel[max(0, _4172)];
                        }
                        float4 _4740 = _666.cascade_vp[_4174] * float4(in.world_pos + (_6528 * ((_6548 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6528, _654.sun_dir_and_intensity.xyz) * dot(_6528, _654.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _4643 = _4740;
                        if (_4643.w <= 0.0)
                        {
                            _6566 = 1.0;
                            break;
                        }
                        float3 _4751 = _4740.xyz / float3(_4643.w);
                        float3 _4644 = _4751;
                        float2 _4756 = (_4751.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4756 < float2(0.0)) || any(_4756 > float2(1.0))) || (_4644.z < 0.0)) || (_4644.z > 1.0))
                        {
                            _6566 = 1.0;
                            break;
                        }
                        float4 _4780 = _666.cascade_vp[_4174] * float4(_2929, 0.0);
                        float4 _4646 = _4780;
                        float4 _4787 = _666.cascade_vp[_4174] * float4(_2931, 0.0);
                        float4 _4647 = _4787;
                        float3 _4648 = (_4780.xyz - (_4751 * _4646.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4649 = (_4787.xyz - (_4751 * _4647.w)) * float3(0.5, -0.5, 1.0);
                        float _4814 = (_4648.x * _4649.y) - (_4648.y * _4649.x);
                        float2 _4846 = select(fast::clamp(float2((_4648.z * _4649.y) - (_4648.y * _4649.z), (_4648.x * _4649.z) - (_4648.z * _4649.x)) / float2(_4814), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4814) < 9.9999999600419720025001879548654e-13));
                        float _4863 = (_4644.z - ((_4172 < 0) ? _654.shadow_texel_bias.w : _654.shadow_texel_bias.y)) - dot(abs(_4846), float2(_4681) * 0.550000011920928955078125);
                        float _6555;
                        if ((_666.up_pcss.w > 0.0) && (_4172 <= 0))
                        {
                            float _6550;
                            float _6551;
                            _6551 = 0.0;
                            _6550 = 0.0;
                            float _6786;
                            float _6787;
                            for (int _6549 = 0; _6549 < 16; _6551 = _6787, _6550 = _6786, _6549++)
                            {
                                float _4992 = (float(_6549) * 2.3999631404876708984375) + _4076;
                                float2 _4881 = (float2(cos(_4992), sin(_4992)) * sqrt((float(_6549) + 0.5) * 0.0625)) * (6.0 * _4681);
                                float2 _4884 = _4756 + _4881;
                                float _6561;
                                do
                                {
                                    if (_4172 < 0)
                                    {
                                        _6561 = spot_depth.sample(spot_samp, _4884, level(0.0)).x;
                                        break;
                                    }
                                    float3 _5027 = float3(_4884, float(_4172));
                                    _6561 = sun_depth.sample(sun_samp, _5027.xy, uint(rint(_5027.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6561 < (_4863 + dot(_4846, _4881)))
                                {
                                    _6787 = _6551 + ((_4172 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6561 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _654.lamp_pos_radius[min(5u, _654.shadow_lamp)].w)))))) : _6561);
                                    _6786 = _6550 + 1.0;
                                }
                                else
                                {
                                    _6787 = _6551;
                                    _6786 = _6550;
                                }
                            }
                            float _6556;
                            if (_6550 > 0.0)
                            {
                                float _4926 = _6551 / _6550;
                                _6556 = fast::clamp(0.800000011920928955078125 + (((_4172 < 0) ? ((_4643.w - _4926) / fast::max(_4926, 0.1500000059604644775390625)) : ((_4644.z - _4926) / length(_4102[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6556 = 1.7000000476837158203125;
                            }
                            _6555 = _6556;
                        }
                        else
                        {
                            _6555 = 1.7000000476837158203125;
                        }
                        float _6553;
                        _6553 = 0.0;
                        float _4976;
                        for (int _6552 = 0; _6552 < 16; _6553 = _4976, _6552++)
                        {
                            float _5039 = (float(_6552) * 2.3999631404876708984375) + _4076;
                            float2 _4963 = (float2(cos(_5039), sin(_5039)) * sqrt((float(_6552) + 0.5) * 0.0625)) * (_4681 * _6555);
                            float2 _4971 = _4756 + _4963;
                            float _6558;
                            do
                            {
                                if (_4172 < 0)
                                {
                                    _6558 = spot_depth.sample(spot_samp, _4971, level(0.0)).x;
                                    break;
                                }
                                float3 _5074 = float3(_4971, float(_4172));
                                _6558 = sun_depth.sample(sun_samp, _5074.xy, uint(rint(_5074.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _4976 = _6553 + step(_4863 + dot(_4846, _4963), _6558);
                        }
                        _6566 = _6553 * 0.0625;
                        break;
                    } while(false);
                    _6577 = _6566;
                }
                else
                {
                    _6577 = 1.0;
                }
                _6578 = mix(_6547, _6577, _4164);
            }
            else
            {
                _6578 = _6547;
            }
            _6579 = _6578;
            break;
        } while(false);
        _6625 = _2996 * _6579;
    }
    else
    {
        _6625 = _2996;
    }
    float _5104 = fast::clamp(dot(_6527, _654.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _5108 = fast::max(dot(_6527, _2798), 9.9999997473787516355514526367188e-05);
    float3 _5121 = (_2798 + _654.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2798 + _654.sun_dir_and_intensity.xyz, _2798 + _654.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _5125 = fast::clamp(dot(_6527, _5121), 0.0, 1.0);
    float _5128 = _2984 * _2984;
    float _5131 = _5128 * _5128;
    float _5141 = (1.0 - (_5125 * _5125)) + ((_5125 * _5125) * _5131);
    float3 _3017 = (((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2798, _5121), 0.0, 1.0), 5.0))) * ((_5131 / ((3.1415927410125732421875 * _5141) * _5141)) * (0.5 / fast::max((_5104 * sqrt(((_5108 * _5108) * (1.0 - _5131)) + _5131)) + (_5108 * sqrt(((_5104 * _5104) * (1.0 - _5131)) + _5131)), 9.9999999747524270787835121154785e-07)))) * _5104) * _6625;
    float3 _3025 = (_6625 * fast::clamp(dot(_6528, _654.sun_dir_and_intensity.xyz), 0.0, 1.0)) * float3(0.3183098733425140380859375);
    float3 _6660;
    float3 _6686;
    if ((_654.flags & 8u) != 0u)
    {
        float3 _6661;
        float3 _6687;
        _6687 = _3017;
        _6661 = _3025;
        float3 _3064;
        float3 _3074;
        for (uint _6649 = 0u; _6649 < min(6u, _654.lamp_count); _6687 = _3064, _6661 = _3074, _6649++)
        {
            float3 _5380 = _654.lamp_pos_radius[_6649].xyz - in.world_pos;
            float _5384 = fast::max(dot(_5380, _5380), 9.9999999747524270787835121154785e-07);
            float3 _5388 = _5380 * rsqrt(_5384);
            float _5397 = _5384 / fast::max(_654.lamp_pos_radius[_6649].w * _654.lamp_pos_radius[_6649].w, 9.9999999747524270787835121154785e-07);
            float _5402 = fast::clamp(1.0 - (_5397 * _5397), 0.0, 1.0);
            float _5408 = (_5402 * _5402) / fast::max(_5384, 0.00999999977648258209228515625);
            float _6719;
            if (_654.lamp_inner_spot[_6649].y > 0.5)
            {
                float _5434 = _5408 * smoothstep(_654.lamp_dir_outer[_6649].w, fast::max(_654.lamp_dir_outer[_6649].w + 9.9999997473787516355514526367188e-06, _654.lamp_inner_spot[_6649].x), dot(-_5388, _654.lamp_dir_outer[_6649].xyz));
                float _6720;
                if (_6649 == _654.shadow_lamp)
                {
                    float _6709;
                    do
                    {
                        float _5511 = fast::max(_654.lamp_dir_outer[_654.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _5558 = _654.spot_light_vp * float4(in.world_pos + (_6528 * ((((((fast::max(0.0, (_654.spot_light_vp * float4(in.world_pos, 1.0)).w) * _654.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_5511 * _5511), 0.0, 1.0))) / _5511) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6528, _5388) * dot(_6528, _5388)), 0.0, 1.0)))), 1.0);
                        float4 _5461 = _5558;
                        if (_5461.w <= 0.0)
                        {
                            _6709 = 1.0;
                            break;
                        }
                        float3 _5569 = _5558.xyz / float3(_5461.w);
                        float3 _5462 = _5569;
                        float2 _5574 = (_5569.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5574 < float2(0.0)) || any(_5574 > float2(1.0))) || (_5462.z < 0.0)) || (_5462.z > 1.0))
                        {
                            _6709 = 1.0;
                            break;
                        }
                        float4 _5598 = _654.spot_light_vp * float4(_2929, 0.0);
                        float4 _5464 = _5598;
                        float4 _5605 = _654.spot_light_vp * float4(_2931, 0.0);
                        float4 _5465 = _5605;
                        float3 _5466 = (_5598.xyz - (_5569 * _5464.w)) * float3(0.5, -0.5, 1.0);
                        float3 _5467 = (_5605.xyz - (_5569 * _5465.w)) * float3(0.5, -0.5, 1.0);
                        float _5632 = (_5466.x * _5467.y) - (_5466.y * _5467.x);
                        float2 _5664 = select(fast::clamp(float2((_5466.z * _5467.y) - (_5466.y * _5467.z), (_5466.x * _5467.z) - (_5466.z * _5467.x)) / float2(_5632), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5632) < 9.9999999600419720025001879548654e-13));
                        float _5681 = (_5462.z - _654.shadow_texel_bias.w) - dot(abs(_5664), float2(_654.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _6698;
                        if (_666.up_pcss.w > 0.0)
                        {
                            float _6693;
                            float _6694;
                            _6694 = 0.0;
                            _6693 = 0.0;
                            float _6804;
                            float _6805;
                            for (int _6692 = 0; _6692 < 16; _6694 = _6805, _6693 = _6804, _6692++)
                            {
                                float _5835;
                                float _5810 = (float(_6692) * 2.3999631404876708984375) + _4076;
                                float2 _5699 = (float2(cos(_5810), sin(_5810)) * sqrt((float(_6692) + 0.5) * 0.0625)) * (6.0 * _654.shadow_texel_bias.z);
                                do
                                {
                                    _5835 = spot_depth.sample(spot_samp, (_5574 + _5699), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5835 < (_5681 + dot(_5664, _5699)))
                                {
                                    _6805 = _6694 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5835 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _654.lamp_pos_radius[min(5u, _654.shadow_lamp)].w))))));
                                    _6804 = _6693 + 1.0;
                                }
                                else
                                {
                                    _6805 = _6694;
                                    _6804 = _6693;
                                }
                            }
                            float _6699;
                            if (_6693 > 0.0)
                            {
                                float _5744 = _6694 / _6693;
                                _6699 = fast::clamp(0.800000011920928955078125 + (((_5461.w - _5744) / fast::max(_5744, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6699 = 1.7000000476837158203125;
                            }
                            _6698 = _6699;
                        }
                        else
                        {
                            _6698 = 1.7000000476837158203125;
                        }
                        float _6696;
                        _6696 = 0.0;
                        float _5794;
                        for (int _6695 = 0; _6695 < 16; _6696 = _5794, _6695++)
                        {
                            float _5882;
                            float _5857 = (float(_6695) * 2.3999631404876708984375) + _4076;
                            float2 _5781 = (float2(cos(_5857), sin(_5857)) * sqrt((float(_6695) + 0.5) * 0.0625)) * (_654.shadow_texel_bias.z * _6698);
                            do
                            {
                                _5882 = spot_depth.sample(spot_samp, (_5574 + _5781), level(0.0)).x;
                                break;
                            } while(false);
                            _5794 = _6696 + step(_5681 + dot(_5664, _5781), _5882);
                        }
                        _6709 = _6696 * 0.0625;
                        break;
                    } while(false);
                    _6720 = _5434 * _6709;
                }
                else
                {
                    _6720 = _5434;
                }
                _6719 = _6720;
            }
            else
            {
                _6719 = _5408;
            }
            float3 _3055 = (_654.lamp_color_intensity[_6649].xyz * _654.lamp_color_intensity[_6649].w) * _6719;
            float _5922 = fast::clamp(dot(_6527, _5388), 0.0, 1.0);
            float _5926 = fast::max(dot(_6527, _2798), 9.9999997473787516355514526367188e-05);
            float3 _5939 = (_2798 + _5388) * rsqrt(fast::max(dot(_2798 + _5388, _2798 + _5388), 9.9999999392252902907785028219223e-09));
            float _5943 = fast::clamp(dot(_6527, _5939), 0.0, 1.0);
            float _5946 = _2984 * _2984;
            float _5949 = _5946 * _5946;
            float _5959 = (1.0 - (_5943 * _5943)) + ((_5943 * _5943) * _5949);
            _3064 = _6687 + ((((float3(0.0199999995529651641845703125) + (float3(0.980000019073486328125) * powr(1.0 - fast::clamp(dot(_2798, _5939), 0.0, 1.0), 5.0))) * ((_5949 / ((3.1415927410125732421875 * _5959) * _5959)) * (0.5 / fast::max((_5922 * sqrt(((_5926 * _5926) * (1.0 - _5949)) + _5949)) + (_5926 * sqrt(((_5922 * _5922) * (1.0 - _5949)) + _5949)), 9.9999999747524270787835121154785e-07)))) * _5922) * _3055);
            _3074 = _6661 + ((_3055 * fast::clamp(dot(_6528, _5388), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _6686 = _6687;
        _6660 = _6661;
    }
    else
    {
        _6686 = _3017;
        _6660 = _3025;
    }
    float3 _2716 = reflect(-_2798, _6527);
    _2716.y = abs(_2716.y);
    float3 _6679;
    float3 _6680;
    if ((_654.flags & 16u) != 0u)
    {
        float3 _3102 = env_tex.sample(env_samp, _2716, level(_2984 * _654.max_lod)).xyz;
        float3 _6662;
        do
        {
            if (_654.weather.w <= 0.0)
            {
                _6662 = _3102;
                break;
            }
            _6662 = mix(_3102, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_3102, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_654.weather.w));
            break;
        } while(false);
        float3 _2720 = _6528;
        float3 _6287 = ((((_654.sh[0].xyz * 0.2820949852466583251953125) + ((((_654.sh[1].xyz * _2720.y) + (_654.sh[2].xyz * _2720.z)) + (_654.sh[3].xyz * _2720.x)) * 0.48860299587249755859375)) + (((((_654.sh[4].xyz * _2720.x) * _2720.y) + ((_654.sh[5].xyz * _2720.y) * _2720.z)) + ((_654.sh[7].xyz * _2720.x) * _2720.z)) * 1.09254801273345947265625)) + ((_654.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2720.z) * _2720.z) - 1.0))) + ((_654.sh[8].xyz * 0.546274006366729736328125) * ((_2720.x * _2720.x) - (_2720.y * _2720.y)));
        float3 _6288 = fast::max(float3(0.0), _6287);
        float3 _6664;
        do
        {
            if (_654.weather.w <= 0.0)
            {
                _6664 = _6288;
                break;
            }
            _6664 = mix(_6288, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6288, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_654.weather.w));
            break;
        } while(false);
        _6680 = _6662 * _654.ibl_strength;
        _6679 = _6660 + ((_6664 * _654.ibl_strength) * float3(0.3183098733425140380859375));
    }
    else
    {
        float3 _2721 = _2716;
        float3 _6329 = mix(_654.hemi_ground.xyz, _654.hemi_sky.xyz, float3((_2721.y * 0.5) + 0.5));
        float3 _6653;
        do
        {
            if (_654.weather.w <= 0.0)
            {
                _6653 = _6329;
                break;
            }
            _6653 = mix(_6329, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6329, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_654.weather.w));
            break;
        } while(false);
        float3 _2722 = _6528;
        float3 _6369 = mix(_654.hemi_ground.xyz, _654.hemi_sky.xyz, float3((_2722.y * 0.5) + 0.5));
        float3 _6657;
        do
        {
            if (_654.weather.w <= 0.0)
            {
                _6657 = _6369;
                break;
            }
            _6657 = mix(_6369, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6369, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_654.weather.w));
            break;
        } while(false);
        _6680 = _6653;
        _6679 = _6660 + _6657;
    }
    float3 _3135 = exp((float3(2.400000095367431640625, 0.85000002384185791015625, 0.449999988079071044921875) / float3(fast::max(_1870.shallow_clarity.w, 0.0500000007450580596923828125))) * (-(_2817 / sqrt(1.0 - ((1.0 - (_2653.y * _2653.y)) * 0.56277787685394287109375)))));
    float _3150 = 0.980000019073486328125 * powr(1.0 - fast::clamp(dot(_6527, _2798), 0.0, 1.0), 5.0);
    float _3155 = 0.819999992847442626953125 * dot(_3135, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
    float _3156 = 1.0 - _3155;
    float _3266 = fast::clamp(0.5 + (1.60000002384185791015625 * (_2660.x + _2662.y)), 0.0, 1.0);
    float _3292 = fast::max((_1870.deep_foam.w > 0.0) ? smoothstep(0.20000000298023223876953125, 0.699999988079071044921875, (1.0 - smoothstep(0.0, fast::max(_1870.deep_foam.w, 0.0199999995529651641845703125), fast::max(_2817 + ((_1870.depth_wave.w > 9.9999997473787516355514526367188e-06) ? ((0.07999999821186065673828125 * sin((in.world_pos.x * 2.099999904632568359375) + (_1870.ripple.z * 1.39999997615814208984375))) * cos((in.world_pos.z * 1.7999999523162841796875) - (_1870.ripple.z * 1.10000002384185791015625))) : 0.0), 0.0))) * mix(0.550000011920928955078125, 1.4500000476837158203125, _3266)) : 0.0, (_1870.depth_wave.w > 9.9999997473787516355514526367188e-06) ? (smoothstep(0.25, 0.75, fast::max(in.wave_meta.y, _6520) * mix(0.5, 1.2999999523162841796875, _3266)) * 0.85000002384185791015625) : 0.0);
    float3 _3301 = mix(((((((mix(_1870.deep_foam.xyz, _1870.shallow_clarity.xyz, _3135) * _6679) + (_1870.shallow_clarity.xyz * _1870.foam_emissive.w)) * _3156) * (0.980000019073486328125 - _3150)) + (((((_1870.shallow_clarity.xyz * _6625) * ((powr(fast::clamp(dot(_2798, -_654.sun_dir_and_intensity.xyz), 0.0, 1.0), 4.0) * 0.64999997615814208984375) + 0.20000000298023223876953125)) * ((_1870.depth_wave.w > 9.9999997473787516355514526367188e-06) ? fast::clamp(((in.wave_meta.x / _1870.depth_wave.w) * 0.5) + 0.5, 0.0, 1.0) : 0.0)) * powr(1.0 - fast::clamp(dot(_6527, _2798), 0.0, 1.0), 2.0)) * _3156)) + (_6680 * (0.0199999995529651641845703125 + _3150))) + (_6686 * _1870.ripple.w), _1870.foam_emissive.xyz * _6679, float3(_3292));
    float _3304 = mix(1.0 - (_3155 * (0.980000019073486328125 - _3150)), 1.0, _3292);
    float3 _2742 = _2787;
    float3 _6690;
    if (((_654.flags & 1u) != 0u) && (_654.fog_color_density.w > 0.0))
    {
        float _6412 = fast::max(_666.forward_falloff.w, 0.0);
        float _6418 = fast::clamp((-_2742.y) * _6412, -40.0, 40.0);
        _6690 = mix((_654.fog_color_density.xyz + (((_654.sun_color.xyz * _654.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2798, _654.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * _3304, _3301, float3(exp(((-(_654.fog_color_density.w * exp(fast::clamp((_666.right_base.w - _654.camera_pos.y) * _6412, -40.0, 40.0)))) * length(_2787)) * ((abs(_6418) < 0.001000000047497451305389404296875) ? (1.0 - (_6418 * 0.5)) : ((1.0 - exp(-_6418)) / _6418)))));
    }
    else
    {
        _6690 = _3301;
    }
    out._entryPointOutput = float4(_6690, _3304) * smoothstep(0.0, 0.119999997317790985107421875, _2817);
    return out;
}
