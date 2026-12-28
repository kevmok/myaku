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

struct Composite2DOutput
{
    float4 output_params;
    float4 red;
    float4 green;
    float4 blue;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant Composite2DUniform& _286 [[buffer(0)]], constant Composite2DOutput& _444 [[buffer(1)]], texture2d<float> scene [[texture(0)]], texture2d<float> bloom [[texture(1)]], sampler scene_samp [[sampler(0)]], sampler bloom_samp [[sampler(1)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float3 _528 = scene.sample(scene_samp, ((floor(gl_FragCoord.xy / float2(_286.logical.z)) + float2(0.5)) / _286.logical.xy), level(0.0)).xyz;
    float3 _819;
    if ((_286.post.x > 0.0) && (_286.post.y > 0.0))
    {
        float2 _544 = float2(1.0) / fast::max(floor(_286.display.xy * 0.5), float2(1.0));
        float2 _550 = gl_FragCoord.xy * _286.display.zw;
        float3 _818;
        _818 = float3(0.0);
        float3 _826;
        for (int _816 = -1; _816 <= 1; _818 = _826, _816++)
        {
            _826 = _818;
            float3 _587;
            for (int _824 = -1; _824 <= 1; _826 = _587, _824++)
            {
                _587 = _826 + (bloom.sample(bloom_samp, (_550 + (float2(float(_824), float(_816)) * _544)), level(0.0)).xyz * (((2.0 - abs(float(_824))) * (2.0 - abs(float(_816)))) * 0.0625));
            }
        }
        float _598 = fast::min(_286.post.x, 1.0);
        _819 = (_528 * (1.0 - _598)) + (_818 * (_598 / _286.post.y));
    }
    else
    {
        _819 = _528;
    }
    float3 _615 = fast::max(_819 * _286.post.z, float3(0.0));
    float3 _821;
    if (_286.logical.w < 0.5)
    {
        float3 _668 = fast::clamp((log2(fast::max((_615 * float3x3(float3(0.627399981021881103515625, 0.329299986362457275390625, 0.0432999990880489349365234375), float3(0.069099999964237213134765625, 0.91949999332427978515625, 0.011300000362098217010498046875), float3(0.01640000008046627044677734375, 0.087999999523162841796875, 0.895600020885467529296875))) * float3x3(float3(0.856627166271209716796875, 0.095121242105960845947265625, 0.048251606523990631103515625), float3(0.13731896877288818359375, 0.761241972446441650390625, 0.101439036428928375244140625), float3(0.1118982136249542236328125, 0.076799415051937103271484375, 0.811302363872528076171875)), float3(1.0000000133514319600180897396058e-10))) + float3(12.47393035888671875)) * float3(0.0606060661375522613525390625), float3(0.0), float3(1.0));
        float3 _671 = _668 * _668;
        float3 _674 = _671 * _671;
        _821 = powr(fast::max(((((((((_674 * 15.5) * _671) - ((_674 * 40.1399993896484375) * _668)) + (_674 * 31.95999908447265625)) - ((_671 * 6.868000030517578125) * _668)) + (_671 * 0.4298000037670135498046875)) + (_668 * 0.119099996984004974365234375)) - float3(0.002319999970495700836181640625)) * float3x3(float3(1.12710058689117431640625, -0.1106066405773162841796875, -0.016493938863277435302734375), float3(-0.14132976531982421875, 1.15782368183135986328125, -0.016493938863277435302734375), float3(-0.14132976531982421875, -0.1106066405773162841796875, 1.251936435699462890625)), float3(0.0)), float3(2.2000000476837158203125)) * float3x3(float3(1.660500049591064453125, -0.5875999927520751953125, -0.072800002992153167724609375), float3(-0.124600000679492950439453125, 1.1328999996185302734375, -0.008299999870359897613525390625), float3(-0.01820000074803829193115234375, -0.100599996745586395263671875, 1.1187000274658203125));
    }
    else
    {
        float3 _822;
        if (_286.logical.w < 1.5)
        {
            float3 _501 = _615;
            float3 _820;
            do
            {
                float _721 = fast::min(_501.x, fast::min(_501.y, _501.z));
                _501 -= float3((_721 < 0.07999999821186065673828125) ? (_721 - ((6.25 * _721) * _721)) : 0.039999999105930328369140625);
                float _741 = fast::max(_501.x, fast::max(_501.y, _501.z));
                if (_741 < 0.7599999904632568359375)
                {
                    _820 = _501;
                    break;
                }
                float _750 = 1.0 - (0.057599999010562896728515625 / (_741 - 0.519999980926513671875));
                _820 = mix(_501 * (_750 / _741), float3(_750), float3(1.0 - (1.0 / (1.0 + (0.1500000059604644775390625 * (_741 - _750))))));
                break;
            } while(false);
            _822 = _820;
        }
        else
        {
            _822 = _615;
        }
        _821 = _822;
    }
    float3 _634 = fast::clamp(_821, float3(0.0), float3(1.0));
    float3 _786 = fast::clamp(float3(dot(_444.red.xyz, _634), dot(_444.green.xyz, _634), dot(_444.blue.xyz, _634)), float3(0.0), float3(1.0));
    float3 _823;
    do
    {
        if (_444.output_params.w < 0.5)
        {
            _823 = _786;
            break;
        }
        float3 _802 = fast::clamp(_786, float3(0.0), float3(1.0));
        _823 = mix(_802 * 12.9200000762939453125, (powr(_802, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _802));
        break;
    } while(false);
    out._entryPointOutput = float4(_823, 1.0);
    return out;
}
