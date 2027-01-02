#include "raster_input.hlsli"
#include "camera_depth.hlsli"
#include "coverage.hlsli"
#include "weather_light.hlsli"

Texture2D<float> main_depth : register(t0, space2);
Texture2D<float4> scene_color : register(t1, space2);
TextureCube<float4> env_tex : register(t2, space2);
Texture2D<float4> wet_mask_tex : register(t3, space2);
SamplerState depth_samp : register(s0, space2);
SamplerState scene_samp : register(s1, space2);
SamplerState env_samp : register(s2, space2);
SamplerState wet_mask_samp : register(s3, space2);

// Mirror the scene block without importing the shadow textures or cascades.
// The cook checks this declaration against pbr_scene.hlsli.
cbuffer PbrSceneUniform : register(b1, space3) {
    float4 camera_pos;
    float4 sun_dir_and_intensity;
    float4 sun_color;   // .w = rain clock in seconds
    // .w = X and Z components of the windward snow tilt.
    float4 hemi_sky;
    float4 hemi_ground;
    float4 fog_color_density;
    float4 shadow_texel_bias;
    float2 inv_screen;
    float ao_strength;
    float max_lod;
    uint flags;
    uint lamp_count;
    uint shadow_lamp;
    float ibl_strength;
    column_major float4x4 spot_light_vp;
    float4 sh[9];
    float4 lamp_pos_radius[6];
    float4 lamp_color_intensity[6];
    float4 lamp_dir_outer[6];
    float4 lamp_inner_spot[6]; // inner cosine, spot flag, peak radiance (0 disables), reserved
    float4 weather; // accumulated wetness, rain intensity, snow amount, overcast
    float4 art_shadow_rim;  // shadow tint rgb, rim strength
    float4 art_haze_amount; // haze tint rgb, haze strength
    float4 art_rim_foliage; // rim tint rgb, foliage strength
    float4 art_moss_amount; // moss tint rgb, moss strength
};
float3 hemisphere(float3 n) {
    return overcast_radiance(lerp(hemi_ground.rgb, hemi_sky.rgb, n.y * 0.5 + 0.5), weather.w);
}

#include "weather.hlsli"

cbuffer WetSsrUniform : register(b0, space3) {
    column_major float4x4 inv_view_proj;
    column_major float4x4 view_proj;
    float4 mask_extent;
    float4 ssr_params; // strength, distance, thickness, steps
    float4 gates;      // wetness threshold, max roughness, minimum normal y, authored mask
    float4 trace;      // near, edge fade, blur radius, bump strength
    float4 tint_pad;
    float4 height_bounds; // min Y, max Y, outward fade distance, unused
};

float3 unproject(float2 uv, float depth) {
    float4 h = mul(inv_view_proj, float4(camera_ndc(uv), depth, 1));
    return h.xyz / h.w;
}

// Choose a one-sided difference on the same surface. Invalid or off-screen
// neighbors cannot win, and a missing axis rejects the pixel entirely.
float3 tangent_at(float2 uv, float2 step_uv, float z, float3 p) {
    float a = main_depth.SampleLevel(depth_samp, uv - step_uv, 0);
    float b = main_depth.SampleLevel(depth_samp, uv + step_uv, 0);
    if (any(uv - step_uv < 0)) a = 0;
    if (any(uv + step_uv > 1)) b = 0;
    if (a == 0 && b == 0) return 0;
    if (b == 0 || (a > 0 && abs(trace.x / a - z) < abs(trace.x / b - z)))
        return p - unproject(uv - step_uv, a);
    return unproject(uv + step_uv, b) - p;
}

float3 surface_mask(float3 p, float3 n, float pixel_size) {
    if (gates.w != 0) {
        float2 size = mask_extent.zw - mask_extent.xy;
        if (any(size <= 0)) return 0;
        float2 uv = (p.xz - mask_extent.xy) / size;
        if (any(uv < 0) || any(uv > 1)) return 0;
        return saturate(wet_mask_tex.SampleLevel(wet_mask_samp, uv, 0).rgb);
    }
    float wet = max(weather.x, 0.85 * weather.y);
    float3 albedo = 1, normal = n;
    float metal = 0, rough = 0.65;
    float2 film = surface_weather(p, n, pixel_size, 1, 1, albedo, rough, metal, normal);
    return float3(wet * (1 - film.y), rough, 1 - film.x);
}

float3 blurred_hit(float2 uv, float rough) {
    float2 d = inv_screen * (trace.z * rough * rough);
    float3 c = 0.4 * scene_color.SampleLevel(scene_samp, uv, 0).rgb;
    c += 0.15 * scene_color.SampleLevel(scene_samp, clamp(uv + float2(d.x, 0), 0.002, 0.998), 0).rgb;
    c += 0.15 * scene_color.SampleLevel(scene_samp, clamp(uv - float2(d.x, 0), 0.002, 0.998), 0).rgb;
    c += 0.15 * scene_color.SampleLevel(scene_samp, clamp(uv + float2(0, d.y), 0.002, 0.998), 0).rgb;
    c += 0.15 * scene_color.SampleLevel(scene_samp, clamp(uv - float2(0, d.y), 0.002, 0.998), 0).rgb;
    return c;
}

