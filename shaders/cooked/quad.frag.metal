#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct OutputTransfer
{
    float4 encode_srgb;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 v_uv [[user(locn0)]];
    float3 v_tint [[user(locn1)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant OutputTransfer& _85 [[buffer(0)]], texture2d<float> tex [[texture(0)]], sampler samp [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _140 = tex.sample(samp, in.v_uv);
    float4 _130 = _140;
    float3 _145 = _140.xyz * in.v_tint;
    float3 _196;
    do
    {
        if (_85.encode_srgb.x < 0.5)
        {
            _196 = _145;
            break;
        }
        float3 _170 = fast::clamp(_145, float3(0.0), float3(1.0));
        _196 = mix(_170 * 12.9200000762939453125, (powr(_170, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _170));
        break;
    } while(false);
    out._entryPointOutput = float4(_196, _130.w);
    return out;
}
