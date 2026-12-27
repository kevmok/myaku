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
    uint _593;
    _593 = 0u;
    uint _598;
    for (uint _592 = 1u; _592 < 4u; _593 = _598, _592++)
    {
        if (in.weights[_592] > in.weights[_593])
        {
            _598 = _592;
        }
        else
        {
            _598 = _593;
        }
    }
    uint _459 = _269.palette_base.x + in.joints[_593];
    float4 _595;
    float4 _596;
    _596 = float4(0.0);
    _595 = float4(0.0);
    float4 _499;
    float4 _507;
    for (uint _594 = 0u; _594 < 4u; _596 = _507, _595 = _499, _594++)
    {
        uint _473 = _269.palette_base.x + in.joints[_594];
        float _492 = (dot(joint_palette_1._data[_459].real, joint_palette_1._data[_473].real) < 0.0) ? (-in.weights[_594]) : in.weights[_594];
        _499 = _595 + (joint_palette_1._data[_473].real * _492);
        _507 = _596 + (joint_palette_1._data[_473].dual * _492);
    }
    float _516 = 1.0 / length(_595);
    float4 _520 = _595 * _516;
    float4 _525 = _596 * _516;
    float4 _586 = _520;
    float4 _587 = _525;
    float4 _351 = _520;
    float3 _350 = float3(1.0, 0.0, 0.0) + (cross(_520.xyz, cross(_520.xyz, float3(1.0, 0.0, 0.0)) + (float3(1.0, 0.0, 0.0) * _351.w)) * 2.0);
    float4 _354 = _520;
    float3 _353 = float3(0.0, 1.0, 0.0) + (cross(_520.xyz, cross(_520.xyz, float3(0.0, 1.0, 0.0)) + (float3(0.0, 1.0, 0.0) * _354.w)) * 2.0);
    float4 _357 = _520;
    float3 _356 = float3(0.0, 0.0, 1.0) + (cross(_520.xyz, cross(_520.xyz, float3(0.0, 0.0, 1.0)) + (float3(0.0, 0.0, 1.0) * _357.w)) * 2.0);
    float3 _359 = (((_525.xyz * _586.w) - (_520.xyz * _587.w)) + cross(_520.xyz, _525.xyz)) * 2.0;
    out.gl_Position = _269.mvp * (float4(in.pos + (in.normal * 0.01400000043213367462158203125), 1.0) * float4x4(float4(_350.x, _353.x, _356.x, _359.x), float4(_350.y, _353.y, _356.y, _359.y), float4(_350.z, _353.z, _356.z, _359.z), float4(0.0, 0.0, 0.0, 1.0)));
    return out;
}
