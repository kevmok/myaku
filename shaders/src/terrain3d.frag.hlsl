struct Varyings {
    float4 sv_pos : SV_Position;
    float3 world_pos : TEXCOORD0;
    float3 world_normal : TEXCOORD1;
#ifdef STYLE_RETRO
    noperspective float2 uv : TEXCOORD2;
#else
    float2 uv : TEXCOORD2;
#endif
    float4 splat : TEXCOORD3;
};

// One array slice per ground layer.
Texture2DArray<float4> albedo_array : register(t0, space2);
Texture2DArray<float4> normal_array : register(t1, space2);
Texture2DArray<float4> orm_array : register(t2, space2);
Texture2DArray<float> sun_depth : register(t3, space2);
Texture2D<float> spot_depth : register(t4, space2);
TextureCube<float4> env_tex : register(t5, space2);
Texture2D<float4> ao_tex : register(t6, space2);
#ifndef STYLE_SURFACE
Texture2D<float2> dfg_tex : register(t7, space2);
#endif
SamplerState albedo_samp : register(s0, space2);
SamplerState normal_samp : register(s1, space2);
SamplerState orm_samp : register(s2, space2);
SamplerState sun_samp : register(s3, space2);
SamplerState spot_samp : register(s4, space2);
SamplerState env_samp : register(s5, space2);
SamplerState ao_samp : register(s6, space2);
#ifndef STYLE_SURFACE
SamplerState dfg_samp : register(s7, space2);
#endif

#ifdef STYLE_SURFACE
Texture2D<float> contact_tex : register(t7, space2);
SamplerState contact_samp : register(s7, space2);
#else
Texture2D<float> contact_tex : register(t8, space2);
SamplerState contact_samp : register(s8, space2);
#endif

cbuffer TerrainFragUniform : register(b0, space3) {
    // Texture repeats per metre.
    float4 uv_scales;
    // Linear RGB tint and water absorption.
    float4 tints[4];
    // (layer, slope start, slope end, repeats per metre). A layer past 3 has no cliffs.
    float4 cliff_params;
    // (water level, band height, roughness scale, enabled).
    float4 wet_params;
    // (normal scale, occlusion strength, hex weight exponent, hex rotation strength).
    float4 detail;
#ifdef STYLE_SURFACE
    float4 style_art;
#endif
};

#include "pbr_scene.hlsli"
#ifdef STYLE_SURFACE
#include "style_lighting.hlsli"
#endif

struct Ground {
    float3 albedo;
    float3 orm;
    float3 normal;
};

float2 hex_hash2(float2 p) {
    float2 q = float2(dot(p, float2(127.1, 311.7)), dot(p, float2(269.5, 183.3)));
    return frac(sin(q) * 43758.5453);
}

