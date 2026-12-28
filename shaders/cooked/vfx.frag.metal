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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant VfxFragUniform& _59 [[buffer(0)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> base_tex [[texture(1)]], texture2d<float> gradient_lut [[texture(2)]], texture2d<float> motion_tex [[texture(3)]], sampler depth_samp [[sampler(0)]], sampler base_samp [[sampler(1)]], sampler gradient_samp [[sampler(2)]], sampler motion_samp [[sampler(3)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _849 = (in.raw * _59.uv_transform.xy) + _59.uv_transform.zw;
    float2 _896 = (in.raw * 2.0) - float2(1.0);
    float2 _850 = _896;
    float _902 = fast::clamp(in.color.w * _59.look.z, 0.0, 1.0);
    float _2215;
    if ((_59.flags.x & 8192u) == 0u)
    {
        float _2213;
        do
        {
            float4 _1156 = scene_depth.sample(depth_samp, (gl_FragCoord.xy * _59.screen_fade.xy), level(0.0));
            float _1157 = _1156.x;
            float _1207 = _59.projection.x - (_1157 * _59.projection.z);
            float _1230 = _59.projection.x - (gl_FragCoord.z * _59.projection.z);
            float _1163 = ((abs(_1207) < 1.0000000133514319600180897396058e-10) ? 1000000015047466219876688855040.0 : ((_59.projection.y - (_1157 * _59.projection.w)) / _1207)) - ((abs(_1230) < 1.0000000133514319600180897396058e-10) ? 1000000015047466219876688855040.0 : ((_59.projection.y - (gl_FragCoord.z * _59.projection.w)) / _1230));
            if (((_59.flags.x & 32u) == 0u) || (_59.screen_fade.z <= 0.0))
            {
                _2213 = step(0.0, _1163);
                break;
            }
            float _1178 = fast::clamp(_1163 / _59.screen_fade.z, 0.0, 1.0);
            float _1189 = 0.5 * powr(fast::clamp(2.0 * fast::min(_1178, 1.0 - _1178), 0.0, 1.0), fast::max(_59.screen_fade.w, 1.0));
            _2213 = (_1178 < 0.5) ? _1189 : (1.0 - _1189);
            break;
        } while(false);
        _2215 = _902 * _2213;
    }
    else
    {
        _2215 = _902;
    }
    float _2216;
    if ((_59.flags.x & 1024u) != 0u)
    {
        _2216 = _2215 * (1.0 - smoothstep(0.0, 1.0, abs(_850.x)));
    }
    else
    {
        _2216 = _2215;
    }
    float _2217;
    if ((_59.flags.x & 2048u) != 0u)
    {
        _2217 = _2216 * (exp((-4.0) * dot(_896, _896)) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, length(_896))));
    }
    else
    {
        _2217 = _2216;
    }
    float _2223;
    if ((_59.flags.x & 4096u) != 0u)
    {
        _2223 = _2217 * (1.0 - smoothstep(0.0, 1.0, abs(_850.x) + abs(_850.y)));
    }
    else
    {
        _2223 = _2217;
    }
    if ((_59.flags.x & 8u) != 0u)
    {
        float2 _959 = (_849 * _59.erode.w) + _59.animation.xy;
        float2 _1288 = floor(_959);
        float2 _1290 = fract(_959);
        float2 _1280 = (_1290 * _1290) * (float2(3.0) - (_1290 * 2.0));
        float3 _1326 = fract(_1288.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1320 = _1326 + float3(dot(_1326, _1326.yzx + float3(33.3300018310546875)));
        float3 _1351 = fract((_1288 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1345 = _1351 + float3(dot(_1351, _1351.yzx + float3(33.3300018310546875)));
        float3 _1376 = fract((_1288 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1370 = _1376 + float3(dot(_1376, _1376.yzx + float3(33.3300018310546875)));
        float3 _1401 = fract((_1288 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1395 = _1401 + float3(dot(_1401, _1401.yzx + float3(33.3300018310546875)));
        float2 _964 = _959 + float2(19.409999847412109375);
        float2 _1429 = floor(_964);
        float2 _1431 = fract(_964);
        float2 _1421 = (_1431 * _1431) * (float2(3.0) - (_1431 * 2.0));
        float3 _1467 = fract(_1429.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1461 = _1467 + float3(dot(_1467, _1467.yzx + float3(33.3300018310546875)));
        float3 _1492 = fract((_1429 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1486 = _1492 + float3(dot(_1492, _1492.yzx + float3(33.3300018310546875)));
        float3 _1517 = fract((_1429 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1511 = _1517 + float3(dot(_1517, _1517.yzx + float3(33.3300018310546875)));
        float3 _1542 = fract((_1429 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1536 = _1542 + float3(dot(_1542, _1542.yzx + float3(33.3300018310546875)));
        float2 _968 = float2(mix(mix(fract((_1320.x + _1320.y) * _1320.z), fract((_1345.x + _1345.y) * _1345.z), _1280.x), mix(fract((_1370.x + _1370.y) * _1370.z), fract((_1395.x + _1395.y) * _1395.z), _1280.x), _1280.y), mix(mix(fract((_1461.x + _1461.y) * _1461.z), fract((_1486.x + _1486.y) * _1486.z), _1421.x), mix(fract((_1511.x + _1511.y) * _1511.z), fract((_1536.x + _1536.y) * _1536.z), _1421.x), _1421.y)) - float2(0.5);
        _849 += (_968 * _59.erode.z);
    }
    float _2224;
    if ((_59.flags.x & 4u) != 0u)
    {
        float2 _980 = (_849 * 2.0) - float2(1.0);
        float2 _862 = _980;
        float _1577 = length(_980);
        float _1579 = fwidth(_1577);
        float _1583 = fast::max(fast::max(_1579, _59.animation.z), 9.9999997473787516355514526367188e-06);
        float _1592 = 1.0 - smoothstep(_59.polar.y - _1583, _59.polar.y, _1577);
        float _2218;
        if (_59.polar.x > 0.0)
        {
            _2218 = _1592 * smoothstep(_59.polar.x, _59.polar.x + _1583, _1577);
        }
        else
        {
            _2218 = _1592;
        }
        float _2219;
        if (_59.polar.w < 6.28317546844482421875)
        {
            float _1626 = fract((((_1577 > 9.9999999747524270787835121154785e-07) ? precise::atan2(_862.y, _862.x) : 0.0) - _59.polar.z) * 0.15915493667125701904296875) * 6.283185482025146484375;
            float _1635 = fast::max(9.9999997473787516355514526367188e-06, fast::min(0.5 * _59.polar.w, _1583 / fast::max(_1577, 0.001000000047497451305389404296875)));
            _2219 = _2218 * (smoothstep(0.0, _1635, _1626) * (1.0 - smoothstep(_59.polar.w - _1635, _59.polar.w, _1626)));
        }
        else
        {
            _2219 = _2218;
        }
        _2224 = _2223 * _2219;
    }
    else
    {
        _2224 = _2223;
    }
    float _2234;
    if ((_59.flags.x & 16u) != 0u)
    {
        float _988 = _849.x;
        float _991 = _849.x;
        _849.x = fast::clamp(_849.x, 0.0, 1.0);
        _2234 = _2224 * (smoothstep(0.0, 0.07999999821186065673828125, _988) * (1.0 - smoothstep(0.920000016689300537109375, 1.0, _991)));
    }
    else
    {
        _2234 = _2224;
    }
    float4 _865;
    if ((_59.flags.x & 128u) != 0u)
    {
        uint2 _1702 = clamp(_59.flags.yz, uint2(1u), uint2(4096u));
        uint2 _1667 = _1702;
        uint _1708 = (_1667.x * _1667.y) - 1u;
        float _1713 = fast::clamp(_59.look.w, 0.0, float(_1708));
        uint _1715 = uint(_1713);
        float _1717 = fract(_1713);
        uint2 _1672 = uint2(base_tex.get_width(), base_tex.get_height());
        float2 _1728 = float2(float(_1672.x), float(_1672.y));
        float2 _2225;
        if ((_59.flags.x & 256u) != 0u)
        {
            uint2 _1678 = uint2(motion_tex.get_width(), motion_tex.get_height());
            uint2 _1684 = _1702;
            float2 _1816 = fast::min(float2(0.5), (float2(_1702) * 0.5) / float2(float(_1678.x), float(_1678.y)));
            _2225 = ((((motion_tex.sample(motion_samp, ((float2(float(_1715 % _1684.x), float(_1715 / _1684.x)) + fast::clamp(_849, _1816, float2(1.0) - _1816)) / float2(_1702)), level(0.0)).xy * 2.0) - float2(1.0)) * _59.animation.w) * float2(_1702)) / _1728;
        }
        else
        {
            _2225 = float2(0.0);
        }
        uint2 _1690 = _1702;
        float2 _1848 = fast::min(float2(0.5), (float2(_1702) * 0.5) / _1728);
        uint _1783 = min((_1715 + 1u), _1708);
        uint2 _1695 = _1702;
        float2 _1880 = fast::min(float2(0.5), (float2(_1702) * 0.5) / _1728);
        _865 = mix(base_tex.sample(base_samp, ((float2(float(_1715 % _1690.x), float(_1715 / _1690.x)) + fast::clamp(_849 - (_2225 * _1717), _1848, float2(1.0) - _1848)) / float2(_1702)), level(0.0)), base_tex.sample(base_samp, ((float2(float(_1783 % _1695.x), float(_1783 / _1695.x)) + fast::clamp(_849 + (_2225 * (1.0 - _1717)), _1880, float2(1.0) - _1880)) / float2(_1702)), level(0.0)), float4(_1717));
    }
    else
    {
        _865 = base_tex.sample(base_samp, _849, level(0.0));
    }
    float _2226;
    if ((_59.flags.x & 512u) != 0u)
    {
        float2 _1024 = (_849 * _59.erode.w) + _59.animation.xy;
        float2 _1919 = floor(_1024);
        float2 _1921 = fract(_1024);
        float2 _1911 = (_1921 * _1921) * (float2(3.0) - (_1921 * 2.0));
        float3 _1957 = fract(_1919.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1951 = _1957 + float3(dot(_1957, _1957.yzx + float3(33.3300018310546875)));
        float3 _1982 = fract((_1919 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _1976 = _1982 + float3(dot(_1982, _1982.yzx + float3(33.3300018310546875)));
        float3 _2007 = fract((_1919 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2001 = _2007 + float3(dot(_2007, _2007.yzx + float3(33.3300018310546875)));
        float3 _2032 = fract((_1919 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2026 = _2032 + float3(dot(_2032, _2032.yzx + float3(33.3300018310546875)));
        float2 _1031 = (_1024 * 2.13000011444091796875) + float2(7.30000019073486328125);
        float2 _2060 = floor(_1031);
        float2 _2062 = fract(_1031);
        float2 _2052 = (_2062 * _2062) * (float2(3.0) - (_2062 * 2.0));
        float3 _2098 = fract(_2060.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2092 = _2098 + float3(dot(_2098, _2098.yzx + float3(33.3300018310546875)));
        float3 _2123 = fract((_2060 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2117 = _2123 + float3(dot(_2123, _2123.yzx + float3(33.3300018310546875)));
        float3 _2148 = fract((_2060 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2142 = _2148 + float3(dot(_2148, _2148.yzx + float3(33.3300018310546875)));
        float3 _2173 = fract((_2060 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2167 = _2173 + float3(dot(_2173, _2173.yzx + float3(33.3300018310546875)));
        float _1036 = _865.w * ((mix(mix(fract((_1951.x + _1951.y) * _1951.z), fract((_1976.x + _1976.y) * _1976.z), _1911.x), mix(fract((_2001.x + _2001.y) * _2001.z), fract((_2026.x + _2026.y) * _2026.z), _1911.x), _1911.y) * 0.699999988079071044921875) + (mix(mix(fract((_2092.x + _2092.y) * _2092.z), fract((_2117.x + _2117.y) * _2117.z), _2052.x), mix(fract((_2142.x + _2142.y) * _2142.z), fract((_2167.x + _2167.y) * _2167.z), _2052.x), _2052.y) * 0.300000011920928955078125));
        _2226 = _1036;
    }
    else
    {
        _2226 = _865.w;
    }
    float _2227;
    if ((_59.flags.x & 64u) != 0u)
    {
        float _1045 = fast::max(2.0, floor(_59.burn.w)) - 1.0;
        _2227 = rint(_2226 * _1045) / _1045;
    }
    else
    {
        _2227 = _2226;
    }
    float3 _1057 = in.color.xyz * _865.xyz;
    float3 _2237;
    if ((_59.flags.x & 2u) != 0u)
    {
        _2237 = _1057 * gradient_lut.sample(gradient_samp, float2(fast::clamp(_2227, 0.0, 1.0), 0.5), level(0.0)).xyz;
    }
    else
    {
        _2237 = _1057;
    }
    float3 _2238;
    float _2239;
    if ((_59.flags.x & 1u) != 0u)
    {
        float _1075 = fast::max(_59.erode.y, 9.9999997473787516355514526367188e-06);
        _2239 = _2234 * (smoothstep(_59.erode.x, _59.erode.x + _1075, _2226) * _865.w);
        _2238 = _2237 + (_59.burn.xyz * (1.0 - smoothstep(_59.erode.x + _1075, _59.erode.x + (2.0 * _1075), _2226)));
    }
    else
    {
        _2239 = _2234 * _2227;
        _2238 = _2237;
    }
    out._entryPointOutput = float4((_2238 * _59.look.x) * _2239, _2239 * (1.0 - fast::clamp(_59.look.y, 0.0, 1.0)));
    return out;
}
