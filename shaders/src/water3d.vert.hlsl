#include "water_waves.hlsli"
cbuffer WaterVertUniform : register(b0, space1) {
    column_major float4x4 view_proj;
    // (min x, min z, max x, max z).
    float4 extent;
    // (level, wave amplitude, seconds, adaptive strength).
    float4 level_wave;
    // Cells along x and z, then whether each axis runs backward so far cells draw first.
    uint4 grid;
    float4 adaptive_focus;
    uint4 pulse_meta;
    float4 pulse_pos_amp[8];
    float4 pulse_phase_decay[8];
};
struct Varyings {
    float4 pos : SV_Position;
    float3 world_pos : TEXCOORD0;
    float2 wave_meta : TEXCOORD1;
    float2 base_xz : TEXCOORD2;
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
    at.x = water_warp_1d(at.x, adaptive_focus.x, level_wave.w);
    at.y = water_warp_1d(at.y, adaptive_focus.y, level_wave.w);
    float2 xz = lerp(extent.xy, extent.zw, at);
    WaveOut w = eval_gerstner(xz, level_wave.y, level_wave.z);
    // Guard the array arguments too, so calm vertices skip loading the pulse lanes.
    if (pulse_meta.x > 0u) {
        PulseOut p = eval_water_pulses(xz + w.offset.xz, level_wave.z, pulse_meta, pulse_pos_amp, pulse_phase_decay);
        w.offset.y += p.height;
    }
    Varyings o;
    o.world_pos = float3(xz.x + w.offset.x, level_wave.x + w.offset.y, xz.y + w.offset.z);
    o.wave_meta = float2(w.offset.y, w.foam);
    o.base_xz = xz;
    o.pos = mul(view_proj, float4(o.world_pos, 1.0));
    return o;
}
