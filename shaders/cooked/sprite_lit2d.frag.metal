#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct SpriteLit2DUniform
{
    float4 ambient_encode;
    float4 light_count;
    float4 light_pos_radius[4];
    float4 light_color_intensity[4];
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 v_uv [[user(locn0)]];
    float4 v_color [[user(locn1)]];
    float4 v_basis [[user(locn2)]];
    float2 v_pos_px [[user(locn3)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant SpriteLit2DUniform& _128 [[buffer(0)]], texture2d<float> albedo_tex [[texture(0)]], texture2d<float> normal_tex [[texture(1)]], sampler albedo_samp [[sampler(0)]], sampler normal_samp [[sampler(1)]])
{
    fs_main_out out = {};
    float4 _284 = albedo_tex.sample(albedo_samp, in.v_uv) * in.v_color;
    float4 _262 = _284;
    float3 _263 = (normal_tex.sample(normal_samp, in.v_uv).xyz * 2.0) - float3(1.0);
    float3 _314 = fast::normalize(float3((in.v_basis.xy * _263.x) + (in.v_basis.zw * _263.y), fast::max(_263.z, 0.001000000047497451305389404296875)));
    int _320 = int(_128.light_count.x);
    float3 _449;
    _449 = _128.ambient_encode.xyz;
    float3 _381;
    for (int _448 = 0; _448 < 4; _449 = _381, _448++)
    {
        if (_448 >= _320)
        {
            break;
        }
        float3 _343 = float3(_128.light_pos_radius[_448].xy - in.v_pos_px, _128.light_pos_radius[_448].z);
        float _350 = length(_343.xy) / _128.light_pos_radius[_448].w;
        float _355 = fast::clamp(1.0 - (_350 * _350), 0.0, 1.0);
        _381 = _449 + (_128.light_color_intensity[_448].xyz * (((_128.light_color_intensity[_448].w * _355) * _355) * fast::clamp(dot(_314, _343 * rsqrt(fast::max(dot(_343, _343), 9.9999999747524270787835121154785e-07))), 0.0, 1.0)));
    }
    float3 _389 = _284.xyz * _449;
    float3 _451;
    do
    {
        if (_128.ambient_encode.w < 0.5)
        {
            _451 = _389;
            break;
        }
        float3 _414 = fast::clamp(_389, float3(0.0), float3(1.0));
        _451 = mix(_414 * 12.9200000762939453125, (powr(_414, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _414));
        break;
    } while(false);
    out._entryPointOutput = float4(_451, _262.w);
    return out;
}
