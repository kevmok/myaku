#ifdef DQS
#include "skin_dqs.hlsli"
#else
// Matches draw.JointMatrix, whose abi.Hlsl layout is 16 column-major floats per element.
struct JointMatrix { column_major float4x4 m; };
StructuredBuffer<JointMatrix> joint_palette : register(t0, space0);

// LBS morph draws tag bit 31 of the palette index. A 32-bit byte-sized
// buffer holds fewer than 2^26 matrices, so ordinary draws retain their
// original offset and skip all morph reads. Each header and each delta
// occupy one JointMatrix slot, addressed by column (see append_morph).
uint morph_vertex(uint base, uint vertex, inout float3 pos, inout float3 normal, inout float3 tangent) {
    if ((base & 0x80000000u) == 0u) return base;
    float4x4 header = transpose(joint_palette[base & 0x7fffffffu].m);
    uint count = asuint(header[2][2]);
    uint first = asuint(header[2][1]) + vertex * count;
    for (uint i = 0; i < count; ++i) {
        float weight = header[i >> 2u][i & 3u];
        float4x4 delta = transpose(joint_palette[first + i].m);
        pos += delta[0].xyz * weight;
        normal += delta[1].xyz * weight;
        tangent += delta[2].xyz * weight;
    }
    return asuint(header[2][0]);
}

uint morph_position(uint base, uint vertex, inout float3 pos) {
    float3 normal = 0, tangent = 0;
    return morph_vertex(base, vertex, pos, normal, tangent);
}

// SDL binds whole storage buffers with no offset, so every item's palette shares one buffer
// and starts at `base`.
float4x4 skin_matrix(uint4 joints, float4 weights, uint base) {
    return joint_palette[base + joints.x].m * weights.x
        + joint_palette[base + joints.y].m * weights.y
        + joint_palette[base + joints.z].m * weights.z
        + joint_palette[base + joints.w].m * weights.w;
}
#endif
