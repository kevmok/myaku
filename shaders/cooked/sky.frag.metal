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
    float4 _400;
    do
    {
        float4 _262 = _33.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 1.0, 1.0);
        float4 _239 = _262;
        float3 _272 = fast::normalize(_262.xyz - (_33.camera_pos.xyz * _239.w));
        float3 _240 = _272;
        if ((_33.flags.x & 1u) == 0u)
        {
            _400 = float4(_33.horizon_color.xyz, 1.0);
            break;
        }
        float2 _287 = _272.xz;
        if (_33.sun_dir_and_intensity.w <= 0.0)
        {
            _400 = float4(mix(mix(_33.horizon_color.xyz, _33.zenith_color.xyz, float3(sqrt(fast::clamp(_240.y, 0.0, 1.0)))), _33.ground_color.xyz, float3(sqrt(fast::clamp(-_240.y, 0.0, 1.0)))), 1.0);
            break;
        }
        float _377 = cos(_33.sun_color_and_disc.w);
        float3 _393 = mix(sky_view.sample(sky_sampler, float2(acos(fast::clamp(dot(_287, _33.sun_dir_and_intensity.xz) * rsqrt(fast::max(1.0000000133514319600180897396058e-10, dot(_287, _287) * dot(_33.sun_dir_and_intensity.xz, _33.sun_dir_and_intensity.xz))), -1.0, 1.0)) * 0.3183098733425140380859375, sqrt(asin(fast::clamp(_240.y, 0.0, 1.0)) * 0.636619746685028076171875)), level(0.0)).xyz * _33.sun_color_and_disc.xyz, _33.ground_color.xyz * _33.ground_color.w, float3(smoothstep(0.0, 0.119999997317790985107421875, -_240.y))) + ((_33.sun_color_and_disc.xyz * _33.sun_dir_and_intensity.w) * smoothstep(_377 - 3.9999998989515006542205810546875e-05, _377 + 3.9999998989515006542205810546875e-05, dot(_272, _33.sun_dir_and_intensity.xyz)));
        _400 = float4(_393, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _400;
    return out;
}
