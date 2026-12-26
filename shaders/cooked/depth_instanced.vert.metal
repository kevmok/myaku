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
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Batch& _31 [[buffer(0)]], const device instances& instances_1 [[buffer(1)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    float4 _158;
    do
    {
        uint _117 = _31.first.x + gl_InstanceIndex;
        if (_31.first.y != 0u)
        {
            _158 = _31.light_vp * (instances_1._data[_117].model * float4(in.pos, 1.0));
            break;
        }
        _158 = instances_1._data[_117].mvp * float4(in.pos, 1.0);
        break;
    } while(false);
    out.gl_Position = _158;
    return out;
}
