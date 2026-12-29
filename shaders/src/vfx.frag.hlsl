// Feature bits are uniform over a draw. All colors are linear until the scene post pass.
#include "camera_depth.hlsli"
Texture2D<float4> scene_depth : register(t0, space2);
SamplerState depth_samp : register(s0, space2);
Texture2D<float4> base_tex : register(t1, space2);
SamplerState base_samp : register(s1, space2);
Texture2D<float4> gradient_lut : register(t2, space2);
SamplerState gradient_samp : register(s2, space2);
Texture2D<float4> motion_tex : register(t3, space2);
SamplerState motion_samp : register(s3, space2);
Texture2D<float4> refract_tex : register(t4, space2);
SamplerState refract_samp : register(s4, space2);

cbuffer VfxFragUniform : register(b0, space3) {
    uint4 flags;          // features, columns | rim power << 16, rows | rim strength << 16, peak radiance as float bits (0 disables)
    float4 projection;    // projection matrix z.z, w.z, z.w, w.w
    float4 screen_fade;   // 1 / screen size, fade distance, contrast
    float4 look;          // emission, additive, opacity, fractional frame
    float4 erode;         // threshold, width, distortion strength, noise scale
    float4 burn;          // HDR rim rgb, posterization levels
    float4 polar;         // inner, outer, start and sweep in radians
    float4 uv_transform;  // scale.xy, offset.xy
    float4 animation;     // noise pan.xy, polar softness, maximum flow in base texels
    float4 mask_opts;     // baked ramp peak, vertical falloff, eye-space depth bias, root fade
};

static const uint ERODE = 1, GRADIENT = 2, POLAR = 4, DISTORT = 8, SCROLL = 16;
static const uint SOFT = 32, POSTERIZE = 64, FLIPBOOK = 128, MOTION = 256;
static const uint NOISE = 512, RIBBON = 1024, GLOW = 2048, SPARK = 4096, IGNORE_DEPTH = 8192;
static const uint GRADIENT_BY_RGB = 16384, REFRACT = 32768;
static const uint FRESNEL_RIM = 65536;
bool enabled(uint bit) { return (flags.x & bit) != 0; }

float hash21(float2 p) {
    float3 h = frac(p.xyx * float3(0.1031, 0.1030, 0.0973));
    h += dot(h, h.yzx + 33.33);
    return frac((h.x + h.y) * h.z);
}

float noise2(float2 p) {
    float2 i = floor(p), f = frac(p);
    f = f * f * (3.0 - 2.0 * f);
    return lerp(lerp(hash21(i), hash21(i + float2(1, 0)), f.x),
                lerp(hash21(i + float2(0, 1)), hash21(i + 1), f.x), f.y);
}

float depth_mask(float4 pos) {
    float z = scene_depth.SampleLevel(depth_samp, pos.xy * screen_fade.xy, 0).r;
    float3 cam_proj = float3(projection.x, projection.y, projection.z == 0.0 ? 1.0 : 0.0);
    bool forward_depth = cam_proj.z > 0.5 || cam_proj.x < 0.0;
    float gap = camera_empty(z, forward_depth)
        ? max(screen_fade.z, 1.0)
        : camera_distance(z, cam_proj) - camera_distance(pos.z, cam_proj) + mask_opts.z;
    if (!enabled(SOFT) || screen_fade.z <= 0.0) return step(0.0, gap);
    float x = saturate(gap / screen_fade.z);
    float y = 0.5 * pow(saturate(2.0 * min(x, 1.0 - x)), max(screen_fade.w, 1.0));
    return x < 0.5 ? y : 1.0 - y;
}

float polar_mask(float2 p) {
    float r = length(p);
    float w = max(max(fwidth(r), animation.z), 1e-5);
    float mask = 1.0 - smoothstep(polar.y - w, polar.y, r);
    if (polar.x > 0.0) mask *= smoothstep(polar.x, polar.x + w, r);
    // Wrap relative to the start, so a sector spanning the atan2 seam remains contiguous.
    const float tau = 6.28318530718;
    if (polar.w < tau - 1e-5) {
        float a = r > 1e-6 ? atan2(p.y, p.x) : 0.0;
        float angle = frac((a - polar.z) / tau) * tau;
        float edge = max(1e-5, min(0.5 * polar.w, w / max(r, 1e-3)));
        mask *= smoothstep(0.0, edge, angle) * (1.0 - smoothstep(polar.w - edge, polar.w, angle));
    }
    return mask;
}

