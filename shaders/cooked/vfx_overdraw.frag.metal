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
    float2 _886 = (in.raw * _109.uv_transform.xy) + _109.uv_transform.zw;
    float2 _934 = (in.raw * 2.0) - float2(1.0);
    float2 _887 = _934;
    float _940 = fast::clamp(in.color.w * _109.look.z, 0.0, 1.0);
    float _2294;
    if ((_109.flags.x & 8192u) == 0u)
    {
        float _2290;
        do
        {
            float4 _1182 = scene_depth.sample(depth_samp, (gl_FragCoord.xy * _109.screen_fade.xy), level(0.0));
            float _1183 = _1182.x;
            float3 _1192 = float3(_109.projection.x, _109.projection.y, float(_109.projection.z == 0.0));
            float3 _1158 = _1192;
            float3 _1164 = _1192;
            float _2288;
            do
            {
                if (_1164.z > 0.5)
                {
                    _2288 = (_1164.y - _1183) / _1164.x;
                    break;
                }
                float _1278 = _1183 + _1164.x;
                _2288 = _1164.y / ((_1278 == 0.0) ? 1.0 : _1278);
                break;
            } while(false);
            float3 _1166 = _1192;
            float _2289;
            do
            {
                if (_1166.z > 0.5)
                {
                    _2289 = (_1166.y - gl_FragCoord.z) / _1166.x;
                    break;
                }
                float _1309 = gl_FragCoord.z + _1166.x;
                _2289 = _1166.y / ((_1309 == 0.0) ? 1.0 : _1309);
                break;
            } while(false);
            float _1214 = (((_1158.z > 0.5) || (_1158.x < 0.0)) ? (_1183 == 1.0) : (_1183 == 0.0)) ? fast::max(_109.screen_fade.z, 1.0) : (_2288 - _2289);
            if (((_109.flags.x & 32u) == 0u) || (_109.screen_fade.z <= 0.0))
            {
                _2290 = step(0.0, _1214);
                break;
            }
            float _1229 = fast::clamp(_1214 / _109.screen_fade.z, 0.0, 1.0);
            float _1240 = 0.5 * powr(fast::clamp(2.0 * fast::min(_1229, 1.0 - _1229), 0.0, 1.0), fast::max(_109.screen_fade.w, 1.0));
            _2290 = (_1229 < 0.5) ? _1240 : (1.0 - _1240);
            break;
        } while(false);
        _2294 = _940 * _2290;
    }
    else
    {
        _2294 = _940;
    }
    float _2295;
    if ((_109.flags.x & 1024u) != 0u)
    {
        _2295 = _2294 * (1.0 - smoothstep(0.0, 1.0, abs(_887.x)));
    }
    else
    {
        _2295 = _2294;
    }
    float _2296;
    if ((_109.flags.x & 2048u) != 0u)
    {
        _2296 = _2295 * (exp((-4.0) * dot(_934, _934)) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, length(_934))));
    }
    else
    {
        _2296 = _2295;
    }
    float _2302;
    if ((_109.flags.x & 4096u) != 0u)
    {
        _2302 = _2296 * (1.0 - smoothstep(0.0, 1.0, abs(_887.x) + abs(_887.y)));
    }
    else
    {
        _2302 = _2296;
    }
    if ((_109.flags.x & 8u) != 0u)
    {
        float2 _997 = (_886 * _109.erode.w) + _109.animation.xy;
        float2 _1363 = floor(_997);
        float2 _1365 = fract(_997);
        float2 _1355 = (_1365 * _1365) * (float2(3.0) - (_1365 * 2.0));
        float3 _1401 = fract(_1363.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1395 = _1401 + float3(dot(_1401, _1401.yzx + float3(33.3300018310546875)));
        float3 _1426 = fract((_1363 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1420 = _1426 + float3(dot(_1426, _1426.yzx + float3(33.3300018310546875)));
        float3 _1451 = fract((_1363 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1445 = _1451 + float3(dot(_1451, _1451.yzx + float3(33.3300018310546875)));
        float3 _1476 = fract((_1363 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1470 = _1476 + float3(dot(_1476, _1476.yzx + float3(33.3300018310546875)));
        float2 _1002 = _997 + float2(19.409999847412109375);
        float2 _1504 = floor(_1002);
        float2 _1506 = fract(_1002);
        float2 _1496 = (_1506 * _1506) * (float2(3.0) - (_1506 * 2.0));
        float3 _1542 = fract(_1504.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1536 = _1542 + float3(dot(_1542, _1542.yzx + float3(33.3300018310546875)));
        float3 _1567 = fract((_1504 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1561 = _1567 + float3(dot(_1567, _1567.yzx + float3(33.3300018310546875)));
        float3 _1592 = fract((_1504 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1586 = _1592 + float3(dot(_1592, _1592.yzx + float3(33.3300018310546875)));
        float3 _1617 = fract((_1504 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1611 = _1617 + float3(dot(_1617, _1617.yzx + float3(33.3300018310546875)));
        float2 _1006 = float2(mix(mix(fract((_1395.x + _1395.y) * _1395.z), fract((_1420.x + _1420.y) * _1420.z), _1355.x), mix(fract((_1445.x + _1445.y) * _1445.z), fract((_1470.x + _1470.y) * _1470.z), _1355.x), _1355.y), mix(mix(fract((_1536.x + _1536.y) * _1536.z), fract((_1561.x + _1561.y) * _1561.z), _1496.x), mix(fract((_1586.x + _1586.y) * _1586.z), fract((_1611.x + _1611.y) * _1611.z), _1496.x), _1496.y)) - float2(0.5);
        _886 += (_1006 * _109.erode.z);
    }
    float _2303;
    if ((_109.flags.x & 4u) != 0u)
    {
        float2 _1018 = (_886 * 2.0) - float2(1.0);
        float2 _899 = _1018;
        float _1652 = length(_1018);
        float _1654 = fwidth(_1652);
        float _1658 = fast::max(fast::max(_1654, _109.animation.z), 9.9999997473787516355514526367188e-06);
        float _1667 = 1.0 - smoothstep(_109.polar.y - _1658, _109.polar.y, _1652);
        float _2297;
        if (_109.polar.x > 0.0)
        {
            _2297 = _1667 * smoothstep(_109.polar.x, _109.polar.x + _1658, _1652);
        }
        else
        {
            _2297 = _1667;
        }
        float _2298;
        if (_109.polar.w < 6.28317546844482421875)
        {
            float _1701 = fract((((_1652 > 9.9999999747524270787835121154785e-07) ? precise::atan2(_899.y, _899.x) : 0.0) - _109.polar.z) * 0.15915493667125701904296875) * 6.283185482025146484375;
            float _1710 = fast::max(9.9999997473787516355514526367188e-06, fast::min(0.5 * _109.polar.w, _1658 / fast::max(_1652, 0.001000000047497451305389404296875)));
            _2298 = _2297 * (smoothstep(0.0, _1710, _1701) * (1.0 - smoothstep(_109.polar.w - _1710, _109.polar.w, _1701)));
        }
        else
        {
            _2298 = _2297;
        }
        _2303 = _2302 * _2298;
    }
    else
    {
        _2303 = _2302;
    }
    float _2311;
    if ((_109.flags.x & 16u) != 0u)
    {
        float _1026 = _886.x;
        float _1029 = _886.x;
        _886.x = fast::clamp(_886.x, 0.0, 1.0);
        _2311 = _2303 * (smoothstep(0.0, 0.07999999821186065673828125, _1026) * (1.0 - smoothstep(0.920000016689300537109375, 1.0, _1029)));
    }
    else
    {
        _2311 = _2303;
    }
    float4 _902;
    if ((_109.flags.x & 128u) != 0u)
    {
        uint2 _1777 = clamp(_109.flags.yz, uint2(1u), uint2(4096u));
        uint2 _1742 = _1777;
        uint _1783 = (_1742.x * _1742.y) - 1u;
        float _1788 = fast::clamp(_109.look.w, 0.0, float(_1783));
        uint _1790 = uint(_1788);
        float _1792 = fract(_1788);
        uint2 _1747 = uint2(base_tex.get_width(), base_tex.get_height());
        float2 _1803 = float2(float(_1747.x), float(_1747.y));
        float2 _2304;
        if ((_109.flags.x & 256u) != 0u)
        {
            uint2 _1753 = uint2(motion_tex.get_width(), motion_tex.get_height());
            uint2 _1759 = _1777;
            float2 _1891 = fast::min(float2(0.5), (float2(_1777) * 0.5) / float2(float(_1753.x), float(_1753.y)));
            _2304 = ((((motion_tex.sample(motion_samp, ((float2(float(_1790 % _1759.x), float(_1790 / _1759.x)) + fast::clamp(_886, _1891, float2(1.0) - _1891)) / float2(_1777)), level(0.0)).xy * 2.0) - float2(1.0)) * _109.animation.w) * float2(_1777)) / _1803;
        }
        else
        {
            _2304 = float2(0.0);
        }
        uint2 _1765 = _1777;
        float2 _1923 = fast::min(float2(0.5), (float2(_1777) * 0.5) / _1803);
        uint _1858 = min((_1790 + 1u), _1783);
        uint2 _1770 = _1777;
        float2 _1955 = fast::min(float2(0.5), (float2(_1777) * 0.5) / _1803);
        _902 = mix(base_tex.sample(base_samp, ((float2(float(_1790 % _1765.x), float(_1790 / _1765.x)) + fast::clamp(_886 - (_2304 * _1792), _1923, float2(1.0) - _1923)) / float2(_1777)), level(0.0)), base_tex.sample(base_samp, ((float2(float(_1858 % _1770.x), float(_1858 / _1770.x)) + fast::clamp(_886 + (_2304 * (1.0 - _1792)), _1955, float2(1.0) - _1955)) / float2(_1777)), level(0.0)), float4(_1792));
    }
    else
    {
        _902 = base_tex.sample(base_samp, _886, level(0.0));
    }
    float _2305;
    if ((_109.flags.x & 512u) != 0u)
    {
        float2 _1060 = (_886 * _109.erode.w) + _109.animation.xy;
        float2 _1994 = floor(_1060);
        float2 _1996 = fract(_1060);
        float2 _1986 = (_1996 * _1996) * (float2(3.0) - (_1996 * 2.0));
        float3 _2032 = fract(_1994.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2026 = _2032 + float3(dot(_2032, _2032.yzx + float3(33.3300018310546875)));
        float3 _2057 = fract((_1994 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2051 = _2057 + float3(dot(_2057, _2057.yzx + float3(33.3300018310546875)));
        float3 _2082 = fract((_1994 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2076 = _2082 + float3(dot(_2082, _2082.yzx + float3(33.3300018310546875)));
        float3 _2107 = fract((_1994 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2101 = _2107 + float3(dot(_2107, _2107.yzx + float3(33.3300018310546875)));
        float2 _1067 = (_1060 * 2.13000011444091796875) + float2(7.30000019073486328125);
        float2 _2135 = floor(_1067);
        float2 _2137 = fract(_1067);
        float2 _2127 = (_2137 * _2137) * (float2(3.0) - (_2137 * 2.0));
        float3 _2173 = fract(_2135.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2167 = _2173 + float3(dot(_2173, _2173.yzx + float3(33.3300018310546875)));
        float3 _2198 = fract((_2135 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2192 = _2198 + float3(dot(_2198, _2198.yzx + float3(33.3300018310546875)));
        float3 _2223 = fract((_2135 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2217 = _2223 + float3(dot(_2223, _2223.yzx + float3(33.3300018310546875)));
        float3 _2248 = fract((_2135 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2242 = _2248 + float3(dot(_2248, _2248.yzx + float3(33.3300018310546875)));
        _2305 = (mix(mix(fract((_2026.x + _2026.y) * _2026.z), fract((_2051.x + _2051.y) * _2051.z), _1986.x), mix(fract((_2076.x + _2076.y) * _2076.z), fract((_2101.x + _2101.y) * _2101.z), _1986.x), _1986.y) * 0.699999988079071044921875) + (mix(mix(fract((_2167.x + _2167.y) * _2167.z), fract((_2192.x + _2192.y) * _2192.z), _2127.x), mix(fract((_2217.x + _2217.y) * _2217.z), fract((_2242.x + _2242.y) * _2242.z), _2127.x), _2127.y) * 0.300000011920928955078125);
    }
    else
    {
        _2305 = 1.0;
    }
    bool _2273 = (_109.flags.x & 16384u) != 0u;
    float _1086 = (_2273 ? fast::max(_902.x, fast::max(_902.y, _902.z)) : _902.w) * _2305;
    float _2306;
    if ((_109.flags.x & 64u) != 0u)
    {
        float _1093 = fast::max(2.0, floor(_109.burn.w)) - 1.0;
        _2306 = rint(_1086 * _1093) / _1093;
    }
    else
    {
        _2306 = _1086;
    }
    float _2313;
    if (_2273)
    {
        float4 _914 = gradient_lut.sample(gradient_samp, float2(fast::clamp(_2306, 0.0, 1.0), 0.5), level(0.0));
        _2313 = _2311 * (_902.w * _914.w);
    }
    else
    {
        _2313 = _2311;
    }
    float _2314;
    if ((_109.flags.x & 1u) != 0u)
    {
        _2314 = _2313 * smoothstep(_109.erode.x, _109.erode.x + fast::max(_109.erode.y, 9.9999997473787516355514526367188e-06), _2306);
    }
    else
    {
        float _2315;
        if (!_2273)
        {
            _2315 = _2313 * _2306;
        }
        else
        {
            _2315 = _2313;
        }
        _2314 = _2315;
    }
    out._entryPointOutput = float4(1.0, float(_2314 > 9.9999997473787516355514526367188e-05), 0.0, 0.0);
    return out;
}
