// Reconstruct view positions from the current camera, for either direction of Z.
float3 unproject(float2 uv) {
    float d = depths.SampleLevel(depth_sampler,uv,0);
    float4 p = mul(inverse_projection,float4(uv*float2(2,-2)+float2(-1,1),d,1));
    return p.xyz / max(1e-6,p.w);
}

// Choose the tangent on the same surface at a silhouette. This avoids a phantom
// second line one texel out from a crease. 12 positions serve all four normals.
float3 tangent_at(float3 lo, float3 p, float3 hi) {
    float3 a = p-lo, b = hi-p;
    return abs(a.z) < abs(b.z) ? a : b;
}
float3 geometric_normal(float3 dx, float3 dy) {
    float3 n = cross(dy,dx);
    return n * rsqrt(max(1e-22,dot(n,n)));
}

float roberts(float2 uv, int mode) {
    // Keep the complete 4x4 stencil inside the framebuffer. Clamping individual
    // taps would collapse the outer tangent to zero and outline the viewport.
    if (min(pixel.z,pixel.w) < 4.0) return 0;
    uv = (clamp(floor(uv*pixel.zw),1.0,pixel.zw-3.0)+0.5)*pixel.xy;
    float2 x = float2(pixel.x,0), y = float2(0,pixel.y);
    float3 a = unproject(uv), b = unproject(uv+x);
    float3 c = unproject(uv+y), d = unproject(uv+x+y);
    float3 na = geometric_normal(tangent_at(unproject(uv-x),a,b),tangent_at(unproject(uv-y),a,c));
    float3 nb = geometric_normal(tangent_at(a,b,unproject(uv+2*x)),tangent_at(unproject(uv+x-y),b,d));
    float3 nc = geometric_normal(tangent_at(unproject(uv+y-x),c,d),tangent_at(a,c,unproject(uv+2*y)));
    float3 nd = geometric_normal(tangent_at(c,d,unproject(uv+2*x+y)),tangent_at(b,d,unproject(uv+x+2*y)));
    // Roberts Cross on both diagonals of linear depth and the geometry normals.
    float dist = max(0.001,-max(max(a.z,b.z),max(c.z,d.z)));
    float dz = length(float2(a.z-d.z,b.z-c.z)) / dist;
    float dn = sqrt(dot(na-nd,na-nd)+dot(nb-nc,nb-nc));
    float3 v = look.w > 0.5 ? float3(0,0,1) : normalize(-a);
    float facing = abs(dot(na,v));
    float grazing = 1.0-smoothstep(0.02,0.47,facing);
    float threshold = (mode == PIXEL_COZY ? 0.050 : 0.021) * (1.0 + 11.0*grazing);
    float crease = mode == ANIME_CEL ? 1.02 : mode == PIXEL_COZY ? 1.23 : 0.68;
    float edge = max(smoothstep(threshold,1.9*threshold,dz),smoothstep(crease,crease+0.48,dn));
    // The liquid pass reads opaque depth without replacing it. Keep the
    // shoreline, but avoid drawing ink around submerged terrain and props.
    if (water_bounds.z > water_bounds.x) {
        float3 p = a.z > b.z ? a : b;
        p = p.z > c.z ? p : c;
        p = p.z > d.z ? p : d;
        float3 world = float3(camera_right.w,camera_up.w,camera_forward.w)
                     + camera_right.xyz*p.x + camera_up.xyz*p.y - camera_forward.xyz*p.z;
        if (all(world.xz >= water_bounds.xy) && all(world.xz <= water_bounds.zw))
            edge *= smoothstep(-0.05,0.04,world.y);
    }
    float fade = mode == PIXEL_COZY ? smoothstep(13,50,dist) : smoothstep(20,88,dist);
    return edge * (1.0-fade);
}
