#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Lighting
{
    float4 light_dir_pad;
    float4 ambient_srgb;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float3 v_normal [[user(locn0)]];
    float4 v_color [[user(locn1)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant Lighting& _68 [[buffer(0)]])
{
    fs_main_out out = {};
    float3 _158 = fast::normalize(in.v_normal);
    float3 _148 = _158;
    float3 _183 = in.v_color.xyz * (mix(float3(0.14000000059604644775390625, 0.100000001490116119384765625, 0.12999999523162841796875), _68.ambient_srgb.xyz, float3((_148.y * 0.5) + 0.5)) + float3(0.7799999713897705078125 * fast::max(0.0, dot(_158, fast::normalize(_68.light_dir_pad.xyz)))));
    float3 _236;
    do
    {
        if (_68.ambient_srgb.w < 0.5)
        {
            _236 = _183;
            break;
        }
        float3 _209 = fast::clamp(_183, float3(0.0), float3(1.0));
        _236 = mix(_209 * 12.9200000762939453125, (powr(_209, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _209));
        break;
    } while(false);
    out._entryPointOutput = float4(_236, in.v_color.w);
    return out;
}
