// Linear light. Shared by the mesh and splat terrain variants. The incoming normal
// map is restrained here so the macro forms, rather than the pores, drive the ramp.
#include "style_ids.hlsli"

float3 style_safe_unit(float3 v) {
    return v * rsqrt(max(dot(v, v), 1e-16));
}

float style_line(float x, float cut, float softness) {
    return smoothstep(cut - softness, cut + softness, x);
}

// A projected canopy follows the world, including vertical faces. Two octaves of
// interpolated noise and slow differential advection give broad, soft-edged gaps.
float leaf_random(float2 p) {
    float3 v = frac(p.xyx * float3(0.1031, 0.1030, 0.0973));
    v += dot(v, v.yzx + 33.33);
    return frac((v.x + v.y) * v.z);
}

float leaf_noise(float2 p) {
    float2 i = floor(p), f = frac(p);
    f = f * f * (3 - 2*f);
    return lerp(lerp(leaf_random(i), leaf_random(i+float2(1,0)), f.x),
                lerp(leaf_random(i+float2(0,1)), leaf_random(i+1), f.x), f.y);
}

float canopy(float3 p, float3 sun, float time) {
    float3 a = abs(sun.y) < 0.98 ? float3(0,1,0) : float3(1,0,0);
    float3 u = style_safe_unit(cross(a, sun));
    float2 plane = float2(dot(p,u), dot(p,cross(sun,u)));
    float2 drift = time * float2(0.086,0.033);
    float large = leaf_noise(plane * 1.08 + drift);
    float small = leaf_noise(plane * 3.2 - drift * 1.4);
    return 0.74 + 0.26 * smoothstep(0.26, 0.62, 0.68*large + 0.32*small);
}

float3 style_normal(int mode, float3 geom, float3 mapped, float3 dx, float3 dy) {
    if (mode == LOW_POLY) {
        float3 facet = style_safe_unit(cross(dx, dy));
        return dot(facet, geom) < 0 ? -facet : facet;
    }
    return style_safe_unit(lerp(geom, mapped, mode == DIORAMA ? 0.34 : 0.13));
}

// The red face field replaces the diffuse terminator only. Cast shadows, AO and
// occluders still work, and an unpainted material needs no authoring.
float3 style_light(float4 art, float3 pos, float3 n, float3 view, float3 albedo, float metallic,
                   float rough, float ao, float visibility, float3 ambient, float3 reflection,
                   float3 lamps, float4 ilm, float face) {
    int mode = int(art.x);
    float3 sun = sun_dir_and_intensity.xyz;
    float power = max(0, sun_dir_and_intensity.w);
    float3 sunlight = lerp(1, sun_color.rgb, 0.67) * (1.35 * power / (power + 1.35));
    float nl = dot(n, sun);
    float nv = saturate(dot(n, view));
    float nh = saturate(dot(n, style_safe_unit(sun + view)));
    float sky = saturate(0.5 + 0.5*n.y);
    float3 fill = min(ambient, 1.2) * albedo;
    float3 base = max(0, albedo);
    float3 rim = lerp(float3(0.64,0.81,1.0), float3(1.0,0.86,0.56), saturate(nl+0.12));
    float3 rgb;
    if (mode == ANIME_CEL) {
        // One painted shadow shape with a thin warm terminator and a clean sheen.
        float light = face >= 0 ? face : style_line(nl, 0.13 + (ilm.g - 0.5)*1.25, 0.033);
        light *= style_line(visibility, 0.51, 0.18);
        float3 shadow = base * float3(0.40,0.36,0.57) + float3(0.014,0.014,0.036);
        float3 day = base * (float3(0.28,0.26,0.31) + sunlight);
        float3 tint = lerp(shadow, day, light);
        rgb = (tint + 0.12*fill) * lerp(0.46, 1.0, ao);
        rgb += float3(1.0,0.32,0.16) * base * (0.3 * light * (1-light));
        float shine = style_line(nh, lerp(0.987,0.90,rough), 0.006) * (1.0-rough*0.88);
        float edge = style_line(1.0-nv, 0.66, 0.036);
        rgb += light * (sunlight * shine * ilm.r * (0.24 + 0.65*metallic)
                        + edge * rim * (0.24 + 0.16*sky) * ilm.b);
        rgb += metallic * 0.34 * min(reflection, 1.4) * (0.18 + base);
        rgb = lerp(rgb, float3(0.011,0.006,0.022), ilm.a);
    } else if (mode == PIXEL_COZY) {
        float wrap = (nl * 0.5 + 0.5) * (0.44 + 0.56 * visibility);
        float first = style_line(wrap, 0.42, 0.025);
        float second = style_line(wrap, 0.73, 0.025);
        float3 band = float3(0.37,0.32,0.45)
            + sunlight * (first * float3(0.41,0.48,0.41) + second * float3(0.61,0.54,0.40));
        rgb = (base * band + 0.12*fill) * (0.52 + 0.48*ao) + float3(0.016,0.010,0.023);
        rgb += second * step(0.97,nh) * (0.21+0.26*metallic) * (1-rough) * rim;
    } else if (mode == LIGNE_CLAIRE) {
        float light = style_line(nl, 0.12, 0.022) * style_line(visibility, 0.55, 0.12);
        float3 paper = float3(1.00,0.89,0.72);
        float3 cool = base * float3(0.49,0.49,0.77) + float3(0.050,0.053,0.113);
        float3 warm = base * (0.4 + 0.98*sunlight) + paper * 0.076;
        rgb = lerp(cool, warm, light) * (0.84 + 0.16*ao) + 0.05*fill;
    } else if (mode == DIORAMA) {
        // Painted plaster, warm key, mint bounce from above, mauve occlusion.
        float cookie = art.z > 0.5 ? canopy(pos,sun,art.y) : 1.0;
        float wrap = saturate((nl + 0.23) / 1.23);
        float3 pastel = pow(base,0.86) * 0.95 + float3(0.025,0.016,0.022);
        pastel.b += 0.21 * max(0,base.g - max(base.r,base.b));
        float3 bounce = lerp(float3(0.34,0.22,0.32),float3(0.38,0.55,0.61),sky);
        float3 key = sunlight * (0.14 + 1.42*wrap) * cookie * visibility;
        float3 cavity = lerp(float3(0.35,0.28,0.45),1.0,ao*ao);
        rgb = (pastel * (bounce + key) + 0.16*fill) * cavity;
        rgb += pow(nh, 26.0) * (0.055 + 0.10*metallic) * visibility * sunlight;
        rgb += 0.09*rim * pow(1.0-nv,3.0) * sky * ao;
    } else {
        // Cool, restrained facets against a copper sun. Height fog is applied to the
        // combined lighting, so distant lamps and emissive materials recede too.
        float3 cold = lerp(float3(0.047,0.051,0.092),float3(0.093,0.21,0.26),sky);
        float3 key = saturate(nl) * visibility * sunlight * float3(0.95,0.73,0.61);
        rgb = (base * (cold + key) + 0.12*fill) * ao;
        rgb += metallic * min(reflection,1.0) * base * 0.32;
    }
    return max(0,rgb + (0.06 + base) * lamps * 0.32);
}

