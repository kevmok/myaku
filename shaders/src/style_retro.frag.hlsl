#include "raster_input.hlsli"
#include "pbr_material.hlsli"

Texture2D<float4> albedo_tex : register(t0, space2);
SamplerState albedo_samp : register(s0, space2);

float2 transformed_uv(float2 uv) {
    float2 p = uv * uv_transform.zw;
    return uv_transform.xy + p * uv_rot.x + float2(p.y,-p.x)*uv_rot.y;
}

// Sample texel centres in level zero. Retain each texture's authored repeat/clamp modes.
float4 retro_base(float2 uv) {
    uint w,h;
    albedo_tex.GetDimensions(w,h);
    float2 size = float2(w,h);
    return albedo_tex.SampleLevel(albedo_samp,(floor(uv*size)+0.5)/size,0) * base_color_factor;
}

#ifdef RETRO_DEPTH
#include "coverage.hlsli"
void fs_main(MYAKU_RASTER_INPUTS(noperspective float2 uv : TEXCOORD0, float4 pos : SV_Position)) {
    float alpha = retro_base(transformed_uv(uv)).a;
    clip_coverage(pos.xy, alpha, base_color_factor.a, alpha_mode == 1 ? alpha_cutoff : 0.0, uv_rot.zw);
}
#else
struct RetroVaryings {
    float4 sv_pos : SV_Position;
    noperspective float2 uv : TEXCOORD0;
    float3 world_pos : TEXCOORD1;
    float3 world_normal : TEXCOORD2;
    noperspective float4 gouraud : TEXCOORD3;
};
Texture2D<float4> emissive_tex : register(t1, space2);
Texture2DArray<float> sun_depth : register(t2, space2);
Texture2D<float> spot_depth : register(t3, space2);
Texture2D<float4> ao_tex : register(t4, space2);
SamplerState emissive_samp : register(s1, space2);
SamplerState sun_samp : register(s2, space2);
SamplerState spot_samp : register(s3, space2);
SamplerState ao_samp : register(s4, space2);
Texture2D<float> contact_tex : register(t5, space2);
SamplerState contact_samp : register(s5, space2);
#include "pbr_scene.hlsli"

float4 fs_main(RetroVaryings v) : SV_Target0 {
    float2 uv = transformed_uv(v.uv);
    float4 base = retro_base(uv);
    float3 dx = ddx(v.world_pos), dy = ddy(v.world_pos);
    clip_coverage(v.sv_pos.xy, base.a, base_color_factor.a, alpha_mode == 1 ? alpha_cutoff : 0.0, uv_rot.zw);
    float3 n = normalize(v.world_normal);
    if (any(weather.xyz > 0.0) && alpha_mode != 2 && (shading_mode == 1 || shading_mode == 3) && ext_pbr.w <= 0.0) {
        float rough = roughness_factor, metal = metallic_factor;
        float3 geom = n;
        surface_weather(v.world_pos,geom,max(length(dx),length(dy)),porosity,1.0,base.rgb,rough,metal,n);
    }
    bool toon = shading_mode == 3;
    bool lit = shading_mode == 1 || toon;
    if (lit && alpha_mode == 0 && ext_pbr.w <= 0.0) {
        float rough = roughness_factor;
        art_apply_moss(v.world_pos,n,metallic_factor,base.rgb,rough);
    }
    float rotation = screen_rotation(v.sv_pos.xy);
    float vis = (flags & 2u) != 0u ? sunlight_visibility(v.world_pos,n,dx,dy,rotation) : 1;
    if ((flags & 32u) != 0u) vis *= contact_tex.SampleLevel(contact_samp, v.sv_pos.xy * inv_screen, 0);
    float ao = 1.0;
    if ((flags & 4u) != 0u)
        ao = lerp(1.0,ao_tex.SampleLevel(ao_samp,v.sv_pos.xy*inv_screen,0).w,saturate(ao_strength));
    float3 hemi = (flags & 16u) != 0u ? irradiance(n)*ibl_strength/PI : hemisphere(n);
    // Band the interpolated Gouraud key so the retro preset keeps its vertex lighting.
    float key = v.gouraud.w;
    if (toon) key = 0.52*smoothstep(0.06,0.14,key) + 0.48*smoothstep(0.52,0.60,key);
    float3 light = (0.10 + 0.48*hemi)*ao*art_shadow_multiplier(dot(n,sun_dir_and_intensity.xyz),vis)
                 + sun_color.rgb * (0.36*sun_dir_and_intensity.w*vis*key);
    if ((flags & 8u) != 0u) {
        for (uint i = 0; i < min(6u,lamp_count); ++i) {
            float3 l;
            float falloff = lamp_falloff(i,v.world_pos,n,dx,dy,rotation,l);
            light += lamp_color_intensity[i].rgb * lamp_color_intensity[i].w * falloff * saturate(dot(n,l)) / PI;
        }
    }
    float3 rgb = base.rgb * v.gouraud.rgb * (shading_mode == 0 ? 1.0 : light);
    rgb += emissive_tex.SampleLevel(emissive_samp,uv,0).rgb * emissive_factor_strength.rgb * emissive_factor_strength.w;
    float alpha = alpha_mode == 2 || shading_mode == 2 ? saturate(base.a) : 1.0;
    alpha *= 1.0-saturate(ext_pbr.w)*(1.0-saturate(metallic_factor));
    float3 eye = camera_pos.xyz - v.world_pos;
    float3 view = eye * rsqrt(max(dot(eye,eye),1e-8));
    if (lit) {
        float leaves = alpha_mode == 1 ? 1.0 : smoothstep(0.04,0.16,base.g - max(base.r,base.b));
        rgb += art_rim_light(n,view,sun_dir_and_intensity.xyz,ao,vis,toon ? 1.0 : 0.0);
        rgb += art_foliage_light(n,view,sun_dir_and_intensity.xyz,base.rgb,leaves,vis);
    }
    return float4(height_fog(rgb,eye,view,1.0),alpha);
}
#endif
