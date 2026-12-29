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
    float3 world_normal [[user(locn2)]];
    float3 world_pos [[user(locn3)]];
    float3 view_dir [[user(locn4)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant VfxOverdrawUniform& _117 [[buffer(0)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> base_tex [[texture(1)]], texture2d<float> gradient_lut [[texture(2)]], texture2d<float> motion_tex [[texture(3)]], sampler depth_samp [[sampler(0)]], sampler base_samp [[sampler(1)]], sampler gradient_samp [[sampler(2)]], sampler motion_samp [[sampler(3)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _1046 = (in.raw * _117.uv_transform.xy) + _117.uv_transform.zw;
    float2 _1111 = (in.raw * 2.0) - float2(1.0);
    float2 _1047 = _1111;
    float _1117 = fast::clamp(in.color.w * _117.look.z, 0.0, 1.0);
    float _2615;
    if (_117.mask_opts.y > 0.0)
    {
        _2615 = _1117 * powr(fast::clamp(1.0 - in.raw.y, 0.0, 1.0), _117.mask_opts.y);
    }
    else
    {
        _2615 = _1117;
    }
    float _2622;
    if (_117.mask_opts.w > 0.0)
    {
        _2622 = _2615 * smoothstep(0.0, _117.mask_opts.w, in.raw.y);
    }
    else
    {
        _2622 = _2615;
    }
    float _2623;
    if ((_117.flags.x & 8192u) == 0u)
    {
        float _2618;
        do
        {
            float4 _1446 = scene_depth.sample(depth_samp, (gl_FragCoord.xy * _117.screen_fade.xy), level(0.0));
            float _1447 = _1446.x;
            float3 _1456 = float3(_117.projection.x, _117.projection.y, float(_117.projection.z == 0.0));
            float3 _1422 = _1456;
            float3 _1428 = _1456;
            float _2616;
            do
            {
                if (_1428.z > 0.5)
                {
                    _2616 = (_1428.y - _1447) / _1428.x;
                    break;
                }
                float _1545 = _1447 + _1428.x;
                _2616 = _1428.y / ((_1545 == 0.0) ? 1.0 : _1545);
                break;
            } while(false);
            float3 _1430 = _1456;
            float _2617;
            do
            {
                if (_1430.z > 0.5)
                {
                    _2617 = (_1430.y - gl_FragCoord.z) / _1430.x;
                    break;
                }
                float _1576 = gl_FragCoord.z + _1430.x;
                _2617 = _1430.y / ((_1576 == 0.0) ? 1.0 : _1576);
                break;
            } while(false);
            float _1481 = (((_1422.z > 0.5) || (_1422.x < 0.0)) ? (_1447 == 1.0) : (_1447 == 0.0)) ? fast::max(_117.screen_fade.z, 1.0) : ((_2616 - _2617) + _117.mask_opts.z);
            if (((_117.flags.x & 32u) == 0u) || (_117.screen_fade.z <= 0.0))
            {
                _2618 = step(0.0, _1481);
                break;
            }
            float _1496 = fast::clamp(_1481 / _117.screen_fade.z, 0.0, 1.0);
            float _1507 = 0.5 * powr(fast::clamp(2.0 * fast::min(_1496, 1.0 - _1496), 0.0, 1.0), fast::max(_117.screen_fade.w, 1.0));
            _2618 = (_1496 < 0.5) ? _1507 : (1.0 - _1507);
            break;
        } while(false);
        _2623 = _2622 * _2618;
    }
    else
    {
        _2623 = _2622;
    }
    float _2624;
    if ((_117.flags.x & 1024u) != 0u)
    {
        _2624 = _2623 * (1.0 - smoothstep(0.0, 1.0, abs(_1047.x)));
    }
    else
    {
        _2624 = _2623;
    }
    float _2625;
    if ((_117.flags.x & 2048u) != 0u)
    {
        _2625 = _2624 * (exp((-4.0) * dot(_1111, _1111)) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, length(_1111))));
    }
    else
    {
        _2625 = _2624;
    }
    float _2631;
    if ((_117.flags.x & 4096u) != 0u)
    {
        _2631 = _2625 * (1.0 - smoothstep(0.0, 1.0, abs(_1047.x) + abs(_1047.y)));
    }
    else
    {
        _2631 = _2625;
    }
    if ((_117.flags.x & 8u) != 0u)
    {
        float2 _1200 = (_1046 * _117.erode.w) + _117.animation.xy;
        float2 _1630 = floor(_1200);
        float2 _1632 = fract(_1200);
        float2 _1622 = (_1632 * _1632) * (float2(3.0) - (_1632 * 2.0));
        float3 _1668 = fract(_1630.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1662 = _1668 + float3(dot(_1668, _1668.yzx + float3(33.3300018310546875)));
        float3 _1693 = fract((_1630 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1687 = _1693 + float3(dot(_1693, _1693.yzx + float3(33.3300018310546875)));
        float3 _1718 = fract((_1630 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1712 = _1718 + float3(dot(_1718, _1718.yzx + float3(33.3300018310546875)));
        float3 _1743 = fract((_1630 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1737 = _1743 + float3(dot(_1743, _1743.yzx + float3(33.3300018310546875)));
        float2 _1205 = _1200 + float2(19.409999847412109375);
        float2 _1771 = floor(_1205);
        float2 _1773 = fract(_1205);
        float2 _1763 = (_1773 * _1773) * (float2(3.0) - (_1773 * 2.0));
        float3 _1809 = fract(_1771.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1803 = _1809 + float3(dot(_1809, _1809.yzx + float3(33.3300018310546875)));
        float3 _1834 = fract((_1771 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1828 = _1834 + float3(dot(_1834, _1834.yzx + float3(33.3300018310546875)));
        float3 _1859 = fract((_1771 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1853 = _1859 + float3(dot(_1859, _1859.yzx + float3(33.3300018310546875)));
        float3 _1884 = fract((_1771 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1878 = _1884 + float3(dot(_1884, _1884.yzx + float3(33.3300018310546875)));
        float2 _1209 = float2(mix(mix(fract((_1662.x + _1662.y) * _1662.z), fract((_1687.x + _1687.y) * _1687.z), _1622.x), mix(fract((_1712.x + _1712.y) * _1712.z), fract((_1737.x + _1737.y) * _1737.z), _1622.x), _1622.y), mix(mix(fract((_1803.x + _1803.y) * _1803.z), fract((_1828.x + _1828.y) * _1828.z), _1763.x), mix(fract((_1853.x + _1853.y) * _1853.z), fract((_1878.x + _1878.y) * _1878.z), _1763.x), _1763.y)) - float2(0.5);
        _1046 += (_1209 * _117.erode.z);
    }
    float _2632;
    if ((_117.flags.x & 4u) != 0u)
    {
        float2 _1221 = (_1046 * 2.0) - float2(1.0);
        float2 _1059 = _1221;
        float _1919 = length(_1221);
        float _1921 = fwidth(_1919);
        float _1925 = fast::max(fast::max(_1921, _117.animation.z), 9.9999997473787516355514526367188e-06);
        float _1934 = 1.0 - smoothstep(_117.polar.y - _1925, _117.polar.y, _1919);
        float _2626;
        if (_117.polar.x > 0.0)
        {
            _2626 = _1934 * smoothstep(_117.polar.x, _117.polar.x + _1925, _1919);
        }
        else
        {
            _2626 = _1934;
        }
        float _2627;
        if (_117.polar.w < 6.28317546844482421875)
        {
            float _1968 = fract((((_1919 > 9.9999999747524270787835121154785e-07) ? precise::atan2(_1059.y, _1059.x) : 0.0) - _117.polar.z) * 0.15915493667125701904296875) * 6.283185482025146484375;
            float _1977 = fast::max(9.9999997473787516355514526367188e-06, fast::min(0.5 * _117.polar.w, _1925 / fast::max(_1919, 0.001000000047497451305389404296875)));
            _2627 = _2626 * (smoothstep(0.0, _1977, _1968) * (1.0 - smoothstep(_117.polar.w - _1977, _117.polar.w, _1968)));
        }
        else
        {
            _2627 = _2626;
        }
        _2632 = _2631 * _2627;
    }
    else
    {
        _2632 = _2631;
    }
    float _2640;
    if ((_117.flags.x & 16u) != 0u)
    {
        float _1229 = _1046.x;
        float _1232 = _1046.x;
        _1046.x = fast::clamp(_1046.x, 0.0, 1.0);
        _2640 = _2632 * (smoothstep(0.0, 0.07999999821186065673828125, _1229) * (1.0 - smoothstep(0.920000016689300537109375, 1.0, _1232)));
    }
    else
    {
        _2640 = _2632;
    }
    float4 _1062;
    if ((_117.flags.x & 128u) != 0u)
    {
        uint2 _2045 = clamp(_117.flags.yz & uint2(65535u), uint2(1u), uint2(4096u));
        uint2 _2009 = _2045;
        uint _2051 = (_2009.x * _2009.y) - 1u;
        float _2056 = fast::clamp(_117.look.w, 0.0, float(_2051));
        uint _2058 = uint(_2056);
        float _2060 = fract(_2056);
        uint2 _2014 = uint2(base_tex.get_width(), base_tex.get_height());
        float2 _2071 = float2(float(_2014.x), float(_2014.y));
        float2 _2633;
        if ((_117.flags.x & 256u) != 0u)
        {
            uint2 _2020 = uint2(motion_tex.get_width(), motion_tex.get_height());
            uint2 _2026 = _2045;
            float2 _2159 = fast::min(float2(0.5), (float2(_2045) * 0.5) / float2(float(_2020.x), float(_2020.y)));
            _2633 = ((((motion_tex.sample(motion_samp, ((float2(float(_2058 % _2026.x), float(_2058 / _2026.x)) + fast::clamp(_1046, _2159, float2(1.0) - _2159)) / float2(_2045)), level(0.0)).xy * 2.0) - float2(1.0)) * _117.animation.w) * float2(_2045)) / _2071;
        }
        else
        {
            _2633 = float2(0.0);
        }
        uint2 _2032 = _2045;
        float2 _2191 = fast::min(float2(0.5), (float2(_2045) * 0.5) / _2071);
        uint _2126 = min((_2058 + 1u), _2051);
        uint2 _2037 = _2045;
        float2 _2223 = fast::min(float2(0.5), (float2(_2045) * 0.5) / _2071);
        _1062 = mix(base_tex.sample(base_samp, ((float2(float(_2058 % _2032.x), float(_2058 / _2032.x)) + fast::clamp(_1046 - (_2633 * _2060), _2191, float2(1.0) - _2191)) / float2(_2045)), level(0.0)), base_tex.sample(base_samp, ((float2(float(_2126 % _2037.x), float(_2126 / _2037.x)) + fast::clamp(_1046 + (_2633 * (1.0 - _2060)), _2223, float2(1.0) - _2223)) / float2(_2045)), level(0.0)), float4(_2060));
    }
    else
    {
        _1062 = base_tex.sample(base_samp, _1046, level(0.0));
    }
    float _2634;
    if ((_117.flags.x & 512u) != 0u)
    {
        float2 _1263 = (_1046 * _117.erode.w) + _117.animation.xy;
        float2 _2262 = floor(_1263);
        float2 _2264 = fract(_1263);
        float2 _2254 = (_2264 * _2264) * (float2(3.0) - (_2264 * 2.0));
        float3 _2300 = fract(_2262.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2294 = _2300 + float3(dot(_2300, _2300.yzx + float3(33.3300018310546875)));
        float3 _2325 = fract((_2262 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2319 = _2325 + float3(dot(_2325, _2325.yzx + float3(33.3300018310546875)));
        float3 _2350 = fract((_2262 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2344 = _2350 + float3(dot(_2350, _2350.yzx + float3(33.3300018310546875)));
        float3 _2375 = fract((_2262 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2369 = _2375 + float3(dot(_2375, _2375.yzx + float3(33.3300018310546875)));
        float2 _1270 = (_1263 * 2.13000011444091796875) + float2(7.30000019073486328125);
        float2 _2403 = floor(_1270);
        float2 _2405 = fract(_1270);
        float2 _2395 = (_2405 * _2405) * (float2(3.0) - (_2405 * 2.0));
        float3 _2441 = fract(_2403.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2435 = _2441 + float3(dot(_2441, _2441.yzx + float3(33.3300018310546875)));
        float3 _2466 = fract((_2403 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2460 = _2466 + float3(dot(_2466, _2466.yzx + float3(33.3300018310546875)));
        float3 _2491 = fract((_2403 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2485 = _2491 + float3(dot(_2491, _2491.yzx + float3(33.3300018310546875)));
        float3 _2516 = fract((_2403 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2510 = _2516 + float3(dot(_2516, _2516.yzx + float3(33.3300018310546875)));
        _2634 = (mix(mix(fract((_2294.x + _2294.y) * _2294.z), fract((_2319.x + _2319.y) * _2319.z), _2254.x), mix(fract((_2344.x + _2344.y) * _2344.z), fract((_2369.x + _2369.y) * _2369.z), _2254.x), _2254.y) * 0.699999988079071044921875) + (mix(mix(fract((_2435.x + _2435.y) * _2435.z), fract((_2460.x + _2460.y) * _2460.z), _2395.x), mix(fract((_2485.x + _2485.y) * _2485.z), fract((_2510.x + _2510.y) * _2510.z), _2395.x), _2395.y) * 0.300000011920928955078125);
    }
    else
    {
        _2634 = 1.0;
    }
    bool _2541 = (_117.flags.x & 16384u) != 0u;
    float _1289 = (_2541 ? fast::max(_1062.x, fast::max(_1062.y, _1062.z)) : _1062.w) * _2634;
    float _2635;
    if ((_117.flags.x & 64u) != 0u)
    {
        float _1296 = fast::max(2.0, floor(_117.burn.w)) - 1.0;
        _2635 = rint(_1289 * _1296) / _1296;
    }
    else
    {
        _2635 = _1289;
    }
    bool _1310 = (_117.mask_opts.x > 0.0) && (_2541 || ((_117.flags.x & 2u) != 0u));
    float _2642;
    if (_2541 || _1310)
    {
        float4 _1076 = gradient_lut.sample(gradient_samp, float2(fast::clamp(_2635, 0.0, 1.0), 0.5), level(0.0));
        _2642 = _2640 * (_2541 ? (_1062.w * _1076.w) : _1076.w);
    }
    else
    {
        _2642 = _2640;
    }
    float _2643;
    if ((_117.flags.x & 1u) != 0u)
    {
        _2643 = _2642 * smoothstep(_117.erode.x, _117.erode.x + fast::max(_117.erode.y, 9.9999997473787516355514526367188e-06), _2635);
    }
    else
    {
        float _2644;
        if ((!_2541) && (!_1310))
        {
            _2644 = _2642 * _2635;
        }
        else
        {
            _2644 = _2642;
        }
        _2643 = _2644;
    }
    float _2645;
    if ((_117.flags.x & 65536u) != 0u)
    {
        float _2575 = dot(in.view_dir, in.view_dir);
        float3 _2584 = select(float3(0.0, 0.0, 1.0), in.view_dir * rsqrt(_2575), bool3(_2575 > 9.9999999600419720025001879548654e-13));
        float3 _1380 = cross(dfdx(in.world_pos), dfdy(in.world_pos));
        float _2590 = dot(_1380, _1380);
        float _2605 = dot(in.world_normal, in.world_normal);
        _2645 = fast::clamp(_2643 + (((smoothstep(0.319999992847442626953125, 0.7200000286102294921875, powr(fast::clamp(1.0 - abs(dot(select(select(_2584, _1380 * rsqrt(_2590), bool3(_2590 > 9.9999999600419720025001879548654e-13)), in.world_normal * rsqrt(_2605), bool3(_2605 > 9.9999999600419720025001879548654e-13)), _2584)), 0.0, 1.0), float(_117.flags.y >> uint(16)) * 0.0625)) * (float(_117.flags.z >> uint(16)) * 0.00999999977648258209228515625)) * 0.449999988079071044921875) * _2643), 0.0, 1.0);
    }
    else
    {
        _2645 = _2643;
    }
    out._entryPointOutput = float4(1.0, float(_2645 > 9.9999997473787516355514526367188e-05), 0.0, 0.0);
    return out;
}
