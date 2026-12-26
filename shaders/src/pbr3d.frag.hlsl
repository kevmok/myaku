struct Varyings {
    float4 sv_pos : SV_Position;
    float3 world_pos : TEXCOORD0;
    float3 world_normal : TEXCOORD1;
    float4 world_tangent : TEXCOORD2;
    float2 uv : TEXCOORD3;
    float4 tint : TEXCOORD4;
};

Texture2D<float4> albedo_tex : register(t0, space2);
Texture2D<float4> normal_tex : register(t1, space2);
Texture2D<float4> orm_tex : register(t2, space2);
Texture2D<float4> emissive_tex : register(t3, space2);
Texture2DArray<float> sun_depth : register(t4, space2);
Texture2D<float> spot_depth : register(t5, space2);
TextureCube<float4> env_tex : register(t6, space2);
Texture2D<float2> dfg_tex : register(t8, space2);
SamplerState dfg_samp : register(s8, space2);
Texture2D<float4> ao_tex : register(t7, space2);
SamplerState albedo_samp : register(s0, space2);
SamplerState normal_samp : register(s1, space2);
SamplerState orm_samp : register(s2, space2);
SamplerState emissive_samp : register(s3, space2);
SamplerState sun_samp : register(s4, space2);
SamplerState spot_samp : register(s5, space2);
SamplerState env_samp : register(s6, space2);
SamplerState ao_samp : register(s7, space2);

cbuffer PbrMaterialUniform : register(b0, space3) {
    float4 base_color_factor;
    float4 emissive_factor_strength;
    float4 uv_transform;
    float4 uv_rot;
    float metallic_factor;
    float roughness_factor;
    float normal_scale;
    float occlusion_strength;
    float alpha_cutoff;
    uint alpha_mode;
    uint shading_mode;
    float pad;
};
cbuffer PbrSceneUniform : register(b1, space3) {
    float4 camera_pos;
    float4 sun_dir_and_intensity;
    float4 sun_color;
    float4 hemi_sky;
    float4 hemi_ground;
    float4 fog_color_density;
    float4 shadow_texel_bias;
    float2 inv_screen;
    float ao_strength;
    float max_lod;
    uint flags;
    uint lamp_count;
    uint shadow_lamp;
    float ibl_strength;
    column_major float4x4 spot_light_vp;
    float4 sh[9];
    float4 lamp_pos_radius[6];
    float4 lamp_color_intensity[6];
    float4 lamp_dir_outer[6];
    float4 lamp_inner_spot[6];
};

static const float PI = 3.14159265;

#include "eon.hlsli"
#include "shadow_filter.hlsli"

float3 fresnel(float3 f0, float cosine) {
    return f0 + (1.0 - f0) * pow(1.0 - saturate(cosine), 5.0);
}

float3 direct_light(float3 n, float3 v, float3 l, float3 f0, float3 diffuse, float roughness, float3 energy, float3 compensation) {
    float nl = saturate(dot(n, l));
    float nv = max(dot(n, v), 1e-4);
    float3 h = (v + l) * rsqrt(max(dot(v + l, v + l), 1e-8));
    float nh = saturate(dot(n, h));
    float alpha = roughness * roughness;
    float a2 = alpha * alpha;
    float d = (1.0 - nh * nh) + nh * nh * a2;
    float ndf = a2 / (PI * d * d);
    // Height-correlated Smith visibility already includes 1 / (4 N.L N.V).
    float gv = nl * sqrt(nv * nv * (1.0 - a2) + a2);
    float gl = nv * sqrt(nl * nl * (1.0 - a2) + a2);
    float visibility = 0.5 / max(gv + gl, 1e-6);
    float3 f = fresnel(f0, dot(v, h));
    return nl * ((1 - energy) * eon(diffuse,roughness,nv,nl,dot(v,l),false) + ndf * visibility * f * compensation);
}

