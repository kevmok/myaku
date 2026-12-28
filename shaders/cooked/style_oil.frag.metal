#pragma clang diagnostic ignored "-Wmissing-prototypes"
#pragma clang diagnostic ignored "-Wmissing-braces"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

template<typename T, uint Num>
struct spvUnsafeArray
{
    T elements[Num ? Num : 1];

    thread T& operator [] (size_t pos) thread
    {
        return elements[pos];
    }
    constexpr const thread T& operator [] (size_t pos) const thread
    {
        return elements[pos];
    }

    device T& operator [] (size_t pos) device
    {
        return elements[pos];
    }
    constexpr const device T& operator [] (size_t pos) const device
    {
        return elements[pos];
    }

    constexpr const constant T& operator [] (size_t pos) const constant
    {
        return elements[pos];
    }

    threadgroup T& operator [] (size_t pos) threadgroup
    {
        return elements[pos];
    }
    constexpr const threadgroup T& operator [] (size_t pos) const threadgroup
    {
        return elements[pos];
    }
};

struct Brush
{
    float4 brush;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant Brush& _355 [[buffer(0)]], texture2d<float> source_tex [[texture(0)]], texture2d<float> tensor_tex [[texture(1)]], sampler color_sampler [[sampler(0)]], sampler tensor_sampler [[sampler(1)]])
{
    fs_main_out out = {};
    float4 _1125;
    do
    {
        float3 _607 = tensor_tex.sample(tensor_sampler, in.uv, level(0.0)).xyz;
        float _659 = _607.x + _607.z;
        if (_659 < 9.9999999747524270787835121154785e-07)
        {
            _1125 = float4(source_tex.sample(color_sampler, in.uv, level(0.0)).xyz, 1.0);
            break;
        }
        float _683 = length(float2(_607.x - _607.z, 2.0 * _607.y));
        float2 _695 = float2((0.5 * (_659 + _683)) - _607.x, -_607.y);
        float2 _703 = select(float2(0.0, 1.0), fast::normalize(_695), bool2(dot(_695, _695) > 9.9999998245167004418121337039338e-15));
        float2 _611 = _703;
        float _710 = 1.0 + (1.2799999713897705078125 * fast::clamp(_683 / (_659 + 0.00011999999696854501962661743164062), 0.0, 1.0));
        float2 _713 = _703 * _710;
        float2 _722 = float2(-_611.y, _611.x) / float2(_710);
        spvUnsafeArray<float4, 8> _616;
        _616[0] = float4(0.0);
        spvUnsafeArray<float3, 8> _617;
        _617[0] = float3(0.0);
        _616[1] = float4(0.0);
        _617[1] = float3(0.0);
        _616[2] = float4(0.0);
        _617[2] = float3(0.0);
        _616[3] = float4(0.0);
        _617[3] = float3(0.0);
        _616[4] = float4(0.0);
        _617[4] = float3(0.0);
        _616[5] = float4(0.0);
        _617[5] = float3(0.0);
        _616[6] = float4(0.0);
        _617[6] = float3(0.0);
        _616[7] = float4(0.0);
        _617[7] = float3(0.0);
        for (int _1115 = -3; _1115 <= 3; _1115++)
        {
            for (int _1118 = -3; _1118 <= 3; _1118++)
            {
                if (((_1118 * _1118) + (_1115 * _1115)) > 11)
                {
                    continue;
                }
                float3 _999;
                float2 _762 = float2(float(_1118), float(_1115)) * float2(0.15060241520404815673828125);
                float2 _620 = _762;
                float3 _787 = source_tex.sample(color_sampler, (in.uv + ((((_713 * _620.x) + (_722 * _620.y)) * (2.0 * _355.brush.w)) * _355.brush.xy)), level(0.0)).xyz;
                do
                {
                    float3 _988 = fast::clamp(_787, float3(0.0), float3(1.0));
                    _999 = mix(_988 * 12.9200000762939453125, (powr(_988, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _988));
                    break;
                } while(false);
                float3 _972 = select(_999, _787, bool3(_355.brush.z > 0.5));
                float2 _626 = _762;
                float2 _1002 = float2(0.3499999940395355224609375) - ((_762 * 3.769999980926513671875) * _762);
                float4 _1033 = fast::max(float4(0.0), float4(_1002.x + _626.y, _1002.y - _626.x, _1002.x - _626.y, _1002.y + _626.x));
                float4 _1036 = _1033 * _1033;
                float4 _625 = _1036;
                float2 _804 = float2(_620.x - _620.y, _620.x + _620.y) * 0.707106769084930419921875;
                float2 _628 = _804;
                float2 _1037 = float2(0.3499999940395355224609375) - ((_804 * 3.769999980926513671875) * _804);
                float4 _1068 = fast::max(float4(0.0), float4(_1037.x + _628.y, _1037.y - _628.x, _1037.x - _628.y, _1037.y + _628.x));
                float4 _1071 = _1068 * _1068;
                float4 _627 = _1071;
                float _816 = exp((-3.125) * dot(_762, _762)) / fast::max(dot(_1036 + _1071, float4(1.0)), 9.9999999747524270787835121154785e-07);
                float _826 = _625.x * _816;
                float _831 = _627.x * _816;
                _616[0] += (float4(_972, 1.0) * _826);
                _616[1] += (float4(_972, 1.0) * _831);
                _617[0] += ((_972 * _972) * _826);
                _617[1] += ((_972 * _972) * _831);
                float _1385 = _625.y * _816;
                float _1388 = _627.y * _816;
                _616[2] += (float4(_972, 1.0) * _1385);
                _616[3] += (float4(_972, 1.0) * _1388);
                _617[2] += ((_972 * _972) * _1385);
                _617[3] += ((_972 * _972) * _1388);
                float _1434 = _625.z * _816;
                float _1437 = _627.z * _816;
                _616[4] += (float4(_972, 1.0) * _1434);
                _616[5] += (float4(_972, 1.0) * _1437);
                _617[4] += ((_972 * _972) * _1434);
                _617[5] += ((_972 * _972) * _1437);
                float _1483 = _625.w * _816;
                float _1486 = _627.w * _816;
                _616[6] += (float4(_972, 1.0) * _1483);
                _616[7] += (float4(_972, 1.0) * _1486);
                _617[6] += ((_972 * _972) * _1483);
                _617[7] += ((_972 * _972) * _1486);
            }
        }
        float4 _633 = float4(0.0);
        float _903 = 1.0 / fast::max(_616[0].w, 9.9999999747524270787835121154785e-07);
        float3 _909 = _616[0].xyz * _903;
        float _921 = dot(abs((_617[0] * _903) - (_909 * _909)), float3(1.0));
        float _1592 = _921 * _921;
        _633 += (float4(_909, 1.0) * (1.0 / (1.0 + (332150624.0 * (_1592 * _1592)))));
        float _1148 = 1.0 / fast::max(_616[1].w, 9.9999999747524270787835121154785e-07);
        float3 _1152 = _616[1].xyz * _1148;
        float _1159 = dot(abs((_617[1] * _1148) - (_1152 * _1152)), float3(1.0));
        float _1595 = _1159 * _1159;
        _633 += (float4(_1152, 1.0) * (1.0 / (1.0 + (332150624.0 * (_1595 * _1595)))));
        float _1182 = 1.0 / fast::max(_616[2].w, 9.9999999747524270787835121154785e-07);
        float3 _1186 = _616[2].xyz * _1182;
        float _1193 = dot(abs((_617[2] * _1182) - (_1186 * _1186)), float3(1.0));
        float _1597 = _1193 * _1193;
        _633 += (float4(_1186, 1.0) * (1.0 / (1.0 + (332150624.0 * (_1597 * _1597)))));
        float _1216 = 1.0 / fast::max(_616[3].w, 9.9999999747524270787835121154785e-07);
        float3 _1220 = _616[3].xyz * _1216;
        float _1227 = dot(abs((_617[3] * _1216) - (_1220 * _1220)), float3(1.0));
        float _1599 = _1227 * _1227;
        _633 += (float4(_1220, 1.0) * (1.0 / (1.0 + (332150624.0 * (_1599 * _1599)))));
        float _1250 = 1.0 / fast::max(_616[4].w, 9.9999999747524270787835121154785e-07);
        float3 _1254 = _616[4].xyz * _1250;
        float _1261 = dot(abs((_617[4] * _1250) - (_1254 * _1254)), float3(1.0));
        float _1601 = _1261 * _1261;
        _633 += (float4(_1254, 1.0) * (1.0 / (1.0 + (332150624.0 * (_1601 * _1601)))));
        float _1284 = 1.0 / fast::max(_616[5].w, 9.9999999747524270787835121154785e-07);
        float3 _1288 = _616[5].xyz * _1284;
        float _1295 = dot(abs((_617[5] * _1284) - (_1288 * _1288)), float3(1.0));
        float _1603 = _1295 * _1295;
        _633 += (float4(_1288, 1.0) * (1.0 / (1.0 + (332150624.0 * (_1603 * _1603)))));
        float _1318 = 1.0 / fast::max(_616[6].w, 9.9999999747524270787835121154785e-07);
        float3 _1322 = _616[6].xyz * _1318;
        float _1329 = dot(abs((_617[6] * _1318) - (_1322 * _1322)), float3(1.0));
        float _1605 = _1329 * _1329;
        _633 += (float4(_1322, 1.0) * (1.0 / (1.0 + (332150624.0 * (_1605 * _1605)))));
        float _1352 = 1.0 / fast::max(_616[7].w, 9.9999999747524270787835121154785e-07);
        float3 _1356 = _616[7].xyz * _1352;
        float _1363 = dot(abs((_617[7] * _1352) - (_1356 * _1356)), float3(1.0));
        float _1607 = _1363 * _1363;
        _633 += (float4(_1356, 1.0) * (1.0 / (1.0 + (332150624.0 * (_1607 * _1607)))));
        float3 _950 = _633.xyz / float3(fast::max(_633.w, 9.9999999600419720025001879548654e-13));
        float3 _1117;
        do
        {
            float3 _1094 = fast::clamp(mix(float3(dot(_950, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875))), _950, float3(1.0750000476837158203125)), float3(0.0), float3(1.0));
            if (_355.brush.z > 0.5)
            {
                _1117 = _1094;
                break;
            }
            _1117 = mix(_1094 * float3(0.077399380505084991455078125), powr((_1094 + float3(0.054999999701976776123046875)) * float3(0.947867333889007568359375), float3(2.400000095367431640625)), step(float3(0.040449999272823333740234375), _1094));
            break;
        } while(false);
        _1125 = float4(_1117, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _1125;
    return out;
}
