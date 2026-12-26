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
    uint _entryPointOutput_id [[user(locn1)]];
    float _entryPointOutput_alpha [[user(locn2)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float2 v_pos_px [[attribute(0)]];
    float2 v_uv [[attribute(1)]];
    float3 v_id_alpha [[attribute(2)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Batch2DVertUniform& _26 [[buffer(0)]])
{
    vs_main_out out = {};
    out.gl_Position = float4(((in.v_pos_px / _26.viewport_size.xy) * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_id = uint(in.v_id_alpha.x) | (uint(in.v_id_alpha.y) << uint(16));
    out._entryPointOutput_alpha = in.v_id_alpha.z;
    return out;
}
