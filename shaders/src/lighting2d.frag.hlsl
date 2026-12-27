#include "light2d.hlsli"
#include "composite2d.hlsli"

// Logical-resolution HDR: albedo * (ambient * ao + direct + E / pi) + emissive. Lighting once per
// logical pixel gives composite2d identical scale x scale blocks to upscale.
Texture2D<float4> albedo : register(t0, space2);
Texture2D<float4> emissive : register(t1, space2);
Texture2D<float4> normals : register(t2, space2);
Texture2D<float4> occluders : register(t3, space2);
Texture2D<float4> irradiance : register(t4, space2);
SamplerState albedo_samp : register(s0, space2);
SamplerState emissive_samp : register(s1, space2);
SamplerState normals_samp : register(s2, space2);
SamplerState occluders_samp : register(s3, space2);
SamplerState irradiance_samp : register(s4, space2);
cbuffer Light2DUniform : register(b1, space3) {
    float4 light_count;
    float4 light_place[16];
    float4 light_color[16];
    float4 light_shadow[16];
};

static const float SHADOW_SELF_ESCAPE = 1.5;

float distance_at(int2 p) {
    int2 q = clamp(p, 0, int2(logical.xy) - 1);
    return signed_distance(FETCH(occluders, q, 1.0 / logical.xy), q);
}

float sample_sdf(float2 at) {
    float2 q = at - 0.5;
    float2 f = floor(q), t = q - f;
    int2 p = int2(f);
    float top = lerp(distance_at(p), distance_at(p + int2(1, 0)), t.x);
    float bottom = lerp(distance_at(p + int2(0, 1)), distance_at(p + int2(1, 1)), t.x);
    return lerp(top, bottom, t.y);
}

float soft_shadow(float2 at, float2 light, float light_radius, float k) {
    float2 delta = light - at;
    float len = length(delta);
    float end = len - max(light_radius, 0.0);
    if (!(end > 0.0)) return 1.0;
    float2 u = delta / len;
    float lit = 1.0;
    float t = max(0.02 * len, 0.25);
    for (int i = 0; i < 128; ++i) {
        if (t >= end) break;
        float h = sample_sdf(at + u * t);
        if (h <= 0.0) {
            // A lit wall face starts inside its own occluder.
            if (t >= SHADOW_SELF_ESCAPE) return 0.0;
            t += 0.5;
            continue;
        }
        lit = min(lit, k * h / t);
        t += clamp(h, 0.5, max(len * 0.25, 0.5));
    }
    return saturate(lit);
}

float ambient_occlusion(float2 at, float2 n, float reach, float strength) {
    static const float DIAGONAL = 0.70710678;
    static const float2 fan[5] = {
        float2(0, -1), float2(DIAGONAL, -DIAGONAL), float2(1, 0), float2(DIAGONAL, DIAGONAL), float2(0, 1)
    };
    float len = length(n);
    bool half_circle = len > 0.01;
    int dirs = half_circle ? 5 : 8;
    float2 axis = half_circle ? n / len : float2(1, 0);
    float occluded = 0.0, total = 0.0;
    for (int d = 0; d < dirs; ++d) {
        float2 dir = half_circle ? fan[d].x * axis + fan[d].y * float2(-axis.y, axis.x) : direction(d, 8.0);
        float w = 1.0;
        for (int k = 1; k < 4; ++k) {
            float dist = reach * float(k);
            occluded += w * saturate((dist - sample_sdf(at + dir * dist)) / dist);
            total += w;
            w *= 0.5;
        }
    }
    return saturate(1.0 - strength * occluded / total);
}

float4 fs_main(float4 pos : SV_Position) : SV_Target0 {
    int2 p = int2(pos.xy);
    float2 inv_size = 1.0 / logical.xy;
    float2 at = float2(p) + 0.5;
    float3 n = FETCH(normals, p, inv_size).xyz;
    // A field without a single solid texel casts nothing.
    float4 field = FETCH(occluders, p, inv_size);
    bool any_solid = field.y >= 0.0 || field.w > 0.5;
    float ao = 1.0;
    if (any_solid && ambient_ao.w > 0.0 && post.w > 0.0)
        ao = ambient_occlusion(at, n.xy, post.w, ambient_ao.w);
    float3 light = ambient_ao.rgb * ao + FETCH(irradiance, p, inv_size).rgb / PI;
    int count = int(light_count.x);
    for (int i = 0; i < 16; ++i) {
        if (i >= count) break;
        float4 place = light_place[i];
        float3 delta = float3(place.xy - at, place.z);
        float dist = length(delta.xy);
        if (!(dist < place.w)) continue;
        float t = 1.0 - dist / place.w;
        float len = length(delta);
        float lambert = len > 0.0 ? max(dot(n, delta) / len, 0.0) : 1.0;
        if (lambert == 0.0) continue;
        float2 shadow = light_shadow[i].xy;
        float lit = any_solid && shadow.x > 0.0 ? soft_shadow(at, place.xy, shadow.y, shadow.x) : 1.0;
        light += light_color[i].rgb * (light_color[i].w * t * t * (3.0 - 2.0 * t) * lambert * lit);
    }
    return float4(FETCH(albedo, p, inv_size).rgb * light + FETCH(emissive, p, inv_size).rgb, 1.0);
}
