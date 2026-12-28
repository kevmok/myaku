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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant ContactShadowUniform& _122 [[buffer(0)]], texture2d<float> depth_tex [[texture(0)]], texture2d<float> raw_tex [[texture(1)]], sampler depth_samp [[sampler(0)]], sampler raw_samp [[sampler(1)]])
{
    fs_main_out out = {};
    float4 _629;
    do
    {
        uint2 _451 = uint2(depth_tex.get_width(), depth_tex.get_height());
        float2 _466 = float2(float(_451.x), float(_451.y));
        float4 _349 = depth_tex.sample(depth_samp, ((floor(in.uv * _466) + float2(0.5)) / _466), level(0.0));
        float _350 = _349.x;
        if ((_122.projection.z != 0.0) ? (_350 == 1.0) : (_350 == 0.0))
        {
            _629 = float4(1.0);
            break;
        }
        float3 _492 = float3(_122.projection.zw, float(_122.projection.z != 0.0));
        float _615;
        do
        {
            if (_492.z > 0.5)
            {
                _615 = (_492.y - _350) / _492.x;
                break;
            }
            float _531 = _350 + _492.x;
            _615 = _492.y / ((_531 == 0.0) ? 1.0 : _531);
            break;
        } while(false);
        float _617;
        float _618;
        _618 = 0.0;
        _617 = 0.0;
        float _625;
        float _627;
        for (int _616 = -1; _616 <= 1; _618 = _627, _617 = _625, _616++)
        {
            _627 = _618;
            _625 = _617;
            float _631;
            float _632;
            for (int _619 = -1; _619 <= 1; _627 = _632, _625 = _631, _619++)
            {
                float2 _378 = in.uv + (float2(float(_619), float(_616)) * _122.contact_params.xy);
                if (any(_378 < float2(0.0)) || any(_378 > float2(1.0)))
                {
                    _632 = _627;
                    _631 = _625;
                    continue;
                }
                float4 _394 = depth_tex.sample(depth_samp, ((floor(_378 * _466) + float2(0.5)) / _466), level(0.0));
                float _395 = _394.x;
                if ((_122.projection.z != 0.0) ? (_395 == 1.0) : (_395 == 0.0))
                {
                    _632 = _627;
                    _631 = _625;
                    continue;
                }
                float3 _566 = float3(_122.projection.zw, float(_122.projection.z != 0.0));
                float _621;
                do
                {
                    if (_566.z > 0.5)
                    {
                        _621 = (_566.y - _395) / _566.x;
                        break;
                    }
                    float _605 = _395 + _566.x;
                    _621 = _566.y / ((_605 == 0.0) ? 1.0 : _605);
                    break;
                } while(false);
                float _408 = (_621 - _615) / (0.300000011920928955078125 * _122.contact_params.z);
                float _422 = float((2 - abs(_619)) * (2 - abs(_616))) * exp(((-0.5) * _408) * _408);
                _632 = _627 + _422;
                _631 = _625 + (_422 * raw_tex.sample(raw_samp, _378, level(0.0)).x);
            }
        }
        _629 = float4(_617 / fast::max(_618, 9.9999999747524270787835121154785e-07));
        break;
    } while(false);
    out._entryPointOutput = _629;
    return out;
}
