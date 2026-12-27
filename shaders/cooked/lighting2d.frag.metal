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

constant float _1939 = {};

constant spvUnsafeArray<float2, 5> _433 = spvUnsafeArray<float2, 5>({ float2(0.0, -1.0), float2(0.707106769084930419921875, -0.707106769084930419921875), float2(1.0, 0.0), float2(0.707106769084930419921875), float2(0.0, 1.0) });

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant Composite2DUniform& _223 [[buffer(0)]], constant Light2DUniform& _614 [[buffer(1)]], texture2d<float> albedo [[texture(0)]], texture2d<float> emissive [[texture(1)]], texture2d<float> normals [[texture(2)]], texture2d<float> occluders [[texture(3)]], texture2d<float> irradiance [[texture(4)]], sampler albedo_samp [[sampler(0)]], sampler emissive_samp [[sampler(1)]], sampler normals_samp [[sampler(2)]], sampler occluders_samp [[sampler(3)]], sampler irradiance_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    int2 _827 = int2(gl_FragCoord.xy);
    float2 _832 = float2(1.0) / _223.logical.xy;
    float2 _836 = float2(_827) + float2(0.5);
    float4 _846 = normals.sample(normals_samp, ((float2(_827) + float2(0.5)) * _832), level(0.0));
    float3 _847 = _846.xyz;
    float4 _801 = occluders.sample(occluders_samp, ((float2(_827) + float2(0.5)) * _832), level(0.0));
    bool _864 = (_801.y >= 0.0) || (_801.w > 0.5);
    float _1904;
    if ((_864 && (_223.ambient_ao.w > 0.0)) && (_223.post.w > 0.0))
    {
        float2 _877 = _846.xy;
        float _1050 = length(_877);
        bool _1052 = _1050 > 0.00999999977648258209228515625;
        int _1054 = _1052 ? 5 : 8;
        float2 _1061 = select(float2(1.0, 0.0), _877 / float2(_1050), bool2(_1052));
        float2 _1034 = _1061;
        float _1902;
        float _1903;
        _1903 = 0.0;
        _1902 = 0.0;
        float _1979;
        float _1990;
        for (int _1901 = 0; _1901 < _1054; _1903 = _1990, _1902 = _1979, _1901++)
        {
            float2 _1965;
            do
            {
                int _1152 = (4 * _1901) + 2;
                int _1155 = _1152 / 8;
                int _1160 = _1152 - (_1155 * 8);
                bool _1164 = (2 * _1160) > 8;
                float _1171 = float(_1164 ? (8 - _1160) : _1160);
                float _2044 = _1171 * _1171;
                float _1177 = 0.0385531447827816009521484375 * _2044;
                float _1191 = (_1171 * 0.19634954631328582763671875) * (1.0 + (_1177 * ((-0.16666667163372039794921875) + (_1177 * (0.008333333767950534820556640625 + (_1177 * ((-0.00019841270113829523324966430664062) + (_2044 * 1.0624213331311693764291703701019e-07))))))));
                float _1203 = 1.0 + (_1177 * ((-0.5) + (_1177 * (0.0416666679084300994873046875 + (_1177 * ((-0.001388888922519981861114501953125) + (_2044 * 9.5617917850177036598324775695801e-07)))))));
                float2 _1144 = select(float2(_1203, _1191), float2(_1191, _1203), bool2(_1164));
                if ((2 * _1160) == 8)
                {
                    _1144 = float2(0.707106769084930419921875);
                }
                if (_1155 == 0)
                {
                    _1965 = _1144;
                    break;
                }
                if (_1155 == 1)
                {
                    _1965 = float2(-_1144.y, _1144.x);
                    break;
                }
                if (_1155 == 2)
                {
                    _1965 = -_1144;
                    break;
                }
                _1965 = float2(_1144.y, -_1144.x);
                break;
            } while(false);
            float2 _1088 = select(_1965, (_1061 * _433[_1901].x) + (float2(-_1034.y, _1034.x) * _433[_1901].y), bool2(_1052));
            _1990 = _1903;
            _1979 = _1902;
            float _1112;
            float _1115;
            float _1117;
            int _1966 = 1;
            float _1970 = 1.0;
            for (; _1966 < 4; _1990 = _1115, _1979 = _1112, _1970 = _1117, _1966++)
            {
                float _1097 = _223.post.w * float(_1966);
                float2 _1262 = (_836 + (_1088 * _1097)) - float2(0.5);
                float2 _1264 = floor(_1262);
                float2 _1250 = _1262 - _1264;
                int2 _1269 = int2(_1264);
                int2 _1304 = clamp(_1269, int2(0), int2(_223.logical.xy) - int2(1));
                float4 _1318 = occluders.sample(occluders_samp, ((float2(_1304) + float2(0.5)) * (float2(1.0) / _223.logical.xy)), level(0.0));
                float4 _1293 = _1318;
                float _1971;
                do
                {
                    if (_1293.y < 0.0)
                    {
                        _1971 = (_1293.w > 0.5) ? (-1000000.0) : 1000000.0;
                        break;
                    }
                    float _1341 = length(_1318.yz - float2(_1304));
                    _1971 = (_1293.w > 0.5) ? (0.5 - _1341) : (_1341 - 0.5);
                    break;
                } while(false);
                int2 _1364 = clamp(_1269 + int2(1, 0), int2(0), int2(_223.logical.xy) - int2(1));
                float4 _1378 = occluders.sample(occluders_samp, ((float2(_1364) + float2(0.5)) * (float2(1.0) / _223.logical.xy)), level(0.0));
                float4 _1353 = _1378;
                float _1972;
                do
                {
                    if (_1353.y < 0.0)
                    {
                        _1972 = (_1353.w > 0.5) ? (-1000000.0) : 1000000.0;
                        break;
                    }
                    float _1401 = length(_1378.yz - float2(_1364));
                    _1972 = (_1353.w > 0.5) ? (0.5 - _1401) : (_1401 - 0.5);
                    break;
                } while(false);
                int2 _1424 = clamp(_1269 + int2(0, 1), int2(0), int2(_223.logical.xy) - int2(1));
                float4 _1438 = occluders.sample(occluders_samp, ((float2(_1424) + float2(0.5)) * (float2(1.0) / _223.logical.xy)), level(0.0));
                float4 _1413 = _1438;
                float _1973;
                do
                {
                    if (_1413.y < 0.0)
                    {
                        _1973 = (_1413.w > 0.5) ? (-1000000.0) : 1000000.0;
                        break;
                    }
                    float _1461 = length(_1438.yz - float2(_1424));
                    _1973 = (_1413.w > 0.5) ? (0.5 - _1461) : (_1461 - 0.5);
                    break;
                } while(false);
                int2 _1484 = clamp(_1269 + int2(1), int2(0), int2(_223.logical.xy) - int2(1));
                float4 _1498 = occluders.sample(occluders_samp, ((float2(_1484) + float2(0.5)) * (float2(1.0) / _223.logical.xy)), level(0.0));
                float4 _1473 = _1498;
                float _1974;
                do
                {
                    if (_1473.y < 0.0)
                    {
                        _1974 = (_1473.w > 0.5) ? (-1000000.0) : 1000000.0;
                        break;
                    }
                    float _1521 = length(_1498.yz - float2(_1484));
                    _1974 = (_1473.w > 0.5) ? (0.5 - _1521) : (_1521 - 0.5);
                    break;
                } while(false);
                _1112 = _1979 + (_1970 * fast::clamp((_1097 - mix(mix(_1971, _1972, _1250.x), mix(_1973, _1974, _1250.x), _1250.y)) / _1097, 0.0, 1.0));
                _1115 = _1990 + _1970;
                _1117 = _1970 * 0.5;
            }
        }
        _1904 = fast::clamp(1.0 - ((_223.ambient_ao.w * _1902) / _1903), 0.0, 1.0);
    }
    else
    {
        _1904 = 1.0;
    }
    int _905 = int(_614.light_count.x);
    float3 _1955;
    _1955 = (_223.ambient_ao.xyz * _1904) + (irradiance.sample(irradiance_samp, ((float2(_827) + float2(0.5)) * _832), level(0.0)).xyz * float3(0.3183098733425140380859375));
    float _2006;
    float3 _2007;
    float _1937;
    for (int _1905 = 0; _1905 < 16; _1955 = _2007, _1937 = _2006, _1905++)
    {
        if (_1905 >= _905)
        {
            break;
        }
        float4 _811 = _614.light_place[_1905];
        float3 _927 = float3(_614.light_place[_1905].xy - _836, _811.z);
        float _930 = length(_927.xy);
        if ((isunordered(_930, _811.w) || _930 >= _811.w))
        {
            _2007 = _1955;
            _2006 = _1937;
            continue;
        }
        float _942 = 1.0 - (_930 / _811.w);
        float _944 = length(_927);
        float _953 = (_944 > 0.0) ? fast::max(dot(_847, _927) / _944, 0.0) : 1.0;
        if (_953 == 0.0)
        {
            _2007 = _1955;
            _2006 = _1937;
            continue;
        }
        float2 _817 = _614.light_shadow[_1905].xy;
        float _1934;
        do
        {
            float2 _1548 = _614.light_place[_1905].xy - _836;
            float _1550 = length(_1548);
            float _1554 = _1550 - fast::max(_817.y, 0.0);
            if ((isunordered(_1554, 0.0) || _1554 <= 0.0))
            {
                _1934 = 1.0;
                break;
            }
            float2 _1563 = _1548 / float2(_1550);
            int _1906;
            float _1907;
            float _1916;
            _1916 = 1.0;
            _1907 = fast::max(0.0199999995529651641845703125 * _1550, 0.25);
            _1906 = 0;
            bool _1926;
            float _1935;
            float _1997;
            float _1998;
            for (;;)
            {
                if (_1906 < 128)
                {
                    if (_1907 >= _1554)
                    {
                        _1935 = _1937;
                        _1926 = false;
                        break;
                    }
                    float2 _1631 = (_836 + (_1563 * _1907)) - float2(0.5);
                    float2 _1633 = floor(_1631);
                    float2 _1619 = _1631 - _1633;
                    int2 _1638 = int2(_1633);
                    int2 _1673 = clamp(_1638, int2(0), int2(_223.logical.xy) - int2(1));
                    float4 _1687 = occluders.sample(occluders_samp, ((float2(_1673) + float2(0.5)) * (float2(1.0) / _223.logical.xy)), level(0.0));
                    float4 _1662 = _1687;
                    float _1908;
                    do
                    {
                        if (_1662.y < 0.0)
                        {
                            _1908 = (_1662.w > 0.5) ? (-1000000.0) : 1000000.0;
                            break;
                        }
                        float _1710 = length(_1687.yz - float2(_1673));
                        _1908 = (_1662.w > 0.5) ? (0.5 - _1710) : (_1710 - 0.5);
                        break;
                    } while(false);
                    int2 _1733 = clamp(_1638 + int2(1, 0), int2(0), int2(_223.logical.xy) - int2(1));
                    float4 _1747 = occluders.sample(occluders_samp, ((float2(_1733) + float2(0.5)) * (float2(1.0) / _223.logical.xy)), level(0.0));
                    float4 _1722 = _1747;
                    float _1909;
                    do
                    {
                        if (_1722.y < 0.0)
                        {
                            _1909 = (_1722.w > 0.5) ? (-1000000.0) : 1000000.0;
                            break;
                        }
                        float _1770 = length(_1747.yz - float2(_1733));
                        _1909 = (_1722.w > 0.5) ? (0.5 - _1770) : (_1770 - 0.5);
                        break;
                    } while(false);
                    int2 _1793 = clamp(_1638 + int2(0, 1), int2(0), int2(_223.logical.xy) - int2(1));
                    float4 _1807 = occluders.sample(occluders_samp, ((float2(_1793) + float2(0.5)) * (float2(1.0) / _223.logical.xy)), level(0.0));
                    float4 _1782 = _1807;
                    float _1910;
                    do
                    {
                        if (_1782.y < 0.0)
                        {
                            _1910 = (_1782.w > 0.5) ? (-1000000.0) : 1000000.0;
                            break;
                        }
                        float _1830 = length(_1807.yz - float2(_1793));
                        _1910 = (_1782.w > 0.5) ? (0.5 - _1830) : (_1830 - 0.5);
                        break;
                    } while(false);
                    int2 _1853 = clamp(_1638 + int2(1), int2(0), int2(_223.logical.xy) - int2(1));
                    float4 _1867 = occluders.sample(occluders_samp, ((float2(_1853) + float2(0.5)) * (float2(1.0) / _223.logical.xy)), level(0.0));
                    float4 _1842 = _1867;
                    float _1911;
                    do
                    {
                        if (_1842.y < 0.0)
                        {
                            _1911 = (_1842.w > 0.5) ? (-1000000.0) : 1000000.0;
                            break;
                        }
                        float _1890 = length(_1867.yz - float2(_1853));
                        _1911 = (_1842.w > 0.5) ? (0.5 - _1890) : (_1890 - 0.5);
                        break;
                    } while(false);
                    float _1660 = mix(mix(_1908, _1909, _1619.x), mix(_1910, _1911, _1619.x), _1619.y);
                    if (_1660 <= 0.0)
                    {
                        if (_1907 >= 1.5)
                        {
                            _1935 = 0.0;
                            _1926 = true;
                            break;
                        }
                        _1998 = _1916;
                        _1997 = _1907 + 0.5;
                        int _1609 = _1906 + 1;
                        _1916 = _1998;
                        _1907 = _1997;
                        _1906 = _1609;
                        continue;
                    }
                    _1998 = fast::min(_1916, (_817.x * _1660) / _1907);
                    _1997 = _1907 + fast::clamp(_1660, 0.5, fast::max(_1550 * 0.25, 0.5));
                    int _1609 = _1906 + 1;
                    _1916 = _1998;
                    _1907 = _1997;
                    _1906 = _1609;
                    continue;
                }
                else
                {
                    _1935 = _1937;
                    _1926 = false;
                    break;
                }
            }
            if (_1926)
            {
                _1934 = _1935;
                break;
            }
            _1934 = fast::clamp(_1916, 0.0, 1.0);
            break;
        } while(false);
        _2007 = _1955 + (_614.light_color[_1905].xyz * (((((_614.light_color[_1905].w * _942) * _942) * (3.0 - (2.0 * _942))) * _953) * ((_864 && (_817.x > 0.0)) ? _1934 : 1.0)));
        _2006 = _1934;
    }
    out._entryPointOutput = float4((albedo.sample(albedo_samp, ((float2(_827) + float2(0.5)) * _832), level(0.0)).xyz * _1955) + emissive.sample(emissive_samp, ((float2(_827) + float2(0.5)) * _832), level(0.0)).xyz, 1.0);
    return out;
}
