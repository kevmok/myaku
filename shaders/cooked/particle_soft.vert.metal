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

struct ParticleInstance48
{
    float4 pos_size;
    float4 color_alpha;
    float4 motion_rot_fade;
};

struct particles
{
    ParticleInstance48 _data[1];
};

struct SoftParticleVertUniform
{
    float4x4 view_proj;
    float4 cam_right;
    float4 cam_up;
    float4 flat_xy;
};

constant spvUnsafeArray<float2, 6> _50 = spvUnsafeArray<float2, 6>({ float2(-1.0), float2(1.0, -1.0), float2(1.0), float2(-1.0), float2(1.0), float2(-1.0, 1.0) });

struct vs_main_out
{
    float2 _entryPointOutput_local [[user(locn0)]];
    float4 _entryPointOutput_color [[user(locn1)]];
    float _entryPointOutput_soft_fade [[user(locn2)]];
    float4 gl_Position [[position]];
};

vertex vs_main_out vs_main(constant SoftParticleVertUniform& _127 [[buffer(0)]], const device particles& particles_1 [[buffer(1)]], uint gl_VertexIndex [[vertex_id]])
{
    vs_main_out out = {};
    uint _211 = gl_VertexIndex / 6u;
    float4 _316 = particles_1._data[_211].pos_size;
    float4 _318 = particles_1._data[_211].motion_rot_fade;
    uint _221 = gl_VertexIndex % 6u;
    float2 _325 = _50[_221];
    float _228 = length(particles_1._data[_211].motion_rot_fade.xy);
    float2 _245 = select(float2(cos(_318.z), sin(_318.z)), particles_1._data[_211].motion_rot_fade.xy / float2(_228), bool2(_228 > 0.0));
    float2 _204 = _245;
    float2 _205 = float2(_316.w + _228, _316.w) * 0.5;
    float2 _273 = (_245 * (_325.x * _205.x)) + (float2(-_204.y, _204.x) * (_325.y * _205.y));
    float2 _206 = _273;
    out.gl_Position = _127.view_proj * float4(particles_1._data[_211].pos_size.xyz + select((_127.cam_right.xyz * _206.x) + (_127.cam_up.xyz * _206.y), float3(_273, 0.0), bool3(_127.flat_xy.x > 0.5)), 1.0);
    out._entryPointOutput_local = _50[_221];
    out._entryPointOutput_color = particles_1._data[_211].color_alpha;
    out._entryPointOutput_soft_fade = _318.w;
    return out;
}
