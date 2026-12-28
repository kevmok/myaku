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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant WindInteractUniform& _134 [[buffer(0)]], const device instances& instances_1 [[buffer(1)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _710 = _134.first.x + gl_InstanceIndex;
    float _784 = fast::clamp(((in.sway.x * 65280.0) + (in.sway.y * 255.0)) * 1.525902189314365386962890625e-05, 0.0, 1.0);
    float4 _804 = instances_1._data[_710].model * float4(in.pos, 1.0);
    float3 _805 = _804.xyz;
    float4x4 _1278 = transpose(instances_1._data[_710].model);
    float4 _1280 = instances_1._data[_710].color;
    float3 _789 = _805;
    float2 _858 = float2(_1278[0].w, _1278[2].w);
    float _867 = ((_784 * _784) * _1280.w) * _134.wind.z;
    float _869 = dot(_858, float2(0.709999978542327880859375, 1.12999999523162841796875));
    float _875 = (6.283185482025146484375 * _134.gust.x) * _134.wind.w;
    float _892 = _867 * (0.550000011920928955078125 + (0.449999988079071044921875 * sin((_875 - (dot(_858, _134.wind.xy) * 0.3499999940395355224609375)) + (_869 * 0.25))));
    float2 _940 = _804.xz + (_134.wind.xy * _892);
    _789.x = _940.x;
    _789.z = _940.y;
    _789.y -= ((0.25 * _892) * _892);
    float3 _961 = _789 + (float3(sin((((_875 * 2.7000000476837158203125) + (_869 * 1.89999997615814208984375)) + (in.pos.y * 2.2999999523162841796875)) + (in.pos.z * 1.7000000476837158203125)), 0.5 * sin(((_875 * 3.900000095367431640625) + (_869 * 2.2999999523162841796875)) + (in.pos.x * 2.900000095367431640625)), cos((((_875 * 3.099999904632568359375) + (_869 * 1.2999999523162841796875)) + (in.pos.y * 1.89999997615814208984375)) + (in.pos.x * 2.099999904632568359375))) * ((_867 * _134.gust.y) * 0.3499999940395355224609375));
    float4 _818 = _134.view_proj * float4(_961, 1.0);
    float4 _1287 = instances_1._data[_710].color;
    float2 _1352;
    float3 _1353;
    float3 _1354;
    do
    {
        float2 _1253 = float2(0.0, 1.0);
        if (((_134.bend_params.w == 0.0) || (_784 <= 0.0)) || (in.pos.y <= _134.gust.z))
        {
            _1354 = float3(0.0);
            _1353 = float3(0.0);
            _1352 = _1253;
            break;
        }
        float3 _1008 = (instances_1._data[_710].model * float4(0.0, _134.gust.w, 0.0, 0.0)).xyz;
        float _1010 = length(_1008);
        if (_1010 < 9.9999997473787516355514526367188e-06)
        {
            _1354 = float3(0.0);
            _1353 = float3(0.0);
            _1352 = _1253;
            break;
        }
        float3 _1019 = _1008 / float3(_1010);
        float _1030 = fast::clamp((in.pos.y - _134.gust.z) / _134.gust.w, 0.0, 1.0) * _1010;
        float3 _1035 = _805 - (_1019 * _1030);
        float3 _1349;
        _1349 = float3(0.0);
        float3 _1092;
        for (int _1348 = 0; _1348 < int(_134.bend_params.w); _1349 = _1092, _1348++)
        {
            float4 _972 = _134.bend_spheres[_1348];
            float3 _1050 = _1035 - _134.bend_spheres[_1348].xyz;
            float _1068 = fast::clamp(1.0 - (length(_1050 + (_1019 * fast::clamp(-dot(_1050, _1019), 0.0, _1010))) / fast::max(_972.w, 9.9999997473787516355514526367188e-06)), 0.0, 1.0);
            float3 _1075 = _1050 - (_1019 * dot(_1050, _1019));
            _1092 = _1349 + ((_1075 * rsqrt(fast::max(dot(_1075, _1075), 9.9999999747524270787835121154785e-07))) * ((_1068 * _1068) * (3.0 - (2.0 * _1068))));
        }
        float _1098 = length(_1349);
        if (_1098 < 9.9999997473787516355514526367188e-06)
        {
            _1354 = float3(0.0);
            _1353 = float3(0.0);
            _1352 = _1253;
            break;
        }
        float3 _1107 = _1349 / float3(_1098);
        float _1127 = fast::min(_134.bend_params.y, (2.0 * (fast::min(_134.bend_params.x * fast::clamp(_1098, 0.0, 1.0), _134.bend_params.z) * _1287.w)) / _1010) * _784;
        if (_1127 < 9.9999997473787516355514526367188e-05)
        {
            _1354 = float3(0.0);
            _1353 = float3(0.0);
            _1352 = _1253;
            break;
        }
        _1253.x = sin(_1127);
        _1253.y = cos(_1127);
        _1354 = ((_1107 * (1.0 - _1253.y)) + (_1019 * (_1253.x - _1127))) * (_1030 / _1127);
        _1353 = cross(_1019, _1107);
        _1352 = _1253;
        break;
    } while(false);
    float2 _1318 = _1352;
    float4 _1359;
    float3 _1360;
    if (_1318.x > 0.0)
    {
        _1360 = _961 + _1354;
        _1359 = _818 + (_134.view_proj * float4(_1354, 0.0));
    }
    else
    {
        _1360 = _961;
        _1359 = _818;
    }
    float3 _739 = fast::normalize((instances_1._data[_710].normal_matrix * float4(in.normal, 0.0)).xyz);
    float2 _1323 = _1352;
    float3 _1361;
    do
    {
        if (_1323.x == 0.0)
        {
            _1361 = _739;
            break;
        }
        float3 _1178 = cross(_1353, _739);
        _1361 = (_739 + (_1178 * _1323.x)) + (cross(_1353, _1178) * (1.0 - _1323.y));
        break;
    } while(false);
    float3 _753 = fast::normalize((instances_1._data[_710].model * float4(in.tangent.xyz, 0.0)).xyz);
    float2 _1330 = _1352;
    float3 _1362;
    do
    {
        if (_1330.x == 0.0)
        {
            _1362 = _753;
            break;
        }
        float3 _1211 = cross(_1353, _753);
        _1362 = (_753 + (_1211 * _1330.x)) + (cross(_1353, _1211) * (1.0 - _1330.y));
        break;
    } while(false);
    out.gl_Position = _1359;
    out._entryPointOutput_world_pos = _1360;
    out._entryPointOutput_world_normal = _1361;
    out._entryPointOutput_world_tangent = float4(_1362, in.tangent.w);
    out._entryPointOutput_uv = in.uv;
    out._entryPointOutput_tint = float4(instances_1._data[_710].color.xyz, 1.0);
    return out;
}
