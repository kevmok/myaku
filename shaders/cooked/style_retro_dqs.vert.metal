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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedPbrDrawVertUniform& _286 [[buffer(0)]], constant RetroGrid& _415 [[buffer(1)]], const device joint_palette& joint_palette_1 [[buffer(2)]])
{
    vs_main_out out = {};
    uint _1028;
    _1028 = 0u;
    uint _1033;
    for (uint _1027 = 1u; _1027 < 4u; _1028 = _1033, _1027++)
    {
        if (in.v_weights[_1027] > in.v_weights[_1028])
        {
            _1033 = _1027;
        }
        else
        {
            _1033 = _1028;
        }
    }
    uint _750 = _286.palette_base.x + in.v_joints[_1028];
    float4 _1030;
    float4 _1031;
    _1031 = float4(0.0);
    _1030 = float4(0.0);
    float4 _790;
    float4 _798;
    for (uint _1029 = 0u; _1029 < 4u; _1031 = _798, _1030 = _790, _1029++)
    {
        uint _764 = _286.palette_base.x + in.v_joints[_1029];
        float _783 = (dot(joint_palette_1._data[_750].real, joint_palette_1._data[_764].real) < 0.0) ? (-in.v_weights[_1029]) : in.v_weights[_1029];
        _790 = _1030 + (joint_palette_1._data[_764].real * _783);
        _798 = _1031 + (joint_palette_1._data[_764].dual * _783);
    }
    float _807 = 1.0 / length(_1030);
    float4 _811 = _1030 * _807;
    float4 _816 = _1031 * _807;
    float4 _961 = _811;
    float4 _962 = _816;
    float4 _642 = _811;
    float3 _641 = float3(1.0, 0.0, 0.0) + (cross(_811.xyz, cross(_811.xyz, float3(1.0, 0.0, 0.0)) + (float3(1.0, 0.0, 0.0) * _642.w)) * 2.0);
    float4 _645 = _811;
    float3 _644 = float3(0.0, 1.0, 0.0) + (cross(_811.xyz, cross(_811.xyz, float3(0.0, 1.0, 0.0)) + (float3(0.0, 1.0, 0.0) * _645.w)) * 2.0);
    float4 _648 = _811;
    float3 _647 = float3(0.0, 0.0, 1.0) + (cross(_811.xyz, cross(_811.xyz, float3(0.0, 0.0, 1.0)) + (float3(0.0, 0.0, 1.0) * _648.w)) * 2.0);
    float3 _650 = (((_816.xyz * _961.w) - (_811.xyz * _962.w)) + cross(_811.xyz, _816.xyz)) * 2.0;
    float4x4 _716 = float4x4(float4(_641.x, _644.x, _647.x, _650.x), float4(_641.y, _644.y, _647.y, _650.y), float4(_641.z, _644.z, _647.z, _650.z), float4(0.0, 0.0, 0.0, 1.0));
    float4 _561 = float4(in.v_pos, 1.0) * _716;
    float4x4 _565 = _716 * transpose(_286.model);
    float3 _607 = cross((float4(in.v_tangent.xyz, 0.0) * _565).xyz, (float4(cross(in.v_normal, in.v_tangent.xyz), 0.0) * _565).xyz);
    float3 _625 = fast::normalize(select(_607, -_607, bool3(dot(_607, (float4(in.v_normal, 0.0) * _565).xyz) < 0.0)));
    float4 _871 = _286.mvp * _561;
    if (_871.w > 9.9999997473787516355514526367188e-06)
    {
        float4 _910 = _871;
        float _913 = _871.w;
        float _935 = _871.w;
        float2 _936 = (((floor(((((_910.xy / float2(_913)) * 0.5) + float2(0.5)) * _415.grid.xy) + float2(0.5)) * _415.grid.zw) * 2.0) - float2(1.0)) * _935;
        _871.x = _936.x;
        _871.y = _936.y;
    }
    out.gl_Position = _871;
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_world_pos = (_286.model * _561).xyz;
    out._entryPointOutput_world_normal = _625;
    out._entryPointOutput_gouraud = float4(1.0, 1.0, 1.0, fast::clamp(dot(_625, _415.key_light.xyz), 0.0, 1.0));
    return out;
}
