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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant HullUniform& _269 [[buffer(0)]], const device joint_palette& joint_palette_1 [[buffer(1)]])
{
    vs_main_out out = {};
    uint _718;
    _718 = 0u;
    uint _723;
    for (uint _717 = 1u; _717 < 4u; _718 = _723, _717++)
    {
        if (in.weights[_717] > in.weights[_718])
        {
            _723 = _717;
        }
        else
        {
            _723 = _718;
        }
    }
    uint _584 = _269.palette_base.x + in.joints[_718];
    float4 _720;
    float4 _721;
    _721 = float4(0.0);
    _720 = float4(0.0);
    float4 _624;
    float4 _632;
    for (uint _719 = 0u; _719 < 4u; _721 = _632, _720 = _624, _719++)
    {
        uint _598 = _269.palette_base.x + in.joints[_719];
        float _617 = (dot(joint_palette_1._data[_584].real, joint_palette_1._data[_598].real) < 0.0) ? (-in.weights[_719]) : in.weights[_719];
        _624 = _720 + (joint_palette_1._data[_598].real * _617);
        _632 = _721 + (joint_palette_1._data[_598].dual * _617);
    }
    float _641 = 1.0 / length(_720);
    float4 _645 = _720 * _641;
    float4 _650 = _721 * _641;
    float4 _711 = _645;
    float4 _712 = _650;
    float4 _476 = _645;
    float3 _475 = float3(1.0, 0.0, 0.0) + (cross(_645.xyz, cross(_645.xyz, float3(1.0, 0.0, 0.0)) + (float3(1.0, 0.0, 0.0) * _476.w)) * 2.0);
    float4 _479 = _645;
    float3 _478 = float3(0.0, 1.0, 0.0) + (cross(_645.xyz, cross(_645.xyz, float3(0.0, 1.0, 0.0)) + (float3(0.0, 1.0, 0.0) * _479.w)) * 2.0);
    float4 _482 = _645;
    float3 _481 = float3(0.0, 0.0, 1.0) + (cross(_645.xyz, cross(_645.xyz, float3(0.0, 0.0, 1.0)) + (float3(0.0, 0.0, 1.0) * _482.w)) * 2.0);
    float3 _484 = (((_650.xyz * _711.w) - (_645.xyz * _712.w)) + cross(_645.xyz, _650.xyz)) * 2.0;
    float4x4 _550 = float4x4(float4(_475.x, _478.x, _481.x, _484.x), float4(_475.y, _478.y, _481.y, _484.y), float4(_475.z, _478.z, _481.z, _484.z), float4(0.0, 0.0, 0.0, 1.0));
    float4 _412 = _269.mvp * (float4(in.pos, 1.0) * _550);
    float4 _391 = _412;
    float4 _422 = _269.mvp * (float4(in.normal, 0.0) * _550);
    float4 _392 = _422;
    float2 _437 = ((_422.xy * _391.w) - (_412.xy * _392.w)) / _269.viewport_inv.xy;
    float _446 = _391.w;
    float2 _465 = _412.xy + (((((_437 * rsqrt(fast::max(dot(_437, _437), 9.9999999600419720025001879548654e-13))) * 2.0) * _269.outline_params.x) * _269.viewport_inv.xy) * fast::clamp(_446, _269.outline_params.y, _269.outline_params.z));
    _391.x = _465.x;
    _391.y = _465.y;
    out.gl_Position = _391;
    return out;
}
