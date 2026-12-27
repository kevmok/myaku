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

constant float4 _2310 = {};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant RadianceCascadeUniform& _342 [[buffer(0)]], texture2d<float> sdf [[texture(0)]], texture2d<float> albedo [[texture(1)]], texture2d<float> emissive [[texture(2)]], texture2d<float> irradiance [[texture(3)]], texture2d<float> above [[texture(4)]], sampler sdf_samp [[sampler(0)]], sampler albedo_samp [[sampler(1)]], sampler emissive_samp [[sampler(2)]], sampler irradiance_samp [[sampler(3)]], sampler above_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _2378;
    do
    {
        int _1027 = int(_342.interval.z);
        int _1269 = 1 << _1027;
        int2 _1275 = int2(int(_342.probe.y) / _1269, _1269);
        int2 _974 = _1275;
        int2 _1036 = int2(gl_FragCoord.xy) / _1275;
        if (any(_1036 >= int2(_342.probe.zw)))
        {
            _2378 = float4(0.0);
            break;
        }
        int2 _978 = int2(gl_FragCoord.xy) - (_1036 * _1275);
        int _1060 = (_978.y * _974.x) + _978.x;
        float2 _2272;
        do
        {
            int _1292 = int(_342.probe.y);
            int _1295 = (4 * _1060) + 2;
            int _1298 = _1295 / _1292;
            int _1303 = _1295 - (_1298 * _1292);
            bool _1307 = (2 * _1303) > _1292;
            float _1316 = float(_1307 ? (_1292 - _1303) : _1303) / _342.probe.y;
            float _2400 = _1316 * _1316;
            float _1320 = 2.4674012660980224609375 * _2400;
            float _1334 = (_1316 * 1.57079637050628662109375) * (1.0 + (_1320 * ((-0.16666667163372039794921875) + (_1320 * (0.008333333767950534820556640625 + (_1320 * ((-0.00019841270113829523324966430664062) + (_2400 * 6.7994965320394840091466903686523e-06))))))));
            float _1346 = 1.0 + (_1320 * ((-0.5) + (_1320 * (0.0416666679084300994873046875 + (_1320 * ((-0.001388888922519981861114501953125) + (_2400 * 6.1195467424113303422927856445312e-05)))))));
            float2 _1287 = select(float2(_1346, _1334), float2(_1334, _1346), bool2(_1307));
            if ((2 * _1303) == _1292)
            {
                _1287 = float2(0.707106769084930419921875);
            }
            if (_1298 == 0)
            {
                _2272 = _1287;
                break;
            }
            if (_1298 == 1)
            {
                _2272 = float2(-_1287.y, _1287.x);
                break;
            }
            if (_1298 == 2)
            {
                _2272 = -_1287;
                break;
            }
            _2272 = float2(_1287.y, -_1287.x);
            break;
        } while(false);
        int _1067 = int(_342.probe.x);
        int2 _1412 = (int2(_342.window_origin.zw - _342.window_origin.xy) + ((int2(_342.grid_origin.xy) + _1036) * int2(_1067))) + int2(_1067 / 2);
        float2 _1076 = _2272 * _342.interval.x;
        if (_342.window.w > 0.5)
        {
            float2 _990 = _1076;
            float4 _2367;
            do
            {
                float4 _1415 = float4(0.0, 0.0, 0.0, 1.0);
                float2 _1451 = (_2272 * _342.interval.y) - _1076;
                float _1453 = length(_1451);
                if ((isunordered(_1453, 0.0) || _1453 <= 0.0))
                {
                    _2367 = _1415;
                    break;
                }
                float2 _1463 = _1451 / float2(_1453);
                float2 _1418 = _1463;
                float2 _1468 = float2(1.0) / _342.window.xy;
                float2 _1420 = -float2(_1412);
                float _1476 = _1420.x + _342.window.x;
                float2 _1478 = float2(0.0, _1453);
                float2 _1426 = _1478;
                float2 _2340;
                do
                {
                    if (_1418.x == 0.0)
                    {
                        _2340 = select(_1478, float2(1.0, 0.0), bool2((_990.x < _1420.x) || (_990.x >= _1476)));
                        break;
                    }
                    float _1704 = (_1420.x - _990.x) / _1418.x;
                    float _1709 = (_1476 - _990.x) / _1418.x;
                    _2340 = float2(fast::max(_1426.x, fast::min(_1704, _1709)), fast::min(_1426.y, fast::max(_1704, _1709)));
                    break;
                } while(false);
                float2 _1421 = _2340;
                float _1490 = _1420.y + _342.window.y;
                float2 _1431 = _2340;
                float2 _2341;
                do
                {
                    if (_1418.y == 0.0)
                    {
                        _2341 = select(_2340, float2(1.0, 0.0), bool2((_990.y < _1420.y) || (_990.y >= _1490)));
                        break;
                    }
                    float _1750 = (_1420.y - _990.y) / _1418.y;
                    float _1755 = (_1490 - _990.y) / _1418.y;
                    _2341 = float2(fast::max(_1431.x, fast::min(_1750, _1755)), fast::min(_1431.y, fast::max(_1750, _1755)));
                    break;
                } while(false);
                _1421 = _2341;
                if (_1421.x >= _1421.y)
                {
                    _2367 = _1415;
                    break;
                }
                bool _1509 = _342.sky_bounce.w > 0.5;
                int2 _1513 = int2(_342.window.xy);
                int2 _1434 = int2(-1);
                int _1518 = int(_342.window.z);
                int _2342;
                float _2343;
                int2 _2344;
                float _2363;
                _2344 = int2(-1);
                _2343 = _1421.x;
                _2342 = 0;
                _2363 = 1000000.0;
                bool _2353;
                float _2364;
                float4 _2368;
                float _2387;
                int2 _2389;
                for (;;)
                {
                    if (_2342 < _1518)
                    {
                        if (_2343 >= _1421.y)
                        {
                            _2368 = _1415;
                            _2353 = true;
                            break;
                        }
                        int2 _1544 = clamp(_1412 + int2(floor(_1076 + (_1463 * _2343))), int2(0), _1513 - int2(1));
                        if (all(_1544 == _2344))
                        {
                            _2389 = _2344;
                            _2387 = _2343 + 1.0;
                            _2364 = _2363;
                            int _1662 = _2342 + 1;
                            _2344 = _2389;
                            _2343 = _2387;
                            _2342 = _1662;
                            _2363 = _2364;
                            continue;
                        }
                        float4 _1562 = sdf.sample(sdf_samp, ((float2(_1544) + float2(0.5)) * _1468), level(0.0));
                        float4 _1441 = _1562;
                        float _2365;
                        float _2388;
                        int2 _2390;
                        if (_1441.w > 0.5)
                        {
                            float4 _1577 = albedo.sample(albedo_samp, ((float2(_1544) + float2(0.5)) * _1468), level(0.0));
                            float4 _1442 = _1577;
                            float3 _1588 = emissive.sample(emissive_samp, ((float2(_1544) + float2(0.5)) * _1468), level(0.0)).xyz;
                            float3 _2347;
                            if (_1509 && (_1434.x >= 0))
                            {
                                _2347 = _1588 + ((_1577.xyz * (_1442.w * 0.3183098733425140380859375)) * irradiance.sample(irradiance_samp, ((float2(_1434) + float2(0.5)) * _1468), level(0.0)).xyz);
                            }
                            else
                            {
                                _2347 = _1588;
                            }
                            float _1617 = _1415.w;
                            float4 _1620 = _1415;
                            float3 _1622 = _1620.xyz + (_2347 * _1617);
                            _1415.x = _1622.x;
                            _1415.y = _1622.y;
                            _1415.z = _1622.z;
                            _1415.w *= (1.0 - _1442.w);
                            if (_1415.w <= 0.00999999977648258209228515625)
                            {
                                _2368 = float4(_1415.xyz, 0.0);
                                _2353 = true;
                                break;
                            }
                            _2390 = _1544;
                            _2388 = _2343 + 1.0;
                            _2365 = 0.0;
                        }
                        else
                        {
                            _1434 = _1544;
                            float4 _1444 = _1562;
                            float _2345;
                            do
                            {
                                if (_1444.y < 0.0)
                                {
                                    _2345 = (_1444.w > 0.5) ? (-1000000.0) : 1000000.0;
                                    break;
                                }
                                float _1791 = length(_1562.yz - float2(_1544));
                                _2345 = (_1444.w > 0.5) ? (0.5 - _1791) : (_1791 - 0.5);
                                break;
                            } while(false);
                            _2390 = _2344;
                            _2388 = _2343 + fast::max(_2345 - 1.0, 0.5);
                            _2365 = _2345;
                        }
                        _2389 = _2390;
                        _2387 = _2388;
                        _2364 = _2365;
                        int _1662 = _2342 + 1;
                        _2344 = _2389;
                        _2343 = _2387;
                        _2342 = _1662;
                        _2363 = _2364;
                        continue;
                    }
                    else
                    {
                        _2368 = _2310;
                        _2353 = false;
                        break;
                    }
                }
                if (_2353)
                {
                    _2367 = _2368;
                    break;
                }
                if ((_2343 < _1421.y) && (_2363 < 1.5))
                {
                    _1415.w = 0.0;
                }
                _2367 = _1415;
                break;
            } while(false);
            float4 _988 = _2367;
            _2378 = float4(_2367.xyz + (_342.sky_bounce.xyz * _988.w), _988.w);
            break;
        }
        uint2 _992 = uint2(above.get_width(), above.get_height());
        float2 _993;
        _993.x = float(_992.x);
        _993.y = float(_992.y);
        _993 = float2(1.0) / _993;
        int _1806 = 1 << (_1027 + 1);
        int2 _1812 = int2(int(_342.upper.y) / _1806, _1806);
        int2 _1131 = (int2(2) * (int2(_342.grid_origin.xy) + _1036)) - int2(1);
        int2 _997 = _1131;
        int _1818 = _997.x / 4;
        int _1834 = _997.y / 4;
        int2 _1138 = int2(((_997.x - (_1818 * 4)) < 0) ? (_1818 - 1) : _1818, ((_997.y - (_1834 * 4)) < 0) ? (_1834 - 1) : _1834);
        float2 _1145 = float2(_1131 - (int2(4) * _1138)) * 0.25;
        float4 _2274;
        float4 _2307;
        _2307 = _2310;
        _2274 = float4(0.0);
        float4 _1257;
        float4 _2302;
        for (int _2273 = 0; _2273 < 4; _2307 = _2302, _2274 = _1257, _2273++)
        {
            int2 _1155 = int2(spvSMod(_2273, 2), _2273 / 2);
            float2 _1007 = mix(float2(1.0) - _1145, _1145, float2(_1155));
            int2 _1177 = clamp((_1138 + _1155) - int2(_342.grid_origin.zw), int2(0), int2(_342.upper.zw) - int2(1));
            int _1180 = int(_342.upper.x);
            float2 _1015 = _1076;
            do
            {
                float4 _1869 = float4(0.0, 0.0, 0.0, 1.0);
                float2 _1905 = (float2(((int2(_342.window_origin.zw - _342.window_origin.xy) + ((int2(_342.grid_origin.zw) + _1177) * int2(_1180))) + int2(_1180 / 2)) - _1412) + (_2272 * _342.interval.y)) - _1076;
                float _1907 = length(_1905);
                if ((isunordered(_1907, 0.0) || _1907 <= 0.0))
                {
                    _2302 = _1869;
                    break;
                }
                float2 _1917 = _1905 / float2(_1907);
                float2 _1872 = _1917;
                float2 _1922 = float2(1.0) / _342.window.xy;
                float2 _1874 = -float2(_1412);
                float _1930 = _1874.x + _342.window.x;
                float2 _1932 = float2(0.0, _1907);
                float2 _1880 = _1932;
                float2 _2275;
                do
                {
                    if (_1872.x == 0.0)
                    {
                        _2275 = select(_1932, float2(1.0, 0.0), bool2((_1015.x < _1874.x) || (_1015.x >= _1930)));
                        break;
                    }
                    float _2158 = (_1874.x - _1015.x) / _1872.x;
                    float _2163 = (_1930 - _1015.x) / _1872.x;
                    _2275 = float2(fast::max(_1880.x, fast::min(_2158, _2163)), fast::min(_1880.y, fast::max(_2158, _2163)));
                    break;
                } while(false);
                float2 _1875 = _2275;
                float _1944 = _1874.y + _342.window.y;
                float2 _1885 = _2275;
                float2 _2276;
                do
                {
                    if (_1872.y == 0.0)
                    {
                        _2276 = select(_2275, float2(1.0, 0.0), bool2((_1015.y < _1874.y) || (_1015.y >= _1944)));
                        break;
                    }
                    float _2204 = (_1874.y - _1015.y) / _1872.y;
                    float _2209 = (_1944 - _1015.y) / _1872.y;
                    _2276 = float2(fast::max(_1885.x, fast::min(_2204, _2209)), fast::min(_1885.y, fast::max(_2204, _2209)));
                    break;
                } while(false);
                _1875 = _2276;
                if (_1875.x >= _1875.y)
                {
                    _2302 = _1869;
                    break;
                }
                bool _1963 = _342.sky_bounce.w > 0.5;
                int2 _1967 = int2(_342.window.xy);
                int2 _1888 = int2(-1);
                int _1972 = int(_342.window.z);
                int _2277;
                float _2278;
                int2 _2279;
                float _2298;
                _2279 = int2(-1);
                _2278 = _1875.x;
                _2277 = 0;
                _2298 = 1000000.0;
                bool _2288;
                float _2299;
                float4 _2303;
                float _2379;
                int2 _2381;
                for (;;)
                {
                    if (_2277 < _1972)
                    {
                        if (_2278 >= _1875.y)
                        {
                            _2303 = _1869;
                            _2288 = true;
                            break;
                        }
                        int2 _1998 = clamp(_1412 + int2(floor(_1076 + (_1917 * _2278))), int2(0), _1967 - int2(1));
                        if (all(_1998 == _2279))
                        {
                            _2381 = _2279;
                            _2379 = _2278 + 1.0;
                            _2299 = _2298;
                            int _2116 = _2277 + 1;
                            _2279 = _2381;
                            _2278 = _2379;
                            _2277 = _2116;
                            _2298 = _2299;
                            continue;
                        }
                        float4 _2016 = sdf.sample(sdf_samp, ((float2(_1998) + float2(0.5)) * _1922), level(0.0));
                        float4 _1895 = _2016;
                        float _2300;
                        float _2380;
                        int2 _2382;
                        if (_1895.w > 0.5)
                        {
                            float4 _2031 = albedo.sample(albedo_samp, ((float2(_1998) + float2(0.5)) * _1922), level(0.0));
                            float4 _1896 = _2031;
                            float3 _2042 = emissive.sample(emissive_samp, ((float2(_1998) + float2(0.5)) * _1922), level(0.0)).xyz;
                            float3 _2282;
                            if (_1963 && (_1888.x >= 0))
                            {
                                _2282 = _2042 + ((_2031.xyz * (_1896.w * 0.3183098733425140380859375)) * irradiance.sample(irradiance_samp, ((float2(_1888) + float2(0.5)) * _1922), level(0.0)).xyz);
                            }
                            else
                            {
                                _2282 = _2042;
                            }
                            float _2071 = _1869.w;
                            float4 _2074 = _1869;
                            float3 _2076 = _2074.xyz + (_2282 * _2071);
                            _1869.x = _2076.x;
                            _1869.y = _2076.y;
                            _1869.z = _2076.z;
                            _1869.w *= (1.0 - _1896.w);
                            if (_1869.w <= 0.00999999977648258209228515625)
                            {
                                _2303 = float4(_1869.xyz, 0.0);
                                _2288 = true;
                                break;
                            }
                            _2382 = _1998;
                            _2380 = _2278 + 1.0;
                            _2300 = 0.0;
                        }
                        else
                        {
                            _1888 = _1998;
                            float4 _1898 = _2016;
                            float _2280;
                            do
                            {
                                if (_1898.y < 0.0)
                                {
                                    _2280 = (_1898.w > 0.5) ? (-1000000.0) : 1000000.0;
                                    break;
                                }
                                float _2245 = length(_2016.yz - float2(_1998));
                                _2280 = (_1898.w > 0.5) ? (0.5 - _2245) : (_2245 - 0.5);
                                break;
                            } while(false);
                            _2382 = _2279;
                            _2380 = _2278 + fast::max(_2280 - 1.0, 0.5);
                            _2300 = _2280;
                        }
                        _2381 = _2382;
                        _2379 = _2380;
                        _2299 = _2300;
                        int _2116 = _2277 + 1;
                        _2279 = _2381;
                        _2278 = _2379;
                        _2277 = _2116;
                        _2298 = _2299;
                        continue;
                    }
                    else
                    {
                        _2303 = _2307;
                        _2288 = false;
                        break;
                    }
                }
                if (_2288)
                {
                    _2302 = _2303;
                    break;
                }
                if ((_2278 < _1875.y) && (_2298 < 1.5))
                {
                    _1869.w = 0.0;
                }
                _2302 = _1869;
                break;
            } while(false);
            float4 _1013 = _2302;
            if (_1013.w > 0.0)
            {
                float4 _1017 = float4(0.0);
                for (int _2315 = 0; _2315 < 4; _2315++)
                {
                    int _1213 = (4 * _1060) + _2315;
                    int2 _1021 = _1812;
                    _1017 += above.sample(above_samp, ((float2((_1177 * _1812) + int2(spvSMod(_1213, _1021.x), _1213 / _1021.x)) + float2(0.5)) * _993), level(0.0));
                }
                _1013 = float4(_1013.xyz + (_1017.xyz * (_1013.w * 0.25)), (_1013.w * 0.25) * _1017.w);
            }
            _1257 = _2274 + (_1013 * (_1007.x * _1007.y));
        }
        _2378 = _2274;
        break;
    } while(false);
    out._entryPointOutput = _2378;
    return out;
}
