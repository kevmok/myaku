#include "skin.hlsli"

struct Input {
    float3 pos : TEXCOORD0;
    uint4 joints : TEXCOORD1;
    float4 weights : TEXCOORD2;
};
cbuffer SkinnedShadowVertUniform : register(b0, space1) {
    column_major float4x4 light_mvp;
    uint4 palette_base;
};

float4 vs_main(Input v) : SV_Position {
    float4x4 skin = skin_matrix(v.joints, v.weights, palette_base.x);
    return mul(light_mvp, mul(skin, float4(v.pos, 1.0)));
}
