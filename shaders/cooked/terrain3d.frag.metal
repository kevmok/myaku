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

struct TerrainFragUniform
{
    float4 uv_scales;
    float4 tints[4];
    float4 cliff_params;
    float4 wet_params;
    float4 detail;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 v_world_pos [[user(locn0)]];
    float3 v_world_normal [[user(locn1)]];
    float2 v_uv [[user(locn2)]];
    float4 v_splat [[user(locn3)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TerrainFragUniform& _1298 [[buffer(0)]], constant PbrSceneUniform& _330 [[buffer(1)]], constant CascadeUniform& _345 [[buffer(2)]], texture2d_array<float> albedo_array [[texture(0)]], texture2d_array<float> normal_array [[texture(1)]], texture2d_array<float> orm_array [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texturecube<float> env_tex [[texture(5)]], texture2d<float> ao_tex [[texture(6)]], texture2d<float> dfg_tex [[texture(7)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler env_samp [[sampler(5)]], sampler ao_samp [[sampler(6)]], sampler dfg_samp [[sampler(7)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _2382 = dfdx(in.v_world_pos);
    float3 _2239 = _2382;
    float3 _2385 = dfdy(in.v_world_pos);
    float3 _2240 = _2385;
    float3 _2388 = fast::normalize(in.v_world_normal);
    float3 _2241 = _2388;
    float2 _2391 = dfdx(in.v_uv);
    float2 _2394 = dfdy(in.v_uv);
    int _2398 = int(_1298.cliff_params.x + 0.5);
    float _2411 = (_2398 < 4) ? smoothstep(_1298.cliff_params.y, _1298.cliff_params.z, 1.0 - fast::clamp(_2241.y, 0.0, 1.0)) : 0.0;
    float3 _5901 = float3(0.0);
    float4 _2417 = fast::max(in.v_splat, float4(0.0));
    float4 _2248 = _2417 * ((1.0 - _2411) / fast::max(dot(_2417, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float3 _5993;
    float3 _5994;
    _5994 = float3(0.0);
    _5993 = float3(0.0);
    float3 _6128;
    float3 _6130;
    for (int _5992 = 0; _5992 < 4; _5994 = _6130, _5993 = _6128, _5992++)
    {
        float2 _2441 = _2391 * _1298.uv_scales[_5992];
        float2 _2444 = _2394 * _1298.uv_scales[_5992];
        float3 _6129;
        do
        {
            if (_2248[_5992] < 0.00200000009499490261077880859375)
            {
                _6130 = _5994;
                _6129 = _5901;
                _6128 = _5993;
                break;
            }
            float3 _3008 = float3(in.v_uv * _1298.uv_scales[_5992], float(_5992));
            float3 _3052 = (normal_array.sample(normal_samp, _3008.xy, uint(rint(_3008.z)), gradient2d(_2441, _2444)).xyz * 2.0) - float3(1.0);
            float3 _2996 = _3052;
            float2 _3057 = _3052.xy * _1298.detail.x;
            _2996.x = _3057.x;
            _2996.y = _3057.y;
            float3 _3069 = _2996;
            float2 _3071 = _3069.xy + float2(_2388.x, dot(_2388, float3(0.0, 0.0, -1.0)));
            _2996.x = _3071.x;
            _2996.y = _3071.y;
            _2996.z *= abs(_2388.y);
            _6130 = _5994 + ((_1298.tints[_5992].xyz * _2248[_5992]) * albedo_array.sample(albedo_samp, _3008.xy, uint(rint(_3008.z)), gradient2d(_2441, _2444)).xyz);
            _6129 = _5901 + (orm_array.sample(orm_samp, _3008.xy, uint(rint(_3008.z)), gradient2d(_2441, _2444)).xyz * _2248[_5992]);
            _6128 = _5993 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _2996.x) + (float3(0.0, 0.0, -1.0) * _2996.y)) + (float3(0.0, 1.0, 0.0) * _2996.z)) * _2248[_5992]);
            break;
        } while(false);
        _5901 = _6129;
    }
    float3 _6004;
    float3 _6005;
    if (_2411 > 0.0)
    {
        float3 _2461 = powr(abs(_2388), float3(4.0));
        float3 _2261 = _2461;
        _2261 = _2461 * (_2411 / ((_2261.x + _2261.y) + _2261.z));
        float _2479 = (_2241.x < 0.0) ? (-1.0) : 1.0;
        float _2483 = (_2241.z < 0.0) ? (-1.0) : 1.0;
        float2 _2505 = float2((-_2479) * _2239.z, -_2239.y) * _1298.cliff_params.w;
        float2 _2516 = float2((-_2479) * _2240.z, -_2240.y) * _1298.cliff_params.w;
        float3 _2519 = float3(0.0, 0.0, -_2479);
        float3 _2521 = float3(_2479, 0.0, 0.0);
        float3 _5995;
        float3 _5996;
        float3 _5997;
        do
        {
            if (_2261.x < 0.00200000009499490261077880859375)
            {
                _5997 = _5994;
                _5996 = _5901;
                _5995 = _5993;
                break;
            }
            float3 _3120 = float3(float2((-_2479) * in.v_world_pos.z, -in.v_world_pos.y) * _1298.cliff_params.w, float(_2398));
            float3 _3164 = (normal_array.sample(normal_samp, _3120.xy, uint(rint(_3120.z)), gradient2d(_2505, _2516)).xyz * 2.0) - float3(1.0);
            float3 _3108 = _3164;
            float2 _3169 = _3164.xy * _1298.detail.x;
            _3108.x = _3169.x;
            _3108.y = _3169.y;
            float3 _3181 = _3108;
            float2 _3183 = _3181.xy + float2(dot(_2388, _2519), _2388.y);
            _3108.x = _3183.x;
            _3108.y = _3183.y;
            _3108.z *= abs(dot(_2388, _2521));
            _5997 = _5994 + ((_1298.tints[_2398].xyz * _2261.x) * albedo_array.sample(albedo_samp, _3120.xy, uint(rint(_3120.z)), gradient2d(_2505, _2516)).xyz);
            _5996 = _5901 + (orm_array.sample(orm_samp, _3120.xy, uint(rint(_3120.z)), gradient2d(_2505, _2516)).xyz * _2261.x);
            _5995 = _5993 + (fast::normalize(((_2519 * _3108.x) + (float3(0.0, 1.0, 0.0) * _3108.y)) + (_2521 * _3108.z)) * _2261.x);
            break;
        } while(false);
        _5901 = _5996;
        float2 _2548 = float2(_2483 * _2239.x, -_2239.y) * _1298.cliff_params.w;
        float2 _2558 = float2(_2483 * _2240.x, -_2240.y) * _1298.cliff_params.w;
        float3 _2560 = float3(_2483, 0.0, 0.0);
        float3 _2562 = float3(0.0, 0.0, _2483);
        float3 _5998;
        float3 _5999;
        float3 _6000;
        do
        {
            if (_2261.z < 0.00200000009499490261077880859375)
            {
                _6000 = _5997;
                _5999 = _5996;
                _5998 = _5995;
                break;
            }
            float3 _3232 = float3(float2(_2483 * in.v_world_pos.x, -in.v_world_pos.y) * _1298.cliff_params.w, float(_2398));
            float3 _3276 = (normal_array.sample(normal_samp, _3232.xy, uint(rint(_3232.z)), gradient2d(_2548, _2558)).xyz * 2.0) - float3(1.0);
            float3 _3220 = _3276;
            float2 _3281 = _3276.xy * _1298.detail.x;
            _3220.x = _3281.x;
            _3220.y = _3281.y;
            float3 _3293 = _3220;
            float2 _3295 = _3293.xy + float2(dot(_2388, _2560), _2388.y);
            _3220.x = _3295.x;
            _3220.y = _3295.y;
            _3220.z *= abs(dot(_2388, _2562));
            _6000 = _5997 + ((_1298.tints[_2398].xyz * _2261.z) * albedo_array.sample(albedo_samp, _3232.xy, uint(rint(_3232.z)), gradient2d(_2548, _2558)).xyz);
            _5999 = _5996 + (orm_array.sample(orm_samp, _3232.xy, uint(rint(_3232.z)), gradient2d(_2548, _2558)).xyz * _2261.z);
            _5998 = _5995 + (fast::normalize(((_2560 * _3220.x) + (float3(0.0, 1.0, 0.0) * _3220.y)) + (_2562 * _3220.z)) * _2261.z);
            break;
        } while(false);
        _5901 = _5999;
        float2 _2578 = _2382.xz * _1298.cliff_params.w;
        float2 _2582 = _2385.xz * _1298.cliff_params.w;
        float3 _6001;
        float3 _6002;
        float3 _6003;
        do
        {
            if (_2261.y < 0.00200000009499490261077880859375)
            {
                _6003 = _6000;
                _6002 = _5999;
                _6001 = _5998;
                break;
            }
            float3 _3344 = float3(in.v_world_pos.xz * _1298.cliff_params.w, float(_2398));
            float3 _3388 = (normal_array.sample(normal_samp, _3344.xy, uint(rint(_3344.z)), gradient2d(_2578, _2582)).xyz * 2.0) - float3(1.0);
            float3 _3332 = _3388;
            float2 _3393 = _3388.xy * _1298.detail.x;
            _3332.x = _3393.x;
            _3332.y = _3393.y;
            float3 _3405 = _3332;
            float2 _3407 = _3405.xy + float2(_2388.x, dot(_2388, float3(0.0, 0.0, -1.0)));
            _3332.x = _3407.x;
            _3332.y = _3407.y;
            _3332.z *= abs(_2388.y);
            _6003 = _6000 + ((_1298.tints[_2398].xyz * _2261.y) * albedo_array.sample(albedo_samp, _3344.xy, uint(rint(_3344.z)), gradient2d(_2578, _2582)).xyz);
            _6002 = _5999 + (orm_array.sample(orm_samp, _3344.xy, uint(rint(_3344.z)), gradient2d(_2578, _2582)).xyz * _2261.y);
            _6001 = _5998 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _3332.x) + (float3(0.0, 0.0, -1.0) * _3332.y)) + (float3(0.0, 1.0, 0.0) * _3332.z)) * _2261.y);
            break;
        } while(false);
        _5901 = _6002;
        _6005 = _6003;
        _6004 = _6001;
    }
    else
    {
        _6005 = _5994;
        _6004 = _5993;
    }
    float3 _2593 = fast::normalize(_6004);
    float _2600 = fast::clamp(_5901.z, 0.0, 1.0);
    float _6006;
    float3 _6007;
    if (_1298.wet_params.w > 0.5)
    {
        float _2614 = 1.0 - smoothstep(0.0, fast::max(_1298.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _1298.wet_params.x);
        _6007 = _6005 * mix(1.0, 0.680000007152557373046875, _2614);
        _6006 = _5901.y * mix(1.0, _1298.wet_params.z, _2614);
    }
    else
    {
        _6007 = _6005;
        _6006 = _5901.y;
    }
    float3 _2627 = dfdx(_2388);
    float3 _2629 = dfdy(_2388);
    float _2639 = fast::clamp(_6006, 0.04500000178813934326171875, 1.0);
    float _2642 = _2639 * _2639;
    float _2652 = sqrt(sqrt(fast::clamp((_2642 * _2642) + fast::min((dot(_2627, _2627) + dot(_2629, _2629)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float3 _2658 = _330.camera_pos.xyz - in.v_world_pos;
    float3 _2660 = fast::normalize(_2658);
    float _2664 = fast::clamp(dot(_2593, _2660), 0.0, 1.0);
    float3 _2668 = mix(float3(0.039999999105930328369140625), _6007, float3(_2600));
    float3 _2672 = _6007 * (1.0 - _2600);
    float2 _2311 = float2(dfg_tex.sample(dfg_samp, float2(_2652, _2664), level(0.0)).xy);
    float _2688 = fast::clamp(_2311.x + _2311.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _2695 = float3(1.0) + (_2668 * ((1.0 / _2688) - 1.0));
    float3 _2703 = (_2668 * _2311.x) + float3(_2311.y);
    float3 _2722 = fast::clamp(_2703 / fast::max(float3(1.0) - ((_2668 + ((float3(1.0) - _2668) * float3(0.0476190485060214996337890625))) * (1.0 - _2688)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _3450 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _6061;
    if ((_330.flags & 2u) != 0u)
    {
        float _6058;
        do
        {
            float _3486 = dot(in.v_world_pos - _330.camera_pos.xyz, _345.forward_falloff.xyz);
            if (_3486 >= _345.splits.w)
            {
                _6058 = 1.0;
                break;
            }
            int _3507 = (_3486 > _345.splits.z) ? 3 : ((_3486 > _345.splits.y) ? 2 : int(_3486 > _345.splits.x));
            float4x4 _3458 = transpose(_345.cascade_vp[_3507]);
            float _6026;
            do
            {
                float _3604 = (_3507 < 0) ? _330.shadow_texel_bias.z : _330.shadow_texel_bias.x;
                float _6008;
                if (_3507 < 0)
                {
                    float _3616 = fast::max(_330.lamp_dir_outer[_330.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _6008 = (((fast::max(0.0, (_345.cascade_vp[_3507] * float4(in.v_world_pos, 1.0)).w) * _3604) * 2.0) * sqrt(fast::clamp(1.0 - (_3616 * _3616), 0.0, 1.0))) / _3616;
                }
                else
                {
                    _6008 = _345.world_texel[max(0, _3507)];
                }
                float4 _3663 = _345.cascade_vp[_3507] * float4(in.v_world_pos + (_2388 * ((_6008 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2388, _330.sun_dir_and_intensity.xyz) * dot(_2388, _330.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _3566 = _3663;
                if (_3566.w <= 0.0)
                {
                    _6026 = 1.0;
                    break;
                }
                float3 _3674 = _3663.xyz / float3(_3566.w);
                float3 _3567 = _3674;
                float2 _3679 = (_3674.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_3679 < float2(0.0)) || any(_3679 > float2(1.0))) || (_3567.z < 0.0)) || (_3567.z > 1.0))
                {
                    _6026 = 1.0;
                    break;
                }
                float4 _3703 = _345.cascade_vp[_3507] * float4(_2382, 0.0);
                float4 _3569 = _3703;
                float4 _3710 = _345.cascade_vp[_3507] * float4(_2385, 0.0);
                float4 _3570 = _3710;
                float3 _3571 = (_3703.xyz - (_3674 * _3569.w)) * float3(0.5, -0.5, 1.0);
                float3 _3572 = (_3710.xyz - (_3674 * _3570.w)) * float3(0.5, -0.5, 1.0);
                float _3737 = (_3571.x * _3572.y) - (_3571.y * _3572.x);
                float2 _3769 = select(fast::clamp(float2((_3571.z * _3572.y) - (_3571.y * _3572.z), (_3571.x * _3572.z) - (_3571.z * _3572.x)) / float2(_3737), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_3737) < 9.9999999600419720025001879548654e-13));
                float _3786 = (_3567.z - ((_3507 < 0) ? _330.shadow_texel_bias.w : _330.shadow_texel_bias.y)) - dot(abs(_3769), float2(_3604) * 0.550000011920928955078125);
                float _6015;
                if ((_345.up_pcss.w > 0.0) && (_3507 <= 0))
                {
                    float _6010;
                    float _6011;
                    _6011 = 0.0;
                    _6010 = 0.0;
                    float _6132;
                    float _6133;
                    for (int _6009 = 0; _6009 < 16; _6011 = _6133, _6010 = _6132, _6009++)
                    {
                        float _3915 = (float(_6009) * 2.3999631404876708984375) + _3450;
                        float2 _3804 = (float2(cos(_3915), sin(_3915)) * sqrt((float(_6009) + 0.5) * 0.0625)) * (6.0 * _3604);
                        float2 _3807 = _3679 + _3804;
                        float _6021;
                        do
                        {
                            if (_3507 < 0)
                            {
                                _6021 = spot_depth.sample(spot_samp, _3807, level(0.0)).x;
                                break;
                            }
                            float3 _3950 = float3(_3807, float(_3507));
                            _6021 = sun_depth.sample(sun_samp, _3950.xy, uint(rint(_3950.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_6021 < (_3786 + dot(_3769, _3804)))
                        {
                            _6133 = _6011 + ((_3507 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6021 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _330.lamp_pos_radius[min(5u, _330.shadow_lamp)].w)))))) : _6021);
                            _6132 = _6010 + 1.0;
                        }
                        else
                        {
                            _6133 = _6011;
                            _6132 = _6010;
                        }
                    }
                    float _6016;
                    if (_6010 > 0.0)
                    {
                        float _3849 = _6011 / _6010;
                        _6016 = fast::clamp(0.800000011920928955078125 + (((_3507 < 0) ? ((_3566.w - _3849) / fast::max(_3849, 0.1500000059604644775390625)) : ((_3567.z - _3849) / length(_3458[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _6016 = 1.7000000476837158203125;
                    }
                    _6015 = _6016;
                }
                else
                {
                    _6015 = 1.7000000476837158203125;
                }
                float _6013;
                _6013 = 0.0;
                float _3899;
                for (int _6012 = 0; _6012 < 16; _6013 = _3899, _6012++)
                {
                    float _3962 = (float(_6012) * 2.3999631404876708984375) + _3450;
                    float2 _3886 = (float2(cos(_3962), sin(_3962)) * sqrt((float(_6012) + 0.5) * 0.0625)) * (_3604 * _6015);
                    float2 _3894 = _3679 + _3886;
                    float _6018;
                    do
                    {
                        if (_3507 < 0)
                        {
                            _6018 = spot_depth.sample(spot_samp, _3894, level(0.0)).x;
                            break;
                        }
                        float3 _3997 = float3(_3894, float(_3507));
                        _6018 = sun_depth.sample(sun_samp, _3997.xy, uint(rint(_3997.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _3899 = _6013 + step(_3786 + dot(_3769, _3886), _6018);
                }
                _6026 = _6013 * 0.0625;
                break;
            } while(false);
            float _3530 = smoothstep(_345.splits[_3507] * 0.89999997615814208984375, _345.splits[_3507], _3486);
            float _6057;
            if (_3530 > 0.0)
            {
                float _6056;
                if (_3507 < 3)
                {
                    int _3538 = _3507 + 1;
                    int _3540 = _3507 + 1;
                    float4x4 _3468 = transpose(_345.cascade_vp[_3540]);
                    float _6045;
                    do
                    {
                        float _4047 = (_3538 < 0) ? _330.shadow_texel_bias.z : _330.shadow_texel_bias.x;
                        float _6027;
                        if (_3538 < 0)
                        {
                            float _4059 = fast::max(_330.lamp_dir_outer[_330.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _6027 = (((fast::max(0.0, (_345.cascade_vp[_3540] * float4(in.v_world_pos, 1.0)).w) * _4047) * 2.0) * sqrt(fast::clamp(1.0 - (_4059 * _4059), 0.0, 1.0))) / _4059;
                        }
                        else
                        {
                            _6027 = _345.world_texel[max(0, _3538)];
                        }
                        float4 _4106 = _345.cascade_vp[_3540] * float4(in.v_world_pos + (_2388 * ((_6027 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2388, _330.sun_dir_and_intensity.xyz) * dot(_2388, _330.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _4009 = _4106;
                        if (_4009.w <= 0.0)
                        {
                            _6045 = 1.0;
                            break;
                        }
                        float3 _4117 = _4106.xyz / float3(_4009.w);
                        float3 _4010 = _4117;
                        float2 _4122 = (_4117.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4122 < float2(0.0)) || any(_4122 > float2(1.0))) || (_4010.z < 0.0)) || (_4010.z > 1.0))
                        {
                            _6045 = 1.0;
                            break;
                        }
                        float4 _4146 = _345.cascade_vp[_3540] * float4(_2382, 0.0);
                        float4 _4012 = _4146;
                        float4 _4153 = _345.cascade_vp[_3540] * float4(_2385, 0.0);
                        float4 _4013 = _4153;
                        float3 _4014 = (_4146.xyz - (_4117 * _4012.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4015 = (_4153.xyz - (_4117 * _4013.w)) * float3(0.5, -0.5, 1.0);
                        float _4180 = (_4014.x * _4015.y) - (_4014.y * _4015.x);
                        float2 _4212 = select(fast::clamp(float2((_4014.z * _4015.y) - (_4014.y * _4015.z), (_4014.x * _4015.z) - (_4014.z * _4015.x)) / float2(_4180), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4180) < 9.9999999600419720025001879548654e-13));
                        float _4229 = (_4010.z - ((_3538 < 0) ? _330.shadow_texel_bias.w : _330.shadow_texel_bias.y)) - dot(abs(_4212), float2(_4047) * 0.550000011920928955078125);
                        float _6034;
                        if ((_345.up_pcss.w > 0.0) && (_3538 <= 0))
                        {
                            float _6029;
                            float _6030;
                            _6030 = 0.0;
                            _6029 = 0.0;
                            float _6137;
                            float _6138;
                            for (int _6028 = 0; _6028 < 16; _6030 = _6138, _6029 = _6137, _6028++)
                            {
                                float _4358 = (float(_6028) * 2.3999631404876708984375) + _3450;
                                float2 _4247 = (float2(cos(_4358), sin(_4358)) * sqrt((float(_6028) + 0.5) * 0.0625)) * (6.0 * _4047);
                                float2 _4250 = _4122 + _4247;
                                float _6040;
                                do
                                {
                                    if (_3538 < 0)
                                    {
                                        _6040 = spot_depth.sample(spot_samp, _4250, level(0.0)).x;
                                        break;
                                    }
                                    float3 _4393 = float3(_4250, float(_3538));
                                    _6040 = sun_depth.sample(sun_samp, _4393.xy, uint(rint(_4393.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_6040 < (_4229 + dot(_4212, _4247)))
                                {
                                    _6138 = _6030 + ((_3538 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6040 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _330.lamp_pos_radius[min(5u, _330.shadow_lamp)].w)))))) : _6040);
                                    _6137 = _6029 + 1.0;
                                }
                                else
                                {
                                    _6138 = _6030;
                                    _6137 = _6029;
                                }
                            }
                            float _6035;
                            if (_6029 > 0.0)
                            {
                                float _4292 = _6030 / _6029;
                                _6035 = fast::clamp(0.800000011920928955078125 + (((_3538 < 0) ? ((_4009.w - _4292) / fast::max(_4292, 0.1500000059604644775390625)) : ((_4010.z - _4292) / length(_3468[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6035 = 1.7000000476837158203125;
                            }
                            _6034 = _6035;
                        }
                        else
                        {
                            _6034 = 1.7000000476837158203125;
                        }
                        float _6032;
                        _6032 = 0.0;
                        float _4342;
                        for (int _6031 = 0; _6031 < 16; _6032 = _4342, _6031++)
                        {
                            float _4405 = (float(_6031) * 2.3999631404876708984375) + _3450;
                            float2 _4329 = (float2(cos(_4405), sin(_4405)) * sqrt((float(_6031) + 0.5) * 0.0625)) * (_4047 * _6034);
                            float2 _4337 = _4122 + _4329;
                            float _6037;
                            do
                            {
                                if (_3538 < 0)
                                {
                                    _6037 = spot_depth.sample(spot_samp, _4337, level(0.0)).x;
                                    break;
                                }
                                float3 _4440 = float3(_4337, float(_3538));
                                _6037 = sun_depth.sample(sun_samp, _4440.xy, uint(rint(_4440.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _4342 = _6032 + step(_4229 + dot(_4212, _4329), _6037);
                        }
                        _6045 = _6032 * 0.0625;
                        break;
                    } while(false);
                    _6056 = _6045;
                }
                else
                {
                    _6056 = 1.0;
                }
                _6057 = mix(_6026, _6056, _3530);
            }
            else
            {
                _6057 = _6026;
            }
            _6058 = _6057;
            break;
        } while(false);
        _6061 = _6058;
    }
    else
    {
        _6061 = 1.0;
    }
    float3 _4678;
    float _4470 = fast::clamp(dot(_2593, _330.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _4474 = fast::max(dot(_2593, _2660), 9.9999997473787516355514526367188e-05);
    float3 _4487 = (_2660 + _330.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_2660 + _330.sun_dir_and_intensity.xyz, _2660 + _330.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _4491 = fast::clamp(dot(_2593, _4487), 0.0, 1.0);
    float _4494 = _2652 * _2652;
    float _4497 = _4494 * _4494;
    float _4507 = (1.0 - (_4491 * _4491)) + ((_4491 * _4491) * _4497);
    do
    {
        float3 _4600 = fast::clamp(_2672, float3(0.0), float3(1.0));
        float _4604 = 1.0 / (1.0 + (0.2877933979034423828125 * _2652));
        float _4609 = _4604 * (1.0 + (0.072488211095333099365234375 * _2652));
        float _4685 = 1.0 - _4474;
        float _4642 = dot(_2660, _330.sun_dir_and_intensity.xyz) - (_4474 * _4470);
        float _4706 = 1.0 - _4470;
        _4678 = (((_4600 * _4604) * (1.0 + (_2652 * ((_4642 > 0.0) ? (_4642 / fast::max(fast::max(_4474, _4470), 9.9999999747524270787835121154785e-07)) : _4642)))) + ((((((_4600 * _4600) * _4609) / fast::max(float3(1.0) - (_4600 * (1.0 - _4609)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_4604 * (1.0 + ((_2652 * _4685) * (0.057108528912067413330078125 + (_4685 * (0.4918818771839141845703125 + (_4685 * ((-0.332181453704833984375) + (_4685 * 0.071442998945713043212890625))))))))))) * (1.0 - (_4604 * (1.0 + ((_2652 * _4706) * (0.057108528912067413330078125 + (_4706 * (0.4918818771839141845703125 + (_4706 * ((-0.332181453704833984375) + (_4706 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _4609, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _2759 = ((((((float3(1.0) - _2722) * _4678) + (((_2668 + ((float3(1.0) - _2668) * powr(1.0 - fast::clamp(dot(_2660, _4487), 0.0, 1.0), 5.0))) * ((_4497 / ((3.1415927410125732421875 * _4507) * _4507)) * (0.5 / fast::max((_4470 * sqrt(((_4474 * _4474) * (1.0 - _4497)) + _4497)) + (_4474 * sqrt(((_4470 * _4470) * (1.0 - _4497)) + _4497)), 9.9999999747524270787835121154785e-07)))) * _2695)) * _4470) * _330.sun_color.xyz) * _330.sun_dir_and_intensity.w) * _6061;
    float3 _6069;
    if ((_330.flags & 8u) != 0u)
    {
        float3 _6070;
        _6070 = _2759;
        float3 _2803;
        for (uint _6062 = 0u; _6062 < min(6u, _330.lamp_count); _6070 = _2803, _6062++)
        {
            float3 _4746 = _330.lamp_pos_radius[_6062].xyz - in.v_world_pos;
            float _4750 = fast::max(dot(_4746, _4746), 9.9999999747524270787835121154785e-07);
            float3 _4754 = _4746 * rsqrt(_4750);
            float _4763 = _4750 / fast::max(_330.lamp_pos_radius[_6062].w * _330.lamp_pos_radius[_6062].w, 9.9999999747524270787835121154785e-07);
            float _4768 = fast::clamp(1.0 - (_4763 * _4763), 0.0, 1.0);
            float _4774 = (_4768 * _4768) / fast::max(_4750, 0.00999999977648258209228515625);
            float _6101;
            if (_330.lamp_inner_spot[_6062].y > 0.5)
            {
                float _4800 = _4774 * smoothstep(_330.lamp_dir_outer[_6062].w, fast::max(_330.lamp_dir_outer[_6062].w + 9.9999997473787516355514526367188e-06, _330.lamp_inner_spot[_6062].x), dot(-_4754, _330.lamp_dir_outer[_6062].xyz));
                float _6102;
                if (_6062 == _330.shadow_lamp)
                {
                    float _6091;
                    do
                    {
                        float _4877 = fast::max(_330.lamp_dir_outer[_330.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _4924 = _330.spot_light_vp * float4(in.v_world_pos + (_2388 * ((((((fast::max(0.0, (_330.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _330.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_4877 * _4877), 0.0, 1.0))) / _4877) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2388, _4754) * dot(_2388, _4754)), 0.0, 1.0)))), 1.0);
                        float4 _4827 = _4924;
                        if (_4827.w <= 0.0)
                        {
                            _6091 = 1.0;
                            break;
                        }
                        float3 _4935 = _4924.xyz / float3(_4827.w);
                        float3 _4828 = _4935;
                        float2 _4940 = (_4935.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_4940 < float2(0.0)) || any(_4940 > float2(1.0))) || (_4828.z < 0.0)) || (_4828.z > 1.0))
                        {
                            _6091 = 1.0;
                            break;
                        }
                        float4 _4964 = _330.spot_light_vp * float4(_2382, 0.0);
                        float4 _4830 = _4964;
                        float4 _4971 = _330.spot_light_vp * float4(_2385, 0.0);
                        float4 _4831 = _4971;
                        float3 _4832 = (_4964.xyz - (_4935 * _4830.w)) * float3(0.5, -0.5, 1.0);
                        float3 _4833 = (_4971.xyz - (_4935 * _4831.w)) * float3(0.5, -0.5, 1.0);
                        float _4998 = (_4832.x * _4833.y) - (_4832.y * _4833.x);
                        float2 _5030 = select(fast::clamp(float2((_4832.z * _4833.y) - (_4832.y * _4833.z), (_4832.x * _4833.z) - (_4832.z * _4833.x)) / float2(_4998), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_4998) < 9.9999999600419720025001879548654e-13));
                        float _5047 = (_4828.z - _330.shadow_texel_bias.w) - dot(abs(_5030), float2(_330.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _6080;
                        if (_345.up_pcss.w > 0.0)
                        {
                            float _6075;
                            float _6076;
                            _6076 = 0.0;
                            _6075 = 0.0;
                            float _6142;
                            float _6143;
                            for (int _6074 = 0; _6074 < 16; _6076 = _6143, _6075 = _6142, _6074++)
                            {
                                float _5201;
                                float _5176 = (float(_6074) * 2.3999631404876708984375) + _3450;
                                float2 _5065 = (float2(cos(_5176), sin(_5176)) * sqrt((float(_6074) + 0.5) * 0.0625)) * (6.0 * _330.shadow_texel_bias.z);
                                do
                                {
                                    _5201 = spot_depth.sample(spot_samp, (_4940 + _5065), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_5201 < (_5047 + dot(_5030, _5065)))
                                {
                                    _6143 = _6076 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_5201 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _330.lamp_pos_radius[min(5u, _330.shadow_lamp)].w))))));
                                    _6142 = _6075 + 1.0;
                                }
                                else
                                {
                                    _6143 = _6076;
                                    _6142 = _6075;
                                }
                            }
                            float _6081;
                            if (_6075 > 0.0)
                            {
                                float _5110 = _6076 / _6075;
                                _6081 = fast::clamp(0.800000011920928955078125 + (((_4827.w - _5110) / fast::max(_5110, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _6081 = 1.7000000476837158203125;
                            }
                            _6080 = _6081;
                        }
                        else
                        {
                            _6080 = 1.7000000476837158203125;
                        }
                        float _6078;
                        _6078 = 0.0;
                        float _5160;
                        for (int _6077 = 0; _6077 < 16; _6078 = _5160, _6077++)
                        {
                            float _5248;
                            float _5223 = (float(_6077) * 2.3999631404876708984375) + _3450;
                            float2 _5147 = (float2(cos(_5223), sin(_5223)) * sqrt((float(_6077) + 0.5) * 0.0625)) * (_330.shadow_texel_bias.z * _6080);
                            do
                            {
                                _5248 = spot_depth.sample(spot_samp, (_4940 + _5147), level(0.0)).x;
                                break;
                            } while(false);
                            _5160 = _6078 + step(_5047 + dot(_5030, _5147), _5248);
                        }
                        _6091 = _6078 * 0.0625;
                        break;
                    } while(false);
                    _6102 = _4800 * _6091;
                }
                else
                {
                    _6102 = _4800;
                }
                _6101 = _6102;
            }
            else
            {
                _6101 = _4774;
            }
            float3 _5496;
            float _5288 = fast::clamp(dot(_2593, _4754), 0.0, 1.0);
            float _5292 = fast::max(dot(_2593, _2660), 9.9999997473787516355514526367188e-05);
            float3 _5305 = (_2660 + _4754) * rsqrt(fast::max(dot(_2660 + _4754, _2660 + _4754), 9.9999999392252902907785028219223e-09));
            float _5309 = fast::clamp(dot(_2593, _5305), 0.0, 1.0);
            float _5312 = _2652 * _2652;
            float _5315 = _5312 * _5312;
            float _5325 = (1.0 - (_5309 * _5309)) + ((_5309 * _5309) * _5315);
            do
            {
                float3 _5418 = fast::clamp(_2672, float3(0.0), float3(1.0));
                float _5422 = 1.0 / (1.0 + (0.2877933979034423828125 * _2652));
                float _5427 = _5422 * (1.0 + (0.072488211095333099365234375 * _2652));
                float _5503 = 1.0 - _5292;
                float _5460 = dot(_2660, _4754) - (_5292 * _5288);
                float _5524 = 1.0 - _5288;
                _5496 = (((_5418 * _5422) * (1.0 + (_2652 * ((_5460 > 0.0) ? (_5460 / fast::max(fast::max(_5292, _5288), 9.9999999747524270787835121154785e-07)) : _5460)))) + ((((((_5418 * _5418) * _5427) / fast::max(float3(1.0) - (_5418 * (1.0 - _5427)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_5422 * (1.0 + ((_2652 * _5503) * (0.057108528912067413330078125 + (_5503 * (0.4918818771839141845703125 + (_5503 * ((-0.332181453704833984375) + (_5503 * 0.071442998945713043212890625))))))))))) * (1.0 - (_5422 * (1.0 + ((_2652 * _5524) * (0.057108528912067413330078125 + (_5524 * (0.4918818771839141845703125 + (_5524 * ((-0.332181453704833984375) + (_5524 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _5427, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _2803 = _6070 + (((((((float3(1.0) - _2722) * _5496) + (((_2668 + ((float3(1.0) - _2668) * powr(1.0 - fast::clamp(dot(_2660, _5305), 0.0, 1.0), 5.0))) * ((_5315 / ((3.1415927410125732421875 * _5325) * _5325)) * (0.5 / fast::max((_5288 * sqrt(((_5292 * _5292) * (1.0 - _5315)) + _5315)) + (_5292 * sqrt(((_5288 * _5288) * (1.0 - _5315)) + _5315)), 9.9999999747524270787835121154785e-07)))) * _2695)) * _5288) * _330.lamp_color_intensity[_6062].xyz) * _330.lamp_color_intensity[_6062].w) * _6101);
        }
        _6069 = _6070;
    }
    else
    {
        _6069 = _2759;
    }
    float _2815 = mix(1.0, fast::clamp(_5901.x, 0.0, 1.0), fast::clamp(_1298.detail.y, 0.0, 1.0));
    float _6063;
    float3 _6064;
    if ((_330.flags & 4u) != 0u)
    {
        float4 _2831 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _330.inv_screen), level(0.0));
        float4 _2354 = _2831;
        float _2839 = _2815 * mix(1.0, _2354.w, fast::clamp(_330.ao_strength, 0.0, 1.0));
        float3 _2355 = (_2831.xyz * 2.0) - float3(1.0);
        _6064 = fast::normalize(mix(_2593, ((_345.right_base.xyz * _2355.x) + (_345.up_pcss.xyz * _2355.y)) - (_345.forward_falloff.xyz * _2355.z), float3(_345.features.y * fast::min(0.85000002384185791015625, 1.0 - _2839))));
        _6063 = _2839;
    }
    else
    {
        _6064 = _2593;
        _6063 = _2815;
    }
    float3 _2896 = select(float3(_6063), float3(_6063) / fast::max(float3(1.0) - (fast::clamp(_2672, float3(0.0), float3(1.0)) * (1.0 - _6063)), float3(9.9999997473787516355514526367188e-06)), bool3(_345.features.x > 0.0));
    float _2909 = fast::clamp((powr(fast::max(_2664 + _6063, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _2652) - 1.0)) - 1.0) + _6063, 0.0, 1.0);
    float3 _2913 = reflect(-_2660, _2593);
    float3 _6071;
    if ((_330.flags & 16u) != 0u)
    {
        float3 _5687;
        float3 _2362 = _6064;
        float3 _5629 = ((((_330.sh[0].xyz * 0.2820949852466583251953125) + ((((_330.sh[1].xyz * _2362.y) + (_330.sh[2].xyz * _2362.z)) + (_330.sh[3].xyz * _2362.x)) * 0.48860299587249755859375)) + (((((_330.sh[4].xyz * _2362.x) * _2362.y) + ((_330.sh[5].xyz * _2362.y) * _2362.z)) + ((_330.sh[7].xyz * _2362.x) * _2362.z)) * 1.09254801273345947265625)) + ((_330.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _2362.z) * _2362.z) - 1.0))) + ((_330.sh[8].xyz * 0.546274006366729736328125) * ((_2362.x * _2362.x) - (_2362.y * _2362.y)));
        float3 _2938 = (fast::max(float3(0.0), _5629) * _330.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _5651 = fast::clamp(_2672, float3(0.0), float3(1.0));
            float _5655 = 1.0 / (1.0 + (0.2877933979034423828125 * _2652));
            float _5660 = _5655 * (1.0 + (0.072488211095333099365234375 * _2652));
            float _5736 = 1.0 - _2664;
            float _5752 = _5655 * (1.0 + ((_2652 * _5736) * (0.057108528912067413330078125 + (_5736 * (0.4918818771839141845703125 + (_5736 * ((-0.332181453704833984375) + (_5736 * 0.071442998945713043212890625))))))));
            _5687 = (_5651 * _5752) + ((((_5651 * _5651) * _5660) / fast::max(float3(1.0) - (_5651 * (1.0 - _5660)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _5752));
            break;
        } while(false);
        _6071 = (((_2938 * _5687) * (float3(1.0) - _2722)) * _2896) + ((((env_tex.sample(env_samp, _2913, level(_2652 * _330.max_lod)).xyz * _330.ibl_strength) * _2703) + (_2938 * fast::max(float3(0.0), _2722 - _2703))) * _2909);
    }
    else
    {
        float3 _2370 = _6064;
        float3 _2371 = _2913;
        _6071 = ((mix(_330.hemi_ground.xyz, _330.hemi_sky.xyz, float3((_2370.y * 0.5) + 0.5)) * _2672) * _2896) + (((mix(_330.hemi_ground.xyz, _330.hemi_sky.xyz, float3((_2371.y * 0.5) + 0.5)) * (0.25 * _2600)) * (_2668 + ((float3(1.0) - _2668) * powr(1.0 - fast::clamp(_2664, 0.0, 1.0), 5.0)))) * _2909);
    }
    float3 _2986 = _6069 + _6071;
    float3 _2375 = _2658;
    float3 _6072;
    if (((_330.flags & 1u) != 0u) && (_330.fog_color_density.w > 0.0))
    {
        float _5832 = fast::max(_345.forward_falloff.w, 0.0);
        float _5838 = fast::clamp((-_2375.y) * _5832, -40.0, 40.0);
        _6072 = mix((_330.fog_color_density.xyz + (((_330.sun_color.xyz * _330.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_2660, _330.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _2986, float3(exp(((-(_330.fog_color_density.w * exp(fast::clamp((_345.right_base.w - _330.camera_pos.y) * _5832, -40.0, 40.0)))) * length(_2658)) * ((abs(_5838) < 0.001000000047497451305389404296875) ? (1.0 - (_5838 * 0.5)) : ((1.0 - exp(-_5838)) / _5838)))));
    }
    else
    {
        _6072 = _2986;
    }
    out._entryPointOutput = float4(_6072, 1.0);
    return out;
}
