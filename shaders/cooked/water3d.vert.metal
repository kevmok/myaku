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
constant spvUnsafeArray<uint2, 6> _816 = spvUnsafeArray<uint2, 6>({ uint2(0u), uint2(1u), uint2(1u, 0u), uint2(0u), uint2(0u, 1u), uint2(1u) });

struct vs_main_out
{
    float3 _entryPointOutput_world_pos [[user(locn0)]];
    float3 _entryPointOutput_wave_meta [[user(locn1)]];
    float4 gl_Position [[position]];
};

vertex vs_main_out vs_main(constant WaterVertUniform& _774 [[buffer(0)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    uint _1049 = gl_VertexIndex / 6u;
    uint2 _1025 = uint2(_1049 % _774.grid.x, _1049 / _774.grid.x);
    if (_774.grid.z != 0u)
    {
        _1025.x = (_774.grid.x - 1u) - _1025.x;
    }
    if (_774.grid.w != 0u)
    {
        _1025.y = (_774.grid.y - 1u) - _1025.y;
    }
    float2 _1026 = float2(_1025 + _816[gl_VertexIndex % 6u]) / float2(_774.grid.xy);
    float _2329;
    do
    {
        float _1228 = fast::clamp(_774.level_wave.w, 0.0, 0.85000002384185791015625);
        if (_1228 <= 9.9999997473787516355514526367188e-06)
        {
            _2329 = _1026.x;
            break;
        }
        float _1235 = fast::clamp(_774.adaptive_focus.x, 0.0, 1.0);
        if ((_1026.x <= _1235) && (_1235 > 9.9999997473787516355514526367188e-06))
        {
            float _1245 = _1235 - _1026.x;
            float _1247 = _1245 / _1235;
            _2329 = _1235 - (_1245 * ((1.0 - _1228) + ((_1228 * _1247) * _1247)));
            break;
        }
        if ((_1026.x > _1235) && (_1235 < 0.999989986419677734375))
        {
            float _1275 = (_1026.x - _1235) / (1.0 - _1235);
            _2329 = _1235 + (((1.0 - _1235) * _1275) * ((1.0 - _1228) + ((_1228 * _1275) * _1275)));
            break;
        }
        _2329 = _1026.x;
        break;
    } while(false);
    _1026.x = _2329;
    float _2330;
    do
    {
        float _1305 = fast::clamp(_774.level_wave.w, 0.0, 0.85000002384185791015625);
        if (_1305 <= 9.9999997473787516355514526367188e-06)
        {
            _2330 = _1026.y;
            break;
        }
        float _1312 = fast::clamp(_774.adaptive_focus.y, 0.0, 1.0);
        if ((_1026.y <= _1312) && (_1312 > 9.9999997473787516355514526367188e-06))
        {
            float _1322 = _1312 - _1026.y;
            float _1324 = _1322 / _1312;
            _2330 = _1312 - (_1322 * ((1.0 - _1305) + ((_1305 * _1324) * _1324)));
            break;
        }
        if ((_1026.y > _1312) && (_1312 < 0.999989986419677734375))
        {
            float _1352 = (_1026.y - _1312) / (1.0 - _1312);
            _2330 = _1312 + (((1.0 - _1312) * _1352) * ((1.0 - _1305) + ((_1305 * _1352) * _1352)));
            break;
        }
        _2330 = _1026.y;
        break;
    } while(false);
    _1026.y = _2330;
    float2 _1118 = mix(_774.extent.xy, _774.extent.zw, _1026);
    float2 _1034 = _1118;
    float _2337;
    float3 _2339;
    do
    {
        if (_774.level_wave.y <= 9.9999997473787516355514526367188e-06)
        {
            _2339 = float3(0.0);
            _2337 = 0.0;
            break;
        }
        float3 _1375 = float3(0.0);
        float _2334;
        float _2335;
        float _2336;
        _2336 = 0.0;
        _2335 = 1.0;
        _2334 = 1.0;
        float _1548;
        float _1557;
        float _1566;
        for (int _2331 = 0; _2331 < 4; _2336 = _1566, _2335 = _1557, _2334 = _1548, _2331++)
        {
            float _1417 = 6.283185482025146484375 / _106[_2331];
            float _1425 = _774.level_wave.y * _124[_2331];
            float _1428 = _1417 * _1425;
            float _1436 = fast::min(_139[_2331], 0.85000002384185791015625 / fast::max(_1428 * 4.0, 9.9999997473787516355514526367188e-05));
            float2 _1390 = _166[_2331];
            float _1450 = (_1417 * dot(_166[_2331], _1118)) + ((sqrt(1.5613100528717041015625 * _106[_2331]) * _1417) * _774.level_wave.z);
            float _1452 = sin(_1450);
            float _1454 = cos(_1450);
            _1375.x += (((_1436 * _1425) * _1390.x) * _1454);
            _1375.y += (_1425 * _1452);
            _1375.z += (((_1436 * _1425) * _1390.y) * _1454);
            float _1490 = (_1436 * _1428) * _1452;
            _1548 = _2334 - ((_1390.x * _1390.x) * _1490);
            _1557 = _2335 - ((_1390.y * _1390.y) * _1490);
            _1566 = _2336 - ((_1390.x * _1390.y) * _1490);
        }
        _2339 = _1375;
        _2337 = fast::clamp(1.0 - ((_2334 * _2335) - (_2336 * _2336)), 0.0, 1.0);
        break;
    } while(false);
    float3 _2298 = _2339;
    float _2359;
    if (_774.pulse_meta.x > 0u)
    {
        float2 _1133 = _1118 + _2298.xz;
        uint4 _1042 = _774.pulse_meta;
        spvUnsafeArray<float4, 8> _1043;
        _1043[0] = _774.pulse_pos_amp[0u];
        _1043[1] = _774.pulse_pos_amp[1u];
        _1043[2] = _774.pulse_pos_amp[2u];
        _1043[3] = _774.pulse_pos_amp[3u];
        _1043[4] = _774.pulse_pos_amp[4u];
        _1043[5] = _774.pulse_pos_amp[5u];
        _1043[6] = _774.pulse_pos_amp[6u];
        _1043[7] = _774.pulse_pos_amp[7u];
        spvUnsafeArray<float4, 8> _1044;
        _1044[0] = _774.pulse_phase_decay[0u];
        _1044[1] = _774.pulse_phase_decay[1u];
        _1044[2] = _774.pulse_phase_decay[2u];
        _1044[3] = _774.pulse_phase_decay[3u];
        _1044[4] = _774.pulse_phase_decay[4u];
        _1044[5] = _774.pulse_phase_decay[5u];
        _1044[6] = _774.pulse_phase_decay[6u];
        _1044[7] = _774.pulse_phase_decay[7u];
        float _2356;
        float _2358;
        do
        {
            if (_1042.x == 0u)
            {
                _2358 = 0.0;
                _2356 = 0.0;
                break;
            }
            uint _1642 = min(_1042.x, 8u);
            float _2341;
            float _2343;
            _2343 = 0.0;
            _2341 = 0.0;
            float _1685;
            float _1694;
            for (uint _2340 = 0u; _2340 < _1642; _2343 = _1685, _2341 = _1694, _2340++)
            {
                float4 _1598 = _1043[_2340];
                float4 _1599 = _1044[_2340];
                float _1666 = length(_1133 - _1043[_2340].xy);
                float2 _2344;
                do
                {
                    float _1796 = fast::clamp(_1598.z, 0.0, 0.5);
                    float _1798 = fast::clamp(_1598.w, 0.20000000298023223876953125, 30.0);
                    float _1800 = fast::clamp(_1599.y, 0.100000001490116119384765625, 20.0);
                    float _1802 = fast::clamp(_1599.z, 0.25, 100.0);
                    if ((_1796 <= 9.9999999747524270787835121154785e-07) || (_1666 >= _1802))
                    {
                        _2344 = float2(0.0);
                        break;
                    }
                    if (!(((_1042.y >> _2340) & 1u) != 0u))
                    {
                        float _1818 = _1599.x - (_1666 / _1800);
                        if ((_1818 <= 0.0) || (_1818 >= 2.4500000476837158203125))
                        {
                            _2344 = float2(0.0);
                            break;
                        }
                        float _1840 = (smoothstep(0.0, 0.2199999988079071044921875, _1818) * (1.0 - smoothstep(0.300000011920928955078125, 2.400000095367431640625, _1818))) * (1.0 - smoothstep(_1802 * 0.699999988079071044921875, _1802, _1666));
                        float _1850 = _1818 * (((6.283185482025146484375 * _1800) / _1798) + (0.64999997615814208984375 * _1818));
                        float _1871 = fast::clamp(sin(_1850 + 0.119999997317790985107421875), 0.0, 1.0);
                        float _1874 = _1871 * _1871;
                        _2344 = float2(((_1796 * _1840) * (sin(_1850) + (0.180000007152557373046875 * sin((2.0 * _1850) - 0.37000000476837158203125)))) / (1.0 + (0.07999999821186065673828125 * _1666)), ((_1874 * _1874) * _1874) * _1840);
                        break;
                    }
                    float _1886 = 6.283185482025146484375 / _1798;
                    float _1899 = (1.0 - smoothstep(_1802 * 0.07999999821186065673828125, _1802, _1666)) / (1.0 + (0.1500000059604644775390625 * _1666));
                    float _1908 = (_1886 * _1666) - ((_1886 * _1800) * (_774.level_wave.z + _1599.x));
                    float _1918 = fast::clamp(sin(_1908 + 0.119999997317790985107421875), 0.0, 1.0);
                    float _1921 = _1918 * _1918;
                    _2344 = float2((_1796 * _1899) * sin(_1908), (_1921 * _1921) * _1899);
                    break;
                } while(false);
                float2 _1602 = _2344;
                _1685 = _2343 + _1602.x;
                _1694 = _2341 + (_1602.y * _1599.w);
            }
            _2358 = _2343;
            _2356 = fast::clamp(_2341, 0.0, 1.0);
            break;
        } while(false);
        _2298.y += _2358;
        _2359 = _2356;
    }
    else
    {
        _2359 = 0.0;
    }
    float _1186 = _1034.x + _2298.x;
    float _1191 = _774.level_wave.x + _2298.y;
    float _1196 = _1034.y + _2298.z;
    out.gl_Position = _774.view_proj * float4(_1186, _1191, _1196, 1.0);
    out._entryPointOutput_world_pos = float3(_1186, _1191, _1196);
    out._entryPointOutput_wave_meta = float3(_2298.y, _2337, _2359);
    return out;
}
