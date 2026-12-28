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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _2086 [[buffer(0)]], constant PbrSceneUniform& _380 [[buffer(1)]], constant CascadeUniform& _395 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> dfg_tex [[texture(8)]], texture2d<float> contact_tex [[texture(9)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler dfg_samp [[sampler(8)]], sampler contact_samp [[sampler(9)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _3276 = _2086.uv_rot.xy;
    float2 _4365 = in.v_uv * _2086.uv_transform.zw;
    float2 _4359 = _4365;
    float2 _4382 = (_2086.uv_transform.xy + (_4365 * _3276.x)) + (float2(_4359.y, -_4359.x) * _3276.y);
    float4 _3277 = (albedo_tex.sample(albedo_samp, _4382) * _2086.base_color_factor) * in.v_tint;
    float3 _3459 = dfdx(in.v_world_pos);
    float3 _3462 = dfdy(in.v_world_pos);
    float3 _3465 = fast::normalize(in.v_world_normal);
    float3 _3467 = dfdx(_3465);
    float3 _3469 = dfdy(_3465);
    float3 _3284 = orm_tex.sample(orm_samp, _4382).xyz;
    float3 _3285 = (normal_tex.sample(normal_samp, _4382).xyz * 2.0) - float3(1.0);
    float4 _3497 = emissive_tex.sample(emissive_samp, _4382);
    float _3511 = (_2086.alpha_mode == 1u) ? _2086.alpha_cutoff : 0.0;
    float2 _3291 = _2086.uv_rot.zw;
    uint _4393 = uint(_3291.y);
    if (_3511 > 0.0)
    {
        bool _4399 = _3277.w >= _3511;
        bool _9060;
        if ((_4393 & 1u) != 0u)
        {
            float _4405 = fwidth(_3277.w);
            bool _9061;
            if ((((_4405 > 9.9999997473787516355514526367188e-06) && (_2086.base_color_factor.w >= _3511)) && (_3277.w > 0.0)) && (_3277.w < _2086.base_color_factor.w))
            {
                _9061 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_3277.w - _3511) / _4405) + 0.5, 0.0, 1.0);
            }
            else
            {
                _9061 = _4399;
            }
            _9060 = _9061;
        }
        else
        {
            _9060 = _4399;
        }
        if (!_9060)
        {
            discard_fragment();
        }
    }
    if ((_3291.x > 0.0) || ((_4393 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _3291.x) != ((_4393 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
    float3 _3535 = fast::normalize(in.v_world_tangent.xyz - (_3465 * dot(_3465, in.v_world_tangent.xyz)));
    float3 _3559 = fast::normalize((((_3535 * _3285.x) + ((cross(_3465, _3535) * in.v_world_tangent.w) * _3285.y)) * _2086.normal_scale) + (_3465 * _3285.z));
    float3 _9066;
    float3 _9067;
    if (!gl_FrontFacing)
    {
        _9067 = -_3559;
        _9066 = -_3465;
    }
    else
    {
        _9067 = _3559;
        _9066 = _3465;
    }
    float3 _3573 = _380.camera_pos.xyz - in.v_world_pos;
    float3 _3575 = fast::normalize(_3573);
    bool _3578 = _2086.shading_mode == 2u;
    float _3586 = _3578 ? 0.0 : fast::clamp(_3284.z * _2086.metallic_factor, 0.0, 1.0);
    float _3594 = fast::clamp(_3284.y * _2086.roughness_factor, 0.04500000178813934326171875, _3578 ? 0.180000007152557373046875 : 1.0);
    float _3599 = fast::max(length(_3459), length(_3462));
    float2 _3301 = float2(0.0);
    float3 _9113;
    float _9114;
    float _9129;
    if (((any(_380.weather.xyz > float3(0.0)) && (!_3578)) && (_2086.alpha_mode != 2u)) && (_2086.ext_pbr.w <= 0.0))
    {
        float3 _3303 = _9066;
        float _4504 = fast::max(_380.weather.x, 0.85000002384185791015625 * _380.weather.y);
        float3 _9084;
        float _9091;
        float3 _9101;
        float _9104;
        if ((_4504 > 0.0) && (_3303.y > 0.0))
        {
            float _4529 = (((_4504 * smoothstep(0.0, 0.64999997615814208984375, _3303.y)) * _2086.porosity) * (1.0 - _3586)) * fast::clamp((_3594 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _4538 = mix(_3594, 0.119999997317790985107421875, 0.7799999713897705078125 * _4529);
            float _9092;
            float3 _9102;
            float _9105;
            if (((_3303.y > 0.85000002384185791015625) && (_4504 > 0.449999988079071044921875)) && (_3586 < 1.0))
            {
                float2 _4551 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _4697 = floor(_4551);
                float2 _4699 = fract(_4551);
                float2 _4685 = (_4699 * _4699) * (float2(3.0) - (_4699 * 2.0));
                float3 _4738 = fract(_4697.xyx * 0.103100001811981201171875);
                float3 _4732 = _4738 + float3(dot(_4738, _4738.yzx + float3(33.3300018310546875)));
                float3 _4763 = fract((_4697 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _4757 = _4763 + float3(dot(_4763, _4763.yzx + float3(33.3300018310546875)));
                float3 _4788 = fract((_4697 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _4782 = _4788 + float3(dot(_4788, _4788.yzx + float3(33.3300018310546875)));
                float3 _4813 = fract((_4697 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _4807 = _4813 + float3(dot(_4813, _4813.yzx + float3(33.3300018310546875)));
                float2 _4558 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _4846 = floor(_4558);
                float2 _4848 = fract(_4558);
                float2 _4834 = (_4848 * _4848) * (float2(3.0) - (_4848 * 2.0));
                float3 _4887 = fract(_4846.xyx * 0.103100001811981201171875);
                float3 _4881 = _4887 + float3(dot(_4887, _4887.yzx + float3(33.3300018310546875)));
                float3 _4912 = fract((_4846 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _4906 = _4912 + float3(dot(_4912, _4912.yzx + float3(33.3300018310546875)));
                float3 _4937 = fract((_4846 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _4931 = _4937 + float3(dot(_4937, _4937.yzx + float3(33.3300018310546875)));
                float3 _4962 = fract((_4846 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _4956 = _4962 + float3(dot(_4962, _4962.yzx + float3(33.3300018310546875)));
                float _4561 = (0.7200000286102294921875 * mix(mix(fract((_4732.x + _4732.y) * _4732.z), fract((_4757.x + _4757.y) * _4757.z), _4685.x), mix(fract((_4782.x + _4782.y) * _4782.z), fract((_4807.x + _4807.y) * _4807.z), _4685.x), _4685.y)) + (0.2800000011920928955078125 * mix(mix(fract((_4881.x + _4881.y) * _4881.z), fract((_4906.x + _4906.y) * _4906.z), _4834.x), mix(fract((_4931.x + _4931.y) * _4931.z), fract((_4956.x + _4956.y) * _4956.z), _4834.x), _4834.y));
                float _4576 = ((1.0 - _3586) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _3303.y)) * smoothstep(_4561, _4561 + 0.12999999523162841796875, (_4504 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _9093;
                float3 _9103;
                if (_4576 > 0.0)
                {
                    float2 _9071;
                    do
                    {
                        float _5008 = _380.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, _3599));
                        if (_5008 <= 0.0)
                        {
                            _9071 = float2(0.0);
                            break;
                        }
                        float2 _5017 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _4986 = fast::clamp(float4(_380.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _5155 = fract(floor(_5017).xyx * 0.103100001811981201171875);
                        float3 _5149 = _5155 + float3(dot(_5155, _5155.yzx + float3(33.3300018310546875)));
                        float _5173 = fract((_5149.x + _5149.y) * _5149.z);
                        float2 _5112 = (fract(_5017) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5173) - float2(0.5)) * 0.180000007152557373046875);
                        float _5114 = length(_5112);
                        float _5118 = fract((_380.sun_color.w * 1.5499999523162841796875) + _5173);
                        float _5122 = _5114 - (0.310000002384185791015625 * _5118);
                        float _5127 = fast::clamp(1.0 - (abs(_5122) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _5148 = _5112 * (((_4986.x * (((smoothstep(0.0, 0.07999999821186065673828125, _5118) * (1.0 - _5118)) * _5127) * _5127)) * sin(_5122 * 84.0)) / fast::max(_5114, 0.001000000047497451305389404296875));
                        float2 _9068;
                        if (_4986.y > 0.0)
                        {
                            float2 _5037 = (_5017 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _5244 = fract(floor(_5037).xyx * 0.103100001811981201171875);
                            float3 _5238 = _5244 + float3(dot(_5244, _5244.yzx + float3(33.3300018310546875)));
                            float _5262 = fract((_5238.x + _5238.y) * _5238.z);
                            float2 _5201 = (fract(_5037) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5262) - float2(0.5)) * 0.180000007152557373046875);
                            float _5203 = length(_5201);
                            float _5207 = fract(((_380.sun_color.w * 1.4414999485015869140625) + 0.25) + _5262);
                            float _5211 = _5203 - (0.310000002384185791015625 * _5207);
                            float _5216 = fast::clamp(1.0 - (abs(_5211) * 10.5263156890869140625), 0.0, 1.0);
                            _9068 = _5148 + (_5201 * (((_4986.y * (((smoothstep(0.0, 0.07999999821186065673828125, _5207) * (1.0 - _5207)) * _5216) * _5216)) * sin(_5211 * 84.0)) / fast::max(_5203, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9068 = _5148;
                        }
                        float2 _9069;
                        if (_4986.z > 0.0)
                        {
                            float2 _5053 = (_5017 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _5333 = fract(floor(_5053).xyx * 0.103100001811981201171875);
                            float3 _5327 = _5333 + float3(dot(_5333, _5333.yzx + float3(33.3300018310546875)));
                            float _5351 = fract((_5327.x + _5327.y) * _5327.z);
                            float2 _5290 = (fract(_5053) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5351) - float2(0.5)) * 0.180000007152557373046875);
                            float _5292 = length(_5290);
                            float _5296 = fract(((_380.sun_color.w * 1.65850007534027099609375) + 0.5) + _5351);
                            float _5300 = _5292 - (0.310000002384185791015625 * _5296);
                            float _5305 = fast::clamp(1.0 - (abs(_5300) * 10.5263156890869140625), 0.0, 1.0);
                            _9069 = _9068 + (_5290 * (((_4986.z * (((smoothstep(0.0, 0.07999999821186065673828125, _5296) * (1.0 - _5296)) * _5305) * _5305)) * sin(_5300 * 84.0)) / fast::max(_5292, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9069 = _9068;
                        }
                        float2 _9070;
                        if (_4986.w > 0.0)
                        {
                            float2 _5069 = (_5017 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _5422 = fract(floor(_5069).xyx * 0.103100001811981201171875);
                            float3 _5416 = _5422 + float3(dot(_5422, _5422.yzx + float3(33.3300018310546875)));
                            float _5440 = fract((_5416.x + _5416.y) * _5416.z);
                            float2 _5379 = (fract(_5069) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _5440) - float2(0.5)) * 0.180000007152557373046875);
                            float _5381 = length(_5379);
                            float _5385 = fract(((_380.sun_color.w * 1.3329999446868896484375) + 0.75) + _5440);
                            float _5389 = _5381 - (0.310000002384185791015625 * _5385);
                            float _5394 = fast::clamp(1.0 - (abs(_5389) * 10.5263156890869140625), 0.0, 1.0);
                            _9070 = _9069 + (_5379 * (((_4986.w * (((smoothstep(0.0, 0.07999999821186065673828125, _5385) * (1.0 - _5385)) * _5394) * _5394)) * sin(_5389 * 84.0)) / fast::max(_5381, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _9070 = _9069;
                        }
                        _9071 = _9070 * (0.3400000035762786865234375 * _5008);
                        break;
                    } while(false);
                    float2 _4486 = _9071;
                    _9103 = fast::normalize(mix(_9067, fast::normalize(float3(_4486.x, 1.0, _4486.y)), float3(_4576)));
                    _9093 = mix(_4538, 0.064999997615814208984375 + (0.07500000298023223876953125 * _380.weather.y), _4576);
                }
                else
                {
                    _9103 = _9067;
                    _9093 = _4538;
                }
                _9105 = _4576;
                _9102 = _9103;
                _9092 = _9093;
            }
            else
            {
                _9105 = 0.0;
                _9102 = _9067;
                _9092 = _4538;
            }
            _9104 = _9105;
            _9101 = _9102;
            _9091 = _9092;
            _9084 = _3277.xyz * (1.0 - (0.800000011920928955078125 * _4529));
        }
        else
        {
            _9104 = 0.0;
            _9101 = _9067;
            _9091 = _3594;
            _9084 = _3277.xyz;
        }
        float _9107;
        float _9108;
        float3 _9109;
        float _9110;
        float _9111;
        float3 _9112;
        if ((_380.weather.z > 0.0) && (_3303.y >= 0.0))
        {
            float2 _4625 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _4627 = _4625 * 1.60000002384185791015625;
            float2 _5455 = floor(_4627);
            float2 _5457 = fract(_4627);
            float2 _5443 = (_5457 * _5457) * (float2(3.0) - (_5457 * 2.0));
            float3 _5496 = fract(_5455.xyx * 0.103100001811981201171875);
            float3 _5490 = _5496 + float3(dot(_5496, _5496.yzx + float3(33.3300018310546875)));
            float3 _5521 = fract((_5455 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _5515 = _5521 + float3(dot(_5521, _5521.yzx + float3(33.3300018310546875)));
            float3 _5546 = fract((_5455 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _5540 = _5546 + float3(dot(_5546, _5546.yzx + float3(33.3300018310546875)));
            float3 _5571 = fract((_5455 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _5565 = _5571 + float3(dot(_5571, _5571.yzx + float3(33.3300018310546875)));
            float2 _4631 = _4625 * 7.5;
            float2 _5604 = floor(_4631);
            float2 _5606 = fract(_4631);
            float2 _5592 = (_5606 * _5606) * (float2(3.0) - (_5606 * 2.0));
            float3 _5645 = fract(_5604.xyx * 0.103100001811981201171875);
            float3 _5639 = _5645 + float3(dot(_5645, _5645.yzx + float3(33.3300018310546875)));
            float3 _5670 = fract((_5604 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _5664 = _5670 + float3(dot(_5670, _5670.yzx + float3(33.3300018310546875)));
            float3 _5695 = fract((_5604 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _5689 = _5695 + float3(dot(_5695, _5695.yzx + float3(33.3300018310546875)));
            float3 _5720 = fract((_5604 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _5714 = _5720 + float3(dot(_5720, _5720.yzx + float3(33.3300018310546875)));
            float _4639 = ((0.7200000286102294921875 * mix(mix(fract((_5490.x + _5490.y) * _5490.z), fract((_5515.x + _5515.y) * _5515.z), _5443.x), mix(fract((_5540.x + _5540.y) * _5540.z), fract((_5565.x + _5565.y) * _5565.z), _5443.x), _5443.y)) + (0.2800000011920928955078125 * mix(mix(fract((_5639.x + _5639.y) * _5639.z), fract((_5664.x + _5664.y) * _5664.z), _5592.x), mix(fract((_5689.x + _5689.y) * _5689.z), fract((_5714.x + _5714.y) * _5714.z), _5592.x), _5592.y))) - 0.5;
            float _4641 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _380.weather.z) + (_4639 * 0.2700000107288360595703125);
            float _4654 = smoothstep(_4641 - 0.10999999940395355224609375, _4641 + 0.10999999940395355224609375, dot(_9066, fast::normalize(float3(_380.hemi_sky.w, 1.0, _380.hemi_ground.w)))) * fast::clamp(_380.weather.z * 4.0, 0.0, 1.0);
            _9112 = fast::normalize(mix(_9101, _9066, float3(0.699999988079071044921875 * _4654)));
            _9111 = _3586 * (1.0 - _4654);
            _9110 = mix(_9091, 0.4600000083446502685546875, _4654);
            _9109 = mix(_9084, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_4654));
            _9108 = _4654;
            _9107 = _9104 * (1.0 - _4654);
        }
        else
        {
            _9112 = _9101;
            _9111 = _3586;
            _9110 = _9091;
            _9109 = _9084;
            _9108 = 0.0;
            _9107 = _9104;
        }
        _3277.x = _9109.x;
        _3277.y = _9109.y;
        _3277.z = _9109.z;
        _3301 = float2(_9107, _9108);
        _9129 = _9111;
        _9114 = _9110;
        _9113 = _9112;
    }
    else
    {
        _9129 = _3586;
        _9114 = _3594;
        _9113 = _9067;
    }
    float _3643 = fast::clamp(dot(_9113, _3575), 0.0, 1.0);
    float _3646 = _9114 * _9114;
    float _3656 = sqrt(sqrt(fast::clamp((_3646 * _3646) + fast::min((dot(_3467, _3467) + dot(_3469, _3469)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float _3667 = (fast::clamp(_2086.ext_pbr.x, 0.0, 1.0) * (1.0 - _3301.x)) * (1.0 - _3301.y);
    float3 _3672 = ((_3497.xyz * _2086.emissive_factor_strength.xyz) * _2086.emissive_factor_strength.w) * (1.0 - _3301.y);
    float _3675 = fast::clamp(_2086.ext_pbr.y, 0.04500000178813934326171875, 1.0);
    float _3682 = (_2086.ext_pbr.z - 1.0) / (_2086.ext_pbr.z + 1.0);
    float _3707 = _3578 ? 0.0 : fast::clamp(_2086.ext_pbr.w, 0.0, 1.0);
    float _3711 = _3707 * (1.0 - _9129);
    float3 _3718 = mix(float3(mix(mix((_2086.ext_pbr.z <= 0.0) ? 1.0 : ((abs(_2086.ext_pbr.z - 1.5) < 9.9999997473787516355514526367188e-06) ? 0.039999999105930328369140625 : (_3682 * _3682)), 0.0199999995529651641845703125, _3301.x), 0.039999999105930328369140625, _3301.y)), _3277.xyz, float3(_9129));
    float3 _3729 = select((_3277.xyz * (1.0 - _9129)) * (1.0 - _3707), float3(0.0), bool3(_3578));
    float2 _3322 = float2(dfg_tex.sample(dfg_samp, float2(_3656, _3643), level(0.0)).xy);
    float _3745 = fast::clamp(_3322.x + _3322.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _3752 = float3(1.0) + (_3718 * ((1.0 / _3745) - 1.0));
    float3 _3760 = (_3718 * _3322.x) + float3(_3322.y);
    float3 _3779 = fast::clamp(_3760 / fast::max(float3(1.0) - ((_3718 + ((float3(1.0) - _3718) * float3(0.0476190485060214996337890625))) * (1.0 - _3745)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _9221;
    float3 _9293;
    if (((!_3578) && (_2086.alpha_mode != 2u)) && (_3711 <= 0.0))
    {
        float _3796 = mix(1.0, _3284.x, fast::clamp(_2086.occlusion_strength, 0.0, 1.0));
        float _9222;
        float3 _9294;
        if ((_380.flags & 4u) != 0u)
        {
            float4 _3811 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _380.inv_screen), level(0.0));
            float4 _3330 = _3811;
            float _3819 = _3796 * mix(1.0, _3330.w, fast::clamp(_380.ao_strength, 0.0, 1.0));
            float3 _3331 = (_3811.xyz * 2.0) - float3(1.0);
            _9294 = fast::normalize(mix(_9113, ((_395.right_base.xyz * _3331.x) + (_395.up_pcss.xyz * _3331.y)) - (_395.forward_falloff.xyz * _3331.z), float3(_395.features.y * fast::min(0.85000002384185791015625, 1.0 - _3819))));
            _9222 = _3819;
        }
        else
        {
            _9294 = _9113;
            _9222 = _3796;
        }
        _9293 = _9294;
        _9221 = _9222;
    }
    else
    {
        _9293 = _9113;
        _9221 = 1.0;
    }
    float _5744 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _9192;
    if ((_380.flags & 2u) != 0u)
    {
        float _9191;
        do
        {
            float _5788 = dot(in.v_world_pos - _380.camera_pos.xyz, _395.forward_falloff.xyz);
            if (_5788 >= _395.splits.w)
            {
                _9191 = 1.0;
                break;
            }
            int _5809 = (_5788 > _395.splits.z) ? 3 : ((_5788 > _395.splits.y) ? 2 : int(_5788 > _395.splits.x));
            float4x4 _5760 = transpose(_395.cascade_vp[_5809]);
            float _9159;
            do
            {
                float _5906 = (_5809 < 0) ? _380.shadow_texel_bias.z : _380.shadow_texel_bias.x;
                float _9141;
                if (_5809 < 0)
                {
                    float _5918 = fast::max(_380.lamp_dir_outer[_380.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _9141 = (((fast::max(0.0, (_395.cascade_vp[_5809] * float4(in.v_world_pos, 1.0)).w) * _5906) * 2.0) * sqrt(fast::clamp(1.0 - (_5918 * _5918), 0.0, 1.0))) / _5918;
                }
                else
                {
                    _9141 = _395.world_texel[max(0, _5809)];
                }
                float4 _5965 = _395.cascade_vp[_5809] * float4(in.v_world_pos + (_9066 * ((_9141 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9066, _380.sun_dir_and_intensity.xyz) * dot(_9066, _380.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _5868 = _5965;
                if (_5868.w <= 0.0)
                {
                    _9159 = 1.0;
                    break;
                }
                float3 _5976 = _5965.xyz / float3(_5868.w);
                float3 _5869 = _5976;
                float2 _5981 = (_5976.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_5981 < float2(0.0)) || any(_5981 > float2(1.0))) || (_5869.z < 0.0)) || (_5869.z > 1.0))
                {
                    _9159 = 1.0;
                    break;
                }
                float4 _6005 = _395.cascade_vp[_5809] * float4(_3459, 0.0);
                float4 _5871 = _6005;
                float4 _6012 = _395.cascade_vp[_5809] * float4(_3462, 0.0);
                float4 _5872 = _6012;
                float3 _5873 = (_6005.xyz - (_5976 * _5871.w)) * float3(0.5, -0.5, 1.0);
                float3 _5874 = (_6012.xyz - (_5976 * _5872.w)) * float3(0.5, -0.5, 1.0);
                float _6039 = (_5873.x * _5874.y) - (_5873.y * _5874.x);
                float2 _6071 = select(fast::clamp(float2((_5873.z * _5874.y) - (_5873.y * _5874.z), (_5873.x * _5874.z) - (_5873.z * _5874.x)) / float2(_6039), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6039) < 9.9999999600419720025001879548654e-13));
                float _6088 = (_5869.z - ((_5809 < 0) ? _380.shadow_texel_bias.w : _380.shadow_texel_bias.y)) - dot(abs(_6071), float2(_5906) * 0.550000011920928955078125);
                float _9148;
                if ((_395.up_pcss.w > 0.0) && (_5809 <= 0))
                {
                    float _9143;
                    float _9144;
                    _9144 = 0.0;
                    _9143 = 0.0;
                    float _9563;
                    float _9564;
                    for (int _9142 = 0; _9142 < 16; _9144 = _9564, _9143 = _9563, _9142++)
                    {
                        float _6217 = (float(_9142) * 2.3999631404876708984375) + _5744;
                        float2 _6106 = (float2(cos(_6217), sin(_6217)) * sqrt((float(_9142) + 0.5) * 0.0625)) * (6.0 * _5906);
                        float2 _6109 = _5981 + _6106;
                        float _9154;
                        do
                        {
                            if (_5809 < 0)
                            {
                                _9154 = spot_depth.sample(spot_samp, _6109, level(0.0)).x;
                                break;
                            }
                            float3 _6252 = float3(_6109, float(_5809));
                            _9154 = sun_depth.sample(sun_samp, _6252.xy, uint(rint(_6252.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_9154 < (_6088 + dot(_6071, _6106)))
                        {
                            _9564 = _9144 + ((_5809 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9154 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _380.lamp_pos_radius[min(5u, _380.shadow_lamp)].w)))))) : _9154);
                            _9563 = _9143 + 1.0;
                        }
                        else
                        {
                            _9564 = _9144;
                            _9563 = _9143;
                        }
                    }
                    float _9149;
                    if (_9143 > 0.0)
                    {
                        float _6151 = _9144 / _9143;
                        _9149 = fast::clamp(0.800000011920928955078125 + (((_5809 < 0) ? ((_5868.w - _6151) / fast::max(_6151, 0.1500000059604644775390625)) : ((_5869.z - _6151) / length(_5760[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _9149 = 1.7000000476837158203125;
                    }
                    _9148 = _9149;
                }
                else
                {
                    _9148 = 1.7000000476837158203125;
                }
                float _9146;
                _9146 = 0.0;
                float _6201;
                for (int _9145 = 0; _9145 < 16; _9146 = _6201, _9145++)
                {
                    float _6264 = (float(_9145) * 2.3999631404876708984375) + _5744;
                    float2 _6188 = (float2(cos(_6264), sin(_6264)) * sqrt((float(_9145) + 0.5) * 0.0625)) * (_5906 * _9148);
                    float2 _6196 = _5981 + _6188;
                    float _9151;
                    do
                    {
                        if (_5809 < 0)
                        {
                            _9151 = spot_depth.sample(spot_samp, _6196, level(0.0)).x;
                            break;
                        }
                        float3 _6299 = float3(_6196, float(_5809));
                        _9151 = sun_depth.sample(sun_samp, _6299.xy, uint(rint(_6299.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _6201 = _9146 + step(_6088 + dot(_6071, _6188), _9151);
                }
                _9159 = _9146 * 0.0625;
                break;
            } while(false);
            float _5832 = smoothstep(_395.splits[_5809] * 0.89999997615814208984375, _395.splits[_5809], _5788);
            float _9190;
            if (_5832 > 0.0)
            {
                float _9189;
                if (_5809 < 3)
                {
                    int _5840 = _5809 + 1;
                    int _5842 = _5809 + 1;
                    float4x4 _5770 = transpose(_395.cascade_vp[_5842]);
                    float _9178;
                    do
                    {
                        float _6349 = (_5840 < 0) ? _380.shadow_texel_bias.z : _380.shadow_texel_bias.x;
                        float _9160;
                        if (_5840 < 0)
                        {
                            float _6361 = fast::max(_380.lamp_dir_outer[_380.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _9160 = (((fast::max(0.0, (_395.cascade_vp[_5842] * float4(in.v_world_pos, 1.0)).w) * _6349) * 2.0) * sqrt(fast::clamp(1.0 - (_6361 * _6361), 0.0, 1.0))) / _6361;
                        }
                        else
                        {
                            _9160 = _395.world_texel[max(0, _5840)];
                        }
                        float4 _6408 = _395.cascade_vp[_5842] * float4(in.v_world_pos + (_9066 * ((_9160 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9066, _380.sun_dir_and_intensity.xyz) * dot(_9066, _380.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _6311 = _6408;
                        if (_6311.w <= 0.0)
                        {
                            _9178 = 1.0;
                            break;
                        }
                        float3 _6419 = _6408.xyz / float3(_6311.w);
                        float3 _6312 = _6419;
                        float2 _6424 = (_6419.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_6424 < float2(0.0)) || any(_6424 > float2(1.0))) || (_6312.z < 0.0)) || (_6312.z > 1.0))
                        {
                            _9178 = 1.0;
                            break;
                        }
                        float4 _6448 = _395.cascade_vp[_5842] * float4(_3459, 0.0);
                        float4 _6314 = _6448;
                        float4 _6455 = _395.cascade_vp[_5842] * float4(_3462, 0.0);
                        float4 _6315 = _6455;
                        float3 _6316 = (_6448.xyz - (_6419 * _6314.w)) * float3(0.5, -0.5, 1.0);
                        float3 _6317 = (_6455.xyz - (_6419 * _6315.w)) * float3(0.5, -0.5, 1.0);
                        float _6482 = (_6316.x * _6317.y) - (_6316.y * _6317.x);
                        float2 _6514 = select(fast::clamp(float2((_6316.z * _6317.y) - (_6316.y * _6317.z), (_6316.x * _6317.z) - (_6316.z * _6317.x)) / float2(_6482), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6482) < 9.9999999600419720025001879548654e-13));
                        float _6531 = (_6312.z - ((_5840 < 0) ? _380.shadow_texel_bias.w : _380.shadow_texel_bias.y)) - dot(abs(_6514), float2(_6349) * 0.550000011920928955078125);
                        float _9167;
                        if ((_395.up_pcss.w > 0.0) && (_5840 <= 0))
                        {
                            float _9162;
                            float _9163;
                            _9163 = 0.0;
                            _9162 = 0.0;
                            float _9568;
                            float _9569;
                            for (int _9161 = 0; _9161 < 16; _9163 = _9569, _9162 = _9568, _9161++)
                            {
                                float _6660 = (float(_9161) * 2.3999631404876708984375) + _5744;
                                float2 _6549 = (float2(cos(_6660), sin(_6660)) * sqrt((float(_9161) + 0.5) * 0.0625)) * (6.0 * _6349);
                                float2 _6552 = _6424 + _6549;
                                float _9173;
                                do
                                {
                                    if (_5840 < 0)
                                    {
                                        _9173 = spot_depth.sample(spot_samp, _6552, level(0.0)).x;
                                        break;
                                    }
                                    float3 _6695 = float3(_6552, float(_5840));
                                    _9173 = sun_depth.sample(sun_samp, _6695.xy, uint(rint(_6695.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_9173 < (_6531 + dot(_6514, _6549)))
                                {
                                    _9569 = _9163 + ((_5840 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9173 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _380.lamp_pos_radius[min(5u, _380.shadow_lamp)].w)))))) : _9173);
                                    _9568 = _9162 + 1.0;
                                }
                                else
                                {
                                    _9569 = _9163;
                                    _9568 = _9162;
                                }
                            }
                            float _9168;
                            if (_9162 > 0.0)
                            {
                                float _6594 = _9163 / _9162;
                                _9168 = fast::clamp(0.800000011920928955078125 + (((_5840 < 0) ? ((_6311.w - _6594) / fast::max(_6594, 0.1500000059604644775390625)) : ((_6312.z - _6594) / length(_5770[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _9168 = 1.7000000476837158203125;
                            }
                            _9167 = _9168;
                        }
                        else
                        {
                            _9167 = 1.7000000476837158203125;
                        }
                        float _9165;
                        _9165 = 0.0;
                        float _6644;
                        for (int _9164 = 0; _9164 < 16; _9165 = _6644, _9164++)
                        {
                            float _6707 = (float(_9164) * 2.3999631404876708984375) + _5744;
                            float2 _6631 = (float2(cos(_6707), sin(_6707)) * sqrt((float(_9164) + 0.5) * 0.0625)) * (_6349 * _9167);
                            float2 _6639 = _6424 + _6631;
                            float _9170;
                            do
                            {
                                if (_5840 < 0)
                                {
                                    _9170 = spot_depth.sample(spot_samp, _6639, level(0.0)).x;
                                    break;
                                }
                                float3 _6742 = float3(_6639, float(_5840));
                                _9170 = sun_depth.sample(sun_samp, _6742.xy, uint(rint(_6742.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _6644 = _9165 + step(_6531 + dot(_6514, _6631), _9170);
                        }
                        _9178 = _9165 * 0.0625;
                        break;
                    } while(false);
                    _9189 = _9178;
                }
                else
                {
                    _9189 = 1.0;
                }
                _9190 = mix(_9159, _9189, _5832);
            }
            else
            {
                _9190 = _9159;
            }
            _9191 = _9190;
            break;
        } while(false);
        _9192 = _9191;
    }
    else
    {
        _9192 = 1.0;
    }
    float _9193;
    if ((_380.flags & 32u) != 0u)
    {
        _9193 = _9192 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _380.inv_screen), level(0.0)).x;
    }
    else
    {
        _9193 = _9192;
    }
    float3 _6994;
    float _3903 = _9193 * mix(1.0, fast::clamp((fast::clamp(dot(_9113, _380.sun_dir_and_intensity.xyz), 0.0, 1.0) + ((2.0 * _9221) * _9221)) - 1.0, 0.0, 1.0), 0.75);
    float _6786 = fast::clamp(dot(_9113, _380.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _6790 = fast::max(dot(_9113, _3575), 9.9999997473787516355514526367188e-05);
    float3 _6803 = (_3575 + _380.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_3575 + _380.sun_dir_and_intensity.xyz, _3575 + _380.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _6807 = fast::clamp(dot(_9113, _6803), 0.0, 1.0);
    float _6810 = _3656 * _3656;
    float _6813 = _6810 * _6810;
    float _6823 = (1.0 - (_6807 * _6807)) + ((_6807 * _6807) * _6813);
    do
    {
        float3 _6916 = fast::clamp(_3729, float3(0.0), float3(1.0));
        float _6920 = 1.0 / (1.0 + (0.2877933979034423828125 * _3656));
        float _6925 = _6920 * (1.0 + (0.072488211095333099365234375 * _3656));
        float _7001 = 1.0 - _6790;
        float _6958 = dot(_3575, _380.sun_dir_and_intensity.xyz) - (_6790 * _6786);
        float _7022 = 1.0 - _6786;
        _6994 = (((_6916 * _6920) * (1.0 + (_3656 * ((_6958 > 0.0) ? (_6958 / fast::max(fast::max(_6790, _6786), 9.9999999747524270787835121154785e-07)) : _6958)))) + ((((((_6916 * _6916) * _6925) / fast::max(float3(1.0) - (_6916 * (1.0 - _6925)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_6920 * (1.0 + ((_3656 * _7001) * (0.057108528912067413330078125 + (_7001 * (0.4918818771839141845703125 + (_7001 * ((-0.332181453704833984375) + (_7001 * 0.071442998945713043212890625))))))))))) * (1.0 - (_6920 * (1.0 + ((_3656 * _7022) * (0.057108528912067413330078125 + (_7022 * (0.4918818771839141845703125 + (_7022 * ((-0.332181453704833984375) + (_7022 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _6925, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _3923 = ((((((float3(1.0) - _3779) * _6994) + (((_3718 + ((float3(1.0) - _3718) * powr(1.0 - fast::clamp(dot(_3575, _6803), 0.0, 1.0), 5.0))) * ((_6813 / ((3.1415927410125732421875 * _6823) * _6823)) * (0.5 / fast::max((_6786 * sqrt(((_6790 * _6790) * (1.0 - _6813)) + _6813)) + (_6790 * sqrt(((_6786 * _6786) * (1.0 - _6813)) + _6813)), 9.9999999747524270787835121154785e-07)))) * _3752)) * _6786) * _380.sun_color.xyz) * _380.sun_dir_and_intensity.w) * _3903;
    float3 _9366;
    if (_3301.y > 0.0)
    {
        float3 _7082 = floor((in.v_world_pos + (_3575 * 0.0599999986588954925537109375)) * 32.0);
        float3 _7043 = _7082;
        float3 _7120 = fract((_7082.xz + (float2(7.099999904632568359375, 5.30000019073486328125) * _7043.y)).xyx * 0.103100001811981201171875);
        float3 _7114 = _7120 + float3(dot(_7120, _7120.yzx + float3(33.3300018310546875)));
        _9366 = _3923 + ((((((float3(0.64999997615814208984375, 0.800000011920928955078125, 1.0) * ((0.0599999986588954925537109375 * fast::clamp((dot(_9113, _380.sun_dir_and_intensity.xyz) + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0)) + (0.0900000035762786865234375 * powr(1.0 - fast::clamp(dot(_9113, _3575), 0.0, 1.0), 3.0)))) + float3((powr(fract((_7114.x + _7114.y) * _7114.z), 36.0) * powr(fast::clamp(dot(_9113, (_3575 + _380.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_3575 + _380.sun_dir_and_intensity.xyz, _3575 + _380.sun_dir_and_intensity.xyz), 9.9999999747524270787835121154785e-07))), 0.0, 1.0), 10.0)) * (1.0 - smoothstep(0.014999999664723873138427734375, 0.04500000178813934326171875, _3599)))) * _3301.y) * _380.sun_color.xyz) * _380.sun_dir_and_intensity.w) * _9193);
    }
    else
    {
        _9366 = _3923;
    }
    float3 _9448;
    if (_3667 > 0.0)
    {
        float _7164 = fast::clamp(dot(_9066, _380.sun_dir_and_intensity.xyz), 0.0, 1.0);
        float _7168 = fast::max(dot(_9066, _3575), 9.9999997473787516355514526367188e-05);
        float3 _7181 = (_3575 + _380.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_3575 + _380.sun_dir_and_intensity.xyz, _3575 + _380.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
        float _7185 = fast::clamp(dot(_9066, _7181), 0.0, 1.0);
        float _7188 = _3675 * _3675;
        float _7191 = _7188 * _7188;
        float _7201 = (1.0 - (_7185 * _7185)) + ((_7185 * _7185) * _7191);
        _9448 = (((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_3575, _7181), 0.0, 1.0), 5.0))) * ((_7191 / ((3.1415927410125732421875 * _7201) * _7201)) * (0.5 / fast::max((_7164 * sqrt(((_7168 * _7168) * (1.0 - _7191)) + _7191)) + (_7168 * sqrt(((_7164 * _7164) * (1.0 - _7191)) + _7191)), 9.9999999747524270787835121154785e-07)))) * _7164) * _380.sun_color.xyz) * _380.sun_dir_and_intensity.w) * _3903;
    }
    else
    {
        _9448 = float3(0.0);
    }
    float3 _9364;
    float3 _9447;
    if ((_380.flags & 8u) != 0u)
    {
        float3 _9368;
        float3 _9449;
        _9449 = _9448;
        _9368 = _9366;
        float3 _4011;
        float3 _9636;
        for (uint _9273 = 0u; _9273 < min(6u, _380.lamp_count); _9449 = _9636, _9368 = _4011, _9273++)
        {
            float3 _7440 = _380.lamp_pos_radius[_9273].xyz - in.v_world_pos;
            float _7444 = fast::max(dot(_7440, _7440), 9.9999999747524270787835121154785e-07);
            float3 _7448 = _7440 * rsqrt(_7444);
            float _7457 = _7444 / fast::max(_380.lamp_pos_radius[_9273].w * _380.lamp_pos_radius[_9273].w, 9.9999999747524270787835121154785e-07);
            float _7462 = fast::clamp(1.0 - (_7457 * _7457), 0.0, 1.0);
            float _7468 = (_7462 * _7462) / fast::max(_7444, 0.00999999977648258209228515625);
            float _9497;
            if (_380.lamp_inner_spot[_9273].y > 0.5)
            {
                float _7494 = _7468 * smoothstep(_380.lamp_dir_outer[_9273].w, fast::max(_380.lamp_dir_outer[_9273].w + 9.9999997473787516355514526367188e-06, _380.lamp_inner_spot[_9273].x), dot(-_7448, _380.lamp_dir_outer[_9273].xyz));
                float _9498;
                if (_9273 == _380.shadow_lamp)
                {
                    float _9487;
                    do
                    {
                        float _7571 = fast::max(_380.lamp_dir_outer[_380.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _7618 = _380.spot_light_vp * float4(in.v_world_pos + (_9066 * ((((((fast::max(0.0, (_380.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _380.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_7571 * _7571), 0.0, 1.0))) / _7571) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_9066, _7448) * dot(_9066, _7448)), 0.0, 1.0)))), 1.0);
                        float4 _7521 = _7618;
                        if (_7521.w <= 0.0)
                        {
                            _9487 = 1.0;
                            break;
                        }
                        float3 _7629 = _7618.xyz / float3(_7521.w);
                        float3 _7522 = _7629;
                        float2 _7634 = (_7629.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7634 < float2(0.0)) || any(_7634 > float2(1.0))) || (_7522.z < 0.0)) || (_7522.z > 1.0))
                        {
                            _9487 = 1.0;
                            break;
                        }
                        float4 _7658 = _380.spot_light_vp * float4(_3459, 0.0);
                        float4 _7524 = _7658;
                        float4 _7665 = _380.spot_light_vp * float4(_3462, 0.0);
                        float4 _7525 = _7665;
                        float3 _7526 = (_7658.xyz - (_7629 * _7524.w)) * float3(0.5, -0.5, 1.0);
                        float3 _7527 = (_7665.xyz - (_7629 * _7525.w)) * float3(0.5, -0.5, 1.0);
                        float _7692 = (_7526.x * _7527.y) - (_7526.y * _7527.x);
                        float2 _7724 = select(fast::clamp(float2((_7526.z * _7527.y) - (_7526.y * _7527.z), (_7526.x * _7527.z) - (_7526.z * _7527.x)) / float2(_7692), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7692) < 9.9999999600419720025001879548654e-13));
                        float _7741 = (_7522.z - _380.shadow_texel_bias.w) - dot(abs(_7724), float2(_380.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _9476;
                        if (_395.up_pcss.w > 0.0)
                        {
                            float _9471;
                            float _9472;
                            _9472 = 0.0;
                            _9471 = 0.0;
                            float _9637;
                            float _9638;
                            for (int _9470 = 0; _9470 < 16; _9472 = _9638, _9471 = _9637, _9470++)
                            {
                                float _7895;
                                float _7870 = (float(_9470) * 2.3999631404876708984375) + _5744;
                                float2 _7759 = (float2(cos(_7870), sin(_7870)) * sqrt((float(_9470) + 0.5) * 0.0625)) * (6.0 * _380.shadow_texel_bias.z);
                                do
                                {
                                    _7895 = spot_depth.sample(spot_samp, (_7634 + _7759), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_7895 < (_7741 + dot(_7724, _7759)))
                                {
                                    _9638 = _9472 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7895 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _380.lamp_pos_radius[min(5u, _380.shadow_lamp)].w))))));
                                    _9637 = _9471 + 1.0;
                                }
                                else
                                {
                                    _9638 = _9472;
                                    _9637 = _9471;
                                }
                            }
                            float _9477;
                            if (_9471 > 0.0)
                            {
                                float _7804 = _9472 / _9471;
                                _9477 = fast::clamp(0.800000011920928955078125 + (((_7521.w - _7804) / fast::max(_7804, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _9477 = 1.7000000476837158203125;
                            }
                            _9476 = _9477;
                        }
                        else
                        {
                            _9476 = 1.7000000476837158203125;
                        }
                        float _9474;
                        _9474 = 0.0;
                        float _7854;
                        for (int _9473 = 0; _9473 < 16; _9474 = _7854, _9473++)
                        {
                            float _7942;
                            float _7917 = (float(_9473) * 2.3999631404876708984375) + _5744;
                            float2 _7841 = (float2(cos(_7917), sin(_7917)) * sqrt((float(_9473) + 0.5) * 0.0625)) * (_380.shadow_texel_bias.z * _9476);
                            do
                            {
                                _7942 = spot_depth.sample(spot_samp, (_7634 + _7841), level(0.0)).x;
                                break;
                            } while(false);
                            _7854 = _9474 + step(_7741 + dot(_7724, _7841), _7942);
                        }
                        _9487 = _9474 * 0.0625;
                        break;
                    } while(false);
                    _9498 = _7494 * _9487;
                }
                else
                {
                    _9498 = _7494;
                }
                _9497 = _9498;
            }
            else
            {
                _9497 = _7468;
            }
            float3 _8190;
            float _7982 = fast::clamp(dot(_9113, _7448), 0.0, 1.0);
            float _7986 = fast::max(dot(_9113, _3575), 9.9999997473787516355514526367188e-05);
            float3 _7999 = (_3575 + _7448) * rsqrt(fast::max(dot(_3575 + _7448, _3575 + _7448), 9.9999999392252902907785028219223e-09));
            float _8003 = fast::clamp(dot(_9113, _7999), 0.0, 1.0);
            float _8006 = _3656 * _3656;
            float _8009 = _8006 * _8006;
            float _8019 = (1.0 - (_8003 * _8003)) + ((_8003 * _8003) * _8009);
            do
            {
                float3 _8112 = fast::clamp(_3729, float3(0.0), float3(1.0));
                float _8116 = 1.0 / (1.0 + (0.2877933979034423828125 * _3656));
                float _8121 = _8116 * (1.0 + (0.072488211095333099365234375 * _3656));
                float _8197 = 1.0 - _7986;
                float _8154 = dot(_3575, _7448) - (_7986 * _7982);
                float _8218 = 1.0 - _7982;
                _8190 = (((_8112 * _8116) * (1.0 + (_3656 * ((_8154 > 0.0) ? (_8154 / fast::max(fast::max(_7986, _7982), 9.9999999747524270787835121154785e-07)) : _8154)))) + ((((((_8112 * _8112) * _8121) / fast::max(float3(1.0) - (_8112 * (1.0 - _8121)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_8116 * (1.0 + ((_3656 * _8197) * (0.057108528912067413330078125 + (_8197 * (0.4918818771839141845703125 + (_8197 * ((-0.332181453704833984375) + (_8197 * 0.071442998945713043212890625))))))))))) * (1.0 - (_8116 * (1.0 + ((_3656 * _8218) * (0.057108528912067413330078125 + (_8218 * (0.4918818771839141845703125 + (_8218 * ((-0.332181453704833984375) + (_8218 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _8121, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _4011 = _9368 + (((((((float3(1.0) - _3779) * _8190) + (((_3718 + ((float3(1.0) - _3718) * powr(1.0 - fast::clamp(dot(_3575, _7999), 0.0, 1.0), 5.0))) * ((_8009 / ((3.1415927410125732421875 * _8019) * _8019)) * (0.5 / fast::max((_7982 * sqrt(((_7986 * _7986) * (1.0 - _8009)) + _8009)) + (_7986 * sqrt(((_7982 * _7982) * (1.0 - _8009)) + _8009)), 9.9999999747524270787835121154785e-07)))) * _3752)) * _7982) * _380.lamp_color_intensity[_9273].xyz) * _380.lamp_color_intensity[_9273].w) * _9497);
            if (_3667 > 0.0)
            {
                float _8260 = fast::clamp(dot(_9066, _7448), 0.0, 1.0);
                float _8264 = fast::max(dot(_9066, _3575), 9.9999997473787516355514526367188e-05);
                float3 _8277 = (_3575 + _7448) * rsqrt(fast::max(dot(_3575 + _7448, _3575 + _7448), 9.9999999392252902907785028219223e-09));
                float _8281 = fast::clamp(dot(_9066, _8277), 0.0, 1.0);
                float _8284 = _3675 * _3675;
                float _8287 = _8284 * _8284;
                float _8297 = (1.0 - (_8281 * _8281)) + ((_8281 * _8281) * _8287);
                _9636 = _9449 + ((((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_3575, _8277), 0.0, 1.0), 5.0))) * ((_8287 / ((3.1415927410125732421875 * _8297) * _8297)) * (0.5 / fast::max((_8260 * sqrt(((_8264 * _8264) * (1.0 - _8287)) + _8287)) + (_8264 * sqrt(((_8260 * _8260) * (1.0 - _8287)) + _8287)), 9.9999999747524270787835121154785e-07)))) * _8260) * _380.lamp_color_intensity[_9273].xyz) * _380.lamp_color_intensity[_9273].w) * _9497);
            }
            else
            {
                _9636 = _9449;
            }
        }
        _9447 = _9449;
        _9364 = _9368;
    }
    else
    {
        _9447 = _9448;
        _9364 = _9366;
    }
    float3 _4058 = select(float3(_9221), float3(_9221) / fast::max(float3(1.0) - (fast::clamp(_3729, float3(0.0), float3(1.0)) * (1.0 - _9221)), float3(9.9999997473787516355514526367188e-06)), bool3(_395.features.x > 0.0));
    float _4071 = fast::clamp((powr(fast::max(_3643 + _9221, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _3656) - 1.0)) - 1.0) + _9221, 0.0, 1.0);
    float3 _4075 = reflect(-_3575, _9113);
    float3 _8524 = _3718 + ((float3(1.0) - _3718) * powr(1.0 - fast::clamp(_3643, 0.0, 1.0), 5.0));
    float3 _3397 = _8524;
    float3 _9371;
    float3 _9372;
    float3 _9373;
    if ((_380.flags & 16u) != 0u)
    {
        float3 _4093 = env_tex.sample(env_samp, _4075, level(_3656 * _380.max_lod)).xyz;
        float3 _9353;
        do
        {
            if (_380.weather.w <= 0.0)
            {
                _9353 = _4093;
                break;
            }
            _9353 = mix(_4093, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4093, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_380.weather.w));
            break;
        } while(false);
        float3 _4099 = _9353 * _380.ibl_strength;
        float3 _3404 = _9293;
        float3 _8637 = ((((_380.sh[0].xyz * 0.2820949852466583251953125) + ((((_380.sh[1].xyz * _3404.y) + (_380.sh[2].xyz * _3404.z)) + (_380.sh[3].xyz * _3404.x)) * 0.48860299587249755859375)) + (((((_380.sh[4].xyz * _3404.x) * _3404.y) + ((_380.sh[5].xyz * _3404.y) * _3404.z)) + ((_380.sh[7].xyz * _3404.x) * _3404.z)) * 1.09254801273345947265625)) + ((_380.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _3404.z) * _3404.z) - 1.0))) + ((_380.sh[8].xyz * 0.546274006366729736328125) * ((_3404.x * _3404.x) - (_3404.y * _3404.y)));
        float3 _8638 = fast::max(float3(0.0), _8637);
        float3 _9355;
        do
        {
            if (_380.weather.w <= 0.0)
            {
                _9355 = _8638;
                break;
            }
            _9355 = mix(_8638, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8638, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_380.weather.w));
            break;
        } while(false);
        float3 _8720;
        float3 _4106 = (_9355 * _380.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _8684 = fast::clamp(_3729, float3(0.0), float3(1.0));
            float _8688 = 1.0 / (1.0 + (0.2877933979034423828125 * _3656));
            float _8693 = _8688 * (1.0 + (0.072488211095333099365234375 * _3656));
            float _8769 = 1.0 - _3643;
            float _8785 = _8688 * (1.0 + ((_3656 * _8769) * (0.057108528912067413330078125 + (_8769 * (0.4918818771839141845703125 + (_8769 * ((-0.332181453704833984375) + (_8769 * 0.071442998945713043212890625))))))));
            _8720 = (_8684 * _8785) + ((((_8684 * _8684) * _8693) / fast::max(float3(1.0) - (_8684 * (1.0 - _8693)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _8785));
            break;
        } while(false);
        _9373 = _4099;
        _9372 = _4106;
        _9371 = (((_4106 * _8720) * (float3(1.0) - _3779)) * _4058) + (((_4099 * _3760) + (_4106 * fast::max(float3(0.0), _3779 - _3760))) * _4071);
    }
    else
    {
        float3 _3412 = _4075;
        float3 _8822 = mix(_380.hemi_ground.xyz, _380.hemi_sky.xyz, float3((_3412.y * 0.5) + 0.5));
        float3 _9285;
        do
        {
            if (_380.weather.w <= 0.0)
            {
                _9285 = _8822;
                break;
            }
            _9285 = mix(_8822, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8822, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_380.weather.w));
            break;
        } while(false);
        float3 _3413 = _9293;
        float3 _8862 = mix(_380.hemi_ground.xyz, _380.hemi_sky.xyz, float3((_3413.y * 0.5) + 0.5));
        float3 _9318;
        do
        {
            if (_380.weather.w <= 0.0)
            {
                _9318 = _8862;
                break;
            }
            _9318 = mix(_8862, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8862, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_380.weather.w));
            break;
        } while(false);
        _9373 = _9285;
        _9372 = _9318;
        _9371 = ((_9318 * _3729) * _4058) + (((_9285 * mix(0.25 * _9129, 1.0, _3301.x)) * _8524) * _4071);
    }
    float3 _9412;
    float _9413;
    if (_3578)
    {
        float _4169 = fast::clamp(_3277.w, 0.0, 1.0);
        float _4177 = _3397.x + ((1.0 - _3397.x) * _4169);
        _9413 = _4177;
        _9412 = ((_9364 + (_9373 * _8524)) + (((_9372 * _3277.xyz) * _4169) * (float3(1.0) - _8524))) / float3(_4177);
    }
    else
    {
        _9413 = (_2086.alpha_mode == 2u) ? fast::clamp(_3277.w, 0.0, 1.0) : 1.0;
        _9412 = _9364 + _9371;
    }
    float3 _9454;
    float _9457;
    float _9459;
    if (_3711 > 0.0)
    {
        float3 _4209 = ((float3(1.0) - _3779) * _3711) * _3277.xyz;
        float3 _3419 = _4209;
        float _4217 = fast::min(_3419.x, fast::min(_3419.y, _3419.z));
        float _4221 = fast::max(1.0 - _4217, 0.001000000047497451305389404296875);
        _9459 = _9413;
        _9457 = _4221;
        _9454 = ((_9412 + ((_4209 - float3(_4217)) * _9372)) + _3672) / float3(_4221);
    }
    else
    {
        _9459 = 1.0;
        _9457 = _9413;
        _9454 = _9412 + _3672;
    }
    float _9463;
    float3 _9465;
    if (_3667 > 0.0)
    {
        float _4246 = fast::clamp(dot(_9066, _3575), 0.0, 1.0);
        float2 _3422 = float2(dfg_tex.sample(dfg_samp, float2(_3675, _4246), level(0.0)).xy);
        float _4262 = (0.039999999105930328369140625 * _3422.x) + _3422.y;
        float3 _4266 = reflect(-_3575, _9066);
        float3 _4280 = env_tex.sample(env_samp, _4266, level(_3675 * _380.max_lod)).xyz;
        float3 _9427;
        do
        {
            if (_380.weather.w <= 0.0)
            {
                _9427 = _4280;
                break;
            }
            _9427 = mix(_4280, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4280, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_380.weather.w));
            break;
        } while(false);
        float3 _3428 = _4266;
        float3 _8923 = mix(_380.hemi_ground.xyz, _380.hemi_sky.xyz, float3((_3428.y * 0.5) + 0.5));
        float3 _9428;
        do
        {
            if (_380.weather.w <= 0.0)
            {
                _9428 = _8923;
                break;
            }
            _9428 = mix(_8923, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8923, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_380.weather.w));
            break;
        } while(false);
        float3 _4312 = (_9447 + ((select(_9428, _9427 * _380.ibl_strength, bool3((_380.flags & 16u) != 0u)) * _4262) * fast::clamp((powr(fast::max(_4246 + _9221, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _3675) - 1.0)) - 1.0) + _9221, 0.0, 1.0))) * _3667;
        float _4316 = 1.0 - (_3667 * _4262);
        float _9464;
        float3 _9466;
        if (_3578 || (_3711 > 0.0))
        {
            float _4326 = 1.0 - ((1.0 - _9457) * _4316);
            _9466 = (((_9454 * _9457) * _4316) + _4312) / float3(_4326);
            _9464 = _4326;
        }
        else
        {
            _9466 = (_9454 * _4316) + _4312;
            _9464 = _9457;
        }
        _9465 = _9466;
        _9463 = _9464;
    }
    else
    {
        _9465 = _9454;
        _9463 = _9457;
    }
    float3 _3433 = _3573;
    float3 _9467;
    if (((_380.flags & 1u) != 0u) && (_380.fog_color_density.w > 0.0))
    {
        float _8966 = fast::max(_395.forward_falloff.w, 0.0);
        float _8972 = fast::clamp((-_3433.y) * _8966, -40.0, 40.0);
        _9467 = mix((_380.fog_color_density.xyz + (((_380.sun_color.xyz * _380.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_3575, _380.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _9465, float3(exp(((-(_380.fog_color_density.w * exp(fast::clamp((_395.right_base.w - _380.camera_pos.y) * _8966, -40.0, 40.0)))) * length(_3573)) * ((abs(_8972) < 0.001000000047497451305389404296875) ? (1.0 - (_8972 * 0.5)) : ((1.0 - exp(-_8972)) / _8972)))));
    }
    else
    {
        _9467 = _9465;
    }
    out._entryPointOutput = float4(_9467, _9463 * _9459);
    return out;
}
