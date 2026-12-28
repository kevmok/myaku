#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct PbrMaterialUniform
{
    float4 base_color_factor;
    float4 emissive_factor_strength;
    float4 uv_transform;
    float4 uv_rot;
    float metallic_factor;
    float roughness_factor;
    float normal_scale;
    float occlusion_strength;
    float alpha_cutoff;
    uint alpha_mode;
    uint shading_mode;
    float porosity;
    float4 ext_pbr;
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

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 v_uv [[user(locn0), center_no_perspective]];
    float3 v_world_pos [[user(locn1)]];
    float3 v_world_normal [[user(locn2)]];
    float4 v_gouraud [[user(locn3), center_no_perspective]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _139 [[buffer(0)]], constant PbrSceneUniform& _279 [[buffer(1)]], constant CascadeUniform& _292 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> emissive_tex [[texture(1)]], texture2d_array<float> sun_depth [[texture(2)]], texture2d<float> spot_depth [[texture(3)]], texture2d<float> ao_tex [[texture(4)]], texture2d<float> contact_tex [[texture(5)]], sampler albedo_samp [[sampler(0)]], sampler emissive_samp [[sampler(1)]], sampler sun_samp [[sampler(2)]], sampler spot_samp [[sampler(3)]], sampler ao_samp [[sampler(4)]], sampler contact_samp [[sampler(5)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _2473 = in.v_uv * _139.uv_transform.zw;
    float2 _2466 = _2473;
    float2 _2491 = (_139.uv_transform.xy + (_2473 * _139.uv_rot.x)) + (float2(_2466.y, -_2466.x) * _139.uv_rot.y);
    uint2 _2492 = uint2(albedo_tex.get_width(), albedo_tex.get_height());
    float2 _2508 = float2(float(_2492.x), float(_2492.y));
    float4 _2129 = albedo_tex.sample(albedo_samp, ((floor(_2491 * _2508) + float2(0.5)) / _2508), level(0.0)) * _139.base_color_factor;
    float3 _2190 = dfdx(in.v_world_pos);
    float3 _2193 = dfdy(in.v_world_pos);
    float _2199 = (_139.alpha_mode == 1u) ? _139.alpha_cutoff : 0.0;
    float2 _2137 = _139.uv_rot.zw;
    uint _2534 = uint(_2137.y);
    if (_2199 > 0.0)
    {
        bool _2540 = _2129.w >= _2199;
        bool _5694;
        if ((_2534 & 1u) != 0u)
        {
            float _2546 = fwidth(_2129.w);
            bool _5695;
            if ((((_2546 > 9.9999997473787516355514526367188e-06) && (_139.base_color_factor.w >= _2199)) && (_2129.w > 0.0)) && (_2129.w < _139.base_color_factor.w))
            {
                _5695 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_2129.w - _2199) / _2546) + 0.5, 0.0, 1.0);
            }
            else
            {
                _5695 = _2540;
            }
            _5694 = _5695;
        }
        else
        {
            _5694 = _2540;
        }
        if (!_5694)
        {
            discard_fragment();
        }
    }
    if ((_2137.x > 0.0) || ((_2534 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _2137.x) != ((_2534 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
    float3 _2213 = fast::normalize(in.v_world_normal);
    float3 _5737;
    if (((any(_279.weather.xyz > float3(0.0)) && (_139.alpha_mode != 2u)) && (_139.shading_mode == 1u)) && (_139.ext_pbr.w <= 0.0))
    {
        float3 _2143 = _2213;
        float _2645 = fast::max(_279.weather.x, 0.85000002384185791015625 * _279.weather.y);
        float3 _5712;
        float3 _5729;
        if ((_2645 > 0.0) && (_2143.y > 0.0))
        {
            float3 _5730;
            if (((_2143.y > 0.85000002384185791015625) && (_2645 > 0.449999988079071044921875)) && (_139.metallic_factor < 1.0))
            {
                float2 _2692 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _2838 = floor(_2692);
                float2 _2840 = fract(_2692);
                float2 _2826 = (_2840 * _2840) * (float2(3.0) - (_2840 * 2.0));
                float3 _2879 = fract(_2838.xyx * 0.103100001811981201171875);
                float3 _2873 = _2879 + float3(dot(_2879, _2879.yzx + float3(33.3300018310546875)));
                float3 _2904 = fract((_2838 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _2898 = _2904 + float3(dot(_2904, _2904.yzx + float3(33.3300018310546875)));
                float3 _2929 = fract((_2838 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _2923 = _2929 + float3(dot(_2929, _2929.yzx + float3(33.3300018310546875)));
                float3 _2954 = fract((_2838 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _2948 = _2954 + float3(dot(_2954, _2954.yzx + float3(33.3300018310546875)));
                float2 _2699 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _2987 = floor(_2699);
                float2 _2989 = fract(_2699);
                float2 _2975 = (_2989 * _2989) * (float2(3.0) - (_2989 * 2.0));
                float3 _3028 = fract(_2987.xyx * 0.103100001811981201171875);
                float3 _3022 = _3028 + float3(dot(_3028, _3028.yzx + float3(33.3300018310546875)));
                float3 _3053 = fract((_2987 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3047 = _3053 + float3(dot(_3053, _3053.yzx + float3(33.3300018310546875)));
                float3 _3078 = fract((_2987 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3072 = _3078 + float3(dot(_3078, _3078.yzx + float3(33.3300018310546875)));
                float3 _3103 = fract((_2987 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _3097 = _3103 + float3(dot(_3103, _3103.yzx + float3(33.3300018310546875)));
                float _2702 = (0.7200000286102294921875 * mix(mix(fract((_2873.x + _2873.y) * _2873.z), fract((_2898.x + _2898.y) * _2898.z), _2826.x), mix(fract((_2923.x + _2923.y) * _2923.z), fract((_2948.x + _2948.y) * _2948.z), _2826.x), _2826.y)) + (0.2800000011920928955078125 * mix(mix(fract((_3022.x + _3022.y) * _3022.z), fract((_3047.x + _3047.y) * _3047.z), _2975.x), mix(fract((_3072.x + _3072.y) * _3072.z), fract((_3097.x + _3097.y) * _3097.z), _2975.x), _2975.y));
                float _2717 = ((1.0 - _139.metallic_factor) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _2143.y)) * smoothstep(_2702, _2702 + 0.12999999523162841796875, (_2645 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float3 _5731;
                if (_2717 > 0.0)
                {
                    float2 _5699;
                    do
                    {
                        float _3149 = _279.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_2190), length(_2193))));
                        if (_3149 <= 0.0)
                        {
                            _5699 = float2(0.0);
                            break;
                        }
                        float2 _3158 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _3127 = fast::clamp(float4(_279.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _3296 = fract(floor(_3158).xyx * 0.103100001811981201171875);
                        float3 _3290 = _3296 + float3(dot(_3296, _3296.yzx + float3(33.3300018310546875)));
                        float _3314 = fract((_3290.x + _3290.y) * _3290.z);
                        float2 _3253 = (fract(_3158) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _3314) - float2(0.5)) * 0.180000007152557373046875);
                        float _3255 = length(_3253);
                        float _3259 = fract((_279.sun_color.w * 1.5499999523162841796875) + _3314);
                        float _3263 = _3255 - (0.310000002384185791015625 * _3259);
                        float _3268 = fast::clamp(1.0 - (abs(_3263) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _3289 = _3253 * (((_3127.x * (((smoothstep(0.0, 0.07999999821186065673828125, _3259) * (1.0 - _3259)) * _3268) * _3268)) * sin(_3263 * 84.0)) / fast::max(_3255, 0.001000000047497451305389404296875));
                        float2 _5696;
                        if (_3127.y > 0.0)
                        {
                            float2 _3178 = (_3158 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _3385 = fract(floor(_3178).xyx * 0.103100001811981201171875);
                            float3 _3379 = _3385 + float3(dot(_3385, _3385.yzx + float3(33.3300018310546875)));
                            float _3403 = fract((_3379.x + _3379.y) * _3379.z);
                            float2 _3342 = (fract(_3178) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _3403) - float2(0.5)) * 0.180000007152557373046875);
                            float _3344 = length(_3342);
                            float _3348 = fract(((_279.sun_color.w * 1.4414999485015869140625) + 0.25) + _3403);
                            float _3352 = _3344 - (0.310000002384185791015625 * _3348);
                            float _3357 = fast::clamp(1.0 - (abs(_3352) * 10.5263156890869140625), 0.0, 1.0);
                            _5696 = _3289 + (_3342 * (((_3127.y * (((smoothstep(0.0, 0.07999999821186065673828125, _3348) * (1.0 - _3348)) * _3357) * _3357)) * sin(_3352 * 84.0)) / fast::max(_3344, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _5696 = _3289;
                        }
                        float2 _5697;
                        if (_3127.z > 0.0)
                        {
                            float2 _3194 = (_3158 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _3474 = fract(floor(_3194).xyx * 0.103100001811981201171875);
                            float3 _3468 = _3474 + float3(dot(_3474, _3474.yzx + float3(33.3300018310546875)));
                            float _3492 = fract((_3468.x + _3468.y) * _3468.z);
                            float2 _3431 = (fract(_3194) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _3492) - float2(0.5)) * 0.180000007152557373046875);
                            float _3433 = length(_3431);
                            float _3437 = fract(((_279.sun_color.w * 1.65850007534027099609375) + 0.5) + _3492);
                            float _3441 = _3433 - (0.310000002384185791015625 * _3437);
                            float _3446 = fast::clamp(1.0 - (abs(_3441) * 10.5263156890869140625), 0.0, 1.0);
                            _5697 = _5696 + (_3431 * (((_3127.z * (((smoothstep(0.0, 0.07999999821186065673828125, _3437) * (1.0 - _3437)) * _3446) * _3446)) * sin(_3441 * 84.0)) / fast::max(_3433, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _5697 = _5696;
                        }
                        float2 _5698;
                        if (_3127.w > 0.0)
                        {
                            float2 _3210 = (_3158 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _3563 = fract(floor(_3210).xyx * 0.103100001811981201171875);
                            float3 _3557 = _3563 + float3(dot(_3563, _3563.yzx + float3(33.3300018310546875)));
                            float _3581 = fract((_3557.x + _3557.y) * _3557.z);
                            float2 _3520 = (fract(_3210) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _3581) - float2(0.5)) * 0.180000007152557373046875);
                            float _3522 = length(_3520);
                            float _3526 = fract(((_279.sun_color.w * 1.3329999446868896484375) + 0.75) + _3581);
                            float _3530 = _3522 - (0.310000002384185791015625 * _3526);
                            float _3535 = fast::clamp(1.0 - (abs(_3530) * 10.5263156890869140625), 0.0, 1.0);
                            _5698 = _5697 + (_3520 * (((_3127.w * (((smoothstep(0.0, 0.07999999821186065673828125, _3526) * (1.0 - _3526)) * _3535) * _3535)) * sin(_3530 * 84.0)) / fast::max(_3522, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _5698 = _5697;
                        }
                        _5699 = _5698 * (0.3400000035762786865234375 * _3149);
                        break;
                    } while(false);
                    float2 _2627 = _5699;
                    _5731 = fast::normalize(mix(_2213, fast::normalize(float3(_2627.x, 1.0, _2627.y)), float3(_2717)));
                }
                else
                {
                    _5731 = _2213;
                }
                _5730 = _5731;
            }
            else
            {
                _5730 = _2213;
            }
            _5729 = _5730;
            _5712 = _2129.xyz * (1.0 - (0.800000011920928955078125 * ((((_2645 * smoothstep(0.0, 0.64999997615814208984375, _2143.y)) * _139.porosity) * (1.0 - _139.metallic_factor)) * fast::clamp((_139.roughness_factor - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0))));
        }
        else
        {
            _5729 = _2213;
            _5712 = _2129.xyz;
        }
        float3 _5735;
        float3 _5736;
        if ((_279.weather.z > 0.0) && (_2143.y >= 0.0))
        {
            float2 _2766 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _2768 = _2766 * 1.60000002384185791015625;
            float2 _3596 = floor(_2768);
            float2 _3598 = fract(_2768);
            float2 _3584 = (_3598 * _3598) * (float2(3.0) - (_3598 * 2.0));
            float3 _3637 = fract(_3596.xyx * 0.103100001811981201171875);
            float3 _3631 = _3637 + float3(dot(_3637, _3637.yzx + float3(33.3300018310546875)));
            float3 _3662 = fract((_3596 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _3656 = _3662 + float3(dot(_3662, _3662.yzx + float3(33.3300018310546875)));
            float3 _3687 = fract((_3596 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _3681 = _3687 + float3(dot(_3687, _3687.yzx + float3(33.3300018310546875)));
            float3 _3712 = fract((_3596 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _3706 = _3712 + float3(dot(_3712, _3712.yzx + float3(33.3300018310546875)));
            float2 _2772 = _2766 * 7.5;
            float2 _3745 = floor(_2772);
            float2 _3747 = fract(_2772);
            float2 _3733 = (_3747 * _3747) * (float2(3.0) - (_3747 * 2.0));
            float3 _3786 = fract(_3745.xyx * 0.103100001811981201171875);
            float3 _3780 = _3786 + float3(dot(_3786, _3786.yzx + float3(33.3300018310546875)));
            float3 _3811 = fract((_3745 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _3805 = _3811 + float3(dot(_3811, _3811.yzx + float3(33.3300018310546875)));
            float3 _3836 = fract((_3745 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _3830 = _3836 + float3(dot(_3836, _3836.yzx + float3(33.3300018310546875)));
            float3 _3861 = fract((_3745 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _3855 = _3861 + float3(dot(_3861, _3861.yzx + float3(33.3300018310546875)));
            float _2780 = ((0.7200000286102294921875 * mix(mix(fract((_3631.x + _3631.y) * _3631.z), fract((_3656.x + _3656.y) * _3656.z), _3584.x), mix(fract((_3681.x + _3681.y) * _3681.z), fract((_3706.x + _3706.y) * _3706.z), _3584.x), _3584.y)) + (0.2800000011920928955078125 * mix(mix(fract((_3780.x + _3780.y) * _3780.z), fract((_3805.x + _3805.y) * _3805.z), _3733.x), mix(fract((_3830.x + _3830.y) * _3830.z), fract((_3855.x + _3855.y) * _3855.z), _3733.x), _3733.y))) - 0.5;
            float _2782 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _279.weather.z) + (_2780 * 0.2700000107288360595703125);
            float _2795 = smoothstep(_2782 - 0.10999999940395355224609375, _2782 + 0.10999999940395355224609375, dot(_2213, fast::normalize(float3(_279.hemi_sky.w, 1.0, _279.hemi_ground.w)))) * fast::clamp(_279.weather.z * 4.0, 0.0, 1.0);
            _5736 = fast::normalize(mix(_5729, _2213, float3(0.699999988079071044921875 * _2795)));
            _5735 = mix(_5712, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_2795));
        }
        else
        {
            _5736 = _5729;
            _5735 = _5712;
        }
        _2129.x = _5735.x;
        _2129.y = _5735.y;
        _2129.z = _5735.z;
        _5737 = _5736;
    }
    else
    {
        _5737 = _2213;
    }
    float _3885 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _5788;
    do
    {
        float _3929 = dot(in.v_world_pos - _279.camera_pos.xyz, _292.forward_falloff.xyz);
        if (_3929 >= _292.splits.w)
        {
            _5788 = 1.0;
            break;
        }
        int _3950 = (_3929 > _292.splits.z) ? 3 : ((_3929 > _292.splits.y) ? 2 : int(_3929 > _292.splits.x));
        float4x4 _3901 = transpose(_292.cascade_vp[_3950]);
        float _5756;
        do
        {
            float _4047 = (_3950 < 0) ? _279.shadow_texel_bias.z : _279.shadow_texel_bias.x;
            float _5738;
            if (_3950 < 0)
            {
                float _4059 = fast::max(_279.lamp_dir_outer[_279.shadow_lamp].w, 0.001000000047497451305389404296875);
                _5738 = (((fast::max(0.0, (_292.cascade_vp[_3950] * float4(in.v_world_pos, 1.0)).w) * _4047) * 2.0) * sqrt(fast::clamp(1.0 - (_4059 * _4059), 0.0, 1.0))) / _4059;
            }
            else
            {
                _5738 = _292.world_texel[max(0, _3950)];
            }
            float4 _4106 = _292.cascade_vp[_3950] * float4(in.v_world_pos + (_5737 * ((_5738 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5737, _279.sun_dir_and_intensity.xyz) * dot(_5737, _279.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
            float4 _4009 = _4106;
            if (_4009.w <= 0.0)
            {
                _5756 = 1.0;
                break;
            }
            float3 _4117 = _4106.xyz / float3(_4009.w);
            float3 _4010 = _4117;
            float2 _4122 = (_4117.xy * float2(0.5, -0.5)) + float2(0.5);
            if (((any(_4122 < float2(0.0)) || any(_4122 > float2(1.0))) || (_4010.z < 0.0)) || (_4010.z > 1.0))
            {
                _5756 = 1.0;
                break;
            }
            float4 _4146 = _292.cascade_vp[_3950] * float4(_2190, 0.0);
            float4 _4012 = _4146;
            float4 _4153 = _292.cascade_vp[_3950] * float4(_2193, 0.0);
            float4 _4013 = _4153;
            float3 _4014 = (_4146.xyz - (_4117 * _4012.w)) * float3(0.5, -0.5, 1.0);
            float3 _4015 = (_4153.xyz - (_4117 * _4013.w)) * float3(0.5, -0.5, 1.0);
            float _4180 = (_4014.x * _4015.y) - (_4014.y * _4015.x);
            float2 _4212 = select(fast::clamp(float2((_4014.z * _4015.y) - (_4014.y * _4015.z), (_4014.x * _4015.z) - (_4014.z * _4015.x)) / float2(_4180), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4180) < 9.9999999600419720025001879548654e-13));
            float _4229 = (_4010.z - ((_3950 < 0) ? _279.shadow_texel_bias.w : _279.shadow_texel_bias.y)) - dot(abs(_4212), float2(_4047) * 0.550000011920928955078125);
            float _5745;
            if ((_292.up_pcss.w > 0.0) && (_3950 <= 0))
            {
                float _5740;
                float _5741;
                _5741 = 0.0;
                _5740 = 0.0;
                float _5891;
                float _5892;
                for (int _5739 = 0; _5739 < 16; _5741 = _5892, _5740 = _5891, _5739++)
                {
                    float _4358 = (float(_5739) * 2.3999631404876708984375) + _3885;
                    float2 _4247 = (float2(cos(_4358), sin(_4358)) * sqrt((float(_5739) + 0.5) * 0.0625)) * (6.0 * _4047);
                    float2 _4250 = _4122 + _4247;
                    float _5751;
                    do
                    {
                        if (_3950 < 0)
                        {
                            _5751 = spot_depth.sample(spot_samp, _4250, level(0.0)).x;
                            break;
                        }
                        float3 _4393 = float3(_4250, float(_3950));
                        _5751 = sun_depth.sample(sun_samp, _4393.xy, uint(rint(_4393.z)), level(0.0)).x;
                        break;
                    } while(false);
                    if (_5751 < (_4229 + dot(_4212, _4247)))
                    {
                        _5892 = _5741 + ((_3950 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5751 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _279.lamp_pos_radius[min(5u, _279.shadow_lamp)].w)))))) : _5751);
                        _5891 = _5740 + 1.0;
                    }
                    else
                    {
                        _5892 = _5741;
                        _5891 = _5740;
                    }
                }
                float _5746;
                if (_5740 > 0.0)
                {
                    float _4292 = _5741 / _5740;
                    _5746 = fast::clamp(0.800000011920928955078125 + (((_3950 < 0) ? ((_4009.w - _4292) / fast::max(_4292, 0.1500000059604644775390625)) : ((_4010.z - _4292) / length(_3901[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                }
                else
                {
                    _5746 = 1.7000000476837158203125;
                }
                _5745 = _5746;
            }
            else
            {
                _5745 = 1.7000000476837158203125;
            }
            float _5743;
            _5743 = 0.0;
            float _4342;
            for (int _5742 = 0; _5742 < 16; _5743 = _4342, _5742++)
            {
                float _4405 = (float(_5742) * 2.3999631404876708984375) + _3885;
                float2 _4329 = (float2(cos(_4405), sin(_4405)) * sqrt((float(_5742) + 0.5) * 0.0625)) * (_4047 * _5745);
                float2 _4337 = _4122 + _4329;
                float _5748;
                do
                {
                    if (_3950 < 0)
                    {
                        _5748 = spot_depth.sample(spot_samp, _4337, level(0.0)).x;
                        break;
                    }
                    float3 _4440 = float3(_4337, float(_3950));
                    _5748 = sun_depth.sample(sun_samp, _4440.xy, uint(rint(_4440.z)), level(0.0)).x;
                    break;
                } while(false);
                _4342 = _5743 + step(_4229 + dot(_4212, _4329), _5748);
            }
            _5756 = _5743 * 0.0625;
            break;
        } while(false);
        float _3973 = smoothstep(_292.splits[_3950] * 0.89999997615814208984375, _292.splits[_3950], _3929);
        float _5787;
        if (_3973 > 0.0)
        {
            float _5786;
            if (_3950 < 3)
            {
                int _3981 = _3950 + 1;
                int _3983 = _3950 + 1;
                float4x4 _3911 = transpose(_292.cascade_vp[_3983]);
                float _5775;
                do
                {
                    float _4490 = (_3981 < 0) ? _279.shadow_texel_bias.z : _279.shadow_texel_bias.x;
                    float _5757;
                    if (_3981 < 0)
                    {
                        float _4502 = fast::max(_279.lamp_dir_outer[_279.shadow_lamp].w, 0.001000000047497451305389404296875);
                        _5757 = (((fast::max(0.0, (_292.cascade_vp[_3983] * float4(in.v_world_pos, 1.0)).w) * _4490) * 2.0) * sqrt(fast::clamp(1.0 - (_4502 * _4502), 0.0, 1.0))) / _4502;
                    }
                    else
                    {
                        _5757 = _292.world_texel[max(0, _3981)];
                    }
                    float4 _4549 = _292.cascade_vp[_3983] * float4(in.v_world_pos + (_5737 * ((_5757 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5737, _279.sun_dir_and_intensity.xyz) * dot(_5737, _279.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                    float4 _4452 = _4549;
                    if (_4452.w <= 0.0)
                    {
                        _5775 = 1.0;
                        break;
                    }
                    float3 _4560 = _4549.xyz / float3(_4452.w);
                    float3 _4453 = _4560;
                    float2 _4565 = (_4560.xy * float2(0.5, -0.5)) + float2(0.5);
                    if (((any(_4565 < float2(0.0)) || any(_4565 > float2(1.0))) || (_4453.z < 0.0)) || (_4453.z > 1.0))
                    {
                        _5775 = 1.0;
                        break;
                    }
                    float4 _4589 = _292.cascade_vp[_3983] * float4(_2190, 0.0);
                    float4 _4455 = _4589;
                    float4 _4596 = _292.cascade_vp[_3983] * float4(_2193, 0.0);
                    float4 _4456 = _4596;
                    float3 _4457 = (_4589.xyz - (_4560 * _4455.w)) * float3(0.5, -0.5, 1.0);
                    float3 _4458 = (_4596.xyz - (_4560 * _4456.w)) * float3(0.5, -0.5, 1.0);
                    float _4623 = (_4457.x * _4458.y) - (_4457.y * _4458.x);
                    float2 _4655 = select(fast::clamp(float2((_4457.z * _4458.y) - (_4457.y * _4458.z), (_4457.x * _4458.z) - (_4457.z * _4458.x)) / float2(_4623), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4623) < 9.9999999600419720025001879548654e-13));
                    float _4672 = (_4453.z - ((_3981 < 0) ? _279.shadow_texel_bias.w : _279.shadow_texel_bias.y)) - dot(abs(_4655), float2(_4490) * 0.550000011920928955078125);
                    float _5764;
                    if ((_292.up_pcss.w > 0.0) && (_3981 <= 0))
                    {
                        float _5759;
                        float _5760;
                        _5760 = 0.0;
                        _5759 = 0.0;
                        float _5896;
                        float _5897;
                        for (int _5758 = 0; _5758 < 16; _5760 = _5897, _5759 = _5896, _5758++)
                        {
                            float _4801 = (float(_5758) * 2.3999631404876708984375) + _3885;
                            float2 _4690 = (float2(cos(_4801), sin(_4801)) * sqrt((float(_5758) + 0.5) * 0.0625)) * (6.0 * _4490);
                            float2 _4693 = _4565 + _4690;
                            float _5770;
                            do
                            {
                                if (_3981 < 0)
                                {
                                    _5770 = spot_depth.sample(spot_samp, _4693, level(0.0)).x;
                                    break;
                                }
                                float3 _4836 = float3(_4693, float(_3981));
                                _5770 = sun_depth.sample(sun_samp, _4836.xy, uint(rint(_4836.z)), level(0.0)).x;
                                break;
                            } while(false);
                            if (_5770 < (_4672 + dot(_4655, _4690)))
                            {
                                _5897 = _5760 + ((_3981 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5770 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _279.lamp_pos_radius[min(5u, _279.shadow_lamp)].w)))))) : _5770);
                                _5896 = _5759 + 1.0;
                            }
                            else
                            {
                                _5897 = _5760;
                                _5896 = _5759;
                            }
                        }
                        float _5765;
                        if (_5759 > 0.0)
                        {
                            float _4735 = _5760 / _5759;
                            _5765 = fast::clamp(0.800000011920928955078125 + (((_3981 < 0) ? ((_4452.w - _4735) / fast::max(_4735, 0.1500000059604644775390625)) : ((_4453.z - _4735) / length(_3911[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                        }
                        else
                        {
                            _5765 = 1.7000000476837158203125;
                        }
                        _5764 = _5765;
                    }
                    else
                    {
                        _5764 = 1.7000000476837158203125;
                    }
                    float _5762;
                    _5762 = 0.0;
                    float _4785;
                    for (int _5761 = 0; _5761 < 16; _5762 = _4785, _5761++)
                    {
                        float _4848 = (float(_5761) * 2.3999631404876708984375) + _3885;
                        float2 _4772 = (float2(cos(_4848), sin(_4848)) * sqrt((float(_5761) + 0.5) * 0.0625)) * (_4490 * _5764);
                        float2 _4780 = _4565 + _4772;
                        float _5767;
                        do
                        {
                            if (_3981 < 0)
                            {
                                _5767 = spot_depth.sample(spot_samp, _4780, level(0.0)).x;
                                break;
                            }
                            float3 _4883 = float3(_4780, float(_3981));
                            _5767 = sun_depth.sample(sun_samp, _4883.xy, uint(rint(_4883.z)), level(0.0)).x;
                            break;
                        } while(false);
                        _4785 = _5762 + step(_4672 + dot(_4655, _4772), _5767);
                    }
                    _5775 = _5762 * 0.0625;
                    break;
                } while(false);
                _5786 = _5775;
            }
            else
            {
                _5786 = 1.0;
            }
            _5787 = mix(_5756, _5786, _3973);
        }
        else
        {
            _5787 = _5756;
        }
        _5788 = _5787;
        break;
    } while(false);
    float _2279 = ((_279.flags & 2u) != 0u) ? _5788 : 1.0;
    float _5821;
    if ((_279.flags & 32u) != 0u)
    {
        _5821 = _2279 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _279.inv_screen), level(0.0)).x;
    }
    else
    {
        _5821 = _2279;
    }
    float _5817;
    if ((_279.flags & 4u) != 0u)
    {
        _5817 = mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _279.inv_screen), level(0.0)).w, fast::clamp(_279.ao_strength, 0.0, 1.0));
    }
    else
    {
        _5817 = 1.0;
    }
    float3 _2161 = _5737;
    float3 _4979 = ((((_279.sh[0].xyz * 0.2820949852466583251953125) + ((((_279.sh[1].xyz * _2161.y) + (_279.sh[2].xyz * _2161.z)) + (_279.sh[3].xyz * _2161.x)) * 0.48860299587249755859375)) + (((((_279.sh[4].xyz * _2161.x) * _2161.y) + ((_279.sh[5].xyz * _2161.y) * _2161.z)) + ((_279.sh[7].xyz * _2161.x) * _2161.z)) * 1.09254801273345947265625)) + ((_279.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2161.z) * _2161.z) - 1.0))) + ((_279.sh[8].xyz * 0.546274006366729736328125) * ((_2161.x * _2161.x) - (_2161.y * _2161.y)));
    float3 _4980 = fast::max(float3(0.0), _4979);
    float3 _5812;
    do
    {
        if (_279.weather.w <= 0.0)
        {
            _5812 = _4980;
            break;
        }
        _5812 = mix(_4980, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4980, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_279.weather.w));
        break;
    } while(false);
    float3 _2162 = _5737;
    float3 _5021 = mix(_279.hemi_ground.xyz, _279.hemi_sky.xyz, float3((_2162.y * 0.5) + 0.5));
    float3 _5814;
    do
    {
        if (_279.weather.w <= 0.0)
        {
            _5814 = _5021;
            break;
        }
        _5814 = mix(_5021, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_5021, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_279.weather.w));
        break;
    } while(false);
    float3 _2353 = ((float3(0.100000001490116119384765625) + (select(_5814, (_5812 * _279.ibl_strength) * float3(0.3183098733425140380859375), bool3((_279.flags & 16u) != 0u)) * 0.4799999892711639404296875)) * _5817) + (_279.sun_color.xyz * (((0.36000001430511474609375 * _279.sun_dir_and_intensity.w) * _5821) * in.v_gouraud.w));
    float3 _5823;
    if ((_279.flags & 8u) != 0u)
    {
        float3 _5824;
        _5824 = _2353;
        float3 _2394;
        for (uint _5822 = 0u; _5822 < min(6u, _279.lamp_count); _5824 = _2394, _5822++)
        {
            float3 _5069 = _279.lamp_pos_radius[_5822].xyz - in.v_world_pos;
            float _5073 = fast::max(dot(_5069, _5069), 9.9999999747524270787835121154785e-07);
            float3 _5077 = _5069 * rsqrt(_5073);
            float _5086 = _5073 / fast::max(_279.lamp_pos_radius[_5822].w * _279.lamp_pos_radius[_5822].w, 9.9999999747524270787835121154785e-07);
            float _5091 = fast::clamp(1.0 - (_5086 * _5086), 0.0, 1.0);
            float _5097 = (_5091 * _5091) / fast::max(_5073, 0.00999999977648258209228515625);
            float _5856;
            if (_279.lamp_inner_spot[_5822].y > 0.5)
            {
                float _5123 = _5097 * smoothstep(_279.lamp_dir_outer[_5822].w, fast::max(_279.lamp_dir_outer[_5822].w + 9.9999997473787516355514526367188e-06, _279.lamp_inner_spot[_5822].x), dot(-_5077, _279.lamp_dir_outer[_5822].xyz));
                float _5857;
                if (_5822 == _279.shadow_lamp)
                {
                    float _5846;
                    do
                    {
                        float _5200 = fast::max(_279.lamp_dir_outer[_279.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _5247 = _279.spot_light_vp * float4(in.v_world_pos + (_5737 * ((((((fast::max(0.0, (_279.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _279.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_5200 * _5200), 0.0, 1.0))) / _5200) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_5737, _5077) * dot(_5737, _5077)), 0.0, 1.0)))), 1.0);
                        float4 _5150 = _5247;
                        if (_5150.w <= 0.0)
                        {
                            _5846 = 1.0;
                            break;
                        }
                        float3 _5258 = _5247.xyz / float3(_5150.w);
                        float3 _5151 = _5258;
                        float2 _5263 = (_5258.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5263 < float2(0.0)) || any(_5263 > float2(1.0))) || (_5151.z < 0.0)) || (_5151.z > 1.0))
                        {
                            _5846 = 1.0;
                            break;
                        }
                        float4 _5287 = _279.spot_light_vp * float4(_2190, 0.0);
                        float4 _5153 = _5287;
                        float4 _5294 = _279.spot_light_vp * float4(_2193, 0.0);
                        float4 _5154 = _5294;
                        float3 _5155 = (_5287.xyz - (_5258 * _5153.w)) * float3(0.5, -0.5, 1.0);
                        float3 _5156 = (_5294.xyz - (_5258 * _5154.w)) * float3(0.5, -0.5, 1.0);
                        float _5321 = (_5155.x * _5156.y) - (_5155.y * _5156.x);
                        float2 _5353 = select(fast::clamp(float2((_5155.z * _5156.y) - (_5155.y * _5156.z), (_5155.x * _5156.z) - (_5155.z * _5156.x)) / float2(_5321), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5321) < 9.9999999600419720025001879548654e-13));
                        float _5370 = (_5151.z - _279.shadow_texel_bias.w) - dot(abs(_5353), float2(_279.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _5835;
                        if (_292.up_pcss.w > 0.0)
                        {
                            float _5830;
                            float _5831;
                            _5831 = 0.0;
                            _5830 = 0.0;
                            float _5901;
                            float _5902;
                            for (int _5829 = 0; _5829 < 16; _5831 = _5902, _5830 = _5901, _5829++)
                            {
                                float _5524;
                                float _5499 = (float(_5829) * 2.3999631404876708984375) + _3885;
                                float2 _5388 = (float2(cos(_5499), sin(_5499)) * sqrt((float(_5829) + 0.5) * 0.0625)) * (6.0 * _279.shadow_texel_bias.z);
                                do
                                {
                                    _5524 = spot_depth.sample(spot_samp, (_5263 + _5388), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5524 < (_5370 + dot(_5353, _5388)))
                                {
                                    _5902 = _5831 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5524 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _279.lamp_pos_radius[min(5u, _279.shadow_lamp)].w))))));
                                    _5901 = _5830 + 1.0;
                                }
                                else
                                {
                                    _5902 = _5831;
                                    _5901 = _5830;
                                }
                            }
                            float _5836;
                            if (_5830 > 0.0)
                            {
                                float _5433 = _5831 / _5830;
                                _5836 = fast::clamp(0.800000011920928955078125 + (((_5150.w - _5433) / fast::max(_5433, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _5836 = 1.7000000476837158203125;
                            }
                            _5835 = _5836;
                        }
                        else
                        {
                            _5835 = 1.7000000476837158203125;
                        }
                        float _5833;
                        _5833 = 0.0;
                        float _5483;
                        for (int _5832 = 0; _5832 < 16; _5833 = _5483, _5832++)
                        {
                            float _5571;
                            float _5546 = (float(_5832) * 2.3999631404876708984375) + _3885;
                            float2 _5470 = (float2(cos(_5546), sin(_5546)) * sqrt((float(_5832) + 0.5) * 0.0625)) * (_279.shadow_texel_bias.z * _5835);
                            do
                            {
                                _5571 = spot_depth.sample(spot_samp, (_5263 + _5470), level(0.0)).x;
                                break;
                            } while(false);
                            _5483 = _5833 + step(_5370 + dot(_5353, _5470), _5571);
                        }
                        _5846 = _5833 * 0.0625;
                        break;
                    } while(false);
                    _5857 = _5123 * _5846;
                }
                else
                {
                    _5857 = _5123;
                }
                _5856 = _5857;
            }
            else
            {
                _5856 = _5097;
            }
            _2394 = _5824 + ((((_279.lamp_color_intensity[_5822].xyz * _279.lamp_color_intensity[_5822].w) * _5856) * fast::clamp(dot(_5737, _5077), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _5823 = _5824;
    }
    else
    {
        _5823 = _2353;
    }
    float3 _2427 = ((_2129.xyz * in.v_gouraud.xyz) * select(_5823, float3(1.0), bool3(_139.shading_mode == 0u))) + ((emissive_tex.sample(emissive_samp, _2491, level(0.0)).xyz * _139.emissive_factor_strength.xyz) * _139.emissive_factor_strength.w);
    float3 _2455 = _279.camera_pos.xyz - in.v_world_pos;
    float3 _2178 = _2455;
    float3 _5825;
    if (((_279.flags & 1u) != 0u) && (_279.fog_color_density.w > 0.0))
    {
        float _5604 = fast::max(_292.forward_falloff.w, 0.0);
        float _5610 = fast::clamp((-_2178.y) * _5604, -40.0, 40.0);
        _5825 = mix((_279.fog_color_density.xyz + (((_279.sun_color.xyz * _279.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-fast::normalize(_2455), _279.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _2427, float3(exp(((-(_279.fog_color_density.w * exp(fast::clamp((_292.right_base.w - _279.camera_pos.y) * _5604, -40.0, 40.0)))) * length(_2455)) * ((abs(_5610) < 0.001000000047497451305389404296875) ? (1.0 - (_5610 * 0.5)) : ((1.0 - exp(-_5610)) / _5610)))));
    }
    else
    {
        _5825 = _2427;
    }
    out._entryPointOutput = float4(_5825, (((_139.alpha_mode == 2u) || (_139.shading_mode == 2u)) ? fast::clamp(_2129.w, 0.0, 1.0) : 1.0) * (1.0 - (fast::clamp(_139.ext_pbr.w, 0.0, 1.0) * (1.0 - fast::clamp(_139.metallic_factor, 0.0, 1.0)))));
    return out;
}
