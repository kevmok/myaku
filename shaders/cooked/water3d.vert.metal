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

struct WaterVertUniform
{
    float4x4 view_proj;
    float4 extent;
    float4 level_wave;
    uint4 grid;
    float4 adaptive_focus;
    uint4 pulse_meta;
    float4 pulse_pos_amp[8];
    float4 pulse_phase_decay[8];
};

constant spvUnsafeArray<float, 4> _106 = spvUnsafeArray<float, 4>({ 14.0, 7.80000019073486328125, 4.30000019073486328125, 2.5 });
constant spvUnsafeArray<float, 4> _124 = spvUnsafeArray<float, 4>({ 0.4199999868869781494140625, 0.2800000011920928955078125, 0.180000007152557373046875, 0.119999997317790985107421875 });
constant spvUnsafeArray<float, 4> _139 = spvUnsafeArray<float, 4>({ 0.2199999988079071044921875, 0.20000000298023223876953125, 0.1599999964237213134765625, 0.14000000059604644775390625 });
constant spvUnsafeArray<float2, 4> _166 = spvUnsafeArray<float2, 4>({ float2(0.865999996662139892578125, 0.5), float2(-0.55470001697540283203125, 0.832099974155426025390625), float2(0.274699985980987548828125, -0.961499989032745361328125), float2(-0.919099986553192138671875, -0.3939000070095062255859375) });
constant spvUnsafeArray<uint2, 6> _855 = spvUnsafeArray<uint2, 6>({ uint2(0u), uint2(1u), uint2(1u, 0u), uint2(0u), uint2(0u, 1u), uint2(1u) });

struct vs_main_out
{
    float3 _entryPointOutput_world_pos [[user(locn0)]];
    float2 _entryPointOutput_wave_meta [[user(locn1)]];
    float2 _entryPointOutput_base_xz [[user(locn2)]];
    float4 gl_Position [[position]];
};

