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

struct WetSsrUniform
{
    float4x4 inv_view_proj;
    float4x4 view_proj;
    float4 mask_extent;
    float4 ssr_params;
    float4 gates;
    float4 trace;
};

constant float3 _4809 = {};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant WetSsrUniform& _716 [[buffer(0)]], constant PbrSceneUniform& _245 [[buffer(1)]], texture2d<float> main_depth [[texture(0)]], texture2d<float> scene_color [[texture(1)]], texturecube<float> env_tex [[texture(2)]], texture2d<float> wet_mask_tex [[texture(3)]], sampler depth_samp [[sampler(0)]], sampler scene_samp [[sampler(1)]], sampler env_samp [[sampler(2)]], sampler wet_mask_samp [[sampler(3)]])
{
    fs_main_out out = {};
    float4 _4821;
    do
    {
        float4 _1653 = main_depth.sample(depth_samp, in.uv, level(0.0));
        float _1654 = _1653.x;
        if (_1654 == 0.0)
        {
            _4821 = float4(0.0);
            break;
        }
        float4 _1835 = _716.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1654, 1.0);
        float4 _1823 = _1835;
        float3 _1841 = _1835.xyz / float3(_1823.w);
        float2 _1664 = float2(_245.inv_screen.x, 0.0);
        float _1668 = _716.trace.x / _1654;
        float3 _4752;
        do
        {
            float _4749;
            if (any((in.uv - _1664) < float2(0.0)))
            {
                _4749 = 0.0;
            }
            else
            {
                _4749 = main_depth.sample(depth_samp, (in.uv - _1664), level(0.0)).x;
            }
            float _4750;
            if (any((in.uv + _1664) > float2(1.0)))
            {
                _4750 = 0.0;
            }
            else
            {
                _4750 = main_depth.sample(depth_samp, (in.uv + _1664), level(0.0)).x;
            }
            if ((_4749 == 0.0) && (_4750 == 0.0))
            {
                _4752 = float3(0.0);
                break;
            }
            if ((_4750 == 0.0) || ((_4749 > 0.0) && (abs((_716.trace.x / _4749) - _1668) < abs((_716.trace.x / _4750) - _1668))))
            {
                float4 _1946 = _716.inv_view_proj * float4(((in.uv - _1664) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _4749, 1.0);
                float4 _1934 = _1946;
                _4752 = _1841 - (_1946.xyz / float3(_1934.w));
                break;
            }
            float4 _1970 = _716.inv_view_proj * float4(((in.uv + _1664) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _4750, 1.0);
            float4 _1958 = _1970;
            _4752 = (_1970.xyz / float3(_1958.w)) - _1841;
            break;
        } while(false);
        float2 _1674 = float2(0.0, _245.inv_screen.y);
        float _1678 = _716.trace.x / _1654;
        float3 _4757;
        do
        {
            float _4754;
            if (any((in.uv - _1674) < float2(0.0)))
            {
                _4754 = 0.0;
            }
            else
            {
                _4754 = main_depth.sample(depth_samp, (in.uv - _1674), level(0.0)).x;
            }
            float _4755;
            if (any((in.uv + _1674) > float2(1.0)))
            {
                _4755 = 0.0;
            }
            else
            {
                _4755 = main_depth.sample(depth_samp, (in.uv + _1674), level(0.0)).x;
            }
            if ((_4754 == 0.0) && (_4755 == 0.0))
            {
                _4757 = float3(0.0);
                break;
            }
            if ((_4755 == 0.0) || ((_4754 > 0.0) && (abs((_716.trace.x / _4754) - _1678) < abs((_716.trace.x / _4755) - _1678))))
            {
                float4 _2081 = _716.inv_view_proj * float4(((in.uv - _1674) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _4754, 1.0);
                float4 _2069 = _2081;
                _4757 = _1841 - (_2081.xyz / float3(_2069.w));
                break;
            }
            float4 _2105 = _716.inv_view_proj * float4(((in.uv + _1674) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _4755, 1.0);
            float4 _2093 = _2105;
            _4757 = (_2105.xyz / float3(_2093.w)) - _1841;
            break;
        } while(false);
        float3 _1684 = cross(_4757, _4752);
        float3 _1621 = _1684;
        if (dot(_1684, _1684) < 1.0000000195414813782625560981111e-24)
        {
            _4821 = float4(0.0);
            break;
        }
        _1621 = fast::normalize(_1621);
        if (_1621.y < _716.gates.z)
        {
            _4821 = float4(0.0);
            break;
        }
        float3 _4770;
        do
        {
            if (_716.gates.w != 0.0)
            {
                float2 _2149 = _716.mask_extent.zw - _716.mask_extent.xy;
                if (any(_2149 <= float2(0.0)))
                {
                    _4770 = float3(0.0);
                    break;
                }
                float2 _2162 = (_1841.xz - _716.mask_extent.xy) / _2149;
                if (any(_2162 < float2(0.0)) || any(_2162 > float2(1.0)))
                {
                    _4770 = float3(0.0);
                    break;
                }
                _4770 = fast::clamp(wet_mask_tex.sample(wet_mask_samp, _2162, level(0.0)).xyz, float3(0.0), float3(1.0));
                break;
            }
            float3 _2127 = _1841;
            float3 _2128 = _1621;
            float _2239 = fast::max(_245.weather.x, 0.85000002384185791015625 * _245.weather.y);
            float _4758;
            float _4764;
            if ((_2239 > 0.0) && (_2128.y > 0.0))
            {
                float _2273 = mix(0.64999997615814208984375, 0.119999997317790985107421875, (_2239 * smoothstep(0.0, 0.64999997615814208984375, _2128.y)) * 0.519999921321868896484375);
                float _4759;
                float _4765;
                if ((_2128.y > 0.85000002384185791015625) && (_2239 > 0.449999988079071044921875))
                {
                    float2 _2286 = _1841.xz * 0.689999997615814208984375;
                    float2 _2432 = floor(_2286);
                    float2 _2434 = fract(_2286);
                    float2 _2420 = (_2434 * _2434) * (float2(3.0) - (_2434 * 2.0));
                    float3 _2473 = fract(_2432.xyx * 0.103100001811981201171875);
                    float3 _2467 = _2473 + float3(dot(_2473, _2473.yzx + float3(33.3300018310546875)));
                    float3 _2498 = fract((_2432 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                    float3 _2492 = _2498 + float3(dot(_2498, _2498.yzx + float3(33.3300018310546875)));
                    float3 _2523 = fract((_2432 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                    float3 _2517 = _2523 + float3(dot(_2523, _2523.yzx + float3(33.3300018310546875)));
                    float3 _2548 = fract((_2432 + float2(1.0)).xyx * 0.103100001811981201171875);
                    float3 _2542 = _2548 + float3(dot(_2548, _2548.yzx + float3(33.3300018310546875)));
                    float2 _2293 = (_1841.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                    float2 _2581 = floor(_2293);
                    float2 _2583 = fract(_2293);
                    float2 _2569 = (_2583 * _2583) * (float2(3.0) - (_2583 * 2.0));
                    float3 _2622 = fract(_2581.xyx * 0.103100001811981201171875);
                    float3 _2616 = _2622 + float3(dot(_2622, _2622.yzx + float3(33.3300018310546875)));
                    float3 _2647 = fract((_2581 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                    float3 _2641 = _2647 + float3(dot(_2647, _2647.yzx + float3(33.3300018310546875)));
                    float3 _2672 = fract((_2581 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                    float3 _2666 = _2672 + float3(dot(_2672, _2672.yzx + float3(33.3300018310546875)));
                    float3 _2697 = fract((_2581 + float2(1.0)).xyx * 0.103100001811981201171875);
                    float3 _2691 = _2697 + float3(dot(_2697, _2697.yzx + float3(33.3300018310546875)));
                    float _2296 = (0.7200000286102294921875 * mix(mix(fract((_2467.x + _2467.y) * _2467.z), fract((_2492.x + _2492.y) * _2492.z), _2420.x), mix(fract((_2517.x + _2517.y) * _2517.z), fract((_2542.x + _2542.y) * _2542.z), _2420.x), _2420.y)) + (0.2800000011920928955078125 * mix(mix(fract((_2616.x + _2616.y) * _2616.z), fract((_2641.x + _2641.y) * _2641.z), _2569.x), mix(fract((_2666.x + _2666.y) * _2666.z), fract((_2691.x + _2691.y) * _2691.z), _2569.x), _2569.y));
                    float _2311 = smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _2128.y) * smoothstep(_2296, _2296 + 0.12999999523162841796875, (_2239 - 0.449999988079071044921875) * 1.10000002384185791015625);
                    float _4760;
                    if (_2311 > 0.0)
                    {
                        _4760 = mix(_2273, 0.064999997615814208984375 + (0.07500000298023223876953125 * _245.weather.y), _2311);
                    }
                    else
                    {
                        _4760 = _2273;
                    }
                    _4765 = _2311;
                    _4759 = _4760;
                }
                else
                {
                    _4765 = 0.0;
                    _4759 = _2273;
                }
                _4764 = _4765;
                _4758 = _4759;
            }
            else
            {
                _4764 = 0.0;
                _4758 = 0.64999997615814208984375;
            }
            float _4767;
            float _4768;
            float _4769;
            if ((_245.weather.z > 0.0) && (_2128.y >= 0.0))
            {
                float2 _2360 = _1841.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * _2127.y);
                float2 _2362 = _2360 * 1.60000002384185791015625;
                float2 _3190 = floor(_2362);
                float2 _3192 = fract(_2362);
                float2 _3178 = (_3192 * _3192) * (float2(3.0) - (_3192 * 2.0));
                float3 _3231 = fract(_3190.xyx * 0.103100001811981201171875);
                float3 _3225 = _3231 + float3(dot(_3231, _3231.yzx + float3(33.3300018310546875)));
                float3 _3256 = fract((_3190 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3250 = _3256 + float3(dot(_3256, _3256.yzx + float3(33.3300018310546875)));
                float3 _3281 = fract((_3190 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3275 = _3281 + float3(dot(_3281, _3281.yzx + float3(33.3300018310546875)));
                float3 _3306 = fract((_3190 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _3300 = _3306 + float3(dot(_3306, _3306.yzx + float3(33.3300018310546875)));
                float2 _2366 = _2360 * 7.5;
                float2 _3339 = floor(_2366);
                float2 _3341 = fract(_2366);
                float2 _3327 = (_3341 * _3341) * (float2(3.0) - (_3341 * 2.0));
                float3 _3380 = fract(_3339.xyx * 0.103100001811981201171875);
                float3 _3374 = _3380 + float3(dot(_3380, _3380.yzx + float3(33.3300018310546875)));
                float3 _3405 = fract((_3339 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3399 = _3405 + float3(dot(_3405, _3405.yzx + float3(33.3300018310546875)));
                float3 _3430 = fract((_3339 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3424 = _3430 + float3(dot(_3430, _3430.yzx + float3(33.3300018310546875)));
                float3 _3455 = fract((_3339 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _3449 = _3455 + float3(dot(_3455, _3455.yzx + float3(33.3300018310546875)));
                float _2374 = ((0.7200000286102294921875 * mix(mix(fract((_3225.x + _3225.y) * _3225.z), fract((_3250.x + _3250.y) * _3250.z), _3178.x), mix(fract((_3275.x + _3275.y) * _3275.z), fract((_3300.x + _3300.y) * _3300.z), _3178.x), _3178.y)) + (0.2800000011920928955078125 * mix(mix(fract((_3374.x + _3374.y) * _3374.z), fract((_3399.x + _3399.y) * _3399.z), _3327.x), mix(fract((_3424.x + _3424.y) * _3424.z), fract((_3449.x + _3449.y) * _3449.z), _3327.x), _3327.y))) - 0.5;
                float _2376 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _245.weather.z) + (_2374 * 0.2700000107288360595703125);
                float _2389 = smoothstep(_2376 - 0.10999999940395355224609375, _2376 + 0.10999999940395355224609375, dot(_1621, fast::normalize(float3(_245.hemi_sky.w, 1.0, _245.hemi_ground.w)))) * fast::clamp(_245.weather.z * 4.0, 0.0, 1.0);
                _4769 = mix(_4758, 0.4600000083446502685546875, _2389);
                _4768 = _2389;
                _4767 = _4764 * (1.0 - _2389);
            }
            else
            {
                _4769 = _4758;
                _4768 = 0.0;
                _4767 = _4764;
            }
            float2 _2126 = float2(_4767, _4768);
            _4770 = float3(fast::max(_245.weather.x, 0.85000002384185791015625 * _245.weather.y) * (1.0 - _2126.y), _4769, 1.0 - _2126.x);
            break;
        } while(false);
        float3 _1623 = _4770;
        if ((_1623.x <= _716.gates.x) || (_1623.y >= _716.gates.y))
        {
            _4821 = float4(0.0);
            break;
        }
        float2 _1724 = _1841.xz * 15.0;
        float2 _3488 = floor(_1724);
        float2 _3490 = fract(_1724);
        float2 _3476 = (_3490 * _3490) * (float2(3.0) - (_3490 * 2.0));
        float3 _3529 = fract(_3488.xyx * 0.103100001811981201171875);
        float3 _3523 = _3529 + float3(dot(_3529, _3529.yzx + float3(33.3300018310546875)));
        float3 _3554 = fract((_3488 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
        float3 _3548 = _3554 + float3(dot(_3554, _3554.yzx + float3(33.3300018310546875)));
        float3 _3579 = fract((_3488 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
        float3 _3573 = _3579 + float3(dot(_3579, _3579.yzx + float3(33.3300018310546875)));
        float3 _3604 = fract((_3488 + float2(1.0)).xyx * 0.103100001811981201171875);
        float3 _3598 = _3604 + float3(dot(_3604, _3604.yzx + float3(33.3300018310546875)));
        float2 _1730 = (_1841.zx * 19.0) + float2(4.0);
        float2 _3637 = floor(_1730);
        float2 _3639 = fract(_1730);
        float2 _3625 = (_3639 * _3639) * (float2(3.0) - (_3639 * 2.0));
        float3 _3678 = fract(_3637.xyx * 0.103100001811981201171875);
        float3 _3672 = _3678 + float3(dot(_3678, _3678.yzx + float3(33.3300018310546875)));
        float3 _3703 = fract((_3637 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
        float3 _3697 = _3703 + float3(dot(_3703, _3703.yzx + float3(33.3300018310546875)));
        float3 _3728 = fract((_3637 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
        float3 _3722 = _3728 + float3(dot(_3728, _3728.yzx + float3(33.3300018310546875)));
        float3 _3753 = fract((_3637 + float2(1.0)).xyx * 0.103100001811981201171875);
        float3 _3747 = _3753 + float3(dot(_3753, _3753.yzx + float3(33.3300018310546875)));
        float2 _1734 = float2(mix(mix(fract((_3523.x + _3523.y) * _3523.z), fract((_3548.x + _3548.y) * _3548.z), _3476.x), mix(fract((_3573.x + _3573.y) * _3573.z), fract((_3598.x + _3598.y) * _3598.z), _3476.x), _3476.y), mix(mix(fract((_3672.x + _3672.y) * _3672.z), fract((_3697.x + _3697.y) * _3697.z), _3625.x), mix(fract((_3722.x + _3722.y) * _3722.z), fract((_3747.x + _3747.y) * _3747.z), _3625.x), _3625.y)) - float2(0.5);
        float2 _4774;
        do
        {
            float _3799 = _245.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_4752), length(_4757))));
            if (_3799 <= 0.0)
            {
                _4774 = float2(0.0);
                break;
            }
            float2 _3808 = _1841.xz * 1.35000002384185791015625;
            float4 _3777 = fast::clamp(float4(_245.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
            float3 _3946 = fract(floor(_3808).xyx * 0.103100001811981201171875);
            float3 _3940 = _3946 + float3(dot(_3946, _3946.yzx + float3(33.3300018310546875)));
            float _3964 = fract((_3940.x + _3940.y) * _3940.z);
            float2 _3903 = (fract(_3808) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _3964) - float2(0.5)) * 0.180000007152557373046875);
            float _3905 = length(_3903);
            float _3909 = fract((_245.sun_color.w * 1.5499999523162841796875) + _3964);
            float _3913 = _3905 - (0.310000002384185791015625 * _3909);
            float _3918 = fast::clamp(1.0 - (abs(_3913) * 10.5263156890869140625), 0.0, 1.0);
            float2 _3939 = _3903 * (((_3777.x * (((smoothstep(0.0, 0.07999999821186065673828125, _3909) * (1.0 - _3909)) * _3918) * _3918)) * sin(_3913 * 84.0)) / fast::max(_3905, 0.001000000047497451305389404296875));
            float2 _4771;
            if (_3777.y > 0.0)
            {
                float2 _3828 = (_3808 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                float3 _4035 = fract(floor(_3828).xyx * 0.103100001811981201171875);
                float3 _4029 = _4035 + float3(dot(_4035, _4035.yzx + float3(33.3300018310546875)));
                float _4053 = fract((_4029.x + _4029.y) * _4029.z);
                float2 _3992 = (fract(_3828) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4053) - float2(0.5)) * 0.180000007152557373046875);
                float _3994 = length(_3992);
                float _3998 = fract(((_245.sun_color.w * 1.4414999485015869140625) + 0.25) + _4053);
                float _4002 = _3994 - (0.310000002384185791015625 * _3998);
                float _4007 = fast::clamp(1.0 - (abs(_4002) * 10.5263156890869140625), 0.0, 1.0);
                _4771 = _3939 + (_3992 * (((_3777.y * (((smoothstep(0.0, 0.07999999821186065673828125, _3998) * (1.0 - _3998)) * _4007) * _4007)) * sin(_4002 * 84.0)) / fast::max(_3994, 0.001000000047497451305389404296875)));
            }
            else
            {
                _4771 = _3939;
            }
            float2 _4772;
            if (_3777.z > 0.0)
            {
                float2 _3844 = (_3808 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                float3 _4124 = fract(floor(_3844).xyx * 0.103100001811981201171875);
                float3 _4118 = _4124 + float3(dot(_4124, _4124.yzx + float3(33.3300018310546875)));
                float _4142 = fract((_4118.x + _4118.y) * _4118.z);
                float2 _4081 = (fract(_3844) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4142) - float2(0.5)) * 0.180000007152557373046875);
                float _4083 = length(_4081);
                float _4087 = fract(((_245.sun_color.w * 1.65850007534027099609375) + 0.5) + _4142);
                float _4091 = _4083 - (0.310000002384185791015625 * _4087);
                float _4096 = fast::clamp(1.0 - (abs(_4091) * 10.5263156890869140625), 0.0, 1.0);
                _4772 = _4771 + (_4081 * (((_3777.z * (((smoothstep(0.0, 0.07999999821186065673828125, _4087) * (1.0 - _4087)) * _4096) * _4096)) * sin(_4091 * 84.0)) / fast::max(_4083, 0.001000000047497451305389404296875)));
            }
            else
            {
                _4772 = _4771;
            }
            float2 _4773;
            if (_3777.w > 0.0)
            {
                float2 _3860 = (_3808 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                float3 _4213 = fract(floor(_3860).xyx * 0.103100001811981201171875);
                float3 _4207 = _4213 + float3(dot(_4213, _4213.yzx + float3(33.3300018310546875)));
                float _4231 = fract((_4207.x + _4207.y) * _4207.z);
                float2 _4170 = (fract(_3860) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4231) - float2(0.5)) * 0.180000007152557373046875);
                float _4172 = length(_4170);
                float _4176 = fract(((_245.sun_color.w * 1.3329999446868896484375) + 0.75) + _4231);
                float _4180 = _4172 - (0.310000002384185791015625 * _4176);
                float _4185 = fast::clamp(1.0 - (abs(_4180) * 10.5263156890869140625), 0.0, 1.0);
                _4773 = _4772 + (_4170 * (((_3777.w * (((smoothstep(0.0, 0.07999999821186065673828125, _4176) * (1.0 - _4176)) * _4185) * _4185)) * sin(_4180 * 84.0)) / fast::max(_4172, 0.001000000047497451305389404296875)));
            }
            else
            {
                _4773 = _4772;
            }
            _4774 = _4773 * (0.3400000035762786865234375 * _3799);
            break;
        } while(false);
        float2 _1630 = (_1734 * ((_1623.z * _1623.y) * _716.trace.w)) + _4774;
        float3 _1750 = _1621;
        float3 _1757 = fast::normalize(_1750 + float3(_1630.x, 0.0, _1630.y));
        _1621 = _1757;
        float3 _1763 = fast::normalize(_245.camera_pos.xyz - _1841);
        float3 _1767 = reflect(-_1763, _1757);
        float3 _1636 = _1767;
        float3 _4247 = mix(_245.hemi_ground.xyz, _245.hemi_sky.xyz, float3((_1636.y * 0.5) + 0.5));
        float3 _4775;
        do
        {
            if (_245.weather.w <= 0.0)
            {
                _4775 = _4247;
                break;
            }
            _4775 = mix(_4247, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4247, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_245.weather.w));
            break;
        } while(false);
        float3 _4777;
        if ((_245.flags & 16u) != 0u)
        {
            float3 _1785 = env_tex.sample(env_samp, _1767, level(_1623.y * _245.max_lod)).xyz;
            float3 _4776;
            do
            {
                if (_245.weather.w <= 0.0)
                {
                    _4776 = _1785;
                    break;
                }
                _4776 = mix(_1785, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_1785, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_245.weather.w));
                break;
            } while(false);
            _4777 = _4776 * _245.ibl_strength;
        }
        else
        {
            _4777 = _4775;
        }
        float3 _4795;
        do
        {
            float4 _4346 = _716.view_proj * float4(_1841, 1.0);
            float4 _4295 = _4346;
            float4 _4354 = _716.view_proj * float4(_1767, 0.0);
            float4 _4296 = _4354;
            float _4778;
            if (_4296.w < 0.0)
            {
                _4778 = fast::min(_716.ssr_params.y, (_716.trace.x - _4295.w) / _4296.w);
            }
            else
            {
                _4778 = _716.ssr_params.y;
            }
            if (_4778 <= 0.0)
            {
                _4795 = _4777;
                break;
            }
            float4 _4381 = _4346 + (_4354 * _4778);
            float4 _4298 = _4381;
            float2 _4390 = ((_4381.xy / float2(_4298.w)) * float2(0.5, -0.5)) + float2(0.5);
            float _4393 = 1.0 / _4295.w;
            float _4396 = 1.0 / _4298.w;
            float _4586 = fract(52.98291778564453125 * fract(dot(floor(in.uv / _245.inv_screen), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
            uint _4404 = uint(_716.ssr_params.w);
            uint _4779;
            bool _4780;
            float _4781;
            _4781 = 0.0;
            _4780 = true;
            _4779 = 1u;
            float _4424;
            bool _4456;
            bool _4789;
            float3 _4796;
            for (;;)
            {
                if (_4779 <= _4404)
                {
                    float _4419 = ((float(_4779) - 0.5) + (0.5 * _4586)) / float(_4404);
                    _4424 = _4419 * (0.449999988079071044921875 + (0.550000011920928955078125 * _4419));
                    float2 _4429 = mix(in.uv, _4390, float2(_4424));
                    if (any(_4429 < float2(0.00200000009499490261077880859375)) || any(_4429 > float2(0.99800002574920654296875)))
                    {
                        _4796 = _4809;
                        _4789 = false;
                        break;
                    }
                    float4 _4595 = main_depth.sample(depth_samp, _4429, level(0.0));
                    float _4596 = _4595.x;
                    float _4601 = _716.trace.x / fast::max(_4596, 1.0000000133514319600180897396058e-10);
                    bool _4614 = ((_4596 > 0.0) && (_4601 > (_4295.w - 0.119999997317790985107421875))) && (((1.0 / mix(_4393, _4396, _4424)) - _4601) >= 0.0);
                    _4456 = !_4614;
                    if (!(_4780 && _4614))
                    {
                        uint _4572 = _4779 + uint(1);
                        _4781 = _4424;
                        _4780 = _4456;
                        _4779 = _4572;
                        continue;
                    }
                    float _4783;
                    _4783 = _4424;
                    float _4828;
                    float _4829;
                    uint _4782 = 0u;
                    float _4784 = _4781;
                    for (; _4782 < 6u; _4784 = _4829, _4783 = _4828, _4782++)
                    {
                        float _4469 = (_4784 + _4783) * 0.5;
                        float4 _4623 = main_depth.sample(depth_samp, mix(in.uv, _4390, float2(_4469)), level(0.0));
                        float _4624 = _4623.x;
                        float _4629 = _716.trace.x / fast::max(_4624, 1.0000000133514319600180897396058e-10);
                        if (((_4624 > 0.0) && (_4629 > (_4295.w - 0.119999997317790985107421875))) && (((1.0 / mix(_4393, _4396, _4469)) - _4629) >= 0.0))
                        {
                            _4829 = _4784;
                            _4828 = _4469;
                        }
                        else
                        {
                            _4829 = _4469;
                            _4828 = _4783;
                        }
                    }
                    float2 _4497 = mix(in.uv, _4390, float2(_4783));
                    float _4501 = mix(_4393, _4396, _4783);
                    if ((any(_4497 < float2(0.00200000009499490261077880859375)) || any(_4497 > float2(0.99800002574920654296875))) || (length((_4497 - in.uv) / _245.inv_screen) < 1.5))
                    {
                        uint _4572 = _4779 + uint(1);
                        _4781 = _4424;
                        _4780 = _4456;
                        _4779 = _4572;
                        continue;
                    }
                    float4 _4651 = main_depth.sample(depth_samp, _4497, level(0.0));
                    float _4652 = _4651.x;
                    float _4657 = _716.trace.x / fast::max(_4652, 1.0000000133514319600180897396058e-10);
                    float _4660 = (1.0 / _4501) - _4657;
                    if ((!(((_4652 > 0.0) && (_4657 > (_4295.w - 0.119999997317790985107421875))) && (_4660 >= 0.0))) || (_4660 > (_716.ssr_params.z * (1.0 + (0.0599999986588954925537109375 / _4501)))))
                    {
                        uint _4572 = _4779 + uint(1);
                        _4781 = _4424;
                        _4780 = _4456;
                        _4779 = _4572;
                        continue;
                    }
                    float2 _4331 = fast::min(_4497, float2(1.0) - _4497);
                    float2 _4671 = _245.inv_screen * ((_716.trace.z * _1623.y) * _1623.y);
                    _4796 = mix(_4777, ((((scene_color.sample(scene_samp, _4497, level(0.0)).xyz * 0.4000000059604644775390625) + (scene_color.sample(scene_samp, fast::clamp(_4497 + float2(_4671.x, 0.0), float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.1500000059604644775390625)) + (scene_color.sample(scene_samp, fast::clamp(_4497 - float2(_4671.x, 0.0), float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.1500000059604644775390625)) + (scene_color.sample(scene_samp, fast::clamp(_4497 + float2(0.0, _4671.y), float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.1500000059604644775390625)) + (scene_color.sample(scene_samp, fast::clamp(_4497 - float2(0.0, _4671.y), float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.1500000059604644775390625), float3(smoothstep(0.00200000009499490261077880859375, _716.trace.y, fast::min(_4331.x, _4331.y)) * ((1.0 - smoothstep(0.75, 1.0, _4783)) * (1.0 - smoothstep(0.550000011920928955078125, 0.920000016689300537109375, dot(_1767, _1763))))));
                    _4789 = true;
                    break;
                }
                else
                {
                    _4796 = _4809;
                    _4789 = false;
                    break;
                }
            }
            if (_4789)
            {
                _4795 = _4796;
                break;
            }
            _4795 = _4777;
            break;
        } while(false);
        _4821 = float4(_4795, (_716.ssr_params.x * smoothstep(_716.gates.x, 1.0, _1623.x)) * (1.0 - smoothstep(0.0, _716.gates.y, _1623.y)));
        break;
    } while(false);
    out._entryPointOutput = _4821;
    return out;
}
