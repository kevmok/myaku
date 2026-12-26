#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main()
{
    fs_main_out out = {};
    out._entryPointOutput = float4(0.008000000379979610443115234375, 0.006000000052154064178466796875, 0.01200000010430812835693359375, 1.0);
    return out;
}
