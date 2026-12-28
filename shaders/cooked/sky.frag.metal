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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SkyFragUniform& _259 [[buffer(0)]], texture2d<float> sky_view [[texture(0)]], sampler sky_sampler [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _1970;
    do
    {
        float3 _1235 = fast::normalize((_259.inv_view_proj * select(float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0), float4(0.0, 0.0, 1.0, 0.0), bool4((_259.flags.x & 64u) != 0u))).xyz);
        float3 _784 = _1235;
        if ((_259.flags.x & 1u) == 0u)
        {
            _1970 = float4(_259.horizon_color.xyz, 1.0);
            break;
        }
        float2 _860 = _1235.xz;
        bool _891 = (_259.flags.y & 1u) != 0u;
        float _901 = ((_259.flags.y & 2u) != 0u) ? fast::clamp(_259.zenith_color.w, 0.0, 1.0) : 0.0;
        if ((!_891) && (_259.sun_dir_and_intensity.w <= 0.0))
        {
            float3 _931 = mix(mix(_259.horizon_color.xyz, _259.zenith_color.xyz, float3(sqrt(fast::clamp(_784.y, 0.0, 1.0)))), _259.ground_color.xyz, float3(sqrt(fast::clamp(-_784.y, 0.0, 1.0))));
            float3 _1969;
            do
            {
                if (_259.camera_pos.w <= 0.0)
                {
                    _1969 = _931;
                    break;
                }
                _1969 = mix(_931, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_931, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_259.camera_pos.w));
                break;
            } while(false);
            _1970 = float4(_1969, 1.0);
            break;
        }
        float _975 = cos(_259.sun_color_and_disc.w);
        float3 _994 = mix(select(float3(0.0), sky_view.sample(sky_sampler, float2(acos(fast::clamp(dot(_860, _259.sun_dir_and_intensity.xz) * rsqrt(fast::max(1.0000000133514319600180897396058e-10, dot(_860, _860) * dot(_259.sun_dir_and_intensity.xz, _259.sun_dir_and_intensity.xz))), -1.0, 1.0)) * 0.3183098733425140380859375, sqrt(asin(fast::clamp(_784.y, 0.0, 1.0)) * 0.636619746685028076171875)), level(0.0)).xyz * _259.sun_color_and_disc.xyz, bool3(_259.sun_dir_and_intensity.w > 0.0)), _259.ground_color.xyz * _259.ground_color.w, float3(smoothstep(0.0, 0.119999997317790985107421875, -_784.y))) + (((_259.sun_color_and_disc.xyz * _259.sun_dir_and_intensity.w) * smoothstep(_975 - 3.9999998989515006542205810546875e-05, _975 + 3.9999998989515006542205810546875e-05, dot(_1235, _259.sun_dir_and_intensity.xyz))) * (1.0 - _259.camera_pos.w));
        float3 _1966;
        if (_891)
        {
            float _999 = smoothstep(-0.14000000059604644775390625, 0.0599999986588954925537109375, _259.sun_dir_and_intensity.y);
            float3 _1266 = fract(floor(_1235 * 260.0) * float3(0.103100001811981201171875, 0.10300000011920928955078125, 0.097300000488758087158203125));
            float3 _813 = _1266 + float3(dot(_1266, _1266.yxz + float3(33.3300018310546875)));
            _1966 = mix(mix(mix(_259.horizon_color.xyz, _259.zenith_color.xyz, float3(sqrt(fast::clamp(_784.y, 0.0, 1.0)))), _259.ground_color.xyz * _259.ground_color.w, float3(smoothstep(0.0, 0.119999997317790985107421875, -_784.y))) + ((float3(0.75, 0.839999973773956298828125, 1.0) * (((smoothstep(0.999350011348724365234375, 0.99954998493194580078125, dot(_1235, fast::normalize(float3(0.0, 0.0199999995529651641845703125, 0.0) - _259.sun_dir_and_intensity.xyz))) * smoothstep(0.0, 0.07999999821186065673828125, _784.y)) * 1.60000002384185791015625) + ((powr(fract((_813.x + _813.y) * _813.z), 42.0) * smoothstep(0.0199999995529651641845703125, 0.25, _784.y)) * 2.400000095367431640625))) * (1.0 - _259.camera_pos.w)), _994, float3(_999)) + (((_259.horizon_color.xyz * ((1.0 - abs((_999 * 2.0) - 1.0)) * exp(abs(_784.y) * (-6.0)))) * 0.2800000011920928955078125) * (1.0 - _999));
        }
        else
        {
            _1966 = _994;
        }
        float3 _1967;
        if (((_901 > 0.001000000047497451305389404296875) || (_259.camera_pos.w > 0.0)) && (_784.y > 0.00999999977648258209228515625))
        {
            float2 _1121 = ((_1235.xz / float2(fast::max(_784.y, 0.07999999821186065673828125))) * 0.2800000011920928955078125) + ((float2(0.0280000008642673492431640625, 0.01400000043213367462158203125) * _259.horizon_color.w) + as_type<float2>(_259.flags.zw));
            float2 _821 = _1121;
            float2 _1330 = floor(_1121);
            float2 _1332 = fract(_1121);
            float2 _1318 = (_1332 * _1332) * (float2(3.0) - (_1332 * 2.0));
            float3 _1371 = fract(_1330.xyx * 0.103100001811981201171875);
            float3 _1365 = _1371 + float3(dot(_1371, _1371.yzx + float3(33.3300018310546875)));
            float3 _1396 = fract((_1330 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1390 = _1396 + float3(dot(_1396, _1396.yzx + float3(33.3300018310546875)));
            float3 _1421 = fract((_1330 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1415 = _1421 + float3(dot(_1421, _1421.yzx + float3(33.3300018310546875)));
            float3 _1446 = fract((_1330 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1440 = _1446 + float3(dot(_1446, _1446.yzx + float3(33.3300018310546875)));
            float2 _1309 = float2((_821.x * 1.60000002384185791015625) - (_821.y * 1.2000000476837158203125), (_821.x * 1.2000000476837158203125) + (_821.y * 1.60000002384185791015625)) + float2(11.30000019073486328125, 7.099999904632568359375);
            float2 _1479 = floor(_1309);
            float2 _1481 = fract(_1309);
            float2 _1467 = (_1481 * _1481) * (float2(3.0) - (_1481 * 2.0));
            float3 _1520 = fract(_1479.xyx * 0.103100001811981201171875);
            float3 _1514 = _1520 + float3(dot(_1520, _1520.yzx + float3(33.3300018310546875)));
            float3 _1545 = fract((_1479 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1539 = _1545 + float3(dot(_1545, _1545.yzx + float3(33.3300018310546875)));
            float3 _1570 = fract((_1479 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1564 = _1570 + float3(dot(_1570, _1570.yzx + float3(33.3300018310546875)));
            float3 _1595 = fract((_1479 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1589 = _1595 + float3(dot(_1595, _1595.yzx + float3(33.3300018310546875)));
            float _1314 = (0.62000000476837158203125 * mix(mix(fract((_1365.x + _1365.y) * _1365.z), fract((_1390.x + _1390.y) * _1390.z), _1318.x), mix(fract((_1415.x + _1415.y) * _1415.z), fract((_1440.x + _1440.y) * _1440.z), _1318.x), _1318.y)) + (0.37999999523162841796875 * mix(mix(fract((_1514.x + _1514.y) * _1514.z), fract((_1539.x + _1539.y) * _1539.z), _1467.x), mix(fract((_1564.x + _1564.y) * _1564.z), fract((_1589.x + _1589.y) * _1589.z), _1467.x), _1467.y));
            float2 _1132 = _1121 + (fast::normalize(_259.sun_dir_and_intensity.xz + float2(9.9999997473787516355514526367188e-05, 0.0)) * 0.0900000035762786865234375);
            float2 _824 = _1132;
            float2 _1659 = floor(_1132);
            float2 _1661 = fract(_1132);
            float2 _1647 = (_1661 * _1661) * (float2(3.0) - (_1661 * 2.0));
            float3 _1700 = fract(_1659.xyx * 0.103100001811981201171875);
            float3 _1694 = _1700 + float3(dot(_1700, _1700.yzx + float3(33.3300018310546875)));
            float3 _1725 = fract((_1659 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1719 = _1725 + float3(dot(_1725, _1725.yzx + float3(33.3300018310546875)));
            float3 _1750 = fract((_1659 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1744 = _1750 + float3(dot(_1750, _1750.yzx + float3(33.3300018310546875)));
            float3 _1775 = fract((_1659 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1769 = _1775 + float3(dot(_1775, _1775.yzx + float3(33.3300018310546875)));
            float2 _1638 = float2((_824.x * 1.60000002384185791015625) - (_824.y * 1.2000000476837158203125), (_824.x * 1.2000000476837158203125) + (_824.y * 1.60000002384185791015625)) + float2(11.30000019073486328125, 7.099999904632568359375);
            float2 _1808 = floor(_1638);
            float2 _1810 = fract(_1638);
            float2 _1796 = (_1810 * _1810) * (float2(3.0) - (_1810 * 2.0));
            float3 _1849 = fract(_1808.xyx * 0.103100001811981201171875);
            float3 _1843 = _1849 + float3(dot(_1849, _1849.yzx + float3(33.3300018310546875)));
            float3 _1874 = fract((_1808 + float2(1.0, 0.0)).xyx * 0.103100001811981201171875);
            float3 _1868 = _1874 + float3(dot(_1874, _1874.yzx + float3(33.3300018310546875)));
            float3 _1899 = fract((_1808 + float2(0.0, 1.0)).xyx * 0.103100001811981201171875);
            float3 _1893 = _1899 + float3(dot(_1899, _1899.yzx + float3(33.3300018310546875)));
            float3 _1924 = fract((_1808 + float2(1.0)).xyx * 0.103100001811981201171875);
            float3 _1918 = _1924 + float3(dot(_1924, _1924.yzx + float3(33.3300018310546875)));
            float _1135 = mix(0.7599999904632568359375, 0.300000011920928955078125, mix(_901, 1.0, _259.camera_pos.w));
            float _1140 = smoothstep(_1135, _1135 + 0.2800000011920928955078125, _1314);
            float _1964;
            if (_901 <= 0.001000000047497451305389404296875)
            {
                _1964 = _1140 * _259.camera_pos.w;
            }
            else
            {
                _1964 = _1140;
            }
            float _1161 = _1314 - ((0.62000000476837158203125 * mix(mix(fract((_1694.x + _1694.y) * _1694.z), fract((_1719.x + _1719.y) * _1719.z), _1647.x), mix(fract((_1744.x + _1744.y) * _1744.z), fract((_1769.x + _1769.y) * _1769.z), _1647.x), _1647.y)) + (0.37999999523162841796875 * mix(mix(fract((_1843.x + _1843.y) * _1843.z), fract((_1868.x + _1868.y) * _1868.z), _1796.x), mix(fract((_1893.x + _1893.y) * _1893.z), fract((_1918.x + _1918.y) * _1918.z), _1796.x), _1796.y)));
            float _1169 = fast::clamp((_259.sun_dir_and_intensity.y * 3.0) + 0.3499999940395355224609375, 0.0, 1.0);
            _1967 = mix(_1966, mix(mix(_259.horizon_color.xyz * 0.3499999940395355224609375, float3(0.319999992847442626953125, 0.37999999523162841796875, 0.4799999892711639404296875), float3(_1169)), mix(_259.horizon_color.xyz * 0.85000002384185791015625, _259.sun_color_and_disc.xyz * fast::max(_259.sun_dir_and_intensity.w * 0.550000011920928955078125, 0.85000002384185791015625), float3(_1169)), float3(fast::clamp(0.550000011920928955078125 + (_1161 * 2.7999999523162841796875), 0.0, 1.0))) * (1.0 - (0.519999980926513671875 * _259.camera_pos.w)), float3((mix(_1964, 0.7200000286102294921875 + (0.2800000011920928955078125 * _1314), _259.camera_pos.w * _259.camera_pos.w) * smoothstep(0.0199999995529651641845703125, 0.180000007152557373046875, _784.y)) * 0.87999999523162841796875));
        }
        else
        {
            _1967 = _1966;
        }
        float3 _1968;
        do
        {
            if (_259.camera_pos.w <= 0.0)
            {
                _1968 = _1967;
                break;
            }
            _1968 = mix(_1967, float3(0.680000007152557373046875, 0.7400000095367431640625, 0.819999992847442626953125) * dot(_1967, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)), float3(_259.camera_pos.w));
            break;
        } while(false);
        _1970 = float4(_1968, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _1970;
    return out;
}
