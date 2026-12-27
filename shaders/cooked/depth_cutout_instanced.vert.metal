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
    float2 _entryPointOutput_uv [[user(locn0)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
    float2 uv [[attribute(1)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Batch& _35 [[buffer(0)]], const device instances& instances_1 [[buffer(1)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _131 = _35.first.x + gl_InstanceIndex;
    float4 _185;
    if (_35.first.y != 0u)
    {
        _185 = _35.light_vp * (instances_1._data[_131].model * float4(in.pos, 1.0));
    }
    else
    {
        _185 = instances_1._data[_131].mvp * float4(in.pos, 1.0);
    }
    out.gl_Position = _185;
    out._entryPointOutput_uv = in.uv;
    return out;
}
