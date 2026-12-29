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
    float4 _2994;
    do
    {
        float2 _1065 = (in.raw * _109.uv_transform.xy) + _109.uv_transform.zw;
        float2 _1135 = (in.raw * 2.0) - float2(1.0);
        float2 _1066 = _1135;
        float _1141 = fast::clamp(in.color.w * _109.look.z, 0.0, 1.0);
        float _2962;
        if ((_109.flags.x & 8192u) == 0u)
        {
            float _2958;
            do
            {
                float4 _1533 = scene_depth.sample(depth_samp, (gl_FragCoord.xy * _109.screen_fade.xy), level(0.0));
                float _1534 = _1533.x;
                float3 _1543 = float3(_109.projection.x, _109.projection.y, float(_109.projection.z == 0.0));
                float3 _1509 = _1543;
                float3 _1515 = _1543;
                float _2956;
                do
                {
                    if (_1515.z > 0.5)
                    {
                        _2956 = (_1515.y - _1534) / _1515.x;
                        break;
                    }
                    float _1629 = _1534 + _1515.x;
                    _2956 = _1515.y / ((_1629 == 0.0) ? 1.0 : _1629);
                    break;
                } while(false);
                float3 _1517 = _1543;
                float _2957;
                do
                {
                    if (_1517.z > 0.5)
                    {
                        _2957 = (_1517.y - gl_FragCoord.z) / _1517.x;
                        break;
                    }
                    float _1660 = gl_FragCoord.z + _1517.x;
                    _2957 = _1517.y / ((_1660 == 0.0) ? 1.0 : _1660);
                    break;
                } while(false);
                float _1565 = (((_1509.z > 0.5) || (_1509.x < 0.0)) ? (_1534 == 1.0) : (_1534 == 0.0)) ? fast::max(_109.screen_fade.z, 1.0) : (_2956 - _2957);
                if (((_109.flags.x & 32u) == 0u) || (_109.screen_fade.z <= 0.0))
                {
                    _2958 = step(0.0, _1565);
                    break;
                }
                float _1580 = fast::clamp(_1565 / _109.screen_fade.z, 0.0, 1.0);
                float _1591 = 0.5 * powr(fast::clamp(2.0 * fast::min(_1580, 1.0 - _1580), 0.0, 1.0), fast::max(_109.screen_fade.w, 1.0));
                _2958 = (_1580 < 0.5) ? _1591 : (1.0 - _1591);
                break;
            } while(false);
            _2962 = _1141 * _2958;
        }
        else
        {
            _2962 = _1141;
        }
        float _2963;
        if ((_109.flags.x & 1024u) != 0u)
        {
            _2963 = _2962 * (1.0 - smoothstep(0.0, 1.0, abs(_1066.x)));
        }
        else
        {
            _2963 = _2962;
        }
        float _2964;
        if ((_109.flags.x & 2048u) != 0u)
        {
            _2964 = _2963 * (exp((-4.0) * dot(_1135, _1135)) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, length(_1135))));
        }
        else
        {
            _2964 = _2963;
        }
        float _2970;
        if ((_109.flags.x & 4096u) != 0u)
        {
            _2970 = _2964 * (1.0 - smoothstep(0.0, 1.0, abs(_1066.x) + abs(_1066.y)));
        }
        else
        {
            _2970 = _2964;
        }
        if ((_109.flags.x & 8u) != 0u)
        {
            float2 _1198 = (_1065 * _109.erode.w) + _109.animation.xy;
            float2 _1714 = floor(_1198);
            float2 _1716 = fract(_1198);
            float2 _1706 = (_1716 * _1716) * (float2(3.0) - (_1716 * 2.0));
            float3 _1752 = fract(_1714.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _1746 = _1752 + float3(dot(_1752, _1752.yzx + float3(33.3300018310546875)));
            float3 _1777 = fract((_1714 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _1771 = _1777 + float3(dot(_1777, _1777.yzx + float3(33.3300018310546875)));
            float3 _1802 = fract((_1714 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _1796 = _1802 + float3(dot(_1802, _1802.yzx + float3(33.3300018310546875)));
            float3 _1827 = fract((_1714 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _1821 = _1827 + float3(dot(_1827, _1827.yzx + float3(33.3300018310546875)));
            float2 _1203 = _1198 + float2(19.409999847412109375);
            float2 _1855 = floor(_1203);
            float2 _1857 = fract(_1203);
            float2 _1847 = (_1857 * _1857) * (float2(3.0) - (_1857 * 2.0));
            float3 _1893 = fract(_1855.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _1887 = _1893 + float3(dot(_1893, _1893.yzx + float3(33.3300018310546875)));
            float3 _1918 = fract((_1855 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _1912 = _1918 + float3(dot(_1918, _1918.yzx + float3(33.3300018310546875)));
            float3 _1943 = fract((_1855 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _1937 = _1943 + float3(dot(_1943, _1943.yzx + float3(33.3300018310546875)));
            float3 _1968 = fract((_1855 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _1962 = _1968 + float3(dot(_1968, _1968.yzx + float3(33.3300018310546875)));
            float2 _1207 = float2(mix(mix(fract((_1746.x + _1746.y) * _1746.z), fract((_1771.x + _1771.y) * _1771.z), _1706.x), mix(fract((_1796.x + _1796.y) * _1796.z), fract((_1821.x + _1821.y) * _1821.z), _1706.x), _1706.y), mix(mix(fract((_1887.x + _1887.y) * _1887.z), fract((_1912.x + _1912.y) * _1912.z), _1847.x), mix(fract((_1937.x + _1937.y) * _1937.z), fract((_1962.x + _1962.y) * _1962.z), _1847.x), _1847.y)) - float2(0.5);
            _1065 += (_1207 * _109.erode.z);
        }
        float _2971;
        if ((_109.flags.x & 4u) != 0u)
        {
            float2 _1219 = (_1065 * 2.0) - float2(1.0);
            float2 _1078 = _1219;
            float _2003 = length(_1219);
            float _2005 = fwidth(_2003);
            float _2009 = fast::max(fast::max(_2005, _109.animation.z), 9.9999997473787516355514526367188e-06);
            float _2018 = 1.0 - smoothstep(_109.polar.y - _2009, _109.polar.y, _2003);
            float _2965;
            if (_109.polar.x > 0.0)
            {
                _2965 = _2018 * smoothstep(_109.polar.x, _109.polar.x + _2009, _2003);
            }
            else
            {
                _2965 = _2018;
            }
            float _2966;
            if (_109.polar.w < 6.28317546844482421875)
            {
                float _2052 = fract((((_2003 > 9.9999999747524270787835121154785e-07) ? precise::atan2(_1078.y, _1078.x) : 0.0) - _109.polar.z) * 0.15915493667125701904296875) * 6.283185482025146484375;
                float _2061 = fast::max(9.9999997473787516355514526367188e-06, fast::min(0.5 * _109.polar.w, _2009 / fast::max(_2003, 0.001000000047497451305389404296875)));
                _2966 = _2965 * (smoothstep(0.0, _2061, _2052) * (1.0 - smoothstep(_109.polar.w - _2061, _109.polar.w, _2052)));
            }
            else
            {
                _2966 = _2965;
            }
            _2971 = _2970 * _2966;
        }
        else
        {
            _2971 = _2970;
        }
        float _2982;
        if ((_109.flags.x & 16u) != 0u)
        {
            float _1227 = _1065.x;
            float _1230 = _1065.x;
            _1065.x = fast::clamp(_1065.x, 0.0, 1.0);
            _2982 = _2971 * (smoothstep(0.0, 0.07999999821186065673828125, _1227) * (1.0 - smoothstep(0.920000016689300537109375, 1.0, _1230)));
        }
        else
        {
            _2982 = _2971;
        }
        float4 _1081;
        if ((_109.flags.x & 128u) != 0u)
        {
            uint2 _2128 = clamp(_109.flags.yz, uint2(1u), uint2(4096u));
            uint2 _2093 = _2128;
            uint _2134 = (_2093.x * _2093.y) - 1u;
            float _2139 = fast::clamp(_109.look.w, 0.0, float(_2134));
            uint _2141 = uint(_2139);
            float _2143 = fract(_2139);
            uint2 _2098 = uint2(base_tex.get_width(), base_tex.get_height());
            float2 _2154 = float2(float(_2098.x), float(_2098.y));
            float2 _2972;
            if ((_109.flags.x & 256u) != 0u)
            {
                uint2 _2104 = uint2(motion_tex.get_width(), motion_tex.get_height());
                uint2 _2110 = _2128;
                float2 _2242 = fast::min(float2(0.5), (float2(_2128) * 0.5) / float2(float(_2104.x), float(_2104.y)));
                _2972 = ((((motion_tex.sample(motion_samp, ((float2(float(_2141 % _2110.x), float(_2141 / _2110.x)) + fast::clamp(_1065, _2242, float2(1.0) - _2242)) / float2(_2128)), level(0.0)).xy * 2.0) - float2(1.0)) * _109.animation.w) * float2(_2128)) / _2154;
            }
            else
            {
                _2972 = float2(0.0);
            }
            uint2 _2116 = _2128;
            float2 _2274 = fast::min(float2(0.5), (float2(_2128) * 0.5) / _2154);
            uint _2209 = min((_2141 + 1u), _2134);
            uint2 _2121 = _2128;
            float2 _2306 = fast::min(float2(0.5), (float2(_2128) * 0.5) / _2154);
            _1081 = mix(base_tex.sample(base_samp, ((float2(float(_2141 % _2116.x), float(_2141 / _2116.x)) + fast::clamp(_1065 - (_2972 * _2143), _2274, float2(1.0) - _2274)) / float2(_2128)), level(0.0)), base_tex.sample(base_samp, ((float2(float(_2209 % _2121.x), float(_2209 / _2121.x)) + fast::clamp(_1065 + (_2972 * (1.0 - _2143)), _2306, float2(1.0) - _2306)) / float2(_2128)), level(0.0)), float4(_2143));
        }
        else
        {
            _1081 = base_tex.sample(base_samp, _1065, level(0.0));
        }
        float _2973;
        if ((_109.flags.x & 512u) != 0u)
        {
            float2 _1261 = (_1065 * _109.erode.w) + _109.animation.xy;
            float2 _2345 = floor(_1261);
            float2 _2347 = fract(_1261);
            float2 _2337 = (_2347 * _2347) * (float2(3.0) - (_2347 * 2.0));
            float3 _2383 = fract(_2345.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2377 = _2383 + float3(dot(_2383, _2383.yzx + float3(33.3300018310546875)));
            float3 _2408 = fract((_2345 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2402 = _2408 + float3(dot(_2408, _2408.yzx + float3(33.3300018310546875)));
            float3 _2433 = fract((_2345 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2427 = _2433 + float3(dot(_2433, _2433.yzx + float3(33.3300018310546875)));
            float3 _2458 = fract((_2345 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2452 = _2458 + float3(dot(_2458, _2458.yzx + float3(33.3300018310546875)));
            float2 _1268 = (_1261 * 2.13000011444091796875) + float2(7.30000019073486328125);
            float2 _2486 = floor(_1268);
            float2 _2488 = fract(_1268);
            float2 _2478 = (_2488 * _2488) * (float2(3.0) - (_2488 * 2.0));
            float3 _2524 = fract(_2486.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2518 = _2524 + float3(dot(_2524, _2524.yzx + float3(33.3300018310546875)));
            float3 _2549 = fract((_2486 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2543 = _2549 + float3(dot(_2549, _2549.yzx + float3(33.3300018310546875)));
            float3 _2574 = fract((_2486 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2568 = _2574 + float3(dot(_2574, _2574.yzx + float3(33.3300018310546875)));
            float3 _2599 = fract((_2486 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2593 = _2599 + float3(dot(_2599, _2599.yzx + float3(33.3300018310546875)));
            _2973 = (mix(mix(fract((_2377.x + _2377.y) * _2377.z), fract((_2402.x + _2402.y) * _2402.z), _2337.x), mix(fract((_2427.x + _2427.y) * _2427.z), fract((_2452.x + _2452.y) * _2452.z), _2337.x), _2337.y) * 0.699999988079071044921875) + (mix(mix(fract((_2518.x + _2518.y) * _2518.z), fract((_2543.x + _2543.y) * _2543.z), _2478.x), mix(fract((_2568.x + _2568.y) * _2568.z), fract((_2593.x + _2593.y) * _2593.z), _2478.x), _2478.y) * 0.300000011920928955078125);
        }
        else
        {
            _2973 = 1.0;
        }
        float _1276 = _1081.w * _2973;
        float _2974;
        if ((_109.flags.x & 64u) != 0u)
        {
            float _1284 = fast::max(2.0, floor(_109.burn.w)) - 1.0;
            _2974 = rint(_1276 * _1284) / _1284;
        }
        else
        {
            _2974 = _1276;
        }
        float3 _1296 = in.color.xyz * _1081.xyz;
        float _2986;
        float3 _2988;
        if ((_109.flags.x & 16384u) != 0u)
        {
            float _1308 = fast::max(_1081.x, fast::max(_1081.y, _1081.z)) * _2973;
            float _2976;
            if ((_109.flags.x & 64u) != 0u)
            {
                float _1315 = fast::max(2.0, floor(_109.burn.w)) - 1.0;
                _2976 = rint(_1308 * _1315) / _1315;
            }
            else
            {
                _2976 = _1308;
            }
            float4 _1329 = gradient_lut.sample(gradient_samp, float2(fast::clamp(_2976, 0.0, 1.0), 0.5), level(0.0));
            float4 _1097 = _1329;
            _2988 = in.color.xyz * _1329.xyz;
            _2986 = _2982 * _1097.w;
        }
        else
        {
            float3 _2989;
            if ((_109.flags.x & 2u) != 0u)
            {
                _2989 = _1296 * gradient_lut.sample(gradient_samp, float2(fast::clamp(_2974, 0.0, 1.0), 0.5), level(0.0)).xyz;
            }
            else
            {
                _2989 = _1296;
            }
            _2988 = _2989;
            _2986 = _2982;
        }
        float3 _2990;
        float _2992;
        if ((_109.flags.x & 1u) != 0u)
        {
            float _1358 = fast::max(_109.erode.y, 9.9999997473787516355514526367188e-06);
            _2992 = _2986 * smoothstep(_109.erode.x, _109.erode.x + _1358, _2974);
            _2990 = _2988 + (_109.burn.xyz * (1.0 - smoothstep(_109.erode.x + _1358, _109.erode.x + (2.0 * _1358), _2974)));
        }
        else
        {
            float _2993;
            if ((_109.flags.x & 16384u) != 0u)
            {
                _2993 = _2986 * _1081.w;
            }
            else
            {
                _2993 = _2986 * _2974;
            }
            _2992 = _2993;
            _2990 = _2988;
        }
        if (((_109.flags.x & 32768u) != 0u) && ((_109.flags.x & 256u) == 0u))
        {
            uint2 _1107 = uint2(motion_tex.get_width(), motion_tex.get_height());
            float2 _1418 = float2(0.5) / fast::max(float2(float(_1107.x), float(_1107.y)), float2(1.0));
            float2 _1432 = (_1065 * _109.erode.w) + _109.animation.xy;
            float2 _2683 = floor(_1432);
            float2 _2685 = fract(_1432);
            float2 _2675 = (_2685 * _2685) * (float2(3.0) - (_2685 * 2.0));
            float3 _2721 = fract(_2683.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2715 = _2721 + float3(dot(_2721, _2721.yzx + float3(33.3300018310546875)));
            float3 _2746 = fract((_2683 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2740 = _2746 + float3(dot(_2746, _2746.yzx + float3(33.3300018310546875)));
            float3 _2771 = fract((_2683 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2765 = _2771 + float3(dot(_2771, _2771.yzx + float3(33.3300018310546875)));
            float3 _2796 = fract((_2683 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2790 = _2796 + float3(dot(_2796, _2796.yzx + float3(33.3300018310546875)));
            float2 _1437 = _1432 + float2(19.409999847412109375);
            float2 _2824 = floor(_1437);
            float2 _2826 = fract(_1437);
            float2 _2816 = (_2826 * _2826) * (float2(3.0) - (_2826 * 2.0));
            float3 _2862 = fract(_2824.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2856 = _2862 + float3(dot(_2862, _2862.yzx + float3(33.3300018310546875)));
            float3 _2887 = fract((_2824 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2881 = _2887 + float3(dot(_2887, _2887.yzx + float3(33.3300018310546875)));
            float3 _2912 = fract((_2824 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2906 = _2912 + float3(dot(_2912, _2912.yzx + float3(33.3300018310546875)));
            float3 _2937 = fract((_2824 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _2931 = _2937 + float3(dot(_2937, _2937.yzx + float3(33.3300018310546875)));
            float2 _1441 = float2(mix(mix(fract((_2715.x + _2715.y) * _2715.z), fract((_2740.x + _2740.y) * _2740.z), _2675.x), mix(fract((_2765.x + _2765.y) * _2765.z), fract((_2790.x + _2790.y) * _2790.z), _2675.x), _2675.y), mix(mix(fract((_2856.x + _2856.y) * _2856.z), fract((_2881.x + _2881.y) * _2881.z), _2816.x), mix(fract((_2906.x + _2906.y) * _2906.z), fract((_2931.x + _2931.y) * _2931.z), _2816.x), _2816.y)) - float2(0.5);
            _2994 = float4((motion_tex.sample(motion_samp, fast::clamp((gl_FragCoord.xy * _109.screen_fade.xy) + (((_1441 * 2.0) * _109.erode.z) * _2992), _1418, float2(1.0) - _1418), level(0.0)).xyz * mix(float3(1.0), in.color.xyz, float3(fast::clamp(_109.look.z, 0.0, 1.0)))) * _2992, _2992);
            break;
        }
        _2994 = float4((_2990 * _109.look.x) * _2992, _2992 * (1.0 - fast::clamp(_109.look.y, 0.0, 1.0)));
        break;
    } while(false);
    out._entryPointOutput = _2994;
    return out;
}
