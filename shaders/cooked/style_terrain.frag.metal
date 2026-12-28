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
    float3 _4118 = dfdx(in.v_world_pos);
    float3 _4017 = _4118;
    float3 _4121 = dfdy(in.v_world_pos);
    float3 _4018 = _4121;
    float3 _4124 = fast::normalize(in.v_world_normal);
    float3 _4019 = _4124;
    float2 _4127 = dfdx(in.v_uv);
    float2 _4130 = dfdy(in.v_uv);
    int _4134 = int(_2738.cliff_params.x + 0.5);
    float _4147 = (_4134 < 4) ? smoothstep(_2738.cliff_params.y, _2738.cliff_params.z, 1.0 - fast::clamp(_4019.y, 0.0, 1.0)) : 0.0;
    float3 _11077 = float3(0.0);
    float4 _4153 = fast::max(in.v_splat, float4(0.0));
    float4 _4161 = _4153 * ((1.0 - _4147) / fast::max(dot(_4153, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float4 _4026 = _4161;
    float3 _11174;
    float3 _11175;
    _11175 = float3(0.0);
    _11174 = float3(0.0);
    float3 _4445;
    float3 _11498;
    float3 _11500;
    for (int _11173 = 0; _11173 < 4; _11175 = _11500, _11174 = _11498, _11173++)
    {
        float2 _4174 = in.v_uv * _2738.uv_scales[_11173];
        float2 _4177 = _4127 * _2738.uv_scales[_11173];
        float2 _4180 = _4130 * _2738.uv_scales[_11173];
        float3 _11499;
        do
        {
            if (_4026[_11173] < 0.00200000009499490261077880859375)
            {
                _11500 = _11175;
                _11499 = _11077;
                _11498 = _11174;
                break;
            }
            float3 _11487;
            float3 _11491;
            if (_2738.detail.z > 0.5)
            {
                float2 _4612 = (_4174 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4614 = floor(_4612);
                float2 _4587 = fract(_4612);
                float3 _11479;
                float2 _11480;
                float2 _11481;
                float2 _11482;
                if ((_4587.x + _4587.y) < 1.0)
                {
                    _11482 = _4614 + float2(0.0, 1.0);
                    _11481 = _4614 + float2(1.0, 0.0);
                    _11480 = _4614;
                    _11479 = float3((1.0 - _4587.x) - _4587.y, _4587.x, _4587.y);
                }
                else
                {
                    _11482 = _4614 + float2(1.0, 0.0);
                    _11481 = _4614 + float2(0.0, 1.0);
                    _11480 = _4614 + float2(1.0);
                    _11479 = float3((_4587.x + _4587.y) - 1.0, 1.0 - _4587.x, 1.0 - _4587.y);
                }
                float3 _4665 = powr(fast::max(_11479, float3(9.9999997473787516355514526367188e-05)), float3(_2738.detail.z));
                float3 _4592 = _4665;
                _4592 = _4665 / float3(fast::max((_4592.x + _4592.y) + _4592.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4681 = spvUnsafeArray<float2, 3>({ _11480, _11481, _11482 });
                spvUnsafeArray<float2, 3> _4593 = _4681;
                spvUnsafeArray<float, 3> _4688 = spvUnsafeArray<float, 3>({ _4592.x, _4592.y, _4592.z });
                spvUnsafeArray<float, 3> _4594 = _4688;
                float _4690 = fast::clamp(_2738.detail.w, 0.0, 1.0);
                float3 _11484;
                float3 _11485;
                float3 _11486;
                _11486 = float3(0.0);
                _11485 = float3(0.0);
                _11484 = float3(0.0);
                float3 _4747;
                float3 _4761;
                float3 _4804;
                for (int _11483 = 0; _11483 < 3; _11486 = _4804, _11485 = _4761, _11484 = _4747, _11483++)
                {
                    float2 _4820 = fract(sin(float2(dot(_4593[_11483], float2(127.09999847412109375, 311.70001220703125)), dot(_4593[_11483], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4597 = _4820;
                    float _4704 = (_4597.x * 6.283185482025146484375) * _4690;
                    float _4706 = cos(_4704);
                    float _4708 = sin(_4704);
                    float2x2 _4716 = float2x2(float2(_4706, -_4708), float2(_4708, _4706));
                    float2 _4724 = _4177 * _4716;
                    float2 _4727 = _4180 * _4716;
                    float3 _4733 = float3((_4174 * _4716) + _4820, float(_11173));
                    _4747 = _11484 + (albedo_array.sample(albedo_samp, _4733.xy, uint(rint(_4733.z)), gradient2d(_4724, _4727)).xyz * _4594[_11483]);
                    _4761 = _11485 + (orm_array.sample(orm_samp, _4733.xy, uint(rint(_4733.z)), gradient2d(_4724, _4727)).xyz * _4594[_11483]);
                    float3 _4607 = (normal_array.sample(normal_samp, _4733.xy, uint(rint(_4733.z)), gradient2d(_4724, _4727)).xyz * 2.0) - float3(1.0);
                    _4804 = _11486 + (float3((_4706 * _4607.x) + (_4708 * _4607.y), ((-_4708) * _4607.x) + (_4706 * _4607.y), _4607.z) * _4594[_11483]);
                }
                _4445 = _11486;
                _11491 = _11485;
                _11487 = _11484;
            }
            else
            {
                float3 _4484 = float3(_4174, float(_11173));
                _4445 = (normal_array.sample(normal_samp, _4484.xy, uint(rint(_4484.z)), gradient2d(_4177, _4180)).xyz * 2.0) - float3(1.0);
                _11491 = orm_array.sample(orm_samp, _4484.xy, uint(rint(_4484.z)), gradient2d(_4177, _4180)).xyz;
                _11487 = albedo_array.sample(albedo_samp, _4484.xy, uint(rint(_4484.z)), gradient2d(_4177, _4180)).xyz;
            }
            float3 _4534 = _4445;
            float2 _4536 = _4534.xy * _2738.detail.x;
            _4445.x = _4536.x;
            _4445.y = _4536.y;
            float3 _4548 = _4445;
            float2 _4550 = _4548.xy + float2(_4124.x, dot(_4124, float3(0.0, 0.0, -1.0)));
            _4445.x = _4550.x;
            _4445.y = _4550.y;
            _4445.z *= abs(_4124.y);
            _11500 = _11175 + ((_2738.tints[_11173].xyz * _4026[_11173]) * _11487);
            _11499 = _11077 + (_11491 * _4026[_11173]);
            _11498 = _11174 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4445.x) + (float3(0.0, 0.0, -1.0) * _4445.y)) + (float3(0.0, 1.0, 0.0) * _4445.z)) * _4026[_11173]);
            break;
        } while(false);
        _11077 = _11499;
    }
    float3 _11242;
    float3 _11243;
    if (_4147 > 0.0)
    {
        float3 _4197 = powr(abs(_4124), float3(4.0));
        float3 _4039 = _4197;
        _4039 = _4197 * (_4147 / ((_4039.x + _4039.y) + _4039.z));
        float _4215 = (_4019.x < 0.0) ? (-1.0) : 1.0;
        float _4219 = (_4019.z < 0.0) ? (-1.0) : 1.0;
        float2 _4230 = float2((-_4215) * in.v_world_pos.z, -in.v_world_pos.y) * _2738.cliff_params.w;
        float2 _4241 = float2((-_4215) * _4017.z, -_4017.y) * _2738.cliff_params.w;
        float2 _4252 = float2((-_4215) * _4018.z, -_4018.y) * _2738.cliff_params.w;
        float3 _4255 = float3(0.0, 0.0, -_4215);
        float3 _4257 = float3(_4215, 0.0, 0.0);
        float3 _11195;
        float3 _11196;
        float3 _11197;
        do
        {
            if (_4039.x < 0.00200000009499490261077880859375)
            {
                _11197 = _11175;
                _11196 = _11077;
                _11195 = _11174;
                break;
            }
            float3 _4824;
            float3 _11184;
            float3 _11188;
            if (_2738.detail.z > 0.5)
            {
                float2 _4991 = (_4230 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4993 = floor(_4991);
                float2 _4966 = fract(_4991);
                float3 _11176;
                float2 _11177;
                float2 _11178;
                float2 _11179;
                if ((_4966.x + _4966.y) < 1.0)
                {
                    _11179 = _4993 + float2(0.0, 1.0);
                    _11178 = _4993 + float2(1.0, 0.0);
                    _11177 = _4993;
                    _11176 = float3((1.0 - _4966.x) - _4966.y, _4966.x, _4966.y);
                }
                else
                {
                    _11179 = _4993 + float2(1.0, 0.0);
                    _11178 = _4993 + float2(0.0, 1.0);
                    _11177 = _4993 + float2(1.0);
                    _11176 = float3((_4966.x + _4966.y) - 1.0, 1.0 - _4966.x, 1.0 - _4966.y);
                }
                float3 _5044 = powr(fast::max(_11176, float3(9.9999997473787516355514526367188e-05)), float3(_2738.detail.z));
                float3 _4971 = _5044;
                _4971 = _5044 / float3(fast::max((_4971.x + _4971.y) + _4971.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5060 = spvUnsafeArray<float2, 3>({ _11177, _11178, _11179 });
                spvUnsafeArray<float2, 3> _4972 = _5060;
                spvUnsafeArray<float, 3> _5067 = spvUnsafeArray<float, 3>({ _4971.x, _4971.y, _4971.z });
                spvUnsafeArray<float, 3> _4973 = _5067;
                float _5069 = fast::clamp(_2738.detail.w, 0.0, 1.0);
                float3 _11181;
                float3 _11182;
                float3 _11183;
                _11183 = float3(0.0);
                _11182 = float3(0.0);
                _11181 = float3(0.0);
                float3 _5126;
                float3 _5140;
                float3 _5183;
                for (int _11180 = 0; _11180 < 3; _11183 = _5183, _11182 = _5140, _11181 = _5126, _11180++)
                {
                    float2 _5199 = fract(sin(float2(dot(_4972[_11180], float2(127.09999847412109375, 311.70001220703125)), dot(_4972[_11180], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4976 = _5199;
                    float _5083 = (_4976.x * 6.283185482025146484375) * _5069;
                    float _5085 = cos(_5083);
                    float _5087 = sin(_5083);
                    float2x2 _5095 = float2x2(float2(_5085, -_5087), float2(_5087, _5085));
                    float2 _5103 = _4241 * _5095;
                    float2 _5106 = _4252 * _5095;
                    float3 _5112 = float3((_4230 * _5095) + _5199, float(_4134));
                    _5126 = _11181 + (albedo_array.sample(albedo_samp, _5112.xy, uint(rint(_5112.z)), gradient2d(_5103, _5106)).xyz * _4973[_11180]);
                    _5140 = _11182 + (orm_array.sample(orm_samp, _5112.xy, uint(rint(_5112.z)), gradient2d(_5103, _5106)).xyz * _4973[_11180]);
                    float3 _4986 = (normal_array.sample(normal_samp, _5112.xy, uint(rint(_5112.z)), gradient2d(_5103, _5106)).xyz * 2.0) - float3(1.0);
                    _5183 = _11183 + (float3((_5085 * _4986.x) + (_5087 * _4986.y), ((-_5087) * _4986.x) + (_5085 * _4986.y), _4986.z) * _4973[_11180]);
                }
                _4824 = _11183;
                _11188 = _11182;
                _11184 = _11181;
            }
            else
            {
                float3 _4863 = float3(_4230, float(_4134));
                _4824 = (normal_array.sample(normal_samp, _4863.xy, uint(rint(_4863.z)), gradient2d(_4241, _4252)).xyz * 2.0) - float3(1.0);
                _11188 = orm_array.sample(orm_samp, _4863.xy, uint(rint(_4863.z)), gradient2d(_4241, _4252)).xyz;
                _11184 = albedo_array.sample(albedo_samp, _4863.xy, uint(rint(_4863.z)), gradient2d(_4241, _4252)).xyz;
            }
            float3 _4913 = _4824;
            float2 _4915 = _4913.xy * _2738.detail.x;
            _4824.x = _4915.x;
            _4824.y = _4915.y;
            float3 _4927 = _4824;
            float2 _4929 = _4927.xy + float2(dot(_4124, _4255), _4124.y);
            _4824.x = _4929.x;
            _4824.y = _4929.y;
            _4824.z *= abs(dot(_4124, _4257));
            _11197 = _11175 + ((_2738.tints[_4134].xyz * _4039.x) * _11184);
            _11196 = _11077 + (_11188 * _4039.x);
            _11195 = _11174 + (fast::normalize(((_4255 * _4824.x) + (float3(0.0, 1.0, 0.0) * _4824.y)) + (_4257 * _4824.z)) * _4039.x);
            break;
        } while(false);
        _11077 = _11196;
        float2 _4274 = float2(_4219 * in.v_world_pos.x, -in.v_world_pos.y) * _2738.cliff_params.w;
        float2 _4284 = float2(_4219 * _4017.x, -_4017.y) * _2738.cliff_params.w;
        float2 _4294 = float2(_4219 * _4018.x, -_4018.y) * _2738.cliff_params.w;
        float3 _4296 = float3(_4219, 0.0, 0.0);
        float3 _4298 = float3(0.0, 0.0, _4219);
        float3 _11217;
        float3 _11218;
        float3 _11219;
        do
        {
            if (_4039.z < 0.00200000009499490261077880859375)
            {
                _11219 = _11197;
                _11218 = _11196;
                _11217 = _11195;
                break;
            }
            float3 _5203;
            float3 _11206;
            float3 _11210;
            if (_2738.detail.z > 0.5)
            {
                float2 _5370 = (_4274 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5372 = floor(_5370);
                float2 _5345 = fract(_5370);
                float3 _11198;
                float2 _11199;
                float2 _11200;
                float2 _11201;
                if ((_5345.x + _5345.y) < 1.0)
                {
                    _11201 = _5372 + float2(0.0, 1.0);
                    _11200 = _5372 + float2(1.0, 0.0);
                    _11199 = _5372;
                    _11198 = float3((1.0 - _5345.x) - _5345.y, _5345.x, _5345.y);
                }
                else
                {
                    _11201 = _5372 + float2(1.0, 0.0);
                    _11200 = _5372 + float2(0.0, 1.0);
                    _11199 = _5372 + float2(1.0);
                    _11198 = float3((_5345.x + _5345.y) - 1.0, 1.0 - _5345.x, 1.0 - _5345.y);
                }
                float3 _5423 = powr(fast::max(_11198, float3(9.9999997473787516355514526367188e-05)), float3(_2738.detail.z));
                float3 _5350 = _5423;
                _5350 = _5423 / float3(fast::max((_5350.x + _5350.y) + _5350.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5439 = spvUnsafeArray<float2, 3>({ _11199, _11200, _11201 });
                spvUnsafeArray<float2, 3> _5351 = _5439;
                spvUnsafeArray<float, 3> _5446 = spvUnsafeArray<float, 3>({ _5350.x, _5350.y, _5350.z });
                spvUnsafeArray<float, 3> _5352 = _5446;
                float _5448 = fast::clamp(_2738.detail.w, 0.0, 1.0);
                float3 _11203;
                float3 _11204;
                float3 _11205;
                _11205 = float3(0.0);
                _11204 = float3(0.0);
                _11203 = float3(0.0);
                float3 _5505;
                float3 _5519;
                float3 _5562;
                for (int _11202 = 0; _11202 < 3; _11205 = _5562, _11204 = _5519, _11203 = _5505, _11202++)
                {
                    float2 _5578 = fract(sin(float2(dot(_5351[_11202], float2(127.09999847412109375, 311.70001220703125)), dot(_5351[_11202], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5355 = _5578;
                    float _5462 = (_5355.x * 6.283185482025146484375) * _5448;
                    float _5464 = cos(_5462);
                    float _5466 = sin(_5462);
                    float2x2 _5474 = float2x2(float2(_5464, -_5466), float2(_5466, _5464));
                    float2 _5482 = _4284 * _5474;
                    float2 _5485 = _4294 * _5474;
                    float3 _5491 = float3((_4274 * _5474) + _5578, float(_4134));
                    _5505 = _11203 + (albedo_array.sample(albedo_samp, _5491.xy, uint(rint(_5491.z)), gradient2d(_5482, _5485)).xyz * _5352[_11202]);
                    _5519 = _11204 + (orm_array.sample(orm_samp, _5491.xy, uint(rint(_5491.z)), gradient2d(_5482, _5485)).xyz * _5352[_11202]);
                    float3 _5365 = (normal_array.sample(normal_samp, _5491.xy, uint(rint(_5491.z)), gradient2d(_5482, _5485)).xyz * 2.0) - float3(1.0);
                    _5562 = _11205 + (float3((_5464 * _5365.x) + (_5466 * _5365.y), ((-_5466) * _5365.x) + (_5464 * _5365.y), _5365.z) * _5352[_11202]);
                }
                _5203 = _11205;
                _11210 = _11204;
                _11206 = _11203;
            }
            else
            {
                float3 _5242 = float3(_4274, float(_4134));
                _5203 = (normal_array.sample(normal_samp, _5242.xy, uint(rint(_5242.z)), gradient2d(_4284, _4294)).xyz * 2.0) - float3(1.0);
                _11210 = orm_array.sample(orm_samp, _5242.xy, uint(rint(_5242.z)), gradient2d(_4284, _4294)).xyz;
                _11206 = albedo_array.sample(albedo_samp, _5242.xy, uint(rint(_5242.z)), gradient2d(_4284, _4294)).xyz;
            }
            float3 _5292 = _5203;
            float2 _5294 = _5292.xy * _2738.detail.x;
            _5203.x = _5294.x;
            _5203.y = _5294.y;
            float3 _5306 = _5203;
            float2 _5308 = _5306.xy + float2(dot(_4124, _4296), _4124.y);
            _5203.x = _5308.x;
            _5203.y = _5308.y;
            _5203.z *= abs(dot(_4124, _4298));
            _11219 = _11197 + ((_2738.tints[_4134].xyz * _4039.z) * _11206);
            _11218 = _11196 + (_11210 * _4039.z);
            _11217 = _11195 + (fast::normalize(((_4296 * _5203.x) + (float3(0.0, 1.0, 0.0) * _5203.y)) + (_4298 * _5203.z)) * _4039.z);
            break;
        } while(false);
        _11077 = _11218;
        float2 _4310 = in.v_world_pos.xz * _2738.cliff_params.w;
        float2 _4314 = _4118.xz * _2738.cliff_params.w;
        float2 _4318 = _4121.xz * _2738.cliff_params.w;
        float3 _11239;
        float3 _11240;
        float3 _11241;
        do
        {
            if (_4039.y < 0.00200000009499490261077880859375)
            {
                _11241 = _11219;
                _11240 = _11218;
                _11239 = _11217;
                break;
            }
            float3 _5582;
            float3 _11228;
            float3 _11232;
            if (_2738.detail.z > 0.5)
            {
                float2 _5749 = (_4310 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5751 = floor(_5749);
                float2 _5724 = fract(_5749);
                float3 _11220;
                float2 _11221;
                float2 _11222;
                float2 _11223;
                if ((_5724.x + _5724.y) < 1.0)
                {
                    _11223 = _5751 + float2(0.0, 1.0);
                    _11222 = _5751 + float2(1.0, 0.0);
                    _11221 = _5751;
                    _11220 = float3((1.0 - _5724.x) - _5724.y, _5724.x, _5724.y);
                }
                else
                {
                    _11223 = _5751 + float2(1.0, 0.0);
                    _11222 = _5751 + float2(0.0, 1.0);
                    _11221 = _5751 + float2(1.0);
                    _11220 = float3((_5724.x + _5724.y) - 1.0, 1.0 - _5724.x, 1.0 - _5724.y);
                }
                float3 _5802 = powr(fast::max(_11220, float3(9.9999997473787516355514526367188e-05)), float3(_2738.detail.z));
                float3 _5729 = _5802;
                _5729 = _5802 / float3(fast::max((_5729.x + _5729.y) + _5729.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5818 = spvUnsafeArray<float2, 3>({ _11221, _11222, _11223 });
                spvUnsafeArray<float2, 3> _5730 = _5818;
                spvUnsafeArray<float, 3> _5825 = spvUnsafeArray<float, 3>({ _5729.x, _5729.y, _5729.z });
                spvUnsafeArray<float, 3> _5731 = _5825;
                float _5827 = fast::clamp(_2738.detail.w, 0.0, 1.0);
                float3 _11225;
                float3 _11226;
                float3 _11227;
                _11227 = float3(0.0);
                _11226 = float3(0.0);
                _11225 = float3(0.0);
                float3 _5884;
                float3 _5898;
                float3 _5941;
                for (int _11224 = 0; _11224 < 3; _11227 = _5941, _11226 = _5898, _11225 = _5884, _11224++)
                {
                    float2 _5957 = fract(sin(float2(dot(_5730[_11224], float2(127.09999847412109375, 311.70001220703125)), dot(_5730[_11224], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5734 = _5957;
                    float _5841 = (_5734.x * 6.283185482025146484375) * _5827;
                    float _5843 = cos(_5841);
                    float _5845 = sin(_5841);
                    float2x2 _5853 = float2x2(float2(_5843, -_5845), float2(_5845, _5843));
                    float2 _5861 = _4314 * _5853;
                    float2 _5864 = _4318 * _5853;
                    float3 _5870 = float3((_4310 * _5853) + _5957, float(_4134));
                    _5884 = _11225 + (albedo_array.sample(albedo_samp, _5870.xy, uint(rint(_5870.z)), gradient2d(_5861, _5864)).xyz * _5731[_11224]);
                    _5898 = _11226 + (orm_array.sample(orm_samp, _5870.xy, uint(rint(_5870.z)), gradient2d(_5861, _5864)).xyz * _5731[_11224]);
                    float3 _5744 = (normal_array.sample(normal_samp, _5870.xy, uint(rint(_5870.z)), gradient2d(_5861, _5864)).xyz * 2.0) - float3(1.0);
                    _5941 = _11227 + (float3((_5843 * _5744.x) + (_5845 * _5744.y), ((-_5845) * _5744.x) + (_5843 * _5744.y), _5744.z) * _5731[_11224]);
                }
                _5582 = _11227;
                _11232 = _11226;
                _11228 = _11225;
            }
            else
            {
                float3 _5621 = float3(_4310, float(_4134));
                _5582 = (normal_array.sample(normal_samp, _5621.xy, uint(rint(_5621.z)), gradient2d(_4314, _4318)).xyz * 2.0) - float3(1.0);
                _11232 = orm_array.sample(orm_samp, _5621.xy, uint(rint(_5621.z)), gradient2d(_4314, _4318)).xyz;
                _11228 = albedo_array.sample(albedo_samp, _5621.xy, uint(rint(_5621.z)), gradient2d(_4314, _4318)).xyz;
            }
            float3 _5671 = _5582;
            float2 _5673 = _5671.xy * _2738.detail.x;
            _5582.x = _5673.x;
            _5582.y = _5673.y;
            float3 _5685 = _5582;
            float2 _5687 = _5685.xy + float2(_4124.x, dot(_4124, float3(0.0, 0.0, -1.0)));
            _5582.x = _5687.x;
            _5582.y = _5687.y;
            _5582.z *= abs(_4124.y);
            _11241 = _11219 + ((_2738.tints[_4134].xyz * _4039.y) * _11228);
            _11240 = _11218 + (_11232 * _4039.y);
            _11239 = _11217 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _5582.x) + (float3(0.0, 0.0, -1.0) * _5582.y)) + (float3(0.0, 1.0, 0.0) * _5582.z)) * _4039.y);
            break;
        } while(false);
        _11077 = _11240;
        _11243 = _11241;
        _11242 = _11239;
    }
    else
    {
        _11243 = _11175;
        _11242 = _11174;
    }
    float3 _4329 = fast::normalize(_11242);
    float _4336 = fast::clamp(_11077.z, 0.0, 1.0);
    float _11244;
    float _11245;
    float3 _11246;
    if (_2738.wet_params.w > 0.5)
    {
        float _4349 = smoothstep(0.0, fast::max(_2738.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _2738.wet_params.x);
        float _4350 = 1.0 - _4349;
        _11246 = _11243 * mix(1.0, 0.680000007152557373046875, _4350);
        _11245 = _4349;
        _11244 = _11077.y * mix(1.0, _2738.wet_params.z, _4350);
    }
    else
    {
        _11246 = _11243;
        _11245 = 1.0;
        _11244 = _11077.y;
    }
    float _4365 = fast::clamp(_11244, 0.04500000178813934326171875, 1.0);
    float _11292;
    float3 _11293;
    float _11294;
    float3 _11298;
    if (any(_320.weather.xyz > float3(0.0)) && (_11245 > 0.0))
    {
        float4 _4388 = float4(_2738.tints[0].w, _2738.tints[1].w, _2738.tints[2].w, _2738.tints[3].w);
        float4 _4082 = _4388;
        float3 _4085 = _4124;
        float _5986 = fast::max(_320.weather.x, 0.85000002384185791015625 * _320.weather.y) * _11245;
        float3 _11265;
        float _11272;
        float3 _11282;
        if ((_5986 > 0.0) && (_4085.y > 0.0))
        {
            float _6009 = (((_5986 * smoothstep(0.0, 0.64999997615814208984375, _4085.y)) * fast::clamp(dot(_4161, _4388) + (_4147 * _4082[min(_4134, 3)]), 0.0, 1.0)) * (1.0 - _4336)) * fast::clamp((_4365 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _6018 = mix(_4365, 0.119999997317790985107421875, 0.7799999713897705078125 * _6009);
            float _11273;
            float3 _11283;
            if (((_4085.y > 0.85000002384185791015625) && (_5986 > 0.449999988079071044921875)) && (_4336 < 1.0))
            {
                float2 _6031 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _6177 = floor(_6031);
                float2 _6179 = fract(_6031);
                float2 _6165 = (_6179 * _6179) * (float2(3.0) - (_6179 * 2.0));
                float3 _6218 = fract(_6177.xyx * 0.103100001811981201171875);
                float3 _6212 = _6218 + float3(dot(_6218, _6218.yzx + float3(33.3300018310546875)));
                float3 _6243 = fract((_6177 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6237 = _6243 + float3(dot(_6243, _6243.yzx + float3(33.3300018310546875)));
                float3 _6268 = fract((_6177 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6262 = _6268 + float3(dot(_6268, _6268.yzx + float3(33.3300018310546875)));
                float3 _6293 = fract((_6177 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6287 = _6293 + float3(dot(_6293, _6293.yzx + float3(33.3300018310546875)));
                float2 _6038 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _6326 = floor(_6038);
                float2 _6328 = fract(_6038);
                float2 _6314 = (_6328 * _6328) * (float2(3.0) - (_6328 * 2.0));
                float3 _6367 = fract(_6326.xyx * 0.103100001811981201171875);
                float3 _6361 = _6367 + float3(dot(_6367, _6367.yzx + float3(33.3300018310546875)));
                float3 _6392 = fract((_6326 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6386 = _6392 + float3(dot(_6392, _6392.yzx + float3(33.3300018310546875)));
                float3 _6417 = fract((_6326 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6411 = _6417 + float3(dot(_6417, _6417.yzx + float3(33.3300018310546875)));
                float3 _6442 = fract((_6326 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6436 = _6442 + float3(dot(_6442, _6442.yzx + float3(33.3300018310546875)));
                float _6041 = (0.7200000286102294921875 * mix(mix(fract((_6212.x + _6212.y) * _6212.z), fract((_6237.x + _6237.y) * _6237.z), _6165.x), mix(fract((_6262.x + _6262.y) * _6262.z), fract((_6287.x + _6287.y) * _6287.z), _6165.x), _6165.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6361.x + _6361.y) * _6361.z), fract((_6386.x + _6386.y) * _6386.z), _6314.x), mix(fract((_6411.x + _6411.y) * _6411.z), fract((_6436.x + _6436.y) * _6436.z), _6314.x), _6314.y));
                float _6056 = ((1.0 - _4336) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _4085.y)) * smoothstep(_6041, _6041 + 0.12999999523162841796875, (_5986 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _11274;
                float3 _11284;
                if (_6056 > 0.0)
                {
                    float2 _11252;
                    do
                    {
                        float _6488 = _320.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_4118), length(_4121))));
                        if (_6488 <= 0.0)
                        {
                            _11252 = float2(0.0);
                            break;
                        }
                        float2 _6497 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _6466 = fast::clamp(float4(_320.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _6635 = fract(floor(_6497).xyx * 0.103100001811981201171875);
                        float3 _6629 = _6635 + float3(dot(_6635, _6635.yzx + float3(33.3300018310546875)));
                        float _6653 = fract((_6629.x + _6629.y) * _6629.z);
                        float2 _6592 = (fract(_6497) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6653) - float2(0.5)) * 0.180000007152557373046875);
                        float _6594 = length(_6592);
                        float _6598 = fract((_320.sun_color.w * 1.5499999523162841796875) + _6653);
                        float _6602 = _6594 - (0.310000002384185791015625 * _6598);
                        float _6607 = fast::clamp(1.0 - (abs(_6602) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _6628 = _6592 * (((_6466.x * (((smoothstep(0.0, 0.07999999821186065673828125, _6598) * (1.0 - _6598)) * _6607) * _6607)) * sin(_6602 * 84.0)) / fast::max(_6594, 0.001000000047497451305389404296875));
                        float2 _11249;
                        if (_6466.y > 0.0)
                        {
                            float2 _6517 = (_6497 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _6724 = fract(floor(_6517).xyx * 0.103100001811981201171875);
                            float3 _6718 = _6724 + float3(dot(_6724, _6724.yzx + float3(33.3300018310546875)));
                            float _6742 = fract((_6718.x + _6718.y) * _6718.z);
                            float2 _6681 = (fract(_6517) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6742) - float2(0.5)) * 0.180000007152557373046875);
                            float _6683 = length(_6681);
                            float _6687 = fract(((_320.sun_color.w * 1.4414999485015869140625) + 0.25) + _6742);
                            float _6691 = _6683 - (0.310000002384185791015625 * _6687);
                            float _6696 = fast::clamp(1.0 - (abs(_6691) * 10.5263156890869140625), 0.0, 1.0);
                            _11249 = _6628 + (_6681 * (((_6466.y * (((smoothstep(0.0, 0.07999999821186065673828125, _6687) * (1.0 - _6687)) * _6696) * _6696)) * sin(_6691 * 84.0)) / fast::max(_6683, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11249 = _6628;
                        }
                        float2 _11250;
                        if (_6466.z > 0.0)
                        {
                            float2 _6533 = (_6497 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _6813 = fract(floor(_6533).xyx * 0.103100001811981201171875);
                            float3 _6807 = _6813 + float3(dot(_6813, _6813.yzx + float3(33.3300018310546875)));
                            float _6831 = fract((_6807.x + _6807.y) * _6807.z);
                            float2 _6770 = (fract(_6533) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6831) - float2(0.5)) * 0.180000007152557373046875);
                            float _6772 = length(_6770);
                            float _6776 = fract(((_320.sun_color.w * 1.65850007534027099609375) + 0.5) + _6831);
                            float _6780 = _6772 - (0.310000002384185791015625 * _6776);
                            float _6785 = fast::clamp(1.0 - (abs(_6780) * 10.5263156890869140625), 0.0, 1.0);
                            _11250 = _11249 + (_6770 * (((_6466.z * (((smoothstep(0.0, 0.07999999821186065673828125, _6776) * (1.0 - _6776)) * _6785) * _6785)) * sin(_6780 * 84.0)) / fast::max(_6772, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11250 = _11249;
                        }
                        float2 _11251;
                        if (_6466.w > 0.0)
                        {
                            float2 _6549 = (_6497 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _6902 = fract(floor(_6549).xyx * 0.103100001811981201171875);
                            float3 _6896 = _6902 + float3(dot(_6902, _6902.yzx + float3(33.3300018310546875)));
                            float _6920 = fract((_6896.x + _6896.y) * _6896.z);
                            float2 _6859 = (fract(_6549) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6920) - float2(0.5)) * 0.180000007152557373046875);
                            float _6861 = length(_6859);
                            float _6865 = fract(((_320.sun_color.w * 1.3329999446868896484375) + 0.75) + _6920);
                            float _6869 = _6861 - (0.310000002384185791015625 * _6865);
                            float _6874 = fast::clamp(1.0 - (abs(_6869) * 10.5263156890869140625), 0.0, 1.0);
                            _11251 = _11250 + (_6859 * (((_6466.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6865) * (1.0 - _6865)) * _6874) * _6874)) * sin(_6869 * 84.0)) / fast::max(_6861, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11251 = _11250;
                        }
                        _11252 = _11251 * (0.3400000035762786865234375 * _6488);
                        break;
                    } while(false);
                    float2 _5966 = _11252;
                    _11284 = fast::normalize(mix(_4329, fast::normalize(float3(_5966.x, 1.0, _5966.y)), float3(_6056)));
                    _11274 = mix(_6018, 0.064999997615814208984375 + (0.07500000298023223876953125 * _320.weather.y), _6056);
                }
                else
                {
                    _11284 = _4329;
                    _11274 = _6018;
                }
                _11283 = _11284;
                _11273 = _11274;
            }
            else
            {
                _11283 = _4329;
                _11273 = _6018;
            }
            _11282 = _11283;
            _11272 = _11273;
            _11265 = _11246 * (1.0 - (0.800000011920928955078125 * _6009));
        }
        else
        {
            _11282 = _4329;
            _11272 = _4365;
            _11265 = _11246;
        }
        float3 _11288;
        float _11289;
        float _11290;
        float3 _11291;
        if ((_320.weather.z > 0.0) && (_4085.y >= 0.0))
        {
            float2 _6105 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _6107 = _6105 * 1.60000002384185791015625;
            float2 _6935 = floor(_6107);
            float2 _6937 = fract(_6107);
            float2 _6923 = (_6937 * _6937) * (float2(3.0) - (_6937 * 2.0));
            float3 _6976 = fract(_6935.xyx * 0.103100001811981201171875);
            float3 _6970 = _6976 + float3(dot(_6976, _6976.yzx + float3(33.3300018310546875)));
            float3 _7001 = fract((_6935 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _6995 = _7001 + float3(dot(_7001, _7001.yzx + float3(33.3300018310546875)));
            float3 _7026 = fract((_6935 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7020 = _7026 + float3(dot(_7026, _7026.yzx + float3(33.3300018310546875)));
            float3 _7051 = fract((_6935 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7045 = _7051 + float3(dot(_7051, _7051.yzx + float3(33.3300018310546875)));
            float2 _6111 = _6105 * 7.5;
            float2 _7084 = floor(_6111);
            float2 _7086 = fract(_6111);
            float2 _7072 = (_7086 * _7086) * (float2(3.0) - (_7086 * 2.0));
            float3 _7125 = fract(_7084.xyx * 0.103100001811981201171875);
            float3 _7119 = _7125 + float3(dot(_7125, _7125.yzx + float3(33.3300018310546875)));
            float3 _7150 = fract((_7084 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7144 = _7150 + float3(dot(_7150, _7150.yzx + float3(33.3300018310546875)));
            float3 _7175 = fract((_7084 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7169 = _7175 + float3(dot(_7175, _7175.yzx + float3(33.3300018310546875)));
            float3 _7200 = fract((_7084 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7194 = _7200 + float3(dot(_7200, _7200.yzx + float3(33.3300018310546875)));
            float _6119 = ((0.7200000286102294921875 * mix(mix(fract((_6970.x + _6970.y) * _6970.z), fract((_6995.x + _6995.y) * _6995.z), _6923.x), mix(fract((_7020.x + _7020.y) * _7020.z), fract((_7045.x + _7045.y) * _7045.z), _6923.x), _6923.y)) + (0.2800000011920928955078125 * mix(mix(fract((_7119.x + _7119.y) * _7119.z), fract((_7144.x + _7144.y) * _7144.z), _7072.x), mix(fract((_7169.x + _7169.y) * _7169.z), fract((_7194.x + _7194.y) * _7194.z), _7072.x), _7072.y))) - 0.5;
            float _6121 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _320.weather.z) + (_6119 * 0.2700000107288360595703125);
            float _6136 = (smoothstep(_6121 - 0.10999999940395355224609375, _6121 + 0.10999999940395355224609375, dot(_4124, fast::normalize(float3(_320.hemi_sky.w, 1.0, _320.hemi_ground.w)))) * fast::clamp(_320.weather.z * 4.0, 0.0, 1.0)) * _11245;
            _11291 = fast::normalize(mix(_11282, _4124, float3(0.699999988079071044921875 * _6136)));
            _11290 = _4336 * (1.0 - _6136);
            _11289 = mix(_11272, 0.4600000083446502685546875, _6136);
            _11288 = mix(_11265, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_6136));
        }
        else
        {
            _11291 = _11282;
            _11290 = _4336;
            _11289 = _11272;
            _11288 = _11265;
        }
        _11298 = _11291;
        _11294 = _11289;
        _11293 = _11288;
        _11292 = _11290;
    }
    else
    {
        _11298 = _4329;
        _11294 = _4365;
        _11293 = _11246;
        _11292 = _4336;
    }
    float3 _4094 = _4124;
    float3 _11295;
    float _11296;
    do
    {
        if ((_320.art_moss_amount.w <= 0.0) || (_11292 >= 1.0))
        {
            _11296 = _11294;
            _11295 = _11293;
            break;
        }
        float _7238 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _4094.y);
        if (_7238 <= 0.0)
        {
            _11296 = _11294;
            _11295 = _11293;
            break;
        }
        float2 _7250 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
        float2 _7292 = floor(_7250);
        float2 _7294 = fract(_7250);
        float2 _7280 = (_7294 * _7294) * (float2(3.0) - (_7294 * 2.0));
        float3 _7333 = fract(_7292.xyx * 0.103100001811981201171875);
        float3 _7327 = _7333 + float3(dot(_7333, _7333.yzx + float3(33.3300018310546875)));
        float3 _7358 = fract((_7292 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
        float3 _7352 = _7358 + float3(dot(_7358, _7358.yzx + float3(33.3300018310546875)));
        float3 _7383 = fract((_7292 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
        float3 _7377 = _7383 + float3(dot(_7383, _7383.yzx + float3(33.3300018310546875)));
        float3 _7408 = fract((_7292 + float2(1.0)).xyx * 0.103100001811981201171875);
        float3 _7402 = _7408 + float3(dot(_7408, _7408.yzx + float3(33.3300018310546875)));
        float _7263 = fast::clamp(((_320.art_moss_amount.w * _7238) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_7327.x + _7327.y) * _7327.z), fract((_7352.x + _7352.y) * _7352.z), _7280.x), mix(fract((_7377.x + _7377.y) * _7377.z), fract((_7402.x + _7402.y) * _7402.z), _7280.x), _7280.y)))) * (1.0 - fast::clamp(_11292, 0.0, 1.0)), 0.0, 1.0);
        _11296 = mix(_11294, fast::max(_11294, 0.7799999713897705078125), _7263);
        _11295 = mix(_11293, _320.art_moss_amount.xyz, float3(_7263 * 0.7200000286102294921875));
        break;
    } while(false);
    float4 _7774;
    float _4431 = mix(1.0, fast::clamp(_11077.x, 0.0, 1.0), fast::clamp(_2738.detail.y, 0.0, 1.0));
    float3 _4104 = _11295;
    do
    {
        int _7515 = int(_2738.style_art.x);
        float3 _11300;
        do
        {
            if (_7515 == 9)
            {
                float3 _7790 = cross(_4118, _4121);
                float3 _7820 = _7790 * rsqrt(fast::max(dot(_7790, _7790), 1.000000016862383526387164645044e-16));
                _11300 = select(_7820, -_7820, bool3(dot(_7820, _4124) < 0.0));
                break;
            }
            float3 _7808 = mix(_4124, _11298, float3((_7515 == 8) ? 0.3400000035762786865234375 : 0.12999999523162841796875));
            _11300 = _7808 * rsqrt(fast::max(dot(_7808, _7808), 1.000000016862383526387164645044e-16));
            break;
        } while(false);
        float3 _7526 = _320.camera_pos.xyz - in.v_world_pos;
        float3 _7537 = select(_7526 * rsqrt(fast::max(dot(_7526, _7526), 1.000000016862383526387164645044e-16)), -_335.forward_falloff.xyz, bool3(_2738.style_art.w > 0.5));
        float _11363;
        if ((_320.flags & 4u) != 0u)
        {
            _11363 = _4431 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _320.inv_screen), level(0.0)).w, fast::clamp(_320.ao_strength, 0.0, 1.0));
        }
        else
        {
            _11363 = _4431;
        }
        float _8065 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _11352;
        do
        {
            float _8109 = dot(in.v_world_pos - _320.camera_pos.xyz, _335.forward_falloff.xyz);
            if (_8109 >= _335.splits.w)
            {
                _11352 = 1.0;
                break;
            }
            int _8130 = (_8109 > _335.splits.z) ? 3 : ((_8109 > _335.splits.y) ? 2 : int(_8109 > _335.splits.x));
            float4x4 _8081 = transpose(_335.cascade_vp[_8130]);
            float _11320;
            do
            {
                float _8227 = (_8130 < 0) ? _320.shadow_texel_bias.z : _320.shadow_texel_bias.x;
                float _11302;
                if (_8130 < 0)
                {
                    float _8239 = fast::max(_320.lamp_dir_outer[_320.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _11302 = (((fast::max(0.0, (_335.cascade_vp[_8130] * float4(in.v_world_pos, 1.0)).w) * _8227) * 2.0) * sqrt(fast::clamp(1.0 - (_8239 * _8239), 0.0, 1.0))) / _8239;
                }
                else
                {
                    _11302 = _335.world_texel[max(0, _8130)];
                }
                float4 _8286 = _335.cascade_vp[_8130] * float4(in.v_world_pos + (_4124 * ((_11302 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4124, _320.sun_dir_and_intensity.xyz) * dot(_4124, _320.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _8189 = _8286;
                if (_8189.w <= 0.0)
                {
                    _11320 = 1.0;
                    break;
                }
                float3 _8297 = _8286.xyz / float3(_8189.w);
                float3 _8190 = _8297;
                float2 _8302 = (_8297.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_8302 < float2(0.0)) || any(_8302 > float2(1.0))) || (_8190.z < 0.0)) || (_8190.z > 1.0))
                {
                    _11320 = 1.0;
                    break;
                }
                float4 _8326 = _335.cascade_vp[_8130] * float4(_4118, 0.0);
                float4 _8192 = _8326;
                float4 _8333 = _335.cascade_vp[_8130] * float4(_4121, 0.0);
                float4 _8193 = _8333;
                float3 _8194 = (_8326.xyz - (_8297 * _8192.w)) * float3(0.5, -0.5, 1.0);
                float3 _8195 = (_8333.xyz - (_8297 * _8193.w)) * float3(0.5, -0.5, 1.0);
                float _8360 = (_8194.x * _8195.y) - (_8194.y * _8195.x);
                float2 _8392 = select(fast::clamp(float2((_8194.z * _8195.y) - (_8194.y * _8195.z), (_8194.x * _8195.z) - (_8194.z * _8195.x)) / float2(_8360), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8360) < 9.9999999600419720025001879548654e-13));
                float _8409 = (_8190.z - ((_8130 < 0) ? _320.shadow_texel_bias.w : _320.shadow_texel_bias.y)) - dot(abs(_8392), float2(_8227) * 0.550000011920928955078125);
                float _11309;
                if ((_335.up_pcss.w > 0.0) && (_8130 <= 0))
                {
                    float _11304;
                    float _11305;
                    _11305 = 0.0;
                    _11304 = 0.0;
                    float _11505;
                    float _11506;
                    for (int _11303 = 0; _11303 < 16; _11305 = _11506, _11304 = _11505, _11303++)
                    {
                        float _8538 = (float(_11303) * 2.3999631404876708984375) + _8065;
                        float2 _8427 = (float2(cos(_8538), sin(_8538)) * sqrt((float(_11303) + 0.5) * 0.0625)) * (6.0 * _8227);
                        float2 _8430 = _8302 + _8427;
                        float _11315;
                        do
                        {
                            if (_8130 < 0)
                            {
                                _11315 = spot_depth.sample(spot_samp, _8430, level(0.0)).x;
                                break;
                            }
                            float3 _8573 = float3(_8430, float(_8130));
                            _11315 = sun_depth.sample(sun_samp, _8573.xy, uint(rint(_8573.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_11315 < (_8409 + dot(_8392, _8427)))
                        {
                            _11506 = _11305 + ((_8130 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11315 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _320.lamp_pos_radius[min(5u, _320.shadow_lamp)].w)))))) : _11315);
                            _11505 = _11304 + 1.0;
                        }
                        else
                        {
                            _11506 = _11305;
                            _11505 = _11304;
                        }
                    }
                    float _11310;
                    if (_11304 > 0.0)
                    {
                        float _8472 = _11305 / _11304;
                        _11310 = fast::clamp(0.800000011920928955078125 + (((_8130 < 0) ? ((_8189.w - _8472) / fast::max(_8472, 0.1500000059604644775390625)) : ((_8190.z - _8472) / length(_8081[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _11310 = 1.7000000476837158203125;
                    }
                    _11309 = _11310;
                }
                else
                {
                    _11309 = 1.7000000476837158203125;
                }
                float _11307;
                _11307 = 0.0;
                float _8522;
                for (int _11306 = 0; _11306 < 16; _11307 = _8522, _11306++)
                {
                    float _8585 = (float(_11306) * 2.3999631404876708984375) + _8065;
                    float2 _8509 = (float2(cos(_8585), sin(_8585)) * sqrt((float(_11306) + 0.5) * 0.0625)) * (_8227 * _11309);
                    float2 _8517 = _8302 + _8509;
                    float _11312;
                    do
                    {
                        if (_8130 < 0)
                        {
                            _11312 = spot_depth.sample(spot_samp, _8517, level(0.0)).x;
                            break;
                        }
                        float3 _8620 = float3(_8517, float(_8130));
                        _11312 = sun_depth.sample(sun_samp, _8620.xy, uint(rint(_8620.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _8522 = _11307 + step(_8409 + dot(_8392, _8509), _11312);
                }
                _11320 = _11307 * 0.0625;
                break;
            } while(false);
            float _8153 = smoothstep(_335.splits[_8130] * 0.89999997615814208984375, _335.splits[_8130], _8109);
            float _11351;
            if (_8153 > 0.0)
            {
                float _11350;
                if (_8130 < 3)
                {
                    int _8161 = _8130 + 1;
                    int _8163 = _8130 + 1;
                    float4x4 _8091 = transpose(_335.cascade_vp[_8163]);
                    float _11339;
                    do
                    {
                        float _8670 = (_8161 < 0) ? _320.shadow_texel_bias.z : _320.shadow_texel_bias.x;
                        float _11321;
                        if (_8161 < 0)
                        {
                            float _8682 = fast::max(_320.lamp_dir_outer[_320.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _11321 = (((fast::max(0.0, (_335.cascade_vp[_8163] * float4(in.v_world_pos, 1.0)).w) * _8670) * 2.0) * sqrt(fast::clamp(1.0 - (_8682 * _8682), 0.0, 1.0))) / _8682;
                        }
                        else
                        {
                            _11321 = _335.world_texel[max(0, _8161)];
                        }
                        float4 _8729 = _335.cascade_vp[_8163] * float4(in.v_world_pos + (_4124 * ((_11321 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4124, _320.sun_dir_and_intensity.xyz) * dot(_4124, _320.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _8632 = _8729;
                        if (_8632.w <= 0.0)
                        {
                            _11339 = 1.0;
                            break;
                        }
                        float3 _8740 = _8729.xyz / float3(_8632.w);
                        float3 _8633 = _8740;
                        float2 _8745 = (_8740.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_8745 < float2(0.0)) || any(_8745 > float2(1.0))) || (_8633.z < 0.0)) || (_8633.z > 1.0))
                        {
                            _11339 = 1.0;
                            break;
                        }
                        float4 _8769 = _335.cascade_vp[_8163] * float4(_4118, 0.0);
                        float4 _8635 = _8769;
                        float4 _8776 = _335.cascade_vp[_8163] * float4(_4121, 0.0);
                        float4 _8636 = _8776;
                        float3 _8637 = (_8769.xyz - (_8740 * _8635.w)) * float3(0.5, -0.5, 1.0);
                        float3 _8638 = (_8776.xyz - (_8740 * _8636.w)) * float3(0.5, -0.5, 1.0);
                        float _8803 = (_8637.x * _8638.y) - (_8637.y * _8638.x);
                        float2 _8835 = select(fast::clamp(float2((_8637.z * _8638.y) - (_8637.y * _8638.z), (_8637.x * _8638.z) - (_8637.z * _8638.x)) / float2(_8803), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8803) < 9.9999999600419720025001879548654e-13));
                        float _8852 = (_8633.z - ((_8161 < 0) ? _320.shadow_texel_bias.w : _320.shadow_texel_bias.y)) - dot(abs(_8835), float2(_8670) * 0.550000011920928955078125);
                        float _11328;
                        if ((_335.up_pcss.w > 0.0) && (_8161 <= 0))
                        {
                            float _11323;
                            float _11324;
                            _11324 = 0.0;
                            _11323 = 0.0;
                            float _11510;
                            float _11511;
                            for (int _11322 = 0; _11322 < 16; _11324 = _11511, _11323 = _11510, _11322++)
                            {
                                float _8981 = (float(_11322) * 2.3999631404876708984375) + _8065;
                                float2 _8870 = (float2(cos(_8981), sin(_8981)) * sqrt((float(_11322) + 0.5) * 0.0625)) * (6.0 * _8670);
                                float2 _8873 = _8745 + _8870;
                                float _11334;
                                do
                                {
                                    if (_8161 < 0)
                                    {
                                        _11334 = spot_depth.sample(spot_samp, _8873, level(0.0)).x;
                                        break;
                                    }
                                    float3 _9016 = float3(_8873, float(_8161));
                                    _11334 = sun_depth.sample(sun_samp, _9016.xy, uint(rint(_9016.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_11334 < (_8852 + dot(_8835, _8870)))
                                {
                                    _11511 = _11324 + ((_8161 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11334 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _320.lamp_pos_radius[min(5u, _320.shadow_lamp)].w)))))) : _11334);
                                    _11510 = _11323 + 1.0;
                                }
                                else
                                {
                                    _11511 = _11324;
                                    _11510 = _11323;
                                }
                            }
                            float _11329;
                            if (_11323 > 0.0)
                            {
                                float _8915 = _11324 / _11323;
                                _11329 = fast::clamp(0.800000011920928955078125 + (((_8161 < 0) ? ((_8632.w - _8915) / fast::max(_8915, 0.1500000059604644775390625)) : ((_8633.z - _8915) / length(_8091[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11329 = 1.7000000476837158203125;
                            }
                            _11328 = _11329;
                        }
                        else
                        {
                            _11328 = 1.7000000476837158203125;
                        }
                        float _11326;
                        _11326 = 0.0;
                        float _8965;
                        for (int _11325 = 0; _11325 < 16; _11326 = _8965, _11325++)
                        {
                            float _9028 = (float(_11325) * 2.3999631404876708984375) + _8065;
                            float2 _8952 = (float2(cos(_9028), sin(_9028)) * sqrt((float(_11325) + 0.5) * 0.0625)) * (_8670 * _11328);
                            float2 _8960 = _8745 + _8952;
                            float _11331;
                            do
                            {
                                if (_8161 < 0)
                                {
                                    _11331 = spot_depth.sample(spot_samp, _8960, level(0.0)).x;
                                    break;
                                }
                                float3 _9063 = float3(_8960, float(_8161));
                                _11331 = sun_depth.sample(sun_samp, _9063.xy, uint(rint(_9063.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _8965 = _11326 + step(_8852 + dot(_8835, _8952), _11331);
                        }
                        _11339 = _11326 * 0.0625;
                        break;
                    } while(false);
                    _11350 = _11339;
                }
                else
                {
                    _11350 = 1.0;
                }
                _11351 = mix(_11320, _11350, _8153);
            }
            else
            {
                _11351 = _11320;
            }
            _11352 = _11351;
            break;
        } while(false);
        float _7590 = ((_320.flags & 2u) != 0u) ? _11352 : 1.0;
        float _11390;
        if ((_320.flags & 32u) != 0u)
        {
            _11390 = _7590 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _320.inv_screen), level(0.0)).x;
        }
        else
        {
            _11390 = _7590;
        }
        float3 _11399;
        if ((_320.flags & 8u) != 0u)
        {
            float3 _11400;
            _11400 = float3(0.0);
            float3 _7649;
            for (uint _11353 = 0u; _11353 < min(6u, _320.lamp_count); _11400 = _7649, _11353++)
            {
                float3 _9091 = _320.lamp_pos_radius[_11353].xyz - in.v_world_pos;
                float _9095 = fast::max(dot(_9091, _9091), 9.9999999747524270787835121154785e-07);
                float3 _9099 = _9091 * rsqrt(_9095);
                float _9108 = _9095 / fast::max(_320.lamp_pos_radius[_11353].w * _320.lamp_pos_radius[_11353].w, 9.9999999747524270787835121154785e-07);
                float _9113 = fast::clamp(1.0 - (_9108 * _9108), 0.0, 1.0);
                float _9119 = (_9113 * _9113) / fast::max(_9095, 0.00999999977648258209228515625);
                float _11452;
                if (_320.lamp_inner_spot[_11353].y > 0.5)
                {
                    float _9145 = _9119 * smoothstep(_320.lamp_dir_outer[_11353].w, fast::max(_320.lamp_dir_outer[_11353].w + 9.9999997473787516355514526367188e-06, _320.lamp_inner_spot[_11353].x), dot(-_9099, _320.lamp_dir_outer[_11353].xyz));
                    float _11453;
                    if (_11353 == _320.shadow_lamp)
                    {
                        float _11442;
                        do
                        {
                            float _9222 = fast::max(_320.lamp_dir_outer[_320.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _9269 = _320.spot_light_vp * float4(in.v_world_pos + (_4124 * ((((((fast::max(0.0, (_320.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _320.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_9222 * _9222), 0.0, 1.0))) / _9222) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4124, _9099) * dot(_4124, _9099)), 0.0, 1.0)))), 1.0);
                            float4 _9172 = _9269;
                            if (_9172.w <= 0.0)
                            {
                                _11442 = 1.0;
                                break;
                            }
                            float3 _9280 = _9269.xyz / float3(_9172.w);
                            float3 _9173 = _9280;
                            float2 _9285 = (_9280.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_9285 < float2(0.0)) || any(_9285 > float2(1.0))) || (_9173.z < 0.0)) || (_9173.z > 1.0))
                            {
                                _11442 = 1.0;
                                break;
                            }
                            float4 _9309 = _320.spot_light_vp * float4(_4118, 0.0);
                            float4 _9175 = _9309;
                            float4 _9316 = _320.spot_light_vp * float4(_4121, 0.0);
                            float4 _9176 = _9316;
                            float3 _9177 = (_9309.xyz - (_9280 * _9175.w)) * float3(0.5, -0.5, 1.0);
                            float3 _9178 = (_9316.xyz - (_9280 * _9176.w)) * float3(0.5, -0.5, 1.0);
                            float _9343 = (_9177.x * _9178.y) - (_9177.y * _9178.x);
                            float2 _9375 = select(fast::clamp(float2((_9177.z * _9178.y) - (_9177.y * _9178.z), (_9177.x * _9178.z) - (_9177.z * _9178.x)) / float2(_9343), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_9343) < 9.9999999600419720025001879548654e-13));
                            float _9392 = (_9173.z - _320.shadow_texel_bias.w) - dot(abs(_9375), float2(_320.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _11431;
                            if (_335.up_pcss.w > 0.0)
                            {
                                float _11426;
                                float _11427;
                                _11427 = 0.0;
                                _11426 = 0.0;
                                float _11537;
                                float _11538;
                                for (int _11425 = 0; _11425 < 16; _11427 = _11538, _11426 = _11537, _11425++)
                                {
                                    float _9546;
                                    float _9521 = (float(_11425) * 2.3999631404876708984375) + _8065;
                                    float2 _9410 = (float2(cos(_9521), sin(_9521)) * sqrt((float(_11425) + 0.5) * 0.0625)) * (6.0 * _320.shadow_texel_bias.z);
                                    do
                                    {
                                        _9546 = spot_depth.sample(spot_samp, (_9285 + _9410), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_9546 < (_9392 + dot(_9375, _9410)))
                                    {
                                        _11538 = _11427 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9546 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _320.lamp_pos_radius[min(5u, _320.shadow_lamp)].w))))));
                                        _11537 = _11426 + 1.0;
                                    }
                                    else
                                    {
                                        _11538 = _11427;
                                        _11537 = _11426;
                                    }
                                }
                                float _11432;
                                if (_11426 > 0.0)
                                {
                                    float _9455 = _11427 / _11426;
                                    _11432 = fast::clamp(0.800000011920928955078125 + (((_9172.w - _9455) / fast::max(_9455, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _11432 = 1.7000000476837158203125;
                                }
                                _11431 = _11432;
                            }
                            else
                            {
                                _11431 = 1.7000000476837158203125;
                            }
                            float _11429;
                            _11429 = 0.0;
                            float _9505;
                            for (int _11428 = 0; _11428 < 16; _11429 = _9505, _11428++)
                            {
                                float _9593;
                                float _9568 = (float(_11428) * 2.3999631404876708984375) + _8065;
                                float2 _9492 = (float2(cos(_9568), sin(_9568)) * sqrt((float(_11428) + 0.5) * 0.0625)) * (_320.shadow_texel_bias.z * _11431);
                                do
                                {
                                    _9593 = spot_depth.sample(spot_samp, (_9285 + _9492), level(0.0)).x;
                                    break;
                                } while(false);
                                _9505 = _11429 + step(_9392 + dot(_9375, _9492), _9593);
                            }
                            _11442 = _11429 * 0.0625;
                            break;
                        } while(false);
                        _11453 = _9145 * _11442;
                    }
                    else
                    {
                        _11453 = _9145;
                    }
                    _11452 = _11453;
                }
                else
                {
                    _11452 = _9119;
                }
                _7649 = _11400 + (((_320.lamp_color_intensity[_11353].xyz * _320.lamp_color_intensity[_11353].w) * _11452) * fast::clamp(0.1500000059604644775390625 + dot(_11300, _9099), 0.0, 1.0));
            }
            _11399 = _11400;
        }
        else
        {
            _11399 = float3(0.0);
        }
        float3 _7658 = reflect(-_7537, _11300);
        float3 _7464 = _11300;
        float3 _9623 = mix(_320.hemi_ground.xyz, _320.hemi_sky.xyz, float3((_7464.y * 0.5) + 0.5));
        float3 _11354;
        do
        {
            if (_320.weather.w <= 0.0)
            {
                _11354 = _9623;
                break;
            }
            _11354 = mix(_9623, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9623, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_320.weather.w));
            break;
        } while(false);
        float3 _7466 = _7658;
        float3 _9663 = mix(_320.hemi_ground.xyz, _320.hemi_sky.xyz, float3((_7466.y * 0.5) + 0.5));
        float3 _11355;
        do
        {
            if (_320.weather.w <= 0.0)
            {
                _11355 = _9663;
                break;
            }
            _11355 = mix(_9663, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9663, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_320.weather.w));
            break;
        } while(false);
        float3 _11393;
        float3 _11395;
        if ((_320.flags & 16u) != 0u)
        {
            float3 _7467 = _11300;
            float3 _9779 = ((((_320.sh[0].xyz * 0.2820949852466583251953125) + ((((_320.sh[1].xyz * _7467.y) + (_320.sh[2].xyz * _7467.z)) + (_320.sh[3].xyz * _7467.x)) * 0.48860299587249755859375)) + (((((_320.sh[4].xyz * _7467.x) * _7467.y) + ((_320.sh[5].xyz * _7467.y) * _7467.z)) + ((_320.sh[7].xyz * _7467.x) * _7467.z)) * 1.09254801273345947265625)) + ((_320.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _7467.z) * _7467.z) - 1.0))) + ((_320.sh[8].xyz * 0.546274006366729736328125) * ((_7467.x * _7467.x) - (_7467.y * _7467.y)));
            float3 _9780 = fast::max(float3(0.0), _9779);
            float3 _11356;
            do
            {
                if (_320.weather.w <= 0.0)
                {
                    _11356 = _9780;
                    break;
                }
                _11356 = mix(_9780, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9780, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_320.weather.w));
                break;
            } while(false);
            _11395 = env_tex.sample(env_samp, _7658, level(_11296 * _320.max_lod)).xyz * _320.ibl_strength;
            _11393 = (_11356 * _320.ibl_strength) * float3(0.3183098733425140380859375);
        }
        else
        {
            _11395 = _11355;
            _11393 = _11354;
        }
        float4 _7469 = _2738.style_art;
        float3 _7471 = _11300;
        float4 _7481 = float4(1.0, 0.5, 1.0, 0.0);
        int _9872 = int(_7469.x);
        float _9878 = fast::max(0.0, _320.sun_dir_and_intensity.w);
        float3 _9889 = mix(float3(1.0), _320.sun_color.xyz, float3(0.670000016689300537109375)) * ((1.35000002384185791015625 * _9878) / (_9878 + 1.35000002384185791015625));
        float _9892 = dot(_11300, _320.sun_dir_and_intensity.xyz);
        float _9896 = fast::clamp(dot(_11300, _7537), 0.0, 1.0);
        float3 _9900 = _320.sun_dir_and_intensity.xyz + _7537;
        float _9903 = fast::clamp(dot(_11300, _9900 * rsqrt(fast::max(dot(_9900, _9900), 1.000000016862383526387164645044e-16))), 0.0, 1.0);
        float _9908 = fast::clamp(0.5 + (0.5 * _7471.y), 0.0, 1.0);
        float3 _9912 = fast::min(_11393, float3(1.2000000476837158203125)) * _11295;
        float3 _9914 = fast::max(float3(0.0), _11295);
        float3 _9816 = _9914;
        float3 _9919 = mix(float3(0.63999998569488525390625, 0.810000002384185791015625, 1.0), float3(1.0, 0.86000001430511474609375, 0.560000002384185791015625), float3(fast::clamp(_9892 + 0.119999997317790985107421875, 0.0, 1.0)));
        float3 _11402;
        if (_9872 == 1)
        {
            float _9929 = (_7481.y - 0.5) * 1.25;
            float _9937 = smoothstep(_9929 + 0.096999995410442352294921875, _9929 + 0.16299998760223388671875, _9892) * smoothstep(0.329999983310699462890625, 0.689999997615814208984375, _11390);
            float _9968 = mix(0.986999988555908203125, 0.89999997615814208984375, _11296);
            _11402 = mix(((((mix((_9914 * float3(0.4000000059604644775390625, 0.36000001430511474609375, 0.569999992847442626953125)) + float3(0.01400000043213367462158203125, 0.01400000043213367462158203125, 0.03599999845027923583984375), _9914 * (float3(0.2800000011920928955078125, 0.2599999904632568359375, 0.310000002384185791015625) + _9889), float3(_9937)) + (_9912 * 0.119999997317790985107421875)) * mix(0.4600000083446502685546875, 1.0, _11363)) + ((float3(1.0, 0.319999992847442626953125, 0.1599999964237213134765625) * _9914) * ((0.300000011920928955078125 * _9937) * (1.0 - _9937)))) + (((((_9889 * (smoothstep(_9968 - 0.006000000052154064178466796875, _9968 + 0.006000000052154064178466796875, _9903) * (1.0 - (_11296 * 0.87999999523162841796875)))) * _7481.x) * (0.23999999463558197021484375 + (0.64999997615814208984375 * _11292))) + (((_9919 * smoothstep(0.624000012874603271484375, 0.696000039577484130859375, 1.0 - _9896)) * (0.23999999463558197021484375 + (0.1599999964237213134765625 * _9908))) * _7481.z)) * _9937)) + ((fast::min(_11395, float3(1.39999997615814208984375)) * (_11292 * 0.3400000035762786865234375)) * (float3(0.180000007152557373046875) + _9914)), float3(0.010999999940395355224609375, 0.006000000052154064178466796875, 0.02199999988079071044921875), float3(_7481.w));
        }
        else
        {
            float3 _11403;
            if (_9872 == 2)
            {
                float _10029 = ((_9892 * 0.5) + 0.5) * (0.439999997615814208984375 + (0.560000002384185791015625 * _11390));
                float _10298 = smoothstep(0.70500004291534423828125, 0.75499999523162841796875, _10029);
                _11403 = ((((_9914 * (float3(0.37000000476837158203125, 0.319999992847442626953125, 0.449999988079071044921875) + (_9889 * ((float3(0.4099999964237213134765625, 0.4799999892711639404296875, 0.4099999964237213134765625) * smoothstep(0.394999980926513671875, 0.444999992847442626953125, _10029)) + (float3(0.61000001430511474609375, 0.540000021457672119140625, 0.4000000059604644775390625) * _10298))))) + (_9912 * 0.119999997317790985107421875)) * (0.519999980926513671875 + (0.4799999892711639404296875 * _11363))) + float3(0.01600000075995922088623046875, 0.00999999977648258209228515625, 0.02300000004470348358154296875)) + (_9919 * (((_10298 * step(0.9700000286102294921875, _9903)) * (0.20999999344348907470703125 + (0.2599999904632568359375 * _11292))) * (1.0 - _11296)));
            }
            else
            {
                float3 _11404;
                if (_9872 == 3)
                {
                    _11404 = (mix((_9914 * float3(0.4900000095367431640625, 0.4900000095367431640625, 0.769999980926513671875)) + float3(0.0500000007450580596923828125, 0.0529999993741512298583984375, 0.112999998033046722412109375), (_9914 * (float3(0.4000000059604644775390625) + (_9889 * 0.980000019073486328125))) + float3(0.075999997556209564208984375, 0.067639999091625213623046875, 0.05471999943256378173828125), float3(smoothstep(0.097999997437000274658203125, 0.1419999897480010986328125, _9892) * smoothstep(0.430000007152557373046875, 0.670000016689300537109375, _11390))) * (0.839999973773956298828125 + (0.1599999964237213134765625 * _11363))) + (_9912 * 0.0500000007450580596923828125);
                }
                else
                {
                    float3 _11405;
                    if (_9872 == 8)
                    {
                        float3 _9859 = _320.sun_dir_and_intensity.xyz;
                        float3 _10338 = cross(select(float3(1.0, 0.0, 0.0), float3(0.0, 1.0, 0.0), bool3(abs(_9859.y) < 0.980000019073486328125)), _320.sun_dir_and_intensity.xyz);
                        float3 _10378 = _10338 * rsqrt(fast::max(dot(_10338, _10338), 1.000000016862383526387164645044e-16));
                        float2 _10348 = float2(dot(in.v_world_pos, _10378), dot(in.v_world_pos, cross(_320.sun_dir_and_intensity.xyz, _10378)));
                        float2 _10350 = float2(0.086000002920627593994140625, 0.032999999821186065673828125) * _7469.y;
                        float2 _10354 = (_10348 * 1.08000004291534423828125) + _10350;
                        float2 _10388 = floor(_10354);
                        float2 _10390 = fract(_10354);
                        float2 _10380 = (_10390 * _10390) * (float2(3.0) - (_10390 * 2.0));
                        float3 _10426 = fract(_10388.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10420 = _10426 + float3(dot(_10426, _10426.yzx + float3(33.3300018310546875)));
                        float3 _10451 = fract((_10388 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10445 = _10451 + float3(dot(_10451, _10451.yzx + float3(33.3300018310546875)));
                        float3 _10476 = fract((_10388 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10470 = _10476 + float3(dot(_10476, _10476.yzx + float3(33.3300018310546875)));
                        float3 _10501 = fract((_10388 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10495 = _10501 + float3(dot(_10501, _10501.yzx + float3(33.3300018310546875)));
                        float2 _10360 = (_10348 * 3.2000000476837158203125) - (_10350 * 1.39999997615814208984375);
                        float2 _10529 = floor(_10360);
                        float2 _10531 = fract(_10360);
                        float2 _10521 = (_10531 * _10531) * (float2(3.0) - (_10531 * 2.0));
                        float3 _10567 = fract(_10529.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10561 = _10567 + float3(dot(_10567, _10567.yzx + float3(33.3300018310546875)));
                        float3 _10592 = fract((_10529 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10586 = _10592 + float3(dot(_10592, _10592.yzx + float3(33.3300018310546875)));
                        float3 _10617 = fract((_10529 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10611 = _10617 + float3(dot(_10617, _10617.yzx + float3(33.3300018310546875)));
                        float3 _10642 = fract((_10529 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10636 = _10642 + float3(dot(_10642, _10642.yzx + float3(33.3300018310546875)));
                        float _10367 = smoothstep(0.2599999904632568359375, 0.62000000476837158203125, (0.680000007152557373046875 * mix(mix(fract((_10420.x + _10420.y) * _10420.z), fract((_10445.x + _10445.y) * _10445.z), _10380.x), mix(fract((_10470.x + _10470.y) * _10470.z), fract((_10495.x + _10495.y) * _10495.z), _10380.x), _10380.y)) + (0.319999992847442626953125 * mix(mix(fract((_10561.x + _10561.y) * _10561.z), fract((_10586.x + _10586.y) * _10586.z), _10521.x), mix(fract((_10611.x + _10611.y) * _10611.z), fract((_10636.x + _10636.y) * _10636.z), _10521.x), _10521.y)));
                        float3 _9862 = (powr(_9914, float3(0.86000001430511474609375)) * 0.949999988079071044921875) + float3(0.02500000037252902984619140625, 0.01600000075995922088623046875, 0.02199999988079071044921875);
                        _9862.z += (0.20999999344348907470703125 * fast::max(0.0, _9816.y - fast::max(_9816.x, _9816.z)));
                        _11405 = ((((_9862 * (mix(float3(0.3400000035762786865234375, 0.2199999988079071044921875, 0.319999992847442626953125), float3(0.37999999523162841796875, 0.550000011920928955078125, 0.61000001430511474609375), float3(_9908)) + (((_9889 * (0.14000000059604644775390625 + (1.41999995708465576171875 * fast::clamp((_9892 + 0.23000000417232513427734375) * 0.813008129596710205078125, 0.0, 1.0)))) * ((_7469.z > 0.5) ? (0.7400000095367431640625 + (0.2599999904632568359375 * _10367)) : 1.0)) * _11390))) + (_9912 * 0.1599999964237213134765625)) * mix(float3(0.3499999940395355224609375, 0.2800000011920928955078125, 0.449999988079071044921875), float3(1.0), float3(_11363 * _11363))) + (_9889 * ((powr(_9903, 26.0) * (0.054999999701976776123046875 + (0.100000001490116119384765625 * _11292))) * _11390))) + ((((_9919 * 0.0900000035762786865234375) * powr(1.0 - _9896, 3.0)) * _9908) * _11363);
                    }
                    else
                    {
                        _11405 = (((_9914 * (mix(float3(0.046999998390674591064453125, 0.05099999904632568359375, 0.092000000178813934326171875), float3(0.093000002205371856689453125, 0.20999999344348907470703125, 0.2599999904632568359375), float3(_9908)) + ((_9889 * (fast::clamp(_9892, 0.0, 1.0) * _11390)) * float3(0.949999988079071044921875, 0.730000019073486328125, 0.61000001430511474609375)))) + (_9912 * 0.119999997317790985107421875)) * _11363) + (((fast::min(_11395, float3(1.0)) * _11292) * _9914) * 0.319999992847442626953125);
                    }
                    _11404 = _11405;
                }
                _11403 = _11404;
            }
            _11402 = _11403;
        }
        float3 _7493 = _11300;
        float3 _11417;
        do
        {
            if (_320.art_shadow_rim.w <= 0.0)
            {
                _11417 = float3(0.0);
                break;
            }
            float _10724 = 1.0 - fast::clamp(dot(_11300, _7537), 0.0, 1.0);
            _11417 = _320.art_rim_foliage.xyz * ((((((_320.art_shadow_rim.w * ((_10724 * _10724) * _10724)) * (0.25 + (0.75 * fast::clamp((dot(_11300, _320.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_7493.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_320.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_11390, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_11363, 0.0, 1.0)));
            break;
        } while(false);
        float _7753 = smoothstep(0.039999999105930328369140625, 0.1599999964237213134765625, _4104.y - fast::max(_4104.x, _4104.z));
        float3 _11420;
        do
        {
            if ((_320.art_rim_foliage.w <= 0.0) || (_7753 <= 0.0))
            {
                _11420 = float3(0.0);
                break;
            }
            float _10803 = dot(_11300, _320.sun_dir_and_intensity.xyz);
            float _10816 = fast::clamp(dot(_7537, -_320.sun_dir_and_intensity.xyz), 0.0, 1.0);
            _11420 = ((fast::max(_11295, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_320.sun_color.xyz * fast::max(_320.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_320.art_rim_foliage.w * _7753) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_10803 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_10803, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_10816 * _10816) * sqrt(_10816))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_11390, 0.0, 1.0))) * 0.3183098733425140380859375);
            break;
        } while(false);
        float3 _7767 = fast::max(float3(0.0), ((fast::max(float3(0.0), _11402 + (((float3(0.0599999986588954925537109375) + _9914) * _11399) * 0.319999992847442626953125)) * mix(_320.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(dot(_11300, _320.sun_dir_and_intensity.xyz) * 2.5, 0.0, 1.0) * fast::clamp(_11390, 0.0, 1.0)))) + _11417) + _11420);
        float3 _7507 = _7526;
        float3 _11423;
        do
        {
            float _10879 = fast::clamp(_320.art_haze_amount.w, 0.0, 1.0);
            if (_10879 > 0.0)
            {
                float _10885 = fast::max(_335.forward_falloff.w, 0.0);
                float _10891 = fast::clamp((-_7507.y) * _10885, -40.0, 40.0);
                float _10956 = fast::clamp(dot(-_7537, _320.sun_dir_and_intensity.xyz), 0.0, 1.0);
                float _10959 = _10956 * _10956;
                float _10962 = _10959 * _10959;
                _11423 = mix((mix(select(_320.art_haze_amount.xyz, _320.fog_color_density.xyz, bool3((_320.flags & 1u) != 0u)), _320.art_haze_amount.xyz, float3(_10879)) + (((_320.sun_color.xyz * fast::min(fast::max(_320.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_10962 * _10962))) * 1.0, _7767, float3(exp(-fast::clamp((((((((_320.flags & 1u) != 0u) ? fast::max(_320.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _10879))) + (_10879 * 0.02199999988079071044921875)) * exp(fast::clamp((_335.right_base.w - _320.camera_pos.y) * _10885, -40.0, 40.0))) * length(_7526)) * ((abs(_10891) < 0.001000000047497451305389404296875) ? (1.0 - (_10891 * 0.5)) : ((1.0 - exp(-_10891)) / _10891)), 0.0, 60.0))));
                break;
            }
            float3 _11422;
            if (((_320.flags & 1u) != 0u) && (_320.fog_color_density.w > 0.0))
            {
                float _11006 = fast::max(_335.forward_falloff.w, 0.0);
                float _11012 = fast::clamp((-_7507.y) * _11006, -40.0, 40.0);
                _11422 = mix((_320.fog_color_density.xyz + (((_320.sun_color.xyz * _320.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_7537, _320.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _7767, float3(exp(((-(_320.fog_color_density.w * exp(fast::clamp((_335.right_base.w - _320.camera_pos.y) * _11006, -40.0, 40.0)))) * length(_7526)) * ((abs(_11012) < 0.001000000047497451305389404296875) ? (1.0 - (_11012 * 0.5)) : ((1.0 - exp(-_11012)) / _11012)))));
            }
            else
            {
                _11422 = _7767;
            }
            _11423 = _11422;
            break;
        } while(false);
        _7774 = float4(_11423, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _7774;
    return out;
}
