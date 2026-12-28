#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SkyFragUniform
{
    float4x4 inv_view_proj;
    float4 camera_pos;
    float4 sun_dir_and_intensity;
    float4 sun_color_and_disc;
    float4 zenith_color;
    float4 horizon_color;
    float4 ground_color;
    uint4 flags;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SkyFragUniform& _229 [[buffer(0)]], texture2d<float> sky_view [[texture(0)]], sampler sky_sampler [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _1787;
    do
    {
        float3 _1098 = fast::normalize((_229.inv_view_proj * select(float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0), float4(0.0, 0.0, 1.0, 0.0), bool4(_229.flags.z != 0u))).xyz);
        float3 _695 = _1098;
        if ((_229.flags.x & 1u) == 0u)
        {
            _1787 = float4(_229.horizon_color.xyz, 1.0);
            break;
        }
        float2 _764 = _1098.xz;
        bool _795 = (_229.flags.y & 1u) != 0u;
        if ((!_795) && (_229.sun_dir_and_intensity.w <= 0.0))
        {
            _1787 = float4(mix(mix(_229.horizon_color.xyz, _229.zenith_color.xyz, float3(sqrt(fast::clamp(_695.y, 0.0, 1.0)))), _229.ground_color.xyz, float3(sqrt(fast::clamp(-_695.y, 0.0, 1.0)))), 1.0);
            break;
        }
        float _870 = cos(_229.sun_color_and_disc.w);
        float3 _886 = mix(select(float3(0.0), sky_view.sample(sky_sampler, float2(acos(fast::clamp(dot(_764, _229.sun_dir_and_intensity.xz) * rsqrt(fast::max(1.0000000133514319600180897396058e-10, dot(_764, _764) * dot(_229.sun_dir_and_intensity.xz, _229.sun_dir_and_intensity.xz))), -1.0, 1.0)) * 0.3183098733425140380859375, sqrt(asin(fast::clamp(_695.y, 0.0, 1.0)) * 0.636619746685028076171875)), level(0.0)).xyz * _229.sun_color_and_disc.xyz, bool3(_229.sun_dir_and_intensity.w > 0.0)), _229.ground_color.xyz * _229.ground_color.w, float3(smoothstep(0.0, 0.119999997317790985107421875, -_695.y))) + ((_229.sun_color_and_disc.xyz * _229.sun_dir_and_intensity.w) * smoothstep(_870 - 3.9999998989515006542205810546875e-05, _870 + 3.9999998989515006542205810546875e-05, dot(_1098, _229.sun_dir_and_intensity.xyz)));
        float3 _1785;
        if (_795)
        {
            float _891 = smoothstep(-0.14000000059604644775390625, 0.0599999986588954925537109375, _229.sun_dir_and_intensity.y);
            float3 _1108 = fract(floor(_1098 * 260.0) * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _720 = _1108 + float3(dot(_1108, _1108.yxz + float3(33.3300018310546875)));
            _1785 = mix(mix(mix(_229.horizon_color.xyz, _229.zenith_color.xyz, float3(sqrt(fast::clamp(_695.y, 0.0, 1.0)))), _229.ground_color.xyz * _229.ground_color.w, float3(smoothstep(0.0, 0.119999997317790985107421875, -_695.y))) + (float3(0.75, 0.839999973773956298828125, 1.0) * (((smoothstep(0.999350011348724365234375, 0.99954998493194580078125, dot(_1098, fast::normalize(float3(0.0, 0.0199999995529651641845703125, 0.0) - _229.sun_dir_and_intensity.xyz))) * smoothstep(0.0, 0.07999999821186065673828125, _695.y)) * 1.60000002384185791015625) + ((powr(fract((_720.x + _720.y) * _720.z), 42.0) * smoothstep(0.0199999995529651641845703125, 0.25, _695.y)) * 2.400000095367431640625))), _886, float3(_891)) + (((_229.horizon_color.xyz * ((1.0 - abs((_891 * 2.0) - 1.0)) * exp(abs(_695.y) * (-6.0)))) * 0.2800000011920928955078125) * (1.0 - _891));
        }
        else
        {
            _1785 = _886;
        }
        float3 _1786;
        if ((((_229.flags.y & 2u) != 0u) && (_229.zenith_color.w > 0.001000000047497451305389404296875)) && (_695.y > 0.00999999977648258209228515625))
        {
            float2 _1005 = ((_1098.xz / float2(fast::max(_695.y, 0.07999999821186065673828125))) * 0.2800000011920928955078125) + (float2(0.0280000008642673492431640625, 0.01400000043213367462158203125) * _229.horizon_color.w);
            float2 _728 = _1005;
            float2 _1172 = floor(_1005);
            float2 _1174 = fract(_1005);
            float2 _1160 = (_1174 * _1174) * (float2(3.0) - (_1174 * 2.0));
            float3 _1213 = fract(_1172.xyx * 0.103100001811981201171875);
            float3 _1207 = _1213 + float3(dot(_1213, _1213.yzx + float3(33.3300018310546875)));
            float3 _1238 = fract((_1172 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1232 = _1238 + float3(dot(_1238, _1238.yzx + float3(33.3300018310546875)));
            float3 _1263 = fract((_1172 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1257 = _1263 + float3(dot(_1263, _1263.yzx + float3(33.3300018310546875)));
            float3 _1288 = fract((_1172 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1282 = _1288 + float3(dot(_1288, _1288.yzx + float3(33.3300018310546875)));
            float2 _1151 = float2((_728.x * 1.60000002384185791015625) - (_728.y * 1.2000000476837158203125), (_728.x * 1.2000000476837158203125) + (_728.y * 1.60000002384185791015625)) + float2(11.30000019073486328125, 7.099999904632568359375);
            float2 _1321 = floor(_1151);
            float2 _1323 = fract(_1151);
            float2 _1309 = (_1323 * _1323) * (float2(3.0) - (_1323 * 2.0));
            float3 _1362 = fract(_1321.xyx * 0.103100001811981201171875);
            float3 _1356 = _1362 + float3(dot(_1362, _1362.yzx + float3(33.3300018310546875)));
            float3 _1387 = fract((_1321 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1381 = _1387 + float3(dot(_1387, _1387.yzx + float3(33.3300018310546875)));
            float3 _1412 = fract((_1321 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1406 = _1412 + float3(dot(_1412, _1412.yzx + float3(33.3300018310546875)));
            float3 _1437 = fract((_1321 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1431 = _1437 + float3(dot(_1437, _1437.yzx + float3(33.3300018310546875)));
            float _1156 = (0.62000000476837158203125 * mix(mix(fract((_1207.x + _1207.y) * _1207.z), fract((_1232.x + _1232.y) * _1232.z), _1160.x), mix(fract((_1257.x + _1257.y) * _1257.z), fract((_1282.x + _1282.y) * _1282.z), _1160.x), _1160.y)) + (0.37999999523162841796875 * mix(mix(fract((_1356.x + _1356.y) * _1356.z), fract((_1381.x + _1381.y) * _1381.z), _1309.x), mix(fract((_1406.x + _1406.y) * _1406.z), fract((_1431.x + _1431.y) * _1431.z), _1309.x), _1309.y));
            float2 _1016 = _1005 + (fast::normalize(_229.sun_dir_and_intensity.xz + float2(9.9999997473787516355514526367188e-05, 0.0)) * 0.0900000035762786865234375);
            float2 _731 = _1016;
            float2 _1501 = floor(_1016);
            float2 _1503 = fract(_1016);
            float2 _1489 = (_1503 * _1503) * (float2(3.0) - (_1503 * 2.0));
            float3 _1542 = fract(_1501.xyx * 0.103100001811981201171875);
            float3 _1536 = _1542 + float3(dot(_1542, _1542.yzx + float3(33.3300018310546875)));
            float3 _1567 = fract((_1501 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1561 = _1567 + float3(dot(_1567, _1567.yzx + float3(33.3300018310546875)));
            float3 _1592 = fract((_1501 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1586 = _1592 + float3(dot(_1592, _1592.yzx + float3(33.3300018310546875)));
            float3 _1617 = fract((_1501 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1611 = _1617 + float3(dot(_1617, _1617.yzx + float3(33.3300018310546875)));
            float2 _1480 = float2((_731.x * 1.60000002384185791015625) - (_731.y * 1.2000000476837158203125), (_731.x * 1.2000000476837158203125) + (_731.y * 1.60000002384185791015625)) + float2(11.30000019073486328125, 7.099999904632568359375);
            float2 _1650 = floor(_1480);
            float2 _1652 = fract(_1480);
            float2 _1638 = (_1652 * _1652) * (float2(3.0) - (_1652 * 2.0));
            float3 _1691 = fract(_1650.xyx * 0.103100001811981201171875);
            float3 _1685 = _1691 + float3(dot(_1691, _1691.yzx + float3(33.3300018310546875)));
            float3 _1716 = fract((_1650 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1710 = _1716 + float3(dot(_1716, _1716.yzx + float3(33.3300018310546875)));
            float3 _1741 = fract((_1650 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1735 = _1741 + float3(dot(_1741, _1741.yzx + float3(33.3300018310546875)));
            float3 _1766 = fract((_1650 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1760 = _1766 + float3(dot(_1766, _1766.yzx + float3(33.3300018310546875)));
            float _1019 = mix(0.7599999904632568359375, 0.300000011920928955078125, fast::clamp(_229.zenith_color.w, 0.0, 1.0));
            float _1030 = _1156 - ((0.62000000476837158203125 * mix(mix(fract((_1536.x + _1536.y) * _1536.z), fract((_1561.x + _1561.y) * _1561.z), _1489.x), mix(fract((_1586.x + _1586.y) * _1586.z), fract((_1611.x + _1611.y) * _1611.z), _1489.x), _1489.y)) + (0.37999999523162841796875 * mix(mix(fract((_1685.x + _1685.y) * _1685.z), fract((_1710.x + _1710.y) * _1710.z), _1638.x), mix(fract((_1735.x + _1735.y) * _1735.z), fract((_1760.x + _1760.y) * _1760.z), _1638.x), _1638.y)));
            float _1038 = fast::clamp((_229.sun_dir_and_intensity.y * 3.0) + 0.3499999940395355224609375, 0.0, 1.0);
            _1786 = mix(_1785, mix(mix(_229.horizon_color.xyz * 0.3499999940395355224609375, float3(0.319999992847442626953125, 0.37999999523162841796875, 0.4799999892711639404296875), float3(_1038)), mix(_229.horizon_color.xyz * 0.85000002384185791015625, _229.sun_color_and_disc.xyz * fast::max(_229.sun_dir_and_intensity.w * 0.550000011920928955078125, 0.85000002384185791015625), float3(_1038)), float3(fast::clamp(0.550000011920928955078125 + (_1030 * 2.7999999523162841796875), 0.0, 1.0))), float3((smoothstep(_1019, _1019 + 0.2800000011920928955078125, _1156) * smoothstep(0.0199999995529651641845703125, 0.180000007152557373046875, _695.y)) * 0.87999999523162841796875));
        }
        else
        {
            _1786 = _1785;
        }
        _1787 = float4(_1786, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _1787;
    return out;
}
