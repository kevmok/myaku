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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _2489 [[buffer(0)]], constant PbrSceneUniform& _411 [[buffer(1)]], constant CascadeUniform& _426 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> dfg_tex [[texture(8)]], texture2d<float> contact_tex [[texture(9)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler dfg_samp [[sampler(8)]], sampler contact_samp [[sampler(9)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _4078 = _2489.uv_rot.xy;
    float2 _5539 = in.v_uv * _2489.uv_transform.zw;
    float2 _5533 = _5539;
    float2 _5556 = (_2489.uv_transform.xy + (_5539 * _4078.x)) + (float2(_5533.y, -_5533.x) * _4078.y);
    float4 _4079 = (albedo_tex.sample(albedo_samp, _5556) * _2489.base_color_factor) * in.v_tint;
    float3 _4325 = dfdx(in.v_world_pos);
    float3 _4328 = dfdy(in.v_world_pos);
    float3 _4331 = fast::normalize(in.v_world_normal);
    float3 _4333 = dfdx(_4331);
    float3 _4335 = dfdy(_4331);
    float3 _4086 = orm_tex.sample(orm_samp, _5556).xyz;
    float3 _4087 = (normal_tex.sample(normal_samp, _5556).xyz * 2.0) - float3(1.0);
    float4 _4363 = emissive_tex.sample(emissive_samp, _5556);
    float _4377 = (_2489.alpha_mode == 1u) ? _2489.alpha_cutoff : 0.0;
    float2 _4093 = _2489.uv_rot.zw;
    uint _5567 = uint(_4093.y);
    if (_4377 > 0.0)
    {
        bool _5573 = _4079.w >= _4377;
        bool _11947;
        if ((_5567 & 1u) != 0u)
        {
            float _5579 = fwidth(_4079.w);
            bool _11948;
            if ((((_5579 > 9.9999997473787516355514526367188e-06) && (_2489.base_color_factor.w >= _4377)) && (_4079.w > 0.0)) && (_4079.w < _2489.base_color_factor.w))
            {
                _11948 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_4079.w - _4377) / _5579) + 0.5, 0.0, 1.0);
            }
            else
            {
                _11948 = _5573;
            }
            _11947 = _11948;
        }
        else
        {
            _11947 = _5573;
        }
        if (!_11947)
        {
            discard_fragment();
        }
    }
    if ((_4093.x > 0.0) || ((_5567 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _4093.x) != ((_5567 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
    float3 _4401 = fast::normalize(in.v_world_tangent.xyz - (_4331 * dot(_4331, in.v_world_tangent.xyz)));
    float3 _4425 = fast::normalize((((_4401 * _4087.x) + ((cross(_4331, _4401) * in.v_world_tangent.w) * _4087.y)) * _2489.normal_scale) + (_4331 * _4087.z));
    float3 _11953;
    float3 _11954;
    if (!gl_FrontFacing)
    {
        _11954 = -_4425;
        _11953 = -_4331;
    }
    else
    {
        _11954 = _4425;
        _11953 = _4331;
    }
    float3 _4439 = _411.camera_pos.xyz - in.v_world_pos;
    float3 _4441 = fast::normalize(_4439);
    bool _4444 = _2489.shading_mode == 2u;
    bool _4447 = _2489.shading_mode == 3u;
    float _4455 = _4444 ? 0.0 : fast::clamp(_4086.z * _2489.metallic_factor, 0.0, 1.0);
    float _4463 = fast::clamp(_4086.y * _2489.roughness_factor, 0.04500000178813934326171875, _4444 ? 0.180000007152557373046875 : 1.0);
    float _4468 = fast::max(length(_4325), length(_4328));
    float2 _4104 = float2(0.0);
    float _12009;
    float _12010;
    float3 _12014;
    if (((any(_411.weather.xyz > float3(0.0)) && (!_4444)) && (_2489.alpha_mode != 2u)) && (_2489.ext_pbr.w <= 0.0))
    {
        float3 _4106 = _11953;
        float _5678 = fast::max(_411.weather.x, 0.85000002384185791015625 * _411.weather.y);
        float3 _11971;
        float _11978;
        float3 _11988;
        float _11991;
        if ((_5678 > 0.0) && (_4106.y > 0.0))
        {
            float _5703 = (((_5678 * smoothstep(0.0, 0.64999997615814208984375, _4106.y)) * _2489.porosity) * (1.0 - _4455)) * fast::clamp((_4463 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _5712 = mix(_4463, 0.119999997317790985107421875, 0.7799999713897705078125 * _5703);
            float _11979;
            float3 _11989;
            float _11992;
            if (((_4106.y > 0.85000002384185791015625) && (_5678 > 0.449999988079071044921875)) && (_4455 < 1.0))
            {
                float2 _5725 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _5871 = floor(_5725);
                float2 _5873 = fract(_5725);
                float2 _5859 = (_5873 * _5873) * (float2(3.0) - (_5873 * 2.0));
                float3 _5912 = fract(_5871.xyx * 0.103100001811981201171875);
                float3 _5906 = _5912 + float3(dot(_5912, _5912.yzx + float3(33.3300018310546875)));
                float3 _5937 = fract((_5871 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _5931 = _5937 + float3(dot(_5937, _5937.yzx + float3(33.3300018310546875)));
                float3 _5962 = fract((_5871 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _5956 = _5962 + float3(dot(_5962, _5962.yzx + float3(33.3300018310546875)));
                float3 _5987 = fract((_5871 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _5981 = _5987 + float3(dot(_5987, _5987.yzx + float3(33.3300018310546875)));
                float2 _5732 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _6020 = floor(_5732);
                float2 _6022 = fract(_5732);
                float2 _6008 = (_6022 * _6022) * (float2(3.0) - (_6022 * 2.0));
                float3 _6061 = fract(_6020.xyx * 0.103100001811981201171875);
                float3 _6055 = _6061 + float3(dot(_6061, _6061.yzx + float3(33.3300018310546875)));
                float3 _6086 = fract((_6020 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6080 = _6086 + float3(dot(_6086, _6086.yzx + float3(33.3300018310546875)));
                float3 _6111 = fract((_6020 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6105 = _6111 + float3(dot(_6111, _6111.yzx + float3(33.3300018310546875)));
                float3 _6136 = fract((_6020 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6130 = _6136 + float3(dot(_6136, _6136.yzx + float3(33.3300018310546875)));
                float _5735 = (0.7200000286102294921875 * mix(mix(fract((_5906.x + _5906.y) * _5906.z), fract((_5931.x + _5931.y) * _5931.z), _5859.x), mix(fract((_5956.x + _5956.y) * _5956.z), fract((_5981.x + _5981.y) * _5981.z), _5859.x), _5859.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6055.x + _6055.y) * _6055.z), fract((_6080.x + _6080.y) * _6080.z), _6008.x), mix(fract((_6105.x + _6105.y) * _6105.z), fract((_6130.x + _6130.y) * _6130.z), _6008.x), _6008.y));
                float _5750 = ((1.0 - _4455) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _4106.y)) * smoothstep(_5735, _5735 + 0.12999999523162841796875, (_5678 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _11980;
                float3 _11990;
                if (_5750 > 0.0)
                {
                    float2 _11958;
                    do
                    {
                        float _6182 = _411.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, _4468));
                        if (_6182 <= 0.0)
                        {
                            _11958 = float2(0.0);
                            break;
                        }
                        float2 _6191 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _6160 = fast::clamp(float4(_411.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _6329 = fract(floor(_6191).xyx * 0.103100001811981201171875);
                        float3 _6323 = _6329 + float3(dot(_6329, _6329.yzx + float3(33.3300018310546875)));
                        float _6347 = fract((_6323.x + _6323.y) * _6323.z);
                        float2 _6286 = (fract(_6191) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6347) - float2(0.5)) * 0.180000007152557373046875);
                        float _6288 = length(_6286);
                        float _6292 = fract((_411.sun_color.w * 1.5499999523162841796875) + _6347);
                        float _6296 = _6288 - (0.310000002384185791015625 * _6292);
                        float _6301 = fast::clamp(1.0 - (abs(_6296) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _6322 = _6286 * (((_6160.x * (((smoothstep(0.0, 0.07999999821186065673828125, _6292) * (1.0 - _6292)) * _6301) * _6301)) * sin(_6296 * 84.0)) / fast::max(_6288, 0.001000000047497451305389404296875));
                        float2 _11955;
                        if (_6160.y > 0.0)
                        {
                            float2 _6211 = (_6191 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _6418 = fract(floor(_6211).xyx * 0.103100001811981201171875);
                            float3 _6412 = _6418 + float3(dot(_6418, _6418.yzx + float3(33.3300018310546875)));
                            float _6436 = fract((_6412.x + _6412.y) * _6412.z);
                            float2 _6375 = (fract(_6211) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6436) - float2(0.5)) * 0.180000007152557373046875);
                            float _6377 = length(_6375);
                            float _6381 = fract(((_411.sun_color.w * 1.4414999485015869140625) + 0.25) + _6436);
                            float _6385 = _6377 - (0.310000002384185791015625 * _6381);
                            float _6390 = fast::clamp(1.0 - (abs(_6385) * 10.5263156890869140625), 0.0, 1.0);
                            _11955 = _6322 + (_6375 * (((_6160.y * (((smoothstep(0.0, 0.07999999821186065673828125, _6381) * (1.0 - _6381)) * _6390) * _6390)) * sin(_6385 * 84.0)) / fast::max(_6377, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11955 = _6322;
                        }
                        float2 _11956;
                        if (_6160.z > 0.0)
                        {
                            float2 _6227 = (_6191 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _6507 = fract(floor(_6227).xyx * 0.103100001811981201171875);
                            float3 _6501 = _6507 + float3(dot(_6507, _6507.yzx + float3(33.3300018310546875)));
                            float _6525 = fract((_6501.x + _6501.y) * _6501.z);
                            float2 _6464 = (fract(_6227) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6525) - float2(0.5)) * 0.180000007152557373046875);
                            float _6466 = length(_6464);
                            float _6470 = fract(((_411.sun_color.w * 1.65850007534027099609375) + 0.5) + _6525);
                            float _6474 = _6466 - (0.310000002384185791015625 * _6470);
                            float _6479 = fast::clamp(1.0 - (abs(_6474) * 10.5263156890869140625), 0.0, 1.0);
                            _11956 = _11955 + (_6464 * (((_6160.z * (((smoothstep(0.0, 0.07999999821186065673828125, _6470) * (1.0 - _6470)) * _6479) * _6479)) * sin(_6474 * 84.0)) / fast::max(_6466, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11956 = _11955;
                        }
                        float2 _11957;
                        if (_6160.w > 0.0)
                        {
                            float2 _6243 = (_6191 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _6596 = fract(floor(_6243).xyx * 0.103100001811981201171875);
                            float3 _6590 = _6596 + float3(dot(_6596, _6596.yzx + float3(33.3300018310546875)));
                            float _6614 = fract((_6590.x + _6590.y) * _6590.z);
                            float2 _6553 = (fract(_6243) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6614) - float2(0.5)) * 0.180000007152557373046875);
                            float _6555 = length(_6553);
                            float _6559 = fract(((_411.sun_color.w * 1.3329999446868896484375) + 0.75) + _6614);
                            float _6563 = _6555 - (0.310000002384185791015625 * _6559);
                            float _6568 = fast::clamp(1.0 - (abs(_6563) * 10.5263156890869140625), 0.0, 1.0);
                            _11957 = _11956 + (_6553 * (((_6160.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6559) * (1.0 - _6559)) * _6568) * _6568)) * sin(_6563 * 84.0)) / fast::max(_6555, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11957 = _11956;
                        }
                        _11958 = _11957 * (0.3400000035762786865234375 * _6182);
                        break;
                    } while(false);
                    float2 _5660 = _11958;
                    _11990 = fast::normalize(mix(_11954, fast::normalize(float3(_5660.x, 1.0, _5660.y)), float3(_5750)));
                    _11980 = mix(_5712, 0.064999997615814208984375 + (0.07500000298023223876953125 * _411.weather.y), _5750);
                }
                else
                {
                    _11990 = _11954;
                    _11980 = _5712;
                }
                _11992 = _5750;
                _11989 = _11990;
                _11979 = _11980;
            }
            else
            {
                _11992 = 0.0;
                _11989 = _11954;
                _11979 = _5712;
            }
            _11991 = _11992;
            _11988 = _11989;
            _11978 = _11979;
            _11971 = _4079.xyz * (1.0 - (0.800000011920928955078125 * _5703));
        }
        else
        {
            _11991 = 0.0;
            _11988 = _11954;
            _11978 = _4463;
            _11971 = _4079.xyz;
        }
        float _11994;
        float _11995;
        float3 _11996;
        float _11997;
        float _11998;
        float3 _11999;
        if ((_411.weather.z > 0.0) && (_4106.y >= 0.0))
        {
            float2 _5799 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _5801 = _5799 * 1.60000002384185791015625;
            float2 _6629 = floor(_5801);
            float2 _6631 = fract(_5801);
            float2 _6617 = (_6631 * _6631) * (float2(3.0) - (_6631 * 2.0));
            float3 _6670 = fract(_6629.xyx * 0.103100001811981201171875);
            float3 _6664 = _6670 + float3(dot(_6670, _6670.yzx + float3(33.3300018310546875)));
            float3 _6695 = fract((_6629 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6689 = _6695 + float3(dot(_6695, _6695.yzx + float3(33.3300018310546875)));
            float3 _6720 = fract((_6629 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6714 = _6720 + float3(dot(_6720, _6720.yzx + float3(33.3300018310546875)));
            float3 _6745 = fract((_6629 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _6739 = _6745 + float3(dot(_6745, _6745.yzx + float3(33.3300018310546875)));
            float2 _5805 = _5799 * 7.5;
            float2 _6778 = floor(_5805);
            float2 _6780 = fract(_5805);
            float2 _6766 = (_6780 * _6780) * (float2(3.0) - (_6780 * 2.0));
            float3 _6819 = fract(_6778.xyx * 0.103100001811981201171875);
            float3 _6813 = _6819 + float3(dot(_6819, _6819.yzx + float3(33.3300018310546875)));
            float3 _6844 = fract((_6778 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6838 = _6844 + float3(dot(_6844, _6844.yzx + float3(33.3300018310546875)));
            float3 _6869 = fract((_6778 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6863 = _6869 + float3(dot(_6869, _6869.yzx + float3(33.3300018310546875)));
            float3 _6894 = fract((_6778 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _6888 = _6894 + float3(dot(_6894, _6894.yzx + float3(33.3300018310546875)));
            float _5813 = ((0.7200000286102294921875 * mix(mix(fract((_6664.x + _6664.y) * _6664.z), fract((_6689.x + _6689.y) * _6689.z), _6617.x), mix(fract((_6714.x + _6714.y) * _6714.z), fract((_6739.x + _6739.y) * _6739.z), _6617.x), _6617.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6813.x + _6813.y) * _6813.z), fract((_6838.x + _6838.y) * _6838.z), _6766.x), mix(fract((_6863.x + _6863.y) * _6863.z), fract((_6888.x + _6888.y) * _6888.z), _6766.x), _6766.y))) - 0.5;
            float _5815 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _411.weather.z) + (_5813 * 0.2700000107288360595703125);
            float _5828 = smoothstep(_5815 - 0.10999999940395355224609375, _5815 + 0.10999999940395355224609375, dot(_11953, fast::normalize(float3(_411.hemi_sky.w, 1.0, _411.hemi_ground.w)))) * fast::clamp(_411.weather.z * 4.0, 0.0, 1.0);
            _11999 = fast::normalize(mix(_11988, _11953, float3(0.699999988079071044921875 * _5828)));
            _11998 = _4455 * (1.0 - _5828);
            _11997 = mix(_11978, 0.4600000083446502685546875, _5828);
            _11996 = mix(_11971, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_5828));
            _11995 = _5828;
            _11994 = _11991 * (1.0 - _5828);
        }
        else
        {
            _11999 = _11988;
            _11998 = _4455;
            _11997 = _11978;
            _11996 = _11971;
            _11995 = 0.0;
            _11994 = _11991;
        }
        _4079.x = _11996.x;
        _4079.y = _11996.y;
        _4079.z = _11996.z;
        _4104 = float2(_11994, _11995);
        _12014 = _11999;
        _12010 = _11997;
        _12009 = _11998;
    }
    else
    {
        _12014 = _11954;
        _12010 = _4463;
        _12009 = _4455;
    }
    float _12016;
    if (((!_4444) && (_2489.alpha_mode == 0u)) && (_2489.ext_pbr.w <= 0.0))
    {
        float3 _4115 = _11953;
        float3 _12011;
        float _12012;
        do
        {
            if ((_411.art_moss_amount.w <= 0.0) || (_12009 >= 1.0))
            {
                _12012 = _12010;
                _12011 = _4079.xyz;
                break;
            }
            float _6932 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _4115.y);
            if (_6932 <= 0.0)
            {
                _12012 = _12010;
                _12011 = _4079.xyz;
                break;
            }
            float2 _6944 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
            float2 _6986 = floor(_6944);
            float2 _6988 = fract(_6944);
            float2 _6974 = (_6988 * _6988) * (float2(3.0) - (_6988 * 2.0));
            float3 _7027 = fract(_6986.xyx * 0.103100001811981201171875);
            float3 _7021 = _7027 + float3(dot(_7027, _7027.yzx + float3(33.3300018310546875)));
            float3 _7052 = fract((_6986 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7046 = _7052 + float3(dot(_7052, _7052.yzx + float3(33.3300018310546875)));
            float3 _7077 = fract((_6986 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7071 = _7077 + float3(dot(_7077, _7077.yzx + float3(33.3300018310546875)));
            float3 _7102 = fract((_6986 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7096 = _7102 + float3(dot(_7102, _7102.yzx + float3(33.3300018310546875)));
            float _6957 = fast::clamp(((_411.art_moss_amount.w * _6932) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_7021.x + _7021.y) * _7021.z), fract((_7046.x + _7046.y) * _7046.z), _6974.x), mix(fract((_7071.x + _7071.y) * _7071.z), fract((_7096.x + _7096.y) * _7096.z), _6974.x), _6974.y)))) * (1.0 - fast::clamp(_12009, 0.0, 1.0)), 0.0, 1.0);
            _12012 = mix(_12010, fast::max(_12010, 0.7799999713897705078125), _6957);
            _12011 = mix(_4079.xyz, _411.art_moss_amount.xyz, float3(_6957 * 0.7200000286102294921875));
            break;
        } while(false);
        _4079.x = _12011.x;
        _4079.y = _12011.y;
        _4079.z = _12011.z;
        _12016 = _12012;
    }
    else
    {
        _12016 = _12010;
    }
    float _4549 = (_2489.alpha_mode == 1u) ? 1.0 : smoothstep(0.02999999932944774627685546875, 0.14000000059604644775390625, _4079.y - fast::max(_4079.x, _4079.z));
    float _4553 = fast::clamp(dot(_12014, _4441), 0.0, 1.0);
    float _4556 = _12016 * _12016;
    float _4566 = sqrt(sqrt(fast::clamp((_4556 * _4556) + fast::min((dot(_4333, _4333) + dot(_4335, _4335)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float _4577 = (fast::clamp(_2489.ext_pbr.x, 0.0, 1.0) * (1.0 - _4104.x)) * (1.0 - _4104.y);
    float3 _4582 = ((_4363.xyz * _2489.emissive_factor_strength.xyz) * _2489.emissive_factor_strength.w) * (1.0 - _4104.y);
    float _4585 = fast::clamp(_2489.ext_pbr.y, 0.04500000178813934326171875, 1.0);
    float _4592 = (_2489.ext_pbr.z - 1.0) / (_2489.ext_pbr.z + 1.0);
    float _4617 = _4444 ? 0.0 : fast::clamp(_2489.ext_pbr.w, 0.0, 1.0);
    float _4621 = _4617 * (1.0 - _12009);
    float3 _4628 = mix(float3(mix(mix((_2489.ext_pbr.z <= 0.0) ? 1.0 : ((abs(_2489.ext_pbr.z - 1.5) < 9.9999997473787516355514526367188e-06) ? 0.039999999105930328369140625 : (_4592 * _4592)), 0.0199999995529651641845703125, _4104.x), 0.039999999105930328369140625, _4104.y)), _4079.xyz, float3(_12009));
    float3 _4639 = select((_4079.xyz * (1.0 - _12009)) * (1.0 - _4617), float3(0.0), bool3(_4444));
    float2 _4131 = float2(dfg_tex.sample(dfg_samp, float2(_4566, _4553), level(0.0)).xy);
    float _4655 = fast::clamp(_4131.x + _4131.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _4662 = float3(1.0) + (_4628 * ((1.0 / _4655) - 1.0));
    float3 _4670 = (_4628 * _4131.x) + float3(_4131.y);
    float3 _4689 = fast::clamp(_4670 / fast::max(float3(1.0) - ((_4628 + ((float3(1.0) - _4628) * float3(0.0476190485060214996337890625))) * (1.0 - _4655)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _12119;
    float3 _12146;
    if (((!_4444) && (_2489.alpha_mode != 2u)) && (_4621 <= 0.0))
    {
        float _4706 = mix(1.0, _4086.x, fast::clamp(_2489.occlusion_strength, 0.0, 1.0));
        float _12120;
        float3 _12147;
        if ((_411.flags & 4u) != 0u)
        {
            float4 _4721 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _411.inv_screen), level(0.0));
            float4 _4139 = _4721;
            float _4729 = _4706 * mix(1.0, _4139.w, fast::clamp(_411.ao_strength, 0.0, 1.0));
            float3 _4140 = (_4721.xyz * 2.0) - float3(1.0);
            _12147 = fast::normalize(mix(_12014, ((_426.right_base.xyz * _4140.x) + (_426.up_pcss.xyz * _4140.y)) - (_426.forward_falloff.xyz * _4140.z), float3(_426.features.y * fast::min(0.85000002384185791015625, 1.0 - _4729))));
            _12120 = _4729;
        }
        else
        {
            _12147 = _12014;
            _12120 = _4706;
        }
        _12146 = _12147;
        _12119 = _12120;
    }
    else
    {
        _12146 = _12014;
        _12119 = 1.0;
    }
    float _7126 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _12090;
    if ((_411.flags & 2u) != 0u)
    {
        float _12089;
        do
        {
            float _7170 = dot(in.v_world_pos - _411.camera_pos.xyz, _426.forward_falloff.xyz);
            if (_7170 >= _426.splits.w)
            {
                _12089 = 1.0;
                break;
            }
            int _7191 = (_7170 > _426.splits.z) ? 3 : ((_7170 > _426.splits.y) ? 2 : int(_7170 > _426.splits.x));
            float4x4 _7142 = transpose(_426.cascade_vp[_7191]);
            float _12057;
            do
            {
                float _7288 = (_7191 < 0) ? _411.shadow_texel_bias.z : _411.shadow_texel_bias.x;
                float _12039;
                if (_7191 < 0)
                {
                    float _7300 = fast::max(_411.lamp_dir_outer[_411.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _12039 = (((fast::max(0.0, (_426.cascade_vp[_7191] * float4(in.v_world_pos, 1.0)).w) * _7288) * 2.0) * sqrt(fast::clamp(1.0 - (_7300 * _7300), 0.0, 1.0))) / _7300;
                }
                else
                {
                    _12039 = _426.world_texel[max(0, _7191)];
                }
                float4 _7347 = _426.cascade_vp[_7191] * float4(in.v_world_pos + (_11953 * ((_12039 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_11953, _411.sun_dir_and_intensity.xyz) * dot(_11953, _411.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _7250 = _7347;
                if (_7250.w <= 0.0)
                {
                    _12057 = 1.0;
                    break;
                }
                float3 _7358 = _7347.xyz / float3(_7250.w);
                float3 _7251 = _7358;
                float2 _7363 = (_7358.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_7363 < float2(0.0)) || any(_7363 > float2(1.0))) || (_7251.z < 0.0)) || (_7251.z > 1.0))
                {
                    _12057 = 1.0;
                    break;
                }
                float4 _7387 = _426.cascade_vp[_7191] * float4(_4325, 0.0);
                float4 _7253 = _7387;
                float4 _7394 = _426.cascade_vp[_7191] * float4(_4328, 0.0);
                float4 _7254 = _7394;
                float3 _7255 = (_7387.xyz - (_7358 * _7253.w)) * float3(0.5, -0.5, 1.0);
                float3 _7256 = (_7394.xyz - (_7358 * _7254.w)) * float3(0.5, -0.5, 1.0);
                float _7421 = (_7255.x * _7256.y) - (_7255.y * _7256.x);
                float2 _7453 = select(fast::clamp(float2((_7255.z * _7256.y) - (_7255.y * _7256.z), (_7255.x * _7256.z) - (_7255.z * _7256.x)) / float2(_7421), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7421) < 9.9999999600419720025001879548654e-13));
                float _7470 = (_7251.z - ((_7191 < 0) ? _411.shadow_texel_bias.w : _411.shadow_texel_bias.y)) - dot(abs(_7453), float2(_7288) * 0.550000011920928955078125);
                float _12046;
                if ((_426.up_pcss.w > 0.0) && (_7191 <= 0))
                {
                    float _12041;
                    float _12042;
                    _12042 = 0.0;
                    _12041 = 0.0;
                    float _12685;
                    float _12686;
                    for (int _12040 = 0; _12040 < 16; _12042 = _12686, _12041 = _12685, _12040++)
                    {
                        float _7599 = (float(_12040) * 2.3999631404876708984375) + _7126;
                        float2 _7488 = (float2(cos(_7599), sin(_7599)) * sqrt((float(_12040) + 0.5) * 0.0625)) * (6.0 * _7288);
                        float2 _7491 = _7363 + _7488;
                        float _12052;
                        do
                        {
                            if (_7191 < 0)
                            {
                                _12052 = spot_depth.sample(spot_samp, _7491, level(0.0)).x;
                                break;
                            }
                            float3 _7634 = float3(_7491, float(_7191));
                            _12052 = sun_depth.sample(sun_samp, _7634.xy, uint(rint(_7634.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_12052 < (_7470 + dot(_7453, _7488)))
                        {
                            _12686 = _12042 + ((_7191 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_12052 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _411.lamp_pos_radius[min(5u, _411.shadow_lamp)].w)))))) : _12052);
                            _12685 = _12041 + 1.0;
                        }
                        else
                        {
                            _12686 = _12042;
                            _12685 = _12041;
                        }
                    }
                    float _12047;
                    if (_12041 > 0.0)
                    {
                        float _7533 = _12042 / _12041;
                        _12047 = fast::clamp(0.800000011920928955078125 + (((_7191 < 0) ? ((_7250.w - _7533) / fast::max(_7533, 0.1500000059604644775390625)) : ((_7251.z - _7533) / length(_7142[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _12047 = 1.7000000476837158203125;
                    }
                    _12046 = _12047;
                }
                else
                {
                    _12046 = 1.7000000476837158203125;
                }
                float _12044;
                _12044 = 0.0;
                float _7583;
                for (int _12043 = 0; _12043 < 16; _12044 = _7583, _12043++)
                {
                    float _7646 = (float(_12043) * 2.3999631404876708984375) + _7126;
                    float2 _7570 = (float2(cos(_7646), sin(_7646)) * sqrt((float(_12043) + 0.5) * 0.0625)) * (_7288 * _12046);
                    float2 _7578 = _7363 + _7570;
                    float _12049;
                    do
                    {
                        if (_7191 < 0)
                        {
                            _12049 = spot_depth.sample(spot_samp, _7578, level(0.0)).x;
                            break;
                        }
                        float3 _7681 = float3(_7578, float(_7191));
                        _12049 = sun_depth.sample(sun_samp, _7681.xy, uint(rint(_7681.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _7583 = _12044 + step(_7470 + dot(_7453, _7570), _12049);
                }
                _12057 = _12044 * 0.0625;
                break;
            } while(false);
            float _7214 = smoothstep(_426.splits[_7191] * 0.89999997615814208984375, _426.splits[_7191], _7170);
            float _12088;
            if (_7214 > 0.0)
            {
                float _12087;
                if (_7191 < 3)
                {
                    int _7222 = _7191 + 1;
                    int _7224 = _7191 + 1;
                    float4x4 _7152 = transpose(_426.cascade_vp[_7224]);
                    float _12076;
                    do
                    {
                        float _7731 = (_7222 < 0) ? _411.shadow_texel_bias.z : _411.shadow_texel_bias.x;
                        float _12058;
                        if (_7222 < 0)
                        {
                            float _7743 = fast::max(_411.lamp_dir_outer[_411.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _12058 = (((fast::max(0.0, (_426.cascade_vp[_7224] * float4(in.v_world_pos, 1.0)).w) * _7731) * 2.0) * sqrt(fast::clamp(1.0 - (_7743 * _7743), 0.0, 1.0))) / _7743;
                        }
                        else
                        {
                            _12058 = _426.world_texel[max(0, _7222)];
                        }
                        float4 _7790 = _426.cascade_vp[_7224] * float4(in.v_world_pos + (_11953 * ((_12058 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_11953, _411.sun_dir_and_intensity.xyz) * dot(_11953, _411.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _7693 = _7790;
                        if (_7693.w <= 0.0)
                        {
                            _12076 = 1.0;
                            break;
                        }
                        float3 _7801 = _7790.xyz / float3(_7693.w);
                        float3 _7694 = _7801;
                        float2 _7806 = (_7801.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7806 < float2(0.0)) || any(_7806 > float2(1.0))) || (_7694.z < 0.0)) || (_7694.z > 1.0))
                        {
                            _12076 = 1.0;
                            break;
                        }
                        float4 _7830 = _426.cascade_vp[_7224] * float4(_4325, 0.0);
                        float4 _7696 = _7830;
                        float4 _7837 = _426.cascade_vp[_7224] * float4(_4328, 0.0);
                        float4 _7697 = _7837;
                        float3 _7698 = (_7830.xyz - (_7801 * _7696.w)) * float3(0.5, -0.5, 1.0);
                        float3 _7699 = (_7837.xyz - (_7801 * _7697.w)) * float3(0.5, -0.5, 1.0);
                        float _7864 = (_7698.x * _7699.y) - (_7698.y * _7699.x);
                        float2 _7896 = select(fast::clamp(float2((_7698.z * _7699.y) - (_7698.y * _7699.z), (_7698.x * _7699.z) - (_7698.z * _7699.x)) / float2(_7864), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7864) < 9.9999999600419720025001879548654e-13));
                        float _7913 = (_7694.z - ((_7222 < 0) ? _411.shadow_texel_bias.w : _411.shadow_texel_bias.y)) - dot(abs(_7896), float2(_7731) * 0.550000011920928955078125);
                        float _12065;
                        if ((_426.up_pcss.w > 0.0) && (_7222 <= 0))
                        {
                            float _12060;
                            float _12061;
                            _12061 = 0.0;
                            _12060 = 0.0;
                            float _12690;
                            float _12691;
                            for (int _12059 = 0; _12059 < 16; _12061 = _12691, _12060 = _12690, _12059++)
                            {
                                float _8042 = (float(_12059) * 2.3999631404876708984375) + _7126;
                                float2 _7931 = (float2(cos(_8042), sin(_8042)) * sqrt((float(_12059) + 0.5) * 0.0625)) * (6.0 * _7731);
                                float2 _7934 = _7806 + _7931;
                                float _12071;
                                do
                                {
                                    if (_7222 < 0)
                                    {
                                        _12071 = spot_depth.sample(spot_samp, _7934, level(0.0)).x;
                                        break;
                                    }
                                    float3 _8077 = float3(_7934, float(_7222));
                                    _12071 = sun_depth.sample(sun_samp, _8077.xy, uint(rint(_8077.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_12071 < (_7913 + dot(_7896, _7931)))
                                {
                                    _12691 = _12061 + ((_7222 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_12071 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _411.lamp_pos_radius[min(5u, _411.shadow_lamp)].w)))))) : _12071);
                                    _12690 = _12060 + 1.0;
                                }
                                else
                                {
                                    _12691 = _12061;
                                    _12690 = _12060;
                                }
                            }
                            float _12066;
                            if (_12060 > 0.0)
                            {
                                float _7976 = _12061 / _12060;
                                _12066 = fast::clamp(0.800000011920928955078125 + (((_7222 < 0) ? ((_7693.w - _7976) / fast::max(_7976, 0.1500000059604644775390625)) : ((_7694.z - _7976) / length(_7152[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _12066 = 1.7000000476837158203125;
                            }
                            _12065 = _12066;
                        }
                        else
                        {
                            _12065 = 1.7000000476837158203125;
                        }
                        float _12063;
                        _12063 = 0.0;
                        float _8026;
                        for (int _12062 = 0; _12062 < 16; _12063 = _8026, _12062++)
                        {
                            float _8089 = (float(_12062) * 2.3999631404876708984375) + _7126;
                            float2 _8013 = (float2(cos(_8089), sin(_8089)) * sqrt((float(_12062) + 0.5) * 0.0625)) * (_7731 * _12065);
                            float2 _8021 = _7806 + _8013;
                            float _12068;
                            do
                            {
                                if (_7222 < 0)
                                {
                                    _12068 = spot_depth.sample(spot_samp, _8021, level(0.0)).x;
                                    break;
                                }
                                float3 _8124 = float3(_8021, float(_7222));
                                _12068 = sun_depth.sample(sun_samp, _8124.xy, uint(rint(_8124.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _8026 = _12063 + step(_7913 + dot(_7896, _8013), _12068);
                        }
                        _12076 = _12063 * 0.0625;
                        break;
                    } while(false);
                    _12087 = _12076;
                }
                else
                {
                    _12087 = 1.0;
                }
                _12088 = mix(_12057, _12087, _7214);
            }
            else
            {
                _12088 = _12057;
            }
            _12089 = _12088;
            break;
        } while(false);
        _12090 = _12089;
    }
    else
    {
        _12090 = 1.0;
    }
    float _12116;
    if ((_411.flags & 32u) != 0u)
    {
        _12116 = _12090 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _411.inv_screen), level(0.0)).x;
    }
    else
    {
        _12116 = _12090;
    }
    float _4808 = dot(_12014, _411.sun_dir_and_intensity.xyz);
    float _4816 = _12116 * mix(1.0, fast::clamp((fast::clamp(_4808, 0.0, 1.0) + ((2.0 * _12119) * _12119)) - 1.0, 0.0, 1.0), _4447 ? 0.5 : 0.75);
    float3 _4836 = select(float3(_12119), float3(_12119) / fast::max(float3(1.0) - (fast::clamp(_4639, float3(0.0), float3(1.0)) * (1.0 - _12119)), float3(9.9999997473787516355514526367188e-06)), bool3(_426.features.x > 0.0));
    float _4849 = fast::clamp((powr(fast::max(_4553 + _12119, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _4566) - 1.0)) - 1.0) + _12119, 0.0, 1.0);
    float3 _4853 = reflect(-_4441, _12014);
    float3 _8154 = _4628 + ((float3(1.0) - _4628) * powr(1.0 - fast::clamp(_4553, 0.0, 1.0), 5.0));
    float3 _4158 = _8154;
    float3 _12222;
    float3 _12265;
    if ((_411.flags & 16u) != 0u)
    {
        float3 _4871 = env_tex.sample(env_samp, _4853, level(_4566 * _411.max_lod)).xyz;
        float3 _12170;
        do
        {
            if (_411.weather.w <= 0.0)
            {
                _12170 = _4871;
                break;
            }
            _12170 = mix(_4871, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4871, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_411.weather.w));
            break;
        } while(false);
        float3 _4165 = _12146;
        float3 _8267 = ((((_411.sh[0].xyz * 0.2820949852466583251953125) + ((((_411.sh[1].xyz * _4165.y) + (_411.sh[2].xyz * _4165.z)) + (_411.sh[3].xyz * _4165.x)) * 0.48860299587249755859375)) + (((((_411.sh[4].xyz * _4165.x) * _4165.y) + ((_411.sh[5].xyz * _4165.y) * _4165.z)) + ((_411.sh[7].xyz * _4165.x) * _4165.z)) * 1.09254801273345947265625)) + ((_411.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _4165.z) * _4165.z) - 1.0))) + ((_411.sh[8].xyz * 0.546274006366729736328125) * ((_4165.x * _4165.x) - (_4165.y * _4165.y)));
        float3 _8268 = fast::max(float3(0.0), _8267);
        float3 _12172;
        do
        {
            if (_411.weather.w <= 0.0)
            {
                _12172 = _8268;
                break;
            }
            _12172 = mix(_8268, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8268, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_411.weather.w));
            break;
        } while(false);
        _12265 = _12170 * _411.ibl_strength;
        _12222 = (_12172 * _411.ibl_strength) * float3(0.3183098733425140380859375);
    }
    else
    {
        float3 _4166 = _4853;
        float3 _8309 = mix(_411.hemi_ground.xyz, _411.hemi_sky.xyz, float3((_4166.y * 0.5) + 0.5));
        float3 _12142;
        do
        {
            if (_411.weather.w <= 0.0)
            {
                _12142 = _8309;
                break;
            }
            _12142 = mix(_8309, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8309, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_411.weather.w));
            break;
        } while(false);
        float3 _4167 = _12146;
        float3 _8349 = mix(_411.hemi_ground.xyz, _411.hemi_sky.xyz, float3((_4167.y * 0.5) + 0.5));
        float3 _12169;
        do
        {
            if (_411.weather.w <= 0.0)
            {
                _12169 = _8349;
                break;
            }
            _12169 = mix(_8349, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8349, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_411.weather.w));
            break;
        } while(false);
        _12265 = _12142;
        _12222 = _12169;
    }
    float3 _12400;
    float3 _12402;
    float3 _12567;
    if (_4447)
    {
        float _4897 = smoothstep(0.0599999986588954925537109375, 0.14000000059604644775390625, _4808) * smoothstep(0.3499999940395355224609375, 0.64999997615814208984375, _4816);
        float3 _4914 = _411.sun_color.xyz * fast::max(_411.sun_dir_and_intensity.w, 0.0);
        float _4939 = mix(0.97500002384185791015625, 0.839999973773956298828125, _4566);
        float3 _4980 = ((((_4639 + ((mix(float3(1.0), _4079.xyz, float3(_12009)) * mix(0.180000007152557373046875, 0.64999997615814208984375, _12009)) * ((smoothstep(_4939 - 0.014999999664723873138427734375, _4939 + 0.014999999664723873138427734375, fast::clamp(dot(_12014, (_4441 + _411.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4441 + _411.sun_dir_and_intensity.xyz, _4441 + _411.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09))), 0.0, 1.0)) * fast::clamp(1.0 - (0.819999992847442626953125 * _4566), 0.0, 1.0)) * _4897))) * ((0.519999980926513671875 * _4897) + (0.4799999892711639404296875 * (smoothstep(0.519999980926513671875, 0.60000002384185791015625, _4808) * smoothstep(0.550000011920928955078125, 0.85000002384185791015625, _4816))))) + ((_4639 * float3(1.0, 0.4199999868869781494140625, 0.2199999988079071044921875)) * ((0.20000000298023223876953125 * _4897) * (1.0 - _4897)))) * _4914) * float3(0.3183098733425140380859375);
        float3 _12405;
        if (_4104.y > 0.0)
        {
            float3 _8417 = floor((in.v_world_pos + (_4441 * 0.0599999986588954925537109375)) * 32.0);
            float3 _8378 = _8417;
            float3 _8455 = fract((_8417.xz + (float2(7.099999904632568359375, 5.30000019073486328125) * _8378.y)).xyx * 0.103100001811981201171875);
            float3 _8449 = _8455 + float3(dot(_8455, _8455.yzx + float3(33.3300018310546875)));
            _12405 = _4980 + (((((float3(0.64999997615814208984375, 0.800000011920928955078125, 1.0) * ((0.0599999986588954925537109375 * fast::clamp((dot(_12014, _411.sun_dir_and_intensity.xyz) + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0)) + (0.0900000035762786865234375 * powr(1.0 - fast::clamp(dot(_12014, _4441), 0.0, 1.0), 3.0)))) + float3((powr(fract((_8449.x + _8449.y) * _8449.z), 36.0) * powr(fast::clamp(dot(_12014, (_4441 + _411.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4441 + _411.sun_dir_and_intensity.xyz, _4441 + _411.sun_dir_and_intensity.xyz), 9.9999999747524270787835121154785e-07))), 0.0, 1.0), 10.0)) * (1.0 - smoothstep(0.014999999664723873138427734375, 0.04500000178813934326171875, _4468)))) * _4104.y) * _4914) * _12116);
        }
        else
        {
            _12405 = _4980;
        }
        float3 _12569;
        if (_4577 > 0.0)
        {
            float _8499 = fast::clamp(dot(_11953, _411.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _8503 = fast::max(dot(_11953, _4441), 9.9999997473787516355514526367188e-05);
            float3 _8516 = (_4441 + _411.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4441 + _411.sun_dir_and_intensity.xyz, _4441 + _411.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
            float _8520 = fast::clamp(dot(_11953, _8516), 0.0, 1.0);
            float _8523 = _4585 * _4585;
            float _8526 = _8523 * _8523;
            float _8536 = (1.0 - (_8520 * _8520)) + ((_8520 * _8520) * _8526);
            _12569 = ((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_4441, _8516), 0.0, 1.0), 5.0))) * ((_8526 / ((3.1415927410125732421875 * _8536) * _8536)) * (0.5 / fast::max((_8499 * sqrt(((_8503 * _8503) * (1.0 - _8526)) + _8526)) + (_8503 * sqrt(((_8499 * _8499) * (1.0 - _8526)) + _8526)), 9.9999999747524270787835121154785e-07)))) * _8499) * _4914) * _4816;
        }
        else
        {
            _12569 = float3(0.0);
        }
        float3 _12403;
        float3 _12568;
        if ((_411.flags & 8u) != 0u)
        {
            float3 _12407;
            float3 _12571;
            _12571 = _12569;
            _12407 = _12405;
            float3 _5065;
            float3 _12821;
            for (uint _12384 = 0u; _12384 < min(6u, _411.lamp_count); _12571 = _12821, _12407 = _5065, _12384++)
            {
                float3 _8775 = _411.lamp_pos_radius[_12384].xyz - in.v_world_pos;
                float _8779 = fast::max(dot(_8775, _8775), 9.9999999747524270787835121154785e-07);
                float3 _8783 = _8775 * rsqrt(_8779);
                float _8792 = _8779 / fast::max(_411.lamp_pos_radius[_12384].w * _411.lamp_pos_radius[_12384].w, 9.9999999747524270787835121154785e-07);
                float _8797 = fast::clamp(1.0 - (_8792 * _8792), 0.0, 1.0);
                float _8803 = (_8797 * _8797) / fast::max(_8779, 0.00999999977648258209228515625);
                float _12624;
                if (_411.lamp_inner_spot[_12384].y > 0.5)
                {
                    float _8829 = _8803 * smoothstep(_411.lamp_dir_outer[_12384].w, fast::max(_411.lamp_dir_outer[_12384].w + 9.9999997473787516355514526367188e-06, _411.lamp_inner_spot[_12384].x), dot(-_8783, _411.lamp_dir_outer[_12384].xyz));
                    float _12625;
                    if (_12384 == _411.shadow_lamp)
                    {
                        float _12614;
                        do
                        {
                            float _8906 = fast::max(_411.lamp_dir_outer[_411.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _8953 = _411.spot_light_vp * float4(in.v_world_pos + (_11953 * ((((((fast::max(0.0, (_411.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _411.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_8906 * _8906), 0.0, 1.0))) / _8906) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_11953, _8783) * dot(_11953, _8783)), 0.0, 1.0)))), 1.0);
                            float4 _8856 = _8953;
                            if (_8856.w <= 0.0)
                            {
                                _12614 = 1.0;
                                break;
                            }
                            float3 _8964 = _8953.xyz / float3(_8856.w);
                            float3 _8857 = _8964;
                            float2 _8969 = (_8964.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_8969 < float2(0.0)) || any(_8969 > float2(1.0))) || (_8857.z < 0.0)) || (_8857.z > 1.0))
                            {
                                _12614 = 1.0;
                                break;
                            }
                            float4 _8993 = _411.spot_light_vp * float4(_4325, 0.0);
                            float4 _8859 = _8993;
                            float4 _9000 = _411.spot_light_vp * float4(_4328, 0.0);
                            float4 _8860 = _9000;
                            float3 _8861 = (_8993.xyz - (_8964 * _8859.w)) * float3(0.5, -0.5, 1.0);
                            float3 _8862 = (_9000.xyz - (_8964 * _8860.w)) * float3(0.5, -0.5, 1.0);
                            float _9027 = (_8861.x * _8862.y) - (_8861.y * _8862.x);
                            float2 _9059 = select(fast::clamp(float2((_8861.z * _8862.y) - (_8861.y * _8862.z), (_8861.x * _8862.z) - (_8861.z * _8862.x)) / float2(_9027), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_9027) < 9.9999999600419720025001879548654e-13));
                            float _9076 = (_8857.z - _411.shadow_texel_bias.w) - dot(abs(_9059), float2(_411.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _12603;
                            if (_426.up_pcss.w > 0.0)
                            {
                                float _12598;
                                float _12599;
                                _12599 = 0.0;
                                _12598 = 0.0;
                                float _12822;
                                float _12823;
                                for (int _12597 = 0; _12597 < 16; _12599 = _12823, _12598 = _12822, _12597++)
                                {
                                    float _9230;
                                    float _9205 = (float(_12597) * 2.3999631404876708984375) + _7126;
                                    float2 _9094 = (float2(cos(_9205), sin(_9205)) * sqrt((float(_12597) + 0.5) * 0.0625)) * (6.0 * _411.shadow_texel_bias.z);
                                    do
                                    {
                                        _9230 = spot_depth.sample(spot_samp, (_8969 + _9094), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_9230 < (_9076 + dot(_9059, _9094)))
                                    {
                                        _12823 = _12599 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9230 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _411.lamp_pos_radius[min(5u, _411.shadow_lamp)].w))))));
                                        _12822 = _12598 + 1.0;
                                    }
                                    else
                                    {
                                        _12823 = _12599;
                                        _12822 = _12598;
                                    }
                                }
                                float _12604;
                                if (_12598 > 0.0)
                                {
                                    float _9139 = _12599 / _12598;
                                    _12604 = fast::clamp(0.800000011920928955078125 + (((_8856.w - _9139) / fast::max(_9139, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _12604 = 1.7000000476837158203125;
                                }
                                _12603 = _12604;
                            }
                            else
                            {
                                _12603 = 1.7000000476837158203125;
                            }
                            float _12601;
                            _12601 = 0.0;
                            float _9189;
                            for (int _12600 = 0; _12600 < 16; _12601 = _9189, _12600++)
                            {
                                float _9277;
                                float _9252 = (float(_12600) * 2.3999631404876708984375) + _7126;
                                float2 _9176 = (float2(cos(_9252), sin(_9252)) * sqrt((float(_12600) + 0.5) * 0.0625)) * (_411.shadow_texel_bias.z * _12603);
                                do
                                {
                                    _9277 = spot_depth.sample(spot_samp, (_8969 + _9176), level(0.0)).x;
                                    break;
                                } while(false);
                                _9189 = _12601 + step(_9076 + dot(_9059, _9176), _9277);
                            }
                            _12614 = _12601 * 0.0625;
                            break;
                        } while(false);
                        _12625 = _8829 * _12614;
                    }
                    else
                    {
                        _12625 = _8829;
                    }
                    _12624 = _12625;
                }
                else
                {
                    _12624 = _8803;
                }
                float _5039 = dot(_12014, _8783);
                _5065 = _12407 + (((((_4639 * ((0.60000002384185791015625 * smoothstep(0.07999999821186065673828125, 0.1599999964237213134765625, _5039)) + (0.4000000059604644775390625 * smoothstep(0.5, 0.579999983310699462890625, _5039)))) * _411.lamp_color_intensity[_12384].xyz) * fast::max(_411.lamp_color_intensity[_12384].w, 0.0)) * _12624) * float3(0.3183098733425140380859375));
                if (_4577 > 0.0)
                {
                    float _9317 = fast::clamp(dot(_11953, _8783), 0.0, 1.0);
                    float _9321 = fast::max(dot(_11953, _4441), 9.9999997473787516355514526367188e-05);
                    float3 _9334 = (_4441 + _8783) * rsqrt(fast::max(dot(_4441 + _8783, _4441 + _8783), 9.9999999392252902907785028219223e-09));
                    float _9338 = fast::clamp(dot(_11953, _9334), 0.0, 1.0);
                    float _9341 = _4585 * _4585;
                    float _9344 = _9341 * _9341;
                    float _9354 = (1.0 - (_9338 * _9338)) + ((_9338 * _9338) * _9344);
                    _12821 = _12571 + ((((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_4441, _9334), 0.0, 1.0), 5.0))) * ((_9344 / ((3.1415927410125732421875 * _9354) * _9354)) * (0.5 / fast::max((_9317 * sqrt(((_9321 * _9321) * (1.0 - _9344)) + _9344)) + (_9321 * sqrt(((_9317 * _9317) * (1.0 - _9344)) + _9344)), 9.9999999747524270787835121154785e-07)))) * _9317) * _411.lamp_color_intensity[_12384].xyz) * _411.lamp_color_intensity[_12384].w) * _12624);
                }
                else
                {
                    _12821 = _12571;
                }
            }
            _12568 = _12571;
            _12403 = _12407;
        }
        else
        {
            _12568 = _12569;
            _12403 = _12405;
        }
        _12567 = _12568;
        _12402 = _12403;
        _12400 = (((_12222 * _4639) * _4836) * mix(0.7799999713897705078125, 1.0, _4897)) + (((_12265 * _8154) * _4849) * mix(0.1599999964237213134765625, 0.60000002384185791015625, _12009));
    }
    else
    {
        float3 _9803;
        float _9595 = fast::clamp(dot(_12014, _411.sun_dir_and_intensity.xyz), 0.0, 1.0);
        float _9599 = fast::max(dot(_12014, _4441), 9.9999997473787516355514526367188e-05);
        float3 _9612 = (_4441 + _411.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4441 + _411.sun_dir_and_intensity.xyz, _4441 + _411.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
        float _9616 = fast::clamp(dot(_12014, _9612), 0.0, 1.0);
        float _9619 = _4566 * _4566;
        float _9622 = _9619 * _9619;
        float _9632 = (1.0 - (_9616 * _9616)) + ((_9616 * _9616) * _9622);
        do
        {
            float3 _9725 = fast::clamp(_4639, float3(0.0), float3(1.0));
            float _9729 = 1.0 / (1.0 + (0.2877933979034423828125 * _4566));
            float _9734 = _9729 * (1.0 + (0.072488211095333099365234375 * _4566));
            float _9810 = 1.0 - _9599;
            float _9767 = dot(_4441, _411.sun_dir_and_intensity.xyz) - (_9599 * _9595);
            float _9831 = 1.0 - _9595;
            _9803 = (((_9725 * _9729) * (1.0 + (_4566 * ((_9767 > 0.0) ? (_9767 / fast::max(fast::max(_9599, _9595), 9.9999999747524270787835121154785e-07)) : _9767)))) + ((((((_9725 * _9725) * _9734) / fast::max(float3(1.0) - (_9725 * (1.0 - _9734)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_9729 * (1.0 + ((_4566 * _9810) * (0.057108528912067413330078125 + (_9810 * (0.4918818771839141845703125 + (_9810 * ((-0.332181453704833984375) + (_9810 * 0.071442998945713043212890625))))))))))) * (1.0 - (_9729 * (1.0 + ((_4566 * _9831) * (0.057108528912067413330078125 + (_9831 * (0.4918818771839141845703125 + (_9831 * ((-0.332181453704833984375) + (_9831 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _9734, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
            break;
        } while(false);
        float3 _5130 = ((((((float3(1.0) - _4689) * _9803) + (((_4628 + ((float3(1.0) - _4628) * powr(1.0 - fast::clamp(dot(_4441, _9612), 0.0, 1.0), 5.0))) * ((_9622 / ((3.1415927410125732421875 * _9632) * _9632)) * (0.5 / fast::max((_9595 * sqrt(((_9599 * _9599) * (1.0 - _9622)) + _9622)) + (_9599 * sqrt(((_9595 * _9595) * (1.0 - _9622)) + _9622)), 9.9999999747524270787835121154785e-07)))) * _4662)) * _9595) * _411.sun_color.xyz) * _411.sun_dir_and_intensity.w) * _4816;
        float3 _12338;
        if (_4104.y > 0.0)
        {
            float3 _9891 = floor((in.v_world_pos + (_4441 * 0.0599999986588954925537109375)) * 32.0);
            float3 _9852 = _9891;
            float3 _9929 = fract((_9891.xz + (float2(7.099999904632568359375, 5.30000019073486328125) * _9852.y)).xyx * 0.103100001811981201171875);
            float3 _9923 = _9929 + float3(dot(_9929, _9929.yzx + float3(33.3300018310546875)));
            _12338 = _5130 + ((((((float3(0.64999997615814208984375, 0.800000011920928955078125, 1.0) * ((0.0599999986588954925537109375 * fast::clamp((dot(_12014, _411.sun_dir_and_intensity.xyz) + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0)) + (0.0900000035762786865234375 * powr(1.0 - fast::clamp(dot(_12014, _4441), 0.0, 1.0), 3.0)))) + float3((powr(fract((_9923.x + _9923.y) * _9923.z), 36.0) * powr(fast::clamp(dot(_12014, (_4441 + _411.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4441 + _411.sun_dir_and_intensity.xyz, _4441 + _411.sun_dir_and_intensity.xyz), 9.9999999747524270787835121154785e-07))), 0.0, 1.0), 10.0)) * (1.0 - smoothstep(0.014999999664723873138427734375, 0.04500000178813934326171875, _4468)))) * _4104.y) * _411.sun_color.xyz) * _411.sun_dir_and_intensity.w) * _12116);
        }
        else
        {
            _12338 = _5130;
        }
        float3 _12368;
        if (_4577 > 0.0)
        {
            float _9973 = fast::clamp(dot(_11953, _411.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _9977 = fast::max(dot(_11953, _4441), 9.9999997473787516355514526367188e-05);
            float3 _9990 = (_4441 + _411.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4441 + _411.sun_dir_and_intensity.xyz, _4441 + _411.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
            float _9994 = fast::clamp(dot(_11953, _9990), 0.0, 1.0);
            float _9997 = _4585 * _4585;
            float _10000 = _9997 * _9997;
            float _10010 = (1.0 - (_9994 * _9994)) + ((_9994 * _9994) * _10000);
            _12368 = (((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_4441, _9990), 0.0, 1.0), 5.0))) * ((_10000 / ((3.1415927410125732421875 * _10010) * _10010)) * (0.5 / fast::max((_9973 * sqrt(((_9977 * _9977) * (1.0 - _10000)) + _10000)) + (_9977 * sqrt(((_9973 * _9973) * (1.0 - _10000)) + _10000)), 9.9999999747524270787835121154785e-07)))) * _9973) * _411.sun_color.xyz) * _411.sun_dir_and_intensity.w) * _4816;
        }
        else
        {
            _12368 = float3(0.0);
        }
        float3 _12410;
        float3 _12574;
        if ((_411.flags & 8u) != 0u)
        {
            float3 _12336;
            float3 _12367;
            _12367 = _12368;
            _12336 = _12338;
            float3 _5218;
            float3 _12749;
            for (uint _12217 = 0u; _12217 < min(6u, _411.lamp_count); _12367 = _12749, _12336 = _5218, _12217++)
            {
                float3 _10249 = _411.lamp_pos_radius[_12217].xyz - in.v_world_pos;
                float _10253 = fast::max(dot(_10249, _10249), 9.9999999747524270787835121154785e-07);
                float3 _10257 = _10249 * rsqrt(_10253);
                float _10266 = _10253 / fast::max(_411.lamp_pos_radius[_12217].w * _411.lamp_pos_radius[_12217].w, 9.9999999747524270787835121154785e-07);
                float _10271 = fast::clamp(1.0 - (_10266 * _10266), 0.0, 1.0);
                float _10277 = (_10271 * _10271) / fast::max(_10253, 0.00999999977648258209228515625);
                float _12304;
                if (_411.lamp_inner_spot[_12217].y > 0.5)
                {
                    float _10303 = _10277 * smoothstep(_411.lamp_dir_outer[_12217].w, fast::max(_411.lamp_dir_outer[_12217].w + 9.9999997473787516355514526367188e-06, _411.lamp_inner_spot[_12217].x), dot(-_10257, _411.lamp_dir_outer[_12217].xyz));
                    float _12305;
                    if (_12217 == _411.shadow_lamp)
                    {
                        float _12294;
                        do
                        {
                            float _10380 = fast::max(_411.lamp_dir_outer[_411.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _10427 = _411.spot_light_vp * float4(in.v_world_pos + (_11953 * ((((((fast::max(0.0, (_411.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _411.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_10380 * _10380), 0.0, 1.0))) / _10380) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_11953, _10257) * dot(_11953, _10257)), 0.0, 1.0)))), 1.0);
                            float4 _10330 = _10427;
                            if (_10330.w <= 0.0)
                            {
                                _12294 = 1.0;
                                break;
                            }
                            float3 _10438 = _10427.xyz / float3(_10330.w);
                            float3 _10331 = _10438;
                            float2 _10443 = (_10438.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_10443 < float2(0.0)) || any(_10443 > float2(1.0))) || (_10331.z < 0.0)) || (_10331.z > 1.0))
                            {
                                _12294 = 1.0;
                                break;
                            }
                            float4 _10467 = _411.spot_light_vp * float4(_4325, 0.0);
                            float4 _10333 = _10467;
                            float4 _10474 = _411.spot_light_vp * float4(_4328, 0.0);
                            float4 _10334 = _10474;
                            float3 _10335 = (_10467.xyz - (_10438 * _10333.w)) * float3(0.5, -0.5, 1.0);
                            float3 _10336 = (_10474.xyz - (_10438 * _10334.w)) * float3(0.5, -0.5, 1.0);
                            float _10501 = (_10335.x * _10336.y) - (_10335.y * _10336.x);
                            float2 _10533 = select(fast::clamp(float2((_10335.z * _10336.y) - (_10335.y * _10336.z), (_10335.x * _10336.z) - (_10335.z * _10336.x)) / float2(_10501), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_10501) < 9.9999999600419720025001879548654e-13));
                            float _10550 = (_10331.z - _411.shadow_texel_bias.w) - dot(abs(_10533), float2(_411.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _12283;
                            if (_426.up_pcss.w > 0.0)
                            {
                                float _12278;
                                float _12279;
                                _12279 = 0.0;
                                _12278 = 0.0;
                                float _12739;
                                float _12740;
                                for (int _12277 = 0; _12277 < 16; _12279 = _12740, _12278 = _12739, _12277++)
                                {
                                    float _10704;
                                    float _10679 = (float(_12277) * 2.3999631404876708984375) + _7126;
                                    float2 _10568 = (float2(cos(_10679), sin(_10679)) * sqrt((float(_12277) + 0.5) * 0.0625)) * (6.0 * _411.shadow_texel_bias.z);
                                    do
                                    {
                                        _10704 = spot_depth.sample(spot_samp, (_10443 + _10568), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_10704 < (_10550 + dot(_10533, _10568)))
                                    {
                                        _12740 = _12279 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_10704 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _411.lamp_pos_radius[min(5u, _411.shadow_lamp)].w))))));
                                        _12739 = _12278 + 1.0;
                                    }
                                    else
                                    {
                                        _12740 = _12279;
                                        _12739 = _12278;
                                    }
                                }
                                float _12284;
                                if (_12278 > 0.0)
                                {
                                    float _10613 = _12279 / _12278;
                                    _12284 = fast::clamp(0.800000011920928955078125 + (((_10330.w - _10613) / fast::max(_10613, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _12284 = 1.7000000476837158203125;
                                }
                                _12283 = _12284;
                            }
                            else
                            {
                                _12283 = 1.7000000476837158203125;
                            }
                            float _12281;
                            _12281 = 0.0;
                            float _10663;
                            for (int _12280 = 0; _12280 < 16; _12281 = _10663, _12280++)
                            {
                                float _10751;
                                float _10726 = (float(_12280) * 2.3999631404876708984375) + _7126;
                                float2 _10650 = (float2(cos(_10726), sin(_10726)) * sqrt((float(_12280) + 0.5) * 0.0625)) * (_411.shadow_texel_bias.z * _12283);
                                do
                                {
                                    _10751 = spot_depth.sample(spot_samp, (_10443 + _10650), level(0.0)).x;
                                    break;
                                } while(false);
                                _10663 = _12281 + step(_10550 + dot(_10533, _10650), _10751);
                            }
                            _12294 = _12281 * 0.0625;
                            break;
                        } while(false);
                        _12305 = _10303 * _12294;
                    }
                    else
                    {
                        _12305 = _10303;
                    }
                    _12304 = _12305;
                }
                else
                {
                    _12304 = _10277;
                }
                float3 _10999;
                float _10791 = fast::clamp(dot(_12014, _10257), 0.0, 1.0);
                float _10795 = fast::max(dot(_12014, _4441), 9.9999997473787516355514526367188e-05);
                float3 _10808 = (_4441 + _10257) * rsqrt(fast::max(dot(_4441 + _10257, _4441 + _10257), 9.9999999392252902907785028219223e-09));
                float _10812 = fast::clamp(dot(_12014, _10808), 0.0, 1.0);
                float _10815 = _4566 * _4566;
                float _10818 = _10815 * _10815;
                float _10828 = (1.0 - (_10812 * _10812)) + ((_10812 * _10812) * _10818);
                do
                {
                    float3 _10921 = fast::clamp(_4639, float3(0.0), float3(1.0));
                    float _10925 = 1.0 / (1.0 + (0.2877933979034423828125 * _4566));
                    float _10930 = _10925 * (1.0 + (0.072488211095333099365234375 * _4566));
                    float _11006 = 1.0 - _10795;
                    float _10963 = dot(_4441, _10257) - (_10795 * _10791);
                    float _11027 = 1.0 - _10791;
                    _10999 = (((_10921 * _10925) * (1.0 + (_4566 * ((_10963 > 0.0) ? (_10963 / fast::max(fast::max(_10795, _10791), 9.9999999747524270787835121154785e-07)) : _10963)))) + ((((((_10921 * _10921) * _10930) / fast::max(float3(1.0) - (_10921 * (1.0 - _10930)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_10925 * (1.0 + ((_4566 * _11006) * (0.057108528912067413330078125 + (_11006 * (0.4918818771839141845703125 + (_11006 * ((-0.332181453704833984375) + (_11006 * 0.071442998945713043212890625))))))))))) * (1.0 - (_10925 * (1.0 + ((_4566 * _11027) * (0.057108528912067413330078125 + (_11027 * (0.4918818771839141845703125 + (_11027 * ((-0.332181453704833984375) + (_11027 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _10930, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                    break;
                } while(false);
                _5218 = _12336 + (((((((float3(1.0) - _4689) * _10999) + (((_4628 + ((float3(1.0) - _4628) * powr(1.0 - fast::clamp(dot(_4441, _10808), 0.0, 1.0), 5.0))) * ((_10818 / ((3.1415927410125732421875 * _10828) * _10828)) * (0.5 / fast::max((_10791 * sqrt(((_10795 * _10795) * (1.0 - _10818)) + _10818)) + (_10795 * sqrt(((_10791 * _10791) * (1.0 - _10818)) + _10818)), 9.9999999747524270787835121154785e-07)))) * _4662)) * _10791) * _411.lamp_color_intensity[_12217].xyz) * _411.lamp_color_intensity[_12217].w) * _12304);
                if (_4577 > 0.0)
                {
                    float _11069 = fast::clamp(dot(_11953, _10257), 0.0, 1.0);
                    float _11073 = fast::max(dot(_11953, _4441), 9.9999997473787516355514526367188e-05);
                    float3 _11086 = (_4441 + _10257) * rsqrt(fast::max(dot(_4441 + _10257, _4441 + _10257), 9.9999999392252902907785028219223e-09));
                    float _11090 = fast::clamp(dot(_11953, _11086), 0.0, 1.0);
                    float _11093 = _4585 * _4585;
                    float _11096 = _11093 * _11093;
                    float _11106 = (1.0 - (_11090 * _11090)) + ((_11090 * _11090) * _11096);
                    _12749 = _12367 + ((((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_4441, _11086), 0.0, 1.0), 5.0))) * ((_11096 / ((3.1415927410125732421875 * _11106) * _11106)) * (0.5 / fast::max((_11069 * sqrt(((_11073 * _11073) * (1.0 - _11096)) + _11096)) + (_11073 * sqrt(((_11069 * _11069) * (1.0 - _11096)) + _11096)), 9.9999999747524270787835121154785e-07)))) * _11069) * _411.lamp_color_intensity[_12217].xyz) * _411.lamp_color_intensity[_12217].w) * _12304);
                }
                else
                {
                    _12749 = _12367;
                }
            }
            _12574 = _12367;
            _12410 = _12336;
        }
        else
        {
            _12574 = _12368;
            _12410 = _12338;
        }
        float3 _12401;
        if ((_411.flags & 16u) != 0u)
        {
            float3 _11378;
            do
            {
                float3 _11342 = fast::clamp(_4639, float3(0.0), float3(1.0));
                float _11346 = 1.0 / (1.0 + (0.2877933979034423828125 * _4566));
                float _11351 = _11346 * (1.0 + (0.072488211095333099365234375 * _4566));
                float _11427 = 1.0 - _4553;
                float _11443 = _11346 * (1.0 + ((_4566 * _11427) * (0.057108528912067413330078125 + (_11427 * (0.4918818771839141845703125 + (_11427 * ((-0.332181453704833984375) + (_11427 * 0.071442998945713043212890625))))))));
                _11378 = (_11342 * _11443) + ((((_11342 * _11342) * _11351) / fast::max(float3(1.0) - (_11342 * (1.0 - _11351)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _11443));
                break;
            } while(false);
            _12401 = (((_12222 * _11378) * (float3(1.0) - _4689)) * _4836) + (((_12265 * _4670) + (_12222 * fast::max(float3(0.0), _4689 - _4670))) * _4849);
        }
        else
        {
            _12401 = ((_12222 * _4639) * _4836) + (((_12265 * mix(0.25 * _12009, 1.0, _4104.x)) * _8154) * _4849);
        }
        _12567 = _12574;
        _12402 = _12410;
        _12400 = _12401;
    }
    float3 _5310 = _12402 + (_12400 * mix(_411.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(_4808 * 2.5, 0.0, 1.0) * fast::clamp(_4816, 0.0, 1.0))));
    float3 _12534;
    if (!_4444)
    {
        float3 _4270 = _12014;
        float3 _12453;
        do
        {
            float _11498 = (_4447 ? 0.180000007152557373046875 : 0.0) + _411.art_shadow_rim.w;
            if (_11498 <= 0.0)
            {
                _12453 = float3(0.0);
                break;
            }
            float _11508 = 1.0 - fast::clamp(dot(_12014, _4441), 0.0, 1.0);
            _12453 = _411.art_rim_foliage.xyz * ((((((_11498 * (_4447 ? smoothstep(0.579999983310699462890625, 0.7599999904632568359375, _11508) : ((_11508 * _11508) * _11508))) * (0.25 + (0.75 * fast::clamp((dot(_12014, _411.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_4270.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_411.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_4816, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_12119, 0.0, 1.0)));
            break;
        } while(false);
        float3 _12456;
        do
        {
            if ((_411.art_rim_foliage.w <= 0.0) || (_4549 <= 0.0))
            {
                _12456 = float3(0.0);
                break;
            }
            float _11587 = dot(_12014, _411.sun_dir_and_intensity.xyz);
            float _11600 = fast::clamp(dot(_4441, -_411.sun_dir_and_intensity.xyz), 0.0, 1.0);
            _12456 = ((fast::max(_4079.xyz, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_411.sun_color.xyz * fast::max(_411.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_411.art_rim_foliage.w * _4549) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_11587 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_11587, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_11600 * _11600) * sqrt(_11600))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_4816, 0.0, 1.0))) * 0.3183098733425140380859375);
            break;
        } while(false);
        _12534 = (_5310 + _12453) + _12456;
    }
    else
    {
        _12534 = _5310;
    }
    float3 _12533;
    float _12535;
    if (_4444)
    {
        float _5343 = fast::clamp(_4079.w, 0.0, 1.0);
        float _5351 = _4158.x + ((1.0 - _4158.x) * _5343);
        _12535 = _5351;
        _12533 = ((_12402 + (_12265 * _8154)) + (((_12222 * _4079.xyz) * _5343) * (float3(1.0) - _8154))) / float3(_5351);
    }
    else
    {
        _12535 = (_2489.alpha_mode == 2u) ? fast::clamp(_4079.w, 0.0, 1.0) : 1.0;
        _12533 = _12534;
    }
    float3 _12579;
    float _12582;
    float _12584;
    if (_4621 > 0.0)
    {
        float3 _5383 = ((float3(1.0) - _4689) * _4621) * _4079.xyz;
        float3 _4285 = _5383;
        float _5391 = fast::min(_4285.x, fast::min(_4285.y, _4285.z));
        float _5395 = fast::max(1.0 - _5391, 0.001000000047497451305389404296875);
        _12584 = _12535;
        _12582 = _5395;
        _12579 = ((_12533 + ((_5383 - float3(_5391)) * _12222)) + _4582) / float3(_5395);
    }
    else
    {
        _12584 = 1.0;
        _12582 = _12535;
        _12579 = _12533 + _4582;
    }
    float _12588;
    float3 _12590;
    if (_4577 > 0.0)
    {
        float _5420 = fast::clamp(dot(_11953, _4441), 0.0, 1.0);
        float2 _4288 = float2(dfg_tex.sample(dfg_samp, float2(_4585, _5420), level(0.0)).xy);
        float _5436 = (0.039999999105930328369140625 * _4288.x) + _4288.y;
        float3 _5440 = reflect(-_4441, _11953);
        float3 _5454 = env_tex.sample(env_samp, _5440, level(_4585 * _411.max_lod)).xyz;
        float3 _12553;
        do
        {
            if (_411.weather.w <= 0.0)
            {
                _12553 = _5454;
                break;
            }
            _12553 = mix(_5454, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_5454, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_411.weather.w));
            break;
        } while(false);
        float3 _4294 = _5440;
        float3 _11675 = mix(_411.hemi_ground.xyz, _411.hemi_sky.xyz, float3((_4294.y * 0.5) + 0.5));
        float3 _12554;
        do
        {
            if (_411.weather.w <= 0.0)
            {
                _12554 = _11675;
                break;
            }
            _12554 = mix(_11675, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_11675, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_411.weather.w));
            break;
        } while(false);
        float3 _5486 = (_12567 + ((select(_12554, _12553 * _411.ibl_strength, bool3((_411.flags & 16u) != 0u)) * _5436) * fast::clamp((powr(fast::max(_5420 + _12119, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _4585) - 1.0)) - 1.0) + _12119, 0.0, 1.0))) * _4577;
        float _5490 = 1.0 - (_4577 * _5436);
        float _12589;
        float3 _12591;
        if (_4444 || (_4621 > 0.0))
        {
            float _5500 = 1.0 - ((1.0 - _12582) * _5490);
            _12591 = (((_12579 * _12582) * _5490) + _5486) / float3(_5500);
            _12589 = _5500;
        }
        else
        {
            _12591 = (_12579 * _5490) + _5486;
            _12589 = _12582;
        }
        _12590 = _12591;
        _12588 = _12589;
    }
    else
    {
        _12590 = _12579;
        _12588 = _12582;
    }
    float3 _4299 = _4439;
    float3 _12593;
    do
    {
        float _11724 = fast::clamp(_411.art_haze_amount.w, 0.0, 1.0);
        if (_11724 > 0.0)
        {
            float _11730 = fast::max(_426.forward_falloff.w, 0.0);
            float _11736 = fast::clamp((-_4299.y) * _11730, -40.0, 40.0);
            float _11801 = fast::clamp(dot(-_4441, _411.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _11804 = _11801 * _11801;
            float _11807 = _11804 * _11804;
            _12593 = mix((mix(select(_411.art_haze_amount.xyz, _411.fog_color_density.xyz, bool3((_411.flags & 1u) != 0u)), _411.art_haze_amount.xyz, float3(_11724)) + (((_411.sun_color.xyz * fast::min(fast::max(_411.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_11807 * _11807))) * 1.0, _12590, float3(exp(-fast::clamp((((((((_411.flags & 1u) != 0u) ? fast::max(_411.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _11724))) + (_11724 * 0.02199999988079071044921875)) * exp(fast::clamp((_426.right_base.w - _411.camera_pos.y) * _11730, -40.0, 40.0))) * length(_4439)) * ((abs(_11736) < 0.001000000047497451305389404296875) ? (1.0 - (_11736 * 0.5)) : ((1.0 - exp(-_11736)) / _11736)), 0.0, 60.0))));
            break;
        }
        float3 _12592;
        if (((_411.flags & 1u) != 0u) && (_411.fog_color_density.w > 0.0))
        {
            float _11851 = fast::max(_426.forward_falloff.w, 0.0);
            float _11857 = fast::clamp((-_4299.y) * _11851, -40.0, 40.0);
            _12592 = mix((_411.fog_color_density.xyz + (((_411.sun_color.xyz * _411.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4441, _411.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _12590, float3(exp(((-(_411.fog_color_density.w * exp(fast::clamp((_426.right_base.w - _411.camera_pos.y) * _11851, -40.0, 40.0)))) * length(_4439)) * ((abs(_11857) < 0.001000000047497451305389404296875) ? (1.0 - (_11857 * 0.5)) : ((1.0 - exp(-_11857)) / _11857)))));
        }
        else
        {
            _12592 = _12590;
        }
        _12593 = _12592;
        break;
    } while(false);
    out._entryPointOutput = float4(_12593, _12588 * _12584);
    return out;
}
