#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

// Implementation of signed integer mod accurate to SPIR-V specification
template<typename Tx, typename Ty>
inline Tx spvSMod(Tx x, Ty y)
{
    Tx remainder = x - y * (x / y);
    return select(Tx(remainder + y), remainder, remainder == 0 || (x >= 0) == (y >= 0));
}

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(texturecube<float> cube [[texture(0)]], texture2d_array<float> layers [[texture(1)]], sampler trilinear [[sampler(0)]], sampler point_sampler [[sampler(1)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    int _114 = spvSMod(int(gl_FragCoord.x), 6);
    float3 _122 = select(select(float3(0.0, 0.0, 1.0), float3(0.0, 1.0, 0.0), bool3(_114 < 4)), float3(1.0, 0.0, 0.0), bool3(_114 < 2));
    float3 _145 = float3(0.5, 0.5, float(spvSMod(int(gl_FragCoord.y), 4)));
    out._entryPointOutput = float4(cube.sample(trilinear, select(-_122, _122, bool3(spvSMod(_114, 2) == 0)), level(0.5)).xyz, layers.sample(point_sampler, _145.xy, uint(rint(_145.z)), level(0.0)).x);
    return out;
}
