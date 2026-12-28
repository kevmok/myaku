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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SkyHdrFragUniform& _96 [[buffer(0)]], texture2d<float> hdr_sky_tex [[texture(0)]], sampler hdr_sky_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float3 _209 = fast::normalize((_96.inv_view_proj * select(float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0), float4(0.0, 0.0, 1.0, 0.0), bool4(_96.rotation.z > 0.5))).xyz);
    float3 _213 = float3((_209.x * _96.rotation.x) - (_209.z * _96.rotation.y), _209.y, (_209.x * _96.rotation.y) + (_209.z * _96.rotation.x));
    float3 _275 = hdr_sky_tex.sample(hdr_sky_samp, float2(fract(0.5 + (precise::atan2(_213.z, _213.x) * 0.15915493667125701904296875)), acos(fast::clamp(_213.y, -1.0, 1.0)) * 0.3183098733425140380859375), level(0.0)).xyz * _96.gain.xyz;
    float3 _327;
    do
    {
        if (_96.gain.w <= 0.0)
        {
            _327 = _275;
            break;
        }
        _327 = mix(_275, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_275, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_96.gain.w));
        break;
    } while(false);
    out._entryPointOutput = float4(_327, 1.0);
    return out;
}
