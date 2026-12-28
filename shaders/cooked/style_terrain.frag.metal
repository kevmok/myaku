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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TerrainFragUniform& _1779 [[buffer(0)]], constant PbrSceneUniform& _250 [[buffer(1)]], constant CascadeUniform& _265 [[buffer(2)]], texture2d_array<float> albedo_array [[texture(0)]], texture2d_array<float> normal_array [[texture(1)]], texture2d_array<float> orm_array [[texture(2)]], texture2d_array<float> sun_depth [[texture(3)]], texture2d<float> spot_depth [[texture(4)]], texturecube<float> env_tex [[texture(5)]], texture2d<float> ao_tex [[texture(6)]], texture2d<float> contact_tex [[texture(7)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]], sampler orm_samp [[sampler(2)]], sampler sun_samp [[sampler(3)]], sampler spot_samp [[sampler(4)]], sampler env_samp [[sampler(5)]], sampler ao_samp [[sampler(6)]], sampler contact_samp [[sampler(7)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _2941 = dfdx(in.v_world_pos);
    float3 _2862 = _2941;
    float3 _2944 = dfdy(in.v_world_pos);
    float3 _2863 = _2944;
    float3 _2947 = fast::normalize(in.v_world_normal);
    float3 _2864 = _2947;
    float2 _2950 = dfdx(in.v_uv);
    float2 _2953 = dfdy(in.v_uv);
    int _2957 = int(_1779.cliff_params.x + 0.5);
    float _2970 = (_2957 < 4) ? smoothstep(_1779.cliff_params.y, _1779.cliff_params.z, 1.0 - fast::clamp(_2864.y, 0.0, 1.0)) : 0.0;
    float3 _7737 = float3(0.0);
    float4 _2976 = fast::max(in.v_splat, float4(0.0));
    float4 _2871 = _2976 * ((1.0 - _2970) / fast::max(dot(_2976, float4(1.0)), 9.9999997473787516355514526367188e-05));
    float3 _7834;
    float3 _7835;
    _7835 = float3(0.0);
    _7834 = float3(0.0);
    float3 _3205;
    float3 _8073;
    float3 _8075;
    for (int _7833 = 0; _7833 < 4; _7835 = _8075, _7834 = _8073, _7833++)
    {
        float2 _2997 = in.v_uv * _1779.uv_scales[_7833];
        float2 _3000 = _2950 * _1779.uv_scales[_7833];
        float2 _3003 = _2953 * _1779.uv_scales[_7833];
        float3 _8074;
        do
        {
            if (_2871[_7833] < 0.00200000009499490261077880859375)
            {
                _8075 = _7835;
                _8074 = _7737;
                _8073 = _7834;
                break;
            }
            float3 _8062;
            float3 _8066;
            if (_1779.detail.z > 0.5)
            {
                float2 _3372 = (_2997 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _3374 = floor(_3372);
                float2 _3347 = fract(_3372);
                float3 _8054;
                float2 _8055;
                float2 _8056;
                float2 _8057;
                if ((_3347.x + _3347.y) < 1.0)
                {
                    _8057 = _3374 + float2(0.0, 1.0);
                    _8056 = _3374 + float2(1.0, 0.0);
                    _8055 = _3374;
                    _8054 = float3((1.0 - _3347.x) - _3347.y, _3347.x, _3347.y);
                }
                else
                {
                    _8057 = _3374 + float2(1.0, 0.0);
                    _8056 = _3374 + float2(0.0, 1.0);
                    _8055 = _3374 + float2(1.0);
                    _8054 = float3((_3347.x + _3347.y) - 1.0, 1.0 - _3347.x, 1.0 - _3347.y);
                }
                float3 _3425 = powr(fast::max(_8054, float3(9.9999997473787516355514526367188e-05)), float3(_1779.detail.z));
                float3 _3352 = _3425;
                _3352 = _3425 / float3(fast::max((_3352.x + _3352.y) + _3352.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _3441 = spvUnsafeArray<float2, 3>({ _8055, _8056, _8057 });
                spvUnsafeArray<float2, 3> _3353 = _3441;
                spvUnsafeArray<float, 3> _3448 = spvUnsafeArray<float, 3>({ _3352.x, _3352.y, _3352.z });
                spvUnsafeArray<float, 3> _3354 = _3448;
                float _3450 = fast::clamp(_1779.detail.w, 0.0, 1.0);
                float3 _8059;
                float3 _8060;
                float3 _8061;
                _8061 = float3(0.0);
                _8060 = float3(0.0);
                _8059 = float3(0.0);
                float3 _3507;
                float3 _3521;
                float3 _3564;
                for (int _8058 = 0; _8058 < 3; _8061 = _3564, _8060 = _3521, _8059 = _3507, _8058++)
                {
                    float2 _3580 = fract(sin(float2(dot(_3353[_8058], float2(127.09999847412109375, 311.70001220703125)), dot(_3353[_8058], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _3357 = _3580;
                    float _3464 = (_3357.x * 6.283185482025146484375) * _3450;
                    float _3466 = cos(_3464);
                    float _3468 = sin(_3464);
                    float2x2 _3476 = float2x2(float2(_3466, -_3468), float2(_3468, _3466));
                    float2 _3484 = _3000 * _3476;
                    float2 _3487 = _3003 * _3476;
                    float3 _3493 = float3((_2997 * _3476) + _3580, float(_7833));
                    _3507 = _8059 + (albedo_array.sample(albedo_samp, _3493.xy, uint(rint(_3493.z)), gradient2d(_3484, _3487)).xyz * _3354[_8058]);
                    _3521 = _8060 + (orm_array.sample(orm_samp, _3493.xy, uint(rint(_3493.z)), gradient2d(_3484, _3487)).xyz * _3354[_8058]);
                    float3 _3367 = (normal_array.sample(normal_samp, _3493.xy, uint(rint(_3493.z)), gradient2d(_3484, _3487)).xyz * 2.0) - float3(1.0);
                    _3564 = _8061 + (float3((_3466 * _3367.x) + (_3468 * _3367.y), ((-_3468) * _3367.x) + (_3466 * _3367.y), _3367.z) * _3354[_8058]);
                }
                _3205 = _8061;
                _8066 = _8060;
                _8062 = _8059;
            }
            else
            {
                float3 _3244 = float3(_2997, float(_7833));
                _3205 = (normal_array.sample(normal_samp, _3244.xy, uint(rint(_3244.z)), gradient2d(_3000, _3003)).xyz * 2.0) - float3(1.0);
                _8066 = orm_array.sample(orm_samp, _3244.xy, uint(rint(_3244.z)), gradient2d(_3000, _3003)).xyz;
                _8062 = albedo_array.sample(albedo_samp, _3244.xy, uint(rint(_3244.z)), gradient2d(_3000, _3003)).xyz;
            }
            float3 _3294 = _3205;
            float2 _3296 = _3294.xy * _1779.detail.x;
            _3205.x = _3296.x;
            _3205.y = _3296.y;
            float3 _3308 = _3205;
            float2 _3310 = _3308.xy + float2(_2947.x, dot(_2947, float3(0.0, 0.0, -1.0)));
            _3205.x = _3310.x;
            _3205.y = _3310.y;
            _3205.z *= abs(_2947.y);
            _8075 = _7835 + ((_1779.tints[_7833].xyz * _2871[_7833]) * _8062);
            _8074 = _7737 + (_8066 * _2871[_7833]);
            _8073 = _7834 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _3205.x) + (float3(0.0, 0.0, -1.0) * _3205.y)) + (float3(0.0, 1.0, 0.0) * _3205.z)) * _2871[_7833]);
            break;
        } while(false);
        _7737 = _8074;
    }
    float3 _7902;
    float3 _7903;
    if (_2970 > 0.0)
    {
        float3 _3020 = powr(abs(_2947), float3(4.0));
        float3 _2884 = _3020;
        _2884 = _3020 * (_2970 / ((_2884.x + _2884.y) + _2884.z));
        float _3038 = (_2864.x < 0.0) ? (-1.0) : 1.0;
        float _3042 = (_2864.z < 0.0) ? (-1.0) : 1.0;
        float2 _3053 = float2((-_3038) * in.v_world_pos.z, -in.v_world_pos.y) * _1779.cliff_params.w;
        float2 _3064 = float2((-_3038) * _2862.z, -_2862.y) * _1779.cliff_params.w;
        float2 _3075 = float2((-_3038) * _2863.z, -_2863.y) * _1779.cliff_params.w;
        float3 _3078 = float3(0.0, 0.0, -_3038);
        float3 _3080 = float3(_3038, 0.0, 0.0);
        float3 _7855;
        float3 _7856;
        float3 _7857;
        do
        {
            if (_2884.x < 0.00200000009499490261077880859375)
            {
                _7857 = _7835;
                _7856 = _7737;
                _7855 = _7834;
                break;
            }
            float3 _3584;
            float3 _7844;
            float3 _7848;
            if (_1779.detail.z > 0.5)
            {
                float2 _3751 = (_3053 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _3753 = floor(_3751);
                float2 _3726 = fract(_3751);
                float3 _7836;
                float2 _7837;
                float2 _7838;
                float2 _7839;
                if ((_3726.x + _3726.y) < 1.0)
                {
                    _7839 = _3753 + float2(0.0, 1.0);
                    _7838 = _3753 + float2(1.0, 0.0);
                    _7837 = _3753;
                    _7836 = float3((1.0 - _3726.x) - _3726.y, _3726.x, _3726.y);
                }
                else
                {
                    _7839 = _3753 + float2(1.0, 0.0);
                    _7838 = _3753 + float2(0.0, 1.0);
                    _7837 = _3753 + float2(1.0);
                    _7836 = float3((_3726.x + _3726.y) - 1.0, 1.0 - _3726.x, 1.0 - _3726.y);
                }
                float3 _3804 = powr(fast::max(_7836, float3(9.9999997473787516355514526367188e-05)), float3(_1779.detail.z));
                float3 _3731 = _3804;
                _3731 = _3804 / float3(fast::max((_3731.x + _3731.y) + _3731.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _3820 = spvUnsafeArray<float2, 3>({ _7837, _7838, _7839 });
                spvUnsafeArray<float2, 3> _3732 = _3820;
                spvUnsafeArray<float, 3> _3827 = spvUnsafeArray<float, 3>({ _3731.x, _3731.y, _3731.z });
                spvUnsafeArray<float, 3> _3733 = _3827;
                float _3829 = fast::clamp(_1779.detail.w, 0.0, 1.0);
                float3 _7841;
                float3 _7842;
                float3 _7843;
                _7843 = float3(0.0);
                _7842 = float3(0.0);
                _7841 = float3(0.0);
                float3 _3886;
                float3 _3900;
                float3 _3943;
                for (int _7840 = 0; _7840 < 3; _7843 = _3943, _7842 = _3900, _7841 = _3886, _7840++)
                {
                    float2 _3959 = fract(sin(float2(dot(_3732[_7840], float2(127.09999847412109375, 311.70001220703125)), dot(_3732[_7840], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _3736 = _3959;
                    float _3843 = (_3736.x * 6.283185482025146484375) * _3829;
                    float _3845 = cos(_3843);
                    float _3847 = sin(_3843);
                    float2x2 _3855 = float2x2(float2(_3845, -_3847), float2(_3847, _3845));
                    float2 _3863 = _3064 * _3855;
                    float2 _3866 = _3075 * _3855;
                    float3 _3872 = float3((_3053 * _3855) + _3959, float(_2957));
                    _3886 = _7841 + (albedo_array.sample(albedo_samp, _3872.xy, uint(rint(_3872.z)), gradient2d(_3863, _3866)).xyz * _3733[_7840]);
                    _3900 = _7842 + (orm_array.sample(orm_samp, _3872.xy, uint(rint(_3872.z)), gradient2d(_3863, _3866)).xyz * _3733[_7840]);
                    float3 _3746 = (normal_array.sample(normal_samp, _3872.xy, uint(rint(_3872.z)), gradient2d(_3863, _3866)).xyz * 2.0) - float3(1.0);
                    _3943 = _7843 + (float3((_3845 * _3746.x) + (_3847 * _3746.y), ((-_3847) * _3746.x) + (_3845 * _3746.y), _3746.z) * _3733[_7840]);
                }
                _3584 = _7843;
                _7848 = _7842;
                _7844 = _7841;
            }
            else
            {
                float3 _3623 = float3(_3053, float(_2957));
                _3584 = (normal_array.sample(normal_samp, _3623.xy, uint(rint(_3623.z)), gradient2d(_3064, _3075)).xyz * 2.0) - float3(1.0);
                _7848 = orm_array.sample(orm_samp, _3623.xy, uint(rint(_3623.z)), gradient2d(_3064, _3075)).xyz;
                _7844 = albedo_array.sample(albedo_samp, _3623.xy, uint(rint(_3623.z)), gradient2d(_3064, _3075)).xyz;
            }
            float3 _3673 = _3584;
            float2 _3675 = _3673.xy * _1779.detail.x;
            _3584.x = _3675.x;
            _3584.y = _3675.y;
            float3 _3687 = _3584;
            float2 _3689 = _3687.xy + float2(dot(_2947, _3078), _2947.y);
            _3584.x = _3689.x;
            _3584.y = _3689.y;
            _3584.z *= abs(dot(_2947, _3080));
            _7857 = _7835 + ((_1779.tints[_2957].xyz * _2884.x) * _7844);
            _7856 = _7737 + (_7848 * _2884.x);
            _7855 = _7834 + (fast::normalize(((_3078 * _3584.x) + (float3(0.0, 1.0, 0.0) * _3584.y)) + (_3080 * _3584.z)) * _2884.x);
            break;
        } while(false);
        _7737 = _7856;
        float2 _3097 = float2(_3042 * in.v_world_pos.x, -in.v_world_pos.y) * _1779.cliff_params.w;
        float2 _3107 = float2(_3042 * _2862.x, -_2862.y) * _1779.cliff_params.w;
        float2 _3117 = float2(_3042 * _2863.x, -_2863.y) * _1779.cliff_params.w;
        float3 _3119 = float3(_3042, 0.0, 0.0);
        float3 _3121 = float3(0.0, 0.0, _3042);
        float3 _7877;
        float3 _7878;
        float3 _7879;
        do
        {
            if (_2884.z < 0.00200000009499490261077880859375)
            {
                _7879 = _7857;
                _7878 = _7856;
                _7877 = _7855;
                break;
            }
            float3 _3963;
            float3 _7866;
            float3 _7870;
            if (_1779.detail.z > 0.5)
            {
                float2 _4130 = (_3097 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4132 = floor(_4130);
                float2 _4105 = fract(_4130);
                float3 _7858;
                float2 _7859;
                float2 _7860;
                float2 _7861;
                if ((_4105.x + _4105.y) < 1.0)
                {
                    _7861 = _4132 + float2(0.0, 1.0);
                    _7860 = _4132 + float2(1.0, 0.0);
                    _7859 = _4132;
                    _7858 = float3((1.0 - _4105.x) - _4105.y, _4105.x, _4105.y);
                }
                else
                {
                    _7861 = _4132 + float2(1.0, 0.0);
                    _7860 = _4132 + float2(0.0, 1.0);
                    _7859 = _4132 + float2(1.0);
                    _7858 = float3((_4105.x + _4105.y) - 1.0, 1.0 - _4105.x, 1.0 - _4105.y);
                }
                float3 _4183 = powr(fast::max(_7858, float3(9.9999997473787516355514526367188e-05)), float3(_1779.detail.z));
                float3 _4110 = _4183;
                _4110 = _4183 / float3(fast::max((_4110.x + _4110.y) + _4110.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4199 = spvUnsafeArray<float2, 3>({ _7859, _7860, _7861 });
                spvUnsafeArray<float2, 3> _4111 = _4199;
                spvUnsafeArray<float, 3> _4206 = spvUnsafeArray<float, 3>({ _4110.x, _4110.y, _4110.z });
                spvUnsafeArray<float, 3> _4112 = _4206;
                float _4208 = fast::clamp(_1779.detail.w, 0.0, 1.0);
                float3 _7863;
                float3 _7864;
                float3 _7865;
                _7865 = float3(0.0);
                _7864 = float3(0.0);
                _7863 = float3(0.0);
                float3 _4265;
                float3 _4279;
                float3 _4322;
                for (int _7862 = 0; _7862 < 3; _7865 = _4322, _7864 = _4279, _7863 = _4265, _7862++)
                {
                    float2 _4338 = fract(sin(float2(dot(_4111[_7862], float2(127.09999847412109375, 311.70001220703125)), dot(_4111[_7862], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4115 = _4338;
                    float _4222 = (_4115.x * 6.283185482025146484375) * _4208;
                    float _4224 = cos(_4222);
                    float _4226 = sin(_4222);
                    float2x2 _4234 = float2x2(float2(_4224, -_4226), float2(_4226, _4224));
                    float2 _4242 = _3107 * _4234;
                    float2 _4245 = _3117 * _4234;
                    float3 _4251 = float3((_3097 * _4234) + _4338, float(_2957));
                    _4265 = _7863 + (albedo_array.sample(albedo_samp, _4251.xy, uint(rint(_4251.z)), gradient2d(_4242, _4245)).xyz * _4112[_7862]);
                    _4279 = _7864 + (orm_array.sample(orm_samp, _4251.xy, uint(rint(_4251.z)), gradient2d(_4242, _4245)).xyz * _4112[_7862]);
                    float3 _4125 = (normal_array.sample(normal_samp, _4251.xy, uint(rint(_4251.z)), gradient2d(_4242, _4245)).xyz * 2.0) - float3(1.0);
                    _4322 = _7865 + (float3((_4224 * _4125.x) + (_4226 * _4125.y), ((-_4226) * _4125.x) + (_4224 * _4125.y), _4125.z) * _4112[_7862]);
                }
                _3963 = _7865;
                _7870 = _7864;
                _7866 = _7863;
            }
            else
            {
                float3 _4002 = float3(_3097, float(_2957));
                _3963 = (normal_array.sample(normal_samp, _4002.xy, uint(rint(_4002.z)), gradient2d(_3107, _3117)).xyz * 2.0) - float3(1.0);
                _7870 = orm_array.sample(orm_samp, _4002.xy, uint(rint(_4002.z)), gradient2d(_3107, _3117)).xyz;
                _7866 = albedo_array.sample(albedo_samp, _4002.xy, uint(rint(_4002.z)), gradient2d(_3107, _3117)).xyz;
            }
            float3 _4052 = _3963;
            float2 _4054 = _4052.xy * _1779.detail.x;
            _3963.x = _4054.x;
            _3963.y = _4054.y;
            float3 _4066 = _3963;
            float2 _4068 = _4066.xy + float2(dot(_2947, _3119), _2947.y);
            _3963.x = _4068.x;
            _3963.y = _4068.y;
            _3963.z *= abs(dot(_2947, _3121));
            _7879 = _7857 + ((_1779.tints[_2957].xyz * _2884.z) * _7866);
            _7878 = _7856 + (_7870 * _2884.z);
            _7877 = _7855 + (fast::normalize(((_3119 * _3963.x) + (float3(0.0, 1.0, 0.0) * _3963.y)) + (_3121 * _3963.z)) * _2884.z);
            break;
        } while(false);
        _7737 = _7878;
        float2 _3133 = in.v_world_pos.xz * _1779.cliff_params.w;
        float2 _3137 = _2941.xz * _1779.cliff_params.w;
        float2 _3141 = _2944.xz * _1779.cliff_params.w;
        float3 _7899;
        float3 _7900;
        float3 _7901;
        do
        {
            if (_2884.y < 0.00200000009499490261077880859375)
            {
                _7901 = _7879;
                _7900 = _7878;
                _7899 = _7877;
                break;
            }
            float3 _4342;
            float3 _7888;
            float3 _7892;
            if (_1779.detail.z > 0.5)
            {
                float2 _4509 = (_3133 * 2.0) * float2x2(float2(1.0, -0.57735025882720947265625), float2(0.0, 1.1547005176544189453125));
                float2 _4511 = floor(_4509);
                float2 _4484 = fract(_4509);
                float3 _7880;
                float2 _7881;
                float2 _7882;
                float2 _7883;
                if ((_4484.x + _4484.y) < 1.0)
                {
                    _7883 = _4511 + float2(0.0, 1.0);
                    _7882 = _4511 + float2(1.0, 0.0);
                    _7881 = _4511;
                    _7880 = float3((1.0 - _4484.x) - _4484.y, _4484.x, _4484.y);
                }
                else
                {
                    _7883 = _4511 + float2(1.0, 0.0);
                    _7882 = _4511 + float2(0.0, 1.0);
                    _7881 = _4511 + float2(1.0);
                    _7880 = float3((_4484.x + _4484.y) - 1.0, 1.0 - _4484.x, 1.0 - _4484.y);
                }
                float3 _4562 = powr(fast::max(_7880, float3(9.9999997473787516355514526367188e-05)), float3(_1779.detail.z));
                float3 _4489 = _4562;
                _4489 = _4562 / float3(fast::max((_4489.x + _4489.y) + _4489.z, 9.9999997473787516355514526367188e-06));
                spvUnsafeArray<float2, 3> _4578 = spvUnsafeArray<float2, 3>({ _7881, _7882, _7883 });
                spvUnsafeArray<float2, 3> _4490 = _4578;
                spvUnsafeArray<float, 3> _4585 = spvUnsafeArray<float, 3>({ _4489.x, _4489.y, _4489.z });
                spvUnsafeArray<float, 3> _4491 = _4585;
                float _4587 = fast::clamp(_1779.detail.w, 0.0, 1.0);
                float3 _7885;
                float3 _7886;
                float3 _7887;
                _7887 = float3(0.0);
                _7886 = float3(0.0);
                _7885 = float3(0.0);
                float3 _4644;
                float3 _4658;
                float3 _4701;
                for (int _7884 = 0; _7884 < 3; _7887 = _4701, _7886 = _4658, _7885 = _4644, _7884++)
                {
                    float2 _4717 = fract(sin(float2(dot(_4490[_7884], float2(127.09999847412109375, 311.70001220703125)), dot(_4490[_7884], float2(269.5, 183.3000030517578125)))) * 43758.546875);
                    float2 _4494 = _4717;
                    float _4601 = (_4494.x * 6.283185482025146484375) * _4587;
                    float _4603 = cos(_4601);
                    float _4605 = sin(_4601);
                    float2x2 _4613 = float2x2(float2(_4603, -_4605), float2(_4605, _4603));
                    float2 _4621 = _3137 * _4613;
                    float2 _4624 = _3141 * _4613;
                    float3 _4630 = float3((_3133 * _4613) + _4717, float(_2957));
                    _4644 = _7885 + (albedo_array.sample(albedo_samp, _4630.xy, uint(rint(_4630.z)), gradient2d(_4621, _4624)).xyz * _4491[_7884]);
                    _4658 = _7886 + (orm_array.sample(orm_samp, _4630.xy, uint(rint(_4630.z)), gradient2d(_4621, _4624)).xyz * _4491[_7884]);
                    float3 _4504 = (normal_array.sample(normal_samp, _4630.xy, uint(rint(_4630.z)), gradient2d(_4621, _4624)).xyz * 2.0) - float3(1.0);
                    _4701 = _7887 + (float3((_4603 * _4504.x) + (_4605 * _4504.y), ((-_4605) * _4504.x) + (_4603 * _4504.y), _4504.z) * _4491[_7884]);
                }
                _4342 = _7887;
                _7892 = _7886;
                _7888 = _7885;
            }
            else
            {
                float3 _4381 = float3(_3133, float(_2957));
                _4342 = (normal_array.sample(normal_samp, _4381.xy, uint(rint(_4381.z)), gradient2d(_3137, _3141)).xyz * 2.0) - float3(1.0);
                _7892 = orm_array.sample(orm_samp, _4381.xy, uint(rint(_4381.z)), gradient2d(_3137, _3141)).xyz;
                _7888 = albedo_array.sample(albedo_samp, _4381.xy, uint(rint(_4381.z)), gradient2d(_3137, _3141)).xyz;
            }
            float3 _4431 = _4342;
            float2 _4433 = _4431.xy * _1779.detail.x;
            _4342.x = _4433.x;
            _4342.y = _4433.y;
            float3 _4445 = _4342;
            float2 _4447 = _4445.xy + float2(_2947.x, dot(_2947, float3(0.0, 0.0, -1.0)));
            _4342.x = _4447.x;
            _4342.y = _4447.y;
            _4342.z *= abs(_2947.y);
            _7901 = _7879 + ((_1779.tints[_2957].xyz * _2884.y) * _7888);
            _7900 = _7878 + (_7892 * _2884.y);
            _7899 = _7877 + (fast::normalize(((float3(1.0, 0.0, 0.0) * _4342.x) + (float3(0.0, 0.0, -1.0) * _4342.y)) + (float3(0.0, 1.0, 0.0) * _4342.z)) * _2884.y);
            break;
        } while(false);
        _7737 = _7900;
        _7903 = _7901;
        _7902 = _7899;
    }
    else
    {
        _7903 = _7835;
        _7902 = _7834;
    }
    float _3159 = fast::clamp(_7737.z, 0.0, 1.0);
    float3 _7904;
    float _7905;
    if (_1779.wet_params.w > 0.5)
    {
        float _3173 = 1.0 - smoothstep(0.0, fast::max(_1779.wet_params.y, 0.001000000047497451305389404296875), in.v_world_pos.y - _1779.wet_params.x);
        _7905 = _7737.y * mix(1.0, _1779.wet_params.z, _3173);
        _7904 = _7903 * mix(1.0, 0.680000007152557373046875, _3173);
    }
    else
    {
        _7905 = _7737.y;
        _7904 = _7903;
    }
    float4 _4983;
    float _3191 = mix(1.0, fast::clamp(_7737.x, 0.0, 1.0), fast::clamp(_1779.detail.y, 0.0, 1.0));
    do
    {
        int _4783 = int(_1779.style_art.x);
        float3 _7906;
        do
        {
            if (_4783 == 9)
            {
                float3 _4999 = cross(_2941, _2944);
                float3 _5029 = _4999 * rsqrt(fast::max(dot(_4999, _4999), 1.000000016862383526387164645044e-16));
                _7906 = select(_5029, -_5029, bool3(dot(_5029, _2947) < 0.0));
                break;
            }
            float3 _5017 = mix(_2947, fast::normalize(_7902), float3((_4783 == 8) ? 0.3400000035762786865234375 : 0.12999999523162841796875));
            _7906 = _5017 * rsqrt(fast::max(dot(_5017, _5017), 1.000000016862383526387164645044e-16));
            break;
        } while(false);
        float3 _4794 = _250.camera_pos.xyz - in.v_world_pos;
        float3 _4805 = select(_4794 * rsqrt(fast::max(dot(_4794, _4794), 1.000000016862383526387164645044e-16)), -_265.forward_falloff.xyz, bool3(_1779.style_art.w > 0.5));
        float _7964;
        if ((_250.flags & 4u) != 0u)
        {
            _7964 = _3191 * mix(1.0, ao_tex.sample(ao_samp, (gl_FragCoord.xy * _250.inv_screen), level(0.0)).w, fast::clamp(_250.ao_strength, 0.0, 1.0));
        }
        else
        {
            _7964 = _3191;
        }
        float _5142 = 6.283185482025146484375 * fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _7958;
        do
        {
            float _5178 = dot(in.v_world_pos - _250.camera_pos.xyz, _265.forward_falloff.xyz);
            if (_5178 >= _265.splits.w)
            {
                _7958 = 1.0;
                break;
            }
            int _5199 = (_5178 > _265.splits.z) ? 3 : ((_5178 > _265.splits.y) ? 2 : int(_5178 > _265.splits.x));
            float4x4 _5150 = transpose(_265.cascade_vp[_5199]);
            float _7926;
            do
            {
                float _5296 = (_5199 < 0) ? _250.shadow_texel_bias.z : _250.shadow_texel_bias.x;
                float _7908;
                if (_5199 < 0)
                {
                    float _5308 = fast::max(_250.lamp_dir_outer[_250.shadow_lamp].w, 0.001000000047497451305389404296875);
                    _7908 = (((fast::max(0.0, (_265.cascade_vp[_5199] * float4(in.v_world_pos, 1.0)).w) * _5296) * 2.0) * sqrt(fast::clamp(1.0 - (_5308 * _5308), 0.0, 1.0))) / _5308;
                }
                else
                {
                    _7908 = _265.world_texel[max(0, _5199)];
                }
                float4 _5355 = _265.cascade_vp[_5199] * float4(in.v_world_pos + (_2947 * ((_7908 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2947, _250.sun_dir_and_intensity.xyz) * dot(_2947, _250.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                float4 _5258 = _5355;
                if (_5258.w <= 0.0)
                {
                    _7926 = 1.0;
                    break;
                }
                float3 _5366 = _5355.xyz / float3(_5258.w);
                float3 _5259 = _5366;
                float2 _5371 = (_5366.xy * float2(0.5, -0.5)) + float2(0.5);
                if (((any(_5371 < float2(0.0)) || any(_5371 > float2(1.0))) || (_5259.z < 0.0)) || (_5259.z > 1.0))
                {
                    _7926 = 1.0;
                    break;
                }
                float4 _5395 = _265.cascade_vp[_5199] * float4(_2941, 0.0);
                float4 _5261 = _5395;
                float4 _5402 = _265.cascade_vp[_5199] * float4(_2944, 0.0);
                float4 _5262 = _5402;
                float3 _5263 = (_5395.xyz - (_5366 * _5261.w)) * float3(0.5, -0.5, 1.0);
                float3 _5264 = (_5402.xyz - (_5366 * _5262.w)) * float3(0.5, -0.5, 1.0);
                float _5429 = (_5263.x * _5264.y) - (_5263.y * _5264.x);
                float2 _5461 = select(fast::clamp(float2((_5263.z * _5264.y) - (_5263.y * _5264.z), (_5263.x * _5264.z) - (_5263.z * _5264.x)) / float2(_5429), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5429) < 9.9999999600419720025001879548654e-13));
                float _5478 = (_5259.z - ((_5199 < 0) ? _250.shadow_texel_bias.w : _250.shadow_texel_bias.y)) - dot(abs(_5461), float2(_5296) * 0.550000011920928955078125);
                float _7915;
                if ((_265.up_pcss.w > 0.0) && (_5199 <= 0))
                {
                    float _7910;
                    float _7911;
                    _7911 = 0.0;
                    _7910 = 0.0;
                    float _8080;
                    float _8081;
                    for (int _7909 = 0; _7909 < 16; _7911 = _8081, _7910 = _8080, _7909++)
                    {
                        float _5607 = (float(_7909) * 2.3999631404876708984375) + _5142;
                        float2 _5496 = (float2(cos(_5607), sin(_5607)) * sqrt((float(_7909) + 0.5) * 0.0625)) * (6.0 * _5296);
                        float2 _5499 = _5371 + _5496;
                        float _7921;
                        do
                        {
                            if (_5199 < 0)
                            {
                                _7921 = spot_depth.sample(spot_samp, _5499, level(0.0)).x;
                                break;
                            }
                            float3 _5642 = float3(_5499, float(_5199));
                            _7921 = sun_depth.sample(sun_samp, _5642.xy, uint(rint(_5642.z)), level(0.0)).x;
                            break;
                        } while(false);
                        if (_7921 < (_5478 + dot(_5461, _5496)))
                        {
                            _8081 = _7911 + ((_5199 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7921 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _250.lamp_pos_radius[min(5u, _250.shadow_lamp)].w)))))) : _7921);
                            _8080 = _7910 + 1.0;
                        }
                        else
                        {
                            _8081 = _7911;
                            _8080 = _7910;
                        }
                    }
                    float _7916;
                    if (_7910 > 0.0)
                    {
                        float _5541 = _7911 / _7910;
                        _7916 = fast::clamp(0.800000011920928955078125 + (((_5199 < 0) ? ((_5258.w - _5541) / fast::max(_5541, 0.1500000059604644775390625)) : ((_5259.z - _5541) / length(_5150[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                    }
                    else
                    {
                        _7916 = 1.7000000476837158203125;
                    }
                    _7915 = _7916;
                }
                else
                {
                    _7915 = 1.7000000476837158203125;
                }
                float _7913;
                _7913 = 0.0;
                float _5591;
                for (int _7912 = 0; _7912 < 16; _7913 = _5591, _7912++)
                {
                    float _5654 = (float(_7912) * 2.3999631404876708984375) + _5142;
                    float2 _5578 = (float2(cos(_5654), sin(_5654)) * sqrt((float(_7912) + 0.5) * 0.0625)) * (_5296 * _7915);
                    float2 _5586 = _5371 + _5578;
                    float _7918;
                    do
                    {
                        if (_5199 < 0)
                        {
                            _7918 = spot_depth.sample(spot_samp, _5586, level(0.0)).x;
                            break;
                        }
                        float3 _5689 = float3(_5586, float(_5199));
                        _7918 = sun_depth.sample(sun_samp, _5689.xy, uint(rint(_5689.z)), level(0.0)).x;
                        break;
                    } while(false);
                    _5591 = _7913 + step(_5478 + dot(_5461, _5578), _7918);
                }
                _7926 = _7913 * 0.0625;
                break;
            } while(false);
            float _5222 = smoothstep(_265.splits[_5199] * 0.89999997615814208984375, _265.splits[_5199], _5178);
            float _7957;
            if (_5222 > 0.0)
            {
                float _7956;
                if (_5199 < 3)
                {
                    int _5230 = _5199 + 1;
                    int _5232 = _5199 + 1;
                    float4x4 _5160 = transpose(_265.cascade_vp[_5232]);
                    float _7945;
                    do
                    {
                        float _5739 = (_5230 < 0) ? _250.shadow_texel_bias.z : _250.shadow_texel_bias.x;
                        float _7927;
                        if (_5230 < 0)
                        {
                            float _5751 = fast::max(_250.lamp_dir_outer[_250.shadow_lamp].w, 0.001000000047497451305389404296875);
                            _7927 = (((fast::max(0.0, (_265.cascade_vp[_5232] * float4(in.v_world_pos, 1.0)).w) * _5739) * 2.0) * sqrt(fast::clamp(1.0 - (_5751 * _5751), 0.0, 1.0))) / _5751;
                        }
                        else
                        {
                            _7927 = _265.world_texel[max(0, _5230)];
                        }
                        float4 _5798 = _265.cascade_vp[_5232] * float4(in.v_world_pos + (_2947 * ((_7927 * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2947, _250.sun_dir_and_intensity.xyz) * dot(_2947, _250.sun_dir_and_intensity.xyz)), 0.0, 1.0)))), 1.0);
                        float4 _5701 = _5798;
                        if (_5701.w <= 0.0)
                        {
                            _7945 = 1.0;
                            break;
                        }
                        float3 _5809 = _5798.xyz / float3(_5701.w);
                        float3 _5702 = _5809;
                        float2 _5814 = (_5809.xy * float2(0.5, -0.5)) + float2(0.5);
                        if (((any(_5814 < float2(0.0)) || any(_5814 > float2(1.0))) || (_5702.z < 0.0)) || (_5702.z > 1.0))
                        {
                            _7945 = 1.0;
                            break;
                        }
                        float4 _5838 = _265.cascade_vp[_5232] * float4(_2941, 0.0);
                        float4 _5704 = _5838;
                        float4 _5845 = _265.cascade_vp[_5232] * float4(_2944, 0.0);
                        float4 _5705 = _5845;
                        float3 _5706 = (_5838.xyz - (_5809 * _5704.w)) * float3(0.5, -0.5, 1.0);
                        float3 _5707 = (_5845.xyz - (_5809 * _5705.w)) * float3(0.5, -0.5, 1.0);
                        float _5872 = (_5706.x * _5707.y) - (_5706.y * _5707.x);
                        float2 _5904 = select(fast::clamp(float2((_5706.z * _5707.y) - (_5706.y * _5707.z), (_5706.x * _5707.z) - (_5706.z * _5707.x)) / float2(_5872), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_5872) < 9.9999999600419720025001879548654e-13));
                        float _5921 = (_5702.z - ((_5230 < 0) ? _250.shadow_texel_bias.w : _250.shadow_texel_bias.y)) - dot(abs(_5904), float2(_5739) * 0.550000011920928955078125);
                        float _7934;
                        if ((_265.up_pcss.w > 0.0) && (_5230 <= 0))
                        {
                            float _7929;
                            float _7930;
                            _7930 = 0.0;
                            _7929 = 0.0;
                            float _8085;
                            float _8086;
                            for (int _7928 = 0; _7928 < 16; _7930 = _8086, _7929 = _8085, _7928++)
                            {
                                float _6050 = (float(_7928) * 2.3999631404876708984375) + _5142;
                                float2 _5939 = (float2(cos(_6050), sin(_6050)) * sqrt((float(_7928) + 0.5) * 0.0625)) * (6.0 * _5739);
                                float2 _5942 = _5814 + _5939;
                                float _7940;
                                do
                                {
                                    if (_5230 < 0)
                                    {
                                        _7940 = spot_depth.sample(spot_samp, _5942, level(0.0)).x;
                                        break;
                                    }
                                    float3 _6085 = float3(_5942, float(_5230));
                                    _7940 = sun_depth.sample(sun_samp, _6085.xy, uint(rint(_6085.z)), level(0.0)).x;
                                    break;
                                } while(false);
                                if (_7940 < (_5921 + dot(_5904, _5939)))
                                {
                                    _8086 = _7930 + ((_5230 < 0) ? (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_7940 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _250.lamp_pos_radius[min(5u, _250.shadow_lamp)].w)))))) : _7940);
                                    _8085 = _7929 + 1.0;
                                }
                                else
                                {
                                    _8086 = _7930;
                                    _8085 = _7929;
                                }
                            }
                            float _7935;
                            if (_7929 > 0.0)
                            {
                                float _5984 = _7930 / _7929;
                                _7935 = fast::clamp(0.800000011920928955078125 + (((_5230 < 0) ? ((_5701.w - _5984) / fast::max(_5984, 0.1500000059604644775390625)) : ((_5702.z - _5984) / length(_5160[2].xyz))) * 5.0), 0.800000011920928955078125, 8.0);
                            }
                            else
                            {
                                _7935 = 1.7000000476837158203125;
                            }
                            _7934 = _7935;
                        }
                        else
                        {
                            _7934 = 1.7000000476837158203125;
                        }
                        float _7932;
                        _7932 = 0.0;
                        float _6034;
                        for (int _7931 = 0; _7931 < 16; _7932 = _6034, _7931++)
                        {
                            float _6097 = (float(_7931) * 2.3999631404876708984375) + _5142;
                            float2 _6021 = (float2(cos(_6097), sin(_6097)) * sqrt((float(_7931) + 0.5) * 0.0625)) * (_5739 * _7934);
                            float2 _6029 = _5814 + _6021;
                            float _7937;
                            do
                            {
                                if (_5230 < 0)
                                {
                                    _7937 = spot_depth.sample(spot_samp, _6029, level(0.0)).x;
                                    break;
                                }
                                float3 _6132 = float3(_6029, float(_5230));
                                _7937 = sun_depth.sample(sun_samp, _6132.xy, uint(rint(_6132.z)), level(0.0)).x;
                                break;
                            } while(false);
                            _6034 = _7932 + step(_5921 + dot(_5904, _6021), _7937);
                        }
                        _7945 = _7932 * 0.0625;
                        break;
                    } while(false);
                    _7956 = _7945;
                }
                else
                {
                    _7956 = 1.0;
                }
                _7957 = mix(_7926, _7956, _5222);
            }
            else
            {
                _7957 = _7926;
            }
            _7958 = _7957;
            break;
        } while(false);
        float _4858 = ((_250.flags & 2u) != 0u) ? _7958 : 1.0;
        float _7988;
        if ((_250.flags & 32u) != 0u)
        {
            _7988 = _4858 * contact_tex.sample(contact_samp, (gl_FragCoord.xy * _250.inv_screen), level(0.0)).x;
        }
        else
        {
            _7988 = _4858;
        }
        float3 _7993;
        if ((_250.flags & 8u) != 0u)
        {
            float3 _7994;
            _7994 = float3(0.0);
            float3 _4917;
            for (uint _7959 = 0u; _7959 < min(6u, _250.lamp_count); _7994 = _4917, _7959++)
            {
                float3 _6160 = _250.lamp_pos_radius[_7959].xyz - in.v_world_pos;
                float _6164 = fast::max(dot(_6160, _6160), 9.9999999747524270787835121154785e-07);
                float3 _6168 = _6160 * rsqrt(_6164);
                float _6177 = _6164 / fast::max(_250.lamp_pos_radius[_7959].w * _250.lamp_pos_radius[_7959].w, 9.9999999747524270787835121154785e-07);
                float _6182 = fast::clamp(1.0 - (_6177 * _6177), 0.0, 1.0);
                float _6188 = (_6182 * _6182) / fast::max(_6164, 0.00999999977648258209228515625);
                float _8028;
                if (_250.lamp_inner_spot[_7959].y > 0.5)
                {
                    float _6214 = _6188 * smoothstep(_250.lamp_dir_outer[_7959].w, fast::max(_250.lamp_dir_outer[_7959].w + 9.9999997473787516355514526367188e-06, _250.lamp_inner_spot[_7959].x), dot(-_6168, _250.lamp_dir_outer[_7959].xyz));
                    float _8029;
                    if (_7959 == _250.shadow_lamp)
                    {
                        float _8018;
                        do
                        {
                            float _6291 = fast::max(_250.lamp_dir_outer[_250.shadow_lamp].w, 0.001000000047497451305389404296875);
                            float4 _6338 = _250.spot_light_vp * float4(in.v_world_pos + (_2947 * ((((((fast::max(0.0, (_250.spot_light_vp * float4(in.v_world_pos, 1.0)).w) * _250.shadow_texel_bias.z) * 2.0) * sqrt(fast::clamp(1.0 - (_6291 * _6291), 0.0, 1.0))) / _6291) * 0.800000011920928955078125) * sqrt(fast::clamp(1.0 - (dot(_2947, _6168) * dot(_2947, _6168)), 0.0, 1.0)))), 1.0);
                            float4 _6241 = _6338;
                            if (_6241.w <= 0.0)
                            {
                                _8018 = 1.0;
                                break;
                            }
                            float3 _6349 = _6338.xyz / float3(_6241.w);
                            float3 _6242 = _6349;
                            float2 _6354 = (_6349.xy * float2(0.5, -0.5)) + float2(0.5);
                            if (((any(_6354 < float2(0.0)) || any(_6354 > float2(1.0))) || (_6242.z < 0.0)) || (_6242.z > 1.0))
                            {
                                _8018 = 1.0;
                                break;
                            }
                            float4 _6378 = _250.spot_light_vp * float4(_2941, 0.0);
                            float4 _6244 = _6378;
                            float4 _6385 = _250.spot_light_vp * float4(_2944, 0.0);
                            float4 _6245 = _6385;
                            float3 _6246 = (_6378.xyz - (_6349 * _6244.w)) * float3(0.5, -0.5, 1.0);
                            float3 _6247 = (_6385.xyz - (_6349 * _6245.w)) * float3(0.5, -0.5, 1.0);
                            float _6412 = (_6246.x * _6247.y) - (_6246.y * _6247.x);
                            float2 _6444 = select(fast::clamp(float2((_6246.z * _6247.y) - (_6246.y * _6247.z), (_6246.x * _6247.z) - (_6246.z * _6247.x)) / float2(_6412), float2(-4.0), float2(4.0)), float2(0.0), bool2(abs(_6412) < 9.9999999600419720025001879548654e-13));
                            float _6461 = (_6242.z - _250.shadow_texel_bias.w) - dot(abs(_6444), float2(_250.shadow_texel_bias.z) * 0.550000011920928955078125);
                            float _8007;
                            if (_265.up_pcss.w > 0.0)
                            {
                                float _8002;
                                float _8003;
                                _8003 = 0.0;
                                _8002 = 0.0;
                                float _8112;
                                float _8113;
                                for (int _8001 = 0; _8001 < 16; _8003 = _8113, _8002 = _8112, _8001++)
                                {
                                    float _6615;
                                    float _6590 = (float(_8001) * 2.3999631404876708984375) + _5142;
                                    float2 _6479 = (float2(cos(_6590), sin(_6590)) * sqrt((float(_8001) + 0.5) * 0.0625)) * (6.0 * _250.shadow_texel_bias.z);
                                    do
                                    {
                                        _6615 = spot_depth.sample(spot_samp, (_6354 + _6479), level(0.0)).x;
                                        break;
                                    } while(false);
                                    if (_6615 < (_6461 + dot(_6444, _6479)))
                                    {
                                        _8113 = _8003 + (0.1500000059604644775390625 / fast::max(9.9999999747524270787835121154785e-07, 1.0 - (_6615 * (1.0 - (0.1500000059604644775390625 / fast::max(0.1500000059604644775390625, _250.lamp_pos_radius[min(5u, _250.shadow_lamp)].w))))));
                                        _8112 = _8002 + 1.0;
                                    }
                                    else
                                    {
                                        _8113 = _8003;
                                        _8112 = _8002;
                                    }
                                }
                                float _8008;
                                if (_8002 > 0.0)
                                {
                                    float _6524 = _8003 / _8002;
                                    _8008 = fast::clamp(0.800000011920928955078125 + (((_6241.w - _6524) / fast::max(_6524, 0.1500000059604644775390625)) * 5.0), 0.800000011920928955078125, 8.0);
                                }
                                else
                                {
                                    _8008 = 1.7000000476837158203125;
                                }
                                _8007 = _8008;
                            }
                            else
                            {
                                _8007 = 1.7000000476837158203125;
                            }
                            float _8005;
                            _8005 = 0.0;
                            float _6574;
                            for (int _8004 = 0; _8004 < 16; _8005 = _6574, _8004++)
                            {
                                float _6662;
                                float _6637 = (float(_8004) * 2.3999631404876708984375) + _5142;
                                float2 _6561 = (float2(cos(_6637), sin(_6637)) * sqrt((float(_8004) + 0.5) * 0.0625)) * (_250.shadow_texel_bias.z * _8007);
                                do
                                {
                                    _6662 = spot_depth.sample(spot_samp, (_6354 + _6561), level(0.0)).x;
                                    break;
                                } while(false);
                                _6574 = _8005 + step(_6461 + dot(_6444, _6561), _6662);
                            }
                            _8018 = _8005 * 0.0625;
                            break;
                        } while(false);
                        _8029 = _6214 * _8018;
                    }
                    else
                    {
                        _8029 = _6214;
                    }
                    _8028 = _8029;
                }
                else
                {
                    _8028 = _6188;
                }
                _4917 = _7994 + (((_250.lamp_color_intensity[_7959].xyz * _250.lamp_color_intensity[_7959].w) * _8028) * fast::clamp(0.1500000059604644775390625 + dot(_7906, _6168), 0.0, 1.0));
            }
            _7993 = _7994;
        }
        else
        {
            _7993 = float3(0.0);
        }
        float3 _4926 = reflect(-_4805, _7906);
        float3 _4755 = _7906;
        float3 _4757 = _4926;
        float3 _7990;
        float3 _7991;
        if ((_250.flags & 16u) != 0u)
        {
            float3 _4758 = _7906;
            float3 _6793 = ((((_250.sh[0].xyz * 0.2820949852466583251953125) + ((((_250.sh[1].xyz * _4758.y) + (_250.sh[2].xyz * _4758.z)) + (_250.sh[3].xyz * _4758.x)) * 0.48860299587249755859375)) + (((((_250.sh[4].xyz * _4758.x) * _4758.y) + ((_250.sh[5].xyz * _4758.y) * _4758.z)) + ((_250.sh[7].xyz * _4758.x) * _4758.z)) * 1.09254801273345947265625)) + ((_250.sh[6].xyz * 0.3153919875621795654296875) * (((3.0 * _4758.z) * _4758.z) - 1.0))) + ((_250.sh[8].xyz * 0.546274006366729736328125) * ((_4758.x * _4758.x) - (_4758.y * _4758.y)));
            _7991 = env_tex.sample(env_samp, _4926, level(_7905 * _250.max_lod)).xyz * _250.ibl_strength;
            _7990 = (fast::max(float3(0.0), _6793) * _250.ibl_strength) * float3(0.3183098733425140380859375);
        }
        else
        {
            _7991 = mix(_250.hemi_ground.xyz, _250.hemi_sky.xyz, float3((_4757.y * 0.5) + 0.5));
            _7990 = mix(_250.hemi_ground.xyz, _250.hemi_sky.xyz, float3((_4755.y * 0.5) + 0.5));
        }
        float4 _4760 = _1779.style_art;
        float3 _4762 = _7906;
        float4 _4772 = float4(1.0, 0.5, 1.0, 0.0);
        int _6861 = int(_4760.x);
        float _6867 = fast::max(0.0, _250.sun_dir_and_intensity.w);
        float3 _6878 = mix(float3(1.0), _250.sun_color.xyz, float3(0.670000016689300537109375)) * ((1.35000002384185791015625 * _6867) / (_6867 + 1.35000002384185791015625));
        float _6881 = dot(_7906, _250.sun_dir_and_intensity.xyz);
        float _6885 = fast::clamp(dot(_7906, _4805), 0.0, 1.0);
        float3 _6889 = _250.sun_dir_and_intensity.xyz + _4805;
        float _6892 = fast::clamp(dot(_7906, _6889 * rsqrt(fast::max(dot(_6889, _6889), 1.000000016862383526387164645044e-16))), 0.0, 1.0);
        float _6897 = fast::clamp(0.5 + (0.5 * _4762.y), 0.0, 1.0);
        float3 _6901 = fast::min(_7990, float3(1.2000000476837158203125)) * _7904;
        float3 _6903 = fast::max(float3(0.0), _7904);
        float3 _6805 = _6903;
        float3 _6908 = mix(float3(0.63999998569488525390625, 0.810000002384185791015625, 1.0), float3(1.0, 0.86000001430511474609375, 0.560000002384185791015625), float3(fast::clamp(_6881 + 0.119999997317790985107421875, 0.0, 1.0)));
        float3 _7995;
        if (_6861 == 1)
        {
            float _6918 = (_4772.y - 0.5) * 1.25;
            float _6926 = smoothstep(_6918 + 0.096999995410442352294921875, _6918 + 0.16299998760223388671875, _6881) * smoothstep(0.329999983310699462890625, 0.689999997615814208984375, _7988);
            float _6957 = mix(0.986999988555908203125, 0.89999997615814208984375, _7905);
            _7995 = mix(((((mix((_6903 * float3(0.4000000059604644775390625, 0.36000001430511474609375, 0.569999992847442626953125)) + float3(0.01400000043213367462158203125, 0.01400000043213367462158203125, 0.03599999845027923583984375), _6903 * (float3(0.2800000011920928955078125, 0.2599999904632568359375, 0.310000002384185791015625) + _6878), float3(_6926)) + (_6901 * 0.119999997317790985107421875)) * mix(0.4600000083446502685546875, 1.0, _7964)) + ((float3(1.0, 0.319999992847442626953125, 0.1599999964237213134765625) * _6903) * ((0.300000011920928955078125 * _6926) * (1.0 - _6926)))) + (((((_6878 * (smoothstep(_6957 - 0.006000000052154064178466796875, _6957 + 0.006000000052154064178466796875, _6892) * (1.0 - (_7905 * 0.87999999523162841796875)))) * _4772.x) * (0.23999999463558197021484375 + (0.64999997615814208984375 * _3159))) + (((_6908 * smoothstep(0.624000012874603271484375, 0.696000039577484130859375, 1.0 - _6885)) * (0.23999999463558197021484375 + (0.1599999964237213134765625 * _6897))) * _4772.z)) * _6926)) + ((fast::min(_7991, float3(1.39999997615814208984375)) * (_3159 * 0.3400000035762786865234375)) * (float3(0.180000007152557373046875) + _6903)), float3(0.010999999940395355224609375, 0.006000000052154064178466796875, 0.02199999988079071044921875), float3(_4772.w));
        }
        else
        {
            float3 _7996;
            if (_6861 == 2)
            {
                float _7018 = ((_6881 * 0.5) + 0.5) * (0.439999997615814208984375 + (0.560000002384185791015625 * _7988));
                float _7287 = smoothstep(0.70500004291534423828125, 0.75499999523162841796875, _7018);
                _7996 = ((((_6903 * (float3(0.37000000476837158203125, 0.319999992847442626953125, 0.449999988079071044921875) + (_6878 * ((float3(0.4099999964237213134765625, 0.4799999892711639404296875, 0.4099999964237213134765625) * smoothstep(0.394999980926513671875, 0.444999992847442626953125, _7018)) + (float3(0.61000001430511474609375, 0.540000021457672119140625, 0.4000000059604644775390625) * _7287))))) + (_6901 * 0.119999997317790985107421875)) * (0.519999980926513671875 + (0.4799999892711639404296875 * _7964))) + float3(0.01600000075995922088623046875, 0.00999999977648258209228515625, 0.02300000004470348358154296875)) + (_6908 * (((_7287 * step(0.9700000286102294921875, _6892)) * (0.20999999344348907470703125 + (0.2599999904632568359375 * _3159))) * (1.0 - _7905)));
            }
            else
            {
                float3 _7997;
                if (_6861 == 3)
                {
                    _7997 = (mix((_6903 * float3(0.4900000095367431640625, 0.4900000095367431640625, 0.769999980926513671875)) + float3(0.0500000007450580596923828125, 0.0529999993741512298583984375, 0.112999998033046722412109375), (_6903 * (float3(0.4000000059604644775390625) + (_6878 * 0.980000019073486328125))) + float3(0.075999997556209564208984375, 0.067639999091625213623046875, 0.05471999943256378173828125), float3(smoothstep(0.097999997437000274658203125, 0.1419999897480010986328125, _6881) * smoothstep(0.430000007152557373046875, 0.670000016689300537109375, _7988))) * (0.839999973773956298828125 + (0.1599999964237213134765625 * _7964))) + (_6901 * 0.0500000007450580596923828125);
                }
                else
                {
                    float3 _7998;
                    if (_6861 == 8)
                    {
                        float3 _6848 = _250.sun_dir_and_intensity.xyz;
                        float3 _7327 = cross(select(float3(1.0, 0.0, 0.0), float3(0.0, 1.0, 0.0), bool3(abs(_6848.y) < 0.980000019073486328125)), _250.sun_dir_and_intensity.xyz);
                        float3 _7367 = _7327 * rsqrt(fast::max(dot(_7327, _7327), 1.000000016862383526387164645044e-16));
                        float2 _7337 = float2(dot(in.v_world_pos, _7367), dot(in.v_world_pos, cross(_250.sun_dir_and_intensity.xyz, _7367)));
                        float2 _7339 = float2(0.086000002920627593994140625, 0.032999999821186065673828125) * _4760.y;
                        float2 _7343 = (_7337 * 1.08000004291534423828125) + _7339;
                        float2 _7377 = floor(_7343);
                        float2 _7379 = fract(_7343);
                        float2 _7369 = (_7379 * _7379) * (float2(3.0) - (_7379 * 2.0));
                        float3 _7415 = fract(_7377.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7409 = _7415 + float3(dot(_7415, _7415.yzx + float3(33.3300018310546875)));
                        float3 _7440 = fract((_7377 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7434 = _7440 + float3(dot(_7440, _7440.yzx + float3(33.3300018310546875)));
                        float3 _7465 = fract((_7377 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7459 = _7465 + float3(dot(_7465, _7465.yzx + float3(33.3300018310546875)));
                        float3 _7490 = fract((_7377 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7484 = _7490 + float3(dot(_7490, _7490.yzx + float3(33.3300018310546875)));
                        float2 _7349 = (_7337 * 3.2000000476837158203125) - (_7339 * 1.39999997615814208984375);
                        float2 _7518 = floor(_7349);
                        float2 _7520 = fract(_7349);
                        float2 _7510 = (_7520 * _7520) * (float2(3.0) - (_7520 * 2.0));
                        float3 _7556 = fract(_7518.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7550 = _7556 + float3(dot(_7556, _7556.yzx + float3(33.3300018310546875)));
                        float3 _7581 = fract((_7518 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7575 = _7581 + float3(dot(_7581, _7581.yzx + float3(33.3300018310546875)));
                        float3 _7606 = fract((_7518 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7600 = _7606 + float3(dot(_7606, _7606.yzx + float3(33.3300018310546875)));
                        float3 _7631 = fract((_7518 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
                        float3 _7625 = _7631 + float3(dot(_7631, _7631.yzx + float3(33.3300018310546875)));
                        float _7356 = smoothstep(0.2599999904632568359375, 0.62000000476837158203125, (0.680000007152557373046875 * mix(mix(fract((_7409.x + _7409.y) * _7409.z), fract((_7434.x + _7434.y) * _7434.z), _7369.x), mix(fract((_7459.x + _7459.y) * _7459.z), fract((_7484.x + _7484.y) * _7484.z), _7369.x), _7369.y)) + (0.319999992847442626953125 * mix(mix(fract((_7550.x + _7550.y) * _7550.z), fract((_7575.x + _7575.y) * _7575.z), _7510.x), mix(fract((_7600.x + _7600.y) * _7600.z), fract((_7625.x + _7625.y) * _7625.z), _7510.x), _7510.y)));
                        float3 _6851 = (powr(_6903, float3(0.86000001430511474609375)) * 0.949999988079071044921875) + float3(0.02500000037252902984619140625, 0.01600000075995922088623046875, 0.02199999988079071044921875);
                        _6851.z += (0.20999999344348907470703125 * fast::max(0.0, _6805.y - fast::max(_6805.x, _6805.z)));
                        _7998 = ((((_6851 * (mix(float3(0.3400000035762786865234375, 0.2199999988079071044921875, 0.319999992847442626953125), float3(0.37999999523162841796875, 0.550000011920928955078125, 0.61000001430511474609375), float3(_6897)) + (((_6878 * (0.14000000059604644775390625 + (1.41999995708465576171875 * fast::clamp((_6881 + 0.23000000417232513427734375) * 0.813008129596710205078125, 0.0, 1.0)))) * ((_4760.z > 0.5) ? (0.7400000095367431640625 + (0.2599999904632568359375 * _7356)) : 1.0)) * _7988))) + (_6901 * 0.1599999964237213134765625)) * mix(float3(0.3499999940395355224609375, 0.2800000011920928955078125, 0.449999988079071044921875), float3(1.0), float3(_7964 * _7964))) + (_6878 * ((powr(_6892, 26.0) * (0.054999999701976776123046875 + (0.100000001490116119384765625 * _3159))) * _7988))) + ((((_6908 * 0.0900000035762786865234375) * powr(1.0 - _6885, 3.0)) * _6897) * _7964);
                    }
                    else
                    {
                        _7998 = (((_6903 * (mix(float3(0.046999998390674591064453125, 0.05099999904632568359375, 0.092000000178813934326171875), float3(0.093000002205371856689453125, 0.20999999344348907470703125, 0.2599999904632568359375), float3(_6897)) + ((_6878 * (fast::clamp(_6881, 0.0, 1.0) * _7988)) * float3(0.949999988079071044921875, 0.730000019073486328125, 0.61000001430511474609375)))) + (_6901 * 0.119999997317790985107421875)) * _7964) + (((fast::min(_7991, float3(1.0)) * _3159) * _6903) * 0.319999992847442626953125);
                    }
                    _7997 = _7998;
                }
                _7996 = _7997;
            }
            _7995 = _7996;
        }
        float3 _7218 = fast::max(float3(0.0), _7995 + (((float3(0.0599999986588954925537109375) + _6903) * _7993) * 0.319999992847442626953125));
        float3 _4775 = _4794;
        float3 _7999;
        if (((_250.flags & 1u) != 0u) && (_250.fog_color_density.w > 0.0))
        {
            float _7668 = fast::max(_265.forward_falloff.w, 0.0);
            float _7674 = fast::clamp((-_4775.y) * _7668, -40.0, 40.0);
            _7999 = mix((_250.fog_color_density.xyz + (((_250.sun_color.xyz * _250.sun_dir_and_intensity.w) * 0.119999997317790985107421875) * powr(fast::clamp(dot(-_4805, _250.sun_dir_and_intensity.xyz), 0.0, 1.0), 8.0))) * 1.0, _7218, float3(exp(((-(_250.fog_color_density.w * exp(fast::clamp((_265.right_base.w - _250.camera_pos.y) * _7668, -40.0, 40.0)))) * length(_4794)) * ((abs(_7674) < 0.001000000047497451305389404296875) ? (1.0 - (_7674 * 0.5)) : ((1.0 - exp(-_7674)) / _7674)))));
        }
        else
        {
            _7999 = _7218;
        }
        _4983 = float4(_7999, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _4983;
    return out;
}
