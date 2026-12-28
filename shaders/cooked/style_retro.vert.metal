#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct PbrDrawVertUniform
{
    float4x4 mvp;
    float4x4 model;
    float4x4 sun_light_vp;
};

struct RetroGrid
{
    float4 grid;
    float4 key_light;
};

struct vs_main_out
{
    float2 _entryPointOutput_uv [[user(locn0)]];
    float3 _entryPointOutput_world_pos [[user(locn1)]];
    float3 _entryPointOutput_world_normal [[user(locn2)]];
    float4 _entryPointOutput_gouraud [[user(locn3)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_pos [[attribute(0)]];
    float3 v_normal [[attribute(1)]];
    float2 v_uv [[attribute(2)]];
    float4 v_tangent [[attribute(3)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant PbrDrawVertUniform& _48 [[buffer(0)]], constant RetroGrid& _162 [[buffer(1)]])
{
    vs_main_out out = {};
    float4 _292 = float4(in.v_pos, 1.0);
    float3 _336 = cross((_48.model * float4(in.v_tangent.xyz, 0.0)).xyz, (_48.model * float4(cross(in.v_normal, in.v_tangent.xyz), 0.0)).xyz);
    float3 _354 = fast::normalize(select(_336, -_336, bool3(dot(_336, (_48.model * float4(in.v_normal, 0.0)).xyz) < 0.0)));
    float4 _367 = _48.mvp * _292;
    if (_367.w > 9.9999997473787516355514526367188e-06)
    {
        float4 _406 = _367;
        float _409 = _367.w;
        float _431 = _367.w;
        float2 _432 = (((floor(((((_406.xy / float2(_409)) * 0.5) + float2(0.5)) * _162.grid.xy) + float2(0.5)) * _162.grid.zw) * 2.0) - float2(1.0)) * _431;
        _367.x = _432.x;
        _367.y = _432.y;
    }
    out.gl_Position = _367;
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_world_pos = (_48.model * _292).xyz;
    out._entryPointOutput_world_normal = _354;
    out._entryPointOutput_gouraud = float4(1.0, 1.0, 1.0, fast::clamp(dot(_354, _162.key_light.xyz), 0.0, 1.0));
    return out;
}
