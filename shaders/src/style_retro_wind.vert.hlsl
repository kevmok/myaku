#define vs_main mesh_vertex
#include "pbr3d_wind_instanced.vert.hlsl"
#undef vs_main
#include "style_retro_vertex.hlsli"
RetroVaryings vs_main(float3 pos : TEXCOORD0, float3 normal : TEXCOORD1, float2 uv : TEXCOORD2,
                      float4 tangent : TEXCOORD3, float4 sway : TEXCOORD4, uint id : SV_InstanceID) {
    return retro_vertex(mesh_vertex(pos, normal, uv, tangent, sway, id));
}
