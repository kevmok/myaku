// Style palettes and print thresholds are authored in display codes. An sRGB
// attachment decodes automatically on read and encodes automatically on write.
#include "display.hlsli"

float3 to_paper(float3 sample_rgb, float manual) {
    return manual > 0.5 ? sample_rgb : display_rgb(sample_rgb,1.0);
}

float3 from_paper(float3 rgb, float manual) {
    rgb = saturate(rgb);
    if (manual > 0.5) return rgb;
    return lerp(rgb / 12.92, pow((rgb + 0.055) / 1.055,2.4), step(0.04045,rgb));
}

float value_of(float3 c) {
    return dot(c,float3(0.2126,0.7152,0.0722));
}

float3 chroma(float3 c, float amount) {
    return lerp(value_of(c).xxx,c,amount);
}
