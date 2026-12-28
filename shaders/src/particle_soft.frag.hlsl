#include "camera_depth.hlsli"
Texture2D<float4> scene_depth : register(t0, space2);
SamplerState scene_depth_samp : register(s0, space2);
cbuffer SoftParticleFragUniform : register(b0, space3) {
    // Projection z scale and offset, 1 for orthographic, then 0 ignores depth, 1 clips and 2 fades.
    float4 depth;
    float4 inv_screen;
    // (emissive, additive, shape, fade_contrast; 0 = linear, 2 = C1 Lorach smooth contrast).
    float4 look;
};

float4 fs_main(float4 pos : SV_Position, float2 local : TEXCOORD0, float4 color : TEXCOORD1,
               float soft_fade : TEXCOORD2) : SV_Target0 {
    float r = length(local);
    float aa = max(fwidth(r), 0.01);
    float glow = exp(-5.0 * r * r) * (1.0 - smoothstep(0.8, 1.0, r));
    float spark = 1.0 - smoothstep(0.0, 1.0, abs(local.x) + abs(local.y));
    float ring = 1.0 - smoothstep(0.05, 0.05 + aa, abs(r - 0.72));
    float alpha = saturate(color.a * (look.z < 0.5 ? glow : (look.z < 1.5 ? spark : ring)));
    if (depth.w > 0.5) {
        float z = scene_depth.SampleLevel(scene_depth_samp, pos.xy * inv_screen.xy, 0).r;
        bool forward_depth = depth.z > 0.5 || depth.x < 0.0;
        float gap = camera_empty(z, forward_depth) ? max(soft_fade, 1.0)
            : camera_distance(z, depth.xyz) - camera_distance(pos.z, depth.xyz);
        float sx = saturate(gap / max(soft_fade, 1e-5));
        float p = look.w > 0.0 ? look.w : 1.0;
        float c1 = 0.5 * pow(saturate(2.0 * (sx <= 0.5 ? sx : 1.0 - sx)), p);
        float sfade = sx <= 0.5 ? c1 : 1.0 - c1;
        alpha *= depth.w > 1.5 && soft_fade > 0.0 ? sfade : step(0.0, gap);
    }
    // Premultiplied. Dropping the coverage turns the same blend additive.
    return float4(color.rgb * look.x * alpha, alpha * (1.0 - look.y));
}
