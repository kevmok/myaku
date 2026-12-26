struct Instance {
    column_major float4x4 model;
    column_major float4x4 normal_matrix;
    column_major float4x4 mvp;
    float4 color;
};
StructuredBuffer<Instance> instances : register(t0, space0);
cbuffer Batch : register(b0, space1) {
    column_major float4x4 light_vp;
    uint4 first; // base, is shadow
};
