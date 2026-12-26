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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant PostBrightUniform& _60 [[buffer(0)]], texture2d<float> scene [[texture(0)]], sampler scene_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float2 _190 = _60.inv_tex_size * 0.5;
    float2 _177 = _190;
    float3 _279 = fast::max(float3(0.0), scene.sample(scene_samp, (in.uv + _190), level(0.0)).xyz);
    float _283 = 1.0 / (1.0 + dot(_279, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)));
    float3 _302 = fast::max(float3(0.0), scene.sample(scene_samp, (in.uv - _190), level(0.0)).xyz);
    float _306 = 1.0 / (1.0 + dot(_302, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)));
    float3 _325 = fast::max(float3(0.0), scene.sample(scene_samp, (in.uv + float2(_177.x, -_177.y)), level(0.0)).xyz);
    float _329 = 1.0 / (1.0 + dot(_325, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)));
    float3 _348 = fast::max(float3(0.0), scene.sample(scene_samp, (in.uv + float2(-_177.x, _177.y)), level(0.0)).xyz);
    float _352 = 1.0 / (1.0 + dot(_348, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)));
    float4 _219 = ((float4(_279 * _283, _283) + float4(_302 * _306, _306)) + float4(_325 * _329, _329)) + float4(_348 * _352, _352);
    float4 _178 = _219;
    float3 _225 = _219.xyz / float3(_178.w);
    float3 _183 = _225;
    float _233 = fast::max(_183.x, fast::max(_183.y, _183.z));
    float _244 = fast::clamp((_233 - _60.threshold) + _60.knee, 0.0, 2.0 * _60.knee);
    out._entryPointOutput = float4((_225 * fast::max((_244 * _244) / fast::max(4.0 * _60.knee, 9.9999997473787516355514526367188e-06), _233 - _60.threshold)) / float3(fast::max(_233, 9.9999997473787516355514526367188e-06)), 1.0);
    return out;
}
