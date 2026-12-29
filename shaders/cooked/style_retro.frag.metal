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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _175 [[buffer(0)]], constant PbrSceneUniform& _315 [[buffer(1)]], constant CascadeUniform& _328 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> emissive_tex [[texture(1)]], texture2d_array<float> sun_depth [[texture(2)]], texture2d<float> spot_depth [[texture(3)]], texture2d<float> ao_tex [[texture(4)]], texture2d<float> contact_tex [[texture(5)]], sampler albedo_samp [[sampler(0)]], sampler emissive_samp [[sampler(1)]], sampler sun_samp [[sampler(2)]], sampler spot_samp [[sampler(3)]], sampler ao_samp [[sampler(4)]], sampler contact_samp [[sampler(5)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _3213 = in.v_uv * _175.uv_transform.zw;
    float2 _3206 = _3213;
    float2 _3231 = (_175.uv_transform.xy + (_3213 * _175.uv_rot.x)) + (float2(_3206.y, -_3206.x) * _175.uv_rot.y);
    uint2 _3232 = uint2(albedo_tex.get_width(), albedo_tex.get_height());
    float2 _3248 = float2(float(_3232.x), float(_3232.y));
    float4 _2737 = albedo_tex.sample(albedo_samp, ((floor(_3231 * _3248) + float2(0.5)) / _3248), level(0.0)) * _175.base_color_factor;
    float3 _2823 = dfdx(in.v_world_pos);
    float3 _2826 = dfdy(in.v_world_pos);
    float _2832 = (_175.alpha_mode == 1u) ? _175.alpha_cutoff : 0.0;
    float2 _2745 = _175.uv_rot.zw;
    uint _3274 = uint(_2745.y);
    if (_2832 > 0.0)
    {
        bool _3280 = _2737.w >= _2832;
        bool _6994;
        if ((_3274 & 1u) != 0u)
        {
            float _3286 = fwidth(_2737.w);
            bool _6995;
            if ((((_3286 > 9.9999997473787516355514526367188e-06) && (_175.base_color_factor.w >= _2832)) && (_2737.w > 0.0)) && (_2737.w < _175.base_color_factor.w))
            {
                _6995 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_2737.w - _2832) / _3286) + 0.5, 0.0, 1.0);
            }
            else
            {
                _6995 = _3280;
            }
            _6994 = _6995;
        }
        else
        {
            _6994 = _3280;
        }
        if (!_6994)
        {
            discard_fragment();
        }
    }
    if ((_2745.x > 0.0) || ((_3274 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _2745.x) != ((_3274 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
    float3 _2846 = fast::normalize(in.v_world_normal);
    float3 _7037;
    if (((any(_315.weather.xyz > float3(0.0)) && (_175.alpha_mode != 2u)) && ((_175.shading_mode == 1u) || (_175.shading_mode == 3u))) && (_175.ext_pbr.w <= 0.0))
    {
        float3 _2751 = _2846;
        float _3385 = fast::max(_315.weather.x, 0.85000002384185791015625 * _315.weather.y);
        float3 _7012;
        float3 _7029;
        if ((_3385 > 0.0) && (_2751.y > 0.0))
        {
            float3 _7030;
            if (((_2751.y > 0.85000002384185791015625) && (_3385 > 0.449999988079071044921875)) && (_175.metallic_factor < 1.0))
            {
                float2 _3432 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _3578 = floor(_3432);
                float2 _3580 = fract(_3432);
                float2 _3566 = (_3580 * _3580) * (float2(3.0) - (_3580 * 2.0));
                float3 _3619 = fract(_3578.xyx * 0.103100001811981201171875);
                float3 _3613 = _3619 + float3(dot(_3619, _3619.yzx + float3(33.3300018310546875)));
                float3 _3644 = fract((_3578 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3638 = _3644 + float3(dot(_3644, _3644.yzx + float3(33.3300018310546875)));
                float3 _3669 = fract((_3578 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3663 = _3669 + float3(dot(_3669, _3669.yzx + float3(33.3300018310546875)));
                float3 _3694 = fract((_3578 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _3688 = _3694 + float3(dot(_3694, _3694.yzx + float3(33.3300018310546875)));
                float2 _3439 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _3727 = floor(_3439);
                float2 _3729 = fract(_3439);
                float2 _3715 = (_3729 * _3729) * (float2(3.0) - (_3729 * 2.0));
                float3 _3768 = fract(_3727.xyx * 0.103100001811981201171875);
                float3 _3762 = _3768 + float3(dot(_3768, _3768.yzx + float3(33.3300018310546875)));
                float3 _3793 = fract((_3727 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3787 = _3793 + float3(dot(_3793, _3793.yzx + float3(33.3300018310546875)));
                float3 _3818 = fract((_3727 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3812 = _3818 + float3(dot(_3818, _3818.yzx + float3(33.3300018310546875)));
                float3 _3843 = fract((_3727 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _3837 = _3843 + float3(dot(_3843, _3843.yzx + float3(33.3300018310546875)));
                float _3442 = (0.7200000286102294921875 * mix(mix(fract((_3613.x + _3613.y) * _3613.z), fract((_3638.x + _3638.y) * _3638.z), _3566.x), mix(fract((_3663.x + _3663.y) * _3663.z), fract((_3688.x + _3688.y) * _3688.z), _3566.x), _3566.y)) + (0.2800000011920928955078125 * mix(mix(fract((_3762.x + _3762.y) * _3762.z), fract((_3787.x + _3787.y) * _3787.z), _3715.x), mix(fract((_3812.x + _3812.y) * _3812.z), fract((_3837.x + _3837.y) * _3837.z), _3715.x), _3715.y));
                float _3457 = ((1.0 - _175.metallic_factor) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _2751.y)) * smoothstep(_3442, _3442 + 0.12999999523162841796875, (_3385 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float3 _7031;
                if (_3457 > 0.0)
                {
                    float2 _6999;
                    do
                    {
                        float _3889 = _315.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_2823), length(_2826))));
                        if (_3889 <= 0.0)
                        {
                            _6999 = float2(0.0);
                            break;
                        }
                        float2 _3898 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _3867 = fast::clamp(float4(_315.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _4036 = fract(floor(_3898).xyx * 0.103100001811981201171875);
                        float3 _4030 = _4036 + float3(dot(_4036, _4036.yzx + float3(33.3300018310546875)));
                        float _4054 = fract((_4030.x + _4030.y) * _4030.z);
                        float2 _3993 = (fract(_3898) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4054) - float2(0.5)) * 0.180000007152557373046875);
                        float _3995 = length(_3993);
                        float _3999 = fract((_315.sun_color.w * 1.5499999523162841796875) + _4054);
                        float _4003 = _3995 - (0.310000002384185791015625 * _3999);
                        float _4008 = fast::clamp(1.0 - (abs(_4003) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _4029 = _3993 * (((_3867.x * (((smoothstep(0.0, 0.07999999821186065673828125, _3999) * (1.0 - _3999)) * _4008) * _4008)) * sin(_4003 * 84.0)) / fast::max(_3995, 0.001000000047497451305389404296875));
                        float2 _6996;
                        if (_3867.y > 0.0)
                        {
                            float2 _3918 = (_3898 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _4125 = fract(floor(_3918).xyx * 0.103100001811981201171875);
                            float3 _4119 = _4125 + float3(dot(_4125, _4125.yzx + float3(33.3300018310546875)));
                            float _4143 = fract((_4119.x + _4119.y) * _4119.z);
                            float2 _4082 = (fract(_3918) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4143) - float2(0.5)) * 0.180000007152557373046875);
                            float _4084 = length(_4082);
                            float _4088 = fract(((_315.sun_color.w * 1.4414999485015869140625) + 0.25) + _4143);
                            float _4092 = _4084 - (0.310000002384185791015625 * _4088);
                            float _4097 = fast::clamp(1.0 - (abs(_4092) * 10.5263156890869140625), 0.0, 1.0);
                            _6996 = _4029 + (_4082 * (((_3867.y * (((smoothstep(0.0, 0.07999999821186065673828125, _4088) * (1.0 - _4088)) * _4097) * _4097)) * sin(_4092 * 84.0)) / fast::max(_4084, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _6996 = _4029;
                        }
                        float2 _6997;
                        if (_3867.z > 0.0)
                        {
                            float2 _3934 = (_3898 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _4214 = fract(floor(_3934).xyx * 0.103100001811981201171875);
                            float3 _4208 = _4214 + float3(dot(_4214, _4214.yzx + float3(33.3300018310546875)));
                            float _4232 = fract((_4208.x + _4208.y) * _4208.z);
                            float2 _4171 = (fract(_3934) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4232) - float2(0.5)) * 0.180000007152557373046875);
                            float _4173 = length(_4171);
                            float _4177 = fract(((_315.sun_color.w * 1.65850007534027099609375) + 0.5) + _4232);
                            float _4181 = _4173 - (0.310000002384185791015625 * _4177);
                            float _4186 = fast::clamp(1.0 - (abs(_4181) * 10.5263156890869140625), 0.0, 1.0);
                            _6997 = _6996 + (_4171 * (((_3867.z * (((smoothstep(0.0, 0.07999999821186065673828125, _4177) * (1.0 - _4177)) * _4186) * _4186)) * sin(_4181 * 84.0)) / fast::max(_4173, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _6997 = _6996;
                        }
                        float2 _6998;
                        if (_3867.w > 0.0)
                        {
                            float2 _3950 = (_3898 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _4303 = fract(floor(_3950).xyx * 0.103100001811981201171875);
                            float3 _4297 = _4303 + float3(dot(_4303, _4303.yzx + float3(33.3300018310546875)));
                            float _4321 = fract((_4297.x + _4297.y) * _4297.z);
                            float2 _4260 = (fract(_3950) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4321) - float2(0.5)) * 0.180000007152557373046875);
                            float _4262 = length(_4260);
                            float _4266 = fract(((_315.sun_color.w * 1.3329999446868896484375) + 0.75) + _4321);
                            float _4270 = _4262 - (0.310000002384185791015625 * _4266);
                            float _4275 = fast::clamp(1.0 - (abs(_4270) * 10.5263156890869140625), 0.0, 1.0);
                            _6998 = _6997 + (_4260 * (((_3867.w * (((smoothstep(0.0, 0.07999999821186065673828125, _4266) * (1.0 - _4266)) * _4275) * _4275)) * sin(_4270 * 84.0)) / fast::max(_4262, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _6998 = _6997;
                        }
                        _6999 = _6998 * (0.3400000035762786865234375 * _3889);
                        break;
                    } while(false);
                    float2 _3367 = _6999;
                    _7031 = fast::normalize(mix(_2846, fast::normalize(float3(_3367.x, 1.0, _3367.y)), float3(_3457)));
                }
                else
                {
                    _7031 = _2846;
                }
                _7030 = _7031;
            }
            else
            {
                _7030 = _2846;
            }
            _7029 = _7030;
            _7012 = _2737.xyz * (1.0 - (0.800000011920928955078125 * ((((_3385 * smoothstep(0.0, 0.64999997615814208984375, _2751.y)) * _175.porosity) * (1.0 - _175.metallic_factor)) * fast::clamp((_175.roughness_factor - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0))));
        }
        else
        {
            _7029 = _2846;
            _7012 = _2737.xyz;
        }
        float3 _7035;
        float3 _7036;
        if ((_315.weather.z > 0.0) && (_2751.y >= 0.0))
        {
            float2 _3506 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _3508 = _3506 * 1.60000002384185791015625;
            float2 _4336 = floor(_3508);
            float2 _4338 = fract(_3508);
            float2 _4324 = (_4338 * _4338) * (float2(3.0) - (_4338 * 2.0));
            float3 _4377 = fract(_4336.xyx * 0.103100001811981201171875);
            float3 _4371 = _4377 + float3(dot(_4377, _4377.yzx + float3(33.3300018310546875)));
            float3 _4402 = fract((_4336 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _4396 = _4402 + float3(dot(_4402, _4402.yzx + float3(33.3300018310546875)));
            float3 _4427 = fract((_4336 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _4421 = _4427 + float3(dot(_4427, _4427.yzx + float3(33.3300018310546875)));
            float3 _4452 = fract((_4336 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _4446 = _4452 + float3(dot(_4452, _4452.yzx + float3(33.3300018310546875)));
            float2 _3512 = _3506 * 7.5;
            float2 _4485 = floor(_3512);
            float2 _4487 = fract(_3512);
            float2 _4473 = (_4487 * _4487) * (float2(3.0) - (_4487 * 2.0));
            float3 _4526 = fract(_4485.xyx * 0.103100001811981201171875);
            float3 _4520 = _4526 + float3(dot(_4526, _4526.yzx + float3(33.3300018310546875)));
            float3 _4551 = fract((_4485 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _4545 = _4551 + float3(dot(_4551, _4551.yzx + float3(33.3300018310546875)));
            float3 _4576 = fract((_4485 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _4570 = _4576 + float3(dot(_4576, _4576.yzx + float3(33.3300018310546875)));
            float3 _4601 = fract((_4485 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _4595 = _4601 + float3(dot(_4601, _4601.yzx + float3(33.3300018310546875)));
            float _3520 = ((0.7200000286102294921875 * mix(mix(fract((_4371.x + _4371.y) * _4371.z), fract((_4396.x + _4396.y) * _4396.z), _4324.x), mix(fract((_4421.x + _4421.y) * _4421.z), fract((_4446.x + _4446.y) * _4446.z), _4324.x), _4324.y)) + (0.2800000011920928955078125 * mix(mix(fract((_4520.x + _4520.y) * _4520.z), fract((_4545.x + _4545.y) * _4545.z), _4473.x), mix(fract((_4570.x + _4570.y) * _4570.z), fract((_4595.x + _4595.y) * _4595.z), _4473.x), _4473.y))) - 0.5;
            float _3522 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _315.weather.z) + (_3520 * 0.2700000107288360595703125);
            float _3535 = smoothstep(_3522 - 0.10999999940395355224609375, _3522 + 0.10999999940395355224609375, dot(_2846, fast::normalize(float3(_315.hemi_sky.w, 1.0, _315.hemi_ground.w)))) * fast::clamp(_315.weather.z * 4.0, 0.0, 1.0);
            _7036 = fast::normalize(mix(_7029, _2846, float3(0.699999988079071044921875 * _3535)));
            _7035 = mix(_7012, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_3535));
        }
        else
        {
            _7036 = _7029;
            _7035 = _7012;
        }
        _2737.x = _7035.x;
        _2737.y = _7035.y;
        _2737.z = _7035.z;
        _7037 = _7036;
    }
    else
    {
        _7037 = _2846;
    }
    bool _2903 = _175.shading_mode == 3u;
    bool _2908 = (_175.shading_mode == 1u) || _2903;
    if ((_2908 && (_175.alpha_mode == 0u)) && (_175.ext_pbr.w <= 0.0))
    {
        float3 _2763 = _7037;
        float3 _7038;
        do
        {
            if ((_315.art_moss_amount.w <= 0.0) || (_175.metallic_factor >= 1.0))
            {
                _7038 = _2737.xyz;
                break;
            }
            float _4639 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _2763.y);
            if (_4639 <= 0.0)
            {
                _7038 = _2737.xyz;
                break;
            }
            float2 _4651 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
            float2 _4693 = floor(_4651);
            float2 _4695 = fract(_4651);
            float2 _4681 = (_4695 * _4695) * (float2(3.0) - (_4695 * 2.0));
            float3 _4734 = fract(_4693.xyx * 0.103100001811981201171875);
            float3 _4728 = _4734 + float3(dot(_4734, _4734.yzx + float3(33.3300018310546875)));
            float3 _4759 = fract((_4693 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _4753 = _4759 + float3(dot(_4759, _4759.yzx + float3(33.3300018310546875)));
            float3 _4784 = fract((_4693 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _4778 = _4784 + float3(dot(_4784, _4784.yzx + float3(33.3300018310546875)));
            float3 _4809 = fract((_4693 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _4803 = _4809 + float3(dot(_4809, _4809.yzx + float3(33.3300018310546875)));
            _7038 = mix(_2737.xyz, _315.art_moss_amount.xyz, float3(fast::clamp(((_315.art_moss_amount.w * _4639) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_4728.x + _4728.y) * _4728.z), fract((_4753.x + _4753.y) * _4753.z), _4681.x), mix(fract((_4778.x + _4778.y) * _4778.z), fract((_4803.x + _4803.y) * _4803.z), _4681.x), _4681.y)))) * (1.0 - fast::clamp(_175.metallic_factor, 0.0, 1.0)), 0.0, 1.0) * 0.7200000286102294921875));
            break;
        } while(false);
        _2737.x = _7038.x;
        _2737.y = _7038.y;
        _2737.z = _7038.z;
    }
    float _4833 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _7091;
    do
    {
        float _4877 = dot(in.v_world_pos - _315.camera_pos.xyz, _328.forward_falloff.xyz);
        if (_4877 >= _328.splits.w)
        {
            _7091 = 1.0;
            break;
        }
        int _4898 = (_4877 > _328.splits.z) ? 3 : ((_4877 > _328.splits.y) ? 2 : int(_4877 > _328.splits.x));
        float4x4 _4849 = transpose(_328.cascade_vp[_4898]);
        float _7059;
        do
        {
            float _4995 = (_4898 < 0) ? _315.shadow_texel_bias.z : _315.shadow_texel_bias.x;
            float _7041;
            if (_4898 < 0)
            {
                float _5007 = fast::max(_315.lamp_dir_outer[_315.shadow_lamp].w, 0.001000000047497451305389404296875);
                _7041 = (((fast::max(0.0, (_328.cascade_vp[_4898] * float4(in.v_world_pos, 1.0)).w) * _4995) * 2.0) * sqrt(fast::clamp(1.0 - (_5007 * _5007), 0.0, 1.0))) / _5007;
            }
            else
            {
                _7041 = _328.world_texel[max(0, _4898)];
            }
            float4 _5054 = _328.cascade_vp[_4898] * float4(in.v_world_pos + (_7037 * ((_7041 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_7037, _315.sun_dir_and_intensity.xyz) * dot(_7037, _315.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
            float4 _4957 = _5054;
            if (_4957.w <= 0.0)
            {
                _7059 = 1.0;
                break;
            }
            float3 _5065 = _5054.xyz / float3(_4957.w);
            float3 _4958 = _5065;
            float2 _5070 = (_5065.xy * float2(0.5, -0.5)) + float2(0.5);
            if (((any(_5070 < float2(0.0)) || any(_5070 > float2(1.0))) || (_4958.z < 0.0)) || (_4958.z > 1.0))
            {
                _7059 = 1.0;
                break;
            }
            float4 _5094 = _328.cascade_vp[_4898] * float4(_2823, 0.0);
            float4 _4960 = _5094;
            float4 _5101 = _328.cascade_vp[_4898] * float4(_2826, 0.0);
            float4 _4961 = _5101;
            float3 _4962 = (_5094.xyz - (_5065 * _4960.w)) * float3(0.5, -0.5, 1.0);
            float3 _4963 = (_5101.xyz - (_5065 * _4961.w)) * float3(0.5, -0.5, 1.0);
            float _5128 = (_4962.x * _4963.y) - (_4962.y * _4963.x);
            float2 _5160 = select(fast::clamp(float2((_4962.z * _4963.y) - (_4962.y * _4963.z), (_4962.x * _4963.z) - (_4962.z * _4963.x)) / float2(_5128), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5128) < 9.9999999600419720025001879548654e-13));
            float _5177 = (_4958.z - ((_4898 < 0) ? _315.shadow_texel_bias.w : _315.shadow_texel_bias.y)) - dot(abs(_5160), float2(_4995) * 0.550000011920928955078125);
            float _7048;
            if ((_328.up_pcss.w > 0.0) && (_4898 <= 0))
            {
                float _7043;
                float _7044;
                _7044 = 0.0;
                _7043 = 0.0;
                float _7215;
                float _7216;
                for (int _7042 = 0; _7042 < 16; _7044 = _7216, _7043 = _7215, _7042++)
                {
                    float _5306 = (float(_7042) * 2.3999631404876708984375) + _4833;
                    float2 _5195 = (float2(cos(_5306), sin(_5306)) * sqrt((float(_7042) + 0.5) * 0.0625)) * (6.0 * _4995);
                    float2 _5198 = _5070 + _5195;
                    float _7054;
                    do
                    {
                        if (_4898 < 0)
                        {
                            _7054 = spot_depth.sample(spot_samp, _5198, level(0.0)).x;
                            break;
                        }
                        float3 _5341 = float3(_5198, float(_4898));
                        _7054 = sun_depth.sample(sun_samp, _5341.xy, uint(rint(_5341.z)), level(0.0)).x;
                        break;
                    } while(false);
                    if (_7054 < (_5177 + dot(_5160, _5195)))
                    {
                        _7216 = _7044 + ((_4898 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7054 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _315.lamp_pos_radius[min(5u, _315.shadow_lamp)].w)))))) : _7054);
                        _7215 = _7043 + 1.0;
                    }
                    else
                    {
                        _7216 = _7044;
                        _7215 = _7043;
                    }
                }
                float _7049;
                if (_7043 > 0.0)
                {
                    float _5240 = _7044 / _7043;
                    _7049 = fast::clamp(0.800000011920928955078125 + (((_4898 < 0) ? ((_4957.w - _5240) / fast::max(_5240, 0.1500000059604644775390625)) : ((_4958.z - _5240) / length(_4849[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                }
                else
                {
                    _7049 = 1.7000000476837158203125;
                }
                _7048 = _7049;
            }
            else
            {
                _7048 = 1.7000000476837158203125;
            }
            float _7046;
            _7046 = 0.0;
            float _5290;
            for (int _7045 = 0; _7045 < 16; _7046 = _5290, _7045++)
            {
                float _5353 = (float(_7045) * 2.3999631404876708984375) + _4833;
                float2 _5277 = (float2(cos(_5353), sin(_5353)) * sqrt((float(_7045) + 0.5) * 0.0625)) * (_4995 * _7048);
                float2 _5285 = _5070 + _5277;
                float _7051;
                do
                {
                    if (_4898 < 0)
                    {
                        _7051 = spot_depth.sample(spot_samp, _5285, level(0.0)).x;
                        break;
                    }
                    float3 _5388 = float3(_5285, float(_4898));
                    _7051 = sun_depth.sample(sun_samp, _5388.xy, uint(rint(_5388.z)), level(0.0)).x;
                    break;
                } while(false);
                _5290 = _7046 + step(_5177 + dot(_5160, _5277), _7051);
            }
            _7059 = _7046 * 0.0625;
            break;
        } while(false);
        float _4921 = smoothstep(_328.splits[_4898] * 0.89999997615814208984375, _328.splits[_4898], _4877);
        float _7090;
        if (_4921 > 0.0)
        {
            float _7089;
            if (_4898 < 3)
            {
                int _4929 = _4898 + 1;
                int _4931 = _4898 + 1;
                float4x4 _4859 = transpose(_328.cascade_vp[_4931]);
                float _7078;
                do
                {
                    float _5438 = (_4929 < 0) ? _315.shadow_texel_bias.z : _315.shadow_texel_bias.x;
                    float _7060;
                    if (_4929 < 0)
                    {
                        float _5450 = fast::max(_315.lamp_dir_outer[_315.shadow_lamp].w, 0.001000000047497451305389404296875);
                        _7060 = (((fast::max(0.0, (_328.cascade_vp[_4931] * float4(in.v_world_pos, 1.0)).w) * _5438) * 2.0) * sqrt(fast::clamp(1.0 - (_5450 * _5450), 0.0, 1.0))) / _5450;
                    }
                    else
                    {
                        _7060 = _328.world_texel[max(0, _4929)];
                    }
                    float4 _5497 = _328.cascade_vp[_4931] * float4(in.v_world_pos + (_7037 * ((_7060 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_7037, _315.sun_dir_and_intensity.xyz) * dot(_7037, _315.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                    float4 _5400 = _5497;
                    if (_5400.w <= 0.0)
                    {
                        _7078 = 1.0;
                        break;
                    }
                    float3 _5508 = _5497.xyz / float3(_5400.w);
                    float3 _5401 = _5508;
                    float2 _5513 = (_5508.xy * float2(0.5, -0.5)) + float2(0.5);
                    if (((any(_5513 < float2(0.0)) || any(_5513 > float2(1.0))) || (_5401.z < 0.0)) || (_5401.z > 1.0))
                    {
                        _7078 = 1.0;
                        break;
                    }
                    float4 _5537 = _328.cascade_vp[_4931] * float4(_2823, 0.0);
                    float4 _5403 = _5537;
                    float4 _5544 = _328.cascade_vp[_4931] * float4(_2826, 0.0);
                    float4 _5404 = _5544;
                    float3 _5405 = (_5537.xyz - (_5508 * _5403.w)) * float3(0.5, -0.5, 1.0);
                    float3 _5406 = (_5544.xyz - (_5508 * _5404.w)) * float3(0.5, -0.5, 1.0);
                    float _5571 = (_5405.x * _5406.y) - (_5405.y * _5406.x);
                    float2 _5603 = select(fast::clamp(float2((_5405.z * _5406.y) - (_5405.y * _5406.z), (_5405.x * _5406.z) - (_5405.z * _5406.x)) / float2(_5571), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5571) < 9.9999999600419720025001879548654e-13));
                    float _5620 = (_5401.z - ((_4929 < 0) ? _315.shadow_texel_bias.w : _315.shadow_texel_bias.y)) - dot(abs(_5603), float2(_5438) * 0.550000011920928955078125);
                    float _7067;
                    if ((_328.up_pcss.w > 0.0) && (_4929 <= 0))
                    {
                        float _7062;
                        float _7063;
                        _7063 = 0.0;
                        _7062 = 0.0;
                        float _7220;
                        float _7221;
                        for (int _7061 = 0; _7061 < 16; _7063 = _7221, _7062 = _7220, _7061++)
                        {
                            float _5749 = (float(_7061) * 2.3999631404876708984375) + _4833;
                            float2 _5638 = (float2(cos(_5749), sin(_5749)) * sqrt((float(_7061) + 0.5) * 0.0625)) * (6.0 * _5438);
                            float2 _5641 = _5513 + _5638;
                            float _7073;
                            do
                            {
                                if (_4929 < 0)
                                {
                                    _7073 = spot_depth.sample(spot_samp, _5641, level(0.0)).x;
                                    break;
                                }
                                float3 _5784 = float3(_5641, float(_4929));
                                _7073 = sun_depth.sample(sun_samp, _5784.xy, uint(rint(_5784.z)), level(0.0)).x;
                                break;
                            } while(false);
                            if (_7073 < (_5620 + dot(_5603, _5638)))
                            {
                                _7221 = _7063 + ((_4929 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7073 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _315.lamp_pos_radius[min(5u, _315.shadow_lamp)].w)))))) : _7073);
                                _7220 = _7062 + 1.0;
                            }
                            else
                            {
                                _7221 = _7063;
                                _7220 = _7062;
                            }
                        }
                        float _7068;
                        if (_7062 > 0.0)
                        {
                            float _5683 = _7063 / _7062;
                            _7068 = fast::clamp(0.800000011920928955078125 + (((_4929 < 0) ? ((_5400.w - _5683) / fast::max(_5683, 0.1500000059604644775390625)) : ((_5401.z - _5683) / length(_4859[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                        }
                        else
                        {
                            _7068 = 1.7000000476837158203125;
                        }
                        _7067 = _7068;
                    }
                    else
                    {
                        _7067 = 1.7000000476837158203125;
                    }
                    float _7065;
                    _7065 = 0.0;
                    float _5733;
                    for (int _7064 = 0; _7064 < 16; _7065 = _5733, _7064++)
                    {
                        float _5796 = (float(_7064) * 2.3999631404876708984375) + _4833;
                        float2 _5720 = (float2(cos(_5796), sin(_5796)) * sqrt((float(_7064) + 0.5) * 0.0625)) * (_5438 * _7067);
                        float2 _5728 = _5513 + _5720;
                        float _7070;
                        do
                        {
                            if (_4929 < 0)
                            {
                                _7070 = spot_depth.sample(spot_samp, _5728, level(0.0)).x;
                                break;
                            }
                            float3 _5831 = float3(_5728, float(_4929));
                            _7070 = sun_depth.sample(sun_samp, _5831.xy, uint(rint(_5831.z)), level(0.0)).x;
                            break;
                        } while(false);
                        _5733 = _7065 + step(_5620 + dot(_5603, _5720), _7070);
                    }
                    _7078 = _7065 * 0.0625;
                    break;
                } while(false);
                _7089 = _7078;
            }
            else
            {
                _7089 = 1.0;
            }
            _7090 = mix(_7059, _7089, _4921);
        }
        else
        {
            _7090 = _7059;
        }
        _7091 = _7090;
        break;
    } while(false);
    float _2954 = ((_315.flags & 2u) != 0u) ? _7091 : 1.0;
    float _7128;
    if ((_315.flags & 32u) != 0u)
    {
        _7128 = _2954 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _315.inv_screen), level(0.0)).x;
    }
    else
    {
        _7128 = _2954;
    }
    float _7121;
    if ((_315.flags & 4u) != 0u)
    {
        _7121 = mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _315.inv_screen), level(0.0)).w, fast::clamp(_315.ao_strength, 0.0, 1.0));
    }
    else
    {
        _7121 = 1.0;
    }
    float3 _2777 = _7037;
    float3 _5927 = ((((_315.sh[0].xyz * 0.2820949852466583251953125) + ((((_315.sh[1].xyz * _2777.y) + (_315.sh[2].xyz * _2777.z)) + (_315.sh[3].xyz * _2777.x)) * 0.48860299587249755859375)) + (((((_315.sh[4].xyz * _2777.x) * _2777.y) + ((_315.sh[5].xyz * _2777.y) * _2777.z)) + ((_315.sh[7].xyz * _2777.x) * _2777.z)) * 1.09254801273345947265625)) + ((_315.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2777.z) * _2777.z) - 1.0))) + ((_315.sh[8].xyz * 0.546274006366729736328125) * ((_2777.x * _2777.x) - (_2777.y * _2777.y)));
    float3 _5928 = fast::max(float3(0.0), _5927);
    float3 _7115;
    do
    {
        if (_315.weather.w <= 0.0)
        {
            _7115 = _5928;
            break;
        }
        _7115 = mix(_5928, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_5928, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_315.weather.w));
        break;
    } while(false);
    float3 _2778 = _7037;
    float3 _5969 = mix(_315.hemi_ground.xyz, _315.hemi_sky.xyz, float3((_2778.y * 0.5) + 0.5));
    float3 _7117;
    do
    {
        if (_315.weather.w <= 0.0)
        {
            _7117 = _5969;
            break;
        }
        _7117 = mix(_5969, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_5969, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_315.weather.w));
        break;
    } while(false);
    float _7129;
    if (_2903)
    {
        _7129 = (0.519999980926513671875 * smoothstep(0.0599999986588954925537109375, 0.14000000059604644775390625, in.v_gouraud.w)) + (0.4799999892711639404296875 * smoothstep(0.519999980926513671875, 0.60000002384185791015625, in.v_gouraud.w));
    }
    else
    {
        _7129 = in.v_gouraud.w;
    }
    float3 _3047 = (((float3(0.100000001490116119384765625) + (select(_7117, (_7115 * _315.ibl_strength) * float3(0.3183098733425140380859375), bool3((_315.flags & 16u) != 0u)) * 0.4799999892711639404296875)) * _7121) * mix(_315.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(dot(_7037, _315.sun_dir_and_intensity.xyz) * 2.5, 0.0, 1.0) * fast::clamp(_7128, 0.0, 1.0)))) + (_315.sun_color.xyz * (((0.36000001430511474609375 * _315.sun_dir_and_intensity.w) * _7128) * _7129));
    float3 _7131;
    if ((_315.flags & 8u) != 0u)
    {
        float3 _7132;
        _7132 = _3047;
        float3 _3088;
        for (uint _7130 = 0u; _7130 < min(6u, _315.lamp_count); _7132 = _3088, _7130++)
        {
            float3 _6033 = _315.lamp_pos_radius[_7130].xyz - in.v_world_pos;
            float _6037 = fast::max(dot(_6033, _6033), 9.9999999747524270787835121154785e-07);
            float3 _6041 = _6033 * rsqrt(_6037);
            float _6050 = _6037 / fast::max(_315.lamp_pos_radius[_7130].w * _315.lamp_pos_radius[_7130].w, 9.9999999747524270787835121154785e-07);
            float _6055 = fast::clamp(1.0 - (_6050 * _6050), 0.0, 1.0);
            float _6061 = (_6055 * _6055) / fast::max(_6037, 0.00999999977648258209228515625);
            float _7176;
            if (_315.lamp_inner_spot[_7130].y > 0.5)
            {
                float _6087 = _6061 * smoothstep(_315.lamp_dir_outer[_7130].w, fast::max(_315.lamp_dir_outer[_7130].w + 9.9999997473787516355514526367188e-06, _315.lamp_inner_spot[_7130].x), dot(-_6041, _315.lamp_dir_outer[_7130].xyz));
                float _7177;
                if (_7130 == _315.shadow_lamp)
                {
                    float _7166;
                    do
                    {
                        float _6177 = fast::max(_315.lamp_dir_outer[_315.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _6224 = _315.spot_light_vp * float4(in.v_world_pos + (_7037 * ((((((fast::max(0.0, (_315.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _315.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_6177 * _6177), 0.0, 1.0))) / _6177) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_7037, _6041) * dot(_7037, _6041)), 0.0, 1.0)))), 1.0);
                        float4 _6127 = _6224;
                        if (_6127.w <= 0.0)
                        {
                            _7166 = 1.0;
                            break;
                        }
                        float3 _6235 = _6224.xyz / float3(_6127.w);
                        float3 _6128 = _6235;
                        float2 _6240 = (_6235.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_6240 < float2(0.0)) || any(_6240 > float2(1.0))) || (_6128.z < 0.0)) || (_6128.z > 1.0))
                        {
                            _7166 = 1.0;
                            break;
                        }
                        float4 _6264 = _315.spot_light_vp * float4(_2823, 0.0);
                        float4 _6130 = _6264;
                        float4 _6271 = _315.spot_light_vp * float4(_2826, 0.0);
                        float4 _6131 = _6271;
                        float3 _6132 = (_6264.xyz - (_6235 * _6130.w)) * float3(0.5, -0.5, 1.0);
                        float3 _6133 = (_6271.xyz - (_6235 * _6131.w)) * float3(0.5, -0.5, 1.0);
                        float _6298 = (_6132.x * _6133.y) - (_6132.y * _6133.x);
                        float2 _6330 = select(fast::clamp(float2((_6132.z * _6133.y) - (_6132.y * _6133.z), (_6132.x * _6133.z) - (_6132.z * _6133.x)) / float2(_6298), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6298) < 9.9999999600419720025001879548654e-13));
                        float _6347 = (_6128.z - _315.shadow_texel_bias.w) - dot(abs(_6330), float2(_315.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _7155;
                        if (_328.up_pcss.w > 0.0)
                        {
                            float _7150;
                            float _7151;
                            _7151 = 0.0;
                            _7150 = 0.0;
                            float _7249;
                            float _7250;
                            for (int _7149 = 0; _7149 < 16; _7151 = _7250, _7150 = _7249, _7149++)
                            {
                                float _6501;
                                float _6476 = (float(_7149) * 2.3999631404876708984375) + _4833;
                                float2 _6365 = (float2(cos(_6476), sin(_6476)) * sqrt((float(_7149) + 0.5) * 0.0625)) * (6.0 * _315.shadow_texel_bias.z);
                                do
                                {
                                    _6501 = spot_depth.sample(spot_samp, (_6240 + _6365), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6501 < (_6347 + dot(_6330, _6365)))
                                {
                                    _7250 = _7151 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6501 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _315.lamp_pos_radius[min(5u, _315.shadow_lamp)].w))))));
                                    _7249 = _7150 + 1.0;
                                }
                                else
                                {
                                    _7250 = _7151;
                                    _7249 = _7150;
                                }
                            }
                            float _7156;
                            if (_7150 > 0.0)
                            {
                                float _6410 = _7151 / _7150;
                                _7156 = fast::clamp(0.800000011920928955078125 + (((_6127.w - _6410) / fast::max(_6410, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _7156 = 1.7000000476837158203125;
                            }
                            _7155 = _7156;
                        }
                        else
                        {
                            _7155 = 1.7000000476837158203125;
                        }
                        float _7153;
                        _7153 = 0.0;
                        float _6460;
                        for (int _7152 = 0; _7152 < 16; _7153 = _6460, _7152++)
                        {
                            float _6548;
                            float _6523 = (float(_7152) * 2.3999631404876708984375) + _4833;
                            float2 _6447 = (float2(cos(_6523), sin(_6523)) * sqrt((float(_7152) + 0.5) * 0.0625)) * (_315.shadow_texel_bias.z * _7155);
                            do
                            {
                                _6548 = spot_depth.sample(spot_samp, (_6240 + _6447), level(0.0)).x;
                                break;
                            } while(false);
                            _6460 = _7153 + step(_6347 + dot(_6330, _6447), _6548);
                        }
                        _7166 = _7153 * 0.0625;
                        break;
                    } while(false);
                    _7177 = _6087 * _7166;
                }
                else
                {
                    _7177 = _6087;
                }
                _7176 = _7177;
            }
            else
            {
                _7176 = _6061;
            }
            float4 _6023 = _315.lamp_color_intensity[_7130];
            float3 _6025 = (_315.lamp_color_intensity[_7130].xyz * _6023.w) * _7176;
            float _7178;
            do
            {
                if (_315.lamp_inner_spot[_7130].z <= 0.0)
                {
                    _7178 = 1.0;
                    break;
                }
                _7178 = _315.lamp_inner_spot[_7130].z / fast::max(_315.lamp_inner_spot[_7130].z, fast::max(_6025.x, fast::max(_6025.y, _6025.z)));
                break;
            } while(false);
            _3088 = _7132 + ((((_315.lamp_color_intensity[_7130].xyz * _315.lamp_color_intensity[_7130].w) * (_7176 * _7178)) * fast::clamp(dot(_7037, _6041), 0.0, 1.0)) * float3(0.3183098733425140380859375));
        }
        _7131 = _7132;
    }
    else
    {
        _7131 = _3047;
    }
    float3 _3121 = ((_2737.xyz * in.v_gouraud.xyz) * select(_7131, float3(1.0), bool3(_175.shading_mode == 0u))) + ((emissive_tex.sample(emissive_samp, _3231, level(0.0)).xyz * _175.emissive_factor_strength.xyz) * _175.emissive_factor_strength.w);
    float3 _3149 = _315.camera_pos.xyz - in.v_world_pos;
    float3 _3156 = _3149 * rsqrt(fast::max(dot(_3149, _3149), 9.9999999392252902907785028219223e-09));
    float3 _7145;
    if (_2908)
    {
        float _3171 = (_175.alpha_mode == 1u) ? 1.0 : smoothstep(0.039999999105930328369140625, 0.1599999964237213134765625, _2737.y - fast::max(_2737.x, _2737.z));
        float3 _2798 = _7037;
        float3 _7139;
        do
        {
            float _6610 = (_2903 ? 0.180000007152557373046875 : 0.0) + _315.art_shadow_rim.w;
            if (_6610 <= 0.0)
            {
                _7139 = float3(0.0);
                break;
            }
            float _6620 = 1.0 - fast::clamp(dot(_7037, _3156), 0.0, 1.0);
            _7139 = _315.art_rim_foliage.xyz * ((((((_6610 * (_2903 ? smoothstep(0.579999983310699462890625, 0.7599999904632568359375, _6620) : ((_6620 * _6620) * _6620))) * (0.25 + (0.75 * fast::clamp((dot(_7037, _315.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_2798.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_315.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_7128, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_7121, 0.0, 1.0)));
            break;
        } while(false);
        float3 _7143;
        do
        {
            if ((_315.art_rim_foliage.w <= 0.0) || (_3171 <= 0.0))
            {
                _7143 = float3(0.0);
                break;
            }
            float _6699 = dot(_7037, _315.sun_dir_and_intensity.xyz);
            float _6712 = fast::clamp(dot(_3156, -_315.sun_dir_and_intensity.xyz), 0.0, 1.0);
            _7143 = ((fast::max(_2737.xyz, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_315.sun_color.xyz * fast::max(_315.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_315.art_rim_foliage.w * _3171) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_6699 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_6699, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_6712 * _6712) * sqrt(_6712))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_7128, 0.0, 1.0))) * 0.3183098733425140380859375);
            break;
        } while(false);
        _7145 = (_3121 + _7139) + _7143;
    }
    else
    {
        _7145 = _3121;
    }
    float3 _2811 = _3149;
    float3 _7147;
    do
    {
        float _6775 = fast::clamp(_315.art_haze_amount.w, 0.0, 1.0);
        if (_6775 > 0.0)
        {
            float _6781 = fast::max(_328.forward_falloff.w, 0.0);
            float _6787 = fast::clamp((-_2811.y) * _6781, -40.0, 40.0);
            float _6852 = fast::clamp(dot(-_3156, _315.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _6855 = _6852 * _6852;
            float _6858 = _6855 * _6855;
            _7147 = mix((mix(select(_315.art_haze_amount.xyz, _315.fog_color_density.xyz, bool3((_315.flags & 1u) != 0u)), _315.art_haze_amount.xyz, float3(_6775)) + (((_315.sun_color.xyz * fast::min(fast::max(_315.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_6858 * _6858))) * 1.0, _7145, float3(exp(-fast::clamp((((((((_315.flags & 1u) != 0u) ? fast::max(_315.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _6775))) + (_6775 * 0.02199999988079071044921875)) * exp(fast::clamp((_328.right_base.w - _315.camera_pos.y) * _6781, -40.0, 40.0))) * length(_3149)) * ((abs(_6787) < 0.001000000047497451305389404296875) ? (1.0 - (_6787 * 0.5)) : ((1.0 - exp(-_6787)) / _6787)), 0.0, 60.0))));
            break;
        }
        float3 _7146;
        if (((_315.flags & 1u) != 0u) && (_315.fog_color_density.w > 0.0))
        {
            float _6902 = fast::max(_328.forward_falloff.w, 0.0);
            float _6908 = fast::clamp((-_2811.y) * _6902, -40.0, 40.0);
            _7146 = mix((_315.fog_color_density.xyz + (((_315.sun_color.xyz * _315.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_3156, _315.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _7145, float3(exp(((-(_315.fog_color_density.w * exp(fast::clamp((_328.right_base.w - _315.camera_pos.y) * _6902, -40.0, 40.0)))) * length(_3149)) * ((abs(_6908) < 0.001000000047497451305389404296875) ? (1.0 - (_6908 * 0.5)) : ((1.0 - exp(-_6908)) / _6908)))));
        }
        else
        {
            _7146 = _7145;
        }
        _7147 = _7146;
        break;
    } while(false);
    out._entryPointOutput = float4(_7147, (((_175.alpha_mode == 2u) || (_175.shading_mode == 2u)) ? fast::clamp(_2737.w, 0.0, 1.0) : 1.0) * (1.0 - (fast::clamp(_175.ext_pbr.w, 0.0, 1.0) * (1.0 - fast::clamp(_175.metallic_factor, 0.0, 1.0)))));
    return out;
}
