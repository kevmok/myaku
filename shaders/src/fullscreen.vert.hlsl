struct Varyings {
    float4 pos : SV_Position;
    float2 uv : TEXCOORD0;
};

Varyings vs_main(uint vid : SV_VertexID) {
    Varyings o;
    o.uv = float2((vid << 1) & 2, vid & 2);
    o.pos = float4(o.uv * float2(2.0, -2.0) + float2(-1.0, 1.0), 1.0, 1.0);
    return o;
}
