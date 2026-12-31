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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedShadowVertUniform& _237 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    uint _536;
    float3 _537;
    do
    {
        if ((_237.palette_base.x & 2147483648u) == 0u)
        {
            _537 = in.v_pos;
            _536 = _237.palette_base.x;
            break;
        }
        float4x4 _362 = transpose(transpose(joint_palette_1._data[_237.palette_base.x & 2147483647u].m));
        uint _384 = as_type<uint>(_362[2].z);
        uint _391 = as_type<uint>(_362[2].y) + (gl_VertexIndex * _384);
        float3 _535;
        _535 = in.v_pos;
        float3 _416;
        for (uint _534 = 0u; _534 < _384; _535 = _416, _534++)
        {
            float4x4 _367 = transpose(transpose(joint_palette_1._data[_391 + _534].m));
            _416 = _535 + (_367[0].xyz * _362[_534 >> 2u][_534 & 3u]);
        }
        _537 = _535;
        _536 = as_type<uint>(_362[2].x);
        break;
    } while(false);
    float4x4 _450 = joint_palette_1._data[_536 + in.v_joints.x].m * in.v_weights.x;
    float4x4 _459 = joint_palette_1._data[_536 + in.v_joints.y].m * in.v_weights.y;
    float4x4 _481 = joint_palette_1._data[_536 + in.v_joints.z].m * in.v_weights.z;
    float4x4 _503 = joint_palette_1._data[_536 + in.v_joints.w].m * in.v_weights.w;
    out.gl_Position = _237.light_mvp * (float4(_537, 1.0) * float4x4(((float4(_450[0][0], _450[1][0], _450[2][0], _450[3][0]) + float4(_459[0][0], _459[1][0], _459[2][0], _459[3][0])) + float4(_481[0][0], _481[1][0], _481[2][0], _481[3][0])) + float4(_503[0][0], _503[1][0], _503[2][0], _503[3][0]), ((float4(_450[0][1], _450[1][1], _450[2][1], _450[3][1]) + float4(_459[0][1], _459[1][1], _459[2][1], _459[3][1])) + float4(_481[0][1], _481[1][1], _481[2][1], _481[3][1])) + float4(_503[0][1], _503[1][1], _503[2][1], _503[3][1]), ((float4(_450[0][2], _450[1][2], _450[2][2], _450[3][2]) + float4(_459[0][2], _459[1][2], _459[2][2], _459[3][2])) + float4(_481[0][2], _481[1][2], _481[2][2], _481[3][2])) + float4(_503[0][2], _503[1][2], _503[2][2], _503[3][2]), ((float4(_450[0][3], _450[1][3], _450[2][3], _450[3][3]) + float4(_459[0][3], _459[1][3], _459[2][3], _459[3][3])) + float4(_481[0][3], _481[1][3], _481[2][3], _481[3][3])) + float4(_503[0][3], _503[1][3], _503[2][3], _503[3][3])));
    return out;
}
