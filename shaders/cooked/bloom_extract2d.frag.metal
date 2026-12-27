#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Composite2DUniform
{
    float4 ambient_ao;
    float4 logical;
    float4 display;
    float4 post;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant Composite2DUniform& _50 [[buffer(0)]], texture2d<float> scene [[texture(0)]], sampler scene_samp [[sampler(0)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _404 = (gl_FragCoord.xy * _50.display.xy) / fast::max(floor(_50.display.xy * 0.5), float2(1.0));
    float2 _478 = _404 + float2(-2.5);
    float2 _480 = floor(_478);
    float2 _494 = floor((fast::clamp(_480, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float2 _543 = _404 + float2(-0.5, -2.5);
    float2 _545 = floor(_543);
    float2 _559 = floor((fast::clamp(_545, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float3 _595 = scene.sample(scene_samp, (((_559 + float2(0.5)) + ((floor((fast::clamp(_545 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _559) * (_543 - _545))) / _50.logical.xy), level(0.0)).xyz;
    float2 _608 = _404 + float2(1.5, -2.5);
    float2 _610 = floor(_608);
    float2 _624 = floor((fast::clamp(_610, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float2 _673 = _404 + float2(-2.5, -0.5);
    float2 _675 = floor(_673);
    float2 _689 = floor((fast::clamp(_675, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float3 _725 = scene.sample(scene_samp, (((_689 + float2(0.5)) + ((floor((fast::clamp(_675 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _689) * (_673 - _675))) / _50.logical.xy), level(0.0)).xyz;
    float2 _738 = _404 - float2(0.5);
    float2 _740 = floor(_738);
    float2 _754 = floor((fast::clamp(_740, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float3 _790 = scene.sample(scene_samp, (((_754 + float2(0.5)) + ((floor((fast::clamp(_740 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _754) * (_738 - _740))) / _50.logical.xy), level(0.0)).xyz;
    float2 _803 = _404 + float2(1.5, -0.5);
    float2 _805 = floor(_803);
    float2 _819 = floor((fast::clamp(_805, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float3 _855 = scene.sample(scene_samp, (((_819 + float2(0.5)) + ((floor((fast::clamp(_805 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _819) * (_803 - _805))) / _50.logical.xy), level(0.0)).xyz;
    float2 _868 = _404 + float2(-2.5, 1.5);
    float2 _870 = floor(_868);
    float2 _884 = floor((fast::clamp(_870, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float2 _933 = _404 + float2(-0.5, 1.5);
    float2 _935 = floor(_933);
    float2 _949 = floor((fast::clamp(_935, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float3 _985 = scene.sample(scene_samp, (((_949 + float2(0.5)) + ((floor((fast::clamp(_935 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _949) * (_933 - _935))) / _50.logical.xy), level(0.0)).xyz;
    float2 _998 = _404 + float2(1.5);
    float2 _1000 = floor(_998);
    float2 _1014 = floor((fast::clamp(_1000, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float2 _1063 = _404 + float2(-1.5);
    float2 _1065 = floor(_1063);
    float2 _1079 = floor((fast::clamp(_1065, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float2 _1128 = _404 + float2(0.5, -1.5);
    float2 _1130 = floor(_1128);
    float2 _1144 = floor((fast::clamp(_1130, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float2 _1193 = _404 + float2(-1.5, 0.5);
    float2 _1195 = floor(_1193);
    float2 _1209 = floor((fast::clamp(_1195, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float2 _1258 = _404 + float2(0.5);
    float2 _1260 = floor(_1258);
    float2 _1274 = floor((fast::clamp(_1260, float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z));
    float3 _1321 = ((scene.sample(scene_samp, (((_1079 + float2(0.5)) + ((floor((fast::clamp(_1065 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _1079) * (_1063 - _1065))) / _50.logical.xy), level(0.0)).xyz + scene.sample(scene_samp, (((_1144 + float2(0.5)) + ((floor((fast::clamp(_1130 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _1144) * (_1128 - _1130))) / _50.logical.xy), level(0.0)).xyz) + scene.sample(scene_samp, (((_1209 + float2(0.5)) + ((floor((fast::clamp(_1195 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _1209) * (_1193 - _1195))) / _50.logical.xy), level(0.0)).xyz) + scene.sample(scene_samp, (((_1274 + float2(0.5)) + ((floor((fast::clamp(_1260 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _1274) * (_1258 - _1260))) / _50.logical.xy), level(0.0)).xyz;
    float3 _1322 = _1321 * 0.25;
    float _1328 = 0.5 / (1.0 + fast::max(dot(_1322, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), 0.0));
    float3 _1348 = (((scene.sample(scene_samp, (((_494 + float2(0.5)) + ((floor((fast::clamp(_480 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _494) * (_478 - _480))) / _50.logical.xy), level(0.0)).xyz + _595) + _725) + _790) * 0.25;
    float _1354 = 0.125 / (1.0 + fast::max(dot(_1348, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), 0.0));
    float3 _1374 = (((_595 + scene.sample(scene_samp, (((_624 + float2(0.5)) + ((floor((fast::clamp(_610 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _624) * (_608 - _610))) / _50.logical.xy), level(0.0)).xyz) + _790) + _855) * 0.25;
    float _1380 = 0.125 / (1.0 + fast::max(dot(_1374, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), 0.0));
    float3 _1400 = (((_725 + _790) + scene.sample(scene_samp, (((_884 + float2(0.5)) + ((floor((fast::clamp(_870 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _884) * (_868 - _870))) / _50.logical.xy), level(0.0)).xyz) + _985) * 0.25;
    float _1406 = 0.125 / (1.0 + fast::max(dot(_1400, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), 0.0));
    float3 _1426 = (((_790 + _855) + _985) + scene.sample(scene_samp, (((_1014 + float2(0.5)) + ((floor((fast::clamp(_1000 + float2(1.0), float2(0.0), _50.display.xy - float2(1.0)) + float2(0.5)) / float2(_50.logical.z)) - _1014) * (_998 - _1000))) / _50.logical.xy), level(0.0)).xyz) * 0.25;
    float _1432 = 0.125 / (1.0 + fast::max(dot(_1426, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), 0.0));
    float4 _455 = (((float4(_1322 * _1328, _1328) + float4(_1348 * _1354, _1354)) + float4(_1374 * _1380, _1380)) + float4(_1400 * _1406, _1406)) + float4(_1426 * _1432, _1432);
    float4 _352 = _455;
    out._entryPointOutput = float4(_455.xyz / float3(_352.w), 1.0);
    return out;
}
