#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct TerrainVertUniform
{
    float4x4 view_proj;
};

struct RetroGrid
{
    float4 grid;
    float4 key_light;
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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant TerrainVertUniform& _42 [[buffer(0)]], constant RetroGrid& _91 [[buffer(1)]])
{
    vs_main_out out = {};
    float4 _188 = _42.view_proj * float4(in.v_pos, 1.0);
    if (_188.w > 9.9999997473787516355514526367188e-06)
    {
        float4 _243 = _188;
        float _246 = _188.w;
        float _268 = _188.w;
        float2 _269 = (((floor(((((_243.xy / float2(_246)) * 0.5) + float2(0.5)) * _91.grid.xy) + float2(0.5)) * _91.grid.zw) * 2.0) - float2(1.0)) * _268;
        _188.x = _269.x;
        _188.y = _269.y;
    }
    out.gl_Position = _188;
    out._entryPointOutput_world_pos = in.v_pos;
    out._entryPointOutput_world_normal = in.v_normal;
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_splat = in.v_splat;
    return out;
}
