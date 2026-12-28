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
    float3 _4075 = dfdx(in.v_world_pos);
    float3 _3886 = _4075;
    float3 _4078 = dfdy(in.v_world_pos);
    float3 _3887 = _4078;
    float3 _4081 = fast::normalize(in.v_world_normal);
    float3 _3888 = _4081;
    float2 _4084 = dfdx(in.v_uv);
    float2 _4087 = dfdy(in.v_uv);
    int _4091 = int(_2666.cliff_params.x + 0.5);
    float _4104 = (_4091 < 4) ? smoothstep(_2666.cliff_params.y, _2666.cliff_params.z, 1.0 - fast::clamp(_3888.y, 0.0, 1.0)) : 0.0;
    float3 _10834 = float3(0.0);
    float4 _4110 = fast::max(in.v_splat, float4(0.0));
    float4 _4118 = _4110 * ((1.0 - _4104) / fast::max(dot(_4110, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float4 _3895 = _4118;
    float3 _10926;
    float3 _10927;
    _10927 = float3(0.0);
    _10926 = float3(0.0);
    float3 _4864;
    float3 _11383;
    float3 _11385;
    for (int _10925 = 0; _10925 < 4; _10927 = _11385, _10926 = _11383, _10925++)
    {
        float2 _4131 = in.v_uv * _2666.uv_scales[_10925];
        float2 _4134 = _4084 * _2666.uv_scales[_10925];
        float2 _4137 = _4087 * _2666.uv_scales[_10925];
        float3 _11384;
        do
        {
            if (_3895[_10925] < 0.00200000009499490261077880859375)
            {
                _11385 = _10927;
                _11384 = _10834;
                _11383 = _10926;
                break;
            }
            float3 _11372;
            float3 _11376;
            if (_2666.detail.z > 0.5)
            {
                float2 _5031 = (_4131 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5033 = floor(_5031);
                float2 _5006 = fract(_5031);
                float3 _11364;
                float2 _11365;
                float2 _11366;
                float2 _11367;
                if ((_5006.x + _5006.y) < 1.0)
                {
                    _11367 = _5033 + float2(0.0, 1.0);
                    _11366 = _5033 + float2(1.0, 0.0);
                    _11365 = _5033;
                    _11364 = float3((1.0 - _5006.x) - _5006.y, _5006.x, _5006.y);
                }
                else
                {
                    _11367 = _5033 + float2(1.0, 0.0);
                    _11366 = _5033 + float2(0.0, 1.0);
                    _11365 = _5033 + float2(1.0);
                    _11364 = float3((_5006.x + _5006.y) - 1.0, 1.0 - _5006.x, 1.0 - _5006.y);
                }
                float3 _5084 = powr(fast::max(_11364, float3(9.9999997473787516355514526367188e-05)), float3(_2666.detail.z));
                float3 _5011 = _5084;
                _5011 = _5084 / float3(fast::max((_5011.x + _5011.y) + _5011.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5100 = spvUnsafeArray<float2, 3>({ _11365, _11366, _11367 });
                spvUnsafeArray<float2, 3> _5012 = _5100;
                spvUnsafeArray<float, 3> _5107 = spvUnsafeArray<float, 3>({ _5011.x, _5011.y, _5011.z });
                spvUnsafeArray<float, 3> _5013 = _5107;
                float _5109 = fast::clamp(_2666.detail.w, 0.0, 1.0);
                float3 _11369;
                float3 _11370;
                float3 _11371;
                _11371 = float3(0.0);
                _11370 = float3(0.0);
                _11369 = float3(0.0);
                float3 _5166;
                float3 _5180;
                float3 _5223;
                for (int _11368 = 0; _11368 < 3; _11371 = _5223, _11370 = _5180, _11369 = _5166, _11368++)
                {
                    float2 _5239 = fract(sin(float2(dot(_5012[_11368], float2(127.09999847412109375, 311.70001220703125)), dot(_5012[_11368], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5016 = _5239;
                    float _5123 = (_5016.x * 6.283185482025146484375) * _5109;
                    float _5125 = cos(_5123);
                    float _5127 = sin(_5123);
                    float2x2 _5135 = float2x2(float2(_5125, -_5127), float2(_5127, _5125));
                    float2 _5143 = _4134 * _5135;
                    float2 _5146 = _4137 * _5135;
                    float3 _5152 = float3((_4131 * _5135) + _5239, float(_10925));
                    _5166 = _11369 + (albedo_array.sample(albedo_samp, _5152.xy, uint(rint(_5152.z)), gradient2d(_5143, _5146)).xyz * _5013[_11368]);
                    _5180 = _11370 + (orm_array.sample(orm_samp, _5152.xy, uint(rint(_5152.z)), gradient2d(_5143, _5146)).xyz * _5013[_11368]);
                    float3 _5026 = (normal_array.sample(normal_samp, _5152.xy, uint(rint(_5152.z)), gradient2d(_5143, _5146)).xyz * 2.0) - float3(1.0);
                    _5223 = _11371 + (float3((_5125 * _5026.x) + (_5127 * _5026.y), ((-_5127) * _5026.x) + (_5125 * _5026.y), _5026.z) * _5013[_11368]);
                }
                _4864 = _11371;
                _11376 = _11370;
                _11372 = _11369;
            }
            else
            {
                float3 _4903 = float3(_4131, float(_10925));
                _4864 = (normal_array.sample(normal_samp, _4903.xy, uint(rint(_4903.z)), gradient2d(_4134, _4137)).xyz * 2.0) - float3(1.0);
                _11376 = orm_array.sample(orm_samp, _4903.xy, uint(rint(_4903.z)), gradient2d(_4134, _4137)).xyz;
                _11372 = albedo_array.sample(albedo_samp, _4903.xy, uint(rint(_4903.z)), gradient2d(_4134, _4137)).xyz;
            }
            float3 _4953 = _4864;
            float2 _4955 = _4953.xy * _2666.detail.x;
            _4864.x = _4955.x;
            _4864.y = _4955.y;
            float3 _4967 = _4864;
            float2 _4969 = _4967.xy + float2(_4081.x, dot(_4081, float3(0.0, 0.0, -1.0)));
            _4864.x = _4969.x;
            _4864.y = _4969.y;
            _4864.z *= abs(_4081.y);
            _11385 = _10927 + ((_2666.tints[_10925].xyz * _3895[_10925]) * _11372);
            _11384 = _10834 + (_11376 * _3895[_10925]);
            _11383 = _10926 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4864.x) + (float3(0.0, 0.0, -1.0) * _4864.y)) + (float3(0.0, 1.0, 0.0) * _4864.z)) * _3895[_10925]);
            break;
        } while(false);
        _10834 = _11384;
    }
    float3 _10994;
    float3 _10995;
    if (_4104 > 0.0)
    {
        float3 _4154 = powr(abs(_4081), float3(4.0));
        float3 _3908 = _4154;
        _3908 = _4154 * (_4104 / ((_3908.x + _3908.y) + _3908.z));
        float _4172 = (_3888.x < 0.0) ? (-1.0) : 1.0;
        float _4176 = (_3888.z < 0.0) ? (-1.0) : 1.0;
        float2 _4187 = float2((-_4172) * in.v_world_pos.z, -in.v_world_pos.y) * _2666.cliff_params.w;
        float2 _4198 = float2((-_4172) * _3886.z, -_3886.y) * _2666.cliff_params.w;
        float2 _4209 = float2((-_4172) * _3887.z, -_3887.y) * _2666.cliff_params.w;
        float3 _4212 = float3(0.0, 0.0, -_4172);
        float3 _4214 = float3(_4172, 0.0, 0.0);
        float3 _10947;
        float3 _10948;
        float3 _10949;
        do
        {
            if (_3908.x < 0.00200000009499490261077880859375)
            {
                _10949 = _10927;
                _10948 = _10834;
                _10947 = _10926;
                break;
            }
            float3 _5243;
            float3 _10936;
            float3 _10940;
            if (_2666.detail.z > 0.5)
            {
                float2 _5410 = (_4187 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5412 = floor(_5410);
                float2 _5385 = fract(_5410);
                float3 _10928;
                float2 _10929;
                float2 _10930;
                float2 _10931;
                if ((_5385.x + _5385.y) < 1.0)
                {
                    _10931 = _5412 + float2(0.0, 1.0);
                    _10930 = _5412 + float2(1.0, 0.0);
                    _10929 = _5412;
                    _10928 = float3((1.0 - _5385.x) - _5385.y, _5385.x, _5385.y);
                }
                else
                {
                    _10931 = _5412 + float2(1.0, 0.0);
                    _10930 = _5412 + float2(0.0, 1.0);
                    _10929 = _5412 + float2(1.0);
                    _10928 = float3((_5385.x + _5385.y) - 1.0, 1.0 - _5385.x, 1.0 - _5385.y);
                }
                float3 _5463 = powr(fast::max(_10928, float3(9.9999997473787516355514526367188e-05)), float3(_2666.detail.z));
                float3 _5390 = _5463;
                _5390 = _5463 / float3(fast::max((_5390.x + _5390.y) + _5390.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5479 = spvUnsafeArray<float2, 3>({ _10929, _10930, _10931 });
                spvUnsafeArray<float2, 3> _5391 = _5479;
                spvUnsafeArray<float, 3> _5486 = spvUnsafeArray<float, 3>({ _5390.x, _5390.y, _5390.z });
                spvUnsafeArray<float, 3> _5392 = _5486;
                float _5488 = fast::clamp(_2666.detail.w, 0.0, 1.0);
                float3 _10933;
                float3 _10934;
                float3 _10935;
                _10935 = float3(0.0);
                _10934 = float3(0.0);
                _10933 = float3(0.0);
                float3 _5545;
                float3 _5559;
                float3 _5602;
                for (int _10932 = 0; _10932 < 3; _10935 = _5602, _10934 = _5559, _10933 = _5545, _10932++)
                {
                    float2 _5618 = fract(sin(float2(dot(_5391[_10932], float2(127.09999847412109375, 311.70001220703125)), dot(_5391[_10932], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5395 = _5618;
                    float _5502 = (_5395.x * 6.283185482025146484375) * _5488;
                    float _5504 = cos(_5502);
                    float _5506 = sin(_5502);
                    float2x2 _5514 = float2x2(float2(_5504, -_5506), float2(_5506, _5504));
                    float2 _5522 = _4198 * _5514;
                    float2 _5525 = _4209 * _5514;
                    float3 _5531 = float3((_4187 * _5514) + _5618, float(_4091));
                    _5545 = _10933 + (albedo_array.sample(albedo_samp, _5531.xy, uint(rint(_5531.z)), gradient2d(_5522, _5525)).xyz * _5392[_10932]);
                    _5559 = _10934 + (orm_array.sample(orm_samp, _5531.xy, uint(rint(_5531.z)), gradient2d(_5522, _5525)).xyz * _5392[_10932]);
                    float3 _5405 = (normal_array.sample(normal_samp, _5531.xy, uint(rint(_5531.z)), gradient2d(_5522, _5525)).xyz * 2.0) - float3(1.0);
                    _5602 = _10935 + (float3((_5504 * _5405.x) + (_5506 * _5405.y), ((-_5506) * _5405.x) + (_5504 * _5405.y), _5405.z) * _5392[_10932]);
                }
                _5243 = _10935;
                _10940 = _10934;
                _10936 = _10933;
            }
            else
            {
                float3 _5282 = float3(_4187, float(_4091));
                _5243 = (normal_array.sample(normal_samp, _5282.xy, uint(rint(_5282.z)), gradient2d(_4198, _4209)).xyz * 2.0) - float3(1.0);
                _10940 = orm_array.sample(orm_samp, _5282.xy, uint(rint(_5282.z)), gradient2d(_4198, _4209)).xyz;
                _10936 = albedo_array.sample(albedo_samp, _5282.xy, uint(rint(_5282.z)), gradient2d(_4198, _4209)).xyz;
            }
            float3 _5332 = _5243;
            float2 _5334 = _5332.xy * _2666.detail.x;
            _5243.x = _5334.x;
            _5243.y = _5334.y;
            float3 _5346 = _5243;
            float2 _5348 = _5346.xy + float2(dot(_4081, _4212), _4081.y);
            _5243.x = _5348.x;
            _5243.y = _5348.y;
            _5243.z *= abs(dot(_4081, _4214));
            _10949 = _10927 + ((_2666.tints[_4091].xyz * _3908.x) * _10936);
            _10948 = _10834 + (_10940 * _3908.x);
            _10947 = _10926 + (fast::normalize(((_4212 * _5243.x) + (float3(0.0, 1.0, 0.0) * _5243.y)) + (_4214 * _5243.z)) * _3908.x);
            break;
        } while(false);
        _10834 = _10948;
        float2 _4231 = float2(_4176 * in.v_world_pos.x, -in.v_world_pos.y) * _2666.cliff_params.w;
        float2 _4241 = float2(_4176 * _3886.x, -_3886.y) * _2666.cliff_params.w;
        float2 _4251 = float2(_4176 * _3887.x, -_3887.y) * _2666.cliff_params.w;
        float3 _4253 = float3(_4176, 0.0, 0.0);
        float3 _4255 = float3(0.0, 0.0, _4176);
        float3 _10969;
        float3 _10970;
        float3 _10971;
        do
        {
            if (_3908.z < 0.00200000009499490261077880859375)
            {
                _10971 = _10949;
                _10970 = _10948;
                _10969 = _10947;
                break;
            }
            float3 _5622;
            float3 _10958;
            float3 _10962;
            if (_2666.detail.z > 0.5)
            {
                float2 _5789 = (_4231 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _5791 = floor(_5789);
                float2 _5764 = fract(_5789);
                float3 _10950;
                float2 _10951;
                float2 _10952;
                float2 _10953;
                if ((_5764.x + _5764.y) < 1.0)
                {
                    _10953 = _5791 + float2(0.0, 1.0);
                    _10952 = _5791 + float2(1.0, 0.0);
                    _10951 = _5791;
                    _10950 = float3((1.0 - _5764.x) - _5764.y, _5764.x, _5764.y);
                }
                else
                {
                    _10953 = _5791 + float2(1.0, 0.0);
                    _10952 = _5791 + float2(0.0, 1.0);
                    _10951 = _5791 + float2(1.0);
                    _10950 = float3((_5764.x + _5764.y) - 1.0, 1.0 - _5764.x, 1.0 - _5764.y);
                }
                float3 _5842 = powr(fast::max(_10950, float3(9.9999997473787516355514526367188e-05)), float3(_2666.detail.z));
                float3 _5769 = _5842;
                _5769 = _5842 / float3(fast::max((_5769.x + _5769.y) + _5769.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _5858 = spvUnsafeArray<float2, 3>({ _10951, _10952, _10953 });
                spvUnsafeArray<float2, 3> _5770 = _5858;
                spvUnsafeArray<float, 3> _5865 = spvUnsafeArray<float, 3>({ _5769.x, _5769.y, _5769.z });
                spvUnsafeArray<float, 3> _5771 = _5865;
                float _5867 = fast::clamp(_2666.detail.w, 0.0, 1.0);
                float3 _10955;
                float3 _10956;
                float3 _10957;
                _10957 = float3(0.0);
                _10956 = float3(0.0);
                _10955 = float3(0.0);
                float3 _5924;
                float3 _5938;
                float3 _5981;
                for (int _10954 = 0; _10954 < 3; _10957 = _5981, _10956 = _5938, _10955 = _5924, _10954++)
                {
                    float2 _5997 = fract(sin(float2(dot(_5770[_10954], float2(127.09999847412109375, 311.70001220703125)), dot(_5770[_10954], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _5774 = _5997;
                    float _5881 = (_5774.x * 6.283185482025146484375) * _5867;
                    float _5883 = cos(_5881);
                    float _5885 = sin(_5881);
                    float2x2 _5893 = float2x2(float2(_5883, -_5885), float2(_5885, _5883));
                    float2 _5901 = _4241 * _5893;
                    float2 _5904 = _4251 * _5893;
                    float3 _5910 = float3((_4231 * _5893) + _5997, float(_4091));
                    _5924 = _10955 + (albedo_array.sample(albedo_samp, _5910.xy, uint(rint(_5910.z)), gradient2d(_5901, _5904)).xyz * _5771[_10954]);
                    _5938 = _10956 + (orm_array.sample(orm_samp, _5910.xy, uint(rint(_5910.z)), gradient2d(_5901, _5904)).xyz * _5771[_10954]);
                    float3 _5784 = (normal_array.sample(normal_samp, _5910.xy, uint(rint(_5910.z)), gradient2d(_5901, _5904)).xyz * 2.0) - float3(1.0);
                    _5981 = _10957 + (float3((_5883 * _5784.x) + (_5885 * _5784.y), ((-_5885) * _5784.x) + (_5883 * _5784.y), _5784.z) * _5771[_10954]);
                }
                _5622 = _10957;
                _10962 = _10956;
                _10958 = _10955;
            }
            else
            {
                float3 _5661 = float3(_4231, float(_4091));
                _5622 = (normal_array.sample(normal_samp, _5661.xy, uint(rint(_5661.z)), gradient2d(_4241, _4251)).xyz * 2.0) - float3(1.0);
                _10962 = orm_array.sample(orm_samp, _5661.xy, uint(rint(_5661.z)), gradient2d(_4241, _4251)).xyz;
                _10958 = albedo_array.sample(albedo_samp, _5661.xy, uint(rint(_5661.z)), gradient2d(_4241, _4251)).xyz;
            }
            float3 _5711 = _5622;
            float2 _5713 = _5711.xy * _2666.detail.x;
            _5622.x = _5713.x;
            _5622.y = _5713.y;
            float3 _5725 = _5622;
            float2 _5727 = _5725.xy + float2(dot(_4081, _4253), _4081.y);
            _5622.x = _5727.x;
            _5622.y = _5727.y;
            _5622.z *= abs(dot(_4081, _4255));
            _10971 = _10949 + ((_2666.tints[_4091].xyz * _3908.z) * _10958);
            _10970 = _10948 + (_10962 * _3908.z);
            _10969 = _10947 + (fast::normalize(((_4253 * _5622.x) + (float3(0.0, 1.0, 0.0) * _5622.y)) + (_4255 * _5622.z)) * _3908.z);
            break;
        } while(false);
        _10834 = _10970;
        float2 _4267 = in.v_world_pos.xz * _2666.cliff_params.w;
        float2 _4271 = _4075.xz * _2666.cliff_params.w;
        float2 _4275 = _4078.xz * _2666.cliff_params.w;
        float3 _10991;
        float3 _10992;
        float3 _10993;
        do
        {
            if (_3908.y < 0.00200000009499490261077880859375)
            {
                _10993 = _10971;
                _10992 = _10970;
                _10991 = _10969;
                break;
            }
            float3 _6001;
            float3 _10980;
            float3 _10984;
            if (_2666.detail.z > 0.5)
            {
                float2 _6168 = (_4267 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _6170 = floor(_6168);
                float2 _6143 = fract(_6168);
                float3 _10972;
                float2 _10973;
                float2 _10974;
                float2 _10975;
                if ((_6143.x + _6143.y) < 1.0)
                {
                    _10975 = _6170 + float2(0.0, 1.0);
                    _10974 = _6170 + float2(1.0, 0.0);
                    _10973 = _6170;
                    _10972 = float3((1.0 - _6143.x) - _6143.y, _6143.x, _6143.y);
                }
                else
                {
                    _10975 = _6170 + float2(1.0, 0.0);
                    _10974 = _6170 + float2(0.0, 1.0);
                    _10973 = _6170 + float2(1.0);
                    _10972 = float3((_6143.x + _6143.y) - 1.0, 1.0 - _6143.x, 1.0 - _6143.y);
                }
                float3 _6221 = powr(fast::max(_10972, float3(9.9999997473787516355514526367188e-05)), float3(_2666.detail.z));
                float3 _6148 = _6221;
                _6148 = _6221 / float3(fast::max((_6148.x + _6148.y) + _6148.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _6237 = spvUnsafeArray<float2, 3>({ _10973, _10974, _10975 });
                spvUnsafeArray<float2, 3> _6149 = _6237;
                spvUnsafeArray<float, 3> _6244 = spvUnsafeArray<float, 3>({ _6148.x, _6148.y, _6148.z });
                spvUnsafeArray<float, 3> _6150 = _6244;
                float _6246 = fast::clamp(_2666.detail.w, 0.0, 1.0);
                float3 _10977;
                float3 _10978;
                float3 _10979;
                _10979 = float3(0.0);
                _10978 = float3(0.0);
                _10977 = float3(0.0);
                float3 _6303;
                float3 _6317;
                float3 _6360;
                for (int _10976 = 0; _10976 < 3; _10979 = _6360, _10978 = _6317, _10977 = _6303, _10976++)
                {
                    float2 _6376 = fract(sin(float2(dot(_6149[_10976], float2(127.09999847412109375, 311.70001220703125)), dot(_6149[_10976], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _6153 = _6376;
                    float _6260 = (_6153.x * 6.283185482025146484375) * _6246;
                    float _6262 = cos(_6260);
                    float _6264 = sin(_6260);
                    float2x2 _6272 = float2x2(float2(_6262, -_6264), float2(_6264, _6262));
                    float2 _6280 = _4271 * _6272;
                    float2 _6283 = _4275 * _6272;
                    float3 _6289 = float3((_4267 * _6272) + _6376, float(_4091));
                    _6303 = _10977 + (albedo_array.sample(albedo_samp, _6289.xy, uint(rint(_6289.z)), gradient2d(_6280, _6283)).xyz * _6150[_10976]);
                    _6317 = _10978 + (orm_array.sample(orm_samp, _6289.xy, uint(rint(_6289.z)), gradient2d(_6280, _6283)).xyz * _6150[_10976]);
                    float3 _6163 = (normal_array.sample(normal_samp, _6289.xy, uint(rint(_6289.z)), gradient2d(_6280, _6283)).xyz * 2.0) - float3(1.0);
                    _6360 = _10979 + (float3((_6262 * _6163.x) + (_6264 * _6163.y), ((-_6264) * _6163.x) + (_6262 * _6163.y), _6163.z) * _6150[_10976]);
                }
                _6001 = _10979;
                _10984 = _10978;
                _10980 = _10977;
            }
            else
            {
                float3 _6040 = float3(_4267, float(_4091));
                _6001 = (normal_array.sample(normal_samp, _6040.xy, uint(rint(_6040.z)), gradient2d(_4271, _4275)).xyz * 2.0) - float3(1.0);
                _10984 = orm_array.sample(orm_samp, _6040.xy, uint(rint(_6040.z)), gradient2d(_4271, _4275)).xyz;
                _10980 = albedo_array.sample(albedo_samp, _6040.xy, uint(rint(_6040.z)), gradient2d(_4271, _4275)).xyz;
            }
            float3 _6090 = _6001;
            float2 _6092 = _6090.xy * _2666.detail.x;
            _6001.x = _6092.x;
            _6001.y = _6092.y;
            float3 _6104 = _6001;
            float2 _6106 = _6104.xy + float2(_4081.x, dot(_4081, float3(0.0, 0.0, -1.0)));
            _6001.x = _6106.x;
            _6001.y = _6106.y;
            _6001.z *= abs(_4081.y);
            _10993 = _10971 + ((_2666.tints[_4091].xyz * _3908.y) * _10980);
            _10992 = _10970 + (_10984 * _3908.y);
            _10991 = _10969 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _6001.x) + (float3(0.0, 0.0, -1.0) * _6001.y)) + (float3(0.0, 1.0, 0.0) * _6001.z)) * _3908.y);
            break;
        } while(false);
        _10834 = _10992;
        _10995 = _10993;
        _10994 = _10991;
    }
    else
    {
        _10995 = _10927;
        _10994 = _10926;
    }
    float3 _4286 = fast::normalize(_10994);
    float3 _3943 = _10995;
    float _4293 = fast::clamp(_10834.z, 0.0, 1.0);
    float _10996;
    float _10997;
    if (_2666.wet_params.w > 0.5)
    {
        float _4306 = smoothstep(0.0, fast::max(_2666.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _2666.wet_params.x);
        float _4307 = 1.0 - _4306;
        _3943 *= mix(1.0, 0.680000007152557373046875, _4307);
        _10997 = _4306;
        _10996 = _10834.y * mix(1.0, _2666.wet_params.z, _4307);
    }
    else
    {
        _10997 = 1.0;
        _10996 = _10834.y;
    }
    float _4322 = fast::clamp(_10996, 0.04500000178813934326171875, 1.0);
    float _4327 = fast::max(length(_4075), length(_4078));
    float2 _3950 = float2(0.0);
    float _11045;
    float _11046;
    float3 _11050;
    if (any(_426.weather.xyz > float3(0.0)) && (_10997 > 0.0))
    {
        float4 _4345 = float4(_2666.tints[0].w, _2666.tints[1].w, _2666.tints[2].w, _2666.tints[3].w);
        float4 _3951 = _4345;
        float3 _3954 = _4081;
        float _6405 = fast::max(_426.weather.x, 0.85000002384185791015625 * _426.weather.y) * _10997;
        float3 _11016;
        float _11023;
        float3 _11033;
        float _11036;
        if ((_6405 > 0.0) && (_3954.y > 0.0))
        {
            float _6428 = (((_6405 * smoothstep(0.0, 0.64999997615814208984375, _3954.y)) * fast::clamp(dot(_4118, _4345) + (_4104 * _3951[min(_4091, 3)]), 0.0, 1.0)) * (1.0 - _4293)) * fast::clamp((_4322 - 0.3499999940395355224609375) * 2.22222232818603515625, 0.0, 1.0);
            float _6437 = mix(_4322, 0.119999997317790985107421875, 0.7799999713897705078125 * _6428);
            float _11024;
            float3 _11034;
            float _11037;
            if (((_3954.y > 0.85000002384185791015625) && (_6405 > 0.449999988079071044921875)) && (_4293 < 1.0))
            {
                float2 _6450 = in.v_world_pos.xz * 0.689999997615814208984375;
                float2 _6596 = floor(_6450);
                float2 _6598 = fract(_6450);
                float2 _6584 = (_6598 * _6598) * (float2(3.0) - (_6598 * 2.0));
                float3 _6637 = fract(_6596.xyx * 0.103100001811981201171875);
                float3 _6631 = _6637 + float3(dot(_6637, _6637.yzx + float3(33.3300018310546875)));
                float3 _6662 = fract((_6596 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6656 = _6662 + float3(dot(_6662, _6662.yzx + float3(33.3300018310546875)));
                float3 _6687 = fract((_6596 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6681 = _6687 + float3(dot(_6687, _6687.yzx + float3(33.3300018310546875)));
                float3 _6712 = fract((_6596 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6706 = _6712 + float3(dot(_6712, _6712.yzx + float3(33.3300018310546875)));
                float2 _6457 = (in.v_world_pos.xz * 2.5299999713897705078125) + float2(12.6000003814697265625);
                float2 _6745 = floor(_6457);
                float2 _6747 = fract(_6457);
                float2 _6733 = (_6747 * _6747) * (float2(3.0) - (_6747 * 2.0));
                float3 _6786 = fract(_6745.xyx * 0.103100001811981201171875);
                float3 _6780 = _6786 + float3(dot(_6786, _6786.yzx + float3(33.3300018310546875)));
                float3 _6811 = fract((_6745 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
                float3 _6805 = _6811 + float3(dot(_6811, _6811.yzx + float3(33.3300018310546875)));
                float3 _6836 = fract((_6745 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
                float3 _6830 = _6836 + float3(dot(_6836, _6836.yzx + float3(33.3300018310546875)));
                float3 _6861 = fract((_6745 + float2(1.0)).xyx * 0.103100001811981201171875);
                float3 _6855 = _6861 + float3(dot(_6861, _6861.yzx + float3(33.3300018310546875)));
                float _6460 = (0.7200000286102294921875 * mix(mix(fract((_6631.x + _6631.y) * _6631.z), fract((_6656.x + _6656.y) * _6656.z), _6584.x), mix(fract((_6681.x + _6681.y) * _6681.z), fract((_6706.x + _6706.y) * _6706.z), _6584.x), _6584.y)) + (0.2800000011920928955078125 * mix(mix(fract((_6780.x + _6780.y) * _6780.z), fract((_6805.x + _6805.y) * _6805.z), _6733.x), mix(fract((_6830.x + _6830.y) * _6830.z), fract((_6855.x + _6855.y) * _6855.z), _6733.x), _6733.y));
                float _6475 = ((1.0 - _4293) * smoothstep(0.85000002384185791015625, 0.9900000095367431640625, _3954.y)) * smoothstep(_6460, _6460 + 0.12999999523162841796875, (_6405 - 0.449999988079071044921875) * 1.10000002384185791015625);
                float _11025;
                float3 _11035;
                if (_6475 > 0.0)
                {
                    float2 _11003;
                    do
                    {
                        float _6907 = _426.weather.y * (1.0 - smoothstep(0.02500000037252902984619140625, 0.0949999988079071044921875, _4327));
                        if (_6907 <= 0.0)
                        {
                            _11003 = float2(0.0);
                            break;
                        }
                        float2 _6916 = in.v_world_pos.xz * 1.35000002384185791015625;
                        float4 _6885 = fast::clamp(float4(_426.weather.y * 4.0) - float4(0.0, 1.0, 2.0, 3.0), float4(0.0), float4(1.0));
                        float3 _7054 = fract(floor(_6916).xyx * 0.103100001811981201171875);
                        float3 _7048 = _7054 + float3(dot(_7054, _7054.yzx + float3(33.3300018310546875)));
                        float _7072 = fract((_7048.x + _7048.y) * _7048.z);
                        float2 _7011 = (fract(_6916) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7072) - float2(0.5)) * 0.180000007152557373046875);
                        float _7013 = length(_7011);
                        float _7017 = fract((_426.sun_color.w * 1.5499999523162841796875) + _7072);
                        float _7021 = _7013 - (0.310000002384185791015625 * _7017);
                        float _7026 = fast::clamp(1.0 - (abs(_7021) * 10.5263156890869140625), 0.0, 1.0);
                        float2 _7047 = _7011 * (((_6885.x * (((smoothstep(0.0, 0.07999999821186065673828125, _7017) * (1.0 - _7017)) * _7026) * _7026)) * sin(_7021 * 84.0)) / fast::max(_7013, 0.001000000047497451305389404296875));
                        float2 _11000;
                        if (_6885.y > 0.0)
                        {
                            float2 _6936 = (_6916 * 1.15999996662139892578125) + float2(7.44999980926513671875, 1.37000000476837158203125);
                            float3 _7143 = fract(floor(_6936).xyx * 0.103100001811981201171875);
                            float3 _7137 = _7143 + float3(dot(_7143, _7143.yzx + float3(33.3300018310546875)));
                            float _7161 = fract((_7137.x + _7137.y) * _7137.z);
                            float2 _7100 = (fract(_6936) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7161) - float2(0.5)) * 0.180000007152557373046875);
                            float _7102 = length(_7100);
                            float _7106 = fract(((_426.sun_color.w * 1.4414999485015869140625) + 0.25) + _7161);
                            float _7110 = _7102 - (0.310000002384185791015625 * _7106);
                            float _7115 = fast::clamp(1.0 - (abs(_7110) * 10.5263156890869140625), 0.0, 1.0);
                            _11000 = _7047 + (_7100 * (((_6885.y * (((smoothstep(0.0, 0.07999999821186065673828125, _7106) * (1.0 - _7106)) * _7115) * _7115)) * sin(_7110 * 84.0)) / fast::max(_7102, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11000 = _7047;
                        }
                        float2 _11001;
                        if (_6885.z > 0.0)
                        {
                            float2 _6952 = (_6916 * 0.87000000476837158203125) + float2(0.61000001430511474609375, 6.849999904632568359375);
                            float3 _7232 = fract(floor(_6952).xyx * 0.103100001811981201171875);
                            float3 _7226 = _7232 + float3(dot(_7232, _7232.yzx + float3(33.3300018310546875)));
                            float _7250 = fract((_7226.x + _7226.y) * _7226.z);
                            float2 _7189 = (fract(_6952) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7250) - float2(0.5)) * 0.180000007152557373046875);
                            float _7191 = length(_7189);
                            float _7195 = fract(((_426.sun_color.w * 1.65850007534027099609375) + 0.5) + _7250);
                            float _7199 = _7191 - (0.310000002384185791015625 * _7195);
                            float _7204 = fast::clamp(1.0 - (abs(_7199) * 10.5263156890869140625), 0.0, 1.0);
                            _11001 = _11000 + (_7189 * (((_6885.z * (((smoothstep(0.0, 0.07999999821186065673828125, _7195) * (1.0 - _7195)) * _7204) * _7204)) * sin(_7199 * 84.0)) / fast::max(_7191, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11001 = _11000;
                        }
                        float2 _11002;
                        if (_6885.w > 0.0)
                        {
                            float2 _6968 = (_6916 * 1.41999995708465576171875) + float2(4.5100002288818359375, 0.75);
                            float3 _7321 = fract(floor(_6968).xyx * 0.103100001811981201171875);
                            float3 _7315 = _7321 + float3(dot(_7321, _7321.yzx + float3(33.3300018310546875)));
                            float _7339 = fract((_7315.x + _7315.y) * _7315.z);
                            float2 _7278 = (fract(_6968) - float2(0.5)) - ((fract(float2(17.0, 71.0) * _7339) - float2(0.5)) * 0.180000007152557373046875);
                            float _7280 = length(_7278);
                            float _7284 = fract(((_426.sun_color.w * 1.3329999446868896484375) + 0.75) + _7339);
                            float _7288 = _7280 - (0.310000002384185791015625 * _7284);
                            float _7293 = fast::clamp(1.0 - (abs(_7288) * 10.5263156890869140625), 0.0, 1.0);
                            _11002 = _11001 + (_7278 * (((_6885.w * (((smoothstep(0.0, 0.07999999821186065673828125, _7284) * (1.0 - _7284)) * _7293) * _7293)) * sin(_7288 * 84.0)) / fast::max(_7280, 0.001000000047497451305389404296875)));
                        }
                        else
                        {
                            _11002 = _11001;
                        }
                        _11003 = _11002 * (0.3400000035762786865234375 * _6907);
                        break;
                    } while(false);
                    float2 _6385 = _11003;
                    _11035 = fast::normalize(mix(_4286, fast::normalize(float3(_6385.x, 1.0, _6385.y)), float3(_6475)));
                    _11025 = mix(_6437, 0.064999997615814208984375 + (0.07500000298023223876953125 * _426.weather.y), _6475);
                }
                else
                {
                    _11035 = _4286;
                    _11025 = _6437;
                }
                _11037 = _6475;
                _11034 = _11035;
                _11024 = _11025;
            }
            else
            {
                _11037 = 0.0;
                _11034 = _4286;
                _11024 = _6437;
            }
            _11036 = _11037;
            _11033 = _11034;
            _11023 = _11024;
            _11016 = _3943 * (1.0 - (0.800000011920928955078125 * _6428));
        }
        else
        {
            _11036 = 0.0;
            _11033 = _4286;
            _11023 = _4322;
            _11016 = _3943;
        }
        float _11039;
        float _11040;
        float3 _11041;
        float _11042;
        float _11043;
        float3 _11044;
        if ((_426.weather.z > 0.0) && (_3954.y >= 0.0))
        {
            float2 _6524 = in.v_world_pos.xz + (float2(0.730000019073486328125, 0.4099999964237213134765625) * in.v_world_pos.y);
            float2 _6526 = _6524 * 1.60000002384185791015625;
            float2 _7354 = floor(_6526);
            float2 _7356 = fract(_6526);
            float2 _7342 = (_7356 * _7356) * (float2(3.0) - (_7356 * 2.0));
            float3 _7395 = fract(_7354.xyx * 0.103100001811981201171875);
            float3 _7389 = _7395 + float3(dot(_7395, _7395.yzx + float3(33.3300018310546875)));
            float3 _7420 = fract((_7354 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7414 = _7420 + float3(dot(_7420, _7420.yzx + float3(33.3300018310546875)));
            float3 _7445 = fract((_7354 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7439 = _7445 + float3(dot(_7445, _7445.yzx + float3(33.3300018310546875)));
            float3 _7470 = fract((_7354 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7464 = _7470 + float3(dot(_7470, _7470.yzx + float3(33.3300018310546875)));
            float2 _6530 = _6524 * 7.5;
            float2 _7503 = floor(_6530);
            float2 _7505 = fract(_6530);
            float2 _7491 = (_7505 * _7505) * (float2(3.0) - (_7505 * 2.0));
            float3 _7544 = fract(_7503.xyx * 0.103100001811981201171875);
            float3 _7538 = _7544 + float3(dot(_7544, _7544.yzx + float3(33.3300018310546875)));
            float3 _7569 = fract((_7503 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _7563 = _7569 + float3(dot(_7569, _7569.yzx + float3(33.3300018310546875)));
            float3 _7594 = fract((_7503 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _7588 = _7594 + float3(dot(_7594, _7594.yzx + float3(33.3300018310546875)));
            float3 _7619 = fract((_7503 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _7613 = _7619 + float3(dot(_7619, _7619.yzx + float3(33.3300018310546875)));
            float _6538 = ((0.7200000286102294921875 * mix(mix(fract((_7389.x + _7389.y) * _7389.z), fract((_7414.x + _7414.y) * _7414.z), _7342.x), mix(fract((_7439.x + _7439.y) * _7439.z), fract((_7464.x + _7464.y) * _7464.z), _7342.x), _7342.y)) + (0.2800000011920928955078125 * mix(mix(fract((_7538.x + _7538.y) * _7538.z), fract((_7563.x + _7563.y) * _7563.z), _7491.x), mix(fract((_7588.x + _7588.y) * _7588.z), fract((_7613.x + _7613.y) * _7613.z), _7491.x), _7491.y))) - 0.5;
            float _6540 = mix(1.10000002384185791015625, 0.23999999463558197021484375, _426.weather.z) + (_6538 * 0.2700000107288360595703125);
            float _6555 = (smoothstep(_6540 - 0.10999999940395355224609375, _6540 + 0.10999999940395355224609375, dot(_4081, fast::normalize(float3(_426.hemi_sky.w, 1.0, _426.hemi_ground.w)))) * fast::clamp(_426.weather.z * 4.0, 0.0, 1.0)) * _10997;
            _11044 = fast::normalize(mix(_11033, _4081, float3(0.699999988079071044921875 * _6555)));
            _11043 = _4293 * (1.0 - _6555);
            _11042 = mix(_11023, 0.4600000083446502685546875, _6555);
            _11041 = mix(_11016, float3(0.7599999904632568359375, 0.819999992847442626953125, 0.88999998569488525390625), float3(_6555));
            _11040 = _6555;
            _11039 = _11036 * (1.0 - _6555);
        }
        else
        {
            _11044 = _11033;
            _11043 = _4293;
            _11042 = _11023;
            _11041 = _11016;
            _11040 = 0.0;
            _11039 = _11036;
        }
        _3943 = _11041;
        _3950 = float2(_11039, _11040);
        _11050 = _11044;
        _11046 = _11042;
        _11045 = _11043;
    }
    else
    {
        _11050 = _4286;
        _11046 = _4322;
        _11045 = _4293;
    }
    float3 _3963 = _4081;
    float3 _11047;
    float _11048;
    do
    {
        if ((_426.art_moss_amount.w <= 0.0) || (_11045 >= 1.0))
        {
            _11048 = _11046;
            _11047 = _3943;
            break;
        }
        float _7657 = smoothstep(0.319999992847442626953125, 0.819999992847442626953125, _3963.y);
        if (_7657 <= 0.0)
        {
            _11048 = _11046;
            _11047 = _3943;
            break;
        }
        float2 _7669 = (in.v_world_pos.xz * 0.449999988079071044921875) + float2(in.v_world_pos.y * 0.17000000178813934326171875);
        float2 _7711 = floor(_7669);
        float2 _7713 = fract(_7669);
        float2 _7699 = (_7713 * _7713) * (float2(3.0) - (_7713 * 2.0));
        float3 _7752 = fract(_7711.xyx * 0.103100001811981201171875);
        float3 _7746 = _7752 + float3(dot(_7752, _7752.yzx + float3(33.3300018310546875)));
        float3 _7777 = fract((_7711 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
        float3 _7771 = _7777 + float3(dot(_7777, _7777.yzx + float3(33.3300018310546875)));
        float3 _7802 = fract((_7711 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
        float3 _7796 = _7802 + float3(dot(_7802, _7802.yzx + float3(33.3300018310546875)));
        float3 _7827 = fract((_7711 + float2(1.0)).xyx * 0.103100001811981201171875);
        float3 _7821 = _7827 + float3(dot(_7827, _7827.yzx + float3(33.3300018310546875)));
        float _7682 = fast::clamp(((_426.art_moss_amount.w * _7657) * (0.550000011920928955078125 + (0.449999988079071044921875 * mix(mix(fract((_7746.x + _7746.y) * _7746.z), fract((_7771.x + _7771.y) * _7771.z), _7699.x), mix(fract((_7796.x + _7796.y) * _7796.z), fract((_7821.x + _7821.y) * _7821.z), _7699.x), _7699.y)))) * (1.0 - fast::clamp(_11045, 0.0, 1.0)), 0.0, 1.0);
        _11048 = mix(_11046, fast::max(_11046, 0.7799999713897705078125), _7682);
        _11047 = mix(_3943, _426.art_moss_amount.xyz, float3(_7682 * 0.7200000286102294921875));
        break;
    } while(false);
    _3943 = _11047;
    float3 _4383 = dfdx(_4081);
    float3 _4385 = dfdy(_4081);
    float _4396 = _11048 * _11048;
    float _4406 = sqrt(sqrt(fast::clamp((_4396 * _4396) + fast::min((dot(_4383, _4383) + dot(_4385, _4385)) * 0.300000011920928955078125, 0.180000007152557373046875), 0.0, 1.0)));
    float3 _4412 = _426.camera_pos.xyz - in.v_world_pos;
    float3 _4414 = fast::normalize(_4412);
    float _4418 = fast::clamp(dot(_11050, _4414), 0.0, 1.0);
    float3 _4422 = mix(float3(0.039999999105930328369140625), _11047, float3(_11045));
    float3 _11053;
    if (_3950.x > 0.0)
    {
        _11053 = _4422 - float3((0.0199999995529651641845703125 * (1.0 - _11045)) * _3950.x);
    }
    else
    {
        _11053 = _4422;
    }
    float3 _4440 = _3943 * (1.0 - _11045);
    float2 _3977 = float2(dfg_tex.sample(dfg_samp, float2(_4406, _4418), level(0.0)).xy);
    float _4456 = fast::clamp(_3977.x + _3977.y, 9.9999997473787516355514526367188e-05, 1.0);
    float3 _4463 = float3(1.0) + (_11053 * ((1.0 / _4456) - 1.0));
    float3 _4471 = (_11053 * _3977.x) + float3(_3977.y);
    float3 _4490 = fast::clamp(_4471 / fast::max(float3(1.0) - ((_11053 + ((float3(1.0) - _11053) * float3(0.0476190485060214996337890625))) * (1.0 - _4456)), float3(9.9999997473787516355514526367188e-05)), float3(0.0), float3(1.0));
    float _4497 = mix(1.0, fast::clamp(_10834.x, 0.0, 1.0), fast::clamp(_2666.detail.y, 0.0, 1.0));
    float _11134;
    float3 _11196;
    if ((_426.flags & 4u) != 0u)
    {
        float4 _4513 = ao_tex.sample(ao_samp, (gl_FragCoord.xy * _426.inv_screen), level(0.0));
        float4 _3985 = _4513;
        float _4521 = _4497 * mix(1.0, _3985.w, fast::clamp(_426.ao_strength, 0.0, 1.0));
        float3 _3986 = (_4513.xyz * 2.0) - float3(1.0);
        _11196 = fast::normalize(mix(_11050, ((_441.right_base.xyz * _3986.x) + (_441.up_pcss.xyz * _3986.y)) - (_441.forward_falloff.xyz * _3986.z), float3(_441.features.y * fast::min(0.85000002384185791015625, 1.0 - _4521))));
        _11134 = _4521;
    }
    else
    {
        _11196 = _11050;
        _11134 = _4497;
    }
    float _7851 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
    float _11106;
    if ((_426.flags & 2u) != 0u)
    {
        float _11105;
        do
        {
            float _7895 = dot(in.v_world_pos - _426.camera_pos.xyz, _441.forward_falloff.xyz);
            if (_7895 >= _441.splits.w)
            {
                _11105 = 1.0;
                break;
            }
            int _7916 = (_7895 > _441.splits.z) ? 3 : ((_7895 > _441.splits.y) ? 2 : int(_7895 > _441.splits.x));
            float4x4 _7867 = transpose(_441.cascade_vp[_7916]);
            float _11073;
            do
            {
                float _8013 = (_7916 < 0) ? _426.shadow_texel_bias.z : _426.shadow_texel_bias.x;
                float _11055;
                if (_7916 < 0)
                {
                    float _8025 = fast::max(_426.lamp_dir_outer[_426.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _11055 = (((fast::max(0.0, (_441.cascade_vp[_7916] * float4(in.v_world_pos, 1.0)).w) * _8013) * 2.0) * sqrt(fast::clamp(1.0 - (_8025 * _8025), 0.0, 1.0))) / _8025;
                }
                else
                {
                    _11055 = _441.world_texel[max(0, _7916)];
                }
                float4 _8072 = _441.cascade_vp[_7916] * float4(in.v_world_pos + (_4081 * ((_11055 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4081, _426.sun_dir_and_intensity.xyz) * dot(_4081, _426.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _7975 = _8072;
                if (_7975.w <= 0.0)
                {
                    _11073 = 1.0;
                    break;
                }
                float3 _8083 = _8072.xyz / float3(_7975.w);
                float3 _7976 = _8083;
                float2 _8088 = (_8083.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_8088 < float2(0.0)) || any(_8088 > float2(1.0))) || (_7976.z < 0.0)) || (_7976.z > 1.0))
                {
                    _11073 = 1.0;
                    break;
                }
                float4 _8112 = _441.cascade_vp[_7916] * float4(_4075, 0.0);
                float4 _7978 = _8112;
                float4 _8119 = _441.cascade_vp[_7916] * float4(_4078, 0.0);
                float4 _7979 = _8119;
                float3 _7980 = (_8112.xyz - (_8083 * _7978.w)) * float3(0.5, -0.5, 1.0);
                float3 _7981 = (_8119.xyz - (_8083 * _7979.w)) * float3(0.5, -0.5, 1.0);
                float _8146 = (_7980.x * _7981.y) - (_7980.y * _7981.x);
                float2 _8178 = select(fast::clamp(float2((_7980.z * _7981.y) - (_7980.y * _7981.z), (_7980.x * _7981.z) - (_7980.z * _7981.x)) / float2(_8146), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8146) < 9.9999999600419720025001879548654e-13));
                float _8195 = (_7976.z - ((_7916 < 0) ? _426.shadow_texel_bias.w : _426.shadow_texel_bias.y)) - dot(abs(_8178), float2(_8013) * 0.550000011920928955078125);
                float _11062;
                if ((_441.up_pcss.w > 0.0) && (_7916 <= 0))
                {
                    float _11057;
                    float _11058;
                    _11058 = 0.0;
                    _11057 = 0.0;
                    float _11390;
                    float _11391;
                    for (int _11056 = 0; _11056 < 16; _11058 = _11391, _11057 = _11390, _11056++)
                    {
                        float _8324 = (float(_11056) * 2.3999631404876708984375) + _7851;
                        float2 _8213 = (float2(cos(_8324), sin(_8324)) * sqrt((float(_11056) + 0.5) * 0.0625)) * (6.0 * _8013);
                        float2 _8216 = _8088 + _8213;
                        float _11068;
                        do
                        {
                            if (_7916 < 0)
                            {
                                _11068 = spot_depth.sample(spot_samp, _8216, level(0.0)).x;
                                break;
                            }
                            float3 _8359 = float3(_8216, float(_7916));
                            _11068 = sun_depth.sample(sun_samp, _8359.xy, uint(rint(_8359.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_11068 < (_8195 + dot(_8178, _8213)))
                        {
                            _11391 = _11058 + ((_7916 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11068 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _426.lamp_pos_radius[min(5u, _426.shadow_lamp)].w)))))) : _11068);
                            _11390 = _11057 + 1.0;
                        }
                        else
                        {
                            _11391 = _11058;
                            _11390 = _11057;
                        }
                    }
                    float _11063;
                    if (_11057 > 0.0)
                    {
                        float _8258 = _11058 / _11057;
                        _11063 = fast::clamp(0.800000011920928955078125 + (((_7916 < 0) ? ((_7975.w - _8258) / fast::max(_8258, 0.1500000059604644775390625)) : ((_7976.z - _8258) / length(_7867[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _11063 = 1.7000000476837158203125;
                    }
                    _11062 = _11063;
                }
                else
                {
                    _11062 = 1.7000000476837158203125;
                }
                float _11060;
                _11060 = 0.0;
                float _8308;
                for (int _11059 = 0; _11059 < 16; _11060 = _8308, _11059++)
                {
                    float _8371 = (float(_11059) * 2.3999631404876708984375) + _7851;
                    float2 _8295 = (float2(cos(_8371), sin(_8371)) * sqrt((float(_11059) + 0.5) * 0.0625)) * (_8013 * _11062);
                    float2 _8303 = _8088 + _8295;
                    float _11065;
                    do
                    {
                        if (_7916 < 0)
                        {
                            _11065 = spot_depth.sample(spot_samp, _8303, level(0.0)).x;
                            break;
                        }
                        float3 _8406 = float3(_8303, float(_7916));
                        _11065 = sun_depth.sample(sun_samp, _8406.xy, uint(rint(_8406.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _8308 = _11060 + step(_8195 + dot(_8178, _8295), _11065);
                }
                _11073 = _11060 * 0.0625;
                break;
            } while(false);
            float _7939 = smoothstep(_441.splits[_7916] * 0.89999997615814208984375, _441.splits[_7916], _7895);
            float _11104;
            if (_7939 > 0.0)
            {
                float _11103;
                if (_7916 < 3)
                {
                    int _7947 = _7916 + 1;
                    int _7949 = _7916 + 1;
                    float4x4 _7877 = transpose(_441.cascade_vp[_7949]);
                    float _11092;
                    do
                    {
                        float _8456 = (_7947 < 0) ? _426.shadow_texel_bias.z : _426.shadow_texel_bias.x;
                        float _11074;
                        if (_7947 < 0)
                        {
                            float _8468 = fast::max(_426.lamp_dir_outer[_426.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _11074 = (((fast::max(0.0, (_441.cascade_vp[_7949] * float4(in.v_world_pos, 1.0)).w) * _8456) * 2.0) * sqrt(fast::clamp(1.0 - (_8468 * _8468), 0.0, 1.0))) / _8468;
                        }
                        else
                        {
                            _11074 = _441.world_texel[max(0, _7947)];
                        }
                        float4 _8515 = _441.cascade_vp[_7949] * float4(in.v_world_pos + (_4081 * ((_11074 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4081, _426.sun_dir_and_intensity.xyz) * dot(_4081, _426.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _8418 = _8515;
                        if (_8418.w <= 0.0)
                        {
                            _11092 = 1.0;
                            break;
                        }
                        float3 _8526 = _8515.xyz / float3(_8418.w);
                        float3 _8419 = _8526;
                        float2 _8531 = (_8526.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_8531 < float2(0.0)) || any(_8531 > float2(1.0))) || (_8419.z < 0.0)) || (_8419.z > 1.0))
                        {
                            _11092 = 1.0;
                            break;
                        }
                        float4 _8555 = _441.cascade_vp[_7949] * float4(_4075, 0.0);
                        float4 _8421 = _8555;
                        float4 _8562 = _441.cascade_vp[_7949] * float4(_4078, 0.0);
                        float4 _8422 = _8562;
                        float3 _8423 = (_8555.xyz - (_8526 * _8421.w)) * float3(0.5, -0.5, 1.0);
                        float3 _8424 = (_8562.xyz - (_8526 * _8422.w)) * float3(0.5, -0.5, 1.0);
                        float _8589 = (_8423.x * _8424.y) - (_8423.y * _8424.x);
                        float2 _8621 = select(fast::clamp(float2((_8423.z * _8424.y) - (_8423.y * _8424.z), (_8423.x * _8424.z) - (_8423.z * _8424.x)) / float2(_8589), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_8589) < 9.9999999600419720025001879548654e-13));
                        float _8638 = (_8419.z - ((_7947 < 0) ? _426.shadow_texel_bias.w : _426.shadow_texel_bias.y)) - dot(abs(_8621), float2(_8456) * 0.550000011920928955078125);
                        float _11081;
                        if ((_441.up_pcss.w > 0.0) && (_7947 <= 0))
                        {
                            float _11076;
                            float _11077;
                            _11077 = 0.0;
                            _11076 = 0.0;
                            float _11395;
                            float _11396;
                            for (int _11075 = 0; _11075 < 16; _11077 = _11396, _11076 = _11395, _11075++)
                            {
                                float _8767 = (float(_11075) * 2.3999631404876708984375) + _7851;
                                float2 _8656 = (float2(cos(_8767), sin(_8767)) * sqrt((float(_11075) + 0.5) * 0.0625)) * (6.0 * _8456);
                                float2 _8659 = _8531 + _8656;
                                float _11087;
                                do
                                {
                                    if (_7947 < 0)
                                    {
                                        _11087 = spot_depth.sample(spot_samp, _8659, level(0.0)).x;
                                        break;
                                    }
                                    float3 _8802 = float3(_8659, float(_7947));
                                    _11087 = sun_depth.sample(sun_samp, _8802.xy, uint(rint(_8802.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_11087 < (_8638 + dot(_8621, _8656)))
                                {
                                    _11396 = _11077 + ((_7947 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_11087 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _426.lamp_pos_radius[min(5u, _426.shadow_lamp)].w)))))) : _11087);
                                    _11395 = _11076 + 1.0;
                                }
                                else
                                {
                                    _11396 = _11077;
                                    _11395 = _11076;
                                }
                            }
                            float _11082;
                            if (_11076 > 0.0)
                            {
                                float _8701 = _11077 / _11076;
                                _11082 = fast::clamp(0.800000011920928955078125 + (((_7947 < 0) ? ((_8418.w - _8701) / fast::max(_8701, 0.1500000059604644775390625)) : ((_8419.z - _8701) / length(_7877[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11082 = 1.7000000476837158203125;
                            }
                            _11081 = _11082;
                        }
                        else
                        {
                            _11081 = 1.7000000476837158203125;
                        }
                        float _11079;
                        _11079 = 0.0;
                        float _8751;
                        for (int _11078 = 0; _11078 < 16; _11079 = _8751, _11078++)
                        {
                            float _8814 = (float(_11078) * 2.3999631404876708984375) + _7851;
                            float2 _8738 = (float2(cos(_8814), sin(_8814)) * sqrt((float(_11078) + 0.5) * 0.0625)) * (_8456 * _11081);
                            float2 _8746 = _8531 + _8738;
                            float _11084;
                            do
                            {
                                if (_7947 < 0)
                                {
                                    _11084 = spot_depth.sample(spot_samp, _8746, level(0.0)).x;
                                    break;
                                }
                                float3 _8849 = float3(_8746, float(_7947));
                                _11084 = sun_depth.sample(sun_samp, _8849.xy, uint(rint(_8849.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _8751 = _11079 + step(_8638 + dot(_8621, _8738), _11084);
                        }
                        _11092 = _11079 * 0.0625;
                        break;
                    } while(false);
                    _11103 = _11092;
                }
                else
                {
                    _11103 = 1.0;
                }
                _11104 = mix(_11073, _11103, _7939);
            }
            else
            {
                _11104 = _11073;
            }
            _11105 = _11104;
            break;
        } while(false);
        _11106 = _11105;
    }
    else
    {
        _11106 = 1.0;
    }
    float _11107;
    if ((_426.flags & 32u) != 0u)
    {
        _11107 = _11106 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _426.inv_screen), level(0.0)).x;
    }
    else
    {
        _11107 = _11106;
    }
    float3 _9101;
    float _4604 = _11107 * mix(1.0, fast::clamp((fast::clamp(dot(_11050, _426.sun_dir_and_intensity.xyz), 0.0, 1.0) + ((2.0 * _11134) * _11134)) - 1.0, 0.0, 1.0), 0.75);
    float _8893 = fast::clamp(dot(_11050, _426.sun_dir_and_intensity.xyz), 0.0, 1.0);
    float _8897 = fast::max(dot(_11050, _4414), 9.9999997473787516355514526367188e-05);
    float3 _8910 = (_4414 + _426.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4414 + _426.sun_dir_and_intensity.xyz, _4414 + _426.sun_dir_and_intensity.xyz), 9.9999999392252902907785028219223e-09));
    float _8914 = fast::clamp(dot(_11050, _8910), 0.0, 1.0);
    float _8917 = _4406 * _4406;
    float _8920 = _8917 * _8917;
    float _8930 = (1.0 - (_8914 * _8914)) + ((_8914 * _8914) * _8920);
    do
    {
        float3 _9023 = fast::clamp(_4440, float3(0.0), float3(1.0));
        float _9027 = 1.0 / (1.0 + (0.2877933979034423828125 * _4406));
        float _9032 = _9027 * (1.0 + (0.072488211095333099365234375 * _4406));
        float _9108 = 1.0 - _8897;
        float _9065 = dot(_4414, _426.sun_dir_and_intensity.xyz) - (_8897 * _8893);
        float _9129 = 1.0 - _8893;
        _9101 = (((_9023 * _9027) * (1.0 + (_4406 * ((_9065 > 0.0) ? (_9065 / fast::max(fast::max(_8897, _8893), 9.9999999747524270787835121154785e-07)) : _9065)))) + ((((((_9023 * _9023) * _9032) / fast::max(float3(1.0) - (_9023 * (1.0 - _9032)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_9027 * (1.0 + ((_4406 * _9108) * (0.057108528912067413330078125 + (_9108 * (0.4918818771839141845703125 + (_9108 * ((-0.332181453704833984375) + (_9108 * 0.071442998945713043212890625))))))))))) * (1.0 - (_9027 * (1.0 + ((_4406 * _9129) * (0.057108528912067413330078125 + (_9129 * (0.4918818771839141845703125 + (_9129 * ((-0.332181453704833984375) + (_9129 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _9032, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
        break;
    } while(false);
    float3 _4624 = ((((((float3(1.0) - _4490) * _9101) + (((_11053 + ((float3(1.0) - _11053) * powr(1.0 - fast::clamp(dot(_4414, _8910), 0.0, 1.0), 5.0))) * ((_8920 / ((3.1415927410125732421875 * _8930) * _8930)) * (0.5 / fast::max((_8893 * sqrt(((_8897 * _8897) * (1.0 - _8920)) + _8920)) + (_8897 * sqrt(((_8893 * _8893) * (1.0 - _8920)) + _8920)), 9.9999999747524270787835121154785e-07)))) * _4463)) * _8893) * _426.sun_color.xyz) * _426.sun_dir_and_intensity.w) * _4604;
    float3 _11272;
    if (_3950.y > 0.0)
    {
        float3 _9189 = floor((in.v_world_pos + (_4414 * 0.0599999986588954925537109375)) * 32.0);
        float3 _9150 = _9189;
        float3 _9227 = fract((_9189.xz + (float2(7.099999904632568359375, 5.30000019073486328125) * _9150.y)).xyx * 0.103100001811981201171875);
        float3 _9221 = _9227 + float3(dot(_9227, _9227.yzx + float3(33.3300018310546875)));
        _11272 = _4624 + ((((((float3(0.64999997615814208984375, 0.800000011920928955078125, 1.0) * ((0.0599999986588954925537109375 * fast::clamp((dot(_11050, _426.sun_dir_and_intensity.xyz) + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0)) + (0.0900000035762786865234375 * powr(1.0 - fast::clamp(dot(_11050, _4414), 0.0, 1.0), 3.0)))) + float3((powr(fract((_9221.x + _9221.y) * _9221.z), 36.0) * powr(fast::clamp(dot(_11050, (_4414 + _426.sun_dir_and_intensity.xyz) * rsqrt(fast::max(dot(_4414 + _426.sun_dir_and_intensity.xyz, _4414 + _426.sun_dir_and_intensity.xyz), 9.9999999747524270787835121154785e-07))), 0.0, 1.0), 10.0)) * (1.0 - smoothstep(0.014999999664723873138427734375, 0.04500000178813934326171875, _4327)))) * _3950.y) * _426.sun_color.xyz) * _426.sun_dir_and_intensity.w) * _11107);
    }
    else
    {
        _11272 = _4624;
    }
    float3 _11271;
    if ((_426.flags & 8u) != 0u)
    {
        float3 _11273;
        _11273 = _11272;
        float3 _4692;
        for (uint _11183 = 0u; _11183 < min(6u, _426.lamp_count); _11273 = _4692, _11183++)
        {
            float3 _9269 = _426.lamp_pos_radius[_11183].xyz - in.v_world_pos;
            float _9273 = fast::max(dot(_9269, _9269), 9.9999999747524270787835121154785e-07);
            float3 _9277 = _9269 * rsqrt(_9273);
            float _9286 = _9273 / fast::max(_426.lamp_pos_radius[_11183].w * _426.lamp_pos_radius[_11183].w, 9.9999999747524270787835121154785e-07);
            float _9291 = fast::clamp(1.0 - (_9286 * _9286), 0.0, 1.0);
            float _9297 = (_9291 * _9291) / fast::max(_9273, 0.00999999977648258209228515625);
            float _11315;
            if (_426.lamp_inner_spot[_11183].y > 0.5)
            {
                float _9323 = _9297 * smoothstep(_426.lamp_dir_outer[_11183].w, fast::max(_426.lamp_dir_outer[_11183].w + 9.9999997473787516355514526367188e-06, _426.lamp_inner_spot[_11183].x), dot(-_9277, _426.lamp_dir_outer[_11183].xyz));
                float _11316;
                if (_11183 == _426.shadow_lamp)
                {
                    float _11305;
                    do
                    {
                        float _9400 = fast::max(_426.lamp_dir_outer[_426.shadow_lamp].w, 0.001000000047497451305389404296875);
                        float4 _9447 = _426.spot_light_vp * float4(in.v_world_pos + (_4081 * ((((((fast::max(0.0, (_426.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _426.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_9400 * _9400), 0.0, 1.0))) / _9400) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_4081, _9277) * dot(_4081, _9277)), 0.0, 1.0)))), 1.0);
                        float4 _9350 = _9447;
                        if (_9350.w <= 0.0)
                        {
                            _11305 = 1.0;
                            break;
                        }
                        float3 _9458 = _9447.xyz / float3(_9350.w);
                        float3 _9351 = _9458;
                        float2 _9463 = (_9458.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_9463 < float2(0.0)) || any(_9463 > float2(1.0))) || (_9351.z < 0.0)) || (_9351.z > 1.0))
                        {
                            _11305 = 1.0;
                            break;
                        }
                        float4 _9487 = _426.spot_light_vp * float4(_4075, 0.0);
                        float4 _9353 = _9487;
                        float4 _9494 = _426.spot_light_vp * float4(_4078, 0.0);
                        float4 _9354 = _9494;
                        float3 _9355 = (_9487.xyz - (_9458 * _9353.w)) * float3(0.5, -0.5, 1.0);
                        float3 _9356 = (_9494.xyz - (_9458 * _9354.w)) * float3(0.5, -0.5, 1.0);
                        float _9521 = (_9355.x * _9356.y) - (_9355.y * _9356.x);
                        float2 _9553 = select(fast::clamp(float2((_9355.z * _9356.y) - (_9355.y * _9356.z), (_9355.x * _9356.z) - (_9355.z * _9356.x)) / float2(_9521), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_9521) < 9.9999999600419720025001879548654e-13));
                        float _9570 = (_9351.z - _426.shadow_texel_bias.w) - dot(abs(_9553), float2(_426.shadow_texel_bias.z) * 0.550000011920928955078125);
                        float _11294;
                        if (_441.up_pcss.w > 0.0)
                        {
                            float _11289;
                            float _11290;
                            _11290 = 0.0;
                            _11289 = 0.0;
                            float _11438;
                            float _11439;
                            for (int _11288 = 0; _11288 < 16; _11290 = _11439, _11289 = _11438, _11288++)
                            {
                                float _9724;
                                float _9699 = (float(_11288) * 2.3999631404876708984375) + _7851;
                                float2 _9588 = (float2(cos(_9699), sin(_9699)) * sqrt((float(_11288) + 0.5) * 0.0625)) * (6.0 * _426.shadow_texel_bias.z);
                                do
                                {
                                    _9724 = spot_depth.sample(spot_samp, (_9463 + _9588), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_9724 < (_9570 + dot(_9553, _9588)))
                                {
                                    _11439 = _11290 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_9724 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _426.lamp_pos_radius[min(5u, _426.shadow_lamp)].w))))));
                                    _11438 = _11289 + 1.0;
                                }
                                else
                                {
                                    _11439 = _11290;
                                    _11438 = _11289;
                                }
                            }
                            float _11295;
                            if (_11289 > 0.0)
                            {
                                float _9633 = _11290 / _11289;
                                _11295 = fast::clamp(0.800000011920928955078125 + (((_9350.w - _9633) / fast::max(_9633, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _11295 = 1.7000000476837158203125;
                            }
                            _11294 = _11295;
                        }
                        else
                        {
                            _11294 = 1.7000000476837158203125;
                        }
                        float _11292;
                        _11292 = 0.0;
                        float _9683;
                        for (int _11291 = 0; _11291 < 16; _11292 = _9683, _11291++)
                        {
                            float _9771;
                            float _9746 = (float(_11291) * 2.3999631404876708984375) + _7851;
                            float2 _9670 = (float2(cos(_9746), sin(_9746)) * sqrt((float(_11291) + 0.5) * 0.0625)) * (_426.shadow_texel_bias.z * _11294);
                            do
                            {
                                _9771 = spot_depth.sample(spot_samp, (_9463 + _9670), level(0.0)).x;
                                break;
                            } while(false);
                            _9683 = _11292 + step(_9570 + dot(_9553, _9670), _9771);
                        }
                        _11305 = _11292 * 0.0625;
                        break;
                    } while(false);
                    _11316 = _9323 * _11305;
                }
                else
                {
                    _11316 = _9323;
                }
                _11315 = _11316;
            }
            else
            {
                _11315 = _9297;
            }
            float3 _10019;
            float _9811 = fast::clamp(dot(_11050, _9277), 0.0, 1.0);
            float _9815 = fast::max(dot(_11050, _4414), 9.9999997473787516355514526367188e-05);
            float3 _9828 = (_4414 + _9277) * rsqrt(fast::max(dot(_4414 + _9277, _4414 + _9277), 9.9999999392252902907785028219223e-09));
            float _9832 = fast::clamp(dot(_11050, _9828), 0.0, 1.0);
            float _9835 = _4406 * _4406;
            float _9838 = _9835 * _9835;
            float _9848 = (1.0 - (_9832 * _9832)) + ((_9832 * _9832) * _9838);
            do
            {
                float3 _9941 = fast::clamp(_4440, float3(0.0), float3(1.0));
                float _9945 = 1.0 / (1.0 + (0.2877933979034423828125 * _4406));
                float _9950 = _9945 * (1.0 + (0.072488211095333099365234375 * _4406));
                float _10026 = 1.0 - _9815;
                float _9983 = dot(_4414, _9277) - (_9815 * _9811);
                float _10047 = 1.0 - _9811;
                _10019 = (((_9941 * _9945) * (1.0 + (_4406 * ((_9983 > 0.0) ? (_9983 / fast::max(fast::max(_9815, _9811), 9.9999999747524270787835121154785e-07)) : _9983)))) + ((((((_9941 * _9941) * _9950) / fast::max(float3(1.0) - (_9941 * (1.0 - _9950)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - (_9945 * (1.0 + ((_4406 * _10026) * (0.057108528912067413330078125 + (_10026 * (0.4918818771839141845703125 + (_10026 * ((-0.332181453704833984375) + (_10026 * 0.071442998945713043212890625))))))))))) * (1.0 - (_9945 * (1.0 + ((_4406 * _10047) * (0.057108528912067413330078125 + (_10047 * (0.4918818771839141845703125 + (_10047 * ((-0.332181453704833984375) + (_10047 * 0.071442998945713043212890625))))))))))) / float3(fast::max(1.0 - _9950, 9.9999999747524270787835121154785e-07)))) * float3(0.3183098733425140380859375);
                break;
            } while(false);
            _4692 = _11273 + (((((((float3(1.0) - _4490) * _10019) + (((_11053 + ((float3(1.0) - _11053) * powr(1.0 - fast::clamp(dot(_4414, _9828), 0.0, 1.0), 5.0))) * ((_9838 / ((3.1415927410125732421875 * _9848) * _9848)) * (0.5 / fast::max((_9811 * sqrt(((_9815 * _9815) * (1.0 - _9838)) + _9838)) + (_9815 * sqrt(((_9811 * _9811) * (1.0 - _9838)) + _9838)), 9.9999999747524270787835121154785e-07)))) * _4463)) * _9811) * _426.lamp_color_intensity[_11183].xyz) * _426.lamp_color_intensity[_11183].w) * _11315);
        }
        _11271 = _11273;
    }
    else
    {
        _11271 = _11272;
    }
    float3 _4717 = select(float3(_11134), float3(_11134) / fast::max(float3(1.0) - (fast::clamp(_4440, float3(0.0), float3(1.0)) * (1.0 - _11134)), float3(9.9999997473787516355514526367188e-06)), bool3(_441.features.x > 0.0));
    float _4730 = fast::clamp((powr(fast::max(_4418 + _11134, 9.9999997473787516355514526367188e-06), exp2(((-16.0) * _4406) - 1.0)) - 1.0) + _11134, 0.0, 1.0);
    float3 _4734 = reflect(-_4414, _11050);
    float3 _11266;
    if ((_426.flags & 16u) != 0u)
    {
        float3 _4749 = env_tex.sample(env_samp, _4734, level(_4406 * _426.max_lod)).xyz;
        float3 _11256;
        do
        {
            if (_426.weather.w <= 0.0)
            {
                _11256 = _4749;
                break;
            }
            _11256 = mix(_4749, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_4749, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_426.weather.w));
            break;
        } while(false);
        float3 _4039 = _11196;
        float3 _10176 = ((((_426.sh[0].xyz * 0.2820949852466583251953125) + ((((_426.sh[1].xyz * _4039.y) + (_426.sh[2].xyz * _4039.z)) + (_426.sh[3].xyz * _4039.x)) * 0.48860299587249755859375)) + (((((_426.sh[4].xyz * _4039.x) * _4039.y) + ((_426.sh[5].xyz * _4039.y) * _4039.z)) + ((_426.sh[7].xyz * _4039.x) * _4039.z)) * 1.09254801273345947265625)) + ((_426.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _4039.z) * _4039.z) - 1.0))) + ((_426.sh[8].xyz * 0.546274006366729736328125) * ((_4039.x * _4039.x) - (_4039.y * _4039.y)));
        float3 _10177 = fast::max(float3(0.0), _10176);
        float3 _11258;
        do
        {
            if (_426.weather.w <= 0.0)
            {
                _11258 = _10177;
                break;
            }
            _11258 = mix(_10177, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_10177, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_426.weather.w));
            break;
        } while(false);
        float3 _10259;
        float3 _4762 = (_11258 * _426.ibl_strength) * float3(0.3183098733425140380859375);
        do
        {
            float3 _10223 = fast::clamp(_4440, float3(0.0), float3(1.0));
            float _10227 = 1.0 / (1.0 + (0.2877933979034423828125 * _4406));
            float _10232 = _10227 * (1.0 + (0.072488211095333099365234375 * _4406));
            float _10308 = 1.0 - _4418;
            float _10324 = _10227 * (1.0 + ((_4406 * _10308) * (0.057108528912067413330078125 + (_10308 * (0.4918818771839141845703125 + (_10308 * ((-0.332181453704833984375) + (_10308 * 0.071442998945713043212890625))))))));
            _10259 = (_10223 * _10324) + ((((_10223 * _10223) * _10232) / fast::max(float3(1.0) - (_10223 * (1.0 - _10232)), float3(9.9999999747524270787835121154785e-07))) * (1.0 - _10324));
            break;
        } while(false);
        _11266 = (((_4762 * _10259) * (float3(1.0) - _4490)) * _4717) + ((((_11256 * _426.ibl_strength) * _4471) + (_4762 * fast::max(float3(0.0), _4490 - _4471))) * _4730);
    }
    else
    {
        float3 _4047 = _11196;
        float3 _10361 = mix(_426.hemi_ground.xyz, _426.hemi_sky.xyz, float3((_4047.y * 0.5) + 0.5));
        float3 _11219;
        do
        {
            if (_426.weather.w <= 0.0)
            {
                _11219 = _10361;
                break;
            }
            _11219 = mix(_10361, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_10361, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_426.weather.w));
            break;
        } while(false);
        float3 _4048 = _4734;
        float3 _10401 = mix(_426.hemi_ground.xyz, _426.hemi_sky.xyz, float3((_4048.y * 0.5) + 0.5));
        float3 _11249;
        do
        {
            if (_426.weather.w <= 0.0)
            {
                _11249 = _10401;
                break;
            }
            _11249 = mix(_10401, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_10401, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_426.weather.w));
            break;
        } while(false);
        _11266 = ((_11219 * _4440) * _4717) + (((_11249 * mix(0.25 * _11045, 1.0, _3950.x)) * (_11053 + ((float3(1.0) - _11053) * powr(1.0 - fast::clamp(_4418, 0.0, 1.0), 5.0)))) * _4730);
    }
    float _4828 = smoothstep(0.039999999105930328369140625, 0.1599999964237213134765625, _3943.y - fast::max(_3943.x, _3943.z));
    float3 _4055 = _11050;
    float3 _11282;
    do
    {
        if (_426.art_shadow_rim.w <= 0.0)
        {
            _11282 = float3(0.0);
            break;
        }
        float _10481 = 1.0 - fast::clamp(dot(_11050, _4414), 0.0, 1.0);
        _11282 = _426.art_rim_foliage.xyz * ((((((_426.art_shadow_rim.w * ((_10481 * _10481) * _10481)) * (0.25 + (0.75 * fast::clamp((dot(_11050, _426.sun_dir_and_intensity.xyz) * 0.5) + 0.5, 0.0, 1.0)))) * (0.449999988079071044921875 + (0.550000011920928955078125 * fast::clamp((_4055.y * 0.5) + 0.5, 0.0, 1.0)))) * ((fast::min(fast::max(_426.sun_dir_and_intensity.w, 0.0), 4.0) * 0.3499999940395355224609375) + 0.3499999940395355224609375)) * mix(0.449999988079071044921875, 1.0, fast::clamp(_4604, 0.0, 1.0))) * mix(0.4000000059604644775390625, 1.0, fast::clamp(_11134, 0.0, 1.0)));
        break;
    } while(false);
    float3 _11284;
    do
    {
        if ((_426.art_rim_foliage.w <= 0.0) || (_4828 <= 0.0))
        {
            _11284 = float3(0.0);
            break;
        }
        float _10560 = dot(_11050, _426.sun_dir_and_intensity.xyz);
        float _10573 = fast::clamp(dot(_4414, -_426.sun_dir_and_intensity.xyz), 0.0, 1.0);
        _11284 = ((fast::max(_3943, float3(0.0)) * float3(1.08000004291534423828125, 1.03999996185302734375, 0.7200000286102294921875)) * fast::min(fast::max(_426.sun_color.xyz * fast::max(_426.sun_dir_and_intensity.w, 0.0), float3(0.0)), float3(6.0))) * ((((_426.art_rim_foliage.w * _4828) * ((0.2800000011920928955078125 * fast::max(fast::clamp((_10560 + 0.449999988079071044921875) * 0.689655125141143798828125, 0.0, 1.0) - fast::clamp(_10560, 0.0, 1.0), 0.0)) + (0.4199999868869781494140625 * ((_10573 * _10573) * sqrt(_10573))))) * mix(0.3499999940395355224609375, 1.0, fast::clamp(_4604, 0.0, 1.0))) * 0.3183098733425140380859375);
        break;
    } while(false);
    float3 _4852 = ((_11271 + (_11266 * mix(_426.art_shadow_rim.xyz, float3(1.0), float3(fast::clamp(dot(_11050, _426.sun_dir_and_intensity.xyz) * 2.5, 0.0, 1.0) * fast::clamp(_4604, 0.0, 1.0))))) + (_11282 * 0.550000011920928955078125)) + (_11284 * 0.449999988079071044921875);
    float3 _4068 = _4412;
    float3 _11286;
    do
    {
        float _10636 = fast::clamp(_426.art_haze_amount.w, 0.0, 1.0);
        if (_10636 > 0.0)
        {
            float _10642 = fast::max(_441.forward_falloff.w, 0.0);
            float _10648 = fast::clamp((-_4068.y) * _10642, -40.0, 40.0);
            float _10713 = fast::clamp(dot(-_4414, _426.sun_dir_and_intensity.xyz), 0.0, 1.0);
            float _10716 = _10713 * _10713;
            float _10719 = _10716 * _10716;
            _11286 = mix((mix(select(_426.art_haze_amount.xyz, _426.fog_color_density.xyz, bool3((_426.flags & 1u) != 0u)), _426.art_haze_amount.xyz, float3(_10636)) + (((_426.sun_color.xyz * fast::min(fast::max(_426.sun_dir_and_intensity.w, 0.0), 8.0)) * 0.119999997317790985107421875) * (_10719 * _10719))) * 1.0, _4852, float3(exp(-fast::clamp((((((((_426.flags & 1u) != 0u) ? fast::max(_426.fog_color_density.w, 0.0) : 0.0) * (1.0 + (0.5 * _10636))) + (_10636 * 0.02199999988079071044921875)) * exp(fast::clamp((_441.right_base.w - _426.camera_pos.y) * _10642, -40.0, 40.0))) * length(_4412)) * ((abs(_10648) < 0.001000000047497451305389404296875) ? (1.0 - (_10648 * 0.5)) : ((1.0 - exp(-_10648)) / _10648)), 0.0, 60.0))));
            break;
        }
        float3 _11285;
        if (((_426.flags & 1u) != 0u) && (_426.fog_color_density.w > 0.0))
        {
            float _10763 = fast::max(_441.forward_falloff.w, 0.0);
            float _10769 = fast::clamp((-_4068.y) * _10763, -40.0, 40.0);
            _11285 = mix((_426.fog_color_density.xyz + (((_426.sun_color.xyz * _426.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4414, _426.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _4852, float3(exp(((-(_426.fog_color_density.w * exp(fast::clamp((_441.right_base.w - _426.camera_pos.y) * _10763, -40.0, 40.0)))) * length(_4412)) * ((abs(_10769) < 0.001000000047497451305389404296875) ? (1.0 - (_10769 * 0.5)) : ((1.0 - exp(-_10769)) / _10769)))));
        }
        else
        {
            _11285 = _4852;
        }
        _11286 = _11285;
        break;
    } while(false);
    out._entryPointOutput = float4(_11286, 1.0);
    return out;
}
