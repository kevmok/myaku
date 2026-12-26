struct Varyings {
    float4 pos : SV_Position;
    float2 uv : TEXCOORD0;
    nointerpolation uint id : TEXCOORD1;
    float alpha : TEXCOORD2;
};
Texture2D<float4> tex : register(t0, space2);
SamplerState samp : register(s0, space2);

uint fs_main(Varyings v) : SV_Target0 {
    if (tex.Sample(samp, v.uv).a * v.alpha < 0.5) discard;
    return v.id;
}
