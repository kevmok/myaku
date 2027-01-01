#include "raster_input.hlsli"
float4 fs_main(MYAKU_RASTER_POSITION noperspective float2 pixel : TEXCOORD0, float2 size : TEXCOORD1,
               float4 color : TEXCOORD2) : SV_Target0 {
    float2 nearest = float2(clamp(pixel.x, 0, size.x), 0);
    float distance_to_edge = length(pixel - nearest) - size.y;
    float coverage = 1 - smoothstep(-0.65, 0.65, distance_to_edge);
    return float4(color.rgb, color.a * coverage);
}
