#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Mesh3DVertUniform
{
    float4x4 mvp;
    float4x4 model;
    float4x4 light_vp;
};

struct vs_main_out
{
    float3 _entryPointOutput_world [[user(locn0)]];
    float3 _entryPointOutput_normal [[user(locn1)]];
    float2 _entryPointOutput_uv [[user(locn2)]];
    float4 _entryPointOutput_shadow [[user(locn3)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_pos [[attribute(0)]];
    float3 v_normal [[attribute(1)]];
    float2 v_uv [[attribute(2)]];
    float4 v_tangent [[attribute(3)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Mesh3DVertUniform& _32 [[buffer(0)]])
{
    vs_main_out out = {};
    float4 _175 = _32.model * float4(in.v_pos, 1.0);
    float3 _224 = cross((_32.model * float4(in.v_tangent.xyz, 0.0)).xyz, (_32.model * float4(cross(in.v_normal, in.v_tangent.xyz), 0.0)).xyz);
    out.gl_Position = _32.mvp * float4(in.v_pos, 1.0);
    out._entryPointOutput_world = _175.xyz;
    out._entryPointOutput_normal = fast::normalize(select(_224, -_224, bool3(dot(_224, (_32.model * float4(in.v_normal, 0.0)).xyz) < 0.0)));
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_shadow = _32.light_vp * _175;
    return out;
}
