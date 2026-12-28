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
    float porosity;
    // (clearcoat, clearcoat roughness, index of refraction, transmission).
    float4 ext_pbr;
#ifdef STYLE_SURFACE
    float4 style_art;  // preset, time, canopy, orthographic
    float4 style_face; // threshold (-1 disables), mirror U, softness, has ILM
#endif
};
