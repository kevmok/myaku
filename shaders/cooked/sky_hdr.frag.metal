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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SkyHdrFragUniform& _34 [[buffer(0)]], texture2d<float> hdr_sky_tex [[texture(0)]], sampler hdr_sky_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float2 _162 = (in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0);
    float4 _169 = _34.inv_view_proj * float4(_162, 0.0, 1.0);
    float4 _153 = _169;
    float4 _176 = _34.inv_view_proj * float4(_162, 1.0, 1.0);
    float4 _154 = _176;
    float3 _155 = fast::normalize((_176.xyz / float3(_154.w)) - (_169.xyz / float3(_153.w)));
    float3 _156 = float3((_155.x * _34.rotation.x) - (_155.z * _34.rotation.y), _155.y, (_155.x * _34.rotation.y) + (_155.z * _34.rotation.x));
    out._entryPointOutput = float4(hdr_sky_tex.sample(hdr_sky_samp, float2(fract(0.5 + (precise::atan2(_156.z, _156.x) * 0.15915493667125701904296875)), acos(fast::clamp(_156.y, -1.0, 1.0)) * 0.3183098733425140380859375), level(0.0)).xyz * _34.gain.xyz, 1.0);
    return out;
}
