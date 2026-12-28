#include "style_retro_grid.hlsli"
struct RetroVaryings {
    float4 pos : SV_Position;
    noperspective float2 uv : TEXCOORD0;
    float3 world_pos : TEXCOORD1;
    float3 world_normal : TEXCOORD2;
    noperspective float4 gouraud : TEXCOORD3;
};

RetroVaryings retro_vertex(Varyings v) {
    RetroVaryings o;
    o.pos = snap_to_grid(v.pos);
    // Plain UV. noperspective already disables the reciprocal-W correction.
    o.uv = v.uv;
    o.world_pos = v.world_pos;
    o.world_normal = v.world_normal;
    o.gouraud = float4(v.tint.rgb, saturate(dot(v.world_normal,key_light.xyz)));
    return o;
}
