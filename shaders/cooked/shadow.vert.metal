#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct ShadowVertUniform
{
    float4x4 light_mvp;
};

struct vs_main_out
{
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant ShadowVertUniform& _23 [[buffer(0)]])
{
    vs_main_out out = {};
    out.gl_Position = _23.light_mvp * float4(in.pos, 1.0);
    return out;
}
