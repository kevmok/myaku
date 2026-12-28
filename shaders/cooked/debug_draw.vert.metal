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

constant spvUnsafeArray<float2, 6> _229 = spvUnsafeArray<float2, 6>({ float2(0.0, -1.0), float2(1.0, -1.0), float2(1.0), float2(0.0, -1.0), float2(1.0), float2(0.0, 1.0) });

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
    float4 _687;
    float2 _688;
    float2 _689;
    float4 _690;
    do
    {
        uint _389 = gl_VertexIndex / 6u;
        float4 _645 = strokes_1._data[_389].start_width;
        float4 _646 = strokes_1._data[_389].end_mode;
        float4 _647 = strokes_1._data[_389].tint;
        float4 _371 = _96.view_proj * float4(strokes_1._data[_389].start_width.xyz, 1.0);
        float4 _372 = _96.view_proj * float4(strokes_1._data[_389].end_mode.xyz, 1.0);
        float4 _652 = float4(0.0);
        if (((_371.z < 0.0) && (_372.z < 0.0)) || ((_96.viewport.z > 0.0) && (_646.w <= 0.0)))
        {
            _652 = float4(0.0, 0.0, -1.0, 1.0);
            _690 = float4(0.0, 0.0, -1.0, 1.0);
            _689 = float2(0.0);
            _688 = float2(0.0);
            _687 = float4(0.0);
            break;
        }
        if (_371.z < 0.0)
        {
            _371 = mix(_371, _372, float4(_371.z / (_371.z - _372.z)));
        }
        if (_372.z < 0.0)
        {
            _372 = mix(_372, _371, float4(_372.z / (_372.z - _371.z)));
        }
        float2 _474 = _96.viewport.xy * 0.5;
        float2 _489 = ((_372.xy / float2(_372.w)) - (_371.xy / float2(_371.w))) * _474;
        float _491 = length(_489);
        float2 _499 = select(float2(1.0, 0.0), _489 / float2(_491), bool2(_491 > 9.9999997473787516355514526367188e-06));
        float2 _377 = _499;
        float2 _379 = _229[gl_VertexIndex % 6u];
        float _512 = 0.5 * _645.w;
        float2 _382 = float2((_379.x * 2.0) - 1.0, _379.y) * (_512 + 1.0);
        float4 _543 = mix(_371, _372, float4(_379.x));
        _652 = _543;
        float _555 = _652.w;
        float2 _562 = _543.xy + ((((_499 * _382.x) + (float2(-_377.y, _377.x) * _382.y)) * _555) / _474);
        _652.x = _562.x;
        _652.y = _562.y;
        _652.z = (_646.w < 0.0) ? 0.0 : fast::max(0.0, _652.z - (9.9999999747524270787835121154785e-07 * _652.w));
        float3 _684;
        do
        {
            if (_96.viewport.w < 0.5)
            {
                _684 = strokes_1._data[_389].tint.xyz;
                break;
            }
            float3 _614 = fast::clamp(strokes_1._data[_389].tint.xyz, float3(0.0), float3(1.0));
            _684 = mix(_614 * 12.9200000762939453125, (powr(_614, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _614));
            break;
        } while(false);
        _690 = _652;
        _689 = float2((_379.x * _491) + _382.x, _382.y);
        _688 = float2(_491, _512);
        _687 = float4(_684, _647.w * mix(1.0, 0.2700000107288360595703125, _96.viewport.z));
        break;
    } while(false);
    out.gl_Position = _690;
    out._entryPointOutput_pixel = _689;
    out._entryPointOutput_size = _688;
    out._entryPointOutput_color = _687;
    return out;
}
