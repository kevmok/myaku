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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedPbrDrawVertUniform& _213 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    float4 _746 = in.v_tangent;
    uint _765;
    float3 _766;
    float3 _767;
    float3 _768;
    do
    {
        if ((_213.palette_base.x & 2147483648u) == 0u)
        {
            _768 = in.v_tangent.xyz;
            _767 = in.v_normal;
            _766 = in.v_pos;
            _765 = _213.palette_base.x;
            break;
        }
        float4x4 _548 = transpose(transpose(joint_palette_1._data[_213.palette_base.x & 2147483647u].m));
        uint _570 = as_type<uint>(_548[2].z);
        uint _577 = as_type<uint>(_548[2].y) + (gl_VertexIndex * _570);
        float3 _762;
        float3 _763;
        float3 _764;
        _764 = in.v_tangent.xyz;
        _763 = in.v_normal;
        _762 = in.v_pos;
        float3 _602;
        float3 _609;
        float3 _616;
        for (uint _761 = 0u; _761 < _570; _764 = _616, _763 = _609, _762 = _602, _761++)
        {
            uint _585 = _761 >> 2u;
            uint _587 = _761 & 3u;
            float4x4 _553 = transpose(transpose(joint_palette_1._data[_577 + _761].m));
            _602 = _762 + (_553[0].xyz * _548[_585][_587]);
            _609 = _763 + (_553[1].xyz * _548[_585][_587]);
            _616 = _764 + (_553[2].xyz * _548[_585][_587]);
        }
        _768 = _764;
        _767 = _763;
        _766 = _762;
        _765 = as_type<uint>(_548[2].x);
        break;
    } while(false);
    _746.x = _768.x;
    _746.y = _768.y;
    _746.z = _768.z;
    float4x4 _636 = joint_palette_1._data[_765 + in.v_joints.x].m * in.v_weights.x;
    float4x4 _645 = joint_palette_1._data[_765 + in.v_joints.y].m * in.v_weights.y;
    float4x4 _667 = joint_palette_1._data[_765 + in.v_joints.z].m * in.v_weights.z;
    float4x4 _689 = joint_palette_1._data[_765 + in.v_joints.w].m * in.v_weights.w;
    float4x4 _702 = float4x4(((float4(_636[0][0], _636[1][0], _636[2][0], _636[3][0]) + float4(_645[0][0], _645[1][0], _645[2][0], _645[3][0])) + float4(_667[0][0], _667[1][0], _667[2][0], _667[3][0])) + float4(_689[0][0], _689[1][0], _689[2][0], _689[3][0]), ((float4(_636[0][1], _636[1][1], _636[2][1], _636[3][1]) + float4(_645[0][1], _645[1][1], _645[2][1], _645[3][1])) + float4(_667[0][1], _667[1][1], _667[2][1], _667[3][1])) + float4(_689[0][1], _689[1][1], _689[2][1], _689[3][1]), ((float4(_636[0][2], _636[1][2], _636[2][2], _636[3][2]) + float4(_645[0][2], _645[1][2], _645[2][2], _645[3][2])) + float4(_667[0][2], _667[1][2], _667[2][2], _667[3][2])) + float4(_689[0][2], _689[1][2], _689[2][2], _689[3][2]), ((float4(_636[0][3], _636[1][3], _636[2][3], _636[3][3]) + float4(_645[0][3], _645[1][3], _645[2][3], _645[3][3])) + float4(_667[0][3], _667[1][3], _667[2][3], _667[3][3])) + float4(_689[0][3], _689[1][3], _689[2][3], _689[3][3]));
    float4 _470 = float4(_766, 1.0) * _702;
    float4x4 _474 = _702 * transpose(_213.model);
    float3 _500 = (float4(_746.xyz, 0.0) * _474).xyz;
    float3 _516 = cross(_500, (float4(cross(_767, _746.xyz), 0.0) * _474).xyz);
    out.gl_Position = _213.mvp * _470;
    out._entryPointOutput_world_pos = (_213.model * _470).xyz;
    out._entryPointOutput_world_normal = fast::normalize(select(_516, -_516, bool3(dot(_516, (float4(_767, 0.0) * _474).xyz) < 0.0)));
    out._entryPointOutput_world_tangent = float4(fast::normalize(_500), _746.w);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_tint = float4(1.0);
    return out;
}