// Mikkelsen (2022) 3-tap practical real-time hex-tiling with tangent-normal inverse rotation.
void sample_hex_layer(int layer, float2 uv, float2 ddx_uv, float2 ddy_uv, float weight_exp, float rot_strength,
                      out float3 out_albedo, out float3 out_orm, out float3 out_tn) {
    // Skew UV into equilateral triangle lattice (scale ~ 1 / sqrt(3) cell size).
    const float2x2 grid_to_skew = float2x2(1.0, -0.57735027, 0.0, 1.15470054);
    float2 p = mul(grid_to_skew, uv * 2.0);
    float2 v0 = floor(p);
    float2 f = frac(p);
    float2 v1, v2, v3;
    float3 bw;
    if (f.x + f.y < 1.0) {
        v1 = v0;
        v2 = v0 + float2(1.0, 0.0);
        v3 = v0 + float2(0.0, 1.0);
        bw = float3(1.0 - f.x - f.y, f.x, f.y);
    } else {
        v1 = v0 + float2(1.0, 1.0);
        v2 = v0 + float2(0.0, 1.0);
        v3 = v0 + float2(1.0, 0.0);
        bw = float3(f.x + f.y - 1.0, 1.0 - f.x, 1.0 - f.y);
    }
    float3 w = pow(max(bw, 1e-4), weight_exp);
    w /= max(w.x + w.y + w.z, 1e-5);

    float2 verts[3] = { v1, v2, v3 };
    float ws[3] = { w.x, w.y, w.z };
    out_albedo = 0.0;
    out_orm = 0.0;
    out_tn = 0.0;
    float rot_s = saturate(rot_strength);
    for (int i = 0; i < 3; ++i) {
        float2 h = hex_hash2(verts[i]);
        float ang = h.x * 6.2831853 * rot_s;
        float ca = cos(ang);
        float sa = sin(ang);
        float2x2 r = float2x2(ca, -sa, sa, ca);
        float2 ruv = mul(r, uv) + h;
        float2 rdx = mul(r, ddx_uv);
        float2 rdy = mul(r, ddy_uv);
        float3 at = float3(ruv, layer);
        out_albedo += ws[i] * albedo_array.SampleGrad(albedo_samp, at, rdx, rdy).rgb;
        out_orm += ws[i] * orm_array.SampleGrad(orm_samp, at, rdx, rdy).rgb;
        float3 tn = normal_array.SampleGrad(normal_samp, at, rdx, rdy).xyz * 2.0 - 1.0;
        // Inverse-rotate tangent-space normal XY by transpose(r) so lighting aligns in world space.
        float2 rtn = float2(ca * tn.x + sa * tn.y, -sa * tn.x + ca * tn.y);
        out_tn += ws[i] * float3(rtn, tn.z);
    }
}

// Adds one projection of one layer. axis_u and axis_v are the world directions of growing u and
// shrinking v, and the whiteout blend keeps the geometric slope under the texture's detail.
void project(inout Ground g, int layer, float weight, float2 uv, float2 ddx_uv, float2 ddy_uv,
             float3 geom, float3 axis_u, float3 axis_v, float3 axis_n) {
    if (weight < 0.002) return;
    float3 alb;
    float3 orm_s;
    float3 t;
    if (detail.z > 0.5) {
        sample_hex_layer(layer, uv, ddx_uv, ddy_uv, detail.z, detail.w, alb, orm_s, t);
    } else {
        float3 at = float3(uv, layer);
        alb = albedo_array.SampleGrad(albedo_samp, at, ddx_uv, ddy_uv).rgb;
        orm_s = orm_array.SampleGrad(orm_samp, at, ddx_uv, ddy_uv).rgb;
        t = normal_array.SampleGrad(normal_samp, at, ddx_uv, ddy_uv).xyz * 2.0 - 1.0;
    }
    g.albedo += weight * tints[layer].rgb * alb;
    g.orm += weight * orm_s;
    t.xy *= detail.x;
    t.xy += float2(dot(geom, axis_u), dot(geom, axis_v));
    t.z *= abs(dot(geom, axis_n));
    g.normal += weight * normalize(axis_u * t.x + axis_v * t.y + axis_n * t.z);
}

