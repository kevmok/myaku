#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SsaoUniform
{
    float4x4 proj;
    float4x4 inv_proj;
    float4 screen_size_inv;
    float radius;
    float bias0;
    float strength;
    uint sample_count;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant SsaoUniform& _96 [[buffer(0)]], texture2d<float> depth_tex [[texture(0)]], sampler depth_samp [[sampler(0)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _1291;
    do
    {
        float2 _689 = floor(gl_FragCoord.xy);
        float2 _1023 = (fast::clamp((_689 * 2.0) + float2(1.0), float2(0.0), _96.screen_size_inv.xy - float2(1.0)) + float2(0.5)) / _96.screen_size_inv.xy;
        float4 _699 = depth_tex.sample(depth_samp, _1023, level(0.0));
        float _700 = _699.x;
        float4 _1036 = _96.inv_proj * float4((_1023 * float2(2.0, -2.0)) + float2(-1.0, 1.0), _700, 1.0);
        float4 _1024 = _1036;
        float3 _1046 = _1036.xyz / float3((_1024.w == 0.0) ? 1.0 : _1024.w);
        float3 _639 = _1046;
        float3 _705 = dfdx(_1046);
        float3 _707 = dfdy(_1046);
        float3 _708 = cross(_705, _707);
        bool _711 = _96.proj[3u][3] > 0.0;
        if (((_711 ? (_700 == 1.0) : (_700 == 0.0)) || (dot(_708, _708) < 9.9999996826552253889678874634872e-21)) || (_96.radius <= 0.0))
        {
            _1291 = float4(0.5, 0.5, 1.0, 1.0);
            break;
        }
        float3 _727 = _639;
        float3 _731 = select(fast::normalize(-_727), float3(0.0, 0.0, 1.0), bool3(_711));
        float3 _733 = fast::normalize(_708);
        float3 _1279;
        if (dot(_733, _731) < 0.0)
        {
            _1279 = -_733;
        }
        else
        {
            _1279 = _733;
        }
        _639.z *= 0.999989986419677734375;
        float _750 = fract(52.98291778564453125 * fract(dot(_689, float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _753 = _96.radius * 1.4570000171661376953125;
        float _768 = (((_96.radius * 0.72850000858306884765625) * _96.screen_size_inv.y) * _96.proj[1u][1]) / (_711 ? 1.0 : fast::max(0.001000000047497451305389404296875, -_639.z));
        float _1275;
        float _1276;
        float3 _1277;
        _1277 = float3(0.0);
        _1276 = 0.0;
        _1275 = 0.0;
        float _907;
        float _917;
        float3 _979;
        for (int _1274 = 0; _1274 < 3; _1277 = _979, _1276 = _917, _1275 = _907, _1274++)
        {
            float _778 = (float(_1274) + _750) * 1.0471975803375244140625;
            float3 _783 = float3(cos(_778), sin(_778), 0.0);
            float3 _791 = fast::normalize(_783 - (_731 * dot(_783, _731)));
            float3 _794 = cross(_791, _731);
            float3 _801 = _1279 - (_794 * dot(_794, _1279));
            float _803 = length(_801);
            float _810 = fast::clamp(dot(_801, _731) / fast::max(_803, 9.9999997473787516355514526367188e-06), 0.0, 1.0);
            float _817 = sign(dot(_791, _801)) * acos(_810);
            float2 _821 = cos(float2(_817) + float2(-1.57079637050628662109375, 1.57079637050628662109375));
            float2 _662 = _821;
            float2 _663 = _821;
            for (int _1280 = 0; _1280 < 4; _1280++)
            {
                float _831 = (float(_1280) + 0.5) * 0.25;
                float2 _846 = rint((_783.xy * float2(1.0, -1.0)) * fast::max(1.5, (_768 * _831) * _831)) * _96.screen_size_inv.zw;
                float2 _851 = _1023 - _846;
                float _1286;
                do
                {
                    if (any(_851 < float2(0.0)) || any(_851 > float2(1.0)))
                    {
                        _1286 = _662.x;
                        break;
                    }
                    float4 _1088 = depth_tex.sample(depth_samp, _851, level(0.0));
                    float _1089 = _1088.x;
                    if ((_96.proj[3u][3] > 0.0) ? (_1089 == 1.0) : (_1089 == 0.0))
                    {
                        _1286 = _662.x;
                        break;
                    }
                    float4 _1151 = _96.inv_proj * float4((_851 * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1089, 1.0);
                    float4 _1139 = _1151;
                    float3 _1103 = (_1151.xyz / float3((_1139.w == 0.0) ? 1.0 : _1139.w)) - _639;
                    if (dot(_1279, _1103) <= 0.00019999999494757503271102905273438)
                    {
                        _1286 = _662.x;
                        break;
                    }
                    float _1113 = fast::max(9.9999999747524270787835121154785e-07, length(_1103));
                    _1286 = mix(_662.x, dot(_731, _1103) / _1113, fast::clamp((_753 - _1113) / (_96.radius * 0.896055042743682861328125), 0.0, 1.0));
                    break;
                } while(false);
                _663.x = fast::max(_663.x, _1286);
                float2 _865 = _1023 + _846;
                float _1288;
                do
                {
                    if (any(_865 < float2(0.0)) || any(_865 > float2(1.0)))
                    {
                        _1288 = _662.y;
                        break;
                    }
                    float4 _1195 = depth_tex.sample(depth_samp, _865, level(0.0));
                    float _1196 = _1195.x;
                    if ((_96.proj[3u][3] > 0.0) ? (_1196 == 1.0) : (_1196 == 0.0))
                    {
                        _1288 = _662.y;
                        break;
                    }
                    float4 _1258 = _96.inv_proj * float4((_865 * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1196, 1.0);
                    float4 _1246 = _1258;
                    float3 _1210 = (_1258.xyz / float3((_1246.w == 0.0) ? 1.0 : _1246.w)) - _639;
                    if (dot(_1279, _1210) <= 0.00019999999494757503271102905273438)
                    {
                        _1288 = _662.y;
                        break;
                    }
                    float _1220 = fast::max(9.9999999747524270787835121154785e-07, length(_1210));
                    _1288 = mix(_662.y, dot(_731, _1210) / _1220, fast::clamp((_753 - _1220) / (_96.radius * 0.896055042743682861328125), 0.0, 1.0));
                    break;
                } while(false);
                _663.y = fast::max(_663.y, _1288);
            }
            float2 _882 = float2(-1.0, 1.0) * acos(fast::clamp(_663, float2(-1.0), float2(1.0)));
            float2 _680 = ((float2(_810) + ((_882 * 2.0) * sin(_817))) - cos((_882 * 2.0) - float2(_817))) * 0.25;
            _907 = _1275 + (_803 * (_680.x + _680.y));
            _917 = _1276 + (_803 * (_810 + (_817 * sin(_817))));
            float2 _681 = ((sin(_882 - float2(_817)) * 6.0) - sin((_882 * 3.0) - float2(_817))) - (sin(_882 + float2(_817)) * 3.0);
            float2 _682 = (-cos((_882 * 3.0) - float2(_817))) - (cos(_882 + float2(_817)) * 3.0);
            _979 = _1277 + ((((_791 * ((_681.x + _681.y) + (16.0 * sin(_817)))) + (_731 * ((_682.x + _682.y) + (8.0 * _810)))) * _803) * float3(0.083333335816860198974609375));
        }
        _1291 = float4(float3(0.5) + (select(fast::normalize(_1277), _1279, bool3(dot(_1277, _1277) < 9.9999999392252902907785028219223e-09)) * 0.5), fast::max(0.02999999932944774627685546875, powr(fast::clamp(_1275 / fast::max(_1276, 9.9999997473787516355514526367188e-06), 0.0, 1.0), 2.2000000476837158203125)));
        break;
    } while(false);
    out._entryPointOutput = _1291;
    return out;
}
