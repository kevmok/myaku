// Shared by the lit, depth, shadow and diagnostic stages.
struct Instance {
    column_major float4x4 model;
    column_major float4x4 normal_matrix;
    column_major float4x4 mvp;
    // Tint, then the instance's wind response in w.
    float4 color;
};
StructuredBuffer<Instance> instances : register(t0, space0);
cbuffer WindInteractUniform : register(b0, space1) {
    // The camera's or the light's, applied to the displaced world position.
    column_major float4x4 view_proj;
    uint4 first;
    // (direction x, direction z, strength, seconds). The direction is unit length.
    float4 wind;
    // (gusts per second, turbulence, local root y, local height).
    float4 gust;
    // (strength, maximum tangent angle, maximum displacement, count).
    float4 bend_params;
    float4 bend_spheres[4];
};

// The upload packs a unit sway weight into two normalized bytes.
float unpack_sway(float4 packed) { return saturate((packed.x * 65280.0 + packed.y * 255.0) / 65535.0); }

struct StemBend {
    float3 offset;
    float3 axis;
    float2 turn; // sine, cosine
};

float3 rotate_foliage(StemBend pose, float3 v) {
    if (pose.turn.x == 0.0) return v;
    float3 tangent = cross(pose.axis, v);
    return v + tangent * pose.turn.x + cross(pose.axis, tangent) * (1.0 - pose.turn.y);
}

float3 gust_position(Instance inst, float3 pos, float sway, float3 world) {
    float2 root = float2(inst.model[0][3], inst.model[2][3]);
    float amount = sway * sway * inst.color.w * wind.z;
    // Each trunk has its own phase, and gusts travel downwind.
    float phase = dot(root, float2(0.71, 1.13));
    float beat = 6.28318531 * gust.x * wind.w;
    float lean = 0.55 + 0.45 * sin(beat - dot(root, wind.xy) * 0.35 + phase * 0.25);
    float bend = amount * lean;
    float3 flutter = float3(sin(beat * 2.7 + phase * 1.9 + pos.y * 2.3 + pos.z * 1.7),
                            0.5 * sin(beat * 3.9 + phase * 2.3 + pos.x * 2.9),
                            cos(beat * 3.1 + phase * 1.3 + pos.y * 1.9 + pos.x * 2.1));
    world.xz += wind.xy * bend;
    // Dip along the arc instead of stretching the trunk.
    world.y -= 0.25 * bend * bend;
    return world + flutter * (amount * gust.y * 0.35);
}

StemBend stem_bend(Instance inst, float3 pos, float sway, float3 rest) {
    StemBend pose;
    pose.offset = 0.0;
    pose.axis = 0.0;
    pose.turn = float2(0.0, 1.0);
    if (bend_params.w == 0.0 || sway <= 0.0 || pos.y <= gust.z) return pose;

    // Measure contact against each upright blade, so a low actor bends the tip
    // even when the tip is outside its sphere. Ignore actors flying overhead.
    float3 stem = mul(inst.model, float4(0, gust.w, 0, 0)).xyz;
    float height = length(stem);
    if (height < 1e-5) return pose;
    float3 up = stem / height;
    float h = saturate((pos.y - gust.z) / gust.w) * height;
    float3 foot = rest - up * h;
    float3 force = 0.0;
    for (int i = 0; i < int(bend_params.w); ++i) {
        float4 sphere = bend_spheres[i];
        float3 delta = foot - sphere.xyz;
        float3 nearest = delta + up * clamp(-dot(delta, up), 0.0, height);
        float t = saturate(1.0 - length(nearest) / max(sphere.w, 1e-5));
        float3 side = delta - up * dot(delta, up);
        force += side * rsqrt(max(dot(side, side), 1e-6)) * (t * t * (3.0 - 2.0 * t));
    }
    float push = length(force);
    if (push < 1e-5) return pose;
    float3 direction = force / push;
    float limit = min(bend_params.x * saturate(push), bend_params.z) * inst.color.w;
    // Integrate the rotating unit tangent along the stem. The arc length is h,
    // including for short grass and non-uniform scales. Its displacement from
    // the straight stem is at most h * angle / 2, also used by the CSM bounds.
    float angle = min(bend_params.y, 2.0 * limit / height) * sway;
    if (angle < 1e-4) return pose;
    pose.axis = cross(up, direction);
    sincos(angle, pose.turn.x, pose.turn.y);
    pose.offset = (h / angle) * (direction * (1.0 - pose.turn.y) + up * (pose.turn.x - angle));
    return pose;
}

float4 project_swayed(Instance inst, float3 pos, float sway, out float3 world, out StemBend pose) {
    float3 rest = mul(inst.model, float4(pos, 1)).xyz;
    world = gust_position(inst, pos, sway, rest);
    // Project the original gust first. Add the contact as a direction (w = 0)
    // only on affected vertices, keeping the gust projection outside the spheres.
    float4 clip = mul(view_proj, float4(world, 1));
    pose = stem_bend(inst, pos, sway, rest);
    if (pose.turn.x > 0.0) {
        world += pose.offset;
        clip += mul(view_proj, float4(pose.offset, 0));
    }
    return clip;
}

float4 project_swayed(Instance inst, float3 pos, float sway) {
    float3 world;
    StemBend pose;
    return project_swayed(inst, pos, sway, world, pose);
}
