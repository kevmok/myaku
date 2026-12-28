#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct IdCutoutFragUniform
{
    float4 uv_transform;
    float4 uv_rot;
    float alpha_cutoff;
    uint object_id;
    float base_alpha;
    float pad;
};

struct fs_main_out
{
    uint _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant IdCutoutFragUniform& _167 [[buffer(0)]], texture2d<float> albedo_tex [[texture(0)]], sampler albedo_samp [[sampler(0)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float _409;
    if (_167.alpha_cutoff > 0.0)
    {
        float2 _247 = _167.uv_rot.xy;
        float2 _295 = in.uv * _167.uv_transform.zw;
        float2 _289 = _295;
        _409 = _167.base_alpha * albedo_tex.sample(albedo_samp, ((_167.uv_transform.xy + (_295 * _247.x)) + (float2(_289.y, -_289.x) * _247.y))).w;
    }
    else
    {
        _409 = _167.base_alpha;
    }
    float2 _252 = _167.uv_rot.zw;
    uint _324 = uint(_252.y);
    if (_167.alpha_cutoff > 0.0)
    {
        bool _330 = _409 >= _167.alpha_cutoff;
        bool _410;
        if ((_324 & 1u) != 0u)
        {
            float _336 = fwidth(_409);
            bool _411;
            if ((((_336 > 9.9999997473787516355514526367188e-06) && (_167.base_alpha >= _167.alpha_cutoff)) && (_409 > 0.0)) && (_409 < _167.base_alpha))
            {
                _411 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.yx + float2(17.0, 31.0)), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < fast::clamp(((_409 - _167.alpha_cutoff) / _336) + 0.5, 0.0, 1.0);
            }
            else
            {
                _411 = _330;
            }
            _410 = _411;
        }
        else
        {
            _410 = _330;
        }
        if (!_410)
        {
            discard_fragment();
        }
    }
    if ((_252.x > 0.0) || ((_324 & 2u) != 0u))
    {
        if ((fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125)))) < _252.x) != ((_324 & 2u) != 0u))
        {
            discard_fragment();
        }
    }
    out._entryPointOutput = _167.object_id;
    return out;
}
