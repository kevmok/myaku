#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct VfxFragUniform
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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant VfxFragUniform& _109 [[buffer(0)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> base_tex [[texture(1)]], texture2d<float> gradient_lut [[texture(2)]], texture2d<float> motion_tex [[texture(3)]], sampler depth_samp [[sampler(0)]], sampler base_samp [[sampler(1)]], sampler gradient_samp [[sampler(2)]], sampler motion_samp [[sampler(3)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _958 = (in.raw * _109.uv_transform.xy) + _109.uv_transform.zw;
    float2 _1012 = (in.raw * 2.0) - float2(1.0);
    float2 _959 = _1012;
    float _1018 = fast::clamp(in.color.w * _109.look.z, 0.0, 1.0);
    float _2460;
    if ((_109.flags.x & 8192u) == 0u)
    {
        float _2456;
        do
        {
            float4 _1327 = scene_depth.sample(depth_samp, (gl_FragCoord.xy * _109.screen_fade.xy), level(0.0));
            float _1328 = _1327.x;
            float3 _1337 = float3(_109.projection.x, _109.projection.y, float(_109.projection.z == 0.0));
            float3 _1303 = _1337;
            float3 _1309 = _1337;
            float _2454;
            do
            {
                if (_1309.z > 0.5)
                {
                    _2454 = (_1309.y - _1328) / _1309.x;
                    break;
                }
                float _1423 = _1328 + _1309.x;
                _2454 = _1309.y / ((_1423 == 0.0) ? 1.0 : _1423);
                break;
            } while(false);
            float3 _1311 = _1337;
            float _2455;
            do
            {
                if (_1311.z > 0.5)
                {
                    _2455 = (_1311.y - gl_FragCoord.z) / _1311.x;
                    break;
                }
                float _1454 = gl_FragCoord.z + _1311.x;
                _2455 = _1311.y / ((_1454 == 0.0) ? 1.0 : _1454);
                break;
            } while(false);
            float _1359 = (((_1303.z > 0.5) || (_1303.x < 0.0)) ? (_1328 == 1.0) : (_1328 == 0.0)) ? fast::max(_109.screen_fade.z, 1.0) : (_2454 - _2455);
            if (((_109.flags.x & 32u) == 0u) || (_109.screen_fade.z <= 0.0))
            {
                _2456 = step(0.0, _1359);
                break;
            }
            float _1374 = fast::clamp(_1359 / _109.screen_fade.z, 0.0, 1.0);
            float _1385 = 0.5 * powr(fast::clamp(2.0 * fast::min(_1374, 1.0 - _1374), 0.0, 1.0), fast::max(_109.screen_fade.w, 1.0));
            _2456 = (_1374 < 0.5) ? _1385 : (1.0 - _1385);
            break;
        } while(false);
        _2460 = _1018 * _2456;
    }
    else
    {
        _2460 = _1018;
    }
    float _2461;
    if ((_109.flags.x & 1024u) != 0u)
    {
        _2461 = _2460 * (1.0 - smoothstep(0.0, 1.0, abs(_959.x)));
    }
    else
    {
        _2461 = _2460;
    }
    float _2462;
    if ((_109.flags.x & 2048u) != 0u)
    {
        _2462 = _2461 * (exp((-4.0) * dot(_1012, _1012)) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, length(_1012))));
    }
    else
    {
        _2462 = _2461;
    }
    float _2468;
    if ((_109.flags.x & 4096u) != 0u)
    {
        _2468 = _2462 * (1.0 - smoothstep(0.0, 1.0, abs(_959.x) + abs(_959.y)));
    }
    else
    {
        _2468 = _2462;
    }
    if ((_109.flags.x & 8u) != 0u)
    {
        float2 _1075 = (_958 * _109.erode.w) + _109.animation.xy;
        float2 _1508 = floor(_1075);
        float2 _1510 = fract(_1075);
        float2 _1500 = (_1510 * _1510) * (float2(3.0) - (_1510 * 2.0));
        float3 _1546 = fract(_1508.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1540 = _1546 + float3(dot(_1546, _1546.yzx + float3(33.3300018310546875)));
        float3 _1571 = fract((_1508 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1565 = _1571 + float3(dot(_1571, _1571.yzx + float3(33.3300018310546875)));
        float3 _1596 = fract((_1508 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1590 = _1596 + float3(dot(_1596, _1596.yzx + float3(33.3300018310546875)));
        float3 _1621 = fract((_1508 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1615 = _1621 + float3(dot(_1621, _1621.yzx + float3(33.3300018310546875)));
        float2 _1080 = _1075 + float2(19.409999847412109375);
        float2 _1649 = floor(_1080);
        float2 _1651 = fract(_1080);
        float2 _1641 = (_1651 * _1651) * (float2(3.0) - (_1651 * 2.0));
        float3 _1687 = fract(_1649.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1681 = _1687 + float3(dot(_1687, _1687.yzx + float3(33.3300018310546875)));
        float3 _1712 = fract((_1649 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1706 = _1712 + float3(dot(_1712, _1712.yzx + float3(33.3300018310546875)));
        float3 _1737 = fract((_1649 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1731 = _1737 + float3(dot(_1737, _1737.yzx + float3(33.3300018310546875)));
        float3 _1762 = fract((_1649 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1756 = _1762 + float3(dot(_1762, _1762.yzx + float3(33.3300018310546875)));
        float2 _1084 = float2(mix(mix(fract((_1540.x + _1540.y) * _1540.z), fract((_1565.x + _1565.y) * _1565.z), _1500.x), mix(fract((_1590.x + _1590.y) * _1590.z), fract((_1615.x + _1615.y) * _1615.z), _1500.x), _1500.y), mix(mix(fract((_1681.x + _1681.y) * _1681.z), fract((_1706.x + _1706.y) * _1706.z), _1641.x), mix(fract((_1731.x + _1731.y) * _1731.z), fract((_1756.x + _1756.y) * _1756.z), _1641.x), _1641.y)) - float2(0.5);
        _958 += (_1084 * _109.erode.z);
    }
    float _2469;
    if ((_109.flags.x & 4u) != 0u)
    {
        float2 _1096 = (_958 * 2.0) - float2(1.0);
        float2 _971 = _1096;
        float _1797 = length(_1096);
        float _1799 = fwidth(_1797);
        float _1803 = fast::max(fast::max(_1799, _109.animation.z), 9.9999997473787516355514526367188e-06);
        float _1812 = 1.0 - smoothstep(_109.polar.y - _1803, _109.polar.y, _1797);
        float _2463;
        if (_109.polar.x > 0.0)
        {
            _2463 = _1812 * smoothstep(_109.polar.x, _109.polar.x + _1803, _1797);
        }
        else
        {
            _2463 = _1812;
        }
        float _2464;
        if (_109.polar.w < 6.28317546844482421875)
        {
            float _1846 = fract((((_1797 > 9.9999999747524270787835121154785e-07) ? precise::atan2(_971.y, _971.x) : 0.0) - _109.polar.z) * 0.15915493667125701904296875) * 6.283185482025146484375;
            float _1855 = fast::max(9.9999997473787516355514526367188e-06, fast::min(0.5 * _109.polar.w, _1803 / fast::max(_1797, 0.001000000047497451305389404296875)));
            _2464 = _2463 * (smoothstep(0.0, _1855, _1846) * (1.0 - smoothstep(_109.polar.w - _1855, _109.polar.w, _1846)));
        }
        else
        {
            _2464 = _2463;
        }
        _2469 = _2468 * _2464;
    }
    else
    {
        _2469 = _2468;
    }
    float _2480;
    if ((_109.flags.x & 16u) != 0u)
    {
        float _1104 = _958.x;
        float _1107 = _958.x;
        _958.x = fast::clamp(_958.x, 0.0, 1.0);
        _2480 = _2469 * (smoothstep(0.0, 0.07999999821186065673828125, _1104) * (1.0 - smoothstep(0.920000016689300537109375, 1.0, _1107)));
    }
    else
    {
        _2480 = _2469;
    }
    float4 _974;
    if ((_109.flags.x & 128u) != 0u)
    {
        uint2 _1922 = clamp(_109.flags.yz, uint2(1u), uint2(4096u));
        uint2 _1887 = _1922;
        uint _1928 = (_1887.x * _1887.y) - 1u;
        float _1933 = fast::clamp(_109.look.w, 0.0, float(_1928));
        uint _1935 = uint(_1933);
        float _1937 = fract(_1933);
        uint2 _1892 = uint2(base_tex.get_width(), base_tex.get_height());
        float2 _1948 = float2(float(_1892.x), float(_1892.y));
        float2 _2470;
        if ((_109.flags.x & 256u) != 0u)
        {
            uint2 _1898 = uint2(motion_tex.get_width(), motion_tex.get_height());
            uint2 _1904 = _1922;
            float2 _2036 = fast::min(float2(0.5), (float2(_1922) * 0.5) / float2(float(_1898.x), float(_1898.y)));
            _2470 = ((((motion_tex.sample(motion_samp, ((float2(float(_1935 % _1904.x), float(_1935 / _1904.x)) + fast::clamp(_958, _2036, float2(1.0) - _2036)) / float2(_1922)), level(0.0)).xy * 2.0) - float2(1.0)) * _109.animation.w) * float2(_1922)) / _1948;
        }
        else
        {
            _2470 = float2(0.0);
        }
        uint2 _1910 = _1922;
        float2 _2068 = fast::min(float2(0.5), (float2(_1922) * 0.5) / _1948);
        uint _2003 = min((_1935 + 1u), _1928);
        uint2 _1915 = _1922;
        float2 _2100 = fast::min(float2(0.5), (float2(_1922) * 0.5) / _1948);
        _974 = mix(base_tex.sample(base_samp, ((float2(float(_1935 % _1910.x), float(_1935 / _1910.x)) + fast::clamp(_958 - (_2470 * _1937), _2068, float2(1.0) - _2068)) / float2(_1922)), level(0.0)), base_tex.sample(base_samp, ((float2(float(_2003 % _1915.x), float(_2003 / _1915.x)) + fast::clamp(_958 + (_2470 * (1.0 - _1937)), _2100, float2(1.0) - _2100)) / float2(_1922)), level(0.0)), float4(_1937));
    }
    else
    {
        _974 = base_tex.sample(base_samp, _958, level(0.0));
    }
    float _2471;
    if ((_109.flags.x & 512u) != 0u)
    {
        float2 _1138 = (_958 * _109.erode.w) + _109.animation.xy;
        float2 _2139 = floor(_1138);
        float2 _2141 = fract(_1138);
        float2 _2131 = (_2141 * _2141) * (float2(3.0) - (_2141 * 2.0));
        float3 _2177 = fract(_2139.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2171 = _2177 + float3(dot(_2177, _2177.yzx + float3(33.3300018310546875)));
        float3 _2202 = fract((_2139 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2196 = _2202 + float3(dot(_2202, _2202.yzx + float3(33.3300018310546875)));
        float3 _2227 = fract((_2139 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2221 = _2227 + float3(dot(_2227, _2227.yzx + float3(33.3300018310546875)));
        float3 _2252 = fract((_2139 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2246 = _2252 + float3(dot(_2252, _2252.yzx + float3(33.3300018310546875)));
        float2 _1145 = (_1138 * 2.13000011444091796875) + float2(7.30000019073486328125);
        float2 _2280 = floor(_1145);
        float2 _2282 = fract(_1145);
        float2 _2272 = (_2282 * _2282) * (float2(3.0) - (_2282 * 2.0));
        float3 _2318 = fract(_2280.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2312 = _2318 + float3(dot(_2318, _2318.yzx + float3(33.3300018310546875)));
        float3 _2343 = fract((_2280 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2337 = _2343 + float3(dot(_2343, _2343.yzx + float3(33.3300018310546875)));
        float3 _2368 = fract((_2280 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2362 = _2368 + float3(dot(_2368, _2368.yzx + float3(33.3300018310546875)));
        float3 _2393 = fract((_2280 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2387 = _2393 + float3(dot(_2393, _2393.yzx + float3(33.3300018310546875)));
        _2471 = (mix(mix(fract((_2171.x + _2171.y) * _2171.z), fract((_2196.x + _2196.y) * _2196.z), _2131.x), mix(fract((_2221.x + _2221.y) * _2221.z), fract((_2246.x + _2246.y) * _2246.z), _2131.x), _2131.y) * 0.699999988079071044921875) + (mix(mix(fract((_2312.x + _2312.y) * _2312.z), fract((_2337.x + _2337.y) * _2337.z), _2272.x), mix(fract((_2362.x + _2362.y) * _2362.z), fract((_2387.x + _2387.y) * _2387.z), _2272.x), _2272.y) * 0.300000011920928955078125);
    }
    else
    {
        _2471 = 1.0;
    }
    float _1153 = _974.w * _2471;
    float _2472;
    if ((_109.flags.x & 64u) != 0u)
    {
        float _1161 = fast::max(2.0, floor(_109.burn.w)) - 1.0;
        _2472 = rint(_1153 * _1161) / _1161;
    }
    else
    {
        _2472 = _1153;
    }
    float3 _1173 = in.color.xyz * _974.xyz;
    float _2484;
    float3 _2486;
    if ((_109.flags.x & 16384u) != 0u)
    {
        float _1185 = fast::max(_974.x, fast::max(_974.y, _974.z)) * _2471;
        float _2474;
        if ((_109.flags.x & 64u) != 0u)
        {
            float _1192 = fast::max(2.0, floor(_109.burn.w)) - 1.0;
            _2474 = rint(_1185 * _1192) / _1192;
        }
        else
        {
            _2474 = _1185;
        }
        float4 _1206 = gradient_lut.sample(gradient_samp, float2(fast::clamp(_2474, 0.0, 1.0), 0.5), level(0.0));
        float4 _990 = _1206;
        _2486 = in.color.xyz * _1206.xyz;
        _2484 = _2480 * _990.w;
    }
    else
    {
        float3 _2487;
        if ((_109.flags.x & 2u) != 0u)
        {
            _2487 = _1173 * gradient_lut.sample(gradient_samp, float2(fast::clamp(_2472, 0.0, 1.0), 0.5), level(0.0)).xyz;
        }
        else
        {
            _2487 = _1173;
        }
        _2486 = _2487;
        _2484 = _2480;
    }
    float3 _2488;
    float _2490;
    if ((_109.flags.x & 1u) != 0u)
    {
        float _1235 = fast::max(_109.erode.y, 9.9999997473787516355514526367188e-06);
        _2490 = _2484 * smoothstep(_109.erode.x, _109.erode.x + _1235, _2472);
        _2488 = _2486 + (_109.burn.xyz * (1.0 - smoothstep(_109.erode.x + _1235, _109.erode.x + (2.0 * _1235), _2472)));
    }
    else
    {
        float _2491;
        if ((_109.flags.x & 16384u) != 0u)
        {
            _2491 = _2484 * _974.w;
        }
        else
        {
            _2491 = _2484 * _2472;
        }
        _2490 = _2491;
        _2488 = _2486;
    }
    out._entryPointOutput = float4((_2488 * _109.look.x) * _2490, _2490 * (1.0 - fast::clamp(_109.look.y, 0.0, 1.0)));
    return out;
}
