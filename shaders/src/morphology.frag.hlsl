#include "camera_depth.hlsli"
Texture2D<float4> image : register(t0, space2);
SamplerState image_sampler : register(s0, space2);
Texture2D<float> depths : register(t1, space2);
SamplerState nearest_sampler : register(s1, space2);
cbuffer MorphUniform : register(b0, space3) {
    float4 axis; // pixel step, AA and outline switches
    float4 pixel; // xy texel size, z near, w orthographic
    column_major float4x4 inverse_projection;
};
float3 sample_rgb(float2 uv) {
    return image.SampleLevel(image_sampler,uv,0).rgb;
}
float luma(float2 uv) {
    return dot(sample_rgb(uv),float3(0.2126,0.7152,0.0722));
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
// Separable morphological AA. Find the two ends of a contrast edge and
// blend across it near a turn, leaving long straight runs sharp.
float4 fs_main(float2 uv : TEXCOORD0) : SV_Target0 {
    float3 rgb = sample_rgb(uv);
    if (axis.z > 0) {
        float center = luma(uv);
        float2 d = axis.xy;
        if (abs(luma(uv-d)-center) > abs(luma(uv+d)-center)) d = -d;
        float contrast = luma(uv+d)-center;
        if (abs(contrast) > 0.05) {
            float2 along = axis.x == 0 ? float2(pixel.x,0) : float2(0,pixel.y);
            float2 run = 0;
            for (int side=0; side<2; ++side) {
                for (int k=1; k<=6; ++k) {
                    float2 p = uv + along*(side*2-1)*k;
                    if ((luma(p+d)-luma(p))/contrast < 0.5) break;
                    run[side]++;
                }
            }
            float w = 0.42*(1-min(run.x,run.y)/6)/(1+min(run.x,run.y));
            rgb = lerp(rgb,sample_rgb(uv+d),w);
        }
    }
    if (axis.w > 0) rgb *= 1-0.85*sobel(uv);
    return float4(rgb,1);
}
