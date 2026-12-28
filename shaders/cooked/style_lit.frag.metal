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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _2826 [[buffer(0)]], constant PbrSceneUniform& _304 [[buffer(1)]], constant CascadeUniform& _319 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> illumination_tex [[texture(8)]], texture2d<float> face_sdf [[texture(9)]], texture2d<float> contact_tex [[texture(10)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler illumination_samp [[sampler(8)]], sampler face_samp [[sampler(9)]], sampler contact_samp [[sampler(10)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _3629 = _2826.uv_rot.xy;
    float2 _3966 = in.v_uv * _2826.uv_transform.zw;
    float2 _3960 = _3966;
    float2 _3983 = (_2826.uv_transform.xy + (_3966 * _3629.x)) + (float2(_3960.y, -_3960.x) * _3629.y);
    float2 _3626 = _3983;
    float4 _3630 = (albedo_tex.sample(albedo_samp, _3983) * _2826.base_color_factor) * in.v_tint;
    float3 _3710 = dfdx(in.v_world_pos);
    float3 _3713 = dfdy(in.v_world_pos);
    float3 _3633 = orm_tex.sample(orm_samp, _3983).xyz;
    float3 _3634 = (normal_tex.sample(normal_samp, _3983).xyz * 2.0) - float3(1.0);
    float4 _3733 = emissive_tex.sample(emissive_samp, _3983);
    float3 _3741 = (_3733.xyz * _2826.emissive_factor_strength.xyz) * _2826.emissive_factor_strength.w;
    float4 _9341;
    if (_2826.style_face.w > 0.5)
    {
        _9341 = illumination_tex.sample(illumination_samp, _3983);
    }
    else
    {
        _9341 = float4(1.0, 0.5, 1.0, 0.0);
    }
    float _9358;
    if (_2826.style_face.x >= 0.0)
    {
        float4 _3772 = face_sdf.sample(face_samp, float2((_2826.style_face.y > 0.5) ? (1.0 - _3626.x) : _3626.x, _3626.y));
        float _3773 = _3772.x;
        float _3779 = fast::max(0.5 * fwidth(_3773), _2826.style_face.z);
        _9358 = smoothstep(_2826.style_face.x - _3779, _2826.style_face.x + _3779, _3773);
    }
    else
    {
        _9358 = -1.0;
    }
    float _3790 = (_2826.alpha_mode == 1u) ? _2826.alpha_cutoff : 0.0;
    float2 _3647 = _2826.uv_rot.zw;
    uint _4004 = uint(_3647.y);
    if (_3790 > 0.0)
    {
        bool _4010 = _3630.w >= _3790;
        bool _9267;
        if ((_4004 & 1u) != 0u)
        {
            float _4016 = fwidth(_3630.w);
            bool _9268;
            if ((((_4016 > 9.9999997473787516355514526367188e-06) && (_2826.base_color_factor.w >= _3790)) && (_3630.w > 0.0)) && (_3630.w < _2826.base_color_factor.w))
            {
                _9268 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_3630.w - _3790) / _4016) + 0.5, 0.0, 1.0);
            }
            else
            {
                _9268 = _4010;
            }
            _9267 = _9268;
        }
        else
        {
            _9267 = _4010;
        }
        if (!_9267)
        {
            discard_fragment();
        }
    }
    if ((_3647.x > 0.0) || ((_4004 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _3647.x) != ((_4004 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
    float3 _4097 = in.v_world_normal * rsqrt(fast::max(dot(in.v_world_normal, in.v_world_normal), 1.000000016862383526387164645044e-16));
    float3 _3815 = in.v_world_tangent.xyz - (_4097 * dot(_4097, in.v_world_tangent.xyz));
    float3 _4106 = _3815 * rsqrt(fast::max(dot(_3815, _3815), 1.000000016862383526387164645044e-16));
    float3 _3839 = (((_4106 * _3634.x) + ((cross(_4097, _4106) * in.v_world_tangent.w) * _3634.y)) * _2826.normal_scale) + (_4097 * _3634.z);
    float3 _4115 = _3839 * rsqrt(fast::max(dot(_3839, _3839), 1.000000016862383526387164645044e-16));
    float3 _9269;
    float3 _9270;
    if (!gl_FrontFacing)
    {
        _9270 = -_4115;
        _9269 = -_4097;
    }
    else
    {
        _9270 = _4115;
        _9269 = _4097;
    }
    float _3854 = fast::clamp(_3633.z * _2826.metallic_factor, 0.0, 1.0);
    float _3860 = fast::clamp(_3633.y * _2826.roughness_factor, 0.04500000178813934326171875, 1.0);
    float _3866 = mix(1.0, _3633.x, fast::clamp(_2826.occlusion_strength, 0.0, 1.0));
    float _9323;
    float _9324;
    float3 _9330;
    if ((any(_304.weather.xyz > float3(0.0)) && (_2826.shading_mode != 0u)) && (_2826.ext_pbr.w <= 0.0))
    {
        float3 _3659 = _9269;
        float _4142 = fast::max(_304.weather.x, 0.85000002384185791015625 * _304.weather.y);
        float3 _9287;
        float _9294;
        float3 _9304;
        if ((_4142 > 0.0) && (_3659.y > 0.0))
        {
            float _4167 = (((_4142 * smoothstep(0.0, 0.64999997615814208984375, _3659.y)) * _2826.porosity) * (1.0 - _3854)) * fast::clamp((_3860 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _4176 = mix(_3860, 0.119999997317790985107421875, 0.7799999713897705078125 * _4167);
            float _9295;
            float3 _9305;
            if (((_3659.y > 0.85000002384185791015625) && (_4142 > 0.449999988079071044921875)) && (_3854 < 1.0))
            {
                float2 _4189 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _4335 = floor(_4189);
                float2 _4337 = fract(_4189);
                float2 _4323 = (_4337 * _4337) * (float2(3.0) - (_4337 * 2.0));
                float3 _4376 = fract(_4335.xyx * 0.103100001811981201171875);
                float3 _4370 = _4376 + float3(dot(_4376, _4376.yzx + float3(33.3300018310546875)));
                float3 _4401 = fract((_4335 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _4395 = _4401 + float3(dot(_4401, _4401.yzx + float3(33.3300018310546875)));
                float3 _4426 = fract((_4335 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _4420 = _4426 + float3(dot(_4426, _4426.yzx + float3(33.3300018310546875)));
                float3 _4451 = fract((_4335 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _4445 = _4451 + float3(dot(_4451, _4451.yzx + float3(33.3300018310546875)));
                float2 _4196 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _4484 = floor(_4196);
                float2 _4486 = fract(_4196);
                float2 _4472 = (_4486 * _4486) * (float2(3.0) - (_4486 * 2.0));
                float3 _4525 = fract(_4484.xyx * 0.103100001811981201171875);
                float3 _4519 = _4525 + float3(dot(_4525, _4525.yzx + float3(33.3300018310546875)));
                float3 _4550 = fract((_4484 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _4544 = _4550 + float3(dot(_4550, _4550.yzx + float3(33.3300018310546875)));
                float3 _4575 = fract((_4484 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _4569 = _4575 + float3(dot(_4575, _4575.yzx + float3(33.3300018310546875)));
                float3 _4600 = fract((_4484 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _4594 = _4600 + float3(dot(_4600, _4600.yzx + float3(33.3300018310546875)));
                float _4199 = (0.7200000286102294921875 * mix(mix(fract((_4370.x + _4370.y) * _4370.z), fract((_4395.x + _4395.y) * _4395.z), _4323.x), mix(fract((_4420.x + _4420.y) * _4420.z), fract((_4445.x + _4445.y) * _4445.z), _4323.x), _4323.y)) + (0.2800000011920928955078125 * mix(mix(fract((_4519.x + _4519.y) * _4519.z), fract((_4544.x + _4544.y) * _4544.z), _4472.x), mix(fract((_4569.x + _4569.y) * _4569.z), fract((_4594.x + _4594.y) * _4594.z), _4472.x), _4472.y));
                float _4214 = ((1.0 - _3854) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _3659.y)) * smoothstep(_4199, _4199 + 0.12999999523162841796875, (_4142 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _9296;
                float3 _9306;
                if (_4214 > 0.0)
                {
                    float2 _9274;
                    do
                    {
                        float _4646 = _304.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_3710), length(_3713))));
                        if (_4646 <= 0.0)
                        {
                            _9274 = float2(0.0);
                            break;
                        }
                        float2 _4655 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _4624 = fast::clamp(float4(_304.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _4793 = fract(floor(_4655).xyx * 0.103100001811981201171875);
                        float3 _4787 = _4793 + float3(dot(_4793, _4793.yzx + float3(33.3300018310546875)));
                        float _4811 = fract((_4787.x + _4787.y) * _4787.z);
                        float2 _4750 = (fract(_4655) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4811) - float2(0.5)) * 0.180000007152557373046875);
                        float _4752 = length(_4750);
                        float _4756 = fract((_304.sun_color.w * 1.5499999523162841796875) + _4811);
                        float _4760 = _4752 - (0.310000002384185791015625 * _4756);
                        float _4765 = fast::clamp(1.0 - (abs(_4760) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _4786 = _4750 * (((_4624.x * (((smoothstep(0.0, 0.07999999821186065673828125, _4756) * (1.0 - _4756)) * _4765) * _4765)) * sin(_4760 * 84.0)) / fast::max(_4752, 0.001000000047497451305389404296875));
                        float2 _9271;
                        if (_4624.y > 0.0)
                        {
                            float2 _4675 = (_4655 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _4882 = fract(floor(_4675).xyx * 0.103100001811981201171875);
                            float3 _4876 = _4882 + float3(dot(_4882, _4882.yzx + float3(33.3300018310546875)));
                            float _4900 = fract((_4876.x + _4876.y) * _4876.z);
                            float2 _4839 = (fract(_4675) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4900) - float2(0.5)) * 0.180000007152557373046875);
                            float _4841 = length(_4839);
                            float _4845 = fract(((_304.sun_color.w * 1.4414999485015869140625) + 0.25) + _4900);
                            float _4849 = _4841 - (0.310000002384185791015625 * _4845);
                            float _4854 = fast::clamp(1.0 - (abs(_4849) * 10.5263156890869140625), 0.0, 1.0);
                            _9271 = _4786 + (_4839 * (((_4624.y * (((smoothstep(0.0, 0.07999999821186065673828125, _4845) * (1.0 - _4845)) * _4854) * _4854)) * sin(_4849 * 84.0)) / fast::max(_4841, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9271 = _4786;
                        }
                        float2 _9272;
                        if (_4624.z > 0.0)
                        {
                            float2 _4691 = (_4655 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _4971 = fract(floor(_4691).xyx * 0.103100001811981201171875);
                            float3 _4965 = _4971 + float3(dot(_4971, _4971.yzx + float3(33.3300018310546875)));
                            float _4989 = fract((_4965.x + _4965.y) * _4965.z);
                            float2 _4928 = (fract(_4691) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _4989) - float2(0.5)) * 0.180000007152557373046875);
                            float _4930 = length(_4928);
                            float _4934 = fract(((_304.sun_color.w * 1.65850007534027099609375) + 0.5) + _4989);
                            float _4938 = _4930 - (0.310000002384185791015625 * _4934);
                            float _4943 = fast::clamp(1.0 - (abs(_4938) * 10.5263156890869140625), 0.0, 1.0);
                            _9272 = _9271 + (_4928 * (((_4624.z * (((smoothstep(0.0, 0.07999999821186065673828125, _4934) * (1.0 - _4934)) * _4943) * _4943)) * sin(_4938 * 84.0)) / fast::max(_4930, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9272 = _9271;
                        }
                        float2 _9273;
                        if (_4624.w > 0.0)
                        {
                            float2 _4707 = (_4655 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _5060 = fract(floor(_4707).xyx * 0.103100001811981201171875);
                            float3 _5054 = _5060 + float3(dot(_5060, _5060.yzx + float3(33.3300018310546875)));
                            float _5078 = fract((_5054.x + _5054.y) * _5054.z);
                            float2 _5017 = (fract(_4707) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5078) - float2(0.5)) * 0.180000007152557373046875);
                            float _5019 = length(_5017);
                            float _5023 = fract(((_304.sun_color.w * 1.3329999446868896484375) + 0.75) + _5078);
                            float _5027 = _5019 - (0.310000002384185791015625 * _5023);
                            float _5032 = fast::clamp(1.0 - (abs(_5027) * 10.5263156890869140625), 0.0, 1.0);
                            _9273 = _9272 + (_5017 * (((_4624.w * (((smoothstep(0.0, 0.07999999821186065673828125, _5023) * (1.0 - _5023)) * _5032) * _5032)) * sin(_5027 * 84.0)) / fast::max(_5019, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9273 = _9272;
                        }
                        _9274 = _9273 * (0.3400000035762786865234375 * _4646);
                        break;
                    } while(false);
                    float2 _4124 = _9274;
                    _9306 = fast::normalize(mix(_9270, fast::normalize(float3(_4124.x, 1.0, _4124.y)), float3(_4214)));
                    _9296 = mix(_4176, 0.064999997615814208984375 + (0.07500000298023223876953125 * _304.weather.y), _4214);
                }
                else
                {
                    _9306 = _9270;
                    _9296 = _4176;
                }
                _9305 = _9306;
                _9295 = _9296;
            }
            else
            {
                _9305 = _9270;
                _9295 = _4176;
            }
            _9304 = _9305;
            _9294 = _9295;
            _9287 = _3630.xyz * (1.0 - (0.800000011920928955078125 * _4167));
        }
        else
        {
            _9304 = _9270;
            _9294 = _3860;
            _9287 = _3630.xyz;
        }
        float3 _9310;
        float _9311;
        float _9312;
        float3 _9313;
        if ((_304.weather.z > 0.0) && (_3659.y >= 0.0))
        {
            float2 _4263 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _4265 = _4263 * 1.60000002384185791015625;
            float2 _5093 = floor(_4265);
            float2 _5095 = fract(_4265);
            float2 _5081 = (_5095 * _5095) * (float2(3.0) - (_5095 * 2.0));
            float3 _5134 = fract(_5093.xyx * 0.103100001811981201171875);
            float3 _5128 = _5134 + float3(dot(_5134, _5134.yzx + float3(33.3300018310546875)));
            float3 _5159 = fract((_5093 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _5153 = _5159 + float3(dot(_5159, _5159.yzx + float3(33.3300018310546875)));
            float3 _5184 = fract((_5093 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _5178 = _5184 + float3(dot(_5184, _5184.yzx + float3(33.3300018310546875)));
            float3 _5209 = fract((_5093 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _5203 = _5209 + float3(dot(_5209, _5209.yzx + float3(33.3300018310546875)));
            float2 _4269 = _4263 * 7.5;
            float2 _5242 = floor(_4269);
            float2 _5244 = fract(_4269);
            float2 _5230 = (_5244 * _5244) * (float2(3.0) - (_5244 * 2.0));
            float3 _5283 = fract(_5242.xyx * 0.103100001811981201171875);
            float3 _5277 = _5283 + float3(dot(_5283, _5283.yzx + float3(33.3300018310546875)));
            float3 _5308 = fract((_5242 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _5302 = _5308 + float3(dot(_5308, _5308.yzx + float3(33.3300018310546875)));
            float3 _5333 = fract((_5242 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _5327 = _5333 + float3(dot(_5333, _5333.yzx + float3(33.3300018310546875)));
            float3 _5358 = fract((_5242 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _5352 = _5358 + float3(dot(_5358, _5358.yzx + float3(33.3300018310546875)));
            float _4277 = ((0.7200000286102294921875 * mix(mix(fract((_5128.x + _5128.y) * _5128.z), fract((_5153.x + _5153.y) * _5153.z), _5081.x), mix(fract((_5178.x + _5178.y) * _5178.z), fract((_5203.x + _5203.y) * _5203.z), _5081.x), _5081.y)) + (0.2800000011920928955078125 * mix(mix(fract((_5277.x + _5277.y) * _5277.z), fract((_5302.x + _5302.y) * _5302.z), _5230.x), mix(fract((_5327.x + _5327.y) * _5327.z), fract((_5352.x + _5352.y) * _5352.z), _5230.x), _5230.y))) - 0.5;
            float _4279 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _304.weather.z) + (_4277 * 0.2700000107288360595703125);
            float _4292 = smoothstep(_4279 - 0.10999999940395355224609375, _4279 + 0.10999999940395355224609375, dot(_9269, fast::normalize(float3(_304.hemi_sky.w, 1.0, _304.hemi_ground.w)))) * fast::clamp(_304.weather.z * 4.0, 0.0, 1.0);
            _9313 = fast::normalize(mix(_9304, _9269, float3(0.699999988079071044921875 * _4292)));
            _9312 = _3854 * (1.0 - _4292);
            _9311 = mix(_9294, 0.4600000083446502685546875, _4292);
            _9310 = mix(_9287, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_4292));
        }
        else
        {
            _9313 = _9304;
            _9312 = _3854;
            _9311 = _9294;
            _9310 = _9287;
        }
        _3630.x = _9310.x;
        _3630.y = _9310.y;
        _3630.z = _9310.z;
        _9330 = _9313;
        _9324 = _9311;
        _9323 = _9312;
    }
    else
    {
        _9330 = _9270;
        _9324 = _3860;
        _9323 = _3854;
    }
    float _9334;
    if (((_2826.alpha_mode == 0u) && (_2826.shading_mode != 0u)) && (_2826.ext_pbr.w <= 0.0))
    {
        float3 _3668 = _9269;
        float3 _9325;
        float _9326;
        do
        {
            if ((_304.art_moss_amount.w <= 0.0) || (_9323 >= 1.0))
            {
                _9326 = _9324;
                _9325 = _3630.xyz;
                break;
            }
            float _5396 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _3668.y);
            if (_5396 <= 0.0)
            {
                _9326 = _9324;
                _9325 = _3630.xyz;
                break;
            }
            float2 _5408 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
            float2 _5450 = floor(_5408);
            float2 _5452 = fract(_5408);
            float2 _5438 = (_5452 * _5452) * (float2(3.0) - (_5452 * 2.0));
            float3 _5491 = fract(_5450.xyx * 0.103100001811981201171875);
            float3 _5485 = _5491 + float3(dot(_5491, _5491.yzx + float3(33.3300018310546875)));
            float3 _5516 = fract((_5450 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _5510 = _5516 + float3(dot(_5516, _5516.yzx + float3(33.3300018310546875)));
            float3 _5541 = fract((_5450 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _5535 = _5541 + float3(dot(_5541, _5541.yzx + float3(33.3300018310546875)));
            float3 _5566 = fract((_5450 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _5560 = _5566 + float3(dot(_5566, _5566.yzx + float3(33.3300018310546875)));
            float _5421 = fast::clamp(((_304.art_moss_amount.w * _5396) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_5485.x + _5485.y) * _5485.z), fract((_5510.x + _5510.y) * _5510.z), _5438.x), mix(fract((_5535.x + _5535.y) * _5535.z), fract((_5560.x + _5560.y) * _5560.z), _5438.x), _5438.y)))) * (1.0 - fast::clamp(_9323, 0.0, 1.0)), 0.0, 1.0);
            _9326 = mix(_9324, fast::max(_9324, 0.7799999713897705078125), _5421);
            _9325 = mix(_3630.xyz, _304.art_moss_amount.xyz, float3(_5421 * 0.7200000286102294921875));
            break;
        } while(false);
        _3630.x = _9325.x;
        _3630.y = _9325.y;
        _3630.z = _9325.z;
        _9334 = _9326;
    }
    else
    {
        _9334 = _9324;
    }
    bool _3942 = _2826.shading_mode == 3u;
    float3 _3677 = _3630.xyz;
    float4 _9548;
    do
    {
        int _5673 = int(_2826.style_art.x);
        float3 _9370;
        do
        {
            if (_5673 == 9)
            {
                float3 _5948 = cross(_3710, _3713);
                float3 _5978 = _5948 * rsqrt(fast::max(dot(_5948, _5948), 1.000000016862383526387164645044e-16));
                _9370 = select(_5978, -_5978, bool3(dot(_5978, _9269) < 0.0));
                break;
            }
            float3 _5966 = mix(_9269, _9330, float3((_5673 == 8) ? 0.3400000035762786865234375 : 0.12999999523162841796875));
            _9370 = _5966 * rsqrt(fast::max(dot(_5966, _5966), 1.000000016862383526387164645044e-16));
            break;
        } while(false);
        float3 _5684 = _304.camera_pos.xyz - in.v_world_pos;
        float3 _5695 = select(_5684 * rsqrt(fast::max(dot(_5684, _5684), 1.000000016862383526387164645044e-16)), -_319.forward_falloff.xyz, bool3(_2826.style_art.w > 0.5));
        if (_2826.shading_mode == 0u)
        {
            float3 _5700 = _3630.xyz + _3741;
            float3 _5597 = _5684;
            float3 _9547;
            do
            {
                float _6021 = fast::clamp(_304.art_haze_amount.w, 0.0, 1.0);
                if (_6021 > 0.0)
                {
                    float _6027 = fast::max(_319.forward_falloff.w, 0.0);
                    float _6033 = fast::clamp((-_5597.y) * _6027, -40.0, 40.0);
                    float _6098 = fast::clamp(dot(-_5695, _304.sun_dir_and_intensity.xyz), 0.0, 1.0);
                    float _6101 = _6098 * _6098;
                    float _6104 = _6101 * _6101;
                    _9547 = mix((mix(select(_304.art_haze_amount.xyz, _304.fog_color_density.xyz, bool3((_304.flags & 1u) != 0u)), _304.art_haze_amount.xyz, float3(_6021)) + (((_304.sun_color.xyz * fast::min(fast::max(_304.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_6104 * _6104))) * 1.0, _5700, float3(exp(-fast::clamp((((((((_304.flags & 1u) != 0u) ? fast::max(_304.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _6021))) + (_6021 * 0.02199999988079071044921875)) * exp(fast::clamp((_319.right_base.w - _304.camera_pos.y) * _6027, -40.0, 40.0))) * length(_5684)) * ((abs(_6033) < 0.001000000047497451305389404296875) ? (1.0 - (_6033 * 0.5)) : ((1.0 - exp(-_6033)) / _6033)), 0.0, 60.0))));
                    break;
                }
                float3 _9546;
                if (((_304.flags & 1u) != 0u) && (_304.fog_color_density.w > 0.0))
                {
                    float _6148 = fast::max(_319.forward_falloff.w, 0.0);
                    float _6154 = fast::clamp((-_5597.y) * _6148, -40.0, 40.0);
                    _9546 = mix((_304.fog_color_density.xyz + (((_304.sun_color.xyz * _304.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_5695, _304.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _5700, float3(exp(((-(_304.fog_color_density.w * exp(fast::clamp((_319.right_base.w - _304.camera_pos.y) * _6148, -40.0, 40.0)))) * length(_5684)) * ((abs(_6154) < 0.001000000047497451305389404296875) ? (1.0 - (_6154 * 0.5)) : ((1.0 - exp(-_6154)) / _6154)))));
                }
                else
                {
                    _9546 = _5700;
                }
                _9547 = _9546;
                break;
            } while(false);
            _9548 = float4(_9547, 1.0);
            break;
        }
        float _9433;
        if ((_304.flags & 4u) != 0u)
        {
            _9433 = _3866 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _304.inv_screen), level(0.0)).w, fast::clamp(_304.ao_strength, 0.0, 1.0));
        }
        else
        {
            _9433 = _3866;
        }
        float _6223 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _9422;
        do
        {
            float _6267 = dot(in.v_world_pos - _304.camera_pos.xyz, _319.forward_falloff.xyz);
            if (_6267 >= _319.splits.w)
            {
                _9422 = 1.0;
                break;
            }
            int _6288 = (_6267 > _319.splits.z) ? 3 : ((_6267 > _319.splits.y) ? 2 : int(_6267 > _319.splits.x));
            float4x4 _6239 = transpose(_319.cascade_vp[_6288]);
            float _9390;
            do
            {
                float _6385 = (_6288 < 0) ? _304.shadow_texel_bias.z : _304.shadow_texel_bias.x;
                float _9372;
                if (_6288 < 0)
                {
                    float _6397 = fast::max(_304.lamp_dir_outer[_304.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _9372 = (((fast::max(0.0, (_319.cascade_vp[_6288] * float4(in.v_world_pos, 1.0)).w) * _6385) * 2.0) * sqrt(fast::clamp(1.0 - (_6397 * _6397), 0.0, 1.0))) / _6397;
                }
                else
                {
                    _9372 = _319.world_texel[max(0, _6288)];
                }
                float4 _6444 = _319.cascade_vp[_6288] * float4(in.v_world_pos + (_9269 * ((_9372 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9269, _304.sun_dir_and_intensity.xyz) * dot(_9269, _304.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _6347 = _6444;
                if (_6347.w <= 0.0)
                {
                    _9390 = 1.0;
                    break;
                }
                float3 _6455 = _6444.xyz / float3(_6347.w);
                float3 _6348 = _6455;
                float2 _6460 = (_6455.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_6460 < float2(0.0)) || any(_6460 > float2(1.0))) || (_6348.z < 0.0)) || (_6348.z > 1.0))
                {
                    _9390 = 1.0;
                    break;
                }
                float4 _6484 = _319.cascade_vp[_6288] * float4(_3710, 0.0);
                float4 _6350 = _6484;
                float4 _6491 = _319.cascade_vp[_6288] * float4(_3713, 0.0);
                float4 _6351 = _6491;
                float3 _6352 = (_6484.xyz - (_6455 * _6350.w)) * float3(0.5, -0.5, 1.0);
                float3 _6353 = (_6491.xyz - (_6455 * _6351.w)) * float3(0.5, -0.5, 1.0);
                float _6518 = (_6352.x * _6353.y) - (_6352.y * _6353.x);
                float2 _6550 = select(fast::clamp(float2((_6352.z * _6353.y) - (_6352.y * _6353.z), (_6352.x * _6353.z) - (_6352.z * _6353.x)) / float2(_6518), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6518) < 9.9999999600419720025001879548654e-13));
                float _6567 = (_6348.z - ((_6288 < 0) ? _304.shadow_texel_bias.w : _304.shadow_texel_bias.y)) - dot(abs(_6550), float2(_6385) * 0.550000011920928955078125);
                float _9379;
                if ((_319.up_pcss.w > 0.0) && (_6288 <= 0))
                {
                    float _9374;
                    float _9375;
                    _9375 = 0.0;
                    _9374 = 0.0;
                    float _9549;
                    float _9550;
                    for (int _9373 = 0; _9373 < 16; _9375 = _9550, _9374 = _9549, _9373++)
                    {
                        float _6696 = (float(_9373) * 2.3999631404876708984375) + _6223;
                        float2 _6585 = (float2(cos(_6696), sin(_6696)) * sqrt((float(_9373) + 0.5) * 0.0625)) * (6.0 * _6385);
                        float2 _6588 = _6460 + _6585;
                        float _9385;
                        do
                        {
                            if (_6288 < 0)
                            {
                                _9385 = spot_depth.sample(spot_samp, _6588, level(0.0)).x;
                                break;
                            }
                            float3 _6731 = float3(_6588, float(_6288));
                            _9385 = sun_depth.sample(sun_samp, _6731.xy, uint(rint(_6731.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_9385 < (_6567 + dot(_6550, _6585)))
                        {
                            _9550 = _9375 + ((_6288 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9385 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _304.lamp_pos_radius[min(5u, _304.shadow_lamp)].w)))))) : _9385);
                            _9549 = _9374 + 1.0;
                        }
                        else
                        {
                            _9550 = _9375;
                            _9549 = _9374;
                        }
                    }
                    float _9380;
                    if (_9374 > 0.0)
                    {
                        float _6630 = _9375 / _9374;
                        _9380 = fast::clamp(0.800000011920928955078125 + (((_6288 < 0) ? ((_6347.w - _6630) / fast::max(_6630, 0.1500000059604644775390625)) : ((_6348.z - _6630) / length(_6239[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _9380 = 1.7000000476837158203125;
                    }
                    _9379 = _9380;
                }
                else
                {
                    _9379 = 1.7000000476837158203125;
                }
                float _9377;
                _9377 = 0.0;
                float _6680;
                for (int _9376 = 0; _9376 < 16; _9377 = _6680, _9376++)
                {
                    float _6743 = (float(_9376) * 2.3999631404876708984375) + _6223;
                    float2 _6667 = (float2(cos(_6743), sin(_6743)) * sqrt((float(_9376) + 0.5) * 0.0625)) * (_6385 * _9379);
                    float2 _6675 = _6460 + _6667;
                    float _9382;
                    do
                    {
                        if (_6288 < 0)
                        {
                            _9382 = spot_depth.sample(spot_samp, _6675, level(0.0)).x;
                            break;
                        }
                        float3 _6778 = float3(_6675, float(_6288));
                        _9382 = sun_depth.sample(sun_samp, _6778.xy, uint(rint(_6778.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _6680 = _9377 + step(_6567 + dot(_6550, _6667), _9382);
                }
                _9390 = _9377 * 0.0625;
                break;
            } while(false);
            float _6311 = smoothstep(_319.splits[_6288] * 0.89999997615814208984375, _319.splits[_6288], _6267);
            float _9421;
            if (_6311 > 0.0)
            {
                float _9420;
                if (_6288 < 3)
                {
                    int _6319 = _6288 + 1;
                    int _6321 = _6288 + 1;
                    float4x4 _6249 = transpose(_319.cascade_vp[_6321]);
                    float _9409;
                    do
                    {
                        float _6828 = (_6319 < 0) ? _304.shadow_texel_bias.z : _304.shadow_texel_bias.x;
                        float _9391;
                        if (_6319 < 0)
                        {
                            float _6840 = fast::max(_304.lamp_dir_outer[_304.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _9391 = (((fast::max(0.0, (_319.cascade_vp[_6321] * float4(in.v_world_pos, 1.0)).w) * _6828) * 2.0) * sqrt(fast::clamp(1.0 - (_6840 * _6840), 0.0, 1.0))) / _6840;
                        }
                        else
                        {
                            _9391 = _319.world_texel[max(0, _6319)];
                        }
                        float4 _6887 = _319.cascade_vp[_6321] * float4(in.v_world_pos + (_9269 * ((_9391 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9269, _304.sun_dir_and_intensity.xyz) * dot(_9269, _304.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _6790 = _6887;
                        if (_6790.w <= 0.0)
                        {
                            _9409 = 1.0;
                            break;
                        }
                        float3 _6898 = _6887.xyz / float3(_6790.w);
                        float3 _6791 = _6898;
                        float2 _6903 = (_6898.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_6903 < float2(0.0)) || any(_6903 > float2(1.0))) || (_6791.z < 0.0)) || (_6791.z > 1.0))
                        {
                            _9409 = 1.0;
                            break;
                        }
                        float4 _6927 = _319.cascade_vp[_6321] * float4(_3710, 0.0);
                        float4 _6793 = _6927;
                        float4 _6934 = _319.cascade_vp[_6321] * float4(_3713, 0.0);
                        float4 _6794 = _6934;
                        float3 _6795 = (_6927.xyz - (_6898 * _6793.w)) * float3(0.5, -0.5, 1.0);
                        float3 _6796 = (_6934.xyz - (_6898 * _6794.w)) * float3(0.5, -0.5, 1.0);
                        float _6961 = (_6795.x * _6796.y) - (_6795.y * _6796.x);
                        float2 _6993 = select(fast::clamp(float2((_6795.z * _6796.y) - (_6795.y * _6796.z), (_6795.x * _6796.z) - (_6795.z * _6796.x)) / float2(_6961), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6961) < 9.9999999600419720025001879548654e-13));
                        float _7010 = (_6791.z - ((_6319 < 0) ? _304.shadow_texel_bias.w : _304.shadow_texel_bias.y)) - dot(abs(_6993), float2(_6828) * 0.550000011920928955078125);
                        float _9398;
                        if ((_319.up_pcss.w > 0.0) && (_6319 <= 0))
                        {
                            float _9393;
                            float _9394;
                            _9394 = 0.0;
                            _9393 = 0.0;
                            float _9554;
                            float _9555;
                            for (int _9392 = 0; _9392 < 16; _9394 = _9555, _9393 = _9554, _9392++)
                            {
                                float _7139 = (float(_9392) * 2.3999631404876708984375) + _6223;
                                float2 _7028 = (float2(cos(_7139), sin(_7139)) * sqrt((float(_9392) + 0.5) * 0.0625)) * (6.0 * _6828);
                                float2 _7031 = _6903 + _7028;
                                float _9404;
                                do
                                {
                                    if (_6319 < 0)
                                    {
                                        _9404 = spot_depth.sample(spot_samp, _7031, level(0.0)).x;
                                        break;
                                    }
                                    float3 _7174 = float3(_7031, float(_6319));
                                    _9404 = sun_depth.sample(sun_samp, _7174.xy, uint(rint(_7174.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_9404 < (_7010 + dot(_6993, _7028)))
                                {
                                    _9555 = _9394 + ((_6319 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9404 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _304.lamp_pos_radius[min(5u, _304.shadow_lamp)].w)))))) : _9404);
                                    _9554 = _9393 + 1.0;
                                }
                                else
                                {
                                    _9555 = _9394;
                                    _9554 = _9393;
                                }
                            }
                            float _9399;
                            if (_9393 > 0.0)
                            {
                                float _7073 = _9394 / _9393;
                                _9399 = fast::clamp(0.800000011920928955078125 + (((_6319 < 0) ? ((_6790.w - _7073) / fast::max(_7073, 0.1500000059604644775390625)) : ((_6791.z - _7073) / length(_6249[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _9399 = 1.7000000476837158203125;
                            }
                            _9398 = _9399;
                        }
                        else
                        {
                            _9398 = 1.7000000476837158203125;
                        }
                        float _9396;
                        _9396 = 0.0;
                        float _7123;
                        for (int _9395 = 0; _9395 < 16; _9396 = _7123, _9395++)
                        {
                            float _7186 = (float(_9395) * 2.3999631404876708984375) + _6223;
                            float2 _7110 = (float2(cos(_7186), sin(_7186)) * sqrt((float(_9395) + 0.5) * 0.0625)) * (_6828 * _9398);
                            float2 _7118 = _6903 + _7110;
                            float _9401;
                            do
                            {
                                if (_6319 < 0)
                                {
                                    _9401 = spot_depth.sample(spot_samp, _7118, level(0.0)).x;
                                    break;
                                }
                                float3 _7221 = float3(_7118, float(_6319));
                                _9401 = sun_depth.sample(sun_samp, _7221.xy, uint(rint(_7221.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _7123 = _9396 + step(_7010 + dot(_6993, _7110), _9401);
                        }
                        _9409 = _9396 * 0.0625;
                        break;
                    } while(false);
                    _9420 = _9409;
                }
                else
                {
                    _9420 = 1.0;
                }
                _9421 = mix(_9390, _9420, _6311);
            }
            else
            {
                _9421 = _9390;
            }
            _9422 = _9421;
            break;
        } while(false);
        float _5748 = ((_304.flags & 2u) != 0u) ? _9422 : 1.0;
        float _9460;
        if ((_304.flags & 32u) != 0u)
        {
            _9460 = _5748 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _304.inv_screen), level(0.0)).x;
        }
        else
        {
            _9460 = _5748;
        }
        float3 _9469;
        if ((_304.flags & 8u) != 0u)
        {
            float3 _9470;
            _9470 = float3(0.0);
            float3 _5807;
            for (uint _9423 = 0u; _9423 < min(6u, _304.lamp_count); _9470 = _5807, _9423++)
            {
                float3 _7249 = _304.lamp_pos_radius[_9423].xyz - in.v_world_pos;
                float _7253 = fast::max(dot(_7249, _7249), 9.9999999747524270787835121154785e-07);
                float3 _7257 = _7249 * rsqrt(_7253);
                float _7266 = _7253 / fast::max(_304.lamp_pos_radius[_9423].w * _304.lamp_pos_radius[_9423].w, 9.9999999747524270787835121154785e-07);
                float _7271 = fast::clamp(1.0 - (_7266 * _7266), 0.0, 1.0);
                float _7277 = (_7271 * _7271) / fast::max(_7253, 0.00999999977648258209228515625);
                float _9522;
                if (_304.lamp_inner_spot[_9423].y > 0.5)
                {
                    float _7303 = _7277 * smoothstep(_304.lamp_dir_outer[_9423].w, fast::max(_304.lamp_dir_outer[_9423].w + 9.9999997473787516355514526367188e-06, _304.lamp_inner_spot[_9423].x), dot(-_7257, _304.lamp_dir_outer[_9423].xyz));
                    float _9523;
                    if (_9423 == _304.shadow_lamp)
                    {
                        float _9512;
                        do
                        {
                            float _7380 = fast::max(_304.lamp_dir_outer[_304.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _7427 = _304.spot_light_vp * float4(in.v_world_pos + (_9269 * ((((((fast::max(0.0, (_304.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _304.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_7380 * _7380), 0.0, 1.0))) / _7380) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9269, _7257) * dot(_9269, _7257)), 0.0, 1.0)))), 1.0);
                            float4 _7330 = _7427;
                            if (_7330.w <= 0.0)
                            {
                                _9512 = 1.0;
                                break;
                            }
                            float3 _7438 = _7427.xyz / float3(_7330.w);
                            float3 _7331 = _7438;
                            float2 _7443 = (_7438.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_7443 < float2(0.0)) || any(_7443 > float2(1.0))) || (_7331.z < 0.0)) || (_7331.z > 1.0))
                            {
                                _9512 = 1.0;
                                break;
                            }
                            float4 _7467 = _304.spot_light_vp * float4(_3710, 0.0);
                            float4 _7333 = _7467;
                            float4 _7474 = _304.spot_light_vp * float4(_3713, 0.0);
                            float4 _7334 = _7474;
                            float3 _7335 = (_7467.xyz - (_7438 * _7333.w)) * float3(0.5, -0.5, 1.0);
                            float3 _7336 = (_7474.xyz - (_7438 * _7334.w)) * float3(0.5, -0.5, 1.0);
                            float _7501 = (_7335.x * _7336.y) - (_7335.y * _7336.x);
                            float2 _7533 = select(fast::clamp(float2((_7335.z * _7336.y) - (_7335.y * _7336.z), (_7335.x * _7336.z) - (_7335.z * _7336.x)) / float2(_7501), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7501) < 9.9999999600419720025001879548654e-13));
                            float _7550 = (_7331.z - _304.shadow_texel_bias.w) - dot(abs(_7533), float2(_304.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _9501;
                            if (_319.up_pcss.w > 0.0)
                            {
                                float _9496;
                                float _9497;
                                _9497 = 0.0;
                                _9496 = 0.0;
                                float _9581;
                                float _9582;
                                for (int _9495 = 0; _9495 < 16; _9497 = _9582, _9496 = _9581, _9495++)
                                {
                                    float _7704;
                                    float _7679 = (float(_9495) * 2.3999631404876708984375) + _6223;
                                    float2 _7568 = (float2(cos(_7679), sin(_7679)) * sqrt((float(_9495) + 0.5) * 0.0625)) * (6.0 * _304.shadow_texel_bias.z);
                                    do
                                    {
                                        _7704 = spot_depth.sample(spot_samp, (_7443 + _7568), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_7704 < (_7550 + dot(_7533, _7568)))
                                    {
                                        _9582 = _9497 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7704 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _304.lamp_pos_radius[min(5u, _304.shadow_lamp)].w))))));
                                        _9581 = _9496 + 1.0;
                                    }
                                    else
                                    {
                                        _9582 = _9497;
                                        _9581 = _9496;
                                    }
                                }
                                float _9502;
                                if (_9496 > 0.0)
                                {
                                    float _7613 = _9497 / _9496;
                                    _9502 = fast::clamp(0.800000011920928955078125 + (((_7330.w - _7613) / fast::max(_7613, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _9502 = 1.7000000476837158203125;
                                }
                                _9501 = _9502;
                            }
                            else
                            {
                                _9501 = 1.7000000476837158203125;
                            }
                            float _9499;
                            _9499 = 0.0;
                            float _7663;
                            for (int _9498 = 0; _9498 < 16; _9499 = _7663, _9498++)
                            {
                                float _7751;
                                float _7726 = (float(_9498) * 2.3999631404876708984375) + _6223;
                                float2 _7650 = (float2(cos(_7726), sin(_7726)) * sqrt((float(_9498) + 0.5) * 0.0625)) * (_304.shadow_texel_bias.z * _9501);
                                do
                                {
                                    _7751 = spot_depth.sample(spot_samp, (_7443 + _7650), level(0.0)).x;
                                    break;
                                } while(false);
                                _7663 = _9499 + step(_7550 + dot(_7533, _7650), _7751);
                            }
                            _9512 = _9499 * 0.0625;
                            break;
                        } while(false);
                        _9523 = _7303 * _9512;
                    }
                    else
                    {
                        _9523 = _7303;
                    }
                    _9522 = _9523;
                }
                else
                {
                    _9522 = _7277;
                }
                _5807 = _9470 + (((_304.lamp_color_intensity[_9423].xyz * _304.lamp_color_intensity[_9423].w) * _9522) * fast::clamp(0.1500000059604644775390625 + dot(_9370, _7257), 0.0, 1.0));
            }
            _9469 = _9470;
        }
        else
        {
            _9469 = float3(0.0);
        }
        float3 _5816 = reflect(-_5695, _9370);
        float3 _5622 = _9370;
        float3 _7781 = mix(_304.hemi_ground.xyz, _304.hemi_sky.xyz, float3((_5622.y * 0.5) + 0.5));
        float3 _9424;
        do
        {
            if (_304.weather.w <= 0.0)
            {
                _9424 = _7781;
                break;
            }
            _9424 = mix(_7781, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_7781, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_304.weather.w));
            break;
        } while(false);
        float3 _5624 = _5816;
        float3 _7821 = mix(_304.hemi_ground.xyz, _304.hemi_sky.xyz, float3((_5624.y * 0.5) + 0.5));
        float3 _9425;
        do
        {
            if (_304.weather.w <= 0.0)
            {
                _9425 = _7821;
                break;
            }
            _9425 = mix(_7821, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_7821, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_304.weather.w));
            break;
        } while(false);
        float3 _9463;
        float3 _9465;
        if ((_304.flags & 16u) != 0u)
        {
            float3 _5625 = _9370;
            float3 _7937 = ((((_304.sh[0].xyz * 0.2820949852466583251953125) + ((((_304.sh[1].xyz * _5625.y) + (_304.sh[2].xyz * _5625.z)) + (_304.sh[3].xyz * _5625.x)) * 0.48860299587249755859375)) + (((((_304.sh[4].xyz * _5625.x) * _5625.y) + ((_304.sh[5].xyz * _5625.y) * _5625.z)) + ((_304.sh[7].xyz * _5625.x) * _5625.z)) * 1.09254801273345947265625)) + ((_304.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _5625.z) * _5625.z) - 1.0))) + ((_304.sh[8].xyz * 0.546274006366729736328125) * ((_5625.x * _5625.x) - (_5625.y * _5625.y)));
            float3 _7938 = fast::max(float3(0.0), _7937);
            float3 _9426;
            do
            {
                if (_304.weather.w <= 0.0)
                {
                    _9426 = _7938;
                    break;
                }
                _9426 = mix(_7938, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_7938, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_304.weather.w));
                break;
            } while(false);
            _9465 = env_tex.sample(env_samp, _5816, level(_9334 * _304.max_lod)).xyz * _304.ibl_strength;
            _9463 = (_9426 * _304.ibl_strength) * float3(0.3183098733425140380859375);
        }
        else
        {
            _9465 = _9425;
            _9463 = _9424;
        }
        float4 _5627 = _2826.style_art;
        float3 _5629 = _9370;
        float4 _5639 = _9341;
        int _8030 = int(_5627.x);
        float _8036 = fast::max(0.0, _304.sun_dir_and_intensity.w);
        float3 _8047 = mix(float3(1.0), _304.sun_color.xyz, float3(0.670000016689300537109375)) * ((1.35000002384185791015625 * _8036) / (_8036 + 1.35000002384185791015625));
        float _8050 = dot(_9370, _304.sun_dir_and_intensity.xyz);
        float _8054 = fast::clamp(dot(_9370, _5695), 0.0, 1.0);
        float3 _8058 = _304.sun_dir_and_intensity.xyz + _5695;
        float _8061 = fast::clamp(dot(_9370, _8058 * rsqrt(fast::max(dot(_8058, _8058), 1.000000016862383526387164645044e-16))), 0.0, 1.0);
        float _8066 = fast::clamp(0.5 + (0.5 * _5629.y), 0.0, 1.0);
        float3 _8070 = fast::min(_9463, float3(1.2000000476837158203125)) * _3630.xyz;
        float3 _8072 = fast::max(float3(0.0), _3630.xyz);
        float3 _7974 = _8072;
        float3 _8077 = mix(float3(0.63999998569488525390625, 0.810000002384185791015625, 1.0), float3(1.0, 0.86000001430511474609375, 0.560000002384185791015625), float3(fast::clamp(_8050 + 0.119999997317790985107421875, 0.0, 1.0)));
        float3 _9472;
        if (_8030 == 1)
        {
            float _8087 = (_5639.y - 0.5) * 1.25;
            float _8095 = ((_9358 >= 0.0) ? _9358 : smoothstep(_8087 + 0.096999995410442352294921875, _8087 + 0.16299998760223388671875, _8050)) * smoothstep(0.329999983310699462890625, 0.689999997615814208984375, _9460);
            float _8126 = mix(0.986999988555908203125, 0.89999997615814208984375, _9334);
            _9472 = mix(((((mix((_8072 * float3(0.4000000059604644775390625, 0.36000001430511474609375, 0.569999992847442626953125)) + float3(0.01400000043213367462158203125, 0.01400000043213367462158203125, 0.03599999845027923583984375), _8072 * (float3(0.2800000011920928955078125, 0.2599999904632568359375, 0.310000002384185791015625) + _8047), float3(_8095)) + (_8070 * 0.119999997317790985107421875)) * mix(0.4600000083446502685546875, 1.0, _9433)) + ((float3(1.0, 0.319999992847442626953125, 0.1599999964237213134765625) * _8072) * ((0.300000011920928955078125 * _8095) * (1.0 - _8095)))) + (((((_8047 * (smoothstep(_8126 - 0.006000000052154064178466796875, _8126 + 0.006000000052154064178466796875, _8061) * (1.0 - (_9334 * 0.87999999523162841796875)))) * _5639.x) * (0.23999999463558197021484375 + (0.64999997615814208984375 * _9323))) + (((_8077 * smoothstep(0.624000012874603271484375, 0.696000039577484130859375, 1.0 - _8054)) * (0.23999999463558197021484375 + (0.1599999964237213134765625 * _8066))) * _5639.z)) * _8095)) + ((fast::min(_9465, float3(1.39999997615814208984375)) * (_9323 * 0.3400000035762786865234375)) * (float3(0.180000007152557373046875) + _8072)), float3(0.010999999940395355224609375, 0.006000000052154064178466796875, 0.02199999988079071044921875), float3(_5639.w));
        }
        else
        {
            float3 _9473;
            if (_8030 == 2)
            {
                float _8187 = ((_8050 * 0.5) + 0.5) * (0.439999997615814208984375 + (0.560000002384185791015625 * _9460));
                float _8456 = smoothstep(0.70500004291534423828125, 0.75499999523162841796875, _8187);
                _9473 = ((((_8072 * (float3(0.37000000476837158203125, 0.319999992847442626953125, 0.449999988079071044921875) + (_8047 * ((float3(0.4099999964237213134765625, 0.4799999892711639404296875, 0.4099999964237213134765625) * smoothstep(0.394999980926513671875, 0.444999992847442626953125, _8187)) + (float3(0.61000001430511474609375, 0.540000021457672119140625, 0.4000000059604644775390625) * _8456))))) + (_8070 * 0.119999997317790985107421875)) * (0.519999980926513671875 + (0.4799999892711639404296875 * _9433))) + float3(0.01600000075995922088623046875, 0.00999999977648258209228515625, 0.02300000004470348358154296875)) + (_8077 * (((_8456 * step(0.9700000286102294921875, _8061)) * (0.20999999344348907470703125 + (0.2599999904632568359375 * _9323))) * (1.0 - _9334)));
            }
            else
            {
                float3 _9474;
                if (_8030 == 3)
                {
                    _9474 = (mix((_8072 * float3(0.4900000095367431640625, 0.4900000095367431640625, 0.769999980926513671875)) + float3(0.0500000007450580596923828125, 0.0529999993741512298583984375, 0.112999998033046722412109375), (_8072 * (float3(0.4000000059604644775390625) + (_8047 * 0.980000019073486328125))) + float3(0.075999997556209564208984375, 0.067639999091625213623046875, 0.05471999943256378173828125), float3(smoothstep(0.097999997437000274658203125, 0.1419999897480010986328125, _8050) * smoothstep(0.430000007152557373046875, 0.670000016689300537109375, _9460))) * (0.839999973773956298828125 + (0.1599999964237213134765625 * _9433))) + (_8070 * 0.0500000007450580596923828125);
                }
                else
                {
                    float3 _9475;
                    if (_8030 == 8)
                    {
                        float3 _8017 = _304.sun_dir_and_intensity.xyz;
                        float3 _8496 = cross(select(float3(1.0, 0.0, 0.0), float3(0.0, 1.0, 0.0), bool3(abs(_8017.y) < 0.980000019073486328125)), _304.sun_dir_and_intensity.xyz);
                        float3 _8536 = _8496 * rsqrt(fast::max(dot(_8496, _8496), 1.000000016862383526387164645044e-16));
                        float2 _8506 = float2(dot(in.v_world_pos, _8536), dot(in.v_world_pos, cross(_304.sun_dir_and_intensity.xyz, _8536)));
                        float2 _8508 = float2(0.086000002920627593994140625, 0.032999999821186065673828125) * _5627.y;
                        float2 _8512 = (_8506 * 1.08000004291534423828125) + _8508;
                        float2 _8546 = floor(_8512);
                        float2 _8548 = fract(_8512);
                        float2 _8538 = (_8548 * _8548) * (float2(3.0) - (_8548 * 2.0));
                        float3 _8584 = fract(_8546.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8578 = _8584 + float3(dot(_8584, _8584.yzx + float3(33.3300018310546875)));
                        float3 _8609 = fract((_8546 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8603 = _8609 + float3(dot(_8609, _8609.yzx + float3(33.3300018310546875)));
                        float3 _8634 = fract((_8546 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8628 = _8634 + float3(dot(_8634, _8634.yzx + float3(33.3300018310546875)));
                        float3 _8659 = fract((_8546 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8653 = _8659 + float3(dot(_8659, _8659.yzx + float3(33.3300018310546875)));
                        float2 _8518 = (_8506 * 3.2000000476837158203125) - (_8508 * 1.39999997615814208984375);
                        float2 _8687 = floor(_8518);
                        float2 _8689 = fract(_8518);
                        float2 _8679 = (_8689 * _8689) * (float2(3.0) - (_8689 * 2.0));
                        float3 _8725 = fract(_8687.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8719 = _8725 + float3(dot(_8725, _8725.yzx + float3(33.3300018310546875)));
                        float3 _8750 = fract((_8687 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8744 = _8750 + float3(dot(_8750, _8750.yzx + float3(33.3300018310546875)));
                        float3 _8775 = fract((_8687 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8769 = _8775 + float3(dot(_8775, _8775.yzx + float3(33.3300018310546875)));
                        float3 _8800 = fract((_8687 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _8794 = _8800 + float3(dot(_8800, _8800.yzx + float3(33.3300018310546875)));
                        float _8525 = smoothstep(0.2599999904632568359375, 0.62000000476837158203125, (0.680000007152557373046875 * mix(mix(fract((_8578.x + _8578.y) * _8578.z), fract((_8603.x + _8603.y) * _8603.z), _8538.x), mix(fract((_8628.x + _8628.y) * _8628.z), fract((_8653.x + _8653.y) * _8653.z), _8538.x), _8538.y)) + (0.319999992847442626953125 * mix(mix(fract((_8719.x + _8719.y) * _8719.z), fract((_8744.x + _8744.y) * _8744.z), _8679.x), mix(fract((_8769.x + _8769.y) * _8769.z), fract((_8794.x + _8794.y) * _8794.z), _8679.x), _8679.y)));
                        float3 _8020 = (powr(_8072, float3(0.86000001430511474609375)) * 0.949999988079071044921875) + float3(0.02500000037252902984619140625, 0.01600000075995922088623046875, 0.02199999988079071044921875);
                        _8020.z += (0.20999999344348907470703125 * fast::max(0.0, _7974.y - fast::max(_7974.x, _7974.z)));
                        _9475 = ((((_8020 * (mix(float3(0.3400000035762786865234375, 0.2199999988079071044921875, 0.319999992847442626953125), float3(0.37999999523162841796875, 0.550000011920928955078125, 0.61000001430511474609375), float3(_8066)) + (((_8047 * (0.14000000059604644775390625 + (1.41999995708465576171875 * fast::clamp((_8050 + 0.23000000417232513427734375) * 0.813008129596710205078125, 0.0, 1.0)))) * ((_5627.z > 0.5) ? (0.7400000095367431640625 + (0.2599999904632568359375 * _8525)) : 1.0)) * _9460))) + (_8070 * 0.1599999964237213134765625)) * mix(float3(0.3499999940395355224609375, 0.2800000011920928955078125, 0.449999988079071044921875), float3(1.0), float3(_9433 * _9433))) + (_8047 * ((powr(_8061, 26.0) * (0.054999999701976776123046875 + (0.100000001490116119384765625 * _9323))) * _9460))) + ((((_8077 * 0.0900000035762786865234375) * powr(1.0 - _8054, 3.0)) * _8066) * _9433);
                    }
                    else
                    {
                        _9475 = (((_8072 * (mix(float3(0.046999998390674591064453125, 0.05099999904632568359375, 0.092000000178813934326171875), float3(0.093000002205371856689453125, 0.20999999344348907470703125, 0.2599999904632568359375), float3(_8066)) + ((_8047 * (fast::clamp(_8050, 0.0, 1.0) * _9460)) * float3(0.949999988079071044921875, 0.730000019073486328125, 0.61000001430511474609375)))) + (_8070 * 0.119999997317790985107421875)) * _9433) + (((fast::min(_9465, float3(1.0)) * _9323) * _8072) * 0.319999992847442626953125);
                    }
                    _9474 = _9475;
                }
                _9473 = _9474;
            }
            _9472 = _9473;
        }
        float3 _8387 = fast::max(float3(0.0), _9472 + (((float3(0.0599999986588954925537109375) + _8072) * _9469) * 0.319999992847442626953125));
        float3 _9481;
        if (_3942)
        {
            float _5873 = dot(_9370, _304.sun_dir_and_intensity.xyz) * _9460;
            _9481 = _8387 * ((0.7599999904632568359375 + (0.180000007152557373046875 * smoothstep(0.054999999701976776123046875, 0.104999996721744537353515625, _5873))) + (0.14000000059604644775390625 * smoothstep(0.5950000286102294921875, 0.644999980926513671875, _5873)));
        }
        else
        {
            _9481 = _8387;
        }
        float3 _5651 = _9370;
        float3 _9487;
        do
        {
            float _8872 = (_3942 ? 0.180000007152557373046875 : 0.0) + _304.art_shadow_rim.w;
            if (_8872 <= 0.0)
            {
                _9487 = float3(0.0);
                break;
            }
            float _8882 = 1.0 - fast::clamp(dot(_9370, _5695), 0.0, 1.0);
            _9487 = _304.art_rim_foliage.xyz * ((((((_8872 * (_3942 ? smoothstep(0.579999983310699462890625, 0.7599999904632568359375, _8882) : ((_8882 * _8882) * _8882))) * (0.25 + (0.75 * fast::clamp((dot(_9370, _304.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_5651.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_304.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_9460, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_9433, 0.0, 1.0)));
            break;
        } while(false);
        float _5912 = (_2826.alpha_mode == 1u) ? 1.0 : smoothstep(0.039999999105930328369140625, 0.1599999964237213134765625, _3677.y - fast::max(_3677.x, _3677.z));
        float3 _9490;
        do
        {
            if ((_304.art_rim_foliage.w <= 0.0) || (_5912 <= 0.0))
            {
                _9490 = float3(0.0);
                break;
            }
            float _8961 = dot(_9370, _304.sun_dir_and_intensity.xyz);
            float _8974 = fast::clamp(dot(_5695, -_304.sun_dir_and_intensity.xyz), 0.0, 1.0);
            _9490 = ((fast::max(_3630.xyz, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_304.sun_color.xyz * fast::max(_304.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_304.art_rim_foliage.w * _5912) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_8961 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_8961, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_8974 * _8974) * sqrt(_8974))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_9460, 0.0, 1.0))) * 0.3183098733425140380859375);
            break;
        } while(false);
        float3 _5925 = fast::max(float3(0.0), (((_9481 * mix(_304.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(dot(_9370, _304.sun_dir_and_intensity.xyz) * 2.5, 0.0, 1.0) * fast::clamp(_9460, 0.0, 1.0)))) + _9487) + _9490) + _3741);
        float3 _5665 = _5684;
        float3 _9493;
        do
        {
            float _9037 = fast::clamp(_304.art_haze_amount.w, 0.0, 1.0);
            if (_9037 > 0.0)
            {
                float _9043 = fast::max(_319.forward_falloff.w, 0.0);
                float _9049 = fast::clamp((-_5665.y) * _9043, -40.0, 40.0);
                float _9114 = fast::clamp(dot(-_5695, _304.sun_dir_and_intensity.xyz), 0.0, 1.0);
                float _9117 = _9114 * _9114;
                float _9120 = _9117 * _9117;
                _9493 = mix((mix(select(_304.art_haze_amount.xyz, _304.fog_color_density.xyz, bool3((_304.flags & 1u) != 0u)), _304.art_haze_amount.xyz, float3(_9037)) + (((_304.sun_color.xyz * fast::min(fast::max(_304.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_9120 * _9120))) * 1.0, _5925, float3(exp(-fast::clamp((((((((_304.flags & 1u) != 0u) ? fast::max(_304.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _9037))) + (_9037 * 0.02199999988079071044921875)) * exp(fast::clamp((_319.right_base.w - _304.camera_pos.y) * _9043, -40.0, 40.0))) * length(_5684)) * ((abs(_9049) < 0.001000000047497451305389404296875) ? (1.0 - (_9049 * 0.5)) : ((1.0 - exp(-_9049)) / _9049)), 0.0, 60.0))));
                break;
            }
            float3 _9492;
            if (((_304.flags & 1u) != 0u) && (_304.fog_color_density.w > 0.0))
            {
                float _9164 = fast::max(_319.forward_falloff.w, 0.0);
                float _9170 = fast::clamp((-_5665.y) * _9164, -40.0, 40.0);
                _9492 = mix((_304.fog_color_density.xyz + (((_304.sun_color.xyz * _304.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_5695, _304.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _5925, float3(exp(((-(_304.fog_color_density.w * exp(fast::clamp((_319.right_base.w - _304.camera_pos.y) * _9164, -40.0, 40.0)))) * length(_5684)) * ((abs(_9170) < 0.001000000047497451305389404296875) ? (1.0 - (_9170 * 0.5)) : ((1.0 - exp(-_9170)) / _9170)))));
            }
            else
            {
                _9492 = _5925;
            }
            _9493 = _9492;
            break;
        } while(false);
        _9548 = float4(_9493, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _9548;
    return out;
}
