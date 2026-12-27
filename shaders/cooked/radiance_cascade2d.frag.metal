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

constant float4 _2329 = {};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant RadianceCascadeUniform& _342 [[buffer(0)]], texture2d<float> sdf [[texture(0)]], texture2d<float> albedo [[texture(1)]], texture2d<float> emissive [[texture(2)]], texture2d<float> irradiance [[texture(3)]], texture2d<float> above [[texture(4)]], sampler sdf_samp [[sampler(0)]], sampler albedo_samp [[sampler(1)]], sampler emissive_samp [[sampler(2)]], sampler irradiance_samp [[sampler(3)]], sampler above_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _2397;
    do
    {
        int _1034 = int(_342.interval.z);
        int _1276 = 1 << _1034;
        int2 _1282 = int2(int(_342.probe.y) / _1276, _1276);
        int2 _981 = _1282;
        int2 _1043 = int2(gl_FragCoord.xy) / _1282;
        if (any(_1043 >= int2(_342.probe.zw)))
        {
            _2397 = float4(0.0);
            break;
        }
        int2 _985 = int2(gl_FragCoord.xy) - (_1043 * _1282);
        int _1067 = (_985.y * _981.x) + _985.x;
        float2 _2291;
        do
        {
            int _1299 = int(_342.probe.y);
            int _1302 = (4 * _1067) + 2;
            int _1305 = _1302 / _1299;
            int _1310 = _1302 - (_1305 * _1299);
            bool _1314 = (2 * _1310) > _1299;
            float _1323 = float(_1314 ? (_1299 - _1310) : _1310) / _342.probe.y;
            float _2420 = _1323 * _1323;
            float _1327 = 2.4674012660980224609375 * _2420;
            float _1341 = (_1323 * 1.57079637050628662109375) * (1.0 + (_1327 * ((-0.16666667163372039794921875) + (_1327 * (0.008333333767950534820556640625 + (_1327 * ((-0.00019841270113829523324966430664062) + (_2420 * 6.7994965320394840091466903686523e-06))))))));
            float _1353 = 1.0 + (_1327 * ((-0.5) + (_1327 * (0.0416666679084300994873046875 + (_1327 * ((-0.001388888922519981861114501953125) + (_2420 * 6.1195467424113303422927856445312e-05)))))));
            float2 _1294 = select(float2(_1353, _1341), float2(_1341, _1353), bool2(_1314));
            if ((2 * _1310) == _1299)
            {
                _1294 = float2(0.707106769084930419921875);
            }
            if (_1305 == 0)
            {
                _2291 = _1294;
                break;
            }
            if (_1305 == 1)
            {
                _2291 = float2(-_1294.y, _1294.x);
                break;
            }
            if (_1305 == 2)
            {
                _2291 = -_1294;
                break;
            }
            _2291 = float2(_1294.y, -_1294.x);
            break;
        } while(false);
        int _1074 = int(_342.probe.x);
        int2 _1419 = (int2(_342.window_origin.zw - _342.window_origin.xy) + ((int2(_342.grid_origin.xy) + _1043) * int2(_1074))) + int2(_1074 / 2);
        float2 _1083 = _2291 * _342.interval.x;
        if (_342.window.w > 0.5)
        {
            float2 _997 = _1083;
            float4 _2386;
            do
            {
                float4 _1422 = float4(0.0, 0.0, 0.0, 1.0);
                float2 _1458 = (_2291 * _342.interval.y) - _1083;
                float _1460 = length(_1458);
                if ((isunordered(_1460, 0.0) || _1460 <= 0.0))
                {
                    _2386 = _1422;
                    break;
                }
                float2 _1470 = _1458 / float2(_1460);
                float2 _1425 = _1470;
                float2 _1475 = float2(1.0) / _342.window.xy;
                float2 _1427 = -float2(_1419);
                float _1483 = _1427.x + _342.window.x;
                float2 _1485 = float2(0.0, _1460);
                float2 _1433 = _1485;
                float2 _2359;
                do
                {
                    if (_1425.x == 0.0)
                    {
                        _2359 = select(_1485, float2(1.0, 0.0), bool2((_997.x < _1427.x) || (_997.x >= _1483)));
                        break;
                    }
                    float _1717 = (_1427.x - _997.x) / _1425.x;
                    float _1722 = (_1483 - _997.x) / _1425.x;
                    _2359 = float2(fast::max(_1433.x, fast::min(_1717, _1722)), fast::min(_1433.y, fast::max(_1717, _1722)));
                    break;
                } while(false);
                float2 _1428 = _2359;
                float _1497 = _1427.y + _342.window.y;
                float2 _1438 = _2359;
                float2 _2360;
                do
                {
                    if (_1425.y == 0.0)
                    {
                        _2360 = select(_2359, float2(1.0, 0.0), bool2((_997.y < _1427.y) || (_997.y >= _1497)));
                        break;
                    }
                    float _1763 = (_1427.y - _997.y) / _1425.y;
                    float _1768 = (_1497 - _997.y) / _1425.y;
                    _2360 = float2(fast::max(_1438.x, fast::min(_1763, _1768)), fast::min(_1438.y, fast::max(_1763, _1768)));
                    break;
                } while(false);
                _1428 = _2360;
                _1428.y -= 0.00390625;
                if (_1428.x >= _1428.y)
                {
                    _2386 = _1422;
                    break;
                }
                bool _1520 = _342.sky_bounce.w > 0.5;
                int2 _1524 = int2(_342.window.xy);
                int2 _1441 = int2(-1);
                int _1529 = int(_342.window.z);
                int _2361;
                float _2362;
                int2 _2363;
                float _2382;
                _2363 = int2(-1);
                _2362 = _1428.x;
                _2361 = 0;
                _2382 = 1000000.0;
                bool _2372;
                float _2383;
                float4 _2387;
                float _2406;
                int2 _2408;
                for (;;)
                {
                    if (_2361 < _1529)
                    {
                        if (_2362 >= _1428.y)
                        {
                            _2387 = _1422;
                            _2372 = true;
                            break;
                        }
                        int2 _1557 = clamp(_1419 + int2(floor((_1083 + (_1470 * _2362)) + float2(0.00390625))), int2(0), _1524 - int2(1));
                        if (all(_1557 == _2363))
                        {
                            _2408 = _2363;
                            _2406 = _2362 + 1.0;
                            _2383 = _2382;
                            int _1675 = _2361 + 1;
                            _2363 = _2408;
                            _2362 = _2406;
                            _2361 = _1675;
                            _2382 = _2383;
                            continue;
                        }
                        float4 _1575 = sdf.sample(sdf_samp, ((float2(_1557) + float2(0.5)) * _1475), level(0.0));
                        float4 _1448 = _1575;
                        float _2384;
                        float _2407;
                        int2 _2409;
                        if (_1448.w > 0.5)
                        {
                            float4 _1590 = albedo.sample(albedo_samp, ((float2(_1557) + float2(0.5)) * _1475), level(0.0));
                            float4 _1449 = _1590;
                            float3 _1601 = emissive.sample(emissive_samp, ((float2(_1557) + float2(0.5)) * _1475), level(0.0)).xyz;
                            float3 _2366;
                            if (_1520 && (_1441.x >= 0))
                            {
                                _2366 = _1601 + ((_1590.xyz * (_1449.w * 0.3183098733425140380859375)) * irradiance.sample(irradiance_samp, ((float2(_1441) + float2(0.5)) * _1475), level(0.0)).xyz);
                            }
                            else
                            {
                                _2366 = _1601;
                            }
                            float _1630 = _1422.w;
                            float4 _1633 = _1422;
                            float3 _1635 = _1633.xyz + (_2366 * _1630);
                            _1422.x = _1635.x;
                            _1422.y = _1635.y;
                            _1422.z = _1635.z;
                            _1422.w *= (1.0 - _1449.w);
                            if (_1422.w <= 0.00999999977648258209228515625)
                            {
                                _2387 = float4(_1422.xyz, 0.0);
                                _2372 = true;
                                break;
                            }
                            _2409 = _1557;
                            _2407 = _2362 + 1.0;
                            _2384 = 0.0;
                        }
                        else
                        {
                            _1441 = _1557;
                            float4 _1451 = _1575;
                            float _2364;
                            do
                            {
                                if (_1451.y < 0.0)
                                {
                                    _2364 = (_1451.w > 0.5) ? (-1000000.0) : 1000000.0;
                                    break;
                                }
                                float _1804 = length(_1575.yz - float2(_1557));
                                _2364 = (_1451.w > 0.5) ? (0.5 - _1804) : (_1804 - 0.5);
                                break;
                            } while(false);
                            _2409 = _2363;
                            _2407 = _2362 + fast::max(_2364 - 1.0, 0.5);
                            _2384 = _2364;
                        }
                        _2408 = _2409;
                        _2406 = _2407;
                        _2383 = _2384;
                        int _1675 = _2361 + 1;
                        _2363 = _2408;
                        _2362 = _2406;
                        _2361 = _1675;
                        _2382 = _2383;
                        continue;
                    }
                    else
                    {
                        _2387 = _2329;
                        _2372 = false;
                        break;
                    }
                }
                if (_2372)
                {
                    _2386 = _2387;
                    break;
                }
                if ((_2362 < _1428.y) && (_2382 < 1.5))
                {
                    _1422.w = 0.0;
                }
                _2386 = _1422;
                break;
            } while(false);
            float4 _995 = _2386;
            _2397 = float4(_2386.xyz + (_342.sky_bounce.xyz * _995.w), _995.w);
            break;
        }
        uint2 _999 = uint2(above.get_width(), above.get_height());
        float2 _1000;
        _1000.x = float(_999.x);
        _1000.y = float(_999.y);
        _1000 = float2(1.0) / _1000;
        int _1819 = 1 << (_1034 + 1);
        int2 _1825 = int2(int(_342.upper.y) / _1819, _1819);
        int2 _1138 = (int2(2) * (int2(_342.grid_origin.xy) + _1043)) - int2(1);
        int2 _1004 = _1138;
        int _1831 = _1004.x / 4;
        int _1847 = _1004.y / 4;
        int2 _1145 = int2(((_1004.x - (_1831 * 4)) < 0) ? (_1831 - 1) : _1831, ((_1004.y - (_1847 * 4)) < 0) ? (_1847 - 1) : _1847);
        float2 _1152 = float2(_1138 - (int2(4) * _1145)) * 0.25;
        float4 _2293;
        float4 _2326;
        _2326 = _2329;
        _2293 = float4(0.0);
        float4 _1264;
        float4 _2321;
        for (int _2292 = 0; _2292 < 4; _2326 = _2321, _2293 = _1264, _2292++)
        {
            int2 _1162 = int2(spvSMod(_2292, 2), _2292 / 2);
            float2 _1014 = mix(float2(1.0) - _1152, _1152, float2(_1162));
            int2 _1184 = clamp((_1145 + _1162) - int2(_342.grid_origin.zw), int2(0), int2(_342.upper.zw) - int2(1));
            int _1187 = int(_342.upper.x);
            float2 _1022 = _1083;
            do
            {
                float4 _1882 = float4(0.0, 0.0, 0.0, 1.0);
                float2 _1918 = (float2(((int2(_342.window_origin.zw - _342.window_origin.xy) + ((int2(_342.grid_origin.zw) + _1184) * int2(_1187))) + int2(_1187 / 2)) - _1419) + (_2291 * _342.interval.y)) - _1083;
                float _1920 = length(_1918);
                if ((isunordered(_1920, 0.0) || _1920 <= 0.0))
                {
                    _2321 = _1882;
                    break;
                }
                float2 _1930 = _1918 / float2(_1920);
                float2 _1885 = _1930;
                float2 _1935 = float2(1.0) / _342.window.xy;
                float2 _1887 = -float2(_1419);
                float _1943 = _1887.x + _342.window.x;
                float2 _1945 = float2(0.0, _1920);
                float2 _1893 = _1945;
                float2 _2294;
                do
                {
                    if (_1885.x == 0.0)
                    {
                        _2294 = select(_1945, float2(1.0, 0.0), bool2((_1022.x < _1887.x) || (_1022.x >= _1943)));
                        break;
                    }
                    float _2177 = (_1887.x - _1022.x) / _1885.x;
                    float _2182 = (_1943 - _1022.x) / _1885.x;
                    _2294 = float2(fast::max(_1893.x, fast::min(_2177, _2182)), fast::min(_1893.y, fast::max(_2177, _2182)));
                    break;
                } while(false);
                float2 _1888 = _2294;
                float _1957 = _1887.y + _342.window.y;
                float2 _1898 = _2294;
                float2 _2295;
                do
                {
                    if (_1885.y == 0.0)
                    {
                        _2295 = select(_2294, float2(1.0, 0.0), bool2((_1022.y < _1887.y) || (_1022.y >= _1957)));
                        break;
                    }
                    float _2223 = (_1887.y - _1022.y) / _1885.y;
                    float _2228 = (_1957 - _1022.y) / _1885.y;
                    _2295 = float2(fast::max(_1898.x, fast::min(_2223, _2228)), fast::min(_1898.y, fast::max(_2223, _2228)));
                    break;
                } while(false);
                _1888 = _2295;
                _1888.y -= 0.00390625;
                if (_1888.x >= _1888.y)
                {
                    _2321 = _1882;
                    break;
                }
                bool _1980 = _342.sky_bounce.w > 0.5;
                int2 _1984 = int2(_342.window.xy);
                int2 _1901 = int2(-1);
                int _1989 = int(_342.window.z);
                int _2296;
                float _2297;
                int2 _2298;
                float _2317;
                _2298 = int2(-1);
                _2297 = _1888.x;
                _2296 = 0;
                _2317 = 1000000.0;
                bool _2307;
                float _2318;
                float4 _2322;
                float _2398;
                int2 _2400;
                for (;;)
                {
                    if (_2296 < _1989)
                    {
                        if (_2297 >= _1888.y)
                        {
                            _2322 = _1882;
                            _2307 = true;
                            break;
                        }
                        int2 _2017 = clamp(_1419 + int2(floor((_1083 + (_1930 * _2297)) + float2(0.00390625))), int2(0), _1984 - int2(1));
                        if (all(_2017 == _2298))
                        {
                            _2400 = _2298;
                            _2398 = _2297 + 1.0;
                            _2318 = _2317;
                            int _2135 = _2296 + 1;
                            _2298 = _2400;
                            _2297 = _2398;
                            _2296 = _2135;
                            _2317 = _2318;
                            continue;
                        }
                        float4 _2035 = sdf.sample(sdf_samp, ((float2(_2017) + float2(0.5)) * _1935), level(0.0));
                        float4 _1908 = _2035;
                        float _2319;
                        float _2399;
                        int2 _2401;
                        if (_1908.w > 0.5)
                        {
                            float4 _2050 = albedo.sample(albedo_samp, ((float2(_2017) + float2(0.5)) * _1935), level(0.0));
                            float4 _1909 = _2050;
                            float3 _2061 = emissive.sample(emissive_samp, ((float2(_2017) + float2(0.5)) * _1935), level(0.0)).xyz;
                            float3 _2301;
                            if (_1980 && (_1901.x >= 0))
                            {
                                _2301 = _2061 + ((_2050.xyz * (_1909.w * 0.3183098733425140380859375)) * irradiance.sample(irradiance_samp, ((float2(_1901) + float2(0.5)) * _1935), level(0.0)).xyz);
                            }
                            else
                            {
                                _2301 = _2061;
                            }
                            float _2090 = _1882.w;
                            float4 _2093 = _1882;
                            float3 _2095 = _2093.xyz + (_2301 * _2090);
                            _1882.x = _2095.x;
                            _1882.y = _2095.y;
                            _1882.z = _2095.z;
                            _1882.w *= (1.0 - _1909.w);
                            if (_1882.w <= 0.00999999977648258209228515625)
                            {
                                _2322 = float4(_1882.xyz, 0.0);
                                _2307 = true;
                                break;
                            }
                            _2401 = _2017;
                            _2399 = _2297 + 1.0;
                            _2319 = 0.0;
                        }
                        else
                        {
                            _1901 = _2017;
                            float4 _1911 = _2035;
                            float _2299;
                            do
                            {
                                if (_1911.y < 0.0)
                                {
                                    _2299 = (_1911.w > 0.5) ? (-1000000.0) : 1000000.0;
                                    break;
                                }
                                float _2264 = length(_2035.yz - float2(_2017));
                                _2299 = (_1911.w > 0.5) ? (0.5 - _2264) : (_2264 - 0.5);
                                break;
                            } while(false);
                            _2401 = _2298;
                            _2399 = _2297 + fast::max(_2299 - 1.0, 0.5);
                            _2319 = _2299;
                        }
                        _2400 = _2401;
                        _2398 = _2399;
                        _2318 = _2319;
                        int _2135 = _2296 + 1;
                        _2298 = _2400;
                        _2297 = _2398;
                        _2296 = _2135;
                        _2317 = _2318;
                        continue;
                    }
                    else
                    {
                        _2322 = _2326;
                        _2307 = false;
                        break;
                    }
                }
                if (_2307)
                {
                    _2321 = _2322;
                    break;
                }
                if ((_2297 < _1888.y) && (_2317 < 1.5))
                {
                    _1882.w = 0.0;
                }
                _2321 = _1882;
                break;
            } while(false);
            float4 _1020 = _2321;
            if (_1020.w > 0.0)
            {
                float4 _1024 = float4(0.0);
                for (int _2334 = 0; _2334 < 4; _2334++)
                {
                    int _1220 = (4 * _1067) + _2334;
                    int2 _1028 = _1825;
                    _1024 += above.sample(above_samp, ((float2((_1184 * _1825) + int2(spvSMod(_1220, _1028.x), _1220 / _1028.x)) + float2(0.5)) * _1000), level(0.0));
                }
                _1020 = float4(_1020.xyz + (_1024.xyz * (_1020.w * 0.25)), (_1020.w * 0.25) * _1024.w);
            }
            _1264 = _2293 + (_1020 * (_1014.x * _1014.y));
        }
        _2397 = _2293;
        break;
    } while(false);
    out._entryPointOutput = _2397;
    return out;
}
