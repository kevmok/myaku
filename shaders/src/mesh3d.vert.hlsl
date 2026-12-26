struct Input {
    float3 pos : TEXCOORD0;
    float3 normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 tangent : TEXCOORD3;
};
struct Varyings {
    float4 pos : SV_Position;
    float3 world : TEXCOORD0;
    float3 normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 shadow : TEXCOORD3;
};
cbuffer Mesh3DVertUniform : register(b0, space1) {
    column_major float4x4 mvp;
    column_major float4x4 model;
    column_major float4x4 light_vp;
};

Varyings vs_main(Input v) {
    Varyings o;
    float4 world = mul(model, float4(v.pos, 1.0));
    o.pos = mul(mvp, float4(v.pos, 1.0));
    o.world = world.xyz;
    o.shadow = mul(light_vp, world);
    o.uv = v.uv;
    // Transform both tangent axes so normals survive nonuniform instance scale.
    float3 t = mul(model, float4(v.tangent.xyz, 0.0)).xyz;
    float3 b = mul(model, float4(cross(v.normal, v.tangent.xyz), 0.0)).xyz;
    float3 n = cross(t, b);
    o.normal = normalize(dot(n, mul(model, float4(v.normal, 0.0)).xyz) < 0.0 ? -n : n);
    return o;
}
