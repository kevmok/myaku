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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SsaoBlurUniform& _89 [[buffer(0)]], texture2d<float> ao_tex [[texture(0)]], texture2d<float> depth_tex [[texture(1)]], sampler ao_samp [[sampler(0)]], sampler depth_samp [[sampler(1)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _497;
    do
    {
        uint2 _281 = uint2(depth_tex.get_width(), depth_tex.get_height());
        float2 _320 = float2(float(_281.x), float(_281.y));
        float2 _323 = floor(gl_FragCoord.xy);
        float2 _326 = sign(_89.texel_dir);
        bool _329 = _89.near_z == 0.0;
        float4 _336 = depth_tex.sample(depth_samp, ((fast::clamp((_323 * 2.0) + float2(1.0), float2(0.0), _320 - float2(1.0)) + float2(0.5)) / _320), level(0.0));
        float _337 = _336.x;
        if (_329 ? (_337 == 1.0) : (_337 == 0.0))
        {
            _497 = float4(0.5, 0.5, 1.0, 1.0);
            break;
        }
        float _349 = _329 ? _337 : (_89.near_z / _337);
        float4 _494;
        float _495;
        _495 = 0.0;
        _494 = float4(0.0);
        float4 _498;
        float _499;
        for (int _493 = -4; _493 <= 4; _495 = _499, _494 = _498, _493++)
        {
            float4 _373 = depth_tex.sample(depth_samp, ((fast::clamp(((_323 + (_326 * float(_493))) * 2.0) + float2(1.0), float2(0.0), _320 - float2(1.0)) + float2(0.5)) / _320), level(0.0));
            float _374 = _373.x;
            if (_329 ? (_374 == 1.0) : (_374 == 0.0))
            {
                _499 = _495;
                _498 = _494;
                continue;
            }
            float _392 = ((_329 ? _374 : (_89.near_z / _374)) - _349) / fast::max(_89.depth_sigma, 1.0000000116860974230803549289703e-07);
            float _403 = exp((-0.5) * ((float(_493 * _493) * 0.25) + (_392 * _392)));
            _499 = _495 + _403;
            _498 = _494 + (ao_tex.sample(ao_samp, (in.uv + (_89.texel_dir * float(_493))), level(0.0)) * _403);
        }
        float4 _423 = _494 / float4(_495);
        float4 _305 = _423;
        float3 _428 = (_423.xyz * 2.0) - float3(1.0);
        _497 = float4(float3(0.5) + ((_428 * 0.5) * rsqrt(fast::max(dot(_428, _428), 9.9999999392252902907785028219223e-09))), _305.w);
        break;
    } while(false);
    out._entryPointOutput = _497;
    return out;
}
