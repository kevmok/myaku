#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SkyFragUniform
{
    float4x4 inv_view_proj;
    float4 camera_pos;
    float4 sun_dir_and_intensity;
    float4 sun_color_and_disc;
    float4 zenith_color;
    float4 horizon_color;
    float4 ground_color;
    uint4 flags;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SkyFragUniform& _33 [[buffer(0)]])
{
    fs_main_out out = {};
    float4 _313;
    do
    {
        float4 _215 = _33.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 1.0, 1.0);
        float4 _194 = _215;
        float3 _225 = fast::normalize(_215.xyz - (_33.camera_pos.xyz * _194.w));
        float3 _195 = _225;
        if ((_33.flags.x & 1u) == 0u)
        {
            _313 = float4(_33.horizon_color.xyz, 1.0);
            break;
        }
        float _265 = fast::clamp(dot(_225, _33.sun_dir_and_intensity.xyz), 0.0, 1.0);
        float _269 = cos(fast::max(0.001000000047497451305389404296875, _33.sun_color_and_disc.w));
        float _272 = fast::max(fwidth(_265), 9.9999999747524270787835121154785e-07);
        float3 _306 = mix(_33.horizon_color.xyz, select(_33.ground_color.xyz, _33.zenith_color.xyz, bool3(_195.y > 0.0)), float3(sqrt(abs(_195.y)))) + ((_33.sun_color_and_disc.xyz * _33.sun_dir_and_intensity.w) * (float3(smoothstep(_269 - _272, _269 + _272, _265)) + (float3(1.0, 0.64999997615814208984375, 0.3499999940395355224609375) * (exp(abs(_195.y) * (-9.0)) * (0.039999999105930328369140625 + (0.23999999463558197021484375 * powr(_265, 8.0)))))));
        _313 = float4(_306, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _313;
    return out;
}
