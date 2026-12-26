#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Batch2DFragUniform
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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant Batch2DFragUniform& _83 [[buffer(0)]], texture2d<float> tex [[texture(0)]], sampler samp [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _139 = tex.sample(samp, in.v_uv);
    float4 _142 = _139 * in.v_color;
    float4 _129 = _142;
    float3 _144 = _142.xyz;
    float3 _195;
    do
    {
        if (_83.encode_srgb.x < 0.5)
        {
            _195 = _144;
            break;
        }
        float3 _169 = fast::clamp(_144, float3(0.0), float3(1.0));
        _195 = mix(_169 * 12.9200000762939453125, (powr(_169, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _169));
        break;
    } while(false);
    out._entryPointOutput = float4(_195, _129.w);
    return out;
}
