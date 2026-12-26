cbuffer ShadowVertUniform : register(b0, space1) { column_major float4x4 light_mvp; };

float4 vs_main(float3 pos : TEXCOORD0) : SV_Position {
    return mul(light_mvp, float4(pos, 1.0));
}
