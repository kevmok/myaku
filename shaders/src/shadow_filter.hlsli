cbuffer CascadeUniform : register(b2, space3) {
    column_major float4x4 cascade_vp[4];
    float4 splits;
    float4 world_texel;
    float4 forward_falloff;
    float4 right_base;
    float4 up_pcss;
    float4 features;
};

float2 vogel(int i, float rotation) {
    float a = i * 2.39996323 + rotation;
    return sqrt((i + 0.5) / 16.0) * float2(cos(a), sin(a));
}

float fetch_depth(int layer, float2 uv) {
    if (layer < 0) return spot_depth.SampleLevel(spot_samp, uv, 0);
    return sun_depth.SampleLevel(sun_samp, float3(uv, layer), 0);
}

// Project world derivatives through the selected matrix. They are taken
// before cascade selection so quads spanning two layers still have valid slopes.
float shadow_filter(int layer, float4x4 vp, float3 pos, float3 normal, float3 l,
                    float3 dx, float3 dy, float rotation) {
    float texel = layer < 0 ? shadow_texel_bias.z : shadow_texel_bias.x;
    float scale = world_texel[max(0,layer)];
    if (layer < 0) {
        float cosine = max(lamp_dir_outer[shadow_lamp].w, 0.001);
        float distance = mul(vp, float4(pos,1)).w;
        scale = max(0,distance)*texel*2*sqrt(saturate(1-cosine*cosine))/cosine;
    }
    float slope = sqrt(saturate(1.0 - dot(normal,l)*dot(normal,l)));
    float4 clip = mul(vp, float4(pos + normal * (scale * 0.8 * slope), 1));
    if (clip.w <= 0) return 1;
    float3 ndc = clip.xyz / clip.w;
    float2 uv = ndc.xy * float2(0.5,-0.5) + 0.5;
    if (any(uv < 0) || any(uv > 1) || ndc.z < 0 || ndc.z > 1) return 1;
    float4 a = mul(vp, float4(dx,0)), b = mul(vp, float4(dy,0));
    float3 du = (a.xyz - ndc * a.w) * float3(0.5,-0.5,1);
    float3 dv = (b.xyz - ndc * b.w) * float3(0.5,-0.5,1);
    float det = du.x * dv.y - du.y * dv.x;
    float2 grad = abs(det) < 1e-12 ? 0 : clamp(float2(du.z*dv.y-du.y*dv.z, du.x*dv.z-du.z*dv.x)/det, -4, 4);
    float z = ndc.z - (layer < 0 ? shadow_texel_bias.w : shadow_texel_bias.y) - dot(abs(grad), 0.55 * texel.xx);
    float radius = 1.7;
    if (up_pcss.w > 0 && layer <= 0) {
        float sum = 0, count = 0;
        for (int i = 0; i < 16; ++i) {
            float2 d = vogel(i, rotation) * (6 * texel);
            float blocker = fetch_depth(layer, uv + d);
            if (blocker < z + dot(grad,d)) {
                // Perspective depth is affine in 1/d. Undo it for the blocker mean.
                sum += layer < 0 ? 0.15 / max(1e-6, 1 - blocker * (1 - 0.15/max(0.15,lamp_pos_radius[min(5u,shadow_lamp)].w))) : blocker;
                count++;
            }
        }
        if (count > 0) {
            float mean = sum / count;
            float gap = layer < 0 ? (clip.w - mean) / max(mean, 0.15) : (ndc.z - mean) * (48 + scale / texel);
            radius = clamp(0.8 + gap * 5, 0.8, 8);
        }
    }
    float lit = 0;
    for (int j = 0; j < 16; ++j) {
        float2 d = vogel(j, rotation) * (texel * radius);
        lit += step(z + dot(grad,d), fetch_depth(layer, uv + d));
    }
    return lit / 16;
}

float sunlight_visibility(float3 pos, float3 n, float3 dx, float3 dy, float rotation) {
    float depth = dot(pos - camera_pos.xyz, forward_falloff.xyz);
    if (depth >= splits.w) return 1;
    int c = depth > splits.z ? 3 : depth > splits.y ? 2 : depth > splits.x ? 1 : 0;
    float3 l = sun_dir_and_intensity.xyz;
    float v = shadow_filter(c, cascade_vp[c], pos, n, l, dx, dy, rotation);
    float blend = smoothstep(splits[c]*0.9, splits[c], depth);
    if (blend > 0) {
        float next = 1;
        if (c < 3) next = shadow_filter(c+1, cascade_vp[c+1], pos, n, l, dx, dy, rotation);
        v = lerp(v, next, blend);
    }
    return v;
}
