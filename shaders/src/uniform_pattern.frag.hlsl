cbuffer Pattern : register(b0, space3) {
    float4 lane0;
    float4 lane1;
    float4 lane2;
    float4 lane3;
};

float4 fs_main(float4 pos : SV_Position) : SV_Target0 {
    if (pos.y < 4.0) return pos.x < 4.0 ? lane0 : lane1;
    return pos.x < 4.0 ? lane2 : lane3;
}
