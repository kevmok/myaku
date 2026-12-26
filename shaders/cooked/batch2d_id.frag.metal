#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct fs_main_out
{
    uint _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 v_uv [[user(locn0)]];
    uint v_id [[user(locn1)]];
    float v_alpha [[user(locn2)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], texture2d<float> tex [[texture(0)]], sampler samp [[sampler(0)]])
{
    fs_main_out out = {};
    if ((tex.sample(samp, in.v_uv).w * in.v_alpha) < 0.5)
    {
        discard_fragment();
    }
    out._entryPointOutput = in.v_id;
    return out;
}
