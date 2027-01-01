#include "raster_input.hlsli"
#include "camera_depth.hlsli"
#include "style_color.hlsli"
Texture2D<float4> image : register(t0, space2);
SamplerState image_sampler : register(s0, space2);
Texture2D<float> depths : register(t1, space2);
SamplerState nearest_sampler : register(s1, space2);
cbuffer MorphUniform : register(b0, space3) {
    float4 options; // AA, outlines, manual sRGB, reserved
    float4 pixel; // xy texel size, z near, w orthographic
    column_major float4x4 inverse_projection;
};
float3 sample_rgb(float2 uv) {
    return image.SampleLevel(image_sampler,uv,0).rgb;
}
float luma(float2 uv) {
    float v = value_of(sample_rgb(uv));
    return options.z > 0.5 ? v : sqrt(max(0.0, v));
}
float3 position(float2 uv, float z) {
    float4 p = mul(inverse_projection, float4(camera_ndc(uv), z, 1));
    return p.xyz / p.w;
}
float3 neighbour(float2 uv, float center_z) {
    float z = depths.SampleLevel(nearest_sampler, uv, 0);
    // Extend the receiver across a missing normal tap. Never divide by the
    // zero homogeneous w of a perspective sky sample.
    return position(uv, camera_empty(z, pixel.w > 0.5) ? center_z : z);
}
float4 geometry(float2 uv, out bool covered) {
    // Unproject at the same pixel centre as the clamped depth sample.
    // Reverse the last row/column differences to retain a valid normal.
    uv = clamp(uv, 0.5*pixel.xy, 1-0.5*pixel.xy);
    float z = depths.SampleLevel(nearest_sampler, uv, 0);
    covered = !camera_empty(z, pixel.w > 0.5);
    if (!covered) return 0;
    float2 stepUV = pixel.xy * sign(1-pixel.xy-uv);
    float3 p = position(uv, z);
    float3 n = cross(neighbour(uv+float2(stepUV.x,0), z)-p, neighbour(uv+float2(0,stepUV.y), z)-p)
             * sign(stepUV.x*stepUV.y);
    return float4(n*rsqrt(max(dot(n,n),1e-18)), log2(max(-p.z,1e-5)));
}
float sobel(float2 uv) {
    float4 gx = 0, gy = 0;
    float facing = 1;
    int surfaces = 0;
    for (int y=-1; y<=1; ++y)
        for (int x=-1; x<=1; ++x) {
            bool covered;
            float4 g = geometry(uv+float2(x,y)*pixel.xy, covered);
            if (!covered) continue;
            ++surfaces;
            if (x == 0 && y == 0)
                facing = pixel.w > 0.5 ? abs(g.z) : abs(dot(g.xyz, sky_direction(uv, inverse_projection, false)));
            gx += g*x*(2-abs(y));
            gy += g*y*(2-abs(x));
        }
    // A change of coverage is a silhouette at any depth. An all-sky kernel
    // has neither a surface normal nor a distance edge.
    if (surfaces != 9) return surfaces == 0 ? 0.0 : 1.0;
    float4 e = sqrt(gx*gx+gy*gy);
    return max(smoothstep(0.35,1.1,e.w*max(0.04,facing)),smoothstep(2,4,length(e.xyz)));
}
// Work on the untouched image along the dominant edge normal. Blending
// adjacent runs on both axes rounds a corner twice and creates false teeth.
float3 reconstruct(float2 uv, float3 rgb) {
    float2 x = float2(pixel.x,0.0);
    float2 y = float2(0.0,pixel.y);
    float c = luma(uv);
    float l = luma(uv-x), r = luma(uv+x);
    float t = luma(uv-y), b = luma(uv+y);
    float2 grad = max(abs(float2(l,t)-c), abs(float2(r,b)-c));
    float sharp = max(grad.x,grad.y);
    if (sharp < max(0.052,0.12*c)) return rgb;

    // The 3x3 footprint distinguishes a one-pixel stair from the longer
    // section it joins. Measure variation across each of the three rows.
    float tl = luma(uv-x-y), tr = luma(uv+x-y);
    float bl = luma(uv-x+y), br = luma(uv+x+y);
    float hx = 2*abs(l+r-2*c) + abs(tl+tr-2*t) + abs(bl+br-2*b);
    float hy = 2*abs(t+b-2*c) + abs(tl+bl-2*l) + abs(tr+br-2*r);
    bool across_x = hx >= hy;
    float2 across = across_x ? x : y;
    float2 along = across_x ? y : x;
    float2 pair = across_x ? float2(l,r) : float2(t,b);
    bool before = abs(pair.x-c) > abs(pair.y-c);
    if (before) across = -across;
    float jump = (before ? pair.x : pair.y)-c;
    if (abs(jump) < 0.6*sharp) return rgb;

    // Follow the two pixels either side of this boundary to its turns.
    // Whichever side changes at the closest turn supplies the fractional
    // coverage. The pixel on the opposite side of this stair stays solid.
    float2 span = 0, turn = 0;
    [unroll] for (int side=0; side<2; ++side) {
        [loop] for (int k=1; k<=9; ++k) {
            float2 p = uv+along*((2*side-1)*k);
            float a = luma(p), z = luma(p+across);
            if ((z-a)/jump < 0.5) {
                turn[side] = (a+z-2*c)/jump-1;
                break;
            }
            span[side]++;
        }
    }
    float shorter = min(span.x,span.y);
    float run = 1+span.x+span.y;
    float w = 0.5 - (shorter+0.5)/run;
    if (run == 1) {
        // A single diagonal stair. Corners keep a smaller fraction.
        w = turn.x*turn.y < 0.0 ? 0.15 : 0.065;
    } else {
        float change = span.x < span.y ? turn.x : turn.y;
        w *= smoothstep(0.0,0.78,change);
        if (turn.x*turn.y > 0.0) w *= 0.58;
    }
    if (w <= 0.0) return rgb;
    float3 next = sample_rgb(uv+across);
    if (options.z < 0.5) return lerp(rgb,next,w);
    return display_rgb(lerp(from_paper(rgb,0.0),from_paper(next,0.0),w),1.0);
}
float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float3 rgb = sample_rgb(uv);
    if (options.x > 0) rgb = reconstruct(uv,rgb);
    if (options.y > 0) rgb *= 1-0.85*sobel(uv);
    return float4(rgb,1);
}
