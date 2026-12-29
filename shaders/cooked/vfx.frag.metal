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
    float2 _1055 = (in.raw * _109.uv_transform.xy) + _109.uv_transform.zw;
    float2 _1122 = (in.raw * 2.0) - float2(1.0);
    float2 _1056 = _1122;
    float _1128 = fast::clamp(in.color.w * _109.look.z, 0.0, 1.0);
    float _2933;
    if ((_109.flags.x & 8192u) == 0u)
    {
        float _2929;
        do
        {
            float4 _1518 = scene_depth.sample(depth_samp, (gl_FragCoord.xy * _109.screen_fade.xy), level(0.0));
            float _1519 = _1518.x;
            float3 _1528 = float3(_109.projection.x, _109.projection.y, float(_109.projection.z == 0.0));
            float3 _1494 = _1528;
            float3 _1500 = _1528;
            float _2927;
            do
            {
                if (_1500.z > 0.5)
                {
                    _2927 = (_1500.y - _1519) / _1500.x;
                    break;
                }
                float _1614 = _1519 + _1500.x;
                _2927 = _1500.y / ((_1614 == 0.0) ? 1.0 : _1614);
                break;
            } while(false);
            float3 _1502 = _1528;
            float _2928;
            do
            {
                if (_1502.z > 0.5)
                {
                    _2928 = (_1502.y - gl_FragCoord.z) / _1502.x;
                    break;
                }
                float _1645 = gl_FragCoord.z + _1502.x;
                _2928 = _1502.y / ((_1645 == 0.0) ? 1.0 : _1645);
                break;
            } while(false);
            float _1550 = (((_1494.z > 0.5) || (_1494.x < 0.0)) ? (_1519 == 1.0) : (_1519 == 0.0)) ? fast::max(_109.screen_fade.z, 1.0) : (_2927 - _2928);
            if (((_109.flags.x & 32u) == 0u) || (_109.screen_fade.z <= 0.0))
            {
                _2929 = step(0.0, _1550);
                break;
            }
            float _1565 = fast::clamp(_1550 / _109.screen_fade.z, 0.0, 1.0);
            float _1576 = 0.5 * powr(fast::clamp(2.0 * fast::min(_1565, 1.0 - _1565), 0.0, 1.0), fast::max(_109.screen_fade.w, 1.0));
            _2929 = (_1565 < 0.5) ? _1576 : (1.0 - _1576);
            break;
        } while(false);
        _2933 = _1128 * _2929;
    }
    else
    {
        _2933 = _1128;
    }
    float _2934;
    if ((_109.flags.x & 1024u) != 0u)
    {
        _2934 = _2933 * (1.0 - smoothstep(0.0, 1.0, abs(_1056.x)));
    }
    else
    {
        _2934 = _2933;
    }
    float _2935;
    if ((_109.flags.x & 2048u) != 0u)
    {
        _2935 = _2934 * (exp((-4.0) * dot(_1122, _1122)) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, length(_1122))));
    }
    else
    {
        _2935 = _2934;
    }
    float _2941;
    if ((_109.flags.x & 4096u) != 0u)
    {
        _2941 = _2935 * (1.0 - smoothstep(0.0, 1.0, abs(_1056.x) + abs(_1056.y)));
    }
    else
    {
        _2941 = _2935;
    }
    if ((_109.flags.x & 8u) != 0u)
    {
        float2 _1185 = (_1055 * _109.erode.w) + _109.animation.xy;
        float2 _1699 = floor(_1185);
        float2 _1701 = fract(_1185);
        float2 _1691 = (_1701 * _1701) * (float2(3.0) - (_1701 * 2.0));
        float3 _1737 = fract(_1699.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1731 = _1737 + float3(dot(_1737, _1737.yzx + float3(33.3300018310546875)));
        float3 _1762 = fract((_1699 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1756 = _1762 + float3(dot(_1762, _1762.yzx + float3(33.3300018310546875)));
        float3 _1787 = fract((_1699 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1781 = _1787 + float3(dot(_1787, _1787.yzx + float3(33.3300018310546875)));
        float3 _1812 = fract((_1699 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1806 = _1812 + float3(dot(_1812, _1812.yzx + float3(33.3300018310546875)));
        float2 _1190 = _1185 + float2(19.409999847412109375);
        float2 _1840 = floor(_1190);
        float2 _1842 = fract(_1190);
        float2 _1832 = (_1842 * _1842) * (float2(3.0) - (_1842 * 2.0));
        float3 _1878 = fract(_1840.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1872 = _1878 + float3(dot(_1878, _1878.yzx + float3(33.3300018310546875)));
        float3 _1903 = fract((_1840 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1897 = _1903 + float3(dot(_1903, _1903.yzx + float3(33.3300018310546875)));
        float3 _1928 = fract((_1840 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1922 = _1928 + float3(dot(_1928, _1928.yzx + float3(33.3300018310546875)));
        float3 _1953 = fract((_1840 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1947 = _1953 + float3(dot(_1953, _1953.yzx + float3(33.3300018310546875)));
        float2 _1194 = float2(mix(mix(fract((_1731.x + _1731.y) * _1731.z), fract((_1756.x + _1756.y) * _1756.z), _1691.x), mix(fract((_1781.x + _1781.y) * _1781.z), fract((_1806.x + _1806.y) * _1806.z), _1691.x), _1691.y), mix(mix(fract((_1872.x + _1872.y) * _1872.z), fract((_1897.x + _1897.y) * _1897.z), _1832.x), mix(fract((_1922.x + _1922.y) * _1922.z), fract((_1947.x + _1947.y) * _1947.z), _1832.x), _1832.y)) - float2(0.5);
        _1055 += (_1194 * _109.erode.z);
    }
    float _2942;
    if ((_109.flags.x & 4u) != 0u)
    {
        float2 _1206 = (_1055 * 2.0) - float2(1.0);
        float2 _1068 = _1206;
        float _1988 = length(_1206);
        float _1990 = fwidth(_1988);
        float _1994 = fast::max(fast::max(_1990, _109.animation.z), 9.9999997473787516355514526367188e-06);
        float _2003 = 1.0 - smoothstep(_109.polar.y - _1994, _109.polar.y, _1988);
        float _2936;
        if (_109.polar.x > 0.0)
        {
            _2936 = _2003 * smoothstep(_109.polar.x, _109.polar.x + _1994, _1988);
        }
        else
        {
            _2936 = _2003;
        }
        float _2937;
        if (_109.polar.w < 6.28317546844482421875)
        {
            float _2037 = fract((((_1988 > 9.9999999747524270787835121154785e-07) ? precise::atan2(_1068.y, _1068.x) : 0.0) - _109.polar.z) * 0.15915493667125701904296875) * 6.283185482025146484375;
            float _2046 = fast::max(9.9999997473787516355514526367188e-06, fast::min(0.5 * _109.polar.w, _1994 / fast::max(_1988, 0.001000000047497451305389404296875)));
            _2937 = _2936 * (smoothstep(0.0, _2046, _2037) * (1.0 - smoothstep(_109.polar.w - _2046, _109.polar.w, _2037)));
        }
        else
        {
            _2937 = _2936;
        }
        _2942 = _2941 * _2937;
    }
    else
    {
        _2942 = _2941;
    }
    float _2950;
    if ((_109.flags.x & 16u) != 0u)
    {
        float _1214 = _1055.x;
        float _1217 = _1055.x;
        _1055.x = fast::clamp(_1055.x, 0.0, 1.0);
        _2950 = _2942 * (smoothstep(0.0, 0.07999999821186065673828125, _1214) * (1.0 - smoothstep(0.920000016689300537109375, 1.0, _1217)));
    }
    else
    {
        _2950 = _2942;
    }
    float4 _1071;
    if ((_109.flags.x & 128u) != 0u)
    {
        uint2 _2113 = clamp(_109.flags.yz, uint2(1u), uint2(4096u));
        uint2 _2078 = _2113;
        uint _2119 = (_2078.x * _2078.y) - 1u;
        float _2124 = fast::clamp(_109.look.w, 0.0, float(_2119));
        uint _2126 = uint(_2124);
        float _2128 = fract(_2124);
        uint2 _2083 = uint2(base_tex.get_width(), base_tex.get_height());
        float2 _2139 = float2(float(_2083.x), float(_2083.y));
        float2 _2943;
        if ((_109.flags.x & 256u) != 0u)
        {
            uint2 _2089 = uint2(motion_tex.get_width(), motion_tex.get_height());
            uint2 _2095 = _2113;
            float2 _2227 = fast::min(float2(0.5), (float2(_2113) * 0.5) / float2(float(_2089.x), float(_2089.y)));
            _2943 = ((((motion_tex.sample(motion_samp, ((float2(float(_2126 % _2095.x), float(_2126 / _2095.x)) + fast::clamp(_1055, _2227, float2(1.0) - _2227)) / float2(_2113)), level(0.0)).xy * 2.0) - float2(1.0)) * _109.animation.w) * float2(_2113)) / _2139;
        }
        else
        {
            _2943 = float2(0.0);
        }
        uint2 _2101 = _2113;
        float2 _2259 = fast::min(float2(0.5), (float2(_2113) * 0.5) / _2139);
        uint _2194 = min((_2126 + 1u), _2119);
        uint2 _2106 = _2113;
        float2 _2291 = fast::min(float2(0.5), (float2(_2113) * 0.5) / _2139);
        _1071 = mix(base_tex.sample(base_samp, ((float2(float(_2126 % _2101.x), float(_2126 / _2101.x)) + fast::clamp(_1055 - (_2943 * _2128), _2259, float2(1.0) - _2259)) / float2(_2113)), level(0.0)), base_tex.sample(base_samp, ((float2(float(_2194 % _2106.x), float(_2194 / _2106.x)) + fast::clamp(_1055 + (_2943 * (1.0 - _2128)), _2291, float2(1.0) - _2291)) / float2(_2113)), level(0.0)), float4(_2128));
    }
    else
    {
        _1071 = base_tex.sample(base_samp, _1055, level(0.0));
    }
    float _2944;
    if ((_109.flags.x & 512u) != 0u)
    {
        float2 _1248 = (_1055 * _109.erode.w) + _109.animation.xy;
        float2 _2330 = floor(_1248);
        float2 _2332 = fract(_1248);
        float2 _2322 = (_2332 * _2332) * (float2(3.0) - (_2332 * 2.0));
        float3 _2368 = fract(_2330.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2362 = _2368 + float3(dot(_2368, _2368.yzx + float3(33.3300018310546875)));
        float3 _2393 = fract((_2330 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2387 = _2393 + float3(dot(_2393, _2393.yzx + float3(33.3300018310546875)));
        float3 _2418 = fract((_2330 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2412 = _2418 + float3(dot(_2418, _2418.yzx + float3(33.3300018310546875)));
        float3 _2443 = fract((_2330 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2437 = _2443 + float3(dot(_2443, _2443.yzx + float3(33.3300018310546875)));
        float2 _1255 = (_1248 * 2.13000011444091796875) + float2(7.30000019073486328125);
        float2 _2471 = floor(_1255);
        float2 _2473 = fract(_1255);
        float2 _2463 = (_2473 * _2473) * (float2(3.0) - (_2473 * 2.0));
        float3 _2509 = fract(_2471.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2503 = _2509 + float3(dot(_2509, _2509.yzx + float3(33.3300018310546875)));
        float3 _2534 = fract((_2471 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2528 = _2534 + float3(dot(_2534, _2534.yzx + float3(33.3300018310546875)));
        float3 _2559 = fract((_2471 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2553 = _2559 + float3(dot(_2559, _2559.yzx + float3(33.3300018310546875)));
        float3 _2584 = fract((_2471 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2578 = _2584 + float3(dot(_2584, _2584.yzx + float3(33.3300018310546875)));
        _2944 = (mix(mix(fract((_2362.x + _2362.y) * _2362.z), fract((_2387.x + _2387.y) * _2387.z), _2322.x), mix(fract((_2412.x + _2412.y) * _2412.z), fract((_2437.x + _2437.y) * _2437.z), _2322.x), _2322.y) * 0.699999988079071044921875) + (mix(mix(fract((_2503.x + _2503.y) * _2503.z), fract((_2528.x + _2528.y) * _2528.z), _2463.x), mix(fract((_2553.x + _2553.y) * _2553.z), fract((_2578.x + _2578.y) * _2578.z), _2463.x), _2463.y) * 0.300000011920928955078125);
    }
    else
    {
        _2944 = 1.0;
    }
    bool _2609 = (_109.flags.x & 16384u) != 0u;
    float _1274 = (_2609 ? fast::max(_1071.x, fast::max(_1071.y, _1071.z)) : _1071.w) * _2944;
    float _2945;
    if ((_109.flags.x & 64u) != 0u)
    {
        float _1281 = fast::max(2.0, floor(_109.burn.w)) - 1.0;
        _2945 = rint(_1274 * _1281) / _1281;
    }
    else
    {
        _2945 = _1274;
    }
    float3 _1083 = in.color.xyz * _1071.xyz;
    float _2953;
    if (_2609 || ((_109.flags.x & 2u) != 0u))
    {
        float4 _1304 = gradient_lut.sample(gradient_samp, float2(fast::clamp(_2945, 0.0, 1.0), 0.5), level(0.0));
        float4 _1085 = _1304;
        float _2954;
        if (_2609)
        {
            _1083 = in.color.xyz * _1304.xyz;
            _2954 = _2950 * (_1071.w * _1085.w);
        }
        else
        {
            _1083 *= _1304.xyz;
            _2954 = _2950;
        }
        _2953 = _2954;
    }
    else
    {
        _2953 = _2950;
    }
    float _2955;
    if ((_109.flags.x & 1u) != 0u)
    {
        float _1330 = fast::max(_109.erode.y, 9.9999997473787516355514526367188e-06);
        _1083 += (_109.burn.xyz * (1.0 - smoothstep(_109.erode.x + _1330, _109.erode.x + (2.0 * _1330), _2945)));
        _2955 = _2953 * smoothstep(_109.erode.x, _109.erode.x + _1330, _2945);
    }
    else
    {
        float _2956;
        if (!_2609)
        {
            _2956 = _2953 * _2945;
        }
        else
        {
            _2956 = _2953;
        }
        _2955 = _2956;
    }
    _1083 *= _109.look.x;
    float _2960;
    if (((_109.flags.x & 32768u) != 0u) && ((_109.flags.x & 256u) == 0u))
    {
        uint2 _1094 = uint2(motion_tex.get_width(), motion_tex.get_height());
        float2 _1393 = float2(0.5) / fast::max(float2(float(_1094.x), float(_1094.y)), float2(1.0));
        float2 _1407 = (_1055 * _109.erode.w) + _109.animation.xy;
        float2 _2654 = floor(_1407);
        float2 _2656 = fract(_1407);
        float2 _2646 = (_2656 * _2656) * (float2(3.0) - (_2656 * 2.0));
        float3 _2692 = fract(_2654.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2686 = _2692 + float3(dot(_2692, _2692.yzx + float3(33.3300018310546875)));
        float3 _2717 = fract((_2654 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2711 = _2717 + float3(dot(_2717, _2717.yzx + float3(33.3300018310546875)));
        float3 _2742 = fract((_2654 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2736 = _2742 + float3(dot(_2742, _2742.yzx + float3(33.3300018310546875)));
        float3 _2767 = fract((_2654 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2761 = _2767 + float3(dot(_2767, _2767.yzx + float3(33.3300018310546875)));
        float2 _1412 = _1407 + float2(19.409999847412109375);
        float2 _2795 = floor(_1412);
        float2 _2797 = fract(_1412);
        float2 _2787 = (_2797 * _2797) * (float2(3.0) - (_2797 * 2.0));
        float3 _2833 = fract(_2795.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2827 = _2833 + float3(dot(_2833, _2833.yzx + float3(33.3300018310546875)));
        float3 _2858 = fract((_2795 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2852 = _2858 + float3(dot(_2858, _2858.yzx + float3(33.3300018310546875)));
        float3 _2883 = fract((_2795 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2877 = _2883 + float3(dot(_2883, _2883.yzx + float3(33.3300018310546875)));
        float3 _2908 = fract((_2795 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2902 = _2908 + float3(dot(_2908, _2908.yzx + float3(33.3300018310546875)));
        float2 _1416 = float2(mix(mix(fract((_2686.x + _2686.y) * _2686.z), fract((_2711.x + _2711.y) * _2711.z), _2646.x), mix(fract((_2736.x + _2736.y) * _2736.z), fract((_2761.x + _2761.y) * _2761.z), _2646.x), _2646.y), mix(mix(fract((_2827.x + _2827.y) * _2827.z), fract((_2852.x + _2852.y) * _2852.z), _2787.x), mix(fract((_2877.x + _2877.y) * _2877.z), fract((_2902.x + _2902.y) * _2902.z), _2787.x), _2787.y)) - float2(0.5);
        _1083 = motion_tex.sample(motion_samp, fast::clamp((gl_FragCoord.xy * _109.screen_fade.xy) + (((_1416 * 2.0) * _109.erode.z) * _2955), _1393, float2(1.0) - _1393), level(0.0)).xyz * mix(float3(1.0), in.color.xyz, float3(fast::clamp(_109.look.z, 0.0, 1.0)));
        _2960 = 0.0;
    }
    else
    {
        _2960 = fast::clamp(_109.look.y, 0.0, 1.0);
    }
    float _2958;
    if (_109.flags.w != 0u)
    {
        float _1455 = as_type<float>(_109.flags.w);
        _1083 *= (_1455 / fast::max(_1455, fast::max(_1083.x, fast::max(_1083.y, _1083.z))));
        _2958 = fast::clamp(_2955, 0.0, 1.0);
    }
    else
    {
        _2958 = _2955;
    }
    out._entryPointOutput = float4(_1083 * _2958, _2958 * (1.0 - _2960));
    return out;
}
