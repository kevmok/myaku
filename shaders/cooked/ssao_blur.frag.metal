#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SsaoBlurUniform
{
    float2 texel_dir;
    float depth_sigma;
    float pad;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SsaoBlurUniform& _51 [[buffer(0)]], texture2d<float> ao_tex [[texture(0)]], texture2d<float> depth_tex [[texture(1)]], sampler ao_samp [[sampler(0)]], sampler depth_samp [[sampler(1)]])
{
    fs_main_out out = {};
    float4 _167 = depth_tex.sample(depth_samp, in.uv, level(0.0));
    float _168 = _167.x;
    float4 _246;
    float _247;
    _247 = 0.0;
    _246 = float4(0.0);
    float4 _212;
    float _215;
    for (int _245 = -4; _245 <= 4; _247 = _215, _246 = _212, _245++)
    {
        float2 _180 = in.uv + (_51.texel_dir * float(_245));
        float _192 = (depth_tex.sample(depth_samp, _180, level(0.0)).x - _168) / fast::max(_51.depth_sigma, 1.0000000116860974230803549289703e-07);
        float _203 = exp((-0.5) * ((float(_245 * _245) * 0.25) + (_192 * _192)));
        _212 = _246 + (ao_tex.sample(ao_samp, _180, level(0.0)) * _203);
        _215 = _247 + _203;
    }
    float4 _223 = _246 / float4(_247);
    float4 _159 = _223;
    float3 _228 = (_223.xyz * 2.0) - float3(1.0);
    out._entryPointOutput = float4(float3(0.5) + ((_228 * 0.5) * rsqrt(fast::max(dot(_228, _228), 9.9999999392252902907785028219223e-09))), _159.w);
    return out;
}
