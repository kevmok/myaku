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
    float4 v_color [[user(locn1)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant OutputTransfer& _82 [[buffer(0)]], texture2d<float> tex [[texture(0)]], sampler samp [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _140 = tex.sample(samp, in.v_uv);
    float3 _198;
    do
    {
        if (_82.encode_srgb.x < 0.5)
        {
            _198 = in.v_color.xyz;
            break;
        }
        float3 _171 = fast::clamp(in.v_color.xyz, float3(0.0), float3(1.0));
        _198 = mix(_171 * 12.9200000762939453125, (powr(_171, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _171));
        break;
    } while(false);
    out._entryPointOutput = float4(_198, _140.x * in.v_color.w);
    return out;
}
