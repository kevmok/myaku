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

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SsaoUniform& _74 [[buffer(0)]], texture2d<float> depth_tex [[texture(0)]], sampler depth_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _1188;
    do
    {
        float4 _635 = depth_tex.sample(depth_samp, in.uv, level(0.0));
        float _636 = _635.x;
        float4 _951 = _74.inv_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _636, 1.0);
        float4 _939 = _951;
        float3 _961 = _951.xyz / float3((_939.w == 0.0) ? 1.0 : _939.w);
        float3 _585 = _961;
        float3 _641 = dfdx(_961);
        float3 _643 = dfdy(_961);
        float3 _644 = cross(_641, _643);
        bool _647 = _74.proj[3u][3] > 0.0;
        if (((_647 ? (_636 == 1.0) : (_636 == 0.0)) || (dot(_644, _644) < 9.9999996826552253889678874634872e-21)) || (_74.radius <= 0.0))
        {
            _1188 = float4(0.5, 0.5, 1.0, 1.0);
            break;
        }
        float3 _663 = _585;
        float3 _667 = select(fast::normalize(-_663), float3(0.0, 0.0, 1.0), bool3(_647));
        float3 _669 = fast::normalize(_644);
        float3 _1179;
        if (dot(_669, _667) < 0.0)
        {
            _1179 = -_669;
        }
        else
        {
            _1179 = _669;
        }
        _585.z *= 0.999989986419677734375;
        float _693 = fract(52.98291778564453125 * fract(dot(floor((in.uv * _74.screen_size_inv.xy) * 0.5), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _696 = _74.radius * 1.4570000171661376953125;
        float _711 = (((_74.radius * 0.72850000858306884765625) * _74.screen_size_inv.y) * _74.proj[1u][1]) / (_647 ? 1.0 : fast::max(0.001000000047497451305389404296875, -_585.z));
        float _1176;
        float3 _1177;
        _1177 = float3(0.0);
        _1176 = 0.0;
        float _848;
        float3 _910;
        for (int _1175 = 0; _1175 < 3; _1177 = _910, _1176 = _848, _1175++)
        {
            float _721 = (float(_1175) + _693) * 1.0471975803375244140625;
            float3 _726 = float3(cos(_721), sin(_721), 0.0);
            float3 _734 = fast::normalize(_726 - (_667 * dot(_726, _667)));
            float3 _737 = cross(_734, _667);
            float3 _744 = _1179 - (_737 * dot(_737, _1179));
            float _746 = length(_744);
            float _753 = fast::clamp(dot(_744, _667) / fast::max(_746, 9.9999997473787516355514526367188e-06), 0.0, 1.0);
            float _760 = sign(dot(_734, _744)) * acos(_753);
            float2 _764 = cos(float2(_760) + float2(-1.57079637050628662109375, 1.57079637050628662109375));
            float2 _608 = _764;
            float2 _609 = _764;
            for (int _1180 = 0; _1180 < 4; _1180++)
            {
                float _774 = (float(_1180) + 0.5) * 0.25;
                float2 _789 = rint((_726.xy * float2(1.0, -1.0)) * fast::max(1.5, (_711 * _774) * _774)) * _74.screen_size_inv.zw;
                float2 _794 = in.uv - _789;
                float _1184;
                do
                {
                    if (any(_794 < float2(0.0)) || any(_794 > float2(1.0)))
                    {
                        _1184 = _608.x;
                        break;
                    }
                    float4 _1003 = depth_tex.sample(depth_samp, _794, level(0.0));
                    float _1004 = _1003.x;
                    if ((_74.proj[3u][3] > 0.0) ? (_1004 == 1.0) : (_1004 == 0.0))
                    {
                        _1184 = _608.x;
                        break;
                    }
                    float4 _1059 = _74.inv_proj * float4((_794 * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1004, 1.0);
                    float4 _1047 = _1059;
                    float3 _1018 = (_1059.xyz / float3((_1047.w == 0.0) ? 1.0 : _1047.w)) - _585;
                    float _1021 = fast::max(9.9999999747524270787835121154785e-07, length(_1018));
                    _1184 = mix(_608.x, dot(_667, _1018) / _1021, fast::clamp((_696 - _1021) / (_74.radius * 0.896055042743682861328125), 0.0, 1.0));
                    break;
                } while(false);
                _609.x = fast::max(_609.x, _1184);
                float2 _807 = in.uv + _789;
                float _1185;
                do
                {
                    if (any(_807 < float2(0.0)) || any(_807 > float2(1.0)))
                    {
                        _1185 = _608.y;
                        break;
                    }
                    float4 _1103 = depth_tex.sample(depth_samp, _807, level(0.0));
                    float _1104 = _1103.x;
                    if ((_74.proj[3u][3] > 0.0) ? (_1104 == 1.0) : (_1104 == 0.0))
                    {
                        _1185 = _608.y;
                        break;
                    }
                    float4 _1159 = _74.inv_proj * float4((_807 * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1104, 1.0);
                    float4 _1147 = _1159;
                    float3 _1118 = (_1159.xyz / float3((_1147.w == 0.0) ? 1.0 : _1147.w)) - _585;
                    float _1121 = fast::max(9.9999999747524270787835121154785e-07, length(_1118));
                    _1185 = mix(_608.y, dot(_667, _1118) / _1121, fast::clamp((_696 - _1121) / (_74.radius * 0.896055042743682861328125), 0.0, 1.0));
                    break;
                } while(false);
                _609.y = fast::max(_609.y, _1185);
            }
            float2 _823 = float2(-1.0, 1.0) * acos(fast::clamp(_609, float2(-1.0), float2(1.0)));
            float2 _624 = ((float2(_753) + ((_823 * 2.0) * sin(_760))) - cos((_823 * 2.0) - float2(_760))) * 0.25;
            _848 = _1176 + (_746 * (_624.x + _624.y));
            float2 _625 = ((sin(_823 - float2(_760)) * 6.0) - sin((_823 * 3.0) - float2(_760))) - (sin(_823 + float2(_760)) * 3.0);
            float2 _626 = (-cos((_823 * 3.0) - float2(_760))) - (cos(_823 + float2(_760)) * 3.0);
            _910 = _1177 + ((((_734 * ((_625.x + _625.y) + (16.0 * sin(_760)))) + (_667 * ((_626.x + _626.y) + (8.0 * _753)))) * _746) * float3(0.083333335816860198974609375));
        }
        _1188 = float4(float3(0.5) + (select(fast::normalize(_1177), _1179, bool3(dot(_1177, _1177) < 9.9999999392252902907785028219223e-09)) * 0.5), fast::max(0.02999999932944774627685546875, powr(fast::clamp(_1176 * 0.3333333432674407958984375, 0.0, 1.0), 2.2000000476837158203125)));
        break;
    } while(false);
    out._entryPointOutput = _1188;
    return out;
}
