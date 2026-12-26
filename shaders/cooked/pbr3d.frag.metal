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
    float2 _1219 = in.v_uv * _478.uv_transform.zw;
    float2 _1142 = _1219;
    float2 _1237 = (_478.uv_transform.xy + (_1219 * _478.uv_rot.x)) + (float2(_1142.y, -_1142.x) * _478.uv_rot.y);
    float4 _1242 = albedo_tex.sample(albedo_samp, _1237);
    float4 _1245 = _1242 * _478.base_color_factor;
    float4 _1144 = _1245;
    if ((_478.alpha_mode == 1u) && (_1144.w < _478.alpha_cutoff))
    {
        discard_fragment();
    }
    float3 _1145 = orm_tex.sample(orm_samp, _1237).xyz;
    float3 _1146 = (normal_tex.sample(normal_samp, _1237).xyz * 2.0) - float3(1.0);
    float4 _1276 = emissive_tex.sample(emissive_samp, _1237);
    float3 _1287 = fast::normalize(in.v_world_normal);
    float3 _1299 = fast::normalize(in.v_world_tangent.xyz - (_1287 * dot(_1287, in.v_world_tangent.xyz)));
    float3 _1323 = fast::normalize((((_1299 * _1146.x) + ((cross(_1287, _1299) * in.v_world_tangent.w) * _1146.y)) * _478.normal_scale) + (_1287 * _1146.z));
    float3 _2334;
    if (!gl_FrontFacing)
    {
        _2334 = -_1323;
    }
    else
    {
        _2334 = _1323;
    }
    float3 _1335 = _303.camera_pos.xyz - in.v_world_pos;
    float3 _1337 = fast::normalize(_1335);
    float _1341 = fast::clamp(dot(_2334, _1337), 0.0, 1.0);
    bool _1344 = _478.shading_mode == 2u;
    float _1352 = _1344 ? 0.0 : fast::clamp(_1145.z * _478.metallic_factor, 0.0, 1.0);
    float _1360 = fast::clamp(_1145.y * _478.roughness_factor, 0.0599999986588954925537109375, _1344 ? 0.180000007152557373046875 : 1.0);
    float3 _1365 = mix(float3(0.039999999105930328369140625), _1245.xyz, float3(_1352));
    float3 _1373 = select(_1245.xyz * (1.0 - _1352), float3(0.0), bool3(_1344));
    float _2345;
    if ((_303.flags & 2u) != 0u)
    {
        float _2340;
        do
        {
            if (in.v_sun_clip.w <= 0.0)
            {
                _2340 = 1.0;
                break;
            }
            float3 _1743 = in.v_sun_clip.xyz / float3(in.v_sun_clip.w);
            float3 _1724 = _1743;
            float2 _1748 = (_1743.xy * float2(0.5, -0.5)) + float2(0.5);
            if (((any(_1748 < float2(0.0)) || any(_1748 > float2(1.0))) || (_1724.z < 0.0)) || (_1724.z > 1.0))
            {
                _2340 = 1.0;
                break;
            }
            float _2336;
            _2336 = 0.0;
            float _2339;
            for (int _2335 = -1; _2335 <= 1; _2336 = _2339, _2335++)
            {
                _2339 = _2336;
                float _1797;
                for (int _2337 = -1; _2337 <= 1; _2339 = _1797, _2337++)
                {
                    _1797 = _2339 + step(_1724.z - _303.shadow_texel_bias.y, sun_depth.sample(sun_samp, (_1748 + (float2(float(_2337), float(_2335)) * _303.shadow_texel_bias.x)), level(0.0)).x);
                }
            }
            _2340 = _2336 * 0.111111111938953399658203125;
            break;
        } while(false);
        _2345 = _2340;
    }
    else
    {
        _2345 = 1.0;
    }
    float _1829 = fast::clamp(dot(_2334, _303.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _1833 = fast::max(dot(_2334, _1337), 9.9999997473787516355514526367188e-05);
    float3 _1846 = (_1337 + _303.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_1337 + _303.sun_dir_and_intensity.xyz, _1337 + _303.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _1850 = fast::clamp(dot(_2334, _1846), 0.0, 1.0);
    float _1853 = _1360 * _1360;
    float _1856 = _1853 * _1853;
    float _1866 = (1.0 - (_1850 * _1850)) + ((_1850 * _1850) * _1856);
    float3 _1931 = _1365 + ((float3(1.0) - _1365) * powr(1.0 - fast::clamp(dot(_1337, _1846), 0.0, 1.0), 5.0));
    float3 _1406 = (((((((float3(1.0) - _1931) * _1373) * float3(0.3183098733425140380859375)) + (_1931 * ((_1856 / ((3.1415927410125732421875 * _1866) * _1866)) * (0.5 / fast::max((_1829 * sqrt(((_1833 * _1833) * (1.0 - _1856)) + _1856)) + (_1833 * sqrt(((_1829 * _1829) * (1.0 - _1856)) + _1856)), 9.9999999747524270787835121154785e-07))))) * _1829) * _303.sun_color.xyz) * _303.sun_dir_and_intensity.w) * _2345;
    float3 _2353;
    if ((_303.flags & 8u) != 0u)
    {
        float3 _2354;
        _2354 = _1406;
        float3 _1525;
        for (uint _2346 = 0u; _2346 < min(6u, _303.lamp_count); _2354 = _1525, _2346++)
        {
            float3 _1426 = _303.lamp_pos_radius[_2346].xyz - in.v_world_pos;
            float _1430 = fast::max(dot(_1426, _1426), 9.9999999747524270787835121154785e-07);
            float3 _1434 = _1426 * rsqrt(_1430);
            float _1443 = _1430 / fast::max(_303.lamp_pos_radius[_2346].w * _303.lamp_pos_radius[_2346].w, 9.9999999747524270787835121154785e-07);
            float _1448 = fast::clamp(1.0 - (_1443 * _1443), 0.0, 1.0);
            float _1454 = (_1448 * _1448) / fast::max(_1430, 0.00999999977648258209228515625);
            float _2385;
            if (_303.lamp_inner_spot[_2346].y > 0.5)
            {
                float _1480 = _1454 * smoothstep(_303.lamp_dir_outer[_2346].w, fast::max(_303.lamp_dir_outer[_2346].w + 9.9999997473787516355514526367188e-06, _303.lamp_inner_spot[_2346].x), dot(-_1434, _303.lamp_dir_outer[_2346].xyz));
                float _2386;
                if (_2346 == _303.shadow_lamp)
                {
                    float4 _1494 = _303.spot_light_vp * float4(in.v_world_pos, 1.0);
                    float4 _1184 = _1494;
                    float _2371;
                    do
                    {
                        if (_1184.w <= 0.0)
                        {
                            _2371 = 1.0;
                            break;
                        }
                        float3 _1953 = _1494.xyz / float3(_1184.w);
                        float3 _1934 = _1953;
                        float2 _1958 = (_1953.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_1958 < float2(0.0)) || any(_1958 > float2(1.0))) || (_1934.z < 0.0)) || (_1934.z > 1.0))
                        {
                            _2371 = 1.0;
                            break;
                        }
                        float _2367;
                        _2367 = 0.0;
                        float _2370;
                        for (int _2366 = -1; _2366 <= 1; _2367 = _2370, _2366++)
                        {
                            _2370 = _2367;
                            float _2007;
                            for (int _2368 = -1; _2368 <= 1; _2370 = _2007, _2368++)
                            {
                                _2007 = _2370 + step(_1934.z - _303.shadow_texel_bias.w, spot_depth.sample(spot_samp, (_1958 + (float2(float(_2368), float(_2366)) * _303.shadow_texel_bias.z)), level(0.0)).x);
                            }
                        }
                        _2371 = _2367 * 0.111111111938953399658203125;
                        break;
                    } while(false);
                    _2386 = _1480 * _2371;
                }
                else
                {
                    _2386 = _1480;
                }
                _2385 = _2386;
            }
            else
            {
                _2385 = _1454;
            }
            float _2039 = fast::clamp(dot(_2334, _1434), 0.0, 1.0);
            float _2043 = fast::max(dot(_2334, _1337), 9.9999997473787516355514526367188e-05);
            float3 _2056 = (_1337 + _1434) * rsqrt(fast::max(dot(_1337 + _1434, _1337 + _1434), 9.9999999392252902907785028219223e-09));
            float _2060 = fast::clamp(dot(_2334, _2056), 0.0, 1.0);
            float _2063 = _1360 * _1360;
            float _2066 = _2063 * _2063;
            float _2076 = (1.0 - (_2060 * _2060)) + ((_2060 * _2060) * _2066);
            float3 _2141 = _1365 + ((float3(1.0) - _1365) * powr(1.0 - fast::clamp(dot(_1337, _2056), 0.0, 1.0), 5.0));
            _1525 = _2354 + ((((((((float3(1.0) - _2141) * _1373) * float3(0.3183098733425140380859375)) + (_2141 * ((_2066 / ((3.1415927410125732421875 * _2076) * _2076)) * (0.5 / fast::max((_2039 * sqrt(((_2043 * _2043) * (1.0 - _2066)) + _2066)) + (_2043 * sqrt(((_2039 * _2039) * (1.0 - _2066)) + _2066)), 9.9999999747524270787835121154785e-07))))) * _2039) * _303.lamp_color_intensity[_2346].xyz) * _303.lamp_color_intensity[_2346].w) * _2385);
        }
        _2353 = _2354;
    }
    else
    {
        _2353 = _1406;
    }
    float _2357;
    if ((!_1344) && (_478.alpha_mode != 2u))
    {
        float _1543 = mix(1.0, _1145.x, fast::clamp(_478.occlusion_strength, 0.0, 1.0));
        float _2358;
        if ((_303.flags & 4u) != 0u)
        {
            _2358 = _1543 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _303.inv_screen), level(0.0)).x, fast::clamp(_303.ao_strength, 0.0, 1.0));
        }
        else
        {
            _2358 = _1543;
        }
        _2357 = _2358;
    }
    else
    {
        _2357 = 1.0;
    }
    float3 _1571 = reflect(-_1337, _2334);
    float3 _1194 = _1571;
    float3 _2153 = _1365 + ((float3(1.0) - _1365) * powr(1.0 - fast::clamp(_1341, 0.0, 1.0), 5.0));
    float3 _1195 = _2153;
    float3 _2359;
    float3 _2360;
    float3 _2361;
    if ((_303.flags & 16u) != 0u)
    {
        float3 _1605 = env_tex.sample(env_samp, float2((precise::atan2(_1194.z, _1194.x) * 0.15915493667125701904296875) + 0.5, acos(fast::clamp(_1194.y, -1.0, 1.0)) * 0.3183098733425140380859375), level(_1360 * _303.max_lod)).xyz * _303.ibl_strength;
        float3 _1201 = _2334;
        float3 _2242 = ((((_303.sh[0].xyz * 0.2820949852466583251953125) + ((((_303.sh[1].xyz * _1201.y) + (_303.sh[2].xyz * _1201.z)) + (_303.sh[3].xyz * _1201.x)) * 0.48860299587249755859375)) + (((((_303.sh[4].xyz * _1201.x) * _1201.y) + ((_303.sh[5].xyz * _1201.y) * _1201.z)) + ((_303.sh[7].xyz * _1201.x) * _1201.z)) * 1.09254801273345947265625)) + ((_303.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _1201.z) * _1201.z) - 1.0))) + ((_303.sh[8].xyz * 0.546274006366729736328125) * ((_1201.x * _1201.x) - (_1201.y * _1201.y)));
        float3 _1612 = (fast::max(float3(0.0), _2242) * _303.ibl_strength) * float3(0.3183098733425140380859375);
        float4 _2251 = (float4(-1.0, -0.0274999998509883880615234375, -0.572000026702880859375, 0.02199999988079071044921875) * _1360) + float4(1.0, 0.0425000004470348358154296875, 1.03999996185302734375, -0.039999999105930328369140625);
        float4 _2244 = _2251;
        float2 _2246 = (float2(-1.03999996185302734375, 1.03999996185302734375) * ((fast::min(_2244.x * _2244.x, exp2((-9.27999973297119140625) * _1341)) * _2244.x) + _2244.y)) + _2251.zw;
        _2361 = _1605;
        _2360 = _1612;
        _2359 = ((_1612 * _1373) * (float3(1.0) - _2153)) + (_1605 * ((_1365 * _2246.x) + float3(_2246.y)));
    }
    else
    {
        float3 _1206 = _1571;
        float3 _2293 = mix(_303.hemi_ground.xyz, _303.hemi_sky.xyz, float3((_1206.y * 0.5) + 0.5));
        float3 _1207 = _2334;
        float3 _2307 = mix(_303.hemi_ground.xyz, _303.hemi_sky.xyz, float3((_1207.y * 0.5) + 0.5));
        _2361 = _2293;
        _2360 = _2307;
        _2359 = (_2307 * _1373) + ((_2293 * (0.25 * _1352)) * _2153);
    }
    float3 _2362;
    float _2365;
    if (_1344)
    {
        float _1659 = fast::clamp(_1144.w, 0.0, 1.0);
        float _1667 = _1195.x + ((1.0 - _1195.x) * _1659);
        _2365 = _1667;
        _2362 = ((_2353 + (_2361 * _2153)) + (((_2360 * _1245.xyz) * _1659) * (float3(1.0) - _2153))) / float3(_1667);
    }
    else
    {
        _2365 = (_478.alpha_mode == 2u) ? fast::clamp(_1144.w, 0.0, 1.0) : 1.0;
        _2362 = _2353 + (_2359 * _2357);
    }
    float3 _1691 = _2362 + ((_1276.xyz * _478.emissive_factor_strength.xyz) * _478.emissive_factor_strength.w);
    float3 _2363;
    if (((_303.flags & 1u) != 0u) && (_303.fog_color_density.w > 0.0))
    {
        _2363 = mix(_303.fog_color_density.xyz, _1691, float3(exp((-_303.fog_color_density.w) * length(_1335))));
    }
    else
    {
        _2363 = _1691;
    }
    out._entryPointOutput = float4(_2363, _2365);
    return out;
}
