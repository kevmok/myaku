#include "raster_input.hlsli"
#include "camera_depth.hlsli"

Texture2D<float> main_depth : register(t0, space2);
Texture2DArray<float> sun_depth : register(t1, space2);
Texture2D<float> spot_depth : register(t2, space2);
Texture2D<float4> mask_tex : register(t3, space2);
SamplerState depth_samp : register(s0, space2);
SamplerState sun_samp : register(s1, space2);
SamplerState spot_samp : register(s2, space2);
SamplerState mask_samp : register(s3, space2);

#include "pbr_scene.hlsli"

cbuffer AtmosphereLightUniform : register(b0, space3) {
    column_major float4x4 inv_view_proj;
    column_major float4x4 orientation_inv_vp;
    uint4 depth_flags;   // reverse Z, orthographic camera, pass, shadow mode
    uint4 light_flags;   // tiled mask, step count, surface disc, orthographic projector
    float4 origin_range;
    float4 right_width;
    float4 up_height;
    float4 dir_surface;
    float4 color_scatter;
    float4 mask_transform;
    float4 medium;       // density, anisotropy, base height, falloff
    float4 planet_radius;
    float4 rim_thickness;
    float4 sun_rim_gain;
    float4 disc_softness;
};

// Clip the current ray interval against one pair of projector planes.
bool clip_slab(float origin, float direction, float lo, float hi, inout float2 interval) {
    if (abs(direction) < 1e-8) return origin >= lo && origin <= hi;
    float2 t = (float2(lo, hi) - origin) / direction;
    interval.x = max(interval.x, min(t.x, t.y));
    interval.y = min(interval.y, max(t.x, t.y));
    return interval.y > interval.x;
}

float3 unproject(float2 uv, float depth) {
    float4 h = mul(inv_view_proj, float4(camera_ndc(uv), depth, 1));
    return h.xyz / h.w;
}

// Compare linear depth deltas as in wet SSR. The common near or far-near
// scale cancels, and forward orthographic depth is already linear.
float3 tangent_at(float2 uv, float2 step_uv, float raw, float3 p) {
    float a = main_depth.SampleLevel(depth_samp, uv - step_uv, 0);
    float b = main_depth.SampleLevel(depth_samp, uv + step_uv, 0);
    bool forward = depth_flags.x == 0;
    bool left = all(uv - step_uv >= 0) && !camera_empty(a, forward);
    bool right = all(uv + step_uv <= 1) && !camera_empty(b, forward);
    if (!left && !right) return 0;
    float da = abs(a - raw), db = abs(b - raw);
    if (!right || (left && (forward ? da < db : da * b < db * a)))
        return p - unproject(uv - step_uv, a);
    return unproject(uv + step_uv, b) - p;
}

float3 projected_light(float3 p, float rotation, float3 geom, float3 dx, float3 dy) {
    float3 local = p - origin_range.xyz;
    float z = dot(local, dir_surface.xyz);
    if (z <= 0 || z > origin_range.w) return 0;
    float scale = light_flags.w != 0 ? 1.0 : z / origin_range.w;
    float2 aperture = float2(dot(local, right_width.xyz), -dot(local, up_height.xyz))
                    / (scale * float2(right_width.w, up_height.w));
    float2 uv = (0.5 + 0.5 * aperture) * mask_transform.xy + mask_transform.zw;
    float edge = 1;
    if (light_flags.x != 0) {
        uv = frac(uv);
    } else {
        float2 extent = max(abs(aperture), abs(uv * 2 - 1));
        edge = 1 - smoothstep(0.94, 1.0, max(extent.x, extent.y));
        if (edge <= 0) return 0;
        uv = saturate(uv);
    }
    float3 mask = saturate(mask_tex.SampleLevel(mask_samp, uv, 0).rgb);
    if (!any(mask > 0)) return 0;
    // Only air samples have no receiver plane or normal offset.
    bool air = depth_flags.z != 1;
    float visibility = 1;
    if (depth_flags.w == 1 && (flags & 2u) != 0)
        visibility = sunlight_visibility(p, air ? sun_dir_and_intensity.xyz : geom, dx, dy, rotation);
    if (depth_flags.w == 2 && shadow_lamp < lamp_count) {
        float3 delta = lamp_pos_radius[shadow_lamp].xyz - p;
        float3 l = delta * rsqrt(max(dot(delta, delta), 1e-6));
        visibility = shadow_filter(-1, spot_light_vp, p, air ? l : geom, l, dx, dy, rotation);
    }
    return color_scatter.rgb * mask * (edge * visibility);
}

