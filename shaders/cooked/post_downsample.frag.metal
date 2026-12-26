#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct PostTexelUniform
{
    float2 texel;
    float radius;
    float pad;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PostTexelUniform& _38 [[buffer(0)]], texture2d<float> source_tex [[texture(0)]], sampler source_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float3 _253 = ((((((source_tex.sample(source_samp, (in.uv + ((float2(-1.0) * _38.texel) * _38.radius)), level(0.0)).xyz + source_tex.sample(source_samp, (in.uv + ((float2(1.0, -1.0) * _38.texel) * _38.radius)), level(0.0)).xyz) + source_tex.sample(source_samp, (in.uv + ((float2(-1.0, 1.0) * _38.texel) * _38.radius)), level(0.0)).xyz) + source_tex.sample(source_samp, (in.uv + (_38.texel * _38.radius)), level(0.0)).xyz) + source_tex.sample(source_samp, in.uv, level(0.0)).xyz) * 0.125) + ((((source_tex.sample(source_samp, (in.uv + ((float2(-2.0) * _38.texel) * _38.radius)), level(0.0)).xyz + source_tex.sample(source_samp, (in.uv + ((float2(2.0, -2.0) * _38.texel) * _38.radius)), level(0.0)).xyz) + source_tex.sample(source_samp, (in.uv + ((float2(-2.0, 2.0) * _38.texel) * _38.radius)), level(0.0)).xyz) + source_tex.sample(source_samp, (in.uv + ((float2(2.0) * _38.texel) * _38.radius)), level(0.0)).xyz) * 0.03125)) + ((((source_tex.sample(source_samp, (in.uv + ((float2(-2.0, 0.0) * _38.texel) * _38.radius)), level(0.0)).xyz + source_tex.sample(source_samp, (in.uv + ((float2(2.0, 0.0) * _38.texel) * _38.radius)), level(0.0)).xyz) + source_tex.sample(source_samp, (in.uv + ((float2(0.0, -2.0) * _38.texel) * _38.radius)), level(0.0)).xyz) + source_tex.sample(source_samp, (in.uv + ((float2(0.0, 2.0) * _38.texel) * _38.radius)), level(0.0)).xyz) * 0.0625);
    out._entryPointOutput = float4(_253, 1.0);
    return out;
}
