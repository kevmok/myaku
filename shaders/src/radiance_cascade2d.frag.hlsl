#include "light2d.hlsli"
#include "cascade2d.hlsli"

Texture2D<float4> sdf : register(t0, space2);
Texture2D<float4> albedo : register(t1, space2);
Texture2D<float4> emissive : register(t2, space2);
Texture2D<float4> irradiance : register(t3, space2);
Texture2D<float4> above : register(t4, space2);
SamplerState sdf_samp : register(s0, space2);
SamplerState albedo_samp : register(s1, space2);
SamplerState emissive_samp : register(s2, space2);
SamplerState irradiance_samp : register(s3, space2);
SamplerState above_samp : register(s4, space2);

static const float MIN_TRANSMITTANCE = 0.01;
static const float NEAR_WALL = 1.5;
// Axis-aligned and diagonal rays meet texel corners and segment ends exactly. As in light2d, this much
// of a texel settles those ties instead of the last bit of u * t.
static const float TIE = 0.00390625;
static const float PARALLEL = 0.000001;

// Compares with a segment's exact length. A margin on the length would lose hits just inside it.
float settled(float t) { return floor(t / TIE + 0.5) * TIE; }

// Clips t to the part of `a + u * t` inside [lo, hi). A slope below PARALLEL is rounding error, whose
// sign must not decide which side of the box's edge a ray is on.
float2 slab(float a, float u, float lo, float hi, float2 t) {
    if (abs(u) < PARALLEL) return a + TIE < lo || a + TIE >= hi ? float2(1, 0) : t;
    float ta = (lo - a) / u, tb = (hi - a) / u;
    return float2(max(t.x, min(ta, tb)), min(t.y, max(ta, tb)));
}

// Average radiance and transmittance over `len` from a along the unit vector u, relative to the probe
// at window texel `origin`. Solid texels are visited once each. Free ones advance by the safe distance.
float4 trace(int2 origin, float2 a, float2 u, float len) {
    float4 acc = float4(0, 0, 0, 1);
    float2 inv_size = 1.0 / window.xy;
    float2 lo = -float2(origin);
    float2 span = slab(a.x, u.x, lo.x, lo.x + window.x, float2(0, SDF_FAR));
    span = slab(a.y, u.y, lo.y, lo.y + window.y, span);
    span.y -= TIE;
    bool bounce = sky_bounce.w > 0.5;
    int2 size = int2(window.xy);
    int2 last_free = int2(-1, -1);
    int2 last_source = int2(-1, -1);
    float last_h = SDF_FAR;
    float t = span.x;
    int steps = int(window.z);
    for (int i = 0; i < steps; ++i) {
        if (t >= span.y || settled(t) >= len) return acc;
        // A sample on the window's edge can leave it by a texel.
        int2 p = clamp(origin + int2(floor(a + u * t + TIE)), 0, size - 1);
        // Unit steps can land twice in one source texel, on a diagonal or at the window's edge.
        if (all(p == last_source)) {
            t += 1.0;
            continue;
        }
        float4 field = FETCH(sdf, p, inv_size);
        if (field.w > 0.5) {
            last_source = p;
            float4 surface = FETCH(albedo, p, inv_size);
            float3 source = FETCH(emissive, p, inv_size).rgb;
            // Reflect what the previous bounce left on the free side of the hit.
            if (bounce && last_free.x >= 0)
                source += surface.a / PI * surface.rgb * FETCH(irradiance, last_free, inv_size).rgb;
            acc.rgb += acc.a * source;
            acc.a *= 1.0 - surface.a;
            if (acc.a <= MIN_TRANSMITTANCE) return float4(acc.rgb, 0);
            last_h = 0.0;
            t += 1.0;
        } else {
            last_free = p;
            last_h = signed_distance(field, p);
            t += max(last_h - 1.0, 0.5);
        }
    }
    // Out of steps while hugging a wall: the rest is unverified, so block it rather than leak.
    if (t < span.y && settled(t) < len && last_h < NEAR_WALL) acc.a = 0.0;
    return acc;
}

int2 probe_center(float2 first, int2 cell, int spacing) {
    return int2(window_origin.zw - window_origin.xy) + (int2(first) + cell) * spacing + spacing / 2;
}

float4 fs_main(float4 pos : SV_Position) : SV_Target0 {
    int level = int(interval.z);
    int2 tile = tile_size(probe.y, level);
    int2 cell = int2(pos.xy) / tile;
    if (any(cell >= int2(probe.zw))) return 0;
    int2 slot = int2(pos.xy) - cell * tile;
    int j = slot.y * tile.x + slot.x;
    float2 dir = direction(j, probe.y);
    int2 origin = probe_center(grid_origin.xy, cell, int(probe.x));
    float2 start = dir * interval.x;
    if (window.w > 0.5) {
        float4 top = trace(origin, start, dir, interval.y - interval.x);
        return float4(top.rgb + top.a * sky_bounce.rgb, top.a);
    }
    // Bilinear fix: one continuous ray to each of the four upper probes, so walls stay sealed.
    float2 atlas_inv;
    above.GetDimensions(atlas_inv.x, atlas_inv.y);
    atlas_inv = 1.0 / atlas_inv;
    int2 up_tile = tile_size(upper.y, level + 1);
    int2 twice = 2 * (int2(grid_origin.xy) + cell) - 1;
    int2 base = int2(floor_div(twice.x, 4), floor_div(twice.y, 4));
    float2 f = float2(twice - 4 * base) * 0.25;
    float4 merged = 0;
    for (int corner = 0; corner < 4; ++corner) {
        int2 c = int2(corner % 2, corner / 2);
        float2 w = lerp(1.0 - f, f, float2(c));
        int2 up_cell = clamp(base + c - int2(grid_origin.zw), 0, int2(upper.zw) - 1);
        float2 offset = float2(probe_center(grid_origin.zw, up_cell, int(upper.x)) - origin);
        float2 delta = offset + dir * interval.y - start;
        float len = length(delta);
        float4 near = float4(0, 0, 0, 1);
        if (len > 0.0) near = trace(origin, start, delta / len, settled(len));
        if (near.a > 0.0) {
            float4 far = 0;
            for (int k = 0; k < 4; ++k)
                far += FETCH(above, ray_texel(up_cell, 4 * j + k, up_tile), atlas_inv);
            near = float4(near.rgb + near.a * 0.25 * far.rgb, near.a * 0.25 * far.a);
        }
        merged += w.x * w.y * near;
    }
    return merged;
}
