#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SoftParticleFragUniform
{
    float4 depth;
    float4 inv_screen;
    float4 look;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 local [[user(locn0)]];
    float4 color [[user(locn1)]];
    float soft_fade [[user(locn2)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SoftParticleFragUniform& _25 [[buffer(0)]], texture2d<float> scene_depth [[texture(0)]], sampler scene_depth_samp [[sampler(0)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float _259 = length(in.local);
    float _261 = fwidth(_259);
    float _302 = fast::clamp(in.color.w * ((_25.look.z < 0.5) ? (exp(((-5.0) * _259) * _259) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, _259))) : ((_25.look.z < 1.5) ? (1.0 - smoothstep(0.0, 1.0, abs(in.local.x) + abs(in.local.y))) : (1.0 - smoothstep(0.0500000007450580596923828125, 0.0500000007450580596923828125 + fast::max(_261, 0.00999999977648258209228515625), abs(_259 - 0.7200000286102294921875))))), 0.0, 1.0);
    float _421;
    if (_25.depth.w > 0.5)
    {
        float4 _316 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _25.inv_screen.xy), level(0.0));
        float _317 = _316.x;
        float _323 = ((_25.depth.z > 0.5) ? ((_25.depth.y - _317) / _25.depth.x) : (_25.depth.y / (_317 + _25.depth.x))) - ((_25.depth.z > 0.5) ? ((_25.depth.y - gl_FragCoord.z) / _25.depth.x) : (_25.depth.y / (gl_FragCoord.z + _25.depth.x)));
        float _328 = fast::clamp(_323 / fast::max(in.soft_fade, 9.9999997473787516355514526367188e-06), 0.0, 1.0);
        float _345 = 0.5 * powr(fast::clamp(2.0 * ((_328 <= 0.5) ? _328 : (1.0 - _328)), 0.0, 1.0), (_25.look.w > 0.0) ? _25.look.w : 1.0);
        _421 = _302 * (((_25.depth.w > 1.5) && (in.soft_fade > 0.0)) ? ((_328 <= 0.5) ? _345 : (1.0 - _345)) : step(0.0, _323));
    }
    else
    {
        _421 = _302;
    }
    out._entryPointOutput = float4((in.color.xyz * _25.look.x) * _421, _421 * (1.0 - _25.look.y));
    return out;
}
