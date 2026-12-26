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

struct SkinnedPbrDrawVertUniform
{
    float4x4 mvp;
    float4x4 model;
    float4x4 sun_light_vp;
    uint4 palette_base;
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
    float3 v_pos [[attribute(0)]];
    float3 v_normal [[attribute(1)]];
    float2 v_uv [[attribute(2)]];
    float4 v_tangent [[attribute(3)]];
    uint4 v_joints [[attribute(4)]];
    float4 v_weights [[attribute(5)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedPbrDrawVertUniform& _125 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]])
{
    vs_main_out out = {};
    float4x4 _401 = joint_palette_1._data[_125.palette_base.x + in.v_joints.x].m * in.v_weights.x;
    float4x4 _410 = joint_palette_1._data[_125.palette_base.x + in.v_joints.y].m * in.v_weights.y;
    float4x4 _432 = joint_palette_1._data[_125.palette_base.x + in.v_joints.z].m * in.v_weights.z;
    float4x4 _454 = joint_palette_1._data[_125.palette_base.x + in.v_joints.w].m * in.v_weights.w;
    float4x4 _467 = float4x4(((float4(_401[0][0], _401[1][0], _401[2][0], _401[3][0]) + float4(_410[0][0], _410[1][0], _410[2][0], _410[3][0])) + float4(_432[0][0], _432[1][0], _432[2][0], _432[3][0])) + float4(_454[0][0], _454[1][0], _454[2][0], _454[3][0]), ((float4(_401[0][1], _401[1][1], _401[2][1], _401[3][1]) + float4(_410[0][1], _410[1][1], _410[2][1], _410[3][1])) + float4(_432[0][1], _432[1][1], _432[2][1], _432[3][1])) + float4(_454[0][1], _454[1][1], _454[2][1], _454[3][1]), ((float4(_401[0][2], _401[1][2], _401[2][2], _401[3][2]) + float4(_410[0][2], _410[1][2], _410[2][2], _410[3][2])) + float4(_432[0][2], _432[1][2], _432[2][2], _432[3][2])) + float4(_454[0][2], _454[1][2], _454[2][2], _454[3][2]), ((float4(_401[0][3], _401[1][3], _401[2][3], _401[3][3]) + float4(_410[0][3], _410[1][3], _410[2][3], _410[3][3])) + float4(_432[0][3], _432[1][3], _432[2][3], _432[3][3])) + float4(_454[0][3], _454[1][3], _454[2][3], _454[3][3]));
    float4 _315 = float4(in.v_pos, 1.0) * _467;
    float4x4 _319 = _467 * transpose(_125.model);
    float3 _345 = (float4(in.v_tangent.xyz, 0.0) * _319).xyz;
    float3 _361 = cross(_345, (float4(cross(in.v_normal, in.v_tangent.xyz), 0.0) * _319).xyz);
    out.gl_Position = _125.mvp * _315;
    out._entryPointOutput_world_pos = (_125.model * _315).xyz;
    out._entryPointOutput_world_normal = fast::normalize(select(_361, -_361, bool3(dot(_361, (float4(in.v_normal, 0.0) * _319).xyz) < 0.0)));
    out._entryPointOutput_world_tangent = float4(fast::normalize(_345), in.v_tangent.w);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_tint = float4(1.0);
    return out;
}
