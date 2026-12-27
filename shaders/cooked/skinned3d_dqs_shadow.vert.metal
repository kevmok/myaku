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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedShadowVertUniform& _269 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]])
{
    vs_main_out out = {};
    uint _597;
    _597 = 0u;
    uint _602;
    for (uint _596 = 1u; _596 < 4u; _597 = _602, _596++)
    {
        if (in.v_weights[_596] > in.v_weights[_597])
        {
            _602 = _596;
        }
        else
        {
            _602 = _597;
        }
    }
    uint _450 = _269.palette_base.x + in.v_joints[_597];
    float4 _599;
    float4 _600;
    _600 = float4(0.0);
    _599 = float4(0.0);
    float4 _490;
    float4 _498;
    for (uint _598 = 0u; _598 < 4u; _600 = _498, _599 = _490, _598++)
    {
        uint _464 = _269.palette_base.x + in.v_joints[_598];
        float _483 = (dot(joint_palette_1._data[_450].real, joint_palette_1._data[_464].real) < 0.0) ? (-in.v_weights[_598]) : in.v_weights[_598];
        _490 = _599 + (joint_palette_1._data[_464].real * _483);
        _498 = _600 + (joint_palette_1._data[_464].dual * _483);
    }
    float _507 = 1.0 / length(_599);
    float4 _511 = _599 * _507;
    float4 _516 = _600 * _507;
    float4 _577 = _511;
    float4 _578 = _516;
    float4 _342 = _511;
    float3 _341 = float3(1.0, 0.0, 0.0) + (cross(_511.xyz, cross(_511.xyz, float3(1.0, 0.0, 0.0)) + (float3(1.0, 0.0, 0.0) * _342.w)) * 2.0);
    float4 _345 = _511;
    float3 _344 = float3(0.0, 1.0, 0.0) + (cross(_511.xyz, cross(_511.xyz, float3(0.0, 1.0, 0.0)) + (float3(0.0, 1.0, 0.0) * _345.w)) * 2.0);
    float4 _348 = _511;
    float3 _347 = float3(0.0, 0.0, 1.0) + (cross(_511.xyz, cross(_511.xyz, float3(0.0, 0.0, 1.0)) + (float3(0.0, 0.0, 1.0) * _348.w)) * 2.0);
    float3 _350 = (((_516.xyz * _577.w) - (_511.xyz * _578.w)) + cross(_511.xyz, _516.xyz)) * 2.0;
    out.gl_Position = _269.light_mvp * (float4(in.v_pos, 1.0) * float4x4(float4(_341.x, _344.x, _347.x, _350.x), float4(_341.y, _344.y, _347.y, _350.y), float4(_341.z, _344.z, _347.z, _350.z), float4(0.0, 0.0, 0.0, 1.0)));
    return out;
}
