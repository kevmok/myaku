#include "skin.hlsli"
cbuffer HullUniform : register(b0, space1) {
    column_major float4x4 mvp;
    uint4 palette_base;
};
float4 vs_main(float3 pos : TEXCOORD0, float3 normal : TEXCOORD1,
               uint4 joints : TEXCOORD2, float4 weights : TEXCOORD3) : SV_Position {
    float4x4 skin = skin_matrix(joints,weights,palette_base.x);
    return mul(mvp,mul(skin,float4(pos+normal*0.014,1)));
}
