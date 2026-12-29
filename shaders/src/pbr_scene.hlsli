// Scene block, lighting and fog shared by the forward PBR, terrain and water stages.
// The including stage declares sun_depth, spot_depth and their samplers first.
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

static const float PI = 3.14159265;

#include "eon.hlsli"
#include "shadow_filter.hlsli"
#include "coverage.hlsli"
#include "weather_light.hlsli"
#include "weather.hlsli"

float3 fresnel(float3 f0, float cosine) {
    return f0 + (1.0 - f0) * pow(1.0 - saturate(cosine), 5.0);
}

float3 direct_light(float3 n, float3 v, float3 l, float3 f0, float3 diffuse, float roughness, float3 energy, float3 compensation) {
    float nl = saturate(dot(n, l));
    float nv = max(dot(n, v), 1e-4);
    float3 h = (v + l) * rsqrt(max(dot(v + l, v + l), 1e-8));
    float nh = saturate(dot(n, h));
    float alpha = roughness * roughness;
    float a2 = alpha * alpha;
    float d = (1.0 - nh * nh) + nh * nh * a2;
    float ndf = a2 / (PI * d * d);
    // Height-correlated Smith visibility already includes 1 / (4 N.L N.V).
    float gv = nl * sqrt(nv * nv * (1.0 - a2) + a2);
    float gl = nv * sqrt(nl * nl * (1.0 - a2) + a2);
    float visibility = 0.5 / max(gv + gl, 1e-6);
    float3 f = fresnel(f0, dot(v, h));
    return nl * ((1 - energy) * eon(diffuse,roughness,nv,nl,dot(v,l),false) + ndf * visibility * f * compensation);
}

// Brinck & Maximov (Uncharted 4) / Jimenez 2016 direct-light micro-shadowing.
// Exact 1.0 identity whenever ao >= 0.7071 (preserves unit-radiance white furnace).
float compute_micro_shadow(float ao, float nl, float strength) {
    float aperture = 2.0 * ao * ao;
    return lerp(1.0, saturate(nl + aperture - 1.0), strength);
}

// Real SH, bands 0..2 in increasing m order. Coefficients include cosine convolution.
float3 irradiance(float3 n) {
    float3 rgb = max(0.0, 0.282095 * sh[0].rgb
        + 0.488603 * (sh[1].rgb * n.y + sh[2].rgb * n.z + sh[3].rgb * n.x)
        + 1.092548 * (sh[4].rgb * n.x * n.y + sh[5].rgb * n.y * n.z + sh[7].rgb * n.x * n.z)
        + 0.315392 * sh[6].rgb * (3.0 * n.z * n.z - 1.0)
        + 0.546274 * sh[8].rgb * (n.x * n.x - n.y * n.y));
    return overcast_radiance(rgb, weather.w);
}

float3 hemisphere(float3 n) {
    return overcast_radiance(lerp(hemi_ground.rgb, hemi_sky.rgb, n.y * 0.5 + 0.5), weather.w);
}

// Scale every channel together so limiting a bright impact preserves its hue.
float lamp_scale(uint i, float3 radiance) {
    float cap = lamp_inner_spot[i].z;
    if (cap <= 0.0) return 1.0;
    return cap / max(cap, max(radiance.r, max(radiance.g, radiance.b)));
}

// Inverse-square falloff of lamp i, with its range window, cone and shadow. Returns the direction in l.
float lamp_falloff(uint i, float3 pos, float3 geom, float3 dx, float3 dy, float rotation, out float3 l) {
    float3 delta = lamp_pos_radius[i].xyz - pos;
    float d2 = max(dot(delta, delta), 1e-6);
    l = delta * rsqrt(d2);
    float radius = lamp_pos_radius[i].w;
    float ratio = d2 / max(radius * radius, 1e-6);
    float window = saturate(1.0 - ratio * ratio);
    float falloff = window * window / max(d2, 0.01);
    if (lamp_inner_spot[i].y > 0.5) {
        float outer = lamp_dir_outer[i].w;
        float inner = max(outer + 1e-5, lamp_inner_spot[i].x);
        falloff *= smoothstep(outer, inner, dot(-l, lamp_dir_outer[i].xyz));
        if (i == shadow_lamp)
            falloff *= shadow_filter(-1, spot_light_vp, pos, geom, l, dx, dy, rotation);
    }
    // Bound incident light on every receiver after distance and range attenuation.
    float4 lamp = lamp_color_intensity[i];
    return falloff * lamp_scale(i, lamp.rgb * lamp.w * falloff);
}

float3 art_shadow_multiplier(float nl, float sun_vis) {
    return lerp(art_shadow_rim.rgb, float3(1.0, 1.0, 1.0), saturate(nl * 2.5) * saturate(sun_vis));
}

