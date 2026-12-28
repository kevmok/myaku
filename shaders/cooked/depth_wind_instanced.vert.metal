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
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
    float4 sway [[attribute(1)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant WindInteractUniform& _100 [[buffer(0)]], const device instances& instances_1 [[buffer(1)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _584 = _100.first.x + gl_InstanceIndex;
    float _609 = fast::clamp(((in.sway.x * 65280.0) + (in.sway.y * 255.0)) * 1.525902189314365386962890625e-05, 0.0, 1.0);
    float4 _644 = instances_1._data[_584].model * float4(in.pos, 1.0);
    float3 _645 = _644.xyz;
    float4x4 _1052 = transpose(instances_1._data[_584].model);
    float4 _1054 = instances_1._data[_584].color;
    float3 _629 = _645;
    float2 _698 = float2(_1052[0].w, _1052[2].w);
    float _707 = ((_609 * _609) * _1054.w) * _100.wind.z;
    float _709 = dot(_698, float2(0.709999978542327880859375, 1.12999999523162841796875));
    float _715 = (6.283185482025146484375 * _100.gust.x) * _100.wind.w;
    float _732 = _707 * (0.550000011920928955078125 + (0.449999988079071044921875 * sin((_715 - (dot(_698, _100.wind.xy) * 0.3499999940395355224609375)) + (_709 * 0.25))));
    float2 _780 = _644.xz + (_100.wind.xy * _732);
    _629.x = _780.x;
    _629.z = _780.y;
    _629.y -= ((0.25 * _732) * _732);
    float4 _658 = _100.view_proj * float4(_629 + (float3(sin((((_715 * 2.7000000476837158203125) + (_709 * 1.89999997615814208984375)) + (in.pos.y * 2.2999999523162841796875)) + (in.pos.z * 1.7000000476837158203125)), 0.5 * sin(((_715 * 3.900000095367431640625) + (_709 * 2.2999999523162841796875)) + (in.pos.x * 2.900000095367431640625)), cos((((_715 * 3.099999904632568359375) + (_709 * 1.2999999523162841796875)) + (in.pos.y * 1.89999997615814208984375)) + (in.pos.x * 2.099999904632568359375))) * ((_707 * _100.gust.y) * 0.3499999940395355224609375)), 1.0);
    float4 _1061 = instances_1._data[_584].color;
    float2 _1087;
    float3 _1089;
    do
    {
        float2 _1027 = float2(0.0, 1.0);
        if (((_100.bend_params.w == 0.0) || (_609 <= 0.0)) || (in.pos.y <= _100.gust.z))
        {
            _1089 = float3(0.0);
            _1087 = _1027;
            break;
        }
        float3 _848 = (instances_1._data[_584].model * float4(0.0, _100.gust.w, 0.0, 0.0)).xyz;
        float _850 = length(_848);
        if (_850 < 9.9999997473787516355514526367188e-06)
        {
            _1089 = float3(0.0);
            _1087 = _1027;
            break;
        }
        float3 _859 = _848 / float3(_850);
        float _870 = fast::clamp((in.pos.y - _100.gust.z) / _100.gust.w, 0.0, 1.0) * _850;
        float3 _875 = _645 - (_859 * _870);
        float3 _1084;
        _1084 = float3(0.0);
        float3 _932;
        for (int _1083 = 0; _1083 < int(_100.bend_params.w); _1084 = _932, _1083++)
        {
            float4 _812 = _100.bend_spheres[_1083];
            float3 _890 = _875 - _100.bend_spheres[_1083].xyz;
            float _908 = fast::clamp(1.0 - (length(_890 + (_859 * fast::clamp(-dot(_890, _859), 0.0, _850))) / fast::max(_812.w, 9.9999997473787516355514526367188e-06)), 0.0, 1.0);
            float3 _915 = _890 - (_859 * dot(_890, _859));
            _932 = _1084 + ((_915 * rsqrt(fast::max(dot(_915, _915), 9.9999999747524270787835121154785e-07))) * ((_908 * _908) * (3.0 - (2.0 * _908))));
        }
        float _938 = length(_1084);
        if (_938 < 9.9999997473787516355514526367188e-06)
        {
            _1089 = float3(0.0);
            _1087 = _1027;
            break;
        }
        float _967 = fast::min(_100.bend_params.y, (2.0 * (fast::min(_100.bend_params.x * fast::clamp(_938, 0.0, 1.0), _100.bend_params.z) * _1061.w)) / _850) * _609;
        if (_967 < 9.9999997473787516355514526367188e-05)
        {
            _1089 = float3(0.0);
            _1087 = _1027;
            break;
        }
        _1027.x = sin(_967);
        _1027.y = cos(_967);
        _1089 = (((_1084 / float3(_938)) * (1.0 - _1027.y)) + (_859 * (_1027.x - _967))) * (_870 / _967);
        _1087 = _1027;
        break;
    } while(false);
    float2 _1070 = _1087;
    float4 _1092;
    if (_1070.x > 0.0)
    {
        _1092 = _658 + (_100.view_proj * float4(_1089, 0.0));
    }
    else
    {
        _1092 = _658;
    }
    out.gl_Position = _1092;
    return out;
}
