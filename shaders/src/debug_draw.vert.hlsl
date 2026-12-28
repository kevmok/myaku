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
    float4 viewport;  // target width, height, flags (1 hidden, 2 reverse Z), software sRGB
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
    // Clip against the near plane before expanding a segment that crosses the eye.
    bool reverse_z = viewport.z >= 2;
    float hidden = viewport.z - (reverse_z ? 2 : 0);
    float da = reverse_z ? a.w - a.z : a.z;
    float db = reverse_z ? b.w - b.z : b.z;
    if ((da < 0 && db < 0) || (hidden > 0 && stroke.end_mode.w <= 0)) {
        o.pos = float4(0, 0, -1, 1);
        return o;
    }
    if (da < 0) a = lerp(a, b, da / (da - db));
    if (db < 0) b = lerp(b, a, db / (db - da));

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
    if (reverse_z)
        o.pos.z = stroke.end_mode.w < 0 ? o.pos.w : min(o.pos.w, o.pos.z + 1e-6 * o.pos.w);
    else
        o.pos.z = stroke.end_mode.w < 0 ? 0 : max(0, o.pos.z - 1e-6 * o.pos.w);
    o.color = float4(display_rgb(stroke.tint.rgb, viewport.w), stroke.tint.a * lerp(1, 0.27, hidden));
    return o;
}
