#ifdef SKINNED
#include "skin.hlsli"
#endif

struct Input {
    float3 pos : TEXCOORD0;
    float3 normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 tangent : TEXCOORD3;
#ifdef SKINNED
#ifndef DQS
    uint vertex : SV_VertexID;
#endif
    uint4 joints : TEXCOORD4;
    float4 weights : TEXCOORD5;
#endif
};
struct Varyings {
    float4 pos : SV_Position;
    float3 world_pos : TEXCOORD0;
    float3 world_normal : TEXCOORD1;
    float4 world_tangent : TEXCOORD2;
    float2 uv : TEXCOORD3;
    float4 tint : TEXCOORD4;
};
#ifdef SKINNED
cbuffer SkinnedPbrDrawVertUniform : register(b0, space1) {
#else
cbuffer PbrDrawVertUniform : register(b0, space1) {
#endif
    column_major float4x4 mvp;
    column_major float4x4 model;
    column_major float4x4 sun_light_vp;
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
    uint base = morph_vertex(palette_base.x, v.vertex, v.pos, v.normal, v.tangent.xyz);
    float4x4 skin = skin_matrix(v.joints, v.weights, base);
#endif
    float4 local = mul(skin, float4(v.pos, 1.0));
    float4x4 posed = mul(model, skin);
#else
    float4 local = float4(v.pos, 1.0);
    float4x4 posed = model;
#endif
    // Keep the clip transform in the same order as the depth pass.
    o.pos = mul(mvp, local);
    float4 world = mul(model, local);
    o.world_pos = world.xyz;
    o.tint = 1;
    o.uv = v.uv;
    // Cross transformed axes for the inverse-transpose normal under nonuniform scale.
    float3 t = mul(posed, float4(v.tangent.xyz, 0.0)).xyz;
    float3 b = mul(posed, float4(cross(v.normal, v.tangent.xyz), 0.0)).xyz;
    float3 n = cross(t, b);
    o.world_normal = normalize(dot(n, mul(posed, float4(v.normal, 0.0)).xyz) < 0.0 ? -n : n);
    o.world_tangent = float4(normalize(t), v.tangent.w);
    return o;
}
