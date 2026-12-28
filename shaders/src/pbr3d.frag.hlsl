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

Texture2D<float> contact_tex : register(t9, space2);
SamplerState contact_samp : register(s9, space2);

#include "pbr_material.hlsli"

#include "pbr_scene.hlsli"

float4 fs_main(Varyings v, bool is_front_face : SV_IsFrontFace) : SV_Target0 {
    float2 uv = material_uv(v.uv, uv_transform, uv_rot.xy);
    float4 base = albedo_tex.Sample(albedo_samp, uv) * base_color_factor * v.tint;
    float3 dx = ddx(v.world_pos), dy = ddy(v.world_pos);
    float3 geom = normalize(v.world_normal);
    float3 nx = ddx(geom), ny = ddy(geom);
    float variance = 0.15 * (dot(nx,nx) + dot(ny,ny));
    float3 orm = orm_tex.Sample(orm_samp, uv).rgb;
    float3 tn = normal_tex.Sample(normal_samp, uv).xyz * 2.0 - 1.0;
    float3 emission = emissive_tex.Sample(emissive_samp, uv).rgb
        * emissive_factor_strength.rgb * emissive_factor_strength.w;
    clip_coverage(v.sv_pos.xy, base.a, base_color_factor.a, alpha_mode == 1 ? alpha_cutoff : 0.0, uv_rot.zw);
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
    bool glass = shading_mode == 2;
    bool toon = shading_mode == 3;
    float metallic = glass ? 0.0 : saturate(orm.b * metallic_factor);
    float perceptual = clamp(orm.g * roughness_factor, 0.045, glass ? 0.18 : 1.0);
    float pixel_size = max(length(dx), length(dy));
    float2 cover = 0.0;
    if (any(weather.xyz > 0.0) && !glass && alpha_mode != 2 && ext_pbr.w <= 0.0)
        cover = surface_weather(v.world_pos, geom, pixel_size, porosity, 1.0, base.rgb, perceptual, metallic, n);
    if (!glass && alpha_mode == 0 && ext_pbr.w <= 0.0)
        art_apply_moss(v.world_pos, geom, metallic, base.rgb, perceptual);
    float is_foliage = alpha_mode == 1 ? 1.0 : smoothstep(0.03, 0.14, base.rgb.g - max(base.rgb.r, base.rgb.b));
    float nv = saturate(dot(n, view));
    float alpha_ggx = perceptual * perceptual;
    // Tokuyoshi-Kaplanyan: widen in slope variance space before the DFG lookup.
    float roughness = sqrt(sqrt(saturate(alpha_ggx * alpha_ggx + min(2 * variance, 0.18))));
    float coat = saturate(ext_pbr.x) * (1.0 - cover.x) * (1.0 - cover.y);
    emission *= 1.0 - cover.y;
    float coat_rough = clamp(ext_pbr.y, 0.045, 1.0);
    // Keep the default index of 1.5 at exactly 0.04. KHR_materials_ior reads 0 as an infinite index.
    float r0 = (ext_pbr.z - 1.0) / (ext_pbr.z + 1.0);
    float dielectric = ext_pbr.z <= 0.0 ? 1.0 : (abs(ext_pbr.z - 1.5) < 1e-5 ? 0.04 : r0 * r0);
    dielectric = lerp(lerp(dielectric, 0.02, cover.x), 0.04, cover.y);
    // Glass carries its own opacity model, so transmission only thins the other shading modes.
    float transmission = glass ? 0.0 : saturate(ext_pbr.w);
    float through = transmission * (1.0 - metallic);
    float3 f0 = lerp(dielectric.xxx, base.rgb, metallic);
    float3 diffuse = glass ? 0.0 : base.rgb * (1.0 - metallic) * (1.0 - transmission);

    float2 ab = dfg_tex.SampleLevel(dfg_samp, float2(roughness,nv), 0);
    float ess = clamp(ab.x + ab.y, 1e-4, 1);
    float3 compensation = 1 + f0 * (rcp(ess) - 1);
    float3 single = f0 * ab.x + ab.y;
    float3 favg = f0 + (1 - f0) / 21;
    float3 energy = saturate(single / max(1 - (1 - ess)*favg, 1e-4));
    // The depth pass contains only opaque and masked geometry. Metal lets nothing through.
    float ao = 1.0;
    float3 bent = n;
    if (!glass && alpha_mode != 2 && through <= 0.0) {
        ao = lerp(1.0, orm.r, saturate(occlusion_strength));
        if ((flags & 4u) != 0u) {
            float4 sample_ao = ao_tex.SampleLevel(ao_samp, v.sv_pos.xy * inv_screen, 0);
            ao *= lerp(1.0, sample_ao.w, saturate(ao_strength));
            float3 bview = sample_ao.xyz * 2 - 1;
            float3 bw = right_base.xyz*bview.x + up_pcss.xyz*bview.y - forward_falloff.xyz*bview.z;
            bent = normalize(lerp(n, bw, features.y*min(0.85,1-ao)));
        }
    }

    float rotation = screen_rotation(v.sv_pos.xy);
    float sun_shadow = 1.0;
    if ((flags & 2u) != 0u)
        sun_shadow = sunlight_visibility(v.world_pos, geom, dx, dy, rotation);
    if ((flags & 32u) != 0u) sun_shadow *= contact_tex.SampleLevel(contact_samp, v.sv_pos.xy * inv_screen, 0);
    float nl_sun = dot(n, sun_dir_and_intensity.xyz);
    float sun_vis = sun_shadow * compute_micro_shadow(ao, saturate(nl_sun), toon ? 0.5 : 0.75);
    float3 bounce = features.x > 0 ? ao / max(1 - saturate(diffuse)*(1-ao), 1e-5) : ao.xxx;
    float spec_ao = saturate(pow(max(nv + ao,1e-5),exp2(-16*roughness-1))-1+ao);
    float3 reflected = reflect(-view, n);
    float3 f = fresnel(f0, nv);
    float3 env, diffuse_light, ambient;
    if ((flags & 16u) != 0u) {
        env = overcast_radiance(env_tex.SampleLevel(env_samp, reflected, roughness * max_lod).rgb, weather.w) * ibl_strength;
        diffuse_light = irradiance(bent) * ibl_strength / PI;
    } else {
        env = hemisphere(reflected);
        diffuse_light = hemisphere(bent);
    }

    float3 direct = 0.0;
    float3 coat_light = 0.0;
    if (toon) {
        float band1 = smoothstep(0.06, 0.14, nl_sun) * smoothstep(0.35, 0.65, sun_vis);
        float band2 = smoothstep(0.52, 0.60, nl_sun) * smoothstep(0.55, 0.85, sun_vis);
        float toon_ramp = 0.52 * band1 + 0.48 * band2;
        float3 sun_rad = sun_color.rgb * max(sun_dir_and_intensity.w, 0.0);
        float3 half_vec = (view + sun_dir_and_intensity.xyz) * rsqrt(max(dot(view + sun_dir_and_intensity.xyz, view + sun_dir_and_intensity.xyz), 1e-8));
        float nh = saturate(dot(n, half_vec));
        float spec_cut = lerp(0.975, 0.84, roughness);
        float spec_band = smoothstep(spec_cut - 0.015, spec_cut + 0.015, nh) * saturate(1.0 - 0.82 * roughness) * band1;
        float3 toon_spec = lerp(0.18, 0.65, metallic) * lerp(float3(1.0, 1.0, 1.0), base.rgb, metallic) * spec_band;
        direct = ((diffuse + toon_spec) * toon_ramp + diffuse * float3(1.0, 0.42, 0.22) * (0.20 * band1 * (1.0 - band1))) * sun_rad / PI;
        if (cover.y > 0.0)
            direct += snow_light(v.world_pos, n, view, pixel_size, cover.y) * sun_rad * sun_shadow;
        if (coat > 0.0)
            coat_light = direct_light(geom, view, sun_dir_and_intensity.xyz, 0.04, 0.0, coat_rough, 0.0, 1.0)
                * sun_rad * sun_vis;
        if ((flags & 8u) != 0u) {
            for (uint i = 0; i < min(6u, lamp_count); ++i) {
                float3 l;
                float falloff = lamp_falloff(i, v.world_pos, geom, dx, dy, rotation, l);
                float lnl = dot(n, l);
                float lramp = 0.60 * smoothstep(0.08, 0.16, lnl) + 0.40 * smoothstep(0.50, 0.58, lnl);
                direct += diffuse * lramp * lamp_color_intensity[i].rgb * max(lamp_color_intensity[i].w, 0.0) * falloff / PI;
                if (coat > 0.0)
                    coat_light += direct_light(geom, view, l, 0.04, 0.0, coat_rough, 0.0, 1.0)
                        * lamp_color_intensity[i].rgb * lamp_color_intensity[i].w * falloff;
            }
        }
        ambient = diffuse_light * diffuse * bounce * lerp(0.78, 1.0, band1) + env * f * spec_ao * lerp(0.16, 0.60, metallic);
    } else {
        direct = direct_light(n, view, sun_dir_and_intensity.xyz, f0, diffuse, roughness, energy, compensation)
            * sun_color.rgb * sun_dir_and_intensity.w * sun_vis;
        if (cover.y > 0.0)
            direct += snow_light(v.world_pos, n, view, pixel_size, cover.y) * sun_color.rgb * sun_dir_and_intensity.w * sun_shadow;
        if (coat > 0.0)
            coat_light = direct_light(geom, view, sun_dir_and_intensity.xyz, 0.04, 0.0, coat_rough, 0.0, 1.0)
                * sun_color.rgb * sun_dir_and_intensity.w * sun_vis;
        if ((flags & 8u) != 0u) {
            for (uint i = 0; i < min(6u, lamp_count); ++i) {
                float3 l;
                float falloff = lamp_falloff(i, v.world_pos, geom, dx, dy, rotation, l);
                direct += direct_light(n, view, l, f0, diffuse, roughness, energy, compensation)
                    * lamp_color_intensity[i].rgb * lamp_color_intensity[i].w * falloff;
                if (coat > 0.0)
                    coat_light += direct_light(geom, view, l, 0.04, 0.0, coat_rough, 0.0, 1.0)
                        * lamp_color_intensity[i].rgb * lamp_color_intensity[i].w * falloff;
            }
        }
        if ((flags & 16u) != 0u) {
            ambient = diffuse_light * eon(diffuse,roughness,nv,0,0,true) * (1-energy) * bounce
                    + (env * single + diffuse_light * max(0,energy-single)) * spec_ao;
        } else {
            ambient = diffuse_light * diffuse * bounce + lerp(0.25 * metallic, 1.0, cover.x) * env * f * spec_ao;
        }
    }
    ambient *= art_shadow_multiplier(nl_sun, sun_vis);
    float alpha = alpha_mode == 2 ? saturate(base.a) : 1.0;
    float3 rgb = direct + ambient;
    if (!glass) {
        rgb += art_rim_light(n, view, sun_dir_and_intensity.xyz, ao, sun_vis, toon ? 1.0 : 0.0);
        rgb += art_foliage_light(n, view, sun_dir_and_intensity.xyz, base.rgb, is_foliage, sun_vis);
    }
    if (glass) {
        // Straight-alpha output. Preserve reflection energy even at low absorption.
        float absorption = saturate(base.a);
        alpha = f.r + (1.0 - f.r) * absorption;
        float3 tint = diffuse_light * base.rgb * absorption * (1.0 - f);
        rgb = (direct + env * f + tint) / alpha;
    }
    float coverage = 1.0;
    if (through > 0.0) {
        // One alpha cannot tint the background per channel. Let the darkest channel of the tint
        // through and stand in ambient light for what the others would have carried.
        float3 passed = through * (1.0 - energy) * base.rgb;
        float clear_part = min(passed.r, min(passed.g, passed.b));
        coverage = alpha;
        alpha = max(1.0 - clear_part, 1e-3);
        rgb = (rgb + (passed - clear_part) * diffuse_light + emission) / alpha;
    } else {
        rgb += emission;
    }
    if (coat > 0.0) {
        float coat_nv = saturate(dot(geom, view));
        float2 coat_ab = dfg_tex.SampleLevel(dfg_samp, float2(coat_rough,coat_nv), 0);
        // Directional albedo of the coat. The base keeps exactly what the coat does not reflect.
        float coat_albedo = 0.04 * coat_ab.x + coat_ab.y;
        float3 coat_dir = reflect(-view, geom);
        float3 coat_env = (flags & 16u) != 0u
            ? overcast_radiance(env_tex.SampleLevel(env_samp, coat_dir, coat_rough * max_lod).rgb, weather.w) * ibl_strength : hemisphere(coat_dir);
        float coat_ao = saturate(pow(max(coat_nv + ao,1e-5),exp2(-16*coat_rough-1))-1+ao);
        coat_light = coat * (coat_light + coat_env * coat_albedo * coat_ao);
        float under = 1.0 - coat * coat_albedo;
        if (glass || through > 0.0) {
            float layered = 1.0 - (1.0 - alpha) * under;
            rgb = (rgb * alpha * under + coat_light) / layered;
            alpha = layered;
        } else {
            rgb = rgb * under + coat_light;
        }
    }
    alpha *= coverage;
    rgb = height_fog(rgb, eye, view, 1.0);
    return float4(rgb, alpha);
}
