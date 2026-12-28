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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TerrainFragUniform& _2666 [[buffer(0)]], constant PbrSceneUniform& _426 [[buffer(1)]], constant CascadeUniform& _441 [[buffer(2)]], texture2d_array<float> albedo_array [[texture(0)]], texture2d_array<float> normal_array [[texture(1)]], texture2d_array<float> orm_array [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texturecube<float> env_tex [[texture(5)]], texture2d<float> ao_tex [[texture(6)]], texture2d<float> dfg_tex [[texture(7)]], texture2d<float> contact_tex [[texture(8)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler env_samp [[sampler(5)]], sampler ao_samp [[sampler(6)]], sampler dfg_samp [[sampler(7)]], sampler contact_samp [[sampler(8)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _4084 = dfdx(in.v_world_pos);
    float3 _3895 = _4084;
    float3 _4087 = dfdy(in.v_world_pos);
    float3 _3896 = _4087;
    float3 _4090 = fast::normalize(in.v_world_normal);
    float3 _3897 = _4090;
    float2 _4093 = dfdx(in.v_uv);
    float2 _4096 = dfdy(in.v_uv);
    float3 _4098 = dfdx(_4090);
    float3 _4100 = dfdy(_4090);
    if (!any(in.v_splat > float4(0.0)))
    {
        discard_fragment();
    }
    int _4111 = int(_2666.cliff_params.x + 0.5);
    float _4124 = (_4111 < 4) ? smoothstep(_2666.cliff_params.y, _2666.cliff_params.z, 1.0 - fast::clamp(_3897.y, 0.0, 1.0)) : 0.0;
    float3 _10851 = float3(0.0);
    float4 _4130 = fast::max(in.v_splat, float4(0.0));
    float4 _4138 = _4130 * ((1.0 - _4124) / fast::max(dot(_4130, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float4 _3906 = _4138;
    float3 _10943;
    float3 _10944;
    _10944 = float3(0.0);
    _10943 = float3(0.0);
    float3 _4881;
    float3 _11400;
    float3 _11402;
    for (int _10942 = 0; _10942 < 4; _10944 = _11402, _10943 = _11400, _10942++)
    {
        float2 _4151 = in.v_uv * _2666.uv_scales[_10942];
        float2 _4154 = _4093 * _2666.uv_scales[_10942];
        float2 _4157 = _4096 * _2666.uv_scales[_10942];
        float3 _11401;
        do
        {
            if (_3906[_10942] < 0.00200000009499490261077880859375)
            {
                _11402 = _10944;
                _11401 = _10851;
                _11400 = _10943;
                break;
            }
            float3 _11389;
            float3 _11393;
            if (_2666.detail.z > 0.5)
            {
                float2 _5048 = (_4151 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5050 = floor(_5048);
                float2 _5023 = fract(_5048);
                float3 _11381;
                float2 _11382;
                float2 _11383;
                float2 _11384;
                if ((_5023.x + _5023.y) < 1.0)
                {
                    _11384 = _5050 + float2(0.0, 1.0);
                    _11383 = _5050 + float2(1.0, 0.0);
                    _11382 = _5050;
                    _11381 = float3((1.0 - _5023.x) - _5023.y, _5023.x, _5023.y);
                }
                else
                {
                    _11384 = _5050 + float2(1.0, 0.0);
                    _11383 = _5050 + float2(0.0, 1.0);
                    _11382 = _5050 + float2(1.0);
                    _11381 = float3((_5023.x + _5023.y) - 1.0, 1.0 - _5023.x, 1.0 - _5023.y);
                }
                float3 _5101 = powr(fast::max(_11381, float3(9.9999997473787516355514526367188e-05)), float3(_2666.detail.z));
                float3 _5028 = _5101;
                _5028 = _5101 / float3(fast::max((_5028.x + _5028.y) + _5028.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5117 = spvUnsafeArray<float2, 3>({ _11382, _11383, _11384 });
                spvUnsafeArray<float2, 3> _5029 = _5117;
                spvUnsafeArray<float, 3> _5124 = spvUnsafeArray<float, 3>({ _5028.x, _5028.y, _5028.z });
                spvUnsafeArray<float, 3> _5030 = _5124;
                float _5126 = fast::clamp(_2666.detail.w, 0.0, 1.0);
                float3 _11386;
                float3 _11387;
                float3 _11388;
                _11388 = float3(0.0);
                _11387 = float3(0.0);
                _11386 = float3(0.0);
                float3 _5183;
                float3 _5197;
                float3 _5240;
                for (int _11385 = 0; _11385 < 3; _11388 = _5240, _11387 = _5197, _11386 = _5183, _11385++)
                {
                    float2 _5256 = fract(sin(float2(dot(_5029[_11385], float2(127.09999847412109375, 311.70001220703125)), dot(_5029[_11385], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5033 = _5256;
                    float _5140 = (_5033.x * 6.283185482025146484375) * _5126;
                    float _5142 = cos(_5140);
                    float _5144 = sin(_5140);
                    float2x2 _5152 = float2x2(float2(_5142, -_5144), float2(_5144, _5142));
                    float2 _5160 = _4154 * _5152;
                    float2 _5163 = _4157 * _5152;
                    float3 _5169 = float3((_4151 * _5152) + _5256, float(_10942));
                    _5183 = _11386 + (albedo_array.sample(albedo_samp, _5169.xy, uint(rint(_5169.z)), gradient2d(_5160, _5163)).xyz * _5030[_11385]);
                    _5197 = _11387 + (orm_array.sample(orm_samp, _5169.xy, uint(rint(_5169.z)), gradient2d(_5160, _5163)).xyz * _5030[_11385]);
                    float3 _5043 = (normal_array.sample(normal_samp, _5169.xy, uint(rint(_5169.z)), gradient2d(_5160, _5163)).xyz * 2.0) - float3(1.0);
                    _5240 = _11388 + (float3((_5142 * _5043.x) + (_5144 * _5043.y), ((-_5144) * _5043.x) + (_5142 * _5043.y), _5043.z) * _5030[_11385]);
                }
                _4881 = _11388;
                _11393 = _11387;
                _11389 = _11386;
            }
            else
            {
                float3 _4920 = float3(_4151, float(_10942));
                _4881 = (normal_array.sample(normal_samp, _4920.xy, uint(rint(_4920.z)), gradient2d(_4154, _4157)).xyz * 2.0) - float3(1.0);
                _11393 = orm_array.sample(orm_samp, _4920.xy, uint(rint(_4920.z)), gradient2d(_4154, _4157)).xyz;
                _11389 = albedo_array.sample(albedo_samp, _4920.xy, uint(rint(_4920.z)), gradient2d(_4154, _4157)).xyz;
            }
            float3 _4970 = _4881;
            float2 _4972 = _4970.xy * _2666.detail.x;
            _4881.x = _4972.x;
            _4881.y = _4972.y;
            float3 _4984 = _4881;
            float2 _4986 = _4984.xy + float2(_4090.x, dot(_4090, float3(0.0, 0.0, -1.0)));
            _4881.x = _4986.x;
            _4881.y = _4986.y;
            _4881.z *= abs(_4090.y);
            _11402 = _10944 + ((_2666.tints[_10942].xyz * _3906[_10942]) * _11389);
            _11401 = _10851 + (_11393 * _3906[_10942]);
            _11400 = _10943 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4881.x) + (float3(0.0, 0.0, -1.0) * _4881.y)) + (float3(0.0, 1.0, 0.0) * _4881.z)) * _3906[_10942]);
            break;
        } while(false);
        _10851 = _11401;
    }
    float3 _11011;
    float3 _11012;
    if (_4124 > 0.0)
    {
        float3 _4174 = powr(abs(_4090), float3(4.0));
        float3 _3919 = _4174;
        _3919 = _4174 * (_4124 / ((_3919.x + _3919.y) + _3919.z));
        float _4192 = (_3897.x < 0.0) ? (-1.0) : 1.0;
        float _4196 = (_3897.z < 0.0) ? (-1.0) : 1.0;
        float2 _4207 = float2((-_4192) * in.v_world_pos.z, -in.v_world_pos.y) * _2666.cliff_params.w;
        float2 _4218 = float2((-_4192) * _3895.z, -_3895.y) * _2666.cliff_params.w;
        float2 _4229 = float2((-_4192) * _3896.z, -_3896.y) * _2666.cliff_params.w;
        float3 _4232 = float3(0.0, 0.0, -_4192);
        float3 _4234 = float3(_4192, 0.0, 0.0);
        float3 _10964;
        float3 _10965;
        float3 _10966;
        do
        {
            if (_3919.x < 0.00200000009499490261077880859375)
            {
                _10966 = _10944;
                _10965 = _10851;
                _10964 = _10943;
                break;
            }
            float3 _5260;
            float3 _10953;
            float3 _10957;
            if (_2666.detail.z > 0.5)
            {
                float2 _5427 = (_4207 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5429 = floor(_5427);
                float2 _5402 = fract(_5427);
                float3 _10945;
                float2 _10946;
                float2 _10947;
                float2 _10948;
                if ((_5402.x + _5402.y) < 1.0)
                {
                    _10948 = _5429 + float2(0.0, 1.0);
                    _10947 = _5429 + float2(1.0, 0.0);
                    _10946 = _5429;
                    _10945 = float3((1.0 - _5402.x) - _5402.y, _5402.x, _5402.y);
                }
                else
                {
                    _10948 = _5429 + float2(1.0, 0.0);
                    _10947 = _5429 + float2(0.0, 1.0);
                    _10946 = _5429 + float2(1.0);
                    _10945 = float3((_5402.x + _5402.y) - 1.0, 1.0 - _5402.x, 1.0 - _5402.y);
                }
                float3 _5480 = powr(fast::max(_10945, float3(9.9999997473787516355514526367188e-05)), float3(_2666.detail.z));
                float3 _5407 = _5480;
                _5407 = _5480 / float3(fast::max((_5407.x + _5407.y) + _5407.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5496 = spvUnsafeArray<float2, 3>({ _10946, _10947, _10948 });
                spvUnsafeArray<float2, 3> _5408 = _5496;
                spvUnsafeArray<float, 3> _5503 = spvUnsafeArray<float, 3>({ _5407.x, _5407.y, _5407.z });
                spvUnsafeArray<float, 3> _5409 = _5503;
                float _5505 = fast::clamp(_2666.detail.w, 0.0, 1.0);
                float3 _10950;
                float3 _10951;
                float3 _10952;
                _10952 = float3(0.0);
                _10951 = float3(0.0);
                _10950 = float3(0.0);
                float3 _5562;
                float3 _5576;
                float3 _5619;
                for (int _10949 = 0; _10949 < 3; _10952 = _5619, _10951 = _5576, _10950 = _5562, _10949++)
                {
                    float2 _5635 = fract(sin(float2(dot(_5408[_10949], float2(127.09999847412109375, 311.70001220703125)), dot(_5408[_10949], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5412 = _5635;
                    float _5519 = (_5412.x * 6.283185482025146484375) * _5505;
                    float _5521 = cos(_5519);
                    float _5523 = sin(_5519);
                    float2x2 _5531 = float2x2(float2(_5521, -_5523), float2(_5523, _5521));
                    float2 _5539 = _4218 * _5531;
                    float2 _5542 = _4229 * _5531;
                    float3 _5548 = float3((_4207 * _5531) + _5635, float(_4111));
                    _5562 = _10950 + (albedo_array.sample(albedo_samp, _5548.xy, uint(rint(_5548.z)), gradient2d(_5539, _5542)).xyz * _5409[_10949]);
                    _5576 = _10951 + (orm_array.sample(orm_samp, _5548.xy, uint(rint(_5548.z)), gradient2d(_5539, _5542)).xyz * _5409[_10949]);
                    float3 _5422 = (normal_array.sample(normal_samp, _5548.xy, uint(rint(_5548.z)), gradient2d(_5539, _5542)).xyz * 2.0) - float3(1.0);
                    _5619 = _10952 + (float3((_5521 * _5422.x) + (_5523 * _5422.y), ((-_5523) * _5422.x) + (_5521 * _5422.y), _5422.z) * _5409[_10949]);
                }
                _5260 = _10952;
                _10957 = _10951;
                _10953 = _10950;
            }
            else
            {
                float3 _5299 = float3(_4207, float(_4111));
                _5260 = (normal_array.sample(normal_samp, _5299.xy, uint(rint(_5299.z)), gradient2d(_4218, _4229)).xyz * 2.0) - float3(1.0);
                _10957 = orm_array.sample(orm_samp, _5299.xy, uint(rint(_5299.z)), gradient2d(_4218, _4229)).xyz;
                _10953 = albedo_array.sample(albedo_samp, _5299.xy, uint(rint(_5299.z)), gradient2d(_4218, _4229)).xyz;
            }
            float3 _5349 = _5260;
            float2 _5351 = _5349.xy * _2666.detail.x;
            _5260.x = _5351.x;
            _5260.y = _5351.y;
            float3 _5363 = _5260;
            float2 _5365 = _5363.xy + float2(dot(_4090, _4232), _4090.y);
            _5260.x = _5365.x;
            _5260.y = _5365.y;
            _5260.z *= abs(dot(_4090, _4234));
            _10966 = _10944 + ((_2666.tints[_4111].xyz * _3919.x) * _10953);
            _10965 = _10851 + (_10957 * _3919.x);
            _10964 = _10943 + (fast::normalize(((_4232 * _5260.x) + (float3(0.0, 1.0, 0.0) * _5260.y)) + (_4234 * _5260.z)) * _3919.x);
            break;
        } while(false);
        _10851 = _10965;
        float2 _4251 = float2(_4196 * in.v_world_pos.x, -in.v_world_pos.y) * _2666.cliff_params.w;
        float2 _4261 = float2(_4196 * _3895.x, -_3895.y) * _2666.cliff_params.w;
        float2 _4271 = float2(_4196 * _3896.x, -_3896.y) * _2666.cliff_params.w;
        float3 _4273 = float3(_4196, 0.0, 0.0);
        float3 _4275 = float3(0.0, 0.0, _4196);
        float3 _10986;
        float3 _10987;
        float3 _10988;
        do
        {
            if (_3919.z < 0.00200000009499490261077880859375)
            {
                _10988 = _10966;
                _10987 = _10965;
                _10986 = _10964;
                break;
            }
            float3 _5639;
            float3 _10975;
            float3 _10979;
            if (_2666.detail.z > 0.5)
            {
                float2 _5806 = (_4251 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5808 = floor(_5806);
                float2 _5781 = fract(_5806);
                float3 _10967;
                float2 _10968;
                float2 _10969;
                float2 _10970;
                if ((_5781.x + _5781.y) < 1.0)
                {
                    _10970 = _5808 + float2(0.0, 1.0);
                    _10969 = _5808 + float2(1.0, 0.0);
                    _10968 = _5808;
                    _10967 = float3((1.0 - _5781.x) - _5781.y, _5781.x, _5781.y);
                }
                else
                {
                    _10970 = _5808 + float2(1.0, 0.0);
                    _10969 = _5808 + float2(0.0, 1.0);
                    _10968 = _5808 + float2(1.0);
                    _10967 = float3((_5781.x + _5781.y) - 1.0, 1.0 - _5781.x, 1.0 - _5781.y);
                }
                float3 _5859 = powr(fast::max(_10967, float3(9.9999997473787516355514526367188e-05)), float3(_2666.detail.z));
                float3 _5786 = _5859;
                _5786 = _5859 / float3(fast::max((_5786.x + _5786.y) + _5786.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5875 = spvUnsafeArray<float2, 3>({ _10968, _10969, _10970 });
                spvUnsafeArray<float2, 3> _5787 = _5875;
                spvUnsafeArray<float, 3> _5882 = spvUnsafeArray<float, 3>({ _5786.x, _5786.y, _5786.z });
                spvUnsafeArray<float, 3> _5788 = _5882;
                float _5884 = fast::clamp(_2666.detail.w, 0.0, 1.0);
                float3 _10972;
                float3 _10973;
                float3 _10974;
                _10974 = float3(0.0);
                _10973 = float3(0.0);
                _10972 = float3(0.0);
                float3 _5941;
                float3 _5955;
                float3 _5998;
                for (int _10971 = 0; _10971 < 3; _10974 = _5998, _10973 = _5955, _10972 = _5941, _10971++)
                {
                    float2 _6014 = fract(sin(float2(dot(_5787[_10971], float2(127.09999847412109375, 311.70001220703125)), dot(_5787[_10971], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5791 = _6014;
                    float _5898 = (_5791.x * 6.283185482025146484375) * _5884;
                    float _5900 = cos(_5898);
                    float _5902 = sin(_5898);
                    float2x2 _5910 = float2x2(float2(_5900, -_5902), float2(_5902, _5900));
                    float2 _5918 = _4261 * _5910;
                    float2 _5921 = _4271 * _5910;
                    float3 _5927 = float3((_4251 * _5910) + _6014, float(_4111));
                    _5941 = _10972 + (albedo_array.sample(albedo_samp, _5927.xy, uint(rint(_5927.z)), gradient2d(_5918, _5921)).xyz * _5788[_10971]);
                    _5955 = _10973 + (orm_array.sample(orm_samp, _5927.xy, uint(rint(_5927.z)), gradient2d(_5918, _5921)).xyz * _5788[_10971]);
                    float3 _5801 = (normal_array.sample(normal_samp, _5927.xy, uint(rint(_5927.z)), gradient2d(_5918, _5921)).xyz * 2.0) - float3(1.0);
                    _5998 = _10974 + (float3((_5900 * _5801.x) + (_5902 * _5801.y), ((-_5902) * _5801.x) + (_5900 * _5801.y), _5801.z) * _5788[_10971]);
                }
                _5639 = _10974;
                _10979 = _10973;
                _10975 = _10972;
            }
            else
            {
                float3 _5678 = float3(_4251, float(_4111));
                _5639 = (normal_array.sample(normal_samp, _5678.xy, uint(rint(_5678.z)), gradient2d(_4261, _4271)).xyz * 2.0) - float3(1.0);
                _10979 = orm_array.sample(orm_samp, _5678.xy, uint(rint(_5678.z)), gradient2d(_4261, _4271)).xyz;
                _10975 = albedo_array.sample(albedo_samp, _5678.xy, uint(rint(_5678.z)), gradient2d(_4261, _4271)).xyz;
            }
            float3 _5728 = _5639;
            float2 _5730 = _5728.xy * _2666.detail.x;
            _5639.x = _5730.x;
            _5639.y = _5730.y;
            float3 _5742 = _5639;
            float2 _5744 = _5742.xy + float2(dot(_4090, _4273), _4090.y);
            _5639.x = _5744.x;
            _5639.y = _5744.y;
            _5639.z *= abs(dot(_4090, _4275));
            _10988 = _10966 + ((_2666.tints[_4111].xyz * _3919.z) * _10975);
            _10987 = _10965 + (_10979 * _3919.z);
            _10986 = _10964 + (fast::normalize(((_4273 * _5639.x) + (float3(0.0, 1.0, 0.0) * _5639.y)) + (_4275 * _5639.z)) * _3919.z);
            break;
        } while(false);
        _10851 = _10987;
        float2 _4287 = in.v_world_pos.xz * _2666.cliff_params.w;
        float2 _4291 = _4084.xz * _2666.cliff_params.w;
        float2 _4295 = _4087.xz * _2666.cliff_params.w;
        float3 _11008;
        float3 _11009;
        float3 _11010;
        do
        {
            if (_3919.y < 0.00200000009499490261077880859375)
            {
                _11010 = _10988;
                _11009 = _10987;
                _11008 = _10986;
                break;
            }
            float3 _6018;
            float3 _10997;
            float3 _11001;
            if (_2666.detail.z > 0.5)
            {
                float2 _6185 = (_4287 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _6187 = floor(_6185);
                float2 _6160 = fract(_6185);
                float3 _10989;
                float2 _10990;
                float2 _10991;
                float2 _10992;
                if ((_6160.x + _6160.y) < 1.0)
                {
                    _10992 = _6187 + float2(0.0, 1.0);
                    _10991 = _6187 + float2(1.0, 0.0);
                    _10990 = _6187;
                    _10989 = float3((1.0 - _6160.x) - _6160.y, _6160.x, _6160.y);
                }
                else
                {
                    _10992 = _6187 + float2(1.0, 0.0);
                    _10991 = _6187 + float2(0.0, 1.0);
                    _10990 = _6187 + float2(1.0);
                    _10989 = float3((_6160.x + _6160.y) - 1.0, 1.0 - _6160.x, 1.0 - _6160.y);
                }
                float3 _6238 = powr(fast::max(_10989, float3(9.9999997473787516355514526367188e-05)), float3(_2666.detail.z));
                float3 _6165 = _6238;
                _6165 = _6238 / float3(fast::max((_6165.x + _6165.y) + _6165.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _6254 = spvUnsafeArray<float2, 3>({ _10990, _10991, _10992 });
                spvUnsafeArray<float2, 3> _6166 = _6254;
                spvUnsafeArray<float, 3> _6261 = spvUnsafeArray<float, 3>({ _6165.x, _6165.y, _6165.z });
                spvUnsafeArray<float, 3> _6167 = _6261;
                float _6263 = fast::clamp(_2666.detail.w, 0.0, 1.0);
                float3 _10994;
                float3 _10995;
                float3 _10996;
                _10996 = float3(0.0);
                _10995 = float3(0.0);
                _10994 = float3(0.0);
                float3 _6320;
                float3 _6334;
                float3 _6377;
                for (int _10993 = 0; _10993 < 3; _10996 = _6377, _10995 = _6334, _10994 = _6320, _10993++)
                {
                    float2 _6393 = fract(sin(float2(dot(_6166[_10993], float2(127.09999847412109375, 311.70001220703125)), dot(_6166[_10993], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _6170 = _6393;
                    float _6277 = (_6170.x * 6.283185482025146484375) * _6263;
                    float _6279 = cos(_6277);
                    float _6281 = sin(_6277);
                    float2x2 _6289 = float2x2(float2(_6279, -_6281), float2(_6281, _6279));
                    float2 _6297 = _4291 * _6289;
                    float2 _6300 = _4295 * _6289;
                    float3 _6306 = float3((_4287 * _6289) + _6393, float(_4111));
                    _6320 = _10994 + (albedo_array.sample(albedo_samp, _6306.xy, uint(rint(_6306.z)), gradient2d(_6297, _6300)).xyz * _6167[_10993]);
                    _6334 = _10995 + (orm_array.sample(orm_samp, _6306.xy, uint(rint(_6306.z)), gradient2d(_6297, _6300)).xyz * _6167[_10993]);
                    float3 _6180 = (normal_array.sample(normal_samp, _6306.xy, uint(rint(_6306.z)), gradient2d(_6297, _6300)).xyz * 2.0) - float3(1.0);
                    _6377 = _10996 + (float3((_6279 * _6180.x) + (_6281 * _6180.y), ((-_6281) * _6180.x) + (_6279 * _6180.y), _6180.z) * _6167[_10993]);
                }
                _6018 = _10996;
                _11001 = _10995;
                _10997 = _10994;
            }
            else
            {
                float3 _6057 = float3(_4287, float(_4111));
                _6018 = (normal_array.sample(normal_samp, _6057.xy, uint(rint(_6057.z)), gradient2d(_4291, _4295)).xyz * 2.0) - float3(1.0);
                _11001 = orm_array.sample(orm_samp, _6057.xy, uint(rint(_6057.z)), gradient2d(_4291, _4295)).xyz;
                _10997 = albedo_array.sample(albedo_samp, _6057.xy, uint(rint(_6057.z)), gradient2d(_4291, _4295)).xyz;
            }
            float3 _6107 = _6018;
            float2 _6109 = _6107.xy * _2666.detail.x;
            _6018.x = _6109.x;
            _6018.y = _6109.y;
            float3 _6121 = _6018;
            float2 _6123 = _6121.xy + float2(_4090.x, dot(_4090, float3(0.0, 0.0, -1.0)));
            _6018.x = _6123.x;
            _6018.y = _6123.y;
            _6018.z *= abs(_4090.y);
            _11010 = _10988 + ((_2666.tints[_4111].xyz * _3919.y) * _10997);
            _11009 = _10987 + (_11001 * _3919.y);
            _11008 = _10986 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _6018.x) + (float3(0.0, 0.0, -1.0) * _6018.y)) + (float3(0.0, 1.0, 0.0) * _6018.z)) * _3919.y);
            break;
        } while(false);
        _10851 = _11009;
        _11012 = _11010;
        _11011 = _11008;
    }
    else
    {
        _11012 = _10944;
        _11011 = _10943;
    }
    float3 _4306 = fast::normalize(_11011);
    float3 _3954 = _11012;
    float _4313 = fast::clamp(_10851.z, 0.0, 1.0);
    float _11013;
    float _11014;
    if (_2666.wet_params.w > 0.5)
    {
        float _4326 = smoothstep(0.0, fast::max(_2666.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _2666.wet_params.x);
        float _4327 = 1.0 - _4326;
        _3954 *= mix(1.0, 0.680000007152557373046875, _4327);
        _11014 = _4326;
        _11013 = _10851.y * mix(1.0, _2666.wet_params.z, _4327);
    }
    else
    {
        _11014 = 1.0;
        _11013 = _10851.y;
    }
    float _4342 = fast::clamp(_11013, 0.04500000178813934326171875, 1.0);
    float _4347 = fast::max(length(_4084), length(_4087));
    float2 _3961 = float2(0.0);
    float _11062;
    float _11063;
    float3 _11067;
    if (any(_426.weather.xyz > float3(0.0)) && (_11014 > 0.0))
    {
        float4 _4365 = float4(_2666.tints[0].w, _2666.tints[1].w, _2666.tints[2].w, _2666.tints[3].w);
        float4 _3962 = _4365;
        float3 _3965 = _4090;
        float _6422 = fast::max(_426.weather.x, 0.85000002384185791015625 * _426.weather.y) * _11014;
        float3 _11033;
        float _11040;
        float3 _11050;
        float _11053;
        if ((_6422 > 0.0) && (_3965.y > 0.0))
        {
            float _6445 = (((_6422 * smoothstep(0.0, 0.64999997615814208984375, _3965.y)) * fast::clamp(dot(_4138, _4365) + (_4124 * _3962[min(_4111, 3)]), 0.0, 1.0)) * (1.0 - _4313)) * fast::clamp((_4342 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _6454 = mix(_4342, 0.119999997317790985107421875, 0.7799999713897705078125 * _6445);
            float _11041;
            float3 _11051;
            float _11054;
            if (((_3965.y > 0.85000002384185791015625) && (_6422 > 0.449999988079071044921875)) && (_4313 < 1.0))
            {
                float2 _6467 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _6613 = floor(_6467);
                float2 _6615 = fract(_6467);
                float2 _6601 = (_6615 * _6615) * (float2(3.0) - (_6615 * 2.0));
                float3 _6654 = fract(_6613.xyx * 0.103100001811981201171875);
                float3 _6648 = _6654 + float3(dot(_6654, _6654.yzx + float3(33.3300018310546875)));
                float3 _6679 = fract((_6613 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6673 = _6679 + float3(dot(_6679, _6679.yzx + float3(33.3300018310546875)));
                float3 _6704 = fract((_6613 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6698 = _6704 + float3(dot(_6704, _6704.yzx + float3(33.3300018310546875)));
                float3 _6729 = fract((_6613 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6723 = _6729 + float3(dot(_6729, _6729.yzx + float3(33.3300018310546875)));
                float2 _6474 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _6762 = floor(_6474);
                float2 _6764 = fract(_6474);
                float2 _6750 = (_6764 * _6764) * (float2(3.0) - (_6764 * 2.0));
                float3 _6803 = fract(_6762.xyx * 0.103100001811981201171875);
                float3 _6797 = _6803 + float3(dot(_6803, _6803.yzx + float3(33.3300018310546875)));
                float3 _6828 = fract((_6762 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6822 = _6828 + float3(dot(_6828, _6828.yzx + float3(33.3300018310546875)));
                float3 _6853 = fract((_6762 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6847 = _6853 + float3(dot(_6853, _6853.yzx + float3(33.3300018310546875)));
                float3 _6878 = fract((_6762 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6872 = _6878 + float3(dot(_6878, _6878.yzx + float3(33.3300018310546875)));
                float _6477 = (0.7200000286102294921875 * mix(mix(fract((_6648.x + _6648.y) * _6648.z), fract((_6673.x + _6673.y) * _6673.z), _6601.x), mix(fract((_6698.x + _6698.y) * _6698.z), fract((_6723.x + _6723.y) * _6723.z), _6601.x), _6601.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6797.x + _6797.y) * _6797.z), fract((_6822.x + _6822.y) * _6822.z), _6750.x), mix(fract((_6847.x + _6847.y) * _6847.z), fract((_6872.x + _6872.y) * _6872.z), _6750.x), _6750.y));
                float _6492 = ((1.0 - _4313) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _3965.y)) * smoothstep(_6477, _6477 + 0.12999999523162841796875, (_6422 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _11042;
                float3 _11052;
                if (_6492 > 0.0)
                {
                    float2 _11020;
                    do
                    {
                        float _6924 = _426.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, _4347));
                        if (_6924 <= 0.0)
                        {
                            _11020 = float2(0.0);
                            break;
                        }
                        float2 _6933 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _6902 = fast::clamp(float4(_426.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _7071 = fract(floor(_6933).xyx * 0.103100001811981201171875);
                        float3 _7065 = _7071 + float3(dot(_7071, _7071.yzx + float3(33.3300018310546875)));
                        float _7089 = fract((_7065.x + _7065.y) * _7065.z);
                        float2 _7028 = (fract(_6933) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7089) - float2(0.5)) * 0.180000007152557373046875);
                        float _7030 = length(_7028);
                        float _7034 = fract((_426.sun_color.w * 1.5499999523162841796875) + _7089);
                        float _7038 = _7030 - (0.310000002384185791015625 * _7034);
                        float _7043 = fast::clamp(1.0 - (abs(_7038) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _7064 = _7028 * (((_6902.x * (((smoothstep(0.0, 0.07999999821186065673828125, _7034) * (1.0 - _7034)) * _7043) * _7043)) * sin(_7038 * 84.0)) / fast::max(_7030, 0.001000000047497451305389404296875));
                        float2 _11017;
                        if (_6902.y > 0.0)
                        {
                            float2 _6953 = (_6933 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _7160 = fract(floor(_6953).xyx * 0.103100001811981201171875);
                            float3 _7154 = _7160 + float3(dot(_7160, _7160.yzx + float3(33.3300018310546875)));
                            float _7178 = fract((_7154.x + _7154.y) * _7154.z);
                            float2 _7117 = (fract(_6953) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7178) - float2(0.5)) * 0.180000007152557373046875);
                            float _7119 = length(_7117);
                            float _7123 = fract(((_426.sun_color.w * 1.4414999485015869140625) + 0.25) + _7178);
                            float _7127 = _7119 - (0.310000002384185791015625 * _7123);
                            float _7132 = fast::clamp(1.0 - (abs(_7127) * 10.5263156890869140625), 0.0, 1.0);
                            _11017 = _7064 + (_7117 * (((_6902.y * (((smoothstep(0.0, 0.07999999821186065673828125, _7123) * (1.0 - _7123)) * _7132) * _7132)) * sin(_7127 * 84.0)) / fast::max(_7119, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11017 = _7064;
                        }
                        float2 _11018;
                        if (_6902.z > 0.0)
                        {
                            float2 _6969 = (_6933 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _7249 = fract(floor(_6969).xyx * 0.103100001811981201171875);
                            float3 _7243 = _7249 + float3(dot(_7249, _7249.yzx + float3(33.3300018310546875)));
                            float _7267 = fract((_7243.x + _7243.y) * _7243.z);
                            float2 _7206 = (fract(_6969) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7267) - float2(0.5)) * 0.180000007152557373046875);
                            float _7208 = length(_7206);
                            float _7212 = fract(((_426.sun_color.w * 1.65850007534027099609375) + 0.5) + _7267);
                            float _7216 = _7208 - (0.310000002384185791015625 * _7212);
                            float _7221 = fast::clamp(1.0 - (abs(_7216) * 10.5263156890869140625), 0.0, 1.0);
                            _11018 = _11017 + (_7206 * (((_6902.z * (((smoothstep(0.0, 0.07999999821186065673828125, _7212) * (1.0 - _7212)) * _7221) * _7221)) * sin(_7216 * 84.0)) / fast::max(_7208, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11018 = _11017;
                        }
                        float2 _11019;
                        if (_6902.w > 0.0)
                        {
                            float2 _6985 = (_6933 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _7338 = fract(floor(_6985).xyx * 0.103100001811981201171875);
                            float3 _7332 = _7338 + float3(dot(_7338, _7338.yzx + float3(33.3300018310546875)));
                            float _7356 = fract((_7332.x + _7332.y) * _7332.z);
                            float2 _7295 = (fract(_6985) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7356) - float2(0.5)) * 0.180000007152557373046875);
                            float _7297 = length(_7295);
                            float _7301 = fract(((_426.sun_color.w * 1.3329999446868896484375) + 0.75) + _7356);
                            float _7305 = _7297 - (0.310000002384185791015625 * _7301);
                            float _7310 = fast::clamp(1.0 - (abs(_7305) * 10.5263156890869140625), 0.0, 1.0);
                            _11019 = _11018 + (_7295 * (((_6902.w * (((smoothstep(0.0, 0.07999999821186065673828125, _7301) * (1.0 - _7301)) * _7310) * _7310)) * sin(_7305 * 84.0)) / fast::max(_7297, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11019 = _11018;
                        }
                        _11020 = _11019 * (0.3400000035762786865234375 * _6924);
                        break;
                    } while(false);
                    float2 _6402 = _11020;
                    _11052 = fast::normalize(mix(_4306, fast::normalize(float3(_6402.x, 1.0, _6402.y)), float3(_6492)));
                    _11042 = mix(_6454, 0.064999997615814208984375 + (0.07500000298023223876953125 * _426.weather.y), _6492);
                }
                else
                {
                    _11052 = _4306;
                    _11042 = _6454;
                }
                _11054 = _6492;
                _11051 = _11052;
                _11041 = _11042;
            }
            else
            {
                _11054 = 0.0;
                _11051 = _4306;
                _11041 = _6454;
            }
            _11053 = _11054;
            _11050 = _11051;
            _11040 = _11041;
            _11033 = _3954 * (1.0 - (0.800000011920928955078125 * _6445));
        }
        else
        {
            _11053 = 0.0;
            _11050 = _4306;
            _11040 = _4342;
            _11033 = _3954;
        }
        float _11056;
        float _11057;
        float3 _11058;
        float _11059;
        float _11060;
        float3 _11061;
        if ((_426.weather.z > 0.0) && (_3965.y >= 0.0))
        {
            float2 _6541 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _6543 = _6541 * 1.60000002384185791015625;
            float2 _7371 = floor(_6543);
            float2 _7373 = fract(_6543);
            float2 _7359 = (_7373 * _7373) * (float2(3.0) - (_7373 * 2.0));
            float3 _7412 = fract(_7371.xyx * 0.103100001811981201171875);
            float3 _7406 = _7412 + float3(dot(_7412, _7412.yzx + float3(33.3300018310546875)));
            float3 _7437 = fract((_7371 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7431 = _7437 + float3(dot(_7437, _7437.yzx + float3(33.3300018310546875)));
            float3 _7462 = fract((_7371 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7456 = _7462 + float3(dot(_7462, _7462.yzx + float3(33.3300018310546875)));
            float3 _7487 = fract((_7371 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7481 = _7487 + float3(dot(_7487, _7487.yzx + float3(33.3300018310546875)));
            float2 _6547 = _6541 * 7.5;
            float2 _7520 = floor(_6547);
            float2 _7522 = fract(_6547);
            float2 _7508 = (_7522 * _7522) * (float2(3.0) - (_7522 * 2.0));
            float3 _7561 = fract(_7520.xyx * 0.103100001811981201171875);
            float3 _7555 = _7561 + float3(dot(_7561, _7561.yzx + float3(33.3300018310546875)));
            float3 _7586 = fract((_7520 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7580 = _7586 + float3(dot(_7586, _7586.yzx + float3(33.3300018310546875)));
            float3 _7611 = fract((_7520 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7605 = _7611 + float3(dot(_7611, _7611.yzx + float3(33.3300018310546875)));
            float3 _7636 = fract((_7520 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7630 = _7636 + float3(dot(_7636, _7636.yzx + float3(33.3300018310546875)));
            float _6555 = ((0.7200000286102294921875 * mix(mix(fract((_7406.x + _7406.y) * _7406.z), fract((_7431.x + _7431.y) * _7431.z), _7359.x), mix(fract((_7456.x + _7456.y) * _7456.z), fract((_7481.x + _7481.y) * _7481.z), _7359.x), _7359.y)) + (0.2800000011920928955078125 * mix(mix(fract((_7555.x + _7555.y) * _7555.z), fract((_7580.x + _7580.y) * _7580.z), _7508.x), mix(fract((_7605.x + _7605.y) * _7605.z), fract((_7630.x + _7630.y) * _7630.z), _7508.x), _7508.y))) - 0.5;
            float _6557 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _426.weather.z) + (_6555 * 0.2700000107288360595703125);
            float _6572 = (smoothstep(_6557 - 0.10999999940395355224609375, _6557 + 0.10999999940395355224609375, dot(_4090, fast::normalize(float3(_426.hemi_sky.w, 1.0, _426.hemi_ground.w)))) * fast::clamp(_426.weather.z * 4.0, 0.0, 1.0)) * _11014;
            _11061 = fast::normalize(mix(_11050, _4090, float3(0.699999988079071044921875 * _6572)));
            _11060 = _4313 * (1.0 - _6572);
            _11059 = mix(_11040, 0.4600000083446502685546875, _6572);
            _11058 = mix(_11033, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_6572));
            _11057 = _6572;
            _11056 = _11053 * (1.0 - _6572);
        }
        else
        {
            _11061 = _11050;
            _11060 = _4313;
            _11059 = _11040;
            _11058 = _11033;
            _11057 = 0.0;
            _11056 = _11053;
        }
        _3954 = _11058;
        _3961 = float2(_11056, _11057);
        _11067 = _11061;
        _11063 = _11059;
        _11062 = _11060;
    }
    else
    {
        _11067 = _4306;
        _11063 = _4342;
        _11062 = _4313;
    }
    float3 _3974 = _4090;
    float3 _11064;
    float _11065;
    do
    {
        if ((_426.art_moss_amount.w <= 0.0) || (_11062 >= 1.0))
        {
            _11065 = _11063;
            _11064 = _3954;
            break;
        }
        float _7674 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _3974.y);
        if (_7674 <= 0.0)
        {
            _11065 = _11063;
            _11064 = _3954;
            break;
        }
        float2 _7686 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
        float2 _7728 = floor(_7686);
        float2 _7730 = fract(_7686);
        float2 _7716 = (_7730 * _7730) * (float2(3.0) - (_7730 * 2.0));
        float3 _7769 = fract(_7728.xyx * 0.103100001811981201171875);
        float3 _7763 = _7769 + float3(dot(_7769, _7769.yzx + float3(33.3300018310546875)));
        float3 _7794 = fract((_7728 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
        float3 _7788 = _7794 + float3(dot(_7794, _7794.yzx + float3(33.3300018310546875)));
        float3 _7819 = fract((_7728 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
        float3 _7813 = _7819 + float3(dot(_7819, _7819.yzx + float3(33.3300018310546875)));
        float3 _7844 = fract((_7728 + float2(1.0)).xyx * 0.103100001811981201171875);
        float3 _7838 = _7844 + float3(dot(_7844, _7844.yzx + float3(33.3300018310546875)));
        float _7699 = fast::clamp(((_426.art_moss_amount.w * _7674) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_7763.x + _7763.y) * _7763.z), fract((_7788.x + _7788.y) * _7788.z), _7716.x), mix(fract((_7813.x + _7813.y) * _7813.z), fract((_7838.x + _7838.y) * _7838.z), _7716.x), _7716.y)))) * (1.0 - fast::clamp(_11062, 0.0, 1.0)), 0.0, 1.0);
        _11065 = mix(_11063, fast::max(_11063, 0.7799999713897705078125), _7699);
        _11064 = mix(_3954, _426.art_moss_amount.xyz, float3(_7699 * 0.7200000286102294921875));
        break;
    } while(false);
    _3954 = _11064;
    float _4412 = _11065 * _11065;
    float _4422 = sqrt(sqrt(fast::clamp((_4412 * _4412) + fast::min((dot(_4098, _4098) + dot(_4100, _4100)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float3 _4428 = _426.camera_pos.xyz - in.v_world_pos;
    float3 _4430 = fast::normalize(_4428);
    float _4434 = fast::clamp(dot(_11067, _4430), 0.0, 1.0);
    float3 _4438 = mix(float3(0.039999999105930328369140625), _11064, float3(_11062));
    float3 _11070;
    if (_3961.x > 0.0)
    {
        _11070 = _4438 - float3((0.0199999995529651641845703125 * (1.0 - _11062)) * _3961.x);
    }
    else
    {
        _11070 = _4438;
    }
    float3 _4456 = _3954 * (1.0 - _11062);
    float2 _3986 = float2(dfg_tex.sample(dfg_samp, float2(_4422, _4434), level(0.0)).xy);
    float _4472 = fast::clamp(_3986.x + _3986.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _4479 = float3(1.0) + (_11070 * ((1.0 / _4472) - 1.0));
    float3 _4487 = (_11070 * _3986.x) + float3(_3986.y);
    float3 _4506 = fast::clamp(_4487 / fast::max(float3(1.0) - ((_11070 + ((float3(1.0) - _11070) * float3(0.0476190485060214996337890625))) * (1.0 - _4472)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _4513 = mix(1.0, fast::clamp(_10851.x, 0.0, 1.0), fast::clamp(_2666.detail.y, 0.0, 1.0));
    float _11151;
    float3 _11213;
    if ((_426.flags & 4u) != 0u)
    {
        float4 _4529 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _426.inv_screen), level(0.0));
        float4 _3994 = _4529;
        float _4537 = _4513 * mix(1.0, _3994.w, fast::clamp(_426.ao_strength, 0.0, 1.0));
        float3 _3995 = (_4529.xyz * 2.0) - float3(1.0);
        _11213 = fast::normalize(mix(_11067, ((_441.right_base.xyz * _3995.x) + (_441.up_pcss.xyz * _3995.y)) - (_441.forward_falloff.xyz * _3995.z), float3(_441.features.y * fast::min(0.85000002384185791015625, 1.0 - _4537))));
        _11151 = _4537;
    }
    else
    {
        _11213 = _11067;
        _11151 = _4513;
    }
    float _7868 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _11123;
    if ((_426.flags & 2u) != 0u)
    {
        float _11122;
        do
        {
            float _7912 = dot(in.v_world_pos - _426.camera_pos.xyz, _441.forward_falloff.xyz);
            if (_7912 >= _441.splits.w)
            {
                _11122 = 1.0;
                break;
            }
            int _7933 = (_7912 > _441.splits.z) ? 3 : ((_7912 > _441.splits.y) ? 2 : int(_7912 > _441.splits.x));
            float4x4 _7884 = transpose(_441.cascade_vp[_7933]);
            float _11090;
            do
            {
                float _8030 = (_7933 < 0) ? _426.shadow_texel_bias.z : _426.shadow_texel_bias.x;
                float _11072;
                if (_7933 < 0)
                {
                    float _8042 = fast::max(_426.lamp_dir_outer[_426.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _11072 = (((fast::max(0.0, (_441.cascade_vp[_7933] * float4(in.v_world_pos, 1.0)).w) * _8030) * 2.0) * sqrt(fast::clamp(1.0 - (_8042 * _8042), 0.0, 1.0))) / _8042;
                }
                else
                {
                    _11072 = _441.world_texel[max(0, _7933)];
                }
                float4 _8089 = _441.cascade_vp[_7933] * float4(in.v_world_pos + (_4090 * ((_11072 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4090, _426.sun_dir_and_intensity.xyz) * dot(_4090, _426.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _7992 = _8089;
                if (_7992.w <= 0.0)
                {
                    _11090 = 1.0;
                    break;
                }
                float3 _8100 = _8089.xyz / float3(_7992.w);
                float3 _7993 = _8100;
                float2 _8105 = (_8100.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_8105 < float2(0.0)) || any(_8105 > float2(1.0))) || (_7993.z < 0.0)) || (_7993.z > 1.0))
                {
                    _11090 = 1.0;
                    break;
                }
                float4 _8129 = _441.cascade_vp[_7933] * float4(_4084, 0.0);
                float4 _7995 = _8129;
                float4 _8136 = _441.cascade_vp[_7933] * float4(_4087, 0.0);
                float4 _7996 = _8136;
                float3 _7997 = (_8129.xyz - (_8100 * _7995.w)) * float3(0.5, -0.5, 1.0);
                float3 _7998 = (_8136.xyz - (_8100 * _7996.w)) * float3(0.5, -0.5, 1.0);
                float _8163 = (_7997.x * _7998.y) - (_7997.y * _7998.x);
                float2 _8195 = select(fast::clamp(float2((_7997.z * _7998.y) - (_7997.y * _7998.z), (_7997.x * _7998.z) - (_7997.z * _7998.x)) / float2(_8163), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8163) < 9.9999999600419720025001879548654e-13));
                float _8212 = (_7993.z - ((_7933 < 0) ? _426.shadow_texel_bias.w : _426.shadow_texel_bias.y)) - dot(abs(_8195), float2(_8030) * 0.550000011920928955078125);
                float _11079;
                if ((_441.up_pcss.w > 0.0) && (_7933 <= 0))
                {
                    float _11074;
                    float _11075;
                    _11075 = 0.0;
                    _11074 = 0.0;
                    float _11407;
                    float _11408;
                    for (int _11073 = 0; _11073 < 16; _11075 = _11408, _11074 = _11407, _11073++)
                    {
                        float _8341 = (float(_11073) * 2.3999631404876708984375) + _7868;
                        float2 _8230 = (float2(cos(_8341), sin(_8341)) * sqrt((float(_11073) + 0.5) * 0.0625)) * (6.0 * _8030);
                        float2 _8233 = _8105 + _8230;
                        float _11085;
                        do
                        {
                            if (_7933 < 0)
                            {
                                _11085 = spot_depth.sample(spot_samp, _8233, level(0.0)).x;
                                break;
                            }
                            float3 _8376 = float3(_8233, float(_7933));
                            _11085 = sun_depth.sample(sun_samp, _8376.xy, uint(rint(_8376.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_11085 < (_8212 + dot(_8195, _8230)))
                        {
                            _11408 = _11075 + ((_7933 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11085 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _426.lamp_pos_radius[min(5u, _426.shadow_lamp)].w)))))) : _11085);
                            _11407 = _11074 + 1.0;
                        }
                        else
                        {
                            _11408 = _11075;
                            _11407 = _11074;
                        }
                    }
                    float _11080;
                    if (_11074 > 0.0)
                    {
                        float _8275 = _11075 / _11074;
                        _11080 = fast::clamp(0.800000011920928955078125 + (((_7933 < 0) ? ((_7992.w - _8275) / fast::max(_8275, 0.1500000059604644775390625)) : ((_7993.z - _8275) / length(_7884[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _11080 = 1.7000000476837158203125;
                    }
                    _11079 = _11080;
                }
                else
                {
                    _11079 = 1.7000000476837158203125;
                }
                float _11077;
                _11077 = 0.0;
                float _8325;
                for (int _11076 = 0; _11076 < 16; _11077 = _8325, _11076++)
                {
                    float _8388 = (float(_11076) * 2.3999631404876708984375) + _7868;
                    float2 _8312 = (float2(cos(_8388), sin(_8388)) * sqrt((float(_11076) + 0.5) * 0.0625)) * (_8030 * _11079);
                    float2 _8320 = _8105 + _8312;
                    float _11082;
                    do
                    {
                        if (_7933 < 0)
                        {
                            _11082 = spot_depth.sample(spot_samp, _8320, level(0.0)).x;
                            break;
                        }
                        float3 _8423 = float3(_8320, float(_7933));
                        _11082 = sun_depth.sample(sun_samp, _8423.xy, uint(rint(_8423.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _8325 = _11077 + step(_8212 + dot(_8195, _8312), _11082);
                }
                _11090 = _11077 * 0.0625;
                break;
            } while(false);
            float _7956 = smoothstep(_441.splits[_7933] * 0.89999997615814208984375, _441.splits[_7933], _7912);
            float _11121;
            if (_7956 > 0.0)
            {
                float _11120;
                if (_7933 < 3)
                {
                    int _7964 = _7933 + 1;
                    int _7966 = _7933 + 1;
                    float4x4 _7894 = transpose(_441.cascade_vp[_7966]);
                    float _11109;
                    do
                    {
                        float _8473 = (_7964 < 0) ? _426.shadow_texel_bias.z : _426.shadow_texel_bias.x;
                        float _11091;
                        if (_7964 < 0)
                        {
                            float _8485 = fast::max(_426.lamp_dir_outer[_426.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _11091 = (((fast::max(0.0, (_441.cascade_vp[_7966] * float4(in.v_world_pos, 1.0)).w) * _8473) * 2.0) * sqrt(fast::clamp(1.0 - (_8485 * _8485), 0.0, 1.0))) / _8485;
                        }
                        else
                        {
                            _11091 = _441.world_texel[max(0, _7964)];
                        }
                        float4 _8532 = _441.cascade_vp[_7966] * float4(in.v_world_pos + (_4090 * ((_11091 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4090, _426.sun_dir_and_intensity.xyz) * dot(_4090, _426.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _8435 = _8532;
                        if (_8435.w <= 0.0)
                        {
                            _11109 = 1.0;
                            break;
                        }
                        float3 _8543 = _8532.xyz / float3(_8435.w);
                        float3 _8436 = _8543;
                        float2 _8548 = (_8543.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_8548 < float2(0.0)) || any(_8548 > float2(1.0))) || (_8436.z < 0.0)) || (_8436.z > 1.0))
                        {
                            _11109 = 1.0;
                            break;
                        }
                        float4 _8572 = _441.cascade_vp[_7966] * float4(_4084, 0.0);
                        float4 _8438 = _8572;
                        float4 _8579 = _441.cascade_vp[_7966] * float4(_4087, 0.0);
                        float4 _8439 = _8579;
                        float3 _8440 = (_8572.xyz - (_8543 * _8438.w)) * float3(0.5, -0.5, 1.0);
                        float3 _8441 = (_8579.xyz - (_8543 * _8439.w)) * float3(0.5, -0.5, 1.0);
                        float _8606 = (_8440.x * _8441.y) - (_8440.y * _8441.x);
                        float2 _8638 = select(fast::clamp(float2((_8440.z * _8441.y) - (_8440.y * _8441.z), (_8440.x * _8441.z) - (_8440.z * _8441.x)) / float2(_8606), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8606) < 9.9999999600419720025001879548654e-13));
                        float _8655 = (_8436.z - ((_7964 < 0) ? _426.shadow_texel_bias.w : _426.shadow_texel_bias.y)) - dot(abs(_8638), float2(_8473) * 0.550000011920928955078125);
                        float _11098;
                        if ((_441.up_pcss.w > 0.0) && (_7964 <= 0))
                        {
                            float _11093;
                            float _11094;
                            _11094 = 0.0;
                            _11093 = 0.0;
                            float _11412;
                            float _11413;
                            for (int _11092 = 0; _11092 < 16; _11094 = _11413, _11093 = _11412, _11092++)
                            {
                                float _8784 = (float(_11092) * 2.3999631404876708984375) + _7868;
                                float2 _8673 = (float2(cos(_8784), sin(_8784)) * sqrt((float(_11092) + 0.5) * 0.0625)) * (6.0 * _8473);
                                float2 _8676 = _8548 + _8673;
                                float _11104;
                                do
                                {
                                    if (_7964 < 0)
                                    {
                                        _11104 = spot_depth.sample(spot_samp, _8676, level(0.0)).x;
                                        break;
                                    }
                                    float3 _8819 = float3(_8676, float(_7964));
                                    _11104 = sun_depth.sample(sun_samp, _8819.xy, uint(rint(_8819.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_11104 < (_8655 + dot(_8638, _8673)))
                                {
                                    _11413 = _11094 + ((_7964 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11104 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _426.lamp_pos_radius[min(5u, _426.shadow_lamp)].w)))))) : _11104);
                                    _11412 = _11093 + 1.0;
                                }
                                else
                                {
                                    _11413 = _11094;
                                    _11412 = _11093;
                                }
                            }
                            float _11099;
                            if (_11093 > 0.0)
                            {
                                float _8718 = _11094 / _11093;
                                _11099 = fast::clamp(0.800000011920928955078125 + (((_7964 < 0) ? ((_8435.w - _8718) / fast::max(_8718, 0.1500000059604644775390625)) : ((_8436.z - _8718) / length(_7894[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11099 = 1.7000000476837158203125;
                            }
                            _11098 = _11099;
                        }
                        else
                        {
                            _11098 = 1.7000000476837158203125;
                        }
                        float _11096;
                        _11096 = 0.0;
                        float _8768;
                        for (int _11095 = 0; _11095 < 16; _11096 = _8768, _11095++)
                        {
                            float _8831 = (float(_11095) * 2.3999631404876708984375) + _7868;
                            float2 _8755 = (float2(cos(_8831), sin(_8831)) * sqrt((float(_11095) + 0.5) * 0.0625)) * (_8473 * _11098);
                            float2 _8763 = _8548 + _8755;
                            float _11101;
                            do
                            {
                                if (_7964 < 0)
                                {
                                    _11101 = spot_depth.sample(spot_samp, _8763, level(0.0)).x;
                                    break;
                                }
                                float3 _8866 = float3(_8763, float(_7964));
                                _11101 = sun_depth.sample(sun_samp, _8866.xy, uint(rint(_8866.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _8768 = _11096 + step(_8655 + dot(_8638, _8755), _11101);
                        }
                        _11109 = _11096 * 0.0625;
                        break;
                    } while(false);
                    _11120 = _11109;
                }
                else
                {
                    _11120 = 1.0;
                }
                _11121 = mix(_11090, _11120, _7956);
            }
            else
            {
                _11121 = _11090;
            }
            _11122 = _11121;
            break;
        } while(false);
        _11123 = _11122;
    }
    else
    {
        _11123 = 1.0;
    }
    float _11124;
    if ((_426.flags & 32u) != 0u)
    {
        _11124 = _11123 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _426.inv_screen), level(0.0)).x;
    }
    else
    {
        _11124 = _11123;
    }
    float3 _9118;
    float _4620 = _11124 * mix(1.0, fast::clamp((fast::clamp(dot(_11067, _426.sun_dir_and_intensity.xyz), 0.0, 1.0) + ((2.0 * _11151) * _11151)) - 1.0, 0.0, 1.0), 0.75);
    float _8910 = fast::clamp(dot(_11067, _426.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _8914 = fast::max(dot(_11067, _4430), 9.9999997473787516355514526367188e-05);
    float3 _8927 = (_4430 + _426.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4430 + _426.sun_dir_and_intensity.xyz, _4430 + _426.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _8931 = fast::clamp(dot(_11067, _8927), 0.0, 1.0);
    float _8934 = _4422 * _4422;
    float _8937 = _8934 * _8934;
    float _8947 = (1.0 - (_8931 * _8931)) + ((_8931 * _8931) * _8937);
    do
    {
        float3 _9040 = fast::clamp(_4456, float3(0.0), float3(1.0));
        float _9044 = 1.0 / (1.0 + (0.2877933979034423828125 * _4422));
        float _9049 = _9044 * (1.0 + (0.072488211095333099365234375 * _4422));
        float _9125 = 1.0 - _8914;
        float _9082 = dot(_4430, _426.sun_dir_and_intensity.xyz) - (_8914 * _8910);
        float _9146 = 1.0 - _8910;
        _9118 = (((_9040 * _9044) * (1.0 + (_4422 * ((_9082 > 0.0) ? (_9082 / fast::max(fast::max(_8914, _8910), 9.9999999747524270787835121154785e-07)) : _9082)))) + ((((((_9040 * _9040) * _9049) / fast::max(float3(1.0) - (_9040 * (1.0 - _9049)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_9044 * (1.0 + ((_4422 * _9125) * (0.057108528912067413330078125 + (_9125 * (0.4918818771839141845703125 + (_9125 * ((-0.332181453704833984375) + (_9125 * 0.071442998945713043212890625))))))))))) * (1.0 - (_9044 * (1.0 + ((_4422 * _9146) * (0.057108528912067413330078125 + (_9146 * (0.4918818771839141845703125 + (_9146 * ((-0.332181453704833984375) + (_9146 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _9049, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _4640 = ((((((float3(1.0) - _4506) * _9118) + (((_11070 + ((float3(1.0) - _11070) * powr(1.0 - fast::clamp(dot(_4430, _8927), 0.0, 1.0), 5.0))) * ((_8937 / ((3.1415927410125732421875 * _8947) * _8947)) * (0.5 / fast::max((_8910 * sqrt(((_8914 * _8914) * (1.0 - _8937)) + _8937)) + (_8914 * sqrt(((_8910 * _8910) * (1.0 - _8937)) + _8937)), 9.9999999747524270787835121154785e-07)))) * _4479)) * _8910) * _426.sun_color.xyz) * _426.sun_dir_and_intensity.w) * _4620;
    float3 _11289;
    if (_3961.y > 0.0)
    {
        float3 _9206 = floor((in.v_world_pos + (_4430 * 0.0599999986588954925537109375)) * 32.0);
        float3 _9167 = _9206;
        float3 _9244 = fract((_9206.xz + (float2(7.099999904632568359375, 5.30000019073486328125) * _9167.y)).xyx * 0.103100001811981201171875);
        float3 _9238 = _9244 + float3(dot(_9244, _9244.yzx + float3(33.3300018310546875)));
        _11289 = _4640 + ((((((float3(0.64999997615814208984375, 0.800000011920928955078125, 1.0) * ((0.0599999986588954925537109375 * fast::clamp((dot(_11067, _426.sun_dir_and_intensity.xyz) + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0)) + (0.0900000035762786865234375 * powr(1.0 - fast::clamp(dot(_11067, _4430), 0.0, 1.0), 3.0)))) + float3((powr(fract((_9238.x + _9238.y) * _9238.z), 36.0) * powr(fast::clamp(dot(_11067, (_4430 + _426.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4430 + _426.sun_dir_and_intensity.xyz, _4430 + _426.sun_dir_and_intensity.xyz), 9.9999999747524270787835121154785e-07))), 0.0, 1.0), 10.0)) * (1.0 - smoothstep(0.014999999664723873138427734375, 0.04500000178813934326171875, _4347)))) * _3961.y) * _426.sun_color.xyz) * _426.sun_dir_and_intensity.w) * _11124);
    }
    else
    {
        _11289 = _4640;
    }
    float3 _11288;
    if ((_426.flags & 8u) != 0u)
    {
        float3 _11290;
        _11290 = _11289;
        float3 _4708;
        for (uint _11200 = 0u; _11200 < min(6u, _426.lamp_count); _11290 = _4708, _11200++)
        {
            float3 _9286 = _426.lamp_pos_radius[_11200].xyz - in.v_world_pos;
            float _9290 = fast::max(dot(_9286, _9286), 9.9999999747524270787835121154785e-07);
            float3 _9294 = _9286 * rsqrt(_9290);
            float _9303 = _9290 / fast::max(_426.lamp_pos_radius[_11200].w * _426.lamp_pos_radius[_11200].w, 9.9999999747524270787835121154785e-07);
            float _9308 = fast::clamp(1.0 - (_9303 * _9303), 0.0, 1.0);
            float _9314 = (_9308 * _9308) / fast::max(_9290, 0.00999999977648258209228515625);
            float _11332;
            if (_426.lamp_inner_spot[_11200].y > 0.5)
            {
                float _9340 = _9314 * smoothstep(_426.lamp_dir_outer[_11200].w, fast::max(_426.lamp_dir_outer[_11200].w + 9.9999997473787516355514526367188e-06, _426.lamp_inner_spot[_11200].x), dot(-_9294, _426.lamp_dir_outer[_11200].xyz));
                float _11333;
                if (_11200 == _426.shadow_lamp)
                {
                    float _11322;
                    do
                    {
                        float _9417 = fast::max(_426.lamp_dir_outer[_426.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _9464 = _426.spot_light_vp * float4(in.v_world_pos + (_4090 * ((((((fast::max(0.0, (_426.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _426.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_9417 * _9417), 0.0, 1.0))) / _9417) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4090, _9294) * dot(_4090, _9294)), 0.0, 1.0)))), 1.0);
                        float4 _9367 = _9464;
                        if (_9367.w <= 0.0)
                        {
                            _11322 = 1.0;
                            break;
                        }
                        float3 _9475 = _9464.xyz / float3(_9367.w);
                        float3 _9368 = _9475;
                        float2 _9480 = (_9475.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_9480 < float2(0.0)) || any(_9480 > float2(1.0))) || (_9368.z < 0.0)) || (_9368.z > 1.0))
                        {
                            _11322 = 1.0;
                            break;
                        }
                        float4 _9504 = _426.spot_light_vp * float4(_4084, 0.0);
                        float4 _9370 = _9504;
                        float4 _9511 = _426.spot_light_vp * float4(_4087, 0.0);
                        float4 _9371 = _9511;
                        float3 _9372 = (_9504.xyz - (_9475 * _9370.w)) * float3(0.5, -0.5, 1.0);
                        float3 _9373 = (_9511.xyz - (_9475 * _9371.w)) * float3(0.5, -0.5, 1.0);
                        float _9538 = (_9372.x * _9373.y) - (_9372.y * _9373.x);
                        float2 _9570 = select(fast::clamp(float2((_9372.z * _9373.y) - (_9372.y * _9373.z), (_9372.x * _9373.z) - (_9372.z * _9373.x)) / float2(_9538), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_9538) < 9.9999999600419720025001879548654e-13));
                        float _9587 = (_9368.z - _426.shadow_texel_bias.w) - dot(abs(_9570), float2(_426.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _11311;
                        if (_441.up_pcss.w > 0.0)
                        {
                            float _11306;
                            float _11307;
                            _11307 = 0.0;
                            _11306 = 0.0;
                            float _11455;
                            float _11456;
                            for (int _11305 = 0; _11305 < 16; _11307 = _11456, _11306 = _11455, _11305++)
                            {
                                float _9741;
                                float _9716 = (float(_11305) * 2.3999631404876708984375) + _7868;
                                float2 _9605 = (float2(cos(_9716), sin(_9716)) * sqrt((float(_11305) + 0.5) * 0.0625)) * (6.0 * _426.shadow_texel_bias.z);
                                do
                                {
                                    _9741 = spot_depth.sample(spot_samp, (_9480 + _9605), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_9741 < (_9587 + dot(_9570, _9605)))
                                {
                                    _11456 = _11307 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9741 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _426.lamp_pos_radius[min(5u, _426.shadow_lamp)].w))))));
                                    _11455 = _11306 + 1.0;
                                }
                                else
                                {
                                    _11456 = _11307;
                                    _11455 = _11306;
                                }
                            }
                            float _11312;
                            if (_11306 > 0.0)
                            {
                                float _9650 = _11307 / _11306;
                                _11312 = fast::clamp(0.800000011920928955078125 + (((_9367.w - _9650) / fast::max(_9650, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11312 = 1.7000000476837158203125;
                            }
                            _11311 = _11312;
                        }
                        else
                        {
                            _11311 = 1.7000000476837158203125;
                        }
                        float _11309;
                        _11309 = 0.0;
                        float _9700;
                        for (int _11308 = 0; _11308 < 16; _11309 = _9700, _11308++)
                        {
                            float _9788;
                            float _9763 = (float(_11308) * 2.3999631404876708984375) + _7868;
                            float2 _9687 = (float2(cos(_9763), sin(_9763)) * sqrt((float(_11308) + 0.5) * 0.0625)) * (_426.shadow_texel_bias.z * _11311);
                            do
                            {
                                _9788 = spot_depth.sample(spot_samp, (_9480 + _9687), level(0.0)).x;
                                break;
                            } while(false);
                            _9700 = _11309 + step(_9587 + dot(_9570, _9687), _9788);
                        }
                        _11322 = _11309 * 0.0625;
                        break;
                    } while(false);
                    _11333 = _9340 * _11322;
                }
                else
                {
                    _11333 = _9340;
                }
                _11332 = _11333;
            }
            else
            {
                _11332 = _9314;
            }
            float3 _10036;
            float _9828 = fast::clamp(dot(_11067, _9294), 0.0, 1.0);
            float _9832 = fast::max(dot(_11067, _4430), 9.9999997473787516355514526367188e-05);
            float3 _9845 = (_4430 + _9294) * rsqrt(fast::max(dot(_4430 + _9294, _4430 + _9294), 9.9999999392252902907785028219223e-09));
            float _9849 = fast::clamp(dot(_11067, _9845), 0.0, 1.0);
            float _9852 = _4422 * _4422;
            float _9855 = _9852 * _9852;
            float _9865 = (1.0 - (_9849 * _9849)) + ((_9849 * _9849) * _9855);
            do
            {
                float3 _9958 = fast::clamp(_4456, float3(0.0), float3(1.0));
                float _9962 = 1.0 / (1.0 + (0.2877933979034423828125 * _4422));
                float _9967 = _9962 * (1.0 + (0.072488211095333099365234375 * _4422));
                float _10043 = 1.0 - _9832;
                float _10000 = dot(_4430, _9294) - (_9832 * _9828);
                float _10064 = 1.0 - _9828;
                _10036 = (((_9958 * _9962) * (1.0 + (_4422 * ((_10000 > 0.0) ? (_10000 / fast::max(fast::max(_9832, _9828), 9.9999999747524270787835121154785e-07)) : _10000)))) + ((((((_9958 * _9958) * _9967) / fast::max(float3(1.0) - (_9958 * (1.0 - _9967)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_9962 * (1.0 + ((_4422 * _10043) * (0.057108528912067413330078125 + (_10043 * (0.4918818771839141845703125 + (_10043 * ((-0.332181453704833984375) + (_10043 * 0.071442998945713043212890625))))))))))) * (1.0 - (_9962 * (1.0 + ((_4422 * _10064) * (0.057108528912067413330078125 + (_10064 * (0.4918818771839141845703125 + (_10064 * ((-0.332181453704833984375) + (_10064 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _9967, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _4708 = _11290 + (((((((float3(1.0) - _4506) * _10036) + (((_11070 + ((float3(1.0) - _11070) * powr(1.0 - fast::clamp(dot(_4430, _9845), 0.0, 1.0), 5.0))) * ((_9855 / ((3.1415927410125732421875 * _9865) * _9865)) * (0.5 / fast::max((_9828 * sqrt(((_9832 * _9832) * (1.0 - _9855)) + _9855)) + (_9832 * sqrt(((_9828 * _9828) * (1.0 - _9855)) + _9855)), 9.9999999747524270787835121154785e-07)))) * _4479)) * _9828) * _426.lamp_color_intensity[_11200].xyz) * _426.lamp_color_intensity[_11200].w) * _11332);
        }
        _11288 = _11290;
    }
    else
    {
        _11288 = _11289;
    }
    float3 _4733 = select(float3(_11151), float3(_11151) / fast::max(float3(1.0) - (fast::clamp(_4456, float3(0.0), float3(1.0)) * (1.0 - _11151)), float3(9.9999997473787516355514526367188e-06)), bool3(_441.features.x > 0.0));
    float _4746 = fast::clamp((powr(fast::max(_4434 + _11151, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _4422) - 1.0)) - 1.0) + _11151, 0.0, 1.0);
    float3 _4750 = reflect(-_4430, _11067);
    float3 _11283;
    if ((_426.flags & 16u) != 0u)
    {
        float3 _4765 = env_tex.sample(env_samp, _4750, level(_4422 * _426.max_lod)).xyz;
        float3 _11273;
        do
        {
            if (_426.weather.w <= 0.0)
            {
                _11273 = _4765;
                break;
            }
            _11273 = mix(_4765, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4765, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_426.weather.w));
            break;
        } while(false);
        float3 _4048 = _11213;
        float3 _10193 = ((((_426.sh[0].xyz * 0.2820949852466583251953125) + ((((_426.sh[1].xyz * _4048.y) + (_426.sh[2].xyz * _4048.z)) + (_426.sh[3].xyz * _4048.x)) * 0.48860299587249755859375)) + (((((_426.sh[4].xyz * _4048.x) * _4048.y) + ((_426.sh[5].xyz * _4048.y) * _4048.z)) + ((_426.sh[7].xyz * _4048.x) * _4048.z)) * 1.09254801273345947265625)) + ((_426.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _4048.z) * _4048.z) - 1.0))) + ((_426.sh[8].xyz * 0.546274006366729736328125) * ((_4048.x * _4048.x) - (_4048.y * _4048.y)));
        float3 _10194 = fast::max(float3(0.0), _10193);
        float3 _11275;
        do
        {
            if (_426.weather.w <= 0.0)
            {
                _11275 = _10194;
                break;
            }
            _11275 = mix(_10194, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_10194, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_426.weather.w));
            break;
        } while(false);
        float3 _10276;
        float3 _4778 = (_11275 * _426.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _10240 = fast::clamp(_4456, float3(0.0), float3(1.0));
            float _10244 = 1.0 / (1.0 + (0.2877933979034423828125 * _4422));
            float _10249 = _10244 * (1.0 + (0.072488211095333099365234375 * _4422));
            float _10325 = 1.0 - _4434;
            float _10341 = _10244 * (1.0 + ((_4422 * _10325) * (0.057108528912067413330078125 + (_10325 * (0.4918818771839141845703125 + (_10325 * ((-0.332181453704833984375) + (_10325 * 0.071442998945713043212890625))))))));
            _10276 = (_10240 * _10341) + ((((_10240 * _10240) * _10249) / fast::max(float3(1.0) - (_10240 * (1.0 - _10249)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _10341));
            break;
        } while(false);
        _11283 = (((_4778 * _10276) * (float3(1.0) - _4506)) * _4733) + ((((_11273 * _426.ibl_strength) * _4487) + (_4778 * fast::max(float3(0.0), _4506 - _4487))) * _4746);
    }
    else
    {
        float3 _4056 = _11213;
        float3 _10378 = mix(_426.hemi_ground.xyz, _426.hemi_sky.xyz, float3((_4056.y * 0.5) + 0.5));
        float3 _11236;
        do
        {
            if (_426.weather.w <= 0.0)
            {
                _11236 = _10378;
                break;
            }
            _11236 = mix(_10378, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_10378, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_426.weather.w));
            break;
        } while(false);
        float3 _4057 = _4750;
        float3 _10418 = mix(_426.hemi_ground.xyz, _426.hemi_sky.xyz, float3((_4057.y * 0.5) + 0.5));
        float3 _11266;
        do
        {
            if (_426.weather.w <= 0.0)
            {
                _11266 = _10418;
                break;
            }
            _11266 = mix(_10418, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_10418, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_426.weather.w));
            break;
        } while(false);
        _11283 = ((_11236 * _4456) * _4733) + (((_11266 * mix(0.25 * _11062, 1.0, _3961.x)) * (_11070 + ((float3(1.0) - _11070) * powr(1.0 - fast::clamp(_4434, 0.0, 1.0), 5.0)))) * _4746);
    }
    float _4844 = smoothstep(0.039999999105930328369140625, 0.1599999964237213134765625, _3954.y - fast::max(_3954.x, _3954.z));
    float3 _4064 = _11067;
    float3 _11299;
    do
    {
        if (_426.art_shadow_rim.w <= 0.0)
        {
            _11299 = float3(0.0);
            break;
        }
        float _10498 = 1.0 - fast::clamp(dot(_11067, _4430), 0.0, 1.0);
        _11299 = _426.art_rim_foliage.xyz * ((((((_426.art_shadow_rim.w * ((_10498 * _10498) * _10498)) * (0.25 + (0.75 * fast::clamp((dot(_11067, _426.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_4064.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_426.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_4620, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_11151, 0.0, 1.0)));
        break;
    } while(false);
    float3 _11301;
    do
    {
        if ((_426.art_rim_foliage.w <= 0.0) || (_4844 <= 0.0))
        {
            _11301 = float3(0.0);
            break;
        }
        float _10577 = dot(_11067, _426.sun_dir_and_intensity.xyz);
        float _10590 = fast::clamp(dot(_4430, -_426.sun_dir_and_intensity.xyz), 0.0, 1.0);
        _11301 = ((fast::max(_3954, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_426.sun_color.xyz * fast::max(_426.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_426.art_rim_foliage.w * _4844) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_10577 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_10577, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_10590 * _10590) * sqrt(_10590))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_4620, 0.0, 1.0))) * 0.3183098733425140380859375);
        break;
    } while(false);
    float3 _4868 = ((_11288 + (_11283 * mix(_426.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(dot(_11067, _426.sun_dir_and_intensity.xyz) * 2.5, 0.0, 1.0) * fast::clamp(_4620, 0.0, 1.0))))) + (_11299 * 0.550000011920928955078125)) + (_11301 * 0.449999988079071044921875);
    float3 _4077 = _4428;
    float3 _11303;
    do
    {
        float _10653 = fast::clamp(_426.art_haze_amount.w, 0.0, 1.0);
        if (_10653 > 0.0)
        {
            float _10659 = fast::max(_441.forward_falloff.w, 0.0);
            float _10665 = fast::clamp((-_4077.y) * _10659, -40.0, 40.0);
            float _10730 = fast::clamp(dot(-_4430, _426.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _10733 = _10730 * _10730;
            float _10736 = _10733 * _10733;
            _11303 = mix((mix(select(_426.art_haze_amount.xyz, _426.fog_color_density.xyz, bool3((_426.flags & 1u) != 0u)), _426.art_haze_amount.xyz, float3(_10653)) + (((_426.sun_color.xyz * fast::min(fast::max(_426.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_10736 * _10736))) * 1.0, _4868, float3(exp(-fast::clamp((((((((_426.flags & 1u) != 0u) ? fast::max(_426.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _10653))) + (_10653 * 0.02199999988079071044921875)) * exp(fast::clamp((_441.right_base.w - _426.camera_pos.y) * _10659, -40.0, 40.0))) * length(_4428)) * ((abs(_10665) < 0.001000000047497451305389404296875) ? (1.0 - (_10665 * 0.5)) : ((1.0 - exp(-_10665)) / _10665)), 0.0, 60.0))));
            break;
        }
        float3 _11302;
        if (((_426.flags & 1u) != 0u) && (_426.fog_color_density.w > 0.0))
        {
            float _10780 = fast::max(_441.forward_falloff.w, 0.0);
            float _10786 = fast::clamp((-_4077.y) * _10780, -40.0, 40.0);
            _11302 = mix((_426.fog_color_density.xyz + (((_426.sun_color.xyz * _426.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4430, _426.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _4868, float3(exp(((-(_426.fog_color_density.w * exp(fast::clamp((_441.right_base.w - _426.camera_pos.y) * _10780, -40.0, 40.0)))) * length(_4428)) * ((abs(_10786) < 0.001000000047497451305389404296875) ? (1.0 - (_10786 * 0.5)) : ((1.0 - exp(-_10786)) / _10786)))));
        }
        else
        {
            _11302 = _4868;
        }
        _11303 = _11302;
        break;
    } while(false);
    out._entryPointOutput = float4(_11303, 1.0);
    return out;
}
