#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct VfxVertUniform
{
    float4x4 view_proj;
    float4 offsets;
    float4 motion;
    float4 displace_opts;
};

struct vs_main_out
{
    float2 _entryPointOutput_uv [[user(locn0)]];
    float4 _entryPointOutput_color [[user(locn1)]];
    float3 _entryPointOutput_world_normal [[user(locn2)]];
    float3 _entryPointOutput_world_pos [[user(locn3)]];
    float3 _entryPointOutput_view_dir [[user(locn4)]];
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
    float _416 = fast::clamp(abs(in.v_tangent.w), 0.0, 1.0);
    float3 _433 = (in.v_position + (in.v_normal * _148.offsets.x)) + (in.v_tangent.xyz * (_148.offsets.y * _416));
    float3 _1033;
    if (_148.motion.y != 0.0)
    {
        float _1031;
        if (any(_148.displace_opts.xy != float2(0.0)))
        {
            float2 _474 = float2(fract(in.v_uv.x), in.v_uv.y) + (_148.displace_opts.xy * _148.motion.x);
            float _478 = fast::max(rint(_148.motion.z), 1.0);
            float2 _600 = _474 * _478;
            float2 _602 = floor(_600);
            float2 _604 = fract(_600);
            float2 _587 = (_604 * _604) * (float2(3.0) - (_604 * 2.0));
            float2 _588 = _602;
            _588.x -= (_478 * floor(_588.x / _478));
            float3 _655 = fract(_588.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _638 = _655 + float3(dot(_655, _655.yzx + float3(33.3300018310546875)));
            float2 _590 = _602 + float2(1.0, 0.0);
            _590.x -= (_478 * floor(_590.x / _478));
            float3 _691 = fract(_590.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _674 = _691 + float3(dot(_691, _691.yzx + float3(33.3300018310546875)));
            float2 _592 = _602 + float2(0.0, 1.0);
            _592.x -= (_478 * floor(_592.x / _478));
            float3 _727 = fract(_592.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _710 = _727 + float3(dot(_727, _727.yzx + float3(33.3300018310546875)));
            float2 _594 = _602 + float2(1.0);
            _594.x -= (_478 * floor(_594.x / _478));
            float3 _763 = fract(_594.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _746 = _763 + float3(dot(_763, _763.yzx + float3(33.3300018310546875)));
            float _487 = _478 * 2.0;
            float2 _797 = (_474 + float2(0.37000000476837158203125)) * _487;
            float2 _799 = floor(_797);
            float2 _801 = fract(_797);
            float2 _784 = (_801 * _801) * (float2(3.0) - (_801 * 2.0));
            float2 _785 = _799;
            _785.x -= (_487 * floor(_785.x / _487));
            float3 _852 = fract(_785.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _835 = _852 + float3(dot(_852, _852.yzx + float3(33.3300018310546875)));
            float2 _787 = _799 + float2(1.0, 0.0);
            _787.x -= (_487 * floor(_787.x / _487));
            float3 _888 = fract(_787.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _871 = _888 + float3(dot(_888, _888.yzx + float3(33.3300018310546875)));
            float2 _789 = _799 + float2(0.0, 1.0);
            _789.x -= (_487 * floor(_789.x / _487));
            float3 _924 = fract(_789.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _907 = _924 + float3(dot(_924, _924.yzx + float3(33.3300018310546875)));
            float2 _791 = _799 + float2(1.0);
            _791.x -= (_487 * floor(_791.x / _487));
            float3 _960 = fract(_791.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _943 = _960 + float3(dot(_960, _960.yzx + float3(33.3300018310546875)));
            float _491 = ((1.5 * mix(mix(fract((_638.x + _638.y) * _638.z), fract((_674.x + _674.y) * _674.z), _587.x), mix(fract((_710.x + _710.y) * _710.z), fract((_746.x + _746.y) * _746.z), _587.x), _587.y)) + (0.5 * mix(mix(fract((_835.x + _835.y) * _835.z), fract((_871.x + _871.y) * _871.z), _784.x), mix(fract((_907.x + _907.y) * _907.z), fract((_943.x + _943.y) * _943.z), _784.x), _784.y))) - 1.0;
            _1031 = _491;
        }
        else
        {
            _1031 = (sin((in.v_uv.x * _148.motion.z) + (_148.motion.x * 2.13000011444091796875)) * 0.64999997615814208984375) + (sin((((in.v_uv.y * _148.motion.z) * 1.730000019073486328125) - (_148.motion.x * 3.1700000762939453125)) + 1.2999999523162841796875) * 0.3499999940395355224609375);
        }
        _1033 = _433 + (in.v_normal * ((_148.motion.y * (_416 * powr(fast::clamp((in.v_uv.y - _148.motion.w) / fast::max(1.0 - _148.motion.w, 9.9999997473787516355514526367188e-05), 0.0, 1.0), fast::max(_148.displace_opts.z, 0.001000000047497451305389404296875)))) * _1031));
    }
    else
    {
        _1033 = _433;
    }
    out.gl_Position = _148.view_proj * float4(_1033, 1.0);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_color = in.v_color;
    out._entryPointOutput_world_normal = in.v_normal;
    out._entryPointOutput_world_pos = _1033;
    out._entryPointOutput_view_dir = select(float3(_148.offsets.zw, _148.displace_opts.w) - _1033, -fast::normalize(float4(_148.view_proj[0][2], _148.view_proj[1][2], _148.view_proj[2][2], _148.view_proj[3][2]).xyz), bool3((abs(_148.view_proj[3u][3] - 1.0) < 9.9999997473787516355514526367188e-05) && (dot(float4(_148.view_proj[0][3], _148.view_proj[1][3], _148.view_proj[2][3], _148.view_proj[3][3]).xyz, float4(_148.view_proj[0][3], _148.view_proj[1][3], _148.view_proj[2][3], _148.view_proj[3][3]).xyz) < 9.9999999392252902907785028219223e-09)));
    return out;
}
