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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant HullUniform& _216 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    uint _624;
    float3 _625;
    float3 _626;
    do
    {
        if ((_216.palette_base.x & 2147483648u) == 0u)
        {
            _626 = in.normal;
            _625 = in.pos;
            _624 = _216.palette_base.x;
            break;
        }
        float4x4 _466 = transpose(transpose(joint_palette_1._data[_216.palette_base.x & 2147483647u].m));
        uint _488 = as_type<uint>(_466[2].z);
        uint _495 = as_type<uint>(_466[2].y) + (gl_VertexIndex * _488);
        float3 _622;
        float3 _623;
        _623 = in.normal;
        _622 = in.pos;
        float3 _520;
        float3 _527;
        for (uint _621 = 0u; _621 < _488; _623 = _527, _622 = _520, _621++)
        {
            uint _503 = _621 >> 2u;
            uint _505 = _621 & 3u;
            float4x4 _471 = transpose(transpose(joint_palette_1._data[_495 + _621].m));
            _520 = _622 + (_471[0].xyz * _466[_503][_505]);
            _527 = _623 + (_471[1].xyz * _466[_503][_505]);
        }
        _626 = _623;
        _625 = _622;
        _624 = as_type<uint>(_466[2].x);
        break;
    } while(false);
    float4x4 _554 = joint_palette_1._data[_624 + in.joints.x].m * in.weights.x;
    float4x4 _563 = joint_palette_1._data[_624 + in.joints.y].m * in.weights.y;
    float4x4 _585 = joint_palette_1._data[_624 + in.joints.z].m * in.weights.z;
    float4x4 _607 = joint_palette_1._data[_624 + in.joints.w].m * in.weights.w;
    float4x4 _620 = float4x4(((float4(_554[0][0], _554[1][0], _554[2][0], _554[3][0]) + float4(_563[0][0], _563[1][0], _563[2][0], _563[3][0])) + float4(_585[0][0], _585[1][0], _585[2][0], _585[3][0])) + float4(_607[0][0], _607[1][0], _607[2][0], _607[3][0]), ((float4(_554[0][1], _554[1][1], _554[2][1], _554[3][1]) + float4(_563[0][1], _563[1][1], _563[2][1], _563[3][1])) + float4(_585[0][1], _585[1][1], _585[2][1], _585[3][1])) + float4(_607[0][1], _607[1][1], _607[2][1], _607[3][1]), ((float4(_554[0][2], _554[1][2], _554[2][2], _554[3][2]) + float4(_563[0][2], _563[1][2], _563[2][2], _563[3][2])) + float4(_585[0][2], _585[1][2], _585[2][2], _585[3][2])) + float4(_607[0][2], _607[1][2], _607[2][2], _607[3][2]), ((float4(_554[0][3], _554[1][3], _554[2][3], _554[3][3]) + float4(_563[0][3], _563[1][3], _563[2][3], _563[3][3])) + float4(_585[0][3], _585[1][3], _585[2][3], _585[3][3])) + float4(_607[0][3], _607[1][3], _607[2][3], _607[3][3]));
    float4 _405 = _216.mvp * (float4(_625, 1.0) * _620);
    float4 _375 = _405;
    float4 _415 = _216.mvp * (float4(_626, 0.0) * _620);
    float4 _376 = _415;
    float _419 = _375.w;
    float2 _430 = ((_415.xy * _419) - (_405.xy * _376.w)) / _216.viewport_inv.xy;
    float _439 = _375.w;
    float2 _458 = _405.xy + (((((_430 * rsqrt(fast::max(dot(_430, _430), 9.9999999600419720025001879548654e-13))) * 2.0) * _216.outline_params.x) * _216.viewport_inv.xy) * fast::clamp(_439, _216.outline_params.y, _216.outline_params.z));
    _375.x = _458.x;
    _375.y = _458.y;
    out.gl_Position = _375;
    return out;
}
