#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Quad
{
    float4 offset_scale;
    float4 tint_pulse;
};

struct vs_main_out
{
    float2 _entryPointOutput_uv [[user(locn0)]];
    float3 _entryPointOutput_tint [[user(locn1)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float2 v_pos [[attribute(0)]];
    float2 v_uv [[attribute(1)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Quad& _26 [[buffer(0)]])
{
    vs_main_out out = {};
    out.gl_Position = float4((in.v_pos * _26.offset_scale.zw) + _26.offset_scale.xy, 0.0, 1.0);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_tint = _26.tint_pulse.xyz * _26.tint_pulse.w;
    return out;
}
