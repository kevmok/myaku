#include "raster_input.hlsli"
#include "style_ids.hlsli"
#include "style_color.hlsli"

Texture2D<float4> scene : register(t0, space2);
Texture2D<float> depths : register(t1, space2);
Texture2D<float> noise : register(t2, space2);
Texture2D<float4> effects : register(t3, space2);
SamplerState effects_sampler : register(s3, space2);
SamplerState color_sampler : register(s0, space2);
SamplerState depth_sampler : register(s1, space2);
SamplerState noise_sampler : register(s2, space2);
cbuffer StyleResolve : register(b0, space3) {
    float4 look;   // mode, manual sRGB, contours, orthographic
    float4 pixel;  // texel size, viewport size
    column_major float4x4 inverse_projection;
    float4 camera_right;   // w = eye.x
    float4 camera_up;      // w = eye.y - water height
    float4 camera_forward; // w = eye.z
    float4 water_bounds;   // min xz, max xz, or zero when disabled
};
#include "style_edges.hlsli"

float3 sample_scene(float2 uv) {
    return to_paper(scene.SampleLevel(color_sampler,uv,0).rgb,look.y);
}

uint bayer_digit(uint2 p) {
    return ((p.x ^ p.y) & 1u) * 2u + (p.y & 1u);
}
float bayer4(uint2 p) {
    return (4.0*bayer_digit(p) + bayer_digit(p>>1) + 0.5) / 16.0;
}

// A fixed angular lattice follows the world as the camera turns. Wrap after
// a whole number of blue-noise tiles at the seam. Ortho rays are all parallel.
float2 dither_cell(float2 uv, float side) {
    if (look.w > 0.5) return floor(uv * pixel.zw);
    float4 p = mul(inverse_projection,float4(uv*float2(2,-2)+float2(-1,1),0.5,1));
    float3 ray = normalize(camera_right.xyz*p.x + camera_up.xyz*p.y - camera_forward.xyz*p.z);
    float2 angles = float2(atan2(ray.x,ray.z),asin(clamp(ray.y,-1.0,1.0)));
    float tiles = max(1.0,round(3.14159265 * pixel.w / (side * max(1e-3,abs(inverse_projection[1][1])))));
    return floor(angles * 0.159154943 * (side*tiles));
}

float stroke(float coordinate, float width) {
    float d = abs(frac(coordinate)-0.5);
    return 1.0-smoothstep(width-0.070,width+0.070,d);
}
float3 etched(float2 p, float luma, float contour) {
    // Compress middle greys toward the paper. Reserve crossing and interleaved
    // marks for the actual shadows, leaving the sunlit planes legible.
    float tone = saturate(1.02 - 1.26*luma);
    float a = dot(p,float2(0.671,0.742));
    float b = dot(p,float2(-0.8192,0.5736));
    // Six cumulative tones. Each new line set keeps the previous marks in place.
    float jitter = 0.44*sin(b*0.12 + 1.4*sin(a*0.06)) + 0.13*cos(b*0.44);
    float u = (a+jitter)/7.5, v = (b-0.7*jitter)/8.5;
    float h = stroke(u,0.064) * smoothstep(0.18,0.48,tone);
    h = max(h,stroke(v,0.060)*smoothstep(0.39,0.64,tone));
    h = max(h,stroke(u+0.5,0.067)*smoothstep(0.53,0.72,tone));
    h = max(h,stroke(v+0.5,0.066)*smoothstep(0.67,0.85,tone));
    h = max(h,stroke((p.x+0.14*p.y)/5.1,0.084)*smoothstep(0.78,0.96,tone));
    float grain = frac(52.9829189 * frac(dot(floor(p),float2(0.06711056,0.00583715))));
    float3 paper = float3(1.0,0.960,0.858) * (1.0 - 0.044*grain);
    float ink = max(contour,lerp(0.81*tone*tone,0.90,h));
    return lerp(paper,float3(0.097,0.090,0.109),saturate(ink));
}

float4 fs_main(MYAKU_RASTER_INPUTS(float2 uv : TEXCOORD0, float4 pos : SV_Position)) : SV_Target0 {
    int mode = int(look.x);
    float3 c = sample_scene(uv);
    float luma = value_of(c);
    float edge = look.z > 0.5 ? roberts(uv,mode) : 0.0;
    // Depth belongs to the opaque surface. Extinguish its lines under opaque
    // effects and let an additive flash wash out the ink without punching a hole.
    if (look.z > 1.5) {
        float4 fx = effects.SampleLevel(effects_sampler,uv,0);
        float peak = max(fx.r,max(fx.g,fx.b));
        edge *= (1.0-saturate(fx.a)) * (1.0-smoothstep(0.018,0.53,peak));
    }
    if (mode == ANIME_CEL) {
        c = chroma(c,1.08);
        float3 ink = float3(0.046,0.033,0.092) + 0.13*c;
        c = lerp(c,ink,0.88*edge);
    } else if (mode == PIXEL_COZY) {
        c = chroma(c,1.15) * float3(1.03,1.015,0.97);
        c = lerp(c,c*float3(0.55,0.48,0.65),0.72*edge);
        c = floor(c*29.0+0.5)/29.0;
    } else if (mode == LIGNE_CLAIRE) {
        c = lerp(float3(0.985,0.945,0.84),chroma(c,1.09),0.92);
        c = lerp(c,float3(0.091,0.061,0.117),edge*0.976);
    } else if (mode == INK_HATCH) {
        c = etched(pos.xy,luma,edge);
    } else if (mode == MONO_BIT) {
        // Flatten large pale or dark planes and preserve local relief before
        // dropping to two colors. The support follows the virtual pixels.
        float2 x = float2(2.5*pixel.x,0), y = float2(0,2.5*pixel.y);
        float surround = value_of(sample_scene(uv+x) + sample_scene(uv-x)
                       + sample_scene(uv+y) + sample_scene(uv-y)) * 0.25;
        float shade = smoothstep(0.15,0.77,luma + 0.6*(luma-surround)) * (1.0-edge);
        uint w,h;
        noise.GetDimensions(w,h);
        float2 at = (dither_cell(uv,float(w))+0.5) / float2(w,h);
        float threshold = (255.0*noise.SampleLevel(noise_sampler,at,0)+0.5)/256.0;
        c = shade >= threshold ? float3(0.956,0.924,0.764) : float3(0.065,0.112,0.132);
    } else if (mode == RETRO_PS1) {
        c = floor(saturate(c)*31.0 + bayer4(uint2(pos.xy))) / 31.0;
    } else if (mode == DIORAMA) {
        // Soft falloff outside the miniature's focal plane, in display-relative units.
        float blur = smoothstep(0.22,0.55,abs(uv.y-0.52));
        float2 d = (1.0 + 0.004*pixel.w)*pixel.xy * blur;
        float3 disc = sample_scene(uv+float2(d.x,0)) + sample_scene(uv-float2(d.x,0))
                    + sample_scene(uv+float2(0,d.y)) + sample_scene(uv-float2(0,d.y));
        c = lerp(c,disc*0.25,0.74*blur);
        c = chroma(c,1.15) * float3(1.075,1.07,1.055) - float3(0.006,0.018,0.006);
    } else if (mode == LOW_POLY) {
        c = chroma(c,0.87);
        c = c * float3(0.96,0.98,1.0) + float3(0.002,0.018,0.038)*(1.0-luma);
    }
    return float4(from_paper(c,look.y),1.0);
}
