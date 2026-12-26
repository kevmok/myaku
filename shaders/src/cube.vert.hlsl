struct Input { float3 pos : TEXCOORD0; float3 normal : TEXCOORD1; float4 color : TEXCOORD2; };
struct Varyings { float4 pos : SV_Position; float3 normal : TEXCOORD0; float4 color : TEXCOORD1; };
cbuffer Cube : register(b0, space1) { column_major float4x4 mvp; column_major float4x4 model; };

Varyings vs_main(Input v) {
    Varyings o;
    o.pos = mul(mvp, float4(v.pos, 1.0));
    o.normal = mul(model, float4(v.normal, 0.0)).xyz;
    o.color = v.color;
    return o;
}
