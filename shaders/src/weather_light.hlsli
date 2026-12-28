// The same diffuse, cool skylight reaches the visible dome, SH and specular probe.
// Applying this linear transform after convolution avoids rebuilding a cube every frame.
float3 overcast_radiance(float3 rgb, float amount) {
    if (amount <= 0.0) return rgb;
    float luma = dot(rgb, float3(0.2126, 0.7152, 0.0722));
    return lerp(rgb, luma * float3(0.68, 0.74, 0.82), amount);
}

float weather_hash(float2 p) {
    float3 p3 = frac(float3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return frac((p3.x + p3.y) * p3.z);
}

float weather_noise(float2 p) {
    float2 i = floor(p);
    float2 f = frac(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    float a = weather_hash(i);
    float b = weather_hash(i + float2(1.0, 0.0));
    float c = weather_hash(i + float2(0.0, 1.0));
    float d = weather_hash(i + float2(1.0, 1.0));
    return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
}
