// Shared by the 2D lighting passes, which mirror pkg/light2d texel for texel. One logical pixel is
// one unit and texel p covers [p, p + 1).
static const float PI = 3.14159265;
static const float SDF_FAR = 1000000.0;

// A nearest sampler at the texel centre is an exact fetch.
#define FETCH(tex, p, inv_size) tex.SampleLevel(tex##_samp, (float2(p) + 0.5) * (inv_size), 0)

// jfa_sdf2d stores the nearest opposite texel next to the distance. Its integer coordinates are exact
// in half floats, so consumers recompute the distance at full precision.
float signed_distance(float4 texel, int2 p) {
    if (texel.y < 0.0) return texel.w > 0.5 ? -SDF_FAR : SDF_FAR;
    float d = length(texel.yz - float2(p)) - 0.5;
    return texel.w > 0.5 ? -d : d;
}

int floor_div(int a, int b) {
    int q = a / b;
    return a - q * b < 0 ? q - 1 : q;
}

// Unit vector at (j + 0.5) / n turns. The Metal fast-math sin and cos are too coarse for rays that
// are thousands of pixels long, so fold the angle into an eighth turn and use a short series.
// Integers pick the quadrant and the fold, which keeps axis-aligned and diagonal rays exact, as in
// light2d.ray_direction. A stray last bit would push them across texel edges and corners.
float2 direction(int j, float n) {
    int count = int(n);
    int turn = 4 * j + 2;
    int quadrant = turn / count;
    int rest = turn - quadrant * count;
    bool fold = 2 * rest > count;
    float x = float(fold ? count - rest : rest) / n * (0.5 * PI);
    float x2 = x * x;
    float s = x * (1.0 + x2 * (-1.0 / 6.0 + x2 * (1.0 / 120.0 + x2 * (-1.0 / 5040.0 + x2 / 362880.0))));
    float c = 1.0 + x2 * (-0.5 + x2 * (1.0 / 24.0 + x2 * (-1.0 / 720.0 + x2 / 40320.0)));
    float2 v = fold ? float2(s, c) : float2(c, s);
    if (2 * rest == count) v = 0.70710677;
    if (quadrant == 0) return v;
    if (quadrant == 1) return float2(-v.y, v.x);
    if (quadrant == 2) return -v;
    return float2(v.y, -v.x);
}
