// Dedicated 64-byte world.VfxVertex layout. The first 48 bytes follow Vertex3D.
cbuffer VfxVertUniform : register(b0, space1) {
    column_major float4x4 view_proj;
    float4 offsets; // normal and tangent offsets in metres, reserved, reserved
    float4 displace; // amplitude, frequency, integrated UV pan
    float4 displace_opts; // root weight power, reserved

};
struct Vertex {
    float3 position : TEXCOORD0;
    float3 normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 tangent : TEXCOORD3; // w fades motion to zero at a collapsed shell pole
    float4 color : TEXCOORD4;
};
struct Varyings {
    float4 position : SV_Position;
    float2 uv : TEXCOORD0;
    float4 color : TEXCOORD1;
};
// Wrap the lattice along U, including the last interpolation cell of a closed shell.
float wave_hash(float2 cell, float period) {
    cell.x = cell.x - period * floor(cell.x / period);
    float3 h = frac(cell.xyx * float3(0.1031, 0.1030, 0.0973));
    h += dot(h, h.yzx + 33.33);
    return frac((h.x + h.y) * h.z);
}
float wave(float2 uv, float period) {
    float2 q = uv * period;
    float2 i = floor(q), f = frac(q);
    f = f * f * (3.0 - 2.0 * f);
    return lerp(lerp(wave_hash(i, period), wave_hash(i + float2(1, 0), period), f.x),
                lerp(wave_hash(i + float2(0, 1), period), wave_hash(i + 1, period), f.x), f.y);
}

Varyings vs_main(Vertex v) {
    Varyings o;
    float weld = saturate(abs(v.tangent.w));
    float3 p = v.position + offsets.x * v.normal + (offsets.y * weld) * v.tangent.xyz;
    if (displace.x != 0.0) {
        float2 uv = float2(frac(v.uv.x), v.uv.y) + displace.zw;
        float period = max(round(displace.y), 1.0);
        float noise = 1.5 * wave(uv, period) + 0.5 * wave(uv + 0.37, period * 2.0) - 1.0;
        float weight = weld * pow(saturate(v.uv.y), max(displace_opts.x, 0.001));
        p += v.normal * (weight * displace.x * noise);
    }
    o.position = mul(view_proj, float4(p, 1.0));
    o.uv = v.uv;
    o.color = v.color;
    return o;
}
