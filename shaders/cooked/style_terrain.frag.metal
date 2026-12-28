#pragma clang diagnostic ignored "-Wmissing-prototypes"
#pragma clang diagnostic ignored "-Wmissing-braces"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

template<typename T, uint Num>
struct spvUnsafeArray
{
    T elements[Num ? Num : 1];

    thread T& operator [] (size_t pos) thread
    {
        return elements[pos];
    }
    constexpr const thread T& operator [] (size_t pos) const thread
    {
        return elements[pos];
    }

    device T& operator [] (size_t pos) device
    {
        return elements[pos];
    }
    constexpr const device T& operator [] (size_t pos) const device
    {
        return elements[pos];
    }

    constexpr const constant T& operator [] (size_t pos) const constant
    {
        return elements[pos];
    }

    threadgroup T& operator [] (size_t pos) threadgroup
    {
        return elements[pos];
    }
    constexpr const threadgroup T& operator [] (size_t pos) const threadgroup
    {
        return elements[pos];
    }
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

struct TerrainFragUniform
{
    float4 uv_scales;
    float4 tints[4];
    float4 cliff_params;
    float4 wet_params;
    float4 detail;
    float4 style_art;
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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TerrainFragUniform& _2738 [[buffer(0)]], constant PbrSceneUniform& _320 [[buffer(1)]], constant CascadeUniform& _335 [[buffer(2)]], texture2d_array<float> albedo_array [[texture(0)]], texture2d_array<float> normal_array [[texture(1)]], texture2d_array<float> orm_array [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texturecube<float> env_tex [[texture(5)]], texture2d<float> ao_tex [[texture(6)]], texture2d<float> contact_tex [[texture(7)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler env_samp [[sampler(5)]], sampler ao_samp [[sampler(6)]], sampler contact_samp [[sampler(7)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _4127 = dfdx(in.v_world_pos);
    float3 _4026 = _4127;
    float3 _4130 = dfdy(in.v_world_pos);
    float3 _4027 = _4130;
    float3 _4133 = fast::normalize(in.v_world_normal);
    float3 _4028 = _4133;
    float2 _4136 = dfdx(in.v_uv);
    float2 _4139 = dfdy(in.v_uv);
    if (!any(in.v_splat > float4(0.0)))
    {
        discard_fragment();
    }
    int _4150 = int(_2738.cliff_params.x + 0.5);
    float _4163 = (_4150 < 4) ? smoothstep(_2738.cliff_params.y, _2738.cliff_params.z, 1.0 - fast::clamp(_4028.y, 0.0, 1.0)) : 0.0;
    float3 _11094 = float3(0.0);
    float4 _4169 = fast::max(in.v_splat, float4(0.0));
    float4 _4177 = _4169 * ((1.0 - _4163) / fast::max(dot(_4169, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float4 _4035 = _4177;
    float3 _11191;
    float3 _11192;
    _11192 = float3(0.0);
    _11191 = float3(0.0);
    float3 _4462;
    float3 _11515;
    float3 _11517;
    for (int _11190 = 0; _11190 < 4; _11192 = _11517, _11191 = _11515, _11190++)
    {
        float2 _4190 = in.v_uv * _2738.uv_scales[_11190];
        float2 _4193 = _4136 * _2738.uv_scales[_11190];
        float2 _4196 = _4139 * _2738.uv_scales[_11190];
        float3 _11516;
        do
        {
            if (_4035[_11190] < 0.00200000009499490261077880859375)
            {
                _11517 = _11192;
                _11516 = _11094;
                _11515 = _11191;
                break;
            }
            float3 _11504;
            float3 _11508;
            if (_2738.detail.z > 0.5)
            {
                float2 _4629 = (_4190 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4631 = floor(_4629);
                float2 _4604 = fract(_4629);
                float3 _11496;
                float2 _11497;
                float2 _11498;
                float2 _11499;
                if ((_4604.x + _4604.y) < 1.0)
                {
                    _11499 = _4631 + float2(0.0, 1.0);
                    _11498 = _4631 + float2(1.0, 0.0);
                    _11497 = _4631;
                    _11496 = float3((1.0 - _4604.x) - _4604.y, _4604.x, _4604.y);
                }
                else
                {
                    _11499 = _4631 + float2(1.0, 0.0);
                    _11498 = _4631 + float2(0.0, 1.0);
                    _11497 = _4631 + float2(1.0);
                    _11496 = float3((_4604.x + _4604.y) - 1.0, 1.0 - _4604.x, 1.0 - _4604.y);
                }
                float3 _4682 = powr(fast::max(_11496, float3(9.9999997473787516355514526367188e-05)), float3(_2738.detail.z));
                float3 _4609 = _4682;
                _4609 = _4682 / float3(fast::max((_4609.x + _4609.y) + _4609.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4698 = spvUnsafeArray<float2, 3>({ _11497, _11498, _11499 });
                spvUnsafeArray<float2, 3> _4610 = _4698;
                spvUnsafeArray<float, 3> _4705 = spvUnsafeArray<float, 3>({ _4609.x, _4609.y, _4609.z });
                spvUnsafeArray<float, 3> _4611 = _4705;
                float _4707 = fast::clamp(_2738.detail.w, 0.0, 1.0);
                float3 _11501;
                float3 _11502;
                float3 _11503;
                _11503 = float3(0.0);
                _11502 = float3(0.0);
                _11501 = float3(0.0);
                float3 _4764;
                float3 _4778;
                float3 _4821;
                for (int _11500 = 0; _11500 < 3; _11503 = _4821, _11502 = _4778, _11501 = _4764, _11500++)
                {
                    float2 _4837 = fract(sin(float2(dot(_4610[_11500], float2(127.09999847412109375, 311.70001220703125)), dot(_4610[_11500], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4614 = _4837;
                    float _4721 = (_4614.x * 6.283185482025146484375) * _4707;
                    float _4723 = cos(_4721);
                    float _4725 = sin(_4721);
                    float2x2 _4733 = float2x2(float2(_4723, -_4725), float2(_4725, _4723));
                    float2 _4741 = _4193 * _4733;
                    float2 _4744 = _4196 * _4733;
                    float3 _4750 = float3((_4190 * _4733) + _4837, float(_11190));
                    _4764 = _11501 + (albedo_array.sample(albedo_samp, _4750.xy, uint(rint(_4750.z)), gradient2d(_4741, _4744)).xyz * _4611[_11500]);
                    _4778 = _11502 + (orm_array.sample(orm_samp, _4750.xy, uint(rint(_4750.z)), gradient2d(_4741, _4744)).xyz * _4611[_11500]);
                    float3 _4624 = (normal_array.sample(normal_samp, _4750.xy, uint(rint(_4750.z)), gradient2d(_4741, _4744)).xyz * 2.0) - float3(1.0);
                    _4821 = _11503 + (float3((_4723 * _4624.x) + (_4725 * _4624.y), ((-_4725) * _4624.x) + (_4723 * _4624.y), _4624.z) * _4611[_11500]);
                }
                _4462 = _11503;
                _11508 = _11502;
                _11504 = _11501;
            }
            else
            {
                float3 _4501 = float3(_4190, float(_11190));
                _4462 = (normal_array.sample(normal_samp, _4501.xy, uint(rint(_4501.z)), gradient2d(_4193, _4196)).xyz * 2.0) - float3(1.0);
                _11508 = orm_array.sample(orm_samp, _4501.xy, uint(rint(_4501.z)), gradient2d(_4193, _4196)).xyz;
                _11504 = albedo_array.sample(albedo_samp, _4501.xy, uint(rint(_4501.z)), gradient2d(_4193, _4196)).xyz;
            }
            float3 _4551 = _4462;
            float2 _4553 = _4551.xy * _2738.detail.x;
            _4462.x = _4553.x;
            _4462.y = _4553.y;
            float3 _4565 = _4462;
            float2 _4567 = _4565.xy + float2(_4133.x, dot(_4133, float3(0.0, 0.0, -1.0)));
            _4462.x = _4567.x;
            _4462.y = _4567.y;
            _4462.z *= abs(_4133.y);
            _11517 = _11192 + ((_2738.tints[_11190].xyz * _4035[_11190]) * _11504);
            _11516 = _11094 + (_11508 * _4035[_11190]);
            _11515 = _11191 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4462.x) + (float3(0.0, 0.0, -1.0) * _4462.y)) + (float3(0.0, 1.0, 0.0) * _4462.z)) * _4035[_11190]);
            break;
        } while(false);
        _11094 = _11516;
    }
    float3 _11259;
    float3 _11260;
    if (_4163 > 0.0)
    {
        float3 _4213 = powr(abs(_4133), float3(4.0));
        float3 _4048 = _4213;
        _4048 = _4213 * (_4163 / ((_4048.x + _4048.y) + _4048.z));
        float _4231 = (_4028.x < 0.0) ? (-1.0) : 1.0;
        float _4235 = (_4028.z < 0.0) ? (-1.0) : 1.0;
        float2 _4246 = float2((-_4231) * in.v_world_pos.z, -in.v_world_pos.y) * _2738.cliff_params.w;
        float2 _4257 = float2((-_4231) * _4026.z, -_4026.y) * _2738.cliff_params.w;
        float2 _4268 = float2((-_4231) * _4027.z, -_4027.y) * _2738.cliff_params.w;
        float3 _4271 = float3(0.0, 0.0, -_4231);
        float3 _4273 = float3(_4231, 0.0, 0.0);
        float3 _11212;
        float3 _11213;
        float3 _11214;
        do
        {
            if (_4048.x < 0.00200000009499490261077880859375)
            {
                _11214 = _11192;
                _11213 = _11094;
                _11212 = _11191;
                break;
            }
            float3 _4841;
            float3 _11201;
            float3 _11205;
            if (_2738.detail.z > 0.5)
            {
                float2 _5008 = (_4246 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5010 = floor(_5008);
                float2 _4983 = fract(_5008);
                float3 _11193;
                float2 _11194;
                float2 _11195;
                float2 _11196;
                if ((_4983.x + _4983.y) < 1.0)
                {
                    _11196 = _5010 + float2(0.0, 1.0);
                    _11195 = _5010 + float2(1.0, 0.0);
                    _11194 = _5010;
                    _11193 = float3((1.0 - _4983.x) - _4983.y, _4983.x, _4983.y);
                }
                else
                {
                    _11196 = _5010 + float2(1.0, 0.0);
                    _11195 = _5010 + float2(0.0, 1.0);
                    _11194 = _5010 + float2(1.0);
                    _11193 = float3((_4983.x + _4983.y) - 1.0, 1.0 - _4983.x, 1.0 - _4983.y);
                }
                float3 _5061 = powr(fast::max(_11193, float3(9.9999997473787516355514526367188e-05)), float3(_2738.detail.z));
                float3 _4988 = _5061;
                _4988 = _5061 / float3(fast::max((_4988.x + _4988.y) + _4988.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5077 = spvUnsafeArray<float2, 3>({ _11194, _11195, _11196 });
                spvUnsafeArray<float2, 3> _4989 = _5077;
                spvUnsafeArray<float, 3> _5084 = spvUnsafeArray<float, 3>({ _4988.x, _4988.y, _4988.z });
                spvUnsafeArray<float, 3> _4990 = _5084;
                float _5086 = fast::clamp(_2738.detail.w, 0.0, 1.0);
                float3 _11198;
                float3 _11199;
                float3 _11200;
                _11200 = float3(0.0);
                _11199 = float3(0.0);
                _11198 = float3(0.0);
                float3 _5143;
                float3 _5157;
                float3 _5200;
                for (int _11197 = 0; _11197 < 3; _11200 = _5200, _11199 = _5157, _11198 = _5143, _11197++)
                {
                    float2 _5216 = fract(sin(float2(dot(_4989[_11197], float2(127.09999847412109375, 311.70001220703125)), dot(_4989[_11197], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4993 = _5216;
                    float _5100 = (_4993.x * 6.283185482025146484375) * _5086;
                    float _5102 = cos(_5100);
                    float _5104 = sin(_5100);
                    float2x2 _5112 = float2x2(float2(_5102, -_5104), float2(_5104, _5102));
                    float2 _5120 = _4257 * _5112;
                    float2 _5123 = _4268 * _5112;
                    float3 _5129 = float3((_4246 * _5112) + _5216, float(_4150));
                    _5143 = _11198 + (albedo_array.sample(albedo_samp, _5129.xy, uint(rint(_5129.z)), gradient2d(_5120, _5123)).xyz * _4990[_11197]);
                    _5157 = _11199 + (orm_array.sample(orm_samp, _5129.xy, uint(rint(_5129.z)), gradient2d(_5120, _5123)).xyz * _4990[_11197]);
                    float3 _5003 = (normal_array.sample(normal_samp, _5129.xy, uint(rint(_5129.z)), gradient2d(_5120, _5123)).xyz * 2.0) - float3(1.0);
                    _5200 = _11200 + (float3((_5102 * _5003.x) + (_5104 * _5003.y), ((-_5104) * _5003.x) + (_5102 * _5003.y), _5003.z) * _4990[_11197]);
                }
                _4841 = _11200;
                _11205 = _11199;
                _11201 = _11198;
            }
            else
            {
                float3 _4880 = float3(_4246, float(_4150));
                _4841 = (normal_array.sample(normal_samp, _4880.xy, uint(rint(_4880.z)), gradient2d(_4257, _4268)).xyz * 2.0) - float3(1.0);
                _11205 = orm_array.sample(orm_samp, _4880.xy, uint(rint(_4880.z)), gradient2d(_4257, _4268)).xyz;
                _11201 = albedo_array.sample(albedo_samp, _4880.xy, uint(rint(_4880.z)), gradient2d(_4257, _4268)).xyz;
            }
            float3 _4930 = _4841;
            float2 _4932 = _4930.xy * _2738.detail.x;
            _4841.x = _4932.x;
            _4841.y = _4932.y;
            float3 _4944 = _4841;
            float2 _4946 = _4944.xy + float2(dot(_4133, _4271), _4133.y);
            _4841.x = _4946.x;
            _4841.y = _4946.y;
            _4841.z *= abs(dot(_4133, _4273));
            _11214 = _11192 + ((_2738.tints[_4150].xyz * _4048.x) * _11201);
            _11213 = _11094 + (_11205 * _4048.x);
            _11212 = _11191 + (fast::normalize(((_4271 * _4841.x) + (float3(0.0, 1.0, 0.0) * _4841.y)) + (_4273 * _4841.z)) * _4048.x);
            break;
        } while(false);
        _11094 = _11213;
        float2 _4290 = float2(_4235 * in.v_world_pos.x, -in.v_world_pos.y) * _2738.cliff_params.w;
        float2 _4300 = float2(_4235 * _4026.x, -_4026.y) * _2738.cliff_params.w;
        float2 _4310 = float2(_4235 * _4027.x, -_4027.y) * _2738.cliff_params.w;
        float3 _4312 = float3(_4235, 0.0, 0.0);
        float3 _4314 = float3(0.0, 0.0, _4235);
        float3 _11234;
        float3 _11235;
        float3 _11236;
        do
        {
            if (_4048.z < 0.00200000009499490261077880859375)
            {
                _11236 = _11214;
                _11235 = _11213;
                _11234 = _11212;
                break;
            }
            float3 _5220;
            float3 _11223;
            float3 _11227;
            if (_2738.detail.z > 0.5)
            {
                float2 _5387 = (_4290 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5389 = floor(_5387);
                float2 _5362 = fract(_5387);
                float3 _11215;
                float2 _11216;
                float2 _11217;
                float2 _11218;
                if ((_5362.x + _5362.y) < 1.0)
                {
                    _11218 = _5389 + float2(0.0, 1.0);
                    _11217 = _5389 + float2(1.0, 0.0);
                    _11216 = _5389;
                    _11215 = float3((1.0 - _5362.x) - _5362.y, _5362.x, _5362.y);
                }
                else
                {
                    _11218 = _5389 + float2(1.0, 0.0);
                    _11217 = _5389 + float2(0.0, 1.0);
                    _11216 = _5389 + float2(1.0);
                    _11215 = float3((_5362.x + _5362.y) - 1.0, 1.0 - _5362.x, 1.0 - _5362.y);
                }
                float3 _5440 = powr(fast::max(_11215, float3(9.9999997473787516355514526367188e-05)), float3(_2738.detail.z));
                float3 _5367 = _5440;
                _5367 = _5440 / float3(fast::max((_5367.x + _5367.y) + _5367.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5456 = spvUnsafeArray<float2, 3>({ _11216, _11217, _11218 });
                spvUnsafeArray<float2, 3> _5368 = _5456;
                spvUnsafeArray<float, 3> _5463 = spvUnsafeArray<float, 3>({ _5367.x, _5367.y, _5367.z });
                spvUnsafeArray<float, 3> _5369 = _5463;
                float _5465 = fast::clamp(_2738.detail.w, 0.0, 1.0);
                float3 _11220;
                float3 _11221;
                float3 _11222;
                _11222 = float3(0.0);
                _11221 = float3(0.0);
                _11220 = float3(0.0);
                float3 _5522;
                float3 _5536;
                float3 _5579;
                for (int _11219 = 0; _11219 < 3; _11222 = _5579, _11221 = _5536, _11220 = _5522, _11219++)
                {
                    float2 _5595 = fract(sin(float2(dot(_5368[_11219], float2(127.09999847412109375, 311.70001220703125)), dot(_5368[_11219], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5372 = _5595;
                    float _5479 = (_5372.x * 6.283185482025146484375) * _5465;
                    float _5481 = cos(_5479);
                    float _5483 = sin(_5479);
                    float2x2 _5491 = float2x2(float2(_5481, -_5483), float2(_5483, _5481));
                    float2 _5499 = _4300 * _5491;
                    float2 _5502 = _4310 * _5491;
                    float3 _5508 = float3((_4290 * _5491) + _5595, float(_4150));
                    _5522 = _11220 + (albedo_array.sample(albedo_samp, _5508.xy, uint(rint(_5508.z)), gradient2d(_5499, _5502)).xyz * _5369[_11219]);
                    _5536 = _11221 + (orm_array.sample(orm_samp, _5508.xy, uint(rint(_5508.z)), gradient2d(_5499, _5502)).xyz * _5369[_11219]);
                    float3 _5382 = (normal_array.sample(normal_samp, _5508.xy, uint(rint(_5508.z)), gradient2d(_5499, _5502)).xyz * 2.0) - float3(1.0);
                    _5579 = _11222 + (float3((_5481 * _5382.x) + (_5483 * _5382.y), ((-_5483) * _5382.x) + (_5481 * _5382.y), _5382.z) * _5369[_11219]);
                }
                _5220 = _11222;
                _11227 = _11221;
                _11223 = _11220;
            }
            else
            {
                float3 _5259 = float3(_4290, float(_4150));
                _5220 = (normal_array.sample(normal_samp, _5259.xy, uint(rint(_5259.z)), gradient2d(_4300, _4310)).xyz * 2.0) - float3(1.0);
                _11227 = orm_array.sample(orm_samp, _5259.xy, uint(rint(_5259.z)), gradient2d(_4300, _4310)).xyz;
                _11223 = albedo_array.sample(albedo_samp, _5259.xy, uint(rint(_5259.z)), gradient2d(_4300, _4310)).xyz;
            }
            float3 _5309 = _5220;
            float2 _5311 = _5309.xy * _2738.detail.x;
            _5220.x = _5311.x;
            _5220.y = _5311.y;
            float3 _5323 = _5220;
            float2 _5325 = _5323.xy + float2(dot(_4133, _4312), _4133.y);
            _5220.x = _5325.x;
            _5220.y = _5325.y;
            _5220.z *= abs(dot(_4133, _4314));
            _11236 = _11214 + ((_2738.tints[_4150].xyz * _4048.z) * _11223);
            _11235 = _11213 + (_11227 * _4048.z);
            _11234 = _11212 + (fast::normalize(((_4312 * _5220.x) + (float3(0.0, 1.0, 0.0) * _5220.y)) + (_4314 * _5220.z)) * _4048.z);
            break;
        } while(false);
        _11094 = _11235;
        float2 _4326 = in.v_world_pos.xz * _2738.cliff_params.w;
        float2 _4330 = _4127.xz * _2738.cliff_params.w;
        float2 _4334 = _4130.xz * _2738.cliff_params.w;
        float3 _11256;
        float3 _11257;
        float3 _11258;
        do
        {
            if (_4048.y < 0.00200000009499490261077880859375)
            {
                _11258 = _11236;
                _11257 = _11235;
                _11256 = _11234;
                break;
            }
            float3 _5599;
            float3 _11245;
            float3 _11249;
            if (_2738.detail.z > 0.5)
            {
                float2 _5766 = (_4326 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5768 = floor(_5766);
                float2 _5741 = fract(_5766);
                float3 _11237;
                float2 _11238;
                float2 _11239;
                float2 _11240;
                if ((_5741.x + _5741.y) < 1.0)
                {
                    _11240 = _5768 + float2(0.0, 1.0);
                    _11239 = _5768 + float2(1.0, 0.0);
                    _11238 = _5768;
                    _11237 = float3((1.0 - _5741.x) - _5741.y, _5741.x, _5741.y);
                }
                else
                {
                    _11240 = _5768 + float2(1.0, 0.0);
                    _11239 = _5768 + float2(0.0, 1.0);
                    _11238 = _5768 + float2(1.0);
                    _11237 = float3((_5741.x + _5741.y) - 1.0, 1.0 - _5741.x, 1.0 - _5741.y);
                }
                float3 _5819 = powr(fast::max(_11237, float3(9.9999997473787516355514526367188e-05)), float3(_2738.detail.z));
                float3 _5746 = _5819;
                _5746 = _5819 / float3(fast::max((_5746.x + _5746.y) + _5746.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5835 = spvUnsafeArray<float2, 3>({ _11238, _11239, _11240 });
                spvUnsafeArray<float2, 3> _5747 = _5835;
                spvUnsafeArray<float, 3> _5842 = spvUnsafeArray<float, 3>({ _5746.x, _5746.y, _5746.z });
                spvUnsafeArray<float, 3> _5748 = _5842;
                float _5844 = fast::clamp(_2738.detail.w, 0.0, 1.0);
                float3 _11242;
                float3 _11243;
                float3 _11244;
                _11244 = float3(0.0);
                _11243 = float3(0.0);
                _11242 = float3(0.0);
                float3 _5901;
                float3 _5915;
                float3 _5958;
                for (int _11241 = 0; _11241 < 3; _11244 = _5958, _11243 = _5915, _11242 = _5901, _11241++)
                {
                    float2 _5974 = fract(sin(float2(dot(_5747[_11241], float2(127.09999847412109375, 311.70001220703125)), dot(_5747[_11241], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5751 = _5974;
                    float _5858 = (_5751.x * 6.283185482025146484375) * _5844;
                    float _5860 = cos(_5858);
                    float _5862 = sin(_5858);
                    float2x2 _5870 = float2x2(float2(_5860, -_5862), float2(_5862, _5860));
                    float2 _5878 = _4330 * _5870;
                    float2 _5881 = _4334 * _5870;
                    float3 _5887 = float3((_4326 * _5870) + _5974, float(_4150));
                    _5901 = _11242 + (albedo_array.sample(albedo_samp, _5887.xy, uint(rint(_5887.z)), gradient2d(_5878, _5881)).xyz * _5748[_11241]);
                    _5915 = _11243 + (orm_array.sample(orm_samp, _5887.xy, uint(rint(_5887.z)), gradient2d(_5878, _5881)).xyz * _5748[_11241]);
                    float3 _5761 = (normal_array.sample(normal_samp, _5887.xy, uint(rint(_5887.z)), gradient2d(_5878, _5881)).xyz * 2.0) - float3(1.0);
                    _5958 = _11244 + (float3((_5860 * _5761.x) + (_5862 * _5761.y), ((-_5862) * _5761.x) + (_5860 * _5761.y), _5761.z) * _5748[_11241]);
                }
                _5599 = _11244;
                _11249 = _11243;
                _11245 = _11242;
            }
            else
            {
                float3 _5638 = float3(_4326, float(_4150));
                _5599 = (normal_array.sample(normal_samp, _5638.xy, uint(rint(_5638.z)), gradient2d(_4330, _4334)).xyz * 2.0) - float3(1.0);
                _11249 = orm_array.sample(orm_samp, _5638.xy, uint(rint(_5638.z)), gradient2d(_4330, _4334)).xyz;
                _11245 = albedo_array.sample(albedo_samp, _5638.xy, uint(rint(_5638.z)), gradient2d(_4330, _4334)).xyz;
            }
            float3 _5688 = _5599;
            float2 _5690 = _5688.xy * _2738.detail.x;
            _5599.x = _5690.x;
            _5599.y = _5690.y;
            float3 _5702 = _5599;
            float2 _5704 = _5702.xy + float2(_4133.x, dot(_4133, float3(0.0, 0.0, -1.0)));
            _5599.x = _5704.x;
            _5599.y = _5704.y;
            _5599.z *= abs(_4133.y);
            _11258 = _11236 + ((_2738.tints[_4150].xyz * _4048.y) * _11245);
            _11257 = _11235 + (_11249 * _4048.y);
            _11256 = _11234 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _5599.x) + (float3(0.0, 0.0, -1.0) * _5599.y)) + (float3(0.0, 1.0, 0.0) * _5599.z)) * _4048.y);
            break;
        } while(false);
        _11094 = _11257;
        _11260 = _11258;
        _11259 = _11256;
    }
    else
    {
        _11260 = _11192;
        _11259 = _11191;
    }
    float3 _4345 = fast::normalize(_11259);
    float _4352 = fast::clamp(_11094.z, 0.0, 1.0);
    float _11261;
    float _11262;
    float3 _11263;
    if (_2738.wet_params.w > 0.5)
    {
        float _4365 = smoothstep(0.0, fast::max(_2738.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _2738.wet_params.x);
        float _4366 = 1.0 - _4365;
        _11263 = _11260 * mix(1.0, 0.680000007152557373046875, _4366);
        _11262 = _4365;
        _11261 = _11094.y * mix(1.0, _2738.wet_params.z, _4366);
    }
    else
    {
        _11263 = _11260;
        _11262 = 1.0;
        _11261 = _11094.y;
    }
    float _4381 = fast::clamp(_11261, 0.04500000178813934326171875, 1.0);
    float _11309;
    float3 _11310;
    float _11311;
    float3 _11315;
    if (any(_320.weather.xyz > float3(0.0)) && (_11262 > 0.0))
    {
        float4 _4404 = float4(_2738.tints[0].w, _2738.tints[1].w, _2738.tints[2].w, _2738.tints[3].w);
        float4 _4091 = _4404;
        float3 _4094 = _4133;
        float _6003 = fast::max(_320.weather.x, 0.85000002384185791015625 * _320.weather.y) * _11262;
        float3 _11282;
        float _11289;
        float3 _11299;
        if ((_6003 > 0.0) && (_4094.y > 0.0))
        {
            float _6026 = (((_6003 * smoothstep(0.0, 0.64999997615814208984375, _4094.y)) * fast::clamp(dot(_4177, _4404) + (_4163 * _4091[min(_4150, 3)]), 0.0, 1.0)) * (1.0 - _4352)) * fast::clamp((_4381 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _6035 = mix(_4381, 0.119999997317790985107421875, 0.7799999713897705078125 * _6026);
            float _11290;
            float3 _11300;
            if (((_4094.y > 0.85000002384185791015625) && (_6003 > 0.449999988079071044921875)) && (_4352 < 1.0))
            {
                float2 _6048 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _6194 = floor(_6048);
                float2 _6196 = fract(_6048);
                float2 _6182 = (_6196 * _6196) * (float2(3.0) - (_6196 * 2.0));
                float3 _6235 = fract(_6194.xyx * 0.103100001811981201171875);
                float3 _6229 = _6235 + float3(dot(_6235, _6235.yzx + float3(33.3300018310546875)));
                float3 _6260 = fract((_6194 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6254 = _6260 + float3(dot(_6260, _6260.yzx + float3(33.3300018310546875)));
                float3 _6285 = fract((_6194 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6279 = _6285 + float3(dot(_6285, _6285.yzx + float3(33.3300018310546875)));
                float3 _6310 = fract((_6194 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6304 = _6310 + float3(dot(_6310, _6310.yzx + float3(33.3300018310546875)));
                float2 _6055 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _6343 = floor(_6055);
                float2 _6345 = fract(_6055);
                float2 _6331 = (_6345 * _6345) * (float2(3.0) - (_6345 * 2.0));
                float3 _6384 = fract(_6343.xyx * 0.103100001811981201171875);
                float3 _6378 = _6384 + float3(dot(_6384, _6384.yzx + float3(33.3300018310546875)));
                float3 _6409 = fract((_6343 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6403 = _6409 + float3(dot(_6409, _6409.yzx + float3(33.3300018310546875)));
                float3 _6434 = fract((_6343 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6428 = _6434 + float3(dot(_6434, _6434.yzx + float3(33.3300018310546875)));
                float3 _6459 = fract((_6343 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6453 = _6459 + float3(dot(_6459, _6459.yzx + float3(33.3300018310546875)));
                float _6058 = (0.7200000286102294921875 * mix(mix(fract((_6229.x + _6229.y) * _6229.z), fract((_6254.x + _6254.y) * _6254.z), _6182.x), mix(fract((_6279.x + _6279.y) * _6279.z), fract((_6304.x + _6304.y) * _6304.z), _6182.x), _6182.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6378.x + _6378.y) * _6378.z), fract((_6403.x + _6403.y) * _6403.z), _6331.x), mix(fract((_6428.x + _6428.y) * _6428.z), fract((_6453.x + _6453.y) * _6453.z), _6331.x), _6331.y));
                float _6073 = ((1.0 - _4352) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _4094.y)) * smoothstep(_6058, _6058 + 0.12999999523162841796875, (_6003 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _11291;
                float3 _11301;
                if (_6073 > 0.0)
                {
                    float2 _11269;
                    do
                    {
                        float _6505 = _320.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_4127), length(_4130))));
                        if (_6505 <= 0.0)
                        {
                            _11269 = float2(0.0);
                            break;
                        }
                        float2 _6514 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _6483 = fast::clamp(float4(_320.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _6652 = fract(floor(_6514).xyx * 0.103100001811981201171875);
                        float3 _6646 = _6652 + float3(dot(_6652, _6652.yzx + float3(33.3300018310546875)));
                        float _6670 = fract((_6646.x + _6646.y) * _6646.z);
                        float2 _6609 = (fract(_6514) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6670) - float2(0.5)) * 0.180000007152557373046875);
                        float _6611 = length(_6609);
                        float _6615 = fract((_320.sun_color.w * 1.5499999523162841796875) + _6670);
                        float _6619 = _6611 - (0.310000002384185791015625 * _6615);
                        float _6624 = fast::clamp(1.0 - (abs(_6619) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _6645 = _6609 * (((_6483.x * (((smoothstep(0.0, 0.07999999821186065673828125, _6615) * (1.0 - _6615)) * _6624) * _6624)) * sin(_6619 * 84.0)) / fast::max(_6611, 0.001000000047497451305389404296875));
                        float2 _11266;
                        if (_6483.y > 0.0)
                        {
                            float2 _6534 = (_6514 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _6741 = fract(floor(_6534).xyx * 0.103100001811981201171875);
                            float3 _6735 = _6741 + float3(dot(_6741, _6741.yzx + float3(33.3300018310546875)));
                            float _6759 = fract((_6735.x + _6735.y) * _6735.z);
                            float2 _6698 = (fract(_6534) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6759) - float2(0.5)) * 0.180000007152557373046875);
                            float _6700 = length(_6698);
                            float _6704 = fract(((_320.sun_color.w * 1.4414999485015869140625) + 0.25) + _6759);
                            float _6708 = _6700 - (0.310000002384185791015625 * _6704);
                            float _6713 = fast::clamp(1.0 - (abs(_6708) * 10.5263156890869140625), 0.0, 1.0);
                            _11266 = _6645 + (_6698 * (((_6483.y * (((smoothstep(0.0, 0.07999999821186065673828125, _6704) * (1.0 - _6704)) * _6713) * _6713)) * sin(_6708 * 84.0)) / fast::max(_6700, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11266 = _6645;
                        }
                        float2 _11267;
                        if (_6483.z > 0.0)
                        {
                            float2 _6550 = (_6514 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _6830 = fract(floor(_6550).xyx * 0.103100001811981201171875);
                            float3 _6824 = _6830 + float3(dot(_6830, _6830.yzx + float3(33.3300018310546875)));
                            float _6848 = fract((_6824.x + _6824.y) * _6824.z);
                            float2 _6787 = (fract(_6550) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6848) - float2(0.5)) * 0.180000007152557373046875);
                            float _6789 = length(_6787);
                            float _6793 = fract(((_320.sun_color.w * 1.65850007534027099609375) + 0.5) + _6848);
                            float _6797 = _6789 - (0.310000002384185791015625 * _6793);
                            float _6802 = fast::clamp(1.0 - (abs(_6797) * 10.5263156890869140625), 0.0, 1.0);
                            _11267 = _11266 + (_6787 * (((_6483.z * (((smoothstep(0.0, 0.07999999821186065673828125, _6793) * (1.0 - _6793)) * _6802) * _6802)) * sin(_6797 * 84.0)) / fast::max(_6789, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11267 = _11266;
                        }
                        float2 _11268;
                        if (_6483.w > 0.0)
                        {
                            float2 _6566 = (_6514 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _6919 = fract(floor(_6566).xyx * 0.103100001811981201171875);
                            float3 _6913 = _6919 + float3(dot(_6919, _6919.yzx + float3(33.3300018310546875)));
                            float _6937 = fract((_6913.x + _6913.y) * _6913.z);
                            float2 _6876 = (fract(_6566) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6937) - float2(0.5)) * 0.180000007152557373046875);
                            float _6878 = length(_6876);
                            float _6882 = fract(((_320.sun_color.w * 1.3329999446868896484375) + 0.75) + _6937);
                            float _6886 = _6878 - (0.310000002384185791015625 * _6882);
                            float _6891 = fast::clamp(1.0 - (abs(_6886) * 10.5263156890869140625), 0.0, 1.0);
                            _11268 = _11267 + (_6876 * (((_6483.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6882) * (1.0 - _6882)) * _6891) * _6891)) * sin(_6886 * 84.0)) / fast::max(_6878, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11268 = _11267;
                        }
                        _11269 = _11268 * (0.3400000035762786865234375 * _6505);
                        break;
                    } while(false);
                    float2 _5983 = _11269;
                    _11301 = fast::normalize(mix(_4345, fast::normalize(float3(_5983.x, 1.0, _5983.y)), float3(_6073)));
                    _11291 = mix(_6035, 0.064999997615814208984375 + (0.07500000298023223876953125 * _320.weather.y), _6073);
                }
                else
                {
                    _11301 = _4345;
                    _11291 = _6035;
                }
                _11300 = _11301;
                _11290 = _11291;
            }
            else
            {
                _11300 = _4345;
                _11290 = _6035;
            }
            _11299 = _11300;
            _11289 = _11290;
            _11282 = _11263 * (1.0 - (0.800000011920928955078125 * _6026));
        }
        else
        {
            _11299 = _4345;
            _11289 = _4381;
            _11282 = _11263;
        }
        float3 _11305;
        float _11306;
        float _11307;
        float3 _11308;
        if ((_320.weather.z > 0.0) && (_4094.y >= 0.0))
        {
            float2 _6122 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _6124 = _6122 * 1.60000002384185791015625;
            float2 _6952 = floor(_6124);
            float2 _6954 = fract(_6124);
            float2 _6940 = (_6954 * _6954) * (float2(3.0) - (_6954 * 2.0));
            float3 _6993 = fract(_6952.xyx * 0.103100001811981201171875);
            float3 _6987 = _6993 + float3(dot(_6993, _6993.yzx + float3(33.3300018310546875)));
            float3 _7018 = fract((_6952 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7012 = _7018 + float3(dot(_7018, _7018.yzx + float3(33.3300018310546875)));
            float3 _7043 = fract((_6952 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7037 = _7043 + float3(dot(_7043, _7043.yzx + float3(33.3300018310546875)));
            float3 _7068 = fract((_6952 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7062 = _7068 + float3(dot(_7068, _7068.yzx + float3(33.3300018310546875)));
            float2 _6128 = _6122 * 7.5;
            float2 _7101 = floor(_6128);
            float2 _7103 = fract(_6128);
            float2 _7089 = (_7103 * _7103) * (float2(3.0) - (_7103 * 2.0));
            float3 _7142 = fract(_7101.xyx * 0.103100001811981201171875);
            float3 _7136 = _7142 + float3(dot(_7142, _7142.yzx + float3(33.3300018310546875)));
            float3 _7167 = fract((_7101 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7161 = _7167 + float3(dot(_7167, _7167.yzx + float3(33.3300018310546875)));
            float3 _7192 = fract((_7101 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7186 = _7192 + float3(dot(_7192, _7192.yzx + float3(33.3300018310546875)));
            float3 _7217 = fract((_7101 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7211 = _7217 + float3(dot(_7217, _7217.yzx + float3(33.3300018310546875)));
            float _6136 = ((0.7200000286102294921875 * mix(mix(fract((_6987.x + _6987.y) * _6987.z), fract((_7012.x + _7012.y) * _7012.z), _6940.x), mix(fract((_7037.x + _7037.y) * _7037.z), fract((_7062.x + _7062.y) * _7062.z), _6940.x), _6940.y)) + (0.2800000011920928955078125 * mix(mix(fract((_7136.x + _7136.y) * _7136.z), fract((_7161.x + _7161.y) * _7161.z), _7089.x), mix(fract((_7186.x + _7186.y) * _7186.z), fract((_7211.x + _7211.y) * _7211.z), _7089.x), _7089.y))) - 0.5;
            float _6138 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _320.weather.z) + (_6136 * 0.2700000107288360595703125);
            float _6153 = (smoothstep(_6138 - 0.10999999940395355224609375, _6138 + 0.10999999940395355224609375, dot(_4133, fast::normalize(float3(_320.hemi_sky.w, 1.0, _320.hemi_ground.w)))) * fast::clamp(_320.weather.z * 4.0, 0.0, 1.0)) * _11262;
            _11308 = fast::normalize(mix(_11299, _4133, float3(0.699999988079071044921875 * _6153)));
            _11307 = _4352 * (1.0 - _6153);
            _11306 = mix(_11289, 0.4600000083446502685546875, _6153);
            _11305 = mix(_11282, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_6153));
        }
        else
        {
            _11308 = _11299;
            _11307 = _4352;
            _11306 = _11289;
            _11305 = _11282;
        }
        _11315 = _11308;
        _11311 = _11306;
        _11310 = _11305;
        _11309 = _11307;
    }
    else
    {
        _11315 = _4345;
        _11311 = _4381;
        _11310 = _11263;
        _11309 = _4352;
    }
    float3 _4103 = _4133;
    float3 _11312;
    float _11313;
    do
    {
        if ((_320.art_moss_amount.w <= 0.0) || (_11309 >= 1.0))
        {
            _11313 = _11311;
            _11312 = _11310;
            break;
        }
        float _7255 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _4103.y);
        if (_7255 <= 0.0)
        {
            _11313 = _11311;
            _11312 = _11310;
            break;
        }
        float2 _7267 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
        float2 _7309 = floor(_7267);
        float2 _7311 = fract(_7267);
        float2 _7297 = (_7311 * _7311) * (float2(3.0) - (_7311 * 2.0));
        float3 _7350 = fract(_7309.xyx * 0.103100001811981201171875);
        float3 _7344 = _7350 + float3(dot(_7350, _7350.yzx + float3(33.3300018310546875)));
        float3 _7375 = fract((_7309 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
        float3 _7369 = _7375 + float3(dot(_7375, _7375.yzx + float3(33.3300018310546875)));
        float3 _7400 = fract((_7309 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
        float3 _7394 = _7400 + float3(dot(_7400, _7400.yzx + float3(33.3300018310546875)));
        float3 _7425 = fract((_7309 + float2(1.0)).xyx * 0.103100001811981201171875);
        float3 _7419 = _7425 + float3(dot(_7425, _7425.yzx + float3(33.3300018310546875)));
        float _7280 = fast::clamp(((_320.art_moss_amount.w * _7255) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_7344.x + _7344.y) * _7344.z), fract((_7369.x + _7369.y) * _7369.z), _7297.x), mix(fract((_7394.x + _7394.y) * _7394.z), fract((_7419.x + _7419.y) * _7419.z), _7297.x), _7297.y)))) * (1.0 - fast::clamp(_11309, 0.0, 1.0)), 0.0, 1.0);
        _11313 = mix(_11311, fast::max(_11311, 0.7799999713897705078125), _7280);
        _11312 = mix(_11310, _320.art_moss_amount.xyz, float3(_7280 * 0.7200000286102294921875));
        break;
    } while(false);
    float4 _7791;
    float _4447 = mix(1.0, fast::clamp(_11094.x, 0.0, 1.0), fast::clamp(_2738.detail.y, 0.0, 1.0));
    float3 _4113 = _11312;
    do
    {
        int _7532 = int(_2738.style_art.x);
        float3 _11317;
        do
        {
            if (_7532 == 9)
            {
                float3 _7807 = cross(_4127, _4130);
                float3 _7837 = _7807 * rsqrt(fast::max(dot(_7807, _7807), 1.000000016862383526387164645044e-16));
                _11317 = select(_7837, -_7837, bool3(dot(_7837, _4133) < 0.0));
                break;
            }
            float3 _7825 = mix(_4133, _11315, float3((_7532 == 8) ? 0.3400000035762786865234375 : 0.12999999523162841796875));
            _11317 = _7825 * rsqrt(fast::max(dot(_7825, _7825), 1.000000016862383526387164645044e-16));
            break;
        } while(false);
        float3 _7543 = _320.camera_pos.xyz - in.v_world_pos;
        float3 _7554 = select(_7543 * rsqrt(fast::max(dot(_7543, _7543), 1.000000016862383526387164645044e-16)), -_335.forward_falloff.xyz, bool3(_2738.style_art.w > 0.5));
        float _11380;
        if ((_320.flags & 4u) != 0u)
        {
            _11380 = _4447 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _320.inv_screen), level(0.0)).w, fast::clamp(_320.ao_strength, 0.0, 1.0));
        }
        else
        {
            _11380 = _4447;
        }
        float _8082 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _11369;
        do
        {
            float _8126 = dot(in.v_world_pos - _320.camera_pos.xyz, _335.forward_falloff.xyz);
            if (_8126 >= _335.splits.w)
            {
                _11369 = 1.0;
                break;
            }
            int _8147 = (_8126 > _335.splits.z) ? 3 : ((_8126 > _335.splits.y) ? 2 : int(_8126 > _335.splits.x));
            float4x4 _8098 = transpose(_335.cascade_vp[_8147]);
            float _11337;
            do
            {
                float _8244 = (_8147 < 0) ? _320.shadow_texel_bias.z : _320.shadow_texel_bias.x;
                float _11319;
                if (_8147 < 0)
                {
                    float _8256 = fast::max(_320.lamp_dir_outer[_320.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _11319 = (((fast::max(0.0, (_335.cascade_vp[_8147] * float4(in.v_world_pos, 1.0)).w) * _8244) * 2.0) * sqrt(fast::clamp(1.0 - (_8256 * _8256), 0.0, 1.0))) / _8256;
                }
                else
                {
                    _11319 = _335.world_texel[max(0, _8147)];
                }
                float4 _8303 = _335.cascade_vp[_8147] * float4(in.v_world_pos + (_4133 * ((_11319 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4133, _320.sun_dir_and_intensity.xyz) * dot(_4133, _320.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _8206 = _8303;
                if (_8206.w <= 0.0)
                {
                    _11337 = 1.0;
                    break;
                }
                float3 _8314 = _8303.xyz / float3(_8206.w);
                float3 _8207 = _8314;
                float2 _8319 = (_8314.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_8319 < float2(0.0)) || any(_8319 > float2(1.0))) || (_8207.z < 0.0)) || (_8207.z > 1.0))
                {
                    _11337 = 1.0;
                    break;
                }
                float4 _8343 = _335.cascade_vp[_8147] * float4(_4127, 0.0);
                float4 _8209 = _8343;
                float4 _8350 = _335.cascade_vp[_8147] * float4(_4130, 0.0);
                float4 _8210 = _8350;
                float3 _8211 = (_8343.xyz - (_8314 * _8209.w)) * float3(0.5, -0.5, 1.0);
                float3 _8212 = (_8350.xyz - (_8314 * _8210.w)) * float3(0.5, -0.5, 1.0);
                float _8377 = (_8211.x * _8212.y) - (_8211.y * _8212.x);
                float2 _8409 = select(fast::clamp(float2((_8211.z * _8212.y) - (_8211.y * _8212.z), (_8211.x * _8212.z) - (_8211.z * _8212.x)) / float2(_8377), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8377) < 9.9999999600419720025001879548654e-13));
                float _8426 = (_8207.z - ((_8147 < 0) ? _320.shadow_texel_bias.w : _320.shadow_texel_bias.y)) - dot(abs(_8409), float2(_8244) * 0.550000011920928955078125);
                float _11326;
                if ((_335.up_pcss.w > 0.0) && (_8147 <= 0))
                {
                    float _11321;
                    float _11322;
                    _11322 = 0.0;
                    _11321 = 0.0;
                    float _11522;
                    float _11523;
                    for (int _11320 = 0; _11320 < 16; _11322 = _11523, _11321 = _11522, _11320++)
                    {
                        float _8555 = (float(_11320) * 2.3999631404876708984375) + _8082;
                        float2 _8444 = (float2(cos(_8555), sin(_8555)) * sqrt((float(_11320) + 0.5) * 0.0625)) * (6.0 * _8244);
                        float2 _8447 = _8319 + _8444;
                        float _11332;
                        do
                        {
                            if (_8147 < 0)
                            {
                                _11332 = spot_depth.sample(spot_samp, _8447, level(0.0)).x;
                                break;
                            }
                            float3 _8590 = float3(_8447, float(_8147));
                            _11332 = sun_depth.sample(sun_samp, _8590.xy, uint(rint(_8590.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_11332 < (_8426 + dot(_8409, _8444)))
                        {
                            _11523 = _11322 + ((_8147 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11332 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _320.lamp_pos_radius[min(5u, _320.shadow_lamp)].w)))))) : _11332);
                            _11522 = _11321 + 1.0;
                        }
                        else
                        {
                            _11523 = _11322;
                            _11522 = _11321;
                        }
                    }
                    float _11327;
                    if (_11321 > 0.0)
                    {
                        float _8489 = _11322 / _11321;
                        _11327 = fast::clamp(0.800000011920928955078125 + (((_8147 < 0) ? ((_8206.w - _8489) / fast::max(_8489, 0.1500000059604644775390625)) : ((_8207.z - _8489) / length(_8098[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _11327 = 1.7000000476837158203125;
                    }
                    _11326 = _11327;
                }
                else
                {
                    _11326 = 1.7000000476837158203125;
                }
                float _11324;
                _11324 = 0.0;
                float _8539;
                for (int _11323 = 0; _11323 < 16; _11324 = _8539, _11323++)
                {
                    float _8602 = (float(_11323) * 2.3999631404876708984375) + _8082;
                    float2 _8526 = (float2(cos(_8602), sin(_8602)) * sqrt((float(_11323) + 0.5) * 0.0625)) * (_8244 * _11326);
                    float2 _8534 = _8319 + _8526;
                    float _11329;
                    do
                    {
                        if (_8147 < 0)
                        {
                            _11329 = spot_depth.sample(spot_samp, _8534, level(0.0)).x;
                            break;
                        }
                        float3 _8637 = float3(_8534, float(_8147));
                        _11329 = sun_depth.sample(sun_samp, _8637.xy, uint(rint(_8637.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _8539 = _11324 + step(_8426 + dot(_8409, _8526), _11329);
                }
                _11337 = _11324 * 0.0625;
                break;
            } while(false);
            float _8170 = smoothstep(_335.splits[_8147] * 0.89999997615814208984375, _335.splits[_8147], _8126);
            float _11368;
            if (_8170 > 0.0)
            {
                float _11367;
                if (_8147 < 3)
                {
                    int _8178 = _8147 + 1;
                    int _8180 = _8147 + 1;
                    float4x4 _8108 = transpose(_335.cascade_vp[_8180]);
                    float _11356;
                    do
                    {
                        float _8687 = (_8178 < 0) ? _320.shadow_texel_bias.z : _320.shadow_texel_bias.x;
                        float _11338;
                        if (_8178 < 0)
                        {
                            float _8699 = fast::max(_320.lamp_dir_outer[_320.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _11338 = (((fast::max(0.0, (_335.cascade_vp[_8180] * float4(in.v_world_pos, 1.0)).w) * _8687) * 2.0) * sqrt(fast::clamp(1.0 - (_8699 * _8699), 0.0, 1.0))) / _8699;
                        }
                        else
                        {
                            _11338 = _335.world_texel[max(0, _8178)];
                        }
                        float4 _8746 = _335.cascade_vp[_8180] * float4(in.v_world_pos + (_4133 * ((_11338 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4133, _320.sun_dir_and_intensity.xyz) * dot(_4133, _320.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _8649 = _8746;
                        if (_8649.w <= 0.0)
                        {
                            _11356 = 1.0;
                            break;
                        }
                        float3 _8757 = _8746.xyz / float3(_8649.w);
                        float3 _8650 = _8757;
                        float2 _8762 = (_8757.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_8762 < float2(0.0)) || any(_8762 > float2(1.0))) || (_8650.z < 0.0)) || (_8650.z > 1.0))
                        {
                            _11356 = 1.0;
                            break;
                        }
                        float4 _8786 = _335.cascade_vp[_8180] * float4(_4127, 0.0);
                        float4 _8652 = _8786;
                        float4 _8793 = _335.cascade_vp[_8180] * float4(_4130, 0.0);
                        float4 _8653 = _8793;
                        float3 _8654 = (_8786.xyz - (_8757 * _8652.w)) * float3(0.5, -0.5, 1.0);
                        float3 _8655 = (_8793.xyz - (_8757 * _8653.w)) * float3(0.5, -0.5, 1.0);
                        float _8820 = (_8654.x * _8655.y) - (_8654.y * _8655.x);
                        float2 _8852 = select(fast::clamp(float2((_8654.z * _8655.y) - (_8654.y * _8655.z), (_8654.x * _8655.z) - (_8654.z * _8655.x)) / float2(_8820), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8820) < 9.9999999600419720025001879548654e-13));
                        float _8869 = (_8650.z - ((_8178 < 0) ? _320.shadow_texel_bias.w : _320.shadow_texel_bias.y)) - dot(abs(_8852), float2(_8687) * 0.550000011920928955078125);
                        float _11345;
                        if ((_335.up_pcss.w > 0.0) && (_8178 <= 0))
                        {
                            float _11340;
                            float _11341;
                            _11341 = 0.0;
                            _11340 = 0.0;
                            float _11527;
                            float _11528;
                            for (int _11339 = 0; _11339 < 16; _11341 = _11528, _11340 = _11527, _11339++)
                            {
                                float _8998 = (float(_11339) * 2.3999631404876708984375) + _8082;
                                float2 _8887 = (float2(cos(_8998), sin(_8998)) * sqrt((float(_11339) + 0.5) * 0.0625)) * (6.0 * _8687);
                                float2 _8890 = _8762 + _8887;
                                float _11351;
                                do
                                {
                                    if (_8178 < 0)
                                    {
                                        _11351 = spot_depth.sample(spot_samp, _8890, level(0.0)).x;
                                        break;
                                    }
                                    float3 _9033 = float3(_8890, float(_8178));
                                    _11351 = sun_depth.sample(sun_samp, _9033.xy, uint(rint(_9033.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_11351 < (_8869 + dot(_8852, _8887)))
                                {
                                    _11528 = _11341 + ((_8178 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11351 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _320.lamp_pos_radius[min(5u, _320.shadow_lamp)].w)))))) : _11351);
                                    _11527 = _11340 + 1.0;
                                }
                                else
                                {
                                    _11528 = _11341;
                                    _11527 = _11340;
                                }
                            }
                            float _11346;
                            if (_11340 > 0.0)
                            {
                                float _8932 = _11341 / _11340;
                                _11346 = fast::clamp(0.800000011920928955078125 + (((_8178 < 0) ? ((_8649.w - _8932) / fast::max(_8932, 0.1500000059604644775390625)) : ((_8650.z - _8932) / length(_8108[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11346 = 1.7000000476837158203125;
                            }
                            _11345 = _11346;
                        }
                        else
                        {
                            _11345 = 1.7000000476837158203125;
                        }
                        float _11343;
                        _11343 = 0.0;
                        float _8982;
                        for (int _11342 = 0; _11342 < 16; _11343 = _8982, _11342++)
                        {
                            float _9045 = (float(_11342) * 2.3999631404876708984375) + _8082;
                            float2 _8969 = (float2(cos(_9045), sin(_9045)) * sqrt((float(_11342) + 0.5) * 0.0625)) * (_8687 * _11345);
                            float2 _8977 = _8762 + _8969;
                            float _11348;
                            do
                            {
                                if (_8178 < 0)
                                {
                                    _11348 = spot_depth.sample(spot_samp, _8977, level(0.0)).x;
                                    break;
                                }
                                float3 _9080 = float3(_8977, float(_8178));
                                _11348 = sun_depth.sample(sun_samp, _9080.xy, uint(rint(_9080.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _8982 = _11343 + step(_8869 + dot(_8852, _8969), _11348);
                        }
                        _11356 = _11343 * 0.0625;
                        break;
                    } while(false);
                    _11367 = _11356;
                }
                else
                {
                    _11367 = 1.0;
                }
                _11368 = mix(_11337, _11367, _8170);
            }
            else
            {
                _11368 = _11337;
            }
            _11369 = _11368;
            break;
        } while(false);
        float _7607 = ((_320.flags & 2u) != 0u) ? _11369 : 1.0;
        float _11407;
        if ((_320.flags & 32u) != 0u)
        {
            _11407 = _7607 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _320.inv_screen), level(0.0)).x;
        }
        else
        {
            _11407 = _7607;
        }
        float3 _11416;
        if ((_320.flags & 8u) != 0u)
        {
            float3 _11417;
            _11417 = float3(0.0);
            float3 _7666;
            for (uint _11370 = 0u; _11370 < min(6u, _320.lamp_count); _11417 = _7666, _11370++)
            {
                float3 _9108 = _320.lamp_pos_radius[_11370].xyz - in.v_world_pos;
                float _9112 = fast::max(dot(_9108, _9108), 9.9999999747524270787835121154785e-07);
                float3 _9116 = _9108 * rsqrt(_9112);
                float _9125 = _9112 / fast::max(_320.lamp_pos_radius[_11370].w * _320.lamp_pos_radius[_11370].w, 9.9999999747524270787835121154785e-07);
                float _9130 = fast::clamp(1.0 - (_9125 * _9125), 0.0, 1.0);
                float _9136 = (_9130 * _9130) / fast::max(_9112, 0.00999999977648258209228515625);
                float _11469;
                if (_320.lamp_inner_spot[_11370].y > 0.5)
                {
                    float _9162 = _9136 * smoothstep(_320.lamp_dir_outer[_11370].w, fast::max(_320.lamp_dir_outer[_11370].w + 9.9999997473787516355514526367188e-06, _320.lamp_inner_spot[_11370].x), dot(-_9116, _320.lamp_dir_outer[_11370].xyz));
                    float _11470;
                    if (_11370 == _320.shadow_lamp)
                    {
                        float _11459;
                        do
                        {
                            float _9239 = fast::max(_320.lamp_dir_outer[_320.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _9286 = _320.spot_light_vp * float4(in.v_world_pos + (_4133 * ((((((fast::max(0.0, (_320.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _320.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_9239 * _9239), 0.0, 1.0))) / _9239) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4133, _9116) * dot(_4133, _9116)), 0.0, 1.0)))), 1.0);
                            float4 _9189 = _9286;
                            if (_9189.w <= 0.0)
                            {
                                _11459 = 1.0;
                                break;
                            }
                            float3 _9297 = _9286.xyz / float3(_9189.w);
                            float3 _9190 = _9297;
                            float2 _9302 = (_9297.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_9302 < float2(0.0)) || any(_9302 > float2(1.0))) || (_9190.z < 0.0)) || (_9190.z > 1.0))
                            {
                                _11459 = 1.0;
                                break;
                            }
                            float4 _9326 = _320.spot_light_vp * float4(_4127, 0.0);
                            float4 _9192 = _9326;
                            float4 _9333 = _320.spot_light_vp * float4(_4130, 0.0);
                            float4 _9193 = _9333;
                            float3 _9194 = (_9326.xyz - (_9297 * _9192.w)) * float3(0.5, -0.5, 1.0);
                            float3 _9195 = (_9333.xyz - (_9297 * _9193.w)) * float3(0.5, -0.5, 1.0);
                            float _9360 = (_9194.x * _9195.y) - (_9194.y * _9195.x);
                            float2 _9392 = select(fast::clamp(float2((_9194.z * _9195.y) - (_9194.y * _9195.z), (_9194.x * _9195.z) - (_9194.z * _9195.x)) / float2(_9360), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_9360) < 9.9999999600419720025001879548654e-13));
                            float _9409 = (_9190.z - _320.shadow_texel_bias.w) - dot(abs(_9392), float2(_320.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _11448;
                            if (_335.up_pcss.w > 0.0)
                            {
                                float _11443;
                                float _11444;
                                _11444 = 0.0;
                                _11443 = 0.0;
                                float _11554;
                                float _11555;
                                for (int _11442 = 0; _11442 < 16; _11444 = _11555, _11443 = _11554, _11442++)
                                {
                                    float _9563;
                                    float _9538 = (float(_11442) * 2.3999631404876708984375) + _8082;
                                    float2 _9427 = (float2(cos(_9538), sin(_9538)) * sqrt((float(_11442) + 0.5) * 0.0625)) * (6.0 * _320.shadow_texel_bias.z);
                                    do
                                    {
                                        _9563 = spot_depth.sample(spot_samp, (_9302 + _9427), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_9563 < (_9409 + dot(_9392, _9427)))
                                    {
                                        _11555 = _11444 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9563 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _320.lamp_pos_radius[min(5u, _320.shadow_lamp)].w))))));
                                        _11554 = _11443 + 1.0;
                                    }
                                    else
                                    {
                                        _11555 = _11444;
                                        _11554 = _11443;
                                    }
                                }
                                float _11449;
                                if (_11443 > 0.0)
                                {
                                    float _9472 = _11444 / _11443;
                                    _11449 = fast::clamp(0.800000011920928955078125 + (((_9189.w - _9472) / fast::max(_9472, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _11449 = 1.7000000476837158203125;
                                }
                                _11448 = _11449;
                            }
                            else
                            {
                                _11448 = 1.7000000476837158203125;
                            }
                            float _11446;
                            _11446 = 0.0;
                            float _9522;
                            for (int _11445 = 0; _11445 < 16; _11446 = _9522, _11445++)
                            {
                                float _9610;
                                float _9585 = (float(_11445) * 2.3999631404876708984375) + _8082;
                                float2 _9509 = (float2(cos(_9585), sin(_9585)) * sqrt((float(_11445) + 0.5) * 0.0625)) * (_320.shadow_texel_bias.z * _11448);
                                do
                                {
                                    _9610 = spot_depth.sample(spot_samp, (_9302 + _9509), level(0.0)).x;
                                    break;
                                } while(false);
                                _9522 = _11446 + step(_9409 + dot(_9392, _9509), _9610);
                            }
                            _11459 = _11446 * 0.0625;
                            break;
                        } while(false);
                        _11470 = _9162 * _11459;
                    }
                    else
                    {
                        _11470 = _9162;
                    }
                    _11469 = _11470;
                }
                else
                {
                    _11469 = _9136;
                }
                _7666 = _11417 + (((_320.lamp_color_intensity[_11370].xyz * _320.lamp_color_intensity[_11370].w) * _11469) * fast::clamp(0.1500000059604644775390625 + dot(_11317, _9116), 0.0, 1.0));
            }
            _11416 = _11417;
        }
        else
        {
            _11416 = float3(0.0);
        }
        float3 _7675 = reflect(-_7554, _11317);
        float3 _7481 = _11317;
        float3 _9640 = mix(_320.hemi_ground.xyz, _320.hemi_sky.xyz, float3((_7481.y * 0.5) + 0.5));
        float3 _11371;
        do
        {
            if (_320.weather.w <= 0.0)
            {
                _11371 = _9640;
                break;
            }
            _11371 = mix(_9640, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9640, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_320.weather.w));
            break;
        } while(false);
        float3 _7483 = _7675;
        float3 _9680 = mix(_320.hemi_ground.xyz, _320.hemi_sky.xyz, float3((_7483.y * 0.5) + 0.5));
        float3 _11372;
        do
        {
            if (_320.weather.w <= 0.0)
            {
                _11372 = _9680;
                break;
            }
            _11372 = mix(_9680, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9680, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_320.weather.w));
            break;
        } while(false);
        float3 _11410;
        float3 _11412;
        if ((_320.flags & 16u) != 0u)
        {
            float3 _7484 = _11317;
            float3 _9796 = ((((_320.sh[0].xyz * 0.2820949852466583251953125) + ((((_320.sh[1].xyz * _7484.y) + (_320.sh[2].xyz * _7484.z)) + (_320.sh[3].xyz * _7484.x)) * 0.48860299587249755859375)) + (((((_320.sh[4].xyz * _7484.x) * _7484.y) + ((_320.sh[5].xyz * _7484.y) * _7484.z)) + ((_320.sh[7].xyz * _7484.x) * _7484.z)) * 1.09254801273345947265625)) + ((_320.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _7484.z) * _7484.z) - 1.0))) + ((_320.sh[8].xyz * 0.546274006366729736328125) * ((_7484.x * _7484.x) - (_7484.y * _7484.y)));
            float3 _9797 = fast::max(float3(0.0), _9796);
            float3 _11373;
            do
            {
                if (_320.weather.w <= 0.0)
                {
                    _11373 = _9797;
                    break;
                }
                _11373 = mix(_9797, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9797, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_320.weather.w));
                break;
            } while(false);
            _11412 = env_tex.sample(env_samp, _7675, level(_11313 * _320.max_lod)).xyz * _320.ibl_strength;
            _11410 = (_11373 * _320.ibl_strength) * float3(0.3183098733425140380859375);
        }
        else
        {
            _11412 = _11372;
            _11410 = _11371;
        }
        float4 _7486 = _2738.style_art;
        float3 _7488 = _11317;
        float4 _7498 = float4(1.0, 0.5, 1.0, 0.0);
        int _9889 = int(_7486.x);
        float _9895 = fast::max(0.0, _320.sun_dir_and_intensity.w);
        float3 _9906 = mix(float3(1.0), _320.sun_color.xyz, float3(0.670000016689300537109375)) * ((1.35000002384185791015625 * _9895) / (_9895 + 1.35000002384185791015625));
        float _9909 = dot(_11317, _320.sun_dir_and_intensity.xyz);
        float _9913 = fast::clamp(dot(_11317, _7554), 0.0, 1.0);
        float3 _9917 = _320.sun_dir_and_intensity.xyz + _7554;
        float _9920 = fast::clamp(dot(_11317, _9917 * rsqrt(fast::max(dot(_9917, _9917), 1.000000016862383526387164645044e-16))), 0.0, 1.0);
        float _9925 = fast::clamp(0.5 + (0.5 * _7488.y), 0.0, 1.0);
        float3 _9929 = fast::min(_11410, float3(1.2000000476837158203125)) * _11312;
        float3 _9931 = fast::max(float3(0.0), _11312);
        float3 _9833 = _9931;
        float3 _9936 = mix(float3(0.63999998569488525390625, 0.810000002384185791015625, 1.0), float3(1.0, 0.86000001430511474609375, 0.560000002384185791015625), float3(fast::clamp(_9909 + 0.119999997317790985107421875, 0.0, 1.0)));
        float3 _11419;
        if (_9889 == 1)
        {
            float _9946 = (_7498.y - 0.5) * 1.25;
            float _9954 = smoothstep(_9946 + 0.096999995410442352294921875, _9946 + 0.16299998760223388671875, _9909) * smoothstep(0.329999983310699462890625, 0.689999997615814208984375, _11407);
            float _9985 = mix(0.986999988555908203125, 0.89999997615814208984375, _11313);
            _11419 = mix(((((mix((_9931 * float3(0.4000000059604644775390625, 0.36000001430511474609375, 0.569999992847442626953125)) + float3(0.01400000043213367462158203125, 0.01400000043213367462158203125, 0.03599999845027923583984375), _9931 * (float3(0.2800000011920928955078125, 0.2599999904632568359375, 0.310000002384185791015625) + _9906), float3(_9954)) + (_9929 * 0.119999997317790985107421875)) * mix(0.4600000083446502685546875, 1.0, _11380)) + ((float3(1.0, 0.319999992847442626953125, 0.1599999964237213134765625) * _9931) * ((0.300000011920928955078125 * _9954) * (1.0 - _9954)))) + (((((_9906 * (smoothstep(_9985 - 0.006000000052154064178466796875, _9985 + 0.006000000052154064178466796875, _9920) * (1.0 - (_11313 * 0.87999999523162841796875)))) * _7498.x) * (0.23999999463558197021484375 + (0.64999997615814208984375 * _11309))) + (((_9936 * smoothstep(0.624000012874603271484375, 0.696000039577484130859375, 1.0 - _9913)) * (0.23999999463558197021484375 + (0.1599999964237213134765625 * _9925))) * _7498.z)) * _9954)) + ((fast::min(_11412, float3(1.39999997615814208984375)) * (_11309 * 0.3400000035762786865234375)) * (float3(0.180000007152557373046875) + _9931)), float3(0.010999999940395355224609375, 0.006000000052154064178466796875, 0.02199999988079071044921875), float3(_7498.w));
        }
        else
        {
            float3 _11420;
            if (_9889 == 2)
            {
                float _10046 = ((_9909 * 0.5) + 0.5) * (0.439999997615814208984375 + (0.560000002384185791015625 * _11407));
                float _10315 = smoothstep(0.70500004291534423828125, 0.75499999523162841796875, _10046);
                _11420 = ((((_9931 * (float3(0.37000000476837158203125, 0.319999992847442626953125, 0.449999988079071044921875) + (_9906 * ((float3(0.4099999964237213134765625, 0.4799999892711639404296875, 0.4099999964237213134765625) * smoothstep(0.394999980926513671875, 0.444999992847442626953125, _10046)) + (float3(0.61000001430511474609375, 0.540000021457672119140625, 0.4000000059604644775390625) * _10315))))) + (_9929 * 0.119999997317790985107421875)) * (0.519999980926513671875 + (0.4799999892711639404296875 * _11380))) + float3(0.01600000075995922088623046875, 0.00999999977648258209228515625, 0.02300000004470348358154296875)) + (_9936 * (((_10315 * step(0.9700000286102294921875, _9920)) * (0.20999999344348907470703125 + (0.2599999904632568359375 * _11309))) * (1.0 - _11313)));
            }
            else
            {
                float3 _11421;
                if (_9889 == 3)
                {
                    _11421 = (mix((_9931 * float3(0.4900000095367431640625, 0.4900000095367431640625, 0.769999980926513671875)) + float3(0.0500000007450580596923828125, 0.0529999993741512298583984375, 0.112999998033046722412109375), (_9931 * (float3(0.4000000059604644775390625) + (_9906 * 0.980000019073486328125))) + float3(0.075999997556209564208984375, 0.067639999091625213623046875, 0.05471999943256378173828125), float3(smoothstep(0.097999997437000274658203125, 0.1419999897480010986328125, _9909) * smoothstep(0.430000007152557373046875, 0.670000016689300537109375, _11407))) * (0.839999973773956298828125 + (0.1599999964237213134765625 * _11380))) + (_9929 * 0.0500000007450580596923828125);
                }
                else
                {
                    float3 _11422;
                    if (_9889 == 8)
                    {
                        float3 _9876 = _320.sun_dir_and_intensity.xyz;
                        float3 _10355 = cross(select(float3(1.0, 0.0, 0.0), float3(0.0, 1.0, 0.0), bool3(abs(_9876.y) < 0.980000019073486328125)), _320.sun_dir_and_intensity.xyz);
                        float3 _10395 = _10355 * rsqrt(fast::max(dot(_10355, _10355), 1.000000016862383526387164645044e-16));
                        float2 _10365 = float2(dot(in.v_world_pos, _10395), dot(in.v_world_pos, cross(_320.sun_dir_and_intensity.xyz, _10395)));
                        float2 _10367 = float2(0.086000002920627593994140625, 0.032999999821186065673828125) * _7486.y;
                        float2 _10371 = (_10365 * 1.08000004291534423828125) + _10367;
                        float2 _10405 = floor(_10371);
                        float2 _10407 = fract(_10371);
                        float2 _10397 = (_10407 * _10407) * (float2(3.0) - (_10407 * 2.0));
                        float3 _10443 = fract(_10405.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10437 = _10443 + float3(dot(_10443, _10443.yzx + float3(33.3300018310546875)));
                        float3 _10468 = fract((_10405 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10462 = _10468 + float3(dot(_10468, _10468.yzx + float3(33.3300018310546875)));
                        float3 _10493 = fract((_10405 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10487 = _10493 + float3(dot(_10493, _10493.yzx + float3(33.3300018310546875)));
                        float3 _10518 = fract((_10405 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10512 = _10518 + float3(dot(_10518, _10518.yzx + float3(33.3300018310546875)));
                        float2 _10377 = (_10365 * 3.2000000476837158203125) - (_10367 * 1.39999997615814208984375);
                        float2 _10546 = floor(_10377);
                        float2 _10548 = fract(_10377);
                        float2 _10538 = (_10548 * _10548) * (float2(3.0) - (_10548 * 2.0));
                        float3 _10584 = fract(_10546.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10578 = _10584 + float3(dot(_10584, _10584.yzx + float3(33.3300018310546875)));
                        float3 _10609 = fract((_10546 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10603 = _10609 + float3(dot(_10609, _10609.yzx + float3(33.3300018310546875)));
                        float3 _10634 = fract((_10546 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10628 = _10634 + float3(dot(_10634, _10634.yzx + float3(33.3300018310546875)));
                        float3 _10659 = fract((_10546 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10653 = _10659 + float3(dot(_10659, _10659.yzx + float3(33.3300018310546875)));
                        float _10384 = smoothstep(0.2599999904632568359375, 0.62000000476837158203125, (0.680000007152557373046875 * mix(mix(fract((_10437.x + _10437.y) * _10437.z), fract((_10462.x + _10462.y) * _10462.z), _10397.x), mix(fract((_10487.x + _10487.y) * _10487.z), fract((_10512.x + _10512.y) * _10512.z), _10397.x), _10397.y)) + (0.319999992847442626953125 * mix(mix(fract((_10578.x + _10578.y) * _10578.z), fract((_10603.x + _10603.y) * _10603.z), _10538.x), mix(fract((_10628.x + _10628.y) * _10628.z), fract((_10653.x + _10653.y) * _10653.z), _10538.x), _10538.y)));
                        float3 _9879 = (powr(_9931, float3(0.86000001430511474609375)) * 0.949999988079071044921875) + float3(0.02500000037252902984619140625, 0.01600000075995922088623046875, 0.02199999988079071044921875);
                        _9879.z += (0.20999999344348907470703125 * fast::max(0.0, _9833.y - fast::max(_9833.x, _9833.z)));
                        _11422 = ((((_9879 * (mix(float3(0.3400000035762786865234375, 0.2199999988079071044921875, 0.319999992847442626953125), float3(0.37999999523162841796875, 0.550000011920928955078125, 0.61000001430511474609375), float3(_9925)) + (((_9906 * (0.14000000059604644775390625 + (1.41999995708465576171875 * fast::clamp((_9909 + 0.23000000417232513427734375) * 0.813008129596710205078125, 0.0, 1.0)))) * ((_7486.z > 0.5) ? (0.7400000095367431640625 + (0.2599999904632568359375 * _10384)) : 1.0)) * _11407))) + (_9929 * 0.1599999964237213134765625)) * mix(float3(0.3499999940395355224609375, 0.2800000011920928955078125, 0.449999988079071044921875), float3(1.0), float3(_11380 * _11380))) + (_9906 * ((powr(_9920, 26.0) * (0.054999999701976776123046875 + (0.100000001490116119384765625 * _11309))) * _11407))) + ((((_9936 * 0.0900000035762786865234375) * powr(1.0 - _9913, 3.0)) * _9925) * _11380);
                    }
                    else
                    {
                        _11422 = (((_9931 * (mix(float3(0.046999998390674591064453125, 0.05099999904632568359375, 0.092000000178813934326171875), float3(0.093000002205371856689453125, 0.20999999344348907470703125, 0.2599999904632568359375), float3(_9925)) + ((_9906 * (fast::clamp(_9909, 0.0, 1.0) * _11407)) * float3(0.949999988079071044921875, 0.730000019073486328125, 0.61000001430511474609375)))) + (_9929 * 0.119999997317790985107421875)) * _11380) + (((fast::min(_11412, float3(1.0)) * _11309) * _9931) * 0.319999992847442626953125);
                    }
                    _11421 = _11422;
                }
                _11420 = _11421;
            }
            _11419 = _11420;
        }
        float3 _7510 = _11317;
        float3 _11434;
        do
        {
            if (_320.art_shadow_rim.w <= 0.0)
            {
                _11434 = float3(0.0);
                break;
            }
            float _10741 = 1.0 - fast::clamp(dot(_11317, _7554), 0.0, 1.0);
            _11434 = _320.art_rim_foliage.xyz * ((((((_320.art_shadow_rim.w * ((_10741 * _10741) * _10741)) * (0.25 + (0.75 * fast::clamp((dot(_11317, _320.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_7510.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_320.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_11407, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_11380, 0.0, 1.0)));
            break;
        } while(false);
        float _7770 = smoothstep(0.039999999105930328369140625, 0.1599999964237213134765625, _4113.y - fast::max(_4113.x, _4113.z));
        float3 _11437;
        do
        {
            if ((_320.art_rim_foliage.w <= 0.0) || (_7770 <= 0.0))
            {
                _11437 = float3(0.0);
                break;
            }
            float _10820 = dot(_11317, _320.sun_dir_and_intensity.xyz);
            float _10833 = fast::clamp(dot(_7554, -_320.sun_dir_and_intensity.xyz), 0.0, 1.0);
            _11437 = ((fast::max(_11312, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_320.sun_color.xyz * fast::max(_320.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_320.art_rim_foliage.w * _7770) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_10820 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_10820, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_10833 * _10833) * sqrt(_10833))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_11407, 0.0, 1.0))) * 0.3183098733425140380859375);
            break;
        } while(false);
        float3 _7784 = fast::max(float3(0.0), ((fast::max(float3(0.0), _11419 + (((float3(0.0599999986588954925537109375) + _9931) * _11416) * 0.319999992847442626953125)) * mix(_320.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(dot(_11317, _320.sun_dir_and_intensity.xyz) * 2.5, 0.0, 1.0) * fast::clamp(_11407, 0.0, 1.0)))) + _11434) + _11437);
        float3 _7524 = _7543;
        float3 _11440;
        do
        {
            float _10896 = fast::clamp(_320.art_haze_amount.w, 0.0, 1.0);
            if (_10896 > 0.0)
            {
                float _10902 = fast::max(_335.forward_falloff.w, 0.0);
                float _10908 = fast::clamp((-_7524.y) * _10902, -40.0, 40.0);
                float _10973 = fast::clamp(dot(-_7554, _320.sun_dir_and_intensity.xyz), 0.0, 1.0);
                float _10976 = _10973 * _10973;
                float _10979 = _10976 * _10976;
                _11440 = mix((mix(select(_320.art_haze_amount.xyz, _320.fog_color_density.xyz, bool3((_320.flags & 1u) != 0u)), _320.art_haze_amount.xyz, float3(_10896)) + (((_320.sun_color.xyz * fast::min(fast::max(_320.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_10979 * _10979))) * 1.0, _7784, float3(exp(-fast::clamp((((((((_320.flags & 1u) != 0u) ? fast::max(_320.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _10896))) + (_10896 * 0.02199999988079071044921875)) * exp(fast::clamp((_335.right_base.w - _320.camera_pos.y) * _10902, -40.0, 40.0))) * length(_7543)) * ((abs(_10908) < 0.001000000047497451305389404296875) ? (1.0 - (_10908 * 0.5)) : ((1.0 - exp(-_10908)) / _10908)), 0.0, 60.0))));
                break;
            }
            float3 _11439;
            if (((_320.flags & 1u) != 0u) && (_320.fog_color_density.w > 0.0))
            {
                float _11023 = fast::max(_335.forward_falloff.w, 0.0);
                float _11029 = fast::clamp((-_7524.y) * _11023, -40.0, 40.0);
                _11439 = mix((_320.fog_color_density.xyz + (((_320.sun_color.xyz * _320.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_7554, _320.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _7784, float3(exp(((-(_320.fog_color_density.w * exp(fast::clamp((_335.right_base.w - _320.camera_pos.y) * _11023, -40.0, 40.0)))) * length(_7543)) * ((abs(_11029) < 0.001000000047497451305389404296875) ? (1.0 - (_11029 * 0.5)) : ((1.0 - exp(-_11029)) / _11029)))));
            }
            else
            {
                _11439 = _7784;
            }
            _11440 = _11439;
            break;
        } while(false);
        _7791 = float4(_11440, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _7791;
    return out;
}
