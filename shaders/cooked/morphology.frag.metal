#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct MorphUniform
{
    float4 axis;
    float4 pixel;
    float4x4 inverse_projection;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant MorphUniform& _86 [[buffer(0)]], texture2d<float> image [[texture(0)]], texture2d<float> depths [[texture(1)]], sampler image_sampler [[sampler(0)]], sampler nearest_sampler [[sampler(1)]])
{
    fs_main_out out = {};
    float3 _582 = image.sample(image_sampler, in.uv, level(0.0)).xyz;
    float3 _884;
    if (_86.axis.z > 0.0)
    {
        float _588 = dot(image.sample(image_sampler, in.uv, level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875));
        float2 _875;
        if (abs(dot(image.sample(image_sampler, (in.uv - _86.axis.xy), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - _588) > abs(dot(image.sample(image_sampler, (in.uv + _86.axis.xy), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - _588))
        {
            _875 = -_86.axis.xy;
        }
        else
        {
            _875 = _86.axis.xy;
        }
        float _473 = dot(image.sample(image_sampler, (in.uv + _875), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - _588;
        float3 _885;
        if (abs(_473) > 0.0500000007450580596923828125)
        {
            float2 _488 = select(float2(0.0, _86.pixel.y), float2(_86.pixel.x, 0.0), bool2(_86.axis.x == 0.0));
            float2 _427 = float2(0.0);
            for (int _876 = 0; _876 < 2; _876++)
            {
                for (int _891 = 1; _891 <= 6; _891++)
                {
                    float2 _509 = in.uv + ((_488 * float((_876 * 2) - 1)) * float(_891));
                    if (((dot(image.sample(image_sampler, (_509 + _875), level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - dot(image.sample(image_sampler, _509, level(0.0)).xyz, float3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875))) / _473) < 0.5)
                    {
                        break;
                    }
                    _427[_876] += 1.0;
                }
            }
            _885 = mix(_582, image.sample(image_sampler, (in.uv + _875), level(0.0)).xyz, float3((0.4199999868869781494140625 * (1.0 - (fast::min(_427.x, _427.y) * 0.16666667163372039794921875))) / (1.0 + fast::min(_427.x, _427.y))));
        }
        else
        {
            _885 = _582;
        }
        _884 = _885;
    }
    else
    {
        _884 = _582;
    }
    float3 _886;
    if (_86.axis.w > 0.0)
    {
        float4 _881;
        float4 _882;
        _882 = float4(0.0);
        _881 = float4(0.0);
        float4 _889;
        float4 _890;
        for (int _880 = -1; _880 <= 1; _882 = _890, _881 = _889, _880++)
        {
            _890 = _882;
            _889 = _881;
            float4 _716;
            float4 _727;
            for (int _887 = -1; _887 <= 1; _890 = _727, _889 = _716, _887++)
            {
                float2 _704 = in.uv + (float2(float(_887), float(_880)) * _86.pixel.xy);
                float4 _813 = _86.inverse_projection * float4((_704 * float2(2.0, -2.0)) + float2(-1.0, 1.0), depths.sample(nearest_sampler, _704, level(0.0)).x, 1.0);
                float4 _795 = _813;
                float3 _820 = _813.xyz / float3(fast::max(_795.w, 1.0000000116860974230803549289703e-07));
                float3 _752 = _820;
                float2 _765 = _704 + float2(_86.pixel.x, 0.0);
                float4 _840 = _86.inverse_projection * float4((_765 * float2(2.0, -2.0)) + float2(-1.0, 1.0), depths.sample(nearest_sampler, _765, level(0.0)).x, 1.0);
                float4 _822 = _840;
                float2 _773 = _704 + float2(0.0, _86.pixel.y);
                float4 _867 = _86.inverse_projection * float4((_773 * float2(2.0, -2.0)) + float2(-1.0, 1.0), depths.sample(nearest_sampler, _773, level(0.0)).x, 1.0);
                float4 _849 = _867;
                float3 _777 = cross((_840.xyz / float3(fast::max(_822.w, 1.0000000116860974230803549289703e-07))) - _820, (_867.xyz / float3(fast::max(_849.w, 1.0000000116860974230803549289703e-07))) - _820);
                float4 _793 = float4(_777 * rsqrt(fast::max(dot(_777, _777), 1.0000000458137049657431332655433e-18)), log2(fast::max(-_752.z, 9.9999997473787516355514526367188e-06)));
                _716 = _889 + ((_793 * float(_887)) * float(2 - abs(_880)));
                _727 = _890 + ((_793 * float(_880)) * float(2 - abs(_887)));
            }
        }
        float4 _743 = sqrt((_881 * _881) + (_882 * _882));
        float4 _681 = _743;
        _886 = _884 * (1.0 - (0.85000002384185791015625 * fast::max(smoothstep(0.3499999940395355224609375, 1.10000002384185791015625, _681.w), smoothstep(2.0, 4.0, length(_743.xyz)))));
    }
    else
    {
        _886 = _884;
    }
    out._entryPointOutput = float4(_886, 1.0);
    return out;
}
