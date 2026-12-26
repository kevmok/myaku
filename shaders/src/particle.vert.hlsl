struct ParticleGpu {
    float4 pos_size;
    float4 color_alpha;
    float4 emissive_shape_pad;
};
StructuredBuffer<ParticleGpu> particles : register(t0, space0);
cbuffer ParticlePassUniform : register(b0, space1) {
    column_major float4x4 view_proj;
    float4 cam_right;
    float4 cam_up;
    float4 mode_and_pad;
};
struct Varyings {
    float4 pos : SV_Position;
    float2 local : TEXCOORD0;
    float4 color : TEXCOORD1;
    float2 emissive_shape : TEXCOORD2;
};

Varyings vs_main(uint vid : SV_VertexID) {
    static const float2 corners[6] = {
        float2(-1,-1), float2(1,-1), float2(1,1),
        float2(-1,-1), float2(1,1), float2(-1,1)
    };
    ParticleGpu particle = particles[vid / 6];
    Varyings o;
    o.local = corners[vid % 6];
    float2 delta = o.local * particle.pos_size.w * 0.5;
    float3 offset = mode_and_pad.x > 0.5 ? float3(delta, 0)
        : cam_right.xyz * delta.x + cam_up.xyz * delta.y;
    o.pos = mul(view_proj, float4(particle.pos_size.xyz + offset, 1.0));
    o.color = particle.color_alpha;
    o.emissive_shape = particle.emissive_shape_pad.xy;
    return o;
}
