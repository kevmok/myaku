#include "camera_depth.hlsli"
#include "water_waves.hlsli"

// The scene's camera depth is read here, never attached, so there is no feedback loop.
Texture2D<float4> scene_depth : register(t0, space2);
Texture2D<float4> ripple_tex : register(t1, space2);
TextureCube<float4> env_tex : register(t2, space2);
Texture2DArray<float> sun_depth : register(t3, space2);
Texture2D<float> spot_depth : register(t4, space2);
Texture2D<float4> scene_color : register(t5, space2);
SamplerState scene_depth_samp : register(s0, space2);
SamplerState ripple_samp : register(s1, space2);
SamplerState env_samp : register(s2, space2);
SamplerState sun_samp : register(s3, space2);
SamplerState spot_samp : register(s4, space2);
SamplerState scene_color_samp : register(s5, space2);

cbuffer WaterFragUniform : register(b0, space3) {
    // rgb, metres to the deep color.
    float4 shallow_clarity;
    // rgb, metres of foam.
    float4 deep_foam;
    // rgb, emissive factor.
    float4 foam_emissive;
    // (repeats per metre, scroll per second, seconds, specular strength).
    float4 ripple;
    // (projection z scale, z offset, 1 for orthographic, wave amplitude).
    float4 depth_wave;
    column_major float4x4 ssr_view_proj;
    float4 ssr_params;
    float4 ssr_tint_edge;
    float4 ssr_rough_blur;
    float4 wavelet_params;
    uint4 pulse_meta;
    float4 pulse_pos_amp[8];
    float4 pulse_phase_decay[8];
};

#include "pbr_scene.hlsli"

float3 water_ssr(float2 pixel_xy, float3 world_pos, float3 view, float3 n, float water_eye_z, float rough, float3 env) {
    if (ssr_params.x <= 0.0 || depth_wave.z > 0.5 || view.y <= 0.0) return env;

    float3 R = reflect(-view, n);
    R.y = max(R.y, 0.005);
    R = normalize(R);
    float4 c0 = mul(ssr_view_proj, float4(world_pos, 1.0));
    float4 dc = mul(ssr_view_proj, float4(R, 0.0));
    if (c0.w <= 0.15) return env;
    float t_max = max(ssr_params.y, 1.0);
    if (dc.w < 0.0) t_max = min(t_max, (0.15 - c0.w) / dc.w);
    float4 c1 = c0 + dc * t_max;

    // Reciprocal eye depth is affine along the projected screen segment.
    float inv_w0 = 1.0 / c0.w;
    float inv_w1 = 1.0 / c1.w;
    float2 uv0 = c0.xy * inv_w0 * float2(0.5, -0.5) + 0.5;
    float2 uv1 = c1.xy * inv_w1 * float2(0.5, -0.5) + 0.5;
    uint steps = clamp((uint)ssr_params.w, 4u, 32u);
    float jitter = coverage_ign(pixel_xy);
    float prev_s = 0.0;
    bool prev_in_front = true;
    for (uint i = 1u; i <= steps; ++i) {
        float f = saturate((float(i) - 0.5 + 0.5 * jitter) / float(steps));
        float s = f * (0.45 + 0.55 * f);
        float2 q = lerp(uv0, uv1, s);
        if (q.x < 0.002 || q.x > 0.998 || q.y < 0.002 || q.y > 0.998) break;
        float raw_z = scene_depth.SampleLevel(scene_depth_samp, q, 0).r;
        if (camera_empty(raw_z, false)) {
            prev_s = s;
            prev_in_front = true;
            continue;
        }
        float scene_eye = camera_distance(raw_z, depth_wave.xyz);
        float ray_eye = 1.0 / max(lerp(inv_w0, inv_w1, s), 1e-6);
        bool behind = ray_eye >= scene_eye && scene_eye > water_eye_z - 0.12;
        bool crossed = behind && prev_in_front;
        float lo = prev_s;
        prev_s = s;
        prev_in_front = !behind;
        if (!crossed) continue;

        // A coarse step can overshoot thin geometry. Refine the crossing before
        // applying thickness, then keep marching if this was a depth discontinuity.
        float hi = s;
        for (uint j = 0u; j < 6u; ++j) {
            float mid = (lo + hi) * 0.5;
            float mz = scene_depth.SampleLevel(scene_depth_samp, lerp(uv0, uv1, mid), 0).r;
            float m_scene = camera_distance(mz, depth_wave.xyz);
            float m_ray = 1.0 / max(lerp(inv_w0, inv_w1, mid), 1e-6);
            if (!camera_empty(mz, false) && m_scene > water_eye_z - 0.12 && m_ray >= m_scene) hi = mid;
            else lo = mid;
        }
        float2 final_q = lerp(uv0, uv1, hi);
        if (any(final_q < 0.002) || any(final_q > 0.998)) continue;
        float fz = scene_depth.SampleLevel(scene_depth_samp, final_q, 0).r;
        if (camera_empty(fz, false)) continue;
        float f_scene = camera_distance(fz, depth_wave.xyz);
        float f_ray = 1.0 / max(lerp(inv_w0, inv_w1, hi), 1e-6);
        if (f_scene <= water_eye_z - 0.12 || f_ray < f_scene - 0.08
            || f_ray - f_scene > ssr_params.z * (1.0 + 0.06 * f_ray)) continue;

        float2 border = min(final_q, 1.0 - final_q);
        float edge_min = min(border.x, border.y);
        float edge_fade = smoothstep(0.002, max(0.003, ssr_tint_edge.w), edge_min);
        float dist_fade = 1.0 - smoothstep(0.75, 1.0, hi);
        float back_fade = saturate(1.0 - smoothstep(0.55, 0.92, dot(R, view)));
        float blur = ssr_rough_blur.x * max(rough - ssr_rough_blur.y, 0.0);
        float2 offset = inv_screen * (1.0 + ssr_rough_blur.w) * blur;
        float2 q_lo = clamp(final_q - offset, 0.002, 0.998);
        float2 q_hi = clamp(final_q + offset, 0.002, 0.998);
        float3 color = 0.5 * scene_color.SampleLevel(scene_color_samp, final_q, 0).rgb
                     + 0.25 * scene_color.SampleLevel(scene_color_samp, q_hi, 0).rgb
                     + 0.25 * scene_color.SampleLevel(scene_color_samp, q_lo, 0).rgb;
        color = clamp(color, 0.0, ssr_rough_blur.z) * ssr_tint_edge.rgb;
        return lerp(env, color, ssr_params.x * edge_fade * dist_fade * back_fade);
    }
    return env;
}

