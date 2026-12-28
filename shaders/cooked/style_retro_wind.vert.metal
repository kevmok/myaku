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

struct RetroGrid
{
    float4 grid;
    float4 key_light;
};

struct vs_main_out
{
    float2 _entryPointOutput_uv [[user(locn0)]];
    float3 _entryPointOutput_world_pos [[user(locn1)]];
    float3 _entryPointOutput_world_normal [[user(locn2)]];
    float4 _entryPointOutput_gouraud [[user(locn3)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
    float3 normal [[attribute(1)]];
    float2 uv [[attribute(2)]];
    float4 sway [[attribute(4)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant WindBatchUniform& _108 [[buffer(0)]], constant RetroGrid& _342 [[buffer(1)]], const device instances& instances_1 [[buffer(2)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _502 = _108.first.x + gl_InstanceIndex;
    float _579 = fast::clamp(((in.sway.x * 65280.0) + (in.sway.y * 255.0)) * 1.525902189314365386962890625e-05, 0.0, 1.0);
    float4x4 _813 = transpose(instances_1._data[_502].model);
    float4 _815 = instances_1._data[_502].color;
    float4 _597 = instances_1._data[_502].model * float4(in.pos, 1.0);
    float3 _580 = _597.xyz;
    float2 _603 = float2(_813[0].w, _813[2].w);
    float _612 = ((_579 * _579) * _815.w) * _108.wind.z;
    float _614 = dot(_603, float2(0.709999978542327880859375, 1.12999999523162841796875));
    float _620 = (6.283185482025146484375 * _108.gust.x) * _108.wind.w;
    float _637 = _612 * (0.550000011920928955078125 + (0.449999988079071044921875 * sin((_620 - (dot(_603, _108.wind.xy) * 0.3499999940395355224609375)) + (_614 * 0.25))));
    float2 _685 = _597.xz + (_108.wind.xy * _637);
    _580.x = _685.x;
    _580.z = _685.y;
    _580.y -= ((0.25 * _637) * _637);
    float3 _706 = _580 + (float3(sin((((_620 * 2.7000000476837158203125) + (_614 * 1.89999997615814208984375)) + (in.pos.y * 2.2999999523162841796875)) + (in.pos.z * 1.7000000476837158203125)), 0.5 * sin(((_620 * 3.900000095367431640625) + (_614 * 2.2999999523162841796875)) + (in.pos.x * 2.900000095367431640625)), cos((((_620 * 3.099999904632568359375) + (_614 * 1.2999999523162841796875)) + (in.pos.y * 1.89999997615814208984375)) + (in.pos.x * 2.099999904632568359375))) * ((_612 * _108.gust.y) * 0.3499999940395355224609375));
    float3 _538 = fast::normalize((instances_1._data[_502].normal_matrix * float4(in.normal, 0.0)).xyz);
    float4 _708 = _108.view_proj * float4(_706, 1.0);
    if (_708.w > 9.9999997473787516355514526367188e-06)
    {
        float4 _747 = _708;
        float _750 = _708.w;
        float _772 = _708.w;
        float2 _773 = (((floor(((((_747.xy / float2(_750)) * 0.5) + float2(0.5)) * _342.grid.xy) + float2(0.5)) * _342.grid.zw) * 2.0) - float2(1.0)) * _772;
        _708.x = _773.x;
        _708.y = _773.y;
    }
    out.gl_Position = _708;
    out._entryPointOutput_uv = in.uv;
    out._entryPointOutput_world_pos = _706;
    out._entryPointOutput_world_normal = _538;
    out._entryPointOutput_gouraud = float4(instances_1._data[_502].color.xyz, fast::clamp(dot(_538, _342.key_light.xyz), 0.0, 1.0));
    return out;
}
