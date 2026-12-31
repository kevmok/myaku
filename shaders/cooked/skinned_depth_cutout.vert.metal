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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant SkinnedDepthCutoutVertUniform& _239 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    uint _577;
    float3 _578;
    do
    {
        if ((_239.palette_base.x & 2147483648u) == 0u)
        {
            _578 = in.v_pos;
            _577 = _239.palette_base.x;
            break;
        }
        float4x4 _390 = transpose(transpose(joint_palette_1._data[_239.palette_base.x & 2147483647u].m));
        uint _412 = as_type<uint>(_390[2].z);
        uint _419 = as_type<uint>(_390[2].y) + (gl_VertexIndex * _412);
        float3 _576;
        _576 = in.v_pos;
        float3 _444;
        for (uint _575 = 0u; _575 < _412; _576 = _444, _575++)
        {
            float4x4 _395 = transpose(transpose(joint_palette_1._data[_419 + _575].m));
            _444 = _576 + (_395[0].xyz * _390[_575 >> 2u][_575 & 3u]);
        }
        _578 = _576;
        _577 = as_type<uint>(_390[2].x);
        break;
    } while(false);
    float4x4 _478 = joint_palette_1._data[_577 + in.v_joints.x].m * in.v_weights.x;
    float4x4 _487 = joint_palette_1._data[_577 + in.v_joints.y].m * in.v_weights.y;
    float4x4 _509 = joint_palette_1._data[_577 + in.v_joints.z].m * in.v_weights.z;
    float4x4 _531 = joint_palette_1._data[_577 + in.v_joints.w].m * in.v_weights.w;
    out.gl_Position = _239.mvp * (float4(_578, 1.0) * float4x4(((float4(_478[0][0], _478[1][0], _478[2][0], _478[3][0]) + float4(_487[0][0], _487[1][0], _487[2][0], _487[3][0])) + float4(_509[0][0], _509[1][0], _509[2][0], _509[3][0])) + float4(_531[0][0], _531[1][0], _531[2][0], _531[3][0]), ((float4(_478[0][1], _478[1][1], _478[2][1], _478[3][1]) + float4(_487[0][1], _487[1][1], _487[2][1], _487[3][1])) + float4(_509[0][1], _509[1][1], _509[2][1], _509[3][1])) + float4(_531[0][1], _531[1][1], _531[2][1], _531[3][1]), ((float4(_478[0][2], _478[1][2], _478[2][2], _478[3][2]) + float4(_487[0][2], _487[1][2], _487[2][2], _487[3][2])) + float4(_509[0][2], _509[1][2], _509[2][2], _509[3][2])) + float4(_531[0][2], _531[1][2], _531[2][2], _531[3][2]), ((float4(_478[0][3], _478[1][3], _478[2][3], _478[3][3]) + float4(_487[0][3], _487[1][3], _487[2][3], _487[3][3])) + float4(_509[0][3], _509[1][3], _509[2][3], _509[3][3])) + float4(_531[0][3], _531[1][3], _531[2][3], _531[3][3])));
    out._entryPointOutput_uv = in.v_uv;
    return out;
}
