Texture2D<float4> hdr_sky_tex : register(t0, space2);
SamplerState hdr_sky_samp : register(s0, space2);
cbuffer SkyHdrFragUniform : register(b0, space3) {
    column_major float4x4 inv_view_proj;
    // (cos, sin) of the turn about +Y.
    float4 rotation;
    // rgb multiplier.
    float4 gain;
};

float4 fs_main(float2 uv : TEXCOORD0) : SV_Target0 {
    // Both ends of the pixel's line, because orthographic rays do not start at the eye.
    float2 ndc = uv * float2(2, -2) + float2(-1, 1);
    float4 near_p = mul(inv_view_proj, float4(ndc, 0, 1));
    float4 far_p = mul(inv_view_proj, float4(ndc, 1, 1));
    float3 ray = normalize(far_p.xyz / far_p.w - near_p.xyz / near_p.w);
    float3 r = float3(ray.x * rotation.x - ray.z * rotation.y, ray.y, ray.x * rotation.y + ray.z * rotation.x);
    float2 at = float2(frac(0.5 + atan2(r.z, r.x) / 6.28318531), acos(clamp(r.y, -1.0, 1.0)) / 3.14159265);
    // An explicit level ignores the derivative jump where atan2 wraps.
    return float4(hdr_sky_tex.SampleLevel(hdr_sky_samp, at, 0).rgb * gain.rgb, 1.0);
}
