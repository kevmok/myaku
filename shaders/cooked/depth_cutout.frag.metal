#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct DepthCutoutFragUniform
{
    float4 uv_transform;
    float4 uv_rot;
    float alpha_cutoff;
    float pad;
    float2 pad2;
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment void fs_main(fs_main_in in [[stage_in]], constant DepthCutoutFragUniform& _18 [[buffer(0)]], texture2d<float> albedo_tex [[texture(0)]], sampler albedo_samp [[sampler(0)]])
{
    float2 _85 = in.uv * _18.uv_transform.zw;
    float2 _79 = _85;
    if (albedo_tex.sample(albedo_samp, ((_18.uv_transform.xy + (_85 * _18.uv_rot.x)) + (float2(_79.y, -_79.x) * _18.uv_rot.y))).w < _18.alpha_cutoff)
    {
        discard_fragment();
    }
}
