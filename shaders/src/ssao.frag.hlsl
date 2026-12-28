#include "camera_depth.hlsli"
Texture2D<float> depth_tex : register(t0, space2);
SamplerState depth_samp : register(s0, space2);
cbuffer SsaoUniform : register(b0, space3) {
    column_major float4x4 proj;
    column_major float4x4 inv_proj;
    float4 screen_size_inv;
    float radius;
    float bias;
    float strength;
    uint sample_count;
};

float3 view_pos(float2 uv, float depth) {
    float4 p = mul(inv_proj, float4(camera_ndc(uv), depth, 1));
    // Keep the derivative quad finite even when its neighbour is the sky.
    return p.xyz / (p.w == 0.0 ? 1.0 : p.w);
}

float horizon(float2 uv, float3 p, float3 n, float3 view, float low, float range) {
    if (any(uv < 0) || any(uv > 1)) return low;
    float z = depth_tex.SampleLevel(depth_samp, uv, 0);
    if (camera_empty(z, proj[3][3] > 0)) return low;
    float3 q = view_pos(uv, z);
    float3 d = q-p;
    // A rounded tap can lie to either side of the search slice. Compare it
    // to the receiver's actual tangent plane before projecting onto that
    // slice, or a flat slope becomes its own obstruction at small radii.
    if (dot(n, d) <= 0.0002) return low;
    float len = max(1e-6,length(d));
    float fade = saturate((range-len)/(range*0.615));
    return lerp(low,dot(view,d)/len,fade);
}

// XeGTAO horizon search and analytic integral, including the first moment
// of the visible arc. No temporal sequence or frame-dependent rotation.
float4 fs_main(float4 pos : SV_Position) : SV_Target0 {
    float2 pixel = floor(pos.xy);
    float2 uv = half_depth_uv(pixel, screen_size_inv.xy);
    float depth = depth_tex.SampleLevel(depth_samp, uv, 0);
    float3 p = view_pos(uv,depth);
    float3 n = cross(ddx(p),ddy(p));
    bool ortho = proj[3][3] > 0;
    if (camera_empty(depth, ortho) || dot(n,n) < 1e-20 || radius <= 0) return float4(0.5,0.5,1,1);
    float3 v = ortho ? float3(0,0,1) : normalize(-p);
    n = normalize(n);
    if (dot(n,v) < 0) n = -n;
    p.z *= 0.99999;
    float noise = frac(52.9829189 * frac(dot(pixel,float2(0.06711056,0.00583715))));
    float range = radius * 1.457;
    float pixels = range * 0.5 * screen_size_inv.y * proj[1][1] / (ortho ? 1 : max(0.001,-p.z));
    float visibility = 0;
    float open_visibility = 0;
    float3 bent = 0;
    for (int k=0; k<3; ++k) {
        float phi = (k+noise)*1.04719755;
        float3 dir = float3(cos(phi),sin(phi),0);
        float3 tangent = normalize(dir-dot(dir,v)*v);
        float3 axis = cross(tangent,v);
        float3 pn = n-axis*dot(axis,n);
        float weight = length(pn);
        float cn = saturate(dot(pn,v)/max(weight,1e-5));
        float angle = sign(dot(tangent,pn))*acos(cn);
        float2 low = cos(angle + float2(-1.57079633,1.57079633));
        float2 hc = low;
        for (int j=0; j<4; ++j) {
            float t = (j+0.5)/4;
            float2 d = round(dir.xy*float2(1,-1)*max(1.5,pixels*t*t))*screen_size_inv.zw;
            hc.x = max(hc.x,horizon(uv-d,p,n,v,low.x,range));
            hc.y = max(hc.y,horizon(uv+d,p,n,v,low.y,range));
        }
        float2 h = float2(-1,1)*acos(clamp(hc,-1,1));
        float2 arc = (cn + 2*h*sin(angle) - cos(2*h-angle))*0.25;
        visibility += weight*(arc.x+arc.y);
        // Integrate the same three slices with horizons at angle +/- pi/2.
        // Their weights vary with orientation, especially on grazing facets.
        open_visibility += weight * (cn + angle * sin(angle));
        float2 t0 = 6*sin(h-angle)-sin(3*h-angle)-3*sin(h+angle);
        float2 t1 = -cos(3*h-angle)-3*cos(h+angle);
        bent += weight*(tangent*(t0.x+t0.y+16*sin(angle)) + v*(t1.x+t1.y+8*cn))/12;
    }
    float a = max(0.03,pow(saturate(visibility / max(open_visibility, 1e-5)),2.2));
    return float4(0.5+0.5*(dot(bent,bent)<1e-8 ? n : normalize(bent)), a);
}
