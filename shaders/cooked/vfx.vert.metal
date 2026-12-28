#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct VfxVertUniform
{
    float4x4 view_proj;
    float4 offsets;
};

struct vs_main_out
{
    float2 _entryPointOutput_uv [[user(locn0)]];
    float4 _entryPointOutput_color [[user(locn1)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_position [[attribute(0)]];
    float3 v_normal [[attribute(1)]];
    float2 v_uv [[attribute(2)]];
    float4 v_tangent [[attribute(3)]];
    float4 v_color [[attribute(4)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant VfxVertUniform& _26 [[buffer(0)]])
{
    vs_main_out out = {};
    out.gl_Position = _26.view_proj * float4((in.v_position + (in.v_normal * _26.offsets.x)) + (in.v_tangent.xyz * _26.offsets.y), 1.0);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_color = in.v_color;
    return out;
}
