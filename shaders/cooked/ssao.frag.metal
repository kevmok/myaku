#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SsaoUniform
{
    float4x4 proj;
    float4x4 inv_proj;
    float4 screen_size_inv;
    float radius;
    float bias0;
    float strength;
    uint sample_count;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SsaoUniform& _49 [[buffer(0)]], texture2d<float> depth_tex [[texture(0)]], sampler depth_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _1073;
    do
    {
        float4 _593 = depth_tex.sample(depth_samp, in.uv, level(0.0));
        float _594 = _593.x;
        float4 _908 = _49.inv_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _594, 1.0);
        float4 _896 = _908;
        float3 _915 = _908.xyz / float3(fast::max(_896.w, 1.0000000116860974230803549289703e-07));
        float3 _545 = _915;
        float3 _599 = dfdx(_915);
        float3 _601 = dfdy(_915);
        float3 _602 = cross(_599, _601);
        if (((_594 >= 1.0) || (dot(_602, _602) < 9.9999996826552253889678874634872e-21)) || (_49.radius <= 0.0))
        {
            _1073 = float4(0.5, 0.5, 1.0, 1.0);
            break;
        }
        bool _618 = _49.proj[3u][3] > 0.0;
        float3 _620 = _545;
        float3 _624 = select(fast::normalize(-_620), float3(0.0, 0.0, 1.0), bool3(_618));
        float3 _626 = fast::normalize(_602);
        float3 _1064;
        if (dot(_626, _624) < 0.0)
        {
            _1064 = -_626;
        }
        else
        {
            _1064 = _626;
        }
        _545.z *= 0.999989986419677734375;
        float _650 = fract(52.98291778564453125 * fract(dot(floor((in.uv * _49.screen_size_inv.xy) * 0.5), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _653 = _49.radius * 1.4570000171661376953125;
        float _668 = (((_49.radius * 0.72850000858306884765625) * _49.screen_size_inv.y) * _49.proj[1u][1]) / (_618 ? 1.0 : fast::max(0.001000000047497451305389404296875, -_545.z));
        float _1061;
        float3 _1062;
        _1062 = float3(0.0);
        _1061 = 0.0;
        float _805;
        float3 _867;
        for (int _1060 = 0; _1060 < 3; _1062 = _867, _1061 = _805, _1060++)
        {
            float _678 = (float(_1060) + _650) * 1.0471975803375244140625;
            float3 _683 = float3(cos(_678), sin(_678), 0.0);
            float3 _691 = fast::normalize(_683 - (_624 * dot(_683, _624)));
            float3 _694 = cross(_691, _624);
            float3 _701 = _1064 - (_694 * dot(_694, _1064));
            float _703 = length(_701);
            float _710 = fast::clamp(dot(_701, _624) / fast::max(_703, 9.9999997473787516355514526367188e-06), 0.0, 1.0);
            float _717 = sign(dot(_691, _701)) * acos(_710);
            float2 _721 = cos(float2(_717) + float2(-1.57079637050628662109375, 1.57079637050628662109375));
            float2 _566 = _721;
            float2 _567 = _721;
            for (int _1065 = 0; _1065 < 4; _1065++)
            {
                float _731 = (float(_1065) + 0.5) * 0.25;
                float2 _746 = rint((_683.xy * float2(1.0, -1.0)) * fast::max(1.5, (_668 * _731) * _731)) * _49.screen_size_inv.zw;
                float2 _751 = in.uv - _746;
                float _1069;
                do
                {
                    if (any(_751 < float2(0.0)) || any(_751 > float2(1.0)))
                    {
                        _1069 = _566.x;
                        break;
                    }
                    float4 _980 = _49.inv_proj * float4((_751 * float2(2.0, -2.0)) + float2(-1.0, 1.0), depth_tex.sample(depth_samp, _751, level(0.0)).x, 1.0);
                    float4 _968 = _980;
                    float3 _947 = (_980.xyz / float3(fast::max(_968.w, 1.0000000116860974230803549289703e-07))) - _545;
                    float _950 = fast::max(9.9999999747524270787835121154785e-07, length(_947));
                    _1069 = mix(_566.x, dot(_624, _947) / _950, fast::clamp((_653 - _950) / (_49.radius * 0.896055042743682861328125), 0.0, 1.0));
                    break;
                } while(false);
                _567.x = fast::max(_567.x, _1069);
                float2 _764 = in.uv + _746;
                float _1070;
                do
                {
                    if (any(_764 < float2(0.0)) || any(_764 > float2(1.0)))
                    {
                        _1070 = _566.y;
                        break;
                    }
                    float4 _1052 = _49.inv_proj * float4((_764 * float2(2.0, -2.0)) + float2(-1.0, 1.0), depth_tex.sample(depth_samp, _764, level(0.0)).x, 1.0);
                    float4 _1040 = _1052;
                    float3 _1019 = (_1052.xyz / float3(fast::max(_1040.w, 1.0000000116860974230803549289703e-07))) - _545;
                    float _1022 = fast::max(9.9999999747524270787835121154785e-07, length(_1019));
                    _1070 = mix(_566.y, dot(_624, _1019) / _1022, fast::clamp((_653 - _1022) / (_49.radius * 0.896055042743682861328125), 0.0, 1.0));
                    break;
                } while(false);
                _567.y = fast::max(_567.y, _1070);
            }
            float2 _780 = float2(-1.0, 1.0) * acos(fast::clamp(_567, float2(-1.0), float2(1.0)));
            float2 _582 = ((float2(_710) + ((_780 * 2.0) * sin(_717))) - cos((_780 * 2.0) - float2(_717))) * 0.25;
            _805 = _1061 + (_703 * (_582.x + _582.y));
            float2 _583 = ((sin(_780 - float2(_717)) * 6.0) - sin((_780 * 3.0) - float2(_717))) - (sin(_780 + float2(_717)) * 3.0);
            float2 _584 = (-cos((_780 * 3.0) - float2(_717))) - (cos(_780 + float2(_717)) * 3.0);
            _867 = _1062 + ((((_691 * ((_583.x + _583.y) + (16.0 * sin(_717)))) + (_624 * ((_584.x + _584.y) + (8.0 * _710)))) * _703) * float3(0.083333335816860198974609375));
        }
        _1073 = float4(float3(0.5) + (select(fast::normalize(_1062), _1064, bool3(dot(_1062, _1062) < 9.9999999392252902907785028219223e-09)) * 0.5), fast::max(0.02999999932944774627685546875, powr(fast::clamp(_1061 * 0.3333333432674407958984375, 0.0, 1.0), 2.2000000476837158203125)));
        break;
    } while(false);
    out._entryPointOutput = _1073;
    return out;
}
