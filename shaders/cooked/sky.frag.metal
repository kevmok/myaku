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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SkyFragUniform& _33 [[buffer(0)]], texture2d<float> sky_view [[texture(0)]], sampler sky_sampler [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _420;
    do
    {
        float4 _277 = _33.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 1.0, 1.0);
        float4 _252 = _277;
        float3 _287 = fast::normalize(_277.xyz - (_33.camera_pos.xyz * _252.w));
        float3 _253 = _287;
        if ((_33.flags.x & 1u) == 0u)
        {
            _420 = float4(_33.horizon_color.xyz, 1.0);
            break;
        }
        float2 _302 = _287.xz;
        float _372 = fast::clamp(dot(_287, _33.sun_dir_and_intensity.xyz), 0.0, 1.0);
        float _376 = cos(fast::max(0.001000000047497451305389404296875, _33.sun_color_and_disc.w));
        float _379 = fast::max(fwidth(_372), 9.9999999747524270787835121154785e-07);
        float3 _413 = mix((sky_view.sample(sky_sampler, float2(acos(fast::clamp(dot(_302, _33.sun_dir_and_intensity.xz) * rsqrt(fast::max(1.0000000133514319600180897396058e-10, dot(_302, _302) * dot(_33.sun_dir_and_intensity.xz, _33.sun_dir_and_intensity.xz))), -1.0, 1.0)) * 0.3183098733425140380859375, sqrt(asin(fast::clamp(_253.y, 0.0, 1.0)) * 0.636619746685028076171875)), level(0.0)).xyz * _33.sun_color_and_disc.xyz) + (mix(_33.horizon_color.xyz, _33.zenith_color.xyz, float3(sqrt(fast::clamp(_253.y, 0.0, 1.0)))) * 0.3499999940395355224609375), _33.ground_color.xyz, float3(sqrt(fast::clamp(-_253.y, 0.0, 1.0)))) + ((_33.sun_color_and_disc.xyz * _33.sun_dir_and_intensity.w) * (float3(smoothstep(_376 - _379, _376 + _379, _372)) + (float3(1.0, 0.64999997615814208984375, 0.3499999940395355224609375) * (exp(abs(_253.y) * (-9.0)) * (0.039999999105930328369140625 + (0.23999999463558197021484375 * powr(_372, 8.0)))))));
        _420 = float4(_413, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _420;
    return out;
}
