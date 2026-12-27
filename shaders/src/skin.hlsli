#ifdef DQS
#include "skin_dqs.hlsli"
#else
// Matches draw.JointMatrix, whose abi.Hlsl layout is 16 column-major floats per element.
struct JointMatrix { column_major float4x4 m; };
StructuredBuffer<JointMatrix> joint_palette : register(t0, space0);

// SDL binds whole storage buffers with no offset, so every item's palette shares one buffer
// and starts at `base`.
float4x4 skin_matrix(uint4 joints, float4 weights, uint base) {
    return joint_palette[base + joints.x].m * weights.x
        + joint_palette[base + joints.y].m * weights.y
        + joint_palette[base + joints.z].m * weights.z
        + joint_palette[base + joints.w].m * weights.w;
}
#endif
