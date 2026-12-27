// Shared by the lit, depth and shadow stages, so a canopy and its shadow bend together.
struct Instance {
    column_major float4x4 model;
    column_major float4x4 normal_matrix;
    column_major float4x4 mvp;
    // Tint, then the instance's wind response in w.
    float4 color;
};
StructuredBuffer<Instance> instances : register(t0, space0);
cbuffer WindBatchUniform : register(b0, space1) {
    // The camera's or the light's, applied to the displaced world position.
    column_major float4x4 view_proj;
    uint4 first;
    // (direction x, direction z, strength, seconds). The direction is unit length.
    float4 wind;
    // (gusts per second, turbulence, 0, 0).
    float4 gust;
};

// The upload packs a unit sway weight into two normalized bytes.
float unpack_sway(float4 packed) { return saturate((packed.x * 65280.0 + packed.y * 255.0) / 65535.0); }

float3 swayed(Instance inst, float3 pos, float sway) {
    float3 world = mul(inst.model, float4(pos, 1)).xyz;
    float2 root = float2(inst.model[0][3], inst.model[2][3]);
    float amount = sway * sway * inst.color.w * wind.z;
    // Each trunk has its own phase, and gusts travel downwind.
    float phase = dot(root, float2(0.71, 1.13));
    float beat = 6.28318531 * gust.x * wind.w;
    float lean = 0.55 + 0.45 * sin(beat - dot(root, wind.xy) * 0.35 + phase * 0.25);
    float bend = amount * lean;
    float3 flutter = float3(sin(beat * 2.7 + phase * 1.9 + pos.y * 2.3 + pos.z * 1.7),
                            0.5 * sin(beat * 3.9 + phase * 2.3 + pos.x * 2.9),
                            cos(beat * 3.1 + phase * 1.3 + pos.y * 1.9 + pos.x * 2.1));
    world.xz += wind.xy * bend;
    // Dip along the arc instead of stretching the trunk.
    world.y -= 0.25 * bend * bend;
    return world + flutter * (amount * gust.y * 0.35);
}
