#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SkyHdrFragUniform
{
    float4x4 inv_view_proj;
    float4 rotation;
    float4 gain;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SkyHdrFragUniform& _65 [[buffer(0)]], texture2d<float> hdr_sky_tex [[texture(0)]], sampler hdr_sky_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float3 _164 = fast::normalize((_65.inv_view_proj * select(float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0), float4(0.0, 0.0, 1.0, 0.0), bool4(_65.rotation.z > 0.5))).xyz);
    float3 _168 = float3((_164.x * _65.rotation.x) - (_164.z * _65.rotation.y), _164.y, (_164.x * _65.rotation.y) + (_164.z * _65.rotation.x));
    out._entryPointOutput = float4(hdr_sky_tex.sample(hdr_sky_samp, float2(fract(0.5 + (precise::atan2(_168.z, _168.x) * 0.15915493667125701904296875)), acos(fast::clamp(_168.y, -1.0, 1.0)) * 0.3183098733425140380859375), level(0.0)).xyz * _65.gain.xyz, 1.0);
    return out;
}
