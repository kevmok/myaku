#include "wind.hlsli"
struct Varyings {
    float4 clip_pos : SV_Position;
    float2 uv : TEXCOORD0;
};
Varyings vs_main(float3 pos : TEXCOORD0, float2 uv : TEXCOORD1, float4 sway : TEXCOORD2, uint id : SV_InstanceID) {
    Varyings o;
    o.clip_pos = project_swayed(instances[first.x+id], pos, unpack_sway(sway));
    o.uv = uv;
    return o;
}
