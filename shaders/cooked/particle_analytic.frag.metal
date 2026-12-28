#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 local [[user(locn0)]];
    float4 color [[user(locn1)]];
    float4 params [[user(locn2)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]])
{
    fs_main_out out = {};
    float _389;
    float3 _391;
    if (in.params.y < 0.5)
    {
        float _258 = abs(in.local.x);
        float _261 = abs(in.local.y);
        _391 = in.color.xyz;
        _389 = fast::clamp(fast::max((fast::max(0.0, 1.0 - ((_258 * 3.5) + (_261 * 0.89999997615814208984375))) + fast::max(0.0, 1.0 - ((_261 * 3.5) + (_258 * 0.89999997615814208984375)))) * 0.85000002384185791015625, exp((-7.0) * dot(in.local, in.local))), 0.0, 1.0) * (1.0 - smoothstep(0.85000002384185791015625, 1.0, length(in.local)));
    }
    else
    {
        float _390;
        float3 _392;
        if (in.params.y < 1.5)
        {
            float _311 = length(float2((in.local.x * 1.14999997615814208984375) / fast::max(0.64999997615814208984375 + (0.3499999940395355224609375 * ((in.local.y * 0.5) + 0.5)), 0.20000000298023223876953125), in.local.y));
            float _314 = fast::max(fwidth(_311), 0.0199999995529651641845703125);
            _392 = in.color.xyz * (0.87999999523162841796875 + (0.1599999964237213134765625 * ((in.local.y * 0.5) + 0.5)));
            _390 = 1.0 - smoothstep(0.7200000286102294921875 - _314, 0.7200000286102294921875 + _314, _311);
        }
        else
        {
            float _333 = abs(in.local.x);
            float _336 = abs(in.local.y);
            float _346 = _336 - (fast::max(0.0, 1.0 - ((_333 * _333) * 1.14999997615814208984375)) * 0.680000007152557373046875);
            float _349 = fast::max(fwidth(_346), 0.0199999995529651641845703125);
            _392 = in.color.xyz * (0.89999997615814208984375 + (0.180000007152557373046875 * (1.0 - smoothstep(0.0, 0.119999997317790985107421875, _336))));
            _390 = (1.0 - smoothstep(-_349, _349, _346)) * (1.0 - smoothstep(0.949999988079071044921875 - _349, 0.949999988079071044921875 + _349, _333));
        }
        _391 = _392;
        _389 = _390;
    }
    float _378 = fast::clamp(in.color.w * _389, 0.0, 1.0);
    out._entryPointOutput = float4((_391 * in.params.x) * _378, _378);
    return out;
}
