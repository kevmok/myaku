#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

// Implementation of signed integer mod accurate to SPIR-V specification
template<typename Tx, typename Ty>
inline Tx spvSMod(Tx x, Ty y)
{
    Tx remainder = x - y * (x / y);
    return select(Tx(remainder + y), remainder, remainder == 0 || (x >= 0) == (y >= 0));
}

struct RadianceCascadeUniform
{
    float4 probe;
    float4 interval;
    float4 upper;
    float4 grid_origin;
    float4 window_origin;
    float4 window;
    float4 sky_bounce;
};

constant float4 _2244 = {};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant RadianceCascadeUniform& _326 [[buffer(0)]], texture2d<float> sdf [[texture(0)]], texture2d<float> albedo [[texture(1)]], texture2d<float> emissive [[texture(2)]], texture2d<float> irradiance [[texture(3)]], texture2d<float> above [[texture(4)]], sampler sdf_samp [[sampler(0)]], sampler albedo_samp [[sampler(1)]], sampler emissive_samp [[sampler(2)]], sampler irradiance_samp [[sampler(3)]], sampler above_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _2303;
    do
    {
        int _1001 = int(_326.interval.z);
        int _1243 = 1 << _1001;
        int2 _1249 = int2(int(_326.probe.y) / _1243, _1243);
        int2 _948 = _1249;
        int2 _1010 = int2(gl_FragCoord.xy) / _1249;
        if (any(_1010 >= int2(_326.probe.zw)))
        {
            _2303 = float4(0.0);
            break;
        }
        int2 _952 = int2(gl_FragCoord.xy) - (_1010 * _1249);
        int _1034 = (_952.y * _948.x) + _952.x;
        float2 _2211;
        do
        {
            float _1269 = (4.0 * (float(_1034) + 0.5)) / _326.probe.y;
            float _1271 = floor(_1269);
            float _1274 = _1269 - _1271;
            bool _1276 = _1274 > 0.5;
            float _1281 = _1276 ? (1.0 - _1274) : _1274;
            float _2315 = _1281 * _1281;
            float _1285 = 2.4674012660980224609375 * _2315;
            float _1299 = (_1281 * 1.57079637050628662109375) * (1.0 + (_1285 * ((-0.16666667163372039794921875) + (_1285 * (0.008333333767950534820556640625 + (_1285 * ((-0.00019841270113829523324966430664062) + (_2315 * 6.7994965320394840091466903686523e-06))))))));
            float _1311 = 1.0 + (_1285 * ((-0.5) + (_1285 * (0.0416666679084300994873046875 + (_1285 * ((-0.001388888922519981861114501953125) + (_2315 * 6.1195467424113303422927856445312e-05)))))));
            float2 _1320 = select(float2(_1311, _1299), float2(_1299, _1311), bool2(_1276));
            float2 _1260 = _1320;
            if (_1271 < 0.5)
            {
                _2211 = _1320;
                break;
            }
            if (_1271 < 1.5)
            {
                _2211 = float2(-_1260.y, _1260.x);
                break;
            }
            if (_1271 < 2.5)
            {
                _2211 = -_1320;
                break;
            }
            _2211 = float2(_1260.y, -_1260.x);
            break;
        } while(false);
        int _1041 = int(_326.probe.x);
        int2 _1371 = (int2(_326.window_origin.zw - _326.window_origin.xy) + ((int2(_326.grid_origin.xy) + _1010) * int2(_1041))) + int2(_1041 / 2);
        float2 _1050 = _2211 * _326.interval.x;
        if (_326.window.w > 0.5)
        {
            float2 _964 = _1050;
            float4 _2294;
            do
            {
                float4 _1374 = float4(0.0, 0.0, 0.0, 1.0);
                float2 _1409 = (_2211 * _326.interval.y) - _1050;
                float _1411 = length(_1409);
                if ((isunordered(_1411, 0.0) || _1411 <= 0.0))
                {
                    _2294 = _1374;
                    break;
                }
                float2 _1421 = _1409 / float2(_1411);
                float2 _1377 = _1421;
                float2 _1426 = float2(1.0) / _326.window.xy;
                float2 _1379 = -float2(_1371);
                float _1434 = _1379.x + _326.window.x;
                float2 _1436 = float2(0.0, _1411);
                float2 _1385 = _1436;
                float2 _2271;
                do
                {
                    if (_1377.x == 0.0)
                    {
                        _2271 = select(_1436, float2(1.0, 0.0), bool2((_964.x < _1379.x) || (_964.x >= _1434)));
                        break;
                    }
                    float _1653 = (_1379.x - _964.x) / _1377.x;
                    float _1658 = (_1434 - _964.x) / _1377.x;
                    _2271 = float2(fast::max(_1385.x, fast::min(_1653, _1658)), fast::min(_1385.y, fast::max(_1653, _1658)));
                    break;
                } while(false);
                float2 _1380 = _2271;
                float _1448 = _1379.y + _326.window.y;
                float2 _1390 = _2271;
                float2 _2272;
                do
                {
                    if (_1377.y == 0.0)
                    {
                        _2272 = select(_2271, float2(1.0, 0.0), bool2((_964.y < _1379.y) || (_964.y >= _1448)));
                        break;
                    }
                    float _1699 = (_1379.y - _964.y) / _1377.y;
                    float _1704 = (_1448 - _964.y) / _1377.y;
                    _2272 = float2(fast::max(_1390.x, fast::min(_1699, _1704)), fast::min(_1390.y, fast::max(_1699, _1704)));
                    break;
                } while(false);
                _1380 = _2272;
                if (_1380.x >= _1380.y)
                {
                    _2294 = _1374;
                    break;
                }
                bool _1467 = _326.sky_bounce.w > 0.5;
                int2 _1471 = int2(_326.window.xy);
                int2 _1393 = int2(-1);
                int _1476 = int(_326.window.z);
                int _2273;
                float _2274;
                float _2291;
                _2274 = _1380.x;
                _2273 = 0;
                _2291 = 1000000.0;
                bool _2282;
                float _2292;
                float4 _2295;
                float _2307;
                for (;;)
                {
                    if (_2273 < _1476)
                    {
                        if (_2274 >= _1380.y)
                        {
                            _2295 = _1374;
                            _2282 = true;
                            break;
                        }
                        int2 _1502 = clamp(_1371 + int2(floor(_1050 + (_1421 * _2274))), int2(0), _1471 - int2(1));
                        float4 _1512 = sdf.sample(sdf_samp, ((float2(_1502) + float2(0.5)) * _1426), level(0.0));
                        float4 _1399 = _1512;
                        if (_1399.w > 0.5)
                        {
                            float4 _1526 = albedo.sample(albedo_samp, ((float2(_1502) + float2(0.5)) * _1426), level(0.0));
                            float4 _1400 = _1526;
                            float3 _1537 = emissive.sample(emissive_samp, ((float2(_1502) + float2(0.5)) * _1426), level(0.0)).xyz;
                            float3 _2277;
                            if (_1467 && (_1393.x >= 0))
                            {
                                _2277 = _1537 + ((_1526.xyz * (_1400.w * 0.3183098733425140380859375)) * irradiance.sample(irradiance_samp, ((float2(_1393) + float2(0.5)) * _1426), level(0.0)).xyz);
                            }
                            else
                            {
                                _2277 = _1537;
                            }
                            float _1566 = _1374.w;
                            float4 _1569 = _1374;
                            float3 _1571 = _1569.xyz + (_2277 * _1566);
                            _1374.x = _1571.x;
                            _1374.y = _1571.y;
                            _1374.z = _1571.z;
                            _1374.w *= (1.0 - _1400.w);
                            if (_1374.w <= 0.00999999977648258209228515625)
                            {
                                _2295 = float4(_1374.xyz, 0.0);
                                _2282 = true;
                                break;
                            }
                            _2307 = _2274 + 1.0;
                            _2292 = 0.0;
                        }
                        else
                        {
                            _1393 = _1502;
                            float4 _1402 = _1512;
                            float _2275;
                            do
                            {
                                if (_1402.y < 0.0)
                                {
                                    _2275 = (_1402.w > 0.5) ? (-1000000.0) : 1000000.0;
                                    break;
                                }
                                float _1740 = length(_1512.yz - float2(_1502));
                                _2275 = (_1402.w > 0.5) ? (0.5 - _1740) : (_1740 - 0.5);
                                break;
                            } while(false);
                            _2307 = _2274 + fast::max(_2275 - 1.0, 0.5);
                            _2292 = _2275;
                        }
                        _2274 = _2307;
                        _2273++;
                        _2291 = _2292;
                        continue;
                    }
                    else
                    {
                        _2295 = _2244;
                        _2282 = false;
                        break;
                    }
                }
                if (_2282)
                {
                    _2294 = _2295;
                    break;
                }
                if ((_2274 < _1380.y) && (_2291 < 1.5))
                {
                    _1374.w = 0.0;
                }
                _2294 = _1374;
                break;
            } while(false);
            float4 _962 = _2294;
            _2303 = float4(_2294.xyz + (_326.sky_bounce.xyz * _962.w), _962.w);
            break;
        }
        uint2 _966 = uint2(above.get_width(), above.get_height());
        float2 _967;
        _967.x = float(_966.x);
        _967.y = float(_966.y);
        _967 = float2(1.0) / _967;
        int _1755 = 1 << (_1001 + 1);
        int2 _1761 = int2(int(_326.upper.y) / _1755, _1755);
        int2 _1105 = (int2(2) * (int2(_326.grid_origin.xy) + _1010)) - int2(1);
        int2 _971 = _1105;
        int _1767 = _971.x / 4;
        int _1783 = _971.y / 4;
        int2 _1112 = int2(((_971.x - (_1767 * 4)) < 0) ? (_1767 - 1) : _1767, ((_971.y - (_1783 * 4)) < 0) ? (_1783 - 1) : _1783);
        float2 _1119 = float2(_1105 - (int2(4) * _1112)) * 0.25;
        float4 _2213;
        float4 _2242;
        _2242 = _2244;
        _2213 = float4(0.0);
        float4 _1231;
        float4 _2237;
        for (int _2212 = 0; _2212 < 4; _2242 = _2237, _2213 = _1231, _2212++)
        {
            int2 _1129 = int2(spvSMod(_2212, 2), _2212 / 2);
            float2 _981 = mix(float2(1.0) - _1119, _1119, float2(_1129));
            int2 _1151 = clamp((_1112 + _1129) - int2(_326.grid_origin.zw), int2(0), int2(_326.upper.zw) - int2(1));
            int _1154 = int(_326.upper.x);
            float2 _989 = _1050;
            do
            {
                float4 _1818 = float4(0.0, 0.0, 0.0, 1.0);
                float2 _1853 = (float2(((int2(_326.window_origin.zw - _326.window_origin.xy) + ((int2(_326.grid_origin.zw) + _1151) * int2(_1154))) + int2(_1154 / 2)) - _1371) + (_2211 * _326.interval.y)) - _1050;
                float _1855 = length(_1853);
                if ((isunordered(_1855, 0.0) || _1855 <= 0.0))
                {
                    _2237 = _1818;
                    break;
                }
                float2 _1865 = _1853 / float2(_1855);
                float2 _1821 = _1865;
                float2 _1870 = float2(1.0) / _326.window.xy;
                float2 _1823 = -float2(_1371);
                float _1878 = _1823.x + _326.window.x;
                float2 _1880 = float2(0.0, _1855);
                float2 _1829 = _1880;
                float2 _2214;
                do
                {
                    if (_1821.x == 0.0)
                    {
                        _2214 = select(_1880, float2(1.0, 0.0), bool2((_989.x < _1823.x) || (_989.x >= _1878)));
                        break;
                    }
                    float _2097 = (_1823.x - _989.x) / _1821.x;
                    float _2102 = (_1878 - _989.x) / _1821.x;
                    _2214 = float2(fast::max(_1829.x, fast::min(_2097, _2102)), fast::min(_1829.y, fast::max(_2097, _2102)));
                    break;
                } while(false);
                float2 _1824 = _2214;
                float _1892 = _1823.y + _326.window.y;
                float2 _1834 = _2214;
                float2 _2215;
                do
                {
                    if (_1821.y == 0.0)
                    {
                        _2215 = select(_2214, float2(1.0, 0.0), bool2((_989.y < _1823.y) || (_989.y >= _1892)));
                        break;
                    }
                    float _2143 = (_1823.y - _989.y) / _1821.y;
                    float _2148 = (_1892 - _989.y) / _1821.y;
                    _2215 = float2(fast::max(_1834.x, fast::min(_2143, _2148)), fast::min(_1834.y, fast::max(_2143, _2148)));
                    break;
                } while(false);
                _1824 = _2215;
                if (_1824.x >= _1824.y)
                {
                    _2237 = _1818;
                    break;
                }
                bool _1911 = _326.sky_bounce.w > 0.5;
                int2 _1915 = int2(_326.window.xy);
                int2 _1837 = int2(-1);
                int _1920 = int(_326.window.z);
                int _2216;
                float _2217;
                float _2234;
                _2217 = _1824.x;
                _2216 = 0;
                _2234 = 1000000.0;
                bool _2225;
                float _2235;
                float4 _2238;
                float _2304;
                for (;;)
                {
                    if (_2216 < _1920)
                    {
                        if (_2217 >= _1824.y)
                        {
                            _2238 = _1818;
                            _2225 = true;
                            break;
                        }
                        int2 _1946 = clamp(_1371 + int2(floor(_1050 + (_1865 * _2217))), int2(0), _1915 - int2(1));
                        float4 _1956 = sdf.sample(sdf_samp, ((float2(_1946) + float2(0.5)) * _1870), level(0.0));
                        float4 _1843 = _1956;
                        if (_1843.w > 0.5)
                        {
                            float4 _1970 = albedo.sample(albedo_samp, ((float2(_1946) + float2(0.5)) * _1870), level(0.0));
                            float4 _1844 = _1970;
                            float3 _1981 = emissive.sample(emissive_samp, ((float2(_1946) + float2(0.5)) * _1870), level(0.0)).xyz;
                            float3 _2220;
                            if (_1911 && (_1837.x >= 0))
                            {
                                _2220 = _1981 + ((_1970.xyz * (_1844.w * 0.3183098733425140380859375)) * irradiance.sample(irradiance_samp, ((float2(_1837) + float2(0.5)) * _1870), level(0.0)).xyz);
                            }
                            else
                            {
                                _2220 = _1981;
                            }
                            float _2010 = _1818.w;
                            float4 _2013 = _1818;
                            float3 _2015 = _2013.xyz + (_2220 * _2010);
                            _1818.x = _2015.x;
                            _1818.y = _2015.y;
                            _1818.z = _2015.z;
                            _1818.w *= (1.0 - _1844.w);
                            if (_1818.w <= 0.00999999977648258209228515625)
                            {
                                _2238 = float4(_1818.xyz, 0.0);
                                _2225 = true;
                                break;
                            }
                            _2304 = _2217 + 1.0;
                            _2235 = 0.0;
                        }
                        else
                        {
                            _1837 = _1946;
                            float4 _1846 = _1956;
                            float _2218;
                            do
                            {
                                if (_1846.y < 0.0)
                                {
                                    _2218 = (_1846.w > 0.5) ? (-1000000.0) : 1000000.0;
                                    break;
                                }
                                float _2184 = length(_1956.yz - float2(_1946));
                                _2218 = (_1846.w > 0.5) ? (0.5 - _2184) : (_2184 - 0.5);
                                break;
                            } while(false);
                            _2304 = _2217 + fast::max(_2218 - 1.0, 0.5);
                            _2235 = _2218;
                        }
                        _2217 = _2304;
                        _2216++;
                        _2234 = _2235;
                        continue;
                    }
                    else
                    {
                        _2238 = _2242;
                        _2225 = false;
                        break;
                    }
                }
                if (_2225)
                {
                    _2237 = _2238;
                    break;
                }
                if ((_2217 < _1824.y) && (_2234 < 1.5))
                {
                    _1818.w = 0.0;
                }
                _2237 = _1818;
                break;
            } while(false);
            float4 _987 = _2237;
            if (_987.w > 0.0)
            {
                float4 _991 = float4(0.0);
                for (int _2248 = 0; _2248 < 4; _2248++)
                {
                    int _1187 = (4 * _1034) + _2248;
                    int2 _995 = _1761;
                    _991 += above.sample(above_samp, ((float2((_1151 * _1761) + int2(spvSMod(_1187, _995.x), _1187 / _995.x)) + float2(0.5)) * _967), level(0.0));
                }
                _987 = float4(_987.xyz + (_991.xyz * (_987.w * 0.25)), (_987.w * 0.25) * _991.w);
            }
            _1231 = _2213 + (_987 * (_981.x * _981.y));
        }
        _2303 = _2213;
        break;
    } while(false);
    out._entryPointOutput = _2303;
    return out;
}
