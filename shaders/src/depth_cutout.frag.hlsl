Texture2D<float4> albedo_tex : register(t0, space2);
SamplerState albedo_samp : register(s0, space2);
#ifdef OBJECT_ID
cbuffer IdCutoutFragUniform : register(b0, space3) {
#else
cbuffer DepthCutoutFragUniform : register(b0, space3) {
#endif
    float4 uv_transform;
    float4 uv_rot;
    float alpha_cutoff;
#ifdef OBJECT_ID
    uint object_id;
#else
    float pad;
#endif
    float2 pad2;
};

#ifdef OBJECT_ID
uint fs_main(float2 uv : TEXCOORD0) : SV_Target0 {
#else
void fs_main(float2 uv : TEXCOORD0) {
#endif
    float2 p = uv * uv_transform.zw;
    uv = uv_transform.xy + p.x * uv_rot.xy + p.y * float2(-uv_rot.y, uv_rot.x);
    if (albedo_tex.Sample(albedo_samp, uv).a < alpha_cutoff) discard;
#ifdef OBJECT_ID
    return object_id;
#endif
}
