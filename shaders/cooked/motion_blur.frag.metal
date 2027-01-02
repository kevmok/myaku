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

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant MotionBlurUniform& _72 [[buffer(0)]], texture2d<float> hdr_scene [[texture(0)]], texture2d<float> main_depth [[texture(1)]], sampler hdr_samp [[sampler(0)]], sampler depth_samp [[sampler(1)]])
{
    fs_main_out out = {};
    float4 _1070;
    do
    {
        float4 _499 = main_depth.sample(depth_samp, in.uv, level(0.0));
        float _500 = _499.x;
        float4 _505 = hdr_scene.sample(hdr_samp, in.uv, level(0.0));
        float4 _473 = _505;
        float4 _680 = _72.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _500, 1.0);
        float4 _656 = _680;
        float2 _1030;
        if (_72.shutter.x > 0.0)
        {
            float4 _688 = _72.prev_view_proj * _680;
            float4 _659 = _688;
            float2 _1031;
            if (_659.w > 9.9999997473787516355514526367188e-06)
            {
                float4 _660 = _688;
                _1031 = (in.uv - (((_688.xy / float2(_660.w)) * float2(0.5, -0.5)) + float2(0.5))) * _72.shutter.x;
            }
            else
            {
                _1031 = float2(0.0);
            }
            _1030 = _1031;
        }
        else
        {
            _1030 = float2(0.0);
        }
        float2 _1032;
        if ((_72.counts.x > 0u) && (_500 > 0.0))
        {
            float3 _714 = _680.xyz / float3(_656.w);
            uint _1028;
            _1028 = 0u;
            float2 _1033;
            for (;;)
            {
                if (_1028 < _72.counts.x)
                {
                    float3 _731 = _714 - _72.center_inner[_1028].xyz;
                    float _734 = dot(_731, _72.axis_outer[_1028].xyz);
                    float _740 = length(_731 - (_72.axis_outer[_1028].xyz * _734));
                    if (((abs(_734) > _72.velocity_width[_1028].w) || (_740 < _72.center_inner[_1028].w)) || (_740 > _72.axis_outer[_1028].w))
                    {
                        _1028++;
                        continue;
                    }
                    float4 _785 = _72.view_proj * float4(_714 + ((_72.velocity_width[_1028].xyz + (cross(_72.axis_outer[_1028].xyz, _731) * _72.angular_speed[_1028])) * _72.shutter.y), 1.0);
                    float4 _668 = _785;
                    float2 _1034;
                    if (_668.w > 9.9999997473787516355514526367188e-06)
                    {
                        float4 _669 = _785;
                        _1034 = _1030 + ((((_785.xy / float2(_669.w)) * float2(0.5, -0.5)) + float2(0.5)) - in.uv);
                    }
                    else
                    {
                        _1034 = _1030;
                    }
                    _1033 = _1034;
                    break;
                }
                else
                {
                    _1033 = _1030;
                    break;
                }
            }
            _1032 = _1033;
        }
        else
        {
            _1032 = _1030;
        }
        float2 _814 = _1032 * fast::min(1.0, _72.shutter.z / fast::max(length(_1032 * _72.screen_depth.xy), 9.9999997473787516355514526367188e-06));
        float2 _513 = _814 * _72.screen_depth.xy;
        if (dot(_513, _513) < 0.25)
        {
            _1070 = _505;
            break;
        }
        float _525 = _72.screen_depth.z / fast::max(_500, 1.0000000133514319600180897396058e-10);
        float _531 = fast::max(9.9999999747524270787835121154785e-07, _72.screen_depth.w * fast::max(1.0, _525));
        uint _534 = uint(_72.shutter.w);
        float _1036;
        float3 _1037;
        _1037 = float3(0.0);
        _1036 = 0.0;
        float _1071;
        float3 _1072;
        for (uint _1035 = 0u; _1035 < _534; _1037 = _1072, _1036 = _1071, _1035++)
        {
            float2 _551 = in.uv + (_814 * ((float(_1035) / float(_534 - 1u)) - 0.5));
            if (any(_551 <= float2(0.0)) || any(_551 >= float2(1.0)))
            {
                _1072 = _1037;
                _1071 = _1036;
                continue;
            }
            float2 _572 = (floor(_551 * _72.screen_depth.xy) + float2(0.5)) / _72.screen_depth.xy;
            float4 _577 = main_depth.sample(depth_samp, _572, level(0.0));
            float _578 = _577.x;
            if ((_578 == 0.0) != (_500 == 0.0))
            {
                _1072 = _1037;
                _1071 = _1036;
                continue;
            }
            float _593 = abs((_72.screen_depth.z / fast::max(_578, 1.0000000133514319600180897396058e-10)) - _525);
            if (_593 > _531)
            {
                _1072 = _1037;
                _1071 = _1036;
                continue;
            }
            float4 _866 = _72.inv_view_proj * float4((_572 * float2(2.0, -2.0)) + float2(-1.0, 1.0), _578, 1.0);
            float4 _842 = _866;
            float2 _1040;
            if (_72.shutter.x > 0.0)
            {
                float4 _874 = _72.prev_view_proj * _866;
                float4 _845 = _874;
                float2 _1041;
                if (_845.w > 9.9999997473787516355514526367188e-06)
                {
                    float4 _846 = _874;
                    _1041 = (_572 - (((_874.xy / float2(_846.w)) * float2(0.5, -0.5)) + float2(0.5))) * _72.shutter.x;
                }
                else
                {
                    _1041 = float2(0.0);
                }
                _1040 = _1041;
            }
            else
            {
                _1040 = float2(0.0);
            }
            float2 _1042;
            if ((_72.counts.x > 0u) && (_578 > 0.0))
            {
                float3 _900 = _866.xyz / float3(_842.w);
                uint _1038;
                _1038 = 0u;
                float2 _1043;
                for (;;)
                {
                    if (_1038 < _72.counts.x)
                    {
                        float3 _917 = _900 - _72.center_inner[_1038].xyz;
                        float _920 = dot(_917, _72.axis_outer[_1038].xyz);
                        float _926 = length(_917 - (_72.axis_outer[_1038].xyz * _920));
                        if (((abs(_920) > _72.velocity_width[_1038].w) || (_926 < _72.center_inner[_1038].w)) || (_926 > _72.axis_outer[_1038].w))
                        {
                            _1038++;
                            continue;
                        }
                        float4 _971 = _72.view_proj * float4(_900 + ((_72.velocity_width[_1038].xyz + (cross(_72.axis_outer[_1038].xyz, _917) * _72.angular_speed[_1038])) * _72.shutter.y), 1.0);
                        float4 _854 = _971;
                        float2 _1044;
                        if (_854.w > 9.9999997473787516355514526367188e-06)
                        {
                            float4 _855 = _971;
                            _1044 = _1040 + ((((_971.xy / float2(_855.w)) * float2(0.5, -0.5)) + float2(0.5)) - _572);
                        }
                        else
                        {
                            _1044 = _1040;
                        }
                        _1043 = _1044;
                        break;
                    }
                    else
                    {
                        _1043 = _1040;
                        break;
                    }
                }
                _1042 = _1043;
            }
            else
            {
                _1042 = _1040;
            }
            float _620 = (1.0 - smoothstep(0.25, 0.89999997615814208984375, length(((_1042 * fast::min(1.0, _72.shutter.z / fast::max(length(_1042 * _72.screen_depth.xy), 9.9999997473787516355514526367188e-06))) - _814) * _72.screen_depth.xy) / length(_513))) * (1.0 - smoothstep(0.0, _531, _593));
            _1072 = _1037 + (hdr_scene.sample(hdr_samp, _572, level(0.0)).xyz * _620);
            _1071 = _1036 + _620;
        }
        _1070 = float4(select(_505.xyz, _1037 / float3(_1036), bool3(_1036 > 9.9999997473787516355514526367188e-06)), _473.w);
        break;
    } while(false);
    out._entryPointOutput = _1070;
    return out;
}
