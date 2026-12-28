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
    float4 _1108;
    do
    {
        float4 _535 = depth_tex.sample(nearest_depth, in.uv, level(0.0));
        float _536 = _535.x;
        float4 _664 = _179.inv_view_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _536, 1.0);
        float4 _652 = _664;
        float3 _671 = _664.xyz / float3(fast::max(_652.w, 1.0000000116860974230803549289703e-07));
        float3 _541 = fwidth(_671);
        float2 _487 = fwidth(in.uv);
        if (_536 >= 1.0)
        {
            _1108 = float4(0.0);
            break;
        }
        float2 _550 = float2(_487.x, 0.0);
        float4 _686 = depth_tex.sample(nearest_depth, (in.uv - _550), level(0.0));
        float _687 = _686.x;
        float4 _694 = depth_tex.sample(nearest_depth, (in.uv + _550), level(0.0));
        float _695 = _694.x;
        float4 _733 = _179.inv_view_proj * float4(((in.uv - _550) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _687, 1.0);
        float4 _721 = _733;
        float4 _753 = _179.inv_view_proj * float4(((in.uv + _550) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _695, 1.0);
        float4 _741 = _753;
        float3 _720 = select((_753.xyz / float3(fast::max(_741.w, 1.0000000116860974230803549289703e-07))) - _671, _671 - (_733.xyz / float3(fast::max(_721.w, 1.0000000116860974230803549289703e-07))), bool3(abs(_536 - _687) < abs(_695 - _536)));
        float2 _557 = float2(0.0, _487.y);
        float4 _775 = depth_tex.sample(nearest_depth, (in.uv - _557), level(0.0));
        float _776 = _775.x;
        float4 _783 = depth_tex.sample(nearest_depth, (in.uv + _557), level(0.0));
        float _784 = _783.x;
        float4 _822 = _179.inv_view_proj * float4(((in.uv - _557) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _776, 1.0);
        float4 _810 = _822;
        float4 _842 = _179.inv_view_proj * float4(((in.uv + _557) * float2(2.0, -2.0)) + float2(-1.0, 1.0), _784, 1.0);
        float4 _830 = _842;
        float3 _809 = select((_842.xyz / float3(fast::max(_830.w, 1.0000000116860974230803549289703e-07))) - _671, _671 - (_822.xyz / float3(fast::max(_810.w, 1.0000000116860974230803549289703e-07))), bool3(abs(_536 - _776) < abs(_784 - _536)));
        float3 _564 = cross(_809, _720);
        if (dot(_564, _564) < 1.000000031374394956577733179287e-22)
        {
            _1108 = float4(0.0);
            break;
        }
        float3 _577 = fast::min(_541, abs(_720) + abs(_809));
        float3 _579 = fast::normalize(_564);
        float3 _499 = _579;
        float3 _582 = _579 * _579;
        float3 _587 = (_582 * _582) * _582;
        float3 _592 = _587 / float3(dot(_587, float3(1.0)));
        float3 _867 = fast::max(_577 * float3(4.0), float3(9.9999999747524270787835121154785e-07));
        float3 _874 = fast::clamp(_867, float3(0.0280000008642673492431640625), float3(0.5));
        float3 _884 = _867 * 1.5;
        float3 _916 = float3(1.0) - mix((float3(1.0) - smoothstep(_874 - _884, _874 + _884, float3(1.0) - abs((fract(_671 * float3(4.0)) * 2.0) - float3(1.0)))) * (float3(0.0280000008642673492431640625) / _874), float3(0.0280000008642673492431640625), fast::clamp((_867 * 2.0) - float3(1.0), float3(0.0), float3(1.0)));
        float3 _943 = fast::max(_577, float3(9.9999999747524270787835121154785e-07));
        float3 _950 = fast::clamp(_943, float3(0.017999999225139617919921875), float3(0.5));
        float3 _960 = _943 * 1.5;
        float3 _992 = float3(1.0) - mix((float3(1.0) - smoothstep(_950 - _960, _950 + _960, float3(1.0) - abs((fract(_671) * 2.0) - float3(1.0)))) * (float3(0.017999999225139617919921875) / _950), float3(0.017999999225139617919921875), fast::clamp((_943 * 2.0) - float3(1.0), float3(0.0), float3(1.0)));
        float _1001 = dot(float3(1.0) - (_992.yzx * _992.zxy), _592);
        float3 _1019 = fast::max(_577 * float3(0.25), float3(9.9999999747524270787835121154785e-07));
        float3 _1026 = fast::clamp(_1019, float3(0.00999999977648258209228515625), float3(0.5));
        float3 _1036 = _1019 * 1.5;
        float3 _1068 = float3(1.0) - mix((float3(1.0) - smoothstep(_1026 - _1036, _1026 + _1036, float3(1.0) - abs((fract(_671 * float3(0.25)) * 2.0) - float3(1.0)))) * (float3(0.00999999977648258209228515625) / _1026), float3(0.00999999977648258209228515625), fast::clamp((_1019 * 2.0) - float3(1.0), float3(0.0), float3(1.0)));
        float _1077 = dot(float3(1.0) - (_1068.yzx * _1068.zxy), _592);
        float _617 = 1.0 - smoothstep(_179.settings.y - 0.00999999977648258209228515625, _179.settings.y + 0.00999999977648258209228515625, _499.y);
        float3 _636 = mix(mix(mix(float3(0.1500000059604644775390625, 0.20000000298023223876953125, 0.2599999904632568359375), float3(0.63999998569488525390625, 0.20499999821186065673828125, 0.05900000035762786865234375), float3(_617)), mix(float3(0.62000000476837158203125, 0.769999980926513671875, 0.87999999523162841796875), float3(1.0, 0.769999980926513671875, 0.38999998569488525390625), float3(_617)), float3(fast::max(dot(float3(1.0) - (_916.yzx * _916.zxy), _592) * 0.37000000476837158203125, _1001 * 0.839999973773956298828125))), float3(0.054999999701976776123046875, 0.85000002384185791015625, 0.939999997615814208984375), float3(_1077));
        float3 _1107;
        do
        {
            if (_179.settings.x < 0.5)
            {
                _1107 = _636;
                break;
            }
            float3 _1093 = fast::clamp(_636, float3(0.0), float3(1.0));
            _1107 = mix(_1093 * 12.9200000762939453125, (powr(_1093, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _1093));
            break;
        } while(false);
        _1108 = float4(_1107, 0.680000007152557373046875 + (0.2800000011920928955078125 * fast::max(_1001, _1077)));
        break;
    } while(false);
    out._entryPointOutput = _1108;
    return out;
}
