#include "skin.hlsli"

struct Input {
    float3 pos : TEXCOORD0;
    uint vertex : SV_VertexID;
    uint4 joints : TEXCOORD1;
    float4 weights : TEXCOORD2;
};
cbuffer SkinnedObjectIdVertUniform : register(b0, space1) {
    column_major float4x4 mvp;
    uint4 palette_base;
};

float4 vs_main(Input v) : SV_Position {
    uint base = morph_position(palette_base.x, v.vertex, v.pos);
    float4x4 skin = skin_matrix(v.joints, v.weights, base);
    return mul(mvp, mul(skin, float4(v.pos, 1.0)));
}
