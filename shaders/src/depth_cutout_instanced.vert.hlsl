#include "instances.hlsli"
struct Varyings {
    float4 clip_pos : SV_Position;
    float2 uv : TEXCOORD0;
};
Varyings vs_main(float3 pos : TEXCOORD0, float2 uv : TEXCOORD1, uint id : SV_InstanceID) {
    Instance inst = instances[first.x+id];
    Varyings o;
    if (first.y != 0) o.clip_pos = mul(light_vp,mul(inst.model,float4(pos,1)));
    else o.clip_pos = mul(inst.mvp,float4(pos,1));
    o.uv = uv;
    return o;
}
