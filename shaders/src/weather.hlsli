// Procedural version of Lagarde's four staggered ripple layers. Each drop has a
// jittered centre, phase and expanding, damped wave confined to its own cell.
float2 rain_ring(float2 p, float time, float weight) {
    float2 cell = floor(p);
    float seed = weather_hash(cell);
    float2 offset = (frac(seed * float2(17.0, 71.0)) - 0.5) * 0.18;
    float2 d = frac(p) - 0.5 - offset;
    float radius = length(d);
    float age = frac(time + seed);
    float wave = radius - 0.31 * age;
    float pulse = saturate(1.0 - abs(wave) / 0.095);
    float envelope = smoothstep(0.0, 0.08, age) * (1.0 - age) * pulse * pulse;
    return d * (weight * envelope * sin(wave * 84.0) / max(radius, 0.001));
}

float2 rain_slope(float2 xz, float pixel_size) {
    float strength = weather.y * (1.0 - smoothstep(0.025, 0.095, pixel_size));
    if (strength <= 0.0) return 0.0;
    float t = sun_color.w * 1.55;
    float2 uv = xz * 1.35;
    float4 w = saturate(weather.y * 4.0 - float4(0, 1, 2, 3));
    float2 slope = rain_ring(uv, t, w.x);
    if (w.y > 0.0) slope += rain_ring(uv * 1.16 + float2(7.45, 1.37), t * 0.93 + 0.25, w.y);
    if (w.z > 0.0) slope += rain_ring(uv * 0.87 + float2(0.61, 6.85), t * 1.07 + 0.50, w.z);
    if (w.w > 0.0) slope += rain_ring(uv * 1.42 + float2(4.51, 0.75), t * 0.86 + 0.75, w.w);
    return slope * (0.34 * strength);
}

// Returns (standing water, snow). Exposure follows geometry, not normal-map noise.
// Modify the BRDF inputs before specular AA and the energy compensation lookup.
float2 surface_weather(float3 pos, float3 geom, float pixel_size, float porosity, float exposed,
                       inout float3 albedo, inout float rough, inout float metal, inout float3 n) {
    float wet = max(weather.x, 0.85 * weather.y) * exposed;
    float pool = 0.0;
    if (wet > 0.0 && geom.y > 0.0) {
        float exposure = wet * smoothstep(0.0, 0.65, geom.y);
        // Water in rough dielectric pores traps diffuse light. Polished and metallic
        // surfaces have no such absorption, regardless of the authored porosity.
        float absorbed = exposure * porosity * (1.0 - metal) * saturate((rough - 0.35) / 0.45);
        albedo *= 1.0 - 0.8 * absorbed;
        rough = lerp(rough, 0.12, 0.78 * absorbed);
        if (geom.y > 0.85 && wet > 0.45 && metal < 1.0) {
            float basin = 0.72 * weather_noise(pos.xz * 0.69)
                        + 0.28 * weather_noise(pos.xz * 2.53 + 12.6);
            float level = (wet - 0.45) * 1.1;
            pool = (1.0 - metal) * smoothstep(0.85, 0.99, geom.y) * smoothstep(basin, basin + 0.13, level);
            if (pool > 0.0) {
                float2 slope = rain_slope(pos.xz, pixel_size);
                float3 film = normalize(float3(slope.x, 1.0, slope.y));
                n = normalize(lerp(n, film, pool));
                rough = lerp(rough, 0.065 + 0.075 * weather.y, pool);
            }
        }
    }
    float snow = 0.0;
    if (weather.z > 0.0 && geom.y >= 0.0) {
        float3 axis = normalize(float3(hemi_sky.w, 1.0, hemi_ground.w));
        float2 p = pos.xz + pos.y * float2(0.73, 0.41);
        float drift = 0.72 * weather_noise(p * 1.6) + 0.28 * weather_noise(p * 7.5);
        float threshold = lerp(1.10, 0.24, weather.z) + (drift - 0.5) * 0.27;
        snow = smoothstep(threshold - 0.11, threshold + 0.11, dot(geom, axis)) * saturate(weather.z * 4.0) * exposed;
        albedo = lerp(albedo, float3(0.76, 0.82, 0.89), snow);
        rough = lerp(rough, 0.46, snow);
        metal *= 1.0 - snow;
        n = normalize(lerp(n, geom, 0.7 * snow));
        pool *= 1.0 - snow;
    }
    return float2(pool, snow);
}

// Wrap and ice glints receive cast shadows. The wrap extends past the direct
// BRDF's light-facing boundary, so it does not use that lobe's micro-shadow.
float3 snow_light(float3 pos, float3 n, float3 view, float pixel_size, float snow) {
    float3 l = sun_dir_and_intensity.xyz;
    float wrap = saturate((dot(n, l) + 0.45) / 1.45);
    float rim = pow(1.0 - saturate(dot(n, view)), 3.0);
    float3 h = (view + l) * rsqrt(max(dot(view + l, view + l), 1e-6));
    float3 cell = floor((pos + view * 0.06) * 32.0);
    float crystal = weather_hash(cell.xz + cell.y * float2(7.1, 5.3));
    float glint = pow(crystal, 36.0) * pow(saturate(dot(n, h)), 10.0);
    glint *= 1.0 - smoothstep(0.015, 0.045, pixel_size);
    return snow * (float3(0.65, 0.80, 1.0) * (0.06 * wrap + 0.09 * rim) + glint);
}
