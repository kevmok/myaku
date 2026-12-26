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
    float _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SsaoBlurUniform& _49 [[buffer(0)]], texture2d<float> ao_tex [[texture(0)]], texture2d<float> depth_tex [[texture(1)]], sampler ao_samp [[sampler(0)]], sampler depth_samp [[sampler(1)]])
{
    fs_main_out out = {};
    float4 _132 = depth_tex.sample(depth_samp, in.uv, level(0.0));
    float _133 = _132.x;
    float _190;
    float _191;
    _191 = 0.0;
    _190 = 0.0;
    float _178;
    float _181;
    for (int _189 = -4; _189 <= 4; _191 = _181, _190 = _178, _189++)
    {
        float2 _145 = in.uv + (_49.texel_dir * float(_189));
        float _157 = (depth_tex.sample(depth_samp, _145, level(0.0)).x - _133) / fast::max(_49.depth_sigma, 1.0000000116860974230803549289703e-07);
        float _168 = exp((-0.5) * ((float(_189 * _189) * 0.25) + (_157 * _157)));
        _178 = _190 + (_168 * ao_tex.sample(ao_samp, _145, level(0.0)).x);
        _181 = _191 + _168;
    }
    out._entryPointOutput = _190 / _191;
    return out;
}
