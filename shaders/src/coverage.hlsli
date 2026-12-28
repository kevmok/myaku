// Static interleaved gradient noise (Jimenez). A light map uses its own pixel
// grid, while equal-size camera, colour and ID passes agree sample for sample.
float coverage_ign(float2 pixel) {
    return frac(52.9829189 * frac(dot(floor(pixel), float2(0.06711056, 0.00583715))));
}

float2 material_uv(float2 uv, float4 transform, float2 rotation) {
    float2 p = uv * transform.zw;
    return transform.xy + p * rotation.x + float2(p.y, -p.x) * rotation.y;
}

// One-bit coverage on single-sample targets. Resolve the analytic edge before
// the LOD test so derivatives are defined across the whole fragment quad.
void clip_coverage(float2 pixel, float alpha, float factor, float cutoff, float2 control) {
    uint bits = uint(control.y);
    if (cutoff > 0.0) {
        bool keep = alpha >= cutoff;
        if ((bits & 1u) != 0u) {
            float width = fwidth(alpha);
            if (width > 1e-5 && factor >= cutoff && alpha > 0.0 && alpha < factor) {
                float fraction = saturate((alpha - cutoff) / width + 0.5);
                // A different sequence keeps the alpha and LOD tests independent.
                keep = coverage_ign(pixel.yx + float2(17.0, 31.0)) < fraction;
            }
        }
        if (!keep) discard;
    }
    if (control.x > 0.0 || (bits & 2u) != 0u) {
        bool incoming = (bits & 2u) != 0u;
        if ((coverage_ign(pixel) < control.x) != incoming) discard;
    }
}
