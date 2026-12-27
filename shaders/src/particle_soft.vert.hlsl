// world.ParticleInstance48. motion_rot_fade holds (stretch_x, stretch_y, rotation, soft_fade).
struct ParticleInstance48 {
    float4 pos_size;
    float4 color_alpha;
    float4 motion_rot_fade;
};
StructuredBuffer<ParticleInstance48> particles : register(t0, space0);
cbuffer SoftParticleVertUniform : register(b0, space1) {
    column_major float4x4 view_proj;
    float4 cam_right;
    float4 cam_up;
    float4 flat_xy;
};
struct Varyings {
    float4 pos : SV_Position;
    float2 local : TEXCOORD0;
    float4 color : TEXCOORD1;
    float soft_fade : TEXCOORD2;
};

Varyings vs_main(uint vid : SV_VertexID) {
    static const float2 corners[6] = {
        float2(-1,-1), float2(1,-1), float2(1,1),
        float2(-1,-1), float2(1,1), float2(-1,1)
    };
    ParticleInstance48 p = particles[vid / 6];
    Varyings o;
    o.local = corners[vid % 6];
    // Motion lengthens the quad along its own direction. A still particle turns by its rotation.
    float stretch = length(p.motion_rot_fade.xy);
    float2 axis = stretch > 0.0 ? p.motion_rot_fade.xy / stretch
        : float2(cos(p.motion_rot_fade.z), sin(p.motion_rot_fade.z));
    float2 extent = 0.5 * float2(p.pos_size.w + stretch, p.pos_size.w);
    float2 delta = o.local.x * extent.x * axis + o.local.y * extent.y * float2(-axis.y, axis.x);
    float3 offset = flat_xy.x > 0.5 ? float3(delta, 0) : cam_right.xyz * delta.x + cam_up.xyz * delta.y;
    o.pos = mul(view_proj, float4(p.pos_size.xyz + offset, 1.0));
    o.color = p.color_alpha;
    o.soft_fade = p.motion_rot_fade.w;
    return o;
}
