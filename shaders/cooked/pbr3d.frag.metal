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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _2534 [[buffer(0)]], constant PbrSceneUniform& _416 [[buffer(1)]], constant CascadeUniform& _431 [[buffer(2)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d_array<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texturecube<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], texture2d<float> dfg_tex [[texture(8)]], texture2d<float> contact_tex [[texture(9)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], sampler dfg_samp [[sampler(8)]], sampler contact_samp [[sampler(9)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _4064 = _2534.uv_rot.xy;
    float2 _5462 = in.v_uv * _2534.uv_transform.zw;
    float2 _5456 = _5462;
    float2 _5479 = (_2534.uv_transform.xy + (_5462 * _4064.x)) + (float2(_5456.y, -_5456.x) * _4064.y);
    float4 _4065 = (albedo_tex.sample(albedo_samp, _5479) * _2534.base_color_factor) * in.v_tint;
    float3 _4299 = dfdx(in.v_world_pos);
    float3 _4302 = dfdy(in.v_world_pos);
    float3 _4305 = fast::normalize(in.v_world_normal);
    float3 _4307 = dfdx(_4305);
    float3 _4309 = dfdy(_4305);
    float3 _4072 = orm_tex.sample(orm_samp, _5479).xyz;
    float3 _4073 = (normal_tex.sample(normal_samp, _5479).xyz * 2.0) - float3(1.0);
    float4 _4337 = emissive_tex.sample(emissive_samp, _5479);
    float _4351 = (_2534.alpha_mode == 1u) ? _2534.alpha_cutoff : 0.0;
    float2 _4079 = _2534.uv_rot.zw;
    uint _5490 = uint(_4079.y);
    if (_4351 > 0.0)
    {
        bool _5496 = _4065.w >= _4351;
        bool _11122;
        if ((_5490 & 1u) != 0u)
        {
            float _5502 = fwidth(_4065.w);
            bool _11123;
            if ((((_5502 > 9.9999997473787516355514526367188e-06) && (_2534.base_color_factor.w >= _4351)) && (_4065.w > 0.0)) && (_4065.w < _2534.base_color_factor.w))
            {
                _11123 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_4065.w - _4351) / _5502) + 0.5, 0.0, 1.0);
            }
            else
            {
                _11123 = _5496;
            }
            _11122 = _11123;
        }
        else
        {
            _11122 = _5496;
        }
        if (!_11122)
        {
            discard_fragment();
        }
    }
    if ((_4079.x > 0.0) || ((_5490 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _4079.x) != ((_5490 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
    float3 _4375 = fast::normalize(in.v_world_tangent.xyz - (_4305 * dot(_4305, in.v_world_tangent.xyz)));
    float3 _4399 = fast::normalize((((_4375 * _4073.x) + ((cross(_4305, _4375) * in.v_world_tangent.w) * _4073.y)) * _2534.normal_scale) + (_4305 * _4073.z));
    float3 _11128;
    float3 _11129;
    if (!gl_FrontFacing)
    {
        _11129 = -_4399;
        _11128 = -_4305;
    }
    else
    {
        _11129 = _4399;
        _11128 = _4305;
    }
    float3 _4413 = _416.camera_pos.xyz - in.v_world_pos;
    float3 _4415 = fast::normalize(_4413);
    bool _4418 = _2534.shading_mode == 2u;
    bool _4421 = _2534.shading_mode == 3u;
    float _4429 = _4418 ? 0.0 : fast::clamp(_4072.z * _2534.metallic_factor, 0.0, 1.0);
    float _4437 = fast::clamp(_4072.y * _2534.roughness_factor, 0.04500000178813934326171875, _4418 ? 0.180000007152557373046875 : 1.0);
    float _4442 = fast::max(length(_4299), length(_4302));
    float2 _4090 = float2(0.0);
    float _11184;
    float _11185;
    float3 _11189;
    if (((any(_416.weather.xyz > float3(0.0)) && (!_4418)) && (_2534.alpha_mode != 2u)) && (_2534.ext_pbr.w <= 0.0))
    {
        float3 _4092 = _11128;
        float _5601 = fast::max(_416.weather.x, 0.85000002384185791015625 * _416.weather.y);
        float3 _11146;
        float _11153;
        float3 _11163;
        float _11166;
        if ((_5601 > 0.0) && (_4092.y > 0.0))
        {
            float _5626 = (((_5601 * smoothstep(0.0, 0.64999997615814208984375, _4092.y)) * _2534.porosity) * (1.0 - _4429)) * fast::clamp((_4437 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _5635 = mix(_4437, 0.119999997317790985107421875, 0.7799999713897705078125 * _5626);
            float _11154;
            float3 _11164;
            float _11167;
            if (((_4092.y > 0.85000002384185791015625) && (_5601 > 0.449999988079071044921875)) && (_4429 < 1.0))
            {
                float2 _5648 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _5794 = floor(_5648);
                float2 _5796 = fract(_5648);
                float2 _5782 = (_5796 * _5796) * (float2(3.0) - (_5796 * 2.0));
                float3 _5835 = fract(_5794.xyx * 0.103100001811981201171875);
                float3 _5829 = _5835 + float3(dot(_5835, _5835.yzx + float3(33.3300018310546875)));
                float3 _5860 = fract((_5794 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _5854 = _5860 + float3(dot(_5860, _5860.yzx + float3(33.3300018310546875)));
                float3 _5885 = fract((_5794 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _5879 = _5885 + float3(dot(_5885, _5885.yzx + float3(33.3300018310546875)));
                float3 _5910 = fract((_5794 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _5904 = _5910 + float3(dot(_5910, _5910.yzx + float3(33.3300018310546875)));
                float2 _5655 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _5943 = floor(_5655);
                float2 _5945 = fract(_5655);
                float2 _5931 = (_5945 * _5945) * (float2(3.0) - (_5945 * 2.0));
                float3 _5984 = fract(_5943.xyx * 0.103100001811981201171875);
                float3 _5978 = _5984 + float3(dot(_5984, _5984.yzx + float3(33.3300018310546875)));
                float3 _6009 = fract((_5943 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6003 = _6009 + float3(dot(_6009, _6009.yzx + float3(33.3300018310546875)));
                float3 _6034 = fract((_5943 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6028 = _6034 + float3(dot(_6034, _6034.yzx + float3(33.3300018310546875)));
                float3 _6059 = fract((_5943 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6053 = _6059 + float3(dot(_6059, _6059.yzx + float3(33.3300018310546875)));
                float _5658 = (0.7200000286102294921875 * mix(mix(fract((_5829.x + _5829.y) * _5829.z), fract((_5854.x + _5854.y) * _5854.z), _5782.x), mix(fract((_5879.x + _5879.y) * _5879.z), fract((_5904.x + _5904.y) * _5904.z), _5782.x), _5782.y)) + (0.2800000011920928955078125 * mix(mix(fract((_5978.x + _5978.y) * _5978.z), fract((_6003.x + _6003.y) * _6003.z), _5931.x), mix(fract((_6028.x + _6028.y) * _6028.z), fract((_6053.x + _6053.y) * _6053.z), _5931.x), _5931.y));
                float _5673 = ((1.0 - _4429) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _4092.y)) * smoothstep(_5658, _5658 + 0.12999999523162841796875, (_5601 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _11155;
                float3 _11165;
                if (_5673 > 0.0)
                {
                    float2 _11133;
                    do
                    {
                        float _6105 = _416.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, _4442));
                        if (_6105 <= 0.0)
                        {
                            _11133 = float2(0.0);
                            break;
                        }
                        float2 _6114 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _6083 = fast::clamp(float4(_416.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _6252 = fract(floor(_6114).xyx * 0.103100001811981201171875);
                        float3 _6246 = _6252 + float3(dot(_6252, _6252.yzx + float3(33.3300018310546875)));
                        float _6270 = fract((_6246.x + _6246.y) * _6246.z);
                        float2 _6209 = (fract(_6114) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6270) - float2(0.5)) * 0.180000007152557373046875);
                        float _6211 = length(_6209);
                        float _6215 = fract((_416.sun_color.w * 1.5499999523162841796875) + _6270);
                        float _6219 = _6211 - (0.310000002384185791015625 * _6215);
                        float _6224 = fast::clamp(1.0 - (abs(_6219) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _6245 = _6209 * (((_6083.x * (((smoothstep(0.0, 0.07999999821186065673828125, _6215) * (1.0 - _6215)) * _6224) * _6224)) * sin(_6219 * 84.0)) / fast::max(_6211, 0.001000000047497451305389404296875));
                        float2 _11130;
                        if (_6083.y > 0.0)
                        {
                            float2 _6134 = (_6114 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _6341 = fract(floor(_6134).xyx * 0.103100001811981201171875);
                            float3 _6335 = _6341 + float3(dot(_6341, _6341.yzx + float3(33.3300018310546875)));
                            float _6359 = fract((_6335.x + _6335.y) * _6335.z);
                            float2 _6298 = (fract(_6134) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6359) - float2(0.5)) * 0.180000007152557373046875);
                            float _6300 = length(_6298);
                            float _6304 = fract(((_416.sun_color.w * 1.4414999485015869140625) + 0.25) + _6359);
                            float _6308 = _6300 - (0.310000002384185791015625 * _6304);
                            float _6313 = fast::clamp(1.0 - (abs(_6308) * 10.5263156890869140625), 0.0, 1.0);
                            _11130 = _6245 + (_6298 * (((_6083.y * (((smoothstep(0.0, 0.07999999821186065673828125, _6304) * (1.0 - _6304)) * _6313) * _6313)) * sin(_6308 * 84.0)) / fast::max(_6300, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11130 = _6245;
                        }
                        float2 _11131;
                        if (_6083.z > 0.0)
                        {
                            float2 _6150 = (_6114 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _6430 = fract(floor(_6150).xyx * 0.103100001811981201171875);
                            float3 _6424 = _6430 + float3(dot(_6430, _6430.yzx + float3(33.3300018310546875)));
                            float _6448 = fract((_6424.x + _6424.y) * _6424.z);
                            float2 _6387 = (fract(_6150) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6448) - float2(0.5)) * 0.180000007152557373046875);
                            float _6389 = length(_6387);
                            float _6393 = fract(((_416.sun_color.w * 1.65850007534027099609375) + 0.5) + _6448);
                            float _6397 = _6389 - (0.310000002384185791015625 * _6393);
                            float _6402 = fast::clamp(1.0 - (abs(_6397) * 10.5263156890869140625), 0.0, 1.0);
                            _11131 = _11130 + (_6387 * (((_6083.z * (((smoothstep(0.0, 0.07999999821186065673828125, _6393) * (1.0 - _6393)) * _6402) * _6402)) * sin(_6397 * 84.0)) / fast::max(_6389, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11131 = _11130;
                        }
                        float2 _11132;
                        if (_6083.w > 0.0)
                        {
                            float2 _6166 = (_6114 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _6519 = fract(floor(_6166).xyx * 0.103100001811981201171875);
                            float3 _6513 = _6519 + float3(dot(_6519, _6519.yzx + float3(33.3300018310546875)));
                            float _6537 = fract((_6513.x + _6513.y) * _6513.z);
                            float2 _6476 = (fract(_6166) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6537) - float2(0.5)) * 0.180000007152557373046875);
                            float _6478 = length(_6476);
                            float _6482 = fract(((_416.sun_color.w * 1.3329999446868896484375) + 0.75) + _6537);
                            float _6486 = _6478 - (0.310000002384185791015625 * _6482);
                            float _6491 = fast::clamp(1.0 - (abs(_6486) * 10.5263156890869140625), 0.0, 1.0);
                            _11132 = _11131 + (_6476 * (((_6083.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6482) * (1.0 - _6482)) * _6491) * _6491)) * sin(_6486 * 84.0)) / fast::max(_6478, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11132 = _11131;
                        }
                        _11133 = _11132 * (0.3400000035762786865234375 * _6105);
                        break;
                    } while(false);
                    float2 _5583 = _11133;
                    _11165 = fast::normalize(mix(_11129, fast::normalize(float3(_5583.x, 1.0, _5583.y)), float3(_5673)));
                    _11155 = mix(_5635, 0.064999997615814208984375 + (0.07500000298023223876953125 * _416.weather.y), _5673);
                }
                else
                {
                    _11165 = _11129;
                    _11155 = _5635;
                }
                _11167 = _5673;
                _11164 = _11165;
                _11154 = _11155;
            }
            else
            {
                _11167 = 0.0;
                _11164 = _11129;
                _11154 = _5635;
            }
            _11166 = _11167;
            _11163 = _11164;
            _11153 = _11154;
            _11146 = _4065.xyz * (1.0 - (0.800000011920928955078125 * _5626));
        }
        else
        {
            _11166 = 0.0;
            _11163 = _11129;
            _11153 = _4437;
            _11146 = _4065.xyz;
        }
        float _11169;
        float _11170;
        float3 _11171;
        float _11172;
        float _11173;
        float3 _11174;
        if ((_416.weather.z > 0.0) && (_4092.y >= 0.0))
        {
            float2 _5722 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _5724 = _5722 * 1.60000002384185791015625;
            float2 _6552 = floor(_5724);
            float2 _6554 = fract(_5724);
            float2 _6540 = (_6554 * _6554) * (float2(3.0) - (_6554 * 2.0));
            float3 _6593 = fract(_6552.xyx * 0.103100001811981201171875);
            float3 _6587 = _6593 + float3(dot(_6593, _6593.yzx + float3(33.3300018310546875)));
            float3 _6618 = fract((_6552 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6612 = _6618 + float3(dot(_6618, _6618.yzx + float3(33.3300018310546875)));
            float3 _6643 = fract((_6552 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6637 = _6643 + float3(dot(_6643, _6643.yzx + float3(33.3300018310546875)));
            float3 _6668 = fract((_6552 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _6662 = _6668 + float3(dot(_6668, _6668.yzx + float3(33.3300018310546875)));
            float2 _5728 = _5722 * 7.5;
            float2 _6701 = floor(_5728);
            float2 _6703 = fract(_5728);
            float2 _6689 = (_6703 * _6703) * (float2(3.0) - (_6703 * 2.0));
            float3 _6742 = fract(_6701.xyx * 0.103100001811981201171875);
            float3 _6736 = _6742 + float3(dot(_6742, _6742.yzx + float3(33.3300018310546875)));
            float3 _6767 = fract((_6701 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6761 = _6767 + float3(dot(_6767, _6767.yzx + float3(33.3300018310546875)));
            float3 _6792 = fract((_6701 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6786 = _6792 + float3(dot(_6792, _6792.yzx + float3(33.3300018310546875)));
            float3 _6817 = fract((_6701 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _6811 = _6817 + float3(dot(_6817, _6817.yzx + float3(33.3300018310546875)));
            float _5736 = ((0.7200000286102294921875 * mix(mix(fract((_6587.x + _6587.y) * _6587.z), fract((_6612.x + _6612.y) * _6612.z), _6540.x), mix(fract((_6637.x + _6637.y) * _6637.z), fract((_6662.x + _6662.y) * _6662.z), _6540.x), _6540.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6736.x + _6736.y) * _6736.z), fract((_6761.x + _6761.y) * _6761.z), _6689.x), mix(fract((_6786.x + _6786.y) * _6786.z), fract((_6811.x + _6811.y) * _6811.z), _6689.x), _6689.y))) - 0.5;
            float _5738 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _416.weather.z) + (_5736 * 0.2700000107288360595703125);
            float _5751 = smoothstep(_5738 - 0.10999999940395355224609375, _5738 + 0.10999999940395355224609375, dot(_11128, fast::normalize(float3(_416.hemi_sky.w, 1.0, _416.hemi_ground.w)))) * fast::clamp(_416.weather.z * 4.0, 0.0, 1.0);
            _11174 = fast::normalize(mix(_11163, _11128, float3(0.699999988079071044921875 * _5751)));
            _11173 = _4429 * (1.0 - _5751);
            _11172 = mix(_11153, 0.4600000083446502685546875, _5751);
            _11171 = mix(_11146, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_5751));
            _11170 = _5751;
            _11169 = _11166 * (1.0 - _5751);
        }
        else
        {
            _11174 = _11163;
            _11173 = _4429;
            _11172 = _11153;
            _11171 = _11146;
            _11170 = 0.0;
            _11169 = _11166;
        }
        _4065.x = _11171.x;
        _4065.y = _11171.y;
        _4065.z = _11171.z;
        _4090 = float2(_11169, _11170);
        _11189 = _11174;
        _11185 = _11172;
        _11184 = _11173;
    }
    else
    {
        _11189 = _11129;
        _11185 = _4437;
        _11184 = _4429;
    }
    float _11191;
    if (((!_4418) && (_2534.alpha_mode == 0u)) && (_2534.ext_pbr.w <= 0.0))
    {
        float3 _4101 = _11128;
        float3 _11186;
        float _11187;
        do
        {
            if ((_416.art_moss_amount.w <= 0.0) || (_11184 >= 1.0))
            {
                _11187 = _11185;
                _11186 = _4065.xyz;
                break;
            }
            float _6855 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _4101.y);
            if (_6855 <= 0.0)
            {
                _11187 = _11185;
                _11186 = _4065.xyz;
                break;
            }
            float2 _6867 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
            float2 _6909 = floor(_6867);
            float2 _6911 = fract(_6867);
            float2 _6897 = (_6911 * _6911) * (float2(3.0) - (_6911 * 2.0));
            float3 _6950 = fract(_6909.xyx * 0.103100001811981201171875);
            float3 _6944 = _6950 + float3(dot(_6950, _6950.yzx + float3(33.3300018310546875)));
            float3 _6975 = fract((_6909 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6969 = _6975 + float3(dot(_6975, _6975.yzx + float3(33.3300018310546875)));
            float3 _7000 = fract((_6909 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _6994 = _7000 + float3(dot(_7000, _7000.yzx + float3(33.3300018310546875)));
            float3 _7025 = fract((_6909 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7019 = _7025 + float3(dot(_7025, _7025.yzx + float3(33.3300018310546875)));
            float _6880 = fast::clamp(((_416.art_moss_amount.w * _6855) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_6944.x + _6944.y) * _6944.z), fract((_6969.x + _6969.y) * _6969.z), _6897.x), mix(fract((_6994.x + _6994.y) * _6994.z), fract((_7019.x + _7019.y) * _7019.z), _6897.x), _6897.y)))) * (1.0 - fast::clamp(_11184, 0.0, 1.0)), 0.0, 1.0);
            _11187 = mix(_11185, fast::max(_11185, 0.7799999713897705078125), _6880);
            _11186 = mix(_4065.xyz, _416.art_moss_amount.xyz, float3(_6880 * 0.7200000286102294921875));
            break;
        } while(false);
        _4065.x = _11186.x;
        _4065.y = _11186.y;
        _4065.z = _11186.z;
        _11191 = _11187;
    }
    else
    {
        _11191 = _11185;
    }
    float _4523 = (_2534.alpha_mode == 1u) ? 1.0 : smoothstep(0.02999999932944774627685546875, 0.14000000059604644775390625, _4065.y - fast::max(_4065.x, _4065.z));
    float _4527 = fast::clamp(dot(_11189, _4415), 0.0, 1.0);
    float _4530 = _11191 * _11191;
    float _4540 = sqrt(sqrt(fast::clamp((_4530 * _4530) + fast::min((dot(_4307, _4307) + dot(_4309, _4309)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float _4551 = (fast::clamp(_2534.ext_pbr.x, 0.0, 1.0) * (1.0 - _4090.x)) * (1.0 - _4090.y);
    float3 _4556 = ((_4337.xyz * _2534.emissive_factor_strength.xyz) * _2534.emissive_factor_strength.w) * (1.0 - _4090.y);
    float _4559 = fast::clamp(_2534.ext_pbr.y, 0.04500000178813934326171875, 1.0);
    float _4566 = (_2534.ext_pbr.z - 1.0) / (_2534.ext_pbr.z + 1.0);
    float _4591 = _4418 ? 0.0 : fast::clamp(_2534.ext_pbr.w, 0.0, 1.0);
    float _4595 = _4591 * (1.0 - _11184);
    float3 _4602 = mix(float3(mix(mix((_2534.ext_pbr.z <= 0.0) ? 1.0 : ((abs(_2534.ext_pbr.z - 1.5) < 9.9999997473787516355514526367188e-06) ? 0.039999999105930328369140625 : (_4566 * _4566)), 0.0199999995529651641845703125, _4090.x), 0.039999999105930328369140625, _4090.y)), _4065.xyz, float3(_11184));
    float3 _4613 = select((_4065.xyz * (1.0 - _11184)) * (1.0 - _4591), float3(0.0), bool3(_4418));
    float2 _4117 = float2(dfg_tex.sample(dfg_samp, float2(_4540, _4527), level(0.0)).xy);
    float _4629 = fast::clamp(_4117.x + _4117.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _4636 = float3(1.0) + (_4602 * ((1.0 / _4629) - 1.0));
    float3 _4644 = (_4602 * _4117.x) + float3(_4117.y);
    float3 _4663 = fast::clamp(_4644 / fast::max(float3(1.0) - ((_4602 + ((float3(1.0) - _4602) * float3(0.0476190485060214996337890625))) * (1.0 - _4629)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _11294;
    float3 _11321;
    if (((!_4418) && (_2534.alpha_mode != 2u)) && (_4595 <= 0.0))
    {
        float _4680 = mix(1.0, _4072.x, fast::clamp(_2534.occlusion_strength, 0.0, 1.0));
        float _11295;
        float3 _11322;
        if ((_416.flags & 4u) != 0u)
        {
            float4 _4695 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _416.inv_screen), level(0.0));
            float4 _4125 = _4695;
            float _4703 = _4680 * mix(1.0, _4125.w, fast::clamp(_416.ao_strength, 0.0, 1.0));
            float3 _4126 = (_4695.xyz * 2.0) - float3(1.0);
            _11322 = fast::normalize(mix(_11189, ((_431.right_base.xyz * _4126.x) + (_431.up_pcss.xyz * _4126.y)) - (_431.forward_falloff.xyz * _4126.z), float3(_431.features.y * fast::min(0.85000002384185791015625, 1.0 - _4703))));
            _11295 = _4703;
        }
        else
        {
            _11322 = _11189;
            _11295 = _4680;
        }
        _11321 = _11322;
        _11294 = _11295;
    }
    else
    {
        _11321 = _11189;
        _11294 = 1.0;
    }
    float _7049 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _11265;
    if ((_416.flags & 2u) != 0u)
    {
        float _11264;
        do
        {
            float _7093 = dot(in.v_world_pos - _416.camera_pos.xyz, _431.forward_falloff.xyz);
            if (_7093 >= _431.splits.w)
            {
                _11264 = 1.0;
                break;
            }
            int _7114 = (_7093 > _431.splits.z) ? 3 : ((_7093 > _431.splits.y) ? 2 : int(_7093 > _431.splits.x));
            float4x4 _7065 = transpose(_431.cascade_vp[_7114]);
            float _11232;
            do
            {
                float _7211 = (_7114 < 0) ? _416.shadow_texel_bias.z : _416.shadow_texel_bias.x;
                float _11214;
                if (_7114 < 0)
                {
                    float _7223 = fast::max(_416.lamp_dir_outer[_416.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _11214 = (((fast::max(0.0, (_431.cascade_vp[_7114] * float4(in.v_world_pos, 1.0)).w) * _7211) * 2.0) * sqrt(fast::clamp(1.0 - (_7223 * _7223), 0.0, 1.0))) / _7223;
                }
                else
                {
                    _11214 = _431.world_texel[max(0, _7114)];
                }
                float4 _7270 = _431.cascade_vp[_7114] * float4(in.v_world_pos + (_11128 * ((_11214 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_11128, _416.sun_dir_and_intensity.xyz) * dot(_11128, _416.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _7173 = _7270;
                if (_7173.w <= 0.0)
                {
                    _11232 = 1.0;
                    break;
                }
                float3 _7281 = _7270.xyz / float3(_7173.w);
                float3 _7174 = _7281;
                float2 _7286 = (_7281.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_7286 < float2(0.0)) || any(_7286 > float2(1.0))) || (_7174.z < 0.0)) || (_7174.z > 1.0))
                {
                    _11232 = 1.0;
                    break;
                }
                float4 _7310 = _431.cascade_vp[_7114] * float4(_4299, 0.0);
                float4 _7176 = _7310;
                float4 _7317 = _431.cascade_vp[_7114] * float4(_4302, 0.0);
                float4 _7177 = _7317;
                float3 _7178 = (_7310.xyz - (_7281 * _7176.w)) * float3(0.5, -0.5, 1.0);
                float3 _7179 = (_7317.xyz - (_7281 * _7177.w)) * float3(0.5, -0.5, 1.0);
                float _7344 = (_7178.x * _7179.y) - (_7178.y * _7179.x);
                float2 _7376 = select(fast::clamp(float2((_7178.z * _7179.y) - (_7178.y * _7179.z), (_7178.x * _7179.z) - (_7178.z * _7179.x)) / float2(_7344), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7344) < 9.9999999600419720025001879548654e-13));
                float _7393 = (_7174.z - ((_7114 < 0) ? _416.shadow_texel_bias.w : _416.shadow_texel_bias.y)) - dot(abs(_7376), float2(_7211) * 0.550000011920928955078125);
                float _11221;
                if ((_431.up_pcss.w > 0.0) && (_7114 <= 0))
                {
                    float _11216;
                    float _11217;
                    _11217 = 0.0;
                    _11216 = 0.0;
                    float _11747;
                    float _11748;
                    for (int _11215 = 0; _11215 < 16; _11217 = _11748, _11216 = _11747, _11215++)
                    {
                        float _7522 = (float(_11215) * 2.3999631404876708984375) + _7049;
                        float2 _7411 = (float2(cos(_7522), sin(_7522)) * sqrt((float(_11215) + 0.5) * 0.0625)) * (6.0 * _7211);
                        float2 _7414 = _7286 + _7411;
                        float _11227;
                        do
                        {
                            if (_7114 < 0)
                            {
                                _11227 = spot_depth.sample(spot_samp, _7414, level(0.0)).x;
                                break;
                            }
                            float3 _7557 = float3(_7414, float(_7114));
                            _11227 = sun_depth.sample(sun_samp, _7557.xy, uint(rint(_7557.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_11227 < (_7393 + dot(_7376, _7411)))
                        {
                            _11748 = _11217 + ((_7114 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11227 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _416.lamp_pos_radius[min(5u, _416.shadow_lamp)].w)))))) : _11227);
                            _11747 = _11216 + 1.0;
                        }
                        else
                        {
                            _11748 = _11217;
                            _11747 = _11216;
                        }
                    }
                    float _11222;
                    if (_11216 > 0.0)
                    {
                        float _7456 = _11217 / _11216;
                        _11222 = fast::clamp(0.800000011920928955078125 + (((_7114 < 0) ? ((_7173.w - _7456) / fast::max(_7456, 0.1500000059604644775390625)) : ((_7174.z - _7456) / length(_7065[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _11222 = 1.7000000476837158203125;
                    }
                    _11221 = _11222;
                }
                else
                {
                    _11221 = 1.7000000476837158203125;
                }
                float _11219;
                _11219 = 0.0;
                float _7506;
                for (int _11218 = 0; _11218 < 16; _11219 = _7506, _11218++)
                {
                    float _7569 = (float(_11218) * 2.3999631404876708984375) + _7049;
                    float2 _7493 = (float2(cos(_7569), sin(_7569)) * sqrt((float(_11218) + 0.5) * 0.0625)) * (_7211 * _11221);
                    float2 _7501 = _7286 + _7493;
                    float _11224;
                    do
                    {
                        if (_7114 < 0)
                        {
                            _11224 = spot_depth.sample(spot_samp, _7501, level(0.0)).x;
                            break;
                        }
                        float3 _7604 = float3(_7501, float(_7114));
                        _11224 = sun_depth.sample(sun_samp, _7604.xy, uint(rint(_7604.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _7506 = _11219 + step(_7393 + dot(_7376, _7493), _11224);
                }
                _11232 = _11219 * 0.0625;
                break;
            } while(false);
            float _7137 = smoothstep(_431.splits[_7114] * 0.89999997615814208984375, _431.splits[_7114], _7093);
            float _11263;
            if (_7137 > 0.0)
            {
                float _11262;
                if (_7114 < 3)
                {
                    int _7145 = _7114 + 1;
                    int _7147 = _7114 + 1;
                    float4x4 _7075 = transpose(_431.cascade_vp[_7147]);
                    float _11251;
                    do
                    {
                        float _7654 = (_7145 < 0) ? _416.shadow_texel_bias.z : _416.shadow_texel_bias.x;
                        float _11233;
                        if (_7145 < 0)
                        {
                            float _7666 = fast::max(_416.lamp_dir_outer[_416.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _11233 = (((fast::max(0.0, (_431.cascade_vp[_7147] * float4(in.v_world_pos, 1.0)).w) * _7654) * 2.0) * sqrt(fast::clamp(1.0 - (_7666 * _7666), 0.0, 1.0))) / _7666;
                        }
                        else
                        {
                            _11233 = _431.world_texel[max(0, _7145)];
                        }
                        float4 _7713 = _431.cascade_vp[_7147] * float4(in.v_world_pos + (_11128 * ((_11233 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_11128, _416.sun_dir_and_intensity.xyz) * dot(_11128, _416.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _7616 = _7713;
                        if (_7616.w <= 0.0)
                        {
                            _11251 = 1.0;
                            break;
                        }
                        float3 _7724 = _7713.xyz / float3(_7616.w);
                        float3 _7617 = _7724;
                        float2 _7729 = (_7724.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_7729 < float2(0.0)) || any(_7729 > float2(1.0))) || (_7617.z < 0.0)) || (_7617.z > 1.0))
                        {
                            _11251 = 1.0;
                            break;
                        }
                        float4 _7753 = _431.cascade_vp[_7147] * float4(_4299, 0.0);
                        float4 _7619 = _7753;
                        float4 _7760 = _431.cascade_vp[_7147] * float4(_4302, 0.0);
                        float4 _7620 = _7760;
                        float3 _7621 = (_7753.xyz - (_7724 * _7619.w)) * float3(0.5, -0.5, 1.0);
                        float3 _7622 = (_7760.xyz - (_7724 * _7620.w)) * float3(0.5, -0.5, 1.0);
                        float _7787 = (_7621.x * _7622.y) - (_7621.y * _7622.x);
                        float2 _7819 = select(fast::clamp(float2((_7621.z * _7622.y) - (_7621.y * _7622.z), (_7621.x * _7622.z) - (_7621.z * _7622.x)) / float2(_7787), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_7787) < 9.9999999600419720025001879548654e-13));
                        float _7836 = (_7617.z - ((_7145 < 0) ? _416.shadow_texel_bias.w : _416.shadow_texel_bias.y)) - dot(abs(_7819), float2(_7654) * 0.550000011920928955078125);
                        float _11240;
                        if ((_431.up_pcss.w > 0.0) && (_7145 <= 0))
                        {
                            float _11235;
                            float _11236;
                            _11236 = 0.0;
                            _11235 = 0.0;
                            float _11752;
                            float _11753;
                            for (int _11234 = 0; _11234 < 16; _11236 = _11753, _11235 = _11752, _11234++)
                            {
                                float _7965 = (float(_11234) * 2.3999631404876708984375) + _7049;
                                float2 _7854 = (float2(cos(_7965), sin(_7965)) * sqrt((float(_11234) + 0.5) * 0.0625)) * (6.0 * _7654);
                                float2 _7857 = _7729 + _7854;
                                float _11246;
                                do
                                {
                                    if (_7145 < 0)
                                    {
                                        _11246 = spot_depth.sample(spot_samp, _7857, level(0.0)).x;
                                        break;
                                    }
                                    float3 _8000 = float3(_7857, float(_7145));
                                    _11246 = sun_depth.sample(sun_samp, _8000.xy, uint(rint(_8000.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_11246 < (_7836 + dot(_7819, _7854)))
                                {
                                    _11753 = _11236 + ((_7145 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11246 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _416.lamp_pos_radius[min(5u, _416.shadow_lamp)].w)))))) : _11246);
                                    _11752 = _11235 + 1.0;
                                }
                                else
                                {
                                    _11753 = _11236;
                                    _11752 = _11235;
                                }
                            }
                            float _11241;
                            if (_11235 > 0.0)
                            {
                                float _7899 = _11236 / _11235;
                                _11241 = fast::clamp(0.800000011920928955078125 + (((_7145 < 0) ? ((_7616.w - _7899) / fast::max(_7899, 0.1500000059604644775390625)) : ((_7617.z - _7899) / length(_7075[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11241 = 1.7000000476837158203125;
                            }
                            _11240 = _11241;
                        }
                        else
                        {
                            _11240 = 1.7000000476837158203125;
                        }
                        float _11238;
                        _11238 = 0.0;
                        float _7949;
                        for (int _11237 = 0; _11237 < 16; _11238 = _7949, _11237++)
                        {
                            float _8012 = (float(_11237) * 2.3999631404876708984375) + _7049;
                            float2 _7936 = (float2(cos(_8012), sin(_8012)) * sqrt((float(_11237) + 0.5) * 0.0625)) * (_7654 * _11240);
                            float2 _7944 = _7729 + _7936;
                            float _11243;
                            do
                            {
                                if (_7145 < 0)
                                {
                                    _11243 = spot_depth.sample(spot_samp, _7944, level(0.0)).x;
                                    break;
                                }
                                float3 _8047 = float3(_7944, float(_7145));
                                _11243 = sun_depth.sample(sun_samp, _8047.xy, uint(rint(_8047.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _7949 = _11238 + step(_7836 + dot(_7819, _7936), _11243);
                        }
                        _11251 = _11238 * 0.0625;
                        break;
                    } while(false);
                    _11262 = _11251;
                }
                else
                {
                    _11262 = 1.0;
                }
                _11263 = mix(_11232, _11262, _7137);
            }
            else
            {
                _11263 = _11232;
            }
            _11264 = _11263;
            break;
        } while(false);
        _11265 = _11264;
    }
    else
    {
        _11265 = 1.0;
    }
    float _11291;
    if ((_416.flags & 32u) != 0u)
    {
        _11291 = _11265 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _416.inv_screen), level(0.0)).x;
    }
    else
    {
        _11291 = _11265;
    }
    float _4782 = dot(_11189, _416.sun_dir_and_intensity.xyz);
    float _4790 = _11291 * mix(1.0, fast::clamp((fast::clamp(_4782, 0.0, 1.0) + ((2.0 * _11294) * _11294)) - 1.0, 0.0, 1.0), _4421 ? 0.5 : 0.75);
    float3 _4810 = select(float3(_11294), float3(_11294) / fast::max(float3(1.0) - (fast::clamp(_4613, float3(0.0), float3(1.0)) * (1.0 - _11294)), float3(9.9999997473787516355514526367188e-06)), bool3(_431.features.x > 0.0));
    float _4823 = fast::clamp((powr(fast::max(_4527 + _11294, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _4540) - 1.0)) - 1.0) + _11294, 0.0, 1.0);
    float3 _4827 = reflect(-_4415, _11189);
    float3 _8077 = _4602 + ((float3(1.0) - _4602) * powr(1.0 - fast::clamp(_4527, 0.0, 1.0), 5.0));
    float3 _4144 = _8077;
    float3 _11395;
    float3 _11434;
    if ((_416.flags & 16u) != 0u)
    {
        float3 _4845 = env_tex.sample(env_samp, _4827, level(_4540 * _416.max_lod)).xyz;
        float3 _11345;
        do
        {
            if (_416.weather.w <= 0.0)
            {
                _11345 = _4845;
                break;
            }
            _11345 = mix(_4845, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4845, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_416.weather.w));
            break;
        } while(false);
        float3 _4151 = _11321;
        float3 _8190 = ((((_416.sh[0].xyz * 0.2820949852466583251953125) + ((((_416.sh[1].xyz * _4151.y) + (_416.sh[2].xyz * _4151.z)) + (_416.sh[3].xyz * _4151.x)) * 0.48860299587249755859375)) + (((((_416.sh[4].xyz * _4151.x) * _4151.y) + ((_416.sh[5].xyz * _4151.y) * _4151.z)) + ((_416.sh[7].xyz * _4151.x) * _4151.z)) * 1.09254801273345947265625)) + ((_416.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _4151.z) * _4151.z) - 1.0))) + ((_416.sh[8].xyz * 0.546274006366729736328125) * ((_4151.x * _4151.x) - (_4151.y * _4151.y)));
        float3 _8191 = fast::max(float3(0.0), _8190);
        float3 _11347;
        do
        {
            if (_416.weather.w <= 0.0)
            {
                _11347 = _8191;
                break;
            }
            _11347 = mix(_8191, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8191, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_416.weather.w));
            break;
        } while(false);
        _11434 = _11345 * _416.ibl_strength;
        _11395 = (_11347 * _416.ibl_strength) * float3(0.3183098733425140380859375);
    }
    else
    {
        float3 _4152 = _4827;
        float3 _8232 = mix(_416.hemi_ground.xyz, _416.hemi_sky.xyz, float3((_4152.y * 0.5) + 0.5));
        float3 _11317;
        do
        {
            if (_416.weather.w <= 0.0)
            {
                _11317 = _8232;
                break;
            }
            _11317 = mix(_8232, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8232, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_416.weather.w));
            break;
        } while(false);
        float3 _4153 = _11321;
        float3 _8272 = mix(_416.hemi_ground.xyz, _416.hemi_sky.xyz, float3((_4153.y * 0.5) + 0.5));
        float3 _11344;
        do
        {
            if (_416.weather.w <= 0.0)
            {
                _11344 = _8272;
                break;
            }
            _11344 = mix(_8272, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_8272, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_416.weather.w));
            break;
        } while(false);
        _11434 = _11317;
        _11395 = _11344;
    }
    float3 _11454;
    float3 _11458;
    float3 _11600;
    if (_4421)
    {
        float _4871 = smoothstep(0.0599999986588954925537109375, 0.14000000059604644775390625, _4782) * smoothstep(0.3499999940395355224609375, 0.64999997615814208984375, _4790);
        float3 _4888 = _416.sun_color.xyz * fast::max(_416.sun_dir_and_intensity.w, 0.0);
        float _4913 = mix(0.97500002384185791015625, 0.839999973773956298828125, _4540);
        float3 _4954 = ((((_4613 + ((mix(float3(1.0), _4065.xyz, float3(_11184)) * mix(0.180000007152557373046875, 0.64999997615814208984375, _11184)) * ((smoothstep(_4913 - 0.014999999664723873138427734375, _4913 + 0.014999999664723873138427734375, fast::clamp(dot(_11189, (_4415 + _416.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4415 + _416.sun_dir_and_intensity.xyz, _4415 + _416.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09))), 0.0, 1.0)) * fast::clamp(1.0 - (0.819999992847442626953125 * _4540), 0.0, 1.0)) * _4871))) * ((0.519999980926513671875 * _4871) + (0.4799999892711639404296875 * (smoothstep(0.519999980926513671875, 0.60000002384185791015625, _4782) * smoothstep(0.550000011920928955078125, 0.85000002384185791015625, _4790))))) + ((_4613 * float3(1.0, 0.4199999868869781494140625, 0.2199999988079071044921875)) * ((0.20000000298023223876953125 * _4871) * (1.0 - _4871)))) * _4888) * float3(0.3183098733425140380859375);
        float3 _11460;
        if (_4090.y > 0.0)
        {
            float3 _8340 = floor((in.v_world_pos + (_4415 * 0.0599999986588954925537109375)) * 32.0);
            float3 _8301 = _8340;
            float3 _8378 = fract((_8340.xz + (float2(7.099999904632568359375, 5.30000019073486328125) * _8301.y)).xyx * 0.103100001811981201171875);
            float3 _8372 = _8378 + float3(dot(_8378, _8378.yzx + float3(33.3300018310546875)));
            _11460 = _4954 + (((((float3(0.64999997615814208984375, 0.800000011920928955078125, 1.0) * ((0.0599999986588954925537109375 * fast::clamp((dot(_11189, _416.sun_dir_and_intensity.xyz) + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0)) + (0.0900000035762786865234375 * powr(1.0 - fast::clamp(dot(_11189, _4415), 0.0, 1.0), 3.0)))) + float3((powr(fract((_8372.x + _8372.y) * _8372.z), 36.0) * powr(fast::clamp(dot(_11189, (_4415 + _416.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4415 + _416.sun_dir_and_intensity.xyz, _4415 + _416.sun_dir_and_intensity.xyz), 9.9999999747524270787835121154785e-07))), 0.0, 1.0), 10.0)) * (1.0 - smoothstep(0.014999999664723873138427734375, 0.04500000178813934326171875, _4442)))) * _4090.y) * _4888) * _11291);
        }
        else
        {
            _11460 = _4954;
        }
        float3 _11601;
        if (_4551 > 0.0)
        {
            float _8422 = fast::clamp(dot(_11128, _416.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _8426 = fast::max(dot(_11128, _4415), 9.9999997473787516355514526367188e-05);
            float3 _8439 = (_4415 + _416.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4415 + _416.sun_dir_and_intensity.xyz, _4415 + _416.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
            float _8443 = fast::clamp(dot(_11128, _8439), 0.0, 1.0);
            float _8446 = _4559 * _4559;
            float _8449 = _8446 * _8446;
            float _8459 = (1.0 - (_8443 * _8443)) + ((_8443 * _8443) * _8449);
            _11601 = ((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_4415, _8439), 0.0, 1.0), 5.0))) * ((_8449 / ((3.1415927410125732421875 * _8459) * _8459)) * (0.5 / fast::max((_8422 * sqrt(((_8426 * _8426) * (1.0 - _8449)) + _8449)) + (_8426 * sqrt(((_8422 * _8422) * (1.0 - _8449)) + _8449)), 9.9999999747524270787835121154785e-07)))) * _8422) * _4888) * _4790;
        }
        else
        {
            _11601 = float3(0.0);
        }
        _11600 = _11601;
        _11458 = _11460;
        _11454 = (((_11395 * _4613) * _4810) * mix(0.7799999713897705078125, 1.0, _4871)) + (((_11434 * _8077) * _4823) * mix(0.1599999964237213134765625, 0.60000002384185791015625, _11184));
    }
    else
    {
        float3 _8908;
        float _8700 = fast::clamp(dot(_11189, _416.sun_dir_and_intensity.xyz), 0.0, 1.0);
        float _8704 = fast::max(dot(_11189, _4415), 9.9999997473787516355514526367188e-05);
        float3 _8717 = (_4415 + _416.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4415 + _416.sun_dir_and_intensity.xyz, _4415 + _416.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
        float _8721 = fast::clamp(dot(_11189, _8717), 0.0, 1.0);
        float _8724 = _4540 * _4540;
        float _8727 = _8724 * _8724;
        float _8737 = (1.0 - (_8721 * _8721)) + ((_8721 * _8721) * _8727);
        do
        {
            float3 _8830 = fast::clamp(_4613, float3(0.0), float3(1.0));
            float _8834 = 1.0 / (1.0 + (0.2877933979034423828125 * _4540));
            float _8839 = _8834 * (1.0 + (0.072488211095333099365234375 * _4540));
            float _8915 = 1.0 - _8704;
            float _8872 = dot(_4415, _416.sun_dir_and_intensity.xyz) - (_8704 * _8700);
            float _8936 = 1.0 - _8700;
            _8908 = (((_8830 * _8834) * (1.0 + (_4540 * ((_8872 > 0.0) ? (_8872 / fast::max(fast::max(_8704, _8700), 9.9999999747524270787835121154785e-07)) : _8872)))) + ((((((_8830 * _8830) * _8839) / fast::max(float3(1.0) - (_8830 * (1.0 - _8839)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_8834 * (1.0 + ((_4540 * _8915) * (0.057108528912067413330078125 + (_8915 * (0.4918818771839141845703125 + (_8915 * ((-0.332181453704833984375) + (_8915 * 0.071442998945713043212890625))))))))))) * (1.0 - (_8834 * (1.0 + ((_4540 * _8936) * (0.057108528912067413330078125 + (_8936 * (0.4918818771839141845703125 + (_8936 * ((-0.332181453704833984375) + (_8936 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _8839, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
            break;
        } while(false);
        float3 _5026 = ((((((float3(1.0) - _4663) * _8908) + (((_4602 + ((float3(1.0) - _4602) * powr(1.0 - fast::clamp(dot(_4415, _8717), 0.0, 1.0), 5.0))) * ((_8727 / ((3.1415927410125732421875 * _8737) * _8737)) * (0.5 / fast::max((_8700 * sqrt(((_8704 * _8704) * (1.0 - _8727)) + _8727)) + (_8704 * sqrt(((_8700 * _8700) * (1.0 - _8727)) + _8727)), 9.9999999747524270787835121154785e-07)))) * _4636)) * _8700) * _416.sun_color.xyz) * _416.sun_dir_and_intensity.w) * _4790;
        float3 _11465;
        if (_4090.y > 0.0)
        {
            float3 _8996 = floor((in.v_world_pos + (_4415 * 0.0599999986588954925537109375)) * 32.0);
            float3 _8957 = _8996;
            float3 _9034 = fract((_8996.xz + (float2(7.099999904632568359375, 5.30000019073486328125) * _8957.y)).xyx * 0.103100001811981201171875);
            float3 _9028 = _9034 + float3(dot(_9034, _9034.yzx + float3(33.3300018310546875)));
            _11465 = _5026 + ((((((float3(0.64999997615814208984375, 0.800000011920928955078125, 1.0) * ((0.0599999986588954925537109375 * fast::clamp((dot(_11189, _416.sun_dir_and_intensity.xyz) + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0)) + (0.0900000035762786865234375 * powr(1.0 - fast::clamp(dot(_11189, _4415), 0.0, 1.0), 3.0)))) + float3((powr(fract((_9028.x + _9028.y) * _9028.z), 36.0) * powr(fast::clamp(dot(_11189, (_4415 + _416.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4415 + _416.sun_dir_and_intensity.xyz, _4415 + _416.sun_dir_and_intensity.xyz), 9.9999999747524270787835121154785e-07))), 0.0, 1.0), 10.0)) * (1.0 - smoothstep(0.014999999664723873138427734375, 0.04500000178813934326171875, _4442)))) * _4090.y) * _416.sun_color.xyz) * _416.sun_dir_and_intensity.w) * _11291);
        }
        else
        {
            _11465 = _5026;
        }
        float3 _11605;
        if (_4551 > 0.0)
        {
            float _9078 = fast::clamp(dot(_11128, _416.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _9082 = fast::max(dot(_11128, _4415), 9.9999997473787516355514526367188e-05);
            float3 _9095 = (_4415 + _416.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4415 + _416.sun_dir_and_intensity.xyz, _4415 + _416.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
            float _9099 = fast::clamp(dot(_11128, _9095), 0.0, 1.0);
            float _9102 = _4559 * _4559;
            float _9105 = _9102 * _9102;
            float _9115 = (1.0 - (_9099 * _9099)) + ((_9099 * _9099) * _9105);
            _11605 = (((((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_4415, _9095), 0.0, 1.0), 5.0))) * ((_9105 / ((3.1415927410125732421875 * _9115) * _9115)) * (0.5 / fast::max((_9078 * sqrt(((_9082 * _9082) * (1.0 - _9105)) + _9105)) + (_9082 * sqrt(((_9078 * _9078) * (1.0 - _9105)) + _9105)), 9.9999999747524270787835121154785e-07)))) * _9078) * _416.sun_color.xyz) * _416.sun_dir_and_intensity.w) * _4790;
        }
        else
        {
            _11605 = float3(0.0);
        }
        float3 _11455;
        if ((_416.flags & 16u) != 0u)
        {
            float3 _9387;
            do
            {
                float3 _9351 = fast::clamp(_4613, float3(0.0), float3(1.0));
                float _9355 = 1.0 / (1.0 + (0.2877933979034423828125 * _4540));
                float _9360 = _9355 * (1.0 + (0.072488211095333099365234375 * _4540));
                float _9436 = 1.0 - _4527;
                float _9452 = _9355 * (1.0 + ((_4540 * _9436) * (0.057108528912067413330078125 + (_9436 * (0.4918818771839141845703125 + (_9436 * ((-0.332181453704833984375) + (_9436 * 0.071442998945713043212890625))))))));
                _9387 = (_9351 * _9452) + ((((_9351 * _9351) * _9360) / fast::max(float3(1.0) - (_9351 * (1.0 - _9360)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _9452));
                break;
            } while(false);
            _11455 = (((_11395 * _9387) * (float3(1.0) - _4663)) * _4810) + (((_11434 * _4644) + (_11395 * fast::max(float3(0.0), _4663 - _4644))) * _4823);
        }
        else
        {
            _11455 = ((_11395 * _4613) * _4810) + (((_11434 * mix(0.25 * _11184, 1.0, _4090.x)) * _8077) * _4823);
        }
        _11600 = _11605;
        _11458 = _11465;
        _11454 = _11455;
    }
    float3 _11457;
    float3 _11599;
    if ((_416.flags & 8u) != 0u)
    {
        float3 _11467;
        float3 _11608;
        _11608 = _11600;
        _11467 = _11458;
        float3 _5208;
        float3 _5213;
        for (uint _11452 = 0u; _11452 < min(6u, _416.lamp_count); _11608 = _5213, _11467 = _5208, _11452++)
        {
            float3 _9500 = _416.lamp_pos_radius[_11452].xyz - in.v_world_pos;
            float _9504 = fast::max(dot(_9500, _9500), 9.9999999747524270787835121154785e-07);
            float3 _9508 = _9500 * rsqrt(_9504);
            float _9517 = _9504 / fast::max(_416.lamp_pos_radius[_11452].w * _416.lamp_pos_radius[_11452].w, 9.9999999747524270787835121154785e-07);
            float _9522 = fast::clamp(1.0 - (_9517 * _9517), 0.0, 1.0);
            float _9528 = (_9522 * _9522) / fast::max(_9504, 0.00999999977648258209228515625);
            float _11658;
            if (_416.lamp_inner_spot[_11452].y > 0.5)
            {
                float _9554 = _9528 * smoothstep(_416.lamp_dir_outer[_11452].w, fast::max(_416.lamp_dir_outer[_11452].w + 9.9999997473787516355514526367188e-06, _416.lamp_inner_spot[_11452].x), dot(-_9508, _416.lamp_dir_outer[_11452].xyz));
                float _11659;
                if (_11452 == _416.shadow_lamp)
                {
                    float _11648;
                    do
                    {
                        float _9644 = fast::max(_416.lamp_dir_outer[_416.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _9691 = _416.spot_light_vp * float4(in.v_world_pos + (_11128 * ((((((fast::max(0.0, (_416.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _416.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_9644 * _9644), 0.0, 1.0))) / _9644) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_11128, _9508) * dot(_11128, _9508)), 0.0, 1.0)))), 1.0);
                        float4 _9594 = _9691;
                        if (_9594.w <= 0.0)
                        {
                            _11648 = 1.0;
                            break;
                        }
                        float3 _9702 = _9691.xyz / float3(_9594.w);
                        float3 _9595 = _9702;
                        float2 _9707 = (_9702.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_9707 < float2(0.0)) || any(_9707 > float2(1.0))) || (_9595.z < 0.0)) || (_9595.z > 1.0))
                        {
                            _11648 = 1.0;
                            break;
                        }
                        float4 _9731 = _416.spot_light_vp * float4(_4299, 0.0);
                        float4 _9597 = _9731;
                        float4 _9738 = _416.spot_light_vp * float4(_4302, 0.0);
                        float4 _9598 = _9738;
                        float3 _9599 = (_9731.xyz - (_9702 * _9597.w)) * float3(0.5, -0.5, 1.0);
                        float3 _9600 = (_9738.xyz - (_9702 * _9598.w)) * float3(0.5, -0.5, 1.0);
                        float _9765 = (_9599.x * _9600.y) - (_9599.y * _9600.x);
                        float2 _9797 = select(fast::clamp(float2((_9599.z * _9600.y) - (_9599.y * _9600.z), (_9599.x * _9600.z) - (_9599.z * _9600.x)) / float2(_9765), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_9765) < 9.9999999600419720025001879548654e-13));
                        float _9814 = (_9595.z - _416.shadow_texel_bias.w) - dot(abs(_9797), float2(_416.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _11637;
                        if (_431.up_pcss.w > 0.0)
                        {
                            float _11632;
                            float _11633;
                            _11633 = 0.0;
                            _11632 = 0.0;
                            float _11850;
                            float _11851;
                            for (int _11631 = 0; _11631 < 16; _11633 = _11851, _11632 = _11850, _11631++)
                            {
                                float _9968;
                                float _9943 = (float(_11631) * 2.3999631404876708984375) + _7049;
                                float2 _9832 = (float2(cos(_9943), sin(_9943)) * sqrt((float(_11631) + 0.5) * 0.0625)) * (6.0 * _416.shadow_texel_bias.z);
                                do
                                {
                                    _9968 = spot_depth.sample(spot_samp, (_9707 + _9832), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_9968 < (_9814 + dot(_9797, _9832)))
                                {
                                    _11851 = _11633 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9968 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _416.lamp_pos_radius[min(5u, _416.shadow_lamp)].w))))));
                                    _11850 = _11632 + 1.0;
                                }
                                else
                                {
                                    _11851 = _11633;
                                    _11850 = _11632;
                                }
                            }
                            float _11638;
                            if (_11632 > 0.0)
                            {
                                float _9877 = _11633 / _11632;
                                _11638 = fast::clamp(0.800000011920928955078125 + (((_9594.w - _9877) / fast::max(_9877, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11638 = 1.7000000476837158203125;
                            }
                            _11637 = _11638;
                        }
                        else
                        {
                            _11637 = 1.7000000476837158203125;
                        }
                        float _11635;
                        _11635 = 0.0;
                        float _9927;
                        for (int _11634 = 0; _11634 < 16; _11635 = _9927, _11634++)
                        {
                            float _10015;
                            float _9990 = (float(_11634) * 2.3999631404876708984375) + _7049;
                            float2 _9914 = (float2(cos(_9990), sin(_9990)) * sqrt((float(_11634) + 0.5) * 0.0625)) * (_416.shadow_texel_bias.z * _11637);
                            do
                            {
                                _10015 = spot_depth.sample(spot_samp, (_9707 + _9914), level(0.0)).x;
                                break;
                            } while(false);
                            _9927 = _11635 + step(_9814 + dot(_9797, _9914), _10015);
                        }
                        _11648 = _11635 * 0.0625;
                        break;
                    } while(false);
                    _11659 = _9554 * _11648;
                }
                else
                {
                    _11659 = _9554;
                }
                _11658 = _11659;
            }
            else
            {
                _11658 = _9528;
            }
            float4 _9490 = _416.lamp_color_intensity[_11452];
            float3 _9492 = (_416.lamp_color_intensity[_11452].xyz * _9490.w) * _11658;
            float _11660;
            do
            {
                if (_416.lamp_inner_spot[_11452].z <= 0.0)
                {
                    _11660 = 1.0;
                    break;
                }
                _11660 = _416.lamp_inner_spot[_11452].z / fast::max(_416.lamp_inner_spot[_11452].z, fast::max(_9492.x, fast::max(_9492.y, _9492.z)));
                break;
            } while(false);
            float3 _5152 = (_416.lamp_color_intensity[_11452].xyz * _416.lamp_color_intensity[_11452].w) * (_11658 * _11660);
            float3 _11702;
            if (_4421)
            {
                float _5157 = dot(_11189, _9508);
                _11702 = ((_4613 * ((0.60000002384185791015625 * smoothstep(0.07999999821186065673828125, 0.1599999964237213134765625, _5157)) + (0.4000000059604644775390625 * smoothstep(0.5, 0.579999983310699462890625, _5157)))) * fast::max(_5152, float3(0.0))) * float3(0.3183098733425140380859375);
            }
            else
            {
                float3 _10290;
                float _10082 = fast::clamp(dot(_11189, _9508), 0.0, 1.0);
                float _10086 = fast::max(dot(_11189, _4415), 9.9999997473787516355514526367188e-05);
                float3 _10099 = (_4415 + _9508) * rsqrt(fast::max(dot(_4415 + _9508, _4415 + _9508), 9.9999999392252902907785028219223e-09));
                float _10103 = fast::clamp(dot(_11189, _10099), 0.0, 1.0);
                float _10106 = _4540 * _4540;
                float _10109 = _10106 * _10106;
                float _10119 = (1.0 - (_10103 * _10103)) + ((_10103 * _10103) * _10109);
                do
                {
                    float3 _10212 = fast::clamp(_4613, float3(0.0), float3(1.0));
                    float _10216 = 1.0 / (1.0 + (0.2877933979034423828125 * _4540));
                    float _10221 = _10216 * (1.0 + (0.072488211095333099365234375 * _4540));
                    float _10297 = 1.0 - _10086;
                    float _10254 = dot(_4415, _9508) - (_10086 * _10082);
                    float _10318 = 1.0 - _10082;
                    _10290 = (((_10212 * _10216) * (1.0 + (_4540 * ((_10254 > 0.0) ? (_10254 / fast::max(fast::max(_10086, _10082), 9.9999999747524270787835121154785e-07)) : _10254)))) + ((((((_10212 * _10212) * _10221) / fast::max(float3(1.0) - (_10212 * (1.0 - _10221)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_10216 * (1.0 + ((_4540 * _10297) * (0.057108528912067413330078125 + (_10297 * (0.4918818771839141845703125 + (_10297 * ((-0.332181453704833984375) + (_10297 * 0.071442998945713043212890625))))))))))) * (1.0 - (_10216 * (1.0 + ((_4540 * _10318) * (0.057108528912067413330078125 + (_10318 * (0.4918818771839141845703125 + (_10318 * ((-0.332181453704833984375) + (_10318 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _10221, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                    break;
                } while(false);
                _11702 = ((((float3(1.0) - _4663) * _10290) + (((_4602 + ((float3(1.0) - _4602) * powr(1.0 - fast::clamp(dot(_4415, _10099), 0.0, 1.0), 5.0))) * ((_10109 / ((3.1415927410125732421875 * _10119) * _10119)) * (0.5 / fast::max((_10082 * sqrt(((_10086 * _10086) * (1.0 - _10109)) + _10109)) + (_10086 * sqrt(((_10082 * _10082) * (1.0 - _10109)) + _10109)), 9.9999999747524270787835121154785e-07)))) * _4636)) * _10082) * _5152;
            }
            float3 _11704;
            if (_4551 > 0.0)
            {
                float _10360 = fast::clamp(dot(_11128, _9508), 0.0, 1.0);
                float _10364 = fast::max(dot(_11128, _4415), 9.9999997473787516355514526367188e-05);
                float3 _10377 = (_4415 + _9508) * rsqrt(fast::max(dot(_4415 + _9508, _4415 + _9508), 9.9999999392252902907785028219223e-09));
                float _10381 = fast::clamp(dot(_11128, _10377), 0.0, 1.0);
                float _10384 = _4559 * _4559;
                float _10387 = _10384 * _10384;
                float _10397 = (1.0 - (_10381 * _10381)) + ((_10381 * _10381) * _10387);
                _11704 = (((float3(0.039999999105930328369140625) + (float3(0.959999978542327880859375) * powr(1.0 - fast::clamp(dot(_4415, _10377), 0.0, 1.0), 5.0))) * ((_10387 / ((3.1415927410125732421875 * _10397) * _10397)) * (0.5 / fast::max((_10360 * sqrt(((_10364 * _10364) * (1.0 - _10387)) + _10387)) + (_10364 * sqrt(((_10360 * _10360) * (1.0 - _10387)) + _10387)), 9.9999999747524270787835121154785e-07)))) * _10360) * _5152;
            }
            else
            {
                _11704 = float3(0.0);
            }
            float3 _4239 = _11702 + (_11704 * _4551);
            float _11709;
            do
            {
                if (_416.lamp_inner_spot[_11452].z <= 0.0)
                {
                    _11709 = 1.0;
                    break;
                }
                _11709 = _416.lamp_inner_spot[_11452].z / fast::max(_416.lamp_inner_spot[_11452].z, fast::max(_4239.x, fast::max(_4239.y, _4239.z)));
                break;
            } while(false);
            _5208 = _11467 + (_11702 * _11709);
            _5213 = _11608 + (_11704 * _11709);
        }
        _11599 = _11608;
        _11457 = _11467;
    }
    else
    {
        _11599 = _11600;
        _11457 = _11458;
    }
    float3 _5233 = _11457 + (_11454 * mix(_416.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(_4782 * 2.5, 0.0, 1.0) * fast::clamp(_4790, 0.0, 1.0))));
    float3 _11565;
    if (!_4418)
    {
        float3 _4244 = _11189;
        float3 _11496;
        do
        {
            float _10673 = (_4421 ? 0.180000007152557373046875 : 0.0) + _416.art_shadow_rim.w;
            if (_10673 <= 0.0)
            {
                _11496 = float3(0.0);
                break;
            }
            float _10683 = 1.0 - fast::clamp(dot(_11189, _4415), 0.0, 1.0);
            _11496 = _416.art_rim_foliage.xyz * ((((((_10673 * (_4421 ? smoothstep(0.579999983310699462890625, 0.7599999904632568359375, _10683) : ((_10683 * _10683) * _10683))) * (0.25 + (0.75 * fast::clamp((dot(_11189, _416.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_4244.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_416.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_4790, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_11294, 0.0, 1.0)));
            break;
        } while(false);
        float3 _11499;
        do
        {
            if ((_416.art_rim_foliage.w <= 0.0) || (_4523 <= 0.0))
            {
                _11499 = float3(0.0);
                break;
            }
            float _10762 = dot(_11189, _416.sun_dir_and_intensity.xyz);
            float _10775 = fast::clamp(dot(_4415, -_416.sun_dir_and_intensity.xyz), 0.0, 1.0);
            _11499 = ((fast::max(_4065.xyz, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_416.sun_color.xyz * fast::max(_416.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_416.art_rim_foliage.w * _4523) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_10762 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_10762, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_10775 * _10775) * sqrt(_10775))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_4790, 0.0, 1.0))) * 0.3183098733425140380859375);
            break;
        } while(false);
        _11565 = (_5233 + _11496) + _11499;
    }
    else
    {
        _11565 = _5233;
    }
    float3 _11564;
    float _11566;
    if (_4418)
    {
        float _5266 = fast::clamp(_4065.w, 0.0, 1.0);
        float _5274 = _4144.x + ((1.0 - _4144.x) * _5266);
        _11566 = _5274;
        _11564 = ((_11457 + (_11434 * _8077)) + (((_11395 * _4065.xyz) * _5266) * (float3(1.0) - _8077))) / float3(_5274);
    }
    else
    {
        _11566 = (_2534.alpha_mode == 2u) ? fast::clamp(_4065.w, 0.0, 1.0) : 1.0;
        _11564 = _11565;
    }
    float3 _11613;
    float _11616;
    float _11618;
    if (_4595 > 0.0)
    {
        float3 _5306 = ((float3(1.0) - _4663) * _4595) * _4065.xyz;
        float3 _4259 = _5306;
        float _5314 = fast::min(_4259.x, fast::min(_4259.y, _4259.z));
        float _5318 = fast::max(1.0 - _5314, 0.001000000047497451305389404296875);
        _11618 = _11566;
        _11616 = _5318;
        _11613 = ((_11564 + ((_5306 - float3(_5314)) * _11395)) + _4556) / float3(_5318);
    }
    else
    {
        _11618 = 1.0;
        _11616 = _11566;
        _11613 = _11564 + _4556;
    }
    float _11622;
    float3 _11624;
    if (_4551 > 0.0)
    {
        float _5343 = fast::clamp(dot(_11128, _4415), 0.0, 1.0);
        float2 _4262 = float2(dfg_tex.sample(dfg_samp, float2(_4559, _5343), level(0.0)).xy);
        float _5359 = (0.039999999105930328369140625 * _4262.x) + _4262.y;
        float3 _5363 = reflect(-_4415, _11128);
        float3 _5377 = env_tex.sample(env_samp, _5363, level(_4559 * _416.max_lod)).xyz;
        float3 _11585;
        do
        {
            if (_416.weather.w <= 0.0)
            {
                _11585 = _5377;
                break;
            }
            _11585 = mix(_5377, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_5377, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_416.weather.w));
            break;
        } while(false);
        float3 _4268 = _5363;
        float3 _10850 = mix(_416.hemi_ground.xyz, _416.hemi_sky.xyz, float3((_4268.y * 0.5) + 0.5));
        float3 _11586;
        do
        {
            if (_416.weather.w <= 0.0)
            {
                _11586 = _10850;
                break;
            }
            _11586 = mix(_10850, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_10850, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_416.weather.w));
            break;
        } while(false);
        float3 _5409 = (_11599 + ((select(_11586, _11585 * _416.ibl_strength, bool3((_416.flags & 16u) != 0u)) * _5359) * fast::clamp((powr(fast::max(_5343 + _11294, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _4559) - 1.0)) - 1.0) + _11294, 0.0, 1.0))) * _4551;
        float _5413 = 1.0 - (_4551 * _5359);
        float _11623;
        float3 _11625;
        if (_4418 || (_4595 > 0.0))
        {
            float _5423 = 1.0 - ((1.0 - _11616) * _5413);
            _11625 = (((_11613 * _11616) * _5413) + _5409) / float3(_5423);
            _11623 = _5423;
        }
        else
        {
            _11625 = (_11613 * _5413) + _5409;
            _11623 = _11616;
        }
        _11624 = _11625;
        _11622 = _11623;
    }
    else
    {
        _11624 = _11613;
        _11622 = _11616;
    }
    float3 _4273 = _4413;
    float3 _11627;
    do
    {
        float _10899 = fast::clamp(_416.art_haze_amount.w, 0.0, 1.0);
        if (_10899 > 0.0)
        {
            float _10905 = fast::max(_431.forward_falloff.w, 0.0);
            float _10911 = fast::clamp((-_4273.y) * _10905, -40.0, 40.0);
            float _10976 = fast::clamp(dot(-_4415, _416.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _10979 = _10976 * _10976;
            float _10982 = _10979 * _10979;
            _11627 = mix((mix(select(_416.art_haze_amount.xyz, _416.fog_color_density.xyz, bool3((_416.flags & 1u) != 0u)), _416.art_haze_amount.xyz, float3(_10899)) + (((_416.sun_color.xyz * fast::min(fast::max(_416.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_10982 * _10982))) * 1.0, _11624, float3(exp(-fast::clamp((((((((_416.flags & 1u) != 0u) ? fast::max(_416.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _10899))) + (_10899 * 0.02199999988079071044921875)) * exp(fast::clamp((_431.right_base.w - _416.camera_pos.y) * _10905, -40.0, 40.0))) * length(_4413)) * ((abs(_10911) < 0.001000000047497451305389404296875) ? (1.0 - (_10911 * 0.5)) : ((1.0 - exp(-_10911)) / _10911)), 0.0, 60.0))));
            break;
        }
        float3 _11626;
        if (((_416.flags & 1u) != 0u) && (_416.fog_color_density.w > 0.0))
        {
            float _11026 = fast::max(_431.forward_falloff.w, 0.0);
            float _11032 = fast::clamp((-_4273.y) * _11026, -40.0, 40.0);
            _11626 = mix((_416.fog_color_density.xyz + (((_416.sun_color.xyz * _416.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4415, _416.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _11624, float3(exp(((-(_416.fog_color_density.w * exp(fast::clamp((_431.right_base.w - _416.camera_pos.y) * _11026, -40.0, 40.0)))) * length(_4413)) * ((abs(_11032) < 0.001000000047497451305389404296875) ? (1.0 - (_11032 * 0.5)) : ((1.0 - exp(-_11032)) / _11032)))));
        }
        else
        {
            _11626 = _11624;
        }
        _11627 = _11626;
        break;
    } while(false);
    out._entryPointOutput = float4(_11627, _11622 * _11618);
    return out;
}
