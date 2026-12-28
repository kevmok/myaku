#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct TensorBlur
{
    float4 axis;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TensorBlur& _18 [[buffer(0)]], texture2d<float> tensor_tex [[texture(0)]], sampler linear_clamp [[sampler(0)]])
{
    fs_main_out out = {};
    float2 _102 = _18.axis.xy * 1.384615421295166015625;
    float2 _106 = _18.axis.xy * 3.23076915740966796875;
    out._entryPointOutput = ((tensor_tex.sample(linear_clamp, in.uv, level(0.0)) * 0.2270270287990570068359375) + ((tensor_tex.sample(linear_clamp, (in.uv - _102), level(0.0)) + tensor_tex.sample(linear_clamp, (in.uv + _102), level(0.0))) * 0.3162162303924560546875)) + ((tensor_tex.sample(linear_clamp, (in.uv - _106), level(0.0)) + tensor_tex.sample(linear_clamp, (in.uv + _106), level(0.0))) * 0.0702702701091766357421875);
    return out;
}
