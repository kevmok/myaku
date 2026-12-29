#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct VfxOverdrawUniform
{
    uint4 flags;
    float4 projection;
    float4 screen_fade;
    float4 look;
    float4 erode;
    float4 burn;
    float4 polar;
    float4 uv_transform;
    float4 animation;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 raw [[user(locn0)]];
    float4 color [[user(locn1)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant VfxOverdrawUniform& _109 [[buffer(0)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> base_tex [[texture(1)]], texture2d<float> gradient_lut [[texture(2)]], texture2d<float> motion_tex [[texture(3)]], sampler depth_samp [[sampler(0)]], sampler base_samp [[sampler(1)]], sampler gradient_samp [[sampler(2)]], sampler motion_samp [[sampler(3)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _905 = (in.raw * _109.uv_transform.xy) + _109.uv_transform.zw;
    float2 _957 = (in.raw * 2.0) - float2(1.0);
    float2 _906 = _957;
    float _963 = fast::clamp(in.color.w * _109.look.z, 0.0, 1.0);
    float _2346;
    if ((_109.flags.x & 8192u) == 0u)
    {
        float _2342;
        do
        {
            float4 _1220 = scene_depth.sample(depth_samp, (gl_FragCoord.xy * _109.screen_fade.xy), level(0.0));
            float _1221 = _1220.x;
            float3 _1230 = float3(_109.projection.x, _109.projection.y, float(_109.projection.z == 0.0));
            float3 _1196 = _1230;
            float3 _1202 = _1230;
            float _2340;
            do
            {
                if (_1202.z > 0.5)
                {
                    _2340 = (_1202.y - _1221) / _1202.x;
                    break;
                }
                float _1316 = _1221 + _1202.x;
                _2340 = _1202.y / ((_1316 == 0.0) ? 1.0 : _1316);
                break;
            } while(false);
            float3 _1204 = _1230;
            float _2341;
            do
            {
                if (_1204.z > 0.5)
                {
                    _2341 = (_1204.y - gl_FragCoord.z) / _1204.x;
                    break;
                }
                float _1347 = gl_FragCoord.z + _1204.x;
                _2341 = _1204.y / ((_1347 == 0.0) ? 1.0 : _1347);
                break;
            } while(false);
            float _1252 = (((_1196.z > 0.5) || (_1196.x < 0.0)) ? (_1221 == 1.0) : (_1221 == 0.0)) ? fast::max(_109.screen_fade.z, 1.0) : (_2340 - _2341);
            if (((_109.flags.x & 32u) == 0u) || (_109.screen_fade.z <= 0.0))
            {
                _2342 = step(0.0, _1252);
                break;
            }
            float _1267 = fast::clamp(_1252 / _109.screen_fade.z, 0.0, 1.0);
            float _1278 = 0.5 * powr(fast::clamp(2.0 * fast::min(_1267, 1.0 - _1267), 0.0, 1.0), fast::max(_109.screen_fade.w, 1.0));
            _2342 = (_1267 < 0.5) ? _1278 : (1.0 - _1278);
            break;
        } while(false);
        _2346 = _963 * _2342;
    }
    else
    {
        _2346 = _963;
    }
    float _2347;
    if ((_109.flags.x & 1024u) != 0u)
    {
        _2347 = _2346 * (1.0 - smoothstep(0.0, 1.0, abs(_906.x)));
    }
    else
    {
        _2347 = _2346;
    }
    float _2348;
    if ((_109.flags.x & 2048u) != 0u)
    {
        _2348 = _2347 * (exp((-4.0) * dot(_957, _957)) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, length(_957))));
    }
    else
    {
        _2348 = _2347;
    }
    float _2354;
    if ((_109.flags.x & 4096u) != 0u)
    {
        _2354 = _2348 * (1.0 - smoothstep(0.0, 1.0, abs(_906.x) + abs(_906.y)));
    }
    else
    {
        _2354 = _2348;
    }
    if ((_109.flags.x & 8u) != 0u)
    {
        float2 _1020 = (_905 * _109.erode.w) + _109.animation.xy;
        float2 _1401 = floor(_1020);
        float2 _1403 = fract(_1020);
        float2 _1393 = (_1403 * _1403) * (float2(3.0) - (_1403 * 2.0));
        float3 _1439 = fract(_1401.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1433 = _1439 + float3(dot(_1439, _1439.yzx + float3(33.3300018310546875)));
        float3 _1464 = fract((_1401 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1458 = _1464 + float3(dot(_1464, _1464.yzx + float3(33.3300018310546875)));
        float3 _1489 = fract((_1401 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1483 = _1489 + float3(dot(_1489, _1489.yzx + float3(33.3300018310546875)));
        float3 _1514 = fract((_1401 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1508 = _1514 + float3(dot(_1514, _1514.yzx + float3(33.3300018310546875)));
        float2 _1025 = _1020 + float2(19.409999847412109375);
        float2 _1542 = floor(_1025);
        float2 _1544 = fract(_1025);
        float2 _1534 = (_1544 * _1544) * (float2(3.0) - (_1544 * 2.0));
        float3 _1580 = fract(_1542.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1574 = _1580 + float3(dot(_1580, _1580.yzx + float3(33.3300018310546875)));
        float3 _1605 = fract((_1542 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1599 = _1605 + float3(dot(_1605, _1605.yzx + float3(33.3300018310546875)));
        float3 _1630 = fract((_1542 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1624 = _1630 + float3(dot(_1630, _1630.yzx + float3(33.3300018310546875)));
        float3 _1655 = fract((_1542 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1649 = _1655 + float3(dot(_1655, _1655.yzx + float3(33.3300018310546875)));
        float2 _1029 = float2(mix(mix(fract((_1433.x + _1433.y) * _1433.z), fract((_1458.x + _1458.y) * _1458.z), _1393.x), mix(fract((_1483.x + _1483.y) * _1483.z), fract((_1508.x + _1508.y) * _1508.z), _1393.x), _1393.y), mix(mix(fract((_1574.x + _1574.y) * _1574.z), fract((_1599.x + _1599.y) * _1599.z), _1534.x), mix(fract((_1624.x + _1624.y) * _1624.z), fract((_1649.x + _1649.y) * _1649.z), _1534.x), _1534.y)) - float2(0.5);
        _905 += (_1029 * _109.erode.z);
    }
    float _2355;
    if ((_109.flags.x & 4u) != 0u)
    {
        float2 _1041 = (_905 * 2.0) - float2(1.0);
        float2 _918 = _1041;
        float _1690 = length(_1041);
        float _1692 = fwidth(_1690);
        float _1696 = fast::max(fast::max(_1692, _109.animation.z), 9.9999997473787516355514526367188e-06);
        float _1705 = 1.0 - smoothstep(_109.polar.y - _1696, _109.polar.y, _1690);
        float _2349;
        if (_109.polar.x > 0.0)
        {
            _2349 = _1705 * smoothstep(_109.polar.x, _109.polar.x + _1696, _1690);
        }
        else
        {
            _2349 = _1705;
        }
        float _2350;
        if (_109.polar.w < 6.28317546844482421875)
        {
            float _1739 = fract((((_1690 > 9.9999999747524270787835121154785e-07) ? precise::atan2(_918.y, _918.x) : 0.0) - _109.polar.z) * 0.15915493667125701904296875) * 6.283185482025146484375;
            float _1748 = fast::max(9.9999997473787516355514526367188e-06, fast::min(0.5 * _109.polar.w, _1696 / fast::max(_1690, 0.001000000047497451305389404296875)));
            _2350 = _2349 * (smoothstep(0.0, _1748, _1739) * (1.0 - smoothstep(_109.polar.w - _1748, _109.polar.w, _1739)));
        }
        else
        {
            _2350 = _2349;
        }
        _2355 = _2354 * _2350;
    }
    else
    {
        _2355 = _2354;
    }
    float _2365;
    if ((_109.flags.x & 16u) != 0u)
    {
        float _1049 = _905.x;
        float _1052 = _905.x;
        _905.x = fast::clamp(_905.x, 0.0, 1.0);
        _2365 = _2355 * (smoothstep(0.0, 0.07999999821186065673828125, _1049) * (1.0 - smoothstep(0.920000016689300537109375, 1.0, _1052)));
    }
    else
    {
        _2365 = _2355;
    }
    float4 _921;
    if ((_109.flags.x & 128u) != 0u)
    {
        uint2 _1815 = clamp(_109.flags.yz, uint2(1u), uint2(4096u));
        uint2 _1780 = _1815;
        uint _1821 = (_1780.x * _1780.y) - 1u;
        float _1826 = fast::clamp(_109.look.w, 0.0, float(_1821));
        uint _1828 = uint(_1826);
        float _1830 = fract(_1826);
        uint2 _1785 = uint2(base_tex.get_width(), base_tex.get_height());
        float2 _1841 = float2(float(_1785.x), float(_1785.y));
        float2 _2356;
        if ((_109.flags.x & 256u) != 0u)
        {
            uint2 _1791 = uint2(motion_tex.get_width(), motion_tex.get_height());
            uint2 _1797 = _1815;
            float2 _1929 = fast::min(float2(0.5), (float2(_1815) * 0.5) / float2(float(_1791.x), float(_1791.y)));
            _2356 = ((((motion_tex.sample(motion_samp, ((float2(float(_1828 % _1797.x), float(_1828 / _1797.x)) + fast::clamp(_905, _1929, float2(1.0) - _1929)) / float2(_1815)), level(0.0)).xy * 2.0) - float2(1.0)) * _109.animation.w) * float2(_1815)) / _1841;
        }
        else
        {
            _2356 = float2(0.0);
        }
        uint2 _1803 = _1815;
        float2 _1961 = fast::min(float2(0.5), (float2(_1815) * 0.5) / _1841);
        uint _1896 = min((_1828 + 1u), _1821);
        uint2 _1808 = _1815;
        float2 _1993 = fast::min(float2(0.5), (float2(_1815) * 0.5) / _1841);
        _921 = mix(base_tex.sample(base_samp, ((float2(float(_1828 % _1803.x), float(_1828 / _1803.x)) + fast::clamp(_905 - (_2356 * _1830), _1961, float2(1.0) - _1961)) / float2(_1815)), level(0.0)), base_tex.sample(base_samp, ((float2(float(_1896 % _1808.x), float(_1896 / _1808.x)) + fast::clamp(_905 + (_2356 * (1.0 - _1830)), _1993, float2(1.0) - _1993)) / float2(_1815)), level(0.0)), float4(_1830));
    }
    else
    {
        _921 = base_tex.sample(base_samp, _905, level(0.0));
    }
    float _2357;
    if ((_109.flags.x & 512u) != 0u)
    {
        float2 _1083 = (_905 * _109.erode.w) + _109.animation.xy;
        float2 _2032 = floor(_1083);
        float2 _2034 = fract(_1083);
        float2 _2024 = (_2034 * _2034) * (float2(3.0) - (_2034 * 2.0));
        float3 _2070 = fract(_2032.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2064 = _2070 + float3(dot(_2070, _2070.yzx + float3(33.3300018310546875)));
        float3 _2095 = fract((_2032 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2089 = _2095 + float3(dot(_2095, _2095.yzx + float3(33.3300018310546875)));
        float3 _2120 = fract((_2032 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2114 = _2120 + float3(dot(_2120, _2120.yzx + float3(33.3300018310546875)));
        float3 _2145 = fract((_2032 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2139 = _2145 + float3(dot(_2145, _2145.yzx + float3(33.3300018310546875)));
        float2 _1090 = (_1083 * 2.13000011444091796875) + float2(7.30000019073486328125);
        float2 _2173 = floor(_1090);
        float2 _2175 = fract(_1090);
        float2 _2165 = (_2175 * _2175) * (float2(3.0) - (_2175 * 2.0));
        float3 _2211 = fract(_2173.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2205 = _2211 + float3(dot(_2211, _2211.yzx + float3(33.3300018310546875)));
        float3 _2236 = fract((_2173 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2230 = _2236 + float3(dot(_2236, _2236.yzx + float3(33.3300018310546875)));
        float3 _2261 = fract((_2173 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2255 = _2261 + float3(dot(_2261, _2261.yzx + float3(33.3300018310546875)));
        float3 _2286 = fract((_2173 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2280 = _2286 + float3(dot(_2286, _2286.yzx + float3(33.3300018310546875)));
        _2357 = (mix(mix(fract((_2064.x + _2064.y) * _2064.z), fract((_2089.x + _2089.y) * _2089.z), _2024.x), mix(fract((_2114.x + _2114.y) * _2114.z), fract((_2139.x + _2139.y) * _2139.z), _2024.x), _2024.y) * 0.699999988079071044921875) + (mix(mix(fract((_2205.x + _2205.y) * _2205.z), fract((_2230.x + _2230.y) * _2230.z), _2165.x), mix(fract((_2255.x + _2255.y) * _2255.z), fract((_2280.x + _2280.y) * _2280.z), _2165.x), _2165.y) * 0.300000011920928955078125);
    }
    else
    {
        _2357 = 1.0;
    }
    float _1098 = _921.w * _2357;
    float _2367;
    if ((_109.flags.x & 64u) != 0u)
    {
        float _1106 = fast::max(2.0, floor(_109.burn.w)) - 1.0;
        _2367 = rint(_1098 * _1106) / _1106;
    }
    else
    {
        _2367 = _1098;
    }
    float _2369;
    if ((_109.flags.x & 16384u) != 0u)
    {
        float _1125 = fast::max(_921.x, fast::max(_921.y, _921.z)) * _2357;
        float _2359;
        if ((_109.flags.x & 64u) != 0u)
        {
            float _1132 = fast::max(2.0, floor(_109.burn.w)) - 1.0;
            _2359 = rint(_1125 * _1132) / _1132;
        }
        else
        {
            _2359 = _1125;
        }
        float4 _936 = gradient_lut.sample(gradient_samp, float2(fast::clamp(_2359, 0.0, 1.0), 0.5), level(0.0));
        _2369 = _2365 * _936.w;
    }
    else
    {
        _2369 = _2365;
    }
    float _2370;
    if ((_109.flags.x & 1u) != 0u)
    {
        _2370 = _2369 * smoothstep(_109.erode.x, _109.erode.x + fast::max(_109.erode.y, 9.9999997473787516355514526367188e-06), _2367);
    }
    else
    {
        float _2371;
        if ((_109.flags.x & 16384u) != 0u)
        {
            _2371 = _2369 * _921.w;
        }
        else
        {
            _2371 = _2369 * _2367;
        }
        _2370 = _2371;
    }
    out._entryPointOutput = float4(1.0, float(_2370 > 9.9999997473787516355514526367188e-05), 0.0, 0.0);
    return out;
}
