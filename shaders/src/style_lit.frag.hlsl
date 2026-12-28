// Artistic opaque and alpha-masked surfaces. Glass still uses the PBR transmission pass.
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
Texture2D<float4> ao_tex : register(t7, space2);
Texture2D<float4> illumination_tex : register(t8, space2);
Texture2D<float4> face_sdf : register(t9, space2);
SamplerState albedo_samp : register(s0, space2);
SamplerState normal_samp : register(s1, space2);
SamplerState orm_samp : register(s2, space2);
SamplerState emissive_samp : register(s3, space2);
SamplerState sun_samp : register(s4, space2);
SamplerState spot_samp : register(s5, space2);
SamplerState env_samp : register(s6, space2);
SamplerState ao_samp : register(s7, space2);
SamplerState illumination_samp : register(s8, space2);
SamplerState face_samp : register(s9, space2);

Texture2D<float> contact_tex : register(t10, space2);
SamplerState contact_samp : register(s10, space2);

#define STYLE_SURFACE
#include "pbr_material.hlsli"
#include "pbr_scene.hlsli"
#include "style_lighting.hlsli"

float4 fs_main(Varyings v, bool front : SV_IsFrontFace) : SV_Target0 {
    float2 uv = material_uv(v.uv, uv_transform, uv_rot.xy);
    float4 base = albedo_tex.Sample(albedo_samp,uv) * base_color_factor * v.tint;
    float3 dx = ddx(v.world_pos), dy = ddy(v.world_pos);
    float3 orm = orm_tex.Sample(orm_samp,uv).rgb;
    float3 tn = normal_tex.Sample(normal_samp,uv).xyz * 2.0 - 1.0;
    float3 emission = emissive_tex.Sample(emissive_samp,uv).rgb
        * emissive_factor_strength.rgb * emissive_factor_strength.w;
    float4 ilm = float4(1,0.5,1,0);
    if (style_face.w > 0.5) ilm = illumination_tex.Sample(illumination_samp,uv);
    float face = -1.0;
    if (style_face.x >= 0.0) {
        float2 field_uv = float2(style_face.y > 0.5 ? 1-uv.x : uv.x, uv.y);
        float sdf = face_sdf.Sample(face_samp,field_uv).r;
        face = style_line(sdf,style_face.x,max(0.5*fwidth(sdf),style_face.z));
    }
    clip_coverage(v.sv_pos.xy, base.a, base_color_factor.a, alpha_mode == 1 ? alpha_cutoff : 0.0, uv_rot.zw);
    float3 geom = style_safe_unit(v.world_normal);
    float3 t = style_safe_unit(v.world_tangent.xyz - geom*dot(geom,v.world_tangent.xyz));
    float3 b = cross(geom,t) * v.world_tangent.w;
    float3 mapped = style_safe_unit((t * tn.x + b * tn.y) * normal_scale + geom * tn.z);
    if (!front) { geom = -geom; mapped = -mapped; }
    float metal = saturate(orm.b * metallic_factor);
    float rough = clamp(orm.g * roughness_factor,0.045,1.0);
    float ao = lerp(1.0,orm.r,saturate(occlusion_strength));
    if (any(weather.xyz > 0.0) && shading_mode != 0 && ext_pbr.w <= 0.0)
        surface_weather(v.world_pos,geom,max(length(dx),length(dy)),porosity,1.0,base.rgb,rough,metal,mapped);
    if (alpha_mode == 0 && shading_mode != 0 && ext_pbr.w <= 0.0)
        art_apply_moss(v.world_pos, geom, metal, base.rgb, rough);
    return illustrate(v,geom,mapped,dx,dy,base.rgb,metal,rough,ao,ilm,face,emission,shading_mode == 0,shading_mode == 3,alpha_mode == 1);
}
