#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct WindBatchUniform
{
    float4x4 view_proj;
    uint4 first;
    float4 wind;
    float4 gust;
};

struct Instance
{
    float4x4 model;
    float4x4 normal_matrix;
    float4x4 mvp;
    float4 color;
};

struct instances
{
    Instance _data[1];
};

struct vs_main_out
{
    float2 _entryPointOutput_uv [[user(locn0)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
    float2 uv [[attribute(1)]];
    float4 sway [[attribute(2)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant WindBatchUniform& _87 [[buffer(0)]], const device instances& instances_1 [[buffer(1)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _303 = _87.first.x + gl_InstanceIndex;
    float _339 = fast::clamp(((in.sway.x * 65280.0) + (in.sway.y * 255.0)) * 1.525902189314365386962890625e-05, 0.0, 1.0);
    float4x4 _472 = transpose(instances_1._data[_303].model);
    float4 _475 = instances_1._data[_303].color;
    float4 _357 = instances_1._data[_303].model * float4(in.pos, 1.0);
    float3 _340 = _357.xyz;
    float2 _363 = float2(_472[0].w, _472[2].w);
    float _372 = ((_339 * _339) * _475.w) * _87.wind.z;
    float _374 = dot(_363, float2(0.709999978542327880859375, 1.12999999523162841796875));
    float _380 = (6.283185482025146484375 * _87.gust.x) * _87.wind.w;
    float _397 = _372 * (0.550000011920928955078125 + (0.449999988079071044921875 * sin((_380 - (dot(_363, _87.wind.xy) * 0.3499999940395355224609375)) + (_374 * 0.25))));
    float2 _445 = _357.xz + (_87.wind.xy * _397);
    _340.x = _445.x;
    _340.z = _445.y;
    _340.y -= ((0.25 * _397) * _397);
    out.gl_Position = _87.view_proj * float4(_340 + (float3(sin((((_380 * 2.7000000476837158203125) + (_374 * 1.89999997615814208984375)) + (in.pos.y * 2.2999999523162841796875)) + (in.pos.z * 1.7000000476837158203125)), 0.5 * sin(((_380 * 3.900000095367431640625) + (_374 * 2.2999999523162841796875)) + (in.pos.x * 2.900000095367431640625)), cos((((_380 * 3.099999904632568359375) + (_374 * 1.2999999523162841796875)) + (in.pos.y * 1.89999997615814208984375)) + (in.pos.x * 2.099999904632568359375))) * ((_372 * _87.gust.y) * 0.3499999940395355224609375)), 1.0);
    out._entryPointOutput_uv = in.uv;
    return out;
}
