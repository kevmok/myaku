#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct StyleCrop
{
    float4 crop;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant StyleCrop& _27 [[buffer(0)]], texture2d<float> scene [[texture(0)]], sampler point_clamp [[sampler(0)]])
{
    fs_main_out out = {};
    out._entryPointOutput = scene.sample(point_clamp, ((in.uv * _27.crop.xy) + _27.crop.zw), level(0.0));
    return out;
}
