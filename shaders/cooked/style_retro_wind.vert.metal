#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct WindInteractUniform
{
    float4x4 view_proj;
    uint4 first;
    float4 wind;
    float4 gust;
    float4 bend_params;
    float4 bend_spheres[4];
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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant WindInteractUniform& _153 [[buffer(0)]], constant RetroGrid& _657 [[buffer(1)]], const device instances& instances_1 [[buffer(2)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _836 = _153.first.x + gl_InstanceIndex;
    float _910 = fast::clamp(((in.sway.x * 65280.0) + (in.sway.y * 255.0)) * 1.525902189314365386962890625e-05, 0.0, 1.0);
    float4 _930 = instances_1._data[_836].model * float4(in.pos, 1.0);
    float3 _931 = _930.xyz;
    float4x4 _1488 = transpose(instances_1._data[_836].model);
    float4 _1490 = instances_1._data[_836].color;
    float3 _915 = _931;
    float2 _984 = float2(_1488[0].w, _1488[2].w);
    float _993 = ((_910 * _910) * _1490.w) * _153.wind.z;
    float _995 = dot(_984, float2(0.709999978542327880859375, 1.12999999523162841796875));
    float _1001 = (6.283185482025146484375 * _153.gust.x) * _153.wind.w;
    float _1018 = _993 * (0.550000011920928955078125 + (0.449999988079071044921875 * sin((_1001 - (dot(_984, _153.wind.xy) * 0.3499999940395355224609375)) + (_995 * 0.25))));
    float2 _1066 = _930.xz + (_153.wind.xy * _1018);
    _915.x = _1066.x;
    _915.z = _1066.y;
    _915.y -= ((0.25 * _1018) * _1018);
    float3 _1087 = _915 + (float3(sin((((_1001 * 2.7000000476837158203125) + (_995 * 1.89999997615814208984375)) + (in.pos.y * 2.2999999523162841796875)) + (in.pos.z * 1.7000000476837158203125)), 0.5 * sin(((_1001 * 3.900000095367431640625) + (_995 * 2.2999999523162841796875)) + (in.pos.x * 2.900000095367431640625)), cos((((_1001 * 3.099999904632568359375) + (_995 * 1.2999999523162841796875)) + (in.pos.y * 1.89999997615814208984375)) + (in.pos.x * 2.099999904632568359375))) * ((_993 * _153.gust.y) * 0.3499999940395355224609375));
    float4 _944 = _153.view_proj * float4(_1087, 1.0);
    float4 _1497 = instances_1._data[_836].color;
    float2 _1570;
    float3 _1571;
    float3 _1572;
    do
    {
        float2 _1463 = float2(0.0, 1.0);
        if (((_153.bend_params.w == 0.0) || (_910 <= 0.0)) || (in.pos.y <= _153.gust.z))
        {
            _1572 = float3(0.0);
            _1571 = float3(0.0);
            _1570 = _1463;
            break;
        }
        float3 _1134 = (instances_1._data[_836].model * float4(0.0, _153.gust.w, 0.0, 0.0)).xyz;
        float _1136 = length(_1134);
        if (_1136 < 9.9999997473787516355514526367188e-06)
        {
            _1572 = float3(0.0);
            _1571 = float3(0.0);
            _1570 = _1463;
            break;
        }
        float3 _1145 = _1134 / float3(_1136);
        float _1156 = fast::clamp((in.pos.y - _153.gust.z) / _153.gust.w, 0.0, 1.0) * _1136;
        float3 _1161 = _931 - (_1145 * _1156);
        float3 _1567;
        _1567 = float3(0.0);
        float3 _1218;
        for (int _1566 = 0; _1566 < int(_153.bend_params.w); _1567 = _1218, _1566++)
        {
            float4 _1098 = _153.bend_spheres[_1566];
            float3 _1176 = _1161 - _153.bend_spheres[_1566].xyz;
            float _1194 = fast::clamp(1.0 - (length(_1176 + (_1145 * fast::clamp(-dot(_1176, _1145), 0.0, _1136))) / fast::max(_1098.w, 9.9999997473787516355514526367188e-06)), 0.0, 1.0);
            float3 _1201 = _1176 - (_1145 * dot(_1176, _1145));
            _1218 = _1567 + ((_1201 * rsqrt(fast::max(dot(_1201, _1201), 9.9999999747524270787835121154785e-07))) * ((_1194 * _1194) * (3.0 - (2.0 * _1194))));
        }
        float _1224 = length(_1567);
        if (_1224 < 9.9999997473787516355514526367188e-06)
        {
            _1572 = float3(0.0);
            _1571 = float3(0.0);
            _1570 = _1463;
            break;
        }
        float3 _1233 = _1567 / float3(_1224);
        float _1253 = fast::min(_153.bend_params.y, (2.0 * (fast::min(_153.bend_params.x * fast::clamp(_1224, 0.0, 1.0), _153.bend_params.z) * _1497.w)) / _1136) * _910;
        if (_1253 < 9.9999997473787516355514526367188e-05)
        {
            _1572 = float3(0.0);
            _1571 = float3(0.0);
            _1570 = _1463;
            break;
        }
        _1463.x = sin(_1253);
        _1463.y = cos(_1253);
        _1572 = ((_1233 * (1.0 - _1463.y)) + (_1145 * (_1463.x - _1253))) * (_1156 / _1253);
        _1571 = cross(_1145, _1233);
        _1570 = _1463;
        break;
    } while(false);
    float2 _1528 = _1570;
    float4 _1577;
    float3 _1578;
    if (_1528.x > 0.0)
    {
        _1578 = _1087 + _1572;
        _1577 = _944 + (_153.view_proj * float4(_1572, 0.0));
    }
    else
    {
        _1578 = _1087;
        _1577 = _944;
    }
    float3 _865 = fast::normalize((instances_1._data[_836].normal_matrix * float4(in.normal, 0.0)).xyz);
    float2 _1533 = _1570;
    float3 _1579;
    do
    {
        if (_1533.x == 0.0)
        {
            _1579 = _865;
            break;
        }
        float3 _1304 = cross(_1571, _865);
        _1579 = (_865 + (_1304 * _1533.x)) + (cross(_1571, _1304) * (1.0 - _1533.y));
        break;
    } while(false);
    float4 _1356 = _1577;
    if (_1356.w > 9.9999997473787516355514526367188e-06)
    {
        float4 _1395 = _1356;
        float _1398 = _1356.w;
        float _1420 = _1356.w;
        float2 _1421 = (((floor(((((_1395.xy / float2(_1398)) * 0.5) + float2(0.5)) * _657.grid.xy) + float2(0.5)) * _657.grid.zw) * 2.0) - float2(1.0)) * _1420;
        _1356.x = _1421.x;
        _1356.y = _1421.y;
    }
    out.gl_Position = _1356;
    out._entryPointOutput_uv = in.uv;
    out._entryPointOutput_world_pos = _1578;
    out._entryPointOutput_world_normal = _1579;
    out._entryPointOutput_gouraud = float4(instances_1._data[_836].color.xyz, fast::clamp(dot(_1579, _657.key_light.xyz), 0.0, 1.0));
    return out;
}
