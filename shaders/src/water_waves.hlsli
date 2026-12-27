// Two crossed sine swells. Returns the height in x and its x and z slopes in yz.
float3 swell(float2 xz, float amplitude, float time) {
    float2 k1 = float2(0.83, 0.42), k2 = float2(-0.67, 1.31);
    float p1 = dot(xz, k1) + time * 1.10;
    float p2 = dot(xz, k2) + time * 1.73;
    return amplitude * float3(0.65 * sin(p1) + 0.35 * sin(p2),
                              0.65 * cos(p1) * k1 + 0.35 * cos(p2) * k2);
}
