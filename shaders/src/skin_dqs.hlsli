// Matches draw.DualQuatGpu and myaku_motion.DualQuat: a unit rotation (x, y, z, w), then the dual
// part that carries the translation.
struct DualQuatGpu {
    float4 real;
    float4 dual;
};
StructuredBuffer<DualQuatGpu> joint_palette : register(t0, space0);

// q and -q are the same rotation, so each influence is flipped into the hemisphere of the heaviest
// one before summing. The aligned sum always has a positive component along that anchor.
DualQuatGpu blend_dual_quats(uint4 joints, float4 weights, uint base) {
    uint anchor = 0;
    for (uint i = 1; i < 4; ++i)
        if (weights[i] > weights[anchor]) anchor = i;
    float4 reference = joint_palette[base + joints[anchor]].real;
    DualQuatGpu sum;
    sum.real = 0;
    sum.dual = 0;
    for (uint k = 0; k < 4; ++k) {
        DualQuatGpu q = joint_palette[base + joints[k]];
        float w = dot(reference, q.real) < 0.0 ? -weights[k] : weights[k];
        sum.real += w * q.real;
        sum.dual += w * q.dual;
    }
    float inv = rcp(length(sum.real));
    sum.real *= inv;
    sum.dual *= inv;
    return sum;
}

float3 rotate_vector(float4 q, float3 v) {
    return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

// The blended rigid transform. It has the same signature as linear blending, so every skinned
// vertex stage shares one body and the depth, shadow and lit passes agree exactly.
float4x4 skin_matrix(uint4 joints, float4 weights, uint base) {
    DualQuatGpu q = blend_dual_quats(joints, weights, base);
    float3 x = rotate_vector(q.real, float3(1, 0, 0));
    float3 y = rotate_vector(q.real, float3(0, 1, 0));
    float3 z = rotate_vector(q.real, float3(0, 0, 1));
    float3 t = 2.0 * (q.real.w * q.dual.xyz - q.dual.w * q.real.xyz + cross(q.real.xyz, q.dual.xyz));
    return float4x4(x.x, y.x, z.x, t.x, x.y, y.y, z.y, t.y, x.z, y.z, z.z, t.z, 0, 0, 0, 1);
}
