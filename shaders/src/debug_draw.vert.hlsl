#include "display.hlsli"

// Exactly three 16-byte lanes per segment. No vertex or index streams.
struct DebugLineGpu {
    float4 start_width;
    float4 end_mode;
    float4 tint;
};
StructuredBuffer<DebugLineGpu> strokes : register(t0, space0);
cbuffer DebugView : register(b0, space1) {
    column_major float4x4 view_proj;
    float4 viewport;  // drawable width, height, hidden pass, software sRGB
};
struct Varyings {
    float4 pos : SV_Position;
    noperspective float2 pixel : TEXCOORD0;
    float2 size : TEXCOORD1;
    float4 color : TEXCOORD2;
};

Varyings vs_main(uint vid : SV_VertexID) {
    static const float2 corners[6] = {
        float2(0,-1), float2(1,-1), float2(1,1),
        float2(0,-1), float2(1,1), float2(0,1)
    };
    DebugLineGpu stroke = strokes[vid / 6];
    float4 a = mul(view_proj, float4(stroke.start_width.xyz, 1));
    float4 b = mul(view_proj, float4(stroke.end_mode.xyz, 1));
    Varyings o = (Varyings)0;
    // Clip before dividing. The near plane is z = 0 in a zero-to-one projection.
    if ((a.z < 0 && b.z < 0) || (viewport.z > 0 && stroke.end_mode.w <= 0)) {
        o.pos = float4(0, 0, -1, 1);
        return o;
    }
    if (a.z < 0) a = lerp(a, b, a.z / (a.z - b.z));
    if (b.z < 0) b = lerp(b, a, b.z / (b.z - a.z));

    float2 half_view = viewport.xy * 0.5;
    float2 span = (b.xy / b.w - a.xy / a.w) * half_view;
    float len = length(span);
    float2 tangent = len > 1e-5 ? span / len : float2(1, 0);
    float2 normal = float2(-tangent.y, tangent.x);
    float2 corner = corners[vid % 6];
    float radius = 0.5 * stroke.start_width.w;
    // Extend the quad beyond both endpoints for round caps. A zero-length line is a dot.
    float2 pad = float2(corner.x * 2 - 1, corner.y) * (radius + 1);
    o.pixel = float2(corner.x * len + pad.x, pad.y);
    o.size = float2(len, radius);
    o.pos = lerp(a, b, corner.x);
    o.pos.xy += (tangent * pad.x + normal * pad.y) * o.pos.w / half_view;
    // Use the same small pull in both complementary tests so a pixel can blend only once.
    o.pos.z = stroke.end_mode.w < 0 ? 0 : max(0, o.pos.z - 1e-6 * o.pos.w);
    o.color = float4(display_rgb(stroke.tint.rgb, viewport.w), stroke.tint.a * lerp(1, 0.27, viewport.z));
    return o;
}
