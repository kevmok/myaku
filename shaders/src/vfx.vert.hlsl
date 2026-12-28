// Dedicated 64-byte world.VfxVertex layout. The first 48 bytes follow Vertex3D.
cbuffer VfxVertUniform : register(b0, space1) {
    column_major float4x4 view_proj;
    float4 offsets; // normal and tangent offsets in metres, reserved, reserved
};
struct Vertex {
    float3 position : TEXCOORD0;
    float3 normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 tangent : TEXCOORD3;
    float4 color : TEXCOORD4;
};
struct Varyings {
    float4 position : SV_Position;
    float2 uv : TEXCOORD0;
    float4 color : TEXCOORD1;
};
Varyings vs_main(Vertex v) {
    Varyings o;
    float3 p = v.position + offsets.x * v.normal + offsets.y * v.tangent.xyz;
    o.position = mul(view_proj, float4(p, 1.0));
    o.uv = v.uv;
    o.color = v.color;
    return o;
}
