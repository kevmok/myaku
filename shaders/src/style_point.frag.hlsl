#include "raster_input.hlsli"
// One nearest sample at the window resolution. The border is real scene
// geometry, not replicated edge texels, so sub-texel pans do not drag the edges.
Texture2D<float4> scene : register(t0, space2);
SamplerState point_clamp : register(s0, space2);
cbuffer StyleCrop : register(b0, space3) { float4 crop; };

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    return scene.SampleLevel(point_clamp,uv*crop.xy+crop.zw,0);
}
