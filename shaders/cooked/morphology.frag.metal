#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct MorphUniform
{
    float4 axis;
    float4 pixel;
    float4x4 inverse_projection;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant MorphUniform& _86 [[buffer(0)]], texture2d<float> image [[texture(0)]], texture2d<float> depths [[texture(1)]], sampler image_sampler [[sampler(0)]], sampler nearest_sampler [[sampler(1)]])
{
    fs_main_out out = {};
    float3 _634 = image.sample(image_sampler, in.uv, level(0.0)).xyz;
    float3 _1015;
    if (_86.axis.z > 0.0)
    {
        float _640 = dot(image.sample(image_sampler, in.uv, level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
        float2 _1005;
        if (abs(dot(image.sample(image_sampler, (in.uv - _86.axis.xy), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - _640) > abs(dot(image.sample(image_sampler, (in.uv + _86.axis.xy), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - _640))
        {
            _1005 = -_86.axis.xy;
        }
        else
        {
            _1005 = _86.axis.xy;
        }
        float _525 = dot(image.sample(image_sampler, (in.uv + _1005), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - _640;
        float3 _1016;
        if (abs(_525) > 0.0500000007450580596923828125)
        {
            float2 _540 = select(float2(0.0, _86.pixel.y), float2(_86.pixel.x, 0.0), bool2(_86.axis.x == 0.0));
            float2 _479 = float2(0.0);
            for (int _1006 = 0; _1006 < 2; _1006++)
            {
                for (int _1026 = 1; _1026 <= 6; _1026++)
                {
                    float2 _561 = in.uv + ((_540 * float((_1006 * 2) - 1)) * float(_1026));
                    if (((dot(image.sample(image_sampler, (_561 + _1005), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - dot(image.sample(image_sampler, _561, level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875))) / _525) < 0.5)
                    {
                        break;
                    }
                    _479[_1006] += 1.0;
                }
            }
            _1016 = mix(_634, image.sample(image_sampler, (in.uv + _1005), level(0.0)).xyz, float3((0.4199999868869781494140625 * (1.0 - (fast::min(_479.x, _479.y) * 0.16666667163372039794921875))) / (1.0 + fast::min(_479.x, _479.y))));
        }
        else
        {
            _1016 = _634;
        }
        _1015 = _1016;
    }
    else
    {
        _1015 = _634;
    }
    float3 _1017;
    if (_86.axis.w > 0.0)
    {
        float4 _1011;
        float4 _1012;
        float _1013;
        _1013 = 1.0;
        _1012 = float4(0.0);
        _1011 = float4(0.0);
        float4 _1023;
        float4 _1025;
        float _1033;
        for (int _1010 = -1; _1010 <= 1; _1013 = _1033, _1012 = _1025, _1011 = _1023, _1010++)
        {
            _1025 = _1012;
            _1023 = _1011;
            _1033 = _1013;
            float4 _784;
            float4 _795;
            float _1034;
            for (int _1018 = -1; _1018 <= 1; _1025 = _795, _1023 = _784, _1018++, _1033 = _1034)
            {
                float2 _842 = fast::clamp(in.uv + (float2(float(_1018), float(_1010)) * _86.pixel.xy), _86.pixel.xy * 0.5, float2(1.0) - (_86.pixel.xy * 0.5));
                float2 _823 = _86.pixel.xy * sign((float2(1.0) - _86.pixel.xy) - _842);
                float4 _916 = _86.inverse_projection * float4((_842 * float2(2.0, -2.0)) + float2(-1.0, 1.0), depths.sample(nearest_sampler, _842, level(0.0)).x, 1.0);
                float4 _898 = _916;
                float3 _923 = _916.xyz / float3(fast::max(_898.w, 1.0000000116860974230803549289703e-07));
                float3 _824 = _923;
                float2 _861 = _842 + float2(_823.x, 0.0);
                float4 _943 = _86.inverse_projection * float4((_861 * float2(2.0, -2.0)) + float2(-1.0, 1.0), depths.sample(nearest_sampler, _861, level(0.0)).x, 1.0);
                float4 _925 = _943;
                float2 _869 = _842 + float2(0.0, _823.y);
                float4 _970 = _86.inverse_projection * float4((_869 * float2(2.0, -2.0)) + float2(-1.0, 1.0), depths.sample(nearest_sampler, _869, level(0.0)).x, 1.0);
                float4 _952 = _970;
                float3 _880 = cross((_943.xyz / float3(fast::max(_925.w, 1.0000000116860974230803549289703e-07))) - _923, (_970.xyz / float3(fast::max(_952.w, 1.0000000116860974230803549289703e-07))) - _923) * sign(_823.x * _823.y);
                float4 _896 = float4(_880 * rsqrt(fast::max(dot(_880, _880), 1.0000000458137049657431332655433e-18)), log2(fast::max(-_824.z, 9.9999997473787516355514526367188e-06)));
                if ((_1018 == 0) && (_1010 == 0))
                {
                    float4 _997 = _86.inverse_projection * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), depths.sample(nearest_sampler, in.uv, level(0.0)).x, 1.0);
                    float4 _979 = _997;
                    _1034 = abs(dot(_896.xyz, fast::normalize(_997.xyz / float3(fast::max(_979.w, 1.0000000116860974230803549289703e-07)))));
                }
                else
                {
                    _1034 = _1033;
                }
                _784 = _1023 + ((_896 * float(_1018)) * float(2 - abs(_1010)));
                _795 = _1025 + ((_896 * float(_1010)) * float(2 - abs(_1018)));
            }
        }
        float4 _811 = sqrt((_1011 * _1011) + (_1012 * _1012));
        float4 _735 = _811;
        _1017 = _1015 * (1.0 - (0.85000002384185791015625 * fast::max(smoothstep(0.3499999940395355224609375, 1.10000002384185791015625, _735.w * fast::max(0.039999999105930328369140625, _1013)), smoothstep(2.0, 4.0, length(_811.xyz)))));
    }
    else
    {
        _1017 = _1015;
    }
    out._entryPointOutput = float4(_1017, 1.0);
    return out;
}
