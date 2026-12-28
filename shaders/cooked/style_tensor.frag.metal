#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct TensorStep
{
    float4 step_size;
};

struct fs_main_out
{
    float4 _entryPointOutput [[color(0)]];
};

struct fs_main_in
{
    float2 uv [[user(locn0)]];
};

fragment fs_main_out fs_main(fs_main_in in [[stage_in]], constant TensorStep& _92 [[buffer(0)]], texture2d<float> source_tex [[texture(0)]], sampler linear_clamp [[sampler(0)]])
{
    fs_main_out out = {};
    float3 _386;
    float2 _256 = float2(_92.step_size.x, 0.0);
    float2 _259 = float2(0.0, _92.step_size.y);
    float3 _345 = source_tex.sample(linear_clamp, ((in.uv - _256) - _259), level(0.0)).xyz;
    do
    {
        float3 _375 = fast::clamp(_345, float3(0.0), float3(1.0));
        _386 = mix(_375 * 12.9200000762939453125, (powr(_375, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _375));
        break;
    } while(false);
    float3 _439;
    float3 _359 = select(_386, _345, bool3(_92.step_size.z > 0.5));
    float3 _398 = source_tex.sample(linear_clamp, (in.uv - _259), level(0.0)).xyz;
    do
    {
        float3 _428 = fast::clamp(_398, float3(0.0), float3(1.0));
        _439 = mix(_428 * 12.9200000762939453125, (powr(_428, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _428));
        break;
    } while(false);
    float3 _492;
    float3 _451 = source_tex.sample(linear_clamp, ((in.uv + _256) - _259), level(0.0)).xyz;
    do
    {
        float3 _481 = fast::clamp(_451, float3(0.0), float3(1.0));
        _492 = mix(_481 * 12.9200000762939453125, (powr(_481, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _481));
        break;
    } while(false);
    float3 _545;
    float3 _465 = select(_492, _451, bool3(_92.step_size.z > 0.5));
    float3 _504 = source_tex.sample(linear_clamp, (in.uv - _256), level(0.0)).xyz;
    do
    {
        float3 _534 = fast::clamp(_504, float3(0.0), float3(1.0));
        _545 = mix(_534 * 12.9200000762939453125, (powr(_534, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _534));
        break;
    } while(false);
    float3 _598;
    float3 _557 = source_tex.sample(linear_clamp, (in.uv + _256), level(0.0)).xyz;
    do
    {
        float3 _587 = fast::clamp(_557, float3(0.0), float3(1.0));
        _598 = mix(_587 * 12.9200000762939453125, (powr(_587, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _587));
        break;
    } while(false);
    float3 _651;
    float3 _610 = source_tex.sample(linear_clamp, ((in.uv - _256) + _259), level(0.0)).xyz;
    do
    {
        float3 _640 = fast::clamp(_610, float3(0.0), float3(1.0));
        _651 = mix(_640 * 12.9200000762939453125, (powr(_640, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _640));
        break;
    } while(false);
    float3 _704;
    float3 _624 = select(_651, _610, bool3(_92.step_size.z > 0.5));
    float3 _663 = source_tex.sample(linear_clamp, (in.uv + _259), level(0.0)).xyz;
    do
    {
        float3 _693 = fast::clamp(_663, float3(0.0), float3(1.0));
        _704 = mix(_693 * 12.9200000762939453125, (powr(_693, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _693));
        break;
    } while(false);
    float3 _757;
    float3 _716 = source_tex.sample(linear_clamp, ((in.uv + _256) + _259), level(0.0)).xyz;
    do
    {
        float3 _746 = fast::clamp(_716, float3(0.0), float3(1.0));
        _757 = mix(_746 * 12.9200000762939453125, (powr(_746, float3(0.4166666567325592041015625)) * 1.05499994754791259765625) - float3(0.054999999701976776123046875), step(float3(0.003130800090730190277099609375), _746));
        break;
    } while(false);
    float3 _730 = select(_757, _716, bool3(_92.step_size.z > 0.5));
    float3 _312 = (((_465 - _359) + ((select(_598, _557, bool3(_92.step_size.z > 0.5)) - select(_545, _504, bool3(_92.step_size.z > 0.5))) * 2.0)) + (_730 - _624)) * 0.125;
    float3 _325 = (((_624 - _359) + ((select(_704, _663, bool3(_92.step_size.z > 0.5)) - select(_439, _398, bool3(_92.step_size.z > 0.5))) * 2.0)) + (_730 - _465)) * 0.125;
    out._entryPointOutput = float4(dot(_312, _312), dot(_312, _325), dot(_325, _325), 1.0);
    return out;
}
