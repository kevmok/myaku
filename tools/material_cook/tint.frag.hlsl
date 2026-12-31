struct Varyings {
    float4 pos : SV_Position;
    float3 world_pos : TEXCOORD0;
    float3 world_normal : TEXCOORD1;
    float4 world_tangent : TEXCOORD2;
    float2 uv : TEXCOORD3;
    float4 tint : TEXCOORD4;
};

Texture2D<float4> detail_tex : register(t0, space2);
SamplerState detail_samp : register(s0, space2);
cbuffer CreatorParams : register(b0, space3) {
    float4 tint_color : packoffset(c0);
};

float4 fs_main(Varyings v) : SV_Target0 {
    return detail_tex.Sample(detail_samp, v.uv) * tint_color;
}