// Both mesh and terrain have the same world-space varyings, camera, shadow
// cascades, SSAO and lamps. Only their material sampling differs.
float4 illustrate(Varyings v, float3 geom, float3 mapped, float3 dx, float3 dy,
                  float3 base, float metal, float rough, float ao, float4 ilm,
                  float face, float3 emission, bool unlit, bool toon, bool cutout) {
    float3 n = style_normal(int(style_art.x),geom,mapped,dx,dy);
    float3 eye = camera_pos.xyz-v.world_pos;
    float3 view = style_art.w > 0.5 ? -forward_falloff.xyz : style_safe_unit(eye);
    if (unlit) return float4(height_fog(base + emission,eye,view,1),1);
    if ((flags & 4u) != 0u) {
        float cavity = ao_tex.SampleLevel(ao_samp,v.sv_pos.xy * inv_screen,0).w;
        ao *= lerp(1.0,cavity,saturate(ao_strength));
    }
    float rot = screen_rotation(v.sv_pos.xy);
    float visibility = (flags & 2u) != 0u ? sunlight_visibility(v.world_pos,geom,dx,dy,rot) : 1.0;
    if ((flags & 32u) != 0u) visibility *= contact_tex.SampleLevel(contact_samp, v.sv_pos.xy * inv_screen, 0);
    float3 lamps = 0;
    if ((flags & 8u) != 0u) {
        for (uint i = 0; i < min(6u,lamp_count); ++i) {
            float3 l;
            float falloff = lamp_falloff(i,v.world_pos,geom,dx,dy,rot,l);
            lamps += lamp_color_intensity[i].rgb * lamp_color_intensity[i].w
                * falloff * saturate(0.15 + dot(n,l));
        }
    }
    float3 ray = reflect(-view,n);
    float3 ambient = hemisphere(n), reflection = hemisphere(ray);
    if ((flags & 16u) != 0u) {
        ambient = irradiance(n) * ibl_strength / PI;
        reflection = env_tex.SampleLevel(env_samp,ray,rough*max_lod).rgb * ibl_strength;
    }
    float3 rgb = style_light(style_art,v.world_pos,n,view,base,metal,rough,ao,visibility,
                             ambient,reflection,lamps,ilm,face);
    float3 sun_dir = sun_dir_and_intensity.xyz;
    // Keep the preset's palette, face field and outlines. Quantize the key on toon materials.
    if (toon) {
        float key = dot(n, sun_dir) * visibility;
        rgb *= 0.76 + 0.18 * style_line(key, 0.08, 0.025) + 0.14 * style_line(key, 0.62, 0.025);
    }
    rgb *= art_shadow_multiplier(dot(n, sun_dir), visibility);
    rgb += art_rim_light(n, view, sun_dir, ao, visibility, toon ? 1.0 : 0.0);
    float is_veg = cutout ? 1.0 : smoothstep(0.04, 0.16, base.g - max(base.r, base.b));
    rgb += art_foliage_light(n, view, sun_dir, base, is_veg, visibility);
    return float4(height_fog(max(0.0, rgb + emission),eye,view,1),1);
}
