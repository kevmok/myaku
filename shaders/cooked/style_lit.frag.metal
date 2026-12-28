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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _2426 [[buffer(0)]], constant PbrSceneUniform& _271 [[buffer(1)]], constant CascadeUniform& _286 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> illumination_tex [[texture(8)]], texture2d<float> face_sdf [[texture(9)]], texture2d<float> contact_tex [[texture(10)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler illumination_samp [[sampler(8)]], sampler face_samp [[sampler(9)]], sampler contact_samp [[sampler(10)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _3087 = _2426.uv_rot.xy;
    float2 _3382 = in.v_uv * _2426.uv_transform.zw;
    float2 _3376 = _3382;
    float2 _3399 = (_2426.uv_transform.xy + (_3382 * _3087.x)) + (float2(_3376.y, -_3376.x) * _3087.y);
    float2 _3084 = _3399;
    float4 _3088 = (albedo_tex.sample(albedo_samp, _3399) * _2426.base_color_factor) * in.v_tint;
    float3 _3161 = dfdx(in.v_world_pos);
    float3 _3164 = dfdy(in.v_world_pos);
    float3 _3091 = orm_tex.sample(orm_samp, _3399).xyz;
    float3 _3092 = (normal_tex.sample(normal_samp, _3399).xyz * 2.0) - float3(1.0);
    float4 _3184 = emissive_tex.sample(emissive_samp, _3399);
    float3 _3192 = (_3184.xyz * _2426.emissive_factor_strength.xyz) * _2426.emissive_factor_strength.w;
    float4 _7993;
    if (_2426.style_face.w > 0.5)
    {
        _7993 = illumination_tex.sample(illumination_samp, _3399);
    }
    else
    {
        _7993 = float4(1.0, 0.5, 1.0, 0.0);
    }
    float _8008;
    if (_2426.style_face.x >= 0.0)
    {
        float4 _3223 = face_sdf.sample(face_samp, float2((_2426.style_face.y > 0.5) ? (1.0 - _3084.x) : _3084.x, _3084.y));
        float _3224 = _3223.x;
        float _3230 = fast::max(0.5 * fwidth(_3224), _2426.style_face.z);
        _8008 = smoothstep(_2426.style_face.x - _3230, _2426.style_face.x + _3230, _3224);
    }
    else
    {
        _8008 = -1.0;
    }
    float _3241 = (_2426.alpha_mode == 1u) ? _2426.alpha_cutoff : 0.0;
    float2 _3105 = _2426.uv_rot.zw;
    uint _3420 = uint(_3105.y);
    if (_3241 > 0.0)
    {
        bool _3426 = _3088.w >= _3241;
        bool _7929;
        if ((_3420 & 1u) != 0u)
        {
            float _3432 = fwidth(_3088.w);
            bool _7930;
            if ((((_3432 > 9.9999997473787516355514526367188e-06) && (_2426.base_color_factor.w >= _3241)) && (_3088.w > 0.0)) && (_3088.w < _2426.base_color_factor.w))
            {
                _7930 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_3088.w - _3241) / _3432) + 0.5, 0.0, 1.0);
            }
            else
            {
                _7930 = _3426;
            }
            _7929 = _7930;
        }
        else
        {
            _7929 = _3426;
        }
        if (!_7929)
        {
            discard_fragment();
        }
    }
    if ((_3105.x > 0.0) || ((_3420 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _3105.x) != ((_3420 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
    float3 _3513 = in.v_world_normal * rsqrt(fast::max(dot(in.v_world_normal, in.v_world_normal), 1.000000016862383526387164645044e-16));
    float3 _3266 = in.v_world_tangent.xyz - (_3513 * dot(_3513, in.v_world_tangent.xyz));
    float3 _3522 = _3266 * rsqrt(fast::max(dot(_3266, _3266), 1.000000016862383526387164645044e-16));
    float3 _3290 = (((_3522 * _3092.x) + ((cross(_3513, _3522) * in.v_world_tangent.w) * _3092.y)) * _2426.normal_scale) + (_3513 * _3092.z);
    float3 _3531 = _3290 * rsqrt(fast::max(dot(_3290, _3290), 1.000000016862383526387164645044e-16));
    float3 _7931;
    float3 _7932;
    if (!gl_FrontFacing)
    {
        _7932 = -_3531;
        _7931 = -_3513;
    }
    else
    {
        _7932 = _3531;
        _7931 = _3513;
    }
    float _3305 = fast::clamp(_3091.z * _2426.metallic_factor, 0.0, 1.0);
    float _3311 = fast::clamp(_3091.y * _2426.roughness_factor, 0.04500000178813934326171875, 1.0);
    float _3317 = mix(1.0, _3091.x, fast::clamp(_2426.occlusion_strength, 0.0, 1.0));
    float3 _7985;
    float _7986;
    float _7987;
    if ((any(_271.weather.xyz > float3(0.0)) && (_2426.shading_mode != 0u)) && (_2426.ext_pbr.w <= 0.0))
    {
        float3 _3117 = _7931;
        float _3558 = fast::max(_271.weather.x, 0.85000002384185791015625 * _271.weather.y);
        float3 _7949;
        float _7956;
        float3 _7966;
        if ((_3558 > 0.0) && (_3117.y > 0.0))
        {
            float _3583 = (((_3558 * smoothstep(0.0, 0.64999997615814208984375, _3117.y)) * _2426.porosity) * (1.0 - _3305)) * fast::clamp((_3311 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _3592 = mix(_3311, 0.119999997317790985107421875, 0.7799999713897705078125 * _3583);
            float _7957;
            float3 _7967;
            if (((_3117.y > 0.85000002384185791015625) && (_3558 > 0.449999988079071044921875)) && (_3305 < 1.0))
            {
                float2 _3605 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _3751 = floor(_3605);
                float2 _3753 = fract(_3605);
                float2 _3739 = (_3753 * _3753) * (float2(3.0) - (_3753 * 2.0));
                float3 _3792 = fract(_3751.xyx * 0.103100001811981201171875);
                float3 _3786 = _3792 + float3(dot(_3792, _3792.yzx + float3(33.3300018310546875)));
                float3 _3817 = fract((_3751 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3811 = _3817 + float3(dot(_3817, _3817.yzx + float3(33.3300018310546875)));
                float3 _3842 = fract((_3751 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3836 = _3842 + float3(dot(_3842, _3842.yzx + float3(33.3300018310546875)));
                float3 _3867 = fract((_3751 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _3861 = _3867 + float3(dot(_3867, _3867.yzx + float3(33.3300018310546875)));
                float2 _3612 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _3900 = floor(_3612);
                float2 _3902 = fract(_3612);
                float2 _3888 = (_3902 * _3902) * (float2(3.0) - (_3902 * 2.0));
                float3 _3941 = fract(_3900.xyx * 0.103100001811981201171875);
                float3 _3935 = _3941 + float3(dot(_3941, _3941.yzx + float3(33.3300018310546875)));
                float3 _3966 = fract((_3900 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _3960 = _3966 + float3(dot(_3966, _3966.yzx + float3(33.3300018310546875)));
                float3 _3991 = fract((_3900 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _3985 = _3991 + float3(dot(_3991, _3991.yzx + float3(33.3300018310546875)));
                float3 _4016 = fract((_3900 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _4010 = _4016 + float3(dot(_4016, _4016.yzx + float3(33.3300018310546875)));
                float _3615 = (0.7200000286102294921875 * mix(mix(fract((_3786.x + _3786.y) * _3786.z), fract((_3811.x + _3811.y) * _3811.z), _3739.x), mix(fract((_3836.x + _3836.y) * _3836.z), fract((_3861.x + _3861.y) * _3861.z), _3739.x), _3739.y)) + (0.2800000011920928955078125 * mix(mix(fract((_3935.x + _3935.y) * _3935.z), fract((_3960.x + _3960.y) * _3960.z), _3888.x), mix(fract((_3985.x + _3985.y) * _3985.z), fract((_4010.x + _4010.y) * _4010.z), _3888.x), _3888.y));
                float _3630 = ((1.0 - _3305) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _3117.y)) * smoothstep(_3615, _3615 + 0.12999999523162841796875, (_3558 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _7958;
                float3 _7968;
                if (_3630 > 0.0)
                {
                    float2 _7936;
                    do
                    {
                        float _4062 = _271.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_3161), length(_3164))));
                        if (_4062 <= 0.0)
                        {
                            _7936 = float2(0.0);
                            break;
                        }
                        float2 _4071 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _4040 = fast::clamp(float4(_271.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _4209 = fract(floor(_4071).xyx * 0.103100001811981201171875);
                        float3 _4203 = _4209 + float3(dot(_4209, _4209.yzx + float3(33.3300018310546875)));
                        float _4227 = fract((_4203.x + _4203.y) * _4203.z);
                        float2 _4166 = (fract(_4071) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4227) - float2(0.5)) * 0.180000007152557373046875);
                        float _4168 = length(_4166);
                        float _4172 = fract((_271.sun_color.w * 1.5499999523162841796875) + _4227);
                        float _4176 = _4168 - (0.310000002384185791015625 * _4172);
                        float _4181 = fast::clamp(1.0 - (abs(_4176) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _4202 = _4166 * (((_4040.x * (((smoothstep(0.0, 0.07999999821186065673828125, _4172) * (1.0 - _4172)) * _4181) * _4181)) * sin(_4176 * 84.0)) / fast::max(_4168, 0.001000000047497451305389404296875));
                        float2 _7933;
                        if (_4040.y > 0.0)
                        {
                            float2 _4091 = (_4071 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _4298 = fract(floor(_4091).xyx * 0.103100001811981201171875);
                            float3 _4292 = _4298 + float3(dot(_4298, _4298.yzx + float3(33.3300018310546875)));
                            float _4316 = fract((_4292.x + _4292.y) * _4292.z);
                            float2 _4255 = (fract(_4091) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4316) - float2(0.5)) * 0.180000007152557373046875);
                            float _4257 = length(_4255);
                            float _4261 = fract(((_271.sun_color.w * 1.4414999485015869140625) + 0.25) + _4316);
                            float _4265 = _4257 - (0.310000002384185791015625 * _4261);
                            float _4270 = fast::clamp(1.0 - (abs(_4265) * 10.5263156890869140625), 0.0, 1.0);
                            _7933 = _4202 + (_4255 * (((_4040.y * (((smoothstep(0.0, 0.07999999821186065673828125, _4261) * (1.0 - _4261)) * _4270) * _4270)) * sin(_4265 * 84.0)) / fast::max(_4257, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _7933 = _4202;
                        }
                        float2 _7934;
                        if (_4040.z > 0.0)
                        {
                            float2 _4107 = (_4071 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _4387 = fract(floor(_4107).xyx * 0.103100001811981201171875);
                            float3 _4381 = _4387 + float3(dot(_4387, _4387.yzx + float3(33.3300018310546875)));
                            float _4405 = fract((_4381.x + _4381.y) * _4381.z);
                            float2 _4344 = (fract(_4107) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4405) - float2(0.5)) * 0.180000007152557373046875);
                            float _4346 = length(_4344);
                            float _4350 = fract(((_271.sun_color.w * 1.65850007534027099609375) + 0.5) + _4405);
                            float _4354 = _4346 - (0.310000002384185791015625 * _4350);
                            float _4359 = fast::clamp(1.0 - (abs(_4354) * 10.5263156890869140625), 0.0, 1.0);
                            _7934 = _7933 + (_4344 * (((_4040.z * (((smoothstep(0.0, 0.07999999821186065673828125, _4350) * (1.0 - _4350)) * _4359) * _4359)) * sin(_4354 * 84.0)) / fast::max(_4346, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _7934 = _7933;
                        }
                        float2 _7935;
                        if (_4040.w > 0.0)
                        {
                            float2 _4123 = (_4071 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _4476 = fract(floor(_4123).xyx * 0.103100001811981201171875);
                            float3 _4470 = _4476 + float3(dot(_4476, _4476.yzx + float3(33.3300018310546875)));
                            float _4494 = fract((_4470.x + _4470.y) * _4470.z);
                            float2 _4433 = (fract(_4123) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4494) - float2(0.5)) * 0.180000007152557373046875);
                            float _4435 = length(_4433);
                            float _4439 = fract(((_271.sun_color.w * 1.3329999446868896484375) + 0.75) + _4494);
                            float _4443 = _4435 - (0.310000002384185791015625 * _4439);
                            float _4448 = fast::clamp(1.0 - (abs(_4443) * 10.5263156890869140625), 0.0, 1.0);
                            _7935 = _7934 + (_4433 * (((_4040.w * (((smoothstep(0.0, 0.07999999821186065673828125, _4439) * (1.0 - _4439)) * _4448) * _4448)) * sin(_4443 * 84.0)) / fast::max(_4435, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _7935 = _7934;
                        }
                        _7936 = _7935 * (0.3400000035762786865234375 * _4062);
                        break;
                    } while(false);
                    float2 _3540 = _7936;
                    _7968 = fast::normalize(mix(_7932, fast::normalize(float3(_3540.x, 1.0, _3540.y)), float3(_3630)));
                    _7958 = mix(_3592, 0.064999997615814208984375 + (0.07500000298023223876953125 * _271.weather.y), _3630);
                }
                else
                {
                    _7968 = _7932;
                    _7958 = _3592;
                }
                _7967 = _7968;
                _7957 = _7958;
            }
            else
            {
                _7967 = _7932;
                _7957 = _3592;
            }
            _7966 = _7967;
            _7956 = _7957;
            _7949 = _3088.xyz * (1.0 - (0.800000011920928955078125 * _3583));
        }
        else
        {
            _7966 = _7932;
            _7956 = _3311;
            _7949 = _3088.xyz;
        }
        float3 _7972;
        float _7973;
        float _7974;
        float3 _7975;
        if ((_271.weather.z > 0.0) && (_3117.y >= 0.0))
        {
            float2 _3679 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _3681 = _3679 * 1.60000002384185791015625;
            float2 _4509 = floor(_3681);
            float2 _4511 = fract(_3681);
            float2 _4497 = (_4511 * _4511) * (float2(3.0) - (_4511 * 2.0));
            float3 _4550 = fract(_4509.xyx * 0.103100001811981201171875);
            float3 _4544 = _4550 + float3(dot(_4550, _4550.yzx + float3(33.3300018310546875)));
            float3 _4575 = fract((_4509 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _4569 = _4575 + float3(dot(_4575, _4575.yzx + float3(33.3300018310546875)));
            float3 _4600 = fract((_4509 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _4594 = _4600 + float3(dot(_4600, _4600.yzx + float3(33.3300018310546875)));
            float3 _4625 = fract((_4509 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _4619 = _4625 + float3(dot(_4625, _4625.yzx + float3(33.3300018310546875)));
            float2 _3685 = _3679 * 7.5;
            float2 _4658 = floor(_3685);
            float2 _4660 = fract(_3685);
            float2 _4646 = (_4660 * _4660) * (float2(3.0) - (_4660 * 2.0));
            float3 _4699 = fract(_4658.xyx * 0.103100001811981201171875);
            float3 _4693 = _4699 + float3(dot(_4699, _4699.yzx + float3(33.3300018310546875)));
            float3 _4724 = fract((_4658 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _4718 = _4724 + float3(dot(_4724, _4724.yzx + float3(33.3300018310546875)));
            float3 _4749 = fract((_4658 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _4743 = _4749 + float3(dot(_4749, _4749.yzx + float3(33.3300018310546875)));
            float3 _4774 = fract((_4658 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _4768 = _4774 + float3(dot(_4774, _4774.yzx + float3(33.3300018310546875)));
            float _3693 = ((0.7200000286102294921875 * mix(mix(fract((_4544.x + _4544.y) * _4544.z), fract((_4569.x + _4569.y) * _4569.z), _4497.x), mix(fract((_4594.x + _4594.y) * _4594.z), fract((_4619.x + _4619.y) * _4619.z), _4497.x), _4497.y)) + (0.2800000011920928955078125 * mix(mix(fract((_4693.x + _4693.y) * _4693.z), fract((_4718.x + _4718.y) * _4718.z), _4646.x), mix(fract((_4743.x + _4743.y) * _4743.z), fract((_4768.x + _4768.y) * _4768.z), _4646.x), _4646.y))) - 0.5;
            float _3695 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _271.weather.z) + (_3693 * 0.2700000107288360595703125);
            float _3708 = smoothstep(_3695 - 0.10999999940395355224609375, _3695 + 0.10999999940395355224609375, dot(_7931, fast::normalize(float3(_271.hemi_sky.w, 1.0, _271.hemi_ground.w)))) * fast::clamp(_271.weather.z * 4.0, 0.0, 1.0);
            _7975 = fast::normalize(mix(_7966, _7931, float3(0.699999988079071044921875 * _3708)));
            _7974 = _3305 * (1.0 - _3708);
            _7973 = mix(_7956, 0.4600000083446502685546875, _3708);
            _7972 = mix(_7949, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_3708));
        }
        else
        {
            _7975 = _7966;
            _7974 = _3305;
            _7973 = _7956;
            _7972 = _7949;
        }
        _3088.x = _7972.x;
        _3088.y = _7972.y;
        _3088.z = _7972.z;
        _7987 = _7973;
        _7986 = _7974;
        _7985 = _7975;
    }
    else
    {
        _7987 = _3311;
        _7986 = _3305;
        _7985 = _7932;
    }
    float4 _8179;
    do
    {
        int _4858 = int(_2426.style_art.x);
        float3 _8019;
        do
        {
            if (_4858 == 9)
            {
                float3 _5074 = cross(_3161, _3164);
                float3 _5104 = _5074 * rsqrt(fast::max(dot(_5074, _5074), 1.000000016862383526387164645044e-16));
                _8019 = select(_5104, -_5104, bool3(dot(_5104, _7931) < 0.0));
                break;
            }
            float3 _5092 = mix(_7931, _7985, float3((_4858 == 8) ? 0.3400000035762786865234375 : 0.12999999523162841796875));
            _8019 = _5092 * rsqrt(fast::max(dot(_5092, _5092), 1.000000016862383526387164645044e-16));
            break;
        } while(false);
        float3 _4869 = _271.camera_pos.xyz - in.v_world_pos;
        float3 _4880 = select(_4869 * rsqrt(fast::max(dot(_4869, _4869), 1.000000016862383526387164645044e-16)), -_286.forward_falloff.xyz, bool3(_2426.style_art.w > 0.5));
        if (_2426.shading_mode == 0u)
        {
            float3 _4885 = _3088.xyz + _3192;
            float3 _4805 = _4869;
            float3 _8178;
            if (((_271.flags & 1u) != 0u) && (_271.fog_color_density.w > 0.0))
            {
                float _5141 = fast::max(_286.forward_falloff.w, 0.0);
                float _5147 = fast::clamp((-_4805.y) * _5141, -40.0, 40.0);
                _8178 = mix((_271.fog_color_density.xyz + (((_271.sun_color.xyz * _271.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4880, _271.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _4885, float3(exp(((-(_271.fog_color_density.w * exp(fast::clamp((_286.right_base.w - _271.camera_pos.y) * _5141, -40.0, 40.0)))) * length(_4869)) * ((abs(_5147) < 0.001000000047497451305389404296875) ? (1.0 - (_5147 * 0.5)) : ((1.0 - exp(-_5147)) / _5147)))));
            }
            else
            {
                _8178 = _4885;
            }
            _8179 = float4(_8178, 1.0);
            break;
        }
        float _8082;
        if ((_271.flags & 4u) != 0u)
        {
            _8082 = _3317 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _271.inv_screen), level(0.0)).w, fast::clamp(_271.ao_strength, 0.0, 1.0));
        }
        else
        {
            _8082 = _3317;
        }
        float _5214 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _8071;
        do
        {
            float _5258 = dot(in.v_world_pos - _271.camera_pos.xyz, _286.forward_falloff.xyz);
            if (_5258 >= _286.splits.w)
            {
                _8071 = 1.0;
                break;
            }
            int _5279 = (_5258 > _286.splits.z) ? 3 : ((_5258 > _286.splits.y) ? 2 : int(_5258 > _286.splits.x));
            float4x4 _5230 = transpose(_286.cascade_vp[_5279]);
            float _8039;
            do
            {
                float _5376 = (_5279 < 0) ? _271.shadow_texel_bias.z : _271.shadow_texel_bias.x;
                float _8021;
                if (_5279 < 0)
                {
                    float _5388 = fast::max(_271.lamp_dir_outer[_271.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _8021 = (((fast::max(0.0, (_286.cascade_vp[_5279] * float4(in.v_world_pos, 1.0)).w) * _5376) * 2.0) * sqrt(fast::clamp(1.0 - (_5388 * _5388), 0.0, 1.0))) / _5388;
                }
                else
                {
                    _8021 = _286.world_texel[max(0, _5279)];
                }
                float4 _5435 = _286.cascade_vp[_5279] * float4(in.v_world_pos + (_7931 * ((_8021 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_7931, _271.sun_dir_and_intensity.xyz) * dot(_7931, _271.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _5338 = _5435;
                if (_5338.w <= 0.0)
                {
                    _8039 = 1.0;
                    break;
                }
                float3 _5446 = _5435.xyz / float3(_5338.w);
                float3 _5339 = _5446;
                float2 _5451 = (_5446.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_5451 < float2(0.0)) || any(_5451 > float2(1.0))) || (_5339.z < 0.0)) || (_5339.z > 1.0))
                {
                    _8039 = 1.0;
                    break;
                }
                float4 _5475 = _286.cascade_vp[_5279] * float4(_3161, 0.0);
                float4 _5341 = _5475;
                float4 _5482 = _286.cascade_vp[_5279] * float4(_3164, 0.0);
                float4 _5342 = _5482;
                float3 _5343 = (_5475.xyz - (_5446 * _5341.w)) * float3(0.5, -0.5, 1.0);
                float3 _5344 = (_5482.xyz - (_5446 * _5342.w)) * float3(0.5, -0.5, 1.0);
                float _5509 = (_5343.x * _5344.y) - (_5343.y * _5344.x);
                float2 _5541 = select(fast::clamp(float2((_5343.z * _5344.y) - (_5343.y * _5344.z), (_5343.x * _5344.z) - (_5343.z * _5344.x)) / float2(_5509), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5509) < 9.9999999600419720025001879548654e-13));
                float _5558 = (_5339.z - ((_5279 < 0) ? _271.shadow_texel_bias.w : _271.shadow_texel_bias.y)) - dot(abs(_5541), float2(_5376) * 0.550000011920928955078125);
                float _8028;
                if ((_286.up_pcss.w > 0.0) && (_5279 <= 0))
                {
                    float _8023;
                    float _8024;
                    _8024 = 0.0;
                    _8023 = 0.0;
                    float _8180;
                    float _8181;
                    for (int _8022 = 0; _8022 < 16; _8024 = _8181, _8023 = _8180, _8022++)
                    {
                        float _5687 = (float(_8022) * 2.3999631404876708984375) + _5214;
                        float2 _5576 = (float2(cos(_5687), sin(_5687)) * sqrt((float(_8022) + 0.5) * 0.0625)) * (6.0 * _5376);
                        float2 _5579 = _5451 + _5576;
                        float _8034;
                        do
                        {
                            if (_5279 < 0)
                            {
                                _8034 = spot_depth.sample(spot_samp, _5579, level(0.0)).x;
                                break;
                            }
                            float3 _5722 = float3(_5579, float(_5279));
                            _8034 = sun_depth.sample(sun_samp, _5722.xy, uint(rint(_5722.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_8034 < (_5558 + dot(_5541, _5576)))
                        {
                            _8181 = _8024 + ((_5279 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_8034 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _271.lamp_pos_radius[min(5u, _271.shadow_lamp)].w)))))) : _8034);
                            _8180 = _8023 + 1.0;
                        }
                        else
                        {
                            _8181 = _8024;
                            _8180 = _8023;
                        }
                    }
                    float _8029;
                    if (_8023 > 0.0)
                    {
                        float _5621 = _8024 / _8023;
                        _8029 = fast::clamp(0.800000011920928955078125 + (((_5279 < 0) ? ((_5338.w - _5621) / fast::max(_5621, 0.1500000059604644775390625)) : ((_5339.z - _5621) / length(_5230[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _8029 = 1.7000000476837158203125;
                    }
                    _8028 = _8029;
                }
                else
                {
                    _8028 = 1.7000000476837158203125;
                }
                float _8026;
                _8026 = 0.0;
                float _5671;
                for (int _8025 = 0; _8025 < 16; _8026 = _5671, _8025++)
                {
                    float _5734 = (float(_8025) * 2.3999631404876708984375) + _5214;
                    float2 _5658 = (float2(cos(_5734), sin(_5734)) * sqrt((float(_8025) + 0.5) * 0.0625)) * (_5376 * _8028);
                    float2 _5666 = _5451 + _5658;
                    float _8031;
                    do
                    {
                        if (_5279 < 0)
                        {
                            _8031 = spot_depth.sample(spot_samp, _5666, level(0.0)).x;
                            break;
                        }
                        float3 _5769 = float3(_5666, float(_5279));
                        _8031 = sun_depth.sample(sun_samp, _5769.xy, uint(rint(_5769.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _5671 = _8026 + step(_5558 + dot(_5541, _5658), _8031);
                }
                _8039 = _8026 * 0.0625;
                break;
            } while(false);
            float _5302 = smoothstep(_286.splits[_5279] * 0.89999997615814208984375, _286.splits[_5279], _5258);
            float _8070;
            if (_5302 > 0.0)
            {
                float _8069;
                if (_5279 < 3)
                {
                    int _5310 = _5279 + 1;
                    int _5312 = _5279 + 1;
                    float4x4 _5240 = transpose(_286.cascade_vp[_5312]);
                    float _8058;
                    do
                    {
                        float _5819 = (_5310 < 0) ? _271.shadow_texel_bias.z : _271.shadow_texel_bias.x;
                        float _8040;
                        if (_5310 < 0)
                        {
                            float _5831 = fast::max(_271.lamp_dir_outer[_271.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _8040 = (((fast::max(0.0, (_286.cascade_vp[_5312] * float4(in.v_world_pos, 1.0)).w) * _5819) * 2.0) * sqrt(fast::clamp(1.0 - (_5831 * _5831), 0.0, 1.0))) / _5831;
                        }
                        else
                        {
                            _8040 = _286.world_texel[max(0, _5310)];
                        }
                        float4 _5878 = _286.cascade_vp[_5312] * float4(in.v_world_pos + (_7931 * ((_8040 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_7931, _271.sun_dir_and_intensity.xyz) * dot(_7931, _271.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _5781 = _5878;
                        if (_5781.w <= 0.0)
                        {
                            _8058 = 1.0;
                            break;
                        }
                        float3 _5889 = _5878.xyz / float3(_5781.w);
                        float3 _5782 = _5889;
                        float2 _5894 = (_5889.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5894 < float2(0.0)) || any(_5894 > float2(1.0))) || (_5782.z < 0.0)) || (_5782.z > 1.0))
                        {
                            _8058 = 1.0;
                            break;
                        }
                        float4 _5918 = _286.cascade_vp[_5312] * float4(_3161, 0.0);
                        float4 _5784 = _5918;
                        float4 _5925 = _286.cascade_vp[_5312] * float4(_3164, 0.0);
                        float4 _5785 = _5925;
                        float3 _5786 = (_5918.xyz - (_5889 * _5784.w)) * float3(0.5, -0.5, 1.0);
                        float3 _5787 = (_5925.xyz - (_5889 * _5785.w)) * float3(0.5, -0.5, 1.0);
                        float _5952 = (_5786.x * _5787.y) - (_5786.y * _5787.x);
                        float2 _5984 = select(fast::clamp(float2((_5786.z * _5787.y) - (_5786.y * _5787.z), (_5786.x * _5787.z) - (_5786.z * _5787.x)) / float2(_5952), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5952) < 9.9999999600419720025001879548654e-13));
                        float _6001 = (_5782.z - ((_5310 < 0) ? _271.shadow_texel_bias.w : _271.shadow_texel_bias.y)) - dot(abs(_5984), float2(_5819) * 0.550000011920928955078125);
                        float _8047;
                        if ((_286.up_pcss.w > 0.0) && (_5310 <= 0))
                        {
                            float _8042;
                            float _8043;
                            _8043 = 0.0;
                            _8042 = 0.0;
                            float _8185;
                            float _8186;
                            for (int _8041 = 0; _8041 < 16; _8043 = _8186, _8042 = _8185, _8041++)
                            {
                                float _6130 = (float(_8041) * 2.3999631404876708984375) + _5214;
                                float2 _6019 = (float2(cos(_6130), sin(_6130)) * sqrt((float(_8041) + 0.5) * 0.0625)) * (6.0 * _5819);
                                float2 _6022 = _5894 + _6019;
                                float _8053;
                                do
                                {
                                    if (_5310 < 0)
                                    {
                                        _8053 = spot_depth.sample(spot_samp, _6022, level(0.0)).x;
                                        break;
                                    }
                                    float3 _6165 = float3(_6022, float(_5310));
                                    _8053 = sun_depth.sample(sun_samp, _6165.xy, uint(rint(_6165.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_8053 < (_6001 + dot(_5984, _6019)))
                                {
                                    _8186 = _8043 + ((_5310 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_8053 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _271.lamp_pos_radius[min(5u, _271.shadow_lamp)].w)))))) : _8053);
                                    _8185 = _8042 + 1.0;
                                }
                                else
                                {
                                    _8186 = _8043;
                                    _8185 = _8042;
                                }
                            }
                            float _8048;
                            if (_8042 > 0.0)
                            {
                                float _6064 = _8043 / _8042;
                                _8048 = fast::clamp(0.800000011920928955078125 + (((_5310 < 0) ? ((_5781.w - _6064) / fast::max(_6064, 0.1500000059604644775390625)) : ((_5782.z - _6064) / length(_5240[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _8048 = 1.7000000476837158203125;
                            }
                            _8047 = _8048;
                        }
                        else
                        {
                            _8047 = 1.7000000476837158203125;
                        }
                        float _8045;
                        _8045 = 0.0;
                        float _6114;
                        for (int _8044 = 0; _8044 < 16; _8045 = _6114, _8044++)
                        {
                            float _6177 = (float(_8044) * 2.3999631404876708984375) + _5214;
                            float2 _6101 = (float2(cos(_6177), sin(_6177)) * sqrt((float(_8044) + 0.5) * 0.0625)) * (_5819 * _8047);
                            float2 _6109 = _5894 + _6101;
                            float _8050;
                            do
                            {
                                if (_5310 < 0)
                                {
                                    _8050 = spot_depth.sample(spot_samp, _6109, level(0.0)).x;
                                    break;
                                }
                                float3 _6212 = float3(_6109, float(_5310));
                                _8050 = sun_depth.sample(sun_samp, _6212.xy, uint(rint(_6212.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _6114 = _8045 + step(_6001 + dot(_5984, _6101), _8050);
                        }
                        _8058 = _8045 * 0.0625;
                        break;
                    } while(false);
                    _8069 = _8058;
                }
                else
                {
                    _8069 = 1.0;
                }
                _8070 = mix(_8039, _8069, _5302);
            }
            else
            {
                _8070 = _8039;
            }
            _8071 = _8070;
            break;
        } while(false);
        float _4933 = ((_271.flags & 2u) != 0u) ? _8071 : 1.0;
        float _8109;
        if ((_271.flags & 32u) != 0u)
        {
            _8109 = _4933 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _271.inv_screen), level(0.0)).x;
        }
        else
        {
            _8109 = _4933;
        }
        float3 _8118;
        if ((_271.flags & 8u) != 0u)
        {
            float3 _8119;
            _8119 = float3(0.0);
            float3 _4992;
            for (uint _8072 = 0u; _8072 < min(6u, _271.lamp_count); _8119 = _4992, _8072++)
            {
                float3 _6240 = _271.lamp_pos_radius[_8072].xyz - in.v_world_pos;
                float _6244 = fast::max(dot(_6240, _6240), 9.9999999747524270787835121154785e-07);
                float3 _6248 = _6240 * rsqrt(_6244);
                float _6257 = _6244 / fast::max(_271.lamp_pos_radius[_8072].w * _271.lamp_pos_radius[_8072].w, 9.9999999747524270787835121154785e-07);
                float _6262 = fast::clamp(1.0 - (_6257 * _6257), 0.0, 1.0);
                float _6268 = (_6262 * _6262) / fast::max(_6244, 0.00999999977648258209228515625);
                float _8154;
                if (_271.lamp_inner_spot[_8072].y > 0.5)
                {
                    float _6294 = _6268 * smoothstep(_271.lamp_dir_outer[_8072].w, fast::max(_271.lamp_dir_outer[_8072].w + 9.9999997473787516355514526367188e-06, _271.lamp_inner_spot[_8072].x), dot(-_6248, _271.lamp_dir_outer[_8072].xyz));
                    float _8155;
                    if (_8072 == _271.shadow_lamp)
                    {
                        float _8144;
                        do
                        {
                            float _6371 = fast::max(_271.lamp_dir_outer[_271.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _6418 = _271.spot_light_vp * float4(in.v_world_pos + (_7931 * ((((((fast::max(0.0, (_271.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _271.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_6371 * _6371), 0.0, 1.0))) / _6371) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_7931, _6248) * dot(_7931, _6248)), 0.0, 1.0)))), 1.0);
                            float4 _6321 = _6418;
                            if (_6321.w <= 0.0)
                            {
                                _8144 = 1.0;
                                break;
                            }
                            float3 _6429 = _6418.xyz / float3(_6321.w);
                            float3 _6322 = _6429;
                            float2 _6434 = (_6429.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_6434 < float2(0.0)) || any(_6434 > float2(1.0))) || (_6322.z < 0.0)) || (_6322.z > 1.0))
                            {
                                _8144 = 1.0;
                                break;
                            }
                            float4 _6458 = _271.spot_light_vp * float4(_3161, 0.0);
                            float4 _6324 = _6458;
                            float4 _6465 = _271.spot_light_vp * float4(_3164, 0.0);
                            float4 _6325 = _6465;
                            float3 _6326 = (_6458.xyz - (_6429 * _6324.w)) * float3(0.5, -0.5, 1.0);
                            float3 _6327 = (_6465.xyz - (_6429 * _6325.w)) * float3(0.5, -0.5, 1.0);
                            float _6492 = (_6326.x * _6327.y) - (_6326.y * _6327.x);
                            float2 _6524 = select(fast::clamp(float2((_6326.z * _6327.y) - (_6326.y * _6327.z), (_6326.x * _6327.z) - (_6326.z * _6327.x)) / float2(_6492), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6492) < 9.9999999600419720025001879548654e-13));
                            float _6541 = (_6322.z - _271.shadow_texel_bias.w) - dot(abs(_6524), float2(_271.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _8133;
                            if (_286.up_pcss.w > 0.0)
                            {
                                float _8128;
                                float _8129;
                                _8129 = 0.0;
                                _8128 = 0.0;
                                float _8212;
                                float _8213;
                                for (int _8127 = 0; _8127 < 16; _8129 = _8213, _8128 = _8212, _8127++)
                                {
                                    float _6695;
                                    float _6670 = (float(_8127) * 2.3999631404876708984375) + _5214;
                                    float2 _6559 = (float2(cos(_6670), sin(_6670)) * sqrt((float(_8127) + 0.5) * 0.0625)) * (6.0 * _271.shadow_texel_bias.z);
                                    do
                                    {
                                        _6695 = spot_depth.sample(spot_samp, (_6434 + _6559), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_6695 < (_6541 + dot(_6524, _6559)))
                                    {
                                        _8213 = _8129 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6695 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _271.lamp_pos_radius[min(5u, _271.shadow_lamp)].w))))));
                                        _8212 = _8128 + 1.0;
                                    }
                                    else
                                    {
                                        _8213 = _8129;
                                        _8212 = _8128;
                                    }
                                }
                                float _8134;
                                if (_8128 > 0.0)
                                {
                                    float _6604 = _8129 / _8128;
                                    _8134 = fast::clamp(0.800000011920928955078125 + (((_6321.w - _6604) / fast::max(_6604, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _8134 = 1.7000000476837158203125;
                                }
                                _8133 = _8134;
                            }
                            else
                            {
                                _8133 = 1.7000000476837158203125;
                            }
                            float _8131;
                            _8131 = 0.0;
                            float _6654;
                            for (int _8130 = 0; _8130 < 16; _8131 = _6654, _8130++)
                            {
                                float _6742;
                                float _6717 = (float(_8130) * 2.3999631404876708984375) + _5214;
                                float2 _6641 = (float2(cos(_6717), sin(_6717)) * sqrt((float(_8130) + 0.5) * 0.0625)) * (_271.shadow_texel_bias.z * _8133);
                                do
                                {
                                    _6742 = spot_depth.sample(spot_samp, (_6434 + _6641), level(0.0)).x;
                                    break;
                                } while(false);
                                _6654 = _8131 + step(_6541 + dot(_6524, _6641), _6742);
                            }
                            _8144 = _8131 * 0.0625;
                            break;
                        } while(false);
                        _8155 = _6294 * _8144;
                    }
                    else
                    {
                        _8155 = _6294;
                    }
                    _8154 = _8155;
                }
                else
                {
                    _8154 = _6268;
                }
                _4992 = _8119 + (((_271.lamp_color_intensity[_8072].xyz * _271.lamp_color_intensity[_8072].w) * _8154) * fast::clamp(0.1500000059604644775390625 + dot(_8019, _6248), 0.0, 1.0));
            }
            _8118 = _8119;
        }
        else
        {
            _8118 = float3(0.0);
        }
        float3 _5001 = reflect(-_4880, _8019);
        float3 _4830 = _8019;
        float3 _6772 = mix(_271.hemi_ground.xyz, _271.hemi_sky.xyz, float3((_4830.y * 0.5) + 0.5));
        float3 _8073;
        do
        {
            if (_271.weather.w <= 0.0)
            {
                _8073 = _6772;
                break;
            }
            _8073 = mix(_6772, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6772, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_271.weather.w));
            break;
        } while(false);
        float3 _4832 = _5001;
        float3 _6812 = mix(_271.hemi_ground.xyz, _271.hemi_sky.xyz, float3((_4832.y * 0.5) + 0.5));
        float3 _8074;
        do
        {
            if (_271.weather.w <= 0.0)
            {
                _8074 = _6812;
                break;
            }
            _8074 = mix(_6812, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6812, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_271.weather.w));
            break;
        } while(false);
        float3 _8112;
        float3 _8114;
        if ((_271.flags & 16u) != 0u)
        {
            float3 _4833 = _8019;
            float3 _6928 = ((((_271.sh[0].xyz * 0.2820949852466583251953125) + ((((_271.sh[1].xyz * _4833.y) + (_271.sh[2].xyz * _4833.z)) + (_271.sh[3].xyz * _4833.x)) * 0.48860299587249755859375)) + (((((_271.sh[4].xyz * _4833.x) * _4833.y) + ((_271.sh[5].xyz * _4833.y) * _4833.z)) + ((_271.sh[7].xyz * _4833.x) * _4833.z)) * 1.09254801273345947265625)) + ((_271.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _4833.z) * _4833.z) - 1.0))) + ((_271.sh[8].xyz * 0.546274006366729736328125) * ((_4833.x * _4833.x) - (_4833.y * _4833.y)));
            float3 _6929 = fast::max(float3(0.0), _6928);
            float3 _8075;
            do
            {
                if (_271.weather.w <= 0.0)
                {
                    _8075 = _6929;
                    break;
                }
                _8075 = mix(_6929, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_6929, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_271.weather.w));
                break;
            } while(false);
            _8114 = env_tex.sample(env_samp, _5001, level(_7987 * _271.max_lod)).xyz * _271.ibl_strength;
            _8112 = (_8075 * _271.ibl_strength) * float3(0.3183098733425140380859375);
        }
        else
        {
            _8114 = _8074;
            _8112 = _8073;
        }
        float4 _4835 = _2426.style_art;
        float3 _4837 = _8019;
        float4 _4847 = _7993;
        int _7021 = int(_4835.x);
        float _7027 = fast::max(0.0, _271.sun_dir_and_intensity.w);
        float3 _7038 = mix(float3(1.0), _271.sun_color.xyz, float3(0.670000016689300537109375)) * ((1.35000002384185791015625 * _7027) / (_7027 + 1.35000002384185791015625));
        float _7041 = dot(_8019, _271.sun_dir_and_intensity.xyz);
        float _7045 = fast::clamp(dot(_8019, _4880), 0.0, 1.0);
        float3 _7049 = _271.sun_dir_and_intensity.xyz + _4880;
        float _7052 = fast::clamp(dot(_8019, _7049 * rsqrt(fast::max(dot(_7049, _7049), 1.000000016862383526387164645044e-16))), 0.0, 1.0);
        float _7057 = fast::clamp(0.5 + (0.5 * _4837.y), 0.0, 1.0);
        float3 _7061 = fast::min(_8112, float3(1.2000000476837158203125)) * _3088.xyz;
        float3 _7063 = fast::max(float3(0.0), _3088.xyz);
        float3 _6965 = _7063;
        float3 _7068 = mix(float3(0.63999998569488525390625, 0.810000002384185791015625, 1.0), float3(1.0, 0.86000001430511474609375, 0.560000002384185791015625), float3(fast::clamp(_7041 + 0.119999997317790985107421875, 0.0, 1.0)));
        float3 _8121;
        if (_7021 == 1)
        {
            float _7078 = (_4847.y - 0.5) * 1.25;
            float _7086 = ((_8008 >= 0.0) ? _8008 : smoothstep(_7078 + 0.096999995410442352294921875, _7078 + 0.16299998760223388671875, _7041)) * smoothstep(0.329999983310699462890625, 0.689999997615814208984375, _8109);
            float _7117 = mix(0.986999988555908203125, 0.89999997615814208984375, _7987);
            _8121 = mix(((((mix((_7063 * float3(0.4000000059604644775390625, 0.36000001430511474609375, 0.569999992847442626953125)) + float3(0.01400000043213367462158203125, 0.01400000043213367462158203125, 0.03599999845027923583984375), _7063 * (float3(0.2800000011920928955078125, 0.2599999904632568359375, 0.310000002384185791015625) + _7038), float3(_7086)) + (_7061 * 0.119999997317790985107421875)) * mix(0.4600000083446502685546875, 1.0, _8082)) + ((float3(1.0, 0.319999992847442626953125, 0.1599999964237213134765625) * _7063) * ((0.300000011920928955078125 * _7086) * (1.0 - _7086)))) + (((((_7038 * (smoothstep(_7117 - 0.006000000052154064178466796875, _7117 + 0.006000000052154064178466796875, _7052) * (1.0 - (_7987 * 0.87999999523162841796875)))) * _4847.x) * (0.23999999463558197021484375 + (0.64999997615814208984375 * _7986))) + (((_7068 * smoothstep(0.624000012874603271484375, 0.696000039577484130859375, 1.0 - _7045)) * (0.23999999463558197021484375 + (0.1599999964237213134765625 * _7057))) * _4847.z)) * _7086)) + ((fast::min(_8114, float3(1.39999997615814208984375)) * (_7986 * 0.3400000035762786865234375)) * (float3(0.180000007152557373046875) + _7063)), float3(0.010999999940395355224609375, 0.006000000052154064178466796875, 0.02199999988079071044921875), float3(_4847.w));
        }
        else
        {
            float3 _8122;
            if (_7021 == 2)
            {
                float _7178 = ((_7041 * 0.5) + 0.5) * (0.439999997615814208984375 + (0.560000002384185791015625 * _8109));
                float _7447 = smoothstep(0.70500004291534423828125, 0.75499999523162841796875, _7178);
                _8122 = ((((_7063 * (float3(0.37000000476837158203125, 0.319999992847442626953125, 0.449999988079071044921875) + (_7038 * ((float3(0.4099999964237213134765625, 0.4799999892711639404296875, 0.4099999964237213134765625) * smoothstep(0.394999980926513671875, 0.444999992847442626953125, _7178)) + (float3(0.61000001430511474609375, 0.540000021457672119140625, 0.4000000059604644775390625) * _7447))))) + (_7061 * 0.119999997317790985107421875)) * (0.519999980926513671875 + (0.4799999892711639404296875 * _8082))) + float3(0.01600000075995922088623046875, 0.00999999977648258209228515625, 0.02300000004470348358154296875)) + (_7068 * (((_7447 * step(0.9700000286102294921875, _7052)) * (0.20999999344348907470703125 + (0.2599999904632568359375 * _7986))) * (1.0 - _7987)));
            }
            else
            {
                float3 _8123;
                if (_7021 == 3)
                {
                    _8123 = (mix((_7063 * float3(0.4900000095367431640625, 0.4900000095367431640625, 0.769999980926513671875)) + float3(0.0500000007450580596923828125, 0.0529999993741512298583984375, 0.112999998033046722412109375), (_7063 * (float3(0.4000000059604644775390625) + (_7038 * 0.980000019073486328125))) + float3(0.075999997556209564208984375, 0.067639999091625213623046875, 0.05471999943256378173828125), float3(smoothstep(0.097999997437000274658203125, 0.1419999897480010986328125, _7041) * smoothstep(0.430000007152557373046875, 0.670000016689300537109375, _8109))) * (0.839999973773956298828125 + (0.1599999964237213134765625 * _8082))) + (_7061 * 0.0500000007450580596923828125);
                }
                else
                {
                    float3 _8124;
                    if (_7021 == 8)
                    {
                        float3 _7008 = _271.sun_dir_and_intensity.xyz;
                        float3 _7487 = cross(select(float3(1.0, 0.0, 0.0), float3(0.0, 1.0, 0.0), bool3(abs(_7008.y) < 0.980000019073486328125)), _271.sun_dir_and_intensity.xyz);
                        float3 _7527 = _7487 * rsqrt(fast::max(dot(_7487, _7487), 1.000000016862383526387164645044e-16));
                        float2 _7497 = float2(dot(in.v_world_pos, _7527), dot(in.v_world_pos, cross(_271.sun_dir_and_intensity.xyz, _7527)));
                        float2 _7499 = float2(0.086000002920627593994140625, 0.032999999821186065673828125) * _4835.y;
                        float2 _7503 = (_7497 * 1.08000004291534423828125) + _7499;
                        float2 _7537 = floor(_7503);
                        float2 _7539 = fract(_7503);
                        float2 _7529 = (_7539 * _7539) * (float2(3.0) - (_7539 * 2.0));
                        float3 _7575 = fract(_7537.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7569 = _7575 + float3(dot(_7575, _7575.yzx + float3(33.3300018310546875)));
                        float3 _7600 = fract((_7537 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7594 = _7600 + float3(dot(_7600, _7600.yzx + float3(33.3300018310546875)));
                        float3 _7625 = fract((_7537 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7619 = _7625 + float3(dot(_7625, _7625.yzx + float3(33.3300018310546875)));
                        float3 _7650 = fract((_7537 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7644 = _7650 + float3(dot(_7650, _7650.yzx + float3(33.3300018310546875)));
                        float2 _7509 = (_7497 * 3.2000000476837158203125) - (_7499 * 1.39999997615814208984375);
                        float2 _7678 = floor(_7509);
                        float2 _7680 = fract(_7509);
                        float2 _7670 = (_7680 * _7680) * (float2(3.0) - (_7680 * 2.0));
                        float3 _7716 = fract(_7678.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7710 = _7716 + float3(dot(_7716, _7716.yzx + float3(33.3300018310546875)));
                        float3 _7741 = fract((_7678 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7735 = _7741 + float3(dot(_7741, _7741.yzx + float3(33.3300018310546875)));
                        float3 _7766 = fract((_7678 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7760 = _7766 + float3(dot(_7766, _7766.yzx + float3(33.3300018310546875)));
                        float3 _7791 = fract((_7678 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7785 = _7791 + float3(dot(_7791, _7791.yzx + float3(33.3300018310546875)));
                        float _7516 = smoothstep(0.2599999904632568359375, 0.62000000476837158203125, (0.680000007152557373046875 * mix(mix(fract((_7569.x + _7569.y) * _7569.z), fract((_7594.x + _7594.y) * _7594.z), _7529.x), mix(fract((_7619.x + _7619.y) * _7619.z), fract((_7644.x + _7644.y) * _7644.z), _7529.x), _7529.y)) + (0.319999992847442626953125 * mix(mix(fract((_7710.x + _7710.y) * _7710.z), fract((_7735.x + _7735.y) * _7735.z), _7670.x), mix(fract((_7760.x + _7760.y) * _7760.z), fract((_7785.x + _7785.y) * _7785.z), _7670.x), _7670.y)));
                        float3 _7011 = (powr(_7063, float3(0.86000001430511474609375)) * 0.949999988079071044921875) + float3(0.02500000037252902984619140625, 0.01600000075995922088623046875, 0.02199999988079071044921875);
                        _7011.z += (0.20999999344348907470703125 * fast::max(0.0, _6965.y - fast::max(_6965.x, _6965.z)));
                        _8124 = ((((_7011 * (mix(float3(0.3400000035762786865234375, 0.2199999988079071044921875, 0.319999992847442626953125), float3(0.37999999523162841796875, 0.550000011920928955078125, 0.61000001430511474609375), float3(_7057)) + (((_7038 * (0.14000000059604644775390625 + (1.41999995708465576171875 * fast::clamp((_7041 + 0.23000000417232513427734375) * 0.813008129596710205078125, 0.0, 1.0)))) * ((_4835.z > 0.5) ? (0.7400000095367431640625 + (0.2599999904632568359375 * _7516)) : 1.0)) * _8109))) + (_7061 * 0.1599999964237213134765625)) * mix(float3(0.3499999940395355224609375, 0.2800000011920928955078125, 0.449999988079071044921875), float3(1.0), float3(_8082 * _8082))) + (_7038 * ((powr(_7052, 26.0) * (0.054999999701976776123046875 + (0.100000001490116119384765625 * _7986))) * _8109))) + ((((_7068 * 0.0900000035762786865234375) * powr(1.0 - _7045, 3.0)) * _7057) * _8082);
                    }
                    else
                    {
                        _8124 = (((_7063 * (mix(float3(0.046999998390674591064453125, 0.05099999904632568359375, 0.092000000178813934326171875), float3(0.093000002205371856689453125, 0.20999999344348907470703125, 0.2599999904632568359375), float3(_7057)) + ((_7038 * (fast::clamp(_7041, 0.0, 1.0) * _8109)) * float3(0.949999988079071044921875, 0.730000019073486328125, 0.61000001430511474609375)))) + (_7061 * 0.119999997317790985107421875)) * _8082) + (((fast::min(_8114, float3(1.0)) * _7986) * _7063) * 0.319999992847442626953125);
                    }
                    _8123 = _8124;
                }
                _8122 = _8123;
            }
            _8121 = _8122;
        }
        float3 _5051 = fast::max(float3(0.0), _8121 + (((float3(0.0599999986588954925537109375) + _7063) * _8118) * 0.319999992847442626953125)) + _3192;
        float3 _4850 = _4869;
        float3 _8125;
        if (((_271.flags & 1u) != 0u) && (_271.fog_color_density.w > 0.0))
        {
            float _7828 = fast::max(_286.forward_falloff.w, 0.0);
            float _7834 = fast::clamp((-_4850.y) * _7828, -40.0, 40.0);
            _8125 = mix((_271.fog_color_density.xyz + (((_271.sun_color.xyz * _271.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4880, _271.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _5051, float3(exp(((-(_271.fog_color_density.w * exp(fast::clamp((_286.right_base.w - _271.camera_pos.y) * _7828, -40.0, 40.0)))) * length(_4869)) * ((abs(_7834) < 0.001000000047497451305389404296875) ? (1.0 - (_7834 * 0.5)) : ((1.0 - exp(-_7834)) / _7834)))));
        }
        else
        {
            _8125 = _5051;
        }
        _8179 = float4(_8125, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _8179;
    return out;
}
