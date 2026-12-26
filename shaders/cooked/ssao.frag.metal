#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SsaoUniform
{
    float4x4 proj;
    float4x4 inv_proj;
    float4 screen_size_inv;
    float radius;
    float bias0;
    float strength;
    uint sample_count;
};

struct fs_main_out
{
    float _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SsaoUniform& _40 [[buffer(0)]], texture2d<float> depth_tex [[texture(0)]], sampler depth_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float _599;
    do
    {
        float4 _367 = depth_tex.sample(depth_samp, in.uv, level(0.0));
        float _368 = _367.x;
        float4 _568 = _40.inv_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _368, 1.0);
        float4 _556 = _568;
        float3 _575 = _568.xyz / float3(fast::max(_556.w, 1.0000000116860974230803549289703e-07));
        float3 _338 = _575;
        float3 _373 = dfdx(_575);
        float3 _375 = dfdy(_575);
        float3 _376 = cross(_373, _375);
        float3 _341 = _376;
        if ((((_368 >= 1.0) || (dot(_376, _376) < 9.9999996826552253889678874634872e-21)) || (_40.radius <= 0.0)) || (_40.sample_count == 0u))
        {
            _599 = 1.0;
            break;
        }
        float3 _394 = _341;
        float3 _395 = fast::normalize(_394);
        _341 = _395;
        if (dot(_395, _575) > 0.0)
        {
            _341 = -_341;
        }
        float3 _413 = fast::normalize(cross(select(float3(0.0, 1.0, 0.0), float3(0.0, 0.0, 1.0), bool3(abs(_341.z) < 0.9900000095367431640625)), _341));
        float3 _416 = cross(_341, _413);
        float _428 = fract(52.98291778564453125 * fract(dot(floor((in.uv * _40.screen_size_inv.xy) * 0.5), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        uint _431 = min(_40.sample_count, 12u);
        float _597;
        _597 = 0.0;
        float _600;
        for (uint _596 = 0u; _596 < _431; _597 = _600, _596++)
        {
            float _443 = (float(_596) + 0.5) / float(_431);
            float _449 = (_428 * 6.283185482025146484375) + (float(_596) * 2.3999631404876708984375);
            float3 _478 = _575 + (((_341 * sqrt(1.0 - _443)) + (((_413 * cos(_449)) + (_416 * sin(_449))) * sqrt(_443))) * (_40.radius * mix(0.100000001490116119384765625, 1.0, _443 * _443)));
            float3 _353 = _478;
            float4 _486 = _40.proj * float4(_478, 1.0);
            float4 _354 = _486;
            if (_354.w <= 0.0)
            {
                _600 = _597;
                continue;
            }
            float2 _500 = ((_486.xy / float2(_354.w)) * float2(0.5, -0.5)) + float2(0.5);
            if (any(_500 < float2(0.0)) || any(_500 > float2(1.0)))
            {
                _600 = _597;
                continue;
            }
            float4 _588 = _40.inv_proj * float4((_500 * float2(2.0, -2.0)) + float2(-1.0, 1.0), depth_tex.sample(depth_samp, _500, level(0.0)).x, 1.0);
            float4 _576 = _588;
            float3 _595 = _588.xyz / float3(fast::max(_576.w, 1.0000000116860974230803549289703e-07));
            float _518 = _595.z;
            _600 = _597 + ((1.0 - smoothstep(0.0, _40.radius, abs(_338.z - _518))) * step(abs(_518) + _40.bias0, abs(_353.z)));
        }
        _599 = fast::clamp(1.0 - ((_40.strength * _597) / float(_431)), 0.0, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _599;
    return out;
}
