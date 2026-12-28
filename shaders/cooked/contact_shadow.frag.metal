#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct ContactShadowUniform
{
    float4 projection;
    float4 light_ray;
    float4 contact_params;
};

constant float4 _921 = {};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant ContactShadowUniform& _148 [[buffer(0)]], texture2d<float> depth_tex [[texture(0)]], sampler depth_samp [[sampler(0)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _917;
    do
    {
        bool _691 = _148.projection.z != 0.0;
        uint2 _692 = uint2(depth_tex.get_width(), depth_tex.get_height());
        float2 _707 = float2(float(_692.x), float(_692.y));
        float2 _721 = (fast::clamp((floor(gl_FragCoord.xy) * 2.0) + float2(1.0), float2(0.0), _707 - float2(1.0)) + float2(0.5)) / _707;
        float4 _514 = depth_tex.sample(depth_samp, _721, level(0.0));
        float _515 = _514.x;
        if (_691 ? (_515 == 1.0) : (_515 == 0.0))
        {
            _917 = float4(1.0);
            break;
        }
        float2 _476 = float2(1.0) / _707;
        float2 _526 = float2(_476.x, 0.0);
        float _743 = _515 - depth_tex.sample(depth_samp, (_721 - _526), level(0.0)).x;
        float _753 = depth_tex.sample(depth_samp, (_721 + _526), level(0.0)).x - _515;
        float2 _532 = float2(0.0, _476.y);
        float _775 = _515 - depth_tex.sample(depth_samp, (_721 - _532), level(0.0)).x;
        float _785 = depth_tex.sample(depth_samp, (_721 + _532), level(0.0)).x - _515;
        float2 _536 = float2((abs(_743) < abs(_753)) ? _743 : _753, (abs(_775) < abs(_785)) ? _775 : _785);
        float3 _795 = float3(_148.projection.zw, float(_148.projection.z != 0.0));
        float _907;
        do
        {
            if (_795.z > 0.5)
            {
                _907 = (_795.y - _515) / _795.x;
                break;
            }
            float _834 = _515 + _795.x;
            _907 = _795.y / ((_834 == 0.0) ? 1.0 : _834);
            break;
        } while(false);
        float _560 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float3 _567 = _148.light_ray.xyz * (_148.light_ray.w * 0.083333335816860198974609375);
        float3 _490 = float3((((_721 * float2(2.0, -2.0)) + float2(-1.0, 1.0)) * (_691 ? 1.0 : _907)) / _148.projection.xy, -_907) + (_567 * (0.5 + _560));
        float _582 = _691 ? (_148.projection.w / _148.projection.z) : _148.projection.w;
        int _908;
        _908 = 0;
        bool _912;
        float4 _918;
        for (;;)
        {
            if (_908 < 12)
            {
                if ((-_490.z) <= _582)
                {
                    _918 = _921;
                    _912 = false;
                    break;
                }
                float2 _610 = float2(0.5) + (((float2(0.5, -0.5) * _490.xy) * _148.projection.xy) / float2(_691 ? 1.0 : (-_490.z)));
                if (any(_610 <= float2(0.0)) || any(_610 >= float2(1.0)))
                {
                    _918 = _921;
                    _912 = false;
                    break;
                }
                float4 _624 = depth_tex.sample(depth_samp, _610, level(0.0));
                float _625 = _624.x;
                if (_691 ? (_625 == 1.0) : (_625 == 0.0))
                {
                    int _678 = _908 + 1;
                    float3 _680 = _490;
                    _490 = _680 + _567;
                    _908 = _678;
                    continue;
                }
                float _640 = _625 + dot(_536, fract(_610 * _707) - float2(0.5));
                if ((_640 <= 0.0) || (_640 >= 1.0))
                {
                    int _678 = _908 + 1;
                    float3 _680 = _490;
                    _490 = _680 + _567;
                    _908 = _678;
                    continue;
                }
                float3 _858 = float3(_148.projection.zw, float(_148.projection.z != 0.0));
                float _909;
                do
                {
                    if (_858.z > 0.5)
                    {
                        _909 = (_858.y - _640) / _858.x;
                        break;
                    }
                    float _897 = _640 + _858.x;
                    _909 = _858.y / ((_897 == 0.0) ? 1.0 : _897);
                    break;
                } while(false);
                float _653 = (-_490.z) - _909;
                if ((_653 > 0.00200000009499490261077880859375) && (_653 < _148.contact_params.z))
                {
                    _918 = float4(1.0 - ((1.0 - smoothstep(0.64999997615814208984375, 1.0, (float(_908) + _560) * 0.083333335816860198974609375)) * _148.contact_params.w));
                    _912 = true;
                    break;
                }
                int _678 = _908 + 1;
                float3 _680 = _490;
                _490 = _680 + _567;
                _908 = _678;
                continue;
            }
            else
            {
                _918 = _921;
                _912 = false;
                break;
            }
        }
        if (_912)
        {
            _917 = _918;
            break;
        }
        _917 = float4(1.0);
        break;
    } while(false);
    out._entryPointOutput = _917;
    return out;
}
