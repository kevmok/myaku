// 4-wave non-collinear Gerstner field (sum(Q_i) = 0.72 <= 1.0, zero self-intersection).
// Fast-paths to an exact flat surface when amplitude <= 1e-5 so calm-water tests
// execute with zero horizontal displacement and zero Jacobian foam.
struct WaveOut {
    float3 offset;
    float3 normal;
    float foam;
};

WaveOut eval_gerstner(float2 xz, float amplitude, float time) {
    WaveOut o;
    o.offset = float3(0.0, 0.0, 0.0);
    o.normal = float3(0.0, 1.0, 0.0);
    o.foam = 0.0;
    if (amplitude <= 1e-5) return o;

    static const float2 dirs[4] = {
        float2(0.8660, 0.5000),
        float2(-0.5547, 0.8321),
        float2(0.2747, -0.9615),
        float2(-0.9191, -0.3939)
    };
    static const float lambdas[4] = { 14.0, 7.8, 4.3, 2.5 };
    static const float weights[4] = { 0.42, 0.28, 0.18, 0.12 };
    static const float steepness[4] = { 0.22, 0.20, 0.16, 0.14 };

    float3 disp = float3(0.0, 0.0, 0.0);
    float3 T = float3(1.0, 0.0, 0.0);
    float3 B = float3(0.0, 0.0, 1.0);
    float jac_xx = 1.0;
    float jac_zz = 1.0;
    float jac_xz = 0.0;

    for (int i = 0; i < 4; ++i) {
        float k = 6.2831853 / lambdas[i];
        float c = sqrt(9.81 / k);
        float a = amplitude * weights[i];
        float wa = k * a;
        float q = min(steepness[i], 0.85 / max(wa * 4.0, 1e-4));
        float2 d = dirs[i];
        float phase = k * dot(d, xz) + c * k * time;
        float s = sin(phase);
        float cs = cos(phase);

        disp.x += q * a * d.x * cs;
        disp.y += a * s;
        disp.z += q * a * d.y * cs;

        float qwa_s = q * wa * s;
        float wa_c = wa * cs;
        T += float3(-d.x * d.x * qwa_s, d.x * wa_c, -d.x * d.y * qwa_s);
        B += float3(-d.x * d.y * qwa_s, d.y * wa_c, -d.y * d.y * qwa_s);

        jac_xx -= d.x * d.x * qwa_s;
        jac_zz -= d.y * d.y * qwa_s;
        jac_xz -= d.x * d.y * qwa_s;
    }

    o.offset = disp;
    o.normal = normalize(cross(B, T));
    float det = jac_xx * jac_zz - jac_xz * jac_xz;
    o.foam = saturate(1.0 - det);
    return o;
}
