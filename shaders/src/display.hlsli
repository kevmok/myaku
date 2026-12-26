float3 display_rgb(float3 rgb, float encode) {
    if (encode < 0.5) return rgb;
    float3 c = saturate(rgb);
    float3 high = 1.055 * pow(c, 1.0 / 2.4) - 0.055;
    return lerp(12.92 * c, high, step(0.0031308, c));
}
