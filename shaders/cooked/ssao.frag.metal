#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SsaoUniform
{
    float4x4 proj;
    float4x4 inv_proj;
    float4 screen_size_inv;
    float radius;
    float bias0;
    float strength;
    uint sample_count;
};

struct fs_main_out
{
    float _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SsaoUniform& _40 [[buffer(0)]], texture2d<float> depth_tex [[texture(0)]], sampler depth_samp [[sampler(0)]])
{
    fs_main_out out = {};
    float _602;
    do
    {
        float4 _369 = depth_tex.sample(depth_samp, in.uv, level(0.0));
        float _370 = _369.x;
        float4 _571 = _40.inv_proj * float4((in.uv * float2(2.0, -2.0)) + float2(-1.0, 1.0), _370, 1.0);
        float4 _559 = _571;
        float3 _578 = _571.xyz / float3(fast::max(_559.w, 1.0000000116860974230803549289703e-07));
        float3 _340 = _578;
        float3 _375 = dfdx(_578);
        float3 _377 = dfdy(_578);
        float3 _378 = cross(_375, _377);
        float3 _343 = _378;
        if ((((_370 >= 1.0) || (dot(_378, _378) < 9.9999996826552253889678874634872e-21)) || (_40.radius <= 0.0)) || (_40.sample_count == 0u))
        {
            _602 = 1.0;
            break;
        }
        float3 _396 = _343;
        float3 _397 = fast::normalize(_396);
        _343 = _397;
        if (dot(_397, _578) > 0.0)
        {
            _343 = -_343;
        }
        float3 _415 = fast::normalize(cross(select(float3(0.0, 1.0, 0.0), float3(0.0, 0.0, 1.0), bool3(abs(_343.z) < 0.9900000095367431640625)), _343));
        float3 _418 = cross(_343, _415);
        float _430 = fract(52.98291778564453125 * fract(dot(floor((in.uv * _40.screen_size_inv.xy) * 0.5), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        uint _433 = min(_40.sample_count, 12u);
        float _600;
        _600 = 0.0;
        float _603;
        for (uint _599 = 0u; _599 < _433; _600 = _603, _599++)
        {
            float _445 = (float(_599) + 0.5) / float(_433);
            float _451 = (_430 * 6.283185482025146484375) + (float(_599) * 2.3999631404876708984375);
            float3 _480 = _578 + (((_343 * sqrt(1.0 - _445)) + (((_415 * cos(_451)) + (_418 * sin(_451))) * sqrt(_445))) * (_40.radius * mix(0.100000001490116119384765625, 1.0, _445 * _445)));
            float3 _355 = _480;
            float4 _488 = _40.proj * float4(_480, 1.0);
            float4 _356 = _488;
            if (_356.w <= 0.0)
            {
                _603 = _600;
                continue;
            }
            float2 _502 = ((_488.xy / float2(_356.w)) * float2(0.5, -0.5)) + float2(0.5);
            if (any(_502 < float2(0.0)) || any(_502 > float2(1.0)))
            {
                _603 = _600;
                continue;
            }
            float4 _591 = _40.inv_proj * float4((_502 * float2(2.0, -2.0)) + float2(-1.0, 1.0), depth_tex.sample(depth_samp, _502, level(0.0)).x, 1.0);
            float4 _579 = _591;
            float3 _598 = _591.xyz / float3(fast::max(_579.w, 1.0000000116860974230803549289703e-07));
            float _520 = _598.z;
            _603 = _600 + (smoothstep(0.0, 1.0, _40.radius / fast::max(abs(_340.z - _520), 9.9999997473787516355514526367188e-05)) * step(abs(_520) + _40.bias0, abs(_355.z)));
        }
        _602 = fast::clamp(1.0 - ((_40.strength * _600) / float(_433)), 0.0, 1.0);
        break;
    } while(false);
    out._entryPointOutput = _602;
    return out;
}
