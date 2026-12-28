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
    float4 lamp_inner_spot[6];
    float4 weather; // accumulated wetness, rain intensity, snow amount, overcast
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
    return falloff;
}

// Blends toward the analytic height fog over the eye ray. coverage scales the scattered
// light for premultiplied colors.
float3 height_fog(float3 rgb, float3 eye, float3 view, float coverage) {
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