bool behind_surface(float2 uv, float ray_z, float start_z, out float gap) {
    float depth = main_depth.SampleLevel(depth_samp, uv, 0);
    float scene_z = trace.x / max(depth, 1e-10);
    gap = ray_z - scene_z;
    return depth > 0 && scene_z > start_z - 0.12 && gap >= 0;
}

// Same reciprocal-depth march as Water 01. Refine crossings before testing
// thickness so the first coarse step behind a thin object can still hit it.
float3 reflection(float2 uv, float3 p, float3 r, float3 view, float rough, float3 env) {
    float4 start = mul(view_proj, float4(p, 1));
    float4 dir = mul(view_proj, float4(r, 0));
    float distance = ssr_params.y;
    if (dir.w < 0) distance = min(distance, (trace.x - start.w) / dir.w);
    if (distance <= 0) return env;
    float4 end_clip = start + dir * distance;
    float2 end_uv = end_clip.xy / end_clip.w * float2(0.5, -0.5) + 0.5;
    float inv0 = 1 / start.w, inv1 = 1 / end_clip.w;
    float jitter = coverage_ign(uv / inv_screen);
    float prev_s = 0;
    bool front = true;
    uint steps = uint(ssr_params.w);
    for (uint i = 1; i <= steps; ++i) {
        float f = (float(i) - 0.5 + 0.5 * jitter) / steps;
        float s = f * (0.45 + 0.55 * f);
        float2 q = lerp(uv, end_uv, s);
        if (any(q < 0.002) || any(q > 0.998)) break;
        float gap;
        bool behind = behind_surface(q, 1 / lerp(inv0, inv1, s), start.w, gap);
        bool crossed = front && behind;
        float lo = prev_s, hi = s;
        prev_s = s;
        front = !behind;
        if (!crossed) continue;
        for (uint j = 0; j < 6; ++j) {
            float mid = (lo + hi) * 0.5;
            if (behind_surface(lerp(uv, end_uv, mid), 1 / lerp(inv0, inv1, mid), start.w, gap)) hi = mid;
            else lo = mid;
        }
        q = lerp(uv, end_uv, hi);
        float ray_z = 1 / lerp(inv0, inv1, hi);
        if (any(q < 0.002) || any(q > 0.998) || length((q - uv) / inv_screen) < 1.5) continue;
        if (!behind_surface(q, ray_z, start.w, gap) || gap > ssr_params.z * (1 + 0.06 * ray_z)) continue;
        float2 border = min(q, 1 - q);
        float edge = smoothstep(0.002, trace.y, min(border.x, border.y));
        float fade = (1 - smoothstep(0.75, 1, hi)) * (1 - smoothstep(0.55, 0.92, dot(r, view)));
        return lerp(env, blurred_hit(q, rough), edge * fade);
    }
    return env;
}

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float raw = main_depth.SampleLevel(depth_samp, uv, 0);
    if (raw == 0) return 0;
    float3 p = unproject(uv, raw);
    float y_gate = smoothstep(height_bounds.x - height_bounds.z, height_bounds.x, p.y)
                 * (1 - smoothstep(height_bounds.y, height_bounds.y + height_bounds.z, p.y));
    if (y_gate <= 0) return 0;
    float3 dx = tangent_at(uv, float2(inv_screen.x, 0), trace.x / raw, p);
    float3 dy = tangent_at(uv, float2(0, inv_screen.y), trace.x / raw, p);
    float3 n = cross(dy, dx);
    if (dot(n,n) < 1e-24) return 0;
    n = normalize(n);
    if (n.y < gates.z) return 0;
    float pixel_size = max(length(dx), length(dy));
    float3 mask = surface_mask(p, n, pixel_size);
    mask.r *= y_gate;
    if (mask.r <= gates.x || mask.g >= gates.y) return 0;
    float2 noise = float2(weather_noise(p.xz * 15), weather_noise(p.zx * 19 + 4)) - 0.5;
    float2 slope = noise * (mask.b * mask.g * trace.w) + rain_slope(p.xz, pixel_size);
    n = normalize(n + float3(slope.x, 0, slope.y));
    float3 view = normalize(camera_pos.xyz - p);
    float3 r = reflect(-view, n);
    float3 env = hemisphere(r);
    if ((flags & 16u) != 0)
        env = overcast_radiance(env_tex.SampleLevel(env_samp, r, mask.g * max_lod).rgb, weather.w) * ibl_strength;
    float weight = ssr_params.x * smoothstep(gates.x, 1, mask.r) * (1 - smoothstep(0, gates.y, mask.g));
    // Boost puddles at oblique angles while retaining 4% normal-incidence reflectance.
    float nv = saturate(dot(n, view));
    float f = lerp(0.04, 1.0, pow(1.0 - nv, 5.0));
    f = lerp(f, 1.0, 0.22 * (1 - smoothstep(0.45, 1.0, nv)));
    return float4(reflection(uv, p, r, view, mask.g, env) * tint_pad.rgb, weight * f);
}
