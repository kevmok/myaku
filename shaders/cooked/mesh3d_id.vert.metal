#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct ObjectIdVertUniform
{
    float4x4 mvp;
};

struct vs_main_out
{
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_pos [[attribute(0)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant ObjectIdVertUniform& _28 [[buffer(0)]])
{
    vs_main_out out = {};
    out.gl_Position = _28.mvp * float4(in.v_pos, 1.0);
    return out;
}
