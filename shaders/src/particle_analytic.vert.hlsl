// Deterministic GPU-evaluated analytic decorative particles (sparkles, petals, leaves).
// Mirrors world.eval_analytic_rel exactly using pure IEEE-754 polynomial math (no libm/fast math).
struct AnalyticParticleGpu {
    float4 origin_birth;   // (x, y, z, birth_rel_s)
    float4 vel_life;       // (vx, vy, vz, life_s)
    float4 gravity_drag;   // (gx, gy, gz, drag)
    float4 color_emissive; // (r, g, b, emissive)
    float4 size_alpha;     // (size_start, size_end, alpha_start, alpha_end)
    float4 flutter_spin;   // (flutter_amp, flutter_freq, spin_rate, spin_phase)
    float4 kind_seed;      // (kind: 0=sparkle, 1=petal, 2=leaf; seed_unit; 0; 0)
};

StructuredBuffer<AnalyticParticleGpu> particles : register(t0, space0);

cbuffer AnalyticParticleVertUniform : register(b0, space1) {
    column_major float4x4 view_proj;
    float4 cam_right;
    float4 cam_up;
    // (eval_rel_s, reverse_depth, 0, 0)
    float4 time_and_flags;
};

struct Varyings {
    float4 pos : SV_Position;
    float2 local : TEXCOORD0;
    float4 color : TEXCOORD1;
    float4 params : TEXCOORD2; // (emissive_eff, kind, t, seed_unit)
};

static const float TWO_PI = 6.2831854820251465;
static const float INV_TWO_PI = 0.15915493667125702;
static const float PI = 3.1415927410125732;
static const float HALF_PI = 1.5707963705062866;

float analytic_exp_neg(float z) {
    if (z <= 0.0) { return 1.0; }
    if (z >= 32.0) { return 0.0; }
    float r = z * 0.00390625;
    float e = 1.0 - r * (1.0 - r * (0.5 - r * (0.1666666716337204 - r * (0.0416666679084301 - r * (0.008333333767950535 - r * 0.0013888889225199819)))));
    float e2 = e * e;
    float e4 = e2 * e2;
    float e8 = e4 * e4;
    float e16 = e8 * e8;
    float e32 = e16 * e16;
    float e64 = e32 * e32;
    float e128 = e64 * e64;
    return e128 * e128;
}

float2 analytic_phi1_phi2(float z) {
    if (z < 0.25) {
        float phi1 = 1.0 - z * (0.5 - z * (0.1666666716337204 - z * (0.0416666679084301 - z * (0.008333333767950535 - z * (0.0013888889225199819 - z * 0.00019841270113829523)))));
        float phi2 = 0.5 - z * (0.1666666716337204 - z * (0.0416666679084301 - z * (0.008333333767950535 - z * (0.0013888889225199819 - z * (0.00019841270113829523 - z * 0.000024801587642286904)))));
        return float2(phi1, phi2);
    }
    float e = analytic_exp_neg(z);
    float inv_z = 1.0 / z;
    float phi1 = (1.0 - e) * inv_z;
    float phi2 = (1.0 - phi1) * inv_z;
    return float2(phi1, phi2);
}

float analytic_sin(float x) {
    float k = floor(x * INV_TWO_PI + 0.5);
    float r = x - k * TWO_PI;
    if (r > HALF_PI) {
        r = PI - r;
    } else if (r < -HALF_PI) {
        r = -PI - r;
    }
    float r2 = r * r;
    return r * (1.0 - r2 * (0.1666666716337204 - r2 * (0.008333333767950535 - r2 * (0.00019841270113829523 - r2 * (0.0000027557318844628753 - r2 * 0.00000002505210838544172)))));
}

float analytic_cos(float x) {
    return analytic_sin(x + HALF_PI);
}

Varyings vs_main(uint vid : SV_VertexID) {
    static const float2 corners[6] = {
        float2(-1.0, -1.0), float2(1.0, -1.0), float2(1.0, 1.0),
        float2(-1.0, -1.0), float2(1.0, 1.0), float2(-1.0, 1.0)
    };
    AnalyticParticleGpu p = particles[vid / 6];
    Varyings o;
    float age = time_and_flags.x - p.origin_birth.w;
    float life = p.vel_life.w;
    if (life <= 0.0 || age < 0.0 || age >= life) {
        // Off-frustum degenerate triangle so dead/future particles cost zero fragments.
        o.pos = float4(2.0, 2.0, 2.0, 1.0);
        o.local = float2(0.0, 0.0);
        o.color = float4(0.0, 0.0, 0.0, 0.0);
        o.params = float4(0.0, 0.0, 1.0, 0.0);
        return o;
    }
    float t = saturate(age / life);
    float drag = max(p.gravity_drag.w, 0.0);
    float z = drag * age;
    float2 phi = analytic_phi1_phi2(z);
    float age_phi1 = age * phi.x;
    float age2_phi2 = age * age * phi.y;
    float3 world_pos = p.origin_birth.xyz + p.vel_life.xyz * age_phi1 + p.gravity_drag.xyz * age2_phi2;

    float kind = p.kind_seed.x;
    float seed_unit = p.kind_seed.y;
    float amp = p.flutter_spin.x;
    float freq = p.flutter_spin.y;
    float phase = seed_unit * TWO_PI + age * freq * TWO_PI;
    if (amp > 0.0 && kind > 0.5) {
        float sway = analytic_sin(phase);
        float sway_z = analytic_cos(phase * 0.73 + 1.1);
        float env = saturate(age * 4.0) * (1.0 - t * 0.35);
        float z_scale = kind > 1.5 ? 0.45 : 0.35;
        world_pos.x += sway * amp * env;
        world_pos.z += sway_z * amp * z_scale * env;
    }

    float size = p.size_alpha.x + (p.size_alpha.y - p.size_alpha.x) * t;
    float alpha = p.size_alpha.z + (p.size_alpha.w - p.size_alpha.z) * t;
    float rot = p.flutter_spin.w + p.flutter_spin.z * age;
    float c = analytic_cos(rot);
    float s = analytic_sin(rot);

    float2 local = corners[vid % 6];
    float2 aspect = kind < 0.5 ? float2(1.0, 1.0)
        : (kind < 1.5 ? float2(1.0, 0.72 + 0.28 * analytic_cos(phase))
                      : float2(1.25, 0.58 + 0.32 * analytic_cos(phase * 0.9)));
    float2 scaled = local * aspect * (0.5 * size);
    float2 delta = float2(scaled.x * c - scaled.y * s, scaled.x * s + scaled.y * c);
    float3 offset = cam_right.xyz * delta.x + cam_up.xyz * delta.y;

    float twinkle = kind < 0.5 ? (0.65 + 0.35 * analytic_sin(seed_unit * TWO_PI + age * 14.0)) : 1.0;

    o.pos = mul(view_proj, float4(world_pos + offset, 1.0));
    o.local = local;
    o.color = float4(p.color_emissive.rgb, alpha);
    o.params = float4(p.color_emissive.w * twinkle, kind, t, seed_unit);
    return o;
}
