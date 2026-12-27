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

fragment fs_main_out fs_main(constant RadianceCascadeUniform& _225 [[buffer(0)]], texture2d<float> cascade [[texture(0)]], texture2d<float> normals [[texture(1)]], sampler cascade_samp [[sampler(0)]], sampler normals_samp [[sampler(1)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    int2 _541 = int2(gl_FragCoord.xy);
    int _544 = int(_225.probe.x);
    int2 _755 = int2(int(_225.probe.y), 1);
    uint2 _510 = uint2(cascade.get_width(), cascade.get_height());
    float2 _511;
    _511.x = float(_510.x);
    _511.y = float(_510.y);
    _511 = float2(1.0) / _511;
    int2 _577 = ((int2(2) * (_541 + int2(_225.window_origin.xy - _225.window_origin.zw))) + int2(1)) - int2(_544);
    int2 _512 = _577;
    int _579 = 2 * _544;
    int _761 = _512.x / _579;
    int _584 = 2 * _544;
    int _777 = _512.y / _584;
    int2 _588 = int2(((_512.x - (_761 * _579)) < 0) ? (_761 - 1) : _761, ((_512.y - (_777 * _584)) < 0) ? (_777 - 1) : _777);
    float2 _601 = float2(_577 - (int2(2 * _544) * _588)) / float2(float(2 * _544));
    float4 _615 = normals.sample(normals_samp, ((float2(_541) + float2(0.5)) * (float2(1.0) / _225.window.xy)), level(0.0));
    float3 _519 = _615.xyz;
    bool _623 = (_519.x == 0.0) && (_519.y == 0.0);
    float3 _920;
    _920 = float3(0.0);
    float3 _734;
    for (int _919 = 0; _919 < 4; _920 = _734, _919++)
    {
        int2 _633 = int2(spvSMod(_919, 2), _919 / 2);
        float2 _524 = mix(float2(1.0) - _601, _601, float2(_633));
        int2 _655 = clamp((_588 + _633) - int2(_225.grid_origin.xy), int2(0), int2(_225.probe.zw) - int2(1));
        float4 _526 = float4(0.0);
        float4 _922;
        _922 = float4(0.0);
        float4 _706;
        for (int _921 = 0; _921 < int(_225.probe.y); _922 = _706, _921++)
        {
            int2 _532 = _755;
            float4 _676 = cascade.sample(cascade_samp, ((float2((_655 * _755) + int2(spvSMod(_921, _532.x), _921 / _532.x)) + float2(0.5)) * _511), level(0.0));
            float2 _925;
            do
            {
                int _820 = int(_225.probe.y);
                int _823 = (4 * _921) + 2;
                int _826 = _823 / _820;
                int _831 = _823 - (_826 * _820);
                bool _835 = (2 * _831) > _820;
                float _844 = float(_835 ? (_820 - _831) : _831) / _225.probe.y;
                float _942 = _844 * _844;
                float _848 = 2.4674012660980224609375 * _942;
                float _862 = (_844 * 1.57079637050628662109375) * (1.0 + (_848 * ((-0.16666667163372039794921875) + (_848 * (0.008333333767950534820556640625 + (_848 * ((-0.00019841270113829523324966430664062) + (_942 * 6.7994965320394840091466903686523e-06))))))));
                float _874 = 1.0 + (_848 * ((-0.5) + (_848 * (0.0416666679084300994873046875 + (_848 * ((-0.001388888922519981861114501953125) + (_942 * 6.1195467424113303422927856445312e-05)))))));
                float2 _815 = select(float2(_874, _862), float2(_862, _874), bool2(_835));
                if ((2 * _831) == _820)
                {
                    _815 = float2(0.707106769084930419921875);
                }
                if (_826 == 0)
                {
                    _925 = _815;
                    break;
                }
                if (_826 == 1)
                {
                    _925 = float2(-_815.y, _815.x);
                    break;
                }
                if (_826 == 2)
                {
                    _925 = -_815;
                    break;
                }
                _925 = float2(_815.y, -_815.x);
                break;
            } while(false);
            float _689 = fast::max(_519.z, 0.0) + fast::max(dot(_615.xy, _925), 0.0);
            float3 _692 = _676.xyz * _689;
            _526 += float4(_692, _689);
            _706 = _922 + float4(_676.xyz, 1.0);
        }
        float4 _720 = select(_526, _922, bool4(_623 || (isunordered(_526.w, 0.0) || _526.w <= 0.0)));
        float4 _536 = _720;
        _734 = _920 + ((_720.xyz * (_524.x * _524.y)) / float3(_536.w));
    }
    out._entryPointOutput = float4(_920 * 3.1415927410125732421875, 1.0);
    return out;
}