float3 art_rim_light(float3 n, float3 view, float3 sun_dir, float ao, float sun_vis, float is_toon) {
    float base_rim = is_toon > 0.5 ? 0.18 : 0.0;
    float strength = base_rim + art_shadow_rim.w;
    if (strength <= 0.0) return 0.0;
    float nv = saturate(dot(n, view));
    float f = 1.0 - nv;
    float fresnel_edge = is_toon > 0.5 ? smoothstep(0.58, 0.76, f) : f * f * f;
    float light_wrap = 0.25 + 0.75 * saturate(dot(n, sun_dir) * 0.5 + 0.5);
    float sky_mask = 0.45 + 0.55 * saturate(n.y * 0.5 + 0.5);
    float sun_scale = min(max(sun_dir_and_intensity.w, 0.0), 4.0) * 0.35 + 0.35;
    float vis_mask = lerp(0.45, 1.0, saturate(sun_vis));
    return art_rim_foliage.rgb * (strength * fresnel_edge * light_wrap * sky_mask * sun_scale * vis_mask * lerp(0.4, 1.0, saturate(ao)));
}

void art_apply_moss(float3 pos, float3 geom, float metallic, inout float3 albedo, inout float rough) {
    float amount = art_moss_amount.w;
    if (amount <= 0.0 || metallic >= 1.0) return;
    float up = smoothstep(0.32, 0.82, geom.y);
    if (up <= 0.0) return;
    float patch = 0.55 + 0.45 * weather_noise(pos.xz * 0.45 + pos.y * 0.17);
    float mask = saturate(amount * up * patch * (1.0 - saturate(metallic)));
    albedo = lerp(albedo, art_moss_amount.rgb, mask * 0.72);
    rough = lerp(rough, max(rough, 0.78), mask);
}

float3 art_foliage_light(float3 n, float3 view, float3 sun_dir, float3 albedo, float is_foliage, float sun_vis) {
    float amount = art_rim_foliage.w;
    if (amount <= 0.0 || is_foliage <= 0.0) return 0.0;
    float nl = dot(n, sun_dir);
    float wrap_extra = max(saturate((nl + 0.45) / 1.45) - saturate(nl), 0.0);
    float b = saturate(dot(view, -sun_dir));
    float backlit = b * b * sqrt(b);
    float3 sun_rad = min(max(sun_color.rgb * max(sun_dir_and_intensity.w, 0.0), 0.0), 6.0);
    float3 warm = max(albedo, 0.0) * float3(1.08, 1.04, 0.72);
    return warm * sun_rad * (amount * is_foliage * (0.28 * wrap_extra + 0.42 * backlit) * lerp(0.35, 1.0, saturate(sun_vis)) / PI);
}

// Blends toward the analytic height fog over the eye ray. coverage scales the scattered
// light for premultiplied colors.
float3 height_fog(float3 rgb, float3 eye, float3 view, float coverage) {
    float haze = saturate(art_haze_amount.w);
    if (haze > 0.0) {
        float k = max(forward_falloff.w, 0.0);
        float x = clamp(-eye.y * k, -40.0, 40.0);
        float integral = abs(x) < 0.001 ? 1.0 - x * 0.5 : (1.0 - exp(-x)) / x;
        float base_d = (flags & 1u) != 0u ? max(fog_color_density.w, 0.0) : 0.0;
        float density = (base_d * (1.0 + 0.5 * haze) + haze * 0.022)
            * exp(clamp((right_base.w - camera_pos.y) * k, -40.0, 40.0));
        float3 base_rgb = (flags & 1u) != 0u ? fog_color_density.rgb : art_haze_amount.rgb;
        float3 fog_rgb = lerp(base_rgb, art_haze_amount.rgb, haze);
        float s = saturate(dot(-view, sun_dir_and_intensity.xyz));
        float s2 = s * s;
        float s4 = s2 * s2;
        float3 scatter = fog_rgb + sun_color.rgb * min(max(sun_dir_and_intensity.w, 0.0), 8.0) * 0.12 * (s4 * s4);
        rgb = lerp(scatter * coverage, rgb, exp(-clamp(density * length(eye) * integral, 0.0, 60.0)));
        return rgb;
    }
    if ((flags & 1u) != 0u && fog_color_density.w > 0.0) {
        float k = max(forward_falloff.w, 0);
        float x = clamp(-eye.y*k, -40, 40);
        float integral = abs(x) < 0.001 ? 1-x*0.5 : (1-exp(-x))/x;
        float density = fog_color_density.w * exp(clamp((right_base.w-camera_pos.y)*k,-40,40));
        float3 scatter = fog_color_density.rgb + sun_color.rgb * sun_dir_and_intensity.w
            * 0.12 * pow(saturate(dot(-view,sun_dir_and_intensity.xyz)),8);
        rgb = lerp(scatter * coverage, rgb, exp(-density * length(eye) * integral));
    }
    return rgb;
}

float screen_rotation(float2 pixel) {
    return 2 * PI * coverage_ign(pixel);
}
