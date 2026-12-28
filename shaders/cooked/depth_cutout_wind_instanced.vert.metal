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
    float2 _entryPointOutput_uv [[user(locn0)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 pos [[attribute(0)]];
    float2 uv [[attribute(1)]];
    float4 sway [[attribute(2)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant WindInteractUniform& _102 [[buffer(0)]], const device instances& instances_1 [[buffer(1)]], uint gl_InstanceIndex [[instance_id]])
{
    vs_main_out out = {};
    uint _606 = _102.first.x + gl_InstanceIndex;
    float _635 = fast::clamp(((in.sway.x * 65280.0) + (in.sway.y * 255.0)) * 1.525902189314365386962890625e-05, 0.0, 1.0);
    float4 _670 = instances_1._data[_606].model * float4(in.pos, 1.0);
    float3 _671 = _670.xyz;
    float4x4 _1078 = transpose(instances_1._data[_606].model);
    float4 _1080 = instances_1._data[_606].color;
    float3 _655 = _671;
    float2 _724 = float2(_1078[0].w, _1078[2].w);
    float _733 = ((_635 * _635) * _1080.w) * _102.wind.z;
    float _735 = dot(_724, float2(0.709999978542327880859375, 1.12999999523162841796875));
    float _741 = (6.283185482025146484375 * _102.gust.x) * _102.wind.w;
    float _758 = _733 * (0.550000011920928955078125 + (0.449999988079071044921875 * sin((_741 - (dot(_724, _102.wind.xy) * 0.3499999940395355224609375)) + (_735 * 0.25))));
    float2 _806 = _670.xz + (_102.wind.xy * _758);
    _655.x = _806.x;
    _655.z = _806.y;
    _655.y -= ((0.25 * _758) * _758);
    float4 _684 = _102.view_proj * float4(_655 + (float3(sin((((_741 * 2.7000000476837158203125) + (_735 * 1.89999997615814208984375)) + (in.pos.y * 2.2999999523162841796875)) + (in.pos.z * 1.7000000476837158203125)), 0.5 * sin(((_741 * 3.900000095367431640625) + (_735 * 2.2999999523162841796875)) + (in.pos.x * 2.900000095367431640625)), cos((((_741 * 3.099999904632568359375) + (_735 * 1.2999999523162841796875)) + (in.pos.y * 1.89999997615814208984375)) + (in.pos.x * 2.099999904632568359375))) * ((_733 * _102.gust.y) * 0.3499999940395355224609375)), 1.0);
    float4 _1087 = instances_1._data[_606].color;
    float2 _1122;
    float3 _1124;
    do
    {
        float2 _1053 = float2(0.0, 1.0);
        if (((_102.bend_params.w == 0.0) || (_635 <= 0.0)) || (in.pos.y <= _102.gust.z))
        {
            _1124 = float3(0.0);
            _1122 = _1053;
            break;
        }
        float3 _874 = (instances_1._data[_606].model * float4(0.0, _102.gust.w, 0.0, 0.0)).xyz;
        float _876 = length(_874);
        if (_876 < 9.9999997473787516355514526367188e-06)
        {
            _1124 = float3(0.0);
            _1122 = _1053;
            break;
        }
        float3 _885 = _874 / float3(_876);
        float _896 = fast::clamp((in.pos.y - _102.gust.z) / _102.gust.w, 0.0, 1.0) * _876;
        float3 _901 = _671 - (_885 * _896);
        float3 _1119;
        _1119 = float3(0.0);
        float3 _958;
        for (int _1118 = 0; _1118 < int(_102.bend_params.w); _1119 = _958, _1118++)
        {
            float4 _838 = _102.bend_spheres[_1118];
            float3 _916 = _901 - _102.bend_spheres[_1118].xyz;
            float _934 = fast::clamp(1.0 - (length(_916 + (_885 * fast::clamp(-dot(_916, _885), 0.0, _876))) / fast::max(_838.w, 9.9999997473787516355514526367188e-06)), 0.0, 1.0);
            float3 _941 = _916 - (_885 * dot(_916, _885));
            _958 = _1119 + ((_941 * rsqrt(fast::max(dot(_941, _941), 9.9999999747524270787835121154785e-07))) * ((_934 * _934) * (3.0 - (2.0 * _934))));
        }
        float _964 = length(_1119);
        if (_964 < 9.9999997473787516355514526367188e-06)
        {
            _1124 = float3(0.0);
            _1122 = _1053;
            break;
        }
        float _993 = fast::min(_102.bend_params.y, (2.0 * (fast::min(_102.bend_params.x * fast::clamp(_964, 0.0, 1.0), _102.bend_params.z) * _1087.w)) / _876) * _635;
        if (_993 < 9.9999997473787516355514526367188e-05)
        {
            _1124 = float3(0.0);
            _1122 = _1053;
            break;
        }
        _1053.x = sin(_993);
        _1053.y = cos(_993);
        _1124 = (((_1119 / float3(_964)) * (1.0 - _1053.y)) + (_885 * (_1053.x - _993))) * (_896 / _993);
        _1122 = _1053;
        break;
    } while(false);
    float2 _1096 = _1122;
    float4 _1127;
    if (_1096.x > 0.0)
    {
        _1127 = _684 + (_102.view_proj * float4(_1124, 0.0));
    }
    else
    {
        _1127 = _684;
    }
    out.gl_Position = _1127;
    out._entryPointOutput_uv = in.uv;
    return out;
}
