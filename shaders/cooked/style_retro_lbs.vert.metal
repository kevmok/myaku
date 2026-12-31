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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedPbrDrawVertUniform& _227 [[buffer(0)]], constant RetroGrid& _387 [[buffer(1)]], const device joint_palette& joint_palette_1 [[buffer(2)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    float4 _908 = in.v_tangent;
    uint _963;
    float3 _964;
    float3 _965;
    float3 _966;
    do
    {
        if ((_227.palette_base.x & 2147483648u) == 0u)
        {
            _966 = in.v_tangent.xyz;
            _965 = in.v_normal;
            _964 = in.v_pos;
            _963 = _227.palette_base.x;
            break;
        }
        float4x4 _653 = transpose(transpose(joint_palette_1._data[_227.palette_base.x & 2147483647u].m));
        uint _675 = as_type<uint>(_653[2].z);
        uint _682 = as_type<uint>(_653[2].y) + (gl_VertexIndex * _675);
        float3 _960;
        float3 _961;
        float3 _962;
        _962 = in.v_tangent.xyz;
        _961 = in.v_normal;
        _960 = in.v_pos;
        float3 _707;
        float3 _714;
        float3 _721;
        for (uint _959 = 0u; _959 < _675; _962 = _721, _961 = _714, _960 = _707, _959++)
        {
            uint _690 = _959 >> 2u;
            uint _692 = _959 & 3u;
            float4x4 _658 = transpose(transpose(joint_palette_1._data[_682 + _959].m));
            _707 = _960 + (_658[0].xyz * _653[_690][_692]);
            _714 = _961 + (_658[1].xyz * _653[_690][_692]);
            _721 = _962 + (_658[2].xyz * _653[_690][_692]);
        }
        _966 = _962;
        _965 = _961;
        _964 = _960;
        _963 = as_type<uint>(_653[2].x);
        break;
    } while(false);
    _908.x = _966.x;
    _908.y = _966.y;
    _908.z = _966.z;
    float4x4 _741 = joint_palette_1._data[_963 + in.v_joints.x].m * in.v_weights.x;
    float4x4 _750 = joint_palette_1._data[_963 + in.v_joints.y].m * in.v_weights.y;
    float4x4 _772 = joint_palette_1._data[_963 + in.v_joints.z].m * in.v_weights.z;
    float4x4 _794 = joint_palette_1._data[_963 + in.v_joints.w].m * in.v_weights.w;
    float4x4 _807 = float4x4(((float4(_741[0][0], _741[1][0], _741[2][0], _741[3][0]) + float4(_750[0][0], _750[1][0], _750[2][0], _750[3][0])) + float4(_772[0][0], _772[1][0], _772[2][0], _772[3][0])) + float4(_794[0][0], _794[1][0], _794[2][0], _794[3][0]), ((float4(_741[0][1], _741[1][1], _741[2][1], _741[3][1]) + float4(_750[0][1], _750[1][1], _750[2][1], _750[3][1])) + float4(_772[0][1], _772[1][1], _772[2][1], _772[3][1])) + float4(_794[0][1], _794[1][1], _794[2][1], _794[3][1]), ((float4(_741[0][2], _741[1][2], _741[2][2], _741[3][2]) + float4(_750[0][2], _750[1][2], _750[2][2], _750[3][2])) + float4(_772[0][2], _772[1][2], _772[2][2], _772[3][2])) + float4(_794[0][2], _794[1][2], _794[2][2], _794[3][2]), ((float4(_741[0][3], _741[1][3], _741[2][3], _741[3][3]) + float4(_750[0][3], _750[1][3], _750[2][3], _750[3][3])) + float4(_772[0][3], _772[1][3], _772[2][3], _772[3][3])) + float4(_794[0][3], _794[1][3], _794[2][3], _794[3][3]));
    float4 _575 = float4(_964, 1.0) * _807;
    float4x4 _579 = _807 * transpose(_227.model);
    float3 _621 = cross((float4(_908.xyz, 0.0) * _579).xyz, (float4(cross(_965, _908.xyz), 0.0) * _579).xyz);
    float3 _639 = fast::normalize(select(_621, -_621, bool3(dot(_621, (float4(_965, 0.0) * _579).xyz) < 0.0)));
    float4 _809 = _227.mvp * _575;
    if (_809.w > 9.9999997473787516355514526367188e-06)
    {
        float4 _848 = _809;
        float _851 = _809.w;
        float _873 = _809.w;
        float2 _874 = (((floor(((((_848.xy / float2(_851)) * 0.5) + float2(0.5)) * _387.grid.xy) + float2(0.5)) * _387.grid.zw) * 2.0) - float2(1.0)) * _873;
        _809.x = _874.x;
        _809.y = _874.y;
    }
    out.gl_Position = _809;
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_world_pos = (_227.model * _575).xyz;
    out._entryPointOutput_world_normal = _639;
    out._entryPointOutput_gouraud = float4(1.0, 1.0, 1.0, fast::clamp(dot(_639, _387.key_light.xyz), 0.0, 1.0));
    return out;
}
