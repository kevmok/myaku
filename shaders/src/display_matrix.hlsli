// Both the radiance composite and the HDR post chain receive three explicit
// std140 rows. Correct display-linear color once, before either sRGB path.
float3 transform_display(float3 linear_rgb, float4 r, float4 g, float4 b) {
    return saturate(float3(dot(r.xyz, linear_rgb), dot(g.xyz, linear_rgb), dot(b.xyz, linear_rgb)));
}
