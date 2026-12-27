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

constant float _362 = {};

constant spvUnsafeArray<uint2, 6> _136 = spvUnsafeArray<uint2, 6>({ uint2(0u), uint2(1u), uint2(1u, 0u), uint2(0u), uint2(0u, 1u), uint2(1u) });

struct vs_main_out
{
    float3 _entryPointOutput_world_pos [[user(locn0)]];
    float4 gl_Position [[position]];
};

vertex vs_main_out vs_main(constant WaterVertUniform& _88 [[buffer(0)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    uint _231 = gl_VertexIndex / 6u;
    uint2 _220 = uint2(_231 % _88.grid.x, _231 / _88.grid.x);
    if (_88.grid.z != 0u)
    {
        _220.x = (_88.grid.x - 1u) - _220.x;
    }
    if (_88.grid.w != 0u)
    {
        _220.y = (_88.grid.y - 1u) - _220.y;
    }
    float2 _284 = mix(_88.extent.xy, _88.extent.zw, float2(_220 + _136[gl_VertexIndex % 6u]) / float2(_88.grid.xy));
    float2 _223 = _284;
    float _296 = _88.level_wave.x + (float3((0.64999997615814208984375 * sin(dot(_284, float2(0.829999983310699462890625, 0.4199999868869781494140625)) + (_88.level_wave.z * 1.10000002384185791015625))) + (0.3499999940395355224609375 * sin(dot(_284, float2(-0.670000016689300537109375, 1.309999942779541015625)) + (_88.level_wave.z * 1.730000019073486328125))), _362, _362) * _88.level_wave.y).x;
    out.gl_Position = _88.view_proj * float4(_223.x, _296, _223.y, 1.0);
    out._entryPointOutput_world_pos = float3(_223.x, _296, _223.y);
    return out;
}
