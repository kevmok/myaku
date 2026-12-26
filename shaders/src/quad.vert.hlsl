struct Input { float2 pos : TEXCOORD0; float2 uv : TEXCOORD1; };
struct Varyings { float4 pos : SV_Position; float2 uv : TEXCOORD0; float3 tint : TEXCOORD1; };
cbuffer Quad : register(b0, space1) { float4 offset_scale; float4 tint_pulse; };

Varyings vs_main(Input v) {
    Varyings o;
    o.pos = float4(v.pos * offset_scale.zw + offset_scale.xy, 0.0, 1.0);
    o.uv = v.uv;
    o.tint = tint_pulse.rgb * tint_pulse.w;
    return o;
}
