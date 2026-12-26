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

struct vs_main_out
{
    float3 _entryPointOutput_world_pos [[user(locn0)]];
    float3 _entryPointOutput_world_normal [[user(locn1)]];
    float4 _entryPointOutput_world_tangent [[user(locn2)]];
    float2 _entryPointOutput_uv [[user(locn3)]];
    float4 _entryPointOutput_tint [[user(locn4)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
    float3 normal [[attribute(1)]];
    float2 uv [[attribute(2)]];
    float4 tangent [[attribute(3)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Batch& _38 [[buffer(0)]], const device instances& instances_1 [[buffer(1)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _183 = _38.first.x + gl_InstanceIndex;
    out.gl_Position = instances_1._data[_183].mvp * float4(in.pos, 1.0);
    out._entryPointOutput_world_pos = (instances_1._data[_183].model * float4(in.pos, 1.0)).xyz;
    out._entryPointOutput_world_normal = fast::normalize((instances_1._data[_183].normal_matrix * float4(in.normal, 0.0)).xyz);
    out._entryPointOutput_world_tangent = float4(fast::normalize((instances_1._data[_183].model * float4(in.tangent.xyz, 0.0)).xyz), in.tangent.w);
    out._entryPointOutput_uv = in.uv;
    out._entryPointOutput_tint = instances_1._data[_183].color;
    return out;
}
