#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct ContactShadowUniform
{
    float4 projection;
    float4 light_ray;
    float4 contact_params;
};

constant float4 _915 = {};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant ContactShadowUniform& _144 [[buffer(0)]], texture2d<float> depth_tex [[texture(0)]], sampler depth_samp [[sampler(0)]], float4 gl_FragCoord [[position]])
{
    fs_main_out out = {};
    float4 _911;
    do
    {
        bool _688 = _144.projection.z != 0.0;
        uint2 _689 = uint2(depth_tex.get_width(), depth_tex.get_height());
        float2 _704 = float2(float(_689.x), float(_689.y));
        float2 _714 = (floor(in.uv * _704) + float2(0.5)) / _704;
        float4 _511 = depth_tex.sample(depth_samp, _714, level(0.0));
        float _512 = _511.x;
        if (_688 ? (_512 == 1.0) : (_512 == 0.0))
        {
            _911 = float4(1.0);
            break;
        }
        float2 _475 = float2(1.0) / _704;
        float2 _523 = float2(_475.x, 0.0);
        float _736 = _512 - depth_tex.sample(depth_samp, (_714 - _523), level(0.0)).x;
        float _746 = depth_tex.sample(depth_samp, (_714 + _523), level(0.0)).x - _512;
        float2 _529 = float2(0.0, _475.y);
        float _768 = _512 - depth_tex.sample(depth_samp, (_714 - _529), level(0.0)).x;
        float _778 = depth_tex.sample(depth_samp, (_714 + _529), level(0.0)).x - _512;
        float2 _533 = float2((abs(_736) < abs(_746)) ? _736 : _746, (abs(_768) < abs(_778)) ? _768 : _778);
        float3 _788 = float3(_144.projection.zw, float(_144.projection.z != 0.0));
        float _900;
        do
        {
            if (_788.z > 0.5)
            {
                _900 = (_788.y - _512) / _788.x;
                break;
            }
            float _827 = _512 + _788.x;
            _900 = _788.y / ((_827 == 0.0) ? 1.0 : _827);
            break;
        } while(false);
        float _557 = fract(52.98291778564453125 * fract(dot(floor(gl_FragCoord.xy), float2(0.067110560834407806396484375, 0.005837149918079376220703125))));
        float3 _564 = _144.light_ray.xyz * (_144.light_ray.w * 0.083333335816860198974609375);
        float3 _489 = float3((((_714 * float2(2.0, -2.0)) + float2(-1.0, 1.0)) * (_688 ? 1.0 : _900)) / _144.projection.xy, -_900) + (_564 * (0.5 + _557));
        float _579 = _688 ? (_144.projection.w / _144.projection.z) : _144.projection.w;
        int _902;
        _902 = 0;
        bool _906;
        float4 _912;
        for (;;)
        {
            if (_902 < 12)
            {
                if ((-_489.z) <= _579)
                {
                    _912 = _915;
                    _906 = false;
                    break;
                }
                float2 _607 = float2(0.5) + (((float2(0.5, -0.5) * _489.xy) * _144.projection.xy) / float2(_688 ? 1.0 : (-_489.z)));
                if (any(_607 <= float2(0.0)) || any(_607 >= float2(1.0)))
                {
                    _912 = _915;
                    _906 = false;
                    break;
                }
                float4 _621 = depth_tex.sample(depth_samp, _607, level(0.0));
                float _622 = _621.x;
                if (_688 ? (_622 == 1.0) : (_622 == 0.0))
                {
                    int _675 = _902 + 1;
                    float3 _677 = _489;
                    _489 = _677 + _564;
                    _902 = _675;
                    continue;
                }
                float _637 = _622 + dot(_533, fract(_607 * _704) - float2(0.5));
                if ((_637 <= 0.0) || (_637 >= 1.0))
                {
                    int _675 = _902 + 1;
                    float3 _677 = _489;
                    _489 = _677 + _564;
                    _902 = _675;
                    continue;
                }
                float3 _851 = float3(_144.projection.zw, float(_144.projection.z != 0.0));
                float _903;
                do
                {
                    if (_851.z > 0.5)
                    {
                        _903 = (_851.y - _637) / _851.x;
                        break;
                    }
                    float _890 = _637 + _851.x;
                    _903 = _851.y / ((_890 == 0.0) ? 1.0 : _890);
                    break;
                } while(false);
                float _650 = (-_489.z) - _903;
                if ((_650 > 0.00200000009499490261077880859375) && (_650 < _144.contact_params.z))
                {
                    _912 = float4(1.0 - ((1.0 - smoothstep(0.64999997615814208984375, 1.0, (float(_902) + _557) * 0.083333335816860198974609375)) * _144.contact_params.w));
                    _906 = true;
                    break;
                }
                int _675 = _902 + 1;
                float3 _677 = _489;
                _489 = _677 + _564;
                _902 = _675;
                continue;
            }
            else
            {
                _912 = _915;
                _906 = false;
                break;
            }
        }
        if (_906)
        {
            _911 = _912;
            break;
        }
        _911 = float4(1.0);
        break;
    } while(false);
    out._entryPointOutput = _911;
    return out;
}