float4 fs_main(Varyings v) : SV_Target0 {
    float3 dx = ddx(v.world_pos), dy = ddy(v.world_pos);
    float3 geom = normalize(v.world_normal);
    float2 uv_dx = ddx(v.uv), uv_dy = ddy(v.uv);

#ifndef STYLE_SURFACE
    float3 nx = ddx(geom), ny = ddy(geom);
#endif
    // Uploaded splats sum to one, so every covered fragment has a contributing
    // layer. Keep the coverage test *after* the quad derivatives. On Apple GPUs
    // this also keeps depth rejection from changing the texture gradients at
    // partially covered edges between a still and a sequence capture.
    if (!any(v.splat > 0.0)) discard;

    int cliff_layer = int(cliff_params.x + 0.5);
    float slope = 1.0 - saturate(geom.y);
    float cliff = cliff_layer < 4 ? smoothstep(cliff_params.y, cliff_params.z, slope) : 0.0;

    Ground g;
    g.albedo = 0.0;
    g.orm = 0.0;
    g.normal = 0.0;
    float4 splat = max(v.splat, 0.0);
    splat *= (1.0 - cliff) / max(dot(splat, 1.0), 1e-4);
    for (int layer = 0; layer < 4; ++layer) {
        float scale = uv_scales[layer];
        project(g, layer, splat[layer], v.uv * scale, uv_dx * scale, uv_dy * scale,
                geom, float3(1,0,0), float3(0,0,-1), float3(0,1,0));
    }
    if (cliff > 0.0) {
        float3 w = pow(abs(geom), 4.0);
        w *= cliff / (w.x + w.y + w.z);
        float s = cliff_params.w;
        // Each side reads left to right as seen from outside, with the texture upright.
        float sx = geom.x < 0.0 ? -1.0 : 1.0;
        float sz = geom.z < 0.0 ? -1.0 : 1.0;
        project(g, cliff_layer, w.x, float2(-sx * v.world_pos.z, -v.world_pos.y) * s,
                float2(-sx * dx.z, -dx.y) * s, float2(-sx * dy.z, -dy.y) * s,
                geom, float3(0,0,-sx), float3(0,1,0), float3(sx,0,0));
        project(g, cliff_layer, w.z, float2(sz * v.world_pos.x, -v.world_pos.y) * s,
                float2(sz * dx.x, -dx.y) * s, float2(sz * dy.x, -dy.y) * s,
                geom, float3(sz,0,0), float3(0,1,0), float3(0,0,sz));
        project(g, cliff_layer, w.y, v.world_pos.xz * s, dx.xz * s, dy.xz * s,
                geom, float3(1,0,0), float3(0,0,-1), float3(0,1,0));
    }
    float3 n = normalize(g.normal);
    float3 albedo = g.albedo;
    float rough = g.orm.g;
    float metallic = saturate(g.orm.b);

    // Ground just above the waterline stays damp. Ground below it is fully wet.
    float exposed = 1.0;
    if (wet_params.w > 0.5) {
        float wet = 1.0 - smoothstep(0.0, max(wet_params.y, 1e-3), v.world_pos.y - wet_params.x);
        // The receding wave washes away snow and already wets the lower part of the beach.
        exposed = 1.0 - wet;
        albedo *= lerp(1.0, 0.68, wet);
        rough *= lerp(1.0, wet_params.z, wet);
    }

    float perceptual = clamp(rough, 0.045, 1.0);
    float pixel_size = max(length(dx), length(dy));
    float2 cover = 0.0;
    if (any(weather.xyz > 0.0) && exposed > 0.0) {
        // Splat already excludes the cliff. Its three projections share a single layer.
        float4 pores = float4(tints[0].w, tints[1].w, tints[2].w, tints[3].w);
        float porosity = dot(splat, pores) + cliff * pores[min(cliff_layer, 3)];
        cover = surface_weather(v.world_pos, geom, pixel_size, saturate(porosity), exposed, albedo, perceptual, metallic, n);
    }
    art_apply_moss(v.world_pos, geom, metallic, albedo, perceptual);
#ifdef STYLE_SURFACE
    float ao = lerp(1.0, saturate(g.orm.r), saturate(detail.y));
    return illustrate(v,geom,n,dx,dy,albedo,metallic,perceptual,ao,float4(1,0.5,1,0),-1,0,false,false,false);
#else
    float variance = 0.15 * (dot(nx,nx) + dot(ny,ny));
    float alpha_ggx = perceptual * perceptual;
    float roughness = sqrt(sqrt(saturate(alpha_ggx * alpha_ggx + min(2 * variance, 0.18))));

    float3 eye = camera_pos.xyz - v.world_pos;
    float3 view = normalize(eye);
    float nv = saturate(dot(n, view));
    float3 f0 = lerp(float3(0.04, 0.04, 0.04), albedo, metallic);
    // The exposed dielectric reflects 4% head-on, a water film about 2%.
    if (cover.x > 0.0) f0 -= 0.02 * (1.0 - metallic) * cover.x;
    float3 diffuse = albedo * (1.0 - metallic);
    float2 ab = dfg_tex.SampleLevel(dfg_samp, float2(roughness,nv), 0);
    float ess = clamp(ab.x + ab.y, 1e-4, 1);
    float3 compensation = 1 + f0 * (rcp(ess) - 1);
    float3 single = f0 * ab.x + ab.y;
    float3 favg = f0 + (1 - f0) / 21;
    float3 energy = saturate(single / max(1 - (1 - ess)*favg, 1e-4));

    float ao = lerp(1.0, saturate(g.orm.r), saturate(detail.y));
    float3 bent = n;
    if ((flags & 4u) != 0u) {
        float4 sample_ao = ao_tex.SampleLevel(ao_samp, v.sv_pos.xy * inv_screen, 0);
        ao *= lerp(1.0, sample_ao.w, saturate(ao_strength));
        float3 bview = sample_ao.xyz * 2 - 1;
        float3 bw = right_base.xyz*bview.x + up_pcss.xyz*bview.y - forward_falloff.xyz*bview.z;
        bent = normalize(lerp(n, bw, features.y*min(0.85,1-ao)));
    }

    float rotation = screen_rotation(v.sv_pos.xy);
    float sun_shadow = 1.0;
    if ((flags & 2u) != 0u)
        sun_shadow = sunlight_visibility(v.world_pos, geom, dx, dy, rotation);
    if ((flags & 32u) != 0u) sun_shadow *= contact_tex.SampleLevel(contact_samp, v.sv_pos.xy * inv_screen, 0);
    float sun_vis = sun_shadow * compute_micro_shadow(ao, saturate(dot(n, sun_dir_and_intensity.xyz)), 0.75);
    float3 direct = direct_light(n, view, sun_dir_and_intensity.xyz, f0, diffuse, roughness, energy, compensation)
        * sun_color.rgb * sun_dir_and_intensity.w * sun_vis;
    if (cover.y > 0.0)
        direct += snow_light(v.world_pos, n, view, pixel_size, cover.y) * sun_color.rgb * sun_dir_and_intensity.w * sun_shadow;
    if ((flags & 8u) != 0u) {
        for (uint i = 0; i < min(6u, lamp_count); ++i) {
            float3 l;
            float falloff = lamp_falloff(i, v.world_pos, geom, dx, dy, rotation, l);
            float3 reflected_lamp = direct_light(n, view, l, f0, diffuse, roughness, energy, compensation)
                * lamp_color_intensity[i].rgb * lamp_color_intensity[i].w * falloff;
            direct += reflected_lamp * lamp_scale(i, reflected_lamp);
        }
    }

    float3 bounce = features.x > 0 ? ao / max(1 - saturate(diffuse)*(1-ao), 1e-5) : ao.xxx;
    float spec_ao = saturate(pow(max(nv + ao,1e-5),exp2(-16*roughness-1))-1+ao);
    float3 reflected = reflect(-view, n);
    float3 ambient;
    if ((flags & 16u) != 0u) {
        float3 env = overcast_radiance(env_tex.SampleLevel(env_samp, reflected, roughness * max_lod).rgb, weather.w) * ibl_strength;
        float3 diffuse_light = irradiance(bent) * ibl_strength / PI;
        ambient = diffuse_light * eon(diffuse,roughness,nv,0,0,true) * (1-energy) * bounce
                + (env * single + diffuse_light * max(0,energy-single)) * spec_ao;
    } else {
        ambient = hemisphere(bent) * diffuse * bounce
                + lerp(0.25 * metallic, 1.0, cover.x) * hemisphere(reflected) * fresnel(f0, nv) * spec_ao;
    }
    ambient *= art_shadow_multiplier(dot(n, sun_dir_and_intensity.xyz), sun_vis);
    float is_veg = smoothstep(0.04, 0.16, albedo.g - max(albedo.r, albedo.b));
    float3 rgb = direct + ambient
        + art_rim_light(n, view, sun_dir_and_intensity.xyz, ao, sun_vis, 0.0) * 0.55
        + art_foliage_light(n, view, sun_dir_and_intensity.xyz, albedo, is_veg, sun_vis) * 0.45;
    return float4(height_fog(rgb, eye, view, 1.0), 1.0);
#endif
}
