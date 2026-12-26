#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Batch2DVertUniform
{
    float4 viewport_size;
};

struct vs_main_out
{
    float2 _entryPointOutput_uv [[user(locn0)]];
    float4 _entryPointOutput_color [[user(locn1)]];
    float4 _entryPointOutput_basis [[user(locn2)]];
    float2 _entryPointOutput_pos_px [[user(locn3)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float2 v_pos_px [[attribute(0)]];
    float2 v_uv [[attribute(1)]];
    float4 v_color_linear [[attribute(2)]];
    float4 v_basis [[attribute(3)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Batch2DVertUniform& _24 [[buffer(0)]])
{
    vs_main_out out = {};
    out.gl_Position = float4(((in.v_pos_px / _24.viewport_size.xy) * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_color = in.v_color_linear;
    out._entryPointOutput_basis = in.v_basis;
    out._entryPointOutput_pos_px = in.v_pos_px;
    return out;
}
