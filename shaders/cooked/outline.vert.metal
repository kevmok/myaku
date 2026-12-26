#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct JointMatrix
{
    float4x4 m;
};

struct joint_palette
{
    JointMatrix _data[1];
};

struct HullUniform
{
    float4x4 mvp;
    uint4 palette_base;
};

struct vs_main_out
{
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
    float3 normal [[attribute(1)]];
    uint4 joints [[attribute(2)]];
    float4 weights [[attribute(3)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant HullUniform& _123 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]])
{
    vs_main_out out = {};
    float4x4 _211 = joint_palette_1._data[_123.palette_base.x + in.joints.x].m * in.weights.x;
    float4x4 _220 = joint_palette_1._data[_123.palette_base.x + in.joints.y].m * in.weights.y;
    float4x4 _242 = joint_palette_1._data[_123.palette_base.x + in.joints.z].m * in.weights.z;
    float4x4 _264 = joint_palette_1._data[_123.palette_base.x + in.joints.w].m * in.weights.w;
    out.gl_Position = _123.mvp * (float4(in.pos + (in.normal * 0.01400000043213367462158203125), 1.0) * float4x4(((float4(_211[0][0], _211[1][0], _211[2][0], _211[3][0]) + float4(_220[0][0], _220[1][0], _220[2][0], _220[3][0])) + float4(_242[0][0], _242[1][0], _242[2][0], _242[3][0])) + float4(_264[0][0], _264[1][0], _264[2][0], _264[3][0]), ((float4(_211[0][1], _211[1][1], _211[2][1], _211[3][1]) + float4(_220[0][1], _220[1][1], _220[2][1], _220[3][1])) + float4(_242[0][1], _242[1][1], _242[2][1], _242[3][1])) + float4(_264[0][1], _264[1][1], _264[2][1], _264[3][1]), ((float4(_211[0][2], _211[1][2], _211[2][2], _211[3][2]) + float4(_220[0][2], _220[1][2], _220[2][2], _220[3][2])) + float4(_242[0][2], _242[1][2], _242[2][2], _242[3][2])) + float4(_264[0][2], _264[1][2], _264[2][2], _264[3][2]), ((float4(_211[0][3], _211[1][3], _211[2][3], _211[3][3]) + float4(_220[0][3], _220[1][3], _220[2][3], _220[3][3])) + float4(_242[0][3], _242[1][3], _242[2][3], _242[3][3])) + float4(_264[0][3], _264[1][3], _264[2][3], _264[3][3])));
    return out;
}
