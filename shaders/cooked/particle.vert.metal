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

struct ParticleGpu
{
    float4 pos_size;
    float4 color_alpha;
    float4 emissive_shape_pad;
};

struct particles
{
    ParticleGpu _data[1];
};

struct ParticlePassUniform
{
    float4x4 view_proj;
    float4 cam_right;
    float4 cam_up;
    float4 mode_and_pad;
};

constant spvUnsafeArray<float2, 6> _50 = spvUnsafeArray<float2, 6>({ float2(-1.0), float2(1.0, -1.0), float2(1.0), float2(-1.0), float2(1.0), float2(-1.0, 1.0) });

struct vs_main_out
{
    float2 _entryPointOutput_local [[user(locn0)]];
    float4 _entryPointOutput_color [[user(locn1)]];
    float2 _entryPointOutput_emissive_shape [[user(locn2)]];
    float4 gl_Position [[position]];
};

vertex vs_main_out vs_main(constant ParticlePassUniform& _75 [[buffer(0)]], const device particles& particles_1 [[buffer(1)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    uint _160 = gl_VertexIndex / 6u;
    float4 _223 = particles_1._data[_160].pos_size;
    uint _170 = gl_VertexIndex % 6u;
    float2 _179 = (_50[_170] * _223.w) * 0.5;
    float2 _155 = _179;
    out.gl_Position = _75.view_proj * float4(particles_1._data[_160].pos_size.xyz + select((_75.cam_right.xyz * _155.x) + (_75.cam_up.xyz * _155.y), float3(_179, 0.0), bool3(_75.mode_and_pad.x > 0.5)), 1.0);
    out._entryPointOutput_local = _50[_170];
    out._entryPointOutput_color = particles_1._data[_160].color_alpha;
    out._entryPointOutput_emissive_shape = particles_1._data[_160].emissive_shape_pad.xy;
    return out;
}
