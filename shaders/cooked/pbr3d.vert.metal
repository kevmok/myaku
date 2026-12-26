#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct PbrDrawVertUniform
{
    float4x4 mvp;
    float4x4 model;
    float4x4 sun_light_vp;
};

struct vs_main_out
{
    float3 _entryPointOutput_world_pos [[user(locn0)]];
    float3 _entryPointOutput_world_normal [[user(locn1)]];
    float4 _entryPointOutput_world_tangent [[user(locn2)]];
    float2 _entryPointOutput_uv [[user(locn3)]];
    float4 _entryPointOutput_sun_clip [[user(locn4)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_pos [[attribute(0)]];
    float3 v_normal [[attribute(1)]];
    float2 v_uv [[attribute(2)]];
    float4 v_tangent [[attribute(3)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant PbrDrawVertUniform& _34 [[buffer(0)]])
{
    vs_main_out out = {};
    float4 _188 = float4(in.v_pos, 1.0);
    float4 _199 = _34.model * _188;
    float3 _220 = (_34.model * float4(in.v_tangent.xyz, 0.0)).xyz;
    float3 _236 = cross(_220, (_34.model * float4(cross(in.v_normal, in.v_tangent.xyz), 0.0)).xyz);
    out.gl_Position = _34.mvp * _188;
    out._entryPointOutput_world_pos = _199.xyz;
    out._entryPointOutput_world_normal = fast::normalize(select(_236, -_236, bool3(dot(_236, (_34.model * float4(in.v_normal, 0.0)).xyz) < 0.0)));
    out._entryPointOutput_world_tangent = float4(fast::normalize(_220), in.v_tangent.w);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_sun_clip = _34.sun_light_vp * _199;
    return out;
}
