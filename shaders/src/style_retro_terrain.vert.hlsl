#define vs_main terrain_vertex
#include "terrain3d.vert.hlsl"
#undef vs_main
#include "style_retro_grid.hlsli"
struct RetroTerrain {
    float4 pos : SV_Position;
    float3 world_pos : TEXCOORD0;
    float3 world_normal : TEXCOORD1;
    noperspective float2 uv : TEXCOORD2;
    float4 splat : TEXCOORD3;
};
RetroTerrain vs_main(Input v) {
    Varyings posed = terrain_vertex(v);
    RetroTerrain o;
    o.pos = snap_to_grid(posed.pos);
    o.world_pos = posed.world_pos;
    o.world_normal = posed.world_normal;
    o.uv = posed.uv;
    o.splat = posed.splat;
    return o;
}
