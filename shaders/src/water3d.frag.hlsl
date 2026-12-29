#include "camera_depth.hlsli"
#include "water_waves.hlsli"

// The scene's camera depth is read here, never attached, so there is no feedback loop.
Texture2D<float4> scene_depth : register(t0, space2);
Texture2D<float4> ripple_tex : register(t1, space2);
TextureCube<float4> env_tex : register(t2, space2);
Texture2DArray<float> sun_depth : register(t3, space2);
Texture2D<float> spot_depth : register(t4, space2);
SamplerState scene_depth_samp : register(s0, space2);
SamplerState ripple_samp : register(s1, space2);
SamplerState env_samp : register(s2, space2);
SamplerState sun_samp : register(s3, space2);
SamplerState spot_samp : register(s4, space2);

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
};

#include "pbr_scene.hlsli"

float4 fs_main(float4 sv_pos : SV_Position, float3 world_pos : TEXCOORD0, float2 wave_meta : TEXCOORD1) : SV_Target0 {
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
    WaveOut gw = eval_gerstner(world_pos.xz, depth_wave.w, ripple.z);
    float2 wave_slope = float2(gw.normal.x, gw.normal.z) / max(gw.normal.y, 0.25);
    float2 slope = float2(r1.x, -r1.y) + r2_xy + wave_slope;
    float3 dx = ddx(world_pos), dy = ddy(world_pos);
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
    rgb = lerp(rgb, foam_emissive.rgb * lit, foam);
    alpha = lerp(alpha, 1.0, foam);

    rgb = height_fog(rgb, eye, view, alpha);
    // Fade in over the first centimetres, so the plane never cuts a hard line into the ground.
    float edge = smoothstep(0.0, 0.12, water_depth);
    return float4(rgb, alpha) * edge;
}
