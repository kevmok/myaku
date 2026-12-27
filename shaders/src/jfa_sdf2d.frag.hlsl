#include "light2d.hlsli"

// Seed mode reads the G-buffer here. The later modes read the previous pass from `source` alone.
Texture2D<float4> source : register(t0, space2);
Texture2D<float4> emissive : register(t1, space2);
SamplerState source_samp : register(s0, space2);
SamplerState emissive_samp : register(s1, space2);
cbuffer JfaPassUniform : register(b0, space3) {
    float4 size_inv;
    // (step_px, pass_index, pass_count, mode). A seed pass has no step, so x holds the occluder
    // threshold instead, and zero seeds every radiance source (any opacity or emission).
    float4 step_mode;
};

// The total order (distance squared, y, x) makes the winner independent of scan order. Below 2048
// texels a side, every term is an exact float.
bool closer(float2 a, float2 b, float2 p) {
    if (a.x < 0.0) return false;
    if (b.x < 0.0) return true;
    float da = dot(a - p, a - p), db = dot(b - p, b - p);
    if (da != db) return da < db;
    return a.y != b.y ? a.y < b.y : a.x < b.x;
}

// Jump passes carry the nearest solid texel in xy and the nearest free texel in zw, or -1.
float4 fs_main(float4 pos : SV_Position) : SV_Target0 {
    int2 p = int2(pos.xy);
    float2 at = float2(p);
    float4 own = FETCH(source, p, size_inv.zw);
    if (step_mode.w < 0.5) {
        bool solid = step_mode.x > 0.0 ? own.a >= step_mode.x
            : own.a > 0.0 || any(FETCH(emissive, p, size_inv.zw).rgb > 0.0);
        return solid ? float4(at, -1, -1) : float4(-1, -1, at);
    }
    if (step_mode.w < 1.5) {
        int2 size = int2(size_inv.xy);
        int reach = int(step_mode.x);
        for (int y = -1; y <= 1; ++y) {
            for (int x = -1; x <= 1; ++x) {
                int2 q = p + int2(x, y) * reach;
                if (any(q < 0) || any(q >= size)) continue;
                float4 other = FETCH(source, q, size_inv.zw);
                if (closer(other.xy, own.xy, at)) own.xy = other.xy;
                if (closer(other.zw, own.zw, at)) own.zw = other.zw;
            }
        }
        return own;
    }
    // (signed distance, nearest opposite texel, solid).
    bool inside = all(own.xy == at);
    float4 texel = float4(0, inside ? own.zw : own.xy, inside ? 1.0 : 0.0);
    texel.x = clamp(signed_distance(texel, p), -65504.0, 65504.0);
    return texel;
}
