#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct DepthCutoutFragUniform
{
    float4 uv_transform;
    float4 uv_rot;
    float alpha_cutoff;
    uint reserved;
    float base_alpha;
    float pad;
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment void fs_main(fs_main_in in [[stage_in]], constant DepthCutoutFragUniform& _167 [[buffer(0)]], texture2d<float> albedo_tex [[texture(0)]], sampler albedo_samp [[sampler(0)]], float4 gl_FragCoord [[position]])
{
    float _398;
    if (_167.alpha_cutoff > 0.0)
    {
        float2 _239 = _167.uv_rot.xy;
        float2 _284 = in.uv * _167.uv_transform.zw;
        float2 _278 = _284;
        _398 = _167.base_alpha * albedo_tex.sample(albedo_samp, ((_167.uv_transform.xy + (_284 * _239.x)) + (float2(_278.y, -_278.x) * _239.y))).w;
    }
    else
    {
        _398 = _167.base_alpha;
    }
    float2 _244 = _167.uv_rot.zw;
    uint _313 = uint(_244.y);
    if (_167.alpha_cutoff > 0.0)
    {
        bool _319 = _398 >= _167.alpha_cutoff;
        bool _399;
        if ((_313 & 1u) != 0u)
        {
            float _325 = fwidth(_398);
            bool _400;
            if ((((_325 > 9.9999997473787516355514526367188e-06) && (_167.base_alpha >= _167.alpha_cutoff)) && (_398 > 0.0)) && (_398 < _167.base_alpha))
            {
                _400 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_398 - _167.alpha_cutoff) / _325) + 0.5, 0.0, 1.0);
            }
            else
            {
                _400 = _319;
            }
            _399 = _400;
        }
        else
        {
            _399 = _319;
        }
        if (!_399)
        {
            discard_fragment();
        }
    }
    if ((_244.x > 0.0) || ((_313 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _244.x) != ((_313 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
}
