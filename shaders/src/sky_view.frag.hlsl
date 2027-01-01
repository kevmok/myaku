#include "raster_input.hlsli"
// Hillaire-style sky-view table. Kilometres, observer near sea level.
// Fold azimuth around the sun. Quadratic elevation concentrates rows near the horizon.
cbuffer Atmosphere : register(b0, space3) {
    float4 sun; // sin(elevation), intensity, probe altitude (km), exposure
};
static const float R = 6360;
float path(float3 p, float3 d) {
    float b = dot(p,d);
    return sqrt(max(0,b*b + (R+100)*(R+100) - dot(p,p))) - b;
}
float3 extinction(float h) {
    // Absorption only, per kilometre. Both sun and view rays cross this layer.
    float ozone = saturate(1-abs(h-25)/15);
    return float3(0.005802,0.013558,0.0331)*exp(-h/8) + 0.00444*exp(-h/1.2)
         + float3(0.000650,0.001881,0.000085)*ozone;
}
float3 transmission(float3 p, float3 l) {
    float b = dot(p,l);
    if (b < 0 && b*b >= dot(p,p)-R*R) return 0;
    float3 optical = 0;
    float end = path(p,l);
    for (int i=0; i<8; ++i) {
        float t = (i+0.5)/8;
        float h = max(0,length(p+l*(end*t*t))-R);
        optical += extinction(h)*(2*t*end/8);
    }
    return exp(-optical);
}
float4 fs_main(MYAKU_RASTER_POSITION float2 uv : TEXCOORD0) : SV_Target0 {
    float az = uv.x * 3.14159265, el = uv.y*uv.y*1.57079633;
    float3 view = float3(cos(el)*cos(az),sin(el),cos(el)*sin(az));
    float3 l = float3(sqrt(saturate(1-sun.x*sun.x)),sun.x,0);
    float3 origin = float3(0,R+sun.z,0);
    float end = path(origin,view);
    float mu = dot(l,view);
    float ray_phase = 0.0596831*(1+mu*mu);
    float mie_phase = 0.02864789 / pow(max(0.04,1.64-1.6*mu),1.5);
    float3 trans = 1, radiance = 0;
    for (int j=0; j<20; ++j) {
        float t = (j+0.5)/20;
        float3 p = origin + view*(t*t*end);
        float h = max(0,length(p)-R);
        float3 ray = float3(0.005802,0.013558,0.0331)*exp(-h/8);
        float mie = 0.003996*exp(-h/1.2);
        float3 sigma = extinction(h);
        float3 tr = exp(-sigma*(2*t*end/20));
        float3 source = transmission(p,l)*(ray*ray_phase + mie*mie_phase);
        // Isotropic successive orders with a bounded escape probability.
        float3 returned = 0.5*(1-exp(-(ray+mie)*8));
        source += (ray+mie)*returned/(1-returned)*0.07957747*saturate(2*sun.x+0.1);
        radiance += trans * source * (1-tr)/max(1e-7,sigma);
        trans *= tr;
    }
    return float4(radiance*sun.y*sun.w,1);
}
