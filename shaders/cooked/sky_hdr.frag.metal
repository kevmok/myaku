#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SkyHdrFragUniform
{
    float4x4 inv_view_proj;
    float4 camera_pos;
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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SkyHdrFragUniform& _31 [[buffer(0)]], texture2d<float> hdr_sky_tex [[texture(0)]], sampler hdr_sky_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _153 = _31.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 1.0, 1.0);
    float4 _139 = _153;
    float3 _140 = fast::normalize(_153.xyz - (_31.camera_pos.xyz * _139.w));
    float3 _141 = float3((_140.x * _31.rotation.x) - (_140.z * _31.rotation.y), _140.y, (_140.x * _31.rotation.y) + (_140.z * _31.rotation.x));
    out._entryPointOutput = float4(hdr_sky_tex.sample(hdr_sky_samp, float2(fract(0.5 + (precise::atan2(_141.z, _141.x) * 0.15915493667125701904296875)), acos(fast::clamp(_141.y, -1.0, 1.0)) * 0.3183098733425140380859375), level(0.0)).xyz * _31.gain.xyz, 1.0);
    return out;
}
