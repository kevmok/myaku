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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _170 [[buffer(0)]], constant PbrSceneUniform& _310 [[buffer(1)]], constant CascadeUniform& _323 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> emissive_tex [[texture(1)]], texture2d_array<float> sun_depth [[texture(2)]], texture2d<float> spot_depth [[texture(3)]], texture2d<float> ao_tex [[texture(4)]], texture2d<float> contact_tex [[texture(5)]], sampler albedo_samp [[sampler(0)]], sampler emissive_samp [[sampler(1)]], sampler sun_samp [[sampler(2)]], sampler spot_samp [[sampler(3)]], sampler ao_samp [[sampler(4)]], sampler contact_samp [[sampler(5)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _3164 = in.v_uv * _170.uv_transform.zw;
    float2 _3157 = _3164;
    float2 _3182 = (_170.uv_transform.xy + (_3164 * _170.uv_rot.x)) + (float2(_3157.y, -_3157.x) * _170.uv_rot.y);
    uint2 _3183 = uint2(albedo_tex.get_width(), albedo_tex.get_height());
    float2 _3199 = float2(float(_3183.x), float(_3183.y));
    float4 _2688 = albedo_tex.sample(albedo_samp, ((floor(_3182 * _3199) + float2(0.5)) / _3199), level(0.0)) * _170.base_color_factor;
    float3 _2774 = dfdx(in.v_world_pos);
    float3 _2777 = dfdy(in.v_world_pos);
    float _2783 = (_170.alpha_mode == 1u) ? _170.alpha_cutoff : 0.0;
    float2 _2696 = _170.uv_rot.zw;
    uint _3225 = uint(_2696.y);
    if (_2783 > 0.0)
    {
        bool _3231 = _2688.w >= _2783;
        bool _6902;
        if ((_3225 & 1u) != 0u)
        {
            float _3237 = fwidth(_2688.w);
            bool _6903;
            if ((((_3237 > 9.9999997473787516355514526367188e-06) && (_170.base_color_factor.w >= _2783)) && (_2688.w > 0.0)) && (_2688.w < _170.base_color_factor.w))
            {
                _6903 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_2688.w - _2783) / _3237) + 0.5, 0.0, 1.0);
            }
            else
            {
                _6903 = _3231;
            }
            _6902 = _6903;
        }
        else
        {
            _6902 = _3231;
        }
        if (!_6902)
        {
            discard_fragment();
        }
    }
    if ((_2696.x > 0.0) || ((_3225 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _2696.x) != ((_3225 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
    float3 _2797 = fast::normalize(in.v_world_normal);
    float3 _6945;
    if (((any(_310.weather.xyz > float3(0.0)) && (_170.alpha_mode != 2u)) && ((_170.shading_mode == 1u) || (_170.shading_mode == 3u))) && (_170.ext_pbr.w <= 0.0))
    {
        float3 _2702 = _2797;
        float _3336 = fast::max(_310.weather.x, 0.85000002384185791015625 * _310.weather.y);
        float3 _6920;
        float3 _6937;
        if ((_3336 > 0.0) && (_2702.y > 0.0))
        {
            float3 _6938;
            if (((_2702.y > 0.85000002384185791015625) && (_3336 > 0.449999988079071044921875)) && (_170.metallic_factor < 1.0))
            {
                float2 _3383 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _3529 = floor(_3383);
                float2 _3531 = fract(_3383);
                float2 _3517 = (_3531 * _3531) * (float2(3.0) - (_3531 * 2.0));
                float3 _3570 = fract(_3529.xyx * 0.103100001811981201171875);
                float3 _3564 = _3570 + float3(dot(_3570, _3570.yzx + float3(33.3300018310546875)));
                float3 _3595 = fract((_3529 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3589 = _3595 + float3(dot(_3595, _3595.yzx + float3(33.3300018310546875)));
                float3 _3620 = fract((_3529 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3614 = _3620 + float3(dot(_3620, _3620.yzx + float3(33.3300018310546875)));
                float3 _3645 = fract((_3529 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _3639 = _3645 + float3(dot(_3645, _3645.yzx + float3(33.3300018310546875)));
                float2 _3390 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _3678 = floor(_3390);
                float2 _3680 = fract(_3390);
                float2 _3666 = (_3680 * _3680) * (float2(3.0) - (_3680 * 2.0));
                float3 _3719 = fract(_3678.xyx * 0.103100001811981201171875);
                float3 _3713 = _3719 + float3(dot(_3719, _3719.yzx + float3(33.3300018310546875)));
                float3 _3744 = fract((_3678 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3738 = _3744 + float3(dot(_3744, _3744.yzx + float3(33.3300018310546875)));
                float3 _3769 = fract((_3678 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3763 = _3769 + float3(dot(_3769, _3769.yzx + float3(33.3300018310546875)));
                float3 _3794 = fract((_3678 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _3788 = _3794 + float3(dot(_3794, _3794.yzx + float3(33.3300018310546875)));
                float _3393 = (0.7200000286102294921875 * mix(mix(fract((_3564.x + _3564.y) * _3564.z), fract((_3589.x + _3589.y) * _3589.z), _3517.x), mix(fract((_3614.x + _3614.y) * _3614.z), fract((_3639.x + _3639.y) * _3639.z), _3517.x), _3517.y)) + (0.2800000011920928955078125 * mix(mix(fract((_3713.x + _3713.y) * _3713.z), fract((_3738.x + _3738.y) * _3738.z), _3666.x), mix(fract((_3763.x + _3763.y) * _3763.z), fract((_3788.x + _3788.y) * _3788.z), _3666.x), _3666.y));
                float _3408 = ((1.0 - _170.metallic_factor) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _2702.y)) * smoothstep(_3393, _3393 + 0.12999999523162841796875, (_3336 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float3 _6939;
                if (_3408 > 0.0)
                {
                    float2 _6907;
                    do
                    {
                        float _3840 = _310.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_2774), length(_2777))));
                        if (_3840 <= 0.0)
                        {
                            _6907 = float2(0.0);
                            break;
                        }
                        float2 _3849 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _3818 = fast::clamp(float4(_310.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _3987 = fract(floor(_3849).xyx * 0.103100001811981201171875);
                        float3 _3981 = _3987 + float3(dot(_3987, _3987.yzx + float3(33.3300018310546875)));
                        float _4005 = fract((_3981.x + _3981.y) * _3981.z);
                        float2 _3944 = (fract(_3849) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4005) - float2(0.5)) * 0.180000007152557373046875);
                        float _3946 = length(_3944);
                        float _3950 = fract((_310.sun_color.w * 1.5499999523162841796875) + _4005);
                        float _3954 = _3946 - (0.310000002384185791015625 * _3950);
                        float _3959 = fast::clamp(1.0 - (abs(_3954) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _3980 = _3944 * (((_3818.x * (((smoothstep(0.0, 0.07999999821186065673828125, _3950) * (1.0 - _3950)) * _3959) * _3959)) * sin(_3954 * 84.0)) / fast::max(_3946, 0.001000000047497451305389404296875));
                        float2 _6904;
                        if (_3818.y > 0.0)
                        {
                            float2 _3869 = (_3849 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _4076 = fract(floor(_3869).xyx * 0.103100001811981201171875);
                            float3 _4070 = _4076 + float3(dot(_4076, _4076.yzx + float3(33.3300018310546875)));
                            float _4094 = fract((_4070.x + _4070.y) * _4070.z);
                            float2 _4033 = (fract(_3869) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4094) - float2(0.5)) * 0.180000007152557373046875);
                            float _4035 = length(_4033);
                            float _4039 = fract(((_310.sun_color.w * 1.4414999485015869140625) + 0.25) + _4094);
                            float _4043 = _4035 - (0.310000002384185791015625 * _4039);
                            float _4048 = fast::clamp(1.0 - (abs(_4043) * 10.5263156890869140625), 0.0, 1.0);
                            _6904 = _3980 + (_4033 * (((_3818.y * (((smoothstep(0.0, 0.07999999821186065673828125, _4039) * (1.0 - _4039)) * _4048) * _4048)) * sin(_4043 * 84.0)) / fast::max(_4035, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _6904 = _3980;
                        }
                        float2 _6905;
                        if (_3818.z > 0.0)
                        {
                            float2 _3885 = (_3849 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _4165 = fract(floor(_3885).xyx * 0.103100001811981201171875);
                            float3 _4159 = _4165 + float3(dot(_4165, _4165.yzx + float3(33.3300018310546875)));
                            float _4183 = fract((_4159.x + _4159.y) * _4159.z);
                            float2 _4122 = (fract(_3885) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4183) - float2(0.5)) * 0.180000007152557373046875);
                            float _4124 = length(_4122);
                            float _4128 = fract(((_310.sun_color.w * 1.65850007534027099609375) + 0.5) + _4183);
                            float _4132 = _4124 - (0.310000002384185791015625 * _4128);
                            float _4137 = fast::clamp(1.0 - (abs(_4132) * 10.5263156890869140625), 0.0, 1.0);
                            _6905 = _6904 + (_4122 * (((_3818.z * (((smoothstep(0.0, 0.07999999821186065673828125, _4128) * (1.0 - _4128)) * _4137) * _4137)) * sin(_4132 * 84.0)) / fast::max(_4124, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _6905 = _6904;
                        }
                        float2 _6906;
                        if (_3818.w > 0.0)
                        {
                            float2 _3901 = (_3849 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _4254 = fract(floor(_3901).xyx * 0.103100001811981201171875);
                            float3 _4248 = _4254 + float3(dot(_4254, _4254.yzx + float3(33.3300018310546875)));
                            float _4272 = fract((_4248.x + _4248.y) * _4248.z);
                            float2 _4211 = (fract(_3901) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4272) - float2(0.5)) * 0.180000007152557373046875);
                            float _4213 = length(_4211);
                            float _4217 = fract(((_310.sun_color.w * 1.3329999446868896484375) + 0.75) + _4272);
                            float _4221 = _4213 - (0.310000002384185791015625 * _4217);
                            float _4226 = fast::clamp(1.0 - (abs(_4221) * 10.5263156890869140625), 0.0, 1.0);
                            _6906 = _6905 + (_4211 * (((_3818.w * (((smoothstep(0.0, 0.07999999821186065673828125, _4217) * (1.0 - _4217)) * _4226) * _4226)) * sin(_4221 * 84.0)) / fast::max(_4213, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _6906 = _6905;
                        }
                        _6907 = _6906 * (0.3400000035762786865234375 * _3840);
                        break;
                    } while(false);
                    float2 _3318 = _6907;
                    _6939 = fast::normalize(mix(_2797, fast::normalize(float3(_3318.x, 1.0, _3318.y)), float3(_3408)));
                }
                else
                {
                    _6939 = _2797;
                }
                _6938 = _6939;
            }
            else
            {
                _6938 = _2797;
            }
            _6937 = _6938;
            _6920 = _2688.xyz * (1.0 - (0.800000011920928955078125 * ((((_3336 * smoothstep(0.0, 0.64999997615814208984375, _2702.y)) * _170.porosity) * (1.0 - _170.metallic_factor)) * fast::clamp((_170.roughness_factor - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0))));
        }
        else
        {
            _6937 = _2797;
            _6920 = _2688.xyz;
        }
        float3 _6943;
        float3 _6944;
        if ((_310.weather.z > 0.0) && (_2702.y >= 0.0))
        {
            float2 _3457 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _3459 = _3457 * 1.60000002384185791015625;
            float2 _4287 = floor(_3459);
            float2 _4289 = fract(_3459);
            float2 _4275 = (_4289 * _4289) * (float2(3.0) - (_4289 * 2.0));
            float3 _4328 = fract(_4287.xyx * 0.103100001811981201171875);
            float3 _4322 = _4328 + float3(dot(_4328, _4328.yzx + float3(33.3300018310546875)));
            float3 _4353 = fract((_4287 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _4347 = _4353 + float3(dot(_4353, _4353.yzx + float3(33.3300018310546875)));
            float3 _4378 = fract((_4287 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _4372 = _4378 + float3(dot(_4378, _4378.yzx + float3(33.3300018310546875)));
            float3 _4403 = fract((_4287 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _4397 = _4403 + float3(dot(_4403, _4403.yzx + float3(33.3300018310546875)));
            float2 _3463 = _3457 * 7.5;
            float2 _4436 = floor(_3463);
            float2 _4438 = fract(_3463);
            float2 _4424 = (_4438 * _4438) * (float2(3.0) - (_4438 * 2.0));
            float3 _4477 = fract(_4436.xyx * 0.103100001811981201171875);
            float3 _4471 = _4477 + float3(dot(_4477, _4477.yzx + float3(33.3300018310546875)));
            float3 _4502 = fract((_4436 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _4496 = _4502 + float3(dot(_4502, _4502.yzx + float3(33.3300018310546875)));
            float3 _4527 = fract((_4436 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _4521 = _4527 + float3(dot(_4527, _4527.yzx + float3(33.3300018310546875)));
            float3 _4552 = fract((_4436 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _4546 = _4552 + float3(dot(_4552, _4552.yzx + float3(33.3300018310546875)));
            float _3471 = ((0.7200000286102294921875 * mix(mix(fract((_4322.x + _4322.y) * _4322.z), fract((_4347.x + _4347.y) * _4347.z), _4275.x), mix(fract((_4372.x + _4372.y) * _4372.z), fract((_4397.x + _4397.y) * _4397.z), _4275.x), _4275.y)) + (0.2800000011920928955078125 * mix(mix(fract((_4471.x + _4471.y) * _4471.z), fract((_4496.x + _4496.y) * _4496.z), _4424.x), mix(fract((_4521.x + _4521.y) * _4521.z), fract((_4546.x + _4546.y) * _4546.z), _4424.x), _4424.y))) - 0.5;
            float _3473 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _310.weather.z) + (_3471 * 0.2700000107288360595703125);
            float _3486 = smoothstep(_3473 - 0.10999999940395355224609375, _3473 + 0.10999999940395355224609375, dot(_2797, fast::normalize(float3(_310.hemi_sky.w, 1.0, _310.hemi_ground.w)))) * fast::clamp(_310.weather.z * 4.0, 0.0, 1.0);
            _6944 = fast::normalize(mix(_6937, _2797, float3(0.699999988079071044921875 * _3486)));
            _6943 = mix(_6920, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_3486));
        }
        else
        {
            _6944 = _6937;
            _6943 = _6920;
        }
        _2688.x = _6943.x;
        _2688.y = _6943.y;
        _2688.z = _6943.z;
        _6945 = _6944;
    }
    else
    {
        _6945 = _2797;
    }
    bool _2854 = _170.shading_mode == 3u;
    bool _2859 = (_170.shading_mode == 1u) || _2854;
    if ((_2859 && (_170.alpha_mode == 0u)) && (_170.ext_pbr.w <= 0.0))
    {
        float3 _2714 = _6945;
        float3 _6946;
        do
        {
            if ((_310.art_moss_amount.w <= 0.0) || (_170.metallic_factor >= 1.0))
            {
                _6946 = _2688.xyz;
                break;
            }
            float _4590 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _2714.y);
            if (_4590 <= 0.0)
            {
                _6946 = _2688.xyz;
                break;
            }
            float2 _4602 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
            float2 _4644 = floor(_4602);
            float2 _4646 = fract(_4602);
            float2 _4632 = (_4646 * _4646) * (float2(3.0) - (_4646 * 2.0));
            float3 _4685 = fract(_4644.xyx * 0.103100001811981201171875);
            float3 _4679 = _4685 + float3(dot(_4685, _4685.yzx + float3(33.3300018310546875)));
            float3 _4710 = fract((_4644 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _4704 = _4710 + float3(dot(_4710, _4710.yzx + float3(33.3300018310546875)));
            float3 _4735 = fract((_4644 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _4729 = _4735 + float3(dot(_4735, _4735.yzx + float3(33.3300018310546875)));
            float3 _4760 = fract((_4644 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _4754 = _4760 + float3(dot(_4760, _4760.yzx + float3(33.3300018310546875)));
            _6946 = mix(_2688.xyz, _310.art_moss_amount.xyz, float3(fast::clamp(((_310.art_moss_amount.w * _4590) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_4679.x + _4679.y) * _4679.z), fract((_4704.x + _4704.y) * _4704.z), _4632.x), mix(fract((_4729.x + _4729.y) * _4729.z), fract((_4754.x + _4754.y) * _4754.z), _4632.x), _4632.y)))) * (1.0 - fast::clamp(_170.metallic_factor, 0.0, 1.0)), 0.0, 1.0) * 0.7200000286102294921875));
            break;
        } while(false);
        _2688.x = _6946.x;
        _2688.y = _6946.y;
        _2688.z = _6946.z;
    }
    float _4784 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _6999;
    do
    {
        float _4828 = dot(in.v_world_pos - _310.camera_pos.xyz, _323.forward_falloff.xyz);
        if (_4828 >= _323.splits.w)
        {
            _6999 = 1.0;
            break;
        }
        int _4849 = (_4828 > _323.splits.z) ? 3 : ((_4828 > _323.splits.y) ? 2 : int(_4828 > _323.splits.x));
        float4x4 _4800 = transpose(_323.cascade_vp[_4849]);
        float _6967;
        do
        {
            float _4946 = (_4849 < 0) ? _310.shadow_texel_bias.z : _310.shadow_texel_bias.x;
            float _6949;
            if (_4849 < 0)
            {
                float _4958 = fast::max(_310.lamp_dir_outer[_310.shadow_lamp].w, 0.001000000047497451305389404296875);
                _6949 = (((fast::max(0.0, (_323.cascade_vp[_4849] * float4(in.v_world_pos, 1.0)).w) * _4946) * 2.0) * sqrt(fast::clamp(1.0 - (_4958 * _4958), 0.0, 1.0))) / _4958;
            }
            else
            {
                _6949 = _323.world_texel[max(0, _4849)];
            }
            float4 _5005 = _323.cascade_vp[_4849] * float4(in.v_world_pos + (_6945 * ((_6949 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6945, _310.sun_dir_and_intensity.xyz) * dot(_6945, _310.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
            float4 _4908 = _5005;
            if (_4908.w <= 0.0)
            {
                _6967 = 1.0;
                break;
            }
            float3 _5016 = _5005.xyz / float3(_4908.w);
            float3 _4909 = _5016;
            float2 _5021 = (_5016.xy * float2(0.5, -0.5)) + float2(0.5);
            if (((any(_5021 < float2(0.0)) || any(_5021 > float2(1.0))) || (_4909.z < 0.0)) || (_4909.z > 1.0))
            {
                _6967 = 1.0;
                break;
            }
            float4 _5045 = _323.cascade_vp[_4849] * float4(_2774, 0.0);
            float4 _4911 = _5045;
            float4 _5052 = _323.cascade_vp[_4849] * float4(_2777, 0.0);
            float4 _4912 = _5052;
            float3 _4913 = (_5045.xyz - (_5016 * _4911.w)) * float3(0.5, -0.5, 1.0);
            float3 _4914 = (_5052.xyz - (_5016 * _4912.w)) * float3(0.5, -0.5, 1.0);
            float _5079 = (_4913.x * _4914.y) - (_4913.y * _4914.x);
            float2 _5111 = select(fast::clamp(float2((_4913.z * _4914.y) - (_4913.y * _4914.z), (_4913.x * _4914.z) - (_4913.z * _4914.x)) / float2(_5079), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5079) < 9.9999999600419720025001879548654e-13));
            float _5128 = (_4909.z - ((_4849 < 0) ? _310.shadow_texel_bias.w : _310.shadow_texel_bias.y)) - dot(abs(_5111), float2(_4946) * 0.550000011920928955078125);
            float _6956;
            if ((_323.up_pcss.w > 0.0) && (_4849 <= 0))
            {
                float _6951;
                float _6952;
                _6952 = 0.0;
                _6951 = 0.0;
                float _7119;
                float _7120;
                for (int _6950 = 0; _6950 < 16; _6952 = _7120, _6951 = _7119, _6950++)
                {
                    float _5257 = (float(_6950) * 2.3999631404876708984375) + _4784;
                    float2 _5146 = (float2(cos(_5257), sin(_5257)) * sqrt((float(_6950) + 0.5) * 0.0625)) * (6.0 * _4946);
                    float2 _5149 = _5021 + _5146;
                    float _6962;
                    do
                    {
                        if (_4849 < 0)
                        {
                            _6962 = spot_depth.sample(spot_samp, _5149, level(0.0)).x;
                            break;
                        }
                        float3 _5292 = float3(_5149, float(_4849));
                        _6962 = sun_depth.sample(sun_samp, _5292.xy, uint(rint(_5292.z)), level(0.0)).x;
                        break;
                    } while(false);
                    if (_6962 < (_5128 + dot(_5111, _5146)))
                    {
                        _7120 = _6952 + ((_4849 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6962 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _310.lamp_pos_radius[min(5u, _310.shadow_lamp)].w)))))) : _6962);
                        _7119 = _6951 + 1.0;
                    }
                    else
                    {
                        _7120 = _6952;
                        _7119 = _6951;
                    }
                }
                float _6957;
                if (_6951 > 0.0)
                {
                    float _5191 = _6952 / _6951;
                    _6957 = fast::clamp(0.800000011920928955078125 + (((_4849 < 0) ? ((_4908.w - _5191) / fast::max(_5191, 0.1500000059604644775390625)) : ((_4909.z - _5191) / length(_4800[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                }
                else
                {
                    _6957 = 1.7000000476837158203125;
                }
                _6956 = _6957;
            }
            else
            {
                _6956 = 1.7000000476837158203125;
            }
            float _6954;
            _6954 = 0.0;
            float _5241;
            for (int _6953 = 0; _6953 < 16; _6954 = _5241, _6953++)
            {
                float _5304 = (float(_6953) * 2.3999631404876708984375) + _4784;
                float2 _5228 = (float2(cos(_5304), sin(_5304)) * sqrt((float(_6953) + 0.5) * 0.0625)) * (_4946 * _6956);
                float2 _5236 = _5021 + _5228;
                float _6959;
                do
                {
                    if (_4849 < 0)
                    {
                        _6959 = spot_depth.sample(spot_samp, _5236, level(0.0)).x;
                        break;
                    }
                    float3 _5339 = float3(_5236, float(_4849));
                    _6959 = sun_depth.sample(sun_samp, _5339.xy, uint(rint(_5339.z)), level(0.0)).x;
                    break;
                } while(false);
                _5241 = _6954 + step(_5128 + dot(_5111, _5228), _6959);
            }
            _6967 = _6954 * 0.0625;
            break;
        } while(false);
        float _4872 = smoothstep(_323.splits[_4849] * 0.89999997615814208984375, _323.splits[_4849], _4828);
        float _6998;
        if (_4872 > 0.0)
        {
            float _6997;
            if (_4849 < 3)
            {
                int _4880 = _4849 + 1;
                int _4882 = _4849 + 1;
                float4x4 _4810 = transpose(_323.cascade_vp[_4882]);
                float _6986;
                do
                {
                    float _5389 = (_4880 < 0) ? _310.shadow_texel_bias.z : _310.shadow_texel_bias.x;
                    float _6968;
                    if (_4880 < 0)
                    {
                        float _5401 = fast::max(_310.lamp_dir_outer[_310.shadow_lamp].w, 0.001000000047497451305389404296875);
                        _6968 = (((fast::max(0.0, (_323.cascade_vp[_4882] * float4(in.v_world_pos, 1.0)).w) * _5389) * 2.0) * sqrt(fast::clamp(1.0 - (_5401 * _5401), 0.0, 1.0))) / _5401;
                    }
                    else
                    {
                        _6968 = _323.world_texel[max(0, _4880)];
                    }
                    float4 _5448 = _323.cascade_vp[_4882] * float4(in.v_world_pos + (_6945 * ((_6968 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6945, _310.sun_dir_and_intensity.xyz) * dot(_6945, _310.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                    float4 _5351 = _5448;
                    if (_5351.w <= 0.0)
                    {
                        _6986 = 1.0;
                        break;
                    }
                    float3 _5459 = _5448.xyz / float3(_5351.w);
                    float3 _5352 = _5459;
                    float2 _5464 = (_5459.xy * float2(0.5, -0.5)) + float2(0.5);
                    if (((any(_5464 < float2(0.0)) || any(_5464 > float2(1.0))) || (_5352.z < 0.0)) || (_5352.z > 1.0))
                    {
                        _6986 = 1.0;
                        break;
                    }
                    float4 _5488 = _323.cascade_vp[_4882] * float4(_2774, 0.0);
                    float4 _5354 = _5488;
                    float4 _5495 = _323.cascade_vp[_4882] * float4(_2777, 0.0);
                    float4 _5355 = _5495;
                    float3 _5356 = (_5488.xyz - (_5459 * _5354.w)) * float3(0.5, -0.5, 1.0);
                    float3 _5357 = (_5495.xyz - (_5459 * _5355.w)) * float3(0.5, -0.5, 1.0);
                    float _5522 = (_5356.x * _5357.y) - (_5356.y * _5357.x);
                    float2 _5554 = select(fast::clamp(float2((_5356.z * _5357.y) - (_5356.y * _5357.z), (_5356.x * _5357.z) - (_5356.z * _5357.x)) / float2(_5522), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5522) < 9.9999999600419720025001879548654e-13));
                    float _5571 = (_5352.z - ((_4880 < 0) ? _310.shadow_texel_bias.w : _310.shadow_texel_bias.y)) - dot(abs(_5554), float2(_5389) * 0.550000011920928955078125);
                    float _6975;
                    if ((_323.up_pcss.w > 0.0) && (_4880 <= 0))
                    {
                        float _6970;
                        float _6971;
                        _6971 = 0.0;
                        _6970 = 0.0;
                        float _7124;
                        float _7125;
                        for (int _6969 = 0; _6969 < 16; _6971 = _7125, _6970 = _7124, _6969++)
                        {
                            float _5700 = (float(_6969) * 2.3999631404876708984375) + _4784;
                            float2 _5589 = (float2(cos(_5700), sin(_5700)) * sqrt((float(_6969) + 0.5) * 0.0625)) * (6.0 * _5389);
                            float2 _5592 = _5464 + _5589;
                            float _6981;
                            do
                            {
                                if (_4880 < 0)
                                {
                                    _6981 = spot_depth.sample(spot_samp, _5592, level(0.0)).x;
                                    break;
                                }
                                float3 _5735 = float3(_5592, float(_4880));
                                _6981 = sun_depth.sample(sun_samp, _5735.xy, uint(rint(_5735.z)), level(0.0)).x;
                                break;
                            } while(false);
                            if (_6981 < (_5571 + dot(_5554, _5589)))
                            {
                                _7125 = _6971 + ((_4880 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6981 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _310.lamp_pos_radius[min(5u, _310.shadow_lamp)].w)))))) : _6981);
                                _7124 = _6970 + 1.0;
                            }
                            else
                            {
                                _7125 = _6971;
                                _7124 = _6970;
                            }
                        }
                        float _6976;
                        if (_6970 > 0.0)
                        {
                            float _5634 = _6971 / _6970;
                            _6976 = fast::clamp(0.800000011920928955078125 + (((_4880 < 0) ? ((_5351.w - _5634) / fast::max(_5634, 0.1500000059604644775390625)) : ((_5352.z - _5634) / length(_4810[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                        }
                        else
                        {
                            _6976 = 1.7000000476837158203125;
                        }
                        _6975 = _6976;
                    }
                    else
                    {
                        _6975 = 1.7000000476837158203125;
                    }
                    float _6973;
                    _6973 = 0.0;
                    float _5684;
                    for (int _6972 = 0; _6972 < 16; _6973 = _5684, _6972++)
                    {
                        float _5747 = (float(_6972) * 2.3999631404876708984375) + _4784;
                        float2 _5671 = (float2(cos(_5747), sin(_5747)) * sqrt((float(_6972) + 0.5) * 0.0625)) * (_5389 * _6975);
                        float2 _5679 = _5464 + _5671;
                        float _6978;
                        do
                        {
                            if (_4880 < 0)
                            {
                                _6978 = spot_depth.sample(spot_samp, _5679, level(0.0)).x;
                                break;
                            }
                            float3 _5782 = float3(_5679, float(_4880));
                            _6978 = sun_depth.sample(sun_samp, _5782.xy, uint(rint(_5782.z)), level(0.0)).x;
                            break;
                        } while(false);
                        _5684 = _6973 + step(_5571 + dot(_5554, _5671), _6978);
                    }
                    _6986 = _6973 * 0.0625;
                    break;
                } while(false);
                _6997 = _6986;
            }
            else
            {
                _6997 = 1.0;
            }
            _6998 = mix(_6967, _6997, _4872);
        }
        else
        {
            _6998 = _6967;
        }
        _6999 = _6998;
        break;
    } while(false);
    float _2905 = ((_310.flags & 2u) != 0u) ? _6999 : 1.0;
    float _7036;
    if ((_310.flags & 32u) != 0u)
    {
        _7036 = _2905 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _310.inv_screen), level(0.0)).x;
    }
    else
    {
        _7036 = _2905;
    }
    float _7029;
    if ((_310.flags & 4u) != 0u)
    {
        _7029 = mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _310.inv_screen), level(0.0)).w, fast::clamp(_310.ao_strength, 0.0, 1.0));
    }
    else
    {
        _7029 = 1.0;
    }
    float3 _2728 = _6945;
    float3 _5878 = ((((_310.sh[0].xyz * 0.2820949852466583251953125) + ((((_310.sh[1].xyz * _2728.y) + (_310.sh[2].xyz * _2728.z)) + (_310.sh[3].xyz * _2728.x)) * 0.48860299587249755859375)) + (((((_310.sh[4].xyz * _2728.x) * _2728.y) + ((_310.sh[5].xyz * _2728.y) * _2728.z)) + ((_310.sh[7].xyz * _2728.x) * _2728.z)) * 1.09254801273345947265625)) + ((_310.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2728.z) * _2728.z) - 1.0))) + ((_310.sh[8].xyz * 0.546274006366729736328125) * ((_2728.x * _2728.x) - (_2728.y * _2728.y)));
    float3 _5879 = fast::max(float3(0.0), _5878);
    float3 _7023;
    do
    {
        if (_310.weather.w <= 0.0)
        {
            _7023 = _5879;
            break;
        }
        _7023 = mix(_5879, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_5879, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_310.weather.w));
        break;
    } while(false);
    float3 _2729 = _6945;
    float3 _5920 = mix(_310.hemi_ground.xyz, _310.hemi_sky.xyz, float3((_2729.y * 0.5) + 0.5));
    float3 _7025;
    do
    {
        if (_310.weather.w <= 0.0)
        {
            _7025 = _5920;
            break;
        }
        _7025 = mix(_5920, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_5920, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_310.weather.w));
        break;
    } while(false);
    float _7037;
    if (_2854)
    {
        _7037 = (0.519999980926513671875 * smoothstep(0.0599999986588954925537109375, 0.14000000059604644775390625, in.v_gouraud.w)) + (0.4799999892711639404296875 * smoothstep(0.519999980926513671875, 0.60000002384185791015625, in.v_gouraud.w));
    }
    else
    {
        _7037 = in.v_gouraud.w;
    }
    float3 _2998 = (((float3(0.100000001490116119384765625) + (select(_7025, (_7023 * _310.ibl_strength) * float3(0.3183098733425140380859375), bool3((_310.flags & 16u) != 0u)) * 0.4799999892711639404296875)) * _7029) * mix(_310.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(dot(_6945, _310.sun_dir_and_intensity.xyz) * 2.5, 0.0, 1.0) * fast::clamp(_7036, 0.0, 1.0)))) + (_310.sun_color.xyz * (((0.36000001430511474609375 * _310.sun_dir_and_intensity.w) * _7036) * _7037));
    float3 _7039;
    if ((_310.flags & 8u) != 0u)
    {
        float3 _7040;
        _7040 = _2998;
        float3 _3039;
        for (uint _7038 = 0u; _7038 < min(6u, _310.lamp_count); _7040 = _3039, _7038++)
        {
            float3 _5981 = _310.lamp_pos_radius[_7038].xyz - in.v_world_pos;
            float _5985 = fast::max(dot(_5981, _5981), 9.9999999747524270787835121154785e-07);
            float3 _5989 = _5981 * rsqrt(_5985);
            float _5998 = _5985 / fast::max(_310.lamp_pos_radius[_7038].w * _310.lamp_pos_radius[_7038].w, 9.9999999747524270787835121154785e-07);
            float _6003 = fast::clamp(1.0 - (_5998 * _5998), 0.0, 1.0);
            float _6009 = (_6003 * _6003) / fast::max(_5985, 0.00999999977648258209228515625);
            float _7084;
            if (_310.lamp_inner_spot[_7038].y > 0.5)
            {
                float _6035 = _6009 * smoothstep(_310.lamp_dir_outer[_7038].w, fast::max(_310.lamp_dir_outer[_7038].w + 9.9999997473787516355514526367188e-06, _310.lamp_inner_spot[_7038].x), dot(-_5989, _310.lamp_dir_outer[_7038].xyz));
                float _7085;
                if (_7038 == _310.shadow_lamp)
                {
                    float _7074;
                    do
                    {
                        float _6112 = fast::max(_310.lamp_dir_outer[_310.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _6159 = _310.spot_light_vp * float4(in.v_world_pos + (_6945 * ((((((fast::max(0.0, (_310.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _310.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_6112 * _6112), 0.0, 1.0))) / _6112) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_6945, _5989) * dot(_6945, _5989)), 0.0, 1.0)))), 1.0);
                        float4 _6062 = _6159;
                        if (_6062.w <= 0.0)
                        {
                            _7074 = 1.0;
                            break;
                        }
                        float3 _6170 = _6159.xyz / float3(_6062.w);
                        float3 _6063 = _6170;
                        float2 _6175 = (_6170.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_6175 < float2(0.0)) || any(_6175 > float2(1.0))) || (_6063.z < 0.0)) || (_6063.z > 1.0))
                        {
                            _7074 = 1.0;
                            break;
                        }
                        float4 _6199 = _310.spot_light_vp * float4(_2774, 0.0);
                        float4 _6065 = _6199;
                        float4 _6206 = _310.spot_light_vp * float4(_2777, 0.0);
                        float4 _6066 = _6206;
                        float3 _6067 = (_6199.xyz - (_6170 * _6065.w)) * float3(0.5, -0.5, 1.0);
                        float3 _6068 = (_6206.xyz - (_6170 * _6066.w)) * float3(0.5, -0.5, 1.0);
                        float _6233 = (_6067.x * _6068.y) - (_6067.y * _6068.x);
                        float2 _6265 = select(fast::clamp(float2((_6067.z * _6068.y) - (_6067.y * _6068.z), (_6067.x * _6068.z) - (_6067.z * _6068.x)) / float2(_6233), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6233) < 9.9999999600419720025001879548654e-13));
                        float _6282 = (_6063.z - _310.shadow_texel_bias.w) - dot(abs(_6265), float2(_310.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _7063;
                        if (_323.up_pcss.w > 0.0)
                        {
                            float _7058;
                            float _7059;
                            _7059 = 0.0;
                            _7058 = 0.0;
                            float _7151;
                            float _7152;
                            for (int _7057 = 0; _7057 < 16; _7059 = _7152, _7058 = _7151, _7057++)
                            {
                                float _6436;
                                float _6411 = (float(_7057) * 2.3999631404876708984375) + _4784;
                                float2 _6300 = (float2(cos(_6411), sin(_6411)) * sqrt((float(_7057) + 0.5) * 0.0625)) * (6.0 * _310.shadow_texel_bias.z);
                                do
                                {
                                    _6436 = spot_depth.sample(spot_samp, (_6175 + _6300), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6436 < (_6282 + dot(_6265, _6300)))
                                {
                                    _7152 = _7059 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6436 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _310.lamp_pos_radius[min(5u, _310.shadow_lamp)].w))))));
                                    _7151 = _7058 + 1.0;
                                }
                                else
                                {
                                    _7152 = _7059;
                                    _7151 = _7058;
                                }
                            }
                            float _7064;
                            if (_7058 > 0.0)
                            {
                                float _6345 = _7059 / _7058;
                                _7064 = fast::clamp(0.800000011920928955078125 + (((_6062.w - _6345) / fast::max(_6345, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _7064 = 1.7000000476837158203125;
                            }
                            _7063 = _7064;
                        }
                        else
                        {
                            _7063 = 1.7000000476837158203125;
                        }
                        float _7061;
                        _7061 = 0.0;
                        float _6395;
                        for (int _7060 = 0; _7060 < 16; _7061 = _6395, _7060++)
                        {
                            float _6483;
                            float _6458 = (float(_7060) * 2.3999631404876708984375) + _4784;
                            float2 _6382 = (float2(cos(_6458), sin(_6458)) * sqrt((float(_7060) + 0.5) * 0.0625)) * (_310.shadow_texel_bias.z * _7063);
                            do
                            {
                                _6483 = spot_depth.sample(spot_samp, (_6175 + _6382), level(0.0)).x;
                                break;
                            } while(false);
                            _6395 = _7061 + step(_6282 + dot(_6265, _6382), _6483);
                        }
                        _7074 = _7061 * 0.0625;
                        break;
                    } while(false);
                    _7085 = _6035 * _7074;
                }
                else
                {
                    _7085 = _6035;
                }
                _7084 = _7085;
            }
            else
            {
                _7084 = _6009;
            }
            _3039 = _7040 + ((((_310.lamp_color_intensity[_7038].xyz * _310.lamp_color_intensity[_7038].w) * _7084) * fast::clamp(dot(_6945, _5989), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _7039 = _7040;
    }
    else
    {
        _7039 = _2998;
    }
    float3 _3072 = ((_2688.xyz * in.v_gouraud.xyz) * select(_7039, float3(1.0), bool3(_170.shading_mode == 0u))) + ((emissive_tex.sample(emissive_samp, _3182, level(0.0)).xyz * _170.emissive_factor_strength.xyz) * _170.emissive_factor_strength.w);
    float3 _3100 = _310.camera_pos.xyz - in.v_world_pos;
    float3 _3107 = _3100 * rsqrt(fast::max(dot(_3100, _3100), 9.9999999392252902907785028219223e-09));
    float3 _7053;
    if (_2859)
    {
        float _3122 = (_170.alpha_mode == 1u) ? 1.0 : smoothstep(0.039999999105930328369140625, 0.1599999964237213134765625, _2688.y - fast::max(_2688.x, _2688.z));
        float3 _2749 = _6945;
        float3 _7047;
        do
        {
            float _6518 = (_2854 ? 0.180000007152557373046875 : 0.0) + _310.art_shadow_rim.w;
            if (_6518 <= 0.0)
            {
                _7047 = float3(0.0);
                break;
            }
            float _6528 = 1.0 - fast::clamp(dot(_6945, _3107), 0.0, 1.0);
            _7047 = _310.art_rim_foliage.xyz * ((((((_6518 * (_2854 ? smoothstep(0.579999983310699462890625, 0.7599999904632568359375, _6528) : ((_6528 * _6528) * _6528))) * (0.25 + (0.75 * fast::clamp((dot(_6945, _310.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_2749.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_310.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_7036, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_7029, 0.0, 1.0)));
            break;
        } while(false);
        float3 _7051;
        do
        {
            if ((_310.art_rim_foliage.w <= 0.0) || (_3122 <= 0.0))
            {
                _7051 = float3(0.0);
                break;
            }
            float _6607 = dot(_6945, _310.sun_dir_and_intensity.xyz);
            float _6620 = fast::clamp(dot(_3107, -_310.sun_dir_and_intensity.xyz), 0.0, 1.0);
            _7051 = ((fast::max(_2688.xyz, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_310.sun_color.xyz * fast::max(_310.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_310.art_rim_foliage.w * _3122) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_6607 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_6607, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_6620 * _6620) * sqrt(_6620))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_7036, 0.0, 1.0))) * 0.3183098733425140380859375);
            break;
        } while(false);
        _7053 = (_3072 + _7047) + _7051;
    }
    else
    {
        _7053 = _3072;
    }
    float3 _2762 = _3100;
    float3 _7055;
    do
    {
        float _6683 = fast::clamp(_310.art_haze_amount.w, 0.0, 1.0);
        if (_6683 > 0.0)
        {
            float _6689 = fast::max(_323.forward_falloff.w, 0.0);
            float _6695 = fast::clamp((-_2762.y) * _6689, -40.0, 40.0);
            float _6760 = fast::clamp(dot(-_3107, _310.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _6763 = _6760 * _6760;
            float _6766 = _6763 * _6763;
            _7055 = mix((mix(select(_310.art_haze_amount.xyz, _310.fog_color_density.xyz, bool3((_310.flags & 1u) != 0u)), _310.art_haze_amount.xyz, float3(_6683)) + (((_310.sun_color.xyz * fast::min(fast::max(_310.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_6766 * _6766))) * 1.0, _7053, float3(exp(-fast::clamp((((((((_310.flags & 1u) != 0u) ? fast::max(_310.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _6683))) + (_6683 * 0.02199999988079071044921875)) * exp(fast::clamp((_323.right_base.w - _310.camera_pos.y) * _6689, -40.0, 40.0))) * length(_3100)) * ((abs(_6695) < 0.001000000047497451305389404296875) ? (1.0 - (_6695 * 0.5)) : ((1.0 - exp(-_6695)) / _6695)), 0.0, 60.0))));
            break;
        }
        float3 _7054;
        if (((_310.flags & 1u) != 0u) && (_310.fog_color_density.w > 0.0))
        {
            float _6810 = fast::max(_323.forward_falloff.w, 0.0);
            float _6816 = fast::clamp((-_2762.y) * _6810, -40.0, 40.0);
            _7054 = mix((_310.fog_color_density.xyz + (((_310.sun_color.xyz * _310.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_3107, _310.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _7053, float3(exp(((-(_310.fog_color_density.w * exp(fast::clamp((_323.right_base.w - _310.camera_pos.y) * _6810, -40.0, 40.0)))) * length(_3100)) * ((abs(_6816) < 0.001000000047497451305389404296875) ? (1.0 - (_6816 * 0.5)) : ((1.0 - exp(-_6816)) / _6816)))));
        }
        else
        {
            _7054 = _7053;
        }
        _7055 = _7054;
        break;
    } while(false);
    out._entryPointOutput = float4(_7055, (((_170.alpha_mode == 2u) || (_170.shading_mode == 2u)) ? fast::clamp(_2688.w, 0.0, 1.0) : 1.0) * (1.0 - (fast::clamp(_170.ext_pbr.w, 0.0, 1.0) * (1.0 - fast::clamp(_170.metallic_factor, 0.0, 1.0)))));
    return out;
}
