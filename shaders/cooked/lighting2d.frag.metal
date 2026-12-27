#pragma clang diagnostic ignored "-Wmissing-prototypes"
#pragma clang diagnostic ignored "-Wmissing-braces"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

template<typename T, uint Num>
struct spvUnsafeArray
{
    T elements[Num ? Num : 1];

    thread T& operator [] (size_t pos) thread
    {
        return elements[pos];
    }
    constexpr const thread T& operator [] (size_t pos) const thread
    {
        return elements[pos];
    }

    device T& operator [] (size_t pos) device
    {
        return elements[pos];
    }
    constexpr const device T& operator [] (size_t pos) const device
    {
        return elements[pos];
    }

    constexpr const constant T& operator [] (size_t pos) const constant
    {
        return elements[pos];
    }

    threadgroup T& operator [] (size_t pos) threadgroup
    {
        return elements[pos];
    }
    constexpr const threadgroup T& operator [] (size_t pos) const threadgroup
    {
        return elements[pos];
    }
};

struct Composite2DUniform
{
    float4 ambient_ao;
    float4 logical;
    float4 display;
    float4 post;
};

struct Light2DUniform
{
    float4 light_count;
    float4 light_place[16];
    float4 light_color[16];
    float4 light_shadow[16];
};

constant float _1911 = {};

