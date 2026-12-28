#include "wind.hlsli"
float4 vs_main(float3 pos : TEXCOORD0, float4 sway : TEXCOORD1, uint id : SV_InstanceID) : SV_Position {
    return project_swayed(instances[first.x+id], pos, unpack_sway(sway));
}
