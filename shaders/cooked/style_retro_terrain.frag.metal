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
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 v_world_pos [[user(locn0)]];
    float3 v_world_normal [[user(locn1)]];
    float2 v_uv [[user(locn2), center_no_perspective]];
    float4 v_splat [[user(locn3)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TerrainFragUniform& _2711 [[buffer(0)]], constant PbrSceneUniform& _431 [[buffer(1)]], constant CascadeUniform& _446 [[buffer(2)]], texture2d_array<float> albedo_array [[texture(0)]], texture2d_array<float> normal_array [[texture(1)]], texture2d_array<float> orm_array [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texturecube<float> env_tex [[texture(5)]], texture2d<float> ao_tex [[texture(6)]], texture2d<float> dfg_tex [[texture(7)]], texture2d<float> contact_tex [[texture(8)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler env_samp [[sampler(5)]], sampler ao_samp [[sampler(6)]], sampler dfg_samp [[sampler(7)]], sampler contact_samp [[sampler(8)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _4144 = dfdx(in.v_world_pos);
    float3 _3952 = _4144;
    float3 _4147 = dfdy(in.v_world_pos);
    float3 _3953 = _4147;
    float3 _4150 = fast::normalize(in.v_world_normal);
    float3 _3954 = _4150;
    float2 _4153 = dfdx(in.v_uv);
    float2 _4156 = dfdy(in.v_uv);
    float3 _4158 = dfdx(_4150);
    float3 _4160 = dfdy(_4150);
    if (!any(in.v_splat > float4(0.0)))
    {
        discard_fragment();
    }
    int _4171 = int(_2711.cliff_params.x + 0.5);
    float _4184 = (_4171 < 4) ? smoothstep(_2711.cliff_params.y, _2711.cliff_params.z, 1.0 - fast::clamp(_3954.y, 0.0, 1.0)) : 0.0;
    float3 _10986 = float3(0.0);
    float4 _4190 = fast::max(in.v_splat, float4(0.0));
    float4 _4198 = _4190 * ((1.0 - _4184) / fast::max(dot(_4190, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float4 _3963 = _4198;
    float3 _11078;
    float3 _11079;
    _11079 = float3(0.0);
    _11078 = float3(0.0);
    float3 _4946;
    float3 _11543;
    float3 _11545;
    for (int _11077 = 0; _11077 < 4; _11079 = _11545, _11078 = _11543, _11077++)
    {
        float2 _4211 = in.v_uv * _2711.uv_scales[_11077];
        float2 _4214 = _4153 * _2711.uv_scales[_11077];
        float2 _4217 = _4156 * _2711.uv_scales[_11077];
        float3 _11544;
        do
        {
            if (_3963[_11077] < 0.00200000009499490261077880859375)
            {
                _11545 = _11079;
                _11544 = _10986;
                _11543 = _11078;
                break;
            }
            float3 _11532;
            float3 _11536;
            if (_2711.detail.z > 0.5)
            {
                float2 _5113 = (_4211 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5115 = floor(_5113);
                float2 _5088 = fract(_5113);
                float3 _11524;
                float2 _11525;
                float2 _11526;
                float2 _11527;
                if ((_5088.x + _5088.y) < 1.0)
                {
                    _11527 = _5115 + float2(0.0, 1.0);
                    _11526 = _5115 + float2(1.0, 0.0);
                    _11525 = _5115;
                    _11524 = float3((1.0 - _5088.x) - _5088.y, _5088.x, _5088.y);
                }
                else
                {
                    _11527 = _5115 + float2(1.0, 0.0);
                    _11526 = _5115 + float2(0.0, 1.0);
                    _11525 = _5115 + float2(1.0);
                    _11524 = float3((_5088.x + _5088.y) - 1.0, 1.0 - _5088.x, 1.0 - _5088.y);
                }
                float3 _5166 = powr(fast::max(_11524, float3(9.9999997473787516355514526367188e-05)), float3(_2711.detail.z));
                float3 _5093 = _5166;
                _5093 = _5166 / float3(fast::max((_5093.x + _5093.y) + _5093.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5182 = spvUnsafeArray<float2, 3>({ _11525, _11526, _11527 });
                spvUnsafeArray<float2, 3> _5094 = _5182;
                spvUnsafeArray<float, 3> _5189 = spvUnsafeArray<float, 3>({ _5093.x, _5093.y, _5093.z });
                spvUnsafeArray<float, 3> _5095 = _5189;
                float _5191 = fast::clamp(_2711.detail.w, 0.0, 1.0);
                float3 _11529;
                float3 _11530;
                float3 _11531;
                _11531 = float3(0.0);
                _11530 = float3(0.0);
                _11529 = float3(0.0);
                float3 _5248;
                float3 _5262;
                float3 _5305;
                for (int _11528 = 0; _11528 < 3; _11531 = _5305, _11530 = _5262, _11529 = _5248, _11528++)
                {
                    float2 _5321 = fract(sin(float2(dot(_5094[_11528], float2(127.09999847412109375, 311.70001220703125)), dot(_5094[_11528], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5098 = _5321;
                    float _5205 = (_5098.x * 6.283185482025146484375) * _5191;
                    float _5207 = cos(_5205);
                    float _5209 = sin(_5205);
                    float2x2 _5217 = float2x2(float2(_5207, -_5209), float2(_5209, _5207));
                    float2 _5225 = _4214 * _5217;
                    float2 _5228 = _4217 * _5217;
                    float3 _5234 = float3((_4211 * _5217) + _5321, float(_11077));
                    _5248 = _11529 + (albedo_array.sample(albedo_samp, _5234.xy, uint(rint(_5234.z)), gradient2d(_5225, _5228)).xyz * _5095[_11528]);
                    _5262 = _11530 + (orm_array.sample(orm_samp, _5234.xy, uint(rint(_5234.z)), gradient2d(_5225, _5228)).xyz * _5095[_11528]);
                    float3 _5108 = (normal_array.sample(normal_samp, _5234.xy, uint(rint(_5234.z)), gradient2d(_5225, _5228)).xyz * 2.0) - float3(1.0);
                    _5305 = _11531 + (float3((_5207 * _5108.x) + (_5209 * _5108.y), ((-_5209) * _5108.x) + (_5207 * _5108.y), _5108.z) * _5095[_11528]);
                }
                _4946 = _11531;
                _11536 = _11530;
                _11532 = _11529;
            }
            else
            {
                float3 _4985 = float3(_4211, float(_11077));
                _4946 = (normal_array.sample(normal_samp, _4985.xy, uint(rint(_4985.z)), gradient2d(_4214, _4217)).xyz * 2.0) - float3(1.0);
                _11536 = orm_array.sample(orm_samp, _4985.xy, uint(rint(_4985.z)), gradient2d(_4214, _4217)).xyz;
                _11532 = albedo_array.sample(albedo_samp, _4985.xy, uint(rint(_4985.z)), gradient2d(_4214, _4217)).xyz;
            }
            float3 _5035 = _4946;
            float2 _5037 = _5035.xy * _2711.detail.x;
            _4946.x = _5037.x;
            _4946.y = _5037.y;
            float3 _5049 = _4946;
            float2 _5051 = _5049.xy + float2(_4150.x, dot(_4150, float3(0.0, 0.0, -1.0)));
            _4946.x = _5051.x;
            _4946.y = _5051.y;
            _4946.z *= abs(_4150.y);
            _11545 = _11079 + ((_2711.tints[_11077].xyz * _3963[_11077]) * _11532);
            _11544 = _10986 + (_11536 * _3963[_11077]);
            _11543 = _11078 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4946.x) + (float3(0.0, 0.0, -1.0) * _4946.y)) + (float3(0.0, 1.0, 0.0) * _4946.z)) * _3963[_11077]);
            break;
        } while(false);
        _10986 = _11544;
    }
    float3 _11146;
    float3 _11147;
    if (_4184 > 0.0)
    {
        float3 _4234 = powr(abs(_4150), float3(4.0));
        float3 _3976 = _4234;
        _3976 = _4234 * (_4184 / ((_3976.x + _3976.y) + _3976.z));
        float _4252 = (_3954.x < 0.0) ? (-1.0) : 1.0;
        float _4256 = (_3954.z < 0.0) ? (-1.0) : 1.0;
        float2 _4267 = float2((-_4252) * in.v_world_pos.z, -in.v_world_pos.y) * _2711.cliff_params.w;
        float2 _4278 = float2((-_4252) * _3952.z, -_3952.y) * _2711.cliff_params.w;
        float2 _4289 = float2((-_4252) * _3953.z, -_3953.y) * _2711.cliff_params.w;
        float3 _4292 = float3(0.0, 0.0, -_4252);
        float3 _4294 = float3(_4252, 0.0, 0.0);
        float3 _11099;
        float3 _11100;
        float3 _11101;
        do
        {
            if (_3976.x < 0.00200000009499490261077880859375)
            {
                _11101 = _11079;
                _11100 = _10986;
                _11099 = _11078;
                break;
            }
            float3 _5325;
            float3 _11088;
            float3 _11092;
            if (_2711.detail.z > 0.5)
            {
                float2 _5492 = (_4267 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5494 = floor(_5492);
                float2 _5467 = fract(_5492);
                float3 _11080;
                float2 _11081;
                float2 _11082;
                float2 _11083;
                if ((_5467.x + _5467.y) < 1.0)
                {
                    _11083 = _5494 + float2(0.0, 1.0);
                    _11082 = _5494 + float2(1.0, 0.0);
                    _11081 = _5494;
                    _11080 = float3((1.0 - _5467.x) - _5467.y, _5467.x, _5467.y);
                }
                else
                {
                    _11083 = _5494 + float2(1.0, 0.0);
                    _11082 = _5494 + float2(0.0, 1.0);
                    _11081 = _5494 + float2(1.0);
                    _11080 = float3((_5467.x + _5467.y) - 1.0, 1.0 - _5467.x, 1.0 - _5467.y);
                }
                float3 _5545 = powr(fast::max(_11080, float3(9.9999997473787516355514526367188e-05)), float3(_2711.detail.z));
                float3 _5472 = _5545;
                _5472 = _5545 / float3(fast::max((_5472.x + _5472.y) + _5472.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5561 = spvUnsafeArray<float2, 3>({ _11081, _11082, _11083 });
                spvUnsafeArray<float2, 3> _5473 = _5561;
                spvUnsafeArray<float, 3> _5568 = spvUnsafeArray<float, 3>({ _5472.x, _5472.y, _5472.z });
                spvUnsafeArray<float, 3> _5474 = _5568;
                float _5570 = fast::clamp(_2711.detail.w, 0.0, 1.0);
                float3 _11085;
                float3 _11086;
                float3 _11087;
                _11087 = float3(0.0);
                _11086 = float3(0.0);
                _11085 = float3(0.0);
                float3 _5627;
                float3 _5641;
                float3 _5684;
                for (int _11084 = 0; _11084 < 3; _11087 = _5684, _11086 = _5641, _11085 = _5627, _11084++)
                {
                    float2 _5700 = fract(sin(float2(dot(_5473[_11084], float2(127.09999847412109375, 311.70001220703125)), dot(_5473[_11084], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5477 = _5700;
                    float _5584 = (_5477.x * 6.283185482025146484375) * _5570;
                    float _5586 = cos(_5584);
                    float _5588 = sin(_5584);
                    float2x2 _5596 = float2x2(float2(_5586, -_5588), float2(_5588, _5586));
                    float2 _5604 = _4278 * _5596;
                    float2 _5607 = _4289 * _5596;
                    float3 _5613 = float3((_4267 * _5596) + _5700, float(_4171));
                    _5627 = _11085 + (albedo_array.sample(albedo_samp, _5613.xy, uint(rint(_5613.z)), gradient2d(_5604, _5607)).xyz * _5474[_11084]);
                    _5641 = _11086 + (orm_array.sample(orm_samp, _5613.xy, uint(rint(_5613.z)), gradient2d(_5604, _5607)).xyz * _5474[_11084]);
                    float3 _5487 = (normal_array.sample(normal_samp, _5613.xy, uint(rint(_5613.z)), gradient2d(_5604, _5607)).xyz * 2.0) - float3(1.0);
                    _5684 = _11087 + (float3((_5586 * _5487.x) + (_5588 * _5487.y), ((-_5588) * _5487.x) + (_5586 * _5487.y), _5487.z) * _5474[_11084]);
                }
                _5325 = _11087;
                _11092 = _11086;
                _11088 = _11085;
            }
            else
            {
                float3 _5364 = float3(_4267, float(_4171));
                _5325 = (normal_array.sample(normal_samp, _5364.xy, uint(rint(_5364.z)), gradient2d(_4278, _4289)).xyz * 2.0) - float3(1.0);
                _11092 = orm_array.sample(orm_samp, _5364.xy, uint(rint(_5364.z)), gradient2d(_4278, _4289)).xyz;
                _11088 = albedo_array.sample(albedo_samp, _5364.xy, uint(rint(_5364.z)), gradient2d(_4278, _4289)).xyz;
            }
            float3 _5414 = _5325;
            float2 _5416 = _5414.xy * _2711.detail.x;
            _5325.x = _5416.x;
            _5325.y = _5416.y;
            float3 _5428 = _5325;
            float2 _5430 = _5428.xy + float2(dot(_4150, _4292), _4150.y);
            _5325.x = _5430.x;
            _5325.y = _5430.y;
            _5325.z *= abs(dot(_4150, _4294));
            _11101 = _11079 + ((_2711.tints[_4171].xyz * _3976.x) * _11088);
            _11100 = _10986 + (_11092 * _3976.x);
            _11099 = _11078 + (fast::normalize(((_4292 * _5325.x) + (float3(0.0, 1.0, 0.0) * _5325.y)) + (_4294 * _5325.z)) * _3976.x);
            break;
        } while(false);
        _10986 = _11100;
        float2 _4311 = float2(_4256 * in.v_world_pos.x, -in.v_world_pos.y) * _2711.cliff_params.w;
        float2 _4321 = float2(_4256 * _3952.x, -_3952.y) * _2711.cliff_params.w;
        float2 _4331 = float2(_4256 * _3953.x, -_3953.y) * _2711.cliff_params.w;
        float3 _4333 = float3(_4256, 0.0, 0.0);
        float3 _4335 = float3(0.0, 0.0, _4256);
        float3 _11121;
        float3 _11122;
        float3 _11123;
        do
        {
            if (_3976.z < 0.00200000009499490261077880859375)
            {
                _11123 = _11101;
                _11122 = _11100;
                _11121 = _11099;
                break;
            }
            float3 _5704;
            float3 _11110;
            float3 _11114;
            if (_2711.detail.z > 0.5)
            {
                float2 _5871 = (_4311 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5873 = floor(_5871);
                float2 _5846 = fract(_5871);
                float3 _11102;
                float2 _11103;
                float2 _11104;
                float2 _11105;
                if ((_5846.x + _5846.y) < 1.0)
                {
                    _11105 = _5873 + float2(0.0, 1.0);
                    _11104 = _5873 + float2(1.0, 0.0);
                    _11103 = _5873;
                    _11102 = float3((1.0 - _5846.x) - _5846.y, _5846.x, _5846.y);
                }
                else
                {
                    _11105 = _5873 + float2(1.0, 0.0);
                    _11104 = _5873 + float2(0.0, 1.0);
                    _11103 = _5873 + float2(1.0);
                    _11102 = float3((_5846.x + _5846.y) - 1.0, 1.0 - _5846.x, 1.0 - _5846.y);
                }
                float3 _5924 = powr(fast::max(_11102, float3(9.9999997473787516355514526367188e-05)), float3(_2711.detail.z));
                float3 _5851 = _5924;
                _5851 = _5924 / float3(fast::max((_5851.x + _5851.y) + _5851.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5940 = spvUnsafeArray<float2, 3>({ _11103, _11104, _11105 });
                spvUnsafeArray<float2, 3> _5852 = _5940;
                spvUnsafeArray<float, 3> _5947 = spvUnsafeArray<float, 3>({ _5851.x, _5851.y, _5851.z });
                spvUnsafeArray<float, 3> _5853 = _5947;
                float _5949 = fast::clamp(_2711.detail.w, 0.0, 1.0);
                float3 _11107;
                float3 _11108;
                float3 _11109;
                _11109 = float3(0.0);
                _11108 = float3(0.0);
                _11107 = float3(0.0);
                float3 _6006;
                float3 _6020;
                float3 _6063;
                for (int _11106 = 0; _11106 < 3; _11109 = _6063, _11108 = _6020, _11107 = _6006, _11106++)
                {
                    float2 _6079 = fract(sin(float2(dot(_5852[_11106], float2(127.09999847412109375, 311.70001220703125)), dot(_5852[_11106], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5856 = _6079;
                    float _5963 = (_5856.x * 6.283185482025146484375) * _5949;
                    float _5965 = cos(_5963);
                    float _5967 = sin(_5963);
                    float2x2 _5975 = float2x2(float2(_5965, -_5967), float2(_5967, _5965));
                    float2 _5983 = _4321 * _5975;
                    float2 _5986 = _4331 * _5975;
                    float3 _5992 = float3((_4311 * _5975) + _6079, float(_4171));
                    _6006 = _11107 + (albedo_array.sample(albedo_samp, _5992.xy, uint(rint(_5992.z)), gradient2d(_5983, _5986)).xyz * _5853[_11106]);
                    _6020 = _11108 + (orm_array.sample(orm_samp, _5992.xy, uint(rint(_5992.z)), gradient2d(_5983, _5986)).xyz * _5853[_11106]);
                    float3 _5866 = (normal_array.sample(normal_samp, _5992.xy, uint(rint(_5992.z)), gradient2d(_5983, _5986)).xyz * 2.0) - float3(1.0);
                    _6063 = _11109 + (float3((_5965 * _5866.x) + (_5967 * _5866.y), ((-_5967) * _5866.x) + (_5965 * _5866.y), _5866.z) * _5853[_11106]);
                }
                _5704 = _11109;
                _11114 = _11108;
                _11110 = _11107;
            }
            else
            {
                float3 _5743 = float3(_4311, float(_4171));
                _5704 = (normal_array.sample(normal_samp, _5743.xy, uint(rint(_5743.z)), gradient2d(_4321, _4331)).xyz * 2.0) - float3(1.0);
                _11114 = orm_array.sample(orm_samp, _5743.xy, uint(rint(_5743.z)), gradient2d(_4321, _4331)).xyz;
                _11110 = albedo_array.sample(albedo_samp, _5743.xy, uint(rint(_5743.z)), gradient2d(_4321, _4331)).xyz;
            }
            float3 _5793 = _5704;
            float2 _5795 = _5793.xy * _2711.detail.x;
            _5704.x = _5795.x;
            _5704.y = _5795.y;
            float3 _5807 = _5704;
            float2 _5809 = _5807.xy + float2(dot(_4150, _4333), _4150.y);
            _5704.x = _5809.x;
            _5704.y = _5809.y;
            _5704.z *= abs(dot(_4150, _4335));
            _11123 = _11101 + ((_2711.tints[_4171].xyz * _3976.z) * _11110);
            _11122 = _11100 + (_11114 * _3976.z);
            _11121 = _11099 + (fast::normalize(((_4333 * _5704.x) + (float3(0.0, 1.0, 0.0) * _5704.y)) + (_4335 * _5704.z)) * _3976.z);
            break;
        } while(false);
        _10986 = _11122;
        float2 _4347 = in.v_world_pos.xz * _2711.cliff_params.w;
        float2 _4351 = _4144.xz * _2711.cliff_params.w;
        float2 _4355 = _4147.xz * _2711.cliff_params.w;
        float3 _11143;
        float3 _11144;
        float3 _11145;
        do
        {
            if (_3976.y < 0.00200000009499490261077880859375)
            {
                _11145 = _11123;
                _11144 = _11122;
                _11143 = _11121;
                break;
            }
            float3 _6083;
            float3 _11132;
            float3 _11136;
            if (_2711.detail.z > 0.5)
            {
                float2 _6250 = (_4347 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _6252 = floor(_6250);
                float2 _6225 = fract(_6250);
                float3 _11124;
                float2 _11125;
                float2 _11126;
                float2 _11127;
                if ((_6225.x + _6225.y) < 1.0)
                {
                    _11127 = _6252 + float2(0.0, 1.0);
                    _11126 = _6252 + float2(1.0, 0.0);
                    _11125 = _6252;
                    _11124 = float3((1.0 - _6225.x) - _6225.y, _6225.x, _6225.y);
                }
                else
                {
                    _11127 = _6252 + float2(1.0, 0.0);
                    _11126 = _6252 + float2(0.0, 1.0);
                    _11125 = _6252 + float2(1.0);
                    _11124 = float3((_6225.x + _6225.y) - 1.0, 1.0 - _6225.x, 1.0 - _6225.y);
                }
                float3 _6303 = powr(fast::max(_11124, float3(9.9999997473787516355514526367188e-05)), float3(_2711.detail.z));
                float3 _6230 = _6303;
                _6230 = _6303 / float3(fast::max((_6230.x + _6230.y) + _6230.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _6319 = spvUnsafeArray<float2, 3>({ _11125, _11126, _11127 });
                spvUnsafeArray<float2, 3> _6231 = _6319;
                spvUnsafeArray<float, 3> _6326 = spvUnsafeArray<float, 3>({ _6230.x, _6230.y, _6230.z });
                spvUnsafeArray<float, 3> _6232 = _6326;
                float _6328 = fast::clamp(_2711.detail.w, 0.0, 1.0);
                float3 _11129;
                float3 _11130;
                float3 _11131;
                _11131 = float3(0.0);
                _11130 = float3(0.0);
                _11129 = float3(0.0);
                float3 _6385;
                float3 _6399;
                float3 _6442;
                for (int _11128 = 0; _11128 < 3; _11131 = _6442, _11130 = _6399, _11129 = _6385, _11128++)
                {
                    float2 _6458 = fract(sin(float2(dot(_6231[_11128], float2(127.09999847412109375, 311.70001220703125)), dot(_6231[_11128], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _6235 = _6458;
                    float _6342 = (_6235.x * 6.283185482025146484375) * _6328;
                    float _6344 = cos(_6342);
                    float _6346 = sin(_6342);
                    float2x2 _6354 = float2x2(float2(_6344, -_6346), float2(_6346, _6344));
                    float2 _6362 = _4351 * _6354;
                    float2 _6365 = _4355 * _6354;
                    float3 _6371 = float3((_4347 * _6354) + _6458, float(_4171));
                    _6385 = _11129 + (albedo_array.sample(albedo_samp, _6371.xy, uint(rint(_6371.z)), gradient2d(_6362, _6365)).xyz * _6232[_11128]);
                    _6399 = _11130 + (orm_array.sample(orm_samp, _6371.xy, uint(rint(_6371.z)), gradient2d(_6362, _6365)).xyz * _6232[_11128]);
                    float3 _6245 = (normal_array.sample(normal_samp, _6371.xy, uint(rint(_6371.z)), gradient2d(_6362, _6365)).xyz * 2.0) - float3(1.0);
                    _6442 = _11131 + (float3((_6344 * _6245.x) + (_6346 * _6245.y), ((-_6346) * _6245.x) + (_6344 * _6245.y), _6245.z) * _6232[_11128]);
                }
                _6083 = _11131;
                _11136 = _11130;
                _11132 = _11129;
            }
            else
            {
                float3 _6122 = float3(_4347, float(_4171));
                _6083 = (normal_array.sample(normal_samp, _6122.xy, uint(rint(_6122.z)), gradient2d(_4351, _4355)).xyz * 2.0) - float3(1.0);
                _11136 = orm_array.sample(orm_samp, _6122.xy, uint(rint(_6122.z)), gradient2d(_4351, _4355)).xyz;
                _11132 = albedo_array.sample(albedo_samp, _6122.xy, uint(rint(_6122.z)), gradient2d(_4351, _4355)).xyz;
            }
            float3 _6172 = _6083;
            float2 _6174 = _6172.xy * _2711.detail.x;
            _6083.x = _6174.x;
            _6083.y = _6174.y;
            float3 _6186 = _6083;
            float2 _6188 = _6186.xy + float2(_4150.x, dot(_4150, float3(0.0, 0.0, -1.0)));
            _6083.x = _6188.x;
            _6083.y = _6188.y;
            _6083.z *= abs(_4150.y);
            _11145 = _11123 + ((_2711.tints[_4171].xyz * _3976.y) * _11132);
            _11144 = _11122 + (_11136 * _3976.y);
            _11143 = _11121 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _6083.x) + (float3(0.0, 0.0, -1.0) * _6083.y)) + (float3(0.0, 1.0, 0.0) * _6083.z)) * _3976.y);
            break;
        } while(false);
        _10986 = _11144;
        _11147 = _11145;
        _11146 = _11143;
    }
    else
    {
        _11147 = _11079;
        _11146 = _11078;
    }
    float3 _4366 = fast::normalize(_11146);
    float3 _4011 = _11147;
    float _4373 = fast::clamp(_10986.z, 0.0, 1.0);
    float _11148;
    float _11149;
    if (_2711.wet_params.w > 0.5)
    {
        float _4386 = smoothstep(0.0, fast::max(_2711.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _2711.wet_params.x);
        float _4387 = 1.0 - _4386;
        _4011 *= mix(1.0, 0.680000007152557373046875, _4387);
        _11149 = _4386;
        _11148 = _10986.y * mix(1.0, _2711.wet_params.z, _4387);
    }
    else
    {
        _11149 = 1.0;
        _11148 = _10986.y;
    }
    float _4402 = fast::clamp(_11148, 0.04500000178813934326171875, 1.0);
    float _4407 = fast::max(length(_4144), length(_4147));
    float2 _4018 = float2(0.0);
    float _11197;
    float _11198;
    float3 _11202;
    if (any(_431.weather.xyz > float3(0.0)) && (_11149 > 0.0))
    {
        float4 _4425 = float4(_2711.tints[0].w, _2711.tints[1].w, _2711.tints[2].w, _2711.tints[3].w);
        float4 _4019 = _4425;
        float3 _4022 = _4150;
        float _6487 = fast::max(_431.weather.x, 0.85000002384185791015625 * _431.weather.y) * _11149;
        float3 _11168;
        float _11175;
        float3 _11185;
        float _11188;
        if ((_6487 > 0.0) && (_4022.y > 0.0))
        {
            float _6510 = (((_6487 * smoothstep(0.0, 0.64999997615814208984375, _4022.y)) * fast::clamp(dot(_4198, _4425) + (_4184 * _4019[min(_4171, 3)]), 0.0, 1.0)) * (1.0 - _4373)) * fast::clamp((_4402 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _6519 = mix(_4402, 0.119999997317790985107421875, 0.7799999713897705078125 * _6510);
            float _11176;
            float3 _11186;
            float _11189;
            if (((_4022.y > 0.85000002384185791015625) && (_6487 > 0.449999988079071044921875)) && (_4373 < 1.0))
            {
                float2 _6532 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _6678 = floor(_6532);
                float2 _6680 = fract(_6532);
                float2 _6666 = (_6680 * _6680) * (float2(3.0) - (_6680 * 2.0));
                float3 _6719 = fract(_6678.xyx * 0.103100001811981201171875);
                float3 _6713 = _6719 + float3(dot(_6719, _6719.yzx + float3(33.3300018310546875)));
                float3 _6744 = fract((_6678 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6738 = _6744 + float3(dot(_6744, _6744.yzx + float3(33.3300018310546875)));
                float3 _6769 = fract((_6678 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6763 = _6769 + float3(dot(_6769, _6769.yzx + float3(33.3300018310546875)));
                float3 _6794 = fract((_6678 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6788 = _6794 + float3(dot(_6794, _6794.yzx + float3(33.3300018310546875)));
                float2 _6539 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _6827 = floor(_6539);
                float2 _6829 = fract(_6539);
                float2 _6815 = (_6829 * _6829) * (float2(3.0) - (_6829 * 2.0));
                float3 _6868 = fract(_6827.xyx * 0.103100001811981201171875);
                float3 _6862 = _6868 + float3(dot(_6868, _6868.yzx + float3(33.3300018310546875)));
                float3 _6893 = fract((_6827 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6887 = _6893 + float3(dot(_6893, _6893.yzx + float3(33.3300018310546875)));
                float3 _6918 = fract((_6827 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6912 = _6918 + float3(dot(_6918, _6918.yzx + float3(33.3300018310546875)));
                float3 _6943 = fract((_6827 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6937 = _6943 + float3(dot(_6943, _6943.yzx + float3(33.3300018310546875)));
                float _6542 = (0.7200000286102294921875 * mix(mix(fract((_6713.x + _6713.y) * _6713.z), fract((_6738.x + _6738.y) * _6738.z), _6666.x), mix(fract((_6763.x + _6763.y) * _6763.z), fract((_6788.x + _6788.y) * _6788.z), _6666.x), _6666.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6862.x + _6862.y) * _6862.z), fract((_6887.x + _6887.y) * _6887.z), _6815.x), mix(fract((_6912.x + _6912.y) * _6912.z), fract((_6937.x + _6937.y) * _6937.z), _6815.x), _6815.y));
                float _6557 = ((1.0 - _4373) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _4022.y)) * smoothstep(_6542, _6542 + 0.12999999523162841796875, (_6487 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _11177;
                float3 _11187;
                if (_6557 > 0.0)
                {
                    float2 _11155;
                    do
                    {
                        float _6989 = _431.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, _4407));
                        if (_6989 <= 0.0)
                        {
                            _11155 = float2(0.0);
                            break;
                        }
                        float2 _6998 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _6967 = fast::clamp(float4(_431.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _7136 = fract(floor(_6998).xyx * 0.103100001811981201171875);
                        float3 _7130 = _7136 + float3(dot(_7136, _7136.yzx + float3(33.3300018310546875)));
                        float _7154 = fract((_7130.x + _7130.y) * _7130.z);
                        float2 _7093 = (fract(_6998) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7154) - float2(0.5)) * 0.180000007152557373046875);
                        float _7095 = length(_7093);
                        float _7099 = fract((_431.sun_color.w * 1.5499999523162841796875) + _7154);
                        float _7103 = _7095 - (0.310000002384185791015625 * _7099);
                        float _7108 = fast::clamp(1.0 - (abs(_7103) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _7129 = _7093 * (((_6967.x * (((smoothstep(0.0, 0.07999999821186065673828125, _7099) * (1.0 - _7099)) * _7108) * _7108)) * sin(_7103 * 84.0)) / fast::max(_7095, 0.001000000047497451305389404296875));
                        float2 _11152;
                        if (_6967.y > 0.0)
                        {
                            float2 _7018 = (_6998 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _7225 = fract(floor(_7018).xyx * 0.103100001811981201171875);
                            float3 _7219 = _7225 + float3(dot(_7225, _7225.yzx + float3(33.3300018310546875)));
                            float _7243 = fract((_7219.x + _7219.y) * _7219.z);
                            float2 _7182 = (fract(_7018) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7243) - float2(0.5)) * 0.180000007152557373046875);
                            float _7184 = length(_7182);
                            float _7188 = fract(((_431.sun_color.w * 1.4414999485015869140625) + 0.25) + _7243);
                            float _7192 = _7184 - (0.310000002384185791015625 * _7188);
                            float _7197 = fast::clamp(1.0 - (abs(_7192) * 10.5263156890869140625), 0.0, 1.0);
                            _11152 = _7129 + (_7182 * (((_6967.y * (((smoothstep(0.0, 0.07999999821186065673828125, _7188) * (1.0 - _7188)) * _7197) * _7197)) * sin(_7192 * 84.0)) / fast::max(_7184, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11152 = _7129;
                        }
                        float2 _11153;
                        if (_6967.z > 0.0)
                        {
                            float2 _7034 = (_6998 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _7314 = fract(floor(_7034).xyx * 0.103100001811981201171875);
                            float3 _7308 = _7314 + float3(dot(_7314, _7314.yzx + float3(33.3300018310546875)));
                            float _7332 = fract((_7308.x + _7308.y) * _7308.z);
                            float2 _7271 = (fract(_7034) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7332) - float2(0.5)) * 0.180000007152557373046875);
                            float _7273 = length(_7271);
                            float _7277 = fract(((_431.sun_color.w * 1.65850007534027099609375) + 0.5) + _7332);
                            float _7281 = _7273 - (0.310000002384185791015625 * _7277);
                            float _7286 = fast::clamp(1.0 - (abs(_7281) * 10.5263156890869140625), 0.0, 1.0);
                            _11153 = _11152 + (_7271 * (((_6967.z * (((smoothstep(0.0, 0.07999999821186065673828125, _7277) * (1.0 - _7277)) * _7286) * _7286)) * sin(_7281 * 84.0)) / fast::max(_7273, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11153 = _11152;
                        }
                        float2 _11154;
                        if (_6967.w > 0.0)
                        {
                            float2 _7050 = (_6998 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _7403 = fract(floor(_7050).xyx * 0.103100001811981201171875);
                            float3 _7397 = _7403 + float3(dot(_7403, _7403.yzx + float3(33.3300018310546875)));
                            float _7421 = fract((_7397.x + _7397.y) * _7397.z);
                            float2 _7360 = (fract(_7050) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7421) - float2(0.5)) * 0.180000007152557373046875);
                            float _7362 = length(_7360);
                            float _7366 = fract(((_431.sun_color.w * 1.3329999446868896484375) + 0.75) + _7421);
                            float _7370 = _7362 - (0.310000002384185791015625 * _7366);
                            float _7375 = fast::clamp(1.0 - (abs(_7370) * 10.5263156890869140625), 0.0, 1.0);
                            _11154 = _11153 + (_7360 * (((_6967.w * (((smoothstep(0.0, 0.07999999821186065673828125, _7366) * (1.0 - _7366)) * _7375) * _7375)) * sin(_7370 * 84.0)) / fast::max(_7362, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11154 = _11153;
                        }
                        _11155 = _11154 * (0.3400000035762786865234375 * _6989);
                        break;
                    } while(false);
                    float2 _6467 = _11155;
                    _11187 = fast::normalize(mix(_4366, fast::normalize(float3(_6467.x, 1.0, _6467.y)), float3(_6557)));
                    _11177 = mix(_6519, 0.064999997615814208984375 + (0.07500000298023223876953125 * _431.weather.y), _6557);
                }
                else
                {
                    _11187 = _4366;
                    _11177 = _6519;
                }
                _11189 = _6557;
                _11186 = _11187;
                _11176 = _11177;
            }
            else
            {
                _11189 = 0.0;
                _11186 = _4366;
                _11176 = _6519;
            }
            _11188 = _11189;
            _11185 = _11186;
            _11175 = _11176;
            _11168 = _4011 * (1.0 - (0.800000011920928955078125 * _6510));
        }
        else
        {
            _11188 = 0.0;
            _11185 = _4366;
            _11175 = _4402;
            _11168 = _4011;
        }
        float _11191;
        float _11192;
        float3 _11193;
        float _11194;
        float _11195;
        float3 _11196;
        if ((_431.weather.z > 0.0) && (_4022.y >= 0.0))
        {
            float2 _6606 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _6608 = _6606 * 1.60000002384185791015625;
            float2 _7436 = floor(_6608);
            float2 _7438 = fract(_6608);
            float2 _7424 = (_7438 * _7438) * (float2(3.0) - (_7438 * 2.0));
            float3 _7477 = fract(_7436.xyx * 0.103100001811981201171875);
            float3 _7471 = _7477 + float3(dot(_7477, _7477.yzx + float3(33.3300018310546875)));
            float3 _7502 = fract((_7436 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7496 = _7502 + float3(dot(_7502, _7502.yzx + float3(33.3300018310546875)));
            float3 _7527 = fract((_7436 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7521 = _7527 + float3(dot(_7527, _7527.yzx + float3(33.3300018310546875)));
            float3 _7552 = fract((_7436 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7546 = _7552 + float3(dot(_7552, _7552.yzx + float3(33.3300018310546875)));
            float2 _6612 = _6606 * 7.5;
            float2 _7585 = floor(_6612);
            float2 _7587 = fract(_6612);
            float2 _7573 = (_7587 * _7587) * (float2(3.0) - (_7587 * 2.0));
            float3 _7626 = fract(_7585.xyx * 0.103100001811981201171875);
            float3 _7620 = _7626 + float3(dot(_7626, _7626.yzx + float3(33.3300018310546875)));
            float3 _7651 = fract((_7585 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7645 = _7651 + float3(dot(_7651, _7651.yzx + float3(33.3300018310546875)));
            float3 _7676 = fract((_7585 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7670 = _7676 + float3(dot(_7676, _7676.yzx + float3(33.3300018310546875)));
            float3 _7701 = fract((_7585 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7695 = _7701 + float3(dot(_7701, _7701.yzx + float3(33.3300018310546875)));
            float _6620 = ((0.7200000286102294921875 * mix(mix(fract((_7471.x + _7471.y) * _7471.z), fract((_7496.x + _7496.y) * _7496.z), _7424.x), mix(fract((_7521.x + _7521.y) * _7521.z), fract((_7546.x + _7546.y) * _7546.z), _7424.x), _7424.y)) + (0.2800000011920928955078125 * mix(mix(fract((_7620.x + _7620.y) * _7620.z), fract((_7645.x + _7645.y) * _7645.z), _7573.x), mix(fract((_7670.x + _7670.y) * _7670.z), fract((_7695.x + _7695.y) * _7695.z), _7573.x), _7573.y))) - 0.5;
            float _6622 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _431.weather.z) + (_6620 * 0.2700000107288360595703125);
            float _6637 = (smoothstep(_6622 - 0.10999999940395355224609375, _6622 + 0.10999999940395355224609375, dot(_4150, fast::normalize(float3(_431.hemi_sky.w, 1.0, _431.hemi_ground.w)))) * fast::clamp(_431.weather.z * 4.0, 0.0, 1.0)) * _11149;
            _11196 = fast::normalize(mix(_11185, _4150, float3(0.699999988079071044921875 * _6637)));
            _11195 = _4373 * (1.0 - _6637);
            _11194 = mix(_11175, 0.4600000083446502685546875, _6637);
            _11193 = mix(_11168, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_6637));
            _11192 = _6637;
            _11191 = _11188 * (1.0 - _6637);
        }
        else
        {
            _11196 = _11185;
            _11195 = _4373;
            _11194 = _11175;
            _11193 = _11168;
            _11192 = 0.0;
            _11191 = _11188;
        }
        _4011 = _11193;
        _4018 = float2(_11191, _11192);
        _11202 = _11196;
        _11198 = _11194;
        _11197 = _11195;
    }
    else
    {
        _11202 = _4366;
        _11198 = _4402;
        _11197 = _4373;
    }
    float3 _4031 = _4150;
    float3 _11199;
    float _11200;
    do
    {
        if ((_431.art_moss_amount.w <= 0.0) || (_11197 >= 1.0))
        {
            _11200 = _11198;
            _11199 = _4011;
            break;
        }
        float _7739 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _4031.y);
        if (_7739 <= 0.0)
        {
            _11200 = _11198;
            _11199 = _4011;
            break;
        }
        float2 _7751 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
        float2 _7793 = floor(_7751);
        float2 _7795 = fract(_7751);
        float2 _7781 = (_7795 * _7795) * (float2(3.0) - (_7795 * 2.0));
        float3 _7834 = fract(_7793.xyx * 0.103100001811981201171875);
        float3 _7828 = _7834 + float3(dot(_7834, _7834.yzx + float3(33.3300018310546875)));
        float3 _7859 = fract((_7793 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
        float3 _7853 = _7859 + float3(dot(_7859, _7859.yzx + float3(33.3300018310546875)));
        float3 _7884 = fract((_7793 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
        float3 _7878 = _7884 + float3(dot(_7884, _7884.yzx + float3(33.3300018310546875)));
        float3 _7909 = fract((_7793 + float2(1.0)).xyx * 0.103100001811981201171875);
        float3 _7903 = _7909 + float3(dot(_7909, _7909.yzx + float3(33.3300018310546875)));
        float _7764 = fast::clamp(((_431.art_moss_amount.w * _7739) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_7828.x + _7828.y) * _7828.z), fract((_7853.x + _7853.y) * _7853.z), _7781.x), mix(fract((_7878.x + _7878.y) * _7878.z), fract((_7903.x + _7903.y) * _7903.z), _7781.x), _7781.y)))) * (1.0 - fast::clamp(_11197, 0.0, 1.0)), 0.0, 1.0);
        _11200 = mix(_11198, fast::max(_11198, 0.7799999713897705078125), _7764);
        _11199 = mix(_4011, _431.art_moss_amount.xyz, float3(_7764 * 0.7200000286102294921875));
        break;
    } while(false);
    _4011 = _11199;
    float _4472 = _11200 * _11200;
    float _4482 = sqrt(sqrt(fast::clamp((_4472 * _4472) + fast::min((dot(_4158, _4158) + dot(_4160, _4160)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float3 _4488 = _431.camera_pos.xyz - in.v_world_pos;
    float3 _4490 = fast::normalize(_4488);
    float _4494 = fast::clamp(dot(_11202, _4490), 0.0, 1.0);
    float3 _4498 = mix(float3(0.039999999105930328369140625), _11199, float3(_11197));
    float3 _11205;
    if (_4018.x > 0.0)
    {
        _11205 = _4498 - float3((0.0199999995529651641845703125 * (1.0 - _11197)) * _4018.x);
    }
    else
    {
        _11205 = _4498;
    }
    float3 _4516 = _4011 * (1.0 - _11197);
    float2 _4043 = float2(dfg_tex.sample(dfg_samp, float2(_4482, _4494), level(0.0)).xy);
    float _4532 = fast::clamp(_4043.x + _4043.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _4539 = float3(1.0) + (_11205 * ((1.0 / _4532) - 1.0));
    float3 _4547 = (_11205 * _4043.x) + float3(_4043.y);
    float3 _4566 = fast::clamp(_4547 / fast::max(float3(1.0) - ((_11205 + ((float3(1.0) - _11205) * float3(0.0476190485060214996337890625))) * (1.0 - _4532)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _4573 = mix(1.0, fast::clamp(_10986.x, 0.0, 1.0), fast::clamp(_2711.detail.y, 0.0, 1.0));
    float _11286;
    float3 _11348;
    if ((_431.flags & 4u) != 0u)
    {
        float4 _4589 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _431.inv_screen), level(0.0));
        float4 _4051 = _4589;
        float _4597 = _4573 * mix(1.0, _4051.w, fast::clamp(_431.ao_strength, 0.0, 1.0));
        float3 _4052 = (_4589.xyz * 2.0) - float3(1.0);
        _11348 = fast::normalize(mix(_11202, ((_446.right_base.xyz * _4052.x) + (_446.up_pcss.xyz * _4052.y)) - (_446.forward_falloff.xyz * _4052.z), float3(_446.features.y * fast::min(0.85000002384185791015625, 1.0 - _4597))));
        _11286 = _4597;
    }
    else
    {
        _11348 = _11202;
        _11286 = _4573;
    }
    float _7933 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _11258;
    if ((_431.flags & 2u) != 0u)
    {
        float _11257;
        do
        {
            float _7977 = dot(in.v_world_pos - _431.camera_pos.xyz, _446.forward_falloff.xyz);
            if (_7977 >= _446.splits.w)
            {
                _11257 = 1.0;
                break;
            }
            int _7998 = (_7977 > _446.splits.z) ? 3 : ((_7977 > _446.splits.y) ? 2 : int(_7977 > _446.splits.x));
            float4x4 _7949 = transpose(_446.cascade_vp[_7998]);
            float _11225;
            do
            {
                float _8095 = (_7998 < 0) ? _431.shadow_texel_bias.z : _431.shadow_texel_bias.x;
                float _11207;
                if (_7998 < 0)
                {
                    float _8107 = fast::max(_431.lamp_dir_outer[_431.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _11207 = (((fast::max(0.0, (_446.cascade_vp[_7998] * float4(in.v_world_pos, 1.0)).w) * _8095) * 2.0) * sqrt(fast::clamp(1.0 - (_8107 * _8107), 0.0, 1.0))) / _8107;
                }
                else
                {
                    _11207 = _446.world_texel[max(0, _7998)];
                }
                float4 _8154 = _446.cascade_vp[_7998] * float4(in.v_world_pos + (_4150 * ((_11207 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4150, _431.sun_dir_and_intensity.xyz) * dot(_4150, _431.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _8057 = _8154;
                if (_8057.w <= 0.0)
                {
                    _11225 = 1.0;
                    break;
                }
                float3 _8165 = _8154.xyz / float3(_8057.w);
                float3 _8058 = _8165;
                float2 _8170 = (_8165.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_8170 < float2(0.0)) || any(_8170 > float2(1.0))) || (_8058.z < 0.0)) || (_8058.z > 1.0))
                {
                    _11225 = 1.0;
                    break;
                }
                float4 _8194 = _446.cascade_vp[_7998] * float4(_4144, 0.0);
                float4 _8060 = _8194;
                float4 _8201 = _446.cascade_vp[_7998] * float4(_4147, 0.0);
                float4 _8061 = _8201;
                float3 _8062 = (_8194.xyz - (_8165 * _8060.w)) * float3(0.5, -0.5, 1.0);
                float3 _8063 = (_8201.xyz - (_8165 * _8061.w)) * float3(0.5, -0.5, 1.0);
                float _8228 = (_8062.x * _8063.y) - (_8062.y * _8063.x);
                float2 _8260 = select(fast::clamp(float2((_8062.z * _8063.y) - (_8062.y * _8063.z), (_8062.x * _8063.z) - (_8062.z * _8063.x)) / float2(_8228), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8228) < 9.9999999600419720025001879548654e-13));
                float _8277 = (_8058.z - ((_7998 < 0) ? _431.shadow_texel_bias.w : _431.shadow_texel_bias.y)) - dot(abs(_8260), float2(_8095) * 0.550000011920928955078125);
                float _11214;
                if ((_446.up_pcss.w > 0.0) && (_7998 <= 0))
                {
                    float _11209;
                    float _11210;
                    _11210 = 0.0;
                    _11209 = 0.0;
                    float _11550;
                    float _11551;
                    for (int _11208 = 0; _11208 < 16; _11210 = _11551, _11209 = _11550, _11208++)
                    {
                        float _8406 = (float(_11208) * 2.3999631404876708984375) + _7933;
                        float2 _8295 = (float2(cos(_8406), sin(_8406)) * sqrt((float(_11208) + 0.5) * 0.0625)) * (6.0 * _8095);
                        float2 _8298 = _8170 + _8295;
                        float _11220;
                        do
                        {
                            if (_7998 < 0)
                            {
                                _11220 = spot_depth.sample(spot_samp, _8298, level(0.0)).x;
                                break;
                            }
                            float3 _8441 = float3(_8298, float(_7998));
                            _11220 = sun_depth.sample(sun_samp, _8441.xy, uint(rint(_8441.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_11220 < (_8277 + dot(_8260, _8295)))
                        {
                            _11551 = _11210 + ((_7998 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11220 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _431.lamp_pos_radius[min(5u, _431.shadow_lamp)].w)))))) : _11220);
                            _11550 = _11209 + 1.0;
                        }
                        else
                        {
                            _11551 = _11210;
                            _11550 = _11209;
                        }
                    }
                    float _11215;
                    if (_11209 > 0.0)
                    {
                        float _8340 = _11210 / _11209;
                        _11215 = fast::clamp(0.800000011920928955078125 + (((_7998 < 0) ? ((_8057.w - _8340) / fast::max(_8340, 0.1500000059604644775390625)) : ((_8058.z - _8340) / length(_7949[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _11215 = 1.7000000476837158203125;
                    }
                    _11214 = _11215;
                }
                else
                {
                    _11214 = 1.7000000476837158203125;
                }
                float _11212;
                _11212 = 0.0;
                float _8390;
                for (int _11211 = 0; _11211 < 16; _11212 = _8390, _11211++)
                {
                    float _8453 = (float(_11211) * 2.3999631404876708984375) + _7933;
                    float2 _8377 = (float2(cos(_8453), sin(_8453)) * sqrt((float(_11211) + 0.5) * 0.0625)) * (_8095 * _11214);
                    float2 _8385 = _8170 + _8377;
                    float _11217;
                    do
                    {
                        if (_7998 < 0)
                        {
                            _11217 = spot_depth.sample(spot_samp, _8385, level(0.0)).x;
                            break;
                        }
                        float3 _8488 = float3(_8385, float(_7998));
                        _11217 = sun_depth.sample(sun_samp, _8488.xy, uint(rint(_8488.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _8390 = _11212 + step(_8277 + dot(_8260, _8377), _11217);
                }
                _11225 = _11212 * 0.0625;
                break;
            } while(false);
            float _8021 = smoothstep(_446.splits[_7998] * 0.89999997615814208984375, _446.splits[_7998], _7977);
            float _11256;
            if (_8021 > 0.0)
            {
                float _11255;
                if (_7998 < 3)
                {
                    int _8029 = _7998 + 1;
                    int _8031 = _7998 + 1;
                    float4x4 _7959 = transpose(_446.cascade_vp[_8031]);
                    float _11244;
                    do
                    {
                        float _8538 = (_8029 < 0) ? _431.shadow_texel_bias.z : _431.shadow_texel_bias.x;
                        float _11226;
                        if (_8029 < 0)
                        {
                            float _8550 = fast::max(_431.lamp_dir_outer[_431.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _11226 = (((fast::max(0.0, (_446.cascade_vp[_8031] * float4(in.v_world_pos, 1.0)).w) * _8538) * 2.0) * sqrt(fast::clamp(1.0 - (_8550 * _8550), 0.0, 1.0))) / _8550;
                        }
                        else
                        {
                            _11226 = _446.world_texel[max(0, _8029)];
                        }
                        float4 _8597 = _446.cascade_vp[_8031] * float4(in.v_world_pos + (_4150 * ((_11226 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4150, _431.sun_dir_and_intensity.xyz) * dot(_4150, _431.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _8500 = _8597;
                        if (_8500.w <= 0.0)
                        {
                            _11244 = 1.0;
                            break;
                        }
                        float3 _8608 = _8597.xyz / float3(_8500.w);
                        float3 _8501 = _8608;
                        float2 _8613 = (_8608.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_8613 < float2(0.0)) || any(_8613 > float2(1.0))) || (_8501.z < 0.0)) || (_8501.z > 1.0))
                        {
                            _11244 = 1.0;
                            break;
                        }
                        float4 _8637 = _446.cascade_vp[_8031] * float4(_4144, 0.0);
                        float4 _8503 = _8637;
                        float4 _8644 = _446.cascade_vp[_8031] * float4(_4147, 0.0);
                        float4 _8504 = _8644;
                        float3 _8505 = (_8637.xyz - (_8608 * _8503.w)) * float3(0.5, -0.5, 1.0);
                        float3 _8506 = (_8644.xyz - (_8608 * _8504.w)) * float3(0.5, -0.5, 1.0);
                        float _8671 = (_8505.x * _8506.y) - (_8505.y * _8506.x);
                        float2 _8703 = select(fast::clamp(float2((_8505.z * _8506.y) - (_8505.y * _8506.z), (_8505.x * _8506.z) - (_8505.z * _8506.x)) / float2(_8671), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8671) < 9.9999999600419720025001879548654e-13));
                        float _8720 = (_8501.z - ((_8029 < 0) ? _431.shadow_texel_bias.w : _431.shadow_texel_bias.y)) - dot(abs(_8703), float2(_8538) * 0.550000011920928955078125);
                        float _11233;
                        if ((_446.up_pcss.w > 0.0) && (_8029 <= 0))
                        {
                            float _11228;
                            float _11229;
                            _11229 = 0.0;
                            _11228 = 0.0;
                            float _11555;
                            float _11556;
                            for (int _11227 = 0; _11227 < 16; _11229 = _11556, _11228 = _11555, _11227++)
                            {
                                float _8849 = (float(_11227) * 2.3999631404876708984375) + _7933;
                                float2 _8738 = (float2(cos(_8849), sin(_8849)) * sqrt((float(_11227) + 0.5) * 0.0625)) * (6.0 * _8538);
                                float2 _8741 = _8613 + _8738;
                                float _11239;
                                do
                                {
                                    if (_8029 < 0)
                                    {
                                        _11239 = spot_depth.sample(spot_samp, _8741, level(0.0)).x;
                                        break;
                                    }
                                    float3 _8884 = float3(_8741, float(_8029));
                                    _11239 = sun_depth.sample(sun_samp, _8884.xy, uint(rint(_8884.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_11239 < (_8720 + dot(_8703, _8738)))
                                {
                                    _11556 = _11229 + ((_8029 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11239 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _431.lamp_pos_radius[min(5u, _431.shadow_lamp)].w)))))) : _11239);
                                    _11555 = _11228 + 1.0;
                                }
                                else
                                {
                                    _11556 = _11229;
                                    _11555 = _11228;
                                }
                            }
                            float _11234;
                            if (_11228 > 0.0)
                            {
                                float _8783 = _11229 / _11228;
                                _11234 = fast::clamp(0.800000011920928955078125 + (((_8029 < 0) ? ((_8500.w - _8783) / fast::max(_8783, 0.1500000059604644775390625)) : ((_8501.z - _8783) / length(_7959[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11234 = 1.7000000476837158203125;
                            }
                            _11233 = _11234;
                        }
                        else
                        {
                            _11233 = 1.7000000476837158203125;
                        }
                        float _11231;
                        _11231 = 0.0;
                        float _8833;
                        for (int _11230 = 0; _11230 < 16; _11231 = _8833, _11230++)
                        {
                            float _8896 = (float(_11230) * 2.3999631404876708984375) + _7933;
                            float2 _8820 = (float2(cos(_8896), sin(_8896)) * sqrt((float(_11230) + 0.5) * 0.0625)) * (_8538 * _11233);
                            float2 _8828 = _8613 + _8820;
                            float _11236;
                            do
                            {
                                if (_8029 < 0)
                                {
                                    _11236 = spot_depth.sample(spot_samp, _8828, level(0.0)).x;
                                    break;
                                }
                                float3 _8931 = float3(_8828, float(_8029));
                                _11236 = sun_depth.sample(sun_samp, _8931.xy, uint(rint(_8931.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _8833 = _11231 + step(_8720 + dot(_8703, _8820), _11236);
                        }
                        _11244 = _11231 * 0.0625;
                        break;
                    } while(false);
                    _11255 = _11244;
                }
                else
                {
                    _11255 = 1.0;
                }
                _11256 = mix(_11225, _11255, _8021);
            }
            else
            {
                _11256 = _11225;
            }
            _11257 = _11256;
            break;
        } while(false);
        _11258 = _11257;
    }
    else
    {
        _11258 = 1.0;
    }
    float _11259;
    if ((_431.flags & 32u) != 0u)
    {
        _11259 = _11258 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _431.inv_screen), level(0.0)).x;
    }
    else
    {
        _11259 = _11258;
    }
    float3 _9183;
    float _4680 = _11259 * mix(1.0, fast::clamp((fast::clamp(dot(_11202, _431.sun_dir_and_intensity.xyz), 0.0, 1.0) + ((2.0 * _11286) * _11286)) - 1.0, 0.0, 1.0), 0.75);
    float _8975 = fast::clamp(dot(_11202, _431.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _8979 = fast::max(dot(_11202, _4490), 9.9999997473787516355514526367188e-05);
    float3 _8992 = (_4490 + _431.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4490 + _431.sun_dir_and_intensity.xyz, _4490 + _431.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _8996 = fast::clamp(dot(_11202, _8992), 0.0, 1.0);
    float _8999 = _4482 * _4482;
    float _9002 = _8999 * _8999;
    float _9012 = (1.0 - (_8996 * _8996)) + ((_8996 * _8996) * _9002);
    do
    {
        float3 _9105 = fast::clamp(_4516, float3(0.0), float3(1.0));
        float _9109 = 1.0 / (1.0 + (0.2877933979034423828125 * _4482));
        float _9114 = _9109 * (1.0 + (0.072488211095333099365234375 * _4482));
        float _9190 = 1.0 - _8979;
        float _9147 = dot(_4490, _431.sun_dir_and_intensity.xyz) - (_8979 * _8975);
        float _9211 = 1.0 - _8975;
        _9183 = (((_9105 * _9109) * (1.0 + (_4482 * ((_9147 > 0.0) ? (_9147 / fast::max(fast::max(_8979, _8975), 9.9999999747524270787835121154785e-07)) : _9147)))) + ((((((_9105 * _9105) * _9114) / fast::max(float3(1.0) - (_9105 * (1.0 - _9114)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_9109 * (1.0 + ((_4482 * _9190) * (0.057108528912067413330078125 + (_9190 * (0.4918818771839141845703125 + (_9190 * ((-0.332181453704833984375) + (_9190 * 0.071442998945713043212890625))))))))))) * (1.0 - (_9109 * (1.0 + ((_4482 * _9211) * (0.057108528912067413330078125 + (_9211 * (0.4918818771839141845703125 + (_9211 * ((-0.332181453704833984375) + (_9211 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _9114, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _4700 = ((((((float3(1.0) - _4566) * _9183) + (((_11205 + ((float3(1.0) - _11205) * powr(1.0 - fast::clamp(dot(_4490, _8992), 0.0, 1.0), 5.0))) * ((_9002 / ((3.1415927410125732421875 * _9012) * _9012)) * (0.5 / fast::max((_8975 * sqrt(((_8979 * _8979) * (1.0 - _9002)) + _9002)) + (_8979 * sqrt(((_8975 * _8975) * (1.0 - _9002)) + _9002)), 9.9999999747524270787835121154785e-07)))) * _4539)) * _8975) * _431.sun_color.xyz) * _431.sun_dir_and_intensity.w) * _4680;
    float3 _11424;
    if (_4018.y > 0.0)
    {
        float3 _9271 = floor((in.v_world_pos + (_4490 * 0.0599999986588954925537109375)) * 32.0);
        float3 _9232 = _9271;
        float3 _9309 = fract((_9271.xz + (float2(7.099999904632568359375, 5.30000019073486328125) * _9232.y)).xyx * 0.103100001811981201171875);
        float3 _9303 = _9309 + float3(dot(_9309, _9309.yzx + float3(33.3300018310546875)));
        _11424 = _4700 + ((((((float3(0.64999997615814208984375, 0.800000011920928955078125, 1.0) * ((0.0599999986588954925537109375 * fast::clamp((dot(_11202, _431.sun_dir_and_intensity.xyz) + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0)) + (0.0900000035762786865234375 * powr(1.0 - fast::clamp(dot(_11202, _4490), 0.0, 1.0), 3.0)))) + float3((powr(fract((_9303.x + _9303.y) * _9303.z), 36.0) * powr(fast::clamp(dot(_11202, (_4490 + _431.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4490 + _431.sun_dir_and_intensity.xyz, _4490 + _431.sun_dir_and_intensity.xyz), 9.9999999747524270787835121154785e-07))), 0.0, 1.0), 10.0)) * (1.0 - smoothstep(0.014999999664723873138427734375, 0.04500000178813934326171875, _4407)))) * _4018.y) * _431.sun_color.xyz) * _431.sun_dir_and_intensity.w) * _11259);
    }
    else
    {
        _11424 = _4700;
    }
    float3 _11423;
    if ((_431.flags & 8u) != 0u)
    {
        float3 _11425;
        _11425 = _11424;
        float3 _4773;
        for (uint _11335 = 0u; _11335 < min(6u, _431.lamp_count); _11425 = _4773, _11335++)
        {
            float3 _9354 = _431.lamp_pos_radius[_11335].xyz - in.v_world_pos;
            float _9358 = fast::max(dot(_9354, _9354), 9.9999999747524270787835121154785e-07);
            float3 _9362 = _9354 * rsqrt(_9358);
            float _9371 = _9358 / fast::max(_431.lamp_pos_radius[_11335].w * _431.lamp_pos_radius[_11335].w, 9.9999999747524270787835121154785e-07);
            float _9376 = fast::clamp(1.0 - (_9371 * _9371), 0.0, 1.0);
            float _9382 = (_9376 * _9376) / fast::max(_9358, 0.00999999977648258209228515625);
            float _11467;
            if (_431.lamp_inner_spot[_11335].y > 0.5)
            {
                float _9408 = _9382 * smoothstep(_431.lamp_dir_outer[_11335].w, fast::max(_431.lamp_dir_outer[_11335].w + 9.9999997473787516355514526367188e-06, _431.lamp_inner_spot[_11335].x), dot(-_9362, _431.lamp_dir_outer[_11335].xyz));
                float _11468;
                if (_11335 == _431.shadow_lamp)
                {
                    float _11457;
                    do
                    {
                        float _9498 = fast::max(_431.lamp_dir_outer[_431.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _9545 = _431.spot_light_vp * float4(in.v_world_pos + (_4150 * ((((((fast::max(0.0, (_431.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _431.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_9498 * _9498), 0.0, 1.0))) / _9498) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4150, _9362) * dot(_4150, _9362)), 0.0, 1.0)))), 1.0);
                        float4 _9448 = _9545;
                        if (_9448.w <= 0.0)
                        {
                            _11457 = 1.0;
                            break;
                        }
                        float3 _9556 = _9545.xyz / float3(_9448.w);
                        float3 _9449 = _9556;
                        float2 _9561 = (_9556.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_9561 < float2(0.0)) || any(_9561 > float2(1.0))) || (_9449.z < 0.0)) || (_9449.z > 1.0))
                        {
                            _11457 = 1.0;
                            break;
                        }
                        float4 _9585 = _431.spot_light_vp * float4(_4144, 0.0);
                        float4 _9451 = _9585;
                        float4 _9592 = _431.spot_light_vp * float4(_4147, 0.0);
                        float4 _9452 = _9592;
                        float3 _9453 = (_9585.xyz - (_9556 * _9451.w)) * float3(0.5, -0.5, 1.0);
                        float3 _9454 = (_9592.xyz - (_9556 * _9452.w)) * float3(0.5, -0.5, 1.0);
                        float _9619 = (_9453.x * _9454.y) - (_9453.y * _9454.x);
                        float2 _9651 = select(fast::clamp(float2((_9453.z * _9454.y) - (_9453.y * _9454.z), (_9453.x * _9454.z) - (_9453.z * _9454.x)) / float2(_9619), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_9619) < 9.9999999600419720025001879548654e-13));
                        float _9668 = (_9449.z - _431.shadow_texel_bias.w) - dot(abs(_9651), float2(_431.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _11446;
                        if (_446.up_pcss.w > 0.0)
                        {
                            float _11441;
                            float _11442;
                            _11442 = 0.0;
                            _11441 = 0.0;
                            float _11606;
                            float _11607;
                            for (int _11440 = 0; _11440 < 16; _11442 = _11607, _11441 = _11606, _11440++)
                            {
                                float _9822;
                                float _9797 = (float(_11440) * 2.3999631404876708984375) + _7933;
                                float2 _9686 = (float2(cos(_9797), sin(_9797)) * sqrt((float(_11440) + 0.5) * 0.0625)) * (6.0 * _431.shadow_texel_bias.z);
                                do
                                {
                                    _9822 = spot_depth.sample(spot_samp, (_9561 + _9686), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_9822 < (_9668 + dot(_9651, _9686)))
                                {
                                    _11607 = _11442 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9822 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _431.lamp_pos_radius[min(5u, _431.shadow_lamp)].w))))));
                                    _11606 = _11441 + 1.0;
                                }
                                else
                                {
                                    _11607 = _11442;
                                    _11606 = _11441;
                                }
                            }
                            float _11447;
                            if (_11441 > 0.0)
                            {
                                float _9731 = _11442 / _11441;
                                _11447 = fast::clamp(0.800000011920928955078125 + (((_9448.w - _9731) / fast::max(_9731, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11447 = 1.7000000476837158203125;
                            }
                            _11446 = _11447;
                        }
                        else
                        {
                            _11446 = 1.7000000476837158203125;
                        }
                        float _11444;
                        _11444 = 0.0;
                        float _9781;
                        for (int _11443 = 0; _11443 < 16; _11444 = _9781, _11443++)
                        {
                            float _9869;
                            float _9844 = (float(_11443) * 2.3999631404876708984375) + _7933;
                            float2 _9768 = (float2(cos(_9844), sin(_9844)) * sqrt((float(_11443) + 0.5) * 0.0625)) * (_431.shadow_texel_bias.z * _11446);
                            do
                            {
                                _9869 = spot_depth.sample(spot_samp, (_9561 + _9768), level(0.0)).x;
                                break;
                            } while(false);
                            _9781 = _11444 + step(_9668 + dot(_9651, _9768), _9869);
                        }
                        _11457 = _11444 * 0.0625;
                        break;
                    } while(false);
                    _11468 = _9408 * _11457;
                }
                else
                {
                    _11468 = _9408;
                }
                _11467 = _11468;
            }
            else
            {
                _11467 = _9382;
            }
            float4 _9344 = _431.lamp_color_intensity[_11335];
            float3 _9346 = (_431.lamp_color_intensity[_11335].xyz * _9344.w) * _11467;
            float _11469;
            do
            {
                if (_431.lamp_inner_spot[_11335].z <= 0.0)
                {
                    _11469 = 1.0;
                    break;
                }
                _11469 = _431.lamp_inner_spot[_11335].z / fast::max(_431.lamp_inner_spot[_11335].z, fast::max(_9346.x, fast::max(_9346.y, _9346.z)));
                break;
            } while(false);
            float3 _10144;
            float _9936 = fast::clamp(dot(_11202, _9362), 0.0, 1.0);
            float _9940 = fast::max(dot(_11202, _4490), 9.9999997473787516355514526367188e-05);
            float3 _9953 = (_4490 + _9362) * rsqrt(fast::max(dot(_4490 + _9362, _4490 + _9362), 9.9999999392252902907785028219223e-09));
            float _9957 = fast::clamp(dot(_11202, _9953), 0.0, 1.0);
            float _9960 = _4482 * _4482;
            float _9963 = _9960 * _9960;
            float _9973 = (1.0 - (_9957 * _9957)) + ((_9957 * _9957) * _9963);
            do
            {
                float3 _10066 = fast::clamp(_4516, float3(0.0), float3(1.0));
                float _10070 = 1.0 / (1.0 + (0.2877933979034423828125 * _4482));
                float _10075 = _10070 * (1.0 + (0.072488211095333099365234375 * _4482));
                float _10151 = 1.0 - _9940;
                float _10108 = dot(_4490, _9362) - (_9940 * _9936);
                float _10172 = 1.0 - _9936;
                _10144 = (((_10066 * _10070) * (1.0 + (_4482 * ((_10108 > 0.0) ? (_10108 / fast::max(fast::max(_9940, _9936), 9.9999999747524270787835121154785e-07)) : _10108)))) + ((((((_10066 * _10066) * _10075) / fast::max(float3(1.0) - (_10066 * (1.0 - _10075)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_10070 * (1.0 + ((_4482 * _10151) * (0.057108528912067413330078125 + (_10151 * (0.4918818771839141845703125 + (_10151 * ((-0.332181453704833984375) + (_10151 * 0.071442998945713043212890625))))))))))) * (1.0 - (_10070 * (1.0 + ((_4482 * _10172) * (0.057108528912067413330078125 + (_10172 * (0.4918818771839141845703125 + (_10172 * ((-0.332181453704833984375) + (_10172 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _10075, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            float3 _4766 = ((((((float3(1.0) - _4566) * _10144) + (((_11205 + ((float3(1.0) - _11205) * powr(1.0 - fast::clamp(dot(_4490, _9953), 0.0, 1.0), 5.0))) * ((_9963 / ((3.1415927410125732421875 * _9973) * _9973)) * (0.5 / fast::max((_9936 * sqrt(((_9940 * _9940) * (1.0 - _9963)) + _9963)) + (_9940 * sqrt(((_9936 * _9936) * (1.0 - _9963)) + _9963)), 9.9999999747524270787835121154785e-07)))) * _4539)) * _9936) * _431.lamp_color_intensity[_11335].xyz) * _431.lamp_color_intensity[_11335].w) * (_11467 * _11469);
            float3 _4100 = _4766;
            float _11508;
            do
            {
                if (_431.lamp_inner_spot[_11335].z <= 0.0)
                {
                    _11508 = 1.0;
                    break;
                }
                _11508 = _431.lamp_inner_spot[_11335].z / fast::max(_431.lamp_inner_spot[_11335].z, fast::max(_4100.x, fast::max(_4100.y, _4100.z)));
                break;
            } while(false);
            _4773 = _11425 + (_4766 * _11508);
        }
        _11423 = _11425;
    }
    else
    {
        _11423 = _11424;
    }
    float3 _4798 = select(float3(_11286), float3(_11286) / fast::max(float3(1.0) - (fast::clamp(_4516, float3(0.0), float3(1.0)) * (1.0 - _11286)), float3(9.9999997473787516355514526367188e-06)), bool3(_446.features.x > 0.0));
    float _4811 = fast::clamp((powr(fast::max(_4494 + _11286, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _4482) - 1.0)) - 1.0) + _11286, 0.0, 1.0);
    float3 _4815 = reflect(-_4490, _11202);
    float3 _11418;
    if ((_431.flags & 16u) != 0u)
    {
        float3 _4830 = env_tex.sample(env_samp, _4815, level(_4482 * _431.max_lod)).xyz;
        float3 _11408;
        do
        {
            if (_431.weather.w <= 0.0)
            {
                _11408 = _4830;
                break;
            }
            _11408 = mix(_4830, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4830, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_431.weather.w));
            break;
        } while(false);
        float3 _4108 = _11348;
        float3 _10328 = ((((_431.sh[0].xyz * 0.2820949852466583251953125) + ((((_431.sh[1].xyz * _4108.y) + (_431.sh[2].xyz * _4108.z)) + (_431.sh[3].xyz * _4108.x)) * 0.48860299587249755859375)) + (((((_431.sh[4].xyz * _4108.x) * _4108.y) + ((_431.sh[5].xyz * _4108.y) * _4108.z)) + ((_431.sh[7].xyz * _4108.x) * _4108.z)) * 1.09254801273345947265625)) + ((_431.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _4108.z) * _4108.z) - 1.0))) + ((_431.sh[8].xyz * 0.546274006366729736328125) * ((_4108.x * _4108.x) - (_4108.y * _4108.y)));
        float3 _10329 = fast::max(float3(0.0), _10328);
        float3 _11410;
        do
        {
            if (_431.weather.w <= 0.0)
            {
                _11410 = _10329;
                break;
            }
            _11410 = mix(_10329, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_10329, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_431.weather.w));
            break;
        } while(false);
        float3 _10411;
        float3 _4843 = (_11410 * _431.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _10375 = fast::clamp(_4516, float3(0.0), float3(1.0));
            float _10379 = 1.0 / (1.0 + (0.2877933979034423828125 * _4482));
            float _10384 = _10379 * (1.0 + (0.072488211095333099365234375 * _4482));
            float _10460 = 1.0 - _4494;
            float _10476 = _10379 * (1.0 + ((_4482 * _10460) * (0.057108528912067413330078125 + (_10460 * (0.4918818771839141845703125 + (_10460 * ((-0.332181453704833984375) + (_10460 * 0.071442998945713043212890625))))))));
            _10411 = (_10375 * _10476) + ((((_10375 * _10375) * _10384) / fast::max(float3(1.0) - (_10375 * (1.0 - _10384)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _10476));
            break;
        } while(false);
        _11418 = (((_4843 * _10411) * (float3(1.0) - _4566)) * _4798) + ((((_11408 * _431.ibl_strength) * _4547) + (_4843 * fast::max(float3(0.0), _4566 - _4547))) * _4811);
    }
    else
    {
        float3 _4116 = _11348;
        float3 _10513 = mix(_431.hemi_ground.xyz, _431.hemi_sky.xyz, float3((_4116.y * 0.5) + 0.5));
        float3 _11371;
        do
        {
            if (_431.weather.w <= 0.0)
            {
                _11371 = _10513;
                break;
            }
            _11371 = mix(_10513, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_10513, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_431.weather.w));
            break;
        } while(false);
        float3 _4117 = _4815;
        float3 _10553 = mix(_431.hemi_ground.xyz, _431.hemi_sky.xyz, float3((_4117.y * 0.5) + 0.5));
        float3 _11401;
        do
        {
            if (_431.weather.w <= 0.0)
            {
                _11401 = _10553;
                break;
            }
            _11401 = mix(_10553, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_10553, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_431.weather.w));
            break;
        } while(false);
        _11418 = ((_11371 * _4516) * _4798) + (((_11401 * mix(0.25 * _11197, 1.0, _4018.x)) * (_11205 + ((float3(1.0) - _11205) * powr(1.0 - fast::clamp(_4494, 0.0, 1.0), 5.0)))) * _4811);
    }
    float _4909 = smoothstep(0.039999999105930328369140625, 0.1599999964237213134765625, _4011.y - fast::max(_4011.x, _4011.z));
    float3 _4124 = _11202;
    float3 _11434;
    do
    {
        if (_431.art_shadow_rim.w <= 0.0)
        {
            _11434 = float3(0.0);
            break;
        }
        float _10633 = 1.0 - fast::clamp(dot(_11202, _4490), 0.0, 1.0);
        _11434 = _431.art_rim_foliage.xyz * ((((((_431.art_shadow_rim.w * ((_10633 * _10633) * _10633)) * (0.25 + (0.75 * fast::clamp((dot(_11202, _431.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_4124.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_431.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_4680, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_11286, 0.0, 1.0)));
        break;
    } while(false);
    float3 _11436;
    do
    {
        if ((_431.art_rim_foliage.w <= 0.0) || (_4909 <= 0.0))
        {
            _11436 = float3(0.0);
            break;
        }
        float _10712 = dot(_11202, _431.sun_dir_and_intensity.xyz);
        float _10725 = fast::clamp(dot(_4490, -_431.sun_dir_and_intensity.xyz), 0.0, 1.0);
        _11436 = ((fast::max(_4011, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_431.sun_color.xyz * fast::max(_431.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_431.art_rim_foliage.w * _4909) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_10712 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_10712, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_10725 * _10725) * sqrt(_10725))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_4680, 0.0, 1.0))) * 0.3183098733425140380859375);
        break;
    } while(false);
    float3 _4933 = ((_11423 + (_11418 * mix(_431.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(dot(_11202, _431.sun_dir_and_intensity.xyz) * 2.5, 0.0, 1.0) * fast::clamp(_4680, 0.0, 1.0))))) + (_11434 * 0.550000011920928955078125)) + (_11436 * 0.449999988079071044921875);
    float3 _4137 = _4488;
    float3 _11438;
    do
    {
        float _10788 = fast::clamp(_431.art_haze_amount.w, 0.0, 1.0);
        if (_10788 > 0.0)
        {
            float _10794 = fast::max(_446.forward_falloff.w, 0.0);
            float _10800 = fast::clamp((-_4137.y) * _10794, -40.0, 40.0);
            float _10865 = fast::clamp(dot(-_4490, _431.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _10868 = _10865 * _10865;
            float _10871 = _10868 * _10868;
            _11438 = mix((mix(select(_431.art_haze_amount.xyz, _431.fog_color_density.xyz, bool3((_431.flags & 1u) != 0u)), _431.art_haze_amount.xyz, float3(_10788)) + (((_431.sun_color.xyz * fast::min(fast::max(_431.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_10871 * _10871))) * 1.0, _4933, float3(exp(-fast::clamp((((((((_431.flags & 1u) != 0u) ? fast::max(_431.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _10788))) + (_10788 * 0.02199999988079071044921875)) * exp(fast::clamp((_446.right_base.w - _431.camera_pos.y) * _10794, -40.0, 40.0))) * length(_4488)) * ((abs(_10800) < 0.001000000047497451305389404296875) ? (1.0 - (_10800 * 0.5)) : ((1.0 - exp(-_10800)) / _10800)), 0.0, 60.0))));
            break;
        }
        float3 _11437;
        if (((_431.flags & 1u) != 0u) && (_431.fog_color_density.w > 0.0))
        {
            float _10915 = fast::max(_446.forward_falloff.w, 0.0);
            float _10921 = fast::clamp((-_4137.y) * _10915, -40.0, 40.0);
            _11437 = mix((_431.fog_color_density.xyz + (((_431.sun_color.xyz * _431.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4490, _431.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _4933, float3(exp(((-(_431.fog_color_density.w * exp(fast::clamp((_446.right_base.w - _431.camera_pos.y) * _10915, -40.0, 40.0)))) * length(_4488)) * ((abs(_10921) < 0.001000000047497451305389404296875) ? (1.0 - (_10921 * 0.5)) : ((1.0 - exp(-_10921)) / _10921)))));
        }
        else
        {
            _11437 = _4933;
        }
        _11438 = _11437;
        break;
    } while(false);
    out._entryPointOutput = float4(_11438, 1.0);
    return out;
}
