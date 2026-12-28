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
};

constant spvUnsafeArray<float, 4> _74 = spvUnsafeArray<float, 4>({ 14.0, 7.80000019073486328125, 4.30000019073486328125, 2.5 });
constant spvUnsafeArray<float, 4> _92 = spvUnsafeArray<float, 4>({ 0.4199999868869781494140625, 0.2800000011920928955078125, 0.180000007152557373046875, 0.119999997317790985107421875 });
constant spvUnsafeArray<float, 4> _107 = spvUnsafeArray<float, 4>({ 0.2199999988079071044921875, 0.20000000298023223876953125, 0.1599999964237213134765625, 0.14000000059604644775390625 });
constant spvUnsafeArray<float2, 4> _134 = spvUnsafeArray<float2, 4>({ float2(0.865999996662139892578125, 0.5), float2(-0.55470001697540283203125, 0.832099974155426025390625), float2(0.274699985980987548828125, -0.961499989032745361328125), float2(-0.919099986553192138671875, -0.3939000070095062255859375) });
constant spvUnsafeArray<uint2, 6> _354 = spvUnsafeArray<uint2, 6>({ uint2(0u), uint2(1u), uint2(1u, 0u), uint2(0u), uint2(0u, 1u), uint2(1u) });

struct vs_main_out
{
    float3 _entryPointOutput_world_pos [[user(locn0)]];
    float2 _entryPointOutput_wave_meta [[user(locn1)]];
    float4 gl_Position [[position]];
};

vertex vs_main_out vs_main(constant WaterVertUniform& _311 [[buffer(0)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    uint _471 = gl_VertexIndex / 6u;
    uint2 _459 = uint2(_471 % _311.grid.x, _471 / _311.grid.x);
    if (_311.grid.z != 0u)
    {
        _459.x = (_311.grid.x - 1u) - _459.x;
    }
    if (_311.grid.w != 0u)
    {
        _459.y = (_311.grid.y - 1u) - _459.y;
    }
    float2 _524 = mix(_311.extent.xy, _311.extent.zw, float2(_459 + _354[gl_VertexIndex % 6u]) / float2(_311.grid.xy));
    float2 _462 = _524;
    float _837;
    float3 _839;
    do
    {
        if (_311.level_wave.y <= 9.9999997473787516355514526367188e-06)
        {
            _839 = float3(0.0);
            _837 = 0.0;
            break;
        }
        float3 _568 = float3(0.0);
        float _834;
        float _835;
        float _836;
        _836 = 0.0;
        _835 = 1.0;
        _834 = 1.0;
        float _741;
        float _750;
        float _759;
        for (int _831 = 0; _831 < 4; _836 = _759, _835 = _750, _834 = _741, _831++)
        {
            float _610 = 6.283185482025146484375 / _74[_831];
            float _618 = _311.level_wave.y * _92[_831];
            float _621 = _610 * _618;
            float _629 = fast::min(_107[_831], 0.85000002384185791015625 / fast::max(_621 * 4.0, 9.9999997473787516355514526367188e-05));
            float2 _583 = _134[_831];
            float _643 = (_610 * dot(_134[_831], _524)) + ((sqrt(1.5613100528717041015625 * _74[_831]) * _610) * _311.level_wave.z);
            float _645 = sin(_643);
            float _647 = cos(_643);
            _568.x += (((_629 * _618) * _583.x) * _647);
            _568.y += (_618 * _645);
            _568.z += (((_629 * _618) * _583.y) * _647);
            float _683 = (_629 * _621) * _645;
            _741 = _834 - ((_583.x * _583.x) * _683);
            _750 = _835 - ((_583.y * _583.y) * _683);
            _759 = _836 - ((_583.x * _583.y) * _683);
        }
        _839 = _568;
        _837 = fast::clamp(1.0 - ((_834 * _835) - (_836 * _836)), 0.0, 1.0);
        break;
    } while(false);
    float3 _809 = _839;
    float _535 = _462.x + _809.x;
    float _540 = _311.level_wave.x + _809.y;
    float _545 = _462.y + _809.z;
    out.gl_Position = _311.view_proj * float4(_535, _540, _545, 1.0);
    out._entryPointOutput_world_pos = float3(_535, _540, _545);
    out._entryPointOutput_wave_meta = float2(_809.y, _837);
    return out;
}
