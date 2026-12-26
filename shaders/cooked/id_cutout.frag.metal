#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct IdCutoutFragUniform
{
    float4 uv_transform;
    float4 uv_rot;
    float alpha_cutoff;
    uint object_id;
    float2 pad2;
};

struct fs_main_out
{
    uint _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant IdCutoutFragUniform& _19 [[buffer(0)]], texture2d<float> albedo_tex [[texture(0)]], sampler albedo_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float2 _89 = in.uv * _19.uv_transform.zw;
    if (albedo_tex.sample(albedo_samp, ((_19.uv_transform.xy + (_19.uv_rot.xy * _89.x)) + (float2(-_19.uv_rot.y, _19.uv_rot.x) * _89.y))).w < _19.alpha_cutoff)
    {
        discard_fragment();
    }
    out._entryPointOutput = _19.object_id;
    return out;
}
