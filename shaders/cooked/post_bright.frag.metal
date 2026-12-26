#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct PostBrightUniform
{
    float2 inv_tex_size;
    float threshold;
    float knee;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PostBrightUniform& _59 [[buffer(0)]], texture2d<float> scene [[texture(0)]], sampler scene_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _627;
    do
    {
        if (_59.threshold < 0.0)
        {
            float4 _294 = float4(0.0);
            for (int _625 = -2; _625 <= 2; _625 += 2)
            {
                for (int _630 = -2; _630 <= 2; _630 += 2)
                {
                    float3 _497 = fast::max(float3(0.0), scene.sample(scene_samp, (in.uv + (_59.inv_tex_size * float2(float(_630), float(_625)))), level(0.0)).xyz);
                    float _501 = 1.0 / (1.0 + dot(_497, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)));
                    _294 += (float4(_497 * _501, _501) * (float(((_630 == 0) ? 2 : 1) * ((_625 == 0) ? 2 : 1)) * 0.03125));
                }
            }
            for (int _626 = -1; _626 <= 1; _626 += 2)
            {
                for (int _628 = -1; _628 <= 1; _628 += 2)
                {
                    float3 _520 = fast::max(float3(0.0), scene.sample(scene_samp, (in.uv + (_59.inv_tex_size * float2(float(_628), float(_626)))), level(0.0)).xyz);
                    float _524 = 1.0 / (1.0 + dot(_520, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)));
                    _294 += (float4(_520 * _524, _524) * 0.125);
                }
            }
            _627 = float4(_294.xyz / float3(fast::max(_294.w, 9.9999999392252902907785028219223e-09)), 1.0);
            break;
        }
        float2 _406 = _59.inv_tex_size * 0.5;
        float2 _302 = _406;
        float3 _543 = fast::max(float3(0.0), scene.sample(scene_samp, (in.uv + _406), level(0.0)).xyz);
        float _547 = 1.0 / (1.0 + dot(_543, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)));
        float3 _566 = fast::max(float3(0.0), scene.sample(scene_samp, (in.uv - _406), level(0.0)).xyz);
        float _570 = 1.0 / (1.0 + dot(_566, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)));
        float3 _589 = fast::max(float3(0.0), scene.sample(scene_samp, (in.uv + float2(_302.x, -_302.y)), level(0.0)).xyz);
        float _593 = 1.0 / (1.0 + dot(_589, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)));
        float3 _612 = fast::max(float3(0.0), scene.sample(scene_samp, (in.uv + float2(-_302.x, _302.y)), level(0.0)).xyz);
        float _616 = 1.0 / (1.0 + dot(_612, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)));
        float4 _435 = ((float4(_543 * _547, _547) + float4(_566 * _570, _570)) + float4(_589 * _593, _593)) + float4(_612 * _616, _616);
        float4 _303 = _435;
        float3 _441 = _435.xyz / float3(_303.w);
        float3 _308 = _441;
        float _449 = fast::max(_308.x, fast::max(_308.y, _308.z));
        float _460 = fast::clamp((_449 - _59.threshold) + _59.knee, 0.0, 2.0 * _59.knee);
        _627 = float4((_441 * fast::max((_460 * _460) / fast::max(4.0 * _59.knee, 9.9999997473787516355514526367188e-06), _449 - _59.threshold)) / float3(fast::max(_449, 9.9999997473787516355514526367188e-06)), 1.0);
        break;
    } while(false);
    out._entryPointOutput = _627;
    return out;
}
