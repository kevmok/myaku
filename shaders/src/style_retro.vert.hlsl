#define vs_main mesh_vertex
#include "pbr3d.vert.hlsl"
#undef vs_main
#include "style_retro_vertex.hlsli"
RetroVaryings vs_main(Input v) { return retro_vertex(mesh_vertex(v)); }
