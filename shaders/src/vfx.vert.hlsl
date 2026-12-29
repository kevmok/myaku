// Dedicated 64-byte world.VfxVertex layout. The first 48 bytes follow Vertex3D.
cbuffer VfxVertUniform : register(b0, space1) {
    column_major float4x4 view_proj;
    float4 offsets; // normal and tangent offsets in metres, reserved, reserved
    float4 motion;  // time_s, amp_m, noise_scale, root_uv_y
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
};
Varyings vs_main(Vertex v) {
    Varyings o;
    float3 p = v.position + offsets.x * v.normal + offsets.y * v.tangent.xyz;
    if (motion.y != 0.0) {
        float weight = saturate((v.uv.y - motion.w) / max(1.0 - motion.w, 1e-4));
        float s = motion.z;
        float t = motion.x;
        float wave = sin(v.uv.x * s + t * 2.13) * 0.65
                   + sin(v.uv.y * s * 1.73 - t * 3.17 + 1.3) * 0.35;
        p += v.normal * (motion.y * weight * wave);
    }
    o.position = mul(view_proj, float4(p, 1.0));
    o.uv = v.uv;
    o.color = v.color;
    return o;
}
