struct Input {
    float2 pos_px : TEXCOORD0;
    float2 uv : TEXCOORD1;
    float4 color_linear : TEXCOORD2;
    float4 basis : TEXCOORD3;
};
struct Varyings {
    float4 pos : SV_Position;
    float2 uv : TEXCOORD0;
    float4 color : TEXCOORD1;
    float4 basis : TEXCOORD2;
    float2 pos_px : TEXCOORD3;
};
cbuffer Batch2DVertUniform : register(b0, space1) { float4 viewport_size; };

Varyings vs_main(Input v) {
    Varyings o;
    float2 normalized = v.pos_px / viewport_size.xy;
    o.pos = float4(normalized * float2(2.0, -2.0) + float2(-1.0, 1.0), 0.0, 1.0);
    o.uv = v.uv;
    o.color = v.color_linear;
    o.basis = v.basis;
    o.pos_px = v.pos_px;
    return o;
}
