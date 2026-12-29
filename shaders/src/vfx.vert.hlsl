// Dedicated 64-byte world.VfxVertex layout. The first 48 bytes follow Vertex3D.
cbuffer VfxVertUniform : register(b0, space1) {
    column_major float4x4 view_proj;
    float4 offsets; // normal and tangent offsets in metres, eye.x, eye.y
    float4 motion;  // time_s, amp_m, noise_scale, root_uv_y
    float4 displace_opts; // UV pan per second, root power, eye.z
};
struct Vertex {
    float3 position : TEXCOORD0;
    float3 normal : TEXCOORD1;
    float2 uv : TEXCOORD2;
    float4 tangent : TEXCOORD3;
    float4 color : TEXCOORD4;
};
struct Varyings {
    float4 position : SV_Position;
    float2 uv : TEXCOORD0;
    float4 color : TEXCOORD1;
    float3 world_normal : TEXCOORD2;
    float3 world_pos : TEXCOORD3;
    float3 view_dir : TEXCOORD4;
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
    if (motion.y != 0.0) {
        float root = saturate((v.uv.y - motion.w) / max(1.0 - motion.w, 1e-4));
        float weight = weld * pow(root, max(displace_opts.z, 0.001));
        float noise;
        if (any(displace_opts.xy != 0.0)) {
            float2 uv = float2(frac(v.uv.x), v.uv.y) + motion.x * displace_opts.xy;
            float period = max(round(motion.z), 1.0);
            noise = 1.5 * wave(uv, period) + 0.5 * wave(uv + 0.37, period * 2.0) - 1.0;
        } else {
            noise = sin(v.uv.x * motion.z + motion.x * 2.13) * 0.65
                  + sin(v.uv.y * motion.z * 1.73 - motion.x * 3.17 + 1.3) * 0.35;
        }
        p += v.normal * (motion.y * weight * noise);
    }
    o.world_normal = v.normal;
    o.world_pos = p;
    // Forward-depth RH orthographic projection scales the view Z row by -1/(far-near).
    bool ortho = abs(view_proj[3].w - 1.0) < 1e-4 && dot(view_proj[3].xyz, view_proj[3].xyz) < 1e-8;
    o.view_dir = ortho ? -normalize(view_proj[2].xyz) : float3(offsets.zw, displace_opts.w) - p;
    o.position = mul(view_proj, float4(p, 1.0));
    o.uv = v.uv;
    o.color = v.color;
    return o;
}