float3 planetary_limb(float3 ray) {
    float3 axis = planet_radius.xyz;
    float cosine = clamp(dot(ray, axis), -1.0, 1.0);
    float altitude = acos(cosine) - planet_radius.w;
    float3 radial = ray - axis * cosine;
    float lit = saturate(dot(radial, sun_dir_and_intensity.xyz) * rsqrt(max(1e-8, dot(radial, radial))));
    float rim = 1 - smoothstep(0, rim_thickness.w, abs(altitude));
    float3 sky = lerp(rim_thickness.rgb, sun_rim_gain.rgb, lit * lit) * (rim * sun_rim_gain.w);
    if (light_flags.z != 0)
        sky += disc_softness.rgb * (1 - smoothstep(-disc_softness.w, disc_softness.w, altitude));
    return sky;
}

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float raw = main_depth.SampleLevel(depth_samp, uv, 0);
    bool sky = camera_empty(raw, depth_flags.x == 0);
    bool ortho = depth_flags.y != 0;
    float3 ray = sky_direction(uv, orientation_inv_vp, ortho);
    float2 pixel = uv / inv_screen;
    float rotation = screen_rotation(pixel);
    if (depth_flags.z == 1) {
        if (sky) return float4(planetary_limb(ray), 0);
        if (dir_surface.w <= 0) return 0;
        float3 surface = unproject(uv, raw);
        float3 dx = tangent_at(uv, float2(inv_screen.x, 0), raw, surface);
        float3 dy = tangent_at(uv, float2(0, inv_screen.y), raw, surface);
        float3 geom = cross(dy, dx);
        if (dot(geom, geom) < 1e-24) return 0;
        geom = normalize(geom);
        if (dot(geom, ray) > 0) geom = -geom;
        return float4(projected_light(surface, rotation, geom, dx, dy) * dir_surface.w, 0);
    }

    float3 origin = camera_pos.xyz;
    if (ortho) origin = unproject(uv, 0);
    float3 local = origin - origin_range.xyz;
    // Start with the visible camera segment, then intersect the projector's
    // far-aperture box. Projector range is measured along its own axis.
    float2 interval = float2(0, 1e30);
    if (!sky) interval.y = length(unproject(uv, raw) - origin);
    if (!clip_slab(dot(local, right_width.xyz), dot(ray, right_width.xyz),
                   -right_width.w, right_width.w, interval)) return 0;
    if (!clip_slab(dot(local, up_height.xyz), dot(ray, up_height.xyz),
                   -up_height.w, up_height.w, interval)) return 0;
    if (!clip_slab(dot(local, dir_surface.xyz), dot(ray, dir_surface.xyz),
                   0, origin_range.w, interval)) return 0;
    float step_size = (interval.y - interval.x) / light_flags.y;
    float jitter = clamp(coverage_ign(pixel), 0.001, 0.999);
    float g = medium.y;
    float mu = dot(-ray, dir_surface.xyz);
    float phase = (1 - g*g) / (4 * PI * pow(max(1e-4, 1 + g*g - 2*g*mu), 1.5));
    float3 sum = 0;
    float transmittance = 1;
    for (uint i = 0; i < light_flags.y; ++i) {
        float t = interval.x + (float(i) + jitter) * step_size;
        float3 p = origin + ray * t;
        float density = medium.x * exp(-max(0, p.y - medium.z) * medium.w);
        float tr = exp(-density * step_size);
        sum += projected_light(p, rotation, 0, 0, 0) * (transmittance * (1 - tr));
        transmittance *= tr;
    }
    return float4(sum * (phase * color_scatter.w), 0);
}
