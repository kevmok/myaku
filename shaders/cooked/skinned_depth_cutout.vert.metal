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

struct SkinnedDepthCutoutVertUniform
{
    float4x4 mvp;
    uint4 palette_base;
};

struct vs_main_out
{
    float2 _entryPointOutput_uv [[user(locn0)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_pos [[attribute(0)]];
    float2 v_uv [[attribute(1)]];
    uint4 v_joints [[attribute(2)]];
    float4 v_weights [[attribute(3)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedDepthCutoutVertUniform& _125 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]])
{
    vs_main_out out = {};
    float4x4 _230 = joint_palette_1._data[_125.palette_base.x + in.v_joints.x].m * in.v_weights.x;
    float4x4 _239 = joint_palette_1._data[_125.palette_base.x + in.v_joints.y].m * in.v_weights.y;
    float4x4 _261 = joint_palette_1._data[_125.palette_base.x + in.v_joints.z].m * in.v_weights.z;
    float4x4 _283 = joint_palette_1._data[_125.palette_base.x + in.v_joints.w].m * in.v_weights.w;
    out.gl_Position = _125.mvp * (float4(in.v_pos, 1.0) * float4x4(((float4(_230[0][0], _230[1][0], _230[2][0], _230[3][0]) + float4(_239[0][0], _239[1][0], _239[2][0], _239[3][0])) + float4(_261[0][0], _261[1][0], _261[2][0], _261[3][0])) + float4(_283[0][0], _283[1][0], _283[2][0], _283[3][0]), ((float4(_230[0][1], _230[1][1], _230[2][1], _230[3][1]) + float4(_239[0][1], _239[1][1], _239[2][1], _239[3][1])) + float4(_261[0][1], _261[1][1], _261[2][1], _261[3][1])) + float4(_283[0][1], _283[1][1], _283[2][1], _283[3][1]), ((float4(_230[0][2], _230[1][2], _230[2][2], _230[3][2]) + float4(_239[0][2], _239[1][2], _239[2][2], _239[3][2])) + float4(_261[0][2], _261[1][2], _261[2][2], _261[3][2])) + float4(_283[0][2], _283[1][2], _283[2][2], _283[3][2]), ((float4(_230[0][3], _230[1][3], _230[2][3], _230[3][3]) + float4(_239[0][3], _239[1][3], _239[2][3], _239[3][3])) + float4(_261[0][3], _261[1][3], _261[2][3], _261[3][3])) + float4(_283[0][3], _283[1][3], _283[2][3], _283[3][3])));
    out._entryPointOutput_uv = in.v_uv;
    return out;
}
