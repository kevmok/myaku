#include "contact_shadow.hlsli"
Texture2D<float> raw_tex : register(t1, space2);
SamplerState raw_samp : register(s1, space2);

// Bilateral 3x3 tent. Reject the sky and weigh neighbours in metres so the
// depth threshold stays the same as the camera moves or changes projection.
float4 fs_main(float4 pos : SV_Position, float2 uv : TEXCOORD0) : SV_Target0 {
    float2 size = contact_depth_size();
    float z = depth_tex.SampleLevel(depth_samp, half_depth_uv(floor(pos.xy), size), 0);
    if (camera_empty(z, contact_ortho())) return 1.0;
    float center = contact_depth(z);
    float sum = 0.0, total = 0.0;
    for (int y = -1; y <= 1; ++y) {
        for (int x = -1; x <= 1; ++x) {
            float2 tap = uv + float2(x, y) * contact_params.xy;
            if (any(tap < 0) || any(tap > 1)) continue;
            float d = depth_tex.SampleLevel(depth_samp, half_depth_uv(floor(pos.xy) + float2(x, y), size), 0);
            if (camera_empty(d, contact_ortho())) continue;
            float dz = (contact_depth(d) - center) / (0.3 * contact_params.z);
            float weight = (2 - abs(x)) * (2 - abs(y)) * exp(-0.5 * dz * dz);
            sum += weight * raw_tex.SampleLevel(raw_samp, tap, 0);
            total += weight;
        }
    }
    return sum / max(total, 1e-6);
}
