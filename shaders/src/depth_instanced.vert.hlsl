#include "instances.hlsli"
float4 vs_main(float3 pos : TEXCOORD0, uint id : SV_InstanceID) : SV_Position {
    Instance inst = instances[first.x+id];
    if (first.y != 0) return mul(light_vp,mul(inst.model,float4(pos,1)));
    return mul(inst.mvp,float4(pos,1));
}
