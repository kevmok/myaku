#include "raster_input.hlsli"
Texture2D<float4> scene : register(t0, space2);
SamplerState scene_samp : register(s0, space2);
cbuffer PostBrightUniform : register(b0, space3) {
    float2 inv_tex_size;
    float threshold;
    float knee;
};

float4 karis(float2 uv) {
    float3 c = max(0.0, scene.SampleLevel(scene_samp, uv, 0).rgb);
    float w = rcp(1.0 + dot(c, float3(0.2126, 0.7152, 0.0722)));
    return float4(c * w, w);
}

float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    // Thresholdless path. The normalized 13-tap kernel has unit DC gain.
    if (threshold < 0) {
        float4 total = 0;
        for (int y=-2; y<=2; y+=2) {
            for (int x=-2; x<=2; x+=2) {
                float weight = (x == 0 ? 2 : 1) * (y == 0 ? 2 : 1) / 32.0;
                total += weight * karis(uv + inv_tex_size*float2(x,y));
            }
        }
        for (int j=-1; j<=1; j+=2)
            for (int i=-1; i<=1; i+=2)
                total += 0.125 * karis(uv + inv_tex_size*float2(i,j));
        return float4(total.rgb / max(total.a,1e-8),1);
    }
    float2 d = inv_tex_size * 0.5;
    float4 sum = karis(uv + d) + karis(uv - d)
        + karis(uv + float2(d.x, -d.y)) + karis(uv + float2(-d.x, d.y));
    float3 c = sum.rgb / sum.w;
    float peak = max(c.r, max(c.g, c.b));
    float soft = clamp(peak - threshold + knee, 0.0, 2.0 * knee);
    soft = soft * soft / max(4.0 * knee, 1e-5);
    return float4(c * max(soft, peak - threshold) / max(peak, 1e-5), 1.0);
}
