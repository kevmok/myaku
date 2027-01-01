#include "raster_input.hlsli"
#include "display.hlsli"

// Reconstruct the visible surface from the renderer's opaque depth. This also covers
// skinned, cutout, instanced and terrain draws without new material permutations.
Texture2D<float> depth_tex : register(t0, space2);
SamplerState nearest_depth : register(s0, space2);
cbuffer GreyboxView : register(b0, space3) {
    column_major float4x4 inv_view_proj;
    float4 settings;  // software sRGB, walkable normal.y, depth clear value, padding
};

// Analytical coverage in each world coordinate, following the Pristine Grid approach.
// Widen subpixel stripes, compensate their energy, then converge to the area average.
float3 stripes(float3 p, float3 footprint, float spacing, float width) {
    float3 uv = p / spacing;
    float3 dp = max(footprint / spacing, 1e-6);
    float duty = width / spacing;
    float3 band = clamp(dp, duty, 0.5);
    float3 d = 1 - abs(frac(uv) * 2 - 1);
    float3 aa = 1.5 * dp;
    float3 cov = (1 - smoothstep(band - aa, band + aa, d)) * (duty / band);
    return lerp(cov, duty, saturate(dp * 2 - 1));
}

float triplanar(float3 lines, float3 weights) {
    float3 gaps = 1 - lines;
    return dot(1 - gaps.yzx * gaps.zxy, weights);
}

float3 unproject(float2 uv, float depth) {
    float4 h = mul(inv_view_proj, float4(uv * float2(2,-2) + float2(-1,1), depth, 1));
    return h.xyz / max(h.w, 1e-7);
}

// Across a silhouette the hardware derivative spans two different objects. Prefer
// the neighbour on this surface so neither the slope tint nor the grid bleeds.
float3 same_surface(float2 uv, float2 step_uv, float depth, float3 p) {
    float a = depth_tex.SampleLevel(nearest_depth, uv - step_uv, 0);
    float b = depth_tex.SampleLevel(nearest_depth, uv + step_uv, 0);
    return abs(depth - a) < abs(b - depth) ? p - unproject(uv - step_uv, a)
                                          : unproject(uv + step_uv, b) - p;
}

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float depth = depth_tex.SampleLevel(nearest_depth, uv, 0);
    float3 p = unproject(uv, depth);
    // Drawable Y increases downwards. Take all derivatives before rejecting sky.
    float3 footprint = fwidth(p);
    float2 pixel = fwidth(uv);
    if (depth == settings.z) return 0;
    float3 dx = same_surface(uv, float2(pixel.x,0), depth, p);
    float3 dy = same_surface(uv, float2(0,pixel.y), depth, p);
    float3 face = cross(dy, dx);
    if (dot(face,face) < 1e-22) return 0;
    footprint = min(footprint, abs(dx) + abs(dy));
    float3 n = normalize(face);
    float3 w = n * n;
    w = w * w * w;
    w /= dot(w, float3(1,1,1));
    float fine = triplanar(stripes(p, footprint, 0.25, 0.007), w);
    float unit = triplanar(stripes(p, footprint, 1.00, 0.018), w);
    float major = triplanar(stripes(p, footprint, 4.00, 0.040), w);
    float slope = 1 - smoothstep(settings.y - 0.01, settings.y + 0.01, n.y);
    float3 paper = lerp(float3(0.15,0.20,0.26), float3(0.64,0.205,0.059), slope);
    float3 ink = lerp(float3(0.62,0.77,0.88), float3(1,0.77,0.39), slope);
    float3 rgb = lerp(paper, ink, max(fine * 0.37, unit * 0.84));
    rgb = lerp(rgb, float3(0.055,0.85,0.94), major);
    return float4(display_rgb(rgb, settings.x), 0.68 + 0.28 * max(unit, major));
}