// Clamp within each cell, including the half-texel filter footprint. A smaller, linear,
// uncompressed two-channel motion atlas can use the same grid as the color texture.
float2 cell_uv(float2 uv, uint frame, uint2 grid, float2 size) {
    float2 inset = min(0.5, 0.5 * float2(grid) / size);
    float2 cell = float2(frame % grid.x, frame / grid.x);
    return (cell + clamp(uv, inset, 1.0 - inset)) / float2(grid);
}

float4 flipbook(float2 uv) {
    uint2 grid = clamp(flags.yz & 0xFFFFu, uint2(1, 1), uint2(4096, 4096));
    uint last = grid.x * grid.y - 1;
    float f = clamp(look.w, 0.0, float(last));
    uint current = uint(f);
    float phase = frac(f);
    uint width, height;
    base_tex.GetDimensions(width, height);
    float2 size = float2(width, height);
    float2 flow = 0.0;
    if (enabled(MOTION)) {
        uint mw, mh;
        motion_tex.GetDimensions(mw, mh);
        float2 mv_uv = cell_uv(uv, current, grid, float2(mw, mh));
        float2 mv = motion_tex.SampleLevel(motion_samp, mv_uv, 0).rg * 2.0 - 1.0;
        flow = mv * animation.w * float2(grid) / size;
    }
    float2 a = cell_uv(uv - phase * flow, current, grid, size);
    float2 b = cell_uv(uv + (1.0 - phase) * flow, min(current + 1, last), grid, size);
    return lerp(base_tex.SampleLevel(base_samp, a, 0), base_tex.SampleLevel(base_samp, b, 0), phase);
}

float3 unit_or(float3 v, float3 fallback) {
    float d = dot(v, v);
    return d > 1e-12 ? v * rsqrt(d) : fallback;
}

