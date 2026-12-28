#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Instance
{
    float4x4 model;
    float4x4 normal_matrix;
    float4x4 mvp;
    float4 color;
};

struct instances
{
    Instance _data[1];
};

struct Batch
{
    float4x4 light_vp;
    uint4 first;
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
    float3 pos [[attribute(0)]];
    float3 normal [[attribute(1)]];
    float2 uv [[attribute(2)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Batch& _56 [[buffer(0)]], constant RetroGrid& _161 [[buffer(1)]], const device instances& instances_1 [[buffer(2)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _310 = _56.first.x + gl_InstanceIndex;
    float3 _349 = fast::normalize((instances_1._data[_310].normal_matrix * float4(in.normal, 0.0)).xyz);
    float4 _376 = instances_1._data[_310].mvp * float4(in.pos, 1.0);
    if (_376.w > 9.9999997473787516355514526367188e-06)
    {
        float4 _415 = _376;
        float _418 = _376.w;
        float _440 = _376.w;
        float2 _441 = (((floor(((((_415.xy / float2(_418)) * 0.5) + float2(0.5)) * _161.grid.xy) + float2(0.5)) * _161.grid.zw) * 2.0) - float2(1.0)) * _440;
        _376.x = _441.x;
        _376.y = _441.y;
    }
    out.gl_Position = _376;
    out._entryPointOutput_uv = in.uv;
    out._entryPointOutput_world_pos = (instances_1._data[_310].model * float4(in.pos, 1.0)).xyz;
    out._entryPointOutput_world_normal = _349;
    out._entryPointOutput_gouraud = float4(instances_1._data[_310].color.xyz, fast::clamp(dot(_349, _161.key_light.xyz), 0.0, 1.0));
    return out;
}
