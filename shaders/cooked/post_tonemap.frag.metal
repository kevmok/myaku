#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct PostTonemapUniform
{
    float exposure;
    float bloom_intensity;
    float film_enabled;
    float encode_srgb;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PostTonemapUniform& _82 [[buffer(0)]], texture2d<float> scene [[texture(0)]], texture2d<float> bloom [[texture(1)]], sampler scene_samp [[sampler(0)]], sampler bloom_samp [[sampler(1)]])
{
    fs_main_out out = {};
    float4 _176 = scene.sample(scene_samp, in.uv);
    float4 _182 = bloom.sample(bloom_samp, in.uv);
    float3 _192 = fast::max((_176.xyz + (_182.xyz * _82.bloom_intensity)) * _82.exposure, float3(0.0));
    float3 _258;
    if (_82.film_enabled > 0.5)
    {
        _258 = (_192 * ((_192 * 2.5099999904632568359375) + float3(0.02999999932944774627685546875))) / ((_192 * ((_192 * 2.4300000667572021484375) + float3(0.589999973773956298828125))) + float3(0.14000000059604644775390625));
    }
    else
    {
        _258 = _192;
    }
    float3 _255;
    float3 _216 = fast::clamp(_258, float3(0.0), float3(1.0));
    do
    {
        float3 _244 = fast::clamp(_216, float3(0.0), float3(1.0));
        _255 = mix(_244 * 12.9200000762939453125, (powr(_244, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _244));
        break;
    } while(false);
    out._entryPointOutput = float4(select(_216, _255, bool3(_82.encode_srgb > 0.5)), 1.0);
    return out;
}