float4 fs_main(float4 pos : SV_Position, float2 raw : TEXCOORD0, float4 color : TEXCOORD1,
               float3 world_normal : TEXCOORD2, float3 world_pos : TEXCOORD3,
               float3 view_dir : TEXCOORD4) : SV_Target0 {
    float2 uv = raw * uv_transform.xy + uv_transform.zw;
    float2 p = raw * 2.0 - 1.0;
    float alpha = saturate(color.a * look.z);
    if (mask_opts.y > 0.0) alpha *= pow(saturate(1.0 - raw.y), mask_opts.y);
    if (mask_opts.w > 0.0) alpha *= smoothstep(0.0, mask_opts.w, raw.y);
    if (!enabled(IGNORE_DEPTH)) alpha *= depth_mask(pos);
    if (enabled(RIBBON)) alpha *= 1.0 - smoothstep(0.0, 1.0, abs(p.x));
    if (enabled(GLOW)) alpha *= exp(-4.0 * dot(p, p)) * (1.0 - smoothstep(0.8, 1.0, length(p)));
    if (enabled(SPARK)) alpha *= 1.0 - smoothstep(0.0, 1.0, abs(p.x) + abs(p.y));
    if (enabled(DISTORT)) {
        float2 q = uv * erode.w + animation.xy;
        uv += (float2(noise2(q), noise2(q + 19.41)) - 0.5) * erode.z;
    }
    if (enabled(POLAR)) alpha *= polar_mask(uv * 2.0 - 1.0);
    if (enabled(SCROLL)) {
        alpha *= smoothstep(0.0, 0.08, uv.x) * (1.0 - smoothstep(0.92, 1.0, uv.x));
        uv.x = saturate(uv.x);
    }
    float4 texel;
    if (enabled(FLIPBOOK)) texel = flipbook(uv);
    else texel = base_tex.SampleLevel(base_samp, uv, 0);
    float noise_mul = 1.0;
    if (enabled(NOISE)) {
        float2 q = uv * erode.w + animation.xy;
        noise_mul = noise2(q) * 0.7 + noise2(q * 2.13 + 7.3) * 0.3;
    }
    // Erosion, the burn rim and the gradient share one noisy, optionally stepped mask.
    bool by_rgb = enabled(GRADIENT_BY_RGB);
    float intensity = (by_rgb ? max(texel.r, max(texel.g, texel.b)) : texel.a) * noise_mul;
    if (enabled(POSTERIZE)) {
        float levels = max(2.0, floor(burn.w)) - 1.0;
        intensity = round(intensity * levels) / levels;
    }
    float3 rgb = color.rgb * texel.rgb;
    bool baked = mask_opts.x > 0.0 && (by_rgb || enabled(GRADIENT));
    if (by_rgb || enabled(GRADIENT)) {
        float4 ramp = gradient_lut.SampleLevel(gradient_samp, float2(saturate(intensity), 0.5), 0);
        // Baked alpha masks address the ramp, including opaque stops at zero.
        if (baked) {
            rgb = color.rgb * (ramp.rgb * ramp.rgb) * mask_opts.x;
            alpha *= by_rgb ? texel.a * ramp.a : ramp.a;
        } else if (by_rgb) {
            rgb = color.rgb * ramp.rgb;
            alpha *= texel.a * ramp.a;
        } else {
            rgb *= ramp.rgb;
        }
    }
    if (enabled(ERODE)) {
        // Both edges translate with the threshold. The burn band retains width w throughout
        // the dissolve, and posterized intensity drives stepped dissolves when enabled.
        float w = max(erode.y, 1e-5), t = erode.x;
        float keep = smoothstep(t, t + w, intensity);
        float rim = 1.0 - smoothstep(t + w, t + 2.0 * w, intensity);
        alpha *= keep;
        rgb += rim * burn.rgb;
    } else if (!by_rgb && !baked) {
        alpha *= intensity;
    }
    rgb *= look.x;
    float additive = saturate(look.y);
    if (enabled(REFRACT)) {
        uint rw, rh;
        refract_tex.GetDimensions(rw, rh);
        float2 half_texel = 0.5 / max(float2(rw, rh), float2(1.0, 1.0));
        float2 screen_uv = pos.xy * screen_fade.xy;
        float2 q = uv * erode.w + animation.xy;
        float2 n_off = (float2(noise2(q), noise2(q + 19.41)) - 0.5) * 2.0;
        float2 offset = n_off * erode.z * alpha;
        float2 refr_uv = clamp(screen_uv + offset, half_texel, 1.0 - half_texel);
        float3 bg = refract_tex.SampleLevel(refract_samp, refr_uv, 0).rgb;
        float3 tint = lerp(float3(1.0, 1.0, 1.0), color.rgb, saturate(look.z));
        // Keep some lit water color even when the refracted scene is black.
        rgb = enabled(FRESNEL_RIM) ? lerp(bg * tint, rgb, 0.35) : bg * tint;
        additive = 0.0;
    }
    if (enabled(FRESNEL_RIM)) {
        float f_power = float(flags.y >> 16) / 16.0;
        float f_strength = float(flags.z >> 16) / 100.0;
        float3 V = unit_or(view_dir, float3(0, 0, 1));
        float3 face = cross(ddx(world_pos), ddy(world_pos));
        float3 N = unit_or(world_normal, unit_or(face, V));
        float ndotv = abs(dot(N, V));
        float fres = pow(saturate(1.0 - ndotv), f_power);
        float rim_band = smoothstep(0.32, 0.72, fres) * f_strength;
        float3 deep_edge = rgb * float3(0.06, 0.16, 0.34);
        rgb = lerp(rgb, deep_edge, saturate(rim_band * 0.88));
        alpha = saturate(alpha + rim_band * 0.45 * alpha);
        float3 L = normalize(float3(0.42, 0.82, 0.38));
        float3 H = unit_or(L + V, float3(0, 0, 0));
        float spec = smoothstep(0.84, 0.94, abs(dot(N, H))) * f_strength * 0.95;
        rgb += float3(0.85, 0.96, 1.0) * spec * (1.0 - rim_band * 0.5);
    }
    // Limit the composed linear signal, preserving hue and premultiplied coverage.
    if (flags.w != 0) {
        float cap = asfloat(flags.w);
        rgb *= cap / max(cap, max(rgb.r, max(rgb.g, rgb.b)));
        alpha = saturate(alpha);
    }
    return float4(rgb * alpha, alpha * (1.0 - additive));
}
