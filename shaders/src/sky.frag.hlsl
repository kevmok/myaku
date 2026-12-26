Texture2D<float4> sky_view : register(t0, space2);
SamplerState sky_sampler : register(s0, space2);
cbuffer SkyFragUniform : register(b0, space3) {
    column_major float4x4 inv_view_proj;
    float4 camera_pos;
    float4 sun_dir_and_intensity;
    float4 sun_color_and_disc;
    float4 zenith_color;
    float4 horizon_color;
    float4 ground_color;
    uint4 flags;
};

float4 fs_main(float2 uv : TEXCOORD0) : SV_Target0 {
    float4 far_point = mul(inv_view_proj, float4(uv * float2(2, -2) + float2(-1, 1), 1, 1));
    float3 ray = normalize(far_point.xyz - camera_pos.xyz * far_point.w);
    if ((flags.x & 1u) == 0u) return float4(horizon_color.rgb, 1.0);
    float2 horiz = ray.xz, sun_h = sun_dir_and_intensity.xz;
    float az = acos(clamp(dot(horiz,sun_h)*rsqrt(max(1e-10,dot(horiz,horiz)*dot(sun_h,sun_h))),-1,1));
    float2 coord = float2(az/3.14159265, sqrt(asin(saturate(ray.y))/1.57079633));
    float3 air = sky_view.SampleLevel(sky_sampler,coord,0).rgb;
    float3 sky = air * sun_color_and_disc.rgb + lerp(horizon_color.rgb,zenith_color.rgb,sqrt(saturate(ray.y)))*0.35;
    sky = lerp(sky,ground_color.rgb,sqrt(saturate(-ray.y)*1.0));
    float alignment = saturate(dot(ray, sun_dir_and_intensity.xyz));
    float disc_cos = cos(max(0.001, sun_color_and_disc.w));
    float edge = max(fwidth(alignment), 1e-6);
    float disc = smoothstep(disc_cos - edge, disc_cos + edge, alignment);
    float glow = exp(-abs(ray.y) * 9.0) * (0.04 + 0.24 * pow(alignment, 8.0));
    float3 sun = sun_color_and_disc.rgb * sun_dir_and_intensity.w;
    return float4(sky + sun * (disc + glow * float3(1.0, 0.65, 0.35)), 1.0);
}
