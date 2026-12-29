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
    float3 world_normal [[user(locn2)]];
    float3 world_pos [[user(locn3)]];
    float3 view_dir [[user(locn4)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant VfxFragUniform& _117 [[buffer(0)]], texture2d<float> scene_depth [[texture(0)]], texture2d<float> base_tex [[texture(1)]], texture2d<float> gradient_lut [[texture(2)]], texture2d<float> motion_tex [[texture(3)]], texture2d<float> refract_tex [[texture(4)]], sampler depth_samp [[sampler(0)]], sampler base_samp [[sampler(1)]], sampler gradient_samp [[sampler(2)]], sampler motion_samp [[sampler(3)]], sampler refract_samp [[sampler(4)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float2 _1295 = (in.raw * _117.uv_transform.xy) + _117.uv_transform.zw;
    float2 _1385 = (in.raw * 2.0) - float2(1.0);
    float2 _1296 = _1385;
    float _1391 = fast::clamp(in.color.w * _117.look.z, 0.0, 1.0);
    float _3410;
    if (_117.mask_opts.y > 0.0)
    {
        _3410 = _1391 * powr(fast::clamp(1.0 - in.raw.y, 0.0, 1.0), _117.mask_opts.y);
    }
    else
    {
        _3410 = _1391;
    }
    float _3417;
    if (_117.mask_opts.w > 0.0)
    {
        _3417 = _3410 * smoothstep(0.0, _117.mask_opts.w, in.raw.y);
    }
    else
    {
        _3417 = _3410;
    }
    float _3418;
    if ((_117.flags.x & 8192u) == 0u)
    {
        float _3413;
        do
        {
            float4 _1923 = scene_depth.sample(depth_samp, (gl_FragCoord.xy * _117.screen_fade.xy), level(0.0));
            float _1924 = _1923.x;
            float3 _1933 = float3(_117.projection.x, _117.projection.y, float(_117.projection.z == 0.0));
            float3 _1899 = _1933;
            float3 _1905 = _1933;
            float _3411;
            do
            {
                if (_1905.z > 0.5)
                {
                    _3411 = (_1905.y - _1924) / _1905.x;
                    break;
                }
                float _2022 = _1924 + _1905.x;
                _3411 = _1905.y / ((_2022 == 0.0) ? 1.0 : _2022);
                break;
            } while(false);
            float3 _1907 = _1933;
            float _3412;
            do
            {
                if (_1907.z > 0.5)
                {
                    _3412 = (_1907.y - gl_FragCoord.z) / _1907.x;
                    break;
                }
                float _2053 = gl_FragCoord.z + _1907.x;
                _3412 = _1907.y / ((_2053 == 0.0) ? 1.0 : _2053);
                break;
            } while(false);
            float _1958 = (((_1899.z > 0.5) || (_1899.x < 0.0)) ? (_1924 == 1.0) : (_1924 == 0.0)) ? fast::max(_117.screen_fade.z, 1.0) : ((_3411 - _3412) + _117.mask_opts.z);
            if (((_117.flags.x & 32u) == 0u) || (_117.screen_fade.z <= 0.0))
            {
                _3413 = step(0.0, _1958);
                break;
            }
            float _1973 = fast::clamp(_1958 / _117.screen_fade.z, 0.0, 1.0);
            float _1984 = 0.5 * powr(fast::clamp(2.0 * fast::min(_1973, 1.0 - _1973), 0.0, 1.0), fast::max(_117.screen_fade.w, 1.0));
            _3413 = (_1973 < 0.5) ? _1984 : (1.0 - _1984);
            break;
        } while(false);
        _3418 = _3417 * _3413;
    }
    else
    {
        _3418 = _3417;
    }
    float _3419;
    if ((_117.flags.x & 1024u) != 0u)
    {
        _3419 = _3418 * (1.0 - smoothstep(0.0, 1.0, abs(_1296.x)));
    }
    else
    {
        _3419 = _3418;
    }
    float _3420;
    if ((_117.flags.x & 2048u) != 0u)
    {
        _3420 = _3419 * (exp((-4.0) * dot(_1385, _1385)) * (1.0 - smoothstep(0.800000011920928955078125, 1.0, length(_1385))));
    }
    else
    {
        _3420 = _3419;
    }
    float _3426;
    if ((_117.flags.x & 4096u) != 0u)
    {
        _3426 = _3420 * (1.0 - smoothstep(0.0, 1.0, abs(_1296.x) + abs(_1296.y)));
    }
    else
    {
        _3426 = _3420;
    }
    if ((_117.flags.x & 8u) != 0u)
    {
        float2 _1474 = (_1295 * _117.erode.w) + _117.animation.xy;
        float2 _2107 = floor(_1474);
        float2 _2109 = fract(_1474);
        float2 _2099 = (_2109 * _2109) * (float2(3.0) - (_2109 * 2.0));
        float3 _2145 = fract(_2107.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2139 = _2145 + float3(dot(_2145, _2145.yzx + float3(33.3300018310546875)));
        float3 _2170 = fract((_2107 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2164 = _2170 + float3(dot(_2170, _2170.yzx + float3(33.3300018310546875)));
        float3 _2195 = fract((_2107 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2189 = _2195 + float3(dot(_2195, _2195.yzx + float3(33.3300018310546875)));
        float3 _2220 = fract((_2107 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2214 = _2220 + float3(dot(_2220, _2220.yzx + float3(33.3300018310546875)));
        float2 _1479 = _1474 + float2(19.409999847412109375);
        float2 _2248 = floor(_1479);
        float2 _2250 = fract(_1479);
        float2 _2240 = (_2250 * _2250) * (float2(3.0) - (_2250 * 2.0));
        float3 _2286 = fract(_2248.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2280 = _2286 + float3(dot(_2286, _2286.yzx + float3(33.3300018310546875)));
        float3 _2311 = fract((_2248 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2305 = _2311 + float3(dot(_2311, _2311.yzx + float3(33.3300018310546875)));
        float3 _2336 = fract((_2248 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2330 = _2336 + float3(dot(_2336, _2336.yzx + float3(33.3300018310546875)));
        float3 _2361 = fract((_2248 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2355 = _2361 + float3(dot(_2361, _2361.yzx + float3(33.3300018310546875)));
        float2 _1483 = float2(mix(mix(fract((_2139.x + _2139.y) * _2139.z), fract((_2164.x + _2164.y) * _2164.z), _2099.x), mix(fract((_2189.x + _2189.y) * _2189.z), fract((_2214.x + _2214.y) * _2214.z), _2099.x), _2099.y), mix(mix(fract((_2280.x + _2280.y) * _2280.z), fract((_2305.x + _2305.y) * _2305.z), _2240.x), mix(fract((_2330.x + _2330.y) * _2330.z), fract((_2355.x + _2355.y) * _2355.z), _2240.x), _2240.y)) - float2(0.5);
        _1295 += (_1483 * _117.erode.z);
    }
    float _3427;
    if ((_117.flags.x & 4u) != 0u)
    {
        float2 _1495 = (_1295 * 2.0) - float2(1.0);
        float2 _1308 = _1495;
        float _2396 = length(_1495);
        float _2398 = fwidth(_2396);
        float _2402 = fast::max(fast::max(_2398, _117.animation.z), 9.9999997473787516355514526367188e-06);
        float _2411 = 1.0 - smoothstep(_117.polar.y - _2402, _117.polar.y, _2396);
        float _3421;
        if (_117.polar.x > 0.0)
        {
            _3421 = _2411 * smoothstep(_117.polar.x, _117.polar.x + _2402, _2396);
        }
        else
        {
            _3421 = _2411;
        }
        float _3422;
        if (_117.polar.w < 6.28317546844482421875)
        {
            float _2445 = fract((((_2396 > 9.9999999747524270787835121154785e-07) ? precise::atan2(_1308.y, _1308.x) : 0.0) - _117.polar.z) * 0.15915493667125701904296875) * 6.283185482025146484375;
            float _2454 = fast::max(9.9999997473787516355514526367188e-06, fast::min(0.5 * _117.polar.w, _2402 / fast::max(_2396, 0.001000000047497451305389404296875)));
            _3422 = _3421 * (smoothstep(0.0, _2454, _2445) * (1.0 - smoothstep(_117.polar.w - _2454, _117.polar.w, _2445)));
        }
        else
        {
            _3422 = _3421;
        }
        _3427 = _3426 * _3422;
    }
    else
    {
        _3427 = _3426;
    }
    float _3435;
    if ((_117.flags.x & 16u) != 0u)
    {
        float _1503 = _1295.x;
        float _1506 = _1295.x;
        _1295.x = fast::clamp(_1295.x, 0.0, 1.0);
        _3435 = _3427 * (smoothstep(0.0, 0.07999999821186065673828125, _1503) * (1.0 - smoothstep(0.920000016689300537109375, 1.0, _1506)));
    }
    else
    {
        _3435 = _3427;
    }
    float4 _1311;
    if ((_117.flags.x & 128u) != 0u)
    {
        uint2 _2522 = clamp(_117.flags.yz & uint2(65535u), uint2(1u), uint2(4096u));
        uint2 _2486 = _2522;
        uint _2528 = (_2486.x * _2486.y) - 1u;
        float _2533 = fast::clamp(_117.look.w, 0.0, float(_2528));
        uint _2535 = uint(_2533);
        float _2537 = fract(_2533);
        uint2 _2491 = uint2(base_tex.get_width(), base_tex.get_height());
        float2 _2548 = float2(float(_2491.x), float(_2491.y));
        float2 _3428;
        if ((_117.flags.x & 256u) != 0u)
        {
            uint2 _2497 = uint2(motion_tex.get_width(), motion_tex.get_height());
            uint2 _2503 = _2522;
            float2 _2636 = fast::min(float2(0.5), (float2(_2522) * 0.5) / float2(float(_2497.x), float(_2497.y)));
            _3428 = ((((motion_tex.sample(motion_samp, ((float2(float(_2535 % _2503.x), float(_2535 / _2503.x)) + fast::clamp(_1295, _2636, float2(1.0) - _2636)) / float2(_2522)), level(0.0)).xy * 2.0) - float2(1.0)) * _117.animation.w) * float2(_2522)) / _2548;
        }
        else
        {
            _3428 = float2(0.0);
        }
        uint2 _2509 = _2522;
        float2 _2668 = fast::min(float2(0.5), (float2(_2522) * 0.5) / _2548);
        uint _2603 = min((_2535 + 1u), _2528);
        uint2 _2514 = _2522;
        float2 _2700 = fast::min(float2(0.5), (float2(_2522) * 0.5) / _2548);
        _1311 = mix(base_tex.sample(base_samp, ((float2(float(_2535 % _2509.x), float(_2535 / _2509.x)) + fast::clamp(_1295 - (_3428 * _2537), _2668, float2(1.0) - _2668)) / float2(_2522)), level(0.0)), base_tex.sample(base_samp, ((float2(float(_2603 % _2514.x), float(_2603 / _2514.x)) + fast::clamp(_1295 + (_3428 * (1.0 - _2537)), _2700, float2(1.0) - _2700)) / float2(_2522)), level(0.0)), float4(_2537));
    }
    else
    {
        _1311 = base_tex.sample(base_samp, _1295, level(0.0));
    }
    float _3429;
    if ((_117.flags.x & 512u) != 0u)
    {
        float2 _1537 = (_1295 * _117.erode.w) + _117.animation.xy;
        float2 _2739 = floor(_1537);
        float2 _2741 = fract(_1537);
        float2 _2731 = (_2741 * _2741) * (float2(3.0) - (_2741 * 2.0));
        float3 _2777 = fract(_2739.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2771 = _2777 + float3(dot(_2777, _2777.yzx + float3(33.3300018310546875)));
        float3 _2802 = fract((_2739 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2796 = _2802 + float3(dot(_2802, _2802.yzx + float3(33.3300018310546875)));
        float3 _2827 = fract((_2739 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2821 = _2827 + float3(dot(_2827, _2827.yzx + float3(33.3300018310546875)));
        float3 _2852 = fract((_2739 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2846 = _2852 + float3(dot(_2852, _2852.yzx + float3(33.3300018310546875)));
        float2 _1544 = (_1537 * 2.13000011444091796875) + float2(7.30000019073486328125);
        float2 _2880 = floor(_1544);
        float2 _2882 = fract(_1544);
        float2 _2872 = (_2882 * _2882) * (float2(3.0) - (_2882 * 2.0));
        float3 _2918 = fract(_2880.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2912 = _2918 + float3(dot(_2918, _2918.yzx + float3(33.3300018310546875)));
        float3 _2943 = fract((_2880 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2937 = _2943 + float3(dot(_2943, _2943.yzx + float3(33.3300018310546875)));
        float3 _2968 = fract((_2880 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2962 = _2968 + float3(dot(_2968, _2968.yzx + float3(33.3300018310546875)));
        float3 _2993 = fract((_2880 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _2987 = _2993 + float3(dot(_2993, _2993.yzx + float3(33.3300018310546875)));
        _3429 = (mix(mix(fract((_2771.x + _2771.y) * _2771.z), fract((_2796.x + _2796.y) * _2796.z), _2731.x), mix(fract((_2821.x + _2821.y) * _2821.z), fract((_2846.x + _2846.y) * _2846.z), _2731.x), _2731.y) * 0.699999988079071044921875) + (mix(mix(fract((_2912.x + _2912.y) * _2912.z), fract((_2937.x + _2937.y) * _2937.z), _2872.x), mix(fract((_2962.x + _2962.y) * _2962.z), fract((_2987.x + _2987.y) * _2987.z), _2872.x), _2872.y) * 0.300000011920928955078125);
    }
    else
    {
        _3429 = 1.0;
    }
    bool _3018 = (_117.flags.x & 16384u) != 0u;
    float _1563 = (_3018 ? fast::max(_1311.x, fast::max(_1311.y, _1311.z)) : _1311.w) * _3429;
    float _3430;
    if ((_117.flags.x & 64u) != 0u)
    {
        float _1570 = fast::max(2.0, floor(_117.burn.w)) - 1.0;
        _3430 = rint(_1563 * _1570) / _1570;
    }
    else
    {
        _3430 = _1563;
    }
    float3 _1323 = in.color.xyz * _1311.xyz;
    bool _1589 = (_117.mask_opts.x > 0.0) && (_3018 || ((_117.flags.x & 2u) != 0u));
    float _3439;
    if (_3018 || ((_117.flags.x & 2u) != 0u))
    {
        float4 _1600 = gradient_lut.sample(gradient_samp, float2(fast::clamp(_3430, 0.0, 1.0), 0.5), level(0.0));
        float4 _1327 = _1600;
        float _3440;
        if (_1589)
        {
            _1323 = (in.color.xyz * (_1600.xyz * _1600.xyz)) * _117.mask_opts.x;
            _3440 = _3435 * (_3018 ? (_1311.w * _1327.w) : _1327.w);
        }
        else
        {
            float _3441;
            if (_3018)
            {
                _1323 = in.color.xyz * _1600.xyz;
                _3441 = _3435 * (_1311.w * _1327.w);
            }
            else
            {
                _1323 *= _1600.xyz;
                _3441 = _3435;
            }
            _3440 = _3441;
        }
        _3439 = _3440;
    }
    else
    {
        _3439 = _3435;
    }
    float _3442;
    if ((_117.flags.x & 1u) != 0u)
    {
        float _1652 = fast::max(_117.erode.y, 9.9999997473787516355514526367188e-06);
        _1323 += (_117.burn.xyz * (1.0 - smoothstep(_117.erode.x + _1652, _117.erode.x + (2.0 * _1652), _3430)));
        _3442 = _3439 * smoothstep(_117.erode.x, _117.erode.x + _1652, _3430);
    }
    else
    {
        float _3443;
        if ((!_3018) && (!_1589))
        {
            _3443 = _3439 * _3430;
        }
        else
        {
            _3443 = _3439;
        }
        _3442 = _3443;
    }
    _1323 *= _117.look.x;
    float _3449;
    if ((_117.flags.x & 32768u) != 0u)
    {
        uint2 _1335 = uint2(refract_tex.get_width(), refract_tex.get_height());
        float2 _1715 = float2(0.5) / fast::max(float2(float(_1335.x), float(_1335.y)), float2(1.0));
        float2 _1729 = (_1295 * _117.erode.w) + _117.animation.xy;
        float2 _3063 = floor(_1729);
        float2 _3065 = fract(_1729);
        float2 _3055 = (_3065 * _3065) * (float2(3.0) - (_3065 * 2.0));
        float3 _3101 = fract(_3063.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _3095 = _3101 + float3(dot(_3101, _3101.yzx + float3(33.3300018310546875)));
        float3 _3126 = fract((_3063 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _3120 = _3126 + float3(dot(_3126, _3126.yzx + float3(33.3300018310546875)));
        float3 _3151 = fract((_3063 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _3145 = _3151 + float3(dot(_3151, _3151.yzx + float3(33.3300018310546875)));
        float3 _3176 = fract((_3063 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _3170 = _3176 + float3(dot(_3176, _3176.yzx + float3(33.3300018310546875)));
        float2 _1734 = _1729 + float2(19.409999847412109375);
        float2 _3204 = floor(_1734);
        float2 _3206 = fract(_1734);
        float2 _3196 = (_3206 * _3206) * (float2(3.0) - (_3206 * 2.0));
        float3 _3242 = fract(_3204.xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _3236 = _3242 + float3(dot(_3242, _3242.yzx + float3(33.3300018310546875)));
        float3 _3267 = fract((_3204 + float2(1.0, 0.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _3261 = _3267 + float3(dot(_3267, _3267.yzx + float3(33.3300018310546875)));
        float3 _3292 = fract((_3204 + float2(0.0, 1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _3286 = _3292 + float3(dot(_3292, _3292.yzx + float3(33.3300018310546875)));
        float3 _3317 = fract((_3204 + float2(1.0)).xyx * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
        float3 _3311 = _3317 + float3(dot(_3317, _3317.yzx + float3(33.3300018310546875)));
        float2 _1738 = float2(mix(mix(fract((_3095.x + _3095.y) * _3095.z), fract((_3120.x + _3120.y) * _3120.z), _3055.x), mix(fract((_3145.x + _3145.y) * _3145.z), fract((_3170.x + _3170.y) * _3170.z), _3055.x), _3055.y), mix(mix(fract((_3236.x + _3236.y) * _3236.z), fract((_3261.x + _3261.y) * _3261.z), _3196.x), mix(fract((_3286.x + _3286.y) * _3286.z), fract((_3311.x + _3311.y) * _3311.z), _3196.x), _3196.y)) - float2(0.5);
        float3 _1759 = refract_tex.sample(refract_samp, fast::clamp((gl_FragCoord.xy * _117.screen_fade.xy) + (((_1738 * 2.0) * _117.erode.z) * _3442), _1715, float2(1.0) - _1715), level(0.0)).xyz;
        float3 _1766 = mix(float3(1.0), in.color.xyz, float3(fast::clamp(_117.look.z, 0.0, 1.0)));
        _1323 = select(_1759 * _1766, mix(_1759 * _1766, _1323, float3(0.3499999940395355224609375)), bool3((_117.flags.x & 65536u) != 0u));
        _3449 = 0.0;
    }
    else
    {
        _3449 = fast::clamp(_117.look.y, 0.0, 1.0);
    }
    float _3445;
    if ((_117.flags.x & 65536u) != 0u)
    {
        float _1791 = float(_117.flags.z >> uint(16)) * 0.00999999977648258209228515625;
        float _3355 = dot(in.view_dir, in.view_dir);
        float3 _3364 = select(float3(0.0, 0.0, 1.0), in.view_dir * rsqrt(_3355), bool3(_3355 > 9.9999999600419720025001879548654e-13));
        float3 _1798 = cross(dfdx(in.world_pos), dfdy(in.world_pos));
        float _3370 = dot(_1798, _1798);
        float _3385 = dot(in.world_normal, in.world_normal);
        float3 _3394 = select(select(_3364, _1798 * rsqrt(_3370), bool3(_3370 > 9.9999999600419720025001879548654e-13)), in.world_normal * rsqrt(_3385), bool3(_3385 > 9.9999999600419720025001879548654e-13));
        float _1816 = smoothstep(0.319999992847442626953125, 0.7200000286102294921875, powr(fast::clamp(1.0 - abs(dot(_3394, _3364)), 0.0, 1.0), float(_117.flags.y >> uint(16)) * 0.0625)) * _1791;
        float3 _1835 = float3(0.4214353263378143310546875, 0.8228023052215576171875, 0.3812986314296722412109375) + _3364;
        float _3400 = dot(_1835, _1835);
        _1323 = mix(_1323, _1323 * float3(0.0599999986588954925537109375, 0.1599999964237213134765625, 0.3400000035762786865234375), float3(fast::clamp(_1816 * 0.87999999523162841796875, 0.0, 1.0))) + ((float3(0.85000002384185791015625, 0.959999978542327880859375, 1.0) * ((smoothstep(0.839999973773956298828125, 0.939999997615814208984375, abs(dot(_3394, select(float3(0.0), _1835 * rsqrt(_3400), bool3(_3400 > 9.9999999600419720025001879548654e-13))))) * _1791) * 0.949999988079071044921875)) * (1.0 - (_1816 * 0.5)));
        _3445 = fast::clamp(_3442 + ((_1816 * 0.449999988079071044921875) * _3442), 0.0, 1.0);
    }
    else
    {
        _3445 = _3442;
    }
    float _3446;
    if (_117.flags.w != 0u)
    {
        float _1860 = as_type<float>(_117.flags.w);
        _1323 *= (_1860 / fast::max(_1860, fast::max(_1323.x, fast::max(_1323.y, _1323.z))));
        _3446 = fast::clamp(_3445, 0.0, 1.0);
    }
    else
    {
        _3446 = _3445;
    }
    out._entryPointOutput = float4(_1323 * _3446, _3446 * (1.0 - _3449));
    return out;
}
