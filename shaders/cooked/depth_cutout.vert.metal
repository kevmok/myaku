#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct DepthCutoutVertUniform
{
    float4x4 mvp;
};

struct vs_main_out
{
    float2 _entryPointOutput_uv [[user(locn0)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_pos [[attribute(0)]];
    float2 v_uv [[attribute(1)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant DepthCutoutVertUniform& _32 [[buffer(0)]])
{
    vs_main_out out = {};
    out.gl_Position = _32.mvp * float4(in.v_pos, 1.0);
    out._entryPointOutput_uv = in.v_uv;
    return out;
}