// Real SH, bands 0..2 in increasing m order. Coefficients include cosine convolution.
float3 irradiance(float3 n) {
    return max(0.0, 0.282095 * sh[0].rgb
        + 0.488603 * (sh[1].rgb * n.y + sh[2].rgb * n.z + sh[3].rgb * n.x)
        + 1.092548 * (sh[4].rgb * n.x * n.y + sh[5].rgb * n.y * n.z + sh[7].rgb * n.x * n.z)
        + 0.315392 * sh[6].rgb * (3.0 * n.z * n.z - 1.0)
        + 0.546274 * sh[8].rgb * (n.x * n.x - n.y * n.y));
}

float3 hemisphere(float3 n) {
    return lerp(hemi_ground.rgb, hemi_sky.rgb, n.y * 0.5 + 0.5);
}

float4 fs_main(Varyings v, bool is_front_face : SV_IsFrontFace) : SV_Target0 {
    float2 p = v.uv * uv_transform.zw;
    float2 uv = uv_transform.xy + p * uv_rot.x + float2(p.y, -p.x) * uv_rot.y;
    float4 base = albedo_tex.Sample(albedo_samp, uv) * base_color_factor * v.tint;
    float3 dx = ddx(v.world_pos), dy = ddy(v.world_pos);
    float3 geom = normalize(v.world_normal);
    float3 nx = ddx(geom), ny = ddy(geom);
    float variance = 0.15 * (dot(nx,nx) + dot(ny,ny));
    float3 orm = orm_tex.Sample(orm_samp, uv).rgb;
    float3 tn = normal_tex.Sample(normal_samp, uv).xyz * 2.0 - 1.0;
    float3 emission = emissive_tex.Sample(emissive_samp, uv).rgb
        * emissive_factor_strength.rgb * emissive_factor_strength.w;
    if (alpha_mode == 1 && base.a < alpha_cutoff) discard;
    float3 n = geom;
    float3 t = normalize(v.world_tangent.xyz - n * dot(n, v.world_tangent.xyz));
    float3 b = cross(n, t) * v.world_tangent.w;
    n = normalize((t * tn.x + b * tn.y) * normal_scale + n * tn.z);
    if (!is_front_face) {
        n = -n;
        geom = -geom;
    }
    float3 eye = camera_pos.xyz - v.world_pos;
    float3 view = normalize(eye);
    float nv = saturate(dot(n, view));
    bool glass = shading_mode == 2;
    float metallic = glass ? 0.0 : saturate(orm.b * metallic_factor);
    float perceptual = clamp(orm.g * roughness_factor, 0.045, glass ? 0.18 : 1.0);
    float alpha_ggx = perceptual * perceptual;
    // Tokuyoshi-Kaplanyan: widen in slope variance space before the DFG lookup.
    float roughness = sqrt(sqrt(saturate(alpha_ggx * alpha_ggx + min(2 * variance, 0.18))));
    float3 f0 = lerp(float3(0.04, 0.04, 0.04), base.rgb, metallic);
    float3 diffuse = glass ? 0.0 : base.rgb * (1.0 - metallic);

    float2 ab = dfg_tex.SampleLevel(dfg_samp, float2(roughness,nv), 0);
    float ess = clamp(ab.x + ab.y, 1e-4, 1);
    float3 compensation = 1 + f0 * (rcp(ess) - 1);
    float3 single = f0 * ab.x + ab.y;
    float3 favg = f0 + (1 - f0) / 21;
    float3 energy = saturate(single / max(1 - (1 - ess)*favg, 1e-4));
    float rotation = 2*PI*frac(52.9829189*frac(dot(floor(v.sv_pos.xy),float2(0.06711056,0.00583715))));
    float sun_vis = 1.0;
    if ((flags & 2u) != 0u)
        sun_vis = sunlight_visibility(v.world_pos, geom, dx, dy, rotation);
    float3 direct = direct_light(n, view, sun_dir_and_intensity.xyz, f0, diffuse, roughness, energy, compensation)
        * sun_color.rgb * sun_dir_and_intensity.w * sun_vis;
    if ((flags & 8u) != 0u) {
        for (uint i = 0; i < min(6u, lamp_count); ++i) {
            float3 delta = lamp_pos_radius[i].xyz - v.world_pos;
            float d2 = max(dot(delta, delta), 1e-6);
            float3 l = delta * rsqrt(d2);
            float radius = lamp_pos_radius[i].w;
            float ratio = d2 / max(radius * radius, 1e-6);
            float window = saturate(1.0 - ratio * ratio);
            float falloff = window * window / max(d2, 0.01);
            if (lamp_inner_spot[i].y > 0.5) {
                float outer = lamp_dir_outer[i].w;
                float inner = max(outer + 1e-5, lamp_inner_spot[i].x);
                falloff *= smoothstep(outer, inner, dot(-l, lamp_dir_outer[i].xyz));
                if (i == shadow_lamp)
                    falloff *= shadow_filter(-1, spot_light_vp, v.world_pos, geom, l, dx, dy, rotation);
            }
            direct += direct_light(n, view, l, f0, diffuse, roughness, energy, compensation)
                * lamp_color_intensity[i].rgb * lamp_color_intensity[i].w * falloff;
        }
    }

    // The depth pass contains only opaque and masked geometry.
    float ao = 1.0;
    float3 bent = n;
    if (!glass && alpha_mode != 2) {
        ao = lerp(1.0, orm.r, saturate(occlusion_strength));
        if ((flags & 4u) != 0u) {
            float4 sample_ao = ao_tex.SampleLevel(ao_samp, v.sv_pos.xy * inv_screen, 0);
            ao *= lerp(1.0, sample_ao.w, saturate(ao_strength));
            float3 bview = sample_ao.xyz * 2 - 1;
            float3 bw = right_base.xyz*bview.x + up_pcss.xyz*bview.y - forward_falloff.xyz*bview.z;
            bent = normalize(lerp(n, bw, features.y*min(0.85,1-ao)));
        }
    }
    float3 bounce = features.x > 0 ? ao / max(1 - saturate(diffuse)*(1-ao), 1e-5) : ao.xxx;
    float spec_ao = saturate(pow(max(nv + ao,1e-5),exp2(-16*roughness-1))-1+ao);
    float3 reflected = reflect(-view, n);
    float3 f = fresnel(f0, nv);
    float3 env, diffuse_light, ambient;
    if ((flags & 16u) != 0u) {
        env = env_tex.SampleLevel(env_samp, reflected, roughness * max_lod).rgb * ibl_strength;
        diffuse_light = irradiance(bent) * ibl_strength / PI;
        ambient = diffuse_light * eon(diffuse,roughness,nv,0,0,true) * (1-energy) * bounce
                + (env * single + diffuse_light * max(0,energy-single)) * spec_ao;
    } else {
        env = hemisphere(reflected);
        diffuse_light = hemisphere(bent);
        ambient = diffuse_light * diffuse * bounce + 0.25 * metallic * env * f * spec_ao;
    }
    float alpha = alpha_mode == 2 ? saturate(base.a) : 1.0;
    float3 rgb = direct + ambient;
    if (glass) {
        // Straight-alpha output. Preserve reflection energy even at low absorption.
        float absorption = saturate(base.a);
        alpha = f.r + (1.0 - f.r) * absorption;
        float3 tint = diffuse_light * base.rgb * absorption * (1.0 - f);
        rgb = (direct + env * f + tint) / alpha;
    }
    rgb += emission;
    if ((flags & 1u) != 0u && fog_color_density.w > 0.0) {
        float k = max(forward_falloff.w, 0);
        float x = clamp(-eye.y*k, -40, 40);
        float integral = abs(x) < 0.001 ? 1-x*0.5 : (1-exp(-x))/x;
        float density = fog_color_density.w * exp(clamp((right_base.w-camera_pos.y)*k,-40,40));
        float3 scatter = fog_color_density.rgb + sun_color.rgb * sun_dir_and_intensity.w
            * 0.12 * pow(saturate(dot(-view,sun_dir_and_intensity.xyz)),8);
        rgb = lerp(scatter, rgb, exp(-density * length(eye) * integral));
    }
    return float4(rgb, alpha);
}
