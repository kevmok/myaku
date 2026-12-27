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
    float3 _entryPointOutput_world_pos [[user(locn0)]];
    float3 _entryPointOutput_world_normal [[user(locn1)]];
    float4 _entryPointOutput_world_tangent [[user(locn2)]];
    float2 _entryPointOutput_uv [[user(locn3)]];
    float4 _entryPointOutput_tint [[user(locn4)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
    float3 normal [[attribute(1)]];
    float2 uv [[attribute(2)]];
    float4 tangent [[attribute(3)]];
    float4 sway [[attribute(4)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant WindBatchUniform& _89 [[buffer(0)]], const device instances& instances_1 [[buffer(1)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _373 = _89.first.x + gl_InstanceIndex;
    float _450 = fast::clamp(((in.sway.x * 65280.0) + (in.sway.y * 255.0)) * 1.525902189314365386962890625e-05, 0.0, 1.0);
    float4x4 _600 = transpose(instances_1._data[_373].model);
    float4 _602 = instances_1._data[_373].color;
    float4 _468 = instances_1._data[_373].model * float4(in.pos, 1.0);
    float3 _451 = _468.xyz;
    float2 _474 = float2(_600[0].w, _600[2].w);
    float _483 = ((_450 * _450) * _602.w) * _89.wind.z;
    float _485 = dot(_474, float2(0.709999978542327880859375, 1.12999999523162841796875));
    float _491 = (6.283185482025146484375 * _89.gust.x) * _89.wind.w;
    float _508 = _483 * (0.550000011920928955078125 + (0.449999988079071044921875 * sin((_491 - (dot(_474, _89.wind.xy) * 0.3499999940395355224609375)) + (_485 * 0.25))));
    float2 _556 = _468.xz + (_89.wind.xy * _508);
    _451.x = _556.x;
    _451.z = _556.y;
    _451.y -= ((0.25 * _508) * _508);
    float3 _577 = _451 + (float3(sin((((_491 * 2.7000000476837158203125) + (_485 * 1.89999997615814208984375)) + (in.pos.y * 2.2999999523162841796875)) + (in.pos.z * 1.7000000476837158203125)), 0.5 * sin(((_491 * 3.900000095367431640625) + (_485 * 2.2999999523162841796875)) + (in.pos.x * 2.900000095367431640625)), cos((((_491 * 3.099999904632568359375) + (_485 * 1.2999999523162841796875)) + (in.pos.y * 1.89999997615814208984375)) + (in.pos.x * 2.099999904632568359375))) * ((_483 * _89.gust.y) * 0.3499999940395355224609375));
    out.gl_Position = _89.view_proj * float4(_577, 1.0);
    out._entryPointOutput_world_pos = _577;
    out._entryPointOutput_world_normal = fast::normalize((instances_1._data[_373].normal_matrix * float4(in.normal, 0.0)).xyz);
    out._entryPointOutput_world_tangent = float4(fast::normalize((instances_1._data[_373].model * float4(in.tangent.xyz, 0.0)).xyz), in.tangent.w);
    out._entryPointOutput_uv = in.uv;
    out._entryPointOutput_tint = float4(instances_1._data[_373].color.xyz, 1.0);
    return out;
}
