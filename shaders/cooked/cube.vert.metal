#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Cube
{
    float4x4 mvp;
    float4x4 model;
};

struct vs_main_out
{
    float3 _entryPointOutput_normal [[user(locn0)]];
    float4 _entryPointOutput_color [[user(locn1)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_pos [[attribute(0)]];
    float3 v_normal [[attribute(1)]];
    float4 v_color [[attribute(2)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Cube& _31 [[buffer(0)]])
{
    vs_main_out out = {};
    out.gl_Position = _31.mvp * float4(in.v_pos, 1.0);
    out._entryPointOutput_normal = (_31.model * float4(in.v_normal, 0.0)).xyz;
    out._entryPointOutput_color = in.v_color;
    return out;
}
