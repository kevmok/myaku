#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SoftParticleFragUniform
{
    float4 depth;
    float4 inv_screen;
    float4 look;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 local [[user(locn0)]];
    float4 color [[user(locn1)]];
    float soft_fade [[user(locn2)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SoftParticleFragUniform& _121 [[buffer(0)]], texture2d<float> scene_depth [[texture(0)]], sampler scene_depth_samp [[sampler(0)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float _318 = length(in.local);
    float _320 = fwidth(_318);
    float _361 = fast::clamp(in.color.w * ((_121.look.z < 0.5) ? (exp(((-5.0) * _318) * _318) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, _318))) : ((_121.look.z < 1.5) ? (1.0 - smoothstep(0.0, 1.0, abs(in.local.x) + abs(in.local.y))) : (1.0 - smoothstep(0.0500000007450580596923828125, 0.0500000007450580596923828125 + fast::max(_320, 0.00999999977648258209228515625), abs(_318 - 0.7200000286102294921875))))), 0.0, 1.0);
    float _533;
    if (_121.depth.w > 0.5)
    {
        float4 _375 = scene_depth.sample(scene_depth_samp, (gl_FragCoord.xy * _121.inv_screen.xy), level(0.0));
        float _376 = _375.x;
        float3 _308 = _121.depth.xyz;
        float _529;
        do
        {
            if (_308.z > 0.5)
            {
                _529 = (_308.y - _376) / _308.x;
                break;
            }
            float _488 = _376 + _308.x;
            _529 = _308.y / ((_488 == 0.0) ? 1.0 : _488);
            break;
        } while(false);
        float3 _310 = _121.depth.xyz;
        float _530;
        do
        {
            if (_310.z > 0.5)
            {
                _530 = (_310.y - gl_FragCoord.z) / _310.x;
                break;
            }
            float _519 = gl_FragCoord.z + _310.x;
            _530 = _310.y / ((_519 == 0.0) ? 1.0 : _519);
            break;
        } while(false);
        float _401 = (((_121.depth.z > 0.5) || (_121.depth.x < 0.0)) ? (_376 == 1.0) : (_376 == 0.0)) ? fast::max(in.soft_fade, 1.0) : (_529 - _530);
        float _406 = fast::clamp(_401 / fast::max(in.soft_fade, 9.9999997473787516355514526367188e-06), 0.0, 1.0);
        float _423 = 0.5 * powr(fast::clamp(2.0 * ((_406 <= 0.5) ? _406 : (1.0 - _406)), 0.0, 1.0), (_121.look.w > 0.0) ? _121.look.w : 1.0);
        _533 = _361 * (((_121.depth.w > 1.5) && (in.soft_fade > 0.0)) ? ((_406 <= 0.5) ? _423 : (1.0 - _423)) : step(0.0, _401));
    }
    else
    {
        _533 = _361;
    }
    out._entryPointOutput = float4((in.color.xyz * _121.look.x) * _533, _533 * (1.0 - _121.look.y));
    return out;
}
