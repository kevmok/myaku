#include "raster_input.hlsli"
float4 fs_main(MYAKU_RASTER_POSITION float2 local : TEXCOORD0, float4 color : TEXCOORD1,
               float2 emissive_shape : TEXCOORD2) : SV_Target0 {
    float r = length(local);
    float aa = max(fwidth(r), 0.01);
    float shape_mode = emissive_shape.y;
    float glow = exp(-5.0 * r * r) * (1.0 - smoothstep(0.8, 1.0, r));
    float spark = (1.0 - smoothstep(0.0, 1.0, abs(local.x) + abs(local.y)));
    float ring = 1.0 - smoothstep(0.05, 0.05 + aa, abs(r - 0.72));
    float falloff = shape_mode < 0.5 ? glow : (shape_mode < 1.5 ? spark : ring);
    float alpha = saturate(color.a * falloff);
    return float4(color.rgb * emissive_shape.x * alpha, alpha);
}
