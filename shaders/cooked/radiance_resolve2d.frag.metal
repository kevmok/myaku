#pragma clang diagnostic ignored "-Wmissing-prototypes"

#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

// Implementation of signed integer mod accurate to SPIR-V specification
template<typename Tx, typename Ty>
inline Tx spvSMod(Tx x, Ty y)
{
    Tx remainder = x - y * (x / y);
    return select(Tx(remainder + y), remainder, remainder == 0 || (x >= 0) == (y >= 0));
}

struct RadianceCascadeUniform
{
    float4 probe;
    float4 interval;
    float4 upper;
    float4 grid_origin;
    float4 window_origin;
    float4 window;
    float4 sky_bounce;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

fragment fs_main_out fs_main(constant RadianceCascadeUniform& _210 [[buffer(0)]], texture2d<float> cascade [[texture(0)]], texture2d<float> normals [[texture(1)]], sampler cascade_samp [[sampler(0)]], sampler normals_samp [[sampler(1)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    int2 _527 = int2(gl_FragCoord.xy);
    int _530 = int(_210.probe.x);
    int2 _741 = int2(int(_210.probe.y), 1);
    uint2 _496 = uint2(cascade.get_width(), cascade.get_height());
    float2 _497;
    _497.x = float(_496.x);
    _497.y = float(_496.y);
    _497 = float2(1.0) / _497;
    int2 _563 = ((int2(2) * (_527 + int2(_210.window_origin.xy - _210.window_origin.zw))) + int2(1)) - int2(_530);
    int2 _498 = _563;
    int _565 = 2 * _530;
    int _747 = _498.x / _565;
    int _570 = 2 * _530;
    int _763 = _498.y / _570;
    int2 _574 = int2(((_498.x - (_747 * _565)) < 0) ? (_747 - 1) : _747, ((_498.y - (_763 * _570)) < 0) ? (_763 - 1) : _763);
    float2 _587 = float2(_563 - (int2(2 * _530) * _574)) / float2(float(2 * _530));
    float4 _601 = normals.sample(normals_samp, ((float2(_527) + float2(0.5)) * (float2(1.0) / _210.window.xy)), level(0.0));
    float3 _505 = _601.xyz;
    bool _609 = (_505.x == 0.0) && (_505.y == 0.0);
    float3 _891;
    _891 = float3(0.0);
    float3 _720;
    for (int _890 = 0; _890 < 4; _891 = _720, _890++)
    {
        int2 _619 = int2(spvSMod(_890, 2), _890 / 2);
        float2 _510 = mix(float2(1.0) - _587, _587, float2(_619));
        int2 _641 = clamp((_574 + _619) - int2(_210.grid_origin.xy), int2(0), int2(_210.probe.zw) - int2(1));
        float4 _512 = float4(0.0);
        float4 _893;
        _893 = float4(0.0);
        float4 _692;
        for (int _892 = 0; _892 < int(_210.probe.y); _893 = _692, _892++)
        {
            int2 _518 = _741;
            float4 _662 = cascade.sample(cascade_samp, ((float2((_641 * _741) + int2(spvSMod(_892, _518.x), _892 / _518.x)) + float2(0.5)) * _497), level(0.0));
            float2 _896;
            do
            {
                float _809 = (4.0 * (float(_892) + 0.5)) / _210.probe.y;
                float _811 = floor(_809);
                float _814 = _809 - _811;
                bool _816 = _814 > 0.5;
                float _821 = _816 ? (1.0 - _814) : _814;
                float _910 = _821 * _821;
                float _825 = 2.4674012660980224609375 * _910;
                float _839 = (_821 * 1.57079637050628662109375) * (1.0 + (_825 * ((-0.16666667163372039794921875) + (_825 * (0.008333333767950534820556640625 + (_825 * ((-0.00019841270113829523324966430664062) + (_910 * 6.7994965320394840091466903686523e-06))))))));
                float _851 = 1.0 + (_825 * ((-0.5) + (_825 * (0.0416666679084300994873046875 + (_825 * ((-0.001388888922519981861114501953125) + (_910 * 6.1195467424113303422927856445312e-05)))))));
                float2 _860 = select(float2(_851, _839), float2(_839, _851), bool2(_816));
                float2 _800 = _860;
                if (_811 < 0.5)
                {
                    _896 = _860;
                    break;
                }
                if (_811 < 1.5)
                {
                    _896 = float2(-_800.y, _800.x);
                    break;
                }
                if (_811 < 2.5)
                {
                    _896 = -_860;
                    break;
                }
                _896 = float2(_800.y, -_800.x);
                break;
            } while(false);
            float _675 = fast::max(_505.z, 0.0) + fast::max(dot(_601.xy, _896), 0.0);
            float3 _678 = _662.xyz * _675;
            _512 += float4(_678, _675);
            _692 = _893 + float4(_662.xyz, 1.0);
        }
        float4 _706 = select(_512, _893, bool4(_609 || (isunordered(_512.w, 0.0) || _512.w <= 0.0)));
        float4 _522 = _706;
        _720 = _891 + ((_706.xyz * (_510.x * _510.y)) / float3(_522.w));
    }
    out._entryPointOutput = float4(_891 * 3.1415927410125732421875, 1.0);
    return out;
}