vertex vs_main_out vs_main(constant WaterVertUniform& _813 [[buffer(0)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    uint _1092 = gl_VertexIndex / 6u;
    uint2 _1068 = uint2(_1092 % _813.grid.x, _1092 / _813.grid.x);
    if (_813.grid.z != 0u)
    {
        _1068.x = (_813.grid.x - 1u) - _1068.x;
    }
    if (_813.grid.w != 0u)
    {
        _1068.y = (_813.grid.y - 1u) - _1068.y;
    }
    float2 _1069 = float2(_1068 + _855[gl_VertexIndex % 6u]) / float2(_813.grid.xy);
    float _2484;
    do
    {
        float _1271 = fast::clamp(_813.level_wave.w, 0.0, 0.85000002384185791015625);
        if (_1271 <= 9.9999997473787516355514526367188e-06)
        {
            _2484 = _1069.x;
            break;
        }
        float _1278 = fast::clamp(_813.adaptive_focus.x, 0.0, 1.0);
        if ((_1069.x <= _1278) && (_1278 > 9.9999997473787516355514526367188e-06))
        {
            float _1288 = _1278 - _1069.x;
            float _1290 = _1288 / _1278;
            _2484 = _1278 - (_1288 * ((1.0 - _1271) + ((_1271 * _1290) * _1290)));
            break;
        }
        if ((_1069.x > _1278) && (_1278 < 0.999989986419677734375))
        {
            float _1318 = (_1069.x - _1278) / (1.0 - _1278);
            _2484 = _1278 + (((1.0 - _1278) * _1318) * ((1.0 - _1271) + ((_1271 * _1318) * _1318)));
            break;
        }
        _2484 = _1069.x;
        break;
    } while(false);
    _1069.x = _2484;
    float _2485;
    do
    {
        float _1348 = fast::clamp(_813.level_wave.w, 0.0, 0.85000002384185791015625);
        if (_1348 <= 9.9999997473787516355514526367188e-06)
        {
            _2485 = _1069.y;
            break;
        }
        float _1355 = fast::clamp(_813.adaptive_focus.y, 0.0, 1.0);
        if ((_1069.y <= _1355) && (_1355 > 9.9999997473787516355514526367188e-06))
        {
            float _1365 = _1355 - _1069.y;
            float _1367 = _1365 / _1355;
            _2485 = _1355 - (_1365 * ((1.0 - _1348) + ((_1348 * _1367) * _1367)));
            break;
        }
        if ((_1069.y > _1355) && (_1355 < 0.999989986419677734375))
        {
            float _1395 = (_1069.y - _1355) / (1.0 - _1355);
            _2485 = _1355 + (((1.0 - _1355) * _1395) * ((1.0 - _1348) + ((_1348 * _1395) * _1395)));
            break;
        }
        _2485 = _1069.y;
        break;
    } while(false);
    _1069.y = _2485;
    float2 _1161 = mix(_813.extent.xy, _813.extent.zw, _1069);
    float2 _1077 = _1161;
    float _2492;
    float3 _2494;
    do
    {
        if (_813.level_wave.y <= 9.9999997473787516355514526367188e-06)
        {
            _2494 = float3(0.0);
            _2492 = 0.0;
            break;
        }
        float3 _1418 = float3(0.0);
        float _2489;
        float _2490;
        float _2491;
        _2491 = 0.0;
        _2490 = 1.0;
        _2489 = 1.0;
        float _1591;
        float _1600;
        float _1609;
        for (int _2486 = 0; _2486 < 4; _2491 = _1609, _2490 = _1600, _2489 = _1591, _2486++)
        {
            float _1460 = 6.283185482025146484375 / _106[_2486];
            float _1468 = _813.level_wave.y * _124[_2486];
            float _1471 = _1460 * _1468;
            float _1479 = fast::min(_139[_2486], 0.85000002384185791015625 / fast::max(_1471 * 4.0, 9.9999997473787516355514526367188e-05));
            float2 _1433 = _166[_2486];
            float _1493 = (_1460 * dot(_166[_2486], _1161)) + ((sqrt(1.5613100528717041015625 * _106[_2486]) * _1460) * _813.level_wave.z);
            float _1495 = sin(_1493);
            float _1497 = cos(_1493);
            _1418.x += (((_1479 * _1468) * _1433.x) * _1497);
            _1418.y += (_1468 * _1495);
            _1418.z += (((_1479 * _1468) * _1433.y) * _1497);
            float _1533 = (_1479 * _1471) * _1495;
            _1591 = _2489 - ((_1433.x * _1433.x) * _1533);
            _1600 = _2490 - ((_1433.y * _1433.y) * _1533);
            _1609 = _2491 - ((_1433.x * _1433.y) * _1533);
        }
        _2494 = _1418;
        _2492 = fast::clamp(1.0 - ((_2489 * _2490) - (_2491 * _2491)), 0.0, 1.0);
        break;
    } while(false);
    float3 _2452 = _2494;
    if (_813.pulse_meta.x > 0u)
    {
        float2 _1176 = _1161 + _2452.xz;
        uint4 _1085 = _813.pulse_meta;
        spvUnsafeArray<float4, 8> _1086;
        _1086[0] = _813.pulse_pos_amp[0u];
        _1086[1] = _813.pulse_pos_amp[1u];
        _1086[2] = _813.pulse_pos_amp[2u];
        _1086[3] = _813.pulse_pos_amp[3u];
        _1086[4] = _813.pulse_pos_amp[4u];
        _1086[5] = _813.pulse_pos_amp[5u];
        _1086[6] = _813.pulse_pos_amp[6u];
        _1086[7] = _813.pulse_pos_amp[7u];
        spvUnsafeArray<float4, 8> _1087;
        _1087[0] = _813.pulse_phase_decay[0u];
        _1087[1] = _813.pulse_phase_decay[1u];
        _1087[2] = _813.pulse_phase_decay[2u];
        _1087[3] = _813.pulse_phase_decay[3u];
        _1087[4] = _813.pulse_phase_decay[4u];
        _1087[5] = _813.pulse_phase_decay[5u];
        _1087[6] = _813.pulse_phase_decay[6u];
        _1087[7] = _813.pulse_phase_decay[7u];
        float _2513;
        do
        {
            if (_1085.x == 0u)
            {
                _2513 = 0.0;
                break;
            }
            uint _1685 = min(_1085.x, 8u);
            float _2498;
            _2498 = 0.0;
            float _1728;
            for (uint _2495 = 0u; _2495 < _1685; _2498 = _1728, _2495++)
            {
                float4 _1641 = _1086[_2495];
                float4 _1642 = _1087[_2495];
                float _1709 = length(_1176 - _1086[_2495].xy);
                float2 _2499;
                do
                {
                    float _1844 = fast::clamp(_1641.z, 0.0, 0.5);
                    float _1846 = fast::clamp(_1641.w, 0.20000000298023223876953125, 30.0);
                    float _1848 = fast::clamp(_1642.y, 0.100000001490116119384765625, 20.0);
                    float _1850 = fast::clamp(_1642.z, 0.25, 100.0);
                    if ((_1844 <= 9.9999999747524270787835121154785e-07) || (_1709 >= _1850))
                    {
                        _2499 = float2(0.0);
                        break;
                    }
                    float _1861 = fast::clamp(_1844 * 25.0, 0.0, 1.0);
                    if (!(((_1085.y >> _2495) & 1u) != 0u))
                    {
                        float _1869 = _1642.x - (_1709 / _1848);
                        if ((_1869 <= 0.0) || (_1869 >= 2.4500000476837158203125))
                        {
                            _2499 = float2(0.0);
                            break;
                        }
                        float _1891 = (smoothstep(0.0, 0.2199999988079071044921875, _1869) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _1869))) * (1.0 - smoothstep(_1850 * 0.699999988079071044921875, _1850, _1709));
                        float _1901 = _1869 * (((6.283185482025146484375 * _1848) / _1846) + (0.64999997615814208984375 * _1869));
                        float _1922 = fast::clamp(sin(_1901 + 0.119999997317790985107421875), 0.0, 1.0);
                        float _1925 = _1922 * _1922;
                        _2499 = float2(((_1844 * _1891) * (sin(_1901) + (0.180000007152557373046875 * sin((2.0 * _1901) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _1709)), (((_1925 * _1925) * _1925) * _1891) * _1861);
                        break;
                    }
                    float _1939 = 6.283185482025146484375 / _1846;
                    float _1952 = (1.0 - smoothstep(_1850 * 0.07999999821186065673828125, _1850, _1709)) / (1.0 + (0.1500000059604644775390625 * _1709));
                    float _1956 = fast::max(_1846 / _1848, 9.9999997473787516355514526367188e-05);
                    float _1958 = 16777216.0 * _1956;
                    float _1971 = ((abs(_813.level_wave.z) < _1958) ? _813.level_wave.z : 0.0) + ((abs(_1642.x) < _1958) ? _1642.x : 0.0);
                    float _1986 = (_1939 * _1709) - ((_1939 * _1848) * (_1971 - (floor(_1971 / _1956) * _1956)));
                    float _1996 = fast::clamp(sin(_1986 + 0.119999997317790985107421875), 0.0, 1.0);
                    float _1999 = _1996 * _1996;
                    _2499 = float2((_1844 * _1952) * sin(_1986), ((_1999 * _1999) * _1952) * _1861);
                    break;
                } while(false);
                float2 _1645 = _2499;
                _1728 = _2498 + _1645.x;
            }
            _2513 = _2498;
            break;
        } while(false);
        _2452.y += _2513;
    }
    float _1229 = _1077.x + _2452.x;
    float _1234 = _813.level_wave.x + _2452.y;
    float _1239 = _1077.y + _2452.z;
    out.gl_Position = _813.view_proj * float4(_1229, _1234, _1239, 1.0);
    out._entryPointOutput_world_pos = float3(_1229, _1234, _1239);
    out._entryPointOutput_wave_meta = float2(_2452.y, _2492);
    out._entryPointOutput_base_xz = _1161;
    return out;
}
