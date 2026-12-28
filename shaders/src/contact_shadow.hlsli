#include "camera_depth.hlsli"

Texture2D<float> depth_tex : register(t0, space2);
SamplerState depth_samp : register(s0, space2);
cbuffer ContactShadowUniform : register(b0, space3) {
    // Diagonal xy projection scales, z scale and z offset.
    float4 projection;
    // Unit vector toward the sun in view space, then ray length in metres.
    float4 light_ray;
    // Inverse half-resolution size, depth thickness in metres and strength.
    float4 contact_params;
};

float2 contact_depth_size() {
    uint w, h;
    depth_tex.GetDimensions(w, h);
    return float2(w, h);
}

// A half-resolution pixel centre can land exactly between full-size samples.
// Use the same full-size texel for depth, position and the bilateral filter.
float2 contact_uv(float2 uv, float2 size) {
    return (floor(uv * size) + 0.5) / size;
}

bool contact_ortho() { return projection.z != 0.0; }

float contact_depth(float z) {
    return camera_distance(z, float3(projection.zw, contact_ortho() ? 1.0 : 0.0));
}
