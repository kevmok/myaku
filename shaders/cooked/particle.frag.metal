#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 local [[user(locn0)]];
    float4 color [[user(locn1)]];
    float2 emissive_shape [[user(locn2)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]])
{
    fs_main_out out = {};
    float _132 = length(in.local);
    float _134 = fwidth(_132);
    float _176 = fast::clamp(in.color.w * ((in.emissive_shape.y < 0.5) ? (exp(((-5.0) * _132) * _132) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, _132))) : ((in.emissive_shape.y < 1.5) ? (1.0 - smoothstep(0.0, 1.0, abs(in.local.x) + abs(in.local.y))) : (1.0 - smoothstep(0.0500000007450580596923828125, 0.0500000007450580596923828125 + fast::max(_134, 0.00999999977648258209228515625), abs(_132 - 0.7200000286102294921875))))), 0.0, 1.0);
    out._entryPointOutput = float4((in.color.xyz * in.emissive_shape.x) * _176, _176);
    return out;
}
