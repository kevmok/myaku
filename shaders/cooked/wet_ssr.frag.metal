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
    float4 tint_pad;
    float4 height_bounds;
};

constant float3 _4922 = {};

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
    float4 _4934;
    do
    {
        float4 _1715 = main_depth.sample(depth_samp, in.uv, level(0.0));
        float _1716 = _1715.x;
        if (_1716 == 0.0)
        {
            _4934 = float4(0.0);
            break;
        }
        float4 _1948 = _716.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1716, 1.0);
        float4 _1936 = _1948;
        float3 _1954 = _1948.xyz / float3(_1936.w);
        float3 _1667 = _1954;
        float _1745 = smoothstep(_716.height_bounds.x - _716.height_bounds.z, _716.height_bounds.x, _1667.y) * (1.0 - smoothstep(_716.height_bounds.y, _716.height_bounds.y + _716.height_bounds.z, _1667.y));
        if (_1745 <= 0.0)
        {
            _4934 = float4(0.0);
            break;
        }
        float2 _1752 = float2(_245.inv_screen.x, 0.0);
        float _1756 = _716.trace.x / _1716;
        float3 _4865;
        do
        {
            float _4862;
            if (any((in.uv - _1752) < float2(0.0)))
            {
                _4862 = 0.0;
            }
            else
            {
                _4862 = main_depth.sample(depth_samp, (in.uv - _1752), level(0.0)).x;
            }
            float _4863;
            if (any((in.uv + _1752) > float2(1.0)))
            {
                _4863 = 0.0;
            }
            else
            {
                _4863 = main_depth.sample(depth_samp, (in.uv + _1752), level(0.0)).x;
            }
            if ((_4862 == 0.0) && (_4863 == 0.0))
            {
                _4865 = float3(0.0);
                break;
            }
            if ((_4863 == 0.0) || ((_4862 > 0.0) && (abs((_716.trace.x / _4862) - _1756) < abs((_716.trace.x / _4863) - _1756))))
            {
                float4 _2059 = _716.inv_view_proj * float4(((in.uv - _1752) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _4862, 1.0);
                float4 _2047 = _2059;
                _4865 = _1954 - (_2059.xyz / float3(_2047.w));
                break;
            }
            float4 _2083 = _716.inv_view_proj * float4(((in.uv + _1752) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _4863, 1.0);
            float4 _2071 = _2083;
            _4865 = (_2083.xyz / float3(_2071.w)) - _1954;
            break;
        } while(false);
        float2 _1762 = float2(0.0, _245.inv_screen.y);
        float _1766 = _716.trace.x / _1716;
        float3 _4870;
        do
        {
            float _4867;
            if (any((in.uv - _1762) < float2(0.0)))
            {
                _4867 = 0.0;
            }
            else
            {
                _4867 = main_depth.sample(depth_samp, (in.uv - _1762), level(0.0)).x;
            }
            float _4868;
            if (any((in.uv + _1762) > float2(1.0)))
            {
                _4868 = 0.0;
            }
            else
            {
                _4868 = main_depth.sample(depth_samp, (in.uv + _1762), level(0.0)).x;
            }
            if ((_4867 == 0.0) && (_4868 == 0.0))
            {
                _4870 = float3(0.0);
                break;
            }
            if ((_4868 == 0.0) || ((_4867 > 0.0) && (abs((_716.trace.x / _4867) - _1766) < abs((_716.trace.x / _4868) - _1766))))
            {
                float4 _2194 = _716.inv_view_proj * float4(((in.uv - _1762) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _4867, 1.0);
                float4 _2182 = _2194;
                _4870 = _1954 - (_2194.xyz / float3(_2182.w));
                break;
            }
            float4 _2218 = _716.inv_view_proj * float4(((in.uv + _1762) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _4868, 1.0);
            float4 _2206 = _2218;
            _4870 = (_2218.xyz / float3(_2206.w)) - _1954;
            break;
        } while(false);
        float3 _1772 = cross(_4870, _4865);
        float3 _1681 = _1772;
        if (dot(_1772, _1772) < 1.0000000195414813782625560981111e-24)
        {
            _4934 = float4(0.0);
            break;
        }
        _1681 = fast::normalize(_1681);
        if (_1681.y < _716.gates.z)
        {
            _4934 = float4(0.0);
            break;
        }
        float3 _4883;
        do
        {
            if (_716.gates.w != 0.0)
            {
                float2 _2262 = _716.mask_extent.zw - _716.mask_extent.xy;
                if (any(_2262 <= float2(0.0)))
                {
                    _4883 = float3(0.0);
                    break;
                }
                float2 _2275 = (_1954.xz - _716.mask_extent.xy) / _2262;
                if (any(_2275 < float2(0.0)) || any(_2275 > float2(1.0)))
                {
                    _4883 = float3(0.0);
                    break;
                }
                _4883 = fast::clamp(wet_mask_tex.sample(wet_mask_samp, _2275, level(0.0)).xyz, float3(0.0), float3(1.0));
                break;
            }
            float3 _2240 = _1954;
            float3 _2241 = _1681;
            float _2352 = fast::max(_245.weather.x, 0.85000002384185791015625 * _245.weather.y);
            float _4871;
            float _4877;
            if ((_2352 > 0.0) && (_2241.y > 0.0))
            {
                float _2386 = mix(0.64999997615814208984375, 0.119999997317790985107421875, (_2352 * smoothstep(0.0, 0.64999997615814208984375, _2241.y)) * 0.519999921321868896484375);
                float _4872;
                float _4878;
                if ((_2241.y > 0.85000002384185791015625) && (_2352 > 0.449999988079071044921875))
                {
                    float2 _2399 = _1954.xz * 0.689999997615814208984375;
                    float2 _2545 = floor(_2399);
                    float2 _2547 = fract(_2399);
                    float2 _2533 = (_2547 * _2547) * (float2(3.0) - (_2547 * 2.0));
                    float3 _2586 = fract(_2545.xyx * 0.103100001811981201171875);
                    float3 _2580 = _2586 + float3(dot(_2586, _2586.yzx + float3(33.3300018310546875)));
                    float3 _2611 = fract((_2545 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                    float3 _2605 = _2611 + float3(dot(_2611, _2611.yzx + float3(33.3300018310546875)));
                    float3 _2636 = fract((_2545 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                    float3 _2630 = _2636 + float3(dot(_2636, _2636.yzx + float3(33.3300018310546875)));
                    float3 _2661 = fract((_2545 + float2(1.0)).xyx * 0.103100001811981201171875);
                    float3 _2655 = _2661 + float3(dot(_2661, _2661.yzx + float3(33.3300018310546875)));
                    float2 _2406 = (_1954.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                    float2 _2694 = floor(_2406);
                    float2 _2696 = fract(_2406);
                    float2 _2682 = (_2696 * _2696) * (float2(3.0) - (_2696 * 2.0));
                    float3 _2735 = fract(_2694.xyx * 0.103100001811981201171875);
                    float3 _2729 = _2735 + float3(dot(_2735, _2735.yzx + float3(33.3300018310546875)));
                    float3 _2760 = fract((_2694 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                    float3 _2754 = _2760 + float3(dot(_2760, _2760.yzx + float3(33.3300018310546875)));
                    float3 _2785 = fract((_2694 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                    float3 _2779 = _2785 + float3(dot(_2785, _2785.yzx + float3(33.3300018310546875)));
                    float3 _2810 = fract((_2694 + float2(1.0)).xyx * 0.103100001811981201171875);
                    float3 _2804 = _2810 + float3(dot(_2810, _2810.yzx + float3(33.3300018310546875)));
                    float _2409 = (0.7200000286102294921875 * mix(mix(fract((_2580.x + _2580.y) * _2580.z), fract((_2605.x + _2605.y) * _2605.z), _2533.x), mix(fract((_2630.x + _2630.y) * _2630.z), fract((_2655.x + _2655.y) * _2655.z), _2533.x), _2533.y)) + (0.2800000011920928955078125 * mix(mix(fract((_2729.x + _2729.y) * _2729.z), fract((_2754.x + _2754.y) * _2754.z), _2682.x), mix(fract((_2779.x + _2779.y) * _2779.z), fract((_2804.x + _2804.y) * _2804.z), _2682.x), _2682.y));
                    float _2424 = smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _2241.y) * smoothstep(_2409, _2409 + 0.12999999523162841796875, (_2352 - 0.449999988079071044921875) * 1.10000002384185791015625);
                    float _4873;
                    if (_2424 > 0.0)
                    {
                        _4873 = mix(_2386, 0.064999997615814208984375 + (0.07500000298023223876953125 * _245.weather.y), _2424);
                    }
                    else
                    {
                        _4873 = _2386;
                    }
                    _4878 = _2424;
                    _4872 = _4873;
                }
                else
                {
                    _4878 = 0.0;
                    _4872 = _2386;
                }
                _4877 = _4878;
                _4871 = _4872;
            }
            else
            {
                _4877 = 0.0;
                _4871 = 0.64999997615814208984375;
            }
            float _4880;
            float _4881;
            float _4882;
            if ((_245.weather.z > 0.0) && (_2241.y >= 0.0))
            {
                float2 _2473 = _1954.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * _2240.y);
                float2 _2475 = _2473 * 1.60000002384185791015625;
                float2 _3303 = floor(_2475);
                float2 _3305 = fract(_2475);
                float2 _3291 = (_3305 * _3305) * (float2(3.0) - (_3305 * 2.0));
                float3 _3344 = fract(_3303.xyx * 0.103100001811981201171875);
                float3 _3338 = _3344 + float3(dot(_3344, _3344.yzx + float3(33.3300018310546875)));
                float3 _3369 = fract((_3303 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3363 = _3369 + float3(dot(_3369, _3369.yzx + float3(33.3300018310546875)));
                float3 _3394 = fract((_3303 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3388 = _3394 + float3(dot(_3394, _3394.yzx + float3(33.3300018310546875)));
                float3 _3419 = fract((_3303 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _3413 = _3419 + float3(dot(_3419, _3419.yzx + float3(33.3300018310546875)));
                float2 _2479 = _2473 * 7.5;
                float2 _3452 = floor(_2479);
                float2 _3454 = fract(_2479);
                float2 _3440 = (_3454 * _3454) * (float2(3.0) - (_3454 * 2.0));
                float3 _3493 = fract(_3452.xyx * 0.103100001811981201171875);
                float3 _3487 = _3493 + float3(dot(_3493, _3493.yzx + float3(33.3300018310546875)));
                float3 _3518 = fract((_3452 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3512 = _3518 + float3(dot(_3518, _3518.yzx + float3(33.3300018310546875)));
                float3 _3543 = fract((_3452 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3537 = _3543 + float3(dot(_3543, _3543.yzx + float3(33.3300018310546875)));
                float3 _3568 = fract((_3452 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _3562 = _3568 + float3(dot(_3568, _3568.yzx + float3(33.3300018310546875)));
                float _2487 = ((0.7200000286102294921875 * mix(mix(fract((_3338.x + _3338.y) * _3338.z), fract((_3363.x + _3363.y) * _3363.z), _3291.x), mix(fract((_3388.x + _3388.y) * _3388.z), fract((_3413.x + _3413.y) * _3413.z), _3291.x), _3291.y)) + (0.2800000011920928955078125 * mix(mix(fract((_3487.x + _3487.y) * _3487.z), fract((_3512.x + _3512.y) * _3512.z), _3440.x), mix(fract((_3537.x + _3537.y) * _3537.z), fract((_3562.x + _3562.y) * _3562.z), _3440.x), _3440.y))) - 0.5;
                float _2489 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _245.weather.z) + (_2487 * 0.2700000107288360595703125);
                float _2502 = smoothstep(_2489 - 0.10999999940395355224609375, _2489 + 0.10999999940395355224609375, dot(_1681, fast::normalize(float3(_245.hemi_sky.w, 1.0, _245.hemi_ground.w)))) * fast::clamp(_245.weather.z * 4.0, 0.0, 1.0);
                _4882 = mix(_4871, 0.4600000083446502685546875, _2502);
                _4881 = _2502;
                _4880 = _4877 * (1.0 - _2502);
            }
            else
            {
                _4882 = _4871;
                _4881 = 0.0;
                _4880 = _4877;
            }
            float2 _2239 = float2(_4880, _4881);
            _4883 = float3(fast::max(_245.weather.x, 0.85000002384185791015625 * _245.weather.y) * (1.0 - _2239.y), _4882, 1.0 - _2239.x);
            break;
        } while(false);
        float3 _1683 = _4883;
        _1683.x *= _1745;
        if ((_1683.x <= _716.gates.x) || (_1683.y >= _716.gates.y))
        {
            _4934 = float4(0.0);
            break;
        }
        float2 _1817 = _1954.xz * 15.0;
        float2 _3601 = floor(_1817);
        float2 _3603 = fract(_1817);
        float2 _3589 = (_3603 * _3603) * (float2(3.0) - (_3603 * 2.0));
        float3 _3642 = fract(_3601.xyx * 0.103100001811981201171875);
        float3 _3636 = _3642 + float3(dot(_3642, _3642.yzx + float3(33.3300018310546875)));
        float3 _3667 = fract((_3601 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
        float3 _3661 = _3667 + float3(dot(_3667, _3667.yzx + float3(33.3300018310546875)));
        float3 _3692 = fract((_3601 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
        float3 _3686 = _3692 + float3(dot(_3692, _3692.yzx + float3(33.3300018310546875)));
        float3 _3717 = fract((_3601 + float2(1.0)).xyx * 0.103100001811981201171875);
        float3 _3711 = _3717 + float3(dot(_3717, _3717.yzx + float3(33.3300018310546875)));
        float2 _1823 = (_1954.zx * 19.0) + float2(4.0);
        float2 _3750 = floor(_1823);
        float2 _3752 = fract(_1823);
        float2 _3738 = (_3752 * _3752) * (float2(3.0) - (_3752 * 2.0));
        float3 _3791 = fract(_3750.xyx * 0.103100001811981201171875);
        float3 _3785 = _3791 + float3(dot(_3791, _3791.yzx + float3(33.3300018310546875)));
        float3 _3816 = fract((_3750 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
        float3 _3810 = _3816 + float3(dot(_3816, _3816.yzx + float3(33.3300018310546875)));
        float3 _3841 = fract((_3750 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
        float3 _3835 = _3841 + float3(dot(_3841, _3841.yzx + float3(33.3300018310546875)));
        float3 _3866 = fract((_3750 + float2(1.0)).xyx * 0.103100001811981201171875);
        float3 _3860 = _3866 + float3(dot(_3866, _3866.yzx + float3(33.3300018310546875)));
        float2 _1827 = float2(mix(mix(fract((_3636.x + _3636.y) * _3636.z), fract((_3661.x + _3661.y) * _3661.z), _3589.x), mix(fract((_3686.x + _3686.y) * _3686.z), fract((_3711.x + _3711.y) * _3711.z), _3589.x), _3589.y), mix(mix(fract((_3785.x + _3785.y) * _3785.z), fract((_3810.x + _3810.y) * _3810.z), _3738.x), mix(fract((_3835.x + _3835.y) * _3835.z), fract((_3860.x + _3860.y) * _3860.z), _3738.x), _3738.y)) - float2(0.5);
        float2 _4887;
        do
        {
            float _3912 = _245.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_4865), length(_4870))));
            if (_3912 <= 0.0)
            {
                _4887 = float2(0.0);
                break;
            }
            float2 _3921 = _1954.xz * 1.35000002384185791015625;
            float4 _3890 = fast::clamp(float4(_245.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
            float3 _4059 = fract(floor(_3921).xyx * 0.103100001811981201171875);
            float3 _4053 = _4059 + float3(dot(_4059, _4059.yzx + float3(33.3300018310546875)));
            float _4077 = fract((_4053.x + _4053.y) * _4053.z);
            float2 _4016 = (fract(_3921) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4077) - float2(0.5)) * 0.180000007152557373046875);
            float _4018 = length(_4016);
            float _4022 = fract((_245.sun_color.w * 1.5499999523162841796875) + _4077);
            float _4026 = _4018 - (0.310000002384185791015625 * _4022);
            float _4031 = fast::clamp(1.0 - (abs(_4026) * 10.5263156890869140625), 0.0, 1.0);
            float2 _4052 = _4016 * (((_3890.x * (((smoothstep(0.0, 0.07999999821186065673828125, _4022) * (1.0 - _4022)) * _4031) * _4031)) * sin(_4026 * 84.0)) / fast::max(_4018, 0.001000000047497451305389404296875));
            float2 _4884;
            if (_3890.y > 0.0)
            {
                float2 _3941 = (_3921 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                float3 _4148 = fract(floor(_3941).xyx * 0.103100001811981201171875);
                float3 _4142 = _4148 + float3(dot(_4148, _4148.yzx + float3(33.3300018310546875)));
                float _4166 = fract((_4142.x + _4142.y) * _4142.z);
                float2 _4105 = (fract(_3941) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4166) - float2(0.5)) * 0.180000007152557373046875);
                float _4107 = length(_4105);
                float _4111 = fract(((_245.sun_color.w * 1.4414999485015869140625) + 0.25) + _4166);
                float _4115 = _4107 - (0.310000002384185791015625 * _4111);
                float _4120 = fast::clamp(1.0 - (abs(_4115) * 10.5263156890869140625), 0.0, 1.0);
                _4884 = _4052 + (_4105 * (((_3890.y * (((smoothstep(0.0, 0.07999999821186065673828125, _4111) * (1.0 - _4111)) * _4120) * _4120)) * sin(_4115 * 84.0)) / fast::max(_4107, 0.001000000047497451305389404296875)));
            }
            else
            {
                _4884 = _4052;
            }
            float2 _4885;
            if (_3890.z > 0.0)
            {
                float2 _3957 = (_3921 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                float3 _4237 = fract(floor(_3957).xyx * 0.103100001811981201171875);
                float3 _4231 = _4237 + float3(dot(_4237, _4237.yzx + float3(33.3300018310546875)));
                float _4255 = fract((_4231.x + _4231.y) * _4231.z);
                float2 _4194 = (fract(_3957) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4255) - float2(0.5)) * 0.180000007152557373046875);
                float _4196 = length(_4194);
                float _4200 = fract(((_245.sun_color.w * 1.65850007534027099609375) + 0.5) + _4255);
                float _4204 = _4196 - (0.310000002384185791015625 * _4200);
                float _4209 = fast::clamp(1.0 - (abs(_4204) * 10.5263156890869140625), 0.0, 1.0);
                _4885 = _4884 + (_4194 * (((_3890.z * (((smoothstep(0.0, 0.07999999821186065673828125, _4200) * (1.0 - _4200)) * _4209) * _4209)) * sin(_4204 * 84.0)) / fast::max(_4196, 0.001000000047497451305389404296875)));
            }
            else
            {
                _4885 = _4884;
            }
            float2 _4886;
            if (_3890.w > 0.0)
            {
                float2 _3973 = (_3921 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                float3 _4326 = fract(floor(_3973).xyx * 0.103100001811981201171875);
                float3 _4320 = _4326 + float3(dot(_4326, _4326.yzx + float3(33.3300018310546875)));
                float _4344 = fract((_4320.x + _4320.y) * _4320.z);
                float2 _4283 = (fract(_3973) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4344) - float2(0.5)) * 0.180000007152557373046875);
                float _4285 = length(_4283);
                float _4289 = fract(((_245.sun_color.w * 1.3329999446868896484375) + 0.75) + _4344);
                float _4293 = _4285 - (0.310000002384185791015625 * _4289);
                float _4298 = fast::clamp(1.0 - (abs(_4293) * 10.5263156890869140625), 0.0, 1.0);
                _4886 = _4885 + (_4283 * (((_3890.w * (((smoothstep(0.0, 0.07999999821186065673828125, _4289) * (1.0 - _4289)) * _4298) * _4298)) * sin(_4293 * 84.0)) / fast::max(_4285, 0.001000000047497451305389404296875)));
            }
            else
            {
                _4886 = _4885;
            }
            _4887 = _4886 * (0.3400000035762786865234375 * _3912);
            break;
        } while(false);
        float2 _1690 = (_1827 * ((_1683.z * _1683.y) * _716.trace.w)) + _4887;
        float3 _1843 = _1681;
        float3 _1850 = fast::normalize(_1843 + float3(_1690.x, 0.0, _1690.y));
        _1681 = _1850;
        float3 _1856 = fast::normalize(_245.camera_pos.xyz - _1954);
        float3 _1860 = reflect(-_1856, _1850);
        float3 _1696 = _1860;
        float3 _4360 = mix(_245.hemi_ground.xyz, _245.hemi_sky.xyz, float3((_1696.y * 0.5) + 0.5));
        float3 _4888;
        do
        {
            if (_245.weather.w <= 0.0)
            {
                _4888 = _4360;
                break;
            }
            _4888 = mix(_4360, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4360, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_245.weather.w));
            break;
        } while(false);
        float3 _4890;
        if ((_245.flags & 16u) != 0u)
        {
            float3 _1878 = env_tex.sample(env_samp, _1860, level(_1683.y * _245.max_lod)).xyz;
            float3 _4889;
            do
            {
                if (_245.weather.w <= 0.0)
                {
                    _4889 = _1878;
                    break;
                }
                _4889 = mix(_1878, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_1878, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_245.weather.w));
                break;
            } while(false);
            _4890 = _4889 * _245.ibl_strength;
        }
        else
        {
            _4890 = _4888;
        }
        float _1904 = fast::clamp(dot(_1681, _1856), 0.0, 1.0);
        float3 _4908;
        do
        {
            float4 _4459 = _716.view_proj * float4(_1954, 1.0);
            float4 _4408 = _4459;
            float4 _4467 = _716.view_proj * float4(_1860, 0.0);
            float4 _4409 = _4467;
            float _4891;
            if (_4409.w < 0.0)
            {
                _4891 = fast::min(_716.ssr_params.y, (_716.trace.x - _4408.w) / _4409.w);
            }
            else
            {
                _4891 = _716.ssr_params.y;
            }
            if (_4891 <= 0.0)
            {
                _4908 = _4890;
                break;
            }
            float4 _4494 = _4459 + (_4467 * _4891);
            float4 _4411 = _4494;
            float2 _4503 = ((_4494.xy / float2(_4411.w)) * float2(0.5, -0.5)) + float2(0.5);
            float _4506 = 1.0 / _4408.w;
            float _4509 = 1.0 / _4411.w;
            float _4699 = fract(52.98291778564453125 * fract(dot(floor(in.uv / _245.inv_screen), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
            uint _4517 = uint(_716.ssr_params.w);
            uint _4892;
            bool _4893;
            float _4894;
            _4894 = 0.0;
            _4893 = true;
            _4892 = 1u;
            float _4537;
            bool _4569;
            bool _4902;
            float3 _4909;
            for (;;)
            {
                if (_4892 <= _4517)
                {
                    float _4532 = ((float(_4892) - 0.5) + (0.5 * _4699)) / float(_4517);
                    _4537 = _4532 * (0.449999988079071044921875 + (0.550000011920928955078125 * _4532));
                    float2 _4542 = mix(in.uv, _4503, float2(_4537));
                    if (any(_4542 < float2(0.00200000009499490261077880859375)) || any(_4542 > float2(0.99800002574920654296875)))
                    {
                        _4909 = _4922;
                        _4902 = false;
                        break;
                    }
                    float4 _4708 = main_depth.sample(depth_samp, _4542, level(0.0));
                    float _4709 = _4708.x;
                    float _4714 = _716.trace.x / fast::max(_4709, 1.0000000133514319600180897396058e-10);
                    bool _4727 = ((_4709 > 0.0) && (_4714 > (_4408.w - 0.119999997317790985107421875))) && (((1.0 / mix(_4506, _4509, _4537)) - _4714) >= 0.0);
                    _4569 = !_4727;
                    if (!(_4893 && _4727))
                    {
                        uint _4685 = _4892 + uint(1);
                        _4894 = _4537;
                        _4893 = _4569;
                        _4892 = _4685;
                        continue;
                    }
                    float _4896;
                    _4896 = _4537;
                    float _4941;
                    float _4942;
                    uint _4895 = 0u;
                    float _4897 = _4894;
                    for (; _4895 < 6u; _4897 = _4942, _4896 = _4941, _4895++)
                    {
                        float _4582 = (_4897 + _4896) * 0.5;
                        float4 _4736 = main_depth.sample(depth_samp, mix(in.uv, _4503, float2(_4582)), level(0.0));
                        float _4737 = _4736.x;
                        float _4742 = _716.trace.x / fast::max(_4737, 1.0000000133514319600180897396058e-10);
                        if (((_4737 > 0.0) && (_4742 > (_4408.w - 0.119999997317790985107421875))) && (((1.0 / mix(_4506, _4509, _4582)) - _4742) >= 0.0))
                        {
                            _4942 = _4897;
                            _4941 = _4582;
                        }
                        else
                        {
                            _4942 = _4582;
                            _4941 = _4896;
                        }
                    }
                    float2 _4610 = mix(in.uv, _4503, float2(_4896));
                    float _4614 = mix(_4506, _4509, _4896);
                    if ((any(_4610 < float2(0.00200000009499490261077880859375)) || any(_4610 > float2(0.99800002574920654296875))) || (length((_4610 - in.uv) / _245.inv_screen) < 1.5))
                    {
                        uint _4685 = _4892 + uint(1);
                        _4894 = _4537;
                        _4893 = _4569;
                        _4892 = _4685;
                        continue;
                    }
                    float4 _4764 = main_depth.sample(depth_samp, _4610, level(0.0));
                    float _4765 = _4764.x;
                    float _4770 = _716.trace.x / fast::max(_4765, 1.0000000133514319600180897396058e-10);
                    float _4773 = (1.0 / _4614) - _4770;
                    if ((!(((_4765 > 0.0) && (_4770 > (_4408.w - 0.119999997317790985107421875))) && (_4773 >= 0.0))) || (_4773 > (_716.ssr_params.z * (1.0 + (0.0599999986588954925537109375 / _4614)))))
                    {
                        uint _4685 = _4892 + uint(1);
                        _4894 = _4537;
                        _4893 = _4569;
                        _4892 = _4685;
                        continue;
                    }
                    float2 _4444 = fast::min(_4610, float2(1.0) - _4610);
                    float2 _4784 = _245.inv_screen * ((_716.trace.z * _1683.y) * _1683.y);
                    _4909 = mix(_4890, ((((scene_color.sample(scene_samp, _4610, level(0.0)).xyz * 0.4000000059604644775390625) + (scene_color.sample(scene_samp, fast::clamp(_4610 + float2(_4784.x, 0.0), float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.1500000059604644775390625)) + (scene_color.sample(scene_samp, fast::clamp(_4610 - float2(_4784.x, 0.0), float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.1500000059604644775390625)) + (scene_color.sample(scene_samp, fast::clamp(_4610 + float2(0.0, _4784.y), float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.1500000059604644775390625)) + (scene_color.sample(scene_samp, fast::clamp(_4610 - float2(0.0, _4784.y), float2(0.00200000009499490261077880859375), float2(0.99800002574920654296875)), level(0.0)).xyz * 0.1500000059604644775390625), float3(smoothstep(0.00200000009499490261077880859375, _716.trace.y, fast::min(_4444.x, _4444.y)) * ((1.0 - smoothstep(0.75, 1.0, _4896)) * (1.0 - smoothstep(0.550000011920928955078125, 0.920000016689300537109375, dot(_1860, _1856))))));
                    _4902 = true;
                    break;
                }
                else
                {
                    _4909 = _4922;
                    _4902 = false;
                    break;
                }
            }
            if (_4902)
            {
                _4908 = _4909;
                break;
            }
            _4908 = _4890;
            break;
        } while(false);
        _4934 = float4(_4908 * _716.tint_pad.xyz, ((_716.ssr_params.x * smoothstep(_716.gates.x, 1.0, _1683.x)) * (1.0 - smoothstep(0.0, _716.gates.y, _1683.y))) * mix(mix(0.039999999105930328369140625, 1.0, powr(1.0 - _1904, 5.0)), 1.0, 0.2199999988079071044921875 * (1.0 - smoothstep(0.449999988079071044921875, 1.0, _1904))));
        break;
    } while(false);
    out._entryPointOutput = _4934;
    return out;
}
