#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Batch2DFragUniform
{
    float4 encode_srgb;
    float4 dark_flash;
    float4 palette_row;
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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant Batch2DFragUniform& _79 [[buffer(0)]], texture2d<float> tex [[texture(0)]], sampler samp [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _197 = tex.sample(samp, in.v_uv);
    if (_79.palette_row.w > 0.0)
    {
        float3 _311;
        do
        {
            float3 _300 = fast::clamp(_197.xxx, float3(0.0), float3(1.0));
            _311 = mix(_300 * 12.9200000762939453125, (powr(_300, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _300));
            break;
        } while(false);
        float4 _240 = tex.sample(samp, (_79.palette_row.xy + float2(fast::min(rint(255.0 * _311.x), _79.palette_row.w - 1.0) * _79.palette_row.z, 0.0)), level(0.0));
        _197.x = _240.x;
        _197.y = _240.y;
        _197.z = _240.z;
    }
    float3 _271 = mix((_197.xyz * in.v_color.xyz) + ((float3(1.0) - fast::clamp(_197.xyz, float3(0.0), float3(1.0))) * _79.dark_flash.xyz), float3(1.0), float3(_79.dark_flash.w));
    float3 _357;
    do
    {
        if (_79.encode_srgb.x < 0.5)
        {
            _357 = _271;
            break;
        }
        float3 _329 = fast::clamp(_271, float3(0.0), float3(1.0));
        _357 = mix(_329 * 12.9200000762939453125, (powr(_329, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _329));
        break;
    } while(false);
    out._entryPointOutput = float4(_357, _197.w * in.v_color.w);
    return out;
}
