#include "raster_input.hlsli"
#include "camera_depth.hlsli"
Texture2D<float4> hdr_sky_tex : register(t0, space2);
SamplerState hdr_sky_samp : register(s0, space2);
cbuffer SkyHdrFragUniform : register(b0, space3) {
    column_major float4x4 inv_view_proj;
    // (cos, sin) of the turn about +Y, orthographic flag, reserved.
    float4 rotation;
    // rgb multiplier, then overcast.
    float4 gain;
};

#include "weather_light.hlsli"

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float3 ray = sky_direction(uv, inv_view_proj, rotation.z > 0.5);
    float3 r = float3(ray.x * rotation.x - ray.z * rotation.y, ray.y, ray.x * rotation.y + ray.z * rotation.x);
    float2 at = float2(frac(0.5 + atan2(r.z, r.x) / 6.28318531), acos(clamp(r.y, -1.0, 1.0)) / 3.14159265);
    // An explicit level ignores the derivative jump where atan2 wraps.
    float3 rgb = hdr_sky_tex.SampleLevel(hdr_sky_samp, at, 0).rgb * gain.rgb;
    return float4(overcast_radiance(rgb, gain.w), 1.0);
}
