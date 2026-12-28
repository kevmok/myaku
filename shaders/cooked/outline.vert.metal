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

struct HullUniform
{
    float4x4 mvp;
    uint4 palette_base;
    float4 outline_params;
    float4 viewport_inv;
};

struct vs_main_out
{
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
    float3 normal [[attribute(1)]];
    uint4 joints [[attribute(2)]];
    float4 weights [[attribute(3)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant HullUniform& _123 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]])
{
    vs_main_out out = {};
    float4x4 _339 = joint_palette_1._data[_123.palette_base.x + in.joints.x].m * in.weights.x;
    float4x4 _348 = joint_palette_1._data[_123.palette_base.x + in.joints.y].m * in.weights.y;
    float4x4 _370 = joint_palette_1._data[_123.palette_base.x + in.joints.z].m * in.weights.z;
    float4x4 _392 = joint_palette_1._data[_123.palette_base.x + in.joints.w].m * in.weights.w;
    float4x4 _405 = float4x4(((float4(_339[0][0], _339[1][0], _339[2][0], _339[3][0]) + float4(_348[0][0], _348[1][0], _348[2][0], _348[3][0])) + float4(_370[0][0], _370[1][0], _370[2][0], _370[3][0])) + float4(_392[0][0], _392[1][0], _392[2][0], _392[3][0]), ((float4(_339[0][1], _339[1][1], _339[2][1], _339[3][1]) + float4(_348[0][1], _348[1][1], _348[2][1], _348[3][1])) + float4(_370[0][1], _370[1][1], _370[2][1], _370[3][1])) + float4(_392[0][1], _392[1][1], _392[2][1], _392[3][1]), ((float4(_339[0][2], _339[1][2], _339[2][2], _339[3][2]) + float4(_348[0][2], _348[1][2], _348[2][2], _348[3][2])) + float4(_370[0][2], _370[1][2], _370[2][2], _370[3][2])) + float4(_392[0][2], _392[1][2], _392[2][2], _392[3][2]), ((float4(_339[0][3], _339[1][3], _339[2][3], _339[3][3]) + float4(_348[0][3], _348[1][3], _348[2][3], _348[3][3])) + float4(_370[0][3], _370[1][3], _370[2][3], _370[3][3])) + float4(_392[0][3], _392[1][3], _392[2][3], _392[3][3]));
    float4 _270 = _123.mvp * (float4(in.pos, 1.0) * _405);
    float4 _249 = _270;
    float4 _280 = _123.mvp * (float4(in.normal, 0.0) * _405);
    float4 _250 = _280;
    float _284 = _249.w;
    float2 _295 = ((_280.xy * _284) - (_270.xy * _250.w)) / _123.viewport_inv.xy;
    float _304 = _249.w;
    float2 _323 = _270.xy + (((((_295 * rsqrt(fast::max(dot(_295, _295), 9.9999999600419720025001879548654e-13))) * 2.0) * _123.outline_params.x) * _123.viewport_inv.xy) * fast::clamp(_304, _123.outline_params.y, _123.outline_params.z));
    _249.x = _323.x;
    _249.y = _323.y;
    out.gl_Position = _249;
    return out;
}
