Texture2D<float> ao_tex : register(t0, space2);
Texture2D<float> depth_tex : register(t1, space2);
SamplerState ao_samp : register(s0, space2);
SamplerState depth_samp : register(s1, space2);
cbuffer SsaoBlurUniform : register(b0, space3) {
    float2 texel_dir;
    float depth_sigma;
    float pad;
};

float fs_main(float2 uv : TEXCOORD0) : SV_Target0 {
    float center = depth_tex.SampleLevel(depth_samp, uv, 0);
    float sum = 0.0, weights = 0.0;
    for (int i = -4; i <= 4; ++i) {
        float2 tap = uv + texel_dir * i;
        float dz = (depth_tex.SampleLevel(depth_samp, tap, 0) - center) / max(depth_sigma, 1e-7);
        float w = exp(-0.5 * (i * i * 0.25 + dz * dz));
        sum += w * ao_tex.SampleLevel(ao_samp, tap, 0);
        weights += w;
    }
    return sum / weights;
}
