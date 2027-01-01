#include "raster_input.hlsli"
#include "camera_depth.hlsli"
Texture2D<float4> sky_view : register(t0, space2);
SamplerState sky_sampler : register(s0, space2);
cbuffer SkyFragUniform : register(b0, space3) {
    column_major float4x4 inv_view_proj;
    float4 camera_pos; // .w = overcast
    float4 sun_dir_and_intensity;
    float4 sun_color_and_disc;
    // rgb = zenith color, w = cloud_coverage (0 disables clouds).
    float4 zenith_color;
    // rgb = horizon color, w = cloud_time_s.
    float4 horizon_color;
    float4 ground_color;
    // x = scene flags + bit 6 for orthographic, y = sky feature bits (bit 0 = twilight/moon/stars, bit 1 = FBM clouds).
    // zw = wind offset of the overcast layer, stored as float bits.
    uint4 flags;
};

#include "weather_light.hlsli"

float sky_hash31(float3 p) {
    p = frac(p * float3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yxz + 33.33);
    return frac((p.x + p.y) * p.z);
}

float sky_fbm2(float2 p) {
    float v = 0.62 * weather_noise(p);
    float2 q = float2(p.x * 1.6 - p.y * 1.2, p.x * 1.2 + p.y * 1.6) + float2(11.3, 7.1);
    v += 0.38 * weather_noise(q);
    return v;
}

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float3 ray = sky_direction(uv, inv_view_proj, (flags.x & 64u) != 0u);
    if ((flags.x & 1u) == 0u) return float4(horizon_color.rgb, 1.0);
    float2 horiz = ray.xz, sun_h = sun_dir_and_intensity.xz;
    float az = acos(clamp(dot(horiz,sun_h)*rsqrt(max(1e-10,dot(horiz,horiz)*dot(sun_h,sun_h))),-1,1));
    float2 coord = float2(az/3.14159265, sqrt(asin(saturate(ray.y))/1.57079633));

    bool twilight_on = (flags.y & 1u) != 0u;
    float overcast = camera_pos.w;
    float authored = (flags.y & 2u) != 0u ? saturate(zenith_color.w) : 0.0;

    // Default path (flags.y == 0) is bit-identical to v0.2.0, preserving white-furnace tests.
    if (!twilight_on && sun_dir_and_intensity.w <= 0) {
        float3 gradient = lerp(horizon_color.rgb, zenith_color.rgb, sqrt(saturate(ray.y)));
        float3 sky = lerp(gradient, ground_color.rgb, sqrt(saturate(-ray.y)));
        return float4(overcast_radiance(sky, overcast), 1);
    }

    float3 air = sun_dir_and_intensity.w > 0
        ? sky_view.SampleLevel(sky_sampler, coord, 0).rgb * sun_color_and_disc.rgb
        : float3(0.0, 0.0, 0.0);
    float3 sky = lerp(air, ground_color.rgb * ground_color.w, smoothstep(0, 0.12, -ray.y));
    float alignment = dot(ray, sun_dir_and_intensity.xyz);
    float disc_cos = cos(sun_color_and_disc.w);
    float disc = smoothstep(disc_cos - 0.00004, disc_cos + 0.00004, alignment);
    float3 out_rgb = sky + sun_color_and_disc.rgb * sun_dir_and_intensity.w * disc * (1.0 - overcast);

    if (twilight_on) {
        float day_fac = smoothstep(-0.14, 0.06, sun_dir_and_intensity.y);
        float night_fac = 1.0 - day_fac;
        float3 night_grad = lerp(horizon_color.rgb, zenith_color.rgb, sqrt(saturate(ray.y)));
        float3 night_sky = lerp(night_grad, ground_color.rgb * ground_color.w, smoothstep(0.0, 0.12, -ray.y));
        // Opposite moon disc and procedural starfield above the horizon.
        float3 moon_dir = normalize(-sun_dir_and_intensity.xyz + float3(0.0, 0.02, 0.0));
        float moon_align = dot(ray, moon_dir);
        float moon_disc = smoothstep(0.99935, 0.99955, moon_align) * smoothstep(0.0, 0.08, ray.y);
        float star_cell = sky_hash31(floor(ray * 260.0));
        float stars = pow(star_cell, 42.0) * smoothstep(0.02, 0.25, ray.y) * 2.4;
        float3 night_total = night_sky + float3(0.75, 0.84, 1.0) * (moon_disc * 1.6 + stars) * (1.0 - overcast);
        out_rgb = lerp(night_total, out_rgb, day_fac);
        // Subtle twilight horizon glow near sunset/sunrise.
        float twilight_band = (1.0 - abs(day_fac * 2.0 - 1.0)) * exp(-abs(ray.y) * 6.0);
        out_rgb += horizon_color.rgb * twilight_band * 0.28 * night_fac;
    }

    if ((authored > 0.001 || overcast > 0.0) && ray.y > 0.01) {
        float coverage = lerp(authored, 1.0, overcast);
        float2 drift = float2(0.028, 0.014) * horizon_color.w + asfloat(flags.zw);
        float2 cuv = ray.xz / max(ray.y, 0.08) * 0.28 + drift;
        float d_here = sky_fbm2(cuv);
        float2 sun_off = normalize(sun_dir_and_intensity.xz + float2(1e-4, 0.0)) * 0.09;
        float d_sun = sky_fbm2(cuv + sun_off);
        float thresh = lerp(0.76, 0.30, coverage);
        float density = smoothstep(thresh, thresh + 0.28, d_here);
        if (authored <= 0.001) density *= overcast;
        density = lerp(density, 0.72 + 0.28 * d_here, overcast * overcast);
        float horizon_fade = smoothstep(0.02, 0.18, ray.y);
        float lit_edge = saturate(0.55 + (d_here - d_sun) * 2.8);
        float sun_up = saturate(sun_dir_and_intensity.y * 3.0 + 0.35);
        float3 cloud_dark = lerp(horizon_color.rgb * 0.35, float3(0.32, 0.38, 0.48), sun_up);
        float3 cloud_lit = lerp(horizon_color.rgb * 0.85, sun_color_and_disc.rgb * max(sun_dir_and_intensity.w * 0.55, 0.85), sun_up);
        float3 cloud_col = lerp(cloud_dark, cloud_lit, lit_edge);
        out_rgb = lerp(out_rgb, cloud_col * (1.0 - 0.52 * overcast), density * horizon_fade * 0.88);
    }

    return float4(overcast_radiance(out_rgb, overcast), 1.0);
}
