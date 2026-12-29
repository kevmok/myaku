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
    float4 mask_opts;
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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant VfxFragUniform& _59 [[buffer(0)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> base_tex [[texture(1)]], texture2d<float> gradient_lut [[texture(2)]], texture2d<float> motion_tex [[texture(3)]], sampler depth_samp [[sampler(0)]], sampler base_samp [[sampler(1)]], sampler gradient_samp [[sampler(2)]], sampler motion_samp [[sampler(3)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _914 = (in.raw * _59.uv_transform.xy) + _59.uv_transform.zw;
    float2 _964 = (in.raw * 2.0) - float2(1.0);
    float2 _915 = _964;
    float _970 = fast::clamp(in.color.w * _59.look.z, 0.0, 1.0);
    float _2351;
    if ((_59.flags.x & 8192u) == 0u)
    {
        float _2349;
        do
        {
            float4 _1282 = scene_depth.sample(depth_samp, (gl_FragCoord.xy * _59.screen_fade.xy), level(0.0));
            float _1283 = _1282.x;
            float _1336 = _59.projection.x - (_1283 * _59.projection.z);
            float _1359 = _59.projection.x - (gl_FragCoord.z * _59.projection.z);
            float _1292 = (((abs(_1336) < 1.0000000133514319600180897396058e-10) ? 1000000015047466219876688855040.0 : ((_59.projection.y - (_1283 * _59.projection.w)) / _1336)) - ((abs(_1359) < 1.0000000133514319600180897396058e-10) ? 1000000015047466219876688855040.0 : ((_59.projection.y - (gl_FragCoord.z * _59.projection.w)) / _1359))) + _59.mask_opts.z;
            if (((_59.flags.x & 32u) == 0u) || (_59.screen_fade.z <= 0.0))
            {
                _2349 = step(0.0, _1292);
                break;
            }
            float _1307 = fast::clamp(_1292 / _59.screen_fade.z, 0.0, 1.0);
            float _1318 = 0.5 * powr(fast::clamp(2.0 * fast::min(_1307, 1.0 - _1307), 0.0, 1.0), fast::max(_59.screen_fade.w, 1.0));
            _2349 = (_1307 < 0.5) ? _1318 : (1.0 - _1318);
            break;
        } while(false);
        _2351 = _970 * _2349;
    }
    else
    {
        _2351 = _970;
    }
    float _2352;
    if ((_59.flags.x & 1024u) != 0u)
    {
        _2352 = _2351 * (1.0 - smoothstep(0.0, 1.0, abs(_915.x)));
    }
    else
    {
        _2352 = _2351;
    }
    float _2353;
    if ((_59.flags.x & 2048u) != 0u)
    {
        _2353 = _2352 * (exp((-4.0) * dot(_964, _964)) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, length(_964))));
    }
    else
    {
        _2353 = _2352;
    }
    float _2359;
    if ((_59.flags.x & 4096u) != 0u)
    {
        _2359 = _2353 * (1.0 - smoothstep(0.0, 1.0, abs(_915.x) + abs(_915.y)));
    }
    else
    {
        _2359 = _2353;
    }
    if ((_59.flags.x & 8u) != 0u)
    {
        float2 _1027 = (_914 * _59.erode.w) + _59.animation.xy;
        float2 _1417 = floor(_1027);
        float2 _1419 = fract(_1027);
        float2 _1409 = (_1419 * _1419) * (float2(3.0) - (_1419 * 2.0));
        float3 _1455 = fract(_1417.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1449 = _1455 + float3(dot(_1455, _1455.yzx + float3(33.3300018310546875)));
        float3 _1480 = fract((_1417 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1474 = _1480 + float3(dot(_1480, _1480.yzx + float3(33.3300018310546875)));
        float3 _1505 = fract((_1417 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1499 = _1505 + float3(dot(_1505, _1505.yzx + float3(33.3300018310546875)));
        float3 _1530 = fract((_1417 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1524 = _1530 + float3(dot(_1530, _1530.yzx + float3(33.3300018310546875)));
        float2 _1032 = _1027 + float2(19.409999847412109375);
        float2 _1558 = floor(_1032);
        float2 _1560 = fract(_1032);
        float2 _1550 = (_1560 * _1560) * (float2(3.0) - (_1560 * 2.0));
        float3 _1596 = fract(_1558.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1590 = _1596 + float3(dot(_1596, _1596.yzx + float3(33.3300018310546875)));
        float3 _1621 = fract((_1558 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1615 = _1621 + float3(dot(_1621, _1621.yzx + float3(33.3300018310546875)));
        float3 _1646 = fract((_1558 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1640 = _1646 + float3(dot(_1646, _1646.yzx + float3(33.3300018310546875)));
        float3 _1671 = fract((_1558 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1665 = _1671 + float3(dot(_1671, _1671.yzx + float3(33.3300018310546875)));
        float2 _1036 = float2(mix(mix(fract((_1449.x + _1449.y) * _1449.z), fract((_1474.x + _1474.y) * _1474.z), _1409.x), mix(fract((_1499.x + _1499.y) * _1499.z), fract((_1524.x + _1524.y) * _1524.z), _1409.x), _1409.y), mix(mix(fract((_1590.x + _1590.y) * _1590.z), fract((_1615.x + _1615.y) * _1615.z), _1550.x), mix(fract((_1640.x + _1640.y) * _1640.z), fract((_1665.x + _1665.y) * _1665.z), _1550.x), _1550.y)) - float2(0.5);
        _914 += (_1036 * _59.erode.z);
    }
    float _2360;
    if ((_59.flags.x & 4u) != 0u)
    {
        float2 _1048 = (_914 * 2.0) - float2(1.0);
        float2 _927 = _1048;
        float _1706 = length(_1048);
        float _1708 = fwidth(_1706);
        float _1712 = fast::max(fast::max(_1708, _59.animation.z), 9.9999997473787516355514526367188e-06);
        float _1721 = 1.0 - smoothstep(_59.polar.y - _1712, _59.polar.y, _1706);
        float _2354;
        if (_59.polar.x > 0.0)
        {
            _2354 = _1721 * smoothstep(_59.polar.x, _59.polar.x + _1712, _1706);
        }
        else
        {
            _2354 = _1721;
        }
        float _2355;
        if (_59.polar.w < 6.28317546844482421875)
        {
            float _1755 = fract((((_1706 > 9.9999999747524270787835121154785e-07) ? precise::atan2(_927.y, _927.x) : 0.0) - _59.polar.z) * 0.15915493667125701904296875) * 6.283185482025146484375;
            float _1764 = fast::max(9.9999997473787516355514526367188e-06, fast::min(0.5 * _59.polar.w, _1712 / fast::max(_1706, 0.001000000047497451305389404296875)));
            _2355 = _2354 * (smoothstep(0.0, _1764, _1755) * (1.0 - smoothstep(_59.polar.w - _1764, _59.polar.w, _1755)));
        }
        else
        {
            _2355 = _2354;
        }
        _2360 = _2359 * _2355;
    }
    else
    {
        _2360 = _2359;
    }
    float _2364;
    if ((_59.flags.x & 16u) != 0u)
    {
        float _1056 = _914.x;
        float _1059 = _914.x;
        _914.x = fast::clamp(_914.x, 0.0, 1.0);
        _2364 = _2360 * (smoothstep(0.0, 0.07999999821186065673828125, _1056) * (1.0 - smoothstep(0.920000016689300537109375, 1.0, _1059)));
    }
    else
    {
        _2364 = _2360;
    }
    float4 _930;
    if ((_59.flags.x & 128u) != 0u)
    {
        uint2 _1831 = clamp(_59.flags.yz, uint2(1u), uint2(4096u));
        uint2 _1796 = _1831;
        uint _1837 = (_1796.x * _1796.y) - 1u;
        float _1842 = fast::clamp(_59.look.w, 0.0, float(_1837));
        uint _1844 = uint(_1842);
        float _1846 = fract(_1842);
        uint2 _1801 = uint2(base_tex.get_width(), base_tex.get_height());
        float2 _1857 = float2(float(_1801.x), float(_1801.y));
        float2 _2361;
        if ((_59.flags.x & 256u) != 0u)
        {
            uint2 _1807 = uint2(motion_tex.get_width(), motion_tex.get_height());
            uint2 _1813 = _1831;
            float2 _1945 = fast::min(float2(0.5), (float2(_1831) * 0.5) / float2(float(_1807.x), float(_1807.y)));
            _2361 = ((((motion_tex.sample(motion_samp, ((float2(float(_1844 % _1813.x), float(_1844 / _1813.x)) + fast::clamp(_914, _1945, float2(1.0) - _1945)) / float2(_1831)), level(0.0)).xy * 2.0) - float2(1.0)) * _59.animation.w) * float2(_1831)) / _1857;
        }
        else
        {
            _2361 = float2(0.0);
        }
        uint2 _1819 = _1831;
        float2 _1977 = fast::min(float2(0.5), (float2(_1831) * 0.5) / _1857);
        uint _1912 = min((_1844 + 1u), _1837);
        uint2 _1824 = _1831;
        float2 _2009 = fast::min(float2(0.5), (float2(_1831) * 0.5) / _1857);
        _930 = mix(base_tex.sample(base_samp, ((float2(float(_1844 % _1819.x), float(_1844 / _1819.x)) + fast::clamp(_914 - (_2361 * _1846), _1977, float2(1.0) - _1977)) / float2(_1831)), level(0.0)), base_tex.sample(base_samp, ((float2(float(_1912 % _1824.x), float(_1912 / _1824.x)) + fast::clamp(_914 + (_2361 * (1.0 - _1846)), _2009, float2(1.0) - _2009)) / float2(_1831)), level(0.0)), float4(_1846));
    }
    else
    {
        _930 = base_tex.sample(base_samp, _914, level(0.0));
    }
    float _2369;
    if (_59.mask_opts.w > 0.0)
    {
        _2369 = _2364 * smoothstep(0.0, 1.0, fast::clamp((in.raw.y / _59.mask_opts.w) * (0.5 + _930.w), 0.0, 1.0));
    }
    else
    {
        _2369 = _2364;
    }
    float _2365;
    if ((_59.flags.x & 512u) != 0u)
    {
        float2 _1110 = (_914 * _59.erode.w) + _59.animation.xy;
        float2 _2048 = floor(_1110);
        float2 _2050 = fract(_1110);
        float2 _2040 = (_2050 * _2050) * (float2(3.0) - (_2050 * 2.0));
        float3 _2086 = fract(_2048.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2080 = _2086 + float3(dot(_2086, _2086.yzx + float3(33.3300018310546875)));
        float3 _2111 = fract((_2048 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2105 = _2111 + float3(dot(_2111, _2111.yzx + float3(33.3300018310546875)));
        float3 _2136 = fract((_2048 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2130 = _2136 + float3(dot(_2136, _2136.yzx + float3(33.3300018310546875)));
        float3 _2161 = fract((_2048 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2155 = _2161 + float3(dot(_2161, _2161.yzx + float3(33.3300018310546875)));
        float2 _1117 = (_1110 * 2.13000011444091796875) + float2(7.30000019073486328125);
        float2 _2189 = floor(_1117);
        float2 _2191 = fract(_1117);
        float2 _2181 = (_2191 * _2191) * (float2(3.0) - (_2191 * 2.0));
        float3 _2227 = fract(_2189.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2221 = _2227 + float3(dot(_2227, _2227.yzx + float3(33.3300018310546875)));
        float3 _2252 = fract((_2189 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2246 = _2252 + float3(dot(_2252, _2252.yzx + float3(33.3300018310546875)));
        float3 _2277 = fract((_2189 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2271 = _2277 + float3(dot(_2277, _2277.yzx + float3(33.3300018310546875)));
        float3 _2302 = fract((_2189 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2296 = _2302 + float3(dot(_2302, _2302.yzx + float3(33.3300018310546875)));
        float _1122 = _930.w * ((mix(mix(fract((_2080.x + _2080.y) * _2080.z), fract((_2105.x + _2105.y) * _2105.z), _2040.x), mix(fract((_2130.x + _2130.y) * _2130.z), fract((_2155.x + _2155.y) * _2155.z), _2040.x), _2040.y) * 0.699999988079071044921875) + (mix(mix(fract((_2221.x + _2221.y) * _2221.z), fract((_2246.x + _2246.y) * _2246.z), _2181.x), mix(fract((_2271.x + _2271.y) * _2271.z), fract((_2296.x + _2296.y) * _2296.z), _2181.x), _2181.y) * 0.300000011920928955078125));
        _2365 = _1122;
    }
    else
    {
        _2365 = _930.w;
    }
    float _1132 = fast::clamp(_2365 + (_59.mask_opts.y * (0.5 - in.raw.y)), 0.0, 1.0);
    float _2366;
    if ((_59.flags.x & 64u) != 0u)
    {
        float _1140 = fast::max(2.0, floor(_59.burn.w)) - 1.0;
        _2366 = rint(_1132 * _1140) / _1140;
    }
    else
    {
        _2366 = _1132;
    }
    float3 _1152 = in.color.xyz * _930.xyz;
    bool _1157 = ((_59.flags.x & 2u) != 0u) && (_59.mask_opts.x > 0.0);
    float _2372;
    float3 _2377;
    if ((_59.flags.x & 2u) != 0u)
    {
        float4 _1166 = gradient_lut.sample(gradient_samp, float2(fast::clamp(_2366, 0.0, 1.0), 0.5), level(0.0));
        float4 _944 = _1166;
        float _2373;
        float3 _2378;
        if (_1157)
        {
            _2378 = (in.color.xyz * (_1166.xyz * _1166.xyz)) * _59.mask_opts.x;
            _2373 = _2369 * _944.w;
        }
        else
        {
            _2378 = _1152 * _1166.xyz;
            _2373 = _2369;
        }
        _2377 = _2378;
        _2372 = _2373;
    }
    else
    {
        _2377 = _1152;
        _2372 = _2369;
    }
    float3 _2379;
    float _2381;
    if ((_59.flags.x & 1u) != 0u)
    {
        float _1195 = fast::max(_59.erode.y, 9.9999997473787516355514526367188e-06);
        _2381 = _2372 * (smoothstep(_59.erode.x, _59.erode.x + _1195, _1132) * (_1157 ? 1.0 : _930.w));
        _2379 = _2377 + (_59.burn.xyz * (1.0 - smoothstep(_59.erode.x + _1195, _59.erode.x + (2.0 * _1195), _1132)));
    }
    else
    {
        float _2382;
        if (!_1157)
        {
            _2382 = _2372 * _2366;
        }
        else
        {
            _2382 = _2372;
        }
        _2381 = _2382;
        _2379 = _2377;
    }
    out._entryPointOutput = float4((_2379 * _59.look.x) * _2381, _2381 * (1.0 - fast::clamp(_59.look.y, 0.0, 1.0)));
    return out;
}
