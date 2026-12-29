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
    float2 _893 = (in.raw * _59.uv_transform.xy) + _59.uv_transform.zw;
    float2 _943 = (in.raw * 2.0) - float2(1.0);
    float2 _894 = _943;
    float _949 = fast::clamp(in.color.w * _59.look.z, 0.0, 1.0);
    float _2309;
    if ((_59.flags.x & 8192u) == 0u)
    {
        float _2307;
        do
        {
            float4 _1240 = scene_depth.sample(depth_samp, (gl_FragCoord.xy * _59.screen_fade.xy), level(0.0));
            float _1241 = _1240.x;
            float _1294 = _59.projection.x - (_1241 * _59.projection.z);
            float _1317 = _59.projection.x - (gl_FragCoord.z * _59.projection.z);
            float _1250 = (((abs(_1294) < 1.0000000133514319600180897396058e-10) ? 1000000015047466219876688855040.0 : ((_59.projection.y - (_1241 * _59.projection.w)) / _1294)) - ((abs(_1317) < 1.0000000133514319600180897396058e-10) ? 1000000015047466219876688855040.0 : ((_59.projection.y - (gl_FragCoord.z * _59.projection.w)) / _1317))) + _59.mask_opts.z;
            if (((_59.flags.x & 32u) == 0u) || (_59.screen_fade.z <= 0.0))
            {
                _2307 = step(0.0, _1250);
                break;
            }
            float _1265 = fast::clamp(_1250 / _59.screen_fade.z, 0.0, 1.0);
            float _1276 = 0.5 * powr(fast::clamp(2.0 * fast::min(_1265, 1.0 - _1265), 0.0, 1.0), fast::max(_59.screen_fade.w, 1.0));
            _2307 = (_1265 < 0.5) ? _1276 : (1.0 - _1276);
            break;
        } while(false);
        _2309 = _949 * _2307;
    }
    else
    {
        _2309 = _949;
    }
    float _2310;
    if ((_59.flags.x & 1024u) != 0u)
    {
        _2310 = _2309 * (1.0 - smoothstep(0.0, 1.0, abs(_894.x)));
    }
    else
    {
        _2310 = _2309;
    }
    float _2311;
    if ((_59.flags.x & 2048u) != 0u)
    {
        _2311 = _2310 * (exp((-4.0) * dot(_943, _943)) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, length(_943))));
    }
    else
    {
        _2311 = _2310;
    }
    float _2317;
    if ((_59.flags.x & 4096u) != 0u)
    {
        _2317 = _2311 * (1.0 - smoothstep(0.0, 1.0, abs(_894.x) + abs(_894.y)));
    }
    else
    {
        _2317 = _2311;
    }
    if ((_59.flags.x & 8u) != 0u)
    {
        float2 _1006 = (_893 * _59.erode.w) + _59.animation.xy;
        float2 _1375 = floor(_1006);
        float2 _1377 = fract(_1006);
        float2 _1367 = (_1377 * _1377) * (float2(3.0) - (_1377 * 2.0));
        float3 _1413 = fract(_1375.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1407 = _1413 + float3(dot(_1413, _1413.yzx + float3(33.3300018310546875)));
        float3 _1438 = fract((_1375 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1432 = _1438 + float3(dot(_1438, _1438.yzx + float3(33.3300018310546875)));
        float3 _1463 = fract((_1375 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1457 = _1463 + float3(dot(_1463, _1463.yzx + float3(33.3300018310546875)));
        float3 _1488 = fract((_1375 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1482 = _1488 + float3(dot(_1488, _1488.yzx + float3(33.3300018310546875)));
        float2 _1011 = _1006 + float2(19.409999847412109375);
        float2 _1516 = floor(_1011);
        float2 _1518 = fract(_1011);
        float2 _1508 = (_1518 * _1518) * (float2(3.0) - (_1518 * 2.0));
        float3 _1554 = fract(_1516.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1548 = _1554 + float3(dot(_1554, _1554.yzx + float3(33.3300018310546875)));
        float3 _1579 = fract((_1516 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1573 = _1579 + float3(dot(_1579, _1579.yzx + float3(33.3300018310546875)));
        float3 _1604 = fract((_1516 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1598 = _1604 + float3(dot(_1604, _1604.yzx + float3(33.3300018310546875)));
        float3 _1629 = fract((_1516 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1623 = _1629 + float3(dot(_1629, _1629.yzx + float3(33.3300018310546875)));
        float2 _1015 = float2(mix(mix(fract((_1407.x + _1407.y) * _1407.z), fract((_1432.x + _1432.y) * _1432.z), _1367.x), mix(fract((_1457.x + _1457.y) * _1457.z), fract((_1482.x + _1482.y) * _1482.z), _1367.x), _1367.y), mix(mix(fract((_1548.x + _1548.y) * _1548.z), fract((_1573.x + _1573.y) * _1573.z), _1508.x), mix(fract((_1598.x + _1598.y) * _1598.z), fract((_1623.x + _1623.y) * _1623.z), _1508.x), _1508.y)) - float2(0.5);
        _893 += (_1015 * _59.erode.z);
    }
    float _2318;
    if ((_59.flags.x & 4u) != 0u)
    {
        float2 _1027 = (_893 * 2.0) - float2(1.0);
        float2 _906 = _1027;
        float _1664 = length(_1027);
        float _1666 = fwidth(_1664);
        float _1670 = fast::max(fast::max(_1666, _59.animation.z), 9.9999997473787516355514526367188e-06);
        float _1679 = 1.0 - smoothstep(_59.polar.y - _1670, _59.polar.y, _1664);
        float _2312;
        if (_59.polar.x > 0.0)
        {
            _2312 = _1679 * smoothstep(_59.polar.x, _59.polar.x + _1670, _1664);
        }
        else
        {
            _2312 = _1679;
        }
        float _2313;
        if (_59.polar.w < 6.28317546844482421875)
        {
            float _1713 = fract((((_1664 > 9.9999999747524270787835121154785e-07) ? precise::atan2(_906.y, _906.x) : 0.0) - _59.polar.z) * 0.15915493667125701904296875) * 6.283185482025146484375;
            float _1722 = fast::max(9.9999997473787516355514526367188e-06, fast::min(0.5 * _59.polar.w, _1670 / fast::max(_1664, 0.001000000047497451305389404296875)));
            _2313 = _2312 * (smoothstep(0.0, _1722, _1713) * (1.0 - smoothstep(_59.polar.w - _1722, _59.polar.w, _1713)));
        }
        else
        {
            _2313 = _2312;
        }
        _2318 = _2317 * _2313;
    }
    else
    {
        _2318 = _2317;
    }
    float _2326;
    if ((_59.flags.x & 16u) != 0u)
    {
        float _1035 = _893.x;
        float _1038 = _893.x;
        _893.x = fast::clamp(_893.x, 0.0, 1.0);
        _2326 = _2318 * (smoothstep(0.0, 0.07999999821186065673828125, _1035) * (1.0 - smoothstep(0.920000016689300537109375, 1.0, _1038)));
    }
    else
    {
        _2326 = _2318;
    }
    float4 _909;
    if ((_59.flags.x & 128u) != 0u)
    {
        uint2 _1789 = clamp(_59.flags.yz, uint2(1u), uint2(4096u));
        uint2 _1754 = _1789;
        uint _1795 = (_1754.x * _1754.y) - 1u;
        float _1800 = fast::clamp(_59.look.w, 0.0, float(_1795));
        uint _1802 = uint(_1800);
        float _1804 = fract(_1800);
        uint2 _1759 = uint2(base_tex.get_width(), base_tex.get_height());
        float2 _1815 = float2(float(_1759.x), float(_1759.y));
        float2 _2319;
        if ((_59.flags.x & 256u) != 0u)
        {
            uint2 _1765 = uint2(motion_tex.get_width(), motion_tex.get_height());
            uint2 _1771 = _1789;
            float2 _1903 = fast::min(float2(0.5), (float2(_1789) * 0.5) / float2(float(_1765.x), float(_1765.y)));
            _2319 = ((((motion_tex.sample(motion_samp, ((float2(float(_1802 % _1771.x), float(_1802 / _1771.x)) + fast::clamp(_893, _1903, float2(1.0) - _1903)) / float2(_1789)), level(0.0)).xy * 2.0) - float2(1.0)) * _59.animation.w) * float2(_1789)) / _1815;
        }
        else
        {
            _2319 = float2(0.0);
        }
        uint2 _1777 = _1789;
        float2 _1935 = fast::min(float2(0.5), (float2(_1789) * 0.5) / _1815);
        uint _1870 = min((_1802 + 1u), _1795);
        uint2 _1782 = _1789;
        float2 _1967 = fast::min(float2(0.5), (float2(_1789) * 0.5) / _1815);
        _909 = mix(base_tex.sample(base_samp, ((float2(float(_1802 % _1777.x), float(_1802 / _1777.x)) + fast::clamp(_893 - (_2319 * _1804), _1935, float2(1.0) - _1935)) / float2(_1789)), level(0.0)), base_tex.sample(base_samp, ((float2(float(_1870 % _1782.x), float(_1870 / _1782.x)) + fast::clamp(_893 + (_2319 * (1.0 - _1804)), _1967, float2(1.0) - _1967)) / float2(_1789)), level(0.0)), float4(_1804));
    }
    else
    {
        _909 = base_tex.sample(base_samp, _893, level(0.0));
    }
    float _2320;
    if ((_59.flags.x & 512u) != 0u)
    {
        float2 _1071 = (_893 * _59.erode.w) + _59.animation.xy;
        float2 _2006 = floor(_1071);
        float2 _2008 = fract(_1071);
        float2 _1998 = (_2008 * _2008) * (float2(3.0) - (_2008 * 2.0));
        float3 _2044 = fract(_2006.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2038 = _2044 + float3(dot(_2044, _2044.yzx + float3(33.3300018310546875)));
        float3 _2069 = fract((_2006 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2063 = _2069 + float3(dot(_2069, _2069.yzx + float3(33.3300018310546875)));
        float3 _2094 = fract((_2006 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2088 = _2094 + float3(dot(_2094, _2094.yzx + float3(33.3300018310546875)));
        float3 _2119 = fract((_2006 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2113 = _2119 + float3(dot(_2119, _2119.yzx + float3(33.3300018310546875)));
        float2 _1078 = (_1071 * 2.13000011444091796875) + float2(7.30000019073486328125);
        float2 _2147 = floor(_1078);
        float2 _2149 = fract(_1078);
        float2 _2139 = (_2149 * _2149) * (float2(3.0) - (_2149 * 2.0));
        float3 _2185 = fract(_2147.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2179 = _2185 + float3(dot(_2185, _2185.yzx + float3(33.3300018310546875)));
        float3 _2210 = fract((_2147 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2204 = _2210 + float3(dot(_2210, _2210.yzx + float3(33.3300018310546875)));
        float3 _2235 = fract((_2147 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2229 = _2235 + float3(dot(_2235, _2235.yzx + float3(33.3300018310546875)));
        float3 _2260 = fract((_2147 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2254 = _2260 + float3(dot(_2260, _2260.yzx + float3(33.3300018310546875)));
        float _1083 = _909.w * ((mix(mix(fract((_2038.x + _2038.y) * _2038.z), fract((_2063.x + _2063.y) * _2063.z), _1998.x), mix(fract((_2088.x + _2088.y) * _2088.z), fract((_2113.x + _2113.y) * _2113.z), _1998.x), _1998.y) * 0.699999988079071044921875) + (mix(mix(fract((_2179.x + _2179.y) * _2179.z), fract((_2204.x + _2204.y) * _2204.z), _2139.x), mix(fract((_2229.x + _2229.y) * _2229.z), fract((_2254.x + _2254.y) * _2254.z), _2139.x), _2139.y) * 0.300000011920928955078125));
        _2320 = _1083;
    }
    else
    {
        _2320 = _909.w;
    }
    float _1093 = fast::clamp(_2320 + (_59.mask_opts.y * (0.5 - in.raw.y)), 0.0, 1.0);
    float _2321;
    if ((_59.flags.x & 64u) != 0u)
    {
        float _1101 = fast::max(2.0, floor(_59.burn.w)) - 1.0;
        _2321 = rint(_1093 * _1101) / _1101;
    }
    else
    {
        _2321 = _1093;
    }
    float3 _1113 = in.color.xyz * _909.xyz;
    bool _1118 = ((_59.flags.x & 2u) != 0u) && (_59.mask_opts.x > 0.0);
    float _2329;
    float3 _2334;
    if ((_59.flags.x & 2u) != 0u)
    {
        float4 _1127 = gradient_lut.sample(gradient_samp, float2(fast::clamp(_2321, 0.0, 1.0), 0.5), level(0.0));
        float4 _923 = _1127;
        float _2330;
        float3 _2335;
        if (_1118)
        {
            _2335 = (in.color.xyz * _1127.xyz) * _59.mask_opts.x;
            _2330 = _2326 * _923.w;
        }
        else
        {
            _2335 = _1113 * _1127.xyz;
            _2330 = _2326;
        }
        _2334 = _2335;
        _2329 = _2330;
    }
    else
    {
        _2334 = _1113;
        _2329 = _2326;
    }
    float3 _2336;
    float _2338;
    if ((_59.flags.x & 1u) != 0u)
    {
        float _1153 = fast::max(_59.erode.y, 9.9999997473787516355514526367188e-06);
        _2338 = _2329 * (smoothstep(_59.erode.x, _59.erode.x + _1153, _1093) * (_1118 ? 1.0 : _909.w));
        _2336 = _2334 + (_59.burn.xyz * (1.0 - smoothstep(_59.erode.x + _1153, _59.erode.x + (2.0 * _1153), _1093)));
    }
    else
    {
        float _2339;
        if (!_1118)
        {
            _2339 = _2329 * _2321;
        }
        else
        {
            _2339 = _2329;
        }
        _2338 = _2339;
        _2336 = _2334;
    }
    out._entryPointOutput = float4((_2336 * _59.look.x) * _2338, _2338 * (1.0 - fast::clamp(_59.look.y, 0.0, 1.0)));
    return out;
}
