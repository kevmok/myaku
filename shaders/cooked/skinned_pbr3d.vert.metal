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
    float4 _entryPointOutput_sun_clip [[user(locn4)]];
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
    float4x4 _408 = joint_palette_1._data[_125.palette_base.x + in.v_joints.x].m * in.v_weights.x;
    float4x4 _417 = joint_palette_1._data[_125.palette_base.x + in.v_joints.y].m * in.v_weights.y;
    float4x4 _439 = joint_palette_1._data[_125.palette_base.x + in.v_joints.z].m * in.v_weights.z;
    float4x4 _461 = joint_palette_1._data[_125.palette_base.x + in.v_joints.w].m * in.v_weights.w;
    float4x4 _474 = float4x4(((float4(_408[0][0], _408[1][0], _408[2][0], _408[3][0]) + float4(_417[0][0], _417[1][0], _417[2][0], _417[3][0])) + float4(_439[0][0], _439[1][0], _439[2][0], _439[3][0])) + float4(_461[0][0], _461[1][0], _461[2][0], _461[3][0]), ((float4(_408[0][1], _408[1][1], _408[2][1], _408[3][1]) + float4(_417[0][1], _417[1][1], _417[2][1], _417[3][1])) + float4(_439[0][1], _439[1][1], _439[2][1], _439[3][1])) + float4(_461[0][1], _461[1][1], _461[2][1], _461[3][1]), ((float4(_408[0][2], _408[1][2], _408[2][2], _408[3][2]) + float4(_417[0][2], _417[1][2], _417[2][2], _417[3][2])) + float4(_439[0][2], _439[1][2], _439[2][2], _439[3][2])) + float4(_461[0][2], _461[1][2], _461[2][2], _461[3][2]), ((float4(_408[0][3], _408[1][3], _408[2][3], _408[3][3]) + float4(_417[0][3], _417[1][3], _417[2][3], _417[3][3])) + float4(_439[0][3], _439[1][3], _439[2][3], _439[3][3])) + float4(_461[0][3], _461[1][3], _461[2][3], _461[3][3]));
    float4 _318 = float4(in.v_pos, 1.0) * _474;
    float4x4 _322 = _474 * transpose(_125.model);
    float4 _331 = _125.model * _318;
    float3 _352 = (float4(in.v_tangent.xyz, 0.0) * _322).xyz;
    float3 _368 = cross(_352, (float4(cross(in.v_normal, in.v_tangent.xyz), 0.0) * _322).xyz);
    out.gl_Position = _125.mvp * _318;
    out._entryPointOutput_world_pos = _331.xyz;
    out._entryPointOutput_world_normal = fast::normalize(select(_368, -_368, bool3(dot(_368, (float4(in.v_normal, 0.0) * _322).xyz) < 0.0)));
    out._entryPointOutput_world_tangent = float4(fast::normalize(_352), in.v_tangent.w);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_sun_clip = _125.sun_light_vp * _331;
    return out;
}