constant spvUnsafeArray<float2, 5> _418 = spvUnsafeArray<float2, 5>({ float2(0.0, -1.0), float2(0.707106769084930419921875, -0.707106769084930419921875), float2(1.0, 0.0), float2(0.707106769084930419921875), float2(0.0, 1.0) });

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant Composite2DUniform& _206 [[buffer(0)]], constant Light2DUniform& _600 [[buffer(1)]], texture2d<float> albedo [[texture(0)]], texture2d<float> emissive [[texture(1)]], texture2d<float> normals [[texture(2)]], texture2d<float> occluders [[texture(3)]], texture2d<float> irradiance [[texture(4)]], sampler albedo_samp [[sampler(0)]], sampler emissive_samp [[sampler(1)]], sampler normals_samp [[sampler(2)]], sampler occluders_samp [[sampler(3)]], sampler irradiance_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    int2 _814 = int2(gl_FragCoord.xy);
    float2 _819 = float2(1.0) / _206.logical.xy;
    float2 _823 = float2(_814) + float2(0.5);
    float4 _833 = normals.sample(normals_samp, ((float2(_814) + float2(0.5)) * _819), level(0.0));
    float3 _834 = _833.xyz;
    float4 _788 = occluders.sample(occluders_samp, ((float2(_814) + float2(0.5)) * _819), level(0.0));
    bool _851 = (_788.y >= 0.0) || (_788.w > 0.5);
    float _1876;
    if ((_851 && (_206.ambient_ao.w > 0.0)) && (_206.post.w > 0.0))
    {
        float2 _864 = _833.xy;
        float _1037 = length(_864);
        bool _1039 = _1037 > 0.00999999977648258209228515625;
        int _1041 = _1039 ? 5 : 8;
        float2 _1048 = select(float2(1.0, 0.0), _864 / float2(_1037), bool2(_1039));
        float2 _1021 = _1048;
        float _1874;
        float _1875;
        _1875 = 0.0;
        _1874 = 0.0;
        float _1950;
        float _1960;
        for (int _1873 = 0; _1873 < _1041; _1875 = _1960, _1874 = _1950, _1873++)
        {
            float2 _1937;
            do
            {
                float _1139 = (float(_1873) + 0.5) * 0.5;
                float _1141 = floor(_1139);
                float _1144 = _1139 - _1141;
                bool _1146 = _1144 > 0.5;
                float _1151 = _1146 ? (1.0 - _1144) : _1144;
                float _2014 = _1151 * _1151;
                float _1155 = 2.4674012660980224609375 * _2014;
                float _1169 = (_1151 * 1.57079637050628662109375) * (1.0 + (_1155 * ((-0.16666667163372039794921875) + (_1155 * (0.008333333767950534820556640625 + (_1155 * ((-0.00019841270113829523324966430664062) + (_2014 * 6.7994965320394840091466903686523e-06))))))));
                float _1181 = 1.0 + (_1155 * ((-0.5) + (_1155 * (0.0416666679084300994873046875 + (_1155 * ((-0.001388888922519981861114501953125) + (_2014 * 6.1195467424113303422927856445312e-05)))))));
                float2 _1190 = select(float2(_1181, _1169), float2(_1169, _1181), bool2(_1146));
                float2 _1130 = _1190;
                if (_1141 < 0.5)
                {
                    _1937 = _1190;
                    break;
                }
                if (_1141 < 1.5)
                {
                    _1937 = float2(-_1130.y, _1130.x);
                    break;
                }
                if (_1141 < 2.5)
                {
                    _1937 = -_1190;
                    break;
                }
                _1937 = float2(_1130.y, -_1130.x);
                break;
            } while(false);
            float2 _1075 = select(_1937, (_1048 * _418[_1873].x) + (float2(-_1021.y, _1021.x) * _418[_1873].y), bool2(_1039));
            _1960 = _1875;
            _1950 = _1874;
            float _1099;
            float _1102;
            float _1104;
            int _1938 = 1;
            float _1941 = 1.0;
            for (; _1938 < 4; _1960 = _1102, _1950 = _1099, _1941 = _1104, _1938++)
            {
                float _1084 = _206.post.w * float(_1938);
                float2 _1234 = (_823 + (_1075 * _1084)) - float2(0.5);
                float2 _1236 = floor(_1234);
                float2 _1222 = _1234 - _1236;
                int2 _1241 = int2(_1236);
                int2 _1276 = clamp(_1241, int2(0), int2(_206.logical.xy) - int2(1));
                float4 _1290 = occluders.sample(occluders_samp, ((float2(_1276) + float2(0.5)) * (float2(1.0) / _206.logical.xy)), level(0.0));
                float4 _1265 = _1290;
                float _1942;
                do
                {
                    if (_1265.y < 0.0)
                    {
                        _1942 = (_1265.w > 0.5) ? (-1000000.0) : 1000000.0;
                        break;
                    }
                    float _1313 = length(_1290.yz - float2(_1276));
                    _1942 = (_1265.w > 0.5) ? (0.5 - _1313) : (_1313 - 0.5);
                    break;
                } while(false);
                int2 _1336 = clamp(_1241 + int2(1, 0), int2(0), int2(_206.logical.xy) - int2(1));
                float4 _1350 = occluders.sample(occluders_samp, ((float2(_1336) + float2(0.5)) * (float2(1.0) / _206.logical.xy)), level(0.0));
                float4 _1325 = _1350;
                float _1943;
                do
                {
                    if (_1325.y < 0.0)
                    {
                        _1943 = (_1325.w > 0.5) ? (-1000000.0) : 1000000.0;
                        break;
                    }
                    float _1373 = length(_1350.yz - float2(_1336));
                    _1943 = (_1325.w > 0.5) ? (0.5 - _1373) : (_1373 - 0.5);
                    break;
                } while(false);
                int2 _1396 = clamp(_1241 + int2(0, 1), int2(0), int2(_206.logical.xy) - int2(1));
                float4 _1410 = occluders.sample(occluders_samp, ((float2(_1396) + float2(0.5)) * (float2(1.0) / _206.logical.xy)), level(0.0));
                float4 _1385 = _1410;
                float _1944;
                do
                {
                    if (_1385.y < 0.0)
                    {
                        _1944 = (_1385.w > 0.5) ? (-1000000.0) : 1000000.0;
                        break;
                    }
                    float _1433 = length(_1410.yz - float2(_1396));
                    _1944 = (_1385.w > 0.5) ? (0.5 - _1433) : (_1433 - 0.5);
                    break;
                } while(false);
                int2 _1456 = clamp(_1241 + int2(1), int2(0), int2(_206.logical.xy) - int2(1));
                float4 _1470 = occluders.sample(occluders_samp, ((float2(_1456) + float2(0.5)) * (float2(1.0) / _206.logical.xy)), level(0.0));
                float4 _1445 = _1470;
                float _1945;
                do
                {
                    if (_1445.y < 0.0)
                    {
                        _1945 = (_1445.w > 0.5) ? (-1000000.0) : 1000000.0;
                        break;
                    }
                    float _1493 = length(_1470.yz - float2(_1456));
                    _1945 = (_1445.w > 0.5) ? (0.5 - _1493) : (_1493 - 0.5);
                    break;
                } while(false);
                _1099 = _1950 + (_1941 * fast::clamp((_1084 - mix(mix(_1942, _1943, _1222.x), mix(_1944, _1945, _1222.x), _1222.y)) / _1084, 0.0, 1.0));
                _1102 = _1960 + _1941;
                _1104 = _1941 * 0.5;
            }
        }
        _1876 = fast::clamp(1.0 - ((_206.ambient_ao.w * _1874) / _1875), 0.0, 1.0);
    }
    else
    {
        _1876 = 1.0;
    }
    int _892 = int(_600.light_count.x);
    float3 _1927;
    _1927 = (_206.ambient_ao.xyz * _1876) + (irradiance.sample(irradiance_samp, ((float2(_814) + float2(0.5)) * _819), level(0.0)).xyz * float3(0.3183098733425140380859375));
    float _1974;
    float3 _1975;
    float _1909;
    for (int _1877 = 0; _1877 < 16; _1927 = _1975, _1909 = _1974, _1877++)
    {
        if (_1877 >= _892)
        {
            break;
        }
        float4 _798 = _600.light_place[_1877];
        float3 _914 = float3(_600.light_place[_1877].xy - _823, _798.z);
        float _917 = length(_914.xy);
        if ((isunordered(_917, _798.w) || _917 >= _798.w))
        {
            _1975 = _1927;
            _1974 = _1909;
            continue;
        }
        float _929 = 1.0 - (_917 / _798.w);
        float _931 = length(_914);
        float _940 = (_931 > 0.0) ? fast::max(dot(_834, _914) / _931, 0.0) : 1.0;
        if (_940 == 0.0)
        {
            _1975 = _1927;
            _1974 = _1909;
            continue;
        }
        float2 _804 = _600.light_shadow[_1877].xy;
        float _1906;
        do
        {
            float2 _1520 = _600.light_place[_1877].xy - _823;
            float _1522 = length(_1520);
            float _1526 = _1522 - fast::max(_804.y, 0.0);
            if ((isunordered(_1526, 0.0) || _1526 <= 0.0))
            {
                _1906 = 1.0;
                break;
            }
            float2 _1535 = _1520 / float2(_1522);
            int _1878;
            float _1879;
            float _1888;
            _1888 = 1.0;
            _1879 = fast::max(0.0199999995529651641845703125 * _1522, 0.25);
            _1878 = 0;
            bool _1898;
            float _1907;
            float _1966;
            float _1967;
            for (;;)
            {
                if (_1878 < 128)
                {
                    if (_1879 >= _1526)
                    {
                        _1907 = _1909;
                        _1898 = false;
                        break;
                    }
                    float2 _1603 = (_823 + (_1535 * _1879)) - float2(0.5);
                    float2 _1605 = floor(_1603);
                    float2 _1591 = _1603 - _1605;
                    int2 _1610 = int2(_1605);
                    int2 _1645 = clamp(_1610, int2(0), int2(_206.logical.xy) - int2(1));
                    float4 _1659 = occluders.sample(occluders_samp, ((float2(_1645) + float2(0.5)) * (float2(1.0) / _206.logical.xy)), level(0.0));
                    float4 _1634 = _1659;
                    float _1880;
                    do
                    {
                        if (_1634.y < 0.0)
                        {
                            _1880 = (_1634.w > 0.5) ? (-1000000.0) : 1000000.0;
                            break;
                        }
                        float _1682 = length(_1659.yz - float2(_1645));
                        _1880 = (_1634.w > 0.5) ? (0.5 - _1682) : (_1682 - 0.5);
                        break;
                    } while(false);
                    int2 _1705 = clamp(_1610 + int2(1, 0), int2(0), int2(_206.logical.xy) - int2(1));
                    float4 _1719 = occluders.sample(occluders_samp, ((float2(_1705) + float2(0.5)) * (float2(1.0) / _206.logical.xy)), level(0.0));
                    float4 _1694 = _1719;
                    float _1881;
                    do
                    {
                        if (_1694.y < 0.0)
                        {
                            _1881 = (_1694.w > 0.5) ? (-1000000.0) : 1000000.0;
                            break;
                        }
                        float _1742 = length(_1719.yz - float2(_1705));
                        _1881 = (_1694.w > 0.5) ? (0.5 - _1742) : (_1742 - 0.5);
                        break;
                    } while(false);
                    int2 _1765 = clamp(_1610 + int2(0, 1), int2(0), int2(_206.logical.xy) - int2(1));
                    float4 _1779 = occluders.sample(occluders_samp, ((float2(_1765) + float2(0.5)) * (float2(1.0) / _206.logical.xy)), level(0.0));
                    float4 _1754 = _1779;
                    float _1882;
                    do
                    {
                        if (_1754.y < 0.0)
                        {
                            _1882 = (_1754.w > 0.5) ? (-1000000.0) : 1000000.0;
                            break;
                        }
                        float _1802 = length(_1779.yz - float2(_1765));
                        _1882 = (_1754.w > 0.5) ? (0.5 - _1802) : (_1802 - 0.5);
                        break;
                    } while(false);
                    int2 _1825 = clamp(_1610 + int2(1), int2(0), int2(_206.logical.xy) - int2(1));
                    float4 _1839 = occluders.sample(occluders_samp, ((float2(_1825) + float2(0.5)) * (float2(1.0) / _206.logical.xy)), level(0.0));
                    float4 _1814 = _1839;
                    float _1883;
                    do
                    {
                        if (_1814.y < 0.0)
                        {
                            _1883 = (_1814.w > 0.5) ? (-1000000.0) : 1000000.0;
                            break;
                        }
                        float _1862 = length(_1839.yz - float2(_1825));
                        _1883 = (_1814.w > 0.5) ? (0.5 - _1862) : (_1862 - 0.5);
                        break;
                    } while(false);
                    float _1632 = mix(mix(_1880, _1881, _1591.x), mix(_1882, _1883, _1591.x), _1591.y);
                    if (_1632 <= 0.0)
                    {
                        if (_1879 >= 1.5)
                        {
                            _1907 = 0.0;
                            _1898 = true;
                            break;
                        }
                        _1967 = _1888;
                        _1966 = _1879 + 0.5;
                        int _1581 = _1878 + 1;
                        _1888 = _1967;
                        _1879 = _1966;
                        _1878 = _1581;
                        continue;
                    }
                    _1967 = fast::min(_1888, (_804.x * _1632) / _1879);
                    _1966 = _1879 + fast::clamp(_1632, 0.5, fast::max(_1522 * 0.25, 0.5));
                    int _1581 = _1878 + 1;
                    _1888 = _1967;
                    _1879 = _1966;
                    _1878 = _1581;
                    continue;
                }
                else
                {
                    _1907 = _1909;
                    _1898 = false;
                    break;
                }
            }
            if (_1898)
            {
                _1906 = _1907;
                break;
            }
            _1906 = fast::clamp(_1888, 0.0, 1.0);
            break;
        } while(false);
        _1975 = _1927 + (_600.light_color[_1877].xyz * (((((_600.light_color[_1877].w * _929) * _929) * (3.0 - (2.0 * _929))) * _940) * ((_851 && (_804.x > 0.0)) ? _1906 : 1.0)));
        _1974 = _1906;
    }
    out._entryPointOutput = float4((albedo.sample(albedo_samp, ((float2(_814) + float2(0.5)) * _819), level(0.0)).xyz * _1927) + emissive.sample(emissive_samp, ((float2(_814) + float2(0.5)) * _819), level(0.0)).xyz, 1.0);
    return out;
}
