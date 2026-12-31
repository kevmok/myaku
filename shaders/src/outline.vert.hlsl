#include "skin.hlsli"
cbuffer HullUniform : register(b0, space1) {
    column_major float4x4 mvp;
    uint4 palette_base;
    float4 outline_params; // width in pixels, min/max clip w, reserved
    float4 viewport_inv;
};
float4 vs_main(float3 pos : TEXCOORD0, float3 normal : TEXCOORD1,
               uint4 joints : TEXCOORD2, float4 weights : TEXCOORD3
#ifndef DQS
               , uint vertex : SV_VertexID
#endif
               ) : SV_Position {
#ifdef DQS
    float4x4 skin = skin_matrix(joints, weights, palette_base.x);
#else
    float3 tangent = 0;
    uint base = morph_vertex(palette_base.x, vertex, pos, normal, tangent);
    float4x4 skin = skin_matrix(joints, weights, base);
#endif
    float4 clip = mul(mvp, mul(skin, float4(pos, 1)));
    float4 axis = mul(mvp, mul(skin, float4(normal, 0)));
    // Differentiate the perspective divide, then normalize in pixel space.
    // A normal pointing down the view ray has no screen-space offset.
    float2 pixels = (axis.xy * clip.w - clip.xy * axis.w) / viewport_inv.xy;
    float2 direction = pixels * rsqrt(max(dot(pixels, pixels), 1e-12));
    float scale = clamp(clip.w, outline_params.y, outline_params.z);
    clip.xy += direction * 2.0 * outline_params.x * viewport_inv.xy * scale;
    return clip;
}
