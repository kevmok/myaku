#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct VfxVertUniform
{
    float4x4 view_proj;
    float4 offsets;
    float4 displace;
    float4 displace_opts;
};

struct vs_main_out
{
    float2 _entryPointOutput_uv [[user(locn0)]];
    float4 _entryPointOutput_color [[user(locn1)]];
    float4 gl_Position [[position]];
};

struct vs_main_in
{
    float3 v_position [[attribute(0)]];
    float3 v_normal [[attribute(1)]];
    float2 v_uv [[attribute(2)]];
    float4 v_tangent [[attribute(3)]];
    float4 v_color [[attribute(4)]];
};

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant VfxVertUniform& _148 [[buffer(0)]])
{
    vs_main_out out = {};
    float _306 = fast::clamp(abs(in.v_tangent.w), 0.0, 1.0);
    float3 _323 = (in.v_position + (in.v_normal * _148.offsets.x)) + (in.v_tangent.xyz * (_148.offsets.y * _306));
    float3 _824;
    if (_148.displace.x != 0.0)
    {
        float2 _337 = float2(fract(in.v_uv.x), in.v_uv.y) + _148.displace.zw;
        float _341 = fast::max(rint(_148.displace.y), 1.0);
        float2 _407 = _337 * _341;
        float2 _409 = floor(_407);
        float2 _411 = fract(_407);
        float2 _394 = (_411 * _411) * (float2(3.0) - (_411 * 2.0));
        float2 _395 = _409;
        _395.x -= (_341 * floor(_395.x / _341));
        float3 _462 = fract(_395.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _445 = _462 + float3(dot(_462, _462.yzx + float3(33.3300018310546875)));
        float2 _397 = _409 + float2(1.0, 0.0);
        _397.x -= (_341 * floor(_397.x / _341));
        float3 _498 = fract(_397.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _481 = _498 + float3(dot(_498, _498.yzx + float3(33.3300018310546875)));
        float2 _399 = _409 + float2(0.0, 1.0);
        _399.x -= (_341 * floor(_399.x / _341));
        float3 _534 = fract(_399.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _517 = _534 + float3(dot(_534, _534.yzx + float3(33.3300018310546875)));
        float2 _401 = _409 + float2(1.0);
        _401.x -= (_341 * floor(_401.x / _341));
        float3 _570 = fract(_401.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _553 = _570 + float3(dot(_570, _570.yzx + float3(33.3300018310546875)));
        float _350 = _341 * 2.0;
        float2 _604 = (_337 + float2(0.37000000476837158203125)) * _350;
        float2 _606 = floor(_604);
        float2 _608 = fract(_604);
        float2 _591 = (_608 * _608) * (float2(3.0) - (_608 * 2.0));
        float2 _592 = _606;
        _592.x -= (_350 * floor(_592.x / _350));
        float3 _659 = fract(_592.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _642 = _659 + float3(dot(_659, _659.yzx + float3(33.3300018310546875)));
        float2 _594 = _606 + float2(1.0, 0.0);
        _594.x -= (_350 * floor(_594.x / _350));
        float3 _695 = fract(_594.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _678 = _695 + float3(dot(_695, _695.yzx + float3(33.3300018310546875)));
        float2 _596 = _606 + float2(0.0, 1.0);
        _596.x -= (_350 * floor(_596.x / _350));
        float3 _731 = fract(_596.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _714 = _731 + float3(dot(_731, _731.yzx + float3(33.3300018310546875)));
        float2 _598 = _606 + float2(1.0);
        _598.x -= (_350 * floor(_598.x / _350));
        float3 _767 = fract(_598.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _750 = _767 + float3(dot(_767, _767.yzx + float3(33.3300018310546875)));
        float _354 = ((1.5 * mix(mix(fract((_445.x + _445.y) * _445.z), fract((_481.x + _481.y) * _481.z), _394.x), mix(fract((_517.x + _517.y) * _517.z), fract((_553.x + _553.y) * _553.z), _394.x), _394.y)) + (0.5 * mix(mix(fract((_642.x + _642.y) * _642.z), fract((_678.x + _678.y) * _678.z), _591.x), mix(fract((_714.x + _714.y) * _714.z), fract((_750.x + _750.y) * _750.z), _591.x), _591.y))) - 1.0;
        _824 = _323 + (in.v_normal * (((_306 * powr(fast::clamp(in.v_uv.y, 0.0, 1.0), fast::max(_148.displace_opts.x, 0.001000000047497451305389404296875))) * _148.displace.x) * _354));
    }
    else
    {
        _824 = _323;
    }
    out.gl_Position = _148.view_proj * float4(_824, 1.0);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_color = in.v_color;
    return out;
}
