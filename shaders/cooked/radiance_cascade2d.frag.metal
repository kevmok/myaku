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

constant float4 _2385 = {};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant RadianceCascadeUniform& _340 [[buffer(0)]], texture2d<float> sdf [[texture(0)]], texture2d<float> albedo [[texture(1)]], texture2d<float> emissive [[texture(2)]], texture2d<float> irradiance [[texture(3)]], texture2d<float> above [[texture(4)]], sampler sdf_samp [[sampler(0)]], sampler albedo_samp [[sampler(1)]], sampler emissive_samp [[sampler(2)]], sampler irradiance_samp [[sampler(3)]], sampler above_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _2455;
    do
    {
        int _1059 = int(_340.interval.z);
        int _1317 = 1 << _1059;
        int2 _1323 = int2(int(_340.probe.y) / _1317, _1317);
        int2 _1001 = _1323;
        int2 _1068 = int2(gl_FragCoord.xy) / _1323;
        if (any(_1068 >= int2(_340.probe.zw)))
        {
            _2455 = float4(0.0);
            break;
        }
        int2 _1005 = int2(gl_FragCoord.xy) - (_1068 * _1323);
        int _1092 = (_1005.y * _1001.x) + _1005.x;
        float2 _2347;
        do
        {
            int _1340 = int(_340.probe.y);
            int _1343 = (4 * _1092) + 2;
            int _1346 = _1343 / _1340;
            int _1351 = _1343 - (_1346 * _1340);
            bool _1355 = (2 * _1351) > _1340;
            float _1364 = float(_1355 ? (_1340 - _1351) : _1351) / _340.probe.y;
            float _2479 = _1364 * _1364;
            float _1368 = 2.4674012660980224609375 * _2479;
            float _1382 = (_1364 * 1.57079637050628662109375) * (1.0 + (_1368 * ((-0.16666667163372039794921875) + (_1368 * (0.008333333767950534820556640625 + (_1368 * ((-0.00019841270113829523324966430664062) + (_2479 * 6.7994965320394840091466903686523e-06))))))));
            float _1394 = 1.0 + (_1368 * ((-0.5) + (_1368 * (0.0416666679084300994873046875 + (_1368 * ((-0.001388888922519981861114501953125) + (_2479 * 6.1195467424113303422927856445312e-05)))))));
            float2 _1335 = select(float2(_1394, _1382), float2(_1382, _1394), bool2(_1355));
            if ((2 * _1351) == _1340)
            {
                _1335 = float2(0.707106769084930419921875);
            }
            if (_1346 == 0)
            {
                _2347 = _1335;
                break;
            }
            if (_1346 == 1)
            {
                _2347 = float2(-_1335.y, _1335.x);
                break;
            }
            if (_1346 == 2)
            {
                _2347 = -_1335;
                break;
            }
            _2347 = float2(_1335.y, -_1335.x);
            break;
        } while(false);
        int _1099 = int(_340.probe.x);
        int2 _1460 = (int2(_340.window_origin.zw - _340.window_origin.xy) + ((int2(_340.grid_origin.xy) + _1068) * int2(_1099))) + int2(_1099 / 2);
        float2 _1108 = _2347 * _340.interval.x;
        if (_340.window.w > 0.5)
        {
            float _1117 = _340.interval.y - _340.interval.x;
            float2 _1017 = _1108;
            float2 _1018 = _2347;
            float4 _2444;
            do
            {
                float4 _1463 = float4(0.0, 0.0, 0.0, 1.0);
                float2 _1500 = float2(1.0) / _340.window.xy;
                float2 _1465 = -float2(_1460);
                float _1508 = _1465.x + _340.window.x;
                float2 _1471 = float2(0.0, 1000000.0);
                float2 _2417;
                do
                {
                    if (abs(_1018.x) < 9.9999999747524270787835121154785e-07)
                    {
                        _2417 = select(float2(0.0, 1000000.0), float2(1.0, 0.0), bool2(((_1017.x + 0.00390625) < _1465.x) || ((_1017.x + 0.00390625) >= _1508)));
                        break;
                    }
                    float _1745 = (_1465.x - _1017.x) / _1018.x;
                    float _1750 = (_1508 - _1017.x) / _1018.x;
                    _2417 = float2(fast::max(_1471.x, fast::min(_1745, _1750)), fast::min(_1471.y, fast::max(_1745, _1750)));
                    break;
                } while(false);
                float2 _1466 = _2417;
                float _1520 = _1465.y + _340.window.y;
                float2 _1476 = _2417;
                float2 _2418;
                do
                {
                    if (abs(_1018.y) < 9.9999999747524270787835121154785e-07)
                    {
                        _2418 = select(_2417, float2(1.0, 0.0), bool2(((_1017.y + 0.00390625) < _1465.y) || ((_1017.y + 0.00390625) >= _1520)));
                        break;
                    }
                    float _1794 = (_1465.y - _1017.y) / _1018.y;
                    float _1799 = (_1520 - _1017.y) / _1018.y;
                    _2418 = float2(fast::max(_1476.x, fast::min(_1794, _1799)), fast::min(_1476.y, fast::max(_1794, _1799)));
                    break;
                } while(false);
                _1466 = _2418;
                _1466.y -= 0.00390625;
                bool _1535 = _340.sky_bounce.w > 0.5;
                int2 _1539 = int2(_340.window.xy);
                int2 _1479 = int2(-1);
                int _1544 = int(_340.window.z);
                int _2419;
                float _2420;
                int2 _2421;
                float _2440;
                _2421 = int2(-1);
                _2420 = _1466.x;
                _2419 = 0;
                _2440 = 1000000.0;
                bool _2430;
                float _2441;
                float4 _2445;
                float _2465;
                int2 _2467;
                for (;;)
                {
                    if (_2419 < _1544)
                    {
                        if ((_2420 >= _1466.y) || ((floor((_2420 * 256.0) + 0.5) * 0.00390625) >= _1117))
                        {
                            _2445 = _1463;
                            _2430 = true;
                            break;
                        }
                        int2 _1577 = clamp(_1460 + int2(floor((_1108 + (_2347 * _2420)) + float2(0.00390625))), int2(0), _1539 - int2(1));
                        if (all(_1577 == _2421))
                        {
                            _2467 = _2421;
                            _2465 = _2420 + 1.0;
                            _2441 = _2440;
                            int _1695 = _2419 + 1;
                            _2421 = _2467;
                            _2420 = _2465;
                            _2419 = _1695;
                            _2440 = _2441;
                            continue;
                        }
                        float4 _1595 = sdf.sample(sdf_samp, ((float2(_1577) + float2(0.5)) * _1500), level(0.0));
                        float4 _1487 = _1595;
                        float _2442;
                        float _2466;
                        int2 _2468;
                        if (_1487.w > 0.5)
                        {
                            float4 _1610 = albedo.sample(albedo_samp, ((float2(_1577) + float2(0.5)) * _1500), level(0.0));
                            float4 _1488 = _1610;
                            float3 _1621 = emissive.sample(emissive_samp, ((float2(_1577) + float2(0.5)) * _1500), level(0.0)).xyz;
                            float3 _2424;
                            if (_1535 && (_1479.x >= 0))
                            {
                                _2424 = _1621 + ((_1610.xyz * (_1488.w * 0.3183098733425140380859375)) * irradiance.sample(irradiance_samp, ((float2(_1479) + float2(0.5)) * _1500), level(0.0)).xyz);
                            }
                            else
                            {
                                _2424 = _1621;
                            }
                            float _1650 = _1463.w;
                            float4 _1653 = _1463;
                            float3 _1655 = _1653.xyz + (_2424 * _1650);
                            _1463.x = _1655.x;
                            _1463.y = _1655.y;
                            _1463.z = _1655.z;
                            _1463.w *= (1.0 - _1488.w);
                            if (_1463.w <= 0.00999999977648258209228515625)
                            {
                                _2445 = float4(_1463.xyz, 0.0);
                                _2430 = true;
                                break;
                            }
                            _2468 = _1577;
                            _2466 = _2420 + 1.0;
                            _2442 = 0.0;
                        }
                        else
                        {
                            _1479 = _1577;
                            float4 _1490 = _1595;
                            float _2422;
                            do
                            {
                                if (_1490.y < 0.0)
                                {
                                    _2422 = (_1490.w > 0.5) ? (-1000000.0) : 1000000.0;
                                    break;
                                }
                                float _1842 = length(_1595.yz - float2(_1577));
                                _2422 = (_1490.w > 0.5) ? (0.5 - _1842) : (_1842 - 0.5);
                                break;
                            } while(false);
                            _2468 = _2421;
                            _2466 = _2420 + fast::max(_2422 - 1.0, 0.5);
                            _2442 = _2422;
                        }
                        _2467 = _2468;
                        _2465 = _2466;
                        _2441 = _2442;
                        int _1695 = _2419 + 1;
                        _2421 = _2467;
                        _2420 = _2465;
                        _2419 = _1695;
                        _2440 = _2441;
                        continue;
                    }
                    else
                    {
                        _2445 = _2385;
                        _2430 = false;
                        break;
                    }
                }
                if (_2430)
                {
                    _2444 = _2445;
                    break;
                }
                if (((_2420 < _1466.y) && ((floor((_2420 * 256.0) + 0.5) * 0.00390625) < _1117)) && (_2440 < 1.5))
                {
                    _1463.w = 0.0;
                }
                _2444 = _1463;
                break;
            } while(false);
            float4 _1015 = _2444;
            _2455 = float4(_2444.xyz + (_340.sky_bounce.xyz * _1015.w), _1015.w);
            break;
        }
        uint2 _1020 = uint2(above.get_width(), above.get_height());
        float2 _1021;
        _1021.x = float(_1020.x);
        _1021.y = float(_1020.y);
        _1021 = float2(1.0) / _1021;
        int _1864 = 1 << (_1059 + 1);
        int2 _1870 = int2(int(_340.upper.y) / _1864, _1864);
        int2 _1165 = (int2(2) * (int2(_340.grid_origin.xy) + _1068)) - int2(1);
        int2 _1025 = _1165;
        int _1876 = _1025.x / 4;
        int _1892 = _1025.y / 4;
        int2 _1172 = int2(((_1025.x - (_1876 * 4)) < 0) ? (_1876 - 1) : _1876, ((_1025.y - (_1892 * 4)) < 0) ? (_1892 - 1) : _1892);
        float2 _1179 = float2(_1165 - (int2(4) * _1172)) * 0.25;
        float4 _2349;
        float4 _2382;
        _2382 = _2385;
        _2349 = float4(0.0);
        float4 _1305;
        float4 _2463;
        for (int _2348 = 0; _2348 < 4; _2382 = _2463, _2349 = _1305, _2348++)
        {
            int2 _1189 = int2(spvSMod(_2348, 2), _2348 / 2);
            float2 _1035 = mix(float2(1.0) - _1179, _1179, float2(_1189));
            int2 _1211 = clamp((_1172 + _1189) - int2(_340.grid_origin.zw), int2(0), int2(_340.upper.zw) - int2(1));
            int _1214 = int(_340.upper.x);
            float2 _1230 = (float2(((int2(_340.window_origin.zw - _340.window_origin.xy) + ((int2(_340.grid_origin.zw) + _1211) * int2(_1214))) + int2(_1214 / 2)) - _1460) + (_2347 * _340.interval.y)) - _1108;
            float _1232 = length(_1230);
            float4 _1043 = float4(0.0, 0.0, 0.0, 1.0);
            if (_1232 > 0.0)
            {
                float2 _1239 = _1230 / float2(_1232);
                float _1931 = floor((_1232 * 256.0) + 0.5) * 0.00390625;
                float2 _1046 = _1108;
                float2 _1047 = _1239;
                float4 _2377;
                do
                {
                    float4 _1934 = float4(0.0, 0.0, 0.0, 1.0);
                    float2 _1971 = float2(1.0) / _340.window.xy;
                    float2 _1936 = -float2(_1460);
                    float _1979 = _1936.x + _340.window.x;
                    float2 _1942 = float2(0.0, 1000000.0);
                    float2 _2350;
                    do
                    {
                        if (abs(_1047.x) < 9.9999999747524270787835121154785e-07)
                        {
                            _2350 = select(float2(0.0, 1000000.0), float2(1.0, 0.0), bool2(((_1046.x + 0.00390625) < _1936.x) || ((_1046.x + 0.00390625) >= _1979)));
                            break;
                        }
                        float _2216 = (_1936.x - _1046.x) / _1047.x;
                        float _2221 = (_1979 - _1046.x) / _1047.x;
                        _2350 = float2(fast::max(_1942.x, fast::min(_2216, _2221)), fast::min(_1942.y, fast::max(_2216, _2221)));
                        break;
                    } while(false);
                    float2 _1937 = _2350;
                    float _1991 = _1936.y + _340.window.y;
                    float2 _1947 = _2350;
                    float2 _2351;
                    do
                    {
                        if (abs(_1047.y) < 9.9999999747524270787835121154785e-07)
                        {
                            _2351 = select(_2350, float2(1.0, 0.0), bool2(((_1046.y + 0.00390625) < _1936.y) || ((_1046.y + 0.00390625) >= _1991)));
                            break;
                        }
                        float _2265 = (_1936.y - _1046.y) / _1047.y;
                        float _2270 = (_1991 - _1046.y) / _1047.y;
                        _2351 = float2(fast::max(_1947.x, fast::min(_2265, _2270)), fast::min(_1947.y, fast::max(_2265, _2270)));
                        break;
                    } while(false);
                    _1937 = _2351;
                    _1937.y -= 0.00390625;
                    bool _2006 = _340.sky_bounce.w > 0.5;
                    int2 _2010 = int2(_340.window.xy);
                    int2 _1950 = int2(-1);
                    int _2015 = int(_340.window.z);
                    int _2352;
                    float _2353;
                    int2 _2354;
                    float _2373;
                    _2354 = int2(-1);
                    _2353 = _1937.x;
                    _2352 = 0;
                    _2373 = 1000000.0;
                    bool _2363;
                    float _2374;
                    float4 _2378;
                    float _2456;
                    int2 _2458;
                    for (;;)
                    {
                        if (_2352 < _2015)
                        {
                            if ((_2353 >= _1937.y) || ((floor((_2353 * 256.0) + 0.5) * 0.00390625) >= _1931))
                            {
                                _2378 = _1934;
                                _2363 = true;
                                break;
                            }
                            int2 _2048 = clamp(_1460 + int2(floor((_1108 + (_1239 * _2353)) + float2(0.00390625))), int2(0), _2010 - int2(1));
                            if (all(_2048 == _2354))
                            {
                                _2458 = _2354;
                                _2456 = _2353 + 1.0;
                                _2374 = _2373;
                                int _2166 = _2352 + 1;
                                _2354 = _2458;
                                _2353 = _2456;
                                _2352 = _2166;
                                _2373 = _2374;
                                continue;
                            }
                            float4 _2066 = sdf.sample(sdf_samp, ((float2(_2048) + float2(0.5)) * _1971), level(0.0));
                            float4 _1958 = _2066;
                            float _2375;
                            float _2457;
                            int2 _2459;
                            if (_1958.w > 0.5)
                            {
                                float4 _2081 = albedo.sample(albedo_samp, ((float2(_2048) + float2(0.5)) * _1971), level(0.0));
                                float4 _1959 = _2081;
                                float3 _2092 = emissive.sample(emissive_samp, ((float2(_2048) + float2(0.5)) * _1971), level(0.0)).xyz;
                                float3 _2357;
                                if (_2006 && (_1950.x >= 0))
                                {
                                    _2357 = _2092 + ((_2081.xyz * (_1959.w * 0.3183098733425140380859375)) * irradiance.sample(irradiance_samp, ((float2(_1950) + float2(0.5)) * _1971), level(0.0)).xyz);
                                }
                                else
                                {
                                    _2357 = _2092;
                                }
                                float _2121 = _1934.w;
                                float4 _2124 = _1934;
                                float3 _2126 = _2124.xyz + (_2357 * _2121);
                                _1934.x = _2126.x;
                                _1934.y = _2126.y;
                                _1934.z = _2126.z;
                                _1934.w *= (1.0 - _1959.w);
                                if (_1934.w <= 0.00999999977648258209228515625)
                                {
                                    _2378 = float4(_1934.xyz, 0.0);
                                    _2363 = true;
                                    break;
                                }
                                _2459 = _2048;
                                _2457 = _2353 + 1.0;
                                _2375 = 0.0;
                            }
                            else
                            {
                                _1950 = _2048;
                                float4 _1961 = _2066;
                                float _2355;
                                do
                                {
                                    if (_1961.y < 0.0)
                                    {
                                        _2355 = (_1961.w > 0.5) ? (-1000000.0) : 1000000.0;
                                        break;
                                    }
                                    float _2313 = length(_2066.yz - float2(_2048));
                                    _2355 = (_1961.w > 0.5) ? (0.5 - _2313) : (_2313 - 0.5);
                                    break;
                                } while(false);
                                _2459 = _2354;
                                _2457 = _2353 + fast::max(_2355 - 1.0, 0.5);
                                _2375 = _2355;
                            }
                            _2458 = _2459;
                            _2456 = _2457;
                            _2374 = _2375;
                            int _2166 = _2352 + 1;
                            _2354 = _2458;
                            _2353 = _2456;
                            _2352 = _2166;
                            _2373 = _2374;
                            continue;
                        }
                        else
                        {
                            _2378 = _2382;
                            _2363 = false;
                            break;
                        }
                    }
                    if (_2363)
                    {
                        _2377 = _2378;
                        break;
                    }
                    if (((_2353 < _1937.y) && ((floor((_2353 * 256.0) + 0.5) * 0.00390625) < _1931)) && (_2373 < 1.5))
                    {
                        _1934.w = 0.0;
                    }
                    _2377 = _1934;
                    break;
                } while(false);
                _1043 = _2377;
                _2463 = _2377;
            }
            else
            {
                _2463 = _2382;
            }
            if (_1043.w > 0.0)
            {
                float4 _1049 = float4(0.0);
                for (int _2390 = 0; _2390 < 4; _2390++)
                {
                    int _1261 = (4 * _1092) + _2390;
                    int2 _1053 = _1870;
                    _1049 += above.sample(above_samp, ((float2((_1211 * _1870) + int2(spvSMod(_1261, _1053.x), _1261 / _1053.x)) + float2(0.5)) * _1021), level(0.0));
                }
                _1043 = float4(_1043.xyz + (_1049.xyz * (_1043.w * 0.25)), (_1043.w * 0.25) * _1049.w);
            }
            _1305 = _2349 + (_1043 * (_1035.x * _1035.y));
        }
        _2455 = _2349;
        break;
    } while(false);
    out._entryPointOutput = _2455;
    return out;
}
