#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct Composite2DOutput
{
    float4 output_params;
    float4 red;
    float4 green;
    float4 blue;
};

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

fragment fs_main_out fs_main(constant Composite2DUniform& _307 [[buffer(0)]], constant Composite2DOutput& _286 [[buffer(1)]], texture2d<float> scene [[texture(0)]], texture2d<float> bloom [[texture(1)]], sampler scene_samp [[sampler(0)]], sampler bloom_samp [[sampler(1)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _875;
    do
    {
        float2 _549 = (gl_FragCoord.xy - _286.output_params.xy) / float2(_286.output_params.z);
        if (any(_549 < float2(0.0)) || any(_549 >= _307.logical.xy))
        {
            _875 = float4(0.0, 0.0, 0.0, 1.0);
            break;
        }
        float3 _575 = scene.sample(scene_samp, ((floor(_549) + float2(0.5)) / _307.logical.xy), level(0.0)).xyz;
        float3 _867;
        if ((_307.post.x > 0.0) && (_307.post.y > 0.0))
        {
            float2 _591 = float2(1.0) / fast::max(floor(_307.display.xy * 0.5), float2(1.0));
            float2 _596 = _549 / _307.logical.xy;
            float3 _866;
            _866 = float3(0.0);
            float3 _874;
            for (int _864 = -1; _864 <= 1; _866 = _874, _864++)
            {
                _874 = _866;
                float3 _633;
                for (int _872 = -1; _872 <= 1; _874 = _633, _872++)
                {
                    _633 = _874 + (bloom.sample(bloom_samp, (_596 + (float2(float(_872), float(_864)) * _591)), level(0.0)).xyz * (((2.0 - abs(float(_872))) * (2.0 - abs(float(_864)))) * 0.0625));
                }
            }
            float _644 = fast::min(_307.post.x, 1.0);
            _867 = (_575 * (1.0 - _644)) + (_866 * (_644 / _307.post.y));
        }
        else
        {
            _867 = _575;
        }
        float3 _661 = fast::max(_867 * _307.post.z, float3(0.0));
        float3 _869;
        if (_307.logical.w < 0.5)
        {
            float3 _716 = fast::clamp((log2(fast::max((_661 * float3x3(float3(0.627399981021881103515625, 0.329299986362457275390625, 0.0432999990880489349365234375), float3(0.069099999964237213134765625, 0.91949999332427978515625, 0.011300000362098217010498046875), float3(0.01640000008046627044677734375, 0.087999999523162841796875, 0.895600020885467529296875))) * float3x3(float3(0.856627166271209716796875, 0.095121242105960845947265625, 0.048251606523990631103515625), float3(0.13731896877288818359375, 0.761241972446441650390625, 0.101439036428928375244140625), float3(0.1118982136249542236328125, 0.076799415051937103271484375, 0.811302363872528076171875)), float3(1.0000000133514319600180897396058e-10))) + float3(12.47393035888671875)) * float3(0.0606060661375522613525390625), float3(0.0), float3(1.0));
            float3 _719 = _716 * _716;
            float3 _722 = _719 * _719;
            _869 = powr(fast::max(((((((((_722 * 15.5) * _719) - ((_722 * 40.1399993896484375) * _716)) + (_722 * 31.95999908447265625)) - ((_719 * 6.868000030517578125) * _716)) + (_719 * 0.4298000037670135498046875)) + (_716 * 0.119099996984004974365234375)) - float3(0.002319999970495700836181640625)) * float3x3(float3(1.12710058689117431640625, -0.1106066405773162841796875, -0.016493938863277435302734375), float3(-0.14132976531982421875, 1.15782368183135986328125, -0.016493938863277435302734375), float3(-0.14132976531982421875, -0.1106066405773162841796875, 1.251936435699462890625)), float3(0.0)), float3(2.2000000476837158203125)) * float3x3(float3(1.660500049591064453125, -0.5875999927520751953125, -0.072800002992153167724609375), float3(-0.124600000679492950439453125, 1.1328999996185302734375, -0.008299999870359897613525390625), float3(-0.01820000074803829193115234375, -0.100599996745586395263671875, 1.1187000274658203125));
        }
        else
        {
            float3 _870;
            if (_307.logical.w < 1.5)
            {
                float3 _530 = _661;
                float3 _868;
                do
                {
                    float _769 = fast::min(_530.x, fast::min(_530.y, _530.z));
                    _530 -= float3((_769 < 0.07999999821186065673828125) ? (_769 - ((6.25 * _769) * _769)) : 0.039999999105930328369140625);
                    float _789 = fast::max(_530.x, fast::max(_530.y, _530.z));
                    if (_789 < 0.7599999904632568359375)
                    {
                        _868 = _530;
                        break;
                    }
                    float _798 = 1.0 - (0.057599999010562896728515625 / (_789 - 0.519999980926513671875));
                    _868 = mix(_530 * (_798 / _789), float3(_798), float3(1.0 - (1.0 / (1.0 + (0.1500000059604644775390625 * (_789 - _798))))));
                    break;
                } while(false);
                _870 = _868;
            }
            else
            {
                _870 = _661;
            }
            _869 = _870;
        }
        float3 _680 = fast::clamp(_869, float3(0.0), float3(1.0));
        float3 _834 = fast::clamp(float3(dot(_286.red.xyz, _680), dot(_286.green.xyz, _680), dot(_286.blue.xyz, _680)), float3(0.0), float3(1.0));
        float3 _871;
        do
        {
            if (_286.output_params.w < 0.5)
            {
                _871 = _834;
                break;
            }
            float3 _850 = fast::clamp(_834, float3(0.0), float3(1.0));
            _871 = mix(_850 * 12.9200000762939453125, (powr(_850, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _850));
            break;
        } while(false);
        _875 = float4(_871, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _875;
    return out;
}
