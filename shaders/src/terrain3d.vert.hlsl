// Vertices are already in world space, so the camera, shadow and ID passes share one matrix product.
struct Input {
    float3 pos : TEXCOORD0;
    float3 normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 splat : TEXCOORD3;
};
struct Varyings {
    float4 pos : SV_Position;
    float3 world_pos : TEXCOORD0;
    float3 world_normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 splat : TEXCOORD3;
};
cbuffer TerrainVertUniform : register(b0, space1) { column_major float4x4 view_proj; };

Varyings vs_main(Input v) {
    Varyings o;
    o.pos = mul(view_proj, float4(v.pos, 1.0));
    o.world_pos = v.pos;
    o.world_normal = v.normal;
    o.uv = v.uv;
    o.splat = v.splat;
    return o;
}
