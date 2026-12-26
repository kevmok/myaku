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

struct Skinned3DVertUniform
{
    float4x4 view_proj;
    float4x4 model;
    float4x4 light_vp;
    uint4 palette_base;
};

struct vs_main_out
{
    float3 _entryPointOutput_world [[user(locn0)]];
    float3 _entryPointOutput_normal [[user(locn1)]];
    float2 _entryPointOutput_uv [[user(locn2)]];
    float4 _entryPointOutput_shadow [[user(locn3)]];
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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Skinned3DVertUniform& _125 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]])
{
    vs_main_out out = {};
    float4x4 _373 = joint_palette_1._data[_125.palette_base.x + in.v_joints.x].m * in.v_weights.x;
    float4x4 _382 = joint_palette_1._data[_125.palette_base.x + in.v_joints.y].m * in.v_weights.y;
    float4x4 _404 = joint_palette_1._data[_125.palette_base.x + in.v_joints.z].m * in.v_weights.z;
    float4x4 _426 = joint_palette_1._data[_125.palette_base.x + in.v_joints.w].m * in.v_weights.w;
    float4x4 _292 = float4x4(((float4(_373[0][0], _373[1][0], _373[2][0], _373[3][0]) + float4(_382[0][0], _382[1][0], _382[2][0], _382[3][0])) + float4(_404[0][0], _404[1][0], _404[2][0], _404[3][0])) + float4(_426[0][0], _426[1][0], _426[2][0], _426[3][0]), ((float4(_373[0][1], _373[1][1], _373[2][1], _373[3][1]) + float4(_382[0][1], _382[1][1], _382[2][1], _382[3][1])) + float4(_404[0][1], _404[1][1], _404[2][1], _404[3][1])) + float4(_426[0][1], _426[1][1], _426[2][1], _426[3][1]), ((float4(_373[0][2], _373[1][2], _373[2][2], _373[3][2]) + float4(_382[0][2], _382[1][2], _382[2][2], _382[3][2])) + float4(_404[0][2], _404[1][2], _404[2][2], _404[3][2])) + float4(_426[0][2], _426[1][2], _426[2][2], _426[3][2]), ((float4(_373[0][3], _373[1][3], _373[2][3], _373[3][3]) + float4(_382[0][3], _382[1][3], _382[2][3], _382[3][3])) + float4(_404[0][3], _404[1][3], _404[2][3], _404[3][3])) + float4(_426[0][3], _426[1][3], _426[2][3], _426[3][3])) * transpose(_125.model);
    float4 _300 = float4(in.v_pos, 1.0) * _292;
    float3 _342 = cross((float4(in.v_tangent.xyz, 0.0) * _292).xyz, (float4(cross(in.v_normal, in.v_tangent.xyz), 0.0) * _292).xyz);
    out.gl_Position = _125.view_proj * _300;
    out._entryPointOutput_world = _300.xyz;
    out._entryPointOutput_normal = fast::normalize(select(_342, -_342, bool3(dot(_342, (float4(in.v_normal, 0.0) * _292).xyz) < 0.0)));
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_shadow = _125.light_vp * _300;
    return out;
}
