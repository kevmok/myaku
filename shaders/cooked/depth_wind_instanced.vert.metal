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
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
    float4 sway [[attribute(1)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant WindBatchUniform& _85 [[buffer(0)]], const device instances& instances_1 [[buffer(1)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _281 = _85.first.x + gl_InstanceIndex;
    float _313 = fast::clamp(((in.sway.x * 65280.0) + (in.sway.y * 255.0)) * 1.525902189314365386962890625e-05, 0.0, 1.0);
    float4x4 _441 = transpose(instances_1._data[_281].model);
    float4 _444 = instances_1._data[_281].color;
    float4 _331 = instances_1._data[_281].model * float4(in.pos, 1.0);
    float3 _314 = _331.xyz;
    float2 _337 = float2(_441[0].w, _441[2].w);
    float _346 = ((_313 * _313) * _444.w) * _85.wind.z;
    float _348 = dot(_337, float2(0.709999978542327880859375, 1.12999999523162841796875));
    float _354 = (6.283185482025146484375 * _85.gust.x) * _85.wind.w;
    float _371 = _346 * (0.550000011920928955078125 + (0.449999988079071044921875 * sin((_354 - (dot(_337, _85.wind.xy) * 0.3499999940395355224609375)) + (_348 * 0.25))));
    float2 _419 = _331.xz + (_85.wind.xy * _371);
    _314.x = _419.x;
    _314.z = _419.y;
    _314.y -= ((0.25 * _371) * _371);
    out.gl_Position = _85.view_proj * float4(_314 + (float3(sin((((_354 * 2.7000000476837158203125) + (_348 * 1.89999997615814208984375)) + (in.pos.y * 2.2999999523162841796875)) + (in.pos.z * 1.7000000476837158203125)), 0.5 * sin(((_354 * 3.900000095367431640625) + (_348 * 2.2999999523162841796875)) + (in.pos.x * 2.900000095367431640625)), cos((((_354 * 3.099999904632568359375) + (_348 * 1.2999999523162841796875)) + (in.pos.y * 1.89999997615814208984375)) + (in.pos.x * 2.099999904632568359375))) * ((_346 * _85.gust.y) * 0.3499999940395355224609375)), 1.0);
    return out;
}
