#include "skin.hlsli"

struct Input {
    float3 pos : TEXCOORD0;
    float3 normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 tangent : TEXCOORD3;
    uint vertex : SV_VertexID;
    uint4 joints : TEXCOORD4;
    float4 weights : TEXCOORD5;
};
struct Varyings {
    float4 pos : SV_Position;
    float3 world : TEXCOORD0;
    float3 normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 shadow : TEXCOORD3;
};
cbuffer Skinned3DVertUniform : register(b0, space1) {
    column_major float4x4 view_proj;
    column_major float4x4 model;
    column_major float4x4 light_vp;
    uint4 palette_base;
};

Varyings vs_main(Input v) {
    Varyings o;
    uint base = morph_vertex(palette_base.x, v.vertex, v.pos, v.normal, v.tangent.xyz);
    float4x4 posed = mul(model, skin_matrix(v.joints, v.weights, base));
    float4 world = mul(posed, float4(v.pos, 1.0));
    o.pos = mul(view_proj, world);
    o.world = world.xyz;
    o.shadow = mul(light_vp, world);
    o.uv = v.uv;
    // Transform both tangent axes so normals survive nonuniform bone and instance scale.
    float3 t = mul(posed, float4(v.tangent.xyz, 0.0)).xyz;
    float3 b = mul(posed, float4(cross(v.normal, v.tangent.xyz), 0.0)).xyz;
    float3 n = cross(t, b);
    o.normal = normalize(dot(n, mul(posed, float4(v.normal, 0.0)).xyz) < 0.0 ? -n : n);
    return o;
}
