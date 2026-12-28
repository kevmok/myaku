#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct GreyboxView
{
    float4x4 inv_view_proj;
    float4 settings;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant GreyboxView& _179 [[buffer(0)]], texture2d<float> depth_tex [[texture(0)]], sampler nearest_depth [[sampler(0)]])
{
    fs_main_out out = {};
    float4 _1113;
    do
    {
        float4 _538 = depth_tex.sample(nearest_depth, in.uv, level(0.0));
        float _539 = _538.x;
        float4 _669 = _179.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _539, 1.0);
        float4 _657 = _669;
        float3 _676 = _669.xyz / float3(fast::max(_657.w, 1.0000000116860974230803549289703e-07));
        float3 _544 = fwidth(_676);
        float2 _490 = fwidth(in.uv);
        if (_539 == _179.settings.z)
        {
            _1113 = float4(0.0);
            break;
        }
        float2 _555 = float2(_490.x, 0.0);
        float4 _691 = depth_tex.sample(nearest_depth, (in.uv - _555), level(0.0));
        float _692 = _691.x;
        float4 _699 = depth_tex.sample(nearest_depth, (in.uv + _555), level(0.0));
        float _700 = _699.x;
        float4 _738 = _179.inv_view_proj * float4(((in.uv - _555) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _692, 1.0);
        float4 _726 = _738;
        float4 _758 = _179.inv_view_proj * float4(((in.uv + _555) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _700, 1.0);
        float4 _746 = _758;
        float3 _725 = select((_758.xyz / float3(fast::max(_746.w, 1.0000000116860974230803549289703e-07))) - _676, _676 - (_738.xyz / float3(fast::max(_726.w, 1.0000000116860974230803549289703e-07))), bool3(abs(_539 - _692) < abs(_700 - _539)));
        float2 _562 = float2(0.0, _490.y);
        float4 _780 = depth_tex.sample(nearest_depth, (in.uv - _562), level(0.0));
        float _781 = _780.x;
        float4 _788 = depth_tex.sample(nearest_depth, (in.uv + _562), level(0.0));
        float _789 = _788.x;
        float4 _827 = _179.inv_view_proj * float4(((in.uv - _562) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _781, 1.0);
        float4 _815 = _827;
        float4 _847 = _179.inv_view_proj * float4(((in.uv + _562) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _789, 1.0);
        float4 _835 = _847;
        float3 _814 = select((_847.xyz / float3(fast::max(_835.w, 1.0000000116860974230803549289703e-07))) - _676, _676 - (_827.xyz / float3(fast::max(_815.w, 1.0000000116860974230803549289703e-07))), bool3(abs(_539 - _781) < abs(_789 - _539)));
        float3 _569 = cross(_814, _725);
        if (dot(_569, _569) < 1.000000031374394956577733179287e-22)
        {
            _1113 = float4(0.0);
            break;
        }
        float3 _582 = fast::min(_544, abs(_725) + abs(_814));
        float3 _584 = fast::normalize(_569);
        float3 _502 = _584;
        float3 _587 = _584 * _584;
        float3 _592 = (_587 * _587) * _587;
        float3 _597 = _592 / float3(dot(_592, float3(1.0)));
        float3 _872 = fast::max(_582 * float3(4.0), float3(9.9999999747524270787835121154785e-07));
        float3 _879 = fast::clamp(_872, float3(0.0280000008642673492431640625), float3(0.5));
        float3 _889 = _872 * 1.5;
        float3 _921 = float3(1.0) - mix((float3(1.0) - smoothstep(_879 - _889, _879 + _889, float3(1.0) - abs((fract(_676 * float3(4.0)) * 2.0) - float3(1.0)))) * (float3(0.0280000008642673492431640625) / _879), float3(0.0280000008642673492431640625), fast::clamp((_872 * 2.0) - float3(1.0), float3(0.0), float3(1.0)));
        float3 _948 = fast::max(_582, float3(9.9999999747524270787835121154785e-07));
        float3 _955 = fast::clamp(_948, float3(0.017999999225139617919921875), float3(0.5));
        float3 _965 = _948 * 1.5;
        float3 _997 = float3(1.0) - mix((float3(1.0) - smoothstep(_955 - _965, _955 + _965, float3(1.0) - abs((fract(_676) * 2.0) - float3(1.0)))) * (float3(0.017999999225139617919921875) / _955), float3(0.017999999225139617919921875), fast::clamp((_948 * 2.0) - float3(1.0), float3(0.0), float3(1.0)));
        float _1006 = dot(float3(1.0) - (_997.yzx * _997.zxy), _597);
        float3 _1024 = fast::max(_582 * float3(0.25), float3(9.9999999747524270787835121154785e-07));
        float3 _1031 = fast::clamp(_1024, float3(0.00999999977648258209228515625), float3(0.5));
        float3 _1041 = _1024 * 1.5;
        float3 _1073 = float3(1.0) - mix((float3(1.0) - smoothstep(_1031 - _1041, _1031 + _1041, float3(1.0) - abs((fract(_676 * float3(0.25)) * 2.0) - float3(1.0)))) * (float3(0.00999999977648258209228515625) / _1031), float3(0.00999999977648258209228515625), fast::clamp((_1024 * 2.0) - float3(1.0), float3(0.0), float3(1.0)));
        float _1082 = dot(float3(1.0) - (_1073.yzx * _1073.zxy), _597);
        float _622 = 1.0 - smoothstep(_179.settings.y - 0.00999999977648258209228515625, _179.settings.y + 0.00999999977648258209228515625, _502.y);
        float3 _641 = mix(mix(mix(float3(0.1500000059604644775390625, 0.20000000298023223876953125, 0.2599999904632568359375), float3(0.63999998569488525390625, 0.20499999821186065673828125, 0.05900000035762786865234375), float3(_622)), mix(float3(0.62000000476837158203125, 0.769999980926513671875, 0.87999999523162841796875), float3(1.0, 0.769999980926513671875, 0.38999998569488525390625), float3(_622)), float3(fast::max(dot(float3(1.0) - (_921.yzx * _921.zxy), _597) * 0.37000000476837158203125, _1006 * 0.839999973773956298828125))), float3(0.054999999701976776123046875, 0.85000002384185791015625, 0.939999997615814208984375), float3(_1082));
        float3 _1112;
        do
        {
            if (_179.settings.x < 0.5)
            {
                _1112 = _641;
                break;
            }
            float3 _1098 = fast::clamp(_641, float3(0.0), float3(1.0));
            _1112 = mix(_1098 * 12.9200000762939453125, (powr(_1098, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _1098));
            break;
        } while(false);
        _1113 = float4(_1112, 0.680000007152557373046875 + (0.2800000011920928955078125 * fast::max(_1006, _1082)));
        break;
    } while(false);
    out._entryPointOutput = _1113;
    return out;
}
