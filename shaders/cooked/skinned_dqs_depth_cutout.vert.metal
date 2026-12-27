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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedDepthCutoutVertUniform& _272 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]])
{
    vs_main_out out = {};
    uint _638;
    _638 = 0u;
    uint _643;
    for (uint _637 = 1u; _637 < 4u; _638 = _643, _637++)
    {
        if (in.v_weights[_637] > in.v_weights[_638])
        {
            _643 = _637;
        }
        else
        {
            _643 = _638;
        }
    }
    uint _478 = _272.palette_base.x + in.v_joints[_638];
    float4 _640;
    float4 _641;
    _641 = float4(0.0);
    _640 = float4(0.0);
    float4 _518;
    float4 _526;
    for (uint _639 = 0u; _639 < 4u; _641 = _526, _640 = _518, _639++)
    {
        uint _492 = _272.palette_base.x + in.v_joints[_639];
        float _511 = (dot(joint_palette_1._data[_478].real, joint_palette_1._data[_492].real) < 0.0) ? (-in.v_weights[_639]) : in.v_weights[_639];
        _518 = _640 + (joint_palette_1._data[_492].real * _511);
        _526 = _641 + (joint_palette_1._data[_492].dual * _511);
    }
    float _535 = 1.0 / length(_640);
    float4 _539 = _640 * _535;
    float4 _544 = _641 * _535;
    float4 _605 = _539;
    float4 _606 = _544;
    float4 _370 = _539;
    float3 _369 = float3(1.0, 0.0, 0.0) + (cross(_539.xyz, cross(_539.xyz, float3(1.0, 0.0, 0.0)) + (float3(1.0, 0.0, 0.0) * _370.w)) * 2.0);
    float4 _373 = _539;
    float3 _372 = float3(0.0, 1.0, 0.0) + (cross(_539.xyz, cross(_539.xyz, float3(0.0, 1.0, 0.0)) + (float3(0.0, 1.0, 0.0) * _373.w)) * 2.0);
    float4 _376 = _539;
    float3 _375 = float3(0.0, 0.0, 1.0) + (cross(_539.xyz, cross(_539.xyz, float3(0.0, 0.0, 1.0)) + (float3(0.0, 0.0, 1.0) * _376.w)) * 2.0);
    float3 _378 = (((_544.xyz * _605.w) - (_539.xyz * _606.w)) + cross(_539.xyz, _544.xyz)) * 2.0;
    out.gl_Position = _272.mvp * (float4(in.v_pos, 1.0) * float4x4(float4(_369.x, _372.x, _375.x, _378.x), float4(_369.y, _372.y, _375.y, _378.y), float4(_369.z, _372.z, _375.z, _378.z), float4(0.0, 0.0, 0.0, 1.0)));
    out._entryPointOutput_uv = in.v_uv;
    return out;
}
