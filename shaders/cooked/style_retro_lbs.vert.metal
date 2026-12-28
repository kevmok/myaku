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
    uint4 v_joints [[attribute(4)]];
    float4 v_weights [[attribute(5)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedPbrDrawVertUniform& _139 [[buffer(0)]], constant RetroGrid& _272 [[buffer(1)]], const device joint_palette& joint_palette_1 [[buffer(2)]])
{
    vs_main_out out = {};
    float4x4 _506 = joint_palette_1._data[_139.palette_base.x + in.v_joints.x].m * in.v_weights.x;
    float4x4 _515 = joint_palette_1._data[_139.palette_base.x + in.v_joints.y].m * in.v_weights.y;
    float4x4 _537 = joint_palette_1._data[_139.palette_base.x + in.v_joints.z].m * in.v_weights.z;
    float4x4 _559 = joint_palette_1._data[_139.palette_base.x + in.v_joints.w].m * in.v_weights.w;
    float4x4 _572 = float4x4(((float4(_506[0][0], _506[1][0], _506[2][0], _506[3][0]) + float4(_515[0][0], _515[1][0], _515[2][0], _515[3][0])) + float4(_537[0][0], _537[1][0], _537[2][0], _537[3][0])) + float4(_559[0][0], _559[1][0], _559[2][0], _559[3][0]), ((float4(_506[0][1], _506[1][1], _506[2][1], _506[3][1]) + float4(_515[0][1], _515[1][1], _515[2][1], _515[3][1])) + float4(_537[0][1], _537[1][1], _537[2][1], _537[3][1])) + float4(_559[0][1], _559[1][1], _559[2][1], _559[3][1]), ((float4(_506[0][2], _506[1][2], _506[2][2], _506[3][2]) + float4(_515[0][2], _515[1][2], _515[2][2], _515[3][2])) + float4(_537[0][2], _537[1][2], _537[2][2], _537[3][2])) + float4(_559[0][2], _559[1][2], _559[2][2], _559[3][2]), ((float4(_506[0][3], _506[1][3], _506[2][3], _506[3][3]) + float4(_515[0][3], _515[1][3], _515[2][3], _515[3][3])) + float4(_537[0][3], _537[1][3], _537[2][3], _537[3][3])) + float4(_559[0][3], _559[1][3], _559[2][3], _559[3][3]));
    float4 _420 = float4(in.v_pos, 1.0) * _572;
    float4x4 _424 = _572 * transpose(_139.model);
    float3 _466 = cross((float4(in.v_tangent.xyz, 0.0) * _424).xyz, (float4(cross(in.v_normal, in.v_tangent.xyz), 0.0) * _424).xyz);
    float3 _484 = fast::normalize(select(_466, -_466, bool3(dot(_466, (float4(in.v_normal, 0.0) * _424).xyz) < 0.0)));
    float4 _574 = _139.mvp * _420;
    if (_574.w > 9.9999997473787516355514526367188e-06)
    {
        float4 _613 = _574;
        float _616 = _574.w;
        float _638 = _574.w;
        float2 _639 = (((floor(((((_613.xy / float2(_616)) * 0.5) + float2(0.5)) * _272.grid.xy) + float2(0.5)) * _272.grid.zw) * 2.0) - float2(1.0)) * _638;
        _574.x = _639.x;
        _574.y = _639.y;
    }
    out.gl_Position = _574;
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_world_pos = (_139.model * _420).xyz;
    out._entryPointOutput_world_normal = _484;
    out._entryPointOutput_gouraud = float4(1.0, 1.0, 1.0, fast::clamp(dot(_484, _272.key_light.xyz), 0.0, 1.0));
    return out;
}
