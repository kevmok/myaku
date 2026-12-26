Texture2D<float> depth_tex : register(t0, space2);
SamplerState depth_samp : register(s0, space2);
cbuffer SsaoUniform : register(b0, space3) {
    column_major float4x4 proj;
    column_major float4x4 inv_proj;
    float4 screen_size_inv;
    float radius;
    float bias;
    float strength;
    uint sample_count;
};

float3 view_pos(float2 uv, float depth) {
    float4 p = mul(inv_proj, float4(uv * float2(2, -2) + float2(-1, 1), depth, 1));
    return p.xyz / max(p.w, 1e-7);
}

float fs_main(float2 uv : TEXCOORD0) : SV_Target0 {
    float depth = depth_tex.SampleLevel(depth_samp, uv, 0);
    float3 p = view_pos(uv, depth);
    float3 n = cross(ddx(p), ddy(p));
    if (depth >= 1.0 || dot(n, n) < 1e-20 || radius <= 0.0 || sample_count == 0) return 1.0;
    n = normalize(n);
    if (dot(n, p) > 0.0) n = -n;
    float3 axis = abs(n.z) < 0.99 ? float3(0, 0, 1) : float3(0, 1, 0);
    float3 t = normalize(cross(axis, n));
    float3 b = cross(n, t);
    float2 pixel = floor(uv * screen_size_inv.xy * 0.5);
    float noise = frac(52.9829189 * frac(dot(pixel, float2(0.06711056, 0.00583715))));
    float blocked = 0.0;
    uint count = min(sample_count, 12u);
    for (uint i = 0; i < count; ++i) {
        // Golden angle spiral in a cosine-weighted hemisphere, rotated once per pixel.
        float u = (i + 0.5) / count;
        float angle = noise * 6.2831853 + i * 2.3999632;
        float3 dir = n * sqrt(1.0 - u) + (t * cos(angle) + b * sin(angle)) * sqrt(u);
        float3 q = p + radius * lerp(0.1, 1.0, u * u) * dir;
        float4 clip = mul(proj, float4(q, 1.0));
        if (clip.w <= 0.0) continue;
        float2 tap = clip.xy / clip.w * float2(0.5, -0.5) + 0.5;
        if (any(tap < 0.0) || any(tap > 1.0)) continue;
        float z = view_pos(tap, depth_tex.SampleLevel(depth_samp, tap, 0)).z;
        float range = smoothstep(0.0, 1.0, radius / max(abs(p.z - z), 1e-4));
        blocked += range * step(abs(z) + bias, abs(q.z));
    }
    return saturate(1.0 - strength * blocked / count);
}
