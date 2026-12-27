#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct DualQuatGpu
{
    float4 real;
    float4 dual;
};

struct joint_palette
{
    DualQuatGpu _data[1];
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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedPbrDrawVertUniform& _272 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]])
{
    vs_main_out out = {};
    uint _832;
    _832 = 0u;
    uint _837;
    for (uint _831 = 1u; _831 < 4u; _832 = _837, _831++)
    {
        if (in.v_weights[_831] > in.v_weights[_832])
        {
            _837 = _831;
        }
        else
        {
            _837 = _832;
        }
    }
    uint _647 = _272.palette_base.x + in.v_joints[_832];
    float4 _834;
    float4 _835;
    _835 = float4(0.0);
    _834 = float4(0.0);
    float4 _687;
    float4 _695;
    for (uint _833 = 0u; _833 < 4u; _835 = _695, _834 = _687, _833++)
    {
        uint _661 = _272.palette_base.x + in.v_joints[_833];
        float _680 = (dot(joint_palette_1._data[_647].real, joint_palette_1._data[_661].real) < 0.0) ? (-in.v_weights[_833]) : in.v_weights[_833];
        _687 = _834 + (joint_palette_1._data[_661].real * _680);
        _695 = _835 + (joint_palette_1._data[_661].dual * _680);
    }
    float _704 = 1.0 / length(_834);
    float4 _708 = _834 * _704;
    float4 _713 = _835 * _704;
    float4 _774 = _708;
    float4 _775 = _713;
    float4 _539 = _708;
    float3 _538 = float3(1.0, 0.0, 0.0) + (cross(_708.xyz, cross(_708.xyz, float3(1.0, 0.0, 0.0)) + (float3(1.0, 0.0, 0.0) * _539.w)) * 2.0);
    float4 _542 = _708;
    float3 _541 = float3(0.0, 1.0, 0.0) + (cross(_708.xyz, cross(_708.xyz, float3(0.0, 1.0, 0.0)) + (float3(0.0, 1.0, 0.0) * _542.w)) * 2.0);
    float4 _545 = _708;
    float3 _544 = float3(0.0, 0.0, 1.0) + (cross(_708.xyz, cross(_708.xyz, float3(0.0, 0.0, 1.0)) + (float3(0.0, 0.0, 1.0) * _545.w)) * 2.0);
    float3 _547 = (((_713.xyz * _774.w) - (_708.xyz * _775.w)) + cross(_708.xyz, _713.xyz)) * 2.0;
    float4x4 _613 = float4x4(float4(_538.x, _541.x, _544.x, _547.x), float4(_538.y, _541.y, _544.y, _547.y), float4(_538.z, _541.z, _544.z, _547.z), float4(0.0, 0.0, 0.0, 1.0));
    float4 _458 = float4(in.v_pos, 1.0) * _613;
    float4x4 _462 = _613 * transpose(_272.model);
    float3 _488 = (float4(in.v_tangent.xyz, 0.0) * _462).xyz;
    float3 _504 = cross(_488, (float4(cross(in.v_normal, in.v_tangent.xyz), 0.0) * _462).xyz);
    out.gl_Position = _272.mvp * _458;
    out._entryPointOutput_world_pos = (_272.model * _458).xyz;
    out._entryPointOutput_world_normal = fast::normalize(select(_504, -_504, bool3(dot(_504, (float4(in.v_normal, 0.0) * _462).xyz) < 0.0)));
    out._entryPointOutput_world_tangent = float4(fast::normalize(_488), in.v_tangent.w);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_tint = float4(1.0);
    return out;
}
