#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SsaoBlurUniform
{
    float2 texel_dir;
    float depth_sigma;
    float near_z;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SsaoBlurUniform& _35 [[buffer(0)]], texture2d<float> ao_tex [[texture(0)]], texture2d<float> depth_tex [[texture(1)]], sampler ao_samp [[sampler(0)]], sampler depth_samp [[sampler(1)]])
{
    fs_main_out out = {};
    float4 _364;
    do
    {
        bool _235 = _35.near_z == 0.0;
        float4 _240 = depth_tex.sample(depth_samp, in.uv, level(0.0));
        float _241 = _240.x;
        if (_235 ? (_241 == 1.0) : (_241 == 0.0))
        {
            _364 = float4(0.5, 0.5, 1.0, 1.0);
            break;
        }
        float _253 = _235 ? _241 : (_35.near_z / _241);
        float4 _361;
        float _362;
        _362 = 0.0;
        _361 = float4(0.0);
        float4 _365;
        float _366;
        for (int _360 = -4; _360 <= 4; _362 = _366, _361 = _365, _360++)
        {
            float2 _265 = in.uv + (_35.texel_dir * float(_360));
            float4 _270 = depth_tex.sample(depth_samp, _265, level(0.0));
            float _271 = _270.x;
            if (_235 ? (_271 == 1.0) : (_271 == 0.0))
            {
                _366 = _362;
                _365 = _361;
                continue;
            }
            float _289 = ((_235 ? _271 : (_35.near_z / _271)) - _253) / fast::max(_35.depth_sigma, 1.0000000116860974230803549289703e-07);
            float _300 = exp((-0.5) * ((float(_360 * _360) * 0.25) + (_289 * _289)));
            _366 = _362 + _300;
            _365 = _361 + (ao_tex.sample(ao_samp, _265, level(0.0)) * _300);
        }
        float4 _320 = _361 / float4(_362);
        float4 _228 = _320;
        float3 _325 = (_320.xyz * 2.0) - float3(1.0);
        _364 = float4(float3(0.5) + ((_325 * 0.5) * rsqrt(fast::max(dot(_325, _325), 9.9999999392252902907785028219223e-09))), _228.w);
        break;
    } while(false);
    out._entryPointOutput = _364;
    return out;
}
