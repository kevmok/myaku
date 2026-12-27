#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct TerrainVertUniform
{
    float4x4 view_proj;
};

struct vs_main_out
{
    float3 _entryPointOutput_world_pos [[user(locn0)]];
    float3 _entryPointOutput_world_normal [[user(locn1)]];
    float2 _entryPointOutput_uv [[user(locn2)]];
    float4 _entryPointOutput_splat [[user(locn3)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_pos [[attribute(0)]];
    float3 v_normal [[attribute(1)]];
    float2 v_uv [[attribute(2)]];
    float4 v_splat [[attribute(3)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant TerrainVertUniform& _32 [[buffer(0)]])
{
    vs_main_out out = {};
    out.gl_Position = _32.view_proj * float4(in.v_pos, 1.0);
    out._entryPointOutput_world_pos = in.v_pos;
    out._entryPointOutput_world_normal = in.v_normal;
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_splat = in.v_splat;
    return out;
}
