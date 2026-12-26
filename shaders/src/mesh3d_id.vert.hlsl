struct Input { float3 pos : TEXCOORD0; };
cbuffer ObjectIdVertUniform : register(b0, space1) { column_major float4x4 mvp; };

float4 vs_main(Input v) : SV_Position {
    return mul(mvp, float4(v.pos, 1.0));
}
