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
    float pad;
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
    float4 v_sun_clip [[user(locn4)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PbrMaterialUniform& _478 [[buffer(0)]], constant PbrSceneUniform& _303 [[buffer(1)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], texture2d<float> orm_tex [[texture(2)]], texture2d<float> emissive_tex [[texture(3)]], texture2d<float> sun_depth [[texture(4)]], texture2d<float> spot_depth [[texture(5)]], texture2d<float> env_tex [[texture(6)]], texture2d<float> ao_tex [[texture(7)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler emissive_samp [[sampler(3)]], sampler sun_samp [[sampler(4)]], sampler spot_samp [[sampler(5)]], sampler env_samp [[sampler(6)]], sampler ao_samp [[sampler(7)]], float4 gl_FragCoord [[position]], bool gl_FrontFacing [[front_facing]])
{
    fs_main_out out = {};
    float2 _1122 = in.v_uv * _478.uv_transform.zw;
    float2 _1217 = (_478.uv_transform.xy + (_478.uv_rot.xy * _1122.x)) + (float2(-_478.uv_rot.y, _478.uv_rot.x) * _1122.y);
    float4 _1222 = albedo_tex.sample(albedo_samp, _1217);
    float4 _1225 = _1222 * _478.base_color_factor;
    float4 _1124 = _1225;
    if ((_478.alpha_mode == 1u) && (_1124.w < _478.alpha_cutoff))
    {
        discard_fragment();
    }
    float3 _1125 = orm_tex.sample(orm_samp, _1217).xyz;
    float3 _1126 = (normal_tex.sample(normal_samp, _1217).xyz * 2.0) - float3(1.0);
    float4 _1256 = emissive_tex.sample(emissive_samp, _1217);
    float3 _1267 = fast::normalize(in.v_world_normal);
    float3 _1279 = fast::normalize(in.v_world_tangent.xyz - (_1267 * dot(_1267, in.v_world_tangent.xyz)));
    float3 _1303 = fast::normalize((((_1279 * _1126.x) + ((cross(_1267, _1279) * in.v_world_tangent.w) * _1126.y)) * _478.normal_scale) + (_1267 * _1126.z));
    float3 _2295;
    if (!gl_FrontFacing)
    {
        _2295 = -_1303;
    }
    else
    {
        _2295 = _1303;
    }
    float3 _1315 = _303.camera_pos.xyz - in.v_world_pos;
    float3 _1317 = fast::normalize(_1315);
    float _1321 = fast::clamp(dot(_2295, _1317), 0.0, 1.0);
    bool _1324 = _478.shading_mode == 2u;
    float _1332 = _1324 ? 0.0 : fast::clamp(_1125.z * _478.metallic_factor, 0.0, 1.0);
    float _1340 = fast::clamp(_1125.y * _478.roughness_factor, 0.0599999986588954925537109375, _1324 ? 0.180000007152557373046875 : 1.0);
    float3 _1345 = mix(float3(0.039999999105930328369140625), _1225.xyz, float3(_1332));
    float3 _1353 = select(_1225.xyz * (1.0 - _1332), float3(0.0), bool3(_1324));
    float _2306;
    if ((_303.flags & 2u) != 0u)
    {
        float _2301;
        do
        {
            if (in.v_sun_clip.w <= 0.0)
            {
                _2301 = 1.0;
                break;
            }
            float3 _1704 = in.v_sun_clip.xyz / float3(in.v_sun_clip.w);
            float3 _1685 = _1704;
            float2 _1709 = (_1704.xy * float2(0.5, -0.5)) + float2(0.5);
            if (((any(_1709 < float2(0.0)) || any(_1709 > float2(1.0))) || (_1685.z < 0.0)) || (_1685.z > 1.0))
            {
                _2301 = 1.0;
                break;
            }
            float _2297;
            _2297 = 0.0;
            float _2300;
            for (int _2296 = -1; _2296 <= 1; _2297 = _2300, _2296++)
            {
                _2300 = _2297;
                float _1758;
                for (int _2298 = -1; _2298 <= 1; _2300 = _1758, _2298++)
                {
                    _1758 = _2300 + step(_1685.z - _303.shadow_texel_bias.y, sun_depth.sample(sun_samp, (_1709 + (float2(float(_2298), float(_2296)) * _303.shadow_texel_bias.x)), level(0.0)).x);
                }
            }
            _2301 = _2297 * 0.111111111938953399658203125;
            break;
        } while(false);
        _2306 = _2301;
    }
    else
    {
        _2306 = 1.0;
    }
    float _1790 = fast::clamp(dot(_2295, _303.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _1794 = fast::max(dot(_2295, _1317), 9.9999997473787516355514526367188e-05);
    float3 _1807 = (_1317 + _303.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_1317 + _303.sun_dir_and_intensity.xyz, _1317 + _303.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _1811 = fast::clamp(dot(_2295, _1807), 0.0, 1.0);
    float _1814 = _1340 * _1340;
    float _1817 = _1814 * _1814;
    float _1827 = (1.0 - (_1811 * _1811)) + ((_1811 * _1811) * _1817);
    float3 _1892 = _1345 + ((float3(1.0) - _1345) * powr(1.0 - fast::clamp(dot(_1317, _1807), 0.0, 1.0), 5.0));
    float3 _1386 = (((((((float3(1.0) - _1892) * _1353) * float3(0.3183098733425140380859375)) + (_1892 * ((_1817 / ((3.1415927410125732421875 * _1827) * _1827)) * (0.5 / fast::max((_1790 * sqrt(((_1794 * _1794) * (1.0 - _1817)) + _1817)) + (_1794 * sqrt(((_1790 * _1790) * (1.0 - _1817)) + _1817)), 9.9999999747524270787835121154785e-07))))) * _1790) * _303.sun_color.xyz) * _303.sun_dir_and_intensity.w) * _2306;
    float3 _2313;
    if ((_303.flags & 8u) != 0u)
    {
        float3 _2314;
        _2314 = _1386;
        float3 _1505;
        for (uint _2307 = 0u; _2307 < min(6u, _303.lamp_count); _2314 = _1505, _2307++)
        {
            float3 _1406 = _303.lamp_pos_radius[_2307].xyz - in.v_world_pos;
            float _1410 = fast::max(dot(_1406, _1406), 9.9999999747524270787835121154785e-07);
            float3 _1414 = _1406 * rsqrt(_1410);
            float _1423 = _1410 / fast::max(_303.lamp_pos_radius[_2307].w * _303.lamp_pos_radius[_2307].w, 9.9999999747524270787835121154785e-07);
            float _1428 = fast::clamp(1.0 - (_1423 * _1423), 0.0, 1.0);
            float _1434 = (_1428 * _1428) / fast::max(_1410, 0.00999999977648258209228515625);
            float _2342;
            if (_303.lamp_inner_spot[_2307].y > 0.5)
            {
                float _1460 = _1434 * smoothstep(_303.lamp_dir_outer[_2307].w, fast::max(_303.lamp_dir_outer[_2307].w + 9.9999997473787516355514526367188e-06, _303.lamp_inner_spot[_2307].x), dot(-_1414, _303.lamp_dir_outer[_2307].xyz));
                float _2343;
                if (_2307 == _303.shadow_lamp)
                {
                    float4 _1474 = _303.spot_light_vp * float4(in.v_world_pos, 1.0);
                    float4 _1164 = _1474;
                    float _2328;
                    do
                    {
                        if (_1164.w <= 0.0)
                        {
                            _2328 = 1.0;
                            break;
                        }
                        float3 _1914 = _1474.xyz / float3(_1164.w);
                        float3 _1895 = _1914;
                        float2 _1919 = (_1914.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_1919 < float2(0.0)) || any(_1919 > float2(1.0))) || (_1895.z < 0.0)) || (_1895.z > 1.0))
                        {
                            _2328 = 1.0;
                            break;
                        }
                        float _2324;
                        _2324 = 0.0;
                        float _2327;
                        for (int _2323 = -1; _2323 <= 1; _2324 = _2327, _2323++)
                        {
                            _2327 = _2324;
                            float _1968;
                            for (int _2325 = -1; _2325 <= 1; _2327 = _1968, _2325++)
                            {
                                _1968 = _2327 + step(_1895.z - _303.shadow_texel_bias.w, spot_depth.sample(spot_samp, (_1919 + (float2(float(_2325), float(_2323)) * _303.shadow_texel_bias.z)), level(0.0)).x);
                            }
                        }
                        _2328 = _2324 * 0.111111111938953399658203125;
                        break;
                    } while(false);
                    _2343 = _1460 * _2328;
                }
                else
                {
                    _2343 = _1460;
                }
                _2342 = _2343;
            }
            else
            {
                _2342 = _1434;
            }
            float _2000 = fast::clamp(dot(_2295, _1414), 0.0, 1.0);
            float _2004 = fast::max(dot(_2295, _1317), 9.9999997473787516355514526367188e-05);
            float3 _2017 = (_1317 + _1414) * rsqrt(fast::max(dot(_1317 + _1414, _1317 + _1414), 9.9999999392252902907785028219223e-09));
            float _2021 = fast::clamp(dot(_2295, _2017), 0.0, 1.0);
            float _2024 = _1340 * _1340;
            float _2027 = _2024 * _2024;
            float _2037 = (1.0 - (_2021 * _2021)) + ((_2021 * _2021) * _2027);
            float3 _2102 = _1345 + ((float3(1.0) - _1345) * powr(1.0 - fast::clamp(dot(_1317, _2017), 0.0, 1.0), 5.0));
            _1505 = _2314 + ((((((((float3(1.0) - _2102) * _1353) * float3(0.3183098733425140380859375)) + (_2102 * ((_2027 / ((3.1415927410125732421875 * _2037) * _2037)) * (0.5 / fast::max((_2000 * sqrt(((_2004 * _2004) * (1.0 - _2027)) + _2027)) + (_2004 * sqrt(((_2000 * _2000) * (1.0 - _2027)) + _2027)), 9.9999999747524270787835121154785e-07))))) * _2000) * _303.lamp_color_intensity[_2307].xyz) * _303.lamp_color_intensity[_2307].w) * _2342);
        }
        _2313 = _2314;
    }
    else
    {
        _2313 = _1386;
    }
    float _1516 = mix(1.0, _1125.x, fast::clamp(_478.occlusion_strength, 0.0, 1.0));
    float _2316;
    if ((_303.flags & 4u) != 0u)
    {
        _2316 = _1516 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _303.inv_screen), level(0.0)).x, fast::clamp(_303.ao_strength, 0.0, 1.0));
    }
    else
    {
        _2316 = _1516;
    }
    float3 _1543 = reflect(-_1317, _2295);
    float3 _1174 = _1543;
    float3 _1176 = _1543;
    float3 _1178 = _2295;
    float3 _2142 = _1345 + ((float3(1.0) - _1345) * powr(1.0 - fast::clamp(_1321, 0.0, 1.0), 5.0));
    float3 _1179 = _2142;
    float3 _2317;
    float3 _2318;
    if ((_303.flags & 16u) != 0u)
    {
        float3 _1583 = env_tex.sample(env_samp, float2((precise::atan2(_1174.z, _1174.x) * 0.15915493667125701904296875) + 0.5, acos(fast::clamp(_1174.y, -1.0, 1.0)) * 0.3183098733425140380859375), level(_1340 * _303.max_lod)).xyz * _303.ibl_strength;
        float3 _1183 = _2295;
        float3 _2231 = ((((_303.sh[0].xyz * 0.2820949852466583251953125) + ((((_303.sh[1].xyz * _1183.y) + (_303.sh[2].xyz * _1183.z)) + (_303.sh[3].xyz * _1183.x)) * 0.48860299587249755859375)) + (((((_303.sh[4].xyz * _1183.x) * _1183.y) + ((_303.sh[5].xyz * _1183.y) * _1183.z)) + ((_303.sh[7].xyz * _1183.x) * _1183.z)) * 1.09254801273345947265625)) + ((_303.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _1183.z) * _1183.z) - 1.0))) + ((_303.sh[8].xyz * 0.546274006366729736328125) * ((_1183.x * _1183.x) - (_1183.y * _1183.y)));
        float4 _2240 = (float4(-1.0, -0.0274999998509883880615234375, -0.572000026702880859375, 0.02199999988079071044921875) * _1340) + float4(1.0, 0.0425000004470348358154296875, 1.03999996185302734375, -0.039999999105930328369140625);
        float4 _2233 = _2240;
        float2 _2235 = (float2(-1.03999996185302734375, 1.03999996185302734375) * ((fast::min(_2233.x * _2233.x, exp2((-9.27999973297119140625) * _1321)) * _2233.x) + _2233.y)) + _2240.zw;
        _2318 = _1583;
        _2317 = ((((fast::max(float3(0.0), _2231) * _1353) * (float3(1.0) - _2142)) * _303.ibl_strength) * float3(0.3183098733425140380859375)) + (_1583 * ((_1345 * _2235.x) + float3(_2235.y)));
    }
    else
    {
        _2318 = mix(_303.hemi_ground.xyz, _303.hemi_sky.xyz, float3((_1176.y * 0.5) + 0.5));
        _2317 = mix(_303.hemi_ground.xyz, _303.hemi_sky.xyz, float3((_1178.y * 0.5) + 0.5)) * _1353;
    }
    float3 _2319;
    float _2322;
    if (_1324)
    {
        float _1621 = fast::clamp(_1124.w, 0.0, 1.0);
        float _1629 = _1179.x + ((1.0 - _1179.x) * _1621);
        _2322 = _1629;
        _2319 = ((_2313 + ((_2318 * _2316) * _2142)) + ((_1225.xyz * _1621) * (float3(1.0) - _2142))) / float3(_1629);
    }
    else
    {
        _2322 = (_478.alpha_mode == 2u) ? fast::clamp(_1124.w, 0.0, 1.0) : 1.0;
        _2319 = _2313 + (_2317 * _2316);
    }
    float3 _1652 = _2319 + ((_1256.xyz * _478.emissive_factor_strength.xyz) * _478.emissive_factor_strength.w);
    float3 _2320;
    if (((_303.flags & 1u) != 0u) && (_303.fog_color_density.w > 0.0))
    {
        _2320 = mix(_303.fog_color_density.xyz, _1652, float3(exp((-_303.fog_color_density.w) * length(_1315))));
    }
    else
    {
        _2320 = _1652;
    }
    out._entryPointOutput = float4(_2320, _2322);
    return out;
}
