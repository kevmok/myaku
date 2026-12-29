#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct VfxVertUniform
{
    float4x4 view_proj;
    float4 offsets;
    float4 motion;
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

vertex vs_main_out vs_main(vs_main_in in [[stage_in]], constant VfxVertUniform& _26 [[buffer(0)]])
{
    vs_main_out out = {};
    float3 _196 = (in.v_position + (in.v_normal * _26.offsets.x)) + (in.v_tangent.xyz * _26.offsets.y);
    float3 _302;
    if (_26.motion.y != 0.0)
    {
        _302 = _196 + (in.v_normal * ((_26.motion.y * fast::clamp((in.v_uv.y - _26.motion.w) / fast::max(1.0 - _26.motion.w, 9.9999997473787516355514526367188e-05), 0.0, 1.0)) * ((sin((in.v_uv.x * _26.motion.z) + (_26.motion.x * 2.13000011444091796875)) * 0.64999997615814208984375) + (sin((((in.v_uv.y * _26.motion.z) * 1.730000019073486328125) - (_26.motion.x * 3.1700000762939453125)) + 1.2999999523162841796875) * 0.3499999940395355224609375))));
    }
    else
    {
        _302 = _196;
    }
    out.gl_Position = _26.view_proj * float4(_302, 1.0);
    out._entryPointOutput_uv = in.v_uv;
    out._entryPointOutput_color = in.v_color;
    return out;
}
