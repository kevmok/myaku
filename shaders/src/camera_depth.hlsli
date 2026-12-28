// Camera D32 only. Light maps always use finite forward depth.
// No epsilon here: a tiny positive perspective depth can still be real geometry.
bool camera_empty(float z, bool forward_depth) {
    return forward_depth ? z == 1.0 : z == 0.0;
}

// (projection z scale, z offset, orthographic flag). Callers handle empty
// samples before using the result, so the clear value never produces infinity.
float camera_distance(float z, float3 projection) {
    if (projection.z > 0.5) return (projection.y - z) / projection.x;
    // Infinite reverse Z reduces to near / z. The standalone particle renderer
    // also accepts finite perspective projections, with a nonzero z scale.
    float denominator = z + projection.x;
    return projection.y / (denominator == 0.0 ? 1.0 : denominator);
}

float2 camera_ndc(float2 uv) {
    return uv * float2(2, -2) + float2(-1, 1);
}

// Half-size targets use floor(size / 2). A half-resolution pixel centre can
// land on a full-resolution texel boundary. Take the lower-right texel of
// the 2x2 footprint consistently for depth, unprojection and bilateral taps.
float2 half_depth_uv(float2 pixel, float2 size) {
    return (clamp(2.0 * pixel + 1.0, 0.0, size - 1.0) + 0.5) / size;
}

// z = 0 at perspective infinity unprojects to a direction (w = 0).
// Orthographic pixels all look in the direction of increasing clip z.
float3 sky_direction(float2 uv, float4x4 inverse_vp, bool ortho) {
    float4 direction = ortho ? float4(0, 0, 1, 0) : float4(camera_ndc(uv), 0, 1);
    return normalize(mul(inverse_vp, direction).xyz);
}
