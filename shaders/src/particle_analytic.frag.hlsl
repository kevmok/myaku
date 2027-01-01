#include "raster_input.hlsli"
// Procedural silhouettes for sparkles (0), petals (1) and leaves (2).
// Outputs premultiplied HDR color; blend state selects additive vs premultiplied.
float4 fs_main(MYAKU_RASTER_POSITION float2 local : TEXCOORD0, float4 color : TEXCOORD1,
               float4 params : TEXCOORD2) : SV_Target0 {
    float emissive = params.x;
    float kind = params.y;
    float mask = 0.0;
    float3 tint = color.rgb;

    if (kind < 0.5) {
        // Sparkle: 4-point star plus hot circular core.
        float ax = abs(local.x);
        float ay = abs(local.y);
        float star = max(0.0, 1.0 - (ax * 3.5 + ay * 0.9)) + max(0.0, 1.0 - (ay * 3.5 + ax * 0.9));
        float core = exp(-7.0 * dot(local, local));
        mask = saturate(max(star * 0.85, core)) * (1.0 - smoothstep(0.85, 1.0, length(local)));
    } else if (kind < 1.5) {
        // Petal: soft rounded teardrop.
        float taper = 0.65 + 0.35 * (local.y * 0.5 + 0.5);
        float d = length(float2(local.x * 1.15 / max(taper, 0.2), local.y));
        float aa = max(fwidth(d), 0.02);
        mask = 1.0 - smoothstep(0.72 - aa, 0.72 + aa, d);
        tint *= 0.88 + 0.16 * (local.y * 0.5 + 0.5);
    } else {
        // Leaf: pointed almond silhouette with subtle mid-vein highlight.
        float lx = abs(local.x);
        float ly = abs(local.y);
        float profile = max(0.0, 1.0 - lx * lx * 1.15);
        float d = ly - profile * 0.68;
        float aa = max(fwidth(d), 0.02);
        mask = (1.0 - smoothstep(-aa, aa, d)) * (1.0 - smoothstep(0.95 - aa, 0.95 + aa, lx));
        float vein = 1.0 - smoothstep(0.0, 0.12, ly);
        tint *= 0.9 + 0.18 * vein;
    }

    float alpha = saturate(color.a * mask);
    return float4(tint * emissive * alpha, alpha);
}
