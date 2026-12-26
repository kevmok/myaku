struct Input { float2 pos_px : TEXCOORD0; float2 uv : TEXCOORD1; float3 id_alpha : TEXCOORD2; };
struct Varyings {
    float4 pos : SV_Position;
    float2 uv : TEXCOORD0;
    nointerpolation uint id : TEXCOORD1;
    float alpha : TEXCOORD2;
};
cbuffer Batch2DVertUniform : register(b0, space1) { float4 viewport_size; };

Varyings vs_main(Input v) {
    Varyings o;
    float2 normalized = v.pos_px / viewport_size.xy;
    o.pos = float4(normalized * float2(2.0, -2.0) + float2(-1.0, 1.0), 0.0, 1.0);
    o.uv = v.uv;
    // Each half of the ID fits exactly in a float, even for ID 0xffffffff.
    o.id = uint(v.id_alpha.x) | (uint(v.id_alpha.y) << 16);
    o.alpha = v.id_alpha.z;
    return o;
}
