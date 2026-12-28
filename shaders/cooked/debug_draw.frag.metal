#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 pixel [[user(locn0), center_no_perspective]];
    float2 size [[user(locn1)]];
    float4 color [[user(locn2)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]])
{
    fs_main_out out = {};
    out._entryPointOutput = float4(in.color.xyz, in.color.w * (1.0 - smoothstep(-0.64999997615814208984375, 0.64999997615814208984375, length(in.pixel - float2(fast::clamp(in.pixel.x, 0.0, in.size.x), 0.0)) - in.size.y)));
    return out;
}
