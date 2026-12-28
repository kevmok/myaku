#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct MorphUniform
{
    float4 options;
    float4 pixel;
    float4x4 inverse_projection;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant MorphUniform& _211 [[buffer(0)]], texture2d<float> image [[texture(0)]], texture2d<float> depths [[texture(1)]], sampler image_sampler [[sampler(0)]], sampler nearest_sampler [[sampler(1)]])
{
    fs_main_out out = {};
    float3 _1004 = image.sample(image_sampler, in.uv, level(0.0)).xyz;
    float3 _2199;
    if (_211.options.x > 0.0)
    {
        float3 _2190;
        do
        {
            float2 _1063 = float2(_211.pixel.x, 0.0);
            float2 _1066 = float2(0.0, _211.pixel.y);
            float _1404 = dot(image.sample(image_sampler, in.uv, level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
            float _1392 = (_211.options.z > 0.5) ? _1404 : sqrt(fast::max(0.0, _1404));
            float _1432 = dot(image.sample(image_sampler, (in.uv - _1063), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
            float _1420 = (_211.options.z > 0.5) ? _1432 : sqrt(fast::max(0.0, _1432));
            float _1460 = dot(image.sample(image_sampler, (in.uv + _1063), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
            float _1448 = (_211.options.z > 0.5) ? _1460 : sqrt(fast::max(0.0, _1460));
            float _1488 = dot(image.sample(image_sampler, (in.uv - _1066), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
            float _1476 = (_211.options.z > 0.5) ? _1488 : sqrt(fast::max(0.0, _1488));
            float _1516 = dot(image.sample(image_sampler, (in.uv + _1066), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
            float _1504 = (_211.options.z > 0.5) ? _1516 : sqrt(fast::max(0.0, _1516));
            float2 _1019 = fast::max(abs(float2(_1420, _1476) - float2(_1392)), abs(float2(_1448, _1504) - float2(_1392)));
            float _1104 = fast::max(_1019.x, _1019.y);
            if (_1104 < fast::max(0.05200000107288360595703125, 0.119999997317790985107421875 * _1392))
            {
                _2190 = _1004;
                break;
            }
            float _1544 = dot(image.sample(image_sampler, ((in.uv - _1063) - _1066), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
            float _1532 = (_211.options.z > 0.5) ? _1544 : sqrt(fast::max(0.0, _1544));
            float _1572 = dot(image.sample(image_sampler, ((in.uv + _1063) - _1066), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
            float _1560 = (_211.options.z > 0.5) ? _1572 : sqrt(fast::max(0.0, _1572));
            float _1600 = dot(image.sample(image_sampler, ((in.uv - _1063) + _1066), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
            float _1588 = (_211.options.z > 0.5) ? _1600 : sqrt(fast::max(0.0, _1600));
            float _1628 = dot(image.sample(image_sampler, ((in.uv + _1063) + _1066), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
            float _1616 = (_211.options.z > 0.5) ? _1628 : sqrt(fast::max(0.0, _1628));
            bool _1187 = (((2.0 * abs((_1420 + _1448) - (2.0 * _1392))) + abs((_1532 + _1560) - (2.0 * _1476))) + abs((_1588 + _1616) - (2.0 * _1504))) >= (((2.0 * abs((_1476 + _1504) - (2.0 * _1392))) + abs((_1532 + _1588) - (2.0 * _1420))) + abs((_1560 + _1616) - (2.0 * _1448)));
            float2 _1192 = select(_1066, _1063, bool2(_1187));
            float2 _1197 = select(_1063, _1066, bool2(_1187));
            float2 _1034 = select(float2(_1476, _1504), float2(_1420, _1448), bool2(_1187));
            bool _1217 = abs(_1034.x - _1392) > abs(_1034.y - _1392);
            float2 _2179;
            if (_1217)
            {
                _2179 = -_1192;
            }
            else
            {
                _2179 = _1192;
            }
            float _1230 = (_1217 ? _1034.x : _1034.y) - _1392;
            if (abs(_1230) < (0.60000002384185791015625 * _1104))
            {
                _2190 = _1004;
                break;
            }
            float2 _1037 = float2(0.0);
            float2 _1038 = float2(0.0);
            for (int _2174 = 0; _2174 < 2; _2174++)
            {
                for (int _2186 = 1; _2186 <= 9; _2186++)
                {
                    float2 _1258 = in.uv + (_1197 * float(((2 * _2174) - 1) * _2186));
                    float _1656 = dot(image.sample(image_sampler, _1258, level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
                    float _1644 = (_211.options.z > 0.5) ? _1656 : sqrt(fast::max(0.0, _1656));
                    float _1684 = dot(image.sample(image_sampler, (_1258 + _2179), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
                    float _1672 = (_211.options.z > 0.5) ? _1684 : sqrt(fast::max(0.0, _1684));
                    if (((_1672 - _1644) / _1230) < 0.5)
                    {
                        _1038[_2174] = (((_1644 + _1672) - (2.0 * _1392)) / _1230) - 1.0;
                        break;
                    }
                    _1037[_2174] += 1.0;
                }
            }
            float _1306 = (1.0 + _1037.x) + _1037.y;
            float _2175;
            if (_1306 == 1.0)
            {
                _2175 = ((_1038.x * _1038.y) < 0.0) ? 0.1500000059604644775390625 : 0.064999997615814208984375;
            }
            else
            {
                float _1336 = (0.5 - ((fast::min(_1037.x, _1037.y) + 0.5) / _1306)) * smoothstep(0.0, 0.7799999713897705078125, (_1037.x < _1037.y) ? _1038.x : _1038.y);
                float _2176;
                if ((_1038.x * _1038.y) > 0.0)
                {
                    _2176 = _1336 * 0.579999983310699462890625;
                }
                else
                {
                    _2176 = _1336;
                }
                _2175 = _2176;
            }
            if (_2175 <= 0.0)
            {
                _2190 = _1004;
                break;
            }
            float3 _1692 = image.sample(image_sampler, (in.uv + _2179), level(0.0)).xyz;
            if (_211.options.z < 0.5)
            {
                _2190 = mix(_1004, _1692, float3(_2175));
                break;
            }
            float3 _1718;
            do
            {
                float3 _1701 = fast::clamp(_1004, float3(0.0), float3(1.0));
                _1718 = mix(_1701 * float3(0.077399380505084991455078125), powr((_1701 + float3(0.054999999701976776123046875)) * float3(0.947867333889007568359375), float3(2.400000095367431640625)), step(float3(0.040449999272823333740234375), _1701));
                break;
            } while(false);
            float3 _1746;
            do
            {
                float3 _1729 = fast::clamp(_1692, float3(0.0), float3(1.0));
                _1746 = mix(_1729 * float3(0.077399380505084991455078125), powr((_1729 + float3(0.054999999701976776123046875)) * float3(0.947867333889007568359375), float3(2.400000095367431640625)), step(float3(0.040449999272823333740234375), _1729));
                break;
            } while(false);
            float3 _1775;
            do
            {
                float3 _1764 = fast::clamp(mix(_1718, _1746, float3(_2175)), float3(0.0), float3(1.0));
                _1775 = mix(_1764 * 12.9200000762939453125, (powr(_1764, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _1764));
                break;
            } while(false);
            _2190 = _1775;
            break;
        } while(false);
        _2199 = _2190;
    }
    else
    {
        _2199 = _1004;
    }
    float3 _2200;
    if (_211.options.y > 0.0)
    {
        float _2196;
        do
        {
            int _2192;
            float4 _2193;
            float4 _2194;
            float _2195;
            _2195 = 1.0;
            _2194 = float4(0.0);
            _2193 = float4(0.0);
            _2192 = 0;
            int _2205;
            float4 _2212;
            float4 _2215;
            float _2218;
            for (int _2191 = -1; _2191 <= 1; _2195 = _2218, _2194 = _2215, _2193 = _2212, _2192 = _2205, _2191++)
            {
                _2215 = _2194;
                _2212 = _2193;
                _2205 = _2192;
                _2218 = _2195;
                float _2219;
                int _2227;
                float4 _2229;
                float4 _2230;
                for (int _2201 = -1; _2201 <= 1; _2215 = _2230, _2212 = _2229, _2205 = _2227, _2201++, _2218 = _2219)
                {
                    bool _2017;
                    float4 _2203;
                    do
                    {
                        float2 _1934 = fast::clamp(in.uv + (float2(float(_2201), float(_2191)) * _211.pixel.xy), _211.pixel.xy * 0.5, float2(1.0) - (_211.pixel.xy * 0.5));
                        float4 _1939 = depths.sample(nearest_sampler, _1934, level(0.0));
                        float _1940 = _1939.x;
                        _2017 = (_211.pixel.w > 0.5) ? (_1940 == 1.0) : (_1940 == 0.0);
                        if (_2017)
                        {
                            _2203 = float4(0.0);
                            break;
                        }
                        float2 _1911 = _211.pixel.xy * sign((float2(1.0) - _211.pixel.xy) - _1934);
                        float4 _2030 = _211.inverse_projection * float4((_1934 * float2(2.0, -2.0)) + float2(-1.0, 1.0), _1940, 1.0);
                        float4 _2018 = _2030;
                        float3 _2036 = _2030.xyz / float3(_2018.w);
                        float3 _1912 = _2036;
                        float2 _1970 = _1934 + float2(_1911.x, 0.0);
                        float4 _2053 = depths.sample(nearest_sampler, _1970, level(0.0));
                        float _2054 = _2053.x;
                        float4 _2085 = _211.inverse_projection * float4((_1970 * float2(2.0, -2.0)) + float2(-1.0, 1.0), ((_211.pixel.w > 0.5) ? (_2054 == 1.0) : (_2054 == 0.0)) ? _1940 : _2054, 1.0);
                        float4 _2073 = _2085;
                        float2 _1979 = _1934 + float2(0.0, _1911.y);
                        float4 _2108 = depths.sample(nearest_sampler, _1979, level(0.0));
                        float _2109 = _2108.x;
                        float4 _2140 = _211.inverse_projection * float4((_1979 * float2(2.0, -2.0)) + float2(-1.0, 1.0), ((_211.pixel.w > 0.5) ? (_2109 == 1.0) : (_2109 == 0.0)) ? _1940 : _2109, 1.0);
                        float4 _2128 = _2140;
                        float3 _1991 = cross((_2085.xyz / float3(_2073.w)) - _2036, (_2140.xyz / float3(_2128.w)) - _2036) * sign(_1911.x * _1911.y);
                        _2203 = float4(_1991 * rsqrt(fast::max(dot(_1991, _1991), 1.0000000458137049657431332655433e-18)), log2(fast::max(-_1912.z, 9.9999997473787516355514526367188e-06)));
                        break;
                    } while(false);
                    float4 _1786 = _2203;
                    if (_2017)
                    {
                        _2230 = _2215;
                        _2229 = _2212;
                        _2227 = _2205;
                        _2219 = _2218;
                        continue;
                    }
                    float _2221;
                    if ((_2201 == 0) && (_2191 == 0))
                    {
                        float4 _2161 = float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0);
                        _2221 = (_211.pixel.w > 0.5) ? abs(_1786.z) : abs(dot(_2203.xyz, fast::normalize((_211.inverse_projection * float4(_2161.x, _2161.y, _2161.z, _2161.w)).xyz)));
                    }
                    else
                    {
                        _2221 = _2218;
                    }
                    _2230 = _2215 + ((_2203 * float(_2191)) * float(2 - abs(_2201)));
                    _2229 = _2212 + ((_2203 * float(_2201)) * float(2 - abs(_2191)));
                    _2227 = _2205 + 1;
                    _2219 = _2221;
                }
            }
            if (_2192 != 9)
            {
                _2196 = (_2192 == 0) ? 0.0 : 1.0;
                break;
            }
            float4 _1892 = sqrt((_2193 * _2193) + (_2194 * _2194));
            float4 _1793 = _1892;
            _2196 = fast::max(smoothstep(0.3499999940395355224609375, 1.10000002384185791015625, _1793.w * fast::max(0.039999999105930328369140625, _2195)), smoothstep(2.0, 4.0, length(_1892.xyz)));
            break;
        } while(false);
        _2200 = _2199 * (1.0 - (0.85000002384185791015625 * _2196));
    }
    else
    {
        _2200 = _2199;
    }
    out._entryPointOutput = float4(_2200, 1.0);
    return out;
}
