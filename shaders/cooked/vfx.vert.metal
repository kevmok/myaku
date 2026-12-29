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
    float _389 = fast::clamp(abs(in.v_tangent.w), 0.0, 1.0);
    float3 _406 = (in.v_position + (in.v_normal * _148.offsets.x)) + (in.v_tangent.xyz * (_148.offsets.y * _389));
    float3 _984;
    if (_148.motion.y != 0.0)
    {
        float _982;
        if (any(_148.displace_opts.xy != float2(0.0)))
        {
            float2 _447 = float2(fract(in.v_uv.x), in.v_uv.y) + (_148.displace_opts.xy * _148.motion.x);
            float _451 = fast::max(rint(_148.motion.z), 1.0);
            float2 _551 = _447 * _451;
            float2 _553 = floor(_551);
            float2 _555 = fract(_551);
            float2 _538 = (_555 * _555) * (float2(3.0) - (_555 * 2.0));
            float2 _539 = _553;
            _539.x -= (_451 * floor(_539.x / _451));
            float3 _606 = fract(_539.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _589 = _606 + float3(dot(_606, _606.yzx + float3(33.3300018310546875)));
            float2 _541 = _553 + float2(1.0, 0.0);
            _541.x -= (_451 * floor(_541.x / _451));
            float3 _642 = fract(_541.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _625 = _642 + float3(dot(_642, _642.yzx + float3(33.3300018310546875)));
            float2 _543 = _553 + float2(0.0, 1.0);
            _543.x -= (_451 * floor(_543.x / _451));
            float3 _678 = fract(_543.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _661 = _678 + float3(dot(_678, _678.yzx + float3(33.3300018310546875)));
            float2 _545 = _553 + float2(1.0);
            _545.x -= (_451 * floor(_545.x / _451));
            float3 _714 = fract(_545.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _697 = _714 + float3(dot(_714, _714.yzx + float3(33.3300018310546875)));
            float _460 = _451 * 2.0;
            float2 _748 = (_447 + float2(0.37000000476837158203125)) * _460;
            float2 _750 = floor(_748);
            float2 _752 = fract(_748);
            float2 _735 = (_752 * _752) * (float2(3.0) - (_752 * 2.0));
            float2 _736 = _750;
            _736.x -= (_460 * floor(_736.x / _460));
            float3 _803 = fract(_736.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _786 = _803 + float3(dot(_803, _803.yzx + float3(33.3300018310546875)));
            float2 _738 = _750 + float2(1.0, 0.0);
            _738.x -= (_460 * floor(_738.x / _460));
            float3 _839 = fract(_738.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _822 = _839 + float3(dot(_839, _839.yzx + float3(33.3300018310546875)));
            float2 _740 = _750 + float2(0.0, 1.0);
            _740.x -= (_460 * floor(_740.x / _460));
            float3 _875 = fract(_740.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _858 = _875 + float3(dot(_875, _875.yzx + float3(33.3300018310546875)));
            float2 _742 = _750 + float2(1.0);
            _742.x -= (_460 * floor(_742.x / _460));
            float3 _911 = fract(_742.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _894 = _911 + float3(dot(_911, _911.yzx + float3(33.3300018310546875)));
            float _464 = ((1.5 * mix(mix(fract((_589.x + _589.y) * _589.z), fract((_625.x + _625.y) * _625.z), _538.x), mix(fract((_661.x + _661.y) * _661.z), fract((_697.x + _697.y) * _697.z), _538.x), _538.y)) + (0.5 * mix(mix(fract((_786.x + _786.y) * _786.z), fract((_822.x + _822.y) * _822.z), _735.x), mix(fract((_858.x + _858.y) * _858.z), fract((_894.x + _894.y) * _894.z), _735.x), _735.y))) - 1.0;
            _982 = _464;
        }
        else
        {
            _982 = (sin((in.v_uv.x * _148.motion.z) + (_148.motion.x * 2.13000011444091796875)) * 0.64999997615814208984375) + (sin((((in.v_uv.y * _148.motion.z) * 1.730000019073486328125) - (_148.motion.x * 3.1700000762939453125)) + 1.2999999523162841796875) * 0.3499999940395355224609375);
        }
        _984 = _406 + (in.v_normal * ((_148.motion.y * (_389 * powr(fast::clamp((in.v_uv.y - _148.motion.w) / fast::max(1.0 - _148.motion.w, 9.9999997473787516355514526367188e-05), 0.0, 1.0), fast::max(_148.displace_opts.z, 0.001000000047497451305389404296875)))) * _982));
    }
    else
    {
        _984 = _406;
    }
    out.gl_Position = _148.view_proj * float4(_984, 1.0);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_color = in.v_color;
    out._entryPointOutput_world_normal = in.v_normal;
    out._entryPointOutput_world_pos = _984;
    out._entryPointOutput_view_dir = float3(_148.offsets.zw, _148.displace_opts.w) - _984;
    return out;
}
