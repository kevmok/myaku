#include "water_waves.hlsli"
cbuffer WaterVertUniform : register(b0, space1) {
    column_major float4x4 view_proj;
    // (min x, min z, max x, max z).
    float4 extent;
    // (level, wave amplitude, seconds, 0).
    float4 level_wave;
    // Cells along x and z, then whether each axis runs backward so far cells draw first.
    uint4 grid;
};
struct Varyings {
    float4 pos : SV_Position;
    float3 world_pos : TEXCOORD0;
    float2 wave_meta : TEXCOORD1;
};

Varyings vs_main(uint vid : SV_VertexID) {
    static const uint2 corners[6] = {
        uint2(0,0), uint2(1,1), uint2(1,0),
        uint2(0,0), uint2(0,1), uint2(1,1)
    };
    uint index = vid / 6;
    uint2 cell = uint2(index % grid.x, index / grid.x);
    if (grid.z != 0) cell.x = grid.x - 1 - cell.x;
    if (grid.w != 0) cell.y = grid.y - 1 - cell.y;
    float2 at = float2(cell + corners[vid % 6]) / float2(grid.xy);
    float2 xz = lerp(extent.xy, extent.zw, at);
    WaveOut w = eval_gerstner(xz, level_wave.y, level_wave.z);
    Varyings o;
    o.world_pos = float3(xz.x + w.offset.x, level_wave.x + w.offset.y, xz.y + w.offset.z);
    o.wave_meta = float2(w.offset.y, w.foam);
    o.pos = mul(view_proj, float4(o.world_pos, 1.0));
    return o;
}
