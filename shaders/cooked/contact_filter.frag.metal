#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct ContactShadowUniform
{
    float4 projection;
    float4 light_ray;
    float4 contact_params;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant ContactShadowUniform& _130 [[buffer(0)]], texture2d<float> depth_tex [[texture(0)]], texture2d<float> raw_tex [[texture(1)]], sampler depth_samp [[sampler(0)]], sampler raw_samp [[sampler(1)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _669;
    do
    {
        uint2 _483 = uint2(depth_tex.get_width(), depth_tex.get_height());
        float2 _498 = float2(float(_483.x), float(_483.y));
        float4 _373 = depth_tex.sample(depth_samp, ((fast::clamp((floor(gl_FragCoord.xy) * 2.0) + float2(1.0), float2(0.0), _498 - float2(1.0)) + float2(0.5)) / _498), level(0.0));
        float _374 = _373.x;
        if ((_130.projection.z != 0.0) ? (_374 == 1.0) : (_374 == 0.0))
        {
            _669 = float4(1.0);
            break;
        }
        float3 _528 = float3(_130.projection.zw, float(_130.projection.z != 0.0));
        float _655;
        do
        {
            if (_528.z > 0.5)
            {
                _655 = (_528.y - _374) / _528.x;
                break;
            }
            float _567 = _374 + _528.x;
            _655 = _528.y / ((_567 == 0.0) ? 1.0 : _567);
            break;
        } while(false);
        float _657;
        float _658;
        _658 = 0.0;
        _657 = 0.0;
        float _665;
        float _667;
        for (int _656 = -1; _656 <= 1; _658 = _667, _657 = _665, _656++)
        {
            _667 = _658;
            _665 = _657;
            float _671;
            float _672;
            for (int _659 = -1; _659 <= 1; _667 = _672, _665 = _671, _659++)
            {
                float2 _402 = in.uv + (float2(float(_659), float(_656)) * _130.contact_params.xy);
                if (any(_402 < float2(0.0)) || any(_402 > float2(1.0)))
                {
                    _672 = _667;
                    _671 = _665;
                    continue;
                }
                float4 _426 = depth_tex.sample(depth_samp, ((fast::clamp(((floor(gl_FragCoord.xy) + float2(float(_659), float(_656))) * 2.0) + float2(1.0), float2(0.0), _498 - float2(1.0)) + float2(0.5)) / _498), level(0.0));
                float _427 = _426.x;
                if ((_130.projection.z != 0.0) ? (_427 == 1.0) : (_427 == 0.0))
                {
                    _672 = _667;
                    _671 = _665;
                    continue;
                }
                float3 _606 = float3(_130.projection.zw, float(_130.projection.z != 0.0));
                float _661;
                do
                {
                    if (_606.z > 0.5)
                    {
                        _661 = (_606.y - _427) / _606.x;
                        break;
                    }
                    float _645 = _427 + _606.x;
                    _661 = _606.y / ((_645 == 0.0) ? 1.0 : _645);
                    break;
                } while(false);
                float _440 = (_661 - _655) / (0.300000011920928955078125 * _130.contact_params.z);
                float _454 = float((2 - abs(_659)) * (2 - abs(_656))) * exp(((-0.5) * _440) * _440);
                _672 = _667 + _454;
                _671 = _665 + (_454 * raw_tex.sample(raw_samp, _402, level(0.0)).x);
            }
        }
        _669 = float4(_657 / fast::max(_658, 9.9999999747524270787835121154785e-07));
        break;
    } while(false);
    out._entryPointOutput = _669;
    return out;
}
