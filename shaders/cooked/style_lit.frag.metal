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
    float4 style_art;
    float4 style_face;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 v_world_pos [[user(locn0)]];
    float3 v_world_normal [[user(locn1)]];
    float4 v_world_tangent [[user(locn2)]];
    float2 v_uv [[user(locn3)]];
    float4 v_tint [[user(locn4)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _2871 [[buffer(0)]], constant PbrSceneUniform& _309 [[buffer(1)]], constant CascadeUniform& _324 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> illumination_tex [[texture(8)]], texture2d<float> face_sdf [[texture(9)]], texture2d<float> contact_tex [[texture(10)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler illumination_samp [[sampler(8)]], sampler face_samp [[sampler(9)]], sampler contact_samp [[sampler(10)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _3678 = _2871.uv_rot.xy;
    float2 _4015 = in.v_uv * _2871.uv_transform.zw;
    float2 _4009 = _4015;
    float2 _4032 = (_2871.uv_transform.xy + (_4015 * _3678.x)) + (float2(_4009.y, -_4009.x) * _3678.y);
    float2 _3675 = _4032;
    float4 _3679 = (albedo_tex.sample(albedo_samp, _4032) * _2871.base_color_factor) * in.v_tint;
    float3 _3759 = dfdx(in.v_world_pos);
    float3 _3762 = dfdy(in.v_world_pos);
    float3 _3682 = orm_tex.sample(orm_samp, _4032).xyz;
    float3 _3683 = (normal_tex.sample(normal_samp, _4032).xyz * 2.0) - float3(1.0);
    float4 _3782 = emissive_tex.sample(emissive_samp, _4032);
    float3 _3790 = (_3782.xyz * _2871.emissive_factor_strength.xyz) * _2871.emissive_factor_strength.w;
    float4 _9433;
    if (_2871.style_face.w > 0.5)
    {
        _9433 = illumination_tex.sample(illumination_samp, _4032);
    }
    else
    {
        _9433 = float4(1.0, 0.5, 1.0, 0.0);
    }
    float _9450;
    if (_2871.style_face.x >= 0.0)
    {
        float4 _3821 = face_sdf.sample(face_samp, float2((_2871.style_face.y > 0.5) ? (1.0 - _3675.x) : _3675.x, _3675.y));
        float _3822 = _3821.x;
        float _3828 = fast::max(0.5 * fwidth(_3822), _2871.style_face.z);
        _9450 = smoothstep(_2871.style_face.x - _3828, _2871.style_face.x + _3828, _3822);
    }
    else
    {
        _9450 = -1.0;
    }
    float _3839 = (_2871.alpha_mode == 1u) ? _2871.alpha_cutoff : 0.0;
    float2 _3696 = _2871.uv_rot.zw;
    uint _4053 = uint(_3696.y);
    if (_3839 > 0.0)
    {
        bool _4059 = _3679.w >= _3839;
        bool _9359;
        if ((_4053 & 1u) != 0u)
        {
            float _4065 = fwidth(_3679.w);
            bool _9360;
            if ((((_4065 > 9.9999997473787516355514526367188e-06) && (_2871.base_color_factor.w >= _3839)) && (_3679.w > 0.0)) && (_3679.w < _2871.base_color_factor.w))
            {
                _9360 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_3679.w - _3839) / _4065) + 0.5, 0.0, 1.0);
            }
            else
            {
                _9360 = _4059;
            }
            _9359 = _9360;
        }
        else
        {
            _9359 = _4059;
        }
        if (!_9359)
        {
            discard_fragment();
        }
    }
    if ((_3696.x > 0.0) || ((_4053 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _3696.x) != ((_4053 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
    float3 _4146 = in.v_world_normal * rsqrt(fast::max(dot(in.v_world_normal, in.v_world_normal), 1.000000016862383526387164645044e-16));
    float3 _3864 = in.v_world_tangent.xyz - (_4146 * dot(_4146, in.v_world_tangent.xyz));
    float3 _4155 = _3864 * rsqrt(fast::max(dot(_3864, _3864), 1.000000016862383526387164645044e-16));
    float3 _3888 = (((_4155 * _3683.x) + ((cross(_4146, _4155) * in.v_world_tangent.w) * _3683.y)) * _2871.normal_scale) + (_4146 * _3683.z);
    float3 _4164 = _3888 * rsqrt(fast::max(dot(_3888, _3888), 1.000000016862383526387164645044e-16));
    float3 _9361;
    float3 _9362;
    if (!gl_FrontFacing)
    {
        _9362 = -_4164;
        _9361 = -_4146;
    }
    else
    {
        _9362 = _4164;
        _9361 = _4146;
    }
    float _3903 = fast::clamp(_3682.z * _2871.metallic_factor, 0.0, 1.0);
    float _3909 = fast::clamp(_3682.y * _2871.roughness_factor, 0.04500000178813934326171875, 1.0);
    float _3915 = mix(1.0, _3682.x, fast::clamp(_2871.occlusion_strength, 0.0, 1.0));
    float _9415;
    float _9416;
    float3 _9422;
    if ((any(_309.weather.xyz > float3(0.0)) && (_2871.shading_mode != 0u)) && (_2871.ext_pbr.w <= 0.0))
    {
        float3 _3708 = _9361;
        float _4191 = fast::max(_309.weather.x, 0.85000002384185791015625 * _309.weather.y);
        float3 _9379;
        float _9386;
        float3 _9396;
        if ((_4191 > 0.0) && (_3708.y > 0.0))
        {
            float _4216 = (((_4191 * smoothstep(0.0, 0.64999997615814208984375, _3708.y)) * _2871.porosity) * (1.0 - _3903)) * fast::clamp((_3909 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _4225 = mix(_3909, 0.119999997317790985107421875, 0.7799999713897705078125 * _4216);
            float _9387;
            float3 _9397;
            if (((_3708.y > 0.85000002384185791015625) && (_4191 > 0.449999988079071044921875)) && (_3903 < 1.0))
            {
                float2 _4238 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _4384 = floor(_4238);
                float2 _4386 = fract(_4238);
                float2 _4372 = (_4386 * _4386) * (float2(3.0) - (_4386 * 2.0));
                float3 _4425 = fract(_4384.xyx * 0.103100001811981201171875);
                float3 _4419 = _4425 + float3(dot(_4425, _4425.yzx + float3(33.3300018310546875)));
                float3 _4450 = fract((_4384 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _4444 = _4450 + float3(dot(_4450, _4450.yzx + float3(33.3300018310546875)));
                float3 _4475 = fract((_4384 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _4469 = _4475 + float3(dot(_4475, _4475.yzx + float3(33.3300018310546875)));
                float3 _4500 = fract((_4384 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _4494 = _4500 + float3(dot(_4500, _4500.yzx + float3(33.3300018310546875)));
                float2 _4245 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _4533 = floor(_4245);
                float2 _4535 = fract(_4245);
                float2 _4521 = (_4535 * _4535) * (float2(3.0) - (_4535 * 2.0));
                float3 _4574 = fract(_4533.xyx * 0.103100001811981201171875);
                float3 _4568 = _4574 + float3(dot(_4574, _4574.yzx + float3(33.3300018310546875)));
                float3 _4599 = fract((_4533 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _4593 = _4599 + float3(dot(_4599, _4599.yzx + float3(33.3300018310546875)));
                float3 _4624 = fract((_4533 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _4618 = _4624 + float3(dot(_4624, _4624.yzx + float3(33.3300018310546875)));
                float3 _4649 = fract((_4533 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _4643 = _4649 + float3(dot(_4649, _4649.yzx + float3(33.3300018310546875)));
                float _4248 = (0.7200000286102294921875 * mix(mix(fract((_4419.x + _4419.y) * _4419.z), fract((_4444.x + _4444.y) * _4444.z), _4372.x), mix(fract((_4469.x + _4469.y) * _4469.z), fract((_4494.x + _4494.y) * _4494.z), _4372.x), _4372.y)) + (0.2800000011920928955078125 * mix(mix(fract((_4568.x + _4568.y) * _4568.z), fract((_4593.x + _4593.y) * _4593.z), _4521.x), mix(fract((_4618.x + _4618.y) * _4618.z), fract((_4643.x + _4643.y) * _4643.z), _4521.x), _4521.y));
                float _4263 = ((1.0 - _3903) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _3708.y)) * smoothstep(_4248, _4248 + 0.12999999523162841796875, (_4191 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _9388;
                float3 _9398;
                if (_4263 > 0.0)
                {
                    float2 _9366;
                    do
                    {
                        float _4695 = _309.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_3759), length(_3762))));
                        if (_4695 <= 0.0)
                        {
                            _9366 = float2(0.0);
                            break;
                        }
                        float2 _4704 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _4673 = fast::clamp(float4(_309.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _4842 = fract(floor(_4704).xyx * 0.103100001811981201171875);
                        float3 _4836 = _4842 + float3(dot(_4842, _4842.yzx + float3(33.3300018310546875)));
                        float _4860 = fract((_4836.x + _4836.y) * _4836.z);
                        float2 _4799 = (fract(_4704) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4860) - float2(0.5)) * 0.180000007152557373046875);
                        float _4801 = length(_4799);
                        float _4805 = fract((_309.sun_color.w * 1.5499999523162841796875) + _4860);
                        float _4809 = _4801 - (0.310000002384185791015625 * _4805);
                        float _4814 = fast::clamp(1.0 - (abs(_4809) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _4835 = _4799 * (((_4673.x * (((smoothstep(0.0, 0.07999999821186065673828125, _4805) * (1.0 - _4805)) * _4814) * _4814)) * sin(_4809 * 84.0)) / fast::max(_4801, 0.001000000047497451305389404296875));
                        float2 _9363;
                        if (_4673.y > 0.0)
                        {
                            float2 _4724 = (_4704 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _4931 = fract(floor(_4724).xyx * 0.103100001811981201171875);
                            float3 _4925 = _4931 + float3(dot(_4931, _4931.yzx + float3(33.3300018310546875)));
                            float _4949 = fract((_4925.x + _4925.y) * _4925.z);
                            float2 _4888 = (fract(_4724) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4949) - float2(0.5)) * 0.180000007152557373046875);
                            float _4890 = length(_4888);
                            float _4894 = fract(((_309.sun_color.w * 1.4414999485015869140625) + 0.25) + _4949);
                            float _4898 = _4890 - (0.310000002384185791015625 * _4894);
                            float _4903 = fast::clamp(1.0 - (abs(_4898) * 10.5263156890869140625), 0.0, 1.0);
                            _9363 = _4835 + (_4888 * (((_4673.y * (((smoothstep(0.0, 0.07999999821186065673828125, _4894) * (1.0 - _4894)) * _4903) * _4903)) * sin(_4898 * 84.0)) / fast::max(_4890, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9363 = _4835;
                        }
                        float2 _9364;
                        if (_4673.z > 0.0)
                        {
                            float2 _4740 = (_4704 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _5020 = fract(floor(_4740).xyx * 0.103100001811981201171875);
                            float3 _5014 = _5020 + float3(dot(_5020, _5020.yzx + float3(33.3300018310546875)));
                            float _5038 = fract((_5014.x + _5014.y) * _5014.z);
                            float2 _4977 = (fract(_4740) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5038) - float2(0.5)) * 0.180000007152557373046875);
                            float _4979 = length(_4977);
                            float _4983 = fract(((_309.sun_color.w * 1.65850007534027099609375) + 0.5) + _5038);
                            float _4987 = _4979 - (0.310000002384185791015625 * _4983);
                            float _4992 = fast::clamp(1.0 - (abs(_4987) * 10.5263156890869140625), 0.0, 1.0);
                            _9364 = _9363 + (_4977 * (((_4673.z * (((smoothstep(0.0, 0.07999999821186065673828125, _4983) * (1.0 - _4983)) * _4992) * _4992)) * sin(_4987 * 84.0)) / fast::max(_4979, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9364 = _9363;
                        }
                        float2 _9365;
                        if (_4673.w > 0.0)
                        {
                            float2 _4756 = (_4704 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _5109 = fract(floor(_4756).xyx * 0.103100001811981201171875);
                            float3 _5103 = _5109 + float3(dot(_5109, _5109.yzx + float3(33.3300018310546875)));
                            float _5127 = fract((_5103.x + _5103.y) * _5103.z);
                            float2 _5066 = (fract(_4756) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5127) - float2(0.5)) * 0.180000007152557373046875);
                            float _5068 = length(_5066);
                            float _5072 = fract(((_309.sun_color.w * 1.3329999446868896484375) + 0.75) + _5127);
                            float _5076 = _5068 - (0.310000002384185791015625 * _5072);
                            float _5081 = fast::clamp(1.0 - (abs(_5076) * 10.5263156890869140625), 0.0, 1.0);
                            _9365 = _9364 + (_5066 * (((_4673.w * (((smoothstep(0.0, 0.07999999821186065673828125, _5072) * (1.0 - _5072)) * _5081) * _5081)) * sin(_5076 * 84.0)) / fast::max(_5068, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9365 = _9364;
                        }
                        _9366 = _9365 * (0.3400000035762786865234375 * _4695);
                        break;
                    } while(false);
                    float2 _4173 = _9366;
                    _9398 = fast::normalize(mix(_9362, fast::normalize(float3(_4173.x, 1.0, _4173.y)), float3(_4263)));
                    _9388 = mix(_4225, 0.064999997615814208984375 + (0.07500000298023223876953125 * _309.weather.y), _4263);
                }
                else
                {
                    _9398 = _9362;
                    _9388 = _4225;
                }
                _9397 = _9398;
                _9387 = _9388;
            }
            else
            {
                _9397 = _9362;
                _9387 = _4225;
            }
            _9396 = _9397;
            _9386 = _9387;
            _9379 = _3679.xyz * (1.0 - (0.800000011920928955078125 * _4216));
        }
        else
        {
            _9396 = _9362;
            _9386 = _3909;
            _9379 = _3679.xyz;
        }
        float3 _9402;
        float _9403;
        float _9404;
        float3 _9405;
        if ((_309.weather.z > 0.0) && (_3708.y >= 0.0))
        {
            float2 _4312 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _4314 = _4312 * 1.60000002384185791015625;
            float2 _5142 = floor(_4314);
            float2 _5144 = fract(_4314);
            float2 _5130 = (_5144 * _5144) * (float2(3.0) - (_5144 * 2.0));
            float3 _5183 = fract(_5142.xyx * 0.103100001811981201171875);
            float3 _5177 = _5183 + float3(dot(_5183, _5183.yzx + float3(33.3300018310546875)));
            float3 _5208 = fract((_5142 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _5202 = _5208 + float3(dot(_5208, _5208.yzx + float3(33.3300018310546875)));
            float3 _5233 = fract((_5142 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _5227 = _5233 + float3(dot(_5233, _5233.yzx + float3(33.3300018310546875)));
            float3 _5258 = fract((_5142 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _5252 = _5258 + float3(dot(_5258, _5258.yzx + float3(33.3300018310546875)));
            float2 _4318 = _4312 * 7.5;
            float2 _5291 = floor(_4318);
            float2 _5293 = fract(_4318);
            float2 _5279 = (_5293 * _5293) * (float2(3.0) - (_5293 * 2.0));
            float3 _5332 = fract(_5291.xyx * 0.103100001811981201171875);
            float3 _5326 = _5332 + float3(dot(_5332, _5332.yzx + float3(33.3300018310546875)));
            float3 _5357 = fract((_5291 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _5351 = _5357 + float3(dot(_5357, _5357.yzx + float3(33.3300018310546875)));
            float3 _5382 = fract((_5291 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _5376 = _5382 + float3(dot(_5382, _5382.yzx + float3(33.3300018310546875)));
            float3 _5407 = fract((_5291 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _5401 = _5407 + float3(dot(_5407, _5407.yzx + float3(33.3300018310546875)));
            float _4326 = ((0.7200000286102294921875 * mix(mix(fract((_5177.x + _5177.y) * _5177.z), fract((_5202.x + _5202.y) * _5202.z), _5130.x), mix(fract((_5227.x + _5227.y) * _5227.z), fract((_5252.x + _5252.y) * _5252.z), _5130.x), _5130.y)) + (0.2800000011920928955078125 * mix(mix(fract((_5326.x + _5326.y) * _5326.z), fract((_5351.x + _5351.y) * _5351.z), _5279.x), mix(fract((_5376.x + _5376.y) * _5376.z), fract((_5401.x + _5401.y) * _5401.z), _5279.x), _5279.y))) - 0.5;
            float _4328 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _309.weather.z) + (_4326 * 0.2700000107288360595703125);
            float _4341 = smoothstep(_4328 - 0.10999999940395355224609375, _4328 + 0.10999999940395355224609375, dot(_9361, fast::normalize(float3(_309.hemi_sky.w, 1.0, _309.hemi_ground.w)))) * fast::clamp(_309.weather.z * 4.0, 0.0, 1.0);
            _9405 = fast::normalize(mix(_9396, _9361, float3(0.699999988079071044921875 * _4341)));
            _9404 = _3903 * (1.0 - _4341);
            _9403 = mix(_9386, 0.4600000083446502685546875, _4341);
            _9402 = mix(_9379, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_4341));
        }
        else
        {
            _9405 = _9396;
            _9404 = _3903;
            _9403 = _9386;
            _9402 = _9379;
        }
        _3679.x = _9402.x;
        _3679.y = _9402.y;
        _3679.z = _9402.z;
        _9422 = _9405;
        _9416 = _9403;
        _9415 = _9404;
    }
    else
    {
        _9422 = _9362;
        _9416 = _3909;
        _9415 = _3903;
    }
    float _9426;
    if (((_2871.alpha_mode == 0u) && (_2871.shading_mode != 0u)) && (_2871.ext_pbr.w <= 0.0))
    {
        float3 _3717 = _9361;
        float3 _9417;
        float _9418;
        do
        {
            if ((_309.art_moss_amount.w <= 0.0) || (_9415 >= 1.0))
            {
                _9418 = _9416;
                _9417 = _3679.xyz;
                break;
            }
            float _5445 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _3717.y);
            if (_5445 <= 0.0)
            {
                _9418 = _9416;
                _9417 = _3679.xyz;
                break;
            }
            float2 _5457 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
            float2 _5499 = floor(_5457);
            float2 _5501 = fract(_5457);
            float2 _5487 = (_5501 * _5501) * (float2(3.0) - (_5501 * 2.0));
            float3 _5540 = fract(_5499.xyx * 0.103100001811981201171875);
            float3 _5534 = _5540 + float3(dot(_5540, _5540.yzx + float3(33.3300018310546875)));
            float3 _5565 = fract((_5499 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _5559 = _5565 + float3(dot(_5565, _5565.yzx + float3(33.3300018310546875)));
            float3 _5590 = fract((_5499 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _5584 = _5590 + float3(dot(_5590, _5590.yzx + float3(33.3300018310546875)));
            float3 _5615 = fract((_5499 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _5609 = _5615 + float3(dot(_5615, _5615.yzx + float3(33.3300018310546875)));
            float _5470 = fast::clamp(((_309.art_moss_amount.w * _5445) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_5534.x + _5534.y) * _5534.z), fract((_5559.x + _5559.y) * _5559.z), _5487.x), mix(fract((_5584.x + _5584.y) * _5584.z), fract((_5609.x + _5609.y) * _5609.z), _5487.x), _5487.y)))) * (1.0 - fast::clamp(_9415, 0.0, 1.0)), 0.0, 1.0);
            _9418 = mix(_9416, fast::max(_9416, 0.7799999713897705078125), _5470);
            _9417 = mix(_3679.xyz, _309.art_moss_amount.xyz, float3(_5470 * 0.7200000286102294921875));
            break;
        } while(false);
        _3679.x = _9417.x;
        _3679.y = _9417.y;
        _3679.z = _9417.z;
        _9426 = _9418;
    }
    else
    {
        _9426 = _9416;
    }
    bool _3991 = _2871.shading_mode == 3u;
    float3 _3726 = _3679.xyz;
    float4 _9643;
    do
    {
        int _5722 = int(_2871.style_art.x);
        float3 _9462;
        do
        {
            if (_5722 == 9)
            {
                float3 _5997 = cross(_3759, _3762);
                float3 _6027 = _5997 * rsqrt(fast::max(dot(_5997, _5997), 1.000000016862383526387164645044e-16));
                _9462 = select(_6027, -_6027, bool3(dot(_6027, _9361) < 0.0));
                break;
            }
            float3 _6015 = mix(_9361, _9422, float3((_5722 == 8) ? 0.3400000035762786865234375 : 0.12999999523162841796875));
            _9462 = _6015 * rsqrt(fast::max(dot(_6015, _6015), 1.000000016862383526387164645044e-16));
            break;
        } while(false);
        float3 _5733 = _309.camera_pos.xyz - in.v_world_pos;
        float3 _5744 = select(_5733 * rsqrt(fast::max(dot(_5733, _5733), 1.000000016862383526387164645044e-16)), -_324.forward_falloff.xyz, bool3(_2871.style_art.w > 0.5));
        if (_2871.shading_mode == 0u)
        {
            float3 _5749 = _3679.xyz + _3790;
            float3 _5646 = _5733;
            float3 _9642;
            do
            {
                float _6070 = fast::clamp(_309.art_haze_amount.w, 0.0, 1.0);
                if (_6070 > 0.0)
                {
                    float _6076 = fast::max(_324.forward_falloff.w, 0.0);
                    float _6082 = fast::clamp((-_5646.y) * _6076, -40.0, 40.0);
                    float _6147 = fast::clamp(dot(-_5744, _309.sun_dir_and_intensity.xyz), 0.0, 1.0);
                    float _6150 = _6147 * _6147;
                    float _6153 = _6150 * _6150;
                    _9642 = mix((mix(select(_309.art_haze_amount.xyz, _309.fog_color_density.xyz, bool3((_309.flags & 1u) != 0u)), _309.art_haze_amount.xyz, float3(_6070)) + (((_309.sun_color.xyz * fast::min(fast::max(_309.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_6153 * _6153))) * 1.0, _5749, float3(exp(-fast::clamp((((((((_309.flags & 1u) != 0u) ? fast::max(_309.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _6070))) + (_6070 * 0.02199999988079071044921875)) * exp(fast::clamp((_324.right_base.w - _309.camera_pos.y) * _6076, -40.0, 40.0))) * length(_5733)) * ((abs(_6082) < 0.001000000047497451305389404296875) ? (1.0 - (_6082 * 0.5)) : ((1.0 - exp(-_6082)) / _6082)), 0.0, 60.0))));
                    break;
                }
                float3 _9641;
                if (((_309.flags & 1u) != 0u) && (_309.fog_color_density.w > 0.0))
                {
                    float _6197 = fast::max(_324.forward_falloff.w, 0.0);
                    float _6203 = fast::clamp((-_5646.y) * _6197, -40.0, 40.0);
                    _9641 = mix((_309.fog_color_density.xyz + (((_309.sun_color.xyz * _309.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_5744, _309.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _5749, float3(exp(((-(_309.fog_color_density.w * exp(fast::clamp((_324.right_base.w - _309.camera_pos.y) * _6197, -40.0, 40.0)))) * length(_5733)) * ((abs(_6203) < 0.001000000047497451305389404296875) ? (1.0 - (_6203 * 0.5)) : ((1.0 - exp(-_6203)) / _6203)))));
                }
                else
                {
                    _9641 = _5749;
                }
                _9642 = _9641;
                break;
            } while(false);
            _9643 = float4(_9642, 1.0);
            break;
        }
        float _9525;
        if ((_309.flags & 4u) != 0u)
        {
            _9525 = _3915 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _309.inv_screen), level(0.0)).w, fast::clamp(_309.ao_strength, 0.0, 1.0));
        }
        else
        {
            _9525 = _3915;
        }
        float _6272 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _9514;
        do
        {
            float _6316 = dot(in.v_world_pos - _309.camera_pos.xyz, _324.forward_falloff.xyz);
            if (_6316 >= _324.splits.w)
            {
                _9514 = 1.0;
                break;
            }
            int _6337 = (_6316 > _324.splits.z) ? 3 : ((_6316 > _324.splits.y) ? 2 : int(_6316 > _324.splits.x));
            float4x4 _6288 = transpose(_324.cascade_vp[_6337]);
            float _9482;
            do
            {
                float _6434 = (_6337 < 0) ? _309.shadow_texel_bias.z : _309.shadow_texel_bias.x;
                float _9464;
                if (_6337 < 0)
                {
                    float _6446 = fast::max(_309.lamp_dir_outer[_309.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _9464 = (((fast::max(0.0, (_324.cascade_vp[_6337] * float4(in.v_world_pos, 1.0)).w) * _6434) * 2.0) * sqrt(fast::clamp(1.0 - (_6446 * _6446), 0.0, 1.0))) / _6446;
                }
                else
                {
                    _9464 = _324.world_texel[max(0, _6337)];
                }
                float4 _6493 = _324.cascade_vp[_6337] * float4(in.v_world_pos + (_9361 * ((_9464 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9361, _309.sun_dir_and_intensity.xyz) * dot(_9361, _309.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _6396 = _6493;
                if (_6396.w <= 0.0)
                {
                    _9482 = 1.0;
                    break;
                }
                float3 _6504 = _6493.xyz / float3(_6396.w);
                float3 _6397 = _6504;
                float2 _6509 = (_6504.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_6509 < float2(0.0)) || any(_6509 > float2(1.0))) || (_6397.z < 0.0)) || (_6397.z > 1.0))
                {
                    _9482 = 1.0;
                    break;
                }
                float4 _6533 = _324.cascade_vp[_6337] * float4(_3759, 0.0);
                float4 _6399 = _6533;
                float4 _6540 = _324.cascade_vp[_6337] * float4(_3762, 0.0);
                float4 _6400 = _6540;
                float3 _6401 = (_6533.xyz - (_6504 * _6399.w)) * float3(0.5, -0.5, 1.0);
                float3 _6402 = (_6540.xyz - (_6504 * _6400.w)) * float3(0.5, -0.5, 1.0);
                float _6567 = (_6401.x * _6402.y) - (_6401.y * _6402.x);
                float2 _6599 = select(fast::clamp(float2((_6401.z * _6402.y) - (_6401.y * _6402.z), (_6401.x * _6402.z) - (_6401.z * _6402.x)) / float2(_6567), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6567) < 9.9999999600419720025001879548654e-13));
                float _6616 = (_6397.z - ((_6337 < 0) ? _309.shadow_texel_bias.w : _309.shadow_texel_bias.y)) - dot(abs(_6599), float2(_6434) * 0.550000011920928955078125);
                float _9471;
                if ((_324.up_pcss.w > 0.0) && (_6337 <= 0))
                {
                    float _9466;
                    float _9467;
                    _9467 = 0.0;
                    _9466 = 0.0;
                    float _9644;
                    float _9645;
                    for (int _9465 = 0; _9465 < 16; _9467 = _9645, _9466 = _9644, _9465++)
                    {
                        float _6745 = (float(_9465) * 2.3999631404876708984375) + _6272;
                        float2 _6634 = (float2(cos(_6745), sin(_6745)) * sqrt((float(_9465) + 0.5) * 0.0625)) * (6.0 * _6434);
                        float2 _6637 = _6509 + _6634;
                        float _9477;
                        do
                        {
                            if (_6337 < 0)
                            {
                                _9477 = spot_depth.sample(spot_samp, _6637, level(0.0)).x;
                                break;
                            }
                            float3 _6780 = float3(_6637, float(_6337));
                            _9477 = sun_depth.sample(sun_samp, _6780.xy, uint(rint(_6780.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_9477 < (_6616 + dot(_6599, _6634)))
                        {
                            _9645 = _9467 + ((_6337 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9477 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _309.lamp_pos_radius[min(5u, _309.shadow_lamp)].w)))))) : _9477);
                            _9644 = _9466 + 1.0;
                        }
                        else
                        {
                            _9645 = _9467;
                            _9644 = _9466;
                        }
                    }
                    float _9472;
                    if (_9466 > 0.0)
                    {
                        float _6679 = _9467 / _9466;
                        _9472 = fast::clamp(0.800000011920928955078125 + (((_6337 < 0) ? ((_6396.w - _6679) / fast::max(_6679, 0.1500000059604644775390625)) : ((_6397.z - _6679) / length(_6288[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _9472 = 1.7000000476837158203125;
                    }
                    _9471 = _9472;
                }
                else
                {
                    _9471 = 1.7000000476837158203125;
                }
                float _9469;
                _9469 = 0.0;
                float _6729;
                for (int _9468 = 0; _9468 < 16; _9469 = _6729, _9468++)
                {
                    float _6792 = (float(_9468) * 2.3999631404876708984375) + _6272;
                    float2 _6716 = (float2(cos(_6792), sin(_6792)) * sqrt((float(_9468) + 0.5) * 0.0625)) * (_6434 * _9471);
                    float2 _6724 = _6509 + _6716;
                    float _9474;
                    do
                    {
                        if (_6337 < 0)
                        {
                            _9474 = spot_depth.sample(spot_samp, _6724, level(0.0)).x;
                            break;
                        }
                        float3 _6827 = float3(_6724, float(_6337));
                        _9474 = sun_depth.sample(sun_samp, _6827.xy, uint(rint(_6827.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _6729 = _9469 + step(_6616 + dot(_6599, _6716), _9474);
                }
                _9482 = _9469 * 0.0625;
                break;
            } while(false);
            float _6360 = smoothstep(_324.splits[_6337] * 0.89999997615814208984375, _324.splits[_6337], _6316);
            float _9513;
            if (_6360 > 0.0)
            {
                float _9512;
                if (_6337 < 3)
                {
                    int _6368 = _6337 + 1;
                    int _6370 = _6337 + 1;
                    float4x4 _6298 = transpose(_324.cascade_vp[_6370]);
                    float _9501;
                    do
                    {
                        float _6877 = (_6368 < 0) ? _309.shadow_texel_bias.z : _309.shadow_texel_bias.x;
                        float _9483;
                        if (_6368 < 0)
                        {
                            float _6889 = fast::max(_309.lamp_dir_outer[_309.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _9483 = (((fast::max(0.0, (_324.cascade_vp[_6370] * float4(in.v_world_pos, 1.0)).w) * _6877) * 2.0) * sqrt(fast::clamp(1.0 - (_6889 * _6889), 0.0, 1.0))) / _6889;
                        }
                        else
                        {
                            _9483 = _324.world_texel[max(0, _6368)];
                        }
                        float4 _6936 = _324.cascade_vp[_6370] * float4(in.v_world_pos + (_9361 * ((_9483 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9361, _309.sun_dir_and_intensity.xyz) * dot(_9361, _309.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _6839 = _6936;
                        if (_6839.w <= 0.0)
                        {
                            _9501 = 1.0;
                            break;
                        }
                        float3 _6947 = _6936.xyz / float3(_6839.w);
                        float3 _6840 = _6947;
                        float2 _6952 = (_6947.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_6952 < float2(0.0)) || any(_6952 > float2(1.0))) || (_6840.z < 0.0)) || (_6840.z > 1.0))
                        {
                            _9501 = 1.0;
                            break;
                        }
                        float4 _6976 = _324.cascade_vp[_6370] * float4(_3759, 0.0);
                        float4 _6842 = _6976;
                        float4 _6983 = _324.cascade_vp[_6370] * float4(_3762, 0.0);
                        float4 _6843 = _6983;
                        float3 _6844 = (_6976.xyz - (_6947 * _6842.w)) * float3(0.5, -0.5, 1.0);
                        float3 _6845 = (_6983.xyz - (_6947 * _6843.w)) * float3(0.5, -0.5, 1.0);
                        float _7010 = (_6844.x * _6845.y) - (_6844.y * _6845.x);
                        float2 _7042 = select(fast::clamp(float2((_6844.z * _6845.y) - (_6844.y * _6845.z), (_6844.x * _6845.z) - (_6844.z * _6845.x)) / float2(_7010), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7010) < 9.9999999600419720025001879548654e-13));
                        float _7059 = (_6840.z - ((_6368 < 0) ? _309.shadow_texel_bias.w : _309.shadow_texel_bias.y)) - dot(abs(_7042), float2(_6877) * 0.550000011920928955078125);
                        float _9490;
                        if ((_324.up_pcss.w > 0.0) && (_6368 <= 0))
                        {
                            float _9485;
                            float _9486;
                            _9486 = 0.0;
                            _9485 = 0.0;
                            float _9649;
                            float _9650;
                            for (int _9484 = 0; _9484 < 16; _9486 = _9650, _9485 = _9649, _9484++)
                            {
                                float _7188 = (float(_9484) * 2.3999631404876708984375) + _6272;
                                float2 _7077 = (float2(cos(_7188), sin(_7188)) * sqrt((float(_9484) + 0.5) * 0.0625)) * (6.0 * _6877);
                                float2 _7080 = _6952 + _7077;
                                float _9496;
                                do
                                {
                                    if (_6368 < 0)
                                    {
                                        _9496 = spot_depth.sample(spot_samp, _7080, level(0.0)).x;
                                        break;
                                    }
                                    float3 _7223 = float3(_7080, float(_6368));
                                    _9496 = sun_depth.sample(sun_samp, _7223.xy, uint(rint(_7223.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_9496 < (_7059 + dot(_7042, _7077)))
                                {
                                    _9650 = _9486 + ((_6368 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9496 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _309.lamp_pos_radius[min(5u, _309.shadow_lamp)].w)))))) : _9496);
                                    _9649 = _9485 + 1.0;
                                }
                                else
                                {
                                    _9650 = _9486;
                                    _9649 = _9485;
                                }
                            }
                            float _9491;
                            if (_9485 > 0.0)
                            {
                                float _7122 = _9486 / _9485;
                                _9491 = fast::clamp(0.800000011920928955078125 + (((_6368 < 0) ? ((_6839.w - _7122) / fast::max(_7122, 0.1500000059604644775390625)) : ((_6840.z - _7122) / length(_6298[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _9491 = 1.7000000476837158203125;
                            }
                            _9490 = _9491;
                        }
                        else
                        {
                            _9490 = 1.7000000476837158203125;
                        }
                        float _9488;
                        _9488 = 0.0;
                        float _7172;
                        for (int _9487 = 0; _9487 < 16; _9488 = _7172, _9487++)
                        {
                            float _7235 = (float(_9487) * 2.3999631404876708984375) + _6272;
                            float2 _7159 = (float2(cos(_7235), sin(_7235)) * sqrt((float(_9487) + 0.5) * 0.0625)) * (_6877 * _9490);
                            float2 _7167 = _6952 + _7159;
                            float _9493;
                            do
                            {
                                if (_6368 < 0)
                                {
                                    _9493 = spot_depth.sample(spot_samp, _7167, level(0.0)).x;
                                    break;
                                }
                                float3 _7270 = float3(_7167, float(_6368));
                                _9493 = sun_depth.sample(sun_samp, _7270.xy, uint(rint(_7270.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _7172 = _9488 + step(_7059 + dot(_7042, _7159), _9493);
                        }
                        _9501 = _9488 * 0.0625;
                        break;
                    } while(false);
                    _9512 = _9501;
                }
                else
                {
                    _9512 = 1.0;
                }
                _9513 = mix(_9482, _9512, _6360);
            }
            else
            {
                _9513 = _9482;
            }
            _9514 = _9513;
            break;
        } while(false);
        float _5797 = ((_309.flags & 2u) != 0u) ? _9514 : 1.0;
        float _9552;
        if ((_309.flags & 32u) != 0u)
        {
            _9552 = _5797 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _309.inv_screen), level(0.0)).x;
        }
        else
        {
            _9552 = _5797;
        }
        float3 _9561;
        if ((_309.flags & 8u) != 0u)
        {
            float3 _9562;
            _9562 = float3(0.0);
            float3 _5856;
            for (uint _9515 = 0u; _9515 < min(6u, _309.lamp_count); _9562 = _5856, _9515++)
            {
                float3 _7301 = _309.lamp_pos_radius[_9515].xyz - in.v_world_pos;
                float _7305 = fast::max(dot(_7301, _7301), 9.9999999747524270787835121154785e-07);
                float3 _7309 = _7301 * rsqrt(_7305);
                float _7318 = _7305 / fast::max(_309.lamp_pos_radius[_9515].w * _309.lamp_pos_radius[_9515].w, 9.9999999747524270787835121154785e-07);
                float _7323 = fast::clamp(1.0 - (_7318 * _7318), 0.0, 1.0);
                float _7329 = (_7323 * _7323) / fast::max(_7305, 0.00999999977648258209228515625);
                float _9614;
                if (_309.lamp_inner_spot[_9515].y > 0.5)
                {
                    float _7355 = _7329 * smoothstep(_309.lamp_dir_outer[_9515].w, fast::max(_309.lamp_dir_outer[_9515].w + 9.9999997473787516355514526367188e-06, _309.lamp_inner_spot[_9515].x), dot(-_7309, _309.lamp_dir_outer[_9515].xyz));
                    float _9615;
                    if (_9515 == _309.shadow_lamp)
                    {
                        float _9604;
                        do
                        {
                            float _7445 = fast::max(_309.lamp_dir_outer[_309.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _7492 = _309.spot_light_vp * float4(in.v_world_pos + (_9361 * ((((((fast::max(0.0, (_309.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _309.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_7445 * _7445), 0.0, 1.0))) / _7445) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9361, _7309) * dot(_9361, _7309)), 0.0, 1.0)))), 1.0);
                            float4 _7395 = _7492;
                            if (_7395.w <= 0.0)
                            {
                                _9604 = 1.0;
                                break;
                            }
                            float3 _7503 = _7492.xyz / float3(_7395.w);
                            float3 _7396 = _7503;
                            float2 _7508 = (_7503.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_7508 < float2(0.0)) || any(_7508 > float2(1.0))) || (_7396.z < 0.0)) || (_7396.z > 1.0))
                            {
                                _9604 = 1.0;
                                break;
                            }
                            float4 _7532 = _309.spot_light_vp * float4(_3759, 0.0);
                            float4 _7398 = _7532;
                            float4 _7539 = _309.spot_light_vp * float4(_3762, 0.0);
                            float4 _7399 = _7539;
                            float3 _7400 = (_7532.xyz - (_7503 * _7398.w)) * float3(0.5, -0.5, 1.0);
                            float3 _7401 = (_7539.xyz - (_7503 * _7399.w)) * float3(0.5, -0.5, 1.0);
                            float _7566 = (_7400.x * _7401.y) - (_7400.y * _7401.x);
                            float2 _7598 = select(fast::clamp(float2((_7400.z * _7401.y) - (_7400.y * _7401.z), (_7400.x * _7401.z) - (_7400.z * _7401.x)) / float2(_7566), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7566) < 9.9999999600419720025001879548654e-13));
                            float _7615 = (_7396.z - _309.shadow_texel_bias.w) - dot(abs(_7598), float2(_309.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _9593;
                            if (_324.up_pcss.w > 0.0)
                            {
                                float _9588;
                                float _9589;
                                _9589 = 0.0;
                                _9588 = 0.0;
                                float _9678;
                                float _9679;
                                for (int _9587 = 0; _9587 < 16; _9589 = _9679, _9588 = _9678, _9587++)
                                {
                                    float _7769;
                                    float _7744 = (float(_9587) * 2.3999631404876708984375) + _6272;
                                    float2 _7633 = (float2(cos(_7744), sin(_7744)) * sqrt((float(_9587) + 0.5) * 0.0625)) * (6.0 * _309.shadow_texel_bias.z);
                                    do
                                    {
                                        _7769 = spot_depth.sample(spot_samp, (_7508 + _7633), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_7769 < (_7615 + dot(_7598, _7633)))
                                    {
                                        _9679 = _9589 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7769 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _309.lamp_pos_radius[min(5u, _309.shadow_lamp)].w))))));
                                        _9678 = _9588 + 1.0;
                                    }
                                    else
                                    {
                                        _9679 = _9589;
                                        _9678 = _9588;
                                    }
                                }
                                float _9594;
                                if (_9588 > 0.0)
                                {
                                    float _7678 = _9589 / _9588;
                                    _9594 = fast::clamp(0.800000011920928955078125 + (((_7395.w - _7678) / fast::max(_7678, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _9594 = 1.7000000476837158203125;
                                }
                                _9593 = _9594;
                            }
                            else
                            {
                                _9593 = 1.7000000476837158203125;
                            }
                            float _9591;
                            _9591 = 0.0;
                            float _7728;
                            for (int _9590 = 0; _9590 < 16; _9591 = _7728, _9590++)
                            {
                                float _7816;
                                float _7791 = (float(_9590) * 2.3999631404876708984375) + _6272;
                                float2 _7715 = (float2(cos(_7791), sin(_7791)) * sqrt((float(_9590) + 0.5) * 0.0625)) * (_309.shadow_texel_bias.z * _9593);
                                do
                                {
                                    _7816 = spot_depth.sample(spot_samp, (_7508 + _7715), level(0.0)).x;
                                    break;
                                } while(false);
                                _7728 = _9591 + step(_7615 + dot(_7598, _7715), _7816);
                            }
                            _9604 = _9591 * 0.0625;
                            break;
                        } while(false);
                        _9615 = _7355 * _9604;
                    }
                    else
                    {
                        _9615 = _7355;
                    }
                    _9614 = _9615;
                }
                else
                {
                    _9614 = _7329;
                }
                float4 _7291 = _309.lamp_color_intensity[_9515];
                float3 _7293 = (_309.lamp_color_intensity[_9515].xyz * _7291.w) * _9614;
                float _9616;
                do
                {
                    if (_309.lamp_inner_spot[_9515].z <= 0.0)
                    {
                        _9616 = 1.0;
                        break;
                    }
                    _9616 = _309.lamp_inner_spot[_9515].z / fast::max(_309.lamp_inner_spot[_9515].z, fast::max(_7293.x, fast::max(_7293.y, _7293.z)));
                    break;
                } while(false);
                _5856 = _9562 + (((_309.lamp_color_intensity[_9515].xyz * _309.lamp_color_intensity[_9515].w) * (_9614 * _9616)) * fast::clamp(0.1500000059604644775390625 + dot(_9462, _7309), 0.0, 1.0));
            }
            _9561 = _9562;
        }
        else
        {
            _9561 = float3(0.0);
        }
        float3 _5865 = reflect(-_5744, _9462);
        float3 _5671 = _9462;
        float3 _7873 = mix(_309.hemi_ground.xyz, _309.hemi_sky.xyz, float3((_5671.y * 0.5) + 0.5));
        float3 _9516;
        do
        {
            if (_309.weather.w <= 0.0)
            {
                _9516 = _7873;
                break;
            }
            _9516 = mix(_7873, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_7873, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_309.weather.w));
            break;
        } while(false);
        float3 _5673 = _5865;
        float3 _7913 = mix(_309.hemi_ground.xyz, _309.hemi_sky.xyz, float3((_5673.y * 0.5) + 0.5));
        float3 _9517;
        do
        {
            if (_309.weather.w <= 0.0)
            {
                _9517 = _7913;
                break;
            }
            _9517 = mix(_7913, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_7913, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_309.weather.w));
            break;
        } while(false);
        float3 _9555;
        float3 _9557;
        if ((_309.flags & 16u) != 0u)
        {
            float3 _5674 = _9462;
            float3 _8029 = ((((_309.sh[0].xyz * 0.2820949852466583251953125) + ((((_309.sh[1].xyz * _5674.y) + (_309.sh[2].xyz * _5674.z)) + (_309.sh[3].xyz * _5674.x)) * 0.48860299587249755859375)) + (((((_309.sh[4].xyz * _5674.x) * _5674.y) + ((_309.sh[5].xyz * _5674.y) * _5674.z)) + ((_309.sh[7].xyz * _5674.x) * _5674.z)) * 1.09254801273345947265625)) + ((_309.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _5674.z) * _5674.z) - 1.0))) + ((_309.sh[8].xyz * 0.546274006366729736328125) * ((_5674.x * _5674.x) - (_5674.y * _5674.y)));
            float3 _8030 = fast::max(float3(0.0), _8029);
            float3 _9518;
            do
            {
                if (_309.weather.w <= 0.0)
                {
                    _9518 = _8030;
                    break;
                }
                _9518 = mix(_8030, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8030, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_309.weather.w));
                break;
            } while(false);
            _9557 = env_tex.sample(env_samp, _5865, level(_9426 * _309.max_lod)).xyz * _309.ibl_strength;
            _9555 = (_9518 * _309.ibl_strength) * float3(0.3183098733425140380859375);
        }
        else
        {
            _9557 = _9517;
            _9555 = _9516;
        }
        float4 _5676 = _2871.style_art;
        float3 _5678 = _9462;
        float4 _5688 = _9433;
        int _8122 = int(_5676.x);
        float _8128 = fast::max(0.0, _309.sun_dir_and_intensity.w);
        float3 _8139 = mix(float3(1.0), _309.sun_color.xyz, float3(0.670000016689300537109375)) * ((1.35000002384185791015625 * _8128) / (_8128 + 1.35000002384185791015625));
        float _8142 = dot(_9462, _309.sun_dir_and_intensity.xyz);
        float _8146 = fast::clamp(dot(_9462, _5744), 0.0, 1.0);
        float3 _8150 = _309.sun_dir_and_intensity.xyz + _5744;
        float _8153 = fast::clamp(dot(_9462, _8150 * rsqrt(fast::max(dot(_8150, _8150), 1.000000016862383526387164645044e-16))), 0.0, 1.0);
        float _8158 = fast::clamp(0.5 + (0.5 * _5678.y), 0.0, 1.0);
        float3 _8162 = fast::min(_9555, float3(1.2000000476837158203125)) * _3679.xyz;
        float3 _8164 = fast::max(float3(0.0), _3679.xyz);
        float3 _8066 = _8164;
        float3 _8169 = mix(float3(0.63999998569488525390625, 0.810000002384185791015625, 1.0), float3(1.0, 0.86000001430511474609375, 0.560000002384185791015625), float3(fast::clamp(_8142 + 0.119999997317790985107421875, 0.0, 1.0)));
        float3 _9564;
        if (_8122 == 1)
        {
            float _8179 = (_5688.y - 0.5) * 1.25;
            float _8187 = ((_9450 >= 0.0) ? _9450 : smoothstep(_8179 + 0.096999995410442352294921875, _8179 + 0.16299998760223388671875, _8142)) * smoothstep(0.329999983310699462890625, 0.689999997615814208984375, _9552);
            float _8218 = mix(0.986999988555908203125, 0.89999997615814208984375, _9426);
            _9564 = mix(((((mix((_8164 * float3(0.4000000059604644775390625, 0.36000001430511474609375, 0.569999992847442626953125)) + float3(0.01400000043213367462158203125, 0.01400000043213367462158203125, 0.03599999845027923583984375), _8164 * (float3(0.2800000011920928955078125, 0.2599999904632568359375, 0.310000002384185791015625) + _8139), float3(_8187)) + (_8162 * 0.119999997317790985107421875)) * mix(0.4600000083446502685546875, 1.0, _9525)) + ((float3(1.0, 0.319999992847442626953125, 0.1599999964237213134765625) * _8164) * ((0.300000011920928955078125 * _8187) * (1.0 - _8187)))) + (((((_8139 * (smoothstep(_8218 - 0.006000000052154064178466796875, _8218 + 0.006000000052154064178466796875, _8153) * (1.0 - (_9426 * 0.87999999523162841796875)))) * _5688.x) * (0.23999999463558197021484375 + (0.64999997615814208984375 * _9415))) + (((_8169 * smoothstep(0.624000012874603271484375, 0.696000039577484130859375, 1.0 - _8146)) * (0.23999999463558197021484375 + (0.1599999964237213134765625 * _8158))) * _5688.z)) * _8187)) + ((fast::min(_9557, float3(1.39999997615814208984375)) * (_9415 * 0.3400000035762786865234375)) * (float3(0.180000007152557373046875) + _8164)), float3(0.010999999940395355224609375, 0.006000000052154064178466796875, 0.02199999988079071044921875), float3(_5688.w));
        }
        else
        {
            float3 _9565;
            if (_8122 == 2)
            {
                float _8279 = ((_8142 * 0.5) + 0.5) * (0.439999997615814208984375 + (0.560000002384185791015625 * _9552));
                float _8548 = smoothstep(0.70500004291534423828125, 0.75499999523162841796875, _8279);
                _9565 = ((((_8164 * (float3(0.37000000476837158203125, 0.319999992847442626953125, 0.449999988079071044921875) + (_8139 * ((float3(0.4099999964237213134765625, 0.4799999892711639404296875, 0.4099999964237213134765625) * smoothstep(0.394999980926513671875, 0.444999992847442626953125, _8279)) + (float3(0.61000001430511474609375, 0.540000021457672119140625, 0.4000000059604644775390625) * _8548))))) + (_8162 * 0.119999997317790985107421875)) * (0.519999980926513671875 + (0.4799999892711639404296875 * _9525))) + float3(0.01600000075995922088623046875, 0.00999999977648258209228515625, 0.02300000004470348358154296875)) + (_8169 * (((_8548 * step(0.9700000286102294921875, _8153)) * (0.20999999344348907470703125 + (0.2599999904632568359375 * _9415))) * (1.0 - _9426)));
            }
            else
            {
                float3 _9566;
                if (_8122 == 3)
                {
                    _9566 = (mix((_8164 * float3(0.4900000095367431640625, 0.4900000095367431640625, 0.769999980926513671875)) + float3(0.0500000007450580596923828125, 0.0529999993741512298583984375, 0.112999998033046722412109375), (_8164 * (float3(0.4000000059604644775390625) + (_8139 * 0.980000019073486328125))) + float3(0.075999997556209564208984375, 0.067639999091625213623046875, 0.05471999943256378173828125), float3(smoothstep(0.097999997437000274658203125, 0.1419999897480010986328125, _8142) * smoothstep(0.430000007152557373046875, 0.670000016689300537109375, _9552))) * (0.839999973773956298828125 + (0.1599999964237213134765625 * _9525))) + (_8162 * 0.0500000007450580596923828125);
                }
                else
                {
                    float3 _9567;
                    if (_8122 == 8)
                    {
                        float3 _8109 = _309.sun_dir_and_intensity.xyz;
                        float3 _8588 = cross(select(float3(1.0, 0.0, 0.0), float3(0.0, 1.0, 0.0), bool3(abs(_8109.y) < 0.980000019073486328125)), _309.sun_dir_and_intensity.xyz);
                        float3 _8628 = _8588 * rsqrt(fast::max(dot(_8588, _8588), 1.000000016862383526387164645044e-16));
                        float2 _8598 = float2(dot(in.v_world_pos, _8628), dot(in.v_world_pos, cross(_309.sun_dir_and_intensity.xyz, _8628)));
                        float2 _8600 = float2(0.086000002920627593994140625, 0.032999999821186065673828125) * _5676.y;
                        float2 _8604 = (_8598 * 1.08000004291534423828125) + _8600;
                        float2 _8638 = floor(_8604);
                        float2 _8640 = fract(_8604);
                        float2 _8630 = (_8640 * _8640) * (float2(3.0) - (_8640 * 2.0));
                        float3 _8676 = fract(_8638.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8670 = _8676 + float3(dot(_8676, _8676.yzx + float3(33.3300018310546875)));
                        float3 _8701 = fract((_8638 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8695 = _8701 + float3(dot(_8701, _8701.yzx + float3(33.3300018310546875)));
                        float3 _8726 = fract((_8638 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8720 = _8726 + float3(dot(_8726, _8726.yzx + float3(33.3300018310546875)));
                        float3 _8751 = fract((_8638 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8745 = _8751 + float3(dot(_8751, _8751.yzx + float3(33.3300018310546875)));
                        float2 _8610 = (_8598 * 3.2000000476837158203125) - (_8600 * 1.39999997615814208984375);
                        float2 _8779 = floor(_8610);
                        float2 _8781 = fract(_8610);
                        float2 _8771 = (_8781 * _8781) * (float2(3.0) - (_8781 * 2.0));
                        float3 _8817 = fract(_8779.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8811 = _8817 + float3(dot(_8817, _8817.yzx + float3(33.3300018310546875)));
                        float3 _8842 = fract((_8779 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8836 = _8842 + float3(dot(_8842, _8842.yzx + float3(33.3300018310546875)));
                        float3 _8867 = fract((_8779 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8861 = _8867 + float3(dot(_8867, _8867.yzx + float3(33.3300018310546875)));
                        float3 _8892 = fract((_8779 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8886 = _8892 + float3(dot(_8892, _8892.yzx + float3(33.3300018310546875)));
                        float _8617 = smoothstep(0.2599999904632568359375, 0.62000000476837158203125, (0.680000007152557373046875 * mix(mix(fract((_8670.x + _8670.y) * _8670.z), fract((_8695.x + _8695.y) * _8695.z), _8630.x), mix(fract((_8720.x + _8720.y) * _8720.z), fract((_8745.x + _8745.y) * _8745.z), _8630.x), _8630.y)) + (0.319999992847442626953125 * mix(mix(fract((_8811.x + _8811.y) * _8811.z), fract((_8836.x + _8836.y) * _8836.z), _8771.x), mix(fract((_8861.x + _8861.y) * _8861.z), fract((_8886.x + _8886.y) * _8886.z), _8771.x), _8771.y)));
                        float3 _8112 = (powr(_8164, float3(0.86000001430511474609375)) * 0.949999988079071044921875) + float3(0.02500000037252902984619140625, 0.01600000075995922088623046875, 0.02199999988079071044921875);
                        _8112.z += (0.20999999344348907470703125 * fast::max(0.0, _8066.y - fast::max(_8066.x, _8066.z)));
                        _9567 = ((((_8112 * (mix(float3(0.3400000035762786865234375, 0.2199999988079071044921875, 0.319999992847442626953125), float3(0.37999999523162841796875, 0.550000011920928955078125, 0.61000001430511474609375), float3(_8158)) + (((_8139 * (0.14000000059604644775390625 + (1.41999995708465576171875 * fast::clamp((_8142 + 0.23000000417232513427734375) * 0.813008129596710205078125, 0.0, 1.0)))) * ((_5676.z > 0.5) ? (0.7400000095367431640625 + (0.2599999904632568359375 * _8617)) : 1.0)) * _9552))) + (_8162 * 0.1599999964237213134765625)) * mix(float3(0.3499999940395355224609375, 0.2800000011920928955078125, 0.449999988079071044921875), float3(1.0), float3(_9525 * _9525))) + (_8139 * ((powr(_8153, 26.0) * (0.054999999701976776123046875 + (0.100000001490116119384765625 * _9415))) * _9552))) + ((((_8169 * 0.0900000035762786865234375) * powr(1.0 - _8146, 3.0)) * _8158) * _9525);
                    }
                    else
                    {
                        _9567 = (((_8164 * (mix(float3(0.046999998390674591064453125, 0.05099999904632568359375, 0.092000000178813934326171875), float3(0.093000002205371856689453125, 0.20999999344348907470703125, 0.2599999904632568359375), float3(_8158)) + ((_8139 * (fast::clamp(_8142, 0.0, 1.0) * _9552)) * float3(0.949999988079071044921875, 0.730000019073486328125, 0.61000001430511474609375)))) + (_8162 * 0.119999997317790985107421875)) * _9525) + (((fast::min(_9557, float3(1.0)) * _9415) * _8164) * 0.319999992847442626953125);
                    }
                    _9566 = _9567;
                }
                _9565 = _9566;
            }
            _9564 = _9565;
        }
        float3 _8479 = fast::max(float3(0.0), _9564 + (((float3(0.0599999986588954925537109375) + _8164) * _9561) * 0.319999992847442626953125));
        float3 _9573;
        if (_3991)
        {
            float _5922 = dot(_9462, _309.sun_dir_and_intensity.xyz) * _9552;
            _9573 = _8479 * ((0.7599999904632568359375 + (0.180000007152557373046875 * smoothstep(0.054999999701976776123046875, 0.104999996721744537353515625, _5922))) + (0.14000000059604644775390625 * smoothstep(0.5950000286102294921875, 0.644999980926513671875, _5922)));
        }
        else
        {
            _9573 = _8479;
        }
        float3 _5700 = _9462;
        float3 _9579;
        do
        {
            float _8964 = (_3991 ? 0.180000007152557373046875 : 0.0) + _309.art_shadow_rim.w;
            if (_8964 <= 0.0)
            {
                _9579 = float3(0.0);
                break;
            }
            float _8974 = 1.0 - fast::clamp(dot(_9462, _5744), 0.0, 1.0);
            _9579 = _309.art_rim_foliage.xyz * ((((((_8964 * (_3991 ? smoothstep(0.579999983310699462890625, 0.7599999904632568359375, _8974) : ((_8974 * _8974) * _8974))) * (0.25 + (0.75 * fast::clamp((dot(_9462, _309.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_5700.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_309.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_9552, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_9525, 0.0, 1.0)));
            break;
        } while(false);
        float _5961 = (_2871.alpha_mode == 1u) ? 1.0 : smoothstep(0.039999999105930328369140625, 0.1599999964237213134765625, _3726.y - fast::max(_3726.x, _3726.z));
        float3 _9582;
        do
        {
            if ((_309.art_rim_foliage.w <= 0.0) || (_5961 <= 0.0))
            {
                _9582 = float3(0.0);
                break;
            }
            float _9053 = dot(_9462, _309.sun_dir_and_intensity.xyz);
            float _9066 = fast::clamp(dot(_5744, -_309.sun_dir_and_intensity.xyz), 0.0, 1.0);
            _9582 = ((fast::max(_3679.xyz, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_309.sun_color.xyz * fast::max(_309.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_309.art_rim_foliage.w * _5961) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_9053 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_9053, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_9066 * _9066) * sqrt(_9066))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_9552, 0.0, 1.0))) * 0.3183098733425140380859375);
            break;
        } while(false);
        float3 _5974 = fast::max(float3(0.0), (((_9573 * mix(_309.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(dot(_9462, _309.sun_dir_and_intensity.xyz) * 2.5, 0.0, 1.0) * fast::clamp(_9552, 0.0, 1.0)))) + _9579) + _9582) + _3790);
        float3 _5714 = _5733;
        float3 _9585;
        do
        {
            float _9129 = fast::clamp(_309.art_haze_amount.w, 0.0, 1.0);
            if (_9129 > 0.0)
            {
                float _9135 = fast::max(_324.forward_falloff.w, 0.0);
                float _9141 = fast::clamp((-_5714.y) * _9135, -40.0, 40.0);
                float _9206 = fast::clamp(dot(-_5744, _309.sun_dir_and_intensity.xyz), 0.0, 1.0);
                float _9209 = _9206 * _9206;
                float _9212 = _9209 * _9209;
                _9585 = mix((mix(select(_309.art_haze_amount.xyz, _309.fog_color_density.xyz, bool3((_309.flags & 1u) != 0u)), _309.art_haze_amount.xyz, float3(_9129)) + (((_309.sun_color.xyz * fast::min(fast::max(_309.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_9212 * _9212))) * 1.0, _5974, float3(exp(-fast::clamp((((((((_309.flags & 1u) != 0u) ? fast::max(_309.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _9129))) + (_9129 * 0.02199999988079071044921875)) * exp(fast::clamp((_324.right_base.w - _309.camera_pos.y) * _9135, -40.0, 40.0))) * length(_5733)) * ((abs(_9141) < 0.001000000047497451305389404296875) ? (1.0 - (_9141 * 0.5)) : ((1.0 - exp(-_9141)) / _9141)), 0.0, 60.0))));
                break;
            }
            float3 _9584;
            if (((_309.flags & 1u) != 0u) && (_309.fog_color_density.w > 0.0))
            {
                float _9256 = fast::max(_324.forward_falloff.w, 0.0);
                float _9262 = fast::clamp((-_5714.y) * _9256, -40.0, 40.0);
                _9584 = mix((_309.fog_color_density.xyz + (((_309.sun_color.xyz * _309.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_5744, _309.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _5974, float3(exp(((-(_309.fog_color_density.w * exp(fast::clamp((_324.right_base.w - _309.camera_pos.y) * _9256, -40.0, 40.0)))) * length(_5733)) * ((abs(_9262) < 0.001000000047497451305389404296875) ? (1.0 - (_9262 * 0.5)) : ((1.0 - exp(-_9262)) / _9262)))));
            }
            else
            {
                _9584 = _5974;
            }
            _9585 = _9584;
            break;
        } while(false);
        _9643 = float4(_9585, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _9643;
    return out;
}
