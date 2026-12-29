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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TerrainFragUniform& _2783 [[buffer(0)]], constant PbrSceneUniform& _325 [[buffer(1)]], constant CascadeUniform& _340 [[buffer(2)]], texture2d_array<float> albedo_array [[texture(0)]], texture2d_array<float> normal_array [[texture(1)]], texture2d_array<float> orm_array [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texturecube<float> env_tex [[texture(5)]], texture2d<float> ao_tex [[texture(6)]], texture2d<float> contact_tex [[texture(7)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler env_samp [[sampler(5)]], sampler ao_samp [[sampler(6)]], sampler contact_samp [[sampler(7)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _4176 = dfdx(in.v_world_pos);
    float3 _4075 = _4176;
    float3 _4179 = dfdy(in.v_world_pos);
    float3 _4076 = _4179;
    float3 _4182 = fast::normalize(in.v_world_normal);
    float3 _4077 = _4182;
    float2 _4185 = dfdx(in.v_uv);
    float2 _4188 = dfdy(in.v_uv);
    if (!any(in.v_splat > float4(0.0)))
    {
        discard_fragment();
    }
    int _4199 = int(_2783.cliff_params.x + 0.5);
    float _4212 = (_4199 < 4) ? smoothstep(_2783.cliff_params.y, _2783.cliff_params.z, 1.0 - fast::clamp(_4077.y, 0.0, 1.0)) : 0.0;
    float3 _11186 = float3(0.0);
    float4 _4218 = fast::max(in.v_splat, float4(0.0));
    float4 _4226 = _4218 * ((1.0 - _4212) / fast::max(dot(_4218, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float4 _4084 = _4226;
    float3 _11283;
    float3 _11284;
    _11284 = float3(0.0);
    _11283 = float3(0.0);
    float3 _4511;
    float3 _11610;
    float3 _11612;
    for (int _11282 = 0; _11282 < 4; _11284 = _11612, _11283 = _11610, _11282++)
    {
        float2 _4239 = in.v_uv * _2783.uv_scales[_11282];
        float2 _4242 = _4185 * _2783.uv_scales[_11282];
        float2 _4245 = _4188 * _2783.uv_scales[_11282];
        float3 _11611;
        do
        {
            if (_4084[_11282] < 0.00200000009499490261077880859375)
            {
                _11612 = _11284;
                _11611 = _11186;
                _11610 = _11283;
                break;
            }
            float3 _11599;
            float3 _11603;
            if (_2783.detail.z > 0.5)
            {
                float2 _4678 = (_4239 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4680 = floor(_4678);
                float2 _4653 = fract(_4678);
                float3 _11591;
                float2 _11592;
                float2 _11593;
                float2 _11594;
                if ((_4653.x + _4653.y) < 1.0)
                {
                    _11594 = _4680 + float2(0.0, 1.0);
                    _11593 = _4680 + float2(1.0, 0.0);
                    _11592 = _4680;
                    _11591 = float3((1.0 - _4653.x) - _4653.y, _4653.x, _4653.y);
                }
                else
                {
                    _11594 = _4680 + float2(1.0, 0.0);
                    _11593 = _4680 + float2(0.0, 1.0);
                    _11592 = _4680 + float2(1.0);
                    _11591 = float3((_4653.x + _4653.y) - 1.0, 1.0 - _4653.x, 1.0 - _4653.y);
                }
                float3 _4731 = powr(fast::max(_11591, float3(9.9999997473787516355514526367188e-05)), float3(_2783.detail.z));
                float3 _4658 = _4731;
                _4658 = _4731 / float3(fast::max((_4658.x + _4658.y) + _4658.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4747 = spvUnsafeArray<float2, 3>({ _11592, _11593, _11594 });
                spvUnsafeArray<float2, 3> _4659 = _4747;
                spvUnsafeArray<float, 3> _4754 = spvUnsafeArray<float, 3>({ _4658.x, _4658.y, _4658.z });
                spvUnsafeArray<float, 3> _4660 = _4754;
                float _4756 = fast::clamp(_2783.detail.w, 0.0, 1.0);
                float3 _11596;
                float3 _11597;
                float3 _11598;
                _11598 = float3(0.0);
                _11597 = float3(0.0);
                _11596 = float3(0.0);
                float3 _4813;
                float3 _4827;
                float3 _4870;
                for (int _11595 = 0; _11595 < 3; _11598 = _4870, _11597 = _4827, _11596 = _4813, _11595++)
                {
                    float2 _4886 = fract(sin(float2(dot(_4659[_11595], float2(127.09999847412109375, 311.70001220703125)), dot(_4659[_11595], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4663 = _4886;
                    float _4770 = (_4663.x * 6.283185482025146484375) * _4756;
                    float _4772 = cos(_4770);
                    float _4774 = sin(_4770);
                    float2x2 _4782 = float2x2(float2(_4772, -_4774), float2(_4774, _4772));
                    float2 _4790 = _4242 * _4782;
                    float2 _4793 = _4245 * _4782;
                    float3 _4799 = float3((_4239 * _4782) + _4886, float(_11282));
                    _4813 = _11596 + (albedo_array.sample(albedo_samp, _4799.xy, uint(rint(_4799.z)), gradient2d(_4790, _4793)).xyz * _4660[_11595]);
                    _4827 = _11597 + (orm_array.sample(orm_samp, _4799.xy, uint(rint(_4799.z)), gradient2d(_4790, _4793)).xyz * _4660[_11595]);
                    float3 _4673 = (normal_array.sample(normal_samp, _4799.xy, uint(rint(_4799.z)), gradient2d(_4790, _4793)).xyz * 2.0) - float3(1.0);
                    _4870 = _11598 + (float3((_4772 * _4673.x) + (_4774 * _4673.y), ((-_4774) * _4673.x) + (_4772 * _4673.y), _4673.z) * _4660[_11595]);
                }
                _4511 = _11598;
                _11603 = _11597;
                _11599 = _11596;
            }
            else
            {
                float3 _4550 = float3(_4239, float(_11282));
                _4511 = (normal_array.sample(normal_samp, _4550.xy, uint(rint(_4550.z)), gradient2d(_4242, _4245)).xyz * 2.0) - float3(1.0);
                _11603 = orm_array.sample(orm_samp, _4550.xy, uint(rint(_4550.z)), gradient2d(_4242, _4245)).xyz;
                _11599 = albedo_array.sample(albedo_samp, _4550.xy, uint(rint(_4550.z)), gradient2d(_4242, _4245)).xyz;
            }
            float3 _4600 = _4511;
            float2 _4602 = _4600.xy * _2783.detail.x;
            _4511.x = _4602.x;
            _4511.y = _4602.y;
            float3 _4614 = _4511;
            float2 _4616 = _4614.xy + float2(_4182.x, dot(_4182, float3(0.0, 0.0, -1.0)));
            _4511.x = _4616.x;
            _4511.y = _4616.y;
            _4511.z *= abs(_4182.y);
            _11612 = _11284 + ((_2783.tints[_11282].xyz * _4084[_11282]) * _11599);
            _11611 = _11186 + (_11603 * _4084[_11282]);
            _11610 = _11283 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4511.x) + (float3(0.0, 0.0, -1.0) * _4511.y)) + (float3(0.0, 1.0, 0.0) * _4511.z)) * _4084[_11282]);
            break;
        } while(false);
        _11186 = _11611;
    }
    float3 _11351;
    float3 _11352;
    if (_4212 > 0.0)
    {
        float3 _4262 = powr(abs(_4182), float3(4.0));
        float3 _4097 = _4262;
        _4097 = _4262 * (_4212 / ((_4097.x + _4097.y) + _4097.z));
        float _4280 = (_4077.x < 0.0) ? (-1.0) : 1.0;
        float _4284 = (_4077.z < 0.0) ? (-1.0) : 1.0;
        float2 _4295 = float2((-_4280) * in.v_world_pos.z, -in.v_world_pos.y) * _2783.cliff_params.w;
        float2 _4306 = float2((-_4280) * _4075.z, -_4075.y) * _2783.cliff_params.w;
        float2 _4317 = float2((-_4280) * _4076.z, -_4076.y) * _2783.cliff_params.w;
        float3 _4320 = float3(0.0, 0.0, -_4280);
        float3 _4322 = float3(_4280, 0.0, 0.0);
        float3 _11304;
        float3 _11305;
        float3 _11306;
        do
        {
            if (_4097.x < 0.00200000009499490261077880859375)
            {
                _11306 = _11284;
                _11305 = _11186;
                _11304 = _11283;
                break;
            }
            float3 _4890;
            float3 _11293;
            float3 _11297;
            if (_2783.detail.z > 0.5)
            {
                float2 _5057 = (_4295 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5059 = floor(_5057);
                float2 _5032 = fract(_5057);
                float3 _11285;
                float2 _11286;
                float2 _11287;
                float2 _11288;
                if ((_5032.x + _5032.y) < 1.0)
                {
                    _11288 = _5059 + float2(0.0, 1.0);
                    _11287 = _5059 + float2(1.0, 0.0);
                    _11286 = _5059;
                    _11285 = float3((1.0 - _5032.x) - _5032.y, _5032.x, _5032.y);
                }
                else
                {
                    _11288 = _5059 + float2(1.0, 0.0);
                    _11287 = _5059 + float2(0.0, 1.0);
                    _11286 = _5059 + float2(1.0);
                    _11285 = float3((_5032.x + _5032.y) - 1.0, 1.0 - _5032.x, 1.0 - _5032.y);
                }
                float3 _5110 = powr(fast::max(_11285, float3(9.9999997473787516355514526367188e-05)), float3(_2783.detail.z));
                float3 _5037 = _5110;
                _5037 = _5110 / float3(fast::max((_5037.x + _5037.y) + _5037.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5126 = spvUnsafeArray<float2, 3>({ _11286, _11287, _11288 });
                spvUnsafeArray<float2, 3> _5038 = _5126;
                spvUnsafeArray<float, 3> _5133 = spvUnsafeArray<float, 3>({ _5037.x, _5037.y, _5037.z });
                spvUnsafeArray<float, 3> _5039 = _5133;
                float _5135 = fast::clamp(_2783.detail.w, 0.0, 1.0);
                float3 _11290;
                float3 _11291;
                float3 _11292;
                _11292 = float3(0.0);
                _11291 = float3(0.0);
                _11290 = float3(0.0);
                float3 _5192;
                float3 _5206;
                float3 _5249;
                for (int _11289 = 0; _11289 < 3; _11292 = _5249, _11291 = _5206, _11290 = _5192, _11289++)
                {
                    float2 _5265 = fract(sin(float2(dot(_5038[_11289], float2(127.09999847412109375, 311.70001220703125)), dot(_5038[_11289], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5042 = _5265;
                    float _5149 = (_5042.x * 6.283185482025146484375) * _5135;
                    float _5151 = cos(_5149);
                    float _5153 = sin(_5149);
                    float2x2 _5161 = float2x2(float2(_5151, -_5153), float2(_5153, _5151));
                    float2 _5169 = _4306 * _5161;
                    float2 _5172 = _4317 * _5161;
                    float3 _5178 = float3((_4295 * _5161) + _5265, float(_4199));
                    _5192 = _11290 + (albedo_array.sample(albedo_samp, _5178.xy, uint(rint(_5178.z)), gradient2d(_5169, _5172)).xyz * _5039[_11289]);
                    _5206 = _11291 + (orm_array.sample(orm_samp, _5178.xy, uint(rint(_5178.z)), gradient2d(_5169, _5172)).xyz * _5039[_11289]);
                    float3 _5052 = (normal_array.sample(normal_samp, _5178.xy, uint(rint(_5178.z)), gradient2d(_5169, _5172)).xyz * 2.0) - float3(1.0);
                    _5249 = _11292 + (float3((_5151 * _5052.x) + (_5153 * _5052.y), ((-_5153) * _5052.x) + (_5151 * _5052.y), _5052.z) * _5039[_11289]);
                }
                _4890 = _11292;
                _11297 = _11291;
                _11293 = _11290;
            }
            else
            {
                float3 _4929 = float3(_4295, float(_4199));
                _4890 = (normal_array.sample(normal_samp, _4929.xy, uint(rint(_4929.z)), gradient2d(_4306, _4317)).xyz * 2.0) - float3(1.0);
                _11297 = orm_array.sample(orm_samp, _4929.xy, uint(rint(_4929.z)), gradient2d(_4306, _4317)).xyz;
                _11293 = albedo_array.sample(albedo_samp, _4929.xy, uint(rint(_4929.z)), gradient2d(_4306, _4317)).xyz;
            }
            float3 _4979 = _4890;
            float2 _4981 = _4979.xy * _2783.detail.x;
            _4890.x = _4981.x;
            _4890.y = _4981.y;
            float3 _4993 = _4890;
            float2 _4995 = _4993.xy + float2(dot(_4182, _4320), _4182.y);
            _4890.x = _4995.x;
            _4890.y = _4995.y;
            _4890.z *= abs(dot(_4182, _4322));
            _11306 = _11284 + ((_2783.tints[_4199].xyz * _4097.x) * _11293);
            _11305 = _11186 + (_11297 * _4097.x);
            _11304 = _11283 + (fast::normalize(((_4320 * _4890.x) + (float3(0.0, 1.0, 0.0) * _4890.y)) + (_4322 * _4890.z)) * _4097.x);
            break;
        } while(false);
        _11186 = _11305;
        float2 _4339 = float2(_4284 * in.v_world_pos.x, -in.v_world_pos.y) * _2783.cliff_params.w;
        float2 _4349 = float2(_4284 * _4075.x, -_4075.y) * _2783.cliff_params.w;
        float2 _4359 = float2(_4284 * _4076.x, -_4076.y) * _2783.cliff_params.w;
        float3 _4361 = float3(_4284, 0.0, 0.0);
        float3 _4363 = float3(0.0, 0.0, _4284);
        float3 _11326;
        float3 _11327;
        float3 _11328;
        do
        {
            if (_4097.z < 0.00200000009499490261077880859375)
            {
                _11328 = _11306;
                _11327 = _11305;
                _11326 = _11304;
                break;
            }
            float3 _5269;
            float3 _11315;
            float3 _11319;
            if (_2783.detail.z > 0.5)
            {
                float2 _5436 = (_4339 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5438 = floor(_5436);
                float2 _5411 = fract(_5436);
                float3 _11307;
                float2 _11308;
                float2 _11309;
                float2 _11310;
                if ((_5411.x + _5411.y) < 1.0)
                {
                    _11310 = _5438 + float2(0.0, 1.0);
                    _11309 = _5438 + float2(1.0, 0.0);
                    _11308 = _5438;
                    _11307 = float3((1.0 - _5411.x) - _5411.y, _5411.x, _5411.y);
                }
                else
                {
                    _11310 = _5438 + float2(1.0, 0.0);
                    _11309 = _5438 + float2(0.0, 1.0);
                    _11308 = _5438 + float2(1.0);
                    _11307 = float3((_5411.x + _5411.y) - 1.0, 1.0 - _5411.x, 1.0 - _5411.y);
                }
                float3 _5489 = powr(fast::max(_11307, float3(9.9999997473787516355514526367188e-05)), float3(_2783.detail.z));
                float3 _5416 = _5489;
                _5416 = _5489 / float3(fast::max((_5416.x + _5416.y) + _5416.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5505 = spvUnsafeArray<float2, 3>({ _11308, _11309, _11310 });
                spvUnsafeArray<float2, 3> _5417 = _5505;
                spvUnsafeArray<float, 3> _5512 = spvUnsafeArray<float, 3>({ _5416.x, _5416.y, _5416.z });
                spvUnsafeArray<float, 3> _5418 = _5512;
                float _5514 = fast::clamp(_2783.detail.w, 0.0, 1.0);
                float3 _11312;
                float3 _11313;
                float3 _11314;
                _11314 = float3(0.0);
                _11313 = float3(0.0);
                _11312 = float3(0.0);
                float3 _5571;
                float3 _5585;
                float3 _5628;
                for (int _11311 = 0; _11311 < 3; _11314 = _5628, _11313 = _5585, _11312 = _5571, _11311++)
                {
                    float2 _5644 = fract(sin(float2(dot(_5417[_11311], float2(127.09999847412109375, 311.70001220703125)), dot(_5417[_11311], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5421 = _5644;
                    float _5528 = (_5421.x * 6.283185482025146484375) * _5514;
                    float _5530 = cos(_5528);
                    float _5532 = sin(_5528);
                    float2x2 _5540 = float2x2(float2(_5530, -_5532), float2(_5532, _5530));
                    float2 _5548 = _4349 * _5540;
                    float2 _5551 = _4359 * _5540;
                    float3 _5557 = float3((_4339 * _5540) + _5644, float(_4199));
                    _5571 = _11312 + (albedo_array.sample(albedo_samp, _5557.xy, uint(rint(_5557.z)), gradient2d(_5548, _5551)).xyz * _5418[_11311]);
                    _5585 = _11313 + (orm_array.sample(orm_samp, _5557.xy, uint(rint(_5557.z)), gradient2d(_5548, _5551)).xyz * _5418[_11311]);
                    float3 _5431 = (normal_array.sample(normal_samp, _5557.xy, uint(rint(_5557.z)), gradient2d(_5548, _5551)).xyz * 2.0) - float3(1.0);
                    _5628 = _11314 + (float3((_5530 * _5431.x) + (_5532 * _5431.y), ((-_5532) * _5431.x) + (_5530 * _5431.y), _5431.z) * _5418[_11311]);
                }
                _5269 = _11314;
                _11319 = _11313;
                _11315 = _11312;
            }
            else
            {
                float3 _5308 = float3(_4339, float(_4199));
                _5269 = (normal_array.sample(normal_samp, _5308.xy, uint(rint(_5308.z)), gradient2d(_4349, _4359)).xyz * 2.0) - float3(1.0);
                _11319 = orm_array.sample(orm_samp, _5308.xy, uint(rint(_5308.z)), gradient2d(_4349, _4359)).xyz;
                _11315 = albedo_array.sample(albedo_samp, _5308.xy, uint(rint(_5308.z)), gradient2d(_4349, _4359)).xyz;
            }
            float3 _5358 = _5269;
            float2 _5360 = _5358.xy * _2783.detail.x;
            _5269.x = _5360.x;
            _5269.y = _5360.y;
            float3 _5372 = _5269;
            float2 _5374 = _5372.xy + float2(dot(_4182, _4361), _4182.y);
            _5269.x = _5374.x;
            _5269.y = _5374.y;
            _5269.z *= abs(dot(_4182, _4363));
            _11328 = _11306 + ((_2783.tints[_4199].xyz * _4097.z) * _11315);
            _11327 = _11305 + (_11319 * _4097.z);
            _11326 = _11304 + (fast::normalize(((_4361 * _5269.x) + (float3(0.0, 1.0, 0.0) * _5269.y)) + (_4363 * _5269.z)) * _4097.z);
            break;
        } while(false);
        _11186 = _11327;
        float2 _4375 = in.v_world_pos.xz * _2783.cliff_params.w;
        float2 _4379 = _4176.xz * _2783.cliff_params.w;
        float2 _4383 = _4179.xz * _2783.cliff_params.w;
        float3 _11348;
        float3 _11349;
        float3 _11350;
        do
        {
            if (_4097.y < 0.00200000009499490261077880859375)
            {
                _11350 = _11328;
                _11349 = _11327;
                _11348 = _11326;
                break;
            }
            float3 _5648;
            float3 _11337;
            float3 _11341;
            if (_2783.detail.z > 0.5)
            {
                float2 _5815 = (_4375 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5817 = floor(_5815);
                float2 _5790 = fract(_5815);
                float3 _11329;
                float2 _11330;
                float2 _11331;
                float2 _11332;
                if ((_5790.x + _5790.y) < 1.0)
                {
                    _11332 = _5817 + float2(0.0, 1.0);
                    _11331 = _5817 + float2(1.0, 0.0);
                    _11330 = _5817;
                    _11329 = float3((1.0 - _5790.x) - _5790.y, _5790.x, _5790.y);
                }
                else
                {
                    _11332 = _5817 + float2(1.0, 0.0);
                    _11331 = _5817 + float2(0.0, 1.0);
                    _11330 = _5817 + float2(1.0);
                    _11329 = float3((_5790.x + _5790.y) - 1.0, 1.0 - _5790.x, 1.0 - _5790.y);
                }
                float3 _5868 = powr(fast::max(_11329, float3(9.9999997473787516355514526367188e-05)), float3(_2783.detail.z));
                float3 _5795 = _5868;
                _5795 = _5868 / float3(fast::max((_5795.x + _5795.y) + _5795.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5884 = spvUnsafeArray<float2, 3>({ _11330, _11331, _11332 });
                spvUnsafeArray<float2, 3> _5796 = _5884;
                spvUnsafeArray<float, 3> _5891 = spvUnsafeArray<float, 3>({ _5795.x, _5795.y, _5795.z });
                spvUnsafeArray<float, 3> _5797 = _5891;
                float _5893 = fast::clamp(_2783.detail.w, 0.0, 1.0);
                float3 _11334;
                float3 _11335;
                float3 _11336;
                _11336 = float3(0.0);
                _11335 = float3(0.0);
                _11334 = float3(0.0);
                float3 _5950;
                float3 _5964;
                float3 _6007;
                for (int _11333 = 0; _11333 < 3; _11336 = _6007, _11335 = _5964, _11334 = _5950, _11333++)
                {
                    float2 _6023 = fract(sin(float2(dot(_5796[_11333], float2(127.09999847412109375, 311.70001220703125)), dot(_5796[_11333], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5800 = _6023;
                    float _5907 = (_5800.x * 6.283185482025146484375) * _5893;
                    float _5909 = cos(_5907);
                    float _5911 = sin(_5907);
                    float2x2 _5919 = float2x2(float2(_5909, -_5911), float2(_5911, _5909));
                    float2 _5927 = _4379 * _5919;
                    float2 _5930 = _4383 * _5919;
                    float3 _5936 = float3((_4375 * _5919) + _6023, float(_4199));
                    _5950 = _11334 + (albedo_array.sample(albedo_samp, _5936.xy, uint(rint(_5936.z)), gradient2d(_5927, _5930)).xyz * _5797[_11333]);
                    _5964 = _11335 + (orm_array.sample(orm_samp, _5936.xy, uint(rint(_5936.z)), gradient2d(_5927, _5930)).xyz * _5797[_11333]);
                    float3 _5810 = (normal_array.sample(normal_samp, _5936.xy, uint(rint(_5936.z)), gradient2d(_5927, _5930)).xyz * 2.0) - float3(1.0);
                    _6007 = _11336 + (float3((_5909 * _5810.x) + (_5911 * _5810.y), ((-_5911) * _5810.x) + (_5909 * _5810.y), _5810.z) * _5797[_11333]);
                }
                _5648 = _11336;
                _11341 = _11335;
                _11337 = _11334;
            }
            else
            {
                float3 _5687 = float3(_4375, float(_4199));
                _5648 = (normal_array.sample(normal_samp, _5687.xy, uint(rint(_5687.z)), gradient2d(_4379, _4383)).xyz * 2.0) - float3(1.0);
                _11341 = orm_array.sample(orm_samp, _5687.xy, uint(rint(_5687.z)), gradient2d(_4379, _4383)).xyz;
                _11337 = albedo_array.sample(albedo_samp, _5687.xy, uint(rint(_5687.z)), gradient2d(_4379, _4383)).xyz;
            }
            float3 _5737 = _5648;
            float2 _5739 = _5737.xy * _2783.detail.x;
            _5648.x = _5739.x;
            _5648.y = _5739.y;
            float3 _5751 = _5648;
            float2 _5753 = _5751.xy + float2(_4182.x, dot(_4182, float3(0.0, 0.0, -1.0)));
            _5648.x = _5753.x;
            _5648.y = _5753.y;
            _5648.z *= abs(_4182.y);
            _11350 = _11328 + ((_2783.tints[_4199].xyz * _4097.y) * _11337);
            _11349 = _11327 + (_11341 * _4097.y);
            _11348 = _11326 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _5648.x) + (float3(0.0, 0.0, -1.0) * _5648.y)) + (float3(0.0, 1.0, 0.0) * _5648.z)) * _4097.y);
            break;
        } while(false);
        _11186 = _11349;
        _11352 = _11350;
        _11351 = _11348;
    }
    else
    {
        _11352 = _11284;
        _11351 = _11283;
    }
    float3 _4394 = fast::normalize(_11351);
    float _4401 = fast::clamp(_11186.z, 0.0, 1.0);
    float _11353;
    float _11354;
    float3 _11355;
    if (_2783.wet_params.w > 0.5)
    {
        float _4414 = smoothstep(0.0, fast::max(_2783.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _2783.wet_params.x);
        float _4415 = 1.0 - _4414;
        _11355 = _11352 * mix(1.0, 0.680000007152557373046875, _4415);
        _11354 = _4414;
        _11353 = _11186.y * mix(1.0, _2783.wet_params.z, _4415);
    }
    else
    {
        _11355 = _11352;
        _11354 = 1.0;
        _11353 = _11186.y;
    }
    float _4430 = fast::clamp(_11353, 0.04500000178813934326171875, 1.0);
    float _11401;
    float3 _11402;
    float _11403;
    float3 _11407;
    if (any(_325.weather.xyz > float3(0.0)) && (_11354 > 0.0))
    {
        float4 _4453 = float4(_2783.tints[0].w, _2783.tints[1].w, _2783.tints[2].w, _2783.tints[3].w);
        float4 _4140 = _4453;
        float3 _4143 = _4182;
        float _6052 = fast::max(_325.weather.x, 0.85000002384185791015625 * _325.weather.y) * _11354;
        float3 _11374;
        float _11381;
        float3 _11391;
        if ((_6052 > 0.0) && (_4143.y > 0.0))
        {
            float _6075 = (((_6052 * smoothstep(0.0, 0.64999997615814208984375, _4143.y)) * fast::clamp(dot(_4226, _4453) + (_4212 * _4140[min(_4199, 3)]), 0.0, 1.0)) * (1.0 - _4401)) * fast::clamp((_4430 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _6084 = mix(_4430, 0.119999997317790985107421875, 0.7799999713897705078125 * _6075);
            float _11382;
            float3 _11392;
            if (((_4143.y > 0.85000002384185791015625) && (_6052 > 0.449999988079071044921875)) && (_4401 < 1.0))
            {
                float2 _6097 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _6243 = floor(_6097);
                float2 _6245 = fract(_6097);
                float2 _6231 = (_6245 * _6245) * (float2(3.0) - (_6245 * 2.0));
                float3 _6284 = fract(_6243.xyx * 0.103100001811981201171875);
                float3 _6278 = _6284 + float3(dot(_6284, _6284.yzx + float3(33.3300018310546875)));
                float3 _6309 = fract((_6243 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6303 = _6309 + float3(dot(_6309, _6309.yzx + float3(33.3300018310546875)));
                float3 _6334 = fract((_6243 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6328 = _6334 + float3(dot(_6334, _6334.yzx + float3(33.3300018310546875)));
                float3 _6359 = fract((_6243 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6353 = _6359 + float3(dot(_6359, _6359.yzx + float3(33.3300018310546875)));
                float2 _6104 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _6392 = floor(_6104);
                float2 _6394 = fract(_6104);
                float2 _6380 = (_6394 * _6394) * (float2(3.0) - (_6394 * 2.0));
                float3 _6433 = fract(_6392.xyx * 0.103100001811981201171875);
                float3 _6427 = _6433 + float3(dot(_6433, _6433.yzx + float3(33.3300018310546875)));
                float3 _6458 = fract((_6392 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6452 = _6458 + float3(dot(_6458, _6458.yzx + float3(33.3300018310546875)));
                float3 _6483 = fract((_6392 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6477 = _6483 + float3(dot(_6483, _6483.yzx + float3(33.3300018310546875)));
                float3 _6508 = fract((_6392 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6502 = _6508 + float3(dot(_6508, _6508.yzx + float3(33.3300018310546875)));
                float _6107 = (0.7200000286102294921875 * mix(mix(fract((_6278.x + _6278.y) * _6278.z), fract((_6303.x + _6303.y) * _6303.z), _6231.x), mix(fract((_6328.x + _6328.y) * _6328.z), fract((_6353.x + _6353.y) * _6353.z), _6231.x), _6231.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6427.x + _6427.y) * _6427.z), fract((_6452.x + _6452.y) * _6452.z), _6380.x), mix(fract((_6477.x + _6477.y) * _6477.z), fract((_6502.x + _6502.y) * _6502.z), _6380.x), _6380.y));
                float _6122 = ((1.0 - _4401) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _4143.y)) * smoothstep(_6107, _6107 + 0.12999999523162841796875, (_6052 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _11383;
                float3 _11393;
                if (_6122 > 0.0)
                {
                    float2 _11361;
                    do
                    {
                        float _6554 = _325.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, fast::max(length(_4176), length(_4179))));
                        if (_6554 <= 0.0)
                        {
                            _11361 = float2(0.0);
                            break;
                        }
                        float2 _6563 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _6532 = fast::clamp(float4(_325.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _6701 = fract(floor(_6563).xyx * 0.103100001811981201171875);
                        float3 _6695 = _6701 + float3(dot(_6701, _6701.yzx + float3(33.3300018310546875)));
                        float _6719 = fract((_6695.x + _6695.y) * _6695.z);
                        float2 _6658 = (fract(_6563) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6719) - float2(0.5)) * 0.180000007152557373046875);
                        float _6660 = length(_6658);
                        float _6664 = fract((_325.sun_color.w * 1.5499999523162841796875) + _6719);
                        float _6668 = _6660 - (0.310000002384185791015625 * _6664);
                        float _6673 = fast::clamp(1.0 - (abs(_6668) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _6694 = _6658 * (((_6532.x * (((smoothstep(0.0, 0.07999999821186065673828125, _6664) * (1.0 - _6664)) * _6673) * _6673)) * sin(_6668 * 84.0)) / fast::max(_6660, 0.001000000047497451305389404296875));
                        float2 _11358;
                        if (_6532.y > 0.0)
                        {
                            float2 _6583 = (_6563 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _6790 = fract(floor(_6583).xyx * 0.103100001811981201171875);
                            float3 _6784 = _6790 + float3(dot(_6790, _6790.yzx + float3(33.3300018310546875)));
                            float _6808 = fract((_6784.x + _6784.y) * _6784.z);
                            float2 _6747 = (fract(_6583) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6808) - float2(0.5)) * 0.180000007152557373046875);
                            float _6749 = length(_6747);
                            float _6753 = fract(((_325.sun_color.w * 1.4414999485015869140625) + 0.25) + _6808);
                            float _6757 = _6749 - (0.310000002384185791015625 * _6753);
                            float _6762 = fast::clamp(1.0 - (abs(_6757) * 10.5263156890869140625), 0.0, 1.0);
                            _11358 = _6694 + (_6747 * (((_6532.y * (((smoothstep(0.0, 0.07999999821186065673828125, _6753) * (1.0 - _6753)) * _6762) * _6762)) * sin(_6757 * 84.0)) / fast::max(_6749, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11358 = _6694;
                        }
                        float2 _11359;
                        if (_6532.z > 0.0)
                        {
                            float2 _6599 = (_6563 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _6879 = fract(floor(_6599).xyx * 0.103100001811981201171875);
                            float3 _6873 = _6879 + float3(dot(_6879, _6879.yzx + float3(33.3300018310546875)));
                            float _6897 = fract((_6873.x + _6873.y) * _6873.z);
                            float2 _6836 = (fract(_6599) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6897) - float2(0.5)) * 0.180000007152557373046875);
                            float _6838 = length(_6836);
                            float _6842 = fract(((_325.sun_color.w * 1.65850007534027099609375) + 0.5) + _6897);
                            float _6846 = _6838 - (0.310000002384185791015625 * _6842);
                            float _6851 = fast::clamp(1.0 - (abs(_6846) * 10.5263156890869140625), 0.0, 1.0);
                            _11359 = _11358 + (_6836 * (((_6532.z * (((smoothstep(0.0, 0.07999999821186065673828125, _6842) * (1.0 - _6842)) * _6851) * _6851)) * sin(_6846 * 84.0)) / fast::max(_6838, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11359 = _11358;
                        }
                        float2 _11360;
                        if (_6532.w > 0.0)
                        {
                            float2 _6615 = (_6563 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _6968 = fract(floor(_6615).xyx * 0.103100001811981201171875);
                            float3 _6962 = _6968 + float3(dot(_6968, _6968.yzx + float3(33.3300018310546875)));
                            float _6986 = fract((_6962.x + _6962.y) * _6962.z);
                            float2 _6925 = (fract(_6615) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _6986) - float2(0.5)) * 0.180000007152557373046875);
                            float _6927 = length(_6925);
                            float _6931 = fract(((_325.sun_color.w * 1.3329999446868896484375) + 0.75) + _6986);
                            float _6935 = _6927 - (0.310000002384185791015625 * _6931);
                            float _6940 = fast::clamp(1.0 - (abs(_6935) * 10.5263156890869140625), 0.0, 1.0);
                            _11360 = _11359 + (_6925 * (((_6532.w * (((smoothstep(0.0, 0.07999999821186065673828125, _6931) * (1.0 - _6931)) * _6940) * _6940)) * sin(_6935 * 84.0)) / fast::max(_6927, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11360 = _11359;
                        }
                        _11361 = _11360 * (0.3400000035762786865234375 * _6554);
                        break;
                    } while(false);
                    float2 _6032 = _11361;
                    _11393 = fast::normalize(mix(_4394, fast::normalize(float3(_6032.x, 1.0, _6032.y)), float3(_6122)));
                    _11383 = mix(_6084, 0.064999997615814208984375 + (0.07500000298023223876953125 * _325.weather.y), _6122);
                }
                else
                {
                    _11393 = _4394;
                    _11383 = _6084;
                }
                _11392 = _11393;
                _11382 = _11383;
            }
            else
            {
                _11392 = _4394;
                _11382 = _6084;
            }
            _11391 = _11392;
            _11381 = _11382;
            _11374 = _11355 * (1.0 - (0.800000011920928955078125 * _6075));
        }
        else
        {
            _11391 = _4394;
            _11381 = _4430;
            _11374 = _11355;
        }
        float3 _11397;
        float _11398;
        float _11399;
        float3 _11400;
        if ((_325.weather.z > 0.0) && (_4143.y >= 0.0))
        {
            float2 _6171 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _6173 = _6171 * 1.60000002384185791015625;
            float2 _7001 = floor(_6173);
            float2 _7003 = fract(_6173);
            float2 _6989 = (_7003 * _7003) * (float2(3.0) - (_7003 * 2.0));
            float3 _7042 = fract(_7001.xyx * 0.103100001811981201171875);
            float3 _7036 = _7042 + float3(dot(_7042, _7042.yzx + float3(33.3300018310546875)));
            float3 _7067 = fract((_7001 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7061 = _7067 + float3(dot(_7067, _7067.yzx + float3(33.3300018310546875)));
            float3 _7092 = fract((_7001 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7086 = _7092 + float3(dot(_7092, _7092.yzx + float3(33.3300018310546875)));
            float3 _7117 = fract((_7001 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7111 = _7117 + float3(dot(_7117, _7117.yzx + float3(33.3300018310546875)));
            float2 _6177 = _6171 * 7.5;
            float2 _7150 = floor(_6177);
            float2 _7152 = fract(_6177);
            float2 _7138 = (_7152 * _7152) * (float2(3.0) - (_7152 * 2.0));
            float3 _7191 = fract(_7150.xyx * 0.103100001811981201171875);
            float3 _7185 = _7191 + float3(dot(_7191, _7191.yzx + float3(33.3300018310546875)));
            float3 _7216 = fract((_7150 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7210 = _7216 + float3(dot(_7216, _7216.yzx + float3(33.3300018310546875)));
            float3 _7241 = fract((_7150 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7235 = _7241 + float3(dot(_7241, _7241.yzx + float3(33.3300018310546875)));
            float3 _7266 = fract((_7150 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7260 = _7266 + float3(dot(_7266, _7266.yzx + float3(33.3300018310546875)));
            float _6185 = ((0.7200000286102294921875 * mix(mix(fract((_7036.x + _7036.y) * _7036.z), fract((_7061.x + _7061.y) * _7061.z), _6989.x), mix(fract((_7086.x + _7086.y) * _7086.z), fract((_7111.x + _7111.y) * _7111.z), _6989.x), _6989.y)) + (0.2800000011920928955078125 * mix(mix(fract((_7185.x + _7185.y) * _7185.z), fract((_7210.x + _7210.y) * _7210.z), _7138.x), mix(fract((_7235.x + _7235.y) * _7235.z), fract((_7260.x + _7260.y) * _7260.z), _7138.x), _7138.y))) - 0.5;
            float _6187 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _325.weather.z) + (_6185 * 0.2700000107288360595703125);
            float _6202 = (smoothstep(_6187 - 0.10999999940395355224609375, _6187 + 0.10999999940395355224609375, dot(_4182, fast::normalize(float3(_325.hemi_sky.w, 1.0, _325.hemi_ground.w)))) * fast::clamp(_325.weather.z * 4.0, 0.0, 1.0)) * _11354;
            _11400 = fast::normalize(mix(_11391, _4182, float3(0.699999988079071044921875 * _6202)));
            _11399 = _4401 * (1.0 - _6202);
            _11398 = mix(_11381, 0.4600000083446502685546875, _6202);
            _11397 = mix(_11374, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_6202));
        }
        else
        {
            _11400 = _11391;
            _11399 = _4401;
            _11398 = _11381;
            _11397 = _11374;
        }
        _11407 = _11400;
        _11403 = _11398;
        _11402 = _11397;
        _11401 = _11399;
    }
    else
    {
        _11407 = _4394;
        _11403 = _4430;
        _11402 = _11355;
        _11401 = _4401;
    }
    float3 _4152 = _4182;
    float3 _11404;
    float _11405;
    do
    {
        if ((_325.art_moss_amount.w <= 0.0) || (_11401 >= 1.0))
        {
            _11405 = _11403;
            _11404 = _11402;
            break;
        }
        float _7304 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _4152.y);
        if (_7304 <= 0.0)
        {
            _11405 = _11403;
            _11404 = _11402;
            break;
        }
        float2 _7316 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
        float2 _7358 = floor(_7316);
        float2 _7360 = fract(_7316);
        float2 _7346 = (_7360 * _7360) * (float2(3.0) - (_7360 * 2.0));
        float3 _7399 = fract(_7358.xyx * 0.103100001811981201171875);
        float3 _7393 = _7399 + float3(dot(_7399, _7399.yzx + float3(33.3300018310546875)));
        float3 _7424 = fract((_7358 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
        float3 _7418 = _7424 + float3(dot(_7424, _7424.yzx + float3(33.3300018310546875)));
        float3 _7449 = fract((_7358 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
        float3 _7443 = _7449 + float3(dot(_7449, _7449.yzx + float3(33.3300018310546875)));
        float3 _7474 = fract((_7358 + float2(1.0)).xyx * 0.103100001811981201171875);
        float3 _7468 = _7474 + float3(dot(_7474, _7474.yzx + float3(33.3300018310546875)));
        float _7329 = fast::clamp(((_325.art_moss_amount.w * _7304) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_7393.x + _7393.y) * _7393.z), fract((_7418.x + _7418.y) * _7418.z), _7346.x), mix(fract((_7443.x + _7443.y) * _7443.z), fract((_7468.x + _7468.y) * _7468.z), _7346.x), _7346.y)))) * (1.0 - fast::clamp(_11401, 0.0, 1.0)), 0.0, 1.0);
        _11405 = mix(_11403, fast::max(_11403, 0.7799999713897705078125), _7329);
        _11404 = mix(_11402, _325.art_moss_amount.xyz, float3(_7329 * 0.7200000286102294921875));
        break;
    } while(false);
    float4 _7840;
    float _4496 = mix(1.0, fast::clamp(_11186.x, 0.0, 1.0), fast::clamp(_2783.detail.y, 0.0, 1.0));
    float3 _4162 = _11404;
    do
    {
        int _7581 = int(_2783.style_art.x);
        float3 _11409;
        do
        {
            if (_7581 == 9)
            {
                float3 _7856 = cross(_4176, _4179);
                float3 _7886 = _7856 * rsqrt(fast::max(dot(_7856, _7856), 1.000000016862383526387164645044e-16));
                _11409 = select(_7886, -_7886, bool3(dot(_7886, _4182) < 0.0));
                break;
            }
            float3 _7874 = mix(_4182, _11407, float3((_7581 == 8) ? 0.3400000035762786865234375 : 0.12999999523162841796875));
            _11409 = _7874 * rsqrt(fast::max(dot(_7874, _7874), 1.000000016862383526387164645044e-16));
            break;
        } while(false);
        float3 _7592 = _325.camera_pos.xyz - in.v_world_pos;
        float3 _7603 = select(_7592 * rsqrt(fast::max(dot(_7592, _7592), 1.000000016862383526387164645044e-16)), -_340.forward_falloff.xyz, bool3(_2783.style_art.w > 0.5));
        float _11472;
        if ((_325.flags & 4u) != 0u)
        {
            _11472 = _4496 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _325.inv_screen), level(0.0)).w, fast::clamp(_325.ao_strength, 0.0, 1.0));
        }
        else
        {
            _11472 = _4496;
        }
        float _8131 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _11461;
        do
        {
            float _8175 = dot(in.v_world_pos - _325.camera_pos.xyz, _340.forward_falloff.xyz);
            if (_8175 >= _340.splits.w)
            {
                _11461 = 1.0;
                break;
            }
            int _8196 = (_8175 > _340.splits.z) ? 3 : ((_8175 > _340.splits.y) ? 2 : int(_8175 > _340.splits.x));
            float4x4 _8147 = transpose(_340.cascade_vp[_8196]);
            float _11429;
            do
            {
                float _8293 = (_8196 < 0) ? _325.shadow_texel_bias.z : _325.shadow_texel_bias.x;
                float _11411;
                if (_8196 < 0)
                {
                    float _8305 = fast::max(_325.lamp_dir_outer[_325.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _11411 = (((fast::max(0.0, (_340.cascade_vp[_8196] * float4(in.v_world_pos, 1.0)).w) * _8293) * 2.0) * sqrt(fast::clamp(1.0 - (_8305 * _8305), 0.0, 1.0))) / _8305;
                }
                else
                {
                    _11411 = _340.world_texel[max(0, _8196)];
                }
                float4 _8352 = _340.cascade_vp[_8196] * float4(in.v_world_pos + (_4182 * ((_11411 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4182, _325.sun_dir_and_intensity.xyz) * dot(_4182, _325.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _8255 = _8352;
                if (_8255.w <= 0.0)
                {
                    _11429 = 1.0;
                    break;
                }
                float3 _8363 = _8352.xyz / float3(_8255.w);
                float3 _8256 = _8363;
                float2 _8368 = (_8363.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_8368 < float2(0.0)) || any(_8368 > float2(1.0))) || (_8256.z < 0.0)) || (_8256.z > 1.0))
                {
                    _11429 = 1.0;
                    break;
                }
                float4 _8392 = _340.cascade_vp[_8196] * float4(_4176, 0.0);
                float4 _8258 = _8392;
                float4 _8399 = _340.cascade_vp[_8196] * float4(_4179, 0.0);
                float4 _8259 = _8399;
                float3 _8260 = (_8392.xyz - (_8363 * _8258.w)) * float3(0.5, -0.5, 1.0);
                float3 _8261 = (_8399.xyz - (_8363 * _8259.w)) * float3(0.5, -0.5, 1.0);
                float _8426 = (_8260.x * _8261.y) - (_8260.y * _8261.x);
                float2 _8458 = select(fast::clamp(float2((_8260.z * _8261.y) - (_8260.y * _8261.z), (_8260.x * _8261.z) - (_8260.z * _8261.x)) / float2(_8426), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8426) < 9.9999999600419720025001879548654e-13));
                float _8475 = (_8256.z - ((_8196 < 0) ? _325.shadow_texel_bias.w : _325.shadow_texel_bias.y)) - dot(abs(_8458), float2(_8293) * 0.550000011920928955078125);
                float _11418;
                if ((_340.up_pcss.w > 0.0) && (_8196 <= 0))
                {
                    float _11413;
                    float _11414;
                    _11414 = 0.0;
                    _11413 = 0.0;
                    float _11617;
                    float _11618;
                    for (int _11412 = 0; _11412 < 16; _11414 = _11618, _11413 = _11617, _11412++)
                    {
                        float _8604 = (float(_11412) * 2.3999631404876708984375) + _8131;
                        float2 _8493 = (float2(cos(_8604), sin(_8604)) * sqrt((float(_11412) + 0.5) * 0.0625)) * (6.0 * _8293);
                        float2 _8496 = _8368 + _8493;
                        float _11424;
                        do
                        {
                            if (_8196 < 0)
                            {
                                _11424 = spot_depth.sample(spot_samp, _8496, level(0.0)).x;
                                break;
                            }
                            float3 _8639 = float3(_8496, float(_8196));
                            _11424 = sun_depth.sample(sun_samp, _8639.xy, uint(rint(_8639.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_11424 < (_8475 + dot(_8458, _8493)))
                        {
                            _11618 = _11414 + ((_8196 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11424 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _325.lamp_pos_radius[min(5u, _325.shadow_lamp)].w)))))) : _11424);
                            _11617 = _11413 + 1.0;
                        }
                        else
                        {
                            _11618 = _11414;
                            _11617 = _11413;
                        }
                    }
                    float _11419;
                    if (_11413 > 0.0)
                    {
                        float _8538 = _11414 / _11413;
                        _11419 = fast::clamp(0.800000011920928955078125 + (((_8196 < 0) ? ((_8255.w - _8538) / fast::max(_8538, 0.1500000059604644775390625)) : ((_8256.z - _8538) / length(_8147[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _11419 = 1.7000000476837158203125;
                    }
                    _11418 = _11419;
                }
                else
                {
                    _11418 = 1.7000000476837158203125;
                }
                float _11416;
                _11416 = 0.0;
                float _8588;
                for (int _11415 = 0; _11415 < 16; _11416 = _8588, _11415++)
                {
                    float _8651 = (float(_11415) * 2.3999631404876708984375) + _8131;
                    float2 _8575 = (float2(cos(_8651), sin(_8651)) * sqrt((float(_11415) + 0.5) * 0.0625)) * (_8293 * _11418);
                    float2 _8583 = _8368 + _8575;
                    float _11421;
                    do
                    {
                        if (_8196 < 0)
                        {
                            _11421 = spot_depth.sample(spot_samp, _8583, level(0.0)).x;
                            break;
                        }
                        float3 _8686 = float3(_8583, float(_8196));
                        _11421 = sun_depth.sample(sun_samp, _8686.xy, uint(rint(_8686.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _8588 = _11416 + step(_8475 + dot(_8458, _8575), _11421);
                }
                _11429 = _11416 * 0.0625;
                break;
            } while(false);
            float _8219 = smoothstep(_340.splits[_8196] * 0.89999997615814208984375, _340.splits[_8196], _8175);
            float _11460;
            if (_8219 > 0.0)
            {
                float _11459;
                if (_8196 < 3)
                {
                    int _8227 = _8196 + 1;
                    int _8229 = _8196 + 1;
                    float4x4 _8157 = transpose(_340.cascade_vp[_8229]);
                    float _11448;
                    do
                    {
                        float _8736 = (_8227 < 0) ? _325.shadow_texel_bias.z : _325.shadow_texel_bias.x;
                        float _11430;
                        if (_8227 < 0)
                        {
                            float _8748 = fast::max(_325.lamp_dir_outer[_325.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _11430 = (((fast::max(0.0, (_340.cascade_vp[_8229] * float4(in.v_world_pos, 1.0)).w) * _8736) * 2.0) * sqrt(fast::clamp(1.0 - (_8748 * _8748), 0.0, 1.0))) / _8748;
                        }
                        else
                        {
                            _11430 = _340.world_texel[max(0, _8227)];
                        }
                        float4 _8795 = _340.cascade_vp[_8229] * float4(in.v_world_pos + (_4182 * ((_11430 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4182, _325.sun_dir_and_intensity.xyz) * dot(_4182, _325.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _8698 = _8795;
                        if (_8698.w <= 0.0)
                        {
                            _11448 = 1.0;
                            break;
                        }
                        float3 _8806 = _8795.xyz / float3(_8698.w);
                        float3 _8699 = _8806;
                        float2 _8811 = (_8806.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_8811 < float2(0.0)) || any(_8811 > float2(1.0))) || (_8699.z < 0.0)) || (_8699.z > 1.0))
                        {
                            _11448 = 1.0;
                            break;
                        }
                        float4 _8835 = _340.cascade_vp[_8229] * float4(_4176, 0.0);
                        float4 _8701 = _8835;
                        float4 _8842 = _340.cascade_vp[_8229] * float4(_4179, 0.0);
                        float4 _8702 = _8842;
                        float3 _8703 = (_8835.xyz - (_8806 * _8701.w)) * float3(0.5, -0.5, 1.0);
                        float3 _8704 = (_8842.xyz - (_8806 * _8702.w)) * float3(0.5, -0.5, 1.0);
                        float _8869 = (_8703.x * _8704.y) - (_8703.y * _8704.x);
                        float2 _8901 = select(fast::clamp(float2((_8703.z * _8704.y) - (_8703.y * _8704.z), (_8703.x * _8704.z) - (_8703.z * _8704.x)) / float2(_8869), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8869) < 9.9999999600419720025001879548654e-13));
                        float _8918 = (_8699.z - ((_8227 < 0) ? _325.shadow_texel_bias.w : _325.shadow_texel_bias.y)) - dot(abs(_8901), float2(_8736) * 0.550000011920928955078125);
                        float _11437;
                        if ((_340.up_pcss.w > 0.0) && (_8227 <= 0))
                        {
                            float _11432;
                            float _11433;
                            _11433 = 0.0;
                            _11432 = 0.0;
                            float _11622;
                            float _11623;
                            for (int _11431 = 0; _11431 < 16; _11433 = _11623, _11432 = _11622, _11431++)
                            {
                                float _9047 = (float(_11431) * 2.3999631404876708984375) + _8131;
                                float2 _8936 = (float2(cos(_9047), sin(_9047)) * sqrt((float(_11431) + 0.5) * 0.0625)) * (6.0 * _8736);
                                float2 _8939 = _8811 + _8936;
                                float _11443;
                                do
                                {
                                    if (_8227 < 0)
                                    {
                                        _11443 = spot_depth.sample(spot_samp, _8939, level(0.0)).x;
                                        break;
                                    }
                                    float3 _9082 = float3(_8939, float(_8227));
                                    _11443 = sun_depth.sample(sun_samp, _9082.xy, uint(rint(_9082.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_11443 < (_8918 + dot(_8901, _8936)))
                                {
                                    _11623 = _11433 + ((_8227 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11443 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _325.lamp_pos_radius[min(5u, _325.shadow_lamp)].w)))))) : _11443);
                                    _11622 = _11432 + 1.0;
                                }
                                else
                                {
                                    _11623 = _11433;
                                    _11622 = _11432;
                                }
                            }
                            float _11438;
                            if (_11432 > 0.0)
                            {
                                float _8981 = _11433 / _11432;
                                _11438 = fast::clamp(0.800000011920928955078125 + (((_8227 < 0) ? ((_8698.w - _8981) / fast::max(_8981, 0.1500000059604644775390625)) : ((_8699.z - _8981) / length(_8157[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11438 = 1.7000000476837158203125;
                            }
                            _11437 = _11438;
                        }
                        else
                        {
                            _11437 = 1.7000000476837158203125;
                        }
                        float _11435;
                        _11435 = 0.0;
                        float _9031;
                        for (int _11434 = 0; _11434 < 16; _11435 = _9031, _11434++)
                        {
                            float _9094 = (float(_11434) * 2.3999631404876708984375) + _8131;
                            float2 _9018 = (float2(cos(_9094), sin(_9094)) * sqrt((float(_11434) + 0.5) * 0.0625)) * (_8736 * _11437);
                            float2 _9026 = _8811 + _9018;
                            float _11440;
                            do
                            {
                                if (_8227 < 0)
                                {
                                    _11440 = spot_depth.sample(spot_samp, _9026, level(0.0)).x;
                                    break;
                                }
                                float3 _9129 = float3(_9026, float(_8227));
                                _11440 = sun_depth.sample(sun_samp, _9129.xy, uint(rint(_9129.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _9031 = _11435 + step(_8918 + dot(_8901, _9018), _11440);
                        }
                        _11448 = _11435 * 0.0625;
                        break;
                    } while(false);
                    _11459 = _11448;
                }
                else
                {
                    _11459 = 1.0;
                }
                _11460 = mix(_11429, _11459, _8219);
            }
            else
            {
                _11460 = _11429;
            }
            _11461 = _11460;
            break;
        } while(false);
        float _7656 = ((_325.flags & 2u) != 0u) ? _11461 : 1.0;
        float _11499;
        if ((_325.flags & 32u) != 0u)
        {
            _11499 = _7656 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _325.inv_screen), level(0.0)).x;
        }
        else
        {
            _11499 = _7656;
        }
        float3 _11508;
        if ((_325.flags & 8u) != 0u)
        {
            float3 _11509;
            _11509 = float3(0.0);
            float3 _7715;
            for (uint _11462 = 0u; _11462 < min(6u, _325.lamp_count); _11509 = _7715, _11462++)
            {
                float3 _9160 = _325.lamp_pos_radius[_11462].xyz - in.v_world_pos;
                float _9164 = fast::max(dot(_9160, _9160), 9.9999999747524270787835121154785e-07);
                float3 _9168 = _9160 * rsqrt(_9164);
                float _9177 = _9164 / fast::max(_325.lamp_pos_radius[_11462].w * _325.lamp_pos_radius[_11462].w, 9.9999999747524270787835121154785e-07);
                float _9182 = fast::clamp(1.0 - (_9177 * _9177), 0.0, 1.0);
                float _9188 = (_9182 * _9182) / fast::max(_9164, 0.00999999977648258209228515625);
                float _11561;
                if (_325.lamp_inner_spot[_11462].y > 0.5)
                {
                    float _9214 = _9188 * smoothstep(_325.lamp_dir_outer[_11462].w, fast::max(_325.lamp_dir_outer[_11462].w + 9.9999997473787516355514526367188e-06, _325.lamp_inner_spot[_11462].x), dot(-_9168, _325.lamp_dir_outer[_11462].xyz));
                    float _11562;
                    if (_11462 == _325.shadow_lamp)
                    {
                        float _11551;
                        do
                        {
                            float _9304 = fast::max(_325.lamp_dir_outer[_325.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _9351 = _325.spot_light_vp * float4(in.v_world_pos + (_4182 * ((((((fast::max(0.0, (_325.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _325.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_9304 * _9304), 0.0, 1.0))) / _9304) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4182, _9168) * dot(_4182, _9168)), 0.0, 1.0)))), 1.0);
                            float4 _9254 = _9351;
                            if (_9254.w <= 0.0)
                            {
                                _11551 = 1.0;
                                break;
                            }
                            float3 _9362 = _9351.xyz / float3(_9254.w);
                            float3 _9255 = _9362;
                            float2 _9367 = (_9362.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_9367 < float2(0.0)) || any(_9367 > float2(1.0))) || (_9255.z < 0.0)) || (_9255.z > 1.0))
                            {
                                _11551 = 1.0;
                                break;
                            }
                            float4 _9391 = _325.spot_light_vp * float4(_4176, 0.0);
                            float4 _9257 = _9391;
                            float4 _9398 = _325.spot_light_vp * float4(_4179, 0.0);
                            float4 _9258 = _9398;
                            float3 _9259 = (_9391.xyz - (_9362 * _9257.w)) * float3(0.5, -0.5, 1.0);
                            float3 _9260 = (_9398.xyz - (_9362 * _9258.w)) * float3(0.5, -0.5, 1.0);
                            float _9425 = (_9259.x * _9260.y) - (_9259.y * _9260.x);
                            float2 _9457 = select(fast::clamp(float2((_9259.z * _9260.y) - (_9259.y * _9260.z), (_9259.x * _9260.z) - (_9259.z * _9260.x)) / float2(_9425), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_9425) < 9.9999999600419720025001879548654e-13));
                            float _9474 = (_9255.z - _325.shadow_texel_bias.w) - dot(abs(_9457), float2(_325.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _11540;
                            if (_340.up_pcss.w > 0.0)
                            {
                                float _11535;
                                float _11536;
                                _11536 = 0.0;
                                _11535 = 0.0;
                                float _11651;
                                float _11652;
                                for (int _11534 = 0; _11534 < 16; _11536 = _11652, _11535 = _11651, _11534++)
                                {
                                    float _9628;
                                    float _9603 = (float(_11534) * 2.3999631404876708984375) + _8131;
                                    float2 _9492 = (float2(cos(_9603), sin(_9603)) * sqrt((float(_11534) + 0.5) * 0.0625)) * (6.0 * _325.shadow_texel_bias.z);
                                    do
                                    {
                                        _9628 = spot_depth.sample(spot_samp, (_9367 + _9492), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_9628 < (_9474 + dot(_9457, _9492)))
                                    {
                                        _11652 = _11536 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9628 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _325.lamp_pos_radius[min(5u, _325.shadow_lamp)].w))))));
                                        _11651 = _11535 + 1.0;
                                    }
                                    else
                                    {
                                        _11652 = _11536;
                                        _11651 = _11535;
                                    }
                                }
                                float _11541;
                                if (_11535 > 0.0)
                                {
                                    float _9537 = _11536 / _11535;
                                    _11541 = fast::clamp(0.800000011920928955078125 + (((_9254.w - _9537) / fast::max(_9537, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _11541 = 1.7000000476837158203125;
                                }
                                _11540 = _11541;
                            }
                            else
                            {
                                _11540 = 1.7000000476837158203125;
                            }
                            float _11538;
                            _11538 = 0.0;
                            float _9587;
                            for (int _11537 = 0; _11537 < 16; _11538 = _9587, _11537++)
                            {
                                float _9675;
                                float _9650 = (float(_11537) * 2.3999631404876708984375) + _8131;
                                float2 _9574 = (float2(cos(_9650), sin(_9650)) * sqrt((float(_11537) + 0.5) * 0.0625)) * (_325.shadow_texel_bias.z * _11540);
                                do
                                {
                                    _9675 = spot_depth.sample(spot_samp, (_9367 + _9574), level(0.0)).x;
                                    break;
                                } while(false);
                                _9587 = _11538 + step(_9474 + dot(_9457, _9574), _9675);
                            }
                            _11551 = _11538 * 0.0625;
                            break;
                        } while(false);
                        _11562 = _9214 * _11551;
                    }
                    else
                    {
                        _11562 = _9214;
                    }
                    _11561 = _11562;
                }
                else
                {
                    _11561 = _9188;
                }
                float4 _9150 = _325.lamp_color_intensity[_11462];
                float3 _9152 = (_325.lamp_color_intensity[_11462].xyz * _9150.w) * _11561;
                float _11563;
                do
                {
                    if (_325.lamp_inner_spot[_11462].z <= 0.0)
                    {
                        _11563 = 1.0;
                        break;
                    }
                    _11563 = _325.lamp_inner_spot[_11462].z / fast::max(_325.lamp_inner_spot[_11462].z, fast::max(_9152.x, fast::max(_9152.y, _9152.z)));
                    break;
                } while(false);
                _7715 = _11509 + (((_325.lamp_color_intensity[_11462].xyz * _325.lamp_color_intensity[_11462].w) * (_11561 * _11563)) * fast::clamp(0.1500000059604644775390625 + dot(_11409, _9168), 0.0, 1.0));
            }
            _11508 = _11509;
        }
        else
        {
            _11508 = float3(0.0);
        }
        float3 _7724 = reflect(-_7603, _11409);
        float3 _7530 = _11409;
        float3 _9732 = mix(_325.hemi_ground.xyz, _325.hemi_sky.xyz, float3((_7530.y * 0.5) + 0.5));
        float3 _11463;
        do
        {
            if (_325.weather.w <= 0.0)
            {
                _11463 = _9732;
                break;
            }
            _11463 = mix(_9732, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9732, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_325.weather.w));
            break;
        } while(false);
        float3 _7532 = _7724;
        float3 _9772 = mix(_325.hemi_ground.xyz, _325.hemi_sky.xyz, float3((_7532.y * 0.5) + 0.5));
        float3 _11464;
        do
        {
            if (_325.weather.w <= 0.0)
            {
                _11464 = _9772;
                break;
            }
            _11464 = mix(_9772, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9772, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_325.weather.w));
            break;
        } while(false);
        float3 _11502;
        float3 _11504;
        if ((_325.flags & 16u) != 0u)
        {
            float3 _7533 = _11409;
            float3 _9888 = ((((_325.sh[0].xyz * 0.2820949852466583251953125) + ((((_325.sh[1].xyz * _7533.y) + (_325.sh[2].xyz * _7533.z)) + (_325.sh[3].xyz * _7533.x)) * 0.48860299587249755859375)) + (((((_325.sh[4].xyz * _7533.x) * _7533.y) + ((_325.sh[5].xyz * _7533.y) * _7533.z)) + ((_325.sh[7].xyz * _7533.x) * _7533.z)) * 1.09254801273345947265625)) + ((_325.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _7533.z) * _7533.z) - 1.0))) + ((_325.sh[8].xyz * 0.546274006366729736328125) * ((_7533.x * _7533.x) - (_7533.y * _7533.y)));
            float3 _9889 = fast::max(float3(0.0), _9888);
            float3 _11465;
            do
            {
                if (_325.weather.w <= 0.0)
                {
                    _11465 = _9889;
                    break;
                }
                _11465 = mix(_9889, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_9889, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_325.weather.w));
                break;
            } while(false);
            _11504 = env_tex.sample(env_samp, _7724, level(_11405 * _325.max_lod)).xyz * _325.ibl_strength;
            _11502 = (_11465 * _325.ibl_strength) * float3(0.3183098733425140380859375);
        }
        else
        {
            _11504 = _11464;
            _11502 = _11463;
        }
        float4 _7535 = _2783.style_art;
        float3 _7537 = _11409;
        float4 _7547 = float4(1.0, 0.5, 1.0, 0.0);
        int _9981 = int(_7535.x);
        float _9987 = fast::max(0.0, _325.sun_dir_and_intensity.w);
        float3 _9998 = mix(float3(1.0), _325.sun_color.xyz, float3(0.670000016689300537109375)) * ((1.35000002384185791015625 * _9987) / (_9987 + 1.35000002384185791015625));
        float _10001 = dot(_11409, _325.sun_dir_and_intensity.xyz);
        float _10005 = fast::clamp(dot(_11409, _7603), 0.0, 1.0);
        float3 _10009 = _325.sun_dir_and_intensity.xyz + _7603;
        float _10012 = fast::clamp(dot(_11409, _10009 * rsqrt(fast::max(dot(_10009, _10009), 1.000000016862383526387164645044e-16))), 0.0, 1.0);
        float _10017 = fast::clamp(0.5 + (0.5 * _7537.y), 0.0, 1.0);
        float3 _10021 = fast::min(_11502, float3(1.2000000476837158203125)) * _11404;
        float3 _10023 = fast::max(float3(0.0), _11404);
        float3 _9925 = _10023;
        float3 _10028 = mix(float3(0.63999998569488525390625, 0.810000002384185791015625, 1.0), float3(1.0, 0.86000001430511474609375, 0.560000002384185791015625), float3(fast::clamp(_10001 + 0.119999997317790985107421875, 0.0, 1.0)));
        float3 _11511;
        if (_9981 == 1)
        {
            float _10038 = (_7547.y - 0.5) * 1.25;
            float _10046 = smoothstep(_10038 + 0.096999995410442352294921875, _10038 + 0.16299998760223388671875, _10001) * smoothstep(0.329999983310699462890625, 0.689999997615814208984375, _11499);
            float _10077 = mix(0.986999988555908203125, 0.89999997615814208984375, _11405);
            _11511 = mix(((((mix((_10023 * float3(0.4000000059604644775390625, 0.36000001430511474609375, 0.569999992847442626953125)) + float3(0.01400000043213367462158203125, 0.01400000043213367462158203125, 0.03599999845027923583984375), _10023 * (float3(0.2800000011920928955078125, 0.2599999904632568359375, 0.310000002384185791015625) + _9998), float3(_10046)) + (_10021 * 0.119999997317790985107421875)) * mix(0.4600000083446502685546875, 1.0, _11472)) + ((float3(1.0, 0.319999992847442626953125, 0.1599999964237213134765625) * _10023) * ((0.300000011920928955078125 * _10046) * (1.0 - _10046)))) + (((((_9998 * (smoothstep(_10077 - 0.006000000052154064178466796875, _10077 + 0.006000000052154064178466796875, _10012) * (1.0 - (_11405 * 0.87999999523162841796875)))) * _7547.x) * (0.23999999463558197021484375 + (0.64999997615814208984375 * _11401))) + (((_10028 * smoothstep(0.624000012874603271484375, 0.696000039577484130859375, 1.0 - _10005)) * (0.23999999463558197021484375 + (0.1599999964237213134765625 * _10017))) * _7547.z)) * _10046)) + ((fast::min(_11504, float3(1.39999997615814208984375)) * (_11401 * 0.3400000035762786865234375)) * (float3(0.180000007152557373046875) + _10023)), float3(0.010999999940395355224609375, 0.006000000052154064178466796875, 0.02199999988079071044921875), float3(_7547.w));
        }
        else
        {
            float3 _11512;
            if (_9981 == 2)
            {
                float _10138 = ((_10001 * 0.5) + 0.5) * (0.439999997615814208984375 + (0.560000002384185791015625 * _11499));
                float _10407 = smoothstep(0.70500004291534423828125, 0.75499999523162841796875, _10138);
                _11512 = ((((_10023 * (float3(0.37000000476837158203125, 0.319999992847442626953125, 0.449999988079071044921875) + (_9998 * ((float3(0.4099999964237213134765625, 0.4799999892711639404296875, 0.4099999964237213134765625) * smoothstep(0.394999980926513671875, 0.444999992847442626953125, _10138)) + (float3(0.61000001430511474609375, 0.540000021457672119140625, 0.4000000059604644775390625) * _10407))))) + (_10021 * 0.119999997317790985107421875)) * (0.519999980926513671875 + (0.4799999892711639404296875 * _11472))) + float3(0.01600000075995922088623046875, 0.00999999977648258209228515625, 0.02300000004470348358154296875)) + (_10028 * (((_10407 * step(0.9700000286102294921875, _10012)) * (0.20999999344348907470703125 + (0.2599999904632568359375 * _11401))) * (1.0 - _11405)));
            }
            else
            {
                float3 _11513;
                if (_9981 == 3)
                {
                    _11513 = (mix((_10023 * float3(0.4900000095367431640625, 0.4900000095367431640625, 0.769999980926513671875)) + float3(0.0500000007450580596923828125, 0.0529999993741512298583984375, 0.112999998033046722412109375), (_10023 * (float3(0.4000000059604644775390625) + (_9998 * 0.980000019073486328125))) + float3(0.075999997556209564208984375, 0.067639999091625213623046875, 0.05471999943256378173828125), float3(smoothstep(0.097999997437000274658203125, 0.1419999897480010986328125, _10001) * smoothstep(0.430000007152557373046875, 0.670000016689300537109375, _11499))) * (0.839999973773956298828125 + (0.1599999964237213134765625 * _11472))) + (_10021 * 0.0500000007450580596923828125);
                }
                else
                {
                    float3 _11514;
                    if (_9981 == 8)
                    {
                        float3 _9968 = _325.sun_dir_and_intensity.xyz;
                        float3 _10447 = cross(select(float3(1.0, 0.0, 0.0), float3(0.0, 1.0, 0.0), bool3(abs(_9968.y) < 0.980000019073486328125)), _325.sun_dir_and_intensity.xyz);
                        float3 _10487 = _10447 * rsqrt(fast::max(dot(_10447, _10447), 1.000000016862383526387164645044e-16));
                        float2 _10457 = float2(dot(in.v_world_pos, _10487), dot(in.v_world_pos, cross(_325.sun_dir_and_intensity.xyz, _10487)));
                        float2 _10459 = float2(0.086000002920627593994140625, 0.032999999821186065673828125) * _7535.y;
                        float2 _10463 = (_10457 * 1.08000004291534423828125) + _10459;
                        float2 _10497 = floor(_10463);
                        float2 _10499 = fract(_10463);
                        float2 _10489 = (_10499 * _10499) * (float2(3.0) - (_10499 * 2.0));
                        float3 _10535 = fract(_10497.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10529 = _10535 + float3(dot(_10535, _10535.yzx + float3(33.3300018310546875)));
                        float3 _10560 = fract((_10497 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10554 = _10560 + float3(dot(_10560, _10560.yzx + float3(33.3300018310546875)));
                        float3 _10585 = fract((_10497 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10579 = _10585 + float3(dot(_10585, _10585.yzx + float3(33.3300018310546875)));
                        float3 _10610 = fract((_10497 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10604 = _10610 + float3(dot(_10610, _10610.yzx + float3(33.3300018310546875)));
                        float2 _10469 = (_10457 * 3.2000000476837158203125) - (_10459 * 1.39999997615814208984375);
                        float2 _10638 = floor(_10469);
                        float2 _10640 = fract(_10469);
                        float2 _10630 = (_10640 * _10640) * (float2(3.0) - (_10640 * 2.0));
                        float3 _10676 = fract(_10638.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10670 = _10676 + float3(dot(_10676, _10676.yzx + float3(33.3300018310546875)));
                        float3 _10701 = fract((_10638 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10695 = _10701 + float3(dot(_10701, _10701.yzx + float3(33.3300018310546875)));
                        float3 _10726 = fract((_10638 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10720 = _10726 + float3(dot(_10726, _10726.yzx + float3(33.3300018310546875)));
                        float3 _10751 = fract((_10638 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _10745 = _10751 + float3(dot(_10751, _10751.yzx + float3(33.3300018310546875)));
                        float _10476 = smoothstep(0.2599999904632568359375, 0.62000000476837158203125, (0.680000007152557373046875 * mix(mix(fract((_10529.x + _10529.y) * _10529.z), fract((_10554.x + _10554.y) * _10554.z), _10489.x), mix(fract((_10579.x + _10579.y) * _10579.z), fract((_10604.x + _10604.y) * _10604.z), _10489.x), _10489.y)) + (0.319999992847442626953125 * mix(mix(fract((_10670.x + _10670.y) * _10670.z), fract((_10695.x + _10695.y) * _10695.z), _10630.x), mix(fract((_10720.x + _10720.y) * _10720.z), fract((_10745.x + _10745.y) * _10745.z), _10630.x), _10630.y)));
                        float3 _9971 = (powr(_10023, float3(0.86000001430511474609375)) * 0.949999988079071044921875) + float3(0.02500000037252902984619140625, 0.01600000075995922088623046875, 0.02199999988079071044921875);
                        _9971.z += (0.20999999344348907470703125 * fast::max(0.0, _9925.y - fast::max(_9925.x, _9925.z)));
                        _11514 = ((((_9971 * (mix(float3(0.3400000035762786865234375, 0.2199999988079071044921875, 0.319999992847442626953125), float3(0.37999999523162841796875, 0.550000011920928955078125, 0.61000001430511474609375), float3(_10017)) + (((_9998 * (0.14000000059604644775390625 + (1.41999995708465576171875 * fast::clamp((_10001 + 0.23000000417232513427734375) * 0.813008129596710205078125, 0.0, 1.0)))) * ((_7535.z > 0.5) ? (0.7400000095367431640625 + (0.2599999904632568359375 * _10476)) : 1.0)) * _11499))) + (_10021 * 0.1599999964237213134765625)) * mix(float3(0.3499999940395355224609375, 0.2800000011920928955078125, 0.449999988079071044921875), float3(1.0), float3(_11472 * _11472))) + (_9998 * ((powr(_10012, 26.0) * (0.054999999701976776123046875 + (0.100000001490116119384765625 * _11401))) * _11499))) + ((((_10028 * 0.0900000035762786865234375) * powr(1.0 - _10005, 3.0)) * _10017) * _11472);
                    }
                    else
                    {
                        _11514 = (((_10023 * (mix(float3(0.046999998390674591064453125, 0.05099999904632568359375, 0.092000000178813934326171875), float3(0.093000002205371856689453125, 0.20999999344348907470703125, 0.2599999904632568359375), float3(_10017)) + ((_9998 * (fast::clamp(_10001, 0.0, 1.0) * _11499)) * float3(0.949999988079071044921875, 0.730000019073486328125, 0.61000001430511474609375)))) + (_10021 * 0.119999997317790985107421875)) * _11472) + (((fast::min(_11504, float3(1.0)) * _11401) * _10023) * 0.319999992847442626953125);
                    }
                    _11513 = _11514;
                }
                _11512 = _11513;
            }
            _11511 = _11512;
        }
        float3 _7559 = _11409;
        float3 _11526;
        do
        {
            if (_325.art_shadow_rim.w <= 0.0)
            {
                _11526 = float3(0.0);
                break;
            }
            float _10833 = 1.0 - fast::clamp(dot(_11409, _7603), 0.0, 1.0);
            _11526 = _325.art_rim_foliage.xyz * ((((((_325.art_shadow_rim.w * ((_10833 * _10833) * _10833)) * (0.25 + (0.75 * fast::clamp((dot(_11409, _325.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_7559.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_325.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_11499, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_11472, 0.0, 1.0)));
            break;
        } while(false);
        float _7819 = smoothstep(0.039999999105930328369140625, 0.1599999964237213134765625, _4162.y - fast::max(_4162.x, _4162.z));
        float3 _11529;
        do
        {
            if ((_325.art_rim_foliage.w <= 0.0) || (_7819 <= 0.0))
            {
                _11529 = float3(0.0);
                break;
            }
            float _10912 = dot(_11409, _325.sun_dir_and_intensity.xyz);
            float _10925 = fast::clamp(dot(_7603, -_325.sun_dir_and_intensity.xyz), 0.0, 1.0);
            _11529 = ((fast::max(_11404, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_325.sun_color.xyz * fast::max(_325.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_325.art_rim_foliage.w * _7819) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_10912 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_10912, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_10925 * _10925) * sqrt(_10925))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_11499, 0.0, 1.0))) * 0.3183098733425140380859375);
            break;
        } while(false);
        float3 _7833 = fast::max(float3(0.0), ((fast::max(float3(0.0), _11511 + (((float3(0.0599999986588954925537109375) + _10023) * _11508) * 0.319999992847442626953125)) * mix(_325.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(dot(_11409, _325.sun_dir_and_intensity.xyz) * 2.5, 0.0, 1.0) * fast::clamp(_11499, 0.0, 1.0)))) + _11526) + _11529);
        float3 _7573 = _7592;
        float3 _11532;
        do
        {
            float _10988 = fast::clamp(_325.art_haze_amount.w, 0.0, 1.0);
            if (_10988 > 0.0)
            {
                float _10994 = fast::max(_340.forward_falloff.w, 0.0);
                float _11000 = fast::clamp((-_7573.y) * _10994, -40.0, 40.0);
                float _11065 = fast::clamp(dot(-_7603, _325.sun_dir_and_intensity.xyz), 0.0, 1.0);
                float _11068 = _11065 * _11065;
                float _11071 = _11068 * _11068;
                _11532 = mix((mix(select(_325.art_haze_amount.xyz, _325.fog_color_density.xyz, bool3((_325.flags & 1u) != 0u)), _325.art_haze_amount.xyz, float3(_10988)) + (((_325.sun_color.xyz * fast::min(fast::max(_325.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_11071 * _11071))) * 1.0, _7833, float3(exp(-fast::clamp((((((((_325.flags & 1u) != 0u) ? fast::max(_325.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _10988))) + (_10988 * 0.02199999988079071044921875)) * exp(fast::clamp((_340.right_base.w - _325.camera_pos.y) * _10994, -40.0, 40.0))) * length(_7592)) * ((abs(_11000) < 0.001000000047497451305389404296875) ? (1.0 - (_11000 * 0.5)) : ((1.0 - exp(-_11000)) / _11000)), 0.0, 60.0))));
                break;
            }
            float3 _11531;
            if (((_325.flags & 1u) != 0u) && (_325.fog_color_density.w > 0.0))
            {
                float _11115 = fast::max(_340.forward_falloff.w, 0.0);
                float _11121 = fast::clamp((-_7573.y) * _11115, -40.0, 40.0);
                _11531 = mix((_325.fog_color_density.xyz + (((_325.sun_color.xyz * _325.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_7603, _325.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _7833, float3(exp(((-(_325.fog_color_density.w * exp(fast::clamp((_340.right_base.w - _325.camera_pos.y) * _11115, -40.0, 40.0)))) * length(_7592)) * ((abs(_11121) < 0.001000000047497451305389404296875) ? (1.0 - (_11121 * 0.5)) : ((1.0 - exp(-_11121)) / _11121)))));
            }
            else
            {
                _11531 = _7833;
            }
            _11532 = _11531;
            break;
        } while(false);
        _7840 = float4(_11532, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _7840;
    return out;
}
