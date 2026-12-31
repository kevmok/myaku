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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant Skinned3DVertUniform& _213 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    float4 _714 = in.v_tangent;
    uint _732;
    float3 _733;
    float3 _734;
    float3 _735;
    do
    {
        if ((_213.palette_base.x & 2147483648u) == 0u)
        {
            _735 = in.v_tangent.xyz;
            _734 = in.v_normal;
            _733 = in.v_pos;
            _732 = _213.palette_base.x;
            break;
        }
        float4x4 _520 = transpose(transpose(joint_palette_1._data[_213.palette_base.x & 2147483647u].m));
        uint _542 = as_type<uint>(_520[2].z);
        uint _549 = as_type<uint>(_520[2].y) + (gl_VertexIndex * _542);
        float3 _729;
        float3 _730;
        float3 _731;
        _731 = in.v_tangent.xyz;
        _730 = in.v_normal;
        _729 = in.v_pos;
        float3 _574;
        float3 _581;
        float3 _588;
        for (uint _728 = 0u; _728 < _542; _731 = _588, _730 = _581, _729 = _574, _728++)
        {
            uint _557 = _728 >> 2u;
            uint _559 = _728 & 3u;
            float4x4 _525 = transpose(transpose(joint_palette_1._data[_549 + _728].m));
            _574 = _729 + (_525[0].xyz * _520[_557][_559]);
            _581 = _730 + (_525[1].xyz * _520[_557][_559]);
            _588 = _731 + (_525[2].xyz * _520[_557][_559]);
        }
        _735 = _731;
        _734 = _730;
        _733 = _729;
        _732 = as_type<uint>(_520[2].x);
        break;
    } while(false);
    _714.x = _735.x;
    _714.y = _735.y;
    _714.z = _735.z;
    float4x4 _608 = joint_palette_1._data[_732 + in.v_joints.x].m * in.v_weights.x;
    float4x4 _617 = joint_palette_1._data[_732 + in.v_joints.y].m * in.v_weights.y;
    float4x4 _639 = joint_palette_1._data[_732 + in.v_joints.z].m * in.v_weights.z;
    float4x4 _661 = joint_palette_1._data[_732 + in.v_joints.w].m * in.v_weights.w;
    float4x4 _447 = float4x4(((float4(_608[0][0], _608[1][0], _608[2][0], _608[3][0]) + float4(_617[0][0], _617[1][0], _617[2][0], _617[3][0])) + float4(_639[0][0], _639[1][0], _639[2][0], _639[3][0])) + float4(_661[0][0], _661[1][0], _661[2][0], _661[3][0]), ((float4(_608[0][1], _608[1][1], _608[2][1], _608[3][1]) + float4(_617[0][1], _617[1][1], _617[2][1], _617[3][1])) + float4(_639[0][1], _639[1][1], _639[2][1], _639[3][1])) + float4(_661[0][1], _661[1][1], _661[2][1], _661[3][1]), ((float4(_608[0][2], _608[1][2], _608[2][2], _608[3][2]) + float4(_617[0][2], _617[1][2], _617[2][2], _617[3][2])) + float4(_639[0][2], _639[1][2], _639[2][2], _639[3][2])) + float4(_661[0][2], _661[1][2], _661[2][2], _661[3][2]), ((float4(_608[0][3], _608[1][3], _608[2][3], _608[3][3]) + float4(_617[0][3], _617[1][3], _617[2][3], _617[3][3])) + float4(_639[0][3], _639[1][3], _639[2][3], _639[3][3])) + float4(_661[0][3], _661[1][3], _661[2][3], _661[3][3])) * transpose(_213.model);
    float4 _455 = float4(_733, 1.0) * _447;
    float3 _497 = cross((float4(_714.xyz, 0.0) * _447).xyz, (float4(cross(_734, _714.xyz), 0.0) * _447).xyz);
    out.gl_Position = _213.view_proj * _455;
    out._entryPointOutput_world = _455.xyz;
    out._entryPointOutput_normal = fast::normalize(select(_497, -_497, bool3(dot(_497, (float4(_734, 0.0) * _447).xyz) < 0.0)));
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_shadow = _213.light_vp * _455;
    return out;
}
