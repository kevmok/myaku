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

struct DebugLineGpu
{
    float4 start_width;
    float4 end_mode;
    float4 tint;
};

struct strokes
{
    DebugLineGpu _data[1];
};

struct DebugView
{
    float4x4 view_proj;
    float4 viewport;
};

constant spvUnsafeArray<float2, 6> _251 = spvUnsafeArray<float2, 6>({ float2(0.0, -1.0), float2(1.0, -1.0), float2(1.0), float2(0.0, -1.0), float2(1.0), float2(0.0, 1.0) });

struct vs_main_out
{
    float2 _entryPointOutput_pixel [[user(locn0)]];
    float2 _entryPointOutput_size [[user(locn1)]];
    float4 _entryPointOutput_color [[user(locn2)]];
    float4 gl_Position [[position]];
};

vertex vs_main_out vs_main(constant DebugView& _96 [[buffer(0)]], const device strokes& strokes_1 [[buffer(1)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    float4 _773;
    float2 _774;
    float2 _775;
    float4 _776;
    do
    {
        uint _432 = gl_VertexIndex / 6u;
        float4 _723 = strokes_1._data[_432].start_width;
        float4 _724 = strokes_1._data[_432].end_mode;
        float4 _725 = strokes_1._data[_432].tint;
        float4 _410 = _96.view_proj * float4(strokes_1._data[_432].start_width.xyz, 1.0);
        float4 _411 = _96.view_proj * float4(strokes_1._data[_432].end_mode.xyz, 1.0);
        float4 _731 = float4(0.0);
        bool _463 = _96.viewport.z >= 2.0;
        float _469 = _96.viewport.z - float(_463 ? 2 : 0);
        float _472 = _410.w;
        float _474 = _410.z;
        float _477 = _410.z;
        float _478 = _463 ? (_472 - _474) : _477;
        float _487 = _463 ? (_411.w - _411.z) : _411.z;
        if (((_478 < 0.0) && (_487 < 0.0)) || ((_469 > 0.0) && (_724.w <= 0.0)))
        {
            _731 = float4(0.0, 0.0, -1.0, 1.0);
            _776 = float4(0.0, 0.0, -1.0, 1.0);
            _775 = float2(0.0);
            _774 = float2(0.0);
            _773 = float4(0.0);
            break;
        }
        if (_478 < 0.0)
        {
            _410 = mix(_410, _411, float4(_478 / (_478 - _487)));
        }
        if (_487 < 0.0)
        {
            _411 = mix(_411, _410, float4(_487 / (_487 - _478)));
        }
        float2 _533 = _96.viewport.xy * 0.5;
        float2 _548 = ((_411.xy / float2(_411.w)) - (_410.xy / float2(_410.w))) * _533;
        float _550 = length(_548);
        float2 _558 = select(float2(1.0, 0.0), _548 / float2(_550), bool2(_550 > 9.9999997473787516355514526367188e-06));
        float2 _420 = _558;
        float2 _422 = _251[gl_VertexIndex % 6u];
        float _571 = 0.5 * _723.w;
        float2 _425 = float2((_422.x * 2.0) - 1.0, _422.y) * (_571 + 1.0);
        float4 _602 = mix(_410, _411, float4(_422.x));
        _731 = _602;
        float _614 = _731.w;
        float2 _621 = _602.xy + ((((_558 * _425.x) + (float2(-_420.y, _420.x) * _425.y)) * _614) / _533);
        _731.x = _621.x;
        _731.y = _621.y;
        if (_463)
        {
            _731.z = (_724.w < 0.0) ? _731.w : fast::min(_731.w, _731.z + (9.9999999747524270787835121154785e-07 * _731.w));
        }
        else
        {
            _731.z = (_724.w < 0.0) ? 0.0 : fast::max(0.0, _731.z - (9.9999999747524270787835121154785e-07 * _731.w));
        }
        float3 _768;
        do
        {
            if (_96.viewport.w < 0.5)
            {
                _768 = strokes_1._data[_432].tint.xyz;
                break;
            }
            float3 _692 = fast::clamp(strokes_1._data[_432].tint.xyz, float3(0.0), float3(1.0));
            _768 = mix(_692 * 12.9200000762939453125, (powr(_692, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _692));
            break;
        } while(false);
        _776 = _731;
        _775 = float2((_422.x * _550) + _425.x, _425.y);
        _774 = float2(_550, _571);
        _773 = float4(_768, _725.w * mix(1.0, 0.2700000107288360595703125, _469));
        break;
    } while(false);
    out.gl_Position = _776;
    out._entryPointOutput_pixel = _775;
    out._entryPointOutput_size = _774;
    out._entryPointOutput_color = _773;
    return out;
}
