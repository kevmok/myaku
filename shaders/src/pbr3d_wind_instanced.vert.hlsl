#include "wind.hlsli"
struct Varyings {
    float4 pos : SV_Position;
    float3 world_pos : TEXCOORD0;
    float3 world_normal : TEXCOORD1;
    float4 world_tangent : TEXCOORD2;
    float2 uv : TEXCOORD3;
    float4 tint : TEXCOORD4;
};
Varyings vs_main(float3 pos : TEXCOORD0, float3 normal : TEXCOORD1, float2 uv : TEXCOORD2,
                 float4 tangent : TEXCOORD3, float4 sway : TEXCOORD4, uint id : SV_InstanceID) {
    Instance inst = instances[first.x+id];
    Varyings o;
    StemBend pose;
    o.pos = project_swayed(inst, pos, unpack_sway(sway), o.world_pos, pose);
    o.world_normal = rotate_foliage(pose, normalize(mul(inst.normal_matrix,float4(normal,0)).xyz));
    o.world_tangent = float4(rotate_foliage(pose, normalize(mul(inst.model,float4(tangent.xyz,0)).xyz)),tangent.w);
    o.uv = uv;
    o.tint = float4(inst.color.rgb,1);
    return o;
}
