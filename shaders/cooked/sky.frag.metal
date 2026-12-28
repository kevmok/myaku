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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SkyFragUniform& _198 [[buffer(0)]], texture2d<float> sky_view [[texture(0)]], sampler sky_sampler [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _1751;
    do
    {
        float4 _725 = _198.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 1.0, 1.0);
        float4 _671 = _725;
        float3 _735 = fast::normalize(_725.xyz - (_198.camera_pos.xyz * _671.w));
        float3 _672 = _735;
        if ((_198.flags.x & 1u) == 0u)
        {
            _1751 = float4(_198.horizon_color.xyz, 1.0);
            break;
        }
        float2 _750 = _735.xz;
        bool _781 = (_198.flags.y & 1u) != 0u;
        if ((!_781) && (_198.sun_dir_and_intensity.w <= 0.0))
        {
            _1751 = float4(mix(mix(_198.horizon_color.xyz, _198.zenith_color.xyz, float3(sqrt(fast::clamp(_672.y, 0.0, 1.0)))), _198.ground_color.xyz, float3(sqrt(fast::clamp(-_672.y, 0.0, 1.0)))), 1.0);
            break;
        }
        float _856 = cos(_198.sun_color_and_disc.w);
        float3 _872 = mix(select(float3(0.0), sky_view.sample(sky_sampler, float2(acos(fast::clamp(dot(_750, _198.sun_dir_and_intensity.xz) * rsqrt(fast::max(1.0000000133514319600180897396058e-10, dot(_750, _750) * dot(_198.sun_dir_and_intensity.xz, _198.sun_dir_and_intensity.xz))), -1.0, 1.0)) * 0.3183098733425140380859375, sqrt(asin(fast::clamp(_672.y, 0.0, 1.0)) * 0.636619746685028076171875)), level(0.0)).xyz * _198.sun_color_and_disc.xyz, bool3(_198.sun_dir_and_intensity.w > 0.0)), _198.ground_color.xyz * _198.ground_color.w, float3(smoothstep(0.0, 0.119999997317790985107421875, -_672.y))) + ((_198.sun_color_and_disc.xyz * _198.sun_dir_and_intensity.w) * smoothstep(_856 - 3.9999998989515006542205810546875e-05, _856 + 3.9999998989515006542205810546875e-05, dot(_735, _198.sun_dir_and_intensity.xyz)));
        float3 _1749;
        if (_781)
        {
            float _877 = smoothstep(-0.14000000059604644775390625, 0.0599999986588954925537109375, _198.sun_dir_and_intensity.y);
            float3 _1072 = fract(floor(_735 * 260.0) * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _694 = _1072 + float3(dot(_1072, _1072.yxz + float3(33.3300018310546875)));
            _1749 = mix(mix(mix(_198.horizon_color.xyz, _198.zenith_color.xyz, float3(sqrt(fast::clamp(_672.y, 0.0, 1.0)))), _198.ground_color.xyz * _198.ground_color.w, float3(smoothstep(0.0, 0.119999997317790985107421875, -_672.y))) + (float3(0.75, 0.839999973773956298828125, 1.0) * (((smoothstep(0.999350011348724365234375, 0.99954998493194580078125, dot(_735, fast::normalize(float3(0.0, 0.0199999995529651641845703125, 0.0) - _198.sun_dir_and_intensity.xyz))) * smoothstep(0.0, 0.07999999821186065673828125, _672.y)) * 1.60000002384185791015625) + ((powr(fract((_694.x + _694.y) * _694.z), 42.0) * smoothstep(0.0199999995529651641845703125, 0.25, _672.y)) * 2.400000095367431640625))), _872, float3(_877)) + (((_198.horizon_color.xyz * ((1.0 - abs((_877 * 2.0) - 1.0)) * exp(abs(_672.y) * (-6.0)))) * 0.2800000011920928955078125) * (1.0 - _877));
        }
        else
        {
            _1749 = _872;
        }
        float3 _1750;
        if ((((_198.flags.y & 2u) != 0u) && (_198.zenith_color.w > 0.001000000047497451305389404296875)) && (_672.y > 0.00999999977648258209228515625))
        {
            float2 _991 = ((_735.xz / float2(fast::max(_672.y, 0.07999999821186065673828125))) * 0.2800000011920928955078125) + (float2(0.0280000008642673492431640625, 0.01400000043213367462158203125) * _198.horizon_color.w);
            float2 _702 = _991;
            float2 _1136 = floor(_991);
            float2 _1138 = fract(_991);
            float2 _1124 = (_1138 * _1138) * (float2(3.0) - (_1138 * 2.0));
            float3 _1177 = fract(_1136.xyx * 0.103100001811981201171875);
            float3 _1171 = _1177 + float3(dot(_1177, _1177.yzx + float3(33.3300018310546875)));
            float3 _1202 = fract((_1136 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1196 = _1202 + float3(dot(_1202, _1202.yzx + float3(33.3300018310546875)));
            float3 _1227 = fract((_1136 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1221 = _1227 + float3(dot(_1227, _1227.yzx + float3(33.3300018310546875)));
            float3 _1252 = fract((_1136 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1246 = _1252 + float3(dot(_1252, _1252.yzx + float3(33.3300018310546875)));
            float2 _1115 = float2((_702.x * 1.60000002384185791015625) - (_702.y * 1.2000000476837158203125), (_702.x * 1.2000000476837158203125) + (_702.y * 1.60000002384185791015625)) + float2(11.30000019073486328125, 7.099999904632568359375);
            float2 _1285 = floor(_1115);
            float2 _1287 = fract(_1115);
            float2 _1273 = (_1287 * _1287) * (float2(3.0) - (_1287 * 2.0));
            float3 _1326 = fract(_1285.xyx * 0.103100001811981201171875);
            float3 _1320 = _1326 + float3(dot(_1326, _1326.yzx + float3(33.3300018310546875)));
            float3 _1351 = fract((_1285 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1345 = _1351 + float3(dot(_1351, _1351.yzx + float3(33.3300018310546875)));
            float3 _1376 = fract((_1285 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1370 = _1376 + float3(dot(_1376, _1376.yzx + float3(33.3300018310546875)));
            float3 _1401 = fract((_1285 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1395 = _1401 + float3(dot(_1401, _1401.yzx + float3(33.3300018310546875)));
            float _1120 = (0.62000000476837158203125 * mix(mix(fract((_1171.x + _1171.y) * _1171.z), fract((_1196.x + _1196.y) * _1196.z), _1124.x), mix(fract((_1221.x + _1221.y) * _1221.z), fract((_1246.x + _1246.y) * _1246.z), _1124.x), _1124.y)) + (0.37999999523162841796875 * mix(mix(fract((_1320.x + _1320.y) * _1320.z), fract((_1345.x + _1345.y) * _1345.z), _1273.x), mix(fract((_1370.x + _1370.y) * _1370.z), fract((_1395.x + _1395.y) * _1395.z), _1273.x), _1273.y));
            float2 _1002 = _991 + (fast::normalize(_198.sun_dir_and_intensity.xz + float2(9.9999997473787516355514526367188e-05, 0.0)) * 0.0900000035762786865234375);
            float2 _705 = _1002;
            float2 _1465 = floor(_1002);
            float2 _1467 = fract(_1002);
            float2 _1453 = (_1467 * _1467) * (float2(3.0) - (_1467 * 2.0));
            float3 _1506 = fract(_1465.xyx * 0.103100001811981201171875);
            float3 _1500 = _1506 + float3(dot(_1506, _1506.yzx + float3(33.3300018310546875)));
            float3 _1531 = fract((_1465 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1525 = _1531 + float3(dot(_1531, _1531.yzx + float3(33.3300018310546875)));
            float3 _1556 = fract((_1465 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1550 = _1556 + float3(dot(_1556, _1556.yzx + float3(33.3300018310546875)));
            float3 _1581 = fract((_1465 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1575 = _1581 + float3(dot(_1581, _1581.yzx + float3(33.3300018310546875)));
            float2 _1444 = float2((_705.x * 1.60000002384185791015625) - (_705.y * 1.2000000476837158203125), (_705.x * 1.2000000476837158203125) + (_705.y * 1.60000002384185791015625)) + float2(11.30000019073486328125, 7.099999904632568359375);
            float2 _1614 = floor(_1444);
            float2 _1616 = fract(_1444);
            float2 _1602 = (_1616 * _1616) * (float2(3.0) - (_1616 * 2.0));
            float3 _1655 = fract(_1614.xyx * 0.103100001811981201171875);
            float3 _1649 = _1655 + float3(dot(_1655, _1655.yzx + float3(33.3300018310546875)));
            float3 _1680 = fract((_1614 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1674 = _1680 + float3(dot(_1680, _1680.yzx + float3(33.3300018310546875)));
            float3 _1705 = fract((_1614 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1699 = _1705 + float3(dot(_1705, _1705.yzx + float3(33.3300018310546875)));
            float3 _1730 = fract((_1614 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1724 = _1730 + float3(dot(_1730, _1730.yzx + float3(33.3300018310546875)));
            float _1005 = mix(0.7599999904632568359375, 0.300000011920928955078125, fast::clamp(_198.zenith_color.w, 0.0, 1.0));
            float _1016 = _1120 - ((0.62000000476837158203125 * mix(mix(fract((_1500.x + _1500.y) * _1500.z), fract((_1525.x + _1525.y) * _1525.z), _1453.x), mix(fract((_1550.x + _1550.y) * _1550.z), fract((_1575.x + _1575.y) * _1575.z), _1453.x), _1453.y)) + (0.37999999523162841796875 * mix(mix(fract((_1649.x + _1649.y) * _1649.z), fract((_1674.x + _1674.y) * _1674.z), _1602.x), mix(fract((_1699.x + _1699.y) * _1699.z), fract((_1724.x + _1724.y) * _1724.z), _1602.x), _1602.y)));
            float _1024 = fast::clamp((_198.sun_dir_and_intensity.y * 3.0) + 0.3499999940395355224609375, 0.0, 1.0);
            _1750 = mix(_1749, mix(mix(_198.horizon_color.xyz * 0.3499999940395355224609375, float3(0.319999992847442626953125, 0.37999999523162841796875, 0.4799999892711639404296875), float3(_1024)), mix(_198.horizon_color.xyz * 0.85000002384185791015625, _198.sun_color_and_disc.xyz * fast::max(_198.sun_dir_and_intensity.w * 0.550000011920928955078125, 0.85000002384185791015625), float3(_1024)), float3(fast::clamp(0.550000011920928955078125 + (_1016 * 2.7999999523162841796875), 0.0, 1.0))), float3((smoothstep(_1005, _1005 + 0.2800000011920928955078125, _1120) * smoothstep(0.0199999995529651641845703125, 0.180000007152557373046875, _672.y)) * 0.87999999523162841796875));
        }
        else
        {
            _1750 = _1749;
        }
        _1751 = float4(_1750, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _1751;
    return out;
}
