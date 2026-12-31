#ifdef SKINNED
#include "skin.hlsli"
#endif

// Compact attributes at offsets 0, 24 and (for skinned meshes) 48, 64.
struct Input {
    float3 pos : TEXCOORD0;
    float2 uv : TEXCOORD1;
#ifdef SKINNED
#ifndef DQS
    uint vertex : SV_VertexID;
#endif
    uint4 joints : TEXCOORD2;
    float4 weights : TEXCOORD3;
#endif
};
struct Varyings {
    float4 clip_pos : SV_Position;
    float2 uv : TEXCOORD0;
};
#ifndef CUTOUT_BLOCK
#define CUTOUT_BLOCK DepthCutoutVertUniform
#endif
cbuffer CUTOUT_BLOCK : register(b0, space1) {
    column_major float4x4 mvp;
#ifdef SKINNED
    uint4 palette_base;
#endif
};

Varyings vs_main(Input v) {
    Varyings o;
#ifdef SKINNED
#ifdef DQS
    float4x4 skin = skin_matrix(v.joints, v.weights, palette_base.x);
#else
    uint base = morph_position(palette_base.x, v.vertex, v.pos);
    float4x4 skin = skin_matrix(v.joints, v.weights, base);
#endif
    o.clip_pos = mul(mvp, mul(skin, float4(v.pos, 1.0)));
#else
    o.clip_pos = mul(mvp, float4(v.pos, 1.0));
#endif
    o.uv = v.uv;
    return o;
}
