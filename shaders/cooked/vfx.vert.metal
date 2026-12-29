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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant VfxVertUniform& _141 [[buffer(0)]])
{
    vs_main_out out = {};
    float3 _306 = (in.v_position + (in.v_normal * _141.offsets.x)) + (in.v_tangent.xyz * _141.offsets.y);
    float3 _804;
    if (_141.displace.x != 0.0)
    {
        float2 _320 = float2(fract(in.v_uv.x), in.v_uv.y) + _141.displace.zw;
        float _324 = fast::max(rint(_141.displace.y), 1.0);
        float2 _388 = _320 * _324;
        float2 _390 = floor(_388);
        float2 _392 = fract(_388);
        float2 _375 = (_392 * _392) * (float2(3.0) - (_392 * 2.0));
        float2 _376 = _390;
        _376.x -= (_324 * floor(_376.x / _324));
        float3 _443 = fract(_376.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _426 = _443 + float3(dot(_443, _443.yzx + float3(33.3300018310546875)));
        float2 _378 = _390 + float2(1.0, 0.0);
        _378.x -= (_324 * floor(_378.x / _324));
        float3 _479 = fract(_378.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _462 = _479 + float3(dot(_479, _479.yzx + float3(33.3300018310546875)));
        float2 _380 = _390 + float2(0.0, 1.0);
        _380.x -= (_324 * floor(_380.x / _324));
        float3 _515 = fract(_380.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _498 = _515 + float3(dot(_515, _515.yzx + float3(33.3300018310546875)));
        float2 _382 = _390 + float2(1.0);
        _382.x -= (_324 * floor(_382.x / _324));
        float3 _551 = fract(_382.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _534 = _551 + float3(dot(_551, _551.yzx + float3(33.3300018310546875)));
        float _333 = _324 * 2.0;
        float2 _585 = (_320 + float2(0.37000000476837158203125)) * _333;
        float2 _587 = floor(_585);
        float2 _589 = fract(_585);
        float2 _572 = (_589 * _589) * (float2(3.0) - (_589 * 2.0));
        float2 _573 = _587;
        _573.x -= (_333 * floor(_573.x / _333));
        float3 _640 = fract(_573.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _623 = _640 + float3(dot(_640, _640.yzx + float3(33.3300018310546875)));
        float2 _575 = _587 + float2(1.0, 0.0);
        _575.x -= (_333 * floor(_575.x / _333));
        float3 _676 = fract(_575.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _659 = _676 + float3(dot(_676, _676.yzx + float3(33.3300018310546875)));
        float2 _577 = _587 + float2(0.0, 1.0);
        _577.x -= (_333 * floor(_577.x / _333));
        float3 _712 = fract(_577.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _695 = _712 + float3(dot(_712, _712.yzx + float3(33.3300018310546875)));
        float2 _579 = _587 + float2(1.0);
        _579.x -= (_333 * floor(_579.x / _333));
        float3 _748 = fract(_579.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _731 = _748 + float3(dot(_748, _748.yzx + float3(33.3300018310546875)));
        float _337 = ((1.5 * mix(mix(fract((_426.x + _426.y) * _426.z), fract((_462.x + _462.y) * _462.z), _375.x), mix(fract((_498.x + _498.y) * _498.z), fract((_534.x + _534.y) * _534.z), _375.x), _375.y)) + (0.5 * mix(mix(fract((_623.x + _623.y) * _623.z), fract((_659.x + _659.y) * _659.z), _572.x), mix(fract((_695.x + _695.y) * _695.z), fract((_731.x + _731.y) * _731.z), _572.x), _572.y))) - 1.0;
        _804 = _306 + (in.v_normal * ((powr(fast::clamp(in.v_uv.y, 0.0, 1.0), fast::max(_141.displace_opts.x, 0.001000000047497451305389404296875)) * _141.displace.x) * _337));
    }
    else
    {
        _804 = _306;
    }
    out.gl_Position = _141.view_proj * float4(_804, 1.0);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_color = in.v_color;
    return out;
}