float4 fs_main(float4 sv_pos : SV_Position, float3 world_pos : TEXCOORD0,
               float2 wave_meta : TEXCOORD1, float2 base_xz : TEXCOORD2) : SV_Target0 {
    float scene_z = scene_depth.SampleLevel(scene_depth_samp, sv_pos.xy * inv_screen, 0).r;
    // Cleared depth means that nothing lies below, not that a floor lies at the far plane. Only the
    // exact value counts, because distant ground comes very close to it.
    bool open_water = camera_empty(scene_z, depth_wave.z > 0.5);
    float scene_eye_z = camera_distance(scene_z, depth_wave.xyz);
    float water_eye_z = camera_distance(sv_pos.z, depth_wave.xyz);
    if (!open_water && scene_eye_z < water_eye_z - 1e-4) discard;

    float3 eye = camera_pos.xyz - world_pos;
    float3 view = depth_wave.z > 0.5 ? -forward_falloff.xyz : normalize(eye);
    // The distance along the ray exaggerates shallow water at grazing angles, so shorelines use
    // the drop from the surface to whatever the ray hits.
    float along = max(scene_eye_z - water_eye_z, 0.0) / max(dot(-view, forward_falloff.xyz), 1e-3);
    float water_depth = open_water ? 1e6 : along * abs(view.y);
    // Refraction bends the path toward the vertical.
    float optical = water_depth / sqrt(1.0 - (1.0 - view.y * view.y) / 1.7769);

    float2 scroll = float2(0.82, 0.57) * (ripple.z * ripple.y);
    float2 cross_scroll = float2(-0.61, 0.79) * (ripple.z * ripple.y * 0.73);
    float2 uv = world_pos.xz * ripple.x;
    float3 r1 = ripple_tex.Sample(ripple_samp, uv + scroll).xyz * 2.0 - 1.0;
    // The second layer is larger and turned, which hides the tiling of the first.
    float2 turned = float2(uv.x * 0.8 - uv.y * 0.6, uv.x * 0.6 + uv.y * 0.8) * 0.61;
    float3 r2 = ripple_tex.Sample(ripple_samp, turned + cross_scroll).xyz * 2.0 - 1.0;
    float2 r2_xy = float2(r2.x * 0.8 - r2.y * 0.6, -(r2.x * 0.6 + r2.y * 0.8));
    WaveOut gw = eval_gerstner(base_xz, depth_wave.w, ripple.z);
    float2 wave_slope = float2(gw.normal.x, gw.normal.z) / max(gw.normal.y, 0.25);
    float2 slope = float2(r1.x, -r1.y) + r2_xy + wave_slope;
    float3 dx = ddx(world_pos), dy = ddy(world_pos);
    float pulse_crest = 0.0;
    if (pulse_meta.x > 0u) {
        PulseOut p = eval_water_pulses(world_pos.xz, ripple.z, pulse_meta, pulse_pos_amp, pulse_phase_decay);
        slope -= p.grad;
        pulse_crest = p.crest;
    }
    slope += eval_breeze_wavelets(world_pos.xz, ripple.z, max(length(dx.xz), length(dy.xz)), wavelet_params);
    if (weather.y > 0.0) slope += rain_slope(world_pos.xz, max(length(dx), length(dy)));
    float3 n = normalize(float3(slope.x, max(r1.z * r2.z, 0.2), slope.y));
    float3 up = float3(0, 1, 0);
    if (view.y < 0.0) {
        n = -n;
        up = -up;
    }

    float3 nx = ddx(n), ny = ddy(n);
    float rough = sqrt(sqrt(saturate(2e-4 + min(0.3 * (dot(nx,nx) + dot(ny,ny)), 0.18))));
    float rotation = screen_rotation(sv_pos.xy);
    float3 sun_dir = sun_dir_and_intensity.xyz;
    float3 sun = sun_color.rgb * sun_dir_and_intensity.w;
    if ((flags & 2u) != 0u)
        sun *= sunlight_visibility(world_pos, up, dx, dy, rotation);

    const float3 f0 = 0.02;
    float3 glitter = direct_light(n, view, sun_dir, f0, 0.0, rough, 0.0, 1.0) * sun;
    float3 lit = sun * saturate(dot(up, sun_dir)) / PI;
    if ((flags & 8u) != 0u) {
        for (uint i = 0; i < min(6u, lamp_count); ++i) {
            float3 l;
            float3 lamp = lamp_color_intensity[i].rgb * lamp_color_intensity[i].w
                * lamp_falloff(i, world_pos, up, dx, dy, rotation, l);
            float3 spec = direct_light(n, view, l, f0, 0.0, rough, 0.0, 1.0) * lamp;
            float3 diffuse = lamp * saturate(dot(up, l)) / PI;
            float scale = lamp_scale(i, spec * ripple.w + diffuse);
            glitter += spec * scale;
            lit += diffuse * scale;
        }
    }
    float3 mirror = reflect(-view, n);
    // A steep ripple would otherwise mirror the ground half of the sky.
    mirror.y = abs(mirror.y);
    float3 env;
    if ((flags & 16u) != 0u) {
        env = overcast_radiance(env_tex.SampleLevel(env_samp, mirror, rough * max_lod).rgb, weather.w) * ibl_strength;
        lit += irradiance(up) * ibl_strength / PI;
    } else {
        env = hemisphere(mirror);
        lit += hemisphere(up);
    }

    env = water_ssr(sv_pos.xy, world_pos, view, n, water_eye_z, rough, env);

    // Per-channel RGB Beer-Lambert spectral absorption (red attenuates ~5x faster than blue).
    float3 sigma_rgb = float3(2.4, 0.85, 0.45) / max(shallow_clarity.w, 0.05);
    float3 trans_rgb = exp(-optical * sigma_rgb);
    float3 body = lerp(deep_foam.rgb, shallow_clarity.rgb, trans_rgb);
    float fresnel_view = f0.x + (1.0 - f0.x) * pow(1.0 - saturate(dot(n, view)), 5.0);
    // Even clear shallows tint the ground a little.
    float alpha_trans = dot(trans_rgb, float3(0.2126, 0.7152, 0.0722));
    float opacity = 1.0 - 0.82 * alpha_trans;

    // Backlit wave-crest subsurface scattering (zero when wave_amplitude == 0).
    float crest_h = depth_wave.w > 1e-5 ? saturate(wave_meta.x / depth_wave.w * 0.5 + 0.5) : 0.0;
    if (pulse_meta.x > 0u) crest_h = max(crest_h, pulse_crest);
    float sss_back = pow(saturate(dot(view, -sun_dir)), 4.0);
    float sss_graz = pow(1.0 - saturate(dot(n, view)), 2.0);
    float3 sss = shallow_clarity.rgb * sun * (sss_back * 0.65 + 0.20) * crest_h * sss_graz;

    // Premultiplied from here on: reflection over the body over the scene.
    float3 rgb = (body * lit + foam_emissive.w * shallow_clarity.rgb) * opacity * (1.0 - fresnel_view)
        + sss * opacity + env * fresnel_view + glitter * ripple.w;
    float alpha = 1.0 - (1.0 - opacity) * (1.0 - fresnel_view);

    // Warped shoreline lace + Jacobian whitecaps on steep Gerstner crests (calm fast-path at amplitude == 0).
    float wobble = depth_wave.w > 1e-5 ? 0.08 * sin(world_pos.x * 2.1 + ripple.z * 1.4) * cos(world_pos.z * 1.8 - ripple.z * 1.1) : 0.0;
    float collar = 1.0 - smoothstep(0.0, max(deep_foam.w, 0.02), max(water_depth + wobble, 0.0));
    float crest = saturate(0.5 + 1.6 * (r1.x + r2.y));
    float shore_foam = deep_foam.w > 0.0 ? smoothstep(0.2, 0.7, collar * lerp(0.55, 1.45, crest)) : 0.0;
    float whitecap = depth_wave.w > 1e-5 ? smoothstep(0.25, 0.75, max(wave_meta.y, gw.foam) * lerp(0.5, 1.3, crest)) * 0.85 : 0.0;
    float foam = max(shore_foam, whitecap);
    if (pulse_meta.x > 0u) foam = max(foam, pulse_crest);
    rgb = lerp(rgb, foam_emissive.rgb * lit, foam);
    alpha = lerp(alpha, 1.0, foam);

    rgb = height_fog(rgb, eye, view, alpha);
    // Fade in over the first centimetres, so the plane never cuts a hard line into the ground.
    float edge = smoothstep(0.0, 0.12, water_depth);
    return float4(rgb, alpha) * edge;
}
