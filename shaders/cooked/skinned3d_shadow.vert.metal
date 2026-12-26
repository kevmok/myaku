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

struct SkinnedShadowVertUniform
{
    float4x4 light_mvp;
    uint4 palette_base;
};

struct vs_main_out
{
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_pos [[attribute(0)]];
    uint4 v_joints [[attribute(1)]];
    float4 v_weights [[attribute(2)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedShadowVertUniform& _123 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]])
{
    vs_main_out out = {};
    float4x4 _202 = joint_palette_1._data[_123.palette_base.x + in.v_joints.x].m * in.v_weights.x;
    float4x4 _211 = joint_palette_1._data[_123.palette_base.x + in.v_joints.y].m * in.v_weights.y;
    float4x4 _233 = joint_palette_1._data[_123.palette_base.x + in.v_joints.z].m * in.v_weights.z;
    float4x4 _255 = joint_palette_1._data[_123.palette_base.x + in.v_joints.w].m * in.v_weights.w;
    out.gl_Position = _123.light_mvp * (float4(in.v_pos, 1.0) * float4x4(((float4(_202[0][0], _202[1][0], _202[2][0], _202[3][0]) + float4(_211[0][0], _211[1][0], _211[2][0], _211[3][0])) + float4(_233[0][0], _233[1][0], _233[2][0], _233[3][0])) + float4(_255[0][0], _255[1][0], _255[2][0], _255[3][0]), ((float4(_202[0][1], _202[1][1], _202[2][1], _202[3][1]) + float4(_211[0][1], _211[1][1], _211[2][1], _211[3][1])) + float4(_233[0][1], _233[1][1], _233[2][1], _233[3][1])) + float4(_255[0][1], _255[1][1], _255[2][1], _255[3][1]), ((float4(_202[0][2], _202[1][2], _202[2][2], _202[3][2]) + float4(_211[0][2], _211[1][2], _211[2][2], _211[3][2])) + float4(_233[0][2], _233[1][2], _233[2][2], _233[3][2])) + float4(_255[0][2], _255[1][2], _255[2][2], _255[3][2]), ((float4(_202[0][3], _202[1][3], _202[2][3], _202[3][3]) + float4(_211[0][3], _211[1][3], _211[2][3], _211[3][3])) + float4(_233[0][3], _233[1][3], _233[2][3], _233[3][3])) + float4(_255[0][3], _255[1][3], _255[2][3], _255[3][3])));
    return out;
}
