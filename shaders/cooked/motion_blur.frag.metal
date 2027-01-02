#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct MotionBlurUniform
{
    float4x4 inv_view_proj;
    float4x4 view_proj;
    float4x4 prev_view_proj;
    float4 screen_depth;
    float4 shutter;
    uint4 counts;
    float4 center_inner[4];
    float4 axis_outer[4];
    float4 velocity_width[4];
    float4 angular_speed;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant MotionBlurUniform& _94 [[buffer(0)]], texture2d<float> hdr_scene [[texture(0)]], texture2d<float> main_depth [[texture(1)]], sampler hdr_samp [[sampler(0)]], sampler depth_samp [[sampler(1)]])
{
    fs_main_out out = {};
    float4 _1399;
    do
    {
        float4 _651 = main_depth.sample(depth_samp, in.uv, level(0.0));
        float _652 = _651.x;
        float4 _657 = hdr_scene.sample(hdr_samp, in.uv, level(0.0));
        float4 _610 = _657;
        float _662 = _94.screen_depth.z / fast::max(_652, 1.0000000133514319600180897396058e-10);
        float2 _1351;
        if (_94.shutter.x > 0.0)
        {
            float4 _889 = _94.prev_view_proj * (_94.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _652, 1.0));
            float4 _854 = _889;
            float2 _1352;
            if (_854.w > 9.9999997473787516355514526367188e-06)
            {
                float4 _855 = _889;
                _1352 = (in.uv - (((_889.xy / float2(_855.w)) * float2(0.5, -0.5)) + float2(0.5))) * _94.shutter.x;
            }
            else
            {
                _1352 = float2(0.0);
            }
            _1351 = _1352;
        }
        else
        {
            _1351 = float2(0.0);
        }
        float2 _1353;
        uint _1355;
        bool _1358;
        if (_94.counts.x > 0u)
        {
            float4 _911 = _94.inv_view_proj * float4(0.0, 0.0, 1.0, 0.0);
            float4 _856 = _911;
            float3 _917 = _911.xyz / float3(_856.w);
            float3 _926 = (_94.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0)).xyz;
            uint _1349;
            _1349 = 0u;
            float2 _1354;
            uint _1356;
            bool _1359;
            for (;;)
            {
                if (_1349 < _94.counts.x)
                {
                    float _940 = dot(_926, _94.axis_outer[_1349].xyz);
                    if (abs(_940) < 9.9999999747524270787835121154785e-07)
                    {
                        uint _1048 = _1349 + uint(1);
                        _1349 = _1048;
                        continue;
                    }
                    float _955 = dot(_94.center_inner[_1349].xyz - _917, _94.axis_outer[_1349].xyz) / _940;
                    if ((_955 <= 0.0) || (_662 < (_955 - _94.velocity_width[_1349].w)))
                    {
                        uint _1048 = _1349 + uint(1);
                        _1349 = _1048;
                        continue;
                    }
                    float3 _973 = _917 + (_926 * _955);
                    float3 _979 = _973 - _94.center_inner[_1349].xyz;
                    float _981 = length(_979);
                    if ((_981 < _94.center_inner[_1349].w) || (_981 > _94.axis_outer[_1349].w))
                    {
                        uint _1048 = _1349 + uint(1);
                        _1349 = _1048;
                        continue;
                    }
                    float4 _1019 = _94.view_proj * float4(_973 + ((_94.velocity_width[_1349].xyz + (cross(_94.axis_outer[_1349].xyz, _979) * _94.angular_speed[_1349])) * _94.shutter.y), 1.0);
                    float4 _869 = _1019;
                    if (_869.w <= 9.9999997473787516355514526367188e-06)
                    {
                        uint _1048 = _1349 + uint(1);
                        _1349 = _1048;
                        continue;
                    }
                    float4 _870 = _1019;
                    _1359 = (_652 == 0.0) || (_662 > ((_955 + _94.velocity_width[_1349].w) + (_94.screen_depth.w * fast::max(1.0, _955))));
                    _1356 = _1349;
                    _1354 = _1351 + ((((_1019.xy / float2(_870.w)) * float2(0.5, -0.5)) + float2(0.5)) - in.uv);
                    break;
                }
                else
                {
                    _1359 = false;
                    _1356 = _94.counts.x;
                    _1354 = _1351;
                    break;
                }
            }
            _1358 = _1359;
            _1355 = _1356;
            _1353 = _1354;
        }
        else
        {
            _1358 = false;
            _1355 = _94.counts.x;
            _1353 = _1351;
        }
        float2 _1063 = _1353 * fast::min(1.0, _94.shutter.z / fast::max(length(_1353 * _94.screen_depth.xy), 9.9999997473787516355514526367188e-06));
        float2 _673 = _1063 * _94.screen_depth.xy;
        if (dot(_673, _673) < 0.25)
        {
            _1399 = _657;
            break;
        }
        float _686 = fast::max(9.9999999747524270787835121154785e-07, _94.screen_depth.w * fast::max(1.0, _662));
        uint _689 = uint(_94.shutter.w);
        float _1103 = fract(52.98291778564453125 * fract(dot(floor(in.uv * _94.screen_depth.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float _1362;
        float3 _1363;
        _1363 = float3(0.0);
        _1362 = 0.0;
        float _1404;
        float3 _1405;
        for (uint _1361 = 0u; _1361 < _689; _1363 = _1405, _1362 = _1404, _1361++)
        {
            float2 _715 = in.uv + (_1063 * (((float(_1361) + _1103) / float(_689)) - 0.5));
            if (any(_715 <= float2(0.0)) || any(_715 >= float2(1.0)))
            {
                _1405 = _1363;
                _1404 = _1362;
                continue;
            }
            float2 _736 = (floor(_715 * _94.screen_depth.xy) + float2(0.5)) / _94.screen_depth.xy;
            float4 _741 = main_depth.sample(depth_samp, _736, level(0.0));
            float _742 = _741.x;
            float _747 = _94.screen_depth.z / fast::max(_742, 1.0000000133514319600180897396058e-10);
            float _751 = abs(_747 - _662);
            if ((_1355 == _94.counts.x) && (((_742 == 0.0) != (_652 == 0.0)) || (_751 > _686)))
            {
                _1405 = _1363;
                _1404 = _1362;
                continue;
            }
            float2 _1366;
            if (_94.shutter.x > 0.0)
            {
                float4 _1142 = _94.prev_view_proj * (_94.inv_view_proj * float4((_736 * float2(2.0, -2.0)) + float2(-1.0, 1.0), _742, 1.0));
                float4 _1107 = _1142;
                float2 _1367;
                if (_1107.w > 9.9999997473787516355514526367188e-06)
                {
                    float4 _1108 = _1142;
                    _1367 = (_736 - (((_1142.xy / float2(_1108.w)) * float2(0.5, -0.5)) + float2(0.5))) * _94.shutter.x;
                }
                else
                {
                    _1367 = float2(0.0);
                }
                _1366 = _1367;
            }
            else
            {
                _1366 = float2(0.0);
            }
            float2 _1368;
            uint _1370;
            bool _1373;
            if (_94.counts.x > 0u)
            {
                float4 _1164 = _94.inv_view_proj * float4(0.0, 0.0, 1.0, 0.0);
                float4 _1109 = _1164;
                float3 _1170 = _1164.xyz / float3(_1109.w);
                float3 _1179 = (_94.inv_view_proj * float4((_736 * float2(2.0, -2.0)) + float2(-1.0, 1.0), 0.0, 1.0)).xyz;
                uint _1364;
                _1364 = 0u;
                float2 _1369;
                uint _1371;
                bool _1374;
                for (;;)
                {
                    if (_1364 < _94.counts.x)
                    {
                        float _1193 = dot(_1179, _94.axis_outer[_1364].xyz);
                        if (abs(_1193) < 9.9999999747524270787835121154785e-07)
                        {
                            uint _1301 = _1364 + uint(1);
                            _1364 = _1301;
                            continue;
                        }
                        float _1208 = dot(_94.center_inner[_1364].xyz - _1170, _94.axis_outer[_1364].xyz) / _1193;
                        if ((_1208 <= 0.0) || (_747 < (_1208 - _94.velocity_width[_1364].w)))
                        {
                            uint _1301 = _1364 + uint(1);
                            _1364 = _1301;
                            continue;
                        }
                        float3 _1226 = _1170 + (_1179 * _1208);
                        float3 _1232 = _1226 - _94.center_inner[_1364].xyz;
                        float _1234 = length(_1232);
                        if ((_1234 < _94.center_inner[_1364].w) || (_1234 > _94.axis_outer[_1364].w))
                        {
                            uint _1301 = _1364 + uint(1);
                            _1364 = _1301;
                            continue;
                        }
                        float4 _1272 = _94.view_proj * float4(_1226 + ((_94.velocity_width[_1364].xyz + (cross(_94.axis_outer[_1364].xyz, _1232) * _94.angular_speed[_1364])) * _94.shutter.y), 1.0);
                        float4 _1122 = _1272;
                        if (_1122.w <= 9.9999997473787516355514526367188e-06)
                        {
                            uint _1301 = _1364 + uint(1);
                            _1364 = _1301;
                            continue;
                        }
                        float4 _1123 = _1272;
                        _1374 = (_742 == 0.0) || (_747 > ((_1208 + _94.velocity_width[_1364].w) + (_94.screen_depth.w * fast::max(1.0, _1208))));
                        _1371 = _1364;
                        _1369 = _1366 + ((((_1272.xy / float2(_1123.w)) * float2(0.5, -0.5)) + float2(0.5)) - _736);
                        break;
                    }
                    else
                    {
                        _1374 = false;
                        _1371 = _94.counts.x;
                        _1369 = _1366;
                        break;
                    }
                }
                _1373 = _1374;
                _1370 = _1371;
                _1368 = _1369;
            }
            else
            {
                _1373 = false;
                _1370 = _94.counts.x;
                _1368 = _1366;
            }
            if (_1370 != _1355)
            {
                _1405 = _1363;
                _1404 = _1362;
                continue;
            }
            float _792 = 1.0 - smoothstep(0.25, 0.89999997615814208984375, length(((_1368 * fast::min(1.0, _94.shutter.z / fast::max(length(_1368 * _94.screen_depth.xy), 9.9999997473787516355514526367188e-06))) - _1063) * _94.screen_depth.xy) / length(_673));
            float _804 = (_1355 == _94.counts.x) ? (_792 * (1.0 - smoothstep(0.0, _686, _751))) : _792;
            if (_804 <= 0.0)
            {
                _1405 = _1363;
                _1404 = _1362;
                continue;
            }
            _1405 = _1363 + (select(hdr_scene.sample(hdr_samp, _736, level(0.0)).xyz, _657.xyz, bool3(_1358 && _1373)) * _804);
            _1404 = _1362 + _804;
        }
        if (_1362 <= 9.9999997473787516355514526367188e-06)
        {
            _1399 = _657;
            break;
        }
        _1399 = float4(_1363 / float3(_1362), _610.w);
        break;
    } while(false);
    out._entryPointOutput = _1399;
    return out;
}
