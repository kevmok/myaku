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

// Concentrate cells around the bounded look-ray focus without moving either boundary.
float water_warp_1d(float t, float focus, float strength) {
    float k = clamp(strength, 0.0, 0.85);
    if (k <= 1e-5) return t;
    float f = clamp(focus, 0.0, 1.0);
    if (t <= f && f > 1e-5) {
        float d = (f - t) / f;
        return f - f * d * ((1.0 - k) + k * d * d);
    }
    if (t > f && f < 1.0 - 1e-5) {
        float d = (t - f) / (1.0 - f);
        return f + (1.0 - f) * d * ((1.0 - k) + k * d * d);
    }
    return t;
}

struct PulseOut {
    float height;
    float2 grad;
    float crest;
};

// Height and unweighted crest. Packets carry elapsed seconds, emitters a clock offset.
float2 eval_single_pulse_h(float d, float time_s, float amp, float wavelength,
                           float age_or_phase, float speed, float max_radius, bool continuous) {
    amp = clamp(amp, 0.0, 0.5);
    wavelength = clamp(wavelength, 0.2, 30.0);
    speed = clamp(speed, 0.1, 20.0);
    max_radius = clamp(max_radius, 0.25, 100.0);
    if (amp <= 1e-6 || d >= max_radius) return float2(0.0, 0.0);
    float amp_scale = saturate(amp / 0.04);
    if (!continuous) {
        float front = age_or_phase - d / speed;
        if (front <= 0.0 || front >= 2.45) return float2(0.0, 0.0);
        float env_front = smoothstep(0.0, 0.22, front) * (1.0 - smoothstep(0.30, 2.40, front));
        float env_rad = 1.0 - smoothstep(max_radius * 0.7, max_radius, d);
        float env = env_front * env_rad;
        float k_t = 6.2831853 * speed / wavelength;
        float phi = front * (k_t + 0.65 * front);
        float wave = sin(phi) + 0.18 * sin(2.0 * phi - 0.37);
        float h = amp * env * wave / (1.0 + 0.08 * d);
        float sc = saturate(sin(phi + 0.12));
        float sc2 = sc * sc;
        return float2(h, sc2 * sc2 * sc2 * env * amp_scale);
    }
    float k = 6.2831853 / wavelength;
    float omega = k * speed;
    float att = (1.0 - smoothstep(max_radius * 0.08, max_radius, d)) / (1.0 + 0.15 * d);
    float period = max(wavelength / speed, 1e-4);
    // Beyond 2^24 cycles a float has no fractional phase. Drop such clocks
    // separately so even their sum and the subsequent division stay finite.
    float limit = 16777216.0 * period;
    float t = (abs(time_s) < limit ? time_s : 0.0) + (abs(age_or_phase) < limit ? age_or_phase : 0.0);
    float t_wrapped = t - floor(t / period) * period;
    float phi = k * d - omega * t_wrapped;
    float h = amp * att * sin(phi);
    float sc = saturate(sin(phi + 0.12));
    float sc2 = sc * sc;
    return float2(h, sc2 * sc2 * att * amp_scale);
}

PulseOut eval_water_pulses(float2 xz, float time_s, uint4 pulse_meta,
                           float4 pulse_pos_amp[8], float4 pulse_phase_decay[8]) {
    PulseOut p = (PulseOut)0;
    if (pulse_meta.x == 0u) return p;
    uint count = min(pulse_meta.x, 8u);
    for (uint i = 0; i < count; ++i) {
        bool cont = ((pulse_meta.y >> i) & 1u) != 0u;
        float4 a = pulse_pos_amp[i];
        float4 b = pulse_phase_decay[i];
        float2 r = xz - a.xy;
        float d = length(r);
        float2 hc = eval_single_pulse_h(d, time_s, a.z, a.w, b.x, b.y, b.z, cont);
        p.height += hc.x;
        p.crest += hc.y * b.w;
        if (d > 1e-4 && a.z > 1e-6 && d < clamp(b.z, 0.25, 100.0)) {
            const float eps = 0.015;
            float d_lo = max(d - eps, 0.0);
            float h_p = eval_single_pulse_h(d + eps, time_s, a.z, a.w, b.x, b.y, b.z, cont).x;
            float h_m = eval_single_pulse_h(d_lo, time_s, a.z, a.w, b.x, b.y, b.z, cont).x;
            float dh_dd = (h_p - h_m) / (d + eps - d_lo);
            p.grad += dh_dd * (r / d);
        }
    }
    p.crest = saturate(p.crest);
    return p;
}

float2 eval_breeze_wavelets(float2 xz, float time_s, float footprint, float4 wavelet_params) {
    if (wavelet_params.x <= 1e-5) return float2(0.0, 0.0);
    static const float2 vectors[4] = {
        float2(2.45, 7.58), float2(-3.12, 12.4), float2(6.85, 17.9), float2(-9.15, 34.8)
    };
    static const float speeds[4] = { 1.97, -2.74, 3.64, -4.01 };
    static const float weights[4] = { 0.0035, 0.0020, 0.0010, 0.00045 };
    float2 slope = 0.0;
    for (int i = 0; i < 4; ++i) {
        float2 kv = vectors[i] * max(wavelet_params.y, 0.1);
        float freq = length(kv);
        float att = 1.0 - smoothstep(0.18, 0.62, freq * footprint * 0.15915494);
        float phase = dot(kv, xz) + speeds[i] * wavelet_params.z * time_s;
        slope -= cos(phase) * kv * (weights[i] * att);
    }
    return slope * wavelet_params.x;
}
