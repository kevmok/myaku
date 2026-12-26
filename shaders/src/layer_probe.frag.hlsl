// Lab only. Read the six axial directions at a fractional LOD alongside
// the four shadow layers. The two resources have independent samplers.
TextureCube<float4> cube : register(t0, space2);
Texture2DArray<float> layers : register(t1, space2);
SamplerState trilinear : register(s0, space2);
SamplerState point_sampler : register(s1, space2);
float4 fs_main(float4 pos : SV_Position) : SV_Target0 {
    int face = int(pos.x) % 6;
    float3 axis = face < 2 ? float3(1,0,0) : face < 4 ? float3(0,1,0) : float3(0,0,1);
    float3 dir = (face % 2 == 0) ? axis : -axis;
    float3 rgb = cube.SampleLevel(trilinear, dir, 0.5).rgb;
    float depth = layers.SampleLevel(point_sampler, float3(0.5,0.5,int(pos.y)%4),0);
    return float4(rgb, depth);
}
